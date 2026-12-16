import importlib.util
from pathlib import Path
import tempfile
import unittest
from xml.parsers.expat import ExpatError

ROOT = Path(__file__).resolve().parents[1]
spec = importlib.util.spec_from_file_location(
    "exaustao", ROOT / "servidor-imagem/ferramentas/limitar_exaustao_magias.py")
mod = importlib.util.module_from_spec(spec)
spec.loader.exec_module(mod)


class ExaustaoMagias(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.data = Path(tmp.name)
        self.xml = self.data / "spells/spells.xml"
        self.xml.parent.mkdir()

    def test_somente_recargas_longas_das_magias_comuns(self):
        antes = b"""<?xml version="1.0" encoding="iso-8859-1"?>
<spells>
  <!-- <instant words="nao mexer" group="attack" exhaustion="9000"/> -->
  <instant group='attack' words='teste' name='Raio el\xe9trico' mana='82'
      exhaustion = '6000' groupcooldown="5000" secondarygroup="support" secondarygroupcooldown="4000"/>
  <instant group="2" words="teste dois" cooldown="7000" groupcooldown="1000"/>
  <instant group="support" words="teste tres" exhaust="3200"/>
  <instant group="healing" words="cura" exhaustion="1000"/>
  <instant group="support" words="utito vita sanguis" exhaustion="60000"/>
  <instant group="special" words="boss" groupcooldown="30000"/>
  <instant name="ataque de monstro" exhaustion="8000"/>
  <rune group="attack" name="runa" exhaustion="6000"/>
</spells>
"""
        self.xml.write_bytes(antes)
        self.xml.chmod(0o640)
        esperado = antes.replace(b"'6000'", b"'2000'").replace(b'"5000"', b'"2000"')
        for v in (b'4000', b'7000', b'3200', b'60000'):
            esperado = esperado.replace(v, b'2000')
        self.assertEqual(mod.limitar(self.data), 4)
        self.assertEqual(self.xml.read_bytes(), esperado)
        self.assertEqual(self.xml.stat().st_mode & 0o777, 0o640)
        self.assertEqual(mod.limitar(self.data), 0)
        self.assertEqual(self.xml.read_bytes(), esperado)

    def test_servidor_ja_ajustado_para_3s_cai_para_2s(self):
        self.xml.write_bytes(b'<spells><instant group="attack" words="exori" exhaustion="3000" groupcooldown="2000"/>'
                             b'<instant group="healing" words="exura" exhaustion="1000"/></spells>')
        self.assertEqual(mod.limitar(self.data), 1)
        self.assertEqual(self.xml.read_bytes(), b'<spells><instant group="attack" words="exori" exhaustion="2000" groupcooldown="2000"/>'
                         b'<instant group="healing" words="exura" exhaustion="1000"/></spells>')

    def test_xml_invalido_nao_e_substituido(self):
        antes = b'<spells><instant words="teste" group="attack" exhaustion="6000"/></erro>'
        self.xml.write_bytes(antes)
        with self.assertRaises(ExpatError):
            mod.limitar(self.data)
        self.assertEqual(self.xml.read_bytes(), antes)
