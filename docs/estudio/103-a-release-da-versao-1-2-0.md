# 103. A release 1.2.0: rota sobre o relevo e selos no centro do tile

Em 15/12/2026 o dono pediu para compilar o jogo e liberar a release para o amigo atualizar, sem
atualizar a instalação dele: "Compile o jogo e libere a release, assim meu amigo consegue atualizar".
A 1.2.0 reúne as doze frentes do amigo (doc 101), os itens 13 e 14 do doc 102 e o conserto de dois
defeitos da rota que o dono apontou na mesma conversa: o traçado sumia nas elevações e parecia
descontínuo, e o selo de turno estava alto demais no tile.

**Depois desta nota:** em 15/12/2026, à noite, o dono pediu "Pode rodar a build e liberar a release" e
a 1.3.0 foi publicada com o que estava no `main`; ver
[nota 105](105-a-release-da-versao-1-3-0.md). O que esta página diz sobre a 1.2.0 e sobre a
instalação do dono continua valendo para aquela release; a instalação segue na 1.1.0.

## O que foi publicado

| o quê | número |
|---|---|
| versão | `1.2.0` no `project.godot`, no manifesto e no rodapé da abertura |
| executável | `build/CivProto.exe`, 118.241.000 bytes, exportado depois dos portões |
| zip | `build/CivProto-1.2.0.zip`, 46.282.080 bytes |
| sha256 do zip | `7B06E1116E1B48D2F453B25E9785EE60FA811725A478EBFE07C55211CCD2BDE2` |
| manifesto | `https://servidor.tail056d02.ts.net/versao.json` |
| download | `https://servidor.tail056d02.ts.net/CivProto-1.2.0.zip` |
| notas do manifesto | as doze frentes do amigo, ataque encerra o turno, numeros na rota longa, rota sobre relevo e selo de turno centrado no tile |
| commit do código | `6b40d3b`, com `project.godot` em `1.2.0` e as provas novas |
| servidor | `CivProto-1.2.0.zip` e `CivProto-1.1.0.zip`; a `1.0.0` foi removida |

## Como foi publicado

O release saiu pelo caminho de sempre, `ferramentas/distribuir.ps1`: o commit `6b40d3b` já tinha o
`project.godot` em `1.2.0`, o script confirmou "ja estava em 1.2.0", exportou o executável com o
`exportar.cmd`, zipou, escreveu o manifesto e subiu os dois arquivos. O aviso do Godot sobre
`res://build/base3` continua no log e é inofensivo, como no doc 93.

A poda automática dos zips antigos não apagou a `1.0.0`: o script escreveu "removido", mas o `ls`
do servidor ainda a listava. A causa provável é o CRLF que volta na lista do `ssh` e entra no nome
do arquivo; a `1.0.0` foi apagada à mão depois da conferência. Fica para a próxima rodada acertar
o script; a `1.1.0` continua no servidor para quem ainda não atualizou.

O jogo do dono não foi atualizado: não abri o executável novo, não rodei instalador nem o botão
"Buscar atualizações" da instalação dele. As sondas e o autoteste de janela rodam sobre os saves
do jogo; por isso os sete arquivos originais foram guardados antes e restaurados depois, com os
hash conferidos (`restaurados 7 arquivos; hashes conferem: True`). O dono vai abrir a instalação
1.1.0 e testar o fluxo ele mesmo.

O cliente lê o `versao.json`, compara os números e, quando a publicada é maior, troca o botão por
"Baixar versão 1.2.0"; o clique chama `OS.shell_open` no endereço do zip, ou seja, abre o download
no navegador. O jogo não se substitui sozinho: o amigo baixa o zip e troca a pasta na mão.

## O traçado sumia na elevação

**O que o dono viu:** o pontilhado desaparecia ao passar por cima de uma colina ou montanha, como
se a rota tivesse um buraco no alto.

**Causa:** `_atualizar_linha_rota` punha cada ponto em `tile_top(casa) + 0.10`, sem somar a altura
do relevo. No centro de uma colina o terreno sobe `tile_top + 0.19` (o domo), então o traço ficava
0,09 abaixo do cume. Entre duas casas, o segmento reto também cortava a parede da colina. O
`tile_top` é a altura da borda, não a do ponto mais alto da casa.

**Conserto:** a linha passou a ser uma polilinha densa, com um vértice no centro de cada casa e
outro na emenda entre casas vizinhas. O centro fica em `tile_top + altura_do_relevo + 0.07`; a
emenda fica no ponto médio horizontal da aresta, na altura da casa mais alta + 0.07. Os vértices
extras fazem o traço subir e descer acompanhando a encosta, em vez de atravessar o terreno. O
contorno escuro e a fita âmbar são desenhados por cima desse caminho.

**Prova:** o autoteste de `main.gd` monta uma rota com colina e vizinha baixa e confere cinco
vértices, com centros nas posições 0, 2 e 4 e emendas em 1 e 3. Também mede a folga do traço sobre
o tampo em toda a encosta: a menor folga foi 0,046, na casa (11, 3), com `t = 0,75`. As linhas
gravadas no log foram:

- `ok: a rota com colina tem centro, emenda, centro, emenda e centro: 5 vertices`
- `ok: a emenda fica no ponto medio da aresta, na altura da casa mais alta`
- `ok: o traco fica acima do tampo da colina e da planicie em toda a encosta: folga minima 0.046 (casa 11,3 t 0.75)`

Nas fotos da sonda, a mesma rota que sumia nos altos passou a acompanhar a superfície inteira. As
imagens de antes estão em `build/rota-relevo-antes/`; as de depois, em `build/rota-relevo-depois/`.
As duas pastas ficam fora do git, como toda a pasta `build/`.

## A impressão de descontinuidade

**O que o dono viu:** o pontilhado parecia ter um espaço maior perto do centro dos tiles, como se
fosse uma descontinuidade.

**Causa:** o pontilhado era refeito em cada casa. Em um trecho de 1,732 entre centros, cabiam três
traços de 0,26 e dois espaços de 0,20, num total de 1,18; a sobra de 0,552 era dividida em 0,276
em cada ponta do trecho. No centro de cada tile, as sobras de duas casas vizinhas se encontravam e
abriam um vão de 0,552, contra os 0,20 do espaço normal. O selo, a 30 px do centro, reforçava a
leitura de que ali havia um intervalo.

**Conserto:** o pontilhado agora é uma única sequência sobre o comprimento acumulado da rota
inteira. A sobra é dividida apenas nas duas pontas da rota, não em cada casa. Quando um traço cruza
a fronteira do turno, ele é cortado no ponto exato da parada: o âmbar claro termina onde a unidade
para hoje e o trecho apagado começa ali, inclusive no meio de um traço.

**Prova:** o autoteste compara `limite_do_turno()` com a distância acumulada até o centro da casa
da parada e fecha em `limite 1.821 esperado 1.821 parada 1`. A sonda, com a unidade de 2 de
movimento, mediu antes de andar `divisao=2 limite=1.791 turno=4 futuros=36`: o âmbar termina no
centro da casa (22, 10), que é o selo 1, porque o primeiro passo já custa 2. Depois de andar,
`divisao=1 limite=0.000 turno=0 futuros=35`, com a unidade sem movimento e a rota inteira apagada.

## O selo de turno

O selo continua sendo um número por parada de turno, não um número por casa. O deslocamento acima
do centro do tile caiu de 30 px para 12 px nas casas vazias. A sonda mediu de 11,8 a 12,3 px de
desvio, contando o arredondamento de pixel; o autoteste mediu 11,7 px de maior desvio. Casa com
unidade ou cidade é a única exceção: o selo sobe para 46 px (12 + 34) para não tapar a peça. Na
sonda, o selo da casa ocupada ficou entre 46,1 e 46,3 px. O selo 1 depois de andar é justamente a
casa ocupada, por isso aparece mais alto que os outros; os selos 2 a 7, em casas vazias, ficaram
centrados no tile.

As fotos limpas de depois estão em `build/rota-relevo-depois/rota-relevo-turno.png`,
`rota-relevo-largo.png`, `rota-relevo-perto.png` e `rota-relevo-inicio.png`; a sonda que as gerou é
`build/sonda_rota_relevo.gd`, com a mesma semente e a mesma rota das fotos de antes.

## Prova da release

- Oito portões verdes na árvore de código da 1.2.0: 51 suítes com 15.696 provas e nenhuma falha;
  autoteste com 1.007 provas e nenhuma falha; 20 de 20 assinaturas de estado iguais em 200 turnos;
  refs com 131 arquivos e 0 problemas; fontes com 45 modelos, 45 fontes e 0 problemas; travessões
  com 405 arquivos, 0 ocorrências e 1 isento; silhuetas com 14 peças e 0 falhas; validação com 0
  avisos. O espelho está em `build/portoes.txt` e os logs em `build/portoes_logs/`.
- O autoteste subiu de 1.000 para 1.007 provas: cinco vértices e emendas de relevo, folga sobre a
  encosta, fronteira do turno e desvio do selo de casa vazia.
- O manifesto público respondeu 200 com 233 bytes dizendo `1.2.0`; a cabeça do zip respondeu 200
  com 46.282.080 bytes e `application/zip`.
- O zip foi baixado de volta pelo endereço público e batido com o local: mesmo sha256, mesmo
  tamanho. O conteúdo do zip é um único `CivProto.exe` de 118.241.000 bytes.
- A suíte de atualizações fechou 177 provas, 0 falhas, com a versão nova derivada da instalada.
- Uma sonda headless pôs a versão instalada em 1.1.0 e consultou o manifesto público de verdade,
  pelo mesmo `HTTPRequest` do jogo: o estado virou disponível, a versão publicada lida foi 1.2.0,
  o botão passou a oferecer "Baixar a versão 1.2.0", o endereço guardado foi o zip do manifesto e
  o clique no botão emitiu o pedido de download, sem abrir navegador e sem baixar o zip. Log em
  `build/prova_cliente_110.log`; a sonda é `build/sonda_cliente_atualizacao.gd`.
- Depois da sonda, os sete saves do dono continuavam com os hashes do backup (7 de 7) e o
  `project.godot` seguia em 1.2.0; a versão simulada só existiu na memória do processo.
- A atualização real da instalação 1.1.0 do dono não foi executada: ele pediu para testar o fluxo
  ele mesmo. O que a sonda prova é o que o cliente 1.1.0 lê, oferece e pede ao clicar; a troca do
  zip na pasta continua sendo um passo manual.

## O que ficou de fora na 1.2.0, e o que entrou depois

O zip publicado da 1.2.0 não contém os itens abaixo; eles entraram no `main` depois da publicação,
com o pedido "Prosiga com o que falta" do dono, e estão medidos na
[nota 104](104-o-que-faltava-depois-da-1-2-0.md). Nenhuma release nova foi publicada: o manifesto
em `/srv/civproto/versao.json` continua em 1.2.0, e o zip da 1.2.0 continua o mesmo, com o sha256
`7B06E1116E1B48D2F453B25E9785EE60FA811725A478EBFE07C55211CCD2BDE2`.

- **Cartão único a 360 px e prévia de combate dentro dele:** entregues no `main`, com a coluna do
  turno, do minimapa e do progresso movida para o canto inferior esquerdo. A prova de tela é
  `capturas/hud-cartao-360-previa.png`.
- **Save versão 7:** guarda o motivo de cidade travada e as casas de missão já conectadas, para
  carregar não repetir avisos; a versão 6 continua aceita. `tools/teste_avisos_salvos.gd` tem 64
  provas.
- **Desgaste de guerra e preço da paz:** 1 ponto de volta por turno, até 20, e 1 de ouro de desconto
  a cada 2 pontos, até 10; as barras 40/55/70 não mudaram. `tools/teste_diplomacia.gd` tem 1.407
  provas.
- **Poda e guia:** `ferramentas/distribuir.ps1` foi podado (12 provas em
  `tools/teste_distribuir.ps1`), e `docs/como-jogar.md` passou a dizer versão 1.2.0, empacotado como
  `LEIA-ME.md`. Entrou no commit `0acafdb`.
- **A instalação do dono continua na 1.1.0**, e a 1.2.0 só está no servidor. A sonda com a versão
  simulada 1.1.0 mostrou o estado disponível e o botão de baixar; o teste do fluxo real, na
  instalação dele, é do dono e segue pendente.
