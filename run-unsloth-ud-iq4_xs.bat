@echo off
chcp 65001 >nul
title Strata: Qwen3.8-Flash-Next (Unsloth UD-IQ4_XS) - 3x GPUs
setlocal

set "PYTHONUTF8=1"
set "PYTHONNOUSERSITE=1"
set "STRATA_PYTHON=%LOCALAPPDATA%\Strata\terminal\current\python\python.exe"
set "STRATA_SERVER=%LOCALAPPDATA%\Strata\terminal\0.1.49.1\serve\server.py"
set "STRATA_CONFIG=%LOCALAPPDATA%\Strata\install\strata-unsloth-ud-iq4_xs.json"

echo =====================================================================
echo  Strata Server Launch: Qwen3.8-Flash-Next (Unsloth UD-IQ4_XS)
echo =====================================================================
echo  - Model Path:  H:\LLM-model\Unsloth-Qwen3.8-Flash-Next-GGUF
echo  - Context:     262144 (256K tokens)
echo  - KV Cache:    INT8 (Q8 quantization)
echo  - GPUs:        RTX 4060 Ti (Main), Tesla V100 (Helper), RTX 3060 (Helper)
echo  - Endpoints:   http://127.0.0.1:8080 (Web UI)
echo                 http://127.0.0.1:8080/v1 (OpenAI-compatible API)
echo =====================================================================
echo.
echo Starting Strata Engine... (Please wait while weights are loaded into VRAM/RAM)
echo.

cd /d "%LOCALAPPDATA%\Strata\terminal\0.1.49.1"
"%STRATA_PYTHON%" "%STRATA_SERVER%" --engine strata --config "%STRATA_CONFIG%" --port 8080 --open

if errorlevel 1 (
    echo.
    echo [ERROR] Strata server stopped or crashed with error code %errorlevel%.
    echo Check log file: %LOCALAPPDATA%\Strata\install\strata-unsloth-ud-iq4_xs.log
    echo.
)

pause
