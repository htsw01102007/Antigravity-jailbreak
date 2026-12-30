@echo off
chcp 65001>nul
cd /d "%~dp0"
node bin\agarmor.mjs easy edit
echo.
echo [√] Sau khi sửa xong, hãy lưu và đóng Notepad để tự động áp dụng; mở phiên chat mới để có hiệu lực.
pause
