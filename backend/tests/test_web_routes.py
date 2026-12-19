"""Public web layout: landing at "/" and the React panel at "/app/"."""

from __future__ import annotations

import re

from fastapi.testclient import TestClient

from app.main import create_app


def test_root_serves_landing_not_panel():
    client = TestClient(create_app())
    response = client.get("/")
    assert response.status_code == 200
    assert "/_next/static/" in response.text
    assert "/app/assets/" not in response.text
    assert "wa.me/584121640277" in response.text


def test_panel_is_served_under_app():
    client = TestClient(create_app())
    response = client.get("/app/")
    assert response.status_code == 200
    assert "/app/assets/" in response.text
    assert '<div id="root">' in response.text


def test_app_without_slash_redirects():
    client = TestClient(create_app())
    response = client.get("/app", follow_redirects=False)
    assert response.status_code in (307, 308)
    assert response.headers["location"].endswith("/app/")


def test_panel_html_revalidates_and_hashed_assets_are_immutable():
    """Un deploy nuevo debe verse aunque Electron/browser tenga caché vieja."""
    client = TestClient(create_app())
    panel = client.get("/app/")
    assert panel.headers["cache-control"] == "no-cache"
    assets = sorted(set(re.findall(r"/app/assets/[A-Za-z0-9_.-]+", panel.text)))
    assert assets, "el HTML del panel debe referenciar assets con hash"
    for path in assets:
        asset = client.get(path)
        assert asset.status_code == 200
        assert (
            asset.headers["cache-control"]
            == "public, max-age=31536000, immutable"
        )


def test_landing_html_revalidates_and_next_static_is_immutable():
    client = TestClient(create_app())
    landing = client.get("/")
    assert landing.headers["cache-control"] == "no-cache"
    chunks = sorted(set(re.findall(r"/_next/static/[A-Za-z0-9_./-]+", landing.text)))
    assert chunks, "el landing debe referenciar chunks estáticos de Next"
    chunk = next((path for path in chunks if path.endswith(".js")), chunks[0])
    asset = client.get(chunk)
    assert asset.status_code == 200
    assert (
        asset.headers["cache-control"]
        == "public, max-age=31536000, immutable"
    )


def test_csp_allows_openstreetmap_tile_subdomains():
    """Leaflet loads tiles from a./b./c.tile.openstreetmap.org (not the apex)."""
    client = TestClient(create_app())
    csp = client.get("/").headers["content-security-policy"]
    assert "https://*.tile.openstreetmap.org" in csp
    img_src = next(part for part in csp.split(";") if part.strip().startswith("img-src"))
    connect_src = next(
        part for part in csp.split(";") if part.strip().startswith("connect-src")
    )
    assert "https://*.tile.openstreetmap.org" in img_src
    assert "https://*.tile.openstreetmap.org" in connect_src


def test_csp_allows_openstreetmap_embed_iframe():
    """Seguridad > Ubicacion del evento abre el mapa en un iframe de OSM."""
    client = TestClient(create_app())
    csp = client.get("/").headers["content-security-policy"]
    frame_src = next(
        (part for part in csp.split(";") if part.strip().startswith("frame-src")), ""
    )
    assert "https://www.openstreetmap.org" in frame_src


def test_csp_has_no_unused_unpkg_or_eval():
    """La CSP no debe confiar en unpkg (no se usa) ni permitir eval.

    Leaflet viaja dentro del bundle del panel; el mapa solo necesita las
    teselas de OpenStreetMap. ``'unsafe-eval'`` no hace falta para el build de
    produccion y amplia la superficie de un XSS.
    """
    client = TestClient(create_app())
    csp = client.get("/").headers["content-security-policy"]
    assert "unpkg.com" not in csp
    assert "'unsafe-eval'" not in csp


def test_cors_allowlist_is_explicit_not_wildcard():
    """CORS acotado a lo que usan panel/app: ni métodos ni cabeceras ``*``."""
    app = create_app()
    cors = [m for m in app.user_middleware if m.cls.__name__ == "CORSMiddleware"]
    assert cors, "se esperaba CORSMiddleware en desarrollo"
    opts = cors[0].kwargs
    assert "*" not in opts["allow_methods"]
    assert "*" not in {h.upper() for h in opts["allow_headers"]}
    headers = {h.upper() for h in opts["allow_headers"]}
    assert {"AUTHORIZATION", "CONTENT-TYPE", "X-PLATFORM-KEY"} <= headers


def test_legal_pages_are_served():
    client = TestClient(create_app())
    terms = client.get("/terminos.html")
    assert terms.status_code == 200
    assert "Términos" in terms.text
    privacy = client.get("/privacidad.html")
    assert privacy.status_code == 200
    assert "Política de privacidad" in privacy.text


def test_health_answers_head():
    """Los monitores de disponibilidad usan HEAD; un 404 se lee como caída."""
    client = TestClient(create_app())
    assert client.head("/health").status_code == 200


def test_robots_and_sitemap_are_served():
    client = TestClient(create_app())

    robots = client.get("/robots.txt")
    assert robots.status_code == 200
    assert "Sitemap:" in robots.text
    # El panel no se indexa: es una aplicación privada.
    assert "Disallow: /app/" in robots.text

    sitemap = client.get("/sitemap.xml")
    assert sitemap.status_code == 200
    assert "<urlset" in sitemap.text
    assert "rutascan.onrender.com" in sitemap.text
