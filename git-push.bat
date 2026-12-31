@echo off
cd /d "%~dp0"
set /p MSG="Commit message (blank = update): "
if "%MSG%"=="" set MSG=update
git add -A
git commit -m "%MSG%"
if %ERRORLEVEL% neq 0 (
    echo.
    echo [INFO] Nothing to commit or commit failed.
    pause
    exit /b %ERRORLEVEL%
)
git push
if %ERRORLEVEL% neq 0 (
    echo.
    echo [ERROR] Push failed with code %ERRORLEVEL%
)
pause
