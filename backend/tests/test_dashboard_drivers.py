"""Driver coverage counts exposed by the dashboard summary."""

from __future__ import annotations

from datetime import timedelta
from uuid import uuid4

from app.core.geo import local_day_start_utc, utcnow
from app.models.delivery import DeliveryLog
from app.models.enums import ScanAction
from app.services.dashboard import dashboard_summary


def _scan(db, tenant, *, when=None):
    when = when or utcnow()
    log = DeliveryLog(
        company_id=tenant.company.id,
        route_detail_id=tenant.detail_a.id,
        driver_id=tenant.driver.id,
        scan_uuid=f"test-{uuid4()}",
        action=ScanAction.DELIVER,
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


def test_drivers_coverage_without_scans(db, tenant):
    drivers = dashboard_summary(db, tenant.company)["drivers"]

    assert drivers == {"total": 1, "active_today": 0}


def test_drivers_coverage_counts_todays_scan(db, tenant):
    _scan(db, tenant)

    drivers = dashboard_summary(db, tenant.company)["drivers"]

    assert drivers == {"total": 1, "active_today": 1}


def test_drivers_coverage_ignores_previous_days(db, tenant):
    _scan(db, tenant, when=local_day_start_utc() - timedelta(minutes=5))

    drivers = dashboard_summary(db, tenant.company)["drivers"]

    assert drivers["active_today"] == 0


def test_inactive_driver_not_counted_in_total(db, tenant):
    tenant.driver.is_active = False
    db.commit()

    drivers = dashboard_summary(db, tenant.company)["drivers"]

    assert drivers["total"] == 0
