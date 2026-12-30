@echo off
chcp 65001>nul
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0install.ps1"
if errorlevel 1 (
  echo.
  echo [!] Quá trình cài đặt chưa hoàn tất bình thường (mã thoát %ERRORLEVEL%). Vui lòng chụp lại thông báo phía trên để kiểm tra.
  pause
)