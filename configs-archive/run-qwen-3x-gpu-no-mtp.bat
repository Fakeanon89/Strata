@echo off
chcp 65001 >nul
title Strata: Qwen3.8-Flash-Next (3x GPUs: V100 + 4060Ti + 3060, No MTP)
setlocal

set "PYTHONUTF8=1"
set "PYTHONNOUSERSITE=1"
set "STRATA_PYTHON=%LOCALAPPDATA%\Strata\terminal\current\python\python.exe"
set "STRATA_SERVER=%LOCALAPPDATA%\Strata\terminal\current\serve\server.py"
set "STRATA_CONFIG=H:\Strata\strata-unsloth-ud-iq4_xs-no-mtp.json"

echo =====================================================================
echo  Strata Launch: Qwen3.8-Flash-Next (3x GPUs, MTP Disabled)
echo =====================================================================
echo  - Model Path:  H:\LLM-model\Unsloth-Qwen3.8-Flash-Next-GGUF
echo  - Context:     262144 (256K tokens)
echo  - KV Cache:    INT8
echo  - MTP Draft:   OFF (saves ~835 MB VRAM)
echo  - GPUs:        Tesla V100 (Helper) + RTX 4060 Ti (Main) + RTX 3060 (Helper)
echo                 Total 44 GB VRAM across all 3 cards!
echo  - Endpoints:   http://127.0.0.1:8080 (Web UI)
echo                 http://127.0.0.1:8080/v1 (OpenAI-compatible API)
echo =====================================================================
echo.
echo Starting Strata Engine... (Please wait while weights load into 3x GPUs + RAM)
echo.

cd /d "H:\Strata"
"%STRATA_PYTHON%" "%STRATA_SERVER%" --engine strata --config "%STRATA_CONFIG%" --port 8080 --open

if errorlevel 1 (
    echo.
    echo [ERROR] Strata server stopped or crashed with error code %errorlevel%.
    echo Check log file: H:\Strata\strata-unsloth-ud-iq4_xs.log
    echo.
)

pause
