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
    def test_lojas_lua_magias_e_comentarios(self):
        with tempfile.TemporaryDirectory() as t:
            d=Path(t);(d/'npc/scripts').mkdir(parents=True);(d/'spells/scripts/conjuring').mkdir(parents=True);(d/'spells/scripts/support').mkdir()
            (d/'npc/a.xml').write_text('<npc><parameter key="shop_buyable" value="blank rune,2260,10;meat,2666,8"/></npc>')
            (d/'npc/scripts/runas.lua').write_text("""shopModule:addBuyableItem({'sudden death'}, 2268, 350, 3, 'sudden death rune')
shopModule:addBuyableItem({'small health'}, 8704, 18, 1, 'small health potion')
-- shopModule:addBuyableItem({'barata'}, 2273, 1, 'comentado')
--[[
shopModule:addBuyableItemContainer({'bp hp'}, 2000, 7618, 900, 1, 'comentado')
--]]
shopModule:addBuyableItemContainer({'bp mp'}, 2001, 7620, 1000, 1, 'backpack of mana potions')""")
            (d/'npc/scripts/outra.lua').write_text("shopModule:addBuyableItem({'sudden death'}, 2268, 315, 3, 'mais barata')")
            (d/'spells/scripts/conjuring/sd.lua').write_text('return creature:conjureItem(2260, 2268, 3)')
            (d/'spells/scripts/conjuring/bomba.lua').write_text('return creature:conjureItem(2260, 2305, 2)')
            (d/'spells/scripts/conjuring/flecha.lua').write_text('return creature:conjureItem(0, 2546, 8)')
            (d/'spells/scripts/support/food.lua').write_text('local foods = {\n 2666, -- meat\n 2696 -- cheese\n}')
            self.assertEqual(mod.gerar(t),1)
            data=(d/'lib/jv_precos_compra.lua').read_text()
            for esperado in ('[2268] = 315','[8704] = 18','[7620] = 50','[2001] = 47','[2305] = 10','[2546] = 1','[2696] = 1','[2666] = 8'):
                self.assertIn(esperado,data)
            for ausente in ('[2273]','[2000]','[7618]'):
                self.assertNotIn(ausente,data)
            self.assertEqual(mod.gerar(t),0)
if __name__=='__main__':unittest.main()
