# Civ Proto: guia de quem vai jogar

Este guia acompanha o pacote de teste do **Civ Proto**, versão 1.3.1: um protótipo jogável de estratégia
4X por turnos, com mapa de hexágonos e câmera fixa, em português do Brasil. Dá para jogar do começo ao
fim, mas é protótipo: espere aresta e número fora de lugar. O que ainda não existe está no fim do guia,
para você não procurar.

## O pacote

- `CivProto.exe`, com cerca de 113 MB. O jogo inteiro está dentro do executável.
- `LEIA-ME.md`, este guia, e `LICENCAS-FONTES.txt`, as licenças das fontes da interface, no pacote de
  teste.
- O zip baixado pelo botão de atualizações traz só o `CivProto.exe`; este guia e as licenças continuam
  no pacote de teste.
- Não tem instalador e não precisa de Godot nem de pasta auxiliar: abra o executável.

## Requisitos

- Windows 10 ou Windows 11, 64 bits.
- Placa de vídeo com Vulkan e driver atualizado. O jogo usa o renderizador Forward+, que no Windows roda
  sobre Vulkan: sem Vulkan a janela não abre.
- Mouse, teclado e cerca de 180 MB livres em disco, para o zip e o executável extraído.

## Como abrir

1. Extraia o zip para onde quiser e abra `CivProto.exe` com clique duplo.
2. Na primeira vez o Windows pode mostrar "O Windows protegeu o computador". Clique em "Mais informações"
   e em "Executar assim mesmo": o aviso aparece porque o executável não tem assinatura digital paga.
3. A primeira abertura pode demorar até um minuto, porque o jogo carrega fontes e peças 3D.
4. Aparece a abertura com Nova partida, Opções, Créditos e Sair, mais Continuar quando já existe
   salvamento. No rodapé ficam a versão e o botão Buscar atualizações.

Não precisa de internet para jogar. O botão de atualizações só consulta se o autor publicou versão nova;
sem conexão ele avisa que falhou e o jogo segue normal.

## Primeiros passos

1. Nova partida. Escolha a nação (ou "Sortear pela semente"), o líder, o mapa e, se quiser, marque
   adversárias. Sem nenhuma marcada, o jogo sorteia uma.
   - Mapa Pequeno, 24x18 casas e até 4 jogadores. Normal, 34x24 e até 6. Grande, 44x30 e até 6.
   - A semente decide o mapa: a mesma semente gera o mesmo mapa.
   - "Vitória por obras" vem marcada e muda a corrida de ciência, como está abaixo.
2. Você começa com um colono e um guerreiro. Selecione o colono e aperte **B** para fundar a primeira
   cidade, ou clique com o botão direito para levá-lo a um lugar melhor.
3. Clique na cidade, ou aperte **C**, para abrir o painel e escolher o que produzir.
4. Aperte **T** e escolha a tecnologia. Enquanto você não escolher, a pesquisa não avança.
5. Aperte **N** para passar o turno. Ordem longa é cumprida turno a turno e a rota que falta fica
   desenhada; **P** manda parar.
6. **F5** salva e **F9** abre a lista de salvamentos, com setas para escolher e Enter para carregar.

## Controles

A câmera não gira: é fixa e inclinada. As setas movem a câmera quando nenhum painel está usando as
setas. As letras W, A, S e D **não** movem a câmera: são teclas de comando.

| Ação | Como |
|---|---|
| Selecionar unidade ou cidade | clique esquerdo |
| Selecionar várias unidades de uma vez | **Shift** e arrastar com o botão esquerdo |
| Mandar o grupo inteiro a um destino | clique direito, com o grupo selecionado |
| Dar ordem de movimento | clique direito no destino |
| Atacar | **A**, ou clique direito na peça inimiga, que mostra a prévia |
| Fundar cidade, com o colono | **B** |
| Painel da cidade | clique na cidade, ou **C** |
| Escolher a pesquisa | **T** |
| Políticas sociais | **O** |
| Doutrinas | **L** |
| Grandes pessoas na mão | **K** |
| Diplomacia | **D** |
| Casa sob o cursor | **I** |
| Grade de leitura | **G** |
| Parar a rota | **P** |
| Explorar automaticamente | **E** |
| Promover unidade | **V** |
| Fortificar | **F** |
| Dormir até algo acontecer | **Z** |
| Construir melhoria, com o trabalhador | **M** |
| Remover a unidade | **X** |
| Renomear a cidade | **F2**, com Enter para confirmar e Esc para cancelar |
| Passar o turno | **N** |
| Salvar, carregar, menu, dica de teclas | **F5**, **F9**, **F10**, **F1** |
| Fechar painel ou sair do menu | **Esc** |
| Recomeçar a partida | **R** duas vezes em até 4 segundos |
| Câmera | setas, arrastar com o botão esquerdo, arrastar com o botão do meio |
| Aproximar e afastar | roda do mouse |

No menu (**F10**) os itens são Continuar, Salvar, Carregar jogo salvo, Configurações, Menu principal e
Sair: as setas escolhem e o Enter confirma. Nas Configurações, as setas para cima e para baixo andam
entre os itens e as setas para os lados mudam o valor do item em foco.

As Configurações têm dez ajustes, em três grupos, e todos ficam gravados para a próxima abertura:

- **Som:** volume geral de 0 a 100 em passos de 10, silêncio, som da interface e som do jogo.
- **Tela:** janela, tela cheia ou sem borda; resolução (só vale em janela, porque em tela cheia o
  tamanho é o do monitor); sincronia vertical.
- **Gráficos:** sombras, antisserrilhado desligado, 2x ou 4x, e escala da interface em 100, 125 ou 150
  por cento.

## Objetivo e vitória

A partida padrão é você contra uma nação adversária, e há três caminhos:

- **Dominação:** o outro lado perde a última cidade e a última unidade.
- **Ciência:** com "Vitória por obras" marcada, o padrão, erguer as três obras da corrida: Biblioteca,
  Academia e Nave Espacial, que exige as duas outras na mesma cidade. A pesquisa libera cada uma e a
  produção da cidade ergue. Desmarcada a opção, a corrida passa a ser completar 14 das 48 tecnologias.
- **Cultura:** ficar Dominante sobre a adversária, com 150 por cento da cultura acumulada dela, e depois
  erguer a Utopia, de 600 de produção.

A prioridade é dominação, depois ciência, depois cultura. A partida tem limite de **300 turnos**: passando
disso, vence quem tiver mais Legado, que vale 100 por cidade, 40 por tecnologia, 5 por população, 2 por
casa, mais 1 ponto a cada 10 de cultura e a cada 5 de ouro. Se nenhum dos dois lados tiver cidade nem
colono, a partida fecha na hora, também por Legado. No fim, um painel mostra quem venceu e por quê; **R**
recomeça e o painel também abre outra partida.

## O que já está no jogo

- Mapa de hexágonos com seis terrenos, relevo 3D e sombreamento em faixas; névoa de guerra em três
  estados para você, e a prévia de caminho só desenha por casa que você conhece.
- Oito nações, dezesseis líderes, uma unidade exclusiva por nação e diplomacia em tela própria. A
  guerra desgasta a relação: cada turno completo devolve 1 ponto de opinião ao rival, até 20, e
  barateia a paz. Pagar tributo custa 15 de ouro e melhora a relação; a tela mostra o preço e o motivo
  antes do clique.
- Fundar cidade, crescimento por comida, fila de produção, 35 edifícios e 26 unidades, com teto de quatro
  unidades por cidade.
- 48 tecnologias em oito eras, com escolha de pesquisa e desconto por pré-requisito.
- Ouro com manutenção, dívida que corta a produção, felicidade que muda a produção da cidade.
- Fazenda, mina, serraria, pasto, estrada e porto, erguidas pelo trabalhador em alguns turnos. Estrada
  corta o custo de movimento da casa, porto só em casa de costa, e cada uma exige a tecnologia dela.
- Doze recursos espalhados pelo mapa (três de bônus, sete de luxo, dois estratégicos): cada casa com
  recurso rende a mais e aparece no cartão da casa, e luxo dentro do raio da cidade soma felicidade.
- Seis maravilhas, uma por mundo: Grande Pirâmide, Jardins Suspensos, Farol de Alexandria, Universidade
  de Oxford, Catedral de Notre Dame e Máquina de Antikythera. Cada uma exige uma tecnologia, custa de
  200 a 450 de produção, rende ao império inteiro e vale Legado, que conta na vitória. A primeira
  civilização que termina a obra leva; as outras perdem a fila e o acumulado. O rival também corre
  por elas.
- Promoções de combate: cada golpe dá experiência à peça, a primeira promoção sai com 15 e a segunda
  com 40, e são seis: Choque, Cobertura, Marcha Forçada, Pioneiro, Navegação Costeira e Abordagem. O
  bárbaro para no teto de 20, então ele nunca chega à segunda.
- Políticas sociais (**O**): dezoito, em três ramos de seis, Ordem, Fronteira e Armas, pagas com a
  cultura acumulada. A abertura de cada ramo custa de 20 a 30 e a última de 315 a 350, e cada política
  some a uma das oito chaves de efeito, de produção a custo de unidade. O rival adota as dele sozinho.
- Doutrinas (**L**): dezesseis, duas por era, liberadas quando a era chega e sem custo de cultura. Você
  fica com até sete na partida, e o efeito percentual de cada chave para em 30 por cento.
- Era dourada: quando a felicidade do império chega a 8, o império entra em dez turnos de ouro com vinte
  por cento a mais de ouro e de produção e mais um de cultura e de felicidade por cidade. Depois disso
  são quinze turnos até poder entrar de novo, e o aviso dos últimos três turnos sai em toast. O
  ponteiro na barra de cultura mostra quantos turnos faltam.
- Grandes pessoas (**K**): cidade que rende cultura cria artista e cidade que rende ciência cria
  cientista, um ponto a cada dois de rendimento, e o general sai do combate. Cada nascimento custa mais
  que o anterior, são no máximo cinco de cada tipo, e a tela mostra quem está na mão. Artista abre uma
  era dourada na hora, cientista adianta seis turnos da pesquisa, e general para na cidade e dá quinze
  por cento de defesa às peças num raio de duas casas.
- Trilha gerada em código, sem arquivo de áudio: cada uma das oito nações tem o seu tema, a era muda a
  densidade da frase e o clima sobe de calma para atento, guerra e cerco conforme a guerra declarada, a
  cidade ferida e o inimigo perto. A mesma música toca na abertura (em versão de menu), atrás da cortina
  de carregamento e no mapa, e a troca de clima entra misturada, sem corte.

## O que ainda não está

- Multijogador: a partida é contra a inteligência artificial, no mesmo computador.
- Vitória por diplomacia. As três condições são as de cima.
- Mais de um salvamento por partida: **F5** grava sempre o mesmo arquivo, por cima do anterior. A lista do
  **F9** mostra todos os arquivos de salvamento que existirem na pasta de dados, então cópias feitas à mão
  aparecem lá.
- Animação própria nas peças 3D: o deslocamento e o golpe são deslizes curtos da peça inteira, e as
  unidades não têm estado de dano.
- Instalador, atualização automática, assinatura digital e outros idiomas.

## Como atualizar

1. Com o jogo aberto, clique em **Buscar atualizações** no rodapé da abertura. O jogo consulta o
   manifesto publicado e, quando existe versão mais nova, o botão vira **Baixar a versão 1.3.1**.
2. Clique no botão: o navegador abre o endereço do zip. O jogo não se substitui sozinho.
3. Feche o jogo, extraia o zip e substitua o `CivProto.exe` antigo pelo novo. Os salvamentos ficam em
   `%APPDATA%\Godot\app_userdata\Civ Proto` e não são apagados pela troca.
4. A 1.3.1 lê os salvamentos das versões anteriores. Para voltar à 1.2.0 depois de salvar na 1.3.1,
   guarde uma cópia de `partida.json` antes: a 1.2.0 não abre um salvamento gravado pela 1.3.1.

## Se o jogo não abrir ou travar

1. Aviso azul do Windows: "Mais informações" e "Executar assim mesmo".
2. Se a janela não abrir e o jogo fechar sozinho, quase sempre é driver de vídeo sem Vulkan. Instale o
   driver do fabricante da placa, do site da AMD, NVIDIA ou Intel, e não o genérico do Windows.
3. Antivírus e firewall às vezes bloqueiam executável novo sem assinatura: libere o arquivo ou a pasta.
4. Se travar no meio, feche a janela, abra de novo e carregue o último salvamento com **F9**. A partida só
   é gravada quando você aperta **F5**, então o que veio depois do último salvamento se perde.
5. Se a janela abrir fora da tela, feche o jogo, apague o `config.cfg` da pasta de dados e abra de novo.
6. Para fechar, use Sair no menu (**F10**) ou o X da janela.

Salvamentos e opções ficam em `%APPDATA%\Godot\app_userdata\Civ Proto`, nos arquivos `partida.json` e
`config.cfg`. Apagar essa pasta zera os dois. Se algo der errado, conte o que aconteceu, o que você estava
fazendo e o turno em que estava; a versão aparece no rodapé da abertura.
