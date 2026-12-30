@echo off
chcp 65001>nul
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\upgrade.ps1"
if errorlevel 1 (
  echo.
  echo [!] Nâng cấp chưa hoàn tất. Vui lòng chụp lại thông báo phía trên để kiểm tra.
  pause
)
