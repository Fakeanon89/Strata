@echo off
chcp 65001 >nul
title Strata Server: Qwen3.8-Flash-Next (UD-IQ4_XS, Fast Pipeline/Accelerators)
setlocal

set "PYTHONUTF8=1"
set "PYTHONNOUSERSITE=1"
set "CUDA_DEVICE_ORDER=PCI_BUS_ID"

set "STRATA_PYTHON=%LOCALAPPDATA%\Strata\terminal\current\python\python.exe"
if not exist "%STRATA_PYTHON%" set "STRATA_PYTHON=python"
set "STRATA_SERVER=G:\LLM\Strata_for_Q3.8FN\serve\server.py"
set "STRATA_CONFIG=G:\LLM\Strata_for_Q3.8FN\strata-qwen3.8-flash-next-ud-iq4_xs-fast.json"

cd /d "G:\LLM\Strata_for_Q3.8FN"
"%STRATA_PYTHON%" "%STRATA_SERVER%" --engine strata --config "%STRATA_CONFIG%" --port 8080 --open

if errorlevel 1 (
    echo [ERROR] Strata server stopped or crashed with error code %errorlevel%.
    echo Check log file: G:\LLM\Strata_for_Q3.8FN\strata-qwen3.8-flash-next-fast.log
)
pause
