@echo off
cd /d "%~dp0"
where node >nul 2>nul || (echo Bitte Node.js 22 installieren. & pause & exit /b 1)
if not exist "node_modules\pdf-lib\package.json" (
  call npm ci --ignore-scripts --no-audit || (pause & exit /b 1)
)
node tools/editor.js --open
if errorlevel 1 pause
