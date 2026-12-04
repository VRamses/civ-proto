@echo off
setlocal enabledelayedexpansion
set "GODOT=%LOCALAPPDATA%\Programs\Godot\4.7.2\Godot_v4.7.2-stable_win64_console.exe"
if not exist "%GODOT%" (
  echo Godot 4.7.2 nao encontrado.
  exit /b 1
)
set "TOTAL=0"
set "FALHAS=0"
for %%F in (acessibilidade cidade combate construcao conteudo diplomacia economia fronteira ia modelos partida salvar sim tecnologias territorio textura titulo tutorial visao vitoria) do (
  echo --- teste_%%F
  "%GODOT%" --headless --path "%~dp0." --script res://tools/teste_%%F.gd --quit
  if errorlevel 1 (
    echo SUITE %%F FALHOU
    set /a FALHAS+=1
  )
)
echo.
echo suites com falha: %FALHAS%
exit /b %FALHAS%
