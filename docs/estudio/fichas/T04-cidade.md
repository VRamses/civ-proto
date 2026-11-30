# Ficha de tela modelo: T04, cidade e produção

Quinto artefato do Sprint 0. A ficha vale como gabarito: toda tela nova copia a estrutura e troca só o conteúdo.

## Identidade

| Campo | Valor |
|---|---|
| Tela | T04, painel da cidade |
| Origem | `docs/estudio/telas/T04-cidade.png` |
| Camada | sobreposição lateral direita, sobre o mapa, sem escurecer a cena |
| Atalho | `C` abre, `C` ou `Esc` fecha |
| Estado inicial | fechado |
| Quem usa | jogador, com a cidade selecionada |

## Objetivo do jogador

Ver o que a cidade está produzindo, quanto falta, o que dá para produzir agora e o que muda se ele trocar. Três perguntas, uma tela: **quanto rende**, **o que sai**, **quanto falta**.

## Composição

| Zona | Conteúdo | Medida |
|---|---|---|
| Cabeçalho | nome da cidade, população, dono, taxa de crescimento | 100% por 64 px |
| Fila | item em produção, barra, turnos restantes, controle de troca | 100% por 96 px |
| Lista de produção | 4 a 6 itens disponíveis, com custo e motivo de bloqueio | 100% com rolagem |
| Rodapé | rendimento da cidade e fechar | 100% por 48 px |

## Estados

| Estado | O que muda |
|---|---|
| Fila vazia | a fila vira aviso âmbar "Nada em produção" e o foco cai no primeiro item disponível |
| Item bloqueado | linha em 45% de opacidade, cadeado, e o motivo escrito em texto, nunca só no ícone |
| Produção concluída | a linha da fila pisca uma vez em verde e o evento entra na lista de avisos |
| Cidade do rival | painel abre em modo leitura, sem botões, com o rótulo "Rival" no cabeçalho |
| Sem cidade selecionada | o atalho `C` não faz nada e não abre painel vazio |

## Regras

- Trocar a produção custa o que já foi acumulado: o painel diz isso antes do clique, não depois.
- Nenhum item da lista some por falta de recurso: fica bloqueado com o motivo. Lista que muda de tamanho faz o jogador perder o lugar.
- Custo sempre em número inteiro de produção por turno, nunca em porcentagem.
- O botão de fechar fica no rodapé e no cabeçalho, nas duas pontas: o olho procura no canto de cima.

## Texto

- Título: `Roma`, sem "Cidade de".
- Fila: `Guerreiro · 3 turnos`, com o número grande e o nome curto.
- Bloqueio: `Precisa de Ferro`, na mesma linha do custo.
- Rodapé: `+4 produção por turno`.
- Vazio: `Nada em produção. Escolha uma unidade ou um edifício.`

## Componentes

`cartao`, `barra`, `lista`, `botao`, `selo` (para "novo") e `medalhao` (ícone do item). Nenhum componente novo. O `08-componentes.md` é a fonte do formato.

## O que falta para esta tela ficar completa

Entregue em 30/11/2026, com o painel aberto pela tecla `C`:

1. Fila de produção na simulação, com acumulação por turno e retirada quando completa.
2. Ação de trocar a fila, com o custo declarado no rodapé do painel.
3. O painel em `scripts/hud.gd`, no mesmo estilo do cartão de unidade.
4. Provas em `tools/teste_sim.gd`: acumula, completa, troca perdendo o acumulado, bloqueio e recusa.

Segue em aberto, fora do escopo desta ficha:

- agrupar a lista por unidade e edifício, em vez de ordenar só por custo;
- fila com mais de um item;
- custo de manutenção de unidade e efeito dos edifícios de defesa, que dependem do schema v2.
