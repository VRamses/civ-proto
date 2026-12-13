# Estúdio: visão do produto

Documento de abertura do estúdio. Nome provisório do jogo: **Civ Proto** (o repositório se chama `civ-proto`).
Este arquivo responde a três perguntas: que jogo é este, o que ele não é, e como sabemos que uma versão está boa.

## Ficha do projeto

| Campo | Valor |
|---|---|
| Nome | Em aberto. O repositório segue como `civ-proto` |
| Licença | Proprietária, todos os direitos reservados. Ver [decisão 001](decisoes/001-licenca-e-plataforma.md) |
| Visibilidade | Público para leitura desde 13/12/2026, sem licença de uso concedida. Ver [decisão 001](decisoes/001-licenca-e-plataforma.md) |
| Plataforma | Windows, no desenvolvimento e na exportação da versão 1 |
| Motor | Godot 4.7, usado como biblioteca (MIT) |
| Arte | Banco de asset CC0 mais shader próprio, sem artista contratado |

## Missão

Fazer um 4X histórico por turnos, single-player, com mapa 3D de câmera fixa, visual estilizado e líderes que se comportam como personagens com memória, e não como planilhas de opinião.

## Referências e o que cada uma empresta

| Jogo | O que observamos | O que levamos | O que deixamos |
|---|---|---|---|
| Civilization V | Estrutura de sistemas, grade hexagonal, um hex por unidade militar e civil | Base de regras da versão 1 | Ritmo lento de produção no fim do jogo, felicidade punitiva |
| Civilization VI | Estilo visual, ícones, agenda dos líderes, distritos | Direção de arte e o conceito de agenda | Excesso de detalhe em modelos, custo de arte |
| Humankind | Escolha de cultura por era, fama como métrica, territórios | Métrica única de pontuação e escolha por era | Combate tático de vários turnos |
| Before We Leave | Interface calma e legível, felicidade como eficiência, ecologia tardia | Clareza de painel e pressão ecológica | Ausência de conflito militar |

## Pilares

1. **Mapa legível em um segundo.** Relevo, dono do território e ameaça se entendem sem passar o mouse.
2. **Líderes com memória.** A inteligência artificial lembra do que você fez, cobra promessas e explica o próprio humor.
3. **Uma decisão boa por turno.** Nunca obrigar microgestão para o jogo andar.
4. **Uma linguagem visual só.** Do mapa ao menu de opções, a mesma paleta, a mesma tipografia, o mesmo raio de canto.

## O que este jogo não é

- Não é realista: nem histórico rígido, nem visual fotográfico.
- Não tem multiplayer na versão 1.
- Não compete em quantidade de conteúdo com Civilization. A versão 1 é menor de propósito.
- Não tem 3D cinematográfico: nada de cutscene, nada de dublagem, nada de modelo de líder animado.

## Escopo da versão 1 (números fechados)

| Item | Quantidade | Observação |
|---|---|---|
| Civilizações jogáveis | 8 | 4 na primeira jogável, 8 na versão 1 |
| Eras | 5 | Antiga, Clássica, Medieval, Renascentista, Industrial |
| Tecnologias | 30 | 6 por era |
| Edifícios | 24 | 3 por cidade por era, em média |
| Unidades | 20 | 8 militares, 6 civis, 6 navais |
| Maravilhas | 6 | Uma por era, mais uma extra |
| Recursos | 12 | 6 de luxo, 4 estratégicos, 2 de bônus |
| Turnos | 250 | Partida completa em 4 a 6 horas |
| Vitórias | 3 | Dominação, Ciência, Cultura. Diplomacia fica para depois |
| Idiomas | 1 | Português do Brasil, com todos os textos em arquivo de dados |

## Critérios de "está bom"

Uma versão só avança de fase se passar nos quatro testes:

1. **Jogável:** 30 turnos sem travar, sem estado inconsistente e sem clique perdido.
2. **Legível:** uma pessoa que nunca viu o jogo entende o mapa e a barra superior em 5 segundos.
3. **Explicável:** quando um líder fica hostil, a tela mostra o motivo em uma frase.
4. **Consistente:** toda tela nova usa a bíblia de arte e a ficha de tela, sem exceção.

## Fase atual em 02/12/2026

Versão 1 do [documento de sistemas](04-sistemas.md) entregue: as sete fases estão fechadas, e o jogo tem
30 tecnologias, 24 edifícios, 20 unidades, três condições de vitória, território com fronteira desenhada,
tutorial, menu, salvar e carregar, acessibilidade medida, balanceamento de 20 partidas e diplomacia com
oito personalidades. A fase 10 fixou o balanceamento: teto de 4 unidades por cidade, meta de ciência em
14 das 30 tecnologias, ciência por turno a 1,5 vez o base e fim imediato por Legado quando nenhum dos dois
lados tem cidade nem colono. A fase 11 fez o ouro cobrar: manutenção de unidade e de edifício, isenção de
duas unidades por cidade, dívida que corta a produção pela metade e impede a cura, felicidade local em três
faixas como multiplicador de produção, e a defesa da cidade vindo do dado sob o contrato v2. A bateria de
regressão tem 2368 provas headless em dezesseis suítes mais 25 do validador, e 207 provas de cena, e o build
exportado passa o mesmo autoteste.

Fica fora do escopo fechado, por decisão registrada: névoa de guerra, maravilhas e recursos, textura de
terreno e o teste de usabilidade com uma pessoa de fora, adiado pelo autor. O alvo de ciência de 30
tecnologias e o teto de unidade saíram da lista de exclusões na fase 10, que os mediu e fixou, e a
manutenção de unidade saiu na fase 11.

O registro de cada fase está nos contratos: [18](18-contrato-fase-5.md) para território e fronteira,
[19](19-contrato-fase-8.md) para vitória, Legado, menu e tutorial, [22](22-contrato-fase-7.md) para
diplomacia, [20](20-contrato-fase-9.md) para acessibilidade, balanceamento e entrega e
[23](23-contrato-fase-10.md) para os números de balanceamento fixados, [24](24-contrato-fase-11.md) para a economia que passou a cobrar e [25](25-contrato-fase-12.md) para a textura procedural do terreno, com o resultado medido em
[21](21-relatorio-balance.md). O plano e o custo por fase ficam em
[14-fases-e-estimativa.md](14-fases-e-estimativa.md).
