#!/usr/bin/env python3
"""Guarda da Tarefa 3: confere as 20 linhas de uma rodada do balance.gd
contra os 20 dados canônicos medidos pelo Victor em Windows, no 5f18a94,
e reproduzidos aqui em Linux.

Os dados canônicos vivem DENTRO deste arquivo, não num documento: o
docs/estudio/49-espiral-de-unidades.md não existe na main (vive no branch
do PR #1) e a seção 1 dele só traz 4 linhas de exemplo — as 20 de verdade
estão na tabela da seção 2, sem ed/tech/placar. As 20 linhas abaixo, no
formato que o balance.gd imprime, são a auditoria do Victor.

Uso: comparar_guarda.py <log-da-rodada>
Sai com 0 se as 20 linhas batem campo a campo nos dez campos (turno, fase,
tipo, cidades, unid, ed, pop, tech, placar, legado), o resumo bate (turnos,
placar 10|10, por tipo, tech/cultura/edifícios do jogador 0) e sai BALANCE OK.
O ouro fica fora da comparação, porque é campo novo da varredura.
"""
import re
import sys

CANONICO = """semente 20261201 | turno  91 | vitoria  cultura   | cidades 4/4 | unid 16/16 | ed 34/18 | pop 74/62 | tech 13/11 | placar 915/894 | legado 1557/1496
semente 20261208 | turno  91 | vitoria  cultura   | cidades 4/3 | unid 16/8 | ed 32/0 | pop 56/50 | tech 13/10 | placar 910/325 | legado 1544/1243
semente 20261215 | turno  92 | derrota  cultura   | cidades 4/4 | unid 16/13 | ed 5/32 | pop 68/65 | tech 11/13 | placar 499/911 | legado 1433/1616
semente 20261222 | turno  92 | derrota  cultura   | cidades 4/4 | unid 16/16 | ed 23/21 | pop 71/70 | tech 12/12 | placar 759/903 | legado 1447/1511
semente 20261229 | turno 100 | derrota  cultura   | cidades 4/4 | unid 16/16 | ed 12/11 | pop 72/64 | tech 12/13 | placar 877/914 | legado 1629/1484
semente 20261236 | turno  93 | derrota  ciencia   | cidades 4/4 | unid 16/16 | ed 23/33 | pop 86/71 | tech 12/14 | placar 718/910 | legado 1510/1645
semente 20261243 | turno  87 | vitoria  cultura   | cidades 4/4 | unid 16/16 | ed 34/0 | pop 67/63 | tech 13/10 | placar 915/382 | legado 1527/1340
semente 20261250 | turno 147 | vitoria  ciencia   | cidades 1/1 | unid 4/4 | ed 8/10 | pop 23/38 | tech 14/13 | placar 778/602 | legado 1006/1245
semente 20261257 | turno  90 | derrota  cultura   | cidades 4/4 | unid 16/16 | ed 30/34 | pop 64/71 | tech 12/13 | placar 846/917 | legado 1504/1600
semente 20261264 | turno 148 | vitoria  ciencia   | cidades 1/1 | unid 4/4 | ed 8/12 | pop 24/33 | tech 14/12 | placar 679/593 | legado 1001/1236
semente 20261271 | turno 148 | vitoria  ciencia   | cidades 1/1 | unid 4/1 | ed 8/0 | pop 16/27 | tech 14/11 | placar 785/294 | legado 985/1177
semente 20261278 | turno  99 | derrota  cultura   | cidades 4/4 | unid 16/16 | ed 2/33 | pop 77/69 | tech 11/13 | placar 716/913 | legado 1414/1627
semente 20261285 | turno  94 | vitoria  cultura   | cidades 4/3 | unid 15/12 | ed 29/8 | pop 72/53 | tech 12/11 | placar 920/583 | legado 1519/1339
semente 20261292 | turno 106 | vitoria  cultura   | cidades 3/1 | unid 8/4 | ed 28/0 | pop 58/5 | tech 13/9 | placar 910/210 | legado 1540/568
semente 20261299 | turno 106 | vitoria  cultura   | cidades 4/3 | unid 15/12 | ed 26/9 | pop 77/54 | tech 12/11 | placar 913/719 | legado 1656/1325
semente 20261306 | turno  88 | derrota  cultura   | cidades 3/4 | unid 11/16 | ed 0/30 | pop 43/63 | tech 10/12 | placar 315/905 | legado 1172/1499
semente 20261313 | turno 106 | derrota  cultura   | cidades 3/4 | unid 12/16 | ed 13/12 | pop 57/76 | tech 12/12 | placar 838/916 | legado 1492/1549
semente 20261320 | turno 112 | derrota  ciencia   | cidades 4/4 | unid 16/16 | ed 12/13 | pop 94/75 | tech 13/14 | placar 813/896 | legado 1792/1742
semente 20261327 | turno 103 | derrota  cultura   | cidades 2/5 | unid 9/20 | ed 4/20 | pop 36/104 | tech 10/12 | placar 602/905 | legado 1048/1863
semente 20261334 | turno 102 | vitoria  cultura   | cidades 4/1 | unid 16/4 | ed 28/6 | pop 79/10 | tech 13/10 | placar 907/325 | legado 1742/657"""

PADRAO_LINHA = (
    r"semente (\d+) \| turno\s+(\d+) \| (\w+)\s+(\w+)\s+\| cidades (\d+)/(\d+) "
    r"\| unid (\d+)/(\d+) \| ed (\d+)/(\d+) \| pop (\d+)/(\d+) \| tech (\d+)/(\d+) "
    r"\| placar (\d+)/(\d+) \| legado (\d+)/(\d+)"
)


def parse(texto):
    linhas = {}
    for m in re.finditer(PADRAO_LINHA, texto):
        semente = int(m.group(1))
        linhas[semente] = {
            "turno": int(m.group(2)), "fase": m.group(3), "tipo": m.group(4),
            "cidades": (int(m.group(5)), int(m.group(6))),
            "unid": (int(m.group(7)), int(m.group(8))),
            "ed": (int(m.group(9)), int(m.group(10))),
            "pop": (int(m.group(11)), int(m.group(12))),
            "tech": (int(m.group(13)), int(m.group(14))),
            "placar": (int(m.group(15)), int(m.group(16))),
            "legado": (int(m.group(17)), int(m.group(18))),
        }
    return linhas


def ler_log(caminho):
    # O log pode vir em utf-8 (Linux, ou Windows com chcp 65001) ou em utf-16le
    # (o `comando > log.txt` do PowerShell 5.1 grava utf-16le). Tenta as duas;
    # se nenhuma abrir, nao e divergencia: e log ilegivel, e sai com 2 para
    # separar um caso do outro. O utf-8-sig engole o BOM quando houver.
    for codificacao in ("utf-8-sig", "utf-16"):
        try:
            with open(caminho, encoding=codificacao) as f:
                return f.read()
        except UnicodeDecodeError:
            continue
        except OSError as e:
            print("GUARDA: nao consegui ler o log %s: %s" % (caminho, e))
            print("GUARDA: confira o caminho e rode de novo")
            sys.exit(2)
    print("GUARDA: log ilegivel - nem utf-8 nem utf-16 abriram %s" % caminho)
    print("GUARDA: no Windows, grave o log em utf-8 (chcp 65001 antes de rodar)")
    sys.exit(2)


esperado = parse(CANONICO)
assert len(esperado) == 20, f"canonico com {len(esperado)} linhas, esperava 20"

log = ler_log(sys.argv[1])
linhas = parse(log)

erros = []
if sorted(linhas) != sorted(esperado):
    erros.append(f"sementes no log: {sorted(linhas)}; no canonico: {sorted(esperado)}")
for semente, esp in esperado.items():
    got = linhas.get(semente)
    if got is None:
        erros.append(f"semente {semente}: falta no log")
        continue
    for campo in ["turno", "fase", "tipo", "cidades", "unid", "ed", "pop", "tech", "placar", "legado"]:
        if got[campo] != esp[campo]:
            erros.append(
                f"semente {semente} campo {campo}: log={got[campo]} canonico={esp[campo]}"
            )

resumo_esperado = [
    ("turno: menor 87, mediana 100, media 104.8, maior 148", "turno"),
    ("vitorias do jogador 0: 10 | do rival: 10 | partidas sem fim: 0", "placar"),
    ("vitoria/cultura: 7", "vitoria/cultura"),
    ("derrota/cultura: 8", "derrota/cultura"),
    ("derrota/ciencia: 2", "derrota/ciencia"),
    ("vitoria/ciencia: 3", "vitoria/ciencia"),
    ("tecnologias do jogador 0 no fim: menor 10, mediana 12, maior 14", "tech"),
    ("placar de cultura do jogador 0 no fim: menor 315, mediana 838, maior 920", "cultura"),
    ("edificios do jogador 0 no fim: menor 0, mediana 23, maior 34", "edificios"),
]
for texto, nome in resumo_esperado:
    if texto not in log:
        erros.append(f"resumo: falta '{nome}' ({texto})")
if "BALANCE OK" not in log:
    erros.append("resumo: falta BALANCE OK")

if erros:
    print(f"GUARDA FALHOU: {len(erros)} divergencia(s)")
    for e in erros:
        print(" -", e)
    sys.exit(1)
print("GUARDA OK: 20 linhas identicas ao canonico (dez campos cada), resumo e BALANCE OK")
