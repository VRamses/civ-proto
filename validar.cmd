@echo off
setlocal
set "GODOT=%LOCALAPPDATA%\Programs\Godot\4.7.2\Godot_v4.7.2-stable_win64_console.exe"
if not exist "%GODOT%" (
  echo Godot 4.7.2 nao encontrado em "%GODOT%"
  echo Ajuste o caminho ou instale a versao indicada no README.
  exit /b 1
)
"%GODOT%" --headless --path "%~dp0." --script res://tools/validar.gd
set "CODIGO=%ERRORLEVEL%"
if "%CODIGO%"=="0" (
  echo.
  echo Dados validos.
) else (
  echo.
  echo Dados invalidos, codigo %CODIGO%.
)
exit /b %CODIGO%
