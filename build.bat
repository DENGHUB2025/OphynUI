@echo off
cd /d "%~dp0"
python build.py
if %ERRORLEVEL% neq 0 (
    echo.
    echo [ERROR] Build failed with code %ERRORLEVEL%
)
pause
