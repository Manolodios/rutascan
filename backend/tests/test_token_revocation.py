"""La revocación de tokens debe sobrevivir a un reinicio de Redis.

Antes solo vivía en la caché: al reiniciar el proceso, un refresh token ya usado
o un token de un logout volvían a ser válidos hasta su vencimiento.
"""

from __future__ import annotations

from datetime import datetime, timedelta, timezone

import pytest
from fastapi.testclient import TestClient

from app.core.cache import cache
from app.core.security import create_access_token, create_refresh_token, decode_token
from app.db.session import get_db
from app.main import create_app
from app.models.revoked_token import RevokedToken
from app.services.token_revocation import is_token_revoked, revoke_token


def _future(minutes: int = 60) -> datetime:
    return datetime.now(timezone.utc) + timedelta(minutes=minutes)


@pytest.fixture(autouse=True)
def _clear_cache():
    cache._redis = None
    with cache._lock:
        cache._memory.clear()
    yield
    cache._redis = None
    with cache._lock:
        cache._memory.clear()


def _client(db, user):
    app = create_app()
    app.dependency_overrides[get_db] = lambda: db
    access = create_access_token(str(user.id), str(user.company_id), user.role.value)
    return TestClient(app), access


def test_token_lifetimes_are_bounded(tenant):
    """Un token robado no debe dar acceso por horas/días: acceso <= 60 min,
    refresh <= 30 días (la app y el panel renuevan solos al vencer)."""
    access = decode_token(
        create_access_token(str(tenant.admin.id), str(tenant.company.id), "ADMIN"),
        expected_type="access",
    )
    refresh = decode_token(
        create_refresh_token(str(tenant.admin.id), str(tenant.company.id), "ADMIN"),
        expected_type="refresh",
    )

    assert access["exp"] - access["iat"] <= 60 * 60
    assert refresh["exp"] - refresh["iat"] <= 30 * 86400


def test_revocation_survives_cache_restart(db):
    expires = _future()
    revoke_token(db, "jti-durable", expires)

    cache._redis = None
    with cache._lock:
        cache._memory.clear()

    assert is_token_revoked(db, "jti-durable") is True
    assert db.get(RevokedToken, "jti-durable") is not None


def test_expired_revocation_is_ignored(db):
    db.add(RevokedToken(jti="jti-expired", expires_at=_future(-1)))
    db.commit()

    assert is_token_revoked(db, "jti-expired") is False


def test_unknown_or_empty_jti_is_not_revoked(db):
    assert is_token_revoked(db, None) is False
    assert is_token_revoked(db, "jti-inexistente") is False


def test_revoke_is_idempotent(db):
    expires = _future()
    revoke_token(db, "jti-repetido", expires)
    revoke_token(db, "jti-repetido", expires)

    assert db.query(RevokedToken).filter_by(jti="jti-repetido").count() == 1


def test_logout_revokes_access_and_refresh_after_cache_restart(db, tenant):
    client, access = _client(db, tenant.admin)
    refresh = create_refresh_token(
        str(tenant.admin.id), str(tenant.company.id), tenant.admin.role.value
    )

    response = client.post(
        "/auth/logout",
        json={"refresh_token": refresh},
        headers={"Authorization": f"Bearer {access}"},
    )
    assert response.status_code == 200

    cache._redis = None
    with cache._lock:
        cache._memory.clear()

    assert (
        client.get("/auth/me", headers={"Authorization": f"Bearer {access}"}).status_code
        == 401
    )
    assert (
        client.post("/auth/refresh", json={"refresh_token": refresh}).status_code == 401
    )


def test_rotated_refresh_token_is_rejected_after_cache_restart(db, tenant):
    client, _ = _client(db, tenant.admin)
    refresh = create_refresh_token(
        str(tenant.admin.id), str(tenant.company.id), tenant.admin.role.value
    )

    first = client.post("/auth/refresh", json={"refresh_token": refresh})
    assert first.status_code == 200

    cache._redis = None
    with cache._lock:
        cache._memory.clear()

    second = client.post("/auth/refresh", json={"refresh_token": refresh})
    assert second.status_code == 401
