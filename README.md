# CampusPark · 校园停车管理系统

**[Download Android APK](https://github.com/runforfun19/CampusPark/releases/download/UI/CampusPark.apk)** | **[Download Windows x64 ZIP](https://github.com/runforfun19/CampusPark/releases/download/UI/CampusPark-Windows-x64.zip)**

## Android

Download CampusPark.apk on your Android phone. Open it from Downloads and follow the installation prompts. Android Studio is not required.

用安卓手机下载 CampusPark.apk，打开文件并按提示安装。请先确认文件来自本项目的 GitHub Release。

## Windows

解压整个 ZIP 文件，打开 CampusPark 文件夹并双击 CampusPark.exe。请保留所有 DLL 和子文件夹。


A Windows desktop application for campus parking. Register cars and motorcycles, assign bays, preview parking fees and check vehicles out. The C++20 application uses Qt Quick / QML and stores records locally in SQLite.

## Run on Windows x64 ·

1. Open the [UI release](https://github.com/runforfun19/CampusPark/releases/tag/UI). Under **Assets**, download **CampusPark-Windows-x64.zip**. The two **Source code** archives contain source files only.
2. Right-click the ZIP and select **Extract All**. Open the CampusPark folder and double-click **CampusPark.exe**. Keep all DLLs and subfolders together.
3. On first launch, create a local administrator account. Use a sample plate to register a vehicle and try parking and checkout.



No Qt installation or developer tools are required for the packaged app. Use manual plate entry. Optional Python plate and QR image recognition requires the source setup below. Each computer has its own database. Keep real vehicle records and credentials out of Git.



## Release checks

The [Windows workflow](https://github.com/runforfun19/CampusPark/actions/workflows/campuspark-windows.yml) builds the pinned UI revision, packages Qt dependencies and checks that a window opens and a local database is created on a fresh Windows runner. Publication requires those checks to pass. If only source archives appear, check the workflow status.
