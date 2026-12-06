# Strata_for_Q3.8FN (`qwen-custom`)

Dedicated Strata build for **Qwen3.8-Flash-Next** (`qwen4exp`) and future **Qwen 4** models on a heterogeneous 3-GPU workstation (`RTX 4060 Ti 16 GB` + `RTX 3060 12 GB` + `Tesla V100-SXM2 16 GB sm_70`, Ryzen 5 5600X, 128 GB RAM), kept separate from `H:\Strata` (`dsv41-custom` for DeepSeek-V4.1).

## Ported / Custom Optimizations (`qwen-custom` on `origin/main` `209be8e61`)

1. **`STRATA_EXPERIMENTAL_SM60=ON` (`sm_70;sm_86;sm_89`):** Enables Volta `sm_70` `mma.m8n8k4` FlashAttention, QSA decode attention, V100 MMVQ tile tables, `fused_gr` fast norm, and `iq_kernels` down_ws alongside Ampere/Ada.
2. **B6 Multi-Row MMVQ Default on CUDA (`src/kernels/cuda/native_mmvq.cu`):** Enables `STRATA_B6_MMVQ_ROWS=2` by default on CUDA (`Q4_K`, `Q5_K`, `Q6_K`, `IQ4_XS`) for multi-column verification speedups (ported from `PolyStrata`).
3. **Fused QSA Gate + Q8_1 Quantization (`native_qsa_gate_apply_q8_1`, `src/core/verify.cpp`):** Fuses `attn * sigmoid(gate)` directly with `Q8_1` activation quantization in a single kernel (`STRATA_QSA_GFUSE=0` to disable).

## Build & Launch

* Build: `call build-strata-sm70.bat` (outputs `engine\custom-cuda12-sm70\strata.exe`)
* Launch (`UD-IQ4_XS`): `run-qwen3.8-flash-next-ud-iq4_xs.bat` (uses `strata-qwen3.8-flash-next-ud-iq4_xs.json`)
* Launch (`UD-Q4_K_XL` + Q8 Engram + Q8->rt MTP + BF16 Vision): `run-qwen3.8-flash-next-ud-q4_k_xl.bat` (uses `strata-qwen3.8-flash-next-ud-q4_k_xl.json`)
* Helper: `tools/mtp_from_gguf.py` — converts standalone `mtp-Qwen3.8-Flash-Next-Q8_0.gguf` (`blk.48.*`) into Strata's `rt/` runtime format (`experts.bin` + `dense.bin` + `dense.txt`).
