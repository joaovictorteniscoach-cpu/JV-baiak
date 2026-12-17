"""Cliente dos bots: controle liga/desliga, contas e um servidor 8.60 de mentira (login + ping)."""
import importlib.util
import socket
import struct
import tempfile
import threading
import time
import unittest
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
spec = importlib.util.spec_from_file_location('bots', ROOT / 'servidor-imagem/ferramentas/jv_bots_cliente.py')
mod = importlib.util.module_from_spec(spec)
spec.loader.exec_module(mod)


class Controle(unittest.TestCase):
    def test_primeira_linha_manda(self):
        self.assertTrue(mod.Controle._ler('# comentario\nligado\n'))
        self.assertFalse(mod.Controle._ler('desligado\nligado'))
        self.assertFalse(mod.Controle._ler(''))

    def test_sem_github_usa_copia_local(self):
        with tempfile.NamedTemporaryFile('w', suffix='.txt', delete=False) as f:
            f.write('ligado\n')
        c = mod.Controle(f.name, 'http://127.0.0.1:9/nada')
        self.assertTrue(c.ligado())
        Path(f.name).write_text('desligado\n')
        self.assertTrue(c.ligado(), 'sem GitHub nao deve mudar o estado ja conhecido')

    def test_arquivo_do_kit(self):
        self.assertIn(mod.Controle._ler((ROOT / 'servidor-imagem/bots.txt').read_text()), (True, False))


class ServidorFalso(threading.Thread):
    """Lista de personagens na 7171 e responde ao cliente: so confere o formato dos pacotes."""

    def __init__(self):
        super().__init__(daemon=True)
        self.s = socket.socket()
        self.s.bind(('127.0.0.1', 0))
        self.s.listen()
        self.porta = self.s.getsockname()[1]

    def run(self):
        con, _ = self.s.accept()
        cab = con.recv(2)
        (tam,) = struct.unpack('<H', cab)
        corpo = b''
        while len(corpo) < tam:
            corpo += con.recv(tam - len(corpo))
        self.recebido = corpo
        con.close()


class Protocolo(unittest.TestCase):
    def test_pacote_de_login(self):
        srv = ServidorFalso()
        srv.start()
        c = mod.Conexao('127.0.0.1', srv.porta)
        c.enviar_claro(b'\x01' + struct.pack('<HH', mod.OS_WINDOWS, mod.VERSAO) + b'\x00' * 12 + mod.rsa(b'\x00' * 128))
        c.fechar()
        srv.join(5)
        soma, op, so, versao = struct.unpack_from('<IBHH', srv.recebido, 0)
        self.assertEqual((op, so, versao), (1, 2, 860))
        self.assertEqual(soma, zlib.adler32(srv.recebido[4:]) & 0xFFFFFFFF)

    def test_xtea_ida_e_volta(self):
        chave = [1, 2, 3, 4]
        dados = bytes(range(32))
        self.assertEqual(mod.xtea(mod.xtea(dados, chave), chave, decifrar=True), dados)


if __name__ == '__main__':
    unittest.main()
