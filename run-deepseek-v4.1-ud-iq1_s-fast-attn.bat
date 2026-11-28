@echo off
chcp 65001 >nul
title Strata Server: DeepSeek-V4.1-Flash [FAST_ATTN TEST] (UD-IQ1_S, 3x GPU, Tensor Core WMMA)
setlocal

rem Use UTF-8 for Python
set "PYTHONUTF8=1"
set "PYTHONNOUSERSITE=1"

rem Enforce proper GPU device ordering:
rem PCI Bus 1: RTX 4060 Ti (16 GB) -> mapped to CUDA 0 (PRIMARY / MAIN GPU)
rem PCI Bus 0: RTX 3060 (12 GB)    -> mapped to CUDA 1
rem PCI Bus 2: Tesla V100 (16 GB)   -> mapped to CUDA 2 (sm_70 custom build)
set "CUDA_DEVICE_ORDER=PCI_BUS_ID"
set "CUDA_VISIBLE_DEVICES=1,0,2"

rem Experimental speedups for long-context prefill:
rem DS4_FAST_ATTN=1 enables Tensor Core WMMA sparse attention kernels instead of scalar CUDA kernels
set "DS4_FAST_ATTN=1"
rem DS4_RING_MB=link auto-tunes PCIe buffer sizing to the detected link bandwidth
set "DS4_RING_MB=link"

rem Context reuse & prefix caching:
set "STRATA_DS4_SLOT_KEEP=1"
set "STRATA_DS4_SLOT_GB=10"
set "STRATA_DS4_PREFIX_KEEP=4"
set "STRATA_DS4_PREFIX_GB=4"

set "STRATA_PYTHON=%LOCALAPPDATA%\Strata\terminal\current\python\python.exe"
if not exist "%STRATA_PYTHON%" (
    set "STRATA_PYTHON=python"
)
set "STRATA_SERVER=H:\Strata\serve\server.py"
set "STRATA_CONFIG=H:\Strata\strata-deepseek-v4.1-flash-ud-iq1_s-fast-attn.json"

echo =====================================================================
echo  Strata Server: DeepSeek-V4.1-Flash [TEST: DS4_FAST_ATTN = 1]
echo  [3x GPU: RTX 4060 Ti (Main) + RTX 3060 + Tesla V100 (sm_70 CUDA12)]
echo =====================================================================
echo  - Model Shards: H:\LLM-model\unsloth-DeepSeek-V4.1-Flash-1017-GGUF\UD-IQ1_S
echo  - Projector:    H:\LLM-model\unsloth-DeepSeek-V4.1-Flash-1017-GGUF\mmproj-BF16.gguf
echo  - Pack & Engram: H:\LLM-model\unsloth-DeepSeek-V4.1-Flash-1017-GGUF\UD-IQ1_S\maya-ds4
echo  - Engine:       H:\Strata\engine-dsv41\custom-cuda12-sm70\strata-dsv41.exe
echo  - Context:      262144 (256K tokens)
echo  - Primary GPU:  RTX 4060 Ti 16GB (CUDA 0)
echo  - Helper GPUs:  RTX 3060 12GB (CUDA 1) + Tesla V100 16GB (CUDA 2)
echo  - Total VRAM:   44 GB
echo  - DSpark:       Disabled (--dspark none)
echo  - Fast Attn:    ENABLED (DS4_FAST_ATTN=1, Tensor Core WMMA sparse attention)
echo  - PCIe Staging: Link-probed (DS4_RING_MB=link)
echo  - Endpoints:    http://127.0.0.1:8080 (Web UI)
echo                  http://127.0.0.1:8080/v1 (OpenAI-compatible API)
echo =====================================================================
echo.
echo Starting DeepSeek Engine with Fast Attention (WMMA)...
echo.

cd /d "H:\Strata"
"%STRATA_PYTHON%" "%STRATA_SERVER%" --engine strata --config "%STRATA_CONFIG%" --port 8080 --open

if errorlevel 1 (
    echo.
    echo [ERROR] Strata server stopped or crashed with error code %errorlevel%.
    echo Check log file: H:\Strata\strata-deepseek-v4.1-flash-ud-iq1_s-fast-attn.log
    echo.
)

pause
