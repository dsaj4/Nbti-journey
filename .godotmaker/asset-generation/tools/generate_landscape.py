#!/usr/bin/env python3
"""Generate crop-safe art through the external style-library script."""
from __future__ import annotations

import argparse
import base64
from datetime import datetime
from io import BytesIO
import importlib.util
import json
from pathlib import Path
import sys
import tempfile
from types import ModuleType
from urllib.request import urlopen

from PIL import Image


DEFAULT_EXTERNAL_SCRIPT = (
    Path.home()
    / ".codex"
    / "skills"
    / "gpt-image-2-style-library"
    / "scripts"
    / "generate_image.py"
)
SUPPORTED_SOURCE_SIZES = {
    "1024x1024": (1024, 1024),
    "1024x1536": (1024, 1536),
    "1536x1024": (1536, 1024),
}


class LandscapeGenerationError(RuntimeError):
    """Raised when generation or crop-safe finalization fails."""


def _parse_size(value: str) -> tuple[int, int]:
    try:
        left, right = value.lower().split("x", 1)
        width, height = int(left), int(right)
    except (ValueError, AttributeError) as exc:
        raise LandscapeGenerationError("size must use WIDTHxHEIGHT") from exc
    if width <= 0 or height <= 0:
        raise LandscapeGenerationError("size dimensions must be positive")
    return width, height


def _load_external_script(path: Path) -> ModuleType:
    if not path.is_file():
        raise LandscapeGenerationError(f"external script not found: {path}")
    spec = importlib.util.spec_from_file_location("gpt_image_style_external", path)
    if spec is None or spec.loader is None:
        raise LandscapeGenerationError(f"could not load external script: {path}")
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    required = (
        "resolve_api_key",
        "_normalize_model",
        "_images_endpoint",
        "_post_json",
        "_data_url_for_image",
        "_probe_generation_available",
    )
    missing = [name for name in required if not hasattr(module, name)]
    if missing:
        raise LandscapeGenerationError(
            "external script is missing required functions: " + ", ".join(missing)
        )
    return module


def _extract_image_bytes(response: dict, timeout: int) -> tuple[bytes, str]:
    generated = response.get("data") or []
    if not generated or not isinstance(generated[0], dict):
        raise LandscapeGenerationError("model returned no generated image data")
    first = generated[0]
    encoded = first.get("b64_json")
    if encoded:
        try:
            return base64.b64decode(encoded), str(first.get("revised_prompt", ""))
        except (ValueError, TypeError) as exc:
            raise LandscapeGenerationError("model returned invalid base64 image data") from exc
    image_url = first.get("url")
    if not image_url:
        raise LandscapeGenerationError("model response contained no image payload")
    with urlopen(image_url, timeout=timeout) as response_handle:
        return response_handle.read(), str(first.get("revised_prompt", ""))


def _center_crop_box(
    source_size: tuple[int, int], target_size: tuple[int, int]
) -> tuple[int, int, int, int]:
    source_width, source_height = source_size
    target_width, target_height = target_size
    source_ratio = source_width / source_height
    target_ratio = target_width / target_height
    if source_ratio < target_ratio:
        crop_height = round(source_width / target_ratio)
        top = (source_height - crop_height) // 2
        return 0, top, source_width, top + crop_height
    crop_width = round(source_height * target_ratio)
    left = (source_width - crop_width) // 2
    return left, 0, left + crop_width, source_height


def _save_crop_safe_png(
    image_bytes: bytes,
    output_path: Path,
    requested_size: tuple[int, int],
    final_size: tuple[int, int],
) -> tuple[tuple[int, int], tuple[int, int, int, int], dict[str, int]]:
    try:
        with Image.open(BytesIO(image_bytes)) as source:
            source.load()
            returned_size = source.size
            if returned_size != requested_size:
                raise LandscapeGenerationError(
                    "provider returned "
                    f"{returned_size[0]}x{returned_size[1]}, expected "
                    f"{requested_size[0]}x{requested_size[1]}"
                )
            rgb = source.convert("RGB")
            extrema = rgb.getextrema()
            channel_range = sum(high - low for low, high in extrema)
            if channel_range < 12:
                raise LandscapeGenerationError("provider returned a blank or uniform image")
            crop_box = _center_crop_box(returned_size, final_size)
            cropped = rgb.crop(crop_box)
            if cropped.size != final_size:
                cropped = cropped.resize(final_size, Image.Resampling.LANCZOS)

            output_path.parent.mkdir(parents=True, exist_ok=True)
            with tempfile.NamedTemporaryFile(
                delete=False, dir=output_path.parent, suffix=".png"
            ) as temporary:
                temporary_path = Path(temporary.name)
            try:
                cropped.save(temporary_path, format="PNG", optimize=True)
                temporary_path.replace(output_path)
            finally:
                if temporary_path.exists():
                    temporary_path.unlink()
            return returned_size, crop_box, {
                "channel_range": channel_range,
                "output_bytes": output_path.stat().st_size,
            }
    except LandscapeGenerationError:
        raise
    except Exception as exc:
        raise LandscapeGenerationError("provider output is not a readable image") from exc


def _write_json_atomic(path: Path, payload: dict) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.NamedTemporaryFile(
        mode="w",
        encoding="utf-8",
        delete=False,
        dir=path.parent,
        suffix=".json",
    ) as temporary:
        json.dump(payload, temporary, ensure_ascii=False, indent=2)
        temporary.write("\n")
        temporary_path = Path(temporary.name)
    try:
        temporary_path.replace(path)
    finally:
        if temporary_path.exists():
            temporary_path.unlink()


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Generate and crop an image via gpt-image-2-style-library."
    )
    parser.add_argument("--prompt-file", required=True)
    parser.add_argument("--name", default="landscape-image")
    parser.add_argument("-o", "--output", required=True)
    parser.add_argument(
        "--source-size", choices=sorted(SUPPORTED_SOURCE_SIZES), default="1536x1024"
    )
    parser.add_argument("--final-size", default="1280x720")
    parser.add_argument("--model", default="")
    parser.add_argument("--ref", action="append", default=[])
    parser.add_argument("--skip-probe", action="store_true")
    parser.add_argument(
        "--external-script", default=str(DEFAULT_EXTERNAL_SCRIPT), help=argparse.SUPPRESS
    )
    parser.add_argument("--dry-run", action="store_true")
    return parser.parse_args()


def run(args: argparse.Namespace) -> dict:
    prompt_path = Path(args.prompt_file).expanduser().resolve()
    output_path = Path(args.output).expanduser().resolve()
    external_path = Path(args.external_script).expanduser().resolve()
    if not prompt_path.is_file():
        raise LandscapeGenerationError(f"prompt file not found: {prompt_path}")
    prompt = prompt_path.read_text(encoding="utf-8").strip()
    if not prompt:
        raise LandscapeGenerationError("prompt file is empty")

    requested_size = SUPPORTED_SOURCE_SIZES[args.source_size]
    final_size = _parse_size(args.final_size)
    crop_box = _center_crop_box(requested_size, final_size)
    if args.dry_run:
        return {
            "mode": "dry_run",
            "external_script": str(external_path),
            "prompt_path": str(prompt_path),
            "output_path": str(output_path),
            "source_size": args.source_size,
            "crop_box": list(crop_box),
            "final_size": args.final_size,
            "stretching": False,
        }

    external = _load_external_script(external_path)
    api_key = external.resolve_api_key()
    if not api_key:
        raise LandscapeGenerationError("external script could not resolve an API key")
    model = external._normalize_model(args.model or external.DEFAULT_MODEL)
    base_url = external.DEFAULT_BASE_URL

    if not args.skip_probe:
        available, reason = external._probe_generation_available(
            base_url=base_url, api_key=api_key, model=model
        )
        if not available:
            return {
                "mode": "prompt_only",
                "reason": "image_generation_unavailable",
                "probe_error": reason,
                "prompt_path": str(prompt_path),
                "model": model,
            }

    refs = [Path(raw).expanduser().resolve() for raw in args.ref]
    missing_refs = [str(path) for path in refs if not path.is_file()]
    if missing_refs:
        raise LandscapeGenerationError("reference image not found: " + missing_refs[0])

    if refs:
        endpoint = "edits"
        payload = {
            "model": model,
            "prompt": prompt,
            "images": [
                {"image_url": external._data_url_for_image(reference)}
                for reference in refs
            ],
            "size": args.source_size,
        }
    else:
        endpoint = "generations"
        payload = {"model": model, "prompt": prompt, "size": args.source_size}

    response = external._post_json(
        external._images_endpoint(base_url, endpoint), payload, api_key, 300
    )
    image_bytes, response_text = _extract_image_bytes(response, timeout=300)
    returned_size, crop_box, pixel_check = _save_crop_safe_png(
        image_bytes, output_path, requested_size, final_size
    )

    metadata_path = output_path.with_suffix(output_path.suffix + ".json")
    metadata = {
        "created_at": datetime.now().astimezone().isoformat(timespec="seconds"),
        "mode": "image_generated",
        "name": args.name,
        "provider": "external:gpt-image-2-style-library",
        "upstream_provider": "relay",
        "model": model,
        "external_script": str(external_path),
        "prompt": prompt,
        "prompt_path": str(prompt_path),
        "refs": [str(path) for path in refs],
        "requested_size": args.source_size,
        "returned_size": f"{returned_size[0]}x{returned_size[1]}",
        "crop_mode": "center_crop",
        "crop_box": list(crop_box),
        "resize_filter": "LANCZOS",
        "final_size": args.final_size,
        "stretching": False,
        "output_path": str(output_path),
        "response_text": response_text,
        "pixel_check": pixel_check,
    }
    _write_json_atomic(metadata_path, metadata)
    return {
        "mode": "image_generated",
        "output_path": str(output_path),
        "metadata_path": str(metadata_path),
        "model": model,
        "requested_size": args.source_size,
        "returned_size": metadata["returned_size"],
        "crop_box": list(crop_box),
        "final_size": args.final_size,
        "stretching": False,
    }


def main() -> int:
    try:
        result = run(parse_args())
    except Exception as exc:
        print(
            json.dumps(
                {"mode": "failed", "error": str(exc)}, ensure_ascii=False, indent=2
            )
        )
        return 1
    print(json.dumps(result, ensure_ascii=False, indent=2))
    return 0


if __name__ == "__main__":
    sys.exit(main())
