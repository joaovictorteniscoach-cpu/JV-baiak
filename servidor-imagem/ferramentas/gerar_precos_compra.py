"""Extrai precos de compra de lojas XML para a venda; nao altera os NPCs."""
from pathlib import Path
import sys
import re
import xml.etree.ElementTree as ET


def gerar(data):
    data=Path(data)
    precos={}
    for xml in sorted((data/'npc').glob('*.xml')):
        try:
            raw=xml.read_bytes()
            try:
                root=ET.fromstring(raw)
            except ET.ParseError:
                # Alguns NPCs antigos declaram UTF-8 mas usam Latin-1.
                texto=re.sub(r'^\s*<\?xml[^?]*\?>', '', raw.decode('latin-1'), count=1)
                root=ET.fromstring(texto)
        except (OSError, ET.ParseError, UnicodeError):
            continue
        for node in root.iter('parameter'):
            if node.get('key','').lower()!='shop_buyable':
                continue
            for entrada in node.get('value','').split(';'):
                partes=entrada.split(',')
                if len(partes)<3:
                    continue
                try:
                    item,preco=int(partes[1].strip()),int(partes[2].strip())
                except ValueError:
                    continue
                if item>0 and preco>0:
                    precos[item]=min(precos.get(item,preco),preco)
    destino=data/'lib/jv_precos_compra.lua'
    destino.parent.mkdir(parents=True,exist_ok=True)
    conteudo='-- Gerado das lojas NPC (menor preco de compra cadastrado).\nreturn {\n'+''.join(f'  [{i}] = {precos[i]},\n' for i in sorted(precos))+'}\n'
    if destino.exists() and destino.read_text()==conteudo:
        return 0
    tmp=destino.with_suffix('.tmp')
    tmp.write_text(conteudo)
    tmp.replace(destino)
    return 1

if __name__=='__main__':
    print(gerar(sys.argv[1]))
