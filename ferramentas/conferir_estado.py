# -*- coding: utf-8 -*-
"""Portao 2: o turno da IA nao pode mudar o estado do jogo sem querer.

O medidor `tools/medir_turno.gd` roda duzentos turnos no mapa 44x30 com seis povos
e imprime, a cada dez turnos, uma assinatura do estado inteiro (cidades, unidades,
pesquisa, ouro, felicidade). A tabela `tools/assinaturas_estado.txt` guarda as 20
assinaturas travadas. Este script roda o medidor, compara as 20 e reprova quando
alguma muda.

Por que existe: em 11/12/2026 o oitavo corte do turno guardava a lista de producao
em memoria com uma versao unica e global. O jogo ficou 24 % mais rapido e errado, e
a suite de equivalencia do turno (`tools/teste_ia.gd`, 540 assinaturas em 60 turnos)
passou verde nas duas versoes, porque a divergencia comecava depois do turno 60.
Quem pegou foi esta comparacao, rodada a mao. Agora ela e portao.

O que este script reprova:
  1. assinatura de estado diferente da tabela, em qualquer um dos 20 pontos;
  2. medidor que nao chega aos 200 turnos ou nao imprime a linha de resumo;
  3. tabela ausente, vazia ou sem os 20 pontos;
  4. rodada fora da configuracao travada (semente 20261211, mapa 44x30, seis donos,
     200 turnos). Foi assim que descobri, em 11/12/2026, que os parametros do
     medidor precisam vir DEPOIS de `--`: sem isso a partida nasceu com dois donos
     e mediu 4 ms por turno, o que e outro jogo.

O que ele nao reprova: tempo. Relogio desta maquina varia cerca de 17 % entre uma
hora e outra, entao o p95 sai no relatorio e nao decide nada aqui.

Uso:
    python ferramentas/conferir_estado.py                 # relatorio, roda o medidor
    python ferramentas/conferir_estado.py --falhar        # codigo 1 se divergir
    python ferramentas/conferir_estado.py --log <arq>     # compara um log existente, sem rodar
    python ferramentas/conferir_estado.py --saida <arq>   # onde gravar o log da rodada
"""
import io
import os
import re
import subprocess
import sys

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TABELA = os.path.join(RAIZ, "tools", "assinaturas_estado.txt")
PONTOS = 20
TURNOS = 200
SEMENTE = 20261211
LARGURA = 44
ALTURA = 30
DONOS = 6
GODOT_PADRAO = os.path.join(
    os.environ.get("LOCALAPPDATA", r"C:\Users\victo\AppData\Local"),
    "Programs", "Godot", "4.7.2", "Godot_v4.7.2-stable_win64_console.exe")


def _argumento(nome, padrao=""):
    if nome in sys.argv:
        posicao = sys.argv.index(nome)
        if posicao + 1 < len(sys.argv):
            return sys.argv[posicao + 1]
    return padrao


def _decodificar(caminho):
    # O console do Godot redirecionado sai em UTF-16LE com NUL; o log escrito por
    # outro caminho sai em UTF-8. Ler do jeito errado finge truncamento.
    with open(caminho, "rb") as arquivo:
        bruto = arquivo.read()
    if b"\x00" in bruto[:400]:
        return bruto.decode("utf-16-le", "replace").replace("\x00", "")
    return bruto.decode("utf-8", "replace")


def _tabela():
    marcas = {}
    if not os.path.exists(TABELA):
        return marcas
    with io.open(TABELA, encoding="utf-8") as arquivo:
        for linha in arquivo:
            linha = linha.strip()
            if not linha or linha.startswith("#") or "=" not in linha:
                continue
            chave, valor = linha.split("=", 1)
            try:
                marcas[int(chave)] = valor.strip()
            except ValueError:
                continue
    return marcas


def _medir(log, godot):
    if not os.path.exists(godot):
        return "Godot 4.7.2 nao encontrado em %s" % godot
    # Os parametros do medidor vao DEPOIS de "--": antes disso quem le e o Godot.
    # E nada de "--oponentes": a opcao espera a lista de civilizacoes
    # ("roma,maias,..."), nao um numero. Passar 5 virou ["5"], a partida nasceu com
    # dois donos em vez de seis e a rodada mediu 4 ms por turno com o estado errado.
    comando = [
        godot, "--headless", "--path", RAIZ,
        "--script", "res://tools/medir_turno.gd", "--quit-after", "900",
        "--", "--semente", str(SEMENTE), "--tamanho", "%dx%d" % (LARGURA, ALTURA),
        "--turnos", str(TURNOS),
    ]
    with open(log, "wb") as saida:
        processo = subprocess.run(comando, cwd=RAIZ, stdout=saida, stderr=saida)
    if processo.returncode != 0:
        return "medidor saiu com codigo %d" % processo.returncode
    return ""


def _assinaturas(texto):
    marcas = {}
    tempo = ""
    cabecalho = ""
    for linha in texto.splitlines():
        if "turnos medidos" in linha:
            tempo = linha.strip()
        if "donos" in linha and "turnos pedidos" in linha:
            cabecalho = linha.strip()
        if "resumo" not in linha:
            continue
        for pedaco in linha.split()[1:]:
            if "=" not in pedaco:
                continue
            chave, valor = pedaco.split("=", 1)
            try:
                marcas[int(chave)] = valor
            except ValueError:
                continue
    return marcas, tempo, cabecalho


def _configuracao(cabecalho):
    # Sem isto, uma rodada com a configuracao errada compara assinatura de outro
    # jogo e o portao fica vermelho pelo motivo errado (ou verde por acidente).
    padrao = re.search(
        r"semente (\d+) \| mapa (\d+)x(\d+) \| donos (\d+) \| turnos pedidos (\d+)",
        cabecalho)
    if not padrao:
        return "cabecalho do medidor nao lido: [%s]" % cabecalho
    semente, largura, altura, donos, turnos = [int(x) for x in padrao.groups()]
    if (semente, largura, altura, donos, turnos) != (SEMENTE, LARGURA, ALTURA, DONOS, TURNOS):
        return ("rodada fora da configuracao travada: semente %d, mapa %dx%d, donos %d, "
                "turnos %d" % (semente, largura, altura, donos, turnos))
    return ""


def main():
    falhar = "--falhar" in sys.argv[1:]
    log = _argumento("--log", "")
    saida = _argumento("--saida", os.path.join(RAIZ, "build", "estado_portao.txt"))
    godot = _argumento("--godot", os.environ.get("CIVPROTO_GODOT", GODOT_PADRAO))

    travadas = _tabela()
    if len(travadas) != PONTOS:
        print("ESTADO: tabela com %d ponto(s), esperado %d em %s"
              % (len(travadas), PONTOS, os.path.relpath(TABELA, RAIZ)))
        print("RESULTADO: falha")
        return 1 if falhar else 0

    if log == "":
        problema = _medir(saida, godot)
        if problema:
            print("ESTADO: " + problema)
            print("RESULTADO: falha")
            return 1 if falhar else 0
        log = saida
    if not os.path.exists(log):
        print("ESTADO: log nao encontrado: %s" % log)
        print("RESULTADO: falha")
        return 1 if falhar else 0

    medidas, tempo, cabecalho = _assinaturas(_decodificar(log))
    if tempo:
        print("ESTADO tempo: " + tempo)
    problema_conf = _configuracao(cabecalho)
    if problema_conf:
        print("ESTADO configuracao: " + problema_conf)
        print("RESULTADO: falha")
        return 1 if falhar else 0

    divergentes = []
    for turno in sorted(travadas):
        medido = medidas.get(turno, "")
        if medido != travadas[turno]:
            divergentes.append((turno, travadas[turno], medido))
    iguais = len(travadas) - len(divergentes)
    for turno, esperado, medido in divergentes:
        print("  DIVERGE turno %d: esperado %s, medido %s"
              % (turno, esperado, medido if medido else "(ausente)"))
    if not medidas:
        print("  o medidor nao imprimiu a linha de resumo: rodada truncada ou medidor quebrado")
    print("ESTADO: turnos %d, %d ponto(s) de controle, %d igual(is), %d divergente(s)"
          % (TURNOS, PONTOS, iguais, len(divergentes)))
    if divergentes or not medidas:
        print("RESULTADO: falha")
        return 1 if falhar else 0
    print("RESULTADO: ok")
    return 0


if __name__ == "__main__":
    sys.exit(main())
