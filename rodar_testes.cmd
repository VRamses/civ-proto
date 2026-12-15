@echo off
setlocal enabledelayedexpansion
set "GODOT=%LOCALAPPDATA%\Programs\Godot\4.7.2\Godot_v4.7.2-stable_win64_console.exe"
if not exist "%GODOT%" (
  echo Godot 4.7.2 nao encontrado.
  exit /b 1
)
set "FALHAS=0"
set "LOG=%TEMP%\civproto-suites"
if not exist "%LOG%" mkdir "%LOG%"
rem Clone fresco nao tem a pasta .godot, e sem o cache de classes globais toda suite morre
rem antes da primeira prova com "Could not find type Som" em scripts/main.gd: o motor so
rem escreve esse cache na importacao. Roda sempre porque, com o cache pronto, a importacao
rem leva segundos e nao muda nada.
rem
rem Duas passadas de proposito. Em clone recem-criado a primeira passada as vezes para no
rem meio, e a suite roda com textura sem imagem: medido em 08/12/2026, uma passada deixou 2
rem arquivos em .godot/imported e a suite de retrato deu 68 falhas falsas; a passada seguinte
rem fechou em 164 arquivos e a suite voltou a 150 provas e 0 falhas. Nem sempre acontece (a
rem mesma primeira passada, medida depois, ja fechou em 164), entao a segunda passada e
rem barata e cobre o caso.
"%GODOT%" --headless --path "%~dp0." --import > "%LOG%\importacao.txt" 2>&1
"%GODOT%" --headless --path "%~dp0." --import >> "%LOG%\importacao.txt" 2>&1
for %%F in (acessibilidade acoes arvores atualizacoes avisos_salvos barbaros cidade cidades_estado combate construcao conteudo diplomacia economia embarque escolha eventos exclusivas fronteira inspecao ia maravilhas promocoes politicas doutrinas dourada grandes_pessoas grupo dourada_e_pessoas melhoria melhorias governo minimapa modelos musica painel_cidade pesquisa partida partida_completa salvar sim som tecnologias recursos territorio textura titulo turno_fatiado tutorial visao vitoria config retrato) do (
  echo --- teste_%%F
  rem --quit-after e nao --quit: --quit mata o motor no primeiro quadro e a suite que espera
  rem mais de um quadro nunca imprime "provas:", o que aparecia como suite que nao rodou. O
  rem teto de 900 quadros mantem a trava contra suite que trava, e suite que nao compila
  rem continua saindo sem imprimir prova nenhuma.
  "%GODOT%" --headless --path "%~dp0." --script res://tools/teste_%%F.gd --quit-after 900 > "%LOG%\teste_%%F.txt" 2>&1
  set "ESTADO=0"
  if errorlevel 1 set "ESTADO=1"
  type "%LOG%\teste_%%F.txt"
  if "!ESTADO!"=="0" (
    findstr /C:"provas:" "%LOG%\teste_%%F.txt" >nul
    if errorlevel 1 (
      set "ESTADO=2"
    ) else (
      findstr /C:"| falhas: 0" "%LOG%\teste_%%F.txt" >nul
      if errorlevel 1 set "ESTADO=3"
    )
  )
  if "!ESTADO!"=="1" (
    echo SUITE %%F FALHOU: o processo saiu com erro
    set /a FALHAS+=1
  )
  if "!ESTADO!"=="2" (
    echo SUITE %%F NAO RODOU: nenhuma prova impressa, o script nao compilou
    set /a FALHAS+=1
  )
  if "!ESTADO!"=="3" (
    echo SUITE %%F FALHOU: a suite imprimiu prova com falha
    set /a FALHAS+=1
  )
)
echo.
echo suites com falha: !FALHAS!
exit /b !FALHAS!
