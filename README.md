# CampusPark · 校园停车管理系统

A Windows desktop application for campus parking. Register cars and motorcycles, assign bays, preview parking fees and check vehicles out. The C++20 application uses Qt Quick / QML and stores records locally in SQLite.

## Run on Windows x64 · 免安装运行

1. Open the [UI release](https://github.com/runforfun19/CampusPark/releases/tag/UI). Under **Assets**, download **CampusPark-Windows-x64.zip**. The two **Source code** archives contain source files only.
2. Right-click the ZIP and select **Extract All**. Open the CampusPark folder and double-click **CampusPark.exe**. Keep all DLLs and subfolders together.
3. On first launch, create a local administrator account. Use a sample plate to register a vehicle and try parking and checkout.

在 [UI 发布页](https://github.com/runforfun19/CampusPark/releases/tag/UI) 的 **Assets** 下下载 **CampusPark-Windows-x64.zip**，右键选择 **全部解压**。打开 CampusPark 文件夹，双击 **CampusPark.exe**。请保留同目录下的 DLL 和子文件夹。首次启动时创建本机管理员账号。

No Qt installation or developer tools are required for the packaged app. Use manual plate entry. Optional Python plate and QR image recognition requires the source setup below. Each computer has its own database. Keep real vehicle records and credentials out of Git.

## Build from source · 源码运行

Install Qt for Windows with its matching 64-bit MinGW kit, CMake and Ninja. Include Qt Quick, Quick Controls 2, Network, SQL and the SQLite driver. Check the Qt and MinGW paths in [run.cmd](run.cmd), then double-click it in the project root. For optional image recognition, install Python 3.12 x64 before running the script. See [scanner.py](scanner.py).

## Release checks

The [Windows workflow](https://github.com/runforfun19/CampusPark/actions/workflows/campuspark-windows.yml) builds the pinned UI revision, packages Qt dependencies and checks that a window opens and a local database is created on a fresh Windows runner. Publication requires those checks to pass. If only source archives appear, check the workflow status.
