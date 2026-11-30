$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

$raiz  = 'C:\Users\victo\Documents\Projetos\CivProto'
$pasta = Join-Path $raiz 'docs\estudio\telas'
New-Item -ItemType Directory -Force -Path $pasta | Out-Null

$script:g = $null
$script:bmp = $null

# ---------- utilidades ----------
# Aceita #RRGGBB e tambem #RRGGBBAA, porque FromHtml le 8 digitos como AARRGGBB.
function Cor([string]$hex) {
  $h = $hex.TrimStart('#')
  if ($h.Length -eq 8) {
    $r = [Convert]::ToInt32($h.Substring(0, 2), 16)
    $g = [Convert]::ToInt32($h.Substring(2, 2), 16)
    $b = [Convert]::ToInt32($h.Substring(4, 2), 16)
    $a = [Convert]::ToInt32($h.Substring(6, 2), 16)
    return [System.Drawing.Color]::FromArgb($a, $r, $g, $b)
  }
  return [System.Drawing.ColorTranslator]::FromHtml($hex)
}

function Brush([string]$hex) { return (New-Object System.Drawing.SolidBrush (Cor $hex)) }
function Caneta([string]$hex, [single]$esp = 1) { return (New-Object System.Drawing.Pen -ArgumentList (Cor $hex), $esp) }

function Fundo([string]$hex) {
  $b = Brush $hex
  $script:g.FillRectangle($b, 0, 0, 1600, 900)
  $b.Dispose()
}

function Ret([single]$x, [single]$y, [single]$w, [single]$h, [string]$hex) {
  $b = Brush $hex
  $script:g.FillRectangle($b, $x, $y, $w, $h)
  $b.Dispose()
}

function CaminhoArredondado([single]$x, [single]$y, [single]$w, [single]$h, [single]$r) {
  $p = New-Object System.Drawing.Drawing2D.GraphicsPath
  $d = $r * 2
  if ($r -le 0.5) {
    $p.AddRectangle((New-Object System.Drawing.RectangleF -ArgumentList $x, $y, $w, $h))
  } else {
    $p.AddArc($x, $y, $d, $d, 180, 90)
    $p.AddArc($x + $w - $d, $y, $d, $d, 270, 90)
    $p.AddArc($x + $w - $d, $y + $h - $d, $d, $d, 0, 90)
    $p.AddArc($x, $y + $h - $d, $d, $d, 90, 90)
    $p.CloseFigure()
  }
  return $p
}

function Caixa([single]$x, [single]$y, [single]$w, [single]$h, [single]$r, [string]$cor, [string]$borda = '', [single]$esp = 1) {
  $p = CaminhoArredondado $x $y $w $h $r
  $b = Brush $cor
  $script:g.FillPath($b, $p)
  $b.Dispose()
  if ($borda -ne '') {
    $pen = Caneta $borda $esp
    $script:g.DrawPath($pen, $p)
    $pen.Dispose()
  }
  $p.Dispose()
}

function Fonte([single]$tam, [string]$estilo = 'Regular', [string]$nome = 'Segoe UI') {
  $fs = [System.Drawing.FontStyle]::Regular
  if ($estilo -eq 'Bold') { $fs = [System.Drawing.FontStyle]::Bold }
  if ($estilo -eq 'Italic') { $fs = [System.Drawing.FontStyle]::Italic }
  return (New-Object System.Drawing.Font -ArgumentList $nome, $tam, $fs, ([System.Drawing.GraphicsUnit]::Pixel))
}

function Texto([string]$t, [single]$x, [single]$y, [single]$tam = 14, [string]$hex = '#E8E6E1', [string]$estilo = 'Regular', [string]$nome = 'Segoe UI') {
  $f = Fonte $tam $estilo $nome
  $b = Brush $hex
  $script:g.DrawString($t, $f, $b, $x, $y)
  $b.Dispose()
  $f.Dispose()
}

function TextoCentro([string]$t, [single]$x, [single]$y, [single]$w, [single]$tam = 14, [string]$hex = '#E8E6E1', [string]$estilo = 'Regular') {
  $f = Fonte $tam $estilo
  $b = Brush $hex
  $sf = New-Object System.Drawing.StringFormat
  $sf.Alignment = [System.Drawing.StringAlignment]::Center
  $r = New-Object System.Drawing.RectangleF -ArgumentList $x, $y, $w, ($tam * 2)
  $script:g.DrawString($t, $f, $b, $r, $sf)
  $sf.Dispose()
  $b.Dispose()
  $f.Dispose()
}

function TextoBloco([string]$t, [single]$x, [single]$y, [single]$w, [single]$h, [single]$tam = 15, [string]$hex = '#E8E6E1', [string]$estilo = 'Regular') {
  $f = Fonte $tam $estilo
  $b = Brush $hex
  $r = New-Object System.Drawing.RectangleF -ArgumentList $x, $y, $w, $h
  $script:g.DrawString($t, $f, $b, $r)
  $b.Dispose()
  $f.Dispose()
}

function Botao([string]$t, [single]$x, [single]$y, [single]$w, [single]$h, [string]$tipo = 'secundario', [single]$tam = 15) {
  switch ($tipo) {
    'primario' { Caixa $x $y $w $h 6 '#D9A441'; TextoCentro $t $x ($y + ($h - $tam) / 2 - 2) $w $tam '#1B1F24' 'Bold' }
    'perigo'   { Caixa $x $y $w $h 6 '#C0392B'; TextoCentro $t $x ($y + ($h - $tam) / 2 - 2) $w $tam '#FBEDEB' 'Bold' }
    default    { Caixa $x $y $w $h 6 '#2E3640' '#FFFFFF14'; TextoCentro $t $x ($y + ($h - $tam) / 2 - 2) $w $tam '#D8DEE6' 'Regular' }
  }
}

function Chip([string]$t, [single]$x, [single]$y, [single]$w, [single]$h, [string]$cor, [string]$textoCor = '#101418') {
  Caixa $x $y $w $h ($h / 2) $cor
  TextoCentro $t $x (($y + $h / 2) - 10) $w 12 $textoCor 'Bold'
}

function Ponto([single]$x, [single]$y, [single]$r, [string]$hex) {
  $b = Brush $hex
  $script:g.FillEllipse($b, $x - $r, $y - $r, $r * 2, $r * 2)
  $b.Dispose()
}

function Hexagono([single]$cx, [single]$cy, [single]$R) {
  $pts = New-Object 'System.Drawing.PointF[]' 6
  for ($i = 0; $i -lt 6; $i++) {
    $ang = [Math]::PI / 180.0 * (60.0 * $i - 90.0)
    $pts[$i] = [System.Drawing.PointF]::new([single]($cx + $R * [Math]::Cos($ang)), [single]($cy + $R * [Math]::Sin($ang)))
  }
  return ,$pts
}

function Tela([string]$arquivo, [scriptblock]$corpo) {
  $script:bmp = New-Object System.Drawing.Bitmap 1600, 900
  $script:g = [System.Drawing.Graphics]::FromImage($script:bmp)
  $script:g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
  $script:g.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAlias
  $script:g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
  & $corpo
  $script:g.Dispose()
  $script:bmp.Save((Join-Path $pasta $arquivo), [System.Drawing.Imaging.ImageFormat]::Png)
  $script:bmp.Dispose()
  "gerado: $arquivo"
}

# ---------- terreno ----------
function Altura([int]$q, [int]$r) {
  $x = $q + $r * 0.5
  $n = ([Math]::Sin($x * 0.30 + $r * 0.22) + [Math]::Sin($x * 0.13 - $r * 0.37) * 0.80 + [Math]::Sin($x * 0.61 + $r * 0.55) * 0.45) / 2.25
  $base = 0.52 + $n * 0.65
  $dx = ($x - 18.5) / 22.0
  $dy = ($r - 9.5) / 13.0
  $d = [Math]::Sqrt($dx * $dx + $dy * $dy)
  $lim = [Math]::Min($d, 1.4)
  return $base - [Math]::Pow($lim, 4.0) * 0.85
}

function CorTerreno([double]$a) {
  if ($a -lt 0.20) { return '#153A52' }
  if ($a -lt 0.34) { return '#1A4D6B' }
  if ($a -lt 0.48) { return '#6B853D' }
  if ($a -lt 0.60) { return '#8F8C4A' }
  if ($a -lt 0.72) { return '#2B5226' }
  if ($a -lt 0.84) { return '#706647' }
  return '#666666'
}

function CentroHex([int]$q, [int]$r, [single]$raio = 30, [single]$topo = 88) {
  $dx = [Math]::Sqrt(3) * $raio
  $x = 20 + $q * $dx + (($r % 2) * $dx / 2)
  $y = $topo + $r * ($raio * 1.5)
  return @($x, $y)
}

function DesenharMapa([int]$linhas = 21, [int]$colunas = 31, [single]$raio = 30, [single]$topo = 88) {
  $dx = [Math]::Sqrt(3) * $raio
  for ($r = 0; $r -lt $linhas; $r++) {
    for ($q = 0; $q -lt $colunas; $q++) {
      $x = 20 + $q * $dx + (($r % 2) * $dx / 2)
      $y = $topo + $r * ($raio * 1.5)
      if ($x -gt 1640 -or $y -gt 950) { continue }
      $a = Altura $q $r
      $pts = Hexagono $x $y $raio
      $b = Brush (CorTerreno $a)
      $script:g.FillPolygon($b, $pts)
      $b.Dispose()

      if ($a -ge 0.60 -and $a -lt 0.72) {
        $b = Brush '#1E3D19CC'
        $script:g.FillEllipse($b, $x - 12, $y - 9, 15, 14)
        $script:g.FillEllipse($b, $x - 1, $y - 12, 14, 15)
        $script:g.FillEllipse($b, $x - 6, $y + 1, 13, 12)
        $b.Dispose()
      } elseif ($a -ge 0.72) {
        $luz = '#8B8161'
        if ($a -ge 0.84) { $luz = '#8A8A8A' }
        $b = Brush $luz
        $topoPts = Hexagono $x ($y - $raio * 0.16) ($raio * 0.56)
        $script:g.FillPolygon($b, $topoPts)
        $b.Dispose()
        $b = Brush '#00000033'
        $sombra = Hexagono $x ($y + $raio * 0.30) ($raio * 0.40)
        $script:g.FillPolygon($b, $sombra)
        $b.Dispose()
      }

      $pen = Caneta '#0A0E0C33' 1
      $script:g.DrawPolygon($pen, $pts)
      $pen.Dispose()
    }
  }
}

function TerraPertoDe([int]$q, [int]$r, [double]$minimo = 0.40, [double]$maximo = 0.72, [int]$raioBusca = 8) {
  $achados = @()
  for ($rr = [Math]::Max(0, $r - $raioBusca); $rr -le ($r + $raioBusca); $rr++) {
    for ($qq = [Math]::Max(0, $q - $raioBusca); $qq -le ($q + $raioBusca); $qq++) {
      $a = Altura $qq $rr
      if ($a -ge $minimo -and $a -lt $maximo) {
        $dist = [Math]::Abs($qq - $q) + [Math]::Abs($rr - $r)
        $achados += , @($qq, $rr, $dist, $a)
      }
    }
  }
  if ($achados.Count -eq 0) { return @($q, $r, 0, 0.5) }
  $melhor = $achados | Sort-Object { $_[2] } | Select-Object -First 1
  return $melhor
}

function BarraRecursos() {
  Ret 0 0 1600 60 '#1B1F24'
  Ret 0 59 1600 1 '#FFFFFF18'
  Texto 'Turno 12' 24 18 18 '#E8E6E1' 'Bold'
  $itens = @(
    @('Ouro', '+8', '#D9A441'),
    @('Ciência', '+6', '#4C9BD1'),
    @('Cultura', '+3', '#B07FD1'),
    @('Felicidade', '4', '#7FC06A'),
    @('Produção', '+5', '#C98A4B')
  )
  $x = 180
  foreach ($it in $itens) {
    Ponto ($x + 5) 30 5 $it[2]
    Texto $it[0] ($x + 18) 21 13 '#9AA3AE'
    Texto $it[1] ($x + 112) 20 15 '#E8E6E1' 'Bold'
    $x += 190
  }
  Caixa 1418 14 158 32 16 '#242A31' '#FFFFFF16'
  Ponto 1442 30 5 '#C0392B'
  Texto 'Avisos  2' 1456 21 13 '#E8E6E1'
}
