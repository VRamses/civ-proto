# tools/teste_distribuir.ps1
# Prova a poda de zips do distribuir.ps1 sem ssh: extrai a funcao real do script e a chama com
# listagens e remocoes simuladas. Cobre o CRLF que voltava do ssh, o caminho completo que o ls
# devolve quando recebe o padrao absoluto e a segunda listagem que confere a remocao.
#
# Uso: powershell -NoProfile -ExecutionPolicy Bypass -File tools\teste_distribuir.ps1
# Saida: "DISTRIBUIR: OK (n provas)" e codigo 0; em falha, "FALHOU: ..." e codigo 1.

$ErrorActionPreference = "Stop"
$raiz = Split-Path -Parent $PSScriptRoot
$arquivo = Join-Path $raiz "ferramentas\distribuir.ps1"
$provas = 0

function Falhar([string]$texto) {
    throw ("FALHAR: " + $texto)
}

function Ok([bool]$condicao, [string]$nome) {
    if (-not $condicao) { throw ("FALHOU: " + $nome) }
    $script:provas++
    Write-Host ("ok " + $nome)
}

function NovoEstado([string[]]$nomes) {
    $estado = New-Object System.Collections.Generic.List[string]
    foreach ($nome in $nomes) { [void]$estado.Add($nome.Trim()) }
    return ,$estado
}

function CriarListar($estado, [switch]$Crlf, [switch]$Caminho) {
    return {
        foreach ($nome in $estado) {
            $linha = $nome.Trim()
            if ($Caminho -and -not $linha.StartsWith("/")) { $linha = "/srv/civproto/" + $linha }
            if ($Crlf) { $linha + "`r`n" } else { $linha }
        }
    }
}

function CriarRemover($estado, $log, [int]$codigo = 0, [bool]$apagar = $true) {
    return {
        param($alvo)
        $log.chamadas += $alvo
        $nome = Split-Path -Leaf $alvo
        for ($i = 0; $i -lt $estado.Count; $i++) {
            if ((Split-Path -Leaf $estado[$i]) -eq $nome) {
                if ($apagar) { $estado.RemoveAt($i) }
                break
            }
        }
        return $codigo
    }
}

function ChamarPoda($estado, $linhas, [string]$versao, [int]$manter, $log, [int]$codigo = 0, [bool]$apagar = $true, [switch]$CrlfLista, [switch]$Caminho) {
    $listar = CriarListar $estado -Crlf:$CrlfLista -Caminho:$Caminho
    $remover = CriarRemover $estado $log $codigo $apagar
    return PodarZipsAntigos -Linhas $linhas -Versao $versao -Destino "/srv/civproto" -ZipsMantidos $manter -Listar $listar -Remover $remover
}

# Extrai a funcao PodarZipsAntigos do script real, sem executar o corpo do distribuir.ps1.
$tokens = $null
$erros = $null
$ast = [System.Management.Automation.Language.Parser]::ParseFile($arquivo, [ref]$tokens, [ref]$erros)
if ($erros.Count -gt 0) {
    Write-Host ("FALHOU: distribuir.ps1 nao compila: " + $erros[0].Message)
    exit 1
}
$funcao = $ast.Find({ param($no) ($no -is [System.Management.Automation.Language.FunctionDefinitionAst]) -and ($no.Name -eq "PodarZipsAntigos") }, $true)
if ($null -eq $funcao) {
    Write-Host "FALHOU: PodarZipsAntigos nao foi encontrada em distribuir.ps1"
    exit 1
}
. ([scriptblock]::Create($funcao.Extent.Text))
Ok $true "funcao PodarZipsAntigos extraida do script real"

# 1. Lista com CRLF: o zip atual e o mais novo antigo ficam, o mais velho sai com caminho limpo.
$estado = NovoEstado @("CivProto-1.2.0.zip", "CivProto-1.1.0.zip", "CivProto-1.0.0.zip")
$log = @{ chamadas = @() }
$linhas = @("CivProto-1.2.0.zip`r`n", "CivProto-1.1.0.zip`r`n", "CivProto-1.0.0.zip`r`n")
$saida = @(ChamarPoda $estado $linhas "1.2.0" 2 $log -CrlfLista)
Ok ($saida.Count -eq 1 -and $saida[0] -eq "CivProto-1.0.0.zip") "CRLF: remove so o zip mais velho"
Ok ($log.chamadas.Count -eq 1 -and $log.chamadas[0] -eq "/srv/civproto/CivProto-1.0.0.zip") "CRLF: caminho do rm sai sem CR"
Ok ($log.chamadas[0] -notmatch "`r") "CRLF: nenhum CR no comando"
Ok ($estado.Contains("CivProto-1.2.0.zip") -and $estado.Contains("CivProto-1.1.0.zip") -and -not $estado.Contains("CivProto-1.0.0.zip")) "CRLF: estado do servidor confere"

# 2. Com quatro zips antigos, mantem so o mais novo deles.
$estado = NovoEstado @("CivProto-1.2.0.zip", "CivProto-1.1.0.zip", "CivProto-1.0.1.zip", "CivProto-1.0.0.zip")
$log = @{ chamadas = @() }
$linhas = @("CivProto-1.2.0.zip", "CivProto-1.1.0.zip", "CivProto-1.0.1.zip", "CivProto-1.0.0.zip")
$saida = @(ChamarPoda $estado $linhas "1.2.0" 2 $log)
Ok ($saida.Count -eq 2 -and $saida[0] -eq "CivProto-1.0.1.zip" -and $saida[1] -eq "CivProto-1.0.0.zip") "quatro zips: remove os dois mais velhos"
Ok ($estado.Contains("CivProto-1.2.0.zip") -and $estado.Contains("CivProto-1.1.0.zip")) "quatro zips: atual e mais novo antigo ficam"

# 3. ZipsMantidos 1 nao guarda nenhum antigo.
$estado = NovoEstado @("CivProto-1.2.0.zip", "CivProto-1.1.0.zip", "CivProto-1.0.0.zip")
$log = @{ chamadas = @() }
$linhas = @("CivProto-1.2.0.zip", "CivProto-1.1.0.zip", "CivProto-1.0.0.zip")
$saida = @(ChamarPoda $estado $linhas "1.2.0" 1 $log)
Ok ($saida.Count -eq 2 -and $estado.Count -eq 1 -and $estado.Contains("CivProto-1.2.0.zip")) "ZipsMantidos 1: so o atual fica"

# 4. Sem sobra, nao chama rm.
$estado = NovoEstado @("CivProto-1.2.0.zip", "CivProto-1.1.0.zip")
$log = @{ chamadas = @() }
$linhas = @("CivProto-1.2.0.zip", "CivProto-1.1.0.zip")
$saida = @(ChamarPoda $estado $linhas "1.2.0" 2 $log)
Ok ($saida.Count -eq 0 -and $log.chamadas.Count -eq 0 -and $estado.Count -eq 2) "sem sobra: nenhum rm"

# 5. Nomes fora do padrao nao entram na poda.
$estado = NovoEstado @("CivProto-1.2.0.zip", "CivProto-1.1.0.zip", "CivProto-1.0.0.zip")
$log = @{ chamadas = @() }
$linhas = @("CivProto-1.2.0.zip", "CivProto-1.1.0.zip", "CivProto-1.0.0.zip", "LEIA-ME.md", "CivProto-test.zip", "CivProto-1.0.0.zip.bak")
$saida = @(ChamarPoda $estado $linhas "1.2.0" 2 $log)
Ok ($saida.Count -eq 1 -and $saida[0] -eq "CivProto-1.0.0.zip") "nomes fora do padrao ignorados"

# 6. rm com codigo diferente de zero falha com o nome do arquivo.
$estado = NovoEstado @("CivProto-1.2.0.zip", "CivProto-1.1.0.zip", "CivProto-1.0.0.zip")
$log = @{ chamadas = @() }
$linhas = @("CivProto-1.2.0.zip", "CivProto-1.1.0.zip", "CivProto-1.0.0.zip")
$mensagem = ""
try {
    ChamarPoda $estado $linhas "1.2.0" 2 $log -codigo 1 | Out-Null
} catch {
    $mensagem = $_.Exception.Message
}
Ok ($mensagem -match "nao consegui remover CivProto-1.0.0.zip") "rm com codigo 1 falha com o nome"

# 7. Se o arquivo continua na listagem, a poda falha em vez de mentir.
$estado = NovoEstado @("CivProto-1.2.0.zip", "CivProto-1.1.0.zip", "CivProto-1.0.0.zip")
$log = @{ chamadas = @() }
$linhas = @("CivProto-1.2.0.zip", "CivProto-1.1.0.zip", "CivProto-1.0.0.zip")
$mensagem = ""
try {
    ChamarPoda $estado $linhas "1.2.0" 2 $log -apagar $false -CrlfLista -Caminho | Out-Null
} catch {
    $mensagem = $_.Exception.Message
}
Ok ($mensagem -match "continua no servidor") "arquivo que resiste ao rm falha na conferencia, mesmo com caminho completo"

# 8. O ls com padrao absoluto devolve caminho completo nas duas listagens: a poda tem de reconhecer
#    o nome, remover o zip mais velho e ainda conferir a ausencia pela segunda listagem.
$estado = NovoEstado @("/srv/civproto/CivProto-1.3.0.zip", "/srv/civproto/CivProto-1.2.0.zip", "/srv/civproto/CivProto-1.1.0.zip")
$log = @{ chamadas = @() }
$linhas = @(
    "/srv/civproto/CivProto-1.3.0.zip`r`n",
    "/srv/civproto/CivProto-1.2.0.zip`r`n",
    "/srv/civproto/CivProto-1.1.0.zip`r`n"
)
$saida = @(ChamarPoda $estado $linhas "1.3.0" 2 $log -CrlfLista -Caminho)
Ok ($saida.Count -eq 1 -and $saida[0] -eq "CivProto-1.1.0.zip") "caminhos completos: remove so o zip mais velho"
Ok ($log.chamadas.Count -eq 1 -and $log.chamadas[0] -eq "/srv/civproto/CivProto-1.1.0.zip") "caminhos completos: rm recebe o alvo certo"
Ok ($estado.Count -eq 2 -and ($estado -contains "/srv/civproto/CivProto-1.3.0.zip") -and ($estado -contains "/srv/civproto/CivProto-1.2.0.zip")) "caminhos completos: estado do servidor confere"

Write-Host ("DISTRIBUIR: OK (" + $provas + " provas)")
exit 0
