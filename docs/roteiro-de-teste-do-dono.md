# Roteiro de teste do dono, uma página

Isto é o que apertar, em ordem, para fechar a alpha. Cada linha tem o que fazer, o que deve
acontecer e o que olhar com atenção. Anote o número da linha quando algo estiver torto, com o turno
e o que você viu; print ajuda mais que descrição.

Versão de referência: a do rodapé da abertura, e o `build/CivProto.exe` desta rodada.

## Antes de começar

1. Abra o exe e deixe a abertura parada dez segundos: **deve haver música**, em versão calma, sem
   percussão, e ela não pode cortar quando você entra no jogo.
2. Abra Opções e mexa em tudo: volume de 0 a 100, silêncio, som da interface, som do jogo, janela,
   tela cheia, resolução, sincronia vertical, sombras, antisserrilhado e escala. Feche e abra o jogo
   de novo: **tudo deve voltar como você deixou**.

## Partida nova

3. Nova partida, escolha a nação e o líder, mapa Normal. No Começar deve aparecer a cortina de
   carregamento com o nome do seu povo, e a música deve mudar de textura atrás dela, sem silêncio
   no meio.
4. Confira que a música do mapa é **o tema da nação escolhida**: troque para outra nação numa
   segunda partida e o tema deve ser outro, não o mesmo com outra roupa.
5. Selecione o colono e aperte **B** para fundar. A cidade deve abrir painel, e a música deve seguir
   sem corte.
6. Aperte **T** e escolha a pesquisa. A música deve ficar mais movida a cada era: mesma melodia,
   mais notas. Ouça as quatro e diga se a diferenciação é clara o suficiente.
7. Com o guerreiro, chegue perto de um bárbaro: a música deve subir para o degrau de atenção. Se
   houver guerra declarada com o rival, deve subir para guerra; com cidade sua ferida e a guerra
   ligada, para cerco. **O que olhar:** a troca deve ser gradual, de dois compassos, nunca um corte
   seco.

## O mundo

8. Ande pelo mapa com o guerreiro até a névoa: a prévia de caminho **não pode** desenhar por casa
   que você não conhece.
9. Ache um acampamento de bárbaro, encoste um guerreiro e aperte **A**: o combate deve acontecer e,
   com experiência suficiente, o **V** deve abrir a promoção. Cada classe deve oferecer duas.
10. Abra **O** (políticas) e **L** (doutrinas): deve haver três ramos de políticas e doutrinas por
    era, e a escolha precisa valer até o fim da partida.
11. Deixe a felicidade subir e veja se aparece a **era dourada**, com aviso e bônus de dez turnos.
12. Se a cidade render cultura ou ciência, espere nascer **grande pessoa** e aperte **K**: artista
    abre era dourada, cientista adianta pesquisa, general para na cidade e defende em volta.
13. Ache uma **cidade-estado**, mande ouro ou cultura e veja a influência subir até aliada. Depois
    ataque uma: ela deve poder ser tomada.
14. Com trabalhador, aperte **M** e construa **estrada** numa casa do seu território, e **porto** numa
    casa de costa. Confira que a estrada barateia o movimento e o porto só nasce na costa.
15. Ergua uma **maravilha** e veja o efeito no painel da cidade, e colete **recurso** de luxo: os dois
    devem mexer em felicidade, produção ou Legado.

## O que o jogador toca

16. Selecione **três unidades** com **Shift** e arraste o laço, e mande o grupo com um clique direito:
    todas devem receber a ordem, uma por vez, subindo de id, e a rota de cada uma deve aparecer.
17. Aperte **F5** para salvar, saia para o menu principal e use **F9** para carregar: turno, povo,
    música e mapa devem voltar iguais.

## O que olhar com atenção

- A música é a maior mudança desta rodada e a mais difícil de julgar: diga se ela cansa, se o volume
  está alto demais em relação aos efeitos, e se o degrau de tensão avisa sem assustar.
- O que estiver feio de arte ou de balanceamento **não** é bug desta etapa: arte e balanceamento são
  o começo da beta. Anote, mas não pare o teste por isso.
- Travamento, erro na tela, som sumindo ou partida que não carrega são bloqueadores: anote o passo
  exato e o turno.

## O que ainda não está no jogo

A lista completa fica em `docs/como-jogar.md`, seção "O que ainda não está". Em resumo: arte final,
balanceamento da corrida de ciência, testes com gente de fora e o gradiente da borda da névoa.
