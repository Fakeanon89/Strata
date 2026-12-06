@echo off
chcp 65001 >nul
title Build Strata Qwen Engine (sm_70 / sm_86 / sm_89)
setlocal

where ninja >nul 2>&1
if errorlevel 1 (
    set "VS_NINJA=C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools\Common7\IDE\CommonExtensions\Microsoft\CMake\Ninja\ninja.exe"
    if exist "%VS_NINJA%" (
        set "PATH=%PATH%;C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools\Common7\IDE\CommonExtensions\Microsoft\CMake\Ninja"
    )
)

set "BUILD_DIR=build-sm70"
set "OUT_DIR=engine\custom-cuda12-sm70"

cmake -S . -B "%BUILD_DIR%" -G Ninja -DSTRATA_ENABLE_CUDA=ON -DSTRATA_EXPERIMENTAL_SM60=ON -DSTRATA_BUILD_TESTS=OFF -DCMAKE_CUDA_ARCHITECTURES="70-real;86-real;89-real" -DCMAKE_BUILD_TYPE=Release
if errorlevel 1 exit /b 1

ninja -C "%BUILD_DIR%" strata strata-device
if errorlevel 1 exit /b 1

if not exist "%OUT_DIR%" mkdir "%OUT_DIR%"
copy /y "%BUILD_DIR%\strata.exe" "%OUT_DIR%\strata.exe"
copy /y "%BUILD_DIR%\strata-device.exe" "%OUT_DIR%\strata-device.exe"
echo Build complete: %OUT_DIR%\strata.exe
exit /b 0
