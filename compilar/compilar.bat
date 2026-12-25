@echo off
setlocal
cd /d "%~dp0"
if "%~1"=="" (
  echo Arraste o spcomp.exe da pasta scripting do SourceMod 1.12 para este BAT.
  pause
  exit /b 1
)
"%~1" -E -i"%~dp1include" -i"include" "..\tf\addons\sourcemod\scripting\ff2_bot_brain.sp" -o"ff2_bot_brain.smx"
if errorlevel 1 (
  echo Falha na compilacao.
  pause
  exit /b 1
)
echo Arquivo gerado em compilar\ff2_bot_brain.smx
pause
