@echo off
chcp 65001 >nul
title Build Strata DSV41 Engine (sm_70 / sm_86 / sm_89)
setlocal

echo =====================================================================
echo  Build Strata DSV41 Engine with sm_70 (Tesla V100), sm_86, sm_89
echo =====================================================================

rem Initialize MSVC toolchain if cl.exe is not in PATH
where cl >nul 2>&1
if not errorlevel 1 goto :msvc_ok
set "VS_VCVARS=C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools\VC\Auxiliary\Build\vcvars64.bat"
if exist "%VS_VCVARS%" call "%VS_VCVARS%" >nul
:msvc_ok

rem Locate Ninja
where ninja >nul 2>&1
if not errorlevel 1 goto :ninja_ok
set "VS_NINJA=C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools\Common7\IDE\CommonExtensions\Microsoft\CMake\Ninja\ninja.exe"
if exist "%VS_NINJA%" (
    echo Using Ninja from Visual Studio Build Tools...
    set "PATH=%PATH%;C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools\Common7\IDE\CommonExtensions\Microsoft\CMake\Ninja"
) else (
    echo [WARNING] Ninja not found in PATH or VS Build Tools. CMake will use default generator.
)
:ninja_ok

set "BUILD_DIR=build-dsv41-sm70"
set "OUT_DIR=engine-dsv41\custom-cuda12-sm70"

echo.
echo Step 1: Configuring CMake with sm_70 (Tesla V100), sm_86 (RTX 3060), sm_89 (RTX 4060 Ti)...
cmake -B "%BUILD_DIR%" -G Ninja -DSTRATA_BUILD_DSV41=ON -DCMAKE_CUDA_ARCHITECTURES="70-real;86-real;89-real" -DCMAKE_BUILD_TYPE=Release
if errorlevel 1 (
    echo [ERROR] CMake configuration failed.
    pause
    exit /b 1
)

echo.
echo Step 2: Compiling strata-dsv41 binary...
ninja -C "%BUILD_DIR%" strata-dsv41
if errorlevel 1 (
    echo [ERROR] Build compilation failed.
    pause
    exit /b 1
)

echo.
echo Step 3: Staging binary to %OUT_DIR%...
if not exist "%OUT_DIR%" mkdir "%OUT_DIR%"
copy /y "%BUILD_DIR%\strata-dsv41.exe" "%OUT_DIR%\strata-dsv41.exe"

echo =====================================================================
echo  Build complete! Binary staged: %OUT_DIR%\strata-dsv41.exe
echo =====================================================================
exit /b 0
