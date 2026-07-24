#!/usr/bin/env python3
"""Remove a generated near-magenta background with fringe decontamination."""
from __future__ import annotations

import argparse
import json
from pathlib import Path
import sys
import tempfile

import numpy as np
from PIL import Image


class ChromaKeyError(RuntimeError):
    """Raised when a chroma-key source cannot be processed safely."""


def _estimate_key(rgb: np.ndarray) -> tuple[np.ndarray, int]:
    height, width, _ = rgb.shape
    band = max(8, min(width, height) // 40)
    border = np.zeros((height, width), dtype=bool)
    border[:band, :] = True
    border[-band:, :] = True
    border[:, :band] = True
    border[:, -band:] = True

    red = rgb[:, :, 0].astype(np.int16)
    green = rgb[:, :, 1].astype(np.int16)
    blue = rgb[:, :, 2].astype(np.int16)
    magenta = (
        (red >= 100)
        & (blue >= 100)
        & ((np.minimum(red, blue) - green) >= 30)
    )
    samples = rgb[border & magenta]
    if samples.shape[0] < 64:
        raise ChromaKeyError(
            "could not find enough near-magenta pixels on the image border"
        )
    return np.median(samples, axis=0).astype(np.float32), int(samples.shape[0])


def _magenta_score(rgb: np.ndarray, key: np.ndarray) -> np.ndarray:
    values = rgb.astype(np.float32)
    red, green, blue = (values[:, :, index] for index in range(3))
    distance = np.linalg.norm((values - key) / 255.0, axis=2)
    key_similarity = np.clip(1.0 - distance / 0.75, 0.0, 1.0)
    magenta_dominance = np.clip((np.minimum(red, blue) - green) / 120.0, 0.0, 1.0)
    red_blue_balance = np.clip(1.0 - np.abs(red - blue) / 255.0, 0.0, 1.0)
    return 0.55 * key_similarity + 0.30 * magenta_dominance + 0.15 * red_blue_balance


def _smoothstep(value: np.ndarray) -> np.ndarray:
    return value * value * (3.0 - 2.0 * value)


def _propagate_edge_colors(
    rgb: np.ndarray,
    chroma_alpha: np.ndarray,
    score: np.ndarray,
    spill_threshold: float,
) -> tuple[np.ndarray, int, np.ndarray, int]:
    output = rgb.astype(np.float32)
    values = rgb.astype(np.int16)
    magenta_excess = (
        np.minimum(values[:, :, 0], values[:, :, 2]) - values[:, :, 1]
    )
    visible = chroma_alpha > 0.02
    spill = visible & (score >= spill_threshold) & (magenta_excess >= 12)
    partial = visible & (chroma_alpha < 0.98)
    pending = partial | spill
    known = visible & ~pending
    propagated = 0

    for _ in range(64):
        if not np.any(pending):
            break
        color_sum = np.zeros_like(output)
        neighbor_count = np.zeros(chroma_alpha.shape, dtype=np.float32)
        for delta_y, delta_x in (
            (-1, -1),
            (-1, 0),
            (-1, 1),
            (0, -1),
            (0, 1),
            (1, -1),
            (1, 0),
            (1, 1),
        ):
            shifted_known = np.roll(known, (delta_y, delta_x), axis=(0, 1))
            shifted_color = np.roll(output, (delta_y, delta_x), axis=(0, 1))
            if delta_y > 0:
                shifted_known[:delta_y, :] = False
            elif delta_y < 0:
                shifted_known[delta_y:, :] = False
            if delta_x > 0:
                shifted_known[:, :delta_x] = False
            elif delta_x < 0:
                shifted_known[:, delta_x:] = False
            color_sum += shifted_color * shifted_known[:, :, np.newaxis]
            neighbor_count += shifted_known

        fillable = pending & (neighbor_count > 0)
        if not np.any(fillable):
            break
        output[fillable] = color_sum[fillable] / neighbor_count[fillable, np.newaxis]
        known[fillable] = True
        pending[fillable] = False
        propagated += int(np.count_nonzero(fillable))

    return (
        output,
        propagated,
        pending,
        int(np.count_nonzero(spill)),
    )


def process_chroma_key(
    source: Path,
    output: Path,
    *,
    soft_threshold: float,
    hard_threshold: float,
    spill_threshold: float,
    fade_start_x: int | None,
    max_visible_x: int | None,
) -> dict[str, object]:
    if not 0.0 <= soft_threshold < hard_threshold <= 1.0:
        raise ChromaKeyError("thresholds must satisfy 0 <= soft < hard <= 1")
    if not 0.0 <= spill_threshold <= 1.0:
        raise ChromaKeyError("spill threshold must satisfy 0 <= spill <= 1")
    if not source.is_file():
        raise ChromaKeyError(f"source image not found: {source}")

    with Image.open(source) as opened:
        opened.load()
        rgba = np.asarray(opened.convert("RGBA"), dtype=np.uint8).copy()

    height, width, _ = rgba.shape
    if max_visible_x is not None:
        if max_visible_x <= 0 or max_visible_x > width:
            raise ChromaKeyError("--max-visible-x must be inside the image width")
        if fade_start_x is None:
            fade_start_x = max_visible_x
        if fade_start_x < 0 or fade_start_x > max_visible_x:
            raise ChromaKeyError("--fade-start-x must be between 0 and max-visible-x")
    elif fade_start_x is not None:
        raise ChromaKeyError("--fade-start-x requires --max-visible-x")

    rgb = rgba[:, :, :3]
    existing_alpha = rgba[:, :, 3].astype(np.float32) / 255.0
    key, border_samples = _estimate_key(rgb)
    score = _magenta_score(rgb, key)
    transition = np.clip(
        (score - soft_threshold) / (hard_threshold - soft_threshold), 0.0, 1.0
    )
    chroma_alpha = existing_alpha * (1.0 - _smoothstep(transition))
    alpha = chroma_alpha.copy()

    right_fade_pixels = 0
    if max_visible_x is not None and fade_start_x is not None:
        fade = np.ones(width, dtype=np.float32)
        if max_visible_x > fade_start_x:
            columns = np.arange(width, dtype=np.float32)
            between = (columns >= fade_start_x) & (columns < max_visible_x)
            fade[between] = (max_visible_x - columns[between]) / (
                max_visible_x - fade_start_x
            )
        fade[max_visible_x:] = 0.0
        before = alpha.copy()
        alpha *= fade[np.newaxis, :]
        right_fade_pixels = int(np.count_nonzero((before > 0.02) & (alpha < before)))

    (
        output_rgb,
        propagated_pixels,
        unresolved_mask,
        source_spill_pixels,
    ) = (
        _propagate_edge_colors(rgb, chroma_alpha, score, spill_threshold)
    )
    unresolved_limit = max(64, int(width * height * 0.0005))
    unresolved_count = int(np.count_nonzero(unresolved_mask))
    discarded_unresolved_pixels = 0
    if unresolved_count <= unresolved_limit:
        alpha[unresolved_mask] = 0.0
        discarded_unresolved_pixels = unresolved_count
        unresolved_partial_pixels = 0
    else:
        unresolved_partial_pixels = unresolved_count

    transparent = alpha <= 0.02
    output_rgb[transparent] = 0.0
    output_alpha = np.where(transparent, 0, np.rint(alpha * 255.0)).astype(np.uint8)
    result_array = np.dstack(
        (np.rint(output_rgb).astype(np.uint8), output_alpha)
    )

    residual_rgb = result_array[:, :, :3]
    residual_score = _magenta_score(residual_rgb, key)
    visible = result_array[:, :, 3] > 16
    residual_values = residual_rgb.astype(np.int16)
    residual_excess = (
        np.minimum(residual_values[:, :, 0], residual_values[:, :, 2])
        - residual_values[:, :, 1]
    )
    residual_mask = (
        visible
        & (residual_score >= spill_threshold)
        & (residual_excess >= 12)
    )
    residual_magenta = int(np.count_nonzero(residual_mask))
    discarded_residual_pixels = 0
    if 0 < residual_magenta <= unresolved_limit:
        result_array[residual_mask] = 0
        discarded_residual_pixels = residual_magenta
        residual_magenta = 0

    output.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.NamedTemporaryFile(
        delete=False, dir=output.parent, suffix=".png"
    ) as handle:
        temporary_path = Path(handle.name)
    try:
        Image.fromarray(result_array, mode="RGBA").save(
            temporary_path, format="PNG", optimize=True
        )
        temporary_path.replace(output)
    finally:
        if temporary_path.exists():
            temporary_path.unlink()

    return {
        "ok": residual_magenta == 0 and unresolved_partial_pixels == 0,
        "source": str(source),
        "path": str(output),
        "width": width,
        "height": height,
        "estimated_key_rgb": [int(round(value)) for value in key],
        "border_key_samples": border_samples,
        "soft_threshold": soft_threshold,
        "hard_threshold": hard_threshold,
        "spill_threshold": spill_threshold,
        "transparent_pixels": int(np.count_nonzero(output_alpha == 0)),
        "partial_alpha_pixels": int(
            np.count_nonzero((output_alpha > 0) & (output_alpha < 255))
        ),
        "opaque_pixels": int(np.count_nonzero(output_alpha == 255)),
        "right_fade_pixels": right_fade_pixels,
        "edge_color_propagated_pixels": propagated_pixels,
        "source_spill_pixels": source_spill_pixels,
        "unresolved_partial_pixels": unresolved_partial_pixels,
        "discarded_unresolved_pixels": discarded_unresolved_pixels,
        "discarded_residual_pixels": discarded_residual_pixels,
        "unresolved_discard_limit": unresolved_limit,
        "fade_start_x": fade_start_x,
        "max_visible_x": max_visible_x,
        "residual_magenta_pixels": residual_magenta,
        "bytes": output.stat().st_size,
    }


def _write_json_atomic(path: Path, payload: dict[str, object]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.NamedTemporaryFile(
        mode="w",
        encoding="utf-8",
        delete=False,
        dir=path.parent,
        suffix=".json",
    ) as handle:
        json.dump(payload, handle, ensure_ascii=False, indent=2)
        handle.write("\n")
        temporary_path = Path(handle.name)
    try:
        temporary_path.replace(path)
    finally:
        if temporary_path.exists():
            temporary_path.unlink()


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--source", required=True)
    parser.add_argument("--out", required=True)
    parser.add_argument("--report", required=True)
    parser.add_argument("--soft-threshold", type=float, default=0.45)
    parser.add_argument("--hard-threshold", type=float, default=0.70)
    parser.add_argument("--spill-threshold", type=float, default=0.18)
    parser.add_argument("--fade-start-x", type=int, default=None)
    parser.add_argument("--max-visible-x", type=int, default=None)
    args = parser.parse_args()

    try:
        result = process_chroma_key(
            Path(args.source),
            Path(args.out),
            soft_threshold=args.soft_threshold,
            hard_threshold=args.hard_threshold,
            spill_threshold=args.spill_threshold,
            fade_start_x=args.fade_start_x,
            max_visible_x=args.max_visible_x,
        )
        _write_json_atomic(Path(args.report), result)
    except Exception as exc:
        print(json.dumps({"ok": False, "error": str(exc)}))
        return 1
    print(json.dumps(result))
    return 0 if result["ok"] else 2


if __name__ == "__main__":
    sys.exit(main())
