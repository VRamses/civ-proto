#Requires -Version 5.1
<#
Monta e comprime o pacote que vai para quem testa.

O pacote e uma pasta com o executavel, o guia e as licencas das fontes, mais um zip do lado de fora:

  build\pacote\CivProto-<data>\CivProto.exe
  build\pacote\CivProto-<data>\LEIA-ME.md
  build\pacote\CivProto-<data>\LICENCAS-FONTES.txt   (so quando ha licenca de fonte no projeto)
  build\pacote\CivProto-<data>.zip

Este script nao compila: o executavel tem de existir antes, gerado por exportar.cmd. Ele so copia o que
ja esta pronto, escreve o LEIA-ME a partir de docs\como-jogar.md e junta as licencas das fontes.

A data no nome do pacote e aaaaammdd e vem do dia de hoje quando ninguem passa nada:

  .\ferramentas\embalar.ps1
  .\ferramentas\embalar.ps1 -Data 20261210
#>
[CmdletBinding()]
param(
    [string]$Data = (Get-Date -Format "yyyyMMdd")
)

$ErrorActionPreference = "Stop"
$raiz = Split-Path -Parent $PSScriptRoot
$build = Join-Path $raiz "build"
$exe = Join-Path $build "CivProto.exe"
$guia = Join-Path $raiz "docs\como-jogar.md"
$fontes = Join-Path $raiz "assets\ui\fontes"
$pacote = Join-Path $build "pacote"
$nome = "CivProto-" + $Data
$pasta = Join-Path $pacote $nome
$zip = Join-Path $pacote ($nome + ".zip")
$utf8 = New-Object System.Text.UTF8Encoding($false)

function Falhar([string]$texto) {
    Write-Host ("ERRO: " + $texto) -ForegroundColor Red
    exit 1
}

function Passo([string]$texto) {
    Write-Host ("==> " + $texto) -ForegroundColor Cyan
}

# Tamanho em MB, com uma casa, e em KB quando o arquivo e pequeno: um guia de 9 KB nao pode sair como
# "0.0 MB" no relatorio de quem embala.
function Mb([long]$bytes) {
    $invariante = [System.Globalization.CultureInfo]::InvariantCulture
    if ($bytes -lt 1MB) {
        return ([math]::Round($bytes / 1KB, 1)).ToString("N1", $invariante) + " KB"
    }
    return ([math]::Round($bytes / 1MB, 1)).ToString("N1", $invariante) + " MB"
}

# A data vira nome de pasta, nome de zip e nome do pacote. Formato livre deixaria dois pacotes
# diferentes com a mesma cara e um "10/12" no lugar de "20261210".
if ($Data -notmatch '^\d{8}$') {
    Falhar ("data fora do formato aaaaammdd: " + $Data)
}

if (-not (Test-Path $exe)) {
    Falhar ("build\CivProto.exe nao encontrado. Rode exportar.cmd antes de embalar. Procurado em " + $exe)
}
if (-not (Test-Path $guia)) {
    Falhar ("docs\como-jogar.md nao encontrado em " + $guia)
}

$tamanhoExe = (Get-Item $exe).Length
if ($tamanhoExe -lt 20MB) {
    Write-Host ("    AVISO: o executavel tem so " + (Mb $tamanhoExe) + ", menor que o normal.") -ForegroundColor Yellow
}

# O guia e texto de jogador e a regra do projeto proibe travessao. Conferir aqui evita descobrir isso
# depois de o zip ja ter saido da maquina.
$textoDoGuia = [IO.File]::ReadAllText($guia, [System.Text.Encoding]::UTF8)
if ($textoDoGuia.Contains([string][char]0x2014)) {
    Falhar "docs\como-jogar.md tem travessao (U+2014). Corrija antes de embalar."
}

Passo ("montando " + $pasta)
if (-not (Test-Path $pacote)) {
    New-Item -ItemType Directory -Path $pacote | Out-Null
}
# A pasta e sempre refeita do zero: sobra de uma rodada anterior nao pode entrar no zip de hoje.
if (Test-Path $pasta) {
    $alvo = (Resolve-Path $pasta).Path
    $prefixo = $pacote.TrimEnd([IO.Path]::DirectorySeparatorChar) + [IO.Path]::DirectorySeparatorChar
    if (-not $alvo.StartsWith($prefixo, [StringComparison]::OrdinalIgnoreCase)) {
        Falhar ("recusando apagar pasta fora de build\pacote: " + $alvo)
    }
    Remove-Item $alvo -Recurse -Force
}
New-Item -ItemType Directory -Path $pasta | Out-Null

Passo "copiando o executavel"
$exeNoPacote = Join-Path $pasta "CivProto.exe"
Copy-Item $exe $exeNoPacote -Force
Write-Host ("    CivProto.exe com " + (Mb (Get-Item $exeNoPacote).Length))

Passo "copiando o guia como LEIA-ME.md"
$leiaMe = Join-Path $pasta "LEIA-ME.md"
[IO.File]::WriteAllText($leiaMe, $textoDoGuia, $utf8)
Write-Host ("    LEIA-ME.md com " + (Mb (Get-Item $leiaMe).Length))

# Licenca de fonte e obrigacao da licenca, entao ela entra no pacote. Sao arquivos de terceiro e vao
# inteiros, um atras do outro, com o nome do arquivo na frente para a origem nao se perder.
Passo "juntando as licencas das fontes"
$licencas = @()
if (Test-Path $fontes) {
    $licencas = @(Get-ChildItem -Path $fontes -Filter "LICENCA-*.txt" -File | Sort-Object Name)
}
if ($licencas.Count -eq 0) {
    Write-Host "    nenhuma licenca em assets\ui\fontes, o arquivo nao entra no pacote" -ForegroundColor Yellow
} else {
    $partes = @("Licencas das fontes usadas na interface do Civ Proto.", "")
    foreach ($arquivo in $licencas) {
        $corpo = [IO.File]::ReadAllText($arquivo.FullName, [System.Text.Encoding]::UTF8).TrimEnd()
        $partes += ("== " + $arquivo.Name + " ==")
        $partes += ""
        $partes += $corpo
        $partes += ""
    }
    $arquivoDeLicencas = Join-Path $pasta "LICENCAS-FONTES.txt"
    [IO.File]::WriteAllText($arquivoDeLicencas, ($partes -join "`r`n") + "`r`n", $utf8)
    Write-Host ("    LICENCAS-FONTES.txt com " + $licencas.Count + " licenca(s)")
    foreach ($arquivo in $licencas) {
        Write-Host ("      " + $arquivo.Name)
    }
}

Passo "conferindo a pasta"
$conteudo = @(Get-ChildItem -Path $pasta -File)
foreach ($arquivo in $conteudo) {
    Write-Host ("    " + $arquivo.Name + "  " + (Mb $arquivo.Length))
}
if (-not (Test-Path (Join-Path $pasta "CivProto.exe"))) {
    Falhar "a pasta do pacote ficou sem o CivProto.exe"
}
if (-not (Test-Path (Join-Path $pasta "LEIA-ME.md"))) {
    Falhar "a pasta do pacote ficou sem o LEIA-ME.md"
}

Passo "comprimindo"
if (Test-Path $zip) {
    Remove-Item $zip -Force
}
# A pasta inteira entra no zip, e nao os arquivos soltos: quem extrai fica com uma pasta so, com nome
# igual ao do pacote.
Compress-Archive -Path $pasta -DestinationPath $zip -CompressionLevel Optimal -Force
if (-not (Test-Path $zip)) {
    Falhar "o Compress-Archive nao gerou o zip"
}
$tamanhoZip = (Get-Item $zip).Length

Write-Host ""
Write-Host ("Pacote pronto: " + $pasta) -ForegroundColor Green
Write-Host ("Zip: " + $zip) -ForegroundColor Green
Write-Host ("Tamanho: " + (Mb $tamanhoZip) + ", " + $conteudo.Count + " arquivo(s) na pasta") -ForegroundColor Green
Write-Host ("Mande o zip para quem vai testar. Dentro dele ja vao o executavel, o LEIA-ME e as licencas.")
exit 0
