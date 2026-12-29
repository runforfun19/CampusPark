@echo off
setlocal
cd /d "%~dp0"
where flutter >nul || (echo Install Flutter SDK first & exit /b 1)
if not exist campus_display\pubspec.yaml (
  call flutter create --platforms=windows --empty campus_display || exit /b 1
)
cd campus_display || exit /b 1
copy /Y "..\board.dart" lib\campus_board.dart || exit /b 1
call flutter run -d windows -t lib/campus_board.dart "--dart-define=BOARD=%~dp0campus-board.json"
