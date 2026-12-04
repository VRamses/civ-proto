@echo off
rem Abre o projeto no editor do Godot. Mesma resolucao de caminho do jogar.cmd: PATH
rem primeiro, depois o caminho padrao da instalacao, sem pasta de usuario gravada.
setlocal
set "GODOT="
for %%G in (godot.exe) do set "GODOT=%%~$PATH:G"
if not defined GODOT if exist "%LOCALAPPDATA%\Programs\Godot\4.7.2\Godot_v4.7.2-stable_win64.exe" set "GODOT=%LOCALAPPDATA%\Programs\Godot\4.7.2\Godot_v4.7.2-stable_win64.exe"
if not defined GODOT (
  echo Godot nao encontrado: nem no PATH, nem em "%LOCALAPPDATA%\Programs\Godot\4.7.2".
  echo Instale o Godot 4.7.2 ou acrescente a pasta dele ao PATH.
  exit /b 1
)
start "" "%GODOT%" -e --path "%~dp0"
