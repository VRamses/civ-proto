$ErrorActionPreference = 'Stop'
$largura = 74
$raiz = Split-Path -Parent $PSScriptRoot
$destino = Join-Path $raiz 'docs\estudio\03-ux-wireframes.md'

$telas = @(
  @{
    titulo = 'T01 Mapa e HUD'
    linhas = @(
      '',
      '  Turno 12    Ouro +8    Ciencia +6    Cultura +3    Felicidade 4',
      '  Brasil                                    [ mapa 34 x 24 ]',
      '',
      '        [ relevo, costa, floresta e fronteira desenhados aqui ]',
      '        [ camera fixa em 52 graus, zoom no cursor, sem giro  ]',
      '',
      ' +-- Selecionado ---------------+',
      ' | Guerreiro           Forca 8  |                  Avisos: 2',
      ' | Movimento 2/2                |        [ Proximo turno (N) ]',
      ' | [Mover] [Fortificar] [Curar] |',
      ' +------------------------------+'
    )
    olhar = 'o mapa ocupa o centro e a barra de recursos fica fina o bastante para não competir com ele.'
    decisoes = @(
      'Recursos no topo porque são consulta, não ação; o que se aperta fica embaixo.',
      'Próximo turno no canto inferior direito, longe do painel de unidade, para não ser clicado por engano.',
      'O painel do selecionado mostra só três números e três ações; profundidade fica na ficha que abre ao clicar.'
    )
  },
  @{
    titulo = 'T04 Cidade: produção'
    linhas = @(
      '',
      '  Cidade de Roma                                        [ Fechar ]',
      '',
      '  [ Producao ]   Cidadaos   Rendimento',
      '  ----------------------------------------------------------------',
      '  Fila',
      '   1. Celeiro .......................... 40 prod      2 turnos',
      '   2. Trabalhador ...................... 60 prod      4 turnos',
      '',
      '  Disponiveis',
      '    Biblioteca ......................... 45 prod      3 turnos',
      '    Monumento .......................... 20 prod      2 turnos',
      '    Muralha ............................ 60 prod      4 turnos',
      '',
      '  Producao 6/turno   Comida +3   Ouro +2   Ciencia +1'
    )
    olhar = 'a fila atual em cima e o catálogo embaixo, com os turnos restantes alinhados à direita para comparar de relance.'
    decisoes = @(
      'Custo e turnos em colunas fixas; sem isso o olho compara números de tamanhos diferentes.',
      'Três abas em vez de rolagem única: produção é decisão, cidadãos e rendimento são inspeção.',
      'Fechar no canto superior direito, mesma posição em toda tela modal do jogo.'
    )
  },
  @{
    titulo = 'T06 Árvore de tecnologia'
    linhas = @(
      '',
      '  Arvore de tecnologia                                [ Voltar ]',
      '',
      '  ANTIGA        CLASSICA      MEDIEVAL      RENASC.      INDUSTRIAL',
      '  [Agricultura] [Arco]        [Engenharia]  [Imprensa]   [Vapor]',
      '       |            |              |            |            |',
      '  [Ceramica]--[Escrita]--[Filosofia]--[Humanismo]--[Medicina]',
      '       |            |              |            |            |',
      '  [Alvenaria]  [Matematica]  [Mecanica]  [Sistema Bancário]  [Ferrovia]',
      '',
      '  Detalhes: Escrita',
      '  Custo 45   Era antiga   Requer Ceramica',
      '  Desbloqueia  Biblioteca'
    )
    olhar = 'cinco colunas de era, uma linha de nós por era, e o detalhe do nó selecionado na base.'
    decisoes = @(
      'O nó mostra só nome e custo; requisito vira linha entre nós, não texto solto.',
      'A prévia do desbloqueio fica sempre visível, porque a pergunta real é o que eu ganho ao pesquisar.',
      'Sem zoom nem arrasto na árvore na versão 1; 30 nós cabem em uma tela só.'
    )
  },
  @{
    titulo = 'T07 Diplomacia'
    linhas = @(
      '',
      '  Encontro com Cesar',
      '',
      '  [Rosto]   "A sua expansao incomoda o meu povo."',
      '',
      '  Lembrancas   Voce fundou cidade a 3 hexagonos da fronteira.',
      '  Promessas    Nao atacar Ur por 15 turnos (faltam 9).',
      '  Quer agora   Ouro: 40 pela paz.',
      '',
      '  [Presentear -10]   [Propor paz +5]   [Declarar guerra -50]'
    )
    olhar = 'o rosto e a frase primeiro, porque a decisão aqui é sobre confiança e não sobre número.'
    decisoes = @(
      'Memória, promessa e desejo em três blocos fixos, sempre na mesma ordem, para comparar líderes.',
      'Cada botão mostra a variação de opinião ao lado, antes do clique e não depois.',
      'A frase do líder repete o motivo, então o jogador não precisa abrir histórico para entender.'
    )
  },
  @{
    titulo = 'T08 Notificações'
    linhas = @(
      '',
      '  Avisos (3 de 7)',
      '',
      '  [ALTA]   Capital atacada por barbaros.     [ Ver no mapa ]',
      '  [MEDIA]  Tecnologia concluida: Escrita.    [ Ver no mapa ]',
      '  [BAIXA]  Roma cresceu para 5.              [ Ver no mapa ]',
      '',
      '  Historico do turno: 7 eventos'
    )
    olhar = 'no máximo três cartões, com a prioridade à esquerda e a ação à direita.'
    decisoes = @(
      'Cartão tem uma frase e um destino; o detalhe fica no mapa, não na notificação.',
      'Prioridade alta sobe para o topo e interrompe o turno; média e baixa esperam a fila.',
      'O contador 3 de 7 avisa que existe fila, sem empilhar cartão na tela.'
    )
  },
  @{
    titulo = 'T15 Menu principal'
    linhas = @(
      '',
      '                      C I V   P R O T O',
      '                      (nome provisorio)',
      '',
      '                          1  Novo jogo',
      '                          2  Continuar',
      '                          3  Opcoes',
      '                          4  Sair',
      '',
      '                                                versao 0.1.0'
    )
    olhar = 'quatro opções empilhadas no centro e nada mais, com a versão discreta no rodapé.'
    decisoes = @(
      'Continuar só aparece quando existe save; sem save, o menu tem três itens.',
      'Sem carrossel, sem notícia, sem login. O primeiro clique leva ao jogo.',
      'A versão no rodapé é requisito de suporte, e o nome provisório fica visível até a decisão do nome.'
    )
  }
)

foreach ($tela in $telas) {
  foreach ($l in $tela.linhas) {
    if ($l.Length -gt $largura) { throw "linha com $($l.Length) colunas em $($tela.titulo)" }
  }
}

$sb = New-Object System.Text.StringBuilder
function Add-Linha([string]$texto) { [void]$sb.AppendLine($texto) }

Add-Linha '# Wireframes de baixa fidelidade'
Add-Linha ''
Add-Linha 'Sprint 0, tarefa E0.2. Seis telas em 76 colunas, desenho em ASCII puro dentro da caixa e texto em português fora dela. Não é arte final: serve para fechar hierarquia, posição e a pergunta que cada tela responde antes de existir pixel no motor.'
Add-Linha ''
Add-Linha 'Regras que valem para todas: o mapa fica no fundo quando a tela for modal, fechar no canto superior direito, ação principal no canto inferior direito, e nenhuma tela com mais de duas colunas de leitura.'
Add-Linha ''
foreach ($tela in $telas) {
  Add-Linha ('## ' + $tela.titulo)
  Add-Linha ''
  Add-Linha '```text'
  $borda = '+' + ('-' * $largura) + '+'
  Add-Linha $borda
  foreach ($l in $tela.linhas) {
    Add-Linha ('|' + $l.PadRight($largura) + '|')
  }
  Add-Linha $borda
  Add-Linha '```'
  Add-Linha ''
  Add-Linha ('Primeiro olhar: ' + $tela.olhar)
  Add-Linha ''
  foreach ($d in $tela.decisoes) {
    Add-Linha ('- Decisão: ' + $d)
  }
  Add-Linha ''
}
Add-Linha '## Cobertura'
Add-Linha ''
Add-Linha '| Tela | Ficha em 03-ux.md | Sprint |'
Add-Linha '|---|---|---|'
Add-Linha '| T01 Mapa e HUD | T01 | 1 |'
Add-Linha '| T04 Cidade: produção | T04 | 2 |'
Add-Linha '| T06 Árvore de tecnologia | T06 | 3 |'
Add-Linha '| T07 Diplomacia | T07 | 4 |'
Add-Linha '| T08 Notificações | T08 | 1 |'
Add-Linha '| T15 Menu principal | T15 | 1 |'
Add-Linha ''
Add-Linha '## O que ficou de fora de propósito'
Add-Linha ''
Add-Linha '- T02 seleção de civilização e T03 iniciar partida, que dependem do nome do jogo e dos oito líderes.'
Add-Linha '- T09 a T14, de comércio, religião, espionagem e fim de jogo, porque dependem de sistemas que ainda não têm contrato fechado.'
Add-Linha '- T16 opções, que só existe quando houver opção de verdade para colocar dentro.'
Add-Linha ''

# Replace antes de gravar: AppendLine usa o fim de linha do Windows e o documento tem que
# ficar em LF, que e o que o .gitattributes declara para o repositorio inteiro.
[System.IO.File]::WriteAllText($destino, $sb.ToString().Replace("`r`n", "`n"), (New-Object System.Text.UTF8Encoding($false)))
"gravado: $destino"
"telas: $($telas.Count)"
