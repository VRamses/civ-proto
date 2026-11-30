@echo off
setlocal
set "GODOT=%LOCALAPPDATA%\Programs\Godot\4.7.2\Godot_v4.7.2-stable_win64_console.exe"
if not exist "%GODOT%" (
  echo Godot 4.7.2 nao encontrado em "%GODOT%"
  echo Ajuste o caminho ou instale a versao indicada no README.
  exit /b 1
)
set "TEMPLATES=%APPDATA%\Godot\export_templates\4.7.2.stable\windows_release_x86_64.exe"
if not exist "%TEMPLATES%" (
  echo Templates de exportacao ausentes em "%APPDATA%\Godot\export_templates\4.7.2.stable".
  echo Baixe Godot_v4.7.2-stable_export_templates.tpz e extraia a pasta templates ali dentro.
  exit /b 1
)
if not exist "%~dp0build" mkdir "%~dp0build"
"%GODOT%" --headless --path "%~dp0." --export-release "Windows Desktop" "%~dp0build\CivProto.exe"
set "CODIGO=%ERRORLEVEL%"
if not "%CODIGO%"=="0" (
  echo.
  echo Exportacao falhou, codigo %CODIGO%.
  exit /b %CODIGO%
)
echo.
echo Gerado: %~dp0build\CivProto.exe
exit /b 0
