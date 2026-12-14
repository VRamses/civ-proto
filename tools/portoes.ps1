# tools/portoes.ps1
# Portoes do CivProto, versionados e com veredito por codigo de saida.
#
# O que este arquivo substitui: build/portoes.ps1 (23 linhas, nao versionado), que
# rodava os portoes, cortava a saida com Select-Object -Last e nunca olhava
# $LASTEXITCODE. Aqui cada portao e decidido por duas coisas ao mesmo tempo:
#   1. o codigo de saida do processo ($LASTEXITCODE);
#   2. um marcador obrigatorio no log INTEIRO, gravado em
#      build\portoes_logs\<id>-<nome>.log.
# O espelho da rodada (resumo legivel) fica em build\portoes.txt.
#
# Portoes (marcadores conferidos contra o texto que cada processo imprime, na
# rodada real de 11/12/2026, com os logs em build\portoes_logs\):
#   1  suites      rodar_testes.cmd              "suites com falha: 0"
#   2  estado      conferir_estado.py           "ESTADO: turnos 200, 20 ponto(s) de controle,
#                                                  20 igual(is), 0 divergente(s)" e nada de
#                                                  "DIVERGE turno"
#   3  autoteste   Godot --autotest              "AUTOTEST OK" e provas_ok >= 901
#   4b refs        checar_refs.py --falhar       "RESULTADO: ok"
#   4c fontes      checar_fontes.py --falhar     "RESULTADO: ok"
#   4d travessoes  checar_travessoes.py --falhar "RESULTADO: ok"
#   4e silhuetas   silhuetas.py --portao         as DUAS linhas:
#                  "silhuetas: <n> pecas, nucleo de <n> px no frontal e de <n> px a 52 graus"
#                  "silhuetas: pares de mesma peca: 0, na faixa de alerta registrada: 1,
#                   na faixa sem registro: 0, falhas: 0"
#   5  validar     validar.cmd                   "Dados validos."
#
# O marcador do 4e nasceu errado ("silhuetas:.*0 falhas"): o script imprime
# "falhas: 0", nunca "0 falhas", e a fixture do teste de injecao repetia o texto
# do comentario em vez do texto real, entao o verde era falso. Agora o 4e exige a
# linha do nucleo E a linha de pares, com "falhas: 0" literal; a contagem da faixa
# de alerta fica presa no marcador porque e valor medido na rodada, nao coringa: se
# mudar, o portao fica vermelho de proposito para alguem conferir. Em 12/12/2026 ela
# caiu de 2 para 1 no rebaseline das quatro pecas fracas, com a medicao registrada.
#
# Numeracao: o autoteste sai como 3, numero do criterio de aceite da T3 e do
# script antigo ("=== 3. autotest ==="). A lista da tarefa T3 o chama de 2 e a
# numeracao antiga de "4. mortos" fica de fora: esse portao nao entrou na lista
# da T3. O passo "1. import dos GLB novos" tambem saiu, porque o
# rodar_testes.cmd ja roda a importacao duas vezes (linhas 22 e 23 dele).
#
# Sem nenhum caminho absoluto de usuario: a raiz vem de $PSScriptRoot, o Godot
# vem de %LOCALAPPDATA% e o Python vem do PATH ou de %LOCALAPPDATA%.
#
# O portao 2 saiu do medidor que eu rodava a mao. Em 11/12/2026 o oitavo corte
# do turno deixou o jogo errado desde o turno 30 e a suite de equivalencia do
# turno passou verde, porque ela olha 60 turnos com outras sementes. O log do
# medidor dentro do portao fica em build\estado_portao.txt (fora do git).
#
# Simulacao (teste de injecao, nao chama Godot, Python nem git):
#   -Simular 4c -SimularModo codigo    troca o portao 4c por uma fixture e faz a
#                                      rodada inteira passar por fixtures locais
#   -SimularModo: codigo (sai 1), vazio (sai 0 sem saida), cabeca (sai 0 com a
#   falha na PRIMEIRA linha e 40 linhas de enchimento depois), provas (so o 3:
#   AUTOTEST OK com -SimularProvas provas).
#   -SimularTudoVerde                   todos os portoes com fixture saudavel,
#                                       para provar a rodada limpa (sai 0).
#   -Simular 4e -SimularFixture <arquivo.txt>
#                                      injeta o texto do arquivo (ASCII) como
#                                      saida do portao simulado, no lugar da
#                                      fixture do comentario. E o que o teste de
#                                      injecao usa para provar o marcador com o
#                                      texto real de build\portoes_logs\.
# Tambem por ambiente: CIVPROTO_PORTOES_SIMULAR, CIVPROTO_PORTOES_MODO e
# CIVPROTO_PORTOES_TUDO_VERDE=1.
#
# Saida: codigo 0 na rodada limpa; 1 se qualquer portao ficar vermelho, com uma
# linha "FALHOU: <portao> <motivo>" por portao vermelho.

[CmdletBinding()]
param(
    [string]$Simular = "",
    [string]$SimularModo = "codigo",
    [int]$SimularProvas = 900,
    [string]$SimularFixture = "",
    [switch]$SimularTudoVerde,
    [string]$Godot = "",
    [string]$Python = "",
    [string]$LogDir = "",
    [string]$Mirror = ""
)

$ErrorActionPreference = "Continue"

# ---------------------------------------------------------------------------
# Injecao por variavel de ambiente, para o teste rodar em outro processo.
# ---------------------------------------------------------------------------
if ($Simular -eq "" -and $env:CIVPROTO_PORTOES_SIMULAR) { $Simular = $env:CIVPROTO_PORTOES_SIMULAR }
if ($SimularModo -eq "codigo" -and $env:CIVPROTO_PORTOES_MODO) { $SimularModo = $env:CIVPROTO_PORTOES_MODO }
if (-not $SimularTudoVerde -and $env:CIVPROTO_PORTOES_TUDO_VERDE -eq "1") { $SimularTudoVerde = $true }

if ($SimularModo -notin @("codigo", "vazio", "cabeca", "provas")) {
    Write-Output ("FALHOU: simulacao: modo desconhecido [" + $SimularModo + "], use codigo, vazio, cabeca ou provas")
    exit 1
}

if ($SimularFixture -ne "") {
    if ($SimularTudoVerde) {
        Write-Output "FALHOU: simulacao: -SimularFixture nao combina com -SimularTudoVerde"
        exit 1
    }
    if ($Simular -eq "") {
        Write-Output "FALHOU: simulacao: -SimularFixture exige -Simular <portao>"
        exit 1
    }
    if (-not (Test-Path -LiteralPath $SimularFixture)) {
        Write-Output ("FALHOU: simulacao: fixture nao existe " + $SimularFixture)
        exit 1
    }
}

$script:DirSimulacao = ""
$cmdExe = Join-Path $env:SystemRoot "System32\cmd.exe"

# ---------------------------------------------------------------------------
# Raiz do repositorio a partir do proprio script: nada de C:\Users\<nome>.
# ---------------------------------------------------------------------------
$raiz = Split-Path -Parent $PSScriptRoot
if (-not (Test-Path -LiteralPath (Join-Path $raiz "project.godot"))) {
    Write-Output ("FALHOU: raiz: nao achei project.godot subindo de " + $PSScriptRoot)
    exit 1
}

# Os portoes rodam com a pasta do repositorio como pasta corrente, e nao com a
# pasta de onde alguem chamou o script. O motivo e medido: chamado de fora, o 4e
# procurou `assets/modelos` a partir da pasta de fora e respondeu "FALTA" para os
# catorze modelos e "nenhuma peca encontrada", o que parece peca faltando no
# repositorio e e so pasta errada. O `CurrentDirectory` do processo e o que o
# cmd.exe filho herda.
Set-Location -LiteralPath $raiz
[Environment]::CurrentDirectory = $raiz

function Resolver-Caminho {
    param([string]$Caminho, [string]$Padrao)
    if ($Caminho -eq "") { $Caminho = $Padrao }
    if (-not [System.IO.Path]::IsPathRooted($Caminho)) { $Caminho = Join-Path $raiz $Caminho }
    return [System.IO.Path]::GetFullPath($Caminho)
}

function Caminho-Relativo {
    param([string]$Caminho)
    if ($Caminho.StartsWith($raiz, [System.StringComparison]::OrdinalIgnoreCase)) {
        return ($Caminho.Substring($raiz.Length) -replace '^[\\/]+', '')
    }
    return $Caminho
}

# ---------------------------------------------------------------------------
# Descoberta das ferramentas: sem caminho absoluto de usuario.
# ---------------------------------------------------------------------------
function Achar-Godot {
    param([string]$Informado)
    if ($Informado -ne "") { return $Informado }
    if ($env:CIVPROTO_GODOT) { return $env:CIVPROTO_GODOT }
    $base = Join-Path $env:LOCALAPPDATA "Programs\Godot"
    $exato = Join-Path $base "4.7.2\Godot_v4.7.2-stable_win64_console.exe"
    if (Test-Path -LiteralPath $exato) { return $exato }
    if (Test-Path -LiteralPath $base) {
        $achado = Get-ChildItem -LiteralPath $base -Recurse -Filter "*_console.exe" -File -ErrorAction SilentlyContinue |
            Sort-Object LastWriteTime -Descending | Select-Object -First 1
        if ($achado) { return $achado.FullName }
    }
    return ""
}

function Achar-Python {
    param([string]$Informado)
    if ($Informado -ne "") { return $Informado }
    if ($env:CIVPROTO_PYTHON) { return $env:CIVPROTO_PYTHON }
    $noPath = Get-Command "python.exe" -ErrorAction SilentlyContinue
    if ($noPath -ne $null -and $noPath.Source -ne "" -and $noPath.Source -notmatch 'WindowsApps') {
        return $noPath.Source
    }
    $base = Join-Path $env:LOCALAPPDATA "Programs\Python"
    if (Test-Path -LiteralPath $base) {
        $achado = Get-ChildItem -LiteralPath $base -Recurse -Filter "python.exe" -File -ErrorAction SilentlyContinue |
            Sort-Object FullName -Descending | Select-Object -First 1
        if ($achado) { return $achado.FullName }
    }
    return ""
}

$godotExe = Achar-Godot -Informado $Godot
$pyExe = Achar-Python -Informado $Python

$dirLogs = Resolver-Caminho -Caminho $LogDir -Padrao (Join-Path "build" "portoes_logs")
$caminhoMirror = Resolver-Caminho -Caminho $Mirror -Padrao (Join-Path "build" "portoes.txt")
New-Item -ItemType Directory -Force -Path $dirLogs | Out-Null
$dirMirror = Split-Path -Parent $caminhoMirror
if ($dirMirror -ne "") { New-Item -ItemType Directory -Force -Path $dirMirror | Out-Null }

# ---------------------------------------------------------------------------
# Definicao dos portoes.
#   Comando       array exe + argumentos (vazio quando a ferramenta nao existe)
#   ComandoErro   motivo a usar quando o Comando esta vazio
#   Marcadores    regex que TODAS precisam casar no log inteiro
#   Proibidos     regex que NENHUMA pode casar no log inteiro
#   ProvaRegex    regex com o numero de provas no grupo 1
#   ProvaSoma     true soma todas as ocorrencias; false usa a ultima
#   ProvaMinimo   minimo de provas para o portao passar (0 = so contabiliza)
#   Fixture       saida saudavel usada no modo de simulacao
#   CabecaFalha   linha de falha usada no modo "cabeca"
# ---------------------------------------------------------------------------
$cmdSuites = @((Join-Path $raiz "rodar_testes.cmd"))
$cmdValidar = @((Join-Path $raiz "validar.cmd"))
$cmdAutoteste = @()
$cmdRefs = @()
$cmdFontes = @()
$cmdTravessoes = @()
$cmdSilhuetas = @()
$cmdEstado = @()

if ($godotExe -ne "") {
    $cmdAutoteste = @($godotExe, "--path", $raiz, "--autotest", "--quit-after", "2400")
}
if ($pyExe -ne "") {
    $cmdRefs = @($pyExe, "-X", "utf8", (Join-Path $raiz "ferramentas\checar_refs.py"), "--falhar")
    $cmdFontes = @($pyExe, "-X", "utf8", (Join-Path $raiz "ferramentas\checar_fontes.py"), "--falhar")
    $cmdTravessoes = @($pyExe, "-X", "utf8", (Join-Path $raiz "ferramentas\checar_travessoes.py"), "--falhar")
    $cmdSilhuetas = @($pyExe, "-X", "utf8", (Join-Path $raiz "ferramentas\silhuetas.py"), "--portao")
    # O portao 2 roda o medidor de 200 turnos e compara as 20 assinaturas de
    # estado com tools\assinaturas_estado.txt. Passa o Godot que este script ja
    # achou, para os dois nao discordarem de caminho.
    $cmdEstado = @($pyExe, "-X", "utf8", (Join-Path $raiz "ferramentas\conferir_estado.py"), "--falhar")
    if ($godotExe -ne "") { $cmdEstado += @("--godot", $godotExe) }
}

$erroGodot = "Godot 4.7.2 nao encontrado: passe -Godot <exe> ou defina CIVPROTO_GODOT"
$erroPython = "Python nao encontrado: passe -Python <exe> ou defina CIVPROTO_PYTHON"

$defs = @(
    @{
        Id = "1"; Nome = "suites"; Titulo = "1 suites (rodar_testes.cmd)"
        Comando = $cmdSuites; ComandoErro = "rodar_testes.cmd nao existe na raiz"
        Marcadores = @("suites com falha: 0")
        Proibidos = @("falhas: [1-9]")
        ProvaRegex = 'provas: (\d+)'; ProvaSoma = $true; ProvaMinimo = 1
        ProvaNome = "provas das suites"
        Fixture = @("--- teste_retrato", "provas: 165 | falhas: 0", "TESTE DE RETRATO OK", "suites com falha: 0")
        CabecaFalha = "provas: 165 | falhas: 3"
    },
    @{
        Id = "2"; Nome = "estado"; Titulo = "2 estado (conferir_estado.py, 200 turnos)"
        Comando = $cmdEstado; ComandoErro = $erroPython
        # Marcador com os valores medidos presos de proposito: 20 pontos, 20
        # iguais, 0 divergentes. Se qualquer um mudar, o portao fica vermelho
        # para alguem conferir se a mudanca de comportamento foi querida.
        Marcadores = @('ESTADO: turnos 200, 20 ponto\(s\) de controle, 20 igual\(is\), 0 divergente\(s\)')
        Proibidos = @("DIVERGE turno", "RESULTADO: falha", "nao imprimiu a linha de resumo")
        ProvaRegex = ""; ProvaSoma = $false; ProvaMinimo = 0; ProvaNome = ""
        Fixture = @(
            "ESTADO tempo: turnos medidos 200 | p50 125.62 ms | p95 172.16 ms | max 223.07 ms | media 116.34 ms | total 23268 ms"
            "ESTADO: turnos 200, 20 ponto(s) de controle, 20 igual(is), 0 divergente(s)"
            "RESULTADO: ok"
        )
        CabecaFalha = "  DIVERGE turno 100: esperado 439c12054d309c9b, medido d1d99e147edff9b8"
    },
    @{
        Id = "3"; Nome = "autoteste"; Titulo = "3 autoteste (Godot --autotest)"
        Comando = $cmdAutoteste; ComandoErro = $erroGodot
        Marcadores = @("AUTOTEST OK")
        Proibidos = @("AUTOTEST FALHOU", "SCRIPT ERROR", "Parse Error")
        ProvaRegex = 'provas_ok=\s*(\d+)'; ProvaSoma = $false; ProvaMinimo = 901
        ProvaNome = "provas do autoteste (provas_ok=)"
        Fixture = @("log provas_ok=901 falhas=0", "AUTOTEST OK")
        CabecaFalha = "AUTOTEST FALHOU: 2 prova(s)"
    },
    @{
        Id = "4b"; Nome = "refs"; Titulo = "4b refs (checar_refs.py)"
        Comando = $cmdRefs; ComandoErro = $erroPython
        Marcadores = @("RESULTADO: ok")
        Proibidos = @("RESULTADO: falha")
        ProvaRegex = ""; ProvaSoma = $false; ProvaMinimo = 0; ProvaNome = ""
        Fixture = @("REFS: 89 arquivo(s) varrido(s), 0 referencia(s) com numero de linha, 0 arquivo(s) citado(s) que nao existe(m)", "RESULTADO: ok")
        CabecaFalha = "RESULTADO: falha"
    },
    @{
        Id = "4c"; Nome = "fontes"; Titulo = "4c fontes (checar_fontes.py)"
        Comando = $cmdFontes; ComandoErro = $erroPython
        Marcadores = @("RESULTADO: ok")
        Proibidos = @("RESULTADO: falha")
        ProvaRegex = ""; ProvaSoma = $false; ProvaMinimo = 0; ProvaNome = ""
        Fixture = @("FONTES: 42 arquivo(s) de .glb, 42 com fonte versionada, 0 sem fonte, 0 problema(s), 10 fonte(s) aposentada(s), forma presa em 0.4.1", "RESULTADO: ok")
        CabecaFalha = "RESULTADO: falha"
    },
    @{
        Id = "4d"; Nome = "travessoes"; Titulo = "4d travessoes (checar_travessoes.py)"
        Comando = $cmdTravessoes; ComandoErro = $erroPython
        Marcadores = @("RESULTADO: ok")
        Proibidos = @("RESULTADO: falha")
        ProvaRegex = ""; ProvaSoma = $false; ProvaMinimo = 0; ProvaNome = ""
        Fixture = @("TRAVESSOES: 307 arquivo(s) varrido(s), 0 travessao(oes) em 0 arquivo(s), 1 isento(s), 0 ilegivel(is)", "RESULTADO: ok")
        CabecaFalha = "RESULTADO: falha"
    },
    @{
        Id = "4e"; Nome = "silhuetas"; Titulo = "4e silhuetas (silhuetas.py --portao)"
        Comando = $cmdSilhuetas; ComandoErro = $erroPython
        # Texto copiado da rodada real (build\portoes_logs\4e-silhuetas.log).
        # Exige as DUAS linhas: a do nucleo (a medida da silhueta) e a de pares, com
        # "falhas: 0" literal. O "1" da faixa de alerta fica preso porque e valor
        # medido: se mudar, o portao fica vermelho para alguem conferir se a peca nova
        # entrou de proposito na faixa registrada. Em 12/12/2026 eram 2 pares na faixa
        # e o rebaseline das quatro pecas fracas levou para 1: `batedor` e `colono`
        # saiu da faixa (0,649 no frontal e 0,526 a 52 graus) porque o colono deixou de
        # ler como o batedor.
        Marcadores = @(
            'silhuetas: \d+ pecas, nucleo de \d+ px no frontal e de \d+ px a 52 graus'
            'silhuetas: pares de mesma peca: 0, na faixa de alerta registrada: 1, na faixa sem registro: 0, falhas: 0'
        )
        Proibidos = @("FALTA ", "nenhuma peca encontrada")
        ProvaRegex = ""; ProvaSoma = $false; ProvaMinimo = 0; ProvaNome = ""
        Fixture = @(
            "silhuetas: 14 pecas, nucleo de 87 px no frontal e de 179 px a 52 graus"
            "silhuetas: pares de mesma peca: 0, na faixa de alerta registrada: 1, na faixa sem registro: 0, falhas: 0"
            "4e: PASSOU"
        )
        CabecaFalha = "FALTA assets/modelos/teste.glb"
    },
    @{
        Id = "5"; Nome = "validar"; Titulo = "5 validar (validar.cmd)"
        Comando = $cmdValidar; ComandoErro = "validar.cmd nao existe na raiz"
        Marcadores = @("Dados validos.")
        Proibidos = @("Dados invalidos")
        ProvaRegex = ""; ProvaSoma = $false; ProvaMinimo = 0; ProvaNome = ""
        Fixture = @("validador de dados v2", "RESULTADO: ok, 0 aviso(s)", "", "Dados validos.")
        CabecaFalha = "Dados invalidos, codigo 1."
    }
)

# ---------------------------------------------------------------------------
# Execucao: o log inteiro vai para arquivo pelo redirecionamento do cmd, sem
# Select-Object -Last e sem passar pela memoria do PowerShell. O veredito le o
# arquivo inteiro de volta. O codigo de saida e o do processo filho, porque o
# cmd devolve o codigo do ultimo comando da linha.
# ---------------------------------------------------------------------------
function Executar-Portao {
    param([hashtable]$Def, [string[]]$Comando, [string]$CaminhoLog)
    if ($Comando.Count -eq 0 -or $Comando[0] -eq "") {
        return @{ Codigo = -1; Texto = ""; Erro = $Def.ComandoErro }
    }
    if (-not (Test-Path -LiteralPath $Comando[0])) {
        return @{ Codigo = -1; Texto = ""; Erro = ("nao existe " + $Comando[0]) }
    }
    $partes = @()
    foreach ($parte in $Comando) { $partes += ('"' + $parte + '"') }
    $linha = ($partes -join ' ') + ' > "' + $CaminhoLog + '" 2>&1'
    & $cmdExe /d /s /c $linha | Out-Null
    $codigo = $LASTEXITCODE
    $texto = ""
    if (Test-Path -LiteralPath $CaminhoLog) {
        $lido = Get-Content -LiteralPath $CaminhoLog -Raw -Encoding UTF8 -ErrorAction SilentlyContinue
        if ($lido -ne $null) { $texto = [string]$lido }
    } else {
        return @{ Codigo = $codigo; Texto = ""; Erro = ("o log nao foi gravado em " + $CaminhoLog) }
    }
    return @{ Codigo = $codigo; Texto = $texto; Erro = "" }
}

function Avaliar-Portao {
    param([hashtable]$Def, [int]$Codigo, [string]$Texto)
    $motivos = @()
    $provas = -1
    if ($Codigo -ne 0) { $motivos += ("saiu com codigo " + $Codigo) }
    foreach ($marcador in $Def.Marcadores) {
        if ($Texto -notmatch $marcador) { $motivos += ("sem marcador [" + $marcador + "]") }
    }
    foreach ($proibido in $Def.Proibidos) {
        if ($Texto -match $proibido) { $motivos += ("achou proibido [" + $proibido + "]") }
    }
    if ($Def.ProvaRegex -ne "") {
        $achados = [regex]::Matches($Texto, $Def.ProvaRegex)
        if ($achados.Count -eq 0) {
            $motivos += ("sem contagem de " + $Def.ProvaNome)
        } else {
            if ($Def.ProvaSoma) {
                $provas = 0
                foreach ($achado in $achados) { $provas += [int]$achado.Groups[1].Value }
            } else {
                $provas = [int]$achados[$achados.Count - 1].Groups[1].Value
            }
            if ($provas -lt $Def.ProvaMinimo) {
                $motivos += ("provas " + $provas + " < " + $Def.ProvaMinimo)
            }
        }
    }
    return @{ Motivos = $motivos; Provas = $provas }
}

# ---------------------------------------------------------------------------
# Fixtures da simulacao: um .cmd local que imprime um texto e sai com codigo
# fixo. Substitui o comando do portao sem chamar Godot, Python ou git.
# ---------------------------------------------------------------------------
function Novo-Fixture {
    param([string]$Caminho, [string[]]$Linhas, [int]$Codigo)
    $textoFixture = $Caminho + ".txt"
    if ($Linhas -eq $null -or $Linhas.Count -eq 0) {
        New-Item -ItemType File -Force -Path $textoFixture | Out-Null
    } else {
        Set-Content -LiteralPath $textoFixture -Value $Linhas -Encoding ASCII
    }
    $conteudo = @("@echo off", ('type "' + $textoFixture + '"'), ("exit /b " + $Codigo))
    Set-Content -LiteralPath $Caminho -Value $conteudo -Encoding ASCII
    return $Caminho
}

function Linhas-De-Enchimento {
    $saida = @()
    for ($i = 1; $i -le 40; $i++) { $saida += ("linha de enchimento " + $i) }
    return $saida
}

# ---------------------------------------------------------------------------
# Cabecalho.
# ---------------------------------------------------------------------------
$textoGodot = "NAO ENCONTRADO"
if ($godotExe -ne "") { $textoGodot = $godotExe }
$textoPython = "NAO ENCONTRADO"
if ($pyExe -ne "") { $textoPython = $pyExe }
$textoSimulacao = "nao"
if ($SimularTudoVerde) {
    $textoSimulacao = "todos os portoes com fixture saudavel"
} elseif ($Simular -ne "") {
    $textoSimulacao = "portao " + $Simular + ", modo " + $SimularModo
    if ($SimularFixture -ne "") { $textoSimulacao = "portao " + $Simular + ", fixture " + $SimularFixture }
}
$idValido = $false
foreach ($def in $defs) { if ($def.Id -eq $Simular) { $idValido = $true } }
if ($Simular -ne "" -and -not $idValido) {
    Write-Output ("FALHOU: simulacao: portao [" + $Simular + "] nao existe, use 1, 2, 3, 4b, 4c, 4d, 4e ou 5")
    exit 1
}

$linhasMirror = @()
$linhasMirror += "# Portoes do CivProto: espelho da rodada"
$linhasMirror += ("# data: " + (Get-Date -Format "yyyy-MM-dd HH:mm:ss"))
$linhasMirror += ("# raiz: " + $raiz)
$linhasMirror += ("# godot: " + $textoGodot)
$linhasMirror += ("# python: " + $textoPython)
$linhasMirror += ("# simulacao: " + $textoSimulacao)
$linhasMirror += "# veredito: codigo de saida e marcador no log inteiro de cada portao"
$linhasMirror += ("# logs: " + (Caminho-Relativo $dirLogs))
$linhasMirror += ""

Write-Output ("portoes: raiz " + $raiz)
Write-Output ("portoes: godot " + $textoGodot)
Write-Output ("portoes: python " + $textoPython)
Write-Output ("portoes: simulacao " + $textoSimulacao)

# ---------------------------------------------------------------------------
# Rodada.
# ---------------------------------------------------------------------------
if ($Simular -ne "" -or $SimularTudoVerde) {
    $script:DirSimulacao = Join-Path $env:TEMP ("civproto-portoes-sim-" + [guid]::NewGuid().ToString("N").Substring(0, 8))
    New-Item -ItemType Directory -Force -Path $script:DirSimulacao | Out-Null
}

$falhas = 0
foreach ($def in $defs) {
    $comando = $def.Comando
    if ($Simular -ne "" -or $SimularTudoVerde) {
        $linhas = $def.Fixture
        $codigoSim = 0
        if ($Simular -ne "" -and $Simular -eq $def.Id) {
            if ($SimularModo -eq "codigo") {
                $codigoSim = 1
            } elseif ($SimularModo -eq "vazio") {
                $linhas = @()
                $codigoSim = 0
            } elseif ($SimularModo -eq "cabeca") {
                $linhas = @($def.CabecaFalha) + (Linhas-De-Enchimento) + @($def.Fixture)
                $codigoSim = 0
            } else {
                $linhas = @(("log provas_ok=" + $SimularProvas + " falhas=0"), "AUTOTEST OK")
                $codigoSim = 0
            }
            if ($SimularFixture -ne "") {
                $linhas = @(Get-Content -LiteralPath $SimularFixture -Encoding UTF8)
                $codigoSim = 0
            }
        }
        $arquivoFixture = Join-Path $script:DirSimulacao ($def.Id + "-" + $def.Nome + ".cmd")
        $comando = @((Novo-Fixture -Caminho $arquivoFixture -Linhas $linhas -Codigo $codigoSim))
    }

    $caminhoLog = Join-Path $dirLogs ($def.Id + "-" + $def.Nome + ".log")
    Write-Output ("rodando " + $def.Titulo + " ...")
    $exec = Executar-Portao -Def $def -Comando $comando -CaminhoLog $caminhoLog

    $motivos = @()
    $provas = -1
    if ($exec.Erro -ne "") {
        $motivos = @($exec.Erro)
    } else {
        $avaliacao = Avaliar-Portao -Def $def -Codigo $exec.Codigo -Texto $exec.Texto
        $motivos = @($avaliacao.Motivos)
        $provas = $avaliacao.Provas
    }

    $relLog = Caminho-Relativo $caminhoLog
    if ($motivos.Count -eq 0) {
        $extra = ""
        if ($provas -ge 0) { $extra = " | provas: " + $provas }
        $linhaOk = "[OK] " + $def.Id + " " + $def.Nome + " | codigo " + $exec.Codigo + $extra + " | log: " + $relLog
        Write-Output $linhaOk
        $linhasMirror += $linhaOk
    } else {
        $falhas++
        $motivo = $motivos -join "; "
        $linhaFalha = "[FALHOU] " + $def.Id + " " + $def.Nome + " | codigo " + $exec.Codigo + " | motivos: " + $motivo + " | log: " + $relLog
        $linhaResumo = "FALHOU: " + $def.Id + " " + $def.Nome + ": " + $motivo
        Write-Output $linhaFalha
        Write-Output $linhaResumo
        $linhasMirror += $linhaFalha
        $linhasMirror += $linhaResumo
    }
}

# ---------------------------------------------------------------------------
# Fechamento: espelho, resumo e codigo de saida.
# ---------------------------------------------------------------------------
$linhasMirror += ""
$resumo = "RESULTADO: ok"
if ($falhas -gt 0) { $resumo = "RESULTADO: falha (" + $falhas + " portao(oes))" }
$linhasMirror += $resumo
Set-Content -LiteralPath $caminhoMirror -Value $linhasMirror -Encoding UTF8

Write-Output ("portoes: espelho em " + (Caminho-Relativo $caminhoMirror))
Write-Output $resumo

if ($script:DirSimulacao -ne "" -and (Test-Path -LiteralPath $script:DirSimulacao)) {
    Remove-Item -LiteralPath $script:DirSimulacao -Recurse -Force -ErrorAction SilentlyContinue
}
if ($falhas -gt 0) { exit 1 }
exit 0
