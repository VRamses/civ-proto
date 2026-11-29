# Civ Proto

Protótipo de jogo 4X com grade hexagonal 3D e câmera de inclinação fixa, no estilo do Civ V.
Todo o código é próprio: o único componente externo é o motor Godot (MIT), usado como biblioteca.
Nada foi copiado do Unciv, do OpenCiv3 ou de qualquer outro projeto.

![Mapa hexagonal com unidades e cidade](capturas/shot3.png)

Requer Godot 4.7 ou mais novo.

## Como abrir

- `jogar.cmd` abre o jogo direto.
- `editor.cmd` abre o editor do Godot no projeto.

Se o Godot estiver em outro lugar, troque o caminho dentro dos dois arquivos.

## Controles

| Ação | Tecla |
|---|---|
| Mover a câmera | W A S D ou setas |
| Aproximar e afastar | roda do mouse (aproxima no ponto do cursor) |
| Selecionar unidade | clique esquerdo |
| Mover unidade | clique direito no destino |
| Fundar cidade | B, com uma unidade do jogador selecionada |
| Próximo turno | N ou o botão no canto |
| Novo mapa | R |
| Cancelar seleção | Esc |

## O que já funciona

- Mapa 34 por 24 hexágonos gerado por ruído, com seis tipos de terreno: água, planície, campo, floresta, colina e montanha.
- Relevo em 3D: cada hexágono é um prisma com altura própria, e montanha tem pico.
- Câmera em perspectiva com inclinação fixa de 52 graus, pan e zoom no cursor, sem rotação (a rotação existe no código atrás de `allow_rotation`, desligada).
- Quatro unidades, seleção, caminho por busca em largura, animação de movimento e gasto de movimentos.
- Fundação de cidade e ciclo de turno com reposição de movimentos.
- Captura de tela automática para conferência visual.

## Estrutura

| Arquivo | Papel |
|---|---|
| `main.tscn` | cena raiz, só um nó com o script |
| `scripts/main.gd` | ambiente, peças, HUD, entrada e turnos |
| `scripts/hex_grid.gd` | matemática hexagonal, geração do terreno e malha |
| `scripts/camera_rig.gd` | câmera de inclinação fixa com pan e zoom |
| `capturas/` | imagens de conferência |

## Verificação automática

```
godot --headless --path . --quit-after 30
godot --path . --autotest
```

O primeiro comando pega erro de script. O segundo move uma unidade, funda cidade, vira o turno e imprime o estado, terminando com `AUTOTEST OK`.

## Documentos do estúdio

O plano de produção fica em `docs/estudio/`. É o contrato de trabalho das faixas paralelas.

| Documento | Conteúdo |
|---|---|
| [Visão do produto](docs/estudio/00-estudio.md) | Missão, pilares, referências e escopo fechado da versão 1 |
| [Equipe e execução](docs/estudio/01-equipe.md) | Papéis, agentes, faixas paralelas, contratos e uso do motor gratuito |
| [Arte](docs/estudio/02-arte.md) | Decisão sobre cel shading, paleta, orçamento de modelo e consistência |
| [UX e interface](docs/estudio/03-ux.md) | Princípios, referências, telas, padrões e acessibilidade |
| [Sistemas](docs/estudio/04-sistemas.md) | Inventário do Civ V, o que herda e o que corta, e o modelo de agendas |
| [Backlog](docs/estudio/05-backlog.md) | Tarefas por sprint, dono, dependência e critério de pronto |

## Licença

Proprietária, todos os direitos reservados. O repositório é privado e o código não é aberto.
O texto está em `LICENSE`, os componentes de terceiros e suas licenças em `CREDITOS.md`, e a decisão registrada em [decisões/001](docs/estudio/decisoes/001-licenca-e-plataforma.md).

## Próximos passos

1. Relevo mais legível: costa com praia, encostas mais marcadas e árvores nos hexágonos de floresta.
2. Cidade com produção e crescimento, e uma árvore de tecnologia pequena.
3. Combate e uma inteligência artificial simples que expande e ataca.
