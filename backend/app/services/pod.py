"""Normalize and shrink proof-of-delivery images before storing them.

Signatures are kept as PNG (transparency matters); photos are re-encoded as
JPEG. This keeps the database small and strips EXIF metadata (including GPS)
from the original file.
"""

from __future__ import annotations

import io
import re
import uuid

from PIL import Image, ImageOps
from sqlalchemy.orm import Session

from app.models.pod import PodFile

MAX_STORED_BYTES = 3 * 1024 * 1024


class InvalidPodImage(ValueError):
    """The uploaded bytes are not a supported image."""


# Evidencia legada en disco (antes de guardar los bytes en la base). Solo se
# acepta la ruta plana bajo /uploads/pod/: no hay forma de verificar dueño.
_LEGACY_POD_PATH = re.compile(r"^/uploads/pod/[A-Za-z0-9._-]+$")


def evidence_url_is_valid(db: Session, company_id: uuid.UUID, url: str, kind: str) -> bool:
    """True si la URL de evidencia existe, es de esta empresa y del tipo pedido.

    Sin esto, un conductor podría adjuntar a su entrega la firma/foto de otra
    empresa (la URL viaja sin token porque el panel la pinta con <img>).
    """
    if url.startswith("/api/v1/pod/"):
        raw_id = url[len("/api/v1/pod/") :].strip("/")
        try:
            file_id = uuid.UUID(raw_id)
        except ValueError:
            return False
        pod = db.get(PodFile, file_id)
        return pod is not None and pod.company_id == company_id and pod.kind == kind
    return bool(_LEGACY_POD_PATH.match(url))


def prepare_pod(data: bytes, kind: str) -> tuple[bytes, str]:
    """Return ``(bytes, content_type)`` ready to be stored."""
    try:
        with Image.open(io.BytesIO(data)) as image:
            image.load()
            image = ImageOps.exif_transpose(image)

            if kind == "signature":
                if image.mode not in ("RGBA", "LA"):
                    image = image.convert("RGBA")
                image.thumbnail((1000, 1000), Image.Resampling.LANCZOS)
                buffer = io.BytesIO()
                image.save(buffer, format="PNG", optimize=True)
                stored, content_type = buffer.getvalue(), "image/png"
            else:
                if getattr(image, "is_animated", False):
                    image.seek(0)
                image = image.convert("RGB")
                image.thumbnail((1600, 1600), Image.Resampling.LANCZOS)
                buffer = io.BytesIO()
                image.save(
                    buffer,
                    format="JPEG",
                    quality=82,
                    optimize=True,
                    progressive=True,
                )
                stored, content_type = buffer.getvalue(), "image/jpeg"
    except Exception as exc:  # Pillow raises several unrelated exception types
        raise InvalidPodImage("Archivo de imagen no válido.") from exc

    if len(stored) > MAX_STORED_BYTES:
        raise InvalidPodImage("La imagen sigue siendo demasiado grande tras comprimirla.")
    return stored, content_type
