# -*- coding: utf-8 -*-
"""Regrava a tabela do portao 2 (tools/assinaturas_estado.txt) com motivo declarado.

O portao 2 compara vinte assinaturas de estado em duzentos turnos. Quando uma fatia
mexe de proposito no rendimento, na producao, no combate ou no movimento, as vinte
mudam de uma vez e a tabela precisa ser regravada. Ate agora isso era feito a mao, e
tabela regravada a mao e tabela que ninguem sabe explicar depois.

Este script e o caminho unico: roda o medidor, confere que a rodada saiu na
configuracao travada, e so entao reescreve a tabela carimbando a data, o commit e o
motivo. Sem `--motivo` ele nao faz nada, e e de proposito: a linha do motivo e a
unica coisa que impede a proxima pessoa de ler a tabela nova como se fosse a antiga.

Uso:
    python ferramentas/travar_estado.py --motivo "A1: recurso na casa e luxo na felicidade"
    python ferramentas/travar_estado.py --motivo "..." --log build/estado_portao.txt

Quem chama isto depois tem que rodar `python ferramentas/conferir_estado.py --falhar`
e ver `RESULTADO: ok`. A trava so vale com essa segunda rodada.
"""
import datetime
import os
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import conferir_estado as ce  # noqa: E402

CABECALHO = """# Assinaturas de estado do CivProto: 20 pontos de controle em 200 turnos.
#
# Cada linha e o estado do jogo no turno da esquerda, resumido pelo medidor. Se o
# jogo muda de comportamento sem querer, a assinatura muda e o portao 2 fica
# vermelho. Foi o que pegou o oitavo corte do turno: a tabela de 540 turnos do
# teste_ia passou verde e o estado do jogo estava errado desde o turno 100.
#
# comando: godot --headless --path . --script res://tools/medir_turno.gd --semente 20261211 --tamanho 44x30 --turnos 200 --oponentes 5
# travado em: %(data)s, commit %(commit)s
# motivo: %(motivo)s
# so mudar com motivo declarado em nota em docs/estudio: esta tabela e a prova de
# que o turno nao mexeu no jogo.
"""


def _commit():
    try:
        saida = subprocess.run(["git", "rev-parse", "--short", "HEAD"], cwd=ce.RAIZ,
                               capture_output=True, text=True, encoding="utf-8")
    except OSError:
        return "sem git"
    if saida.returncode != 0:
        return "sem git"
    return saida.stdout.strip() or "sem git"


def main():
    motivo = ce._argumento("--motivo", "").strip()
    if not motivo:
        print("TRAVA: falta --motivo. Tabela regravada sem motivo declarado nao vale.")
        print("RESULTADO: falha")
        return 1
    log = ce._argumento("--log", "")
    saida = ce._argumento("--saida", os.path.join(ce.RAIZ, "build", "estado_portao.txt"))
    godot = ce._argumento("--godot", os.environ.get("CIVPROTO_GODOT", ce.GODOT_PADRAO))

    if log == "":
        problema = ce._medir(saida, godot)
        if problema:
            print("TRAVA: " + problema)
            print("RESULTADO: falha")
            return 1
        log = saida
    if not os.path.exists(log):
        print("TRAVA: log nao encontrado: %s" % log)
        print("RESULTADO: falha")
        return 1

    medidas, tempo, cabecalho = ce._assinaturas(ce._decodificar(log))
    problema_conf = ce._configuracao(cabecalho)
    if problema_conf:
        print("TRAVA: " + problema_conf)
        print("RESULTADO: falha")
        return 1
    if len(medidas) != ce.PONTOS:
        print("TRAVA: medidor imprimiu %d ponto(s), esperado %d" % (len(medidas), ce.PONTOS))
        print("RESULTADO: falha")
        return 1
    faltando = [t for t in range(10, ce.TURNOS + 1, 10) if t not in medidas]
    if faltando:
        print("TRAVA: medidor nao imprimiu os turnos %s" % faltando)
        print("RESULTADO: falha")
        return 1

    texto = CABECALHO % {
        "data": datetime.date.today().strftime("%d/%m/%Y"),
        "commit": _commit(),
        "motivo": motivo,
    }
    for turno in sorted(medidas):
        texto += "%d=%s\n" % (turno, medidas[turno])

    with open(ce.TABELA, "w", encoding="utf-8", newline="\n") as arquivo:
        arquivo.write(texto)

    if tempo:
        print("TRAVA tempo: " + tempo)
    print("TRAVA: %d ponto(s) gravado(s) em %s"
          % (len(medidas), os.path.relpath(ce.TABELA, ce.RAIZ)))
    print("TRAVA motivo: " + motivo)
    print("RESULTADO: ok")
    return 0


if __name__ == "__main__":
    sys.exit(main())
