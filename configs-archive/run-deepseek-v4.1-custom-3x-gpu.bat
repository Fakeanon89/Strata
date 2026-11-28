@echo off
chcp 65001 >nul
title Strata Server: DeepSeek-V4.1-Flash (3x GPU: RTX 3060 + RTX 4060 Ti + Tesla V100)
setlocal

rem Use UTF-8 for Python
set "PYTHONUTF8=1"
set "PYTHONNOUSERSITE=1"

rem Enforce proper GPU device ordering:
rem Device 0 = RTX 3060 (12 GB)
rem Device 1 = RTX 4060 Ti (16 GB)
rem Device 2 = Tesla V100-SXM2 (16 GB, sm_70 custom build)
set "CUDA_DEVICE_ORDER=PCI_BUS_ID"
set "CUDA_VISIBLE_DEVICES=0,1,2"

set "STRATA_PYTHON=%LOCALAPPDATA%\Strata\terminal\current\python\python.exe"
set "STRATA_SERVER=H:\Strata\serve\server.py"
set "STRATA_CONFIG=H:\Strata\strata-deepseek-v4.1-flash-custom-3x-gpu.json"

echo =====================================================================
echo  Strata Server Launch: DeepSeek-V4.1-Flash (IST-DAS 2.00bpw / IQ2_XXS)
echo  [CUSTOM CUDA 12 BUILD with SM_70 Tesla V100 SUPPORT]
echo =====================================================================
echo  - Model Shards: H:\LLM-model\ISTA-DASLab-DeepSeek-V4.1-Flash-1017-GSQ-RCO-GGUF
echo  - Pack & Engram: H:\LLM-model\Unsloth-Qwen3.8-Flash-Next-GGUF\packs\deepseek-v4.1-flash-ist-das-2.00bpw
echo  - Engine:       H:\Strata\engine-dsv41\custom-cuda12-sm70\strata-dsv41.exe
echo  - Context:      262144 (256K tokens)
echo  - GPUs (44 GB): RTX 3060 (12GB) + RTX 4060 Ti (16GB) + Tesla V100 (16GB)
echo  - DSpark:       Disabled (--dspark none, saves ~8 GB VRAM)
echo  - Endpoints:    http://127.0.0.1:8080 (Web UI)
echo                  http://127.0.0.1:8080/v1 (OpenAI-compatible API)
echo =====================================================================
echo.
echo Starting DeepSeek Engine... (Please wait while weights and Engram table are mapped)
echo.

cd /d "H:\Strata"
"%STRATA_PYTHON%" "%STRATA_SERVER%" --engine strata --config "%STRATA_CONFIG%" --port 8080 --open

if errorlevel 1 (
    echo.
    echo [ERROR] Strata server stopped or crashed with error code %errorlevel%.
    echo Check log file: H:\Strata\strata-deepseek-v4.1-flash-custom-3x-gpu.log
    echo.
)

pause
