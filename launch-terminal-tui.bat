@echo off
chcp 65001 >nul
title Strata TUI Monitor: Qwen3.8-Flash-Next (Unsloth UD-IQ4_XS)
setlocal

set "PYTHONUTF8=1"
set "STRATA_BIN=%LOCALAPPDATA%\Strata\terminal\current\bin\strata.cmd"

echo =====================================================================
echo  Strata Launch with Interactive TUI Dashboard
echo =====================================================================
echo.

call "%STRATA_BIN%" launch --model ud-iq4_xs --family unsloth --data-dir "H:\LLM-model\Unsloth-Qwen3.8-Flash-Next-GGUF" --context 256k --kv int8 --vision cpu --gpu-roles 0=helper,1=main,2=helper

if errorlevel 1 (
    echo.
    echo [ERROR] Strata launch finished with error code %errorlevel%.
    echo.
)

pause
