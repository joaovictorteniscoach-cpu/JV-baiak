#!/usr/bin/env python3
"""Itens novos do JV Baiak (armaduras e escudos com desenho proprio).

So usa a biblioteca padrao do Python, para rodar na VPS e no gerador de clientes.

  itens_novos.py cliente  Tibia.dat Tibia.spr saida.dat saida.spr
      Acrescenta as figuras (Tibia.spr) e os itens (Tibia.dat) ao final, sem mudar
      nenhum item existente. Os arquivos de entrada sao os 8.60 oficiais fixados.
  itens_novos.py servidor pasta_data
      Registra os itens no items.otb, items.xml e movements.xml (level para vestir).
      Pode rodar varias vezes: o que ja existe nao e duplicado. Imprime 1 se mudou.

Os ids ficam fixos em itens.json: o id do cliente vem logo depois do ultimo item
do Tibia.dat 8.60 e o id do servidor logo depois do ultimo item do items.otb.
"""
import json
import os
import re
import struct
import sys
import tempfile
from pathlib import Path

AQUI = Path(__file__).resolve().parent
TAM = 32


# Pixel art dos conjuntos do Trono. Cada linha representa a metade esquerda.
def sprite_trono(chave):
    tipo, tema = chave.split('_', 1)
    cores, emblema = {
        'cinzas': ('180f1b 422738 844039 cf6032 ffad42 fff0ac', ('   4','  45',' 454',' 554','4555',' 455','  44')),
        'soberano': ('110e27 30215c 543dae 9570eb edb845 fff5bb', ('4  4','54 5','4545',' 455',' 444',' 555','    ')),
        'infinito': ('09182a 123754 116b84 31c8c6 9bffde ffffff', ('    ',' 44 ','4554','51 5','4554',' 44 ','    ')),
    }[tema]
    paleta = {str(i): bytes.fromhex(c+'ff') for i,c in enumerate(cores.split())}
    paleta[' '] = bytes(4)
    if tipo == 'armadura':
        linhas = [
            '        ', '   00   ', ' 0054000', '05423454',
            '05322100', '04211234', '00132123', ' 0122111',
            '  034432', '  012334', '  042112', '  014432',
            '  054111', ' 0422344', '  001100', '        ']
        linhas[1:3] = {'cinzas':[' 0  0   ',' 4005000'], 'soberano':['   00   ',' 0054000'],
                        'infinito':['  00    ',' 0530000']}[tema]
        linhas[3]='05423411'
    else:
        linhas = [
            '       0','    0005',' 0005544','05443211',
            '04121123','04211232','04112321',' 0412321',
            ' 0421232','  041123','  042112','   04121',
            '    0412','     054','      04','       0']
        linhas[:4] = {'cinzas':['  0    0',' 040 005',' 0540544','05443211'],
                      'soberano':['   0   0','  050 05',' 0544054','05443211'],
                      'infinito':['      00','   00054',' 0544432','04232112']}[tema]
    pixels = bytearray(32*32*4)
    for y, linha in enumerate(linhas):
        for x, cor in enumerate(linha):
            for u in (2*x, 2*x+1):
                for v in (2*y, 2*y+1):
                    for col in (u,31-u):
                        k = (v*32+col)*4
                        pixels[k:k+4] = paleta[cor]
    for y, linha in enumerate(emblema):
        for x, cor in enumerate(linha):
            if cor != ' ':
                for col in (12+x,19-x):
                    k = ((y+10)*32+col)*4
                    pixels[k:k+4] = paleta[cor]
    return bytes(pixels)


def carregar(pasta=AQUI):
    pasta = Path(pasta)
    cfg = json.loads((pasta / 'itens.json').read_text(encoding='utf-8'))
    bruto = (pasta / 'sprites.rgba').read_bytes()
    por = TAM * TAM * 4
    originais = [it for it in cfg['itens'] if it['servidor'] <= 12670]
    if len(bruto) != por * len(originais):
        raise ValueError('sprites.rgba nao corresponde a itens.json')
    for i, item in enumerate(cfg['itens']):
        item['rgba'] = bruto[i * por:(i + 1) * por] if i < len(originais) else sprite_trono(item['chave'])
    return cfg


def gravar_atomico(destino, dados):
    destino = Path(destino)
    fd, tmp = tempfile.mkstemp(dir=str(destino.parent), prefix='.' + destino.name + '.')
    with os.fdopen(fd, 'wb') as f:
        f.write(dados)
    if destino.exists():
        os.chmod(tmp, destino.stat().st_mode & 0o777)
    os.replace(tmp, destino)


# ---------------------------------------------------------------- cliente
FLAGS_2 = {0x00, 0x08, 0x09, 0x19, 0x1C, 0x1D, 0x20}
FLAGS_4 = {0x15, 0x18}


def fim_dos_itens(dat):
    """Posicao do primeiro byte depois do ultimo item do Tibia.dat 8.60."""
    itens = struct.unpack_from('<H', dat, 4)[0]
    p = 12
    for _ in range(itens - 99):
        while True:
            f = dat[p]
            p += 1
            if f == 0xFF:
                break
            p += 2 if f in FLAGS_2 else 4 if f in FLAGS_4 else 0
        w, h = dat[p], dat[p + 1]
        p += 2
        if w > 1 or h > 1:
            p += 1
        camadas, px, py, pz, quadros = dat[p:p + 5]
        p += 5 + 2 * w * h * camadas * px * py * pz * quadros
    return p


def codificar_sprite(rgba):
    """Formato do Tibia.spr 8.60: chave de cor, tamanho e trechos (transparentes, coloridos)."""
    corpo = bytearray()
    i = 0
    total = TAM * TAM
    while i < total:
        transp = 0
        while i < total and rgba[i * 4 + 3] < 128:
            transp += 1
            i += 1
        if i >= total:
            break
        cores = bytearray()
        while i < total and rgba[i * 4 + 3] >= 128:
            cores += rgba[i * 4:i * 4 + 3]
            i += 1
        corpo += struct.pack('<HH', transp, len(cores) // 3) + cores
    return b'\xff\x00\xff' + struct.pack('<H', len(corpo)) + bytes(corpo)


def cliente(dat_ent, spr_ent, dat_sai, spr_sai, cfg=None):
    cfg = cfg or carregar()
    dat = Path(dat_ent).read_bytes()
    spr = Path(spr_ent).read_bytes()
    assinatura_dat, itens = struct.unpack_from('<IH', dat, 0)
    assinatura_spr, figuras = struct.unpack_from('<IH', spr, 0)
    if (itens, figuras) != (cfg['base_dat_itens'], cfg['base_spr']):
        raise ValueError('Tibia.dat/spr diferentes do 8.60 esperado (%d itens, %d figuras)' % (itens, figuras))
    novos = cfg['itens']
    esperado = list(range(itens + 1, itens + 1 + len(novos)))
    if [n['cliente'] for n in novos] != esperado:
        raise ValueError('ids do cliente fora de ordem em itens.json')
    if figuras + len(novos) > 0xFFFF:
        raise ValueError('Tibia.spr sem espaco para figuras novas')
    # Tibia.dat: itens novos logo apos o ultimo item; roupas e efeitos seguem iguais.
    fim = fim_dos_itens(dat)
    coisas = bytearray()
    for k, n in enumerate(novos):
        coisas += bytes.fromhex(n.get('flags_dat', '10ff'))
        coisas += bytes([1, 1, 1, 1, 1, 1, 1]) + struct.pack('<H', figuras + 1 + k)
    novo_dat = bytearray(dat[:fim]) + coisas + dat[fim:]
    struct.pack_into('<H', novo_dat, 4, itens + len(novos))
    # Tibia.spr: tabela cresce 4 bytes por figura; os enderecos antigos andam junto.
    tabela = 6
    desloc = 4 * len(novos)
    enderecos = list(struct.unpack_from('<%dI' % figuras, spr, tabela))
    enderecos = [e + desloc if e else 0 for e in enderecos]
    dados_antigos = spr[tabela + 4 * figuras:]
    base = tabela + 4 * (figuras + len(novos)) + len(dados_antigos)
    extra = bytearray()
    for n in novos:
        enderecos.append(base + len(extra))
        extra += codificar_sprite(n['rgba'])
    novo_spr = struct.pack('<IH', assinatura_spr, figuras + len(novos)) + struct.pack('<%dI' % len(enderecos), *enderecos) + dados_antigos + bytes(extra)
    gravar_atomico(dat_sai, bytes(novo_dat))
    gravar_atomico(spr_sai, novo_spr)
    return len(novos)


# ---------------------------------------------------------------- servidor
def _otb_nos(b):
    """Le o items.otb: [(inicio, fim, sid)] dos itens (filhos do no raiz)."""
    if b[4] != 0xFE:
        raise ValueError('items.otb invalido')
    pos = 5
    pos += 1  # tipo do no raiz

    def pular_dados(p):
        dados = bytearray()
        while b[p] not in (0xFE, 0xFF):
            if b[p] == 0xFD:
                p += 1
            dados.append(b[p])
            p += 1
        return p, bytes(dados)

    pos, _ = pular_dados(pos)
    itens = []
    while b[pos] == 0xFE:
        ini = pos
        pos += 2
        pos, dados = pular_dados(pos)
        while b[pos] == 0xFE:  # itens nao tem filhos no 8.60, mas aceita
            prof = 0
            while True:
                c = b[pos]
                if c == 0xFD:
                    pos += 2
                    continue
                pos += 1
                if c == 0xFE:
                    prof += 1
                elif c == 0xFF:
                    prof -= 1
                    if prof == 0:
                        break
        if b[pos] != 0xFF:
            raise ValueError('items.otb invalido')
        pos += 1
        attrs = {}
        p = 4
        while p < len(dados):
            n = struct.unpack_from('<H', dados, p + 1)[0]
            attrs[dados[p]] = dados[p + 3:p + 3 + n]
            p += 3 + n
        itens.append((ini, pos, struct.unpack('<H', attrs[0x10])[0], struct.unpack('<H', attrs[0x11])[0] if 0x11 in attrs else 0))
    if b[pos] != 0xFF:
        raise ValueError('items.otb invalido')
    return itens, pos


def _escapar(dados):
    s = bytearray()
    for c in dados:
        if c in (0xFD, 0xFE, 0xFF):
            s.append(0xFD)
        s.append(c)
    return bytes(s)


def _no_item(n):
    dados = struct.pack('<I', 0x60)  # pegavel e movel, como as armaduras do jogo
    dados += bytes([0x10]) + struct.pack('<HH', 2, n['servidor'])
    dados += bytes([0x11]) + struct.pack('<HH', 2, n['cliente'])
    return b'\xfe\x00' + _escapar(dados) + b'\xff'


def _otb(caminho, novos):
    b = Path(caminho).read_bytes()
    itens, fim_raiz = _otb_nos(b)
    por_sid = {sid: cid for _, _, sid, cid in itens}
    faltam = []
    for n in novos:
        if n['servidor'] in por_sid:
            if por_sid[n['servidor']] != n['cliente']:
                raise ValueError('id %d do servidor ja usado por outro item' % n['servidor'])
            continue
        if n['cliente'] in por_sid.values():
            raise ValueError('id %d do cliente ja usado no items.otb' % n['cliente'])
        faltam.append(n)
    if not faltam:
        return 0
    novo = b[:fim_raiz] + b''.join(_no_item(n) for n in faltam) + b[fim_raiz:]
    gravar_atomico(caminho, novo)
    return 1


def _xml_item(n):
    linhas = ['\t<item id="%d" article="" name="%s">' % (n['servidor'], n['nome'])]
    linhas.append('\t\t<attribute key="weight" value="%d" />' % n['peso'])
    if n['tipo'] == 'armadura':
        linhas.append('\t\t<attribute key="armor" value="%d" />' % n['armadura'])
        linhas.append('\t\t<attribute key="slotType" value="body" />')
    else:
        linhas.append('\t\t<attribute key="defense" value="%d" />' % n['defesa'])
        linhas.append('\t\t<attribute key="weaponType" value="shield" />')
    linhas.append('\t\t<attribute key="description" value="%s" />' % n['descricao'])
    linhas.append('\t</item>')
    return '\n'.join(linhas) + '\n'


def _inserir_antes(caminho, fecho, novos_textos, ja_tem):
    raw = Path(caminho).read_bytes()
    texto = raw.decode('latin-1')
    faltam = [t for chave, t in novos_textos if not ja_tem(texto, chave)]
    if not faltam:
        return 0
    i = texto.rfind(fecho)
    if i < 0:
        raise ValueError('%s sem %s' % (caminho, fecho))
    novo = texto[:i] + ''.join(faltam) + texto[i:]
    gravar_atomico(caminho, novo.encode('latin-1'))
    return 1


def servidor(data, cfg=None):
    data = Path(data)
    novos = (cfg or carregar())['itens']
    mudou = _otb(data / 'items' / 'items.otb', novos)
    mudou |= _inserir_antes(
        data / 'items' / 'items.xml', '</items>',
        [(n['servidor'], _xml_item(n)) for n in novos],
        lambda t, sid: re.search(r'<item\s[^>]*\bid="%d"' % sid, t) is not None)
    mov = data / 'movements' / 'movements.xml'
    textos = []
    for n in novos:
        slot = 'armor' if n['tipo'] == 'armadura' else 'shield'
        textos.append((n['servidor'],
                       '\t<movevent event="Equip" itemid="%d" slot="%s" level="%d" function="onEquipItem" />\n'
                       '\t<movevent event="DeEquip" itemid="%d" slot="%s" function="onDeEquipItem" />\n'
                       % (n['servidor'], slot, n['level'], n['servidor'], slot)))
    mudou |= _inserir_antes(mov, '</movements>', textos,
                            lambda t, sid: re.search(r'itemid="%d"' % sid, t) is not None)
    return mudou


if __name__ == '__main__':
    if len(sys.argv) == 6 and sys.argv[1] == 'cliente':
        print(cliente(*sys.argv[2:]))
    elif len(sys.argv) == 3 and sys.argv[1] == 'servidor':
        print(servidor(sys.argv[2]))
    else:
        sys.exit(__doc__)
