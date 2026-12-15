# 104. O que faltava depois da 1.2.0

**Data:** 15/12/2026, à tarde.
**Pedido do dono:** "Prosiga com o que falta", depois da release 1.2.0 publicada e do teste da sonda
que leu o manifesto público como um cliente 1.1.0.
**O que este documento cobre:** os itens que ficaram reservados fora da 1.2.0, mais a poda e o guia
que já tinham entrado no commit `0acafdb`. A release 1.2.0 não foi refeita, o manifesto público
continua em 1.2.0 e a instalação do dono continua na 1.1.0.

**Depois desta rodada:** em 15/12/2026, à noite, o dono pediu "Pode rodar a build e liberar a release"
e a 1.3.0 foi publicada com os itens desta nota; o estado publicado está na
[nota 105](105-a-release-da-versao-1-3-0.md). As frases abaixo sobre "nenhuma release nova" e "o
manifesto segue em 1.2.0" descrevem a rodada da tarde.

Os dois consertos que o dono pediu antes da release (o traçado sumindo em elevação e o indicador de
turno mais centralizado no tile) estão na 1.2.0 e na [nota 103](103-a-release-da-versao-1-2-0.md).
Esta rodada não mexe neles.

## 1. O cartão único de 360 px com a prévia dentro

**O que era.** O HUD de 14/12 tinha dois retângulos no rodapé: o cartão da unidade e, ao lado dele,
uma faixa de prévia de 380 px. Os botões ficavam no cartão; a prévia só lia o número. A tentativa de
pôr a prévia no lugar das ações tinha perdido o botão `Parar` da rota e foi revertida.

**O que ficou.** Um cartão só, de 360 px, no canto inferior direito, com a prévia do combate como
faixa interna de 88 px entre o detalhe e a grade de ações. O cartão cresce para cima e mantém o pé:
as ações descem inteiras, continuam clicáveis e nenhum botão some. A coluna do turno foi para o canto
inferior esquerdo: minimapa de 280 x 190 e botão de próximo turno de 280 x 52 a 20 px da borda
esquerda, e o painel do progresso de 360 x 104 a 16 px, 30 px acima do botão.

**Medida em tela cheia.** Em 3440 x 1440 (lógica 1887,952 x 790,306, escala 1,14), com a prévia
aberta, o papel do cartão mede 360 x 294 em unidades lógicas, com pé e direita a 16 px das bordas
lógicas. Na captura `capturas/hud-cartao-360-previa.png`, a caixa de papel ocupa x 2757..3408 e
y 877..1407, ou 652 x 531 pixels. O cartão está no canto inferior direito, o minimapa e o botão de
turno estão no canto inferior esquerdo, e nada se sobrepõe.

**Alturas do cartão da unidade.** O pé é fixo e o topo sobe com o conteúdo: 106 px sem ação, 150 px
com uma fileira, 194 px com duas; a prévia soma 100 px (88 + 12 de vão), chegando a 294 px com duas
fileiras. O painel da cidade continua com 420 px de largura.

**Arquivos.** `scripts/hud/faixa.gd` (medidas e montagem), `scripts/hud/cartao.gd` (prévia interna),
`scripts/hud/telas.gd`, `scripts/ui/minimapa.gd` e `scripts/main.gd` (medição da captura e provas de
cena).

**Provas.** `tools/teste_acessibilidade.gd` 988 provas; `tools/teste_painel_cidade.gd` 158 (três
cartões com lombada, duas famílias, nenhuma lombada vermelha solta); `tools/teste_acoes.gd` 219;
autoteste de cena com 1.008 provas; a captura acima. A bateria completa está em §6.

## 2. Save versão 7: as marcas de aviso

**O defeito.** Carregar uma partida repetia avisos que o jogador já tinha visto: o teto de unidades
por cidade e a linha de missão de cidade-estado já cumprida. O retrato da versão 6 levava a cidade
travada e a missão, mas o carregamento descartava o motivo da trava e o conjunto de recursos já
conectados, e o turno seguinte refazia os dois avisos. A sonda de 106 turnos registrou 690 eventos
na partida carregada contra 687 na que nunca parou.

**O que mudou.** O save passou à versão 7. A cidade guarda `motivo_travada` (`"teto"` ou `"espaco"`)
junto de `travada`, e a missão de recurso guarda `conectados`, o conjunto de recursos da revelação.
`scripts/sim/salvar.gd` confere os dois campos; `scripts/sim/jogo.gd` grava os dois no retrato e os
devolve no carregamento. Uma cidade travada sem o motivo é refeita pelo teto e pela casa livre; uma
missão sem o conjunto usa como base o que está conectado na carga, para não concluir sozinha nem
pagar os +8 de influência sem recurso novo.

**Compatibilidade.** O save da versão 6, e os anteriores, continua aceito. A versão 7 não é lida por
um jogo 1.2.0: quem instalar a 1.2.0 depois de jogar esta rodada não abre o save novo. O teste da
versão 6 sem as marcas prova a carga, a inferência das duas marcas, a ausência dos avisos repetidos,
a cidade que continua travada e a produção que sai quando o teto libera.

**Provas.** `tools/teste_avisos_salvos.gd`, nova, com 64 provas; `tools/teste_salvar.gd` com 504;
`tools/teste_pesquisa.gd` com 224, já que a versão mínima do arquivo mudou. O autoteste também passa
com a versão 7.

## 3. Desgaste de guerra e preço da paz

**Regra.** Cada turno completo de guerra devolve 1 ponto da opinião, até 20 pontos, e cada 2 pontos
de desgaste dão 1 de ouro de desconto na paz, até 10 de ouro. A guerra continua valendo -30 no
político; o desgaste sobe esse peso até -10. As barras de opinião 40/55/70 e o piso de 30 para
oferecer paz não mudaram. O relógio começa no turno da declaração (`guerra_desde`), é zerado quando a
guerra termina e uma partida antiga sem o campo começa a contar na carga.

**Como fica na prática.** Um líder neutro, sem memória e sem tratado, em guerra:

| turnos completos de guerra | opinião | preço da paz |
|---|---|---|
| 0 | 20 | não oferece (piso 30) |
| 10 | 30 | 15 de ouro |
| 20 | 40 | 10 de ouro |

Na dificuldade normal, a barra é 55: esperar sozinho chega a 40 e não fecha a paz, porque o desgaste
tem teto. Um tributo soma +10 no político do turno e +10 na memória e leva a 60, o que fecha a paz de
graça. A barra dura de 70 não foi exercitada em partida; só as contas e a recusa.

**Correção de passagem.** `politica` cobrava -6 enquanto `trava_ate` fosse maior que zero, mesmo
depois de o turno da trava passar. `aceitaria` já comparava com o turno, então a trava barrava o
tratado só até certo turno, mas o peso da opinião ficava para sempre. Agora as duas funções comparam
com o mesmo turno: a trava pesa até o turno guardado e some nele. É o que permite a opinião voltar
depois de uma promessa quebrada, e o que faz o preço da paz voltar ao normal. Três provas novas
cobrem o turno anterior, o turno da trava e a linha que some.

**Provas.** `tools/teste_diplomacia.gd` com 1.407 provas, incluindo o desgaste, o piso, o preço, a
recusa, o tributo, a paz e a trava; `tools/teste_partida_completa.gd` com 80. A carga de uma guerra
antiga sem `guerra_desde` é provada na própria suíte de diplomacia, que carrega o retrato das versões
7 e anterior.

## 4. Poda do distribuir e guia do jogador

- `ferramentas/distribuir.ps1` foi podado no que não era usado; `tools/teste_distribuir.ps1` fechou
  12 provas nesta rodada. Commit `0acafdb`. Na 1.3.0 o teste passou a 15 provas com o caso de
  caminho completo do `ls`; ver [105](105-a-release-da-versao-1-3-0.md).
- `docs/como-jogar.md` foi reescrito para 177 linhas e passou a dizer versão 1.2.0; o pacote de teste
  montado por `embalar.ps1` o leva como `LEIA-ME.md`, enquanto o zip de atualização do
  `distribuir.ps1` traz só o executável. A revisão de texto e de links entrou no mesmo commit. Na
  1.3.0 o guia passou a 193 linhas e à versão 1.3.0, com a seção de atualização.
- O zip de atualização da 1.2.0 não leva `LEIA-ME` nem guia, só o `CivProto.exe`; o zip da 1.3.0
  segue o mesmo desenho. O guia novo vale para o repositório e para o pacote de teste.

## 5. O que não foi feito

- **Nenhuma release nova.** O manifesto em `/srv/civproto/versao.json` segue em 1.2.0, o zip segue
  com 46.282.080 bytes e sha256 `7B06E1116E1B48D2F453B25E9785EE60FA811725A478EBFE07C55211CCD2BDE2`.
- **A instalação do dono não foi aberta nem atualizada.** Ela segue na 1.1.0. O fluxo real de
  atualização, com o zip substituindo o exe, continua sendo teste do dono.
- **O zip da 1.2.0 não contém esta rodada.** Quem baixar 1.2.0 recebe o HUD anterior, o save versão 6
  e a diplomacia sem desgaste. Estas mudanças estão no `main` para a próxima release, que precisa de
  um pedido do dono.

## 6. Provas e portões

- Bateria completa (`rodar_testes.cmd`): 52 suítes, 15.872 provas, 0 falhas, `suites com falha: 0`.
  A soma sai das linhas `provas:` da saída e foi conferida contra a lista do `README.md`.
- Autoteste de cena com janela: `log provas_ok=1008 falhas=0`, `AUTOTEST OK`.
- Portões de 15/12/2026 (`tools/portoes.ps1`), com APPDATA isolado em `build/appdata_portoes`:
  8 de 8 verdes, `RESULTADO: ok`. Logs em `build/portoes_logs/`: 1 suítes 15.872; 2 estado;
  3 autoteste 1.008; 4b referências 132 arquivos e 0 citações quebradas; 4c fontes; 4d travessões
  407 arquivos e 0 travessões; 4e silhuetas; 5 validador. O espelho está em `build/portoes.txt`.
