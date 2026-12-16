"""Extrai precos de compra das lojas NPC para a venda; nao altera os NPCs.

Fontes, sempre com o menor preco encontrado:
- XML: parametro shop_buyable (nome,id,preco).
- Scripts Lua das lojas: addBuyableItem({...}, id, preco) e
  addBuyableItemContainer({...}, mochila, id, preco) (mochila com 20 itens).
- Alavancas e comandos que vendem itens por gold (runas/pocoes nas alavancas,
  !aol, !machete, tokens e chaves): tabelas {id=..., count/charges=..., value=...}
  e scripts com removeMoney + addItem(id) + um unico "local preco = N".
- Itens criados por magia (comida e conjuracao) que nenhuma loja vende recebem o
  preco do material gasto (ou 1 gold).
Assim nada que se compra barato (ou de graca) cai no valor padrao de 100.000 da
venda, o que criava dinheiro infinito.
"""
from pathlib import Path
import sys
import re
import xml.etree.ElementTree as ET

LUA_ITEM = re.compile(r'addBuyableItem\s*\(\s*\{[^}]*\}\s*,\s*(\d+)\s*,\s*(\d+)')
LUA_MOCHILA = re.compile(r'addBuyableItemContainer\s*\(\s*\{[^}]*\}\s*,\s*(\d+)\s*,\s*(\d+)\s*,\s*(\d+)')
CONJURO = re.compile(r'conjureItem\s*\(\s*(\d+)\s*,\s*(\d+)')
ALAVANCA = re.compile(r'id\s*=\s*(\d+)\s*,\s*(charges|count)\s*=\s*(\d+)\s*,\s*value\s*=\s*(\d+)')
PRECO_VAR = re.compile(r'local\s+\w*(?:price|preco|valor|custo)\w*\s*=\s*(\d+)', re.I)
ADICIONA = re.compile(r'addItem\s*\(\s*(\d+)')
PASTAS_SCRIPTS = ('actions', 'scripts', 'talkactions', 'movements', 'creaturescripts', 'globalevents')
COMIDA_PADRAO = (2666, 2671, 2681, 2674, 2689, 2690, 2696)
ITENS_POR_MOCHILA = 20


def _guardar(precos, item, preco):
    if item > 0 and preco > 0:
        precos[item] = min(precos.get(item, preco), preco)


def _xml(data, precos):
    for xml in sorted((data/'npc').glob('*.xml')):
        try:
            raw = xml.read_bytes()
            try:
                root = ET.fromstring(raw)
            except ET.ParseError:
                # Alguns NPCs antigos declaram UTF-8 mas usam Latin-1.
                texto = re.sub(r'^\s*<\?xml[^?]*\?>', '', raw.decode('latin-1'), count=1)
                root = ET.fromstring(texto)
        except (OSError, ET.ParseError, UnicodeError):
            continue
        for node in root.iter('parameter'):
            if node.get('key', '').lower() != 'shop_buyable':
                continue
            for entrada in node.get('value', '').split(';'):
                partes = entrada.split(',')
                if len(partes) < 3:
                    continue
                try:
                    item, preco = int(partes[1].strip()), int(partes[2].strip())
                except ValueError:
                    continue
                _guardar(precos, item, preco)


def _sem_comentarios(texto):
    texto = re.sub(r'--\[(=*)\[.*?\]\1\]', '', texto, flags=re.S)
    return re.sub(r'--[^\n]*', '', texto)


def _ler(arquivo):
    try:
        return _sem_comentarios(arquivo.read_bytes().decode('latin-1'))
    except OSError:
        return ''


def _lua(data, precos):
    for script in sorted((data/'npc'/'scripts').glob('*.lua')):
        texto = _ler(script)
        for item, preco in LUA_ITEM.findall(texto):
            _guardar(precos, int(item), int(preco))
        mochilas = []
        for mochila, item, preco in LUA_MOCHILA.findall(texto):
            mochilas.append((int(mochila), int(item), int(preco)))
        for mochila, item, preco in mochilas:
            # A mochila e os 20 itens juntos nunca valem mais do que o pacote.
            _guardar(precos, item, max(1, preco // ITENS_POR_MOCHILA))
            if mochila not in precos:
                precos[mochila] = max(1, preco // (ITENS_POR_MOCHILA + 1))


def _alavancas_e_comandos(data, precos):
    for pasta in PASTAS_SCRIPTS:
        if not (data/pasta).is_dir():
            continue
        for script in sorted((data/pasta).rglob('*.lua')):
            texto = _ler(script)
            for item, chave, qtd, valor in ALAVANCA.findall(texto):
                valor, qtd = int(valor), max(1, int(qtd))
                unidade = valor // qtd if chave == 'count' else valor
                _guardar(precos, int(item), max(1, unidade))
            if 'removeMoney' in texto:
                valores = set(int(v) for v in PRECO_VAR.findall(texto))
                ids = set(int(i) for i in ADICIONA.findall(texto))
                if len(valores) == 1 and ids:
                    preco = valores.pop()
                    for item in ids:
                        _guardar(precos, item, max(1, preco))


def _criados_por_magia(data, precos):
    criados = {}
    for script in sorted((data/'spells'/'scripts').rglob('*.lua')):
        for reagente, item in CONJURO.findall(_ler(script)):
            reagente, item = int(reagente), int(item)
            custo = precos.get(reagente, 1) if reagente > 0 else 1
            criados[item] = min(criados.get(item, custo), custo)
    comida = _ler(data/'spells'/'scripts'/'support'/'food.lua')
    m = re.search(r'\{([^}]*)\}', comida)
    ids = [int(x) for x in re.findall(r'\d+', m.group(1))] if m else []
    for item in ids or COMIDA_PADRAO:
        criados.setdefault(item, 1)
    for item, preco in criados.items():
        if item not in precos:
            precos[item] = max(1, preco)


def gerar(data):
    data = Path(data)
    precos = {}
    _xml(data, precos)
    if (data/'npc'/'scripts').is_dir():
        _lua(data, precos)
    _alavancas_e_comandos(data, precos)
    if (data/'spells'/'scripts').is_dir():
        _criados_por_magia(data, precos)
    destino = data/'lib/jv_precos_compra.lua'
    destino.parent.mkdir(parents=True, exist_ok=True)
    conteudo = ('-- Gerado das lojas NPC, alavancas e comandos de compra (menor preco) e dos itens criados por magia.\nreturn {\n'
                + ''.join(f'  [{i}] = {precos[i]},\n' for i in sorted(precos)) + '}\n')
    if destino.exists() and destino.read_text() == conteudo:
        return 0
    tmp = destino.with_suffix('.tmp')
    tmp.write_text(conteudo)
    tmp.replace(destino)
    return 1


if __name__ == '__main__':
    print(gerar(sys.argv[1]))
