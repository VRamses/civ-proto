# Contrato da fase 18: povos reais, regras firmes, interface limpa, terreno legível

Aberto em 03/12/2026, depois da entrega da fase 17. O autor pediu três coisas em uma
mensagem: trocar os rivais fictícios por povos reais com o Brasil incluído, montar a equipe
para trabalhar em regras e interface, e buscar nas referências como o terreno mostra árvore,
montanha e mar.

## O que a fase 18 entrega

| Frente | O que muda para quem joga | Dono | Arquivos |
|---|---|---|---|
| Povos | Os oito rivais passam a ser povos reais, com o Brasil entre eles | `povos` | `data/sim/lideres.json`, `docs/estudio/34-povos-reais.md` |
| Regras | Rota revalidada, cidade no caminho avisa, impasse de duas unidades resolvido, nome de cidade validado, motivo real na recusa de produção, previsão do ponteiro sempre responde | `regras` | `scripts/sim/jogo.gd`, suítes do modelo |
| Interface | Declutter aplicado e uma fonte única de tokens no lugar das constantes soltas | `interface` | `scripts/hud.gd`, `scripts/ui/tokens.gd`, `docs/estudio/33-declutter-hud.md` |
| Terreno | Árvore na floresta, serra em vez de cone, mar com profundidade e espuma, pico não atravessa mais a névoa | `terreno` | `scripts/hex_grid.gd`, `scripts/nevoa3d.gd`, `scripts/vegetacao3d.gd`, `scripts/agua3d.gd` |
| Referências | O que Civ V e VI, Humankind, Old World, Endless Legend, Before We Leave e Anno 1800 fazem com árvore, montanha e mar, e o que se aplica aqui | `pesquisa` | `docs/estudio/31-terreno-referencias.md` |

O lead integra: liga a vegetação e a água em `scripts/main.gd`, revisa o diff inteiro, roda
as suítes, faz os commits e o push.

## Invariantes que valem para todas as frentes

1. Só código próprio. Nada de sprite, textura de terceiro, asset baixado ou biblioteca web.
   O jogo é desktop, Godot 4.7.2, Vulkan, Forward+, câmera fixa em -52 graus.
2. Save em `VERSAO 4` continua legível. Campo novo de estado exige migração e prova.
3. As 19 suítes headless (`rodar_testes.cmd`) e as 503 provas de cena (`--autotest`, nunca com
   `--headless`) fecham verdes. Contagem que muda por decisão de desenho muda também a doc que
   a cita, com o número medido.
4. Um arquivo, um dono por rodada. `scripts/main.gd` é do lead; nenhum agente escreve nele.
5. Comentário e doc em português com acento, UTF-8 sem BOM, LF, nenhum travessão.

## Povos: a decisão de projeto

Os `id` dos oito rivais **não mudam**, porque vão para o save e trocá-los quebraria partida
gravada. O que muda é o texto: `nome` passa a ser o povo e `titulo` passa a ser o líder com
epíteto, no formato que a tela já usa ("Brasil, Dom Pedro II, o Pacificador").

Os `eixos` de personalidade e o `prazo_promessa` de cada id **ficam intactos**: são
balanceamento medido na fase 11 e remedido na 17, não texto de sabor. A escolha do povo segue
o eixo dominante do id, e a promessa e o segredo são reescritos na voz do líder real, com o
gênero dos pronomes concordando.

## Terreno: o alvo de leitura

O mapa precisa ser lido de longe, sem contar casa, com a câmara parada:

- floresta lê como floresta por silhueta e agrupamento, não por cor de tampo;
- montanha lê como serra (dois ou três cumes numa crista), com face iluminada e face na sombra,
  e não como cone pálido de parede preta;
- mar lê raso, fundo e costa (faixa de espuma), com onda barata;
- nada de terreno escondido aparecendo: névoa cobre o relevo da casa inteira, inclusive o pico.

## Ordem de integração

1. Povos (dado e doc, sem tocar em script de vista).
2. Regras (modelo e suítes).
3. Interface (HUD e tokens).
4. Terreno (malhas e névoa), por último, porque a ligação em `scripts/main.gd` e o autoteste de
   cena são do lead.

Cada frente entra em commit próprio. Se uma frente atrasar, ela sai da rodada e vira tarefa da
fase 19 em vez de segurar as outras.

## O que esta fase não faz

- Escolher o povo do jogador (hoje o jogador não tem povo, e dar povo sem habilidade própria
  seria só rótulo). Fica para quando houver habilidade de civilização.
- Tela de relatório de turno (T11), lista de saves (T13), opções (T14) e civilopedia (T16).
- Áudio: o projeto continua com zero arquivo de som.
