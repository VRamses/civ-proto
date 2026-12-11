$ErrorActionPreference = 'Stop'
. "$PSScriptRoot\gerar-telas.ps1"

# ============ T01 mapa e HUD ============
Tela 'T01-mapa.png' {
  Fundo '#101418'
  DesenharMapa

  $t1 = TerraPertoDe 11 9
  $sel = CentroHex $t1[0] $t1[1]
  $pts = Hexagono $sel[0] $sel[1] 28
  $pen = Caneta '#D9A441' 3
  $script:g.DrawPolygon($pen, $pts)
  $pen.Dispose()
  Ponto $sel[0] $sel[1] 13 '#3E8E41'
  $pen = Caneta '#F2F0EA' 2
  $script:g.DrawEllipse($pen, $sel[0] - 13, $sel[1] - 13, 26, 26)
  $pen.Dispose()

  $t2 = TerraPertoDe ($t1[0] + 3) ($t1[1] + 4)
  $cid = CentroHex $t2[0] $t2[1]
  Caixa ($cid[0] - 19) ($cid[1] - 19) 38 38 7 '#3E8E41' '#F2F0EA' 2
  Caixa ($cid[0] - 11) ($cid[1] - 11) 22 22 3 '#D9A441'

  BarraRecursos

  Caixa 24 712 384 164 8 '#242A31' '#FFFFFF17'
  Texto 'Guerreiro' 48 730 19 '#E8E6E1' 'Bold'
  Texto 'Força 8     Movimento 2/2' 48 762 13 '#9AA3AE'
  Botao 'Mover' 48 800 112 36 'primario' 14
  Botao 'Fortificar' 170 800 122 36 'secundario' 14
  Botao 'Curar' 302 800 84 36 'secundario' 14

  Caixa 1300 630 280 52 8 '#D9A441'
  Texto 'Próximo turno' 1320 647 14 '#1B1F24' 'Bold'
  Caixa 1552 646 20 20 4 '#1B1F2455'
  TextoCentro 'N' 1552 649 20 11 '#D9A441' 'Bold'

  Caixa 1300 690 280 190 8 '#242A31' '#FFFFFF17'
}

# ============ T04 cidade: produção ============
Tela 'T04-cidade.png' {
  Fundo '#0E1216'
  DesenharMapa 21 31 30 60
  Ret 0 0 1600 900 '#0E1216D9'

  Caixa 280 140 1040 560 10 '#1B1F24' '#FFFFFF12'
  Texto 'Roma' 312 164 26 '#E8E6E1' 'Bold'
  Texto 'População 4    Cresce em 3 turnos' 312 202 13 '#9AA3AE'
  Caixa 1264 168 28 28 6 '#2E3640'
  TextoCentro 'x' 1264 173 28 14 '#9AA3AE'

  Texto 'Produção' 312 232 17 '#D9A441' 'Bold'
  Ret 312 258 96 3 '#D9A441'
  Texto 'Cidadãos' 468 234 16 '#8C949E'
  Texto 'Rendimento' 610 234 16 '#8C949E'
  Ret 312 262 976 1 '#FFFFFF12'

  Texto 'FILA' 312 292 11 '#8C949E' 'Bold'
  $fila = @(
    @('Celeiro', '40 prod', '2 turnos', 0.62),
    @('Trabalhador', '60 prod', '4 turnos', 0.24)
  )
  $y = 316
  foreach ($f in $fila) {
    Caixa 312 $y 476 52 6 '#242A31'
    Texto $f[0] 328 ($y + 9) 15 '#E8E6E1' 'Bold'
    Texto $f[1] 636 ($y + 10) 12 '#9AA3AE'
    Texto $f[2] 712 ($y + 10) 12 '#9AA3AE'
    Ret 328 ($y + 36) 444 6 '#2E3640'
    Ret 328 ($y + 36) (444 * $f[3]) 6 '#D9A441'
    $y += 60
  }

  Texto 'DISPONÍVEIS' 840 292 11 '#8C949E' 'Bold'
  $disp = @(
    @('Biblioteca', '45 prod', '3 turnos'),
    @('Monumento', '20 prod', '2 turnos'),
    @('Muralha', '60 prod', '4 turnos'),
    @('Teatro', '150 prod', '7 turnos')
  )
  $y = 316
  foreach ($d in $disp) {
    Caixa 840 $y 448 46 6 '#242A31'
    Texto $d[0] 856 ($y + 12) 15 '#E8E6E1'
    Texto $d[1] 1148 ($y + 13) 12 '#9AA3AE'
    Texto $d[2] 1216 ($y + 13) 12 '#9AA3AE'
    $y += 52
  }

  Ret 312 590 976 1 '#FFFFFF12'
  Texto 'Produção 6/turno      Comida +3      Ouro +2      Ciência +1' 312 608 14 '#B9C0C8'
  Botao 'Adicionar à fila' 1060 600 228 46 'primario' 15
}

# ============ T06 árvore de tecnologia ============
Tela 'T06-tecnologia.png' {
  Fundo '#0E1216'
  DesenharMapa 21 31 30 50
  Ret 0 0 1600 900 '#0E1216E0'

  Caixa 60 100 1480 700 10 '#1B1F24' '#FFFFFF12'
  Texto 'Árvore de tecnologia' 92 124 24 '#E8E6E1' 'Bold'
  Botao 'Voltar' 1360 128 148 40 'secundario' 14

  $eras = @('ANTIGA', 'CLÁSSICA', 'MEDIEVAL', 'RENASCENTISTA', 'INDUSTRIAL')
  $colunas = @(
    @(@('Agricultura', 22, 'ok'), @('Cerâmica', 35, 'atual'), @('Alvenaria', 55, 'travada')),
    @(@('Escrita', 45, 'ok'), @('Filosofia', 125, 'travada'), @('Matemática', 140, 'travada')),
    @(@('Engenharia', 150, 'travada'), @('Burocracia', 180, 'travada'), @('Mecânica', 210, 'travada')),
    @(@('Imprensa', 275, 'travada'), @('Banca', 300, 'travada'), @('Humanismo', 410, 'travada')),
    @(@('Vapor', 435, 'travada'), @('Ferrovia', 470, 'travada'), @('Medicina', 550, 'travada'))
  )
  $linhasY = @(188, 268, 348)
  $larg = 212
  $alt = 60

  $i = 0
  foreach ($e in $eras) {
    Texto $e (92 + $i * 280) 164 12 '#8C949E' 'Bold'
    $i++
  }

  $pen = Caneta '#39424C' 2
  for ($c = 0; $c -lt 4; $c++) {
    for ($l = 0; $l -lt 3; $l++) {
      $x1 = 92 + $c * 280 + $larg
      $y1 = $linhasY[$l] + $alt / 2
      $x2 = 92 + ($c + 1) * 280
      $y2 = $linhasY[$l] + $alt / 2
      $mid = ($x1 + $x2) / 2
      $script:g.DrawLine($pen, $x1, $y1, $mid, $y1)
      $script:g.DrawLine($pen, $mid, $y1, $mid, $y2)
      $script:g.DrawLine($pen, $mid, $y2, $x2, $y2)
    }
  }
  $pen.Dispose()

  for ($c = 0; $c -lt 5; $c++) {
    for ($l = 0; $l -lt 3; $l++) {
      $no = $colunas[$c][$l]
      $x = 92 + $c * 280
      $y = $linhasY[$l]
      switch ($no[2]) {
        'atual' {
          Caixa $x $y $larg $alt 6 '#D9A441' '#F2D79B' 1
          Texto $no[0] ($x + 14) ($y + 10) 15 '#1B1F24' 'Bold'
          Texto ("{0} de ciência" -f $no[1]) ($x + 14) ($y + 34) 11 '#1B1F2488'
        }
        'ok' {
          Caixa $x $y $larg $alt 6 '#242A31' '#D9A44199' 1
          Texto $no[0] ($x + 14) ($y + 10) 15 '#E8E6E1' 'Bold'
          Texto ("{0} de ciência" -f $no[1]) ($x + 14) ($y + 34) 11 '#8C949E'
        }
        default {
          Caixa $x $y $larg $alt 6 '#20252B' '#FFFFFF0D' 1
          Texto $no[0] ($x + 14) ($y + 10) 15 '#7A828C'
          Texto ("{0}" -f $no[1]) ($x + 14) ($y + 34) 11 '#5D646D'
        }
      }
    }
  }

  Caixa 92 470 1416 298 10 '#141A1F' '#FFFFFF10'
  Texto 'DETALHES' 116 492 11 '#8C949E' 'Bold'
  Texto 'Cerâmica' 116 516 24 '#E8E6E1' 'Bold'
  Texto 'Custo 35    Era antiga    Requer Agricultura' 116 558 14 '#B9C0C8'
  Texto 'Desbloqueia    Monumento' 116 588 14 '#B9C0C8'
  Texto 'Progresso' 116 630 12 '#8C949E'
  Ret 116 654 900 8 '#2E3640'
  Ret 116 654 260 8 '#D9A441'
  Texto '10 de 35 acumulado    Faltam 5 turnos' 116 672 13 '#9AA3AE'
  Botao 'Pesquisar' 1268 528 216 48 'primario' 16

  Ponto 1268 640 6 '#D9A441'
  Texto 'pesquisada' 1284 632 12 '#8C949E'
  Ponto 1268 668 6 '#D9A441'
  Texto 'em pesquisa' 1284 660 12 '#8C949E'
  Ponto 1268 696 6 '#20252B'
  Texto 'bloqueada' 1284 688 12 '#8C949E'
}

# ============ T07 diplomacia ============
Tela 'T07-diplomacia.png' {
  Fundo '#0E1216'
  DesenharMapa 21 31 30 60
  Ret 0 0 1600 900 '#0E1216DD'

  Caixa 180 120 1240 700 10 '#1B1F24' '#FFFFFF12'
  Texto 'Encontro com César' 216 148 24 '#E8E6E1' 'Bold'
  Caixa 1352 148 28 28 6 '#2E3640'
  TextoCentro 'x' 1352 153 28 14 '#9AA3AE'

  Caixa 216 212 300 320 10 '#242A31'
  $b = Brush '#3B434D'
  $script:g.FillEllipse($b, 316, 262, 100, 100)
  $script:g.FillEllipse($b, 276, 352, 180, 120)
  $b.Dispose()
  Texto 'César' 240 480 20 '#E8E6E1' 'Bold'
  Texto 'Roma' 240 508 13 '#9AA3AE'

  Texto 'OPINIÃO' 560 148 11 '#8C949E' 'Bold'
  Texto '42 de 100   Neutro' 560 166 14 '#E8E6E1'
  Ret 560 192 760 10 '#2E3640'
  Ret 560 192 319 10 '#D9A441'

  TextoBloco '"A sua expansão incomoda o meu povo."' 560 222 760 70 24 '#F0EEE9' 'Italic'

  Texto 'MEMÓRIA' 560 300 11 '#8C949E' 'Bold'
  Texto 'Você fundou cidade a 3 hexágonos da fronteira.' 560 318 15 '#D8DEE6'
  Texto 'PROMESSA' 560 380 11 '#8C949E' 'Bold'
  Texto 'Não atacar Ur por 15 turnos (faltam 9).' 560 398 15 '#D8DEE6'
  Texto 'PEDIDO' 560 460 11 '#8C949E' 'Bold'
  Texto 'Ouro: 40 pela paz.' 560 478 15 '#D8DEE6'
  Texto 'HISTÓRICO' 560 540 11 '#8C949E' 'Bold'
  Texto '3 tratados assinados e 1 guerra encerrada nos últimos 40 turnos.' 560 558 15 '#D8DEE6'

  Botao 'Presentear   -10' 560 660 240 52 'secundario' 15
  Botao 'Propor paz   +5' 816 660 240 52 'primario' 15
  Botao 'Declarar guerra   -50' 1072 660 260 52 'perigo' 15
}

# ============ T08 notificações ============
Tela 'T08-notificacoes.png' {
  Fundo '#101418'
  DesenharMapa 21 31 30 60
  Ret 0 0 1600 900 '#101418E8'

  Texto 'Avisos' 80 96 26 '#E8E6E1' 'Bold'
  Texto '3 de 7' 190 104 15 '#8C949E'
  Botao 'Limpar' 1340 96 180 44 'secundario' 14

  $avisos = @(
    @('ALTA', '#C0392B', 'Capital atacada por bárbaros', 'Guerreiro inimigo a 1 hexágono. A cidade perde 4 de vida por turno.', '#FBEDEB'),
    @('MÉDIA', '#D9A441', 'Tecnologia concluída: Escrita', 'Biblioteca liberada para construção em Roma.', '#1B1F24'),
    @('BAIXA', '#4A5058', 'Roma cresceu para 5', 'Novo cidadão disponível para alocar em tile.', '#D8DEE6')
  )
  $y = 160
  foreach ($a in $avisos) {
    Caixa 80 $y 1280 116 10 '#242A31' '#FFFFFF10'
    Chip $a[0] 104 ($y + 20) 92 28 $a[1] $a[4]
    Texto $a[2] 216 ($y + 22) 17 '#E8E6E1' 'Bold'
    Texto $a[3] 216 ($y + 50) 14 '#9AA3AE'
    Botao 'Ver no mapa' 1112 ($y + 38) 220 40 'secundario' 14
    $y += 132
  }

  Ret 80 596 1280 1 '#FFFFFF12'
  Texto 'Histórico do turno: 7 eventos' 80 616 14 '#8C949E'
}

# ============ T15 menu principal ============
Tela 'T15-menu.png' {
  $p1 = New-Object System.Drawing.PointF -ArgumentList 0, 0
  $p2 = New-Object System.Drawing.PointF -ArgumentList 0, 900
  $grad = New-Object System.Drawing.Drawing2D.LinearGradientBrush -ArgumentList (New-Object System.Drawing.Rectangle 0, 0, 1600, 900), (Cor '#1B2228'), (Cor '#0B0E11'), 90
  $script:g.FillRectangle($grad, 0, 0, 1600, 900)
  $grad.Dispose()

  $raio = 46
  $dx = [Math]::Sqrt(3) * $raio
  for ($r = 0; $r -lt 20; $r++) {
    for ($q = 0; $q -lt 26; $q++) {
      $x = $q * $dx + (($r % 2) * $dx / 2)
      $y = $r * ($raio * 1.5)
      if ($x -gt 1640) { continue }
      $pts = Hexagono $x $y ($raio - 2)
      $pen = Caneta '#FFFFFF07' 1
      $script:g.DrawPolygon($pen, $pts)
      $pen.Dispose()
    }
  }

  TextoCentro 'C I V   P R O T O' 0 210 1600 46 '#EFEDE7' 'Bold'
  TextoCentro 'nome provisório' 0 268 1600 15 '#7A828C'

  Ret 700 330 200 3 '#D9A441'

  $itens = @('Novo jogo', 'Continuar', 'Opções', 'Sair')
  $y = 370
  $i = 0
  foreach ($it in $itens) {
    if ($i -eq 0) {
      Caixa 660 ($y - 12) 280 52 6 '#242A31' '#D9A44166'
      TextoCentro $it 660 $y 280 20 '#E8E6E1' 'Bold'
      Ret 660 ($y - 12) 3 52 '#D9A441'
    } else {
      TextoCentro $it 660 $y 280 20 '#8C949E'
    }
    $y += 62
    $i++
  }

  TextoCentro 'As teclas 1 a 4 escolhem. Enter confirma.' 0 646 1600 13 '#5D646D'
  Texto 'versão 0.1.0' 1420 852 12 '#5D646D'
}

# ============ folha de contato ============
$folha = New-Object System.Drawing.Bitmap 2480, 960
$gf = [System.Drawing.Graphics]::FromImage($folha)
$gf.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
$gf.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
$bf = New-Object System.Drawing.SolidBrush ([System.Drawing.ColorTranslator]::FromHtml('#0B0E11'))
$gf.FillRectangle($bf, 0, 0, 2480, 960)
$bf.Dispose()
$nomes = @('T01-mapa.png', 'T04-cidade.png', 'T06-tecnologia.png', 'T07-diplomacia.png', 'T08-notificacoes.png', 'T15-menu.png')
$i = 0
foreach ($n in $nomes) {
  $col = $i % 3
  $lin = [Math]::Floor($i / 3)
  $x = 20 + $col * 820
  $y = 20 + $lin * 470
  $img = [System.Drawing.Image]::FromFile((Join-Path $pasta $n))
  $gf.DrawImage($img, $x, $y, 800, 450)
  $img.Dispose()
  $i++
}
$gf.Dispose()
$folha.Save((Join-Path $pasta 'contato.png'), [System.Drawing.Imaging.ImageFormat]::Png)
$folha.Dispose()
'gerado: contato.png'
