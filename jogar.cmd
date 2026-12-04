@echo off
rem Atalho de entrada. Procura o Godot no PATH e, se nao achar, cai no caminho padrao da
rem instalacao desta maquina, via %LOCALAPPDATA%, sem gravar pasta de usuario no arquivo.
setlocal
set "GODOT="
for %%G in (godot.exe) do set "GODOT=%%~$PATH:G"
if not defined GODOT if exist "%LOCALAPPDATA%\Programs\Godot\4.7.2\Godot_v4.7.2-stable_win64.exe" set "GODOT=%LOCALAPPDATA%\Programs\Godot\4.7.2\Godot_v4.7.2-stable_win64.exe"
if not defined GODOT (
  echo Godot nao encontrado: nem no PATH, nem em "%LOCALAPPDATA%\Programs\Godot\4.7.2".
  echo Instale o Godot 4.7.2 ou acrescente a pasta dele ao PATH.
  exit /b 1
)
start "" "%GODOT%" --path "%~dp0"
