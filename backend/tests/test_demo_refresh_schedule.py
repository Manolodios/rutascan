"""El refresco diario de la demo debe caer a medianoche local."""

from __future__ import annotations

from datetime import datetime, timezone
from zoneinfo import ZoneInfo

from app.main import _seconds_until_next_midnight

TZ = "America/Caracas"


def test_medianoche_local():
    now = datetime(2026, 11, 28, 23, 59, 0, tzinfo=ZoneInfo(TZ))

    assert _seconds_until_next_midnight(TZ, now) == 60.0


def test_mediodia_local():
    now = datetime(2026, 11, 28, 12, 0, 0, tzinfo=ZoneInfo(TZ))

    assert _seconds_until_next_midnight(TZ, now) == 12 * 60 * 60


def test_medianoche_exacta_espera_24_horas():
    now = datetime(2026, 11, 29, 0, 0, 0, tzinfo=ZoneInfo(TZ))

    assert _seconds_until_next_midnight(TZ, now) == 24 * 60 * 60


def test_convierte_desde_utc():
    # 03:59 UTC del 29/11 son las 23:59 del 28/11 en Caracas.
    now = datetime(2026, 11, 29, 3, 59, 0, tzinfo=timezone.utc)

    assert _seconds_until_next_midnight(TZ, now) == 60.0
