# -*- coding: utf-8 -*-
"""Gera as tres direcoes de tokens e instala a direcao B no jogo.

O arquivo gerado e substituto integral de scripts/ui/tokens.gd: mesmos nomes de constante,
mesmo bloco de apelidos, mesma ordem, para o HUD compilar sem trocar uma linha. Nenhum
valor e digitado aqui: tudo sai de paletas.py, que tambem prova os 21 pares.

As tres direcoes saem em build/tokens-a.gd, build/tokens-b.gd e build/tokens-c.gd, para
comparar lado a lado. Com --instalar, a B vira scripts/ui/tokens.gd.

Uso: python ferramentas/paleta/gerar_tokens.py [--instalar]
"""

import os
import shutil
import sys

import paletas as P

AQUI = os.path.dirname(os.path.abspath(__file__))


def f(v):
    """Float com 4 casas: erro maximo de 0,00005, menor que meio passo de 8 bits."""
    s = ("%.4f" % v).rstrip("0")
    if s.endswith("."):
        s += "0"
    return s


def cor(rgb, alfa=1.0):
    return "Color(%s, %s, %s, %s)" % (f(rgb[0]), f(rgb[1]), f(rgb[2]), f(alfa))


def cor_de_hex(h, alfa=1.0):
    return cor(P.hexa(h), alfa)


def realce(rgb):
    return tuple(min(1.0, c * 1.35) for c in rgb)


def tinta_sobre_cor(d):
    """Tinta que o rotulo do botao de cor cheia precisa ter. Mede as candidatas."""
    ambar = P.cor(d, "AMBAR")
    candidatas = [
        ("tinta escura fixa", P.hexa("#14171A")),
        ("TEXTO", P.cor(d, "TEXTO")),
        ("TINTA_DO_TOPO", P.cor(d, "TINTA_DO_TOPO")),
        ("FUNDO", P.cor(d, "FUNDO")),
        ("CARTAO", P.cor(d, "CARTAO")),
    ]
    melhor = max(candidatas, key=lambda par: P.razao(par[1], ambar))
    exige = 4.5
    if P.razao(melhor[1], ambar) < exige:
        raise SystemExit("direcao %s: nenhuma tinta passa 4,5:1 sobre o acento (%s)"
                         % (d["nome"], melhor[0]))
    print("  tinta sobre o acento: %s de %s a %.2f:1" % (
        P.hx(melhor[1]), melhor[0], P.razao(melhor[1], ambar)))
    return melhor[1]


def conferir_topo(d):
    """As tintas do topo so existem para a barra: aqui elas sao conferidas contra FUNDO."""
    fundo = P.cor(d, "FUNDO")
    for nome, exige in (("TINTA_DO_TOPO", 4.5), ("TINTA_SECUNDARIA_DO_TOPO", 4.5),
                        ("TINTA_FRACA_DO_TOPO", 4.5), ("OURO_DO_TOPO", 4.5),
                        ("CIENCIA_DO_TOPO", 4.5), ("CULTURA_DO_TOPO", 4.5),
                        ("BORDA_DO_TOPO", 3.0)):
        r = P.razao(P.cor(d, nome), fundo)
        if r < exige:
            raise SystemExit("%s: %s mede %.2f:1 na barra, abaixo de %.1f"
                             % (d["nome"], nome, r, exige))
        print("  %-26s na barra do topo  %5.2f:1" % (nome, r))


def gerar(chave):
    d = P.DIRECOES[chave]
    cores = d["cores"]
    alfas = d["bordas_a"]
    escala = d["tipografia"]
    raios = d["raios"]
    print("=" * 70)
    print("DIRECAO %s  %s" % (chave, d["conceito"]))
    tinta = tinta_sobre_cor(d)
    conferir_topo(d)

    c = lambda n: cor(P.cor(d, n))
    linhas = []
    a = linhas.append

    a("extends RefCounted")
    a("")
    a("# Fonte unica dos tokens visuais do HUD.")
    a("#")
    a("# ARQUIVO GERADO. Nao edite a mao: rode `python ferramentas/paleta/gerar_tokens.py")
    a("# --instalar`, que le DIRECOES de ferramentas/paleta/paletas.py, escreve as tres")
    a("# direcoes em build/ e instala a B aqui. O mesmo script prova os 21 pares de contraste")
    a("# (16 de texto, 5 de grafico) antes de escrever.")
    a("#")
    a("# Esta e a direcao %s, %s: %s" % (chave, d["conceito"], d["frase"]))
    a("#")
    a("# A arquitetura e a do Radix Themes (MIT): escala de 12 passos em que cada passo tem")
    a("# um papel fixo, mais escalas separadas de espaco, tipo e raio. O que veio de la e a")
    a("# organizacao, nao a cor.")
    a("#")
    a("# Papel de cada passo da escala:")
    a("#   1  fundo da tela e da barra do topo   7  borda de controle")
    a("#   2  superficie de cartao              8  borda de foco e de destaque")
    a("#   3  superficie sobreposta no cartao    9  texto terciario")
    a("#   4  fundo de controle                10  realce de superficie (ponteiro)")
    a("#   5  controle em repouso claro        11  texto secundario")
    a("#   6  borda de cartao                  12  texto primario")
    a("")
    a("# Direcao desta paleta. scripts/ui/tema.gd le daqui para escolher a familia dos")
    a("# titulos; ferramentas/paleta/gerar_tokens.py escreve. Nao e regra de jogo, e etiqueta.")
    a('const DIRECAO := "%s"' % chave)
    a('const DIRECAO_CONCEITO := "%s"' % d["conceito"])
    a("")
    a("# ------------------------------------------------------------------ espacos")
    a("# Escala de 4 px. Toda margem, respiro e distancia entre cartoes sai daqui.")
    a("const ESPACO_1 := 4.0")
    a("const ESPACO_2 := 8.0")
    a("const ESPACO_3 := 12.0")
    a("const ESPACO_4 := 16.0")
    a("const ESPACO_5 := 24.0")
    a("const ESPACO_6 := 32.0")
    a("const MARGEM_CARTAO := ESPACO_4")
    a("const MARGEM_TELA := ESPACO_4")
    a("")
    a("# ------------------------------------------------------------------ tipografia")
    a("# Seis passos, do menor texto legivel ao titulo de marca. O piso e 12: abaixo disso o")
    a("# jogador no monitor de 1080p nao le, e a suite de acessibilidade reprova.")
    for i, v in enumerate(escala):
        a("const TEXTO_%d := %d" % (i + 1, v))
    a("const TEXTO_LEGENDA := TEXTO_1")
    a("const TEXTO_NOTA := TEXTO_2")
    a("const TEXTO_CORPO := TEXTO_3")
    a("const TEXTO_DESTAQUE := TEXTO_4")
    a("const TEXTO_TITULO := TEXTO_5")
    a("const TEXTO_MARCA := TEXTO_6")
    a("")
    a("# ------------------------------------------------------------------ raios")
    a("const RAIO_BARRA := %d" % raios["RAIO_BARRA"])
    a("const RAIO_CONTROLE := %d" % raios["RAIO_CONTROLE"])
    a("const RAIO_CARTAO := %d" % raios["RAIO_CARTAO"])
    a("const RAIO_TELA := %d" % raios["RAIO_TELA"])
    a("")
    a("# ------------------------------------------------------------------ cores")
    a("# Escala de 12 passos. As alfas de 1 a 5 sao 1.0 de proposito: o pixel do cartao no")
    a("# PNG tem de ser exatamente o token, senao medir a direcao na captura vira chute.")
    a("const CINZA_1 := %s" % c("FUNDO"))
    a("const CINZA_2 := %s" % c("CARTAO"))
    a("const CINZA_3 := %s" % c("CARTAO_ALTO"))
    a("const CINZA_4 := %s" % c("CONTROLE"))
    a("const CINZA_5 := %s" % c("CONTROLE_ALTO"))
    a("const CINZA_6 := %s" % cor(P.cor(d, "BORDA"), alfas["BORDA"]))
    a("const CINZA_7 := %s" % cor(P.cor(d, "BORDA_FORTE"), alfas["BORDA_FORTE"]))
    a("const CINZA_8 := %s" % cor(P.cor(d, "BORDA_DE_FOCO"), alfas["BORDA_DE_FOCO"]))
    a("const CINZA_9 := %s" % c("FRACO"))
    a("const CINZA_10 := %s" % cor(realce(P.cor(d, "CONTROLE"))))
    a("const CINZA_11 := %s" % c("TEXTO_SECUNDARIO"))
    a("const CINZA_12 := %s" % c("TEXTO"))
    a("")
    a("# Cores de estado e de recurso. Uma por significado; cada uma foi medida como texto")
    a("# sobre o cartao e sobre a placa, nao so como mancha.")
    a("const AMBAR := %s" % c("AMBAR"))
    a("const VERDE := %s" % c("VERDE"))
    a("const VERMELHO := %s" % c("VERMELHO"))
    a("const AZUL := %s" % c("AZUL"))
    a("const ROXO := %s" % c("ROXO"))
    a("const CIVILIZACAO := %s" % c("CIVILIZACAO"))
    a("")
    a("# Tinta dos emblemas de delta (hud.gd:2491-2503). O emblema tem fundo da propria cor a")
    a("# 10%, e isso derruba a tinta: por isso as duas tem variante propria, medida sobre o")
    a("# fundo do emblema e nao sobre o cartao.")
    a("static func vermelho_do_emblema() -> Color:")
    a("\treturn VERMELHO_DO_EMBLEMA")
    a("")
    a("static func verde_do_emblema() -> Color:")
    a("\treturn VERDE_DO_EMBLEMA")
    a("")
    a("# ------------------------------------------------------------------ elevacao")
    a("# Quanto mais alto o cartao, mais escura a cortina atras dele e mais forte a borda.")
    a("const ELEVACAO_MAPA := 0")
    a("const ELEVACAO_CARTAO := 1")
    a("const ELEVACAO_TELA := 2")
    a("const CORTINA_DA_TELA := 0.92")
    a("const CORTINA_DO_MENU := 1.0")
    a("const SOMBRA_DA_TELA := %d" % P.COMUM["SOMBRA_DA_TELA"])
    a("")
    a("# ------------------------------------------------------------------ interacao")
    a("const APAGADO := %s" % f(P.COMUM["APAGADO"]))
    a("const RECUADO := %s" % f(P.COMUM["RECUADO"]))
    a("const TINTA_SOBRE_COR := %s" % cor(tinta))
    a("")
    a("# ------------------------------------------------------------------ acao")
    a("# Medidas do botao de acao, do kit Dev Libraries (biblioteca ReUI, MIT).")
    a("const ALTURA_ACAO_PEQUENA := 32.0")
    a("const ALTURA_ACAO_PADRAO := 36.0")
    a("const ALTURA_ACAO_GRANDE := 40.0")
    a("const PADDING_ACAO := 10.0")
    a("const PADDING_ACAO_PEQUENA := 8.0")
    a("const ESPACO_ACAO_TECLA := 6.0")
    a("const RAIO_ACAO := RAIO_CONTROLE")
    a("const LARGURA_MINIMA_ACAO := 64.0")
    a("const TEXTO_ACAO := TEXTO_2")
    a("")
    a("const ALTURA_TECLA := 20.0")
    a("const LARGURA_TECLA := 20.0")
    a("const RAIO_TECLA := RAIO_BARRA")
    a("const TEXTO_TECLA := TEXTO_1")
    a("const FUNDO_TECLA := CINZA_6")
    a("const BORDA_TECLA := CINZA_7")
    a("const TINTA_TECLA := TEXTO_SECUNDARIO")
    a("const FUNDO_TECLA_SOBRE_PRIMARIA := 0.12")
    a("const TINTA_TECLA_SOBRE_PRIMARIA := 0.70")
    a("")
    a("# ------------------------------------------------------------------ estados")
    a("const APAGADO_DO_CONTROLE := 0.5")
    a("const ANEL_DE_FOCO := %s" % f(P.COMUM["ANEL_DE_FOCO"]))
    a("const TINTA_DO_ANEL := %s" % f(P.COMUM["TINTA_DO_ANEL"]))
    a("")
    a("# ------------------------------------------------------------------ perigo")
    a("# Fundo na cor de perigo a 10% sobre a placa de acoes, texto na cor de perigo, que sobe")
    a("# a 20% no cursor. Botao vermelho cheio nao entra: o ataque e o mais caro, nao o mais")
    a("# importante, e caro se le pelo texto.")
    a("const FUNDO_DE_PERIGO := 0.10")
    a("const FUNDO_DE_PERIGO_SOBRE := 0.20")
    a("")
    a("const SEPARADOR_DE_GRUPO := 1.0")
    a("const TETO_DE_ACOES_POR_LINHA := 3")
    a("const LINHAS_DE_ACOES := 2")
    a("")
    a("const MARGEM_COMPACTA := ESPACO_4")
    a("const MARGEM_DIALOGO := ESPACO_5")
    a("const RAIO_DIALOGO := RAIO_TELA")
    a("")
    a("# ------------------------------------------------------------------ nomes semanticos")
    a("const FUNDO := CINZA_1")
    a("const CARTAO := CINZA_2")
    a("const CARTAO_ALTO := CINZA_3")
    a("const CONTROLE := CINZA_4")
    a("const CONTROLE_ALTO := CINZA_5")
    a("const BORDA := CINZA_6")
    a("const BORDA_FORTE := CINZA_7")
    a("const BORDA_DE_FOCO := CINZA_8")
    a("const FRACO := CINZA_9")
    a("const TEXTO_SECUNDARIO := CINZA_11")
    a("const TEXTO := CINZA_12")
    a("const SEM_BORDA := Color(1.0, 1.0, 1.0, 0.0)")
    a("const SEM_FUNDO := Color(0.0, 0.0, 0.0, 0.0)")
    a("")
    a("# ------------------------------------------------------------------ barra do topo")
    a("# A barra do topo e desenhada com FUNDO (hud.gd:397) e nao com CARTAO. Numa direcao de")
    a("# papel claro a tinta do cartao desaparece ali, entao a barra tem as tintas dela. Nas")
    a("# direcoes escuras os valores sao iguais aos do cartao: o patch nao muda nada.")
    a("const BORDA_DO_TOPO := %s" % c("BORDA_DO_TOPO"))
    a("const TINTA_DO_TOPO := %s" % c("TINTA_DO_TOPO"))
    a("const TINTA_SECUNDARIA_DO_TOPO := %s" % c("TINTA_SECUNDARIA_DO_TOPO"))
    a("const TINTA_FRACA_DO_TOPO := %s" % c("TINTA_FRACA_DO_TOPO"))
    a("const OURO_DO_TOPO := %s" % c("OURO_DO_TOPO"))
    a("const CIENCIA_DO_TOPO := %s" % c("CIENCIA_DO_TOPO"))
    a("const CULTURA_DO_TOPO := %s" % c("CULTURA_DO_TOPO"))
    a("")
    a("const VERDE_DO_EMBLEMA := %s" % c("VERDE_DO_EMBLEMA"))
    a("const VERMELHO_DO_EMBLEMA := %s" % c("VERMELHO_DO_EMBLEMA"))
    a("")
    return "\n".join(linhas) + "\n"


RAIZ = os.path.dirname(os.path.dirname(AQUI))
SAIDA = os.path.join(RAIZ, "build")


def main():
    os.makedirs(SAIDA, exist_ok=True)
    escritos = {}
    for chave in ("A", "B", "C"):
        caminho = os.path.join(SAIDA, "tokens-%s.gd" % chave.lower())
        with open(caminho, "w", encoding="utf-8", newline="\n") as fh:
            fh.write(gerar(chave))
        escritos[chave] = caminho
        print("  escrito %s (%d bytes)" % (caminho, os.path.getsize(caminho)))
    if "--instalar" in sys.argv[1:]:
        destino = os.path.join(RAIZ, "scripts", "ui", "tokens.gd")
        shutil.copyfile(escritos["B"], destino)
        print("  instalado %s (%d bytes, direcao B)" % (destino, os.path.getsize(destino)))
    else:
        print("  nada instalado: rode com --instalar para escrever scripts/ui/tokens.gd")


if __name__ == "__main__":
    main()
