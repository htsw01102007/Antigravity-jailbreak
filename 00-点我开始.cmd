@echo off
chcp 65001>nul
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\menu.ps1"
if errorlevel 1 (
  echo.
  echo [!] Menu khởi động thoát bất thường (mã thoát %ERRORLEVEL%). Có thể chạy thay bằng 安装.cmd / 验证.cmd.
  pause
)
