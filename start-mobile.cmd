@echo off
setlocal
set "ANDROID_HOME=D:\Android\Sdk"
set "ANDROID_SDK_ROOT=%ANDROID_HOME%"
set "GRADLE_USER_HOME=D:\Android\Gradle"
set "TEMP=D:\Android\Temp"
set "TMP=%TEMP%"
if not exist "%TEMP%" mkdir "%TEMP%"
cd /d "%~dp0"
set "PATH=%USERPROFILE%\develop\flutter\bin;%ANDROID_HOME%\platform-tools;%PATH%"
py -3 mobile.py
if errorlevel 1 pause
