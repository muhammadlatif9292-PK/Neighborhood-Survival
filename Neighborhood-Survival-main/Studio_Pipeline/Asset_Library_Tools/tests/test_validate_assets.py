import json
import pathlib
import struct
import sys
import tempfile
import unittest
import wave
import zlib

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[1]))
import validate_assets  # noqa: E402


def build_minimal_glb(dims_min: list[float], dims_max: list[float], extra_tex_uri: str | None = None) -> bytes:
    gltf = {
        "asset": {"version": "2.0"},
        "meshes": [{"primitives": [{"attributes": {"POSITION": 0}}]}],
        "accessors": [{"componentType": 5126, "count": 3, "type": "VEC3", "min": dims_min, "max": dims_max}],
        "materials": [{"name": "Mat0"}],
        "animations": [{"name": "Idle"}],
    }
    if extra_tex_uri:
        gltf["images"] = [{"uri": extra_tex_uri}]
    json_bytes = json.dumps(gltf).encode("utf-8")
    while len(json_bytes) % 4 != 0:
        json_bytes += b" "
    header = struct.pack("<4sII", b"glTF", 2, 12 + 8 + len(json_bytes))
    chunk = struct.pack("<II", len(json_bytes), 0x4E4F534A) + json_bytes
    return header + chunk


def build_minimal_png(w: int, h: int, color_type: int = 2) -> bytes:
    ihdr_data = struct.pack(">IIBBBBB", w, h, 8, color_type, 0, 0, 0)
    def make_chunk(tag: bytes, data: bytes) -> bytes:
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)
    return b"\x89PNG\r\n\x1a\n" + make_chunk(b"IHDR", ihdr_data) + make_chunk(b"IEND", b"")


def build_minimal_wav(path: pathlib.Path, rate: int = 48000) -> None:
    with wave.open(str(path), "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(rate)
        wf.writeframes(b"\x00\x00" * 480)


class AssetValidatorTests(unittest.TestCase):
    def test_glb_inspect_scale_and_missing_texture(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            tdir = pathlib.Path(tmp)
            ok_glb = tdir / "hero.glb"
            ok_glb.write_bytes(build_minimal_glb([-0.3, 0.0, -0.3], [0.3, 1.75, 0.2]))
            res_ok = validate_assets.inspect_glb(ok_glb, is_humanoid=True)
            self.assertTrue(res_ok["valid"])
            self.assertEqual(res_ok["dimensions_m"], [0.6, 1.75, 0.5])
            self.assertEqual(res_ok["animations"], ["Idle"])

            bad_glb = tdir / "broken.glb"
            bad_glb.write_bytes(build_minimal_glb([0.0, 0.0, 0.0], [1.0, 1.0, 1.0], extra_tex_uri="missing.png"))
            res_bad = validate_assets.inspect_glb(bad_glb)
            self.assertFalse(res_bad["valid"])
            self.assertTrue(any("missing.png" in i for i in res_bad["issues"]))

    def test_png_and_wav_inspection(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            tdir = pathlib.Path(tmp)
            p_ok = tdir / "albedo.png"
            p_ok.write_bytes(build_minimal_png(512, 512, color_type=2))
            self.assertTrue(validate_assets.inspect_png(p_ok)["valid"])

            p_big = tdir / "oversize.png"
            p_big.write_bytes(build_minimal_png(2048, 2048, color_type=6))
            r_big = validate_assets.inspect_png(p_big)
            self.assertTrue(r_big["valid"])
            self.assertTrue(r_big["has_alpha"])
            self.assertGreaterEqual(len(r_big["warnings"]), 2)

            wav_p = tdir / "footstep.wav"
            build_minimal_wav(wav_p, 48000)
            r_wav = validate_assets.inspect_wav(wav_p)
            self.assertTrue(r_wav["valid"])
            self.assertEqual(r_wav["sample_rate_hz"], 48000)

    def test_manifest_gate_requires_evidence_on_cc0(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            csv_p = pathlib.Path(tmp) / "manifest.csv"
            csv_p.write_text(
                "asset_id,rights_status,license_evidence_path\n"
                "AST-0002,CC0_VERIFIED,\n",
                encoding="utf-8",
            )
            res = validate_assets.validate_manifest(csv_p, pathlib.Path(tmp))
            self.assertFalse(res["valid"])


if __name__ == "__main__":
    unittest.main()
