# Estúdio: equipe, papéis e execução em paralelo

Este documento é o organograma operacional. Ele diz quem faz o quê, qual agente cuida de qual pasta, como o trabalho roda em paralelo sem dois agentes brigarem pelo mesmo arquivo, e onde entra o motor gratuito.

## Organograma

```
Ramses (fundador e diretor criativo, humano)
└── Produção (orquestrador, agente pago principal)
    ├── Design de sistemas
    ├── Design de UX/UI
    ├── Direção de arte
    ├── Arte técnica
    ├── Programação de simulação
    ├── Programação de apresentação
    ├── Ferramentas e dados
    └── Garantia de qualidade
        └── Bolsão de estagiários (fan-out em motor gratuito)
```

## Papéis

| # | Papel | Responsabilidade | Entrega concreta | Dono dos arquivos | Motor |
|---|---|---|---|---|---|
| 0 | Fundador e direção criativa | Diz o que o jogo é, aprova estilo, corta escopo | Decisões e veto | Nenhum arquivo | Humano |
| 1 | Produção | Fecha contrato, prioriza, integra, faz commit e push | Roadmap, backlog, revisão | `docs/estudio/05-backlog.md`, git | Pago |
| 2 | Design de sistemas | Regras, números, agendas, balanceamento | `04-sistemas.md`, `data/*.json` | `data/sim/` | Pago na decisão, grátis no volume |
| 3 | Design de UX/UI | Fluxos, telas, tooltips, acessibilidade, tom de voz | `03-ux.md`, fichas de tela, microtexto | `docs/estudio/03-ux.md`, `ui/` | Pago na decisão, grátis na variação |
| 4 | Direção de arte | Bíblia de arte, paleta, shader, consistência entre telas | `02-arte.md`, guia de ícones | `docs/estudio/02-arte.md`, `arte/` | Pago |
| 5 | Arte técnica | Modelos, UV, atlas, LOD, importação no Godot | Assets e presets | `arte/modelos/`, `arte/materiais/` | Pago, com apoio de pack CC0 |
| 6 | Programação de simulação | Núcleo determinístico, eventos, save, testes | Código puro, sem nó de cena | `scripts/sim/` | Pago |
| 7 | Programação de apresentação | Render, câmera, UI, animação, entrada | Código Godot | `scripts/view/`, `ui/` | Pago, grátis no boilerplate |
| 8 | Ferramentas e dados | Schema, validador, editor de conteúdo, pipeline | Código e CLI | `tools/`, `data/schema/` | Pago |
| 9 | Garantia de qualidade | Harness de teste, partidas automáticas, relatório de balance | Testes e relatórios | `tests/` | Grátis em massa, pago no diagnóstico |

## Onde entra o motor gratuito

Regra de ouro do estúdio: **gratuito executa, não decide e não pesquisa.** O briefing chega fechado, com todos os fatos dentro, e o retorno é sempre no formato pedido.

| Trabalho | Motor | Por que |
|---|---|---|
| Preencher tabela de conteúdo a partir de lista fechada (tecnologias, edifícios, nomes, descrições) | Gemini Lite (grátis) | Volume alto, decisão já tomada |
| Variação de microtexto de interface (3 opções de frase para o mesmo botão) | Gemini Lite (grátis) | Barato e descartável |
| Tradução de rascunho pronto | Gemini Lite (grátis) | Texto já aprovado |
| Checklist de QA de uma lista de telas | Gemini Lite (grátis) | Mecânico |
| Tarefa curta e repetitiva, sem rede | Bolt local | Custo zero, latência baixa |
| Regra de jogo, arquitetura, contrato de dados, revisão de código, `git push` | Pago | Erro aqui contamina o resto |

Limite operacional: 500 chamadas por dia no Gemini Lite. Lote grande e único rende mais que vinte chamadas pequenas, porque o custo fixo de contexto por filho é alto.

### Prova da via gratuita nesta rodada

Foi pedido a um subagente em Gemini Lite um rascunho de 20 tecnologias em JSON, com lista fechada de desbloqueios e faixas de custo por era. O retorno chegou em 40 segundos e foi **reprovado em quatro pontos**, todos visíveis na revisão:

1. Um identificador saiu com acento (`estratégia_eqüestre`), o que quebra a regra de `id` em ASCII.
2. A árvore ficou uma fila indiana: cada tecnologia requer exatamente a anterior, sem ramificação. Serve como enchimento, não como árvore de decisão.
3. Metade da lista fechada de desbloqueios ficou sem uso (medicina, educação, bússola, imprensa, oficina).
4. Grafia misturada: `electrificacao_urbana` com nome "Eletrificação".

Rascunho guardado em `docs/estudio/exemplos/tecnologias-rascunho-gratuito.json`. A lição não é que o motor gratuito é ruim: é que o portão de validação é obrigatório e que decisão de desenho não se delega. O que se delega é a digitação.

### Segunda rodada, 29/11/2026

Duas faixas gratuitas rodaram em paralelo com briefing fechado, enquanto a faixa de ferramentas escrevia o contrato de dados.

**UX, seis wireframes.** Voltaram as seis telas na ordem pedida, com hierarquia utilizável e os textos de apoio no lugar. Três defeitos na revisão: a caixa saiu com 78 colunas em vez de 76, uma linha da árvore de tecnologia estourou a borda direita, e os rótulos vieram em inglês (`Rome`, `Legion`, `Fort`). O ASCII foi aproveitado e a diagramação foi regerada por `tools/gerar-wireframes.ps1`, que mede a linha e falha se passar de 74 colunas de conteúdo. Lição: largura de caixa se impõe por script, não por pedido no briefing.

**Dados, 12 edifícios e 8 unidades.** Todos os identificadores fixos foram respeitados e todos os números caíram dentro da faixa por era. Três defeitos: `Fabrica` sem acento, a biblioteca datada na era clássica enquanto o desbloqueio dela vem de tecnologia antiga, e muralha e quartel sem rendimento nenhum, porque o contrato v1 não tem campo de defesa.

Veredito: 50 objetos de conteúdo em uma rodada, com custo zero de token pago, e cerca de quinze minutos de revisão. O que se paga nessa via é revisão e portão automático, não chamada de modelo.

## Faixas de trabalho paralelas

Cada faixa tem um dono, uma pasta e um contrato. Duas faixas só se cruzam por contrato assinado.

| Faixa | Nome | Dono | Pasta | Contrato de saída |
|---|---|---|---|---|
| S | Simulação | Programação de simulação | `scripts/sim/` | `SimAPI`: criar estado por semente, aplicar comando, devolver eventos |
| R | Render e arte | Arte técnica | `arte/`, `scripts/view/render` | Bíblia de arte e materiais nomeados |
| U | Interface | UX/UI | `ui/`, `docs/estudio/03-ux.md` | Ficha de tela e biblioteca de componentes |
| D | Dados e ferramentas | Ferramentas | `data/`, `tools/` | Schema versionado e validador |
| Q | Qualidade | QA | `tests/` | Suíte e relatório de balance |
| P | Pesquisa | Produção | `docs/estudio/referencias/` | Fichas de referência com fonte |

## Contratos entre faixas

| # | Contrato | Dono | Consumidores | Regra de mudança |
|---|---|---|---|---|
| C1 | `data/schema/*.json` | Ferramentas | Todos | Mudança exige versão nova e migração |
| C2 | `data/sim/*.json` | Sistemas | Simulação, Interface | Só entra se o validador aprovar |
| C3 | `SimAPI` | Simulação | Apresentação, QA | Função pura, sem nó de cena, testável por linha de comando |
| C4 | `ViewAPI` (sinais) | Apresentação | Interface | Nome de sinal e carga definidos antes de codar |
| C5 | Bíblia de arte | Direção de arte | Arte técnica, Interface | Toda tela nova cita a seção usada |
| C6 | Ficha de tela | UX/UI | Apresentação | Nenhuma tela nasce sem ficha |
| C7 | `CREDITOS.md` | Arte técnica | Todos | Todo asset ou biblioteca entra no mesmo commit, com licença escrita |

## Regras de convivência entre agentes

1. **Um arquivo, um dono.** Nenhum agente edita arquivo de outra faixa sem tarefa aberta no backlog.
2. **Contrato antes de código.** Se dois agentes precisam do mesmo dado, o contrato é escrito primeiro.
3. **Grátis não decide.** O subagente devolve opções ou preenche tabela; a escolha é do dono da faixa.
4. **Integração a cada dois dias.** Faixa que não integra vira dívida.
5. **Toda tarefa tem critério de pronto escrito antes de começar.**

## Definição de pronto

| Tipo de entrega | Pronto quando |
|---|---|
| Documento | Tem decisão, motivo, alternativa descartada e dono |
| Código de simulação | Passa nos testes, é determinístico pela semente e não importa `Node` |
| Código de apresentação | Roda no jogo, tem captura de tela anexada na tarefa |
| Conteúdo em JSON | Passa no validador e não tem texto com travessão |
| Tela | Tem ficha, usa componentes da biblioteca e passou no teste de leitura |
| Asset 3D | Dentro do orçamento de triângulos e com material da bíblia |

## Rituais

- **Abertura de sprint:** 30 minutos para fechar contrato e critérios.
- **Fechamento de sprint:** quatro perguntas. Funciona? É legível? É consistente? Está testado?
- **Revisão adversarial a cada dois sprints:** um agente pago, sem contexto de autoria, tenta derrubar a entrega.
- **Registro de decisão:** toda decisão que custa mais de um dia vai para `docs/estudio/decisoes/` com data, motivo e alternativa descartada.

## O que não se delega, em nenhuma hipótese

Regra de jogo e balanceamento, arquitetura de código, contrato de dados, revisão de segurança, `git push`, credencial, texto que fala em nome do Ramses, e qualquer coisa que envolva dado pessoal.
