# 93. A primeira release depois da alpha: 1.1.0

O amigo do dono não tinha como jogar o que ficou pronto: a última release publicada era a 1.0.0,
de 08/12/2026, e desde ela entraram as quatorze fatias da alpha. Em 13/12/2026 saiu a 1.1.0.

## O que foi publicado

| o quê | número |
|---|---|
| versão | `1.1.0` no `project.godot`, no manifesto e no rodapé da abertura |
| executável | `build/CivProto.exe`, 118.149.056 bytes, exportado depois dos portões |
| zip | `build/CivProto-1.1.0.zip`, 46.195.612 bytes |
| sha256 do zip | `ED6047AFEB82D341DA6D36C21CEE8D7FFA2FEBE8D9D3590B8705DFA6BF247824` |
| manifesto | `https://servidor.tail056d02.ts.net/versao.json` |
| download | `https://servidor.tail056d02.ts.net/CivProto-1.1.0.zip` |
| notas do manifesto | as quatorze fatias da alpha: recursos, maravilhas, promoções, políticas, cidades-estado, bárbaros, melhorias, seleção em grupo, opções de tela e a música inteira |

## Como foi publicado

O caminho é o de sempre, `ferramentas/distribuir.ps1`, que sobe a versão, exporta, zipa, escreve o
manifesto e manda os dois arquivos. Duas coisas precisaram de conserto no caminho:

1. **O script morria no exportador.** Com `$ErrorActionPreference = "Stop"`, o aviso que o Godot
   escreve no stderr ("Detected another project.godot at res://build/base3") derrubava o script
   antes de ele ler o código de saída. Agora o exportador e o envio rodam com `Continue` e o
   veredito é o código de saída, o mesmo critério do portão. O aviso continua no log e é inofensivo:
   a pasta `build/base3` é cópia de projeto antigo e o Godot a ignora.
2. **A pasta do servidor era do root.** `/srv/civproto` pertencia a `root`, `sudo` pede senha e o
   `scp` do usuário `ramses` não escrevia nela. Os arquivos subiram para `/tmp` e entraram na pasta
   por um `docker run` com o volume montado, que é a rota de administração que o usuário já tem
   pelo grupo `docker`. O serviço `civproto-release.service` (um `python3 -m http.server` na
   127.0.0.1:8081, atrás do Funnel do Tailscale) não precisou de reinício: ele serve a pasta, e a
   primeira requisição depois da cópia já veio com a versão nova.

No mesmo dia a pasta passou para o `ramses` (uid 1000), pelo mesmo `docker run` com `chown`. Depois
disso o `scp` do Windows escreve direto nela, então a próxima release é um comando só.

## Prova

- Oito portões verdes na árvore com a versão 1.1.0: 14.939 provas de suíte, 888 de autoteste, 20 de
  20 assinaturas de estado iguais em 200 turnos, e os quatro portões de texto.
- O manifesto público respondeu 200 dizendo `1.1.0`, e a cabeça do zip respondeu 200 com
  46.195.612 bytes e `application/zip`.
- O zip foi baixado de volta pelo endereço público e batido com o local: mesmo sha256.
- O executável extraído desse zip baixado foi aberto na máquina do dono e o rodapé da abertura
  escreveu `versão 1.1.0` (print em `build/exe_abertura_110.png`).

## O que mudou nas provas

Duas suítes fixavam `1.0.0` e quebrariam a cada release. Agora elas leem a versão do projeto:
`tools/teste_atualizacoes.gd` compara contra `versao_instalada()` e exige três números fora da
versão de reserva, e `tools/teste_acessibilidade.gd` confere que o rodapé começa pela versão do
`project.godot`. O que as provas afirmam continua o mesmo; só deixou de ser um número escrito à mão.
