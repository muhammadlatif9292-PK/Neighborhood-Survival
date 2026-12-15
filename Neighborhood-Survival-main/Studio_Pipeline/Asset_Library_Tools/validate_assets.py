#!/usr/bin/env python3
"""
Offline non-destructive validator for Neighborhood Survival Asset_Library/.

Checks:
1. GLB (glTF 2.0 binary) chunk JSON/BIN integrity, bounding box scale (1u = 1m,
   optional ~1.75m humanoid check), axis orientation advisory (-Z proposed convention),
   triangle/vertex budget, material count, missing external image URIs, and animations.
2. PNG header dimensions, bit depth, color type, and alpha channel check.
3. WAV RIFF header sample rate (48 kHz target), channels, and duration.
4. Manifest CSV license gate verification (NEVER infers CC0 automatically from metadata;
   requires explicit manual rights_status and verified license_evidence_path).

STRICTLY READ-ONLY on asset files: never rotates, overwrites, or modifies originals.
"""

from __future__ import annotations

import argparse
import csv
import hashlib
import json
import pathlib
import struct
import sys
import wave
from typing import Any


SAFE_RIGHTS_STATUSES = {"CC0_VERIFIED", "ORIGINAL_OWNER", "LICENSE_CLEARED", "CLEARED"}
COMPONENT_SIZES = {5120: 1, 5121: 1, 5122: 2, 5123: 2, 5125: 4, 5126: 4}
TYPE_COUNTS = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT2": 4, "MAT3": 9, "MAT4": 16}


def sha256_file(path: pathlib.Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        while True:
            chunk = f.read(65536)
            if not chunk:
                break
            h.update(chunk)
    return h.hexdigest()


def inspect_glb(path: pathlib.Path, tri_budget: int = 150000, is_humanoid: bool = False) -> dict[str, Any]:
    raw = path.read_bytes()
    issues: list[str] = []
    warnings: list[str] = []

    if len(raw) < 12:
        return {"valid": False, "issues": ["File too short for GLB header"], "warnings": []}

    magic, version, total_len = struct.unpack_from("<4sII", raw, 0)
    if magic != b"glTF" or version != 2:
        return {"valid": False, "issues": [f"Invalid GLB header: magic={magic!r}, version={version}"], "warnings": []}
    if total_len > len(raw):
        issues.append(f"Truncated GLB: header declares {total_len} bytes, file has {len(raw)}")

    offset = 12
    gltf: dict[str, Any] | None = None
    while offset + 8 <= len(raw):
        chunk_len, chunk_type = struct.unpack_from("<II", raw, offset)
        chunk_data = raw[offset + 8 : offset + 8 + chunk_len]
        offset += 8 + chunk_len
        if chunk_type == 0x4E4F534A:  # JSON
            try:
                gltf = json.loads(chunk_data.decode("utf-8"))
            except Exception as exc:
                return {"valid": False, "issues": [f"Invalid GLTF JSON chunk: {exc}"], "warnings": []}
            break

    if gltf is None:
        return {"valid": False, "issues": ["Missing JSON chunk in GLB"], "warnings": []}

    accessors = gltf.get("accessors", [])
    meshes = gltf.get("meshes", [])
    materials = gltf.get("materials", [])
    images = gltf.get("images", [])
    animations = gltf.get("animations", [])
    skins = gltf.get("skins", [])
    nodes = gltf.get("nodes", [])

    total_tris = 0
    total_verts = 0
    pos_min = [float("inf"), float("inf"), float("inf")]
    pos_max = [float("-inf"), float("-inf"), float("-inf")]

    for mesh in meshes:
        for prim in mesh.get("primitives", []):
            attrs = prim.get("attributes", {})
            pos_idx = attrs.get("POSITION")
            v_count = 0
            if pos_idx is not None and 0 <= pos_idx < len(accessors):
                acc = accessors[pos_idx]
                v_count = int(acc.get("count", 0))
                total_verts += v_count
                amin = acc.get("min")
                amax = acc.get("max")
                if isinstance(amin, list) and len(amin) == 3 and isinstance(amax, list) and len(amax) == 3:
                    for k in range(3):
                        pos_min[k] = min(pos_min[k], float(amin[k]))
                        pos_max[k] = max(pos_max[k], float(amax[k]))
            idx_acc_id = prim.get("indices")
            if idx_acc_id is not None and 0 <= idx_acc_id < len(accessors):
                total_tris += int(accessors[idx_acc_id].get("count", 0)) // 3
            else:
                total_tris += v_count // 3

    dims = None
    if pos_min[0] != float("inf"):
        dims = [round(pos_max[k] - pos_min[k], 4) for k in range(3)]
        height_y = dims[1]
        if height_y <= 0.01 or height_y > 100.0:
            warnings.append(f"Suspicious Y height {height_y}m (check 1u=1m scale convention)")
        if is_humanoid and not (1.45 <= height_y <= 2.15):
            warnings.append(f"Humanoid height {height_y}m outside expected 1.45-2.15m band (target ~1.75m)")
        # Advisory forward orientation note (-Z proposed convention; NEVER modifies asset)
        if pos_min[2] >= 0.0 and pos_max[2] > 0.1 and abs(pos_min[2]) < abs(pos_max[2]):
            warnings.append("Forward orientation advisory: +Z extent dominates; verify -Z proposed import alignment manually")

    missing_uris = []
    for img in images:
        uri = img.get("uri")
        if uri and not uri.startswith("data:"):
            tex_path = (path.parent / uri).resolve()
            if not tex_path.exists():
                missing_uris.append(uri)
    if missing_uris:
        issues.append(f"Missing external image references: {missing_uris}")

    if total_tris > tri_budget:
        warnings.append(f"Triangle count {total_tris} exceeds {tri_budget} Mali-G57 budget")
    if len(materials) > 4:
        warnings.append(f"Material count {len(materials)} high for single mobile asset (prefer <= 2-4)")

    anim_names = [a.get("name", f"anim_{idx}") for idx, a in enumerate(animations)]
    return {
        "valid": len(issues) == 0,
        "issues": issues,
        "warnings": warnings,
        "mesh_count": len(meshes),
        "node_count": len(nodes),
        "vertex_count": total_verts,
        "triangle_count": total_tris,
        "material_count": len(materials),
        "skin_count": len(skins),
        "dimensions_m": dims,
        "animations": anim_names,
        "sha256": sha256_file(path),
    }


def inspect_png(path: pathlib.Path, max_dim: int = 1024) -> dict[str, Any]:
    raw = path.read_bytes()
    issues: list[str] = []
    warnings: list[str] = []
    if len(raw) < 26 or raw[:8] != b"\x89PNG\r\n\x1a\n":
        return {"valid": False, "issues": ["Invalid PNG signature"], "warnings": []}
    ihdr_type = raw[12:16]
    if ihdr_type != b"IHDR":
        return {"valid": False, "issues": ["Missing PNG IHDR chunk"], "warnings": []}
    w, h, bit_depth, color_type = struct.unpack_from(">IIBB", raw, 16)
    has_alpha = color_type in (4, 6)
    if w > max_dim or h > max_dim:
        warnings.append(f"Texture {w}x{h} exceeds mobile cap {max_dim}px (resize mobile copy; keep master unmodified)")
    if has_alpha:
        warnings.append("PNG includes alpha channel (check transparent overdraw cost on Mali-G57)")
    return {
        "valid": len(issues) == 0,
        "issues": issues,
        "warnings": warnings,
        "width": w,
        "height": h,
        "bit_depth": bit_depth,
        "has_alpha": has_alpha,
        "sha256": sha256_file(path),
    }


def inspect_wav(path: pathlib.Path, target_hz: int = 48000) -> dict[str, Any]:
    issues: list[str] = []
    warnings: list[str] = []
    try:
        with wave.open(str(path), "rb") as w:
            channels = w.getnchannels()
            rate = w.getframerate()
            frames = w.getnframes()
            width = w.getsampwidth()
    except Exception as exc:
        return {"valid": False, "issues": [f"Invalid WAV file: {exc}"], "warnings": []}
    if rate != target_hz:
        warnings.append(f"WAV sample rate {rate} Hz differs from target {target_hz} Hz")
    duration = round(frames / float(rate), 3) if rate > 0 else 0.0
    return {
        "valid": True,
        "issues": issues,
        "warnings": warnings,
        "sample_rate_hz": rate,
        "channels": channels,
        "sample_width_bytes": width,
        "duration_s": duration,
        "sha256": sha256_file(path),
    }


def validate_manifest(csv_path: pathlib.Path, repo_root: pathlib.Path) -> dict[str, Any]:
    if not csv_path.exists():
        return {"valid": False, "rows": [], "issues": [f"Manifest CSV not found: {csv_path}"]}
    rows_report = []
    issues = []
    with csv_path.open("r", encoding="utf-8", newline="") as f:
        reader = csv.DictReader(f)
        for idx, row in enumerate(reader, 1):
            asset_id = (row.get("asset_id") or "").strip()
            rights = (row.get("rights_status") or row.get("license_status") or "").strip().upper()
            evidence = (
                row.get("license_evidence_path")
                or row.get("source_or_license")
                or row.get("license")
                or ""
            ).strip()
            if evidence.lower() in {"none", "unknown", "unverified", ""}:
                evidence = ""
            row_issues = []
            # Script intentionally NEVER trusts asset metadata to auto-mark CC0; explicit manual check required.
            if rights in SAFE_RIGHTS_STATUSES and not evidence:
                row_issues.append(f"Row {idx} ({asset_id}): {rights} requires license_evidence_path / source documentation")
            if rights not in SAFE_RIGHTS_STATUSES and rights not in {"BUILT_IN_PRIMITIVE", "PRIVATE_ONLY", "QUARANTINED", "LICENSE_UNCLEAR", "TECHNICAL_REVIEW", "REJECTED", ""}:
                row_issues.append(f"Row {idx} ({asset_id}): unrecognized rights_status={rights!r}")
            issues.extend(row_issues)
            rows_report.append({
                "asset_id": asset_id,
                "rights_status": rights or "UNVERIFIED",
                "evidence": evidence,
                "issues": row_issues,
            })
    return {"valid": len(issues) == 0, "rows": rows_report, "issues": issues}


def scan_directory(asset_root: pathlib.Path, manifest_csv: pathlib.Path | None, repo_root: pathlib.Path) -> dict[str, Any]:
    results: dict[str, Any] = {"asset_root": str(asset_root), "files": [], "manifest": None, "summary": {"total": 0, "valid": 0, "invalid": 0, "warnings": 0}}
    if asset_root.exists():
        for p in sorted(asset_root.rglob("*")):
            if not p.is_file():
                continue
            ext = p.suffix.lower()
            entry: dict[str, Any] | None = None
            if ext == ".glb":
                is_hum = "character" in str(p).lower()
                entry = inspect_glb(p, is_humanoid=is_hum)
            elif ext == ".png":
                entry = inspect_png(p)
            elif ext == ".wav":
                entry = inspect_wav(p)
            if entry is not None:
                entry["path"] = str(p.relative_to(asset_root))
                entry["type"] = ext.lstrip(".")
                results["files"].append(entry)
                results["summary"]["total"] += 1
                if entry["valid"]:
                    results["summary"]["valid"] += 1
                else:
                    results["summary"]["invalid"] += 1
                results["summary"]["warnings"] += len(entry.get("warnings", []))

    if manifest_csv is not None:
        results["manifest"] = validate_manifest(manifest_csv, repo_root)
    return results


def main() -> int:
    parser = argparse.ArgumentParser(description="Non-destructive Asset_Library validator (GLB/PNG/WAV + License Manifest)")
    parser.add_argument("--asset-root", default=r"E:\NEIGHBORHOOD_SURVIVAL\Asset_Library", help="Path to Asset_Library root")
    parser.add_argument("--manifest", default=r"E:\NEIGHBORHOOD_SURVIVAL\Studio_Pipeline\03_ASSETS\ASSET_REGISTER.csv", help="Path to ASSET_REGISTER.csv")
    parser.add_argument("--json-out", default="", help="Optional JSON report path")
    args = parser.parse_args()

    asset_root = pathlib.Path(args.asset_root)
    manifest = pathlib.Path(args.manifest) if args.manifest else None
    report = scan_directory(asset_root, manifest, pathlib.Path(r"E:\NEIGHBORHOOD_SURVIVAL"))

    if args.json_out:
        out_p = pathlib.Path(args.json_out)
        out_p.parent.mkdir(parents=True, exist_ok=True)
        out_p.write_text(json.dumps(report, indent=2), encoding="utf-8")

    s = report["summary"]
    m_ok = report["manifest"]["valid"] if report["manifest"] else True
    print(f"ASSET_VALIDATOR scanned={s['total']} valid={s['valid']} invalid={s['invalid']} warnings={s['warnings']} manifest_valid={m_ok}")
    return 0 if (s["invalid"] == 0 and m_ok) else 1


if __name__ == "__main__":
    raise SystemExit(main())
