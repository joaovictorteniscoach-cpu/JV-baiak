from pathlib import Path
import importlib.util
import tempfile
import unittest

ROOT=Path(__file__).resolve().parents[1]
spec=importlib.util.spec_from_file_location('precos_compra',ROOT/'servidor-imagem/ferramentas/gerar_precos_compra.py')
mod=importlib.util.module_from_spec(spec);spec.loader.exec_module(mod)
class Precos(unittest.TestCase):
    def test_compra_menor_preco_e_idempotencia(self):
        with tempfile.TemporaryDirectory() as t:
            p=Path(t)/'npc';p.mkdir()
            (p/'a.xml').write_text('<npc><parameter key="shop_buyable" value="mana potion,7620,50;arrow,2544,3"/></npc>')
            (p/'b.xml').write_text('<npc><parameter key="shop_buyable" value="mana potion,7620,60;arrow,2544,2;bad,xx,no"/></npc>')
            (p/'invalid.xml').write_text('<invalid')
            (p/'latin.xml').write_bytes('<?xml version="1.0" encoding="UTF-8"?><npc><parameter key="shop_buyable" value="poção,7618,45"/></npc>'.encode('latin-1'))
            self.assertEqual(mod.gerar(t),1)
            f=Path(t)/'lib/jv_precos_compra.lua';data=f.read_text()
            self.assertIn('[7620] = 50',data);self.assertIn('[2544] = 2',data);self.assertIn('[7618] = 45',data)
            self.assertEqual(mod.gerar(t),0);self.assertEqual(data,f.read_text())
if __name__=='__main__':unittest.main()
