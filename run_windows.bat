@echo off
REM Start CardioSense AI on Windows. Double-click this file or run: .\run_windows.bat
cd /d "%~dp0"
if not exist "venv\Scripts\python.exe" (
  echo Run the setup first:  powershell -ExecutionPolicy Bypass -File .\setup_windows.ps1
  pause
  exit /b 1
)
echo Starting CardioSense AI ... open http://127.0.0.1:5000
"venv\Scripts\python.exe" app.py
pause
