# Contrato da fase 16: tela de partida nova

## 1. O pedido

O autor pediu um menu funcional que permita **configurar e iniciar uma partida**, e não
só apertar "Nova partida" e receber o mapa de sempre. Hoje o menu principal tem cinco
botões (nova partida, continuar, carregar, tela cheia, sair) e o mapa é sempre 34 por 24
com a semente sorteada e o rival decidido pela semente.

O que entra nesta fase: **tamanho do mapa, semente e rival escolhidos pelo jogador**,
numa tela de configuração com mouse e teclado, com a partida começando pelo botão
"Começar".

## 2. O que fica de fora, de propósito

Dificuldade da IA, número de rivais, velocidade de jogo, mapa fora dos três tamanhos,
escolha de civilização do jogador e semente em texto livre fora de número inteiro. Cada
um desses muda regra de simulação, não tela, e vira fase própria.

## 3. Modelo (dono: agente do modelo)

Arquivo `scripts/sim/jogo.gd`. Já está aplicado nesta fase, e é o contrato que a tela usa:

```gdscript
const TAMANHOS_DE_MAPA := {
    "pequeno": Vector2i(24, 18),
    "normal": Vector2i(34, 24),
    "grande": Vector2i(44, 30),
}

func iniciar(semente_nova: int, largura := 34, altura := 24, config := {}) -> bool
func lideres_para_escolha() -> Array          # [{"id", "nome", "titulo"}], em ordem de id
func lideres_para_escolha_ids() -> Array
static func nome_do_tamanho(largura: int, altura: int) -> String
var lider_pedido := ""
```

Regras:

- `config["lider"]` com id válido vence o sorteio; id desconhecido ou chave ausente cai
  no sorteio pela semente, que é o comportamento de todas as chamadas de três
  argumentos já existentes. Nenhuma suíte antiga pode mudar de resultado.
- Largura e altura são presas em no mínimo 12 por 10.
- A semente continua decidindo terreno e inícios. Tamanho novo não muda a regra de
  início: dois inícios, o mais longe possível um do outro, ambos passáveis.

## 4. Tela T17, partida nova (dono: agente da interface)

Arquivos `scripts/hud.gd` e `scripts/main.gd`. Sobreposição escura por cima do menu,
no mesmo molde do menu principal.

| controle | comportamento |
|---|---|
| Tamanho | três botões de rádio, Pequeno 24x18, Normal 34x24, Grande 44x30, com o normal marcado ao abrir |
| Semente | campo de número com a semente sorteada já preenchida; botão "Sortear" troca por outra; aceita dígitos digitados |
| Rival | lista dos oito líderes com nome e título, mais a opção "Sorteado pela semente" marcada ao abrir |
| Resumo | uma linha em português dizendo o que vai começar, por exemplo "Mapa grande, semente 1234, rival A Rainha do Rio" |
| Começar | chama `jogo.iniciar(semente, largura, altura, {"lider": id})` e entra no jogo |
| Voltar | volta ao menu principal sem começar nada |

Teclado: `Esc` volta, `Tab` percorre os controles, `Enter` no botão focado ativa. Todo
controle também responde a clique. O botão do menu principal passa a abrir esta tela em
vez de começar a partida direto, e o painel de fim de partida ganha o mesmo caminho. A
tecla `R` continua reiniciando a mesma configuração, sem passar pela tela.

## 5. Provas exigidas

Modelo, em `tools/teste_sim.gd`:

1. `iniciar` nos três tamanhos devolve `true` e o mapa tem a largura e a altura pedidas.
2. Dois inícios distintos, passáveis, a pelo menos 6 casas de distância, nos três tamanhos.
3. Líder pedido é respeitado nos oito ids; id inválido cai no sorteio pela semente.
4. Chamada de três argumentos continua com o líder que a semente dava antes da fase.
5. `nome_do_tamanho` devolve o nome certo nos três tamanhos e `34x24` fora deles.

Partida inteira, em `tools/teste_partida.gd`: uma partida de 60 turnos no mapa pequeno e
uma no grande terminam sem erro, com cidade fundada e produção andando.

Cena, em `--autotest`: abrir a tela pelo botão do menu, conferir o normal marcado,
clicar em Pequeno, conferir o resumo, sortear a semente, escolher um líder pelo nome,
apertar Começar e conferir que `jogo.mapa.largura == 24`, `jogo.mapa.altura == 18`,
`jogo.semente` é a sorteada e `jogo.lider_atual` é o id escolhido. Depois abrir de novo e
conferir que Voltar não começa partida.

## 6. Registro

O resultado medido, com contagem de provas por suíte e as capturas, entra na resposta da
fase e em `docs/estudio/07-testes.md`, `03-ux.md` e `README.md`.
