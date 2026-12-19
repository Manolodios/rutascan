"""FastAPI application factory: middleware, exception handlers, routing, mounts."""

from __future__ import annotations

import asyncio
import logging
from contextlib import asynccontextmanager, suppress
from datetime import datetime, timedelta
from pathlib import Path
from zoneinfo import ZoneInfo

import sqlalchemy as sa
from fastapi import FastAPI
from fastapi.encoders import jsonable_encoder
from fastapi.exceptions import RequestValidationError
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse, RedirectResponse
from fastapi.staticfiles import StaticFiles
from starlette.exceptions import HTTPException as StarletteHTTPException

from app import __version__
from app.api.v1 import api_router
from app.api.v1.auth import router as auth_router
from app.core.cache import cache
from app.core.config import get_settings
from app.db.session import SessionLocal
from app.middleware.license import LicenseGuardMiddleware
from app.services.licensing import LicenseError
from app.services.scans import ScanError

logging.basicConfig(
    level=logging.INFO, format="%(asctime)s %(levelname)s %(name)s: %(message)s"
)
logger = logging.getLogger("rutascan")


def _initialize_database(settings) -> None:
    """Prepara la base al arrancar sin tumbar la API si está temporalmente caída.

    El pooler de Supabase bloquea conexiones nuevas tras varios fallos de
    autenticación (ECIRCUITBREAKER). En ese caso la API debe levantar en modo
    degradado y recuperarse sola; si el contenedor muere, Render lo reinicia en
    bucle y el bloqueo temporal no expira nunca. Los errores de esquema o
    permisos siguen fallando rápido en producción.
    """
    try:
        from app.db.init_db import init_db  # local import: avoids engine work at import time

        init_db(seed=settings.seed_demo_data, refresh_demo=settings.demo_auto_refresh)
    except sa.exc.OperationalError:
        logger.warning(
            "Base de datos no disponible al arrancar; la API sigue en modo degradado "
            "y se recuperará cuando la base vuelva.",
            exc_info=True,
        )
    except Exception:
        logger.exception("DB initialization failed - check DATABASE_URL / connectivity")
        if settings.is_production:
            raise


def _seconds_until_next_midnight(tz_name: str, now: datetime | None = None) -> float:
    """Segundos hasta la próxima medianoche en la zona horaria de la empresa."""
    tz = ZoneInfo(tz_name)
    current = now.astimezone(tz) if now is not None else datetime.now(tz)
    tomorrow = (current + timedelta(days=1)).replace(
        hour=0, minute=0, second=0, microsecond=0
    )
    return max(1.0, (tomorrow - current).total_seconds())


async def _demo_refresh_loop(tz_name: str) -> None:
    """Mantiene la demo al día aunque el servicio no se reinicie."""
    while True:
        await asyncio.sleep(_seconds_until_next_midnight(tz_name))
        try:
            from app.db.init_db import refresh_demo_dates  # local import

            moved = await asyncio.to_thread(refresh_demo_dates)
            if moved:
                logger.info("Demo refrescada automaticamente: %d dia(s).", moved)
        except Exception:
            logger.exception("No se pudo refrescar la demo automaticamente")
            await asyncio.sleep(3600)


@asynccontextmanager
async def lifespan(app: FastAPI):
    settings = get_settings()
    cache.init(settings.redis_url)
    if settings.is_production and cache.backend == "memory":
        logger.warning(
            "CACHE: Redis NO disponible en producción — rate-limit de login y revocación "
            "de tokens usan memoria volátil (se pierden al reiniciar). Configura REDIS_URL "
            "(p.ej. Upstash gratis) para persistencia real."
        )
    _initialize_database(settings)
    demo_task = None
    if settings.demo_auto_refresh:
        demo_task = asyncio.create_task(_demo_refresh_loop(settings.report_timezone))
        logger.info(
            "Demo: refresco automatico diario activo (%s).", settings.report_timezone
        )
    try:
        yield
    finally:
        if demo_task is not None:
            demo_task.cancel()
            with suppress(asyncio.CancelledError):
                await demo_task


def _json_error(status_code: int, message: str, code: str | None = None, **extra) -> JSONResponse:
    content: dict = {"detail": message}
    if code:
        content["code"] = code
    content.update(extra)
    return JSONResponse(status_code=status_code, content=content)


def create_app() -> FastAPI:
    settings = get_settings()

    app = FastAPI(
        title=settings.app_name,
        version=__version__,
        description=(
            "Rutiva - B2B cargo tracking SaaS.Offline-first driver app, "
            "warehouse scanning and server-side license enforcement."
        ),
        lifespan=lifespan,
        docs_url=None if settings.is_production else "/docs",
        redoc_url=None,
        openapi_url=None if settings.is_production else "/openapi.json",
    )

    # --- middleware (order matters: last added runs first) --------------------
    app.add_middleware(LicenseGuardMiddleware)

    # CORS. En desarrollo se permite cualquier origen para el panel local. En
    # producción el panel web se sirve desde el mismo dominio (WEB_DIR montado
    # en "/"), así que no hace falta habilitar CORS; si quedara "*", no se
    # añade el middleware y la API solo responde al mismo origen. Si algún día
    # el panel vive en otro dominio, define CORS_ORIGINS explícito en el entorno.
    cors_origins = settings.cors_origin_list
    if settings.is_production and cors_origins == ["*"]:
        cors_origins = []
    if cors_origins:
        app.add_middleware(
            CORSMiddleware,
            allow_origins=cors_origins,
            allow_credentials=True,
            allow_methods=["GET", "POST", "PUT", "PATCH", "DELETE", "OPTIONS"],
            allow_headers=[
                "Authorization",
                "Content-Type",
                "X-Platform-Key",
                "X-License-Key",
                "X-Device-UUID",
                "X-Device-Platform",
                "X-App-Version",
            ],
            expose_headers=["Content-Disposition"],
        )

    # --- cabeceras de seguridad (todas las respuestas) ------------------------
    @app.middleware("http")
    async def _security_headers(request, call_next):
        response = await call_next(request)
        response.headers.setdefault("X-Content-Type-Options", "nosniff")
        response.headers.setdefault("X-Frame-Options", "DENY")
        response.headers.setdefault("Referrer-Policy", "strict-origin-when-cross-origin")
        response.headers.setdefault(
            "Permissions-Policy", "geolocation=(self), camera=(), microphone=()"
        )
        # CSP: scripts y estilos solo del mismo origen (Leaflet viaja en el bundle);
        # sin 'unsafe-eval' ni CDNs externos. El mapa usa teselas e iframe de OSM.
        # 'unsafe-inline' se conserva por el script de tema en web/index.html y la
        # hidratación estática de Next.js en landing/index.html.
        csp = (
            "default-src 'self'; "
            "script-src 'self' 'unsafe-inline'; "
            "style-src 'self' 'unsafe-inline'; "
            "img-src 'self' data: https://tile.openstreetmap.org "
            "https://*.tile.openstreetmap.org; "
            "connect-src 'self' https://tile.openstreetmap.org "
            "https://*.tile.openstreetmap.org; "
            "font-src 'self' data:; "
            # El panel abre el mapa de un evento en un iframe de OSM (Seguridad).
            "frame-src https://www.openstreetmap.org; "
            "frame-ancestors 'none'; "
            "base-uri 'self'; "
            "form-action 'self'"
        )
        response.headers.setdefault("Content-Security-Policy", csp)
        if settings.is_production:
            response.headers.setdefault(
                "Strict-Transport-Security", "max-age=15552000; includeSubDomains"
            )
        # El HTML del panel y del landing debe revalidarse en cada carga para
        # que un despliegue nuevo no quede oculto por la caché (p. ej. Electron
        # guardaba el index.html anterior y seguía pidiendo los assets viejos).
        # Los assets con hash de Vite/Next sí pueden cachearse para siempre.
        if request.method in ("GET", "HEAD"):
            path = request.url.path
            if path.startswith("/app/assets/") or path.startswith("/_next/static/"):
                response.headers.setdefault(
                    "Cache-Control", "public, max-age=31536000, immutable"
                )
            elif path in ("/", "/index.html", "/app", "/app/", "/app/index.html"):
                response.headers.setdefault("Cache-Control", "no-cache")
        return response

    # --- exception handlers: uniform {detail, code} envelope -------------------
    @app.exception_handler(LicenseError)
    async def _license_error(_request, exc: LicenseError):
        return _json_error(exc.status_code, exc.message, exc.code, **exc.detail)

    @app.exception_handler(ScanError)
    async def _scan_error(_request, exc: ScanError):
        return _json_error(exc.status_code, exc.message, exc.code, **exc.detail)

    @app.exception_handler(StarletteHTTPException)
    async def _http_error(_request, exc: StarletteHTTPException):
        if isinstance(exc.detail, dict):
            content = {"detail": exc.detail.get("detail", "Error")}
            content.update({k: v for k, v in exc.detail.items() if k != "detail"})
            return JSONResponse(status_code=exc.status_code, content=jsonable_encoder(content), headers=exc.headers)
        return JSONResponse(
            status_code=exc.status_code, content={"detail": str(exc.detail)}, headers=exc.headers
        )

    @app.exception_handler(RequestValidationError)
    async def _validation_error(_request, exc: RequestValidationError):
        errors = exc.errors()
        first = errors[0] if errors else {}
        location = ".".join(str(part) for part in first.get("loc", []) if part not in ("body", "query"))
        message = f"Datos inválidos ({location}): {first.get('msg', 'error')}"
        return JSONResponse(
            status_code=422,
            content={"detail": message, "code": "VALIDATION_ERROR", "errors": jsonable_encoder(errors[:10])},
        )

    # --- routes ---------------------------------------------------------------
    app.include_router(auth_router)
    app.include_router(api_router, prefix=settings.api_v1_prefix)

    @app.api_route("/health", methods=["GET", "HEAD"], tags=["meta"])
    def health() -> dict:
        db_ok = True
        try:
            with SessionLocal() as db:
                db.execute(sa.text("SELECT 1"))
        except Exception:
            db_ok = False
        return {
            "status": "ok" if db_ok else "degraded",
            "version": __version__,
            "database": "up" if db_ok else "down",
            "cache_backend": cache.backend,
            "environment": settings.environment,
        }

    # --- static mounts ---------------------------------------------------------
    upload_dir = Path(settings.upload_dir)
    upload_dir.mkdir(parents=True, exist_ok=True)
    app.mount("/uploads", StaticFiles(directory=str(upload_dir)), name="uploads")

    project_root = Path(__file__).resolve().parents[2]
    web_path = Path(settings.web_dir) if settings.web_dir else project_root / "web"
    # El panel vive en /app. La raíz "/" es la página comercial (landing/).
    # Los montajes se evalúan en orden: /app debe ir antes que "/".
    if (web_path / "index.html").is_file():
        @app.get("/app", include_in_schema=False)
        def app_no_slash() -> RedirectResponse:
            return RedirectResponse(url="/app/")

        app.mount("/app", StaticFiles(directory=str(web_path), html=True), name="web")
    else:
        @app.get("/app", include_in_schema=False)
        def app_root() -> RedirectResponse:
            return RedirectResponse(url="/docs")

    landing_path = project_root / "landing"
    if (landing_path / "index.html").is_file():
        app.mount("/", StaticFiles(directory=str(landing_path), html=True), name="landing")
    else:
        @app.get("/", include_in_schema=False)
        def root() -> RedirectResponse:
            return RedirectResponse(url="/app/")

    return app


app = create_app()
