<#
Publica uma versao do jogo para quem testa.

Um comando faz a build e o envio: sobe a versao no project.godot, exporta o executavel, empacota o
zip, escreve o manifesto versao.json e manda os dois arquivos para o servidor, que serve a pasta por
HTTPS. O jogo no menu principal le esse manifesto e, quando a versao de la for maior que a dele,
oferece o download.

O manifesto e a unica coisa que o jogo le: as chaves sao `versao`, `download` e `notas`, e a
comparacao e por numero de versao, nao por data. Sempre suba os dois arquivos na mesma chamada, para
nunca existir manifesto apontando para zip que ainda nao chegou.

Exemplos:
  .\ferramentas\distribuir.ps1 -Versao 1.0.1 -Notas "inspecao da casa e arvores na floresta" -Servidor usuario@host
  .\ferramentas\distribuir.ps1 -Versao 1.0.1 -SemEnviar

O destino ssh vem sempre por -Servidor: o endereco do servidor proprio nao fica neste arquivo,
porque o repositorio e publico desde 13/12/2026.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$Versao,
    [string]$Notas = "",
    [switch]$SemEnviar,
    [string]$Servidor = "",
    [string]$Destino = "/srv/civproto",
    [string]$Endereco = "https://servidor.tail056d02.ts.net",
    [int]$ZipsMantidos = 2
)

$ErrorActionPreference = "Stop"
$raiz = Split-Path -Parent $PSScriptRoot
$build = Join-Path $raiz "build"
$projeto = Join-Path $raiz "project.godot"
$exe = Join-Path $build "CivProto.exe"
$zip = Join-Path $build ("CivProto-{0}.zip" -f $Versao)
$manifesto = Join-Path $build "versao.json"
$utf8 = New-Object System.Text.UTF8Encoding($false)

function Falhar([string]$texto) {
    Write-Host ("ERRO: " + $texto) -ForegroundColor Red
    exit 1
}

function Passo([string]$texto) {
    Write-Host ("==> " + $texto) -ForegroundColor Cyan
}

# A lista do ssh chega com CRLF no PowerShell do Windows; o CR entrava no nome do arquivo, o rm
# remoto falhava calado e o script ainda escrevia "removido". Aqui a lista e limpa, o codigo do rm
# e conferido e uma segunda listagem prova que os arquivos realmente sumiram.
function PodarZipsAntigos {
    param(
        [string[]]$Linhas,
        [string]$Versao,
        [string]$Destino,
        [int]$ZipsMantidos,
        [scriptblock]$Listar,
        [scriptblock]$Remover
    )
    $nomeAtual = "CivProto-" + $Versao + ".zip"
    # O ls roda com o caminho absoluto no padrao, entao devolve "/srv/civproto/CivProto-x.y.z.zip" e
    # nao so o nome. Comparar o texto inteiro com o regex de nome fazia a lista inteira ser ignorada
    # em silencio: nenhum zip era podado e o script ainda dizia que a poda tinha rodado. Aqui o
    # caminho e reduzido ao nome antes do filtro, nas duas listagens (a de entrada e a de conferencia).
    $limpos = @($Linhas | ForEach-Object { $_.Trim() } | ForEach-Object { ($_ -split '[\\/]')[-1] } | Where-Object { $_ -match '^CivProto-\d+\.\d+\.\d+\.zip$' })
    $antigos = @($limpos | Where-Object { $_ -ne $nomeAtual })
    $sobra = @()
    if ($antigos.Count -gt ($ZipsMantidos - 1)) {
        $sobra = @($antigos[($ZipsMantidos - 1)..($antigos.Count - 1)])
    }
    foreach ($velho in $sobra) {
        $alvo = $Destino.TrimEnd("/") + "/" + $velho
        $codigo = & $Remover $alvo
        if ($codigo -ne 0) { Falhar ("nao consegui remover " + $velho + " (codigo " + $codigo + ")") }
    }
    if ($sobra.Count -gt 0) {
        $depois = @(& $Listar | ForEach-Object { $_.Trim() } | ForEach-Object { ($_ -split '[\\/]')[-1] } | Where-Object { $_ -match '^CivProto-\d+\.\d+\.\d+\.zip$' })
        foreach ($velho in $sobra) {
            if ($depois -contains $velho) {
                Falhar ("a poda disse remover " + $velho + ", mas ele continua no servidor")
            }
        }
        foreach ($velho in $sobra) {
            Write-Host ("    removido " + $velho)
        }
    }
    return $sobra
}

# A versao vai para tres lugares: project.godot, o nome do zip e o manifesto. Exigir o formato de tres
# numeros impede que um "1.1" no manifesto vire comparacao errada no jogo.
if ($Versao -notmatch '^\d+\.\d+\.\d+$') {
    Falhar "versao fora do formato numero.numero.numero: $Versao"
}
if ($ZipsMantidos -lt 1) { Falhar "ZipsMantidos precisa ser pelo menos 1" }
if (-not (Test-Path $projeto)) { Falhar "project.godot nao encontrado em $raiz" }
if (-not (Test-Path $build)) { New-Item -ItemType Directory -Path $build | Out-Null }

Passo ("subindo a versao do projeto para " + $Versao)
$texto = [IO.File]::ReadAllText($projeto)
$antes = [regex]::Match($texto, 'config/version="[^"]*"').Value
if ([string]::IsNullOrEmpty($antes)) { Falhar "config/version ausente em project.godot" }
$depois = 'config/version="' + $Versao + '"'
$novo = $texto.Replace($antes, $depois)
if ($novo -ne $texto) {
    [IO.File]::WriteAllText($projeto, $novo, $utf8)
    Write-Host ("    " + $antes + " -> " + $depois)
} else {
    Write-Host ("    ja estava em " + $Versao)
}

Passo "exportando o executavel"
if (Test-Path $exe) { Remove-Item $exe -Force }
# O Godot escreve banner e aviso de varredura no stderr, e com $ErrorActionPreference = "Stop" isso
# derrubaria o script antes de ele ler o codigo de saida. As duas saidas vao para o log e quem decide
# o resultado e o codigo do exportador, que e o mesmo criterio do portao.
$anterior = $ErrorActionPreference
$ErrorActionPreference = "Continue"
& cmd /c ('"' + (Join-Path $raiz "exportar.cmd") + '"') 2>&1 | Out-Host
$codigoDoExport = $LASTEXITCODE
$ErrorActionPreference = $anterior
if ($codigoDoExport -ne 0) { Falhar ("exportacao devolveu codigo " + $codigoDoExport) }
if (-not (Test-Path $exe)) { Falhar "o export nao gerou o executavel" }
$tamanhoExe = (Get-Item $exe).Length
if ($tamanhoExe -lt 50MB) { Falhar ("executavel pequeno demais: " + $tamanhoExe + " bytes") }
Write-Host ("    " + [math]::Round($tamanhoExe / 1MB, 1) + " MB")

Passo "empacotando o zip"
if (Test-Path $zip) { Remove-Item $zip -Force }
Compress-Archive -Path $exe -DestinationPath $zip -CompressionLevel Optimal
$tamanhoZip = (Get-Item $zip).Length
Write-Host ("    " + (Split-Path -Leaf $zip) + " com " + [math]::Round($tamanhoZip / 1MB, 1) + " MB")

Passo "escrevendo o manifesto"
# O manifesto e escrito a mao, e nao por ConvertTo-Json, por dois motivos: o jogo le este arquivo e
# uma nota com quebra de linha ou barra invertida nao pode quebrar o JSON, e o texto do arquivo tem
# de sair com fim de linha LF, que e o padrao do resto do projeto.
function Escapar([string]$texto) {
    $s = $texto.Replace('\', '\\').Replace('"', '\"')
    $s = $s.Replace("`r", ' ').Replace("`n", ' ').Replace("`t", ' ')
    return $s.Trim()
}
$enderecoDoZip = $Endereco.TrimEnd("/") + "/CivProto-" + $Versao + ".zip"
$json = "{`n  ""versao"": ""$Versao"",`n  ""download"": ""$enderecoDoZip"",`n  ""notas"": """ +
    (Escapar $Notas) + """`n}`n"
[IO.File]::WriteAllText($manifesto, $json, $utf8)
Get-Content $manifesto | ForEach-Object { Write-Host ("    " + $_) }

if ($SemEnviar) {
    Write-Host ""
    Write-Host "Modo -SemEnviar: nada foi para o servidor." -ForegroundColor Yellow
    Write-Host ("Para publicar: .\ferramentas\distribuir.ps1 -Versao " + $Versao + " -Notas `"...`"")
    exit 0
}

if ($Servidor -eq "") {
    Falhar "informe o destino ssh do servidor em -Servidor, no formato usuario@host. O endereco nao fica escrito neste arquivo desde 13/12/2026, porque o repositorio passou a ser publico e alvo de ssh de servidor proprio nao se publica"
}

Passo ("enviando para " + $Servidor + ":" + $Destino)
# Mesmo motivo do exportador: ssh e scp escrevem progresso e aviso no stderr, e o criterio de falha
# aqui e o codigo de saida, nao a existencia de texto na saida de erro.
$anterior = $ErrorActionPreference
$ErrorActionPreference = "Continue"
& ssh $Servidor ("mkdir -p " + $Destino)
$codigoDoSsh = $LASTEXITCODE
if ($codigoDoSsh -eq 0) {
    & scp $zip $manifesto ($Servidor + ":" + $Destino + "/")
    $codigoDoScp = $LASTEXITCODE
} else {
    $codigoDoScp = 0
}
$ErrorActionPreference = $anterior
if ($codigoDoSsh -ne 0) { Falhar "ssh falhou ao preparar a pasta do servidor" }
if ($codigoDoScp -ne 0) { Falhar "scp falhou no envio" }

Passo "limpando zips antigos"
$pasta = $Destino.TrimEnd("/")
$lista = & ssh $Servidor ("ls -1t '" + $pasta + "'/CivProto-*.zip 2>/dev/null || true")
$listar = { & ssh $Servidor ("ls -1t '" + $pasta + "'/CivProto-*.zip 2>/dev/null || true") }
$remover = {
    param($alvo)
    & ssh $Servidor ("rm -f '" + $alvo + "'") | Out-Null
    return $LASTEXITCODE
}
PodarZipsAntigos -Linhas $lista -Versao $Versao -Destino $Destino -ZipsMantidos $ZipsMantidos -Listar $listar -Remover $remover | Out-Null
& ssh $Servidor ("ls -la '" + $pasta + "'") | ForEach-Object { $_.TrimEnd() } | Out-Host

Passo "conferindo o manifesto publicado"
$publico = $Endereco.TrimEnd("/") + "/versao.json"
try {
    $resposta = Invoke-WebRequest -Uri $publico -UseBasicParsing -TimeoutSec 20
    $lido = $resposta.Content | ConvertFrom-Json
    if ($lido.versao -ne $Versao) { Falhar ("o manifesto no ar diz " + $lido.versao) }
    $cabeca = Invoke-WebRequest -Uri $lido.download -Method Head -UseBasicParsing -TimeoutSec 20
    Write-Host ("    manifesto respondeu " + $resposta.StatusCode + " em " + $publico)
    Write-Host ("    zip responde " + $cabeca.StatusCode + ": " + $lido.download)
} catch {
    Write-Host ("    AVISO: o endereco publico nao respondeu: " + $_.Exception.Message) -ForegroundColor Yellow
    Write-Host "    Confira o funnel do tailscale antes de avisar quem testa."
}

Write-Host ""
Write-Host ("Publicado: " + $Versao) -ForegroundColor Green
