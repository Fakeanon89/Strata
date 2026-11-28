@echo off
chcp 65001 >nul
title Strata Server: DeepSeek-V4.1-Flash (IQ2_XXS / 2.00bpw)
setlocal

rem Use UTF-8 for Python
set "PYTHONUTF8=1"
set "PYTHONNOUSERSITE=1"

rem Enforce proper GPU device ordering:
rem Device 0 = RTX 3060, Device 1 = RTX 4060 Ti.
rem Exclude Tesla V100 (which is in TCC mode and would otherwise occupy CUDA Device 0 without sm_70 support in strata-dsv41)
set "CUDA_DEVICE_ORDER=PCI_BUS_ID"
set "CUDA_VISIBLE_DEVICES=0,1"

set "STRATA_PYTHON=%LOCALAPPDATA%\Strata\terminal\current\python\python.exe"
set "STRATA_SERVER=H:\Strata\serve\server.py"
set "STRATA_CONFIG=H:\Strata\strata-deepseek-v4.1-flash-ist-das-2.00bpw.json"

echo =====================================================================
echo  Strata Server Launch: DeepSeek-V4.1-Flash (IST-DAS 2.00bpw / IQ2_XXS)
echo =====================================================================
echo  - Model Shards: H:\LLM-model\ISTA-DASLab-DeepSeek-V4.1-Flash-1017-GSQ-RCO-GGUF
echo  - Pack & Engram: H:\LLM-model\Unsloth-Qwen3.8-Flash-Next-GGUF\packs\deepseek-v4.1-flash-ist-das-2.00bpw
echo  - Context:      262144 (256K tokens)
echo  - GPUs:         RTX 4060 Ti + RTX 3060 (Tensor Parallel 2)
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
    echo Check log file: H:\Strata\strata-deepseek-v4.1-flash-ist-das-2.00bpw.log
    echo.
)

pause
