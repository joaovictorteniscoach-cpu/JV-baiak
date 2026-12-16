"""Limita a recarga longa de magias de jogador, preservando o catálogo."""
from pathlib import Path
import os
import re
import stat
import sys
import tempfile
from xml.parsers import expat

LIMITE_MS = 2000
GRUPOS = {"attack", "healing", "support", "1", "2", "3"}
RECARGAS = {"cooldown", "exhaustion", "exhaust", "groupcooldown", "secondarygroupcooldown"}
ATRIBUTO = re.compile(rb"""\s+([\w:-]+)\s*=\s*(?:"([^"]*)"|'([^']*)')""", re.ASCII)


def limitar(data):
    arquivo = Path(data) / "spells/spells.xml"
    original = arquivo.read_bytes()
    parser = expat.ParserCreate()
    pilha, mudancas = [], []
    total = 0

    def abrir(tag, attrs):
        nonlocal total
        pilha.append(tag)
        if (pilha != ["spells", "instant"] or not attrs.get("words")
                or attrs.get("group", "").lower() not in GRUPOS
                or attrs.get("script") == "support/jv_vampirismo.lua"
                or attrs["words"].strip().lower() == "utito vita sanguis"):
            return
        chaves = {k for k in RECARGAS & attrs.keys()
                  if re.fullmatch(r"[0-9]+", attrs[k].strip()) and int(attrs[k]) > LIMITE_MS}
        if not chaves:
            return
        pos = parser.CurrentByteIndex + len(b"<instant")
        while (m := ATRIBUTO.match(original, pos)) is not None:
            nome = m[1].decode("ascii")
            if nome in chaves:
                faixa = m.span(2 if m[2] is not None else 3)
                mudancas.append(faixa)
                chaves.remove(nome)
            pos = m.end()
        if chaves:
            raise ValueError("Não foi possível localizar todos os atributos de recarga no XML")
        total += 1

    parser.StartElementHandler = abrir
    parser.EndElementHandler = lambda _: pilha.pop()
    parser.Parse(original, True)
    if not total:
        return 0

    partes, pos = [], 0
    for inicio, fim in mudancas:
        partes.extend((original[pos:inicio], str(LIMITE_MS).encode("ascii")))
        pos = fim
    partes.append(original[pos:])
    novo = b"".join(partes)
    expat.ParserCreate().Parse(novo, True)
    with tempfile.NamedTemporaryFile(dir=arquivo.parent, delete=False) as f:
        temporario = Path(f.name)
        try:
            f.write(novo)
            f.flush()
            os.fsync(f.fileno())
            os.fchmod(f.fileno(), stat.S_IMODE(arquivo.stat().st_mode))
            os.replace(temporario, arquivo)
        finally:
            temporario.unlink(missing_ok=True)
    return total


if __name__ == "__main__":
    print(limitar(sys.argv[1]))
