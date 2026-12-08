"""Hourly scan distribution exposed by the dashboard summary."""

from __future__ import annotations

from datetime import datetime, timedelta, timezone
from uuid import uuid4
from zoneinfo import ZoneInfo

from app.core.config import get_settings
from app.core.geo import local_date, local_day_start_utc, local_today, utcnow
from app.models.delivery import DeliveryLog
from app.models.enums import ScanAction
from app.services.dashboard import dashboard_summary


def _scan(db, tenant, *, when=None, action=ScanAction.DELIVER):
    when = when or utcnow()
    log = DeliveryLog(
        company_id=tenant.company.id,
        route_detail_id=tenant.detail_a.id,
        driver_id=tenant.driver.id,
        scan_uuid=f"test-{uuid4()}",
        action=action,
        quantity=1,
        scan_timestamp_utc=when,
        server_timestamp_utc=when,
        latitude=10.399,
        longitude=-71.436,
        device_uuid="TEST-DEVICE",
    )
    db.add(log)
    db.commit()
    return log


def test_hourly_has_24_local_buckets(db, tenant):
    hourly = dashboard_summary(db, tenant.company)["hourly"]

    assert [row["hour"] for row in hourly] == list(range(24))
    assert all(row["DELIVER"] == 0 and row["REJECT"] == 0 for row in hourly)


def test_hourly_buckets_in_local_time_and_ignores_loads(db, tenant):
    tz = ZoneInfo(get_settings().report_timezone)
    when = datetime(2030, 1, 15, 15, 30, tzinfo=timezone.utc)
    _scan(db, tenant, when=when, action=ScanAction.DELIVER)
    _scan(db, tenant, when=when, action=ScanAction.REJECT)
    _scan(db, tenant, when=when, action=ScanAction.LOAD)

    hourly = dashboard_summary(db, tenant.company, day=local_date(when))["hourly"]

    hour = when.astimezone(tz).hour
    assert hourly[hour] == {"hour": hour, "DELIVER": 1, "REJECT": 1}
    assert sum(row["DELIVER"] + row["REJECT"] for row in hourly) == 2


def test_hourly_ignores_previous_day(db, tenant):
    day = local_today()
    _scan(db, tenant, when=local_day_start_utc(day) - timedelta(minutes=1))

    hourly = dashboard_summary(db, tenant.company, day=day)["hourly"]

    assert sum(row["DELIVER"] for row in hourly) == 0
