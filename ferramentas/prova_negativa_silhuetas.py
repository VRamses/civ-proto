# -*- coding: utf-8 -*-
"""Prova negativa do portao 4e, versionada: deforma uma peca e confere que o portao reprova.

O portao que nunca reprova nao prova nada, mas a prova da nota 66 foi feita a mao, em
%TEMP%\\silhuetas-deformado, e nao dava para repetir. Este script faz a mesma coisa em tres eixos,
com log guardado e veredito por eixo.

O que ele faz, por eixo:

1. copia os catorze .glb de `assets/modelos` para uma pasta temporaria do eixo;
2. reescreve so o `.glb` do batedor, escalando os vertices de POSITION em 1,05 naquele eixo,
   direto nos bytes do bloco BIN (o JSON fica intacto, entao offsets e tamanhos nao mudam);
3. roda o portao de verdade, `silhuetas._portao`, na pasta deformada, e guarda o codigo de saida;
4. mede o par batedor com colono nas duas vistas e imprime contencao e IoU.

Escala uniforme nao serve: a normalizacao por altura cancela o fator e a mascara sai identica. Por
isso a deformacao e num eixo so, que e o erro que o portao existe para pegar.

Esperado, e o script reprova se nao for isso:

| eixo | portao | motivo |
| X    | passa  | estreitar afasta a peca do colono, os dois IoU caem |
| Y    | falha  | a peca mais alta vira gemea do colono na vista frontal |
| Z    | falha  | mexer em Z nao muda a frontal, so a inclinacao de 52 graus ve |

Rodar, na raiz do projeto:

    python -X utf8 ferramentas\\prova_negativa_silhuetas.py
    python -X utf8 ferramentas\\prova_negativa_silhuetas.py --log build\\prova_negativa_4e.txt

Sai com 0 quando os tres eixos batem com o esperado e com 1 quando algum bate diferente. A pasta
deformada fica em %TEMP%\\silhuetas-prova-negativa para quem quiser olhar os .glb.
"""
import io
import os
import shutil
import struct
import sys
import tempfile

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(RAIZ, "ferramentas"))

import silhuetas  # noqa: E402  (precisa do sys.path acima)

PECA = "batedor"
OUTRA = "colono"
FATOR = 1.05
# eixo do glTF: 0 = X, 1 = Y, 2 = Z. A ordem aqui e a da tabela que sai no fim.
EIXOS = (("X", 0, False), ("Y", 1, True), ("Z", 2, True))
PASTA_ORIGEM = os.path.join(RAIZ, silhuetas.PASTA_GLB)
PASTA_BASE = os.path.join(tempfile.gettempdir(), "silhuetas-prova-negativa")


def _trecho_bin(dados):
    """Devolve onde o bloco BIN comeca no arquivo, contando o cabecalho do bloco."""
    pos = 12
    while pos + 8 <= len(dados):
        tam, tipo = struct.unpack_from("<II", dados, pos)
        if tipo == 0x004E4942:
            return pos + 8
        pos += 8 + tam + ((4 - tam % 4) % 4)
    raise SystemExit("GLB sem bloco BIN: nao da para deformar")


def _deformar(origem, destino, eixo, fator):
    """Copia o GLB mudando so os vertices de POSITION no eixo pedido."""
    dados = bytearray(open(origem, "rb").read())
    doc, _ = silhuetas._blocos(origem)
    inicio = _trecho_bin(dados)
    mudados = 0
    for malha in doc.get("meshes", []):
        for prim in malha.get("primitives", []):
            if "POSITION" not in prim.get("attributes", {}):
                continue
            acesso = doc["accessors"][prim["attributes"]["POSITION"]]
            vista = doc["bufferViews"][acesso["bufferView"]]
            quantos = silhuetas.COMPONENTES[acesso["type"]]
            _, tamanho = silhuetas.FORMATOS[acesso["componentType"]]
            passo = vista.get("byteStride") or (tamanho * quantos)
            base = inicio + vista.get("byteOffset", 0) + acesso.get("byteOffset", 0)
            for i in range(acesso["count"]):
                onde = base + i * passo + eixo * tamanho
                valor = struct.unpack_from("<f", dados, onde)[0]
                struct.pack_into("<f", dados, onde, valor * fator)
                mudados += 1
    open(destino, "wb").write(bytes(dados))
    return mudados


def _pasta_do_eixo(nome):
    pasta = os.path.join(PASTA_BASE, nome)
    if os.path.isdir(pasta):
        shutil.rmtree(pasta)
    os.makedirs(pasta)
    for arquivo in os.listdir(PASTA_ORIGEM):
        if arquivo.endswith(".glb"):
            shutil.copy2(os.path.join(PASTA_ORIGEM, arquivo), os.path.join(pasta, arquivo))
    return pasta


def _medir(pasta):
    """Roda o portao na pasta e devolve (codigo, saida, contencao e iou do par nas duas vistas)."""
    tabela = silhuetas._carregar(silhuetas.INFANTARIA, pasta)
    nucleos = dict((rotulo, silhuetas._nucleo(tabela, rotulo)) for rotulo, _ in silhuetas.ANGULOS)
    assinaturas = dict((rotulo, silhuetas._assinaturas(tabela, nucleos[rotulo], rotulo))
                       for rotulo, _ in silhuetas.ANGULOS)
    par = {}
    for a, b, medidas in silhuetas._medir_pares(assinaturas):
        if (a, b) == (PECA, OUTRA):
            par = medidas
    saida = io.StringIO()
    antigo = sys.stdout
    sys.stdout = saida
    try:
        codigo = silhuetas._portao(tabela, nucleos, pasta)
    finally:
        sys.stdout = antigo
    return codigo, saida.getvalue(), par


def principal(argv):
    caminho_do_log = ""
    if "--log" in argv:
        caminho_do_log = argv[argv.index("--log") + 1]
    linhas = []

    def anotar(texto):
        linhas.append(texto)
        print(texto)

    anotar("== prova negativa do portao 4e ==")
    anotar("peca deformada %s em %d%% num eixo; par medido %s e %s"
           % (PECA, int(round((FATOR - 1.0) * 100.0)), PECA, OUTRA))
    codigo_base, saida_base, par_base = _medir(PASTA_ORIGEM)
    anotar("original: portao %s | frontal contencao %.3f iou %.3f | 52 graus iou %.3f"
           % ("PASSOU" if codigo_base == 0 else "FALHOU",
              par_base["frontal"][2], par_base["frontal"][1], par_base["52"][1]))

    problemas = []
    tabela = []
    for nome, eixo, deve_falhar in EIXOS:
        pasta = _pasta_do_eixo(nome)
        mudados = _deformar(os.path.join(PASTA_ORIGEM, PECA + ".glb"),
                            os.path.join(pasta, PECA + ".glb"), eixo, FATOR)
        codigo, saida, par = _medir(pasta)
        falhou = codigo != 0
        veredito = "FALHOU" if falhou else "PASSOU"
        anotar("")
        anotar("eixo %s: %d vertices mudados, portao %s (codigo %d), pasta %s"
               % (nome, mudados, veredito, codigo, pasta))
        for linha in saida.strip().splitlines():
            anotar("  " + linha)
        anotar("  par %s e %s: frontal contencao %.3f iou %.3f | 52 graus iou %.3f"
               % (PECA, OUTRA, par["frontal"][2], par["frontal"][1], par["52"][1]))
        if falhou != deve_falhar:
            problemas.append("eixo %s devia %s e %s"
                             % (nome, "reprovar" if deve_falhar else "passar", veredito.lower()))
        tabela.append("| %s | %.3f e %.3f | %.3f | %s |"
                      % (nome, par["frontal"][2], par["frontal"][1], par["52"][1], veredito))
    anotar("")
    anotar("| eixo | frontal contencao e iou | 52 graus iou | veredito |")
    anotar("|---|---|---|---|")
    for linha in tabela:
        anotar(linha)
    anotar("")
    if problemas:
        for linha in problemas:
            anotar("FALHA: " + linha)
        anotar("prova negativa: %d de %d eixos fora do esperado" % (len(problemas), len(EIXOS)))
        anotar("RESULTADO: falhou")
        codigo_final = 1
    else:
        anotar("prova negativa: %d eixos, %d no esperado, 0 fora" % (len(EIXOS), len(EIXOS)))
        anotar("RESULTADO: ok")
        codigo_final = 0
    if caminho_do_log:
        destino = caminho_do_log if os.path.isabs(caminho_do_log) else os.path.join(RAIZ, caminho_do_log)
        with io.open(destino, "w", encoding="utf-8", newline="\n") as arquivo:
            arquivo.write("\n".join(linhas) + "\n")
        print("log em %s" % destino)
    return codigo_final


if __name__ == "__main__":
    sys.exit(principal(sys.argv[1:]))
