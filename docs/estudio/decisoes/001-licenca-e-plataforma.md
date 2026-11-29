# Decisão 001: licença proprietária, repositório privado, Windows e arte sem artista contratado

Data: 29/11/2026
Decisor: Ramses
Registrado por: produção

## Decisão

| Item | Decisão |
|---|---|
| Nome do jogo | Em aberto, definido mais adiante. O repositório segue como `civ-proto` |
| Licença | Proprietária, todos os direitos reservados. Sem licença permissiva |
| Visibilidade | Privado. Sem publicação até decisão em contrário |
| Plataforma | Windows, para desenvolvimento e para exportação da versão 1 |
| Arte 3D | Sem orçamento para artista. Banco de asset CC0 mais shader próprio |

## Motivo

O Ramses quer deter o que produz e proteger a ideia antes de considerar abrir o código. Abertura futura continua possível: o caminho é trocar o arquivo `LICENSE`, e nada no código precisa mudar, desde que a regra de asset abaixo seja respeitada desde agora.

## O que a licença realmente protege

Vale ser direto, porque a diferença muda o que fazer: **ideia não se protege, expressão se protege.** No Brasil e na maior parte do mundo, o direito autoral nasce com a obra, sem registro, e cobre o código, os textos, a arte, a música e a documentação. Não cobre "um 4X com agendas de líder", que é ideia e continua livre para qualquer um fazer.

Então o que a decisão atual entrega de fato:

- Cópia do código e dos textos é proibida por padrão, e o arquivo `LICENSE` deixa isso explícito para quem abrir o repositório por engano.
- Repositório privado impede leitura não autorizada.
- Nome, marca e identidade visual dependem de outro instrumento: registro de marca no INPI, por classe. Não é obrigatório para começar, e o custo é uma taxa por classe, que eu levanto se você quiser seguir.
- Segredo de negócio protege o que não foi publicado: documentos de design, números de balanceamento, o modelo de agenda.

## Regra de contaminação (importante)

Existem projetos de Civ em código aberto com licença que contamina: o Unciv é GPLv3 e o Freeciv é GPLv2. Copiar trecho deles para cá tornaria o nosso código GPL também, e aí a decisão desta página morre. Fica valendo: **deles se lê a wiki e as regras, nunca o código.** Foi o que já foi feito até agora, e o protótipo é 100 por cento próprio.

## Consequências

1. Todo asset externo precisa ser CC0 ou comprado com uso comercial. Nada de CC-BY, nada de "grátis para uso pessoal". Isso mantém a porta aberta para abrir o código depois sem retrabalho.
2. `CREDITOS.md` passa a ser obrigatório e atualizado no mesmo commit que adiciona o componente.
3. Sem artista contratado, a arte segue a rota barata: kit CC0, shader próprio, prop procedural e silhueta bem resolvida. O Sprint 2 muda de "modelar cidade" para "montar cidade com kit e vestir com o shader".
4. O `.gitignore` continua ignorando `export_presets.cfg`, então a exportação para Windows fica documentada no README em vez de versionada. Revisão futura pode mudar isso.
5. Publicar o repositório exige dois passos, nesta ordem: escrever a licença nova e conferir a licença de cada asset listado em `CREDITOS.md`.

## Alternativa descartada

MIT desde o início. Descartada porque o pedido é deter o que produz e proteger a ideia, e licença permissiva é irreversível para quem já baixou: o que saiu sob MIT fica MIT para sempre. O caminho inverso, de proprietário para aberto, é sempre possível.
