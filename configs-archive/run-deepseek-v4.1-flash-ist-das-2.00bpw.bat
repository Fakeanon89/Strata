@echo off
chcp 65001 >nul
title Strata deepseek-v4.1-flash-IST-DAS-2.00bpw
setlocal

set "PYTHONUTF8=1"
set "PYTHONNOUSERSITE=1"
set "CUDA_DEVICE_ORDER=PCI_BUS_ID"
set "CUDA_VISIBLE_DEVICES=0,1"

cd /d "H:\Strata"
"C:\Users\epish\AppData\Local\Strata\terminal\current\python\python.exe" "H:\Strata\serve\server.py" "--engine" "strata" "--config" "H:\Strata\strata-deepseek-v4.1-flash-ist-das-2.00bpw.json" "--port" "8080" "--open"

if errorlevel 1 pause
