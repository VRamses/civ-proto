# Contrato da fase 8

Referência: F8 de `14-fases-e-estimativa.md`, "Vitória, Legado, menu e tutorial". Esta fase fecha o
brinquedo: a partida passa a ter três condições de vitória com motivo na tela, um número de Legado para
desempate, um menu de partida de verdade e um tutorial de cinco passos que ensina a jogar sem ajuda.

A fase é cortada em quatro partes, e só as duas primeiras são delegáveis a agente porque são módulo puro
sem cena:

1. `scripts/sim/vitoria.gd`, condições de vitória e Legado, com `tools/teste_vitoria.gd`.
2. `scripts/sim/tutorial.gd`, máquina de passos do tutorial, com `tools/teste_tutorial.gd`.
3. Integração na simulação e na cena (lead): `jogo.gd` chamando `Vitoria.avaliar`, `hud.gd` mostrando
   progresso e painel de fim com motivo e Legado, `main.gd` com o menu e a tecla do tutorial.
4. Prova de cena (lead): menu abrindo, continuar e nova partida, tutorial avançando por clique, painel de
   fim com motivo e Legado.

## 1. Módulo de vitória

Arquivo `scripts/sim/vitoria.gd`, `extends RefCounted`, `class_name Vitoria`, todas as funções `static`.
Não conhece `jogo.gd`, não tem `rand`, relógio, `print` nem estado global: recebe o retrato da partida em
`Dictionary` e devolve `Dictionary`.

O estado recebido é o mesmo de `jogo.gd.retrato_para_arquivo()`, com `turno`, `jogadores`, `cidades`,
`unidades` e `tecnologias`. Cada cidade tem `dono`, `nome`, `populacao` e `tiles`; cada jogador tem `id`,
`nome`, `ouro`, `ciencia`, `cultura` e `tecnologias` (lista de ids conhecidos).

Constantes obrigatórias:

| Constante | Valor | Papel |
|---|---|---|
| `TOTAL_DE_TECNOLOGIAS` | 30 | tamanho da árvore da fase 4 |
| `CULTURA_PARA_VITORIA` | 900 | cultura acumulada que fecha a vitória cultural |
| `PONTOS_POR_CIDADE` | 100 | peso do Legado |
| `PONTOS_POR_TECNOLOGIA` | 40 | peso do Legado |
| `PONTOS_POR_POPULACAO` | 5 | peso do Legado |
| `PONTOS_POR_TILE` | 2 | peso do Legado |
| `PONTOS_POR_CULTURA` | 0,1 | peso do Legado, aplicado como `cultura / 10` inteiro |
| `PONTOS_POR_OURO` | 0,2 | peso do Legado, aplicado como `ouro / 5` inteiro |

Funções:

| Função | Devolve |
|---|---|
| `avaliar(estado) -> Dictionary` | `{fim, tipo, vencedor, motivo, legado}` |
| `legado(estado) -> Dictionary` | `{dono: pontos}` para todo jogador |
| `condicao_do_dono(estado, dono) -> String` | `"dominacao"`, `"ciencia"`, `"cultura"` ou `""` |
| `progresso(estado, dono) -> Dictionary` | `{ciencia, cultura, dominacao}`, cada um com `tem` e `falta` |
| `texto_do_motivo(tipo, nome_do_dono) -> String` | frase pronta para o painel de fim |

Regras das condições, nesta ordem de prioridade quando duas fecham no mesmo turno:

1. **Dominação.** O outro jogador não tem cidade nem unidade. Só vale com dois jogadores, que é o que a
   partida tem hoje.
2. **Ciência.** O dono conhece `TOTAL_DE_TECNOLOGIAS` tecnologias distintas, contadas por id, sem contar
   id repetido.
3. **Cultura.** O dono tem `cultura >= CULTURA_PARA_VITORIA`.

`condicao_do_dono` devolve a condição do próprio dono, para o HUD mostrar "falta tanto". `avaliar`
devolve `fim=false`, `tipo=""`, `vencedor=-1` e `motivo=""` quando ninguém fechou, e `legado` sempre
preenchido, inclusive no meio da partida, porque o painel de fim e o HUD leem dele.

`motivo` sai em português acentuado, sem travessão, com o nome do vencedor vindo do estado, nunca fixo no
código. Exemplo: `O rival perdeu a última cidade e a última unidade.`

## 2. Módulo do tutorial

Arquivo `scripts/sim/tutorial.gd`, `extends RefCounted`, `class_name Tutorial`, todas as funções
`static`, sem estado global, sem `rand` e sem relógio: o estado do tutorial é um `Dictionary` que o
chamador guarda.

Os cinco passos, nesta ordem:

| Índice | Passo | Evento que avança |
|---|---|---|
| 0 | selecionar o colono | `"selecionar_colono"` |
| 1 | fundar a primeira cidade | `"fundar"` |
| 2 | abrir o painel da cidade | `"abrir_cidade"` |
| 3 | escolher a produção | `"escolher_producao"` |
| 4 | virar o turno | `"virar_turno"` |

Funções:

| Função | Devolve |
|---|---|
| `passos() -> Array` | lista de `{indice, chave, titulo, texto}` |
| `inicial() -> Dictionary` | `{indice: 0, concluido: false}` |
| `avancar(estado_tutorial, evento) -> Dictionary` | estado novo, duplicata, sem mutar a entrada |
| `texto(estado_tutorial) -> String` | o texto do passo atual, ou o texto de conclusão |
| `titulo(estado_tutorial) -> String` | o título curto do passo atual |
| `concluido(estado_tutorial) -> bool` | verdadeiro depois do último passo |
| `progresso(estado_tutorial) -> String` | `"2 de 5"` para o rodapé da tela |

Regras:

- Evento fora do passo atual não avança nada: devolve duplicata igual e `concluido` falso.
- Evento repetido depois do último passo continua concluído, sem erro e sem voltar.
- Passo concluído não volta atrás: não existe função de retroceder.
- Texto curto, em português acentuado, sem travessão e sem jargão. Cada `texto` diz o que fazer com o
  mouse, porque o tutorial ensina na tela e não em documento.

## 3. Integração, do lead

- `jogo.gd`: `avancar_turno` e o fim de partida passam a consultar `Vitoria.avaliar` depois da checagem
  de dominação que já existe, e o painel de fim passa a mostrar tipo, motivo e Legado. A vitória por
  ciência e a por cultura entram no mesmo lugar em que hoje entra a derrota por limite de turnos.
- `hud.gd`: o painel de fim lista motivo e Legado dos dois lados; o cartão de pesquisa ganha uma linha
  discreta de progresso de vitória, sem competir com a barra de recursos.
- `main.gd`: menu de partida com nova partida, continuar, carregar e sair; tecla do tutorial; o tutorial
  é estado da cena, não da simulação, e por isso não entra no retrato.
- Toda ação do menu e do tutorial responde por clique e por teclado, na mesma regra da fase 3.

## 4. Provas mínimas

- `tools/teste_vitoria.gd`, no mínimo 80 provas: as três condições fechando e não fechando, prioridade
  quando duas fecham juntas, contagem de tecnologia sem repetir id, legado com os pesos da tabela,
  legado no meio da partida, estado sem jogador, estado com cidade de dono inexistente, determinismo com
  o mesmo estado duas vezes, e ausência de `rand`, `print` e relógio no módulo.
- `tools/teste_tutorial.gd`, no mínimo 40 provas: os cinco passos em ordem, evento errado não avança,
  evento repetido depois do fim, `progresso` em cada passo, texto com acento, título curto, duplicata sem
  mutar a entrada, e ausência de estado global.
- Prova de cena: menu abrindo e fechando, continuar retomando a partida salva, nova partida zerando,
  tutorial avançando por clique, painel de fim com motivo e Legado.

## 5. Riscos

- **Número de vitória cultural escolhido no escuro.** 900 sai de uma conta de cultura por turno de 6 a 8
  com duas cidades, que dá vitória perto do turno 140. Se o balanceamento mudar, o número muda e a prova
  acompanha.
- **Menu e save na mesma tecla.** Continuar e carregar usam o mesmo arquivo de F9 hoje. O menu tem que
  dizer qual arquivo está lendo, senão o jogador não sabe o que vai continuar.
- **Tutorial guiado por evento pode travar.** Se o jogador fundar a cidade por outro caminho, o passo
  certo precisa ser aceito pelo evento, e não pela tecla. O teste prova evento fora de ordem.

## 6. O que ficou pronto

Fechado em 02/12/2026, com a suíte headless em 1348 provas e a de cena em 158.

- `scripts/sim/vitoria.gd`, 168 provas em `tools/teste_vitoria.gd`: as três condições, prioridade
  dominação, ciência, cultura, desempate por menor id, Legado com os seis pesos, `progresso` por
  condição, textos com acento, estado malformado, e as dezesseis provas de integração que rodam a
  simulação de verdade (`jogo.estado_partida()` fechando por cultura, por ciência completa e por rival
  zerado, e derrota quando o jogador fica sem cidade e sem unidade).
- `scripts/sim/tutorial.gd`, 113 provas em `tools/teste_tutorial.gd`: os cinco passos em ordem, evento
  fora de ordem não avança, evento repetido depois do fim, `progresso` em cada passo, estado malformado
  e ausência de estado global.
- `jogo.gd`: `estado_partida()` passou a delegar a decisão ao módulo e devolve `fase`, `motivo`,
  `tipo`, `vencedor`, `progresso` e `legado`; `estado_para_vitoria()`, `avaliacao_de_vitoria()` e
  `resumo_de_vitoria()` são a porta de leitura para a cena.
- `hud.gd`: cartão do canto inferior esquerdo em dois modos (passo do tutorial e caminho da vitória),
  menu inicial com nova partida, continuar, carregar, tela cheia e sair, e painel de fim com motivo,
  Legado dos dois lados e as três condições.
- `main.gd`: o tutorial avança pelo estado observado (unidade selecionada, cidade fundada, painel
  aberto, fila escolhida, turno virado), F1 liga e desliga o cartão, F10 reabre o menu, e o menu barra
  a entrada do mapa enquanto está aberto.
- Prova de cena, 46 provas novas: cartão nascendo no tutorial, cada ação levando ao passo seguinte,
  troca para o caminho da vitória, F1, painel de fim com Legado, menu abrindo e fechando por Esc, Enter
  e F10, clique barrado pelo menu e nova partida recomeçando o tutorial.

### Desvios do contrato

- O cartão de progresso não entrou no cartão de pesquisa como dizia a seção 3: ele ocupa o canto
  inferior esquerdo, sozinho, porque o cartão de pesquisa já tem três linhas e o número de vitória
  ficaria escondido atrás do painel da casa.
- O menu não pausa a simulação: a partida é montada atrás dele e "Continuar" só fecha a sobreposição.
  Como nada avança sem o jogador virar turno, o efeito é o mesmo de pausa, sem um segundo caminho de
  inicialização para manter.
- "Carregar jogo salvo" fica desabilitado quando `user://partida.json` não existe, em vez de abrir e
  avisar depois do clique.
- A opção de tela é uma linha do menu, alternando janela e tela cheia; não há resolução nem escala de
  interface configurável nesta fase.

