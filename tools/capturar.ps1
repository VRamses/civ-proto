# Captura uma tela do jogo com prazo e sem deixar janela cinza para tras.
#
# Duas travas:
# 1. antes de abrir janela, confere se os scripts compilam (--check-only, sem janela). Erro de
#    sintaxe deixa o motor com uma janela cinza que nunca fecha, e foi assim que uma captura
#    ficou cinco minutos travando o terminal.
# 2. o processo tem prazo. Estourou, mata por PID, sem esperar o dono da sessao interromper.
#
# Uso: tools\capturar.ps1 -Nome hud-lista-filtrada.png -Flags "--cidade --lista"
param(
	[string]$Nome,
	[string]$Flags = "",
	[int]$Limite = 150
)

$raiz = Split-Path -Parent $PSScriptRoot
$godot = Join-Path $env:LOCALAPPDATA "Programs\Godot\4.7.2\Godot_v4.7.2-stable_win64_console.exe"
if (-not (Test-Path $godot)) { "sem Godot em $godot"; exit 2 }

$pasta = Join-Path $env:TEMP "civproto-capturas"
New-Item -ItemType Directory -Force -Path $pasta | Out-Null
$log = Join-Path $pasta "$Nome.txt"

# 1. Os scripts compilam? O main.gd puxa a cena inteira, entao um erro nele basta.
$check = & $godot --headless --path $raiz --check-only --script res://scripts/main.gd 2>&1
if ($check -match "Parse Error|SCRIPT ERROR") {
	"NAO CAPTUROU: o main.gd nao compila"
	($check | Select-String -Pattern "Parse Error|SCRIPT ERROR|at:" | ForEach-Object { $_.Line }) -join "`n"
	exit 1
}

# 2. Janela com prazo: sem isso, um erro de sintaxe deixa a janela cinza aberta e o terminal preso.
$argumentos = @("--path", $raiz, "--shot=capturas/$Nome", "--res=1600x900")
foreach ($bandeira in ($Flags -split "\s+" | Where-Object { $_ })) { $argumentos += $bandeira }
$proc = Start-Process -FilePath $godot -ArgumentList $argumentos -PassThru `
	-RedirectStandardOutput $log -RedirectStandardError "$log.err" -WindowStyle Normal
# O console do Godot abre uma segunda janela, entao o prazo vale para as duas.
$terminou = $proc.WaitForExit($Limite * 1000)
if (-not $terminou) {
	foreach ($vivo in @(Get-Process -Name "Godot*" -ErrorAction SilentlyContinue)) {
		Stop-Process -Id $vivo.Id -Force -ErrorAction SilentlyContinue
	}
	"MATOU: passou de $Limite s sem terminar"
	Get-Content $log -Tail 8
	exit 3
}

$saida = Get-Content $log -ErrorAction SilentlyContinue
$erro = Get-Content "$log.err" -ErrorAction SilentlyContinue
$marcas = @($saida + $erro) | Select-String -Pattern "captura:|no quadro|na tela|na captura|SCRIPT ERROR|Parse Error"
$marcas | ForEach-Object { $_.Line }
if (($saida + $erro) -match "captura: .* erro=0") { exit 0 }
"NAO CAPTUROU: a imagem nao foi salva"
exit 1
