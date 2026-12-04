# Roda a bateria de balance: 20 partidas inteiras, uma por semente fixa, e grava a saida
# em docs\estudio\balance-saida.txt. Sem paralelismo: a partida ja e deterministica, e um
# processo so evita que a conta dependa da maquina. Leva cerca de vinte e cinco minutos.
#
# Uso:
#   powershell -NoProfile -ExecutionPolicy Bypass -File tools\rodar_balance.ps1
#   powershell -NoProfile -ExecutionPolicy Bypass -File tools\rodar_balance.ps1 -Sementes "20261201,20261208"
param(
    [string]$Godot = "",
    [string]$Sementes = ""
)

$ErrorActionPreference = "Stop"
# Sem caminho de maquina no arquivo: resolve pelo %LOCALAPPDATA%, e aceita -Godot para
# apontar outra instalacao.
if ([string]::IsNullOrWhiteSpace($Godot)) {
    $Godot = Join-Path $env:LOCALAPPDATA "Programs\Godot\4.7.2\Godot_v4.7.2-stable_win64_console.exe"
}
if (-not (Test-Path $Godot)) {
    Write-Host ("Godot nao encontrado em {0}. Passe -Godot com o caminho certo." -f $Godot)
    exit 1
}
$raiz = Split-Path -Parent $PSScriptRoot
Set-Location $raiz

$saida = Join-Path $raiz "docs\estudio\balance-saida.txt"
$erro = Join-Path $raiz "docs\estudio\balance-saida-erro.txt"
$argumentos = @("--headless", "--path", ".", "--script", "tools/balance.gd", "--quit")
if ($Sementes -ne "") {
    $argumentos += ("--sementes=" + $Sementes)
}

$relogio = [System.Diagnostics.Stopwatch]::StartNew()
$processo = Start-Process -FilePath $Godot -ArgumentList $argumentos -NoNewWindow -PassThru `
    -RedirectStandardOutput $saida -RedirectStandardError $erro
$processo.WaitForExit()
$relogio.Stop()

Get-Content $saida | Where-Object { $_ -match "^balance:|^semente |^turno:|^vitorias|^  |^placar|^tecnologias|^BALANCE|^FALHOU" }
if ((Get-Item $erro).Length -gt 0) {
    Write-Host "--- erro ---"
    Get-Content $erro
}
Write-Host ("codigo de saida: {0} | tempo total: {1:n0} s" -f $processo.ExitCode, $relogio.Elapsed.TotalSeconds)
exit $processo.ExitCode
