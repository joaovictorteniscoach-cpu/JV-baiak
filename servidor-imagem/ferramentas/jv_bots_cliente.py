#!/usr/bin/env python3
"""Bots de teste do JV Baiak: mantem os personagens bots conectados na propria VPS.

O "cerebro" (caca, cura, venda, evolucao) roda no servidor: data/scripts/custom/jv_bots.lua.
Aqui so ficam as conexoes, como um jogador com o jogo aberto: entra, responde ao ping,
reconecta depois de morrer ou de o servidor reiniciar.

Liga/desliga sozinho pelo arquivo servidor-imagem/bots.txt do GitHub (primeira linha
"ligado" ou "desligado"), conferido a cada 5 minutos; sem internet, vale a copia local.

Uso: jv_bots_cliente.py --contas /opt/jvbaiak/.bots [--host 127.0.0.1] [--controle arquivo]
O arquivo de contas tem uma linha por bot: conta;senha;Nome do Personagem (permissao 600).
So usa a biblioteca padrao do Python.
"""
import argparse
import os
import socket
import struct
import sys
import threading
import time
import urllib.request
import zlib

RSA_N = int(
    "109120132967399429278860960508995541528237502902798129123468757937266291492576446330739696001110603907230888610072655818825358503429057592827629436413108566029093628212635953836686562675849720620786279431090218017681061521755056710823876476444260558147179707119674283982419152118103759076030616683978566631413")
RSA_E = 65537
VERSAO = 860
OS_WINDOWS = 2
URL_CONTROLE = "https://raw.githubusercontent.com/joaovictorteniscoach-cpu/JV-baiak/main/servidor-imagem/bots.txt"


def log(msg):
    print(time.strftime("%Y-%m-%d %H:%M:%S"), msg, flush=True)


def xtea(dados, chave, decifrar=False):
    delta, saida = 0x9E3779B9, bytearray()
    for i in range(0, len(dados), 8):
        v0, v1 = struct.unpack_from("<2I", dados, i)
        if decifrar:
            soma = (delta * 32) & 0xFFFFFFFF
            for _ in range(32):
                v1 = (v1 - ((((v0 << 4) ^ (v0 >> 5)) + v0) ^ (soma + chave[(soma >> 11) & 3]))) & 0xFFFFFFFF
                soma = (soma - delta) & 0xFFFFFFFF
                v0 = (v0 - ((((v1 << 4) ^ (v1 >> 5)) + v1) ^ (soma + chave[soma & 3]))) & 0xFFFFFFFF
        else:
            soma = 0
            for _ in range(32):
                v0 = (v0 + ((((v1 << 4) ^ (v1 >> 5)) + v1) ^ (soma + chave[soma & 3]))) & 0xFFFFFFFF
                soma = (soma + delta) & 0xFFFFFFFF
                v1 = (v1 + ((((v0 << 4) ^ (v0 >> 5)) + v0) ^ (soma + chave[(soma >> 11) & 3]))) & 0xFFFFFFFF
        saida += struct.pack("<2I", v0, v1)
    return bytes(saida)


def texto(s):
    b = s.encode("latin-1")
    return struct.pack("<H", len(b)) + b


def rsa(bloco):
    return pow(int.from_bytes(bloco, "big"), RSA_E, RSA_N).to_bytes(128, "big")


class Conexao:
    def __init__(self, host, porta):
        self.chave = list(struct.unpack("<4I", os.urandom(16)))
        self.s = socket.create_connection((host, porta), timeout=20)
        self.cifrado = False

    def _ler(self, n):
        b = b""
        while len(b) < n:
            parte = self.s.recv(n - len(b))
            if not parte:
                raise ConnectionError("o servidor fechou a conexao")
            b += parte
        return b

    def ler(self, limite=20):
        self.s.settimeout(limite)
        (tam,) = struct.unpack("<H", self._ler(2))
        q = self._ler(tam)
        (soma,) = struct.unpack_from("<I", q, 0)
        corpo = q[4:]
        if not self.cifrado:
            return corpo
        claro = xtea(corpo, self.chave, decifrar=True)
        (n,) = struct.unpack_from("<H", claro, 0)
        dados = claro[2:2 + n]
        if soma == 0 and dados:
            try:
                dados = zlib.decompress(dados, -15)
            except zlib.error:
                pass
        return dados

    def enviar_claro(self, corpo):
        self.s.sendall(struct.pack("<HI", len(corpo) + 4, zlib.adler32(corpo) & 0xFFFFFFFF) + corpo)

    def enviar(self, dados):
        claro = struct.pack("<H", len(dados)) + dados
        claro += b"\x00" * ((8 - len(claro) % 8) % 8)
        cif = xtea(claro, self.chave)
        self.s.sendall(struct.pack("<HI", len(cif) + 4, zlib.adler32(cif) & 0xFFFFFFFF) + cif)

    def fechar(self):
        try:
            self.s.close()
        except OSError:
            pass


def porta_do_mundo(host, conta, senha, nome):
    c = Conexao(host, 7171)
    try:
        bloco = b"\x00" + struct.pack("<4I", *c.chave) + texto(conta) + texto(senha)
        bloco = bloco + os.urandom(128 - len(bloco))
        bloco = b"\x00" + bloco[1:]
        c.enviar_claro(b"\x01" + struct.pack("<HH", OS_WINDOWS, VERSAO) + b"\x00" * 12 + rsa(bloco))
        c.cifrado = True
        d = c.ler()
    finally:
        c.fechar()
    i = 0
    while i < len(d):
        op = d[i]
        i += 1
        if op in (0x0A, 0x0B):
            (n,) = struct.unpack_from("<H", d, i)
            raise RuntimeError("login recusado: " + d[i + 2:i + 2 + n].decode("latin-1"))
        if op == 0x14:
            (n,) = struct.unpack_from("<H", d, i)
            i += 2 + n
        elif op == 0x64:
            qtd = d[i]
            i += 1
            for _ in range(qtd):
                (n,) = struct.unpack_from("<H", d, i)
                p = d[i + 2:i + 2 + n].decode("latin-1")
                i += 2 + n
                (n,) = struct.unpack_from("<H", d, i)
                i += 2 + n
                _ip, porta = struct.unpack_from("<IH", d, i)
                i += 6
                if p.lower() == nome.lower():
                    return porta
            break
        else:
            break
    raise RuntimeError("personagem %s nao esta na conta" % nome)


class Controle:
    """'ligado' ou 'desligado', pelo arquivo do GitHub (ou a copia local)."""

    def __init__(self, local, url):
        self.local, self.url = local, url
        self.estado, self.proxima = None, 0
        self.trava = threading.Lock()

    @staticmethod
    def _ler(texto_):
        for linha in texto_.splitlines():
            linha = linha.strip().lower()
            if linha and not linha.startswith("#"):
                return linha.split()[0] == "ligado"
        return False

    def ligado(self):
        with self.trava:
            if time.time() >= self.proxima:
                self.proxima = time.time() + 300
                novo = None
                if self.url:
                    try:
                        with urllib.request.urlopen(self.url + "?t=%d" % time.time(), timeout=20) as r:
                            novo = self._ler(r.read().decode("utf-8", "replace"))
                    except Exception as e:  # noqa: BLE001
                        log("controle: GitHub indisponivel (%s); mantendo o estado" % e)
                if novo is None and self.estado is None:
                    try:
                        novo = self._ler(open(self.local, encoding="utf-8").read())
                    except OSError:
                        novo = False
                if novo is not None and novo != self.estado:
                    log("controle: bots %s" % ("LIGADOS" if novo else "DESLIGADOS"))
                    self.estado = novo
            return bool(self.estado)


class Bot(threading.Thread):
    def __init__(self, host, conta, senha, nome, controle):
        super().__init__(daemon=True, name=nome)
        self.host, self.conta, self.senha, self.nome, self.controle = host, conta, senha, nome, controle

    def run(self):
        espera = 5
        while True:
            if not self.controle.ligado():
                time.sleep(20)
                continue
            inicio = time.time()
            try:
                self.sessao()
            except Exception as e:  # noqa: BLE001
                log("%s: %s" % (self.nome, e))
            espera = 5 if time.time() - inicio > 300 else min(espera * 2, 300)
            time.sleep(espera)

    def sessao(self):
        porta = porta_do_mundo(self.host, self.conta, self.senha, self.nome)
        c = Conexao(self.host, porta)
        try:
            desafio = c.ler()
            if len(desafio) < 8 or desafio[2] != 0x1F:
                raise RuntimeError("sem desafio de entrada")
            ts, aleat = struct.unpack_from("<IB", desafio, 3)
            bloco = (b"\x00" + struct.pack("<4I", *c.chave) + b"\x00" + texto(self.conta) + texto(self.nome)
                     + texto(self.senha) + struct.pack("<IB", ts, aleat))
            bloco += b"\x00" * (128 - len(bloco))
            c.enviar_claro(b"\x0A" + struct.pack("<HH", OS_WINDOWS, VERSAO) + rsa(bloco))
            c.cifrado = True
            fim = time.time() + 30
            while True:
                d = c.ler(limite=max(1, fim - time.time()))
                if d[:1] == b"\x0a":
                    break
                if d[:1] in (b"\x14", b"\x16"):
                    (n,) = struct.unpack_from("<H", d, 1)
                    raise RuntimeError("entrada recusada: " + d[3:3 + n].decode("latin-1", "replace"))
                if time.time() > fim:
                    raise RuntimeError("sem resposta de entrada")
            log("%s: no jogo" % self.nome)
            # ofensivo, parado (o servidor decide quando seguir), pode atacar
            c.enviar(b"\xA0\x01\x00\x01")
            ultimo_ping, ultimo_dado = 0.0, time.time()
            while self.controle.ligado():
                try:
                    d = c.ler(limite=2)
                except socket.timeout:
                    d = None
                agora = time.time()
                if d is not None:
                    ultimo_dado = agora
                    if d[:1] == b"\x1e":
                        c.enviar(b"\x1e")
                    elif d[:1] == b"\x28" or b"[BOT] morreu" in d:
                        log("%s: morreu; volta em instantes" % self.nome)
                        return
                if agora - ultimo_ping >= 5:
                    c.enviar(b"\x1e")  # o servidor conta o ping vindo do cliente como resposta
                    ultimo_ping = agora
                if agora - ultimo_dado > 30:
                    # o servidor manda ping a cada 5 s: silencio = morreu ou caiu
                    raise ConnectionError("30 s sem dados do servidor")
            log("%s: saindo (bots desligados)" % self.nome)
            try:
                c.enviar(b"\x14")
                time.sleep(1)
            except OSError:
                pass
        finally:
            c.fechar()


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--contas", required=True)
    ap.add_argument("--host", default="127.0.0.1")
    ap.add_argument("--controle", default="")
    ap.add_argument("--url", default=URL_CONTROLE, help="arquivo de controle no GitHub ('' para so o local)")
    a = ap.parse_args()
    contas = []
    for linha in open(a.contas, encoding="utf-8"):
        partes = linha.strip().split(";")
        if len(partes) == 3 and not linha.startswith("#"):
            contas.append(partes)
    if not contas:
        sys.exit("nenhum bot em " + a.contas)
    controle = Controle(a.controle, a.url)
    bots = [Bot(a.host, conta, senha, nome, controle) for conta, senha, nome in contas]
    for i, b in enumerate(bots):
        b.start()
        time.sleep(3 + i)  # nao entram todos no mesmo segundo
    log("%d bots prontos" % len(bots))
    while True:
        time.sleep(3600)


if __name__ == "__main__":
    main()
