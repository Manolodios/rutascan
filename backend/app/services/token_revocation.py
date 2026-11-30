"""Revocación de JWT durable: Postgres manda, Redis acelera.

Un logout o la rotación de un refresh token deben seguir vigentes aunque el
proceso se reinicie o Redis pierda sus llaves. Por eso la revocación se guarda
en `revoked_tokens` y solo se copia a la caché como atajo.
"""

from __future__ import annotations

from datetime import datetime, timezone

import sqlalchemy as sa
from sqlalchemy.orm import Session

from app.core.cache import cache
from app.models.revoked_token import RevokedToken


def _utcnow() -> datetime:
    return datetime.now(timezone.utc)


def _as_utc(value: datetime) -> datetime:
    return value if value.tzinfo else value.replace(tzinfo=timezone.utc)


def _seconds_left(expires_at: datetime) -> int:
    return max(0, int((_as_utc(expires_at) - _utcnow()).total_seconds()))


def _cache_key(jti: str) -> str:
    return f"revoked:{jti}"


def _remember(jti: str, expires_at: datetime) -> None:
    ttl = _seconds_left(expires_at)
    if ttl > 0:
        cache.set(_cache_key(jti), "1", ttl)


def revoke_token(
    db: Session, jti: str | None, expires_at: datetime | None, *, commit: bool = True
) -> None:
    """Marca un token como revocado y (por defecto) confirma la transacción."""
    if not jti or expires_at is None:
        return
    exp = _as_utc(expires_at)
    if _seconds_left(exp) <= 0:
        return

    values = {"jti": jti, "expires_at": exp}
    dialect = db.get_bind().dialect.name
    if dialect == "postgresql":
        from sqlalchemy.dialects.postgresql import insert  # noqa: PLC0415
    elif dialect == "sqlite":
        from sqlalchemy.dialects.sqlite import insert  # noqa: PLC0415
    else:
        insert = None  # type: ignore[assignment]

    if insert is None:  # pragma: no cover - otros motores no se usan en producción
        if db.get(RevokedToken, jti) is None:
            db.add(RevokedToken(**values))
    else:
        db.execute(
            insert(RevokedToken)
            .values(**values)
            .on_conflict_do_nothing(index_elements=["jti"])
        )
    # Limpieza oportunista: la tabla solo conserva tokens aún vigentes.
    db.execute(sa.delete(RevokedToken).where(RevokedToken.expires_at < _utcnow()))

    if commit:
        db.commit()
        _remember(jti, exp)


def is_token_revoked(db: Session, jti: str | None) -> bool:
    """True si el token fue revocado, aunque Redis se haya reiniciado."""
    if not jti:
        return False
    if cache.get(_cache_key(jti)):
        return True

    row = db.get(RevokedToken, jti)
    if row is None:
        return False
    if _seconds_left(row.expires_at) <= 0:
        return False
    _remember(jti, row.expires_at)
    return True
