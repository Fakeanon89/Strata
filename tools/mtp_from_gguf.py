"""tools/mtp_from_gguf.py - build Strata MTP runtime files (`rt/`) from a standalone GGUF MTP file (e.g. Unsloth mtp-Qwen3.8-Flash-Next-Q8_0.gguf).

Writes `experts.bin` (512 Q2_0 blobs via `mtp_pack.q2_0` + `mtp_rt.blob_of`), `dense.bin`, and `dense.txt` matching `src/core/mtp.cpp`.
"""
from __future__ import annotations

import argparse
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
from _paths import gguf_lib  # noqa: E402
from mtp_pack import dequant, q2_0  # noqa: E402
from mtp_rt import NE, H, FF, blob_of  # noqa: E402

gguf = gguf_lib()

# Mapping: dense.txt name -> (gguf tensor name, target kind)
DENSE_SPEC: list[tuple[str, str, str]] = [
    ("pre_fc_norm_embedding.weight", "blk.48.nextn.enorm.weight", "f32"),
    ("pre_fc_norm_hidden.weight", "blk.48.nextn.hnorm.weight", "f32"),
    ("self_attn.q_proj.weight", "blk.48.attn_q.weight", "q8_0"),
    ("self_attn.k_proj.weight", "blk.48.attn_k.weight", "q8_0"),
    ("self_attn.v_proj.weight", "blk.48.attn_v.weight", "q8_0"),
    ("self_attn.o_proj.weight", "blk.48.attn_output.weight", "q8_0"),
    ("self_attn.q_norm.weight", "blk.48.attn_q_norm.weight", "f32"),
    ("self_attn.k_norm.weight", "blk.48.attn_k_norm.weight", "f32"),
    ("mlp.gate.weight", "blk.48.ffn_gate_inp.weight", "bf16"),
    ("mlp.shared_expert_gate.weight", "blk.48.ffn_gate_inp_shexp.weight", "bf16"),
    ("mlp.shared_expert.gate_proj.weight", "blk.48.ffn_gate_shexp.weight", "q8_0"),
    ("mlp.shared_expert.up_proj.weight", "blk.48.ffn_up_shexp.weight", "q8_0"),
    ("mlp.shared_expert.down_proj.weight", "blk.48.ffn_down_shexp.weight", "q8_0"),
    ("attn_hyper_connection.hc_norm.weight", "blk.48.hc_attn_norm.weight", "f32"),
    ("attn_hyper_connection.input_mix_weight_down.weight", "blk.48.hc_attn_down.weight", "bf16"),
    ("attn_hyper_connection.input_mix_weight_up.weight", "blk.48.hc_attn_up.weight", "bf16"),
    ("attn_hyper_connection.block_inject_weight.weight", "blk.48.hc_attn_inject.weight", "bf16"),
    ("mlp_hyper_connection.hc_norm.weight", "blk.48.hc_ffn_norm.weight", "f32"),
    ("mlp_hyper_connection.input_mix_weight_down.weight", "blk.48.hc_ffn_down.weight", "bf16"),
    ("mlp_hyper_connection.input_mix_weight_up.weight", "blk.48.hc_ffn_up.weight", "bf16"),
    ("mlp_hyper_connection.block_inject_weight.weight", "blk.48.hc_ffn_inject.weight", "bf16"),
    ("hyper_connection_mixer.hc_norm.weight", "blk.48.nextn.hc_head_norm.weight", "f32"),
    ("hyper_connection_mixer.input_mix_weight_down.weight", "blk.48.nextn.hc_head_down.weight", "bf16"),
    ("hyper_connection_mixer.input_mix_weight_up.weight", "blk.48.nextn.hc_head_up.weight", "bf16"),
]


def _f32_to_bf16_u16(x: np.ndarray) -> np.ndarray:
    u32 = np.ascontiguousarray(x, dtype=np.float32).view(np.uint32)
    return ((u32 + np.uint32(0x7FFF) + ((u32 >> 16) & np.uint32(1))) >> 16).astype(np.uint16)


def _tensor_as_f32(t) -> np.ndarray:
    tt = int(t.tensor_type)
    arr = np.asarray(t.data)
    if tt == 0:
        return arr.astype(np.float32)
    cols, rows = (int(t.shape[0]), int(t.shape[1])) if len(t.shape) == 2 else (int(t.shape[0]), 1)
    if tt == 8:
        out = dequant("q8_0", arr.reshape(-1), rows * cols)
        return out.reshape(rows, cols) if len(t.shape) == 2 else out
    if tt == 30:
        u16 = arr.view(np.uint16) if arr.dtype != np.uint16 else arr
        return (u16.astype(np.uint32) << 16).view(np.float32)
    raise ValueError(f"unsupported tensor type {tt} for {t.name}")


def _write_experts(tens: dict, out: Path) -> None:
    gate = tens["blk.48.ffn_gate_exps.weight"]
    up = tens["blk.48.ffn_up_exps.weight"]
    dn = tens["blk.48.ffn_down_exps.weight"]
    assert tuple(int(x) for x in gate.shape) == (H, FF, NE)
    assert tuple(int(x) for x in up.shape) == (H, FF, NE)
    assert tuple(int(x) for x in dn.shape) == (FF, H, NE)
    g_arr = np.asarray(gate.data)
    u_arr = np.asarray(up.data)
    d_arr = np.asarray(dn.data)
    with open(out / "experts.bin", "wb") as f:
        for e in range(NE):
            gf = dequant("q8_0", g_arr[e].reshape(-1), FF * H).reshape(FF, H)
            uf = dequant("q8_0", u_arr[e].reshape(-1), FF * H).reshape(FF, H)
            df = dequant("q8_0", d_arr[e].reshape(-1), H * FF).reshape(H, FF)
            gu_q2 = np.vstack([q2_0(gf).reshape(FF, H // 64 * 18), q2_0(uf).reshape(FF, H // 64 * 18)])
            dn_q2 = q2_0(df).reshape(H, FF // 64 * 18)
            f.write(blob_of(gu_q2, dn_q2))
            if (e + 1) % 128 == 0:
                print(f"  experts: {e + 1}/{NE}", flush=True)


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--gguf", required=True)
    ap.add_argument("--out", required=True)
    ap.add_argument("--dense-only", action="store_true", help="skip regenerating experts.bin if already present")
    ap.add_argument("--shift-nextn-norms", action="store_true", help="add +1.0 to enorm/hnorm (testing raw vs +1)")
    a = ap.parse_args()

    out = Path(a.out)
    out.mkdir(parents=True, exist_ok=True)
    r = gguf.GGUFReader(a.gguf)
    tens = {t.name: t for t in r.tensors}

    if not a.dense_only or not (out / "experts.bin").exists():
        _write_experts(tens, out)

    eh = tens["blk.48.nextn.eh_proj.weight"]
    assert tuple(int(x) for x in eh.shape) == (2 * H, H) and int(eh.tensor_type) == 8
    eh_bytes = np.asarray(eh.data)
    half_row_bytes = (H // 32) * 34
    assert eh_bytes.shape == (H, 2 * half_row_bytes)

    items: list[tuple[str, str, int, int, bytes]] = [
        ("fc_embedding.weight", "q8_0", H, H, np.ascontiguousarray(eh_bytes[:, :half_row_bytes]).tobytes()),
        ("fc_hidden.weight", "q8_0", H, H, np.ascontiguousarray(eh_bytes[:, half_row_bytes:]).tobytes()),
    ]
    for short, src_name, kind in DENSE_SPEC:
        t = tens[src_name]
        if kind == "f32":
            arr = _tensor_as_f32(t).reshape(-1)
            if a.shift_nextn_norms and src_name in ("blk.48.nextn.enorm.weight", "blk.48.nextn.hnorm.weight"):
                arr = arr + 1.0
            raw, rows, cols = arr.tobytes(), 1, arr.size
        elif kind == "q8_0":
            assert int(t.tensor_type) == 8 and len(t.shape) == 2
            cols, rows = int(t.shape[0]), int(t.shape[1])
            raw = np.ascontiguousarray(np.asarray(t.data)).tobytes()
            assert len(raw) == rows * (cols // 32) * 34
        elif kind == "bf16":
            arr = _tensor_as_f32(t)
            if arr.ndim == 1:
                arr = arr.reshape(1, -1)
            rows, cols = arr.shape
            raw = _f32_to_bf16_u16(arr).tobytes()
        else:
            raise ValueError(kind)
        items.append((short, kind, rows, cols, raw))

    lines = []
    off = 0
    with open(out / "dense.bin", "wb") as f:
        for short, kind, rows, cols, raw in items:
            pad = (-off) % 256
            f.write(b"\0" * pad)
            off += pad
            f.write(raw)
            lines.append(f"{short} {kind} {rows} {cols} {off} {len(raw)}")
            off += len(raw)
    (out / "dense.txt").write_text("\n".join(lines) + "\n", encoding="utf-8")
    print(f"dense.bin {off} B, {len(lines)} tensors -> {out}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
