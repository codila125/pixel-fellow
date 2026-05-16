from __future__ import annotations

import logging
import os
from io import BytesIO
from pathlib import PurePosixPath
from typing import Any
from urllib.parse import unquote_plus

import boto3
from PIL import Image, ImageOps, UnidentifiedImageError

LOGGER = logging.getLogger()
LOGGER.setLevel(logging.INFO)

S3 = boto3.client("s3")
PROCESSED_BUCKET_NAME = os.environ["PROCESSED_BUCKET_NAME"]
PROCESSED_PREFIX = os.getenv("PROCESSED_PREFIX", "processed/")
PIXEL_RESOLUTIONS = (8, 16, 32, 48, 64)
SUPPORTED_FORMATS = {"JPEG", "PNG", "WEBP"}
FORMAT_TO_EXTENSION = {
    "JPEG": ".jpg",
    "PNG": ".png",
    "WEBP": ".webp",
}
FORMAT_TO_CONTENT_TYPE = {
    "JPEG": "image/jpeg",
    "PNG": "image/png",
    "WEBP": "image/webp",
}


class UnsupportedImageError(Exception):
    """Raised when the uploaded object is not a supported image."""


def lambda_handler(event: dict[str, Any], context: Any) -> dict[str, Any]:
    processed_records = 0

    for record in event.get("Records", []):
        source_bucket = record["s3"]["bucket"]["name"]
        source_key = unquote_plus(record["s3"]["object"]["key"])
        LOGGER.info("Processing s3://%s/%s", source_bucket, source_key)

        if _process_record(source_bucket, source_key):
            processed_records += 1

    return {
        "processed_records": processed_records,
        "generated_variants_per_image": len(PIXEL_RESOLUTIONS),
    }


def _process_record(source_bucket: str, source_key: str) -> bool:
    response = S3.get_object(Bucket=source_bucket, Key=source_key)
    content_type = response.get("ContentType", "")

    if not _looks_like_image(source_key, content_type):
        LOGGER.warning("Skipping unsupported upload s3://%s/%s", source_bucket, source_key)
        return False

    payload = response["Body"].read()

    try:
        variants, output_format = _build_variants(payload)
    except UnsupportedImageError:
        LOGGER.warning("Skipping invalid image s3://%s/%s", source_bucket, source_key)
        return False

    extension = FORMAT_TO_EXTENSION[output_format]
    output_content_type = FORMAT_TO_CONTENT_TYPE[output_format]

    for resolution, image_bytes in variants.items():
        output_key = _build_output_key(source_key, resolution, extension)
        S3.put_object(
            Bucket=PROCESSED_BUCKET_NAME,
            Key=output_key,
            Body=image_bytes,
            ContentType=output_content_type,
            Metadata={
                "source-bucket": source_bucket,
                "pixel-grid": f"{resolution}x{resolution}",
            },
            ServerSideEncryption="AES256",
        )
        LOGGER.info("Wrote s3://%s/%s", PROCESSED_BUCKET_NAME, output_key)

    return True


def _build_variants(image_bytes: bytes) -> tuple[dict[int, bytes], str]:
    try:
        with Image.open(BytesIO(image_bytes)) as uploaded_image:
            working_image = ImageOps.exif_transpose(uploaded_image).copy()
            working_image.load()
            source_format = (uploaded_image.format or "").upper()
    except (UnidentifiedImageError, OSError) as exc:
        raise UnsupportedImageError from exc

    output_format = _resolve_output_format(source_format, working_image.mode)
    prepared_image = _prepare_for_output(working_image, output_format)
    variants: dict[int, bytes] = {}

    for resolution in PIXEL_RESOLUTIONS:
        pixelated = prepared_image.resize(
            (resolution, resolution),
            resample=Image.Resampling.BOX,
        ).resize(prepared_image.size, resample=Image.Resampling.NEAREST)
        variants[resolution] = _serialize_image(pixelated, output_format)

    return variants, output_format


def _resolve_output_format(source_format: str, image_mode: str) -> str:
    if source_format in SUPPORTED_FORMATS:
        return source_format

    if image_mode in {"RGBA", "LA"}:
        return "PNG"

    return "JPEG"


def _prepare_for_output(image: Image.Image, output_format: str) -> Image.Image:
    if output_format == "JPEG" and image.mode not in {"RGB", "L"}:
        return image.convert("RGB")

    if output_format in {"PNG", "WEBP"} and image.mode == "P":
        return image.convert("RGBA")

    return image.copy()


def _serialize_image(image: Image.Image, output_format: str) -> bytes:
    buffer = BytesIO()
    save_kwargs: dict[str, Any] = {}

    if output_format == "JPEG":
        save_kwargs["quality"] = 95
        save_kwargs["optimize"] = True
    elif output_format == "WEBP":
        save_kwargs["quality"] = 95
        save_kwargs["method"] = 6

    image.save(buffer, format=output_format, **save_kwargs)
    return buffer.getvalue()


def _build_output_key(source_key: str, resolution: int, extension: str) -> str:
    key_path = PurePosixPath(source_key)
    key_without_suffix = str(key_path.with_suffix(""))
    prefix = PROCESSED_PREFIX.strip("/")
    filename = f"{resolution}x{resolution}{extension}"

    parts = [part for part in [prefix, key_without_suffix, filename] if part]
    return "/".join(parts)


def _looks_like_image(source_key: str, content_type: str) -> bool:
    normalized_content_type = (content_type or "").lower()
    if normalized_content_type.startswith("image/"):
        return True

    suffix = PurePosixPath(source_key).suffix.lower()
    return suffix in {".jpg", ".jpeg", ".png", ".webp"}
