@echo off
setlocal
cd /d "%~dp0" || exit /b 1
title CampusPark - Parking desk
if exist "D:\Android\Temp\" set "TEMP=D:\Android\Temp"
set "TMP=%TEMP%"
set "QTROOT=C:\Qt\6.12.1\mingw_64"
set "GCCROOT=C:\Qt\Tools\mingw1510_64"
set "PATH=%QTROOT%\bin;%GCCROOT%\bin;C:\Qt\Tools\CMake_64\bin;C:\Qt\Tools\Ninja;%PATH%"
echo [1/4] Checking plate and QR readers
set "PY=.scan-env\Scripts\python.exe"
if exist "%PY%" goto check
py -3.12 -m venv .scan-env || python -m venv .scan-env || goto manual
:check
"%PY%" -c "import PIL,numpy,rapidocr_onnxruntime,zxingcpp" 2>nul && goto build
"%PY%" -m pip install pillow rapidocr-onnxruntime==1.4.4 zxing-cpp || goto manual
goto build
:manual
echo Scanner setup failed. Install Python 3.12 x64 and retry. Manual entry still works.
:build
echo [2/4] Configuring Qt
cmake -S . -B build-scan -G Ninja "-DCMAKE_PREFIX_PATH=%QTROOT%" "-DCMAKE_CXX_COMPILER=%GCCROOT%\bin\g++.exe" || goto failed
echo [3/4] Building CampusPark
cmake --build build-scan --parallel 2 || goto failed
echo [4/4] Opening parking desk
"build-scan\CampusPark.exe" || goto failed
exit /b 0
:failed
echo Check the error above and the Qt and MinGW paths in run.cmd.
pause
exit /b 1
