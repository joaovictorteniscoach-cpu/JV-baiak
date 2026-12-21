"""Itens novos (armaduras/escudos): Tibia.dat/spr e items.otb/xml com arquivos sinteticos e os dados reais do kit."""
import importlib.util
import json
import struct
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
PASTA = ROOT / 'clientes/visual/itens-novos'
spec = importlib.util.spec_from_file_location('itens_novos', PASTA / 'itens_novos.py')
mod = importlib.util.module_from_spec(spec)
spec.loader.exec_module(mod)


def sprite_simples(cor):
    corpo = struct.pack('<HH', 0, 2) + bytes(cor) * 2
    return b'\xff\x00\xff' + struct.pack('<H', len(corpo)) + corpo


def dat_sintetico():
    # 2 itens (100 e 101), 1 roupa, 1 efeito, 1 missil; cada um 1x1 com uma figura
    coisa = lambda flags, s: bytes.fromhex(flags) + bytes([1, 1, 1, 1, 1, 1, 1]) + struct.pack('<H', s)
    corpo = coisa('10ff', 1) + coisa('0510ff', 2) + coisa('ff', 1) + coisa('ff', 2) + coisa('ff', 1)
    return struct.pack('<IHHHH', 0x4C28B721, 101, 1, 1, 1) + corpo


def spr_sintetico():
    s1, s2 = sprite_simples((255, 0, 0)), sprite_simples((0, 255, 0))
    base = 6 + 8
    return struct.pack('<IHII', 0x4C220594, 2, base, base + len(s1)) + s1 + s2


def decodificar(spr, sid):
    off = struct.unpack_from('<I', spr, 6 + 4 * (sid - 1))[0]
    p = off + 3
    tam = struct.unpack_from('<H', spr, p)[0]
    p += 2
    fim, w, px = p + tam, 0, {}
    while p < fim:
        t, c = struct.unpack_from('<HH', spr, p)
        p += 4
        w += t
        for _ in range(c):
            px[w] = spr[p:p + 3]
            p += 3
            w += 1
    return px


def otb_sintetico():
    raiz = struct.pack('<I', 0) + bytes([1]) + struct.pack('<H', 140) + struct.pack('<III', 3, 20, 20) + b'\x00' * 128
    item = lambda sid, cid: b'\xfe\x00' + mod._escapar(struct.pack('<I', 0x60) + b'\x10' + struct.pack('<HH', 2, sid) + b'\x11' + struct.pack('<HH', 2, cid)) + b'\xff'
    return b'\x00\x00\x00\x00\xfe\x00' + mod._escapar(raiz) + item(100, 100) + item(255, 101) + b'\xff'


class ItensNovos(unittest.TestCase):
    def setUp(self):
        self.cfg = {'base_dat_itens': 101, 'base_spr': 2, 'itens': [
            {'chave': 'armadura_x', 'nome': 'Armadura X', 'servidor': 256, 'cliente': 102, 'tipo': 'armadura',
             'peso': 8000, 'level': 600, 'armadura': 26, 'descricao': 'Teste.'},
            {'chave': 'escudo_x', 'nome': 'Escudo X', 'servidor': 257, 'cliente': 103, 'tipo': 'escudo',
             'peso': 6000, 'level': 600, 'defesa': 48, 'descricao': 'Teste.'}]}
        for k, it in enumerate(self.cfg['itens']):
            rgba = bytearray(32 * 32 * 4)
            for i in range(32 * 32):
                if (i // 32) % 2 == k:  # linhas alternadas: testa trechos transparentes
                    rgba[i * 4:i * 4 + 4] = bytes((10 + k, 20, 30, 255))
            it['rgba'] = bytes(rgba)

    def test_cliente_acrescenta_sem_mexer_no_resto(self):
        with tempfile.TemporaryDirectory() as t:
            d = Path(t)
            (d / 'a.dat').write_bytes(dat_sintetico())
            (d / 'a.spr').write_bytes(spr_sintetico())
            self.assertEqual(mod.cliente(d / 'a.dat', d / 'a.spr', d / 'b.dat', d / 'b.spr', self.cfg), 2)
            dat, spr = (d / 'b.dat').read_bytes(), (d / 'b.spr').read_bytes()
            self.assertEqual(struct.unpack_from('<IHHHH', dat, 0), (0x4C28B721, 103, 1, 1, 1))
            antes = dat_sintetico()
            fim = mod.fim_dos_itens(antes)
            self.assertEqual(dat[12:fim], antes[12:fim])
            self.assertEqual(dat[fim:fim + 22], bytes.fromhex('10ff') + bytes([1] * 7) + struct.pack('<H', 3) + bytes.fromhex('10ff') + bytes([1] * 7) + struct.pack('<H', 4))
            self.assertEqual(dat[fim + 22:], antes[fim:])
            self.assertEqual(struct.unpack_from('<H', spr, 4)[0], 4)
            self.assertEqual(decodificar(spr, 1), {0: b'\xff\x00\x00', 1: b'\xff\x00\x00'})
            self.assertEqual(decodificar(spr, 2), {0: b'\x00\xff\x00', 1: b'\x00\xff\x00'})
            novo = decodificar(spr, 3)
            self.assertEqual(sorted(novo), [i for i in range(1024) if (i // 32) % 2 == 0])
            self.assertEqual(novo[0], bytes((10, 20, 30)))
            self.assertEqual(sorted(decodificar(spr, 4)), [i for i in range(1024) if (i // 32) % 2 == 1])
            with self.assertRaises(ValueError):  # outro Tibia.dat: recusa em vez de gerar ids errados
                outro = dict(self.cfg, base_dat_itens=100)
                mod.cliente(d / 'a.dat', d / 'a.spr', d / 'c.dat', d / 'c.spr', outro)

    def test_servidor_registra_uma_vez(self):
        with tempfile.TemporaryDirectory() as t:
            d = Path(t)
            (d / 'items').mkdir()
            (d / 'movements').mkdir()
            (d / 'items/items.otb').write_bytes(otb_sintetico())
            (d / 'items/items.xml').write_bytes(b'<?xml version="1.0"?>\n<items>\n\t<item id="100" name="x" />\n</items>\n')
            (d / 'movements/movements.xml').write_bytes(b'<?xml version="1.0"?>\n<movements>\n</movements>\n')
            self.assertEqual(mod.servidor(d, self.cfg), 1)
            itens, _ = mod._otb_nos((d / 'items/items.otb').read_bytes())
            self.assertEqual([(s, c) for _, _, s, c in itens], [(100, 100), (255, 101), (256, 102), (257, 103)])
            xml = (d / 'items/items.xml').read_text()
            self.assertIn('<item id="256" article="" name="Armadura X">', xml)
            self.assertIn('<attribute key="armor" value="26" />', xml)
            self.assertIn('<attribute key="weaponType" value="shield" />', xml)
            mov = (d / 'movements/movements.xml').read_text()
            self.assertIn('itemid="256" slot="armor" level="600"', mov)
            self.assertIn('itemid="257" slot="shield" level="600"', mov)
            antes = [(d / p).read_bytes() for p in ('items/items.otb', 'items/items.xml', 'movements/movements.xml')]
            self.assertEqual(mod.servidor(d, self.cfg), 0)
            self.assertEqual(antes, [(d / p).read_bytes() for p in ('items/items.otb', 'items/items.xml', 'movements/movements.xml')])
            conflito = json.loads(json.dumps({k: v for k, v in self.cfg.items()}, default=lambda o: None))
            conflito['itens'][0]['servidor'] = 255  # id de outro item
            with self.assertRaises(ValueError):
                mod.servidor(d, conflito)

    def test_dados_do_kit(self):
        cfg = mod.carregar()
        itens = cfg['itens']
        self.assertEqual(len(itens), 16)
        self.assertEqual([i['cliente'] for i in itens], list(range(cfg['base_dat_itens'] + 1, cfg['base_dat_itens'] + 17)))
        self.assertEqual([i['servidor'] for i in itens], list(range(12661, 12677)))
        self.assertEqual(len({i['rgba'] for i in itens}), 16)
        desafios = (ROOT / 'servidor-imagem/extras/data/scripts/custom/jv_desafios.lua').read_text()
        for i in itens:
            self.assertIn('id=%d,nome=\'%s\'' % (i['servidor'], i['nome']), desafios)
            self.assertTrue(any(i['rgba'][k * 4 + 3] for k in range(1024)), i['nome'])


if __name__ == '__main__':
    unittest.main()
