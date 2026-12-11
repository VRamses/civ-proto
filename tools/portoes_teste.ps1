# tools/portoes_teste.ps1
# Prova de injecao do tools/portoes.ps1. Nao chama Godot, Python nem git: cada
# caso roda o portao de verdade em outro processo de PowerShell, com TODOS os
# portoes trocados por fixtures locais (um .cmd que imprime um texto e sai com
# codigo fixo). Assim se prova o caminho que interessa:
#   comando -> codigo de saida -> log inteiro em arquivo -> marcador -> FALHOU -> exit code.
#
# Casos, com o codigo de saida medido de cada um:
#   codigo-<id>   a fixture sai com 1 e imprime texto saudavel: tem de dar FALHOU no id
#   vazio-<id>    a fixture sai com 0 e nao imprime nada: tem de dar FALHOU no id
#   cabeca-<id>   a falha fica na PRIMEIRA linha, seguida de 40 linhas saudaveis:
#                 tem de dar FALHOU no id, e o log tem de ter as 40 linhas (prova que
#                 nada foi cortado tipo Select-Object -Last)
#   provas-747    autoteste com AUTOTEST OK e 747 provas: tem de dar FALHOU no 3
#   silhueta-*    texto REAL do 4e, copiado de build\portoes_logs\4e-silhuetas.log,
#                 com a falha injetada no proprio texto: "falhas: 1" no mesmo
#                 formato, e a versao sem a linha do nucleo. O processo filho sai
#                 com 0 e o portao tem de ficar vermelho por marcador, nao por
#                 codigo. Foi esse caso que faltava quando o marcador antigo
#                 ("silhuetas:.*0 falhas") passou com uma fixture que repetia o
#                 comentario em vez do texto do script.
#   limpa         todos os portoes saudaveis: tem de sair 0 com 8 [OK]
#   casca-*       build\portoes.ps1, a casca local, tem de propagar o codigo
#   ambiente-*    injecao por variavel de ambiente, sem parametro nenhum
#
# Uso:
#   powershell -NoProfile -ExecutionPolicy Bypass -File tools\portoes_teste.ps1
#   (parametro -ManterTemp guarda os logs de cada caso em %TEMP% para conferir)

[CmdletBinding()]
param([switch]$ManterTemp)

$ErrorActionPreference = "Continue"

$raiz = Split-Path -Parent $PSScriptRoot
$alvo = Join-Path $PSScriptRoot "portoes.ps1"
$alvoCasca = Join-Path $raiz "build\portoes.ps1"
$psExe = Join-Path $PSHOME "powershell.exe"

if (-not (Test-Path -LiteralPath $alvo)) {
    Write-Output ("FALHOU: teste: nao achei " + $alvo)
    exit 1
}
if (-not (Test-Path -LiteralPath $psExe)) {
    Write-Output ("FALHOU: teste: nao achei " + $psExe)
    exit 1
}

$temp = Join-Path $env:TEMP ("civproto-portoes-teste-" + [guid]::NewGuid().ToString("N").Substring(0, 8))
New-Item -ItemType Directory -Force -Path $temp | Out-Null

$nomePortao = @{
    "1" = "suites"; "2" = "estado"; "3" = "autoteste"; "4b" = "refs"; "4c" = "fontes";
    "4d" = "travessoes"; "4e" = "silhuetas"; "5" = "validar"
}
$cabecaEsperada = @{
    "1" = "falhas: 3"; "2" = "DIVERGE turno"; "3" = "AUTOTEST FALHOU"; "4b" = "RESULTADO: falha";
    "4c" = "RESULTADO: falha"; "4d" = "RESULTADO: falha";
    "4e" = "FALTA "; "5" = "Dados invalidos"
}
$ids = @("1", "2", "3", "4b", "4c", "4d", "4e", "5")

$casos = @()
foreach ($id in $ids) {
    $casos += @{ Nome = ("codigo-" + $id); Alvo = $alvo; Args = @("-Simular", $id, "-SimularModo", "codigo"); Espera = 1; Falhou = $id; Log = "" }
}
foreach ($id in $ids) {
    $casos += @{ Nome = ("vazio-" + $id); Alvo = $alvo; Args = @("-Simular", $id, "-SimularModo", "vazio"); Espera = 1; Falhou = $id; Log = "" }
}
foreach ($id in $ids) {
    $casos += @{ Nome = ("cabeca-" + $id); Alvo = $alvo; Args = @("-Simular", $id, "-SimularModo", "cabeca"); Espera = 1; Falhou = $id; Log = $id; Cabeca = $cabecaEsperada[$id] }
}
$casos += @{ Nome = "provas-747"; Alvo = $alvo; Args = @("-Simular", "3", "-SimularModo", "provas", "-SimularProvas", "747"); Espera = 1; Falhou = "3"; Log = ""; Trecho = "747" }
$casos += @{ Nome = "limpa"; Alvo = $alvo; Args = @("-SimularTudoVerde"); Espera = 0; Falhou = ""; Log = "" }
$casos += @{ Nome = "casca-verde"; Alvo = $alvoCasca; Args = @("-SimularTudoVerde"); Espera = 0; Falhou = ""; Log = "" }
$casos += @{ Nome = "casca-vermelha"; Alvo = $alvoCasca; Args = @("-Simular", "4c", "-SimularModo", "codigo"); Espera = 1; Falhou = "4c"; Log = "" }
$casos += @{ Nome = "ambiente-4d"; Alvo = $alvo; Args = @(); Espera = 1; Falhou = "4d"; Log = ""; Ambiente = $true }

# Texto real do portao 4e, copiado de build\portoes_logs\4e-silhuetas.log em
# 11/12/2026. Nada de texto inventado: fixture tem de ser o que o script imprime.
# A unica diferenca do primeiro caso e o "falhas: 1" no mesmo formato; o segundo
# tira a linha do nucleo. A fixture e ASCII porque o .cmd da simulacao imprime
# com type, no codepage do console.
$textoFalhas = Join-Path $temp "4e-falhas-1.txt"
Set-Content -LiteralPath $textoFalhas -Encoding ASCII -Value @(
    "silhuetas: 14 pecas, nucleo de 96 px no frontal e de 209 px a 52 graus",
    "silhuetas: pares de mesma peca: 0, na faixa de alerta registrada: 2, na faixa sem registro: 0, falhas: 1")
$textoSemNucleo = Join-Path $temp "4e-sem-nucleo.txt"
Set-Content -LiteralPath $textoSemNucleo -Encoding ASCII -Value @(
    "silhuetas: pares de mesma peca: 0, na faixa de alerta registrada: 2, na faixa sem registro: 0, falhas: 0")
$casos += @{ Nome = "silhueta-falhas-1"; Alvo = $alvo; Args = @("-Simular", "4e", "-SimularFixture", $textoFalhas); Espera = 1; Falhou = "4e"; Log = "4e"; MinimoLog = 2; TrechoLog = "falhas: 1"; Motivo = "sem marcador"; CodigoFilho = 0 }
$casos += @{ Nome = "silhueta-sem-nucleo"; Alvo = $alvo; Args = @("-Simular", "4e", "-SimularFixture", $textoSemNucleo); Espera = 1; Falhou = "4e"; Log = "4e"; MinimoLog = 1; TrechoLog = "pares de mesma peca: 0"; Motivo = "sem marcador"; CodigoFilho = 0 }

$total = 0
$ok = 0
$reprovados = @()

foreach ($caso in $casos) {
    $total++
    $dirCaso = Join-Path $temp $caso.Nome
    $logDir = Join-Path $dirCaso "logs"
    $mirrorCaso = Join-Path $dirCaso "portoes.txt"
    $argsCaso = @($caso.Args) + @("-LogDir", $logDir, "-Mirror", $mirrorCaso)

    $guardarSimular = $env:CIVPROTO_PORTOES_SIMULAR
    $guardarModo = $env:CIVPROTO_PORTOES_MODO
    if ($caso.Ambiente) {
        $env:CIVPROTO_PORTOES_SIMULAR = "4d"
        $env:CIVPROTO_PORTOES_MODO = "vazio"
    } else {
        Remove-Item Env:\CIVPROTO_PORTOES_SIMULAR -ErrorAction SilentlyContinue
        Remove-Item Env:\CIVPROTO_PORTOES_MODO -ErrorAction SilentlyContinue
    }

    try {
        $saida = & $psExe -NoProfile -ExecutionPolicy Bypass -File $caso.Alvo @argsCaso 2>&1 | ForEach-Object { [string]$_ }
        $codigo = $LASTEXITCODE
    } finally {
        if ($guardarSimular -ne $null) { $env:CIVPROTO_PORTOES_SIMULAR = $guardarSimular } else { Remove-Item Env:\CIVPROTO_PORTOES_SIMULAR -ErrorAction SilentlyContinue }
        if ($guardarModo -ne $null) { $env:CIVPROTO_PORTOES_MODO = $guardarModo } else { Remove-Item Env:\CIVPROTO_PORTOES_MODO -ErrorAction SilentlyContinue }
    }

    $texto = $saida -join "`n"
    $problemas = @()

    if ($codigo -ne $caso.Espera) {
        $problemas += ("codigo medido " + $codigo + ", esperado " + $caso.Espera)
    }
    if ($caso.Falhou -ne "") {
        $padrao = "FALHOU: " + [regex]::Escape($caso.Falhou) + " "
        if ($texto -notmatch $padrao) { $problemas += ("sem a linha 'FALHOU: " + $caso.Falhou + " ...'") }
        $quantosVermelhos = ([regex]::Matches($texto, "\[FALHOU\] ")).Count
        if ($quantosVermelhos -ne 1) { $problemas += ("portoes vermelhos: " + $quantosVermelhos + ", esperado 1") }
    } else {
        if ($texto -match "FALHOU") { $problemas += "saiu FALHOU numa rodada que devia ser limpa" }
        if ($texto -notmatch "RESULTADO: ok") { $problemas += "sem 'RESULTADO: ok'" }
        $quantosVerdes = ([regex]::Matches($texto, "\[OK\] ")).Count
        if ($quantosVerdes -ne 8) { $problemas += ("portoes [OK]: " + $quantosVerdes + ", esperado 8") }
        if ($texto -notmatch "provas: 748") { $problemas += "autoteste nao reportou 748 provas" }
    }
    if ($caso.ContainsKey("Trecho") -and $caso.Trecho -ne "") {
        if ($texto -notmatch [regex]::Escape($caso.Trecho)) { $problemas += ("sem o trecho " + $caso.Trecho) }
    }
    if ($caso.ContainsKey("Motivo") -and $caso.Motivo -ne "") {
        if ($texto -notmatch [regex]::Escape($caso.Motivo)) { $problemas += ("sem o motivo '" + $caso.Motivo + "' na linha do vermelho") }
    }
    if ($caso.ContainsKey("CodigoFilho")) {
        $padraoCodigo = "\| codigo " + $caso.CodigoFilho + " \| motivos:"
        if ($texto -notmatch $padraoCodigo) {
            $problemas += ("o portao nao pode ficar vermelho pelo codigo do filho: esperado '| codigo " + $caso.CodigoFilho + " | motivos:'")
        }
    }
    if ($caso.Log -ne "") {
        $arquivoLog = Join-Path $logDir ($caso.Log + "-" + $nomePortao[$caso.Log] + ".log")
        if (-not (Test-Path -LiteralPath $arquivoLog)) {
            $problemas += "log do portao nao foi gravado"
        } else {
            $linhasLog = @(Get-Content -LiteralPath $arquivoLog)
            $minimoLog = 42
            if ($caso.ContainsKey("MinimoLog")) { $minimoLog = $caso.MinimoLog }
            if ($linhasLog.Count -lt $minimoLog) {
                $problemas += ("log com " + $linhasLog.Count + " linhas, esperado pelo menos " + $minimoLog)
            }
            if ($caso.ContainsKey("Cabeca") -and $caso.Cabeca -ne "" -and $linhasLog.Count -gt 0) {
                if ($linhasLog[0] -notmatch [regex]::Escape($caso.Cabeca)) {
                    $problemas += "a primeira linha do log nao tem a falha injetada"
                }
            }
            if ($caso.ContainsKey("TrechoLog") -and $caso.TrechoLog -ne "") {
                $textoLog = [string](Get-Content -LiteralPath $arquivoLog -Raw -Encoding UTF8 -ErrorAction SilentlyContinue)
                if ($textoLog -notmatch [regex]::Escape($caso.TrechoLog)) {
                    $problemas += ("log sem o trecho injetado '" + $caso.TrechoLog + "'")
                }
            }
        }
    }
    if (-not (Test-Path -LiteralPath $mirrorCaso)) {
        $problemas += "espelho nao foi gravado"
    } else {
        $textoMirror = [string](Get-Content -LiteralPath $mirrorCaso -Raw -Encoding UTF8)
        if ($caso.Espera -eq 1 -and $textoMirror -notmatch "RESULTADO: falha") { $problemas += "espelho sem 'RESULTADO: falha'" }
        if ($caso.Espera -eq 0 -and $textoMirror -notmatch "RESULTADO: ok") { $problemas += "espelho sem 'RESULTADO: ok'" }
    }

    $estado = "OK"
    if ($problemas.Count -gt 0) { $estado = "FALHA"; $reprovados += $caso.Nome }
    else { $ok++ }

    $linha = "[" + $estado + "] " + $caso.Nome + " | codigo medido " + $codigo + " | esperado " + $caso.Espera
    if ($caso.Falhou -ne "") { $linha = $linha + " | FALHOU: " + $caso.Falhou }
    Write-Output $linha
    if ($problemas.Count -gt 0) {
        foreach ($problema in $problemas) { Write-Output ("        motivo: " + $problema) }
    }
}

Write-Output ""
Write-Output ("teste de injecao: casos " + $total + ", ok " + $ok + ", falhas " + ($total - $ok))
if ($reprovados.Count -gt 0) {
    Write-Output ("casos reprovados: " + ($reprovados -join ", "))
    Write-Output ("logs dos casos em " + $temp)
    exit 1
}
if (-not $ManterTemp) {
    Remove-Item -LiteralPath $temp -Recurse -Force -ErrorAction SilentlyContinue
}
Write-Output "RESULTADO: ok"
exit 0
