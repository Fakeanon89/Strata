# Strata: 3x GPU Custom Configuration & Optimization Guide

This repository contains custom multi-GPU configurations, launch scripts, and custom CUDA 12 build configurations for running ultra-large language models (including **DeepSeek-V4.1-Flash 544B MoE** and **Qwen3.8-Flash-Next**) across a heterogeneous 3-GPU workstation.

---

## Hardware Setup

* **CPU:** AMD Ryzen 5 5600X (6 Cores / 12 Threads, Zen 3)
* **RAM:** 128 GB DDR4-3600 CL18 (4x32 GB Kingston FURY Beast)
* **Motherboard:** ASUS ROG STRIX X570-F GAMING
* **GPUs (44 GB Total VRAM):**
  * **PCI Bus 0A:00.0 (CUDA 0 / Main):** NVIDIA GeForce RTX 4060 Ti 16 GB (PCIe 4.0 x8 ~ 13.5 GB/s link)
  * **PCI Bus 05:00.0 (CUDA 1):** NVIDIA GeForce RTX 3060 12 GB (PCIe 4.0 x4 ~ 6.4 GB/s link)
  * **PCI Bus 0B:00.0 (CUDA 2):** NVIDIA Tesla V100-SXM2 16 GB (PCIe 3.0 x8 ~ 6.7 GB/s link, Compute Capability `sm_70`)

---

## Key Configurations & Launch Scripts

### 1. DeepSeek-V4.1-Flash (544B MoE, UD-IQ1_S)
* **Launch Script:** `run-deepseek-v4.1-ud-iq1_s.bat`
* **Experimental Fast Attention:** `run-deepseek-v4.1-ud-iq1_s-fast-attn.bat`
* **JSON Configs:**
  * `strata-deepseek-v4.1-flash-ud-iq1_s.json`
  * `strata-deepseek-v4.1-flash-ud-iq1_s-fast-attn.json`
* **Architecture Mapping:**
  * Uses `CUDA_DEVICE_ORDER=PCI_BUS_ID` and `CUDA_VISIBLE_DEVICES=1,0,2` to map RTX 4060 Ti as CUDA 0.
  * Engine order `--gpus 1,2,0` places the Output Head on RTX 4060 Ti (utilizing its 13.5 GB/s PCIe link).
  * `DS4_RING_MB=link` dynamically sizes PCIe transfer buffers (allocating 44 slots / 383 MB for CUDA 0).
  * Layer distribution:
    * Tesla V100: Layers [0, 14] (1710 experts in VRAM)
    * RTX 3060: Layers [15, 27] (1034 experts in VRAM)
    * RTX 4060 Ti: Layers [28, 39] + Head (1345 experts in VRAM)
    * Remaining 11,274 experts computed in parallel via CPU lane from 128 GB DDR4.
  * **Performance Reached:** ~342 tok/s prefill on 72k context, ~12 tok/s decode.

### 2. Qwen3.8-Flash-Next (Unsloth UD-IQ4_XS)
* **Launch Script:** `run-unsloth-ud-iq4_xs.bat`
* **Interactive TUI:** `launch-terminal-tui.bat`
* **JSON Config:** `strata-unsloth-ud-iq4_xs.json`
* **GPU Roles:** RTX 4060 Ti (Main), RTX 3060 (Helper), Tesla V100 (Helper).

### 3. Archived Setups
All previous experimental variants and iteration snapshots are preserved in `configs-archive/`.

---

## Building `strata-dsv41.exe` for Tesla V100 (`sm_70`)

Official releases of `strata-dsv41` target CUDA 13 / modern architectures. To support Tesla V100 alongside Ampere and Ada Lovelace, the engine must be compiled for compute capabilities 70, 86, and 89 under CUDA 12:

```bat
call build-strata-dsv41-sm70.bat
```

Or manually:
```cmd
cmake -B build-dsv41-sm70 -G Ninja -DSTRATA_BUILD_DSV41=ON -DCMAKE_CUDA_ARCHITECTURES="70-real;86-real;89-real" -DCMAKE_BUILD_TYPE=Release
ninja -C build-dsv41-sm70 strata-dsv41
```
The output binary is placed in `engine-dsv41\custom-cuda12-sm70\strata-dsv41.exe`.

---

## Ported `project-maya` (`v1.2.1`) DeepSeek-V4.1 Patches

* **`take_table_input` (`src/dsv41/ds4_cache_swap.hpp`, `src/dsv41/ds4_model.cu`):** Lockless 4-slot ring (`kTabIn = 4`) + per-slot `tab_ev` events on non-head GPUs in `tick_flush()`, eliminating multi-GPU `cudaStreamSynchronize` host stalls.
* **`DS4_SKIP_UNPICKED_ROWS=1536` + `spec_k` (`src/dsv41/ds4_model.cu`):** CUDA default raised from `0` to `1536` rows so small/medium chunks stream only picked experts, with shallow-ring lookahead (`DS4_SPEC_HEAD`).
* **Vectorized AVX2/F16C `IQ1_S` CPU-lane kernel (`src/kernels/cpu/iq_avx2.cpp`, `src/dsv41/ds4_gg_cpu.cpp`):** 16-block vectorized `iq1s_rows_avx2` (no `_pdep`), bit-identical to `ggml-cpu` and auto-benchmarked at load (`x1.46` at 1 token, `x2.48` at 4 tokens on Ryzen 5 5600X).
