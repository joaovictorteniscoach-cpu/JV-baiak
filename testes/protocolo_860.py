"""Cliente minimo do protocolo Tibia 8.60 (o mesmo caminho dos clientes de PC e Android).

Faz o que um jogador faz: login (porta 7171) -> lista de personagens -> entra no
mundo (porta 7172) -> anda -> fala -> (se for GM) testa comandos de administrador
-> sai. Mede o tempo de cada etapa. Sem dependencias alem do Python 3.

Uso: python protocolo_860.py <host> <conta> <senha> [--gm] [--saida resultado.json]
"""
import json
import os
import socket
import struct
import sys
import time
import zlib

# Chave publica RSA padrao do OTServ (a mesma do key.pem do Baiak Thunder e dos clientes)
RSA_N = int(
    "109120132967399429278860960508995541528237502902798129123468757937266291492576446330739696001110603907230888610072655818825358503429057592827629436413108566029093628212635953836686562675849720620786279431090218017681061521755056710823876476444260558147179707119674283982419152118103759076030616683978566631413")
RSA_E = 65537
VERSAO = 860
OS_WINDOWS = 2
OS_OTCLIENT = 10  # CLIENTOS_OTCLIENT_LINUX: o servidor passa a mandar opcodes estendidos


def adler32(dados):
    return zlib.adler32(dados) & 0xFFFFFFFF


def xtea_cifra(dados, chave):
    delta, saida = 0x9E3779B9, bytearray()
    for i in range(0, len(dados), 8):
        v0, v1 = struct.unpack_from("<2I", dados, i)
        soma = 0
        for _ in range(32):
            v0 = (v0 + ((((v1 << 4) ^ (v1 >> 5)) + v1) ^ (soma + chave[soma & 3]))) & 0xFFFFFFFF
            soma = (soma + delta) & 0xFFFFFFFF
            v1 = (v1 + ((((v0 << 4) ^ (v0 >> 5)) + v0) ^ (soma + chave[(soma >> 11) & 3]))) & 0xFFFFFFFF
        saida += struct.pack("<2I", v0, v1)
    return bytes(saida)


def xtea_decifra(dados, chave):
    delta, saida = 0x9E3779B9, bytearray()
    for i in range(0, len(dados), 8):
        v0, v1 = struct.unpack_from("<2I", dados, i)
        soma = (delta * 32) & 0xFFFFFFFF
        for _ in range(32):
            v1 = (v1 - ((((v0 << 4) ^ (v0 >> 5)) + v0) ^ (soma + chave[(soma >> 11) & 3]))) & 0xFFFFFFFF
            soma = (soma - delta) & 0xFFFFFFFF
            v0 = (v0 - ((((v1 << 4) ^ (v1 >> 5)) + v1) ^ (soma + chave[soma & 3]))) & 0xFFFFFFFF
        saida += struct.pack("<2I", v0, v1)
    return bytes(saida)


def texto(s):
    b = s.encode("latin-1")
    return struct.pack("<H", len(b)) + b


def rsa(bloco):
    assert len(bloco) == 128 and bloco[0] == 0
    return pow(int.from_bytes(bloco, "big"), RSA_E, RSA_N).to_bytes(128, "big")


class Conexao:
    def __init__(self, host, porta, chave):
        self.s = socket.create_connection((host, porta), timeout=20)
        self.chave = chave
        self.cifrado = False

    def ler_quadro(self, limite=20):
        self.s.settimeout(limite)
        cab = self._ler(2)
        (tam,) = struct.unpack("<H", cab)
        return self._ler(tam)

    def _ler(self, n):
        b = b""
        while len(b) < n:
            parte = self.s.recv(n - len(b))
            if not parte:
                raise ConnectionError("o servidor fechou a conexao")
            b += parte
        return b

    def ler_mensagem(self, limite=20):
        """Le um quadro decifrado: devolve os bytes das mensagens (comecam pelo opcode)."""
        q = self.ler_quadro(limite)
        (soma,) = struct.unpack_from("<I", q, 0)
        corpo = q[4:]
        if not self.cifrado:
            return corpo
        claro = xtea_decifra(corpo, self.chave)
        (tam,) = struct.unpack_from("<H", claro, 0)
        dados = claro[2:2 + tam]
        if soma == 0 and dados:  # pacote comprimido (deflate cru)
            try:
                dados = zlib.decompress(dados, -15)
            except zlib.error:
                pass
        return dados

    def enviar_claro(self, corpo):
        self.s.sendall(struct.pack("<HI", len(corpo) + 4, adler32(corpo)) + corpo)

    def enviar(self, dados):
        claro = struct.pack("<H", len(dados)) + dados
        claro += b"\x00" * ((8 - len(claro) % 8) % 8)
        cif = xtea_cifra(claro, self.chave)
        self.s.sendall(struct.pack("<HI", len(cif) + 4, adler32(cif)) + cif)

    def fechar(self):
        try:
            self.s.close()
        except OSError:
            pass


def nova_chave():
    return list(struct.unpack("<4I", os.urandom(16)))


def login(host, conta, senha, porta=7171):
    chave = nova_chave()
    c = Conexao(host, porta, chave)
    bloco = b"\x00" + struct.pack("<4I", *chave) + texto(conta) + texto(senha)
    bloco += os.urandom(128 - len(bloco))
    bloco = b"\x00" + bloco[1:]
    corpo = b"\x01" + struct.pack("<HH", OS_WINDOWS, VERSAO) + b"\x00" * 12 + rsa(bloco)
    c.enviar_claro(corpo)
    c.cifrado = True
    dados = c.ler_mensagem()
    c.fechar()
    i, motd, personagens, erro = 0, None, [], None
    while i < len(dados):
        op = dados[i]; i += 1
        if op in (0x0A, 0x0B):  # erro
            (n,) = struct.unpack_from("<H", dados, i)
            erro = dados[i + 2:i + 2 + n].decode("latin-1"); break
        if op == 0x14:
            (n,) = struct.unpack_from("<H", dados, i)
            motd = dados[i + 2:i + 2 + n].decode("latin-1"); i += 2 + n
        elif op == 0x64:
            qtd = dados[i]; i += 1
            for _ in range(qtd):
                (n,) = struct.unpack_from("<H", dados, i); nome = dados[i + 2:i + 2 + n].decode("latin-1"); i += 2 + n
                (n,) = struct.unpack_from("<H", dados, i); mundo = dados[i + 2:i + 2 + n].decode("latin-1"); i += 2 + n
                ip, porta_jogo = struct.unpack_from("<IH", dados, i); i += 6
                personagens.append({"nome": nome, "mundo": mundo, "ip": socket.inet_ntoa(struct.pack("<I", ip)),
                                    "porta": porta_jogo})
            i += 2  # dias de premium
        else:
            break
    return {"motd": motd, "personagens": personagens, "erro": erro}


class Jogo:
    def __init__(self, host, porta, conta, senha, personagem, gm=False, sistema=OS_WINDOWS):
        self.chave = nova_chave()
        self.c = Conexao(host, porta, self.chave)
        desafio = self.c.ler_mensagem()  # [tam 2][0x1F][timestamp 4][aleatorio 1]
        if desafio[2] != 0x1F:
            raise RuntimeError("o servidor nao mandou o desafio de entrada")
        ts, aleat = struct.unpack_from("<IB", desafio, 3)
        bloco = (b"\x00" + struct.pack("<4I", *self.chave) + bytes([1 if gm else 0]) + texto(conta)
                 + texto(personagem) + texto(senha) + struct.pack("<IB", ts, aleat))
        bloco += b"\x00" * (128 - len(bloco))
        self.c.enviar_claro(b"\x0A" + struct.pack("<HH", sistema, VERSAO) + rsa(bloco))
        self.c.cifrado = True
        self.recebidos = []

    def receber(self, segundos):
        """Junta tudo que chegar por alguns segundos (e responde ao ping)."""
        fim, pacotes = time.time() + segundos, []
        while time.time() < fim:
            try:
                d = self.c.ler_mensagem(limite=max(0.1, fim - time.time()))
            except socket.timeout:
                break
            if d and d[0] == 0x1E:
                self.c.enviar(b"\x1E")
            pacotes.append((time.time(), d))
        self.recebidos += pacotes
        return pacotes

    def esperar(self, condicao, segundos):
        fim = time.time() + segundos
        while time.time() < fim:
            for t, d in self.receber(min(1.0, fim - time.time())):
                if condicao(d):
                    return t, d
        return None, None

    def falar(self, frase):
        self.c.enviar(b"\x96\x01" + texto(frase))

    def falarNpc(self, frase):  # canal do NPC (TALKTYPE_PRIVATE_PN = 4)
        self.c.enviar(b"\x96\x04" + texto(frase))

    def andar(self, direcao):  # 0x65 norte, 0x66 leste, 0x67 sul, 0x68 oeste
        self.c.enviar(bytes([direcao]))

    def opcode(self, numero, texto_):  # opcode estendido do OTClient (0x32)
        self.c.enviar(b"\x32" + bytes([numero]) + texto(texto_))

    def sair(self):
        try:
            self.c.enviar(b"\x14")
            time.sleep(1)
        finally:
            self.c.fechar()


def erro_de(d):
    if d and d[0] == 0x14 and len(d) > 3:
        (n,) = struct.unpack_from("<H", d, 1)
        return d[3:3 + n].decode("latin-1", "replace")
    return None


def testar(host, conta, senha, gm=False, clonar=True):
    r = {"host": host, "etapas": [], "ok": True}

    def etapa(nome, ok, **info):
        r["etapas"].append({"etapa": nome, "ok": bool(ok), **info})
        if not ok:
            r["ok"] = False
        print(("OK   " if ok else "FALHA"), nome, json.dumps(info, ensure_ascii=False), flush=True)

    t = time.time()
    try:
        lg = login(host, conta, senha)
    except Exception as e:  # noqa: BLE001
        etapa("login 7171", False, erro=repr(e))
        return r
    ms = int((time.time() - t) * 1000)
    etapa("login 7171", not lg["erro"] and lg["personagens"], ms=ms, erro=lg["erro"],
          personagens=[p["nome"] for p in lg["personagens"]])
    if not lg["personagens"]:
        return r
    p = lg["personagens"][0]
    etapa("lista aponta para o servidor certo", p["porta"] == 7172, ip=p["ip"], porta=p["porta"], mundo=p["mundo"])
    destino = host  # o IP da lista pode ser o publico; o teste usa o mesmo host do login
    t = time.time()
    try:
        jg = Jogo(destino, p["porta"], conta, senha, p["nome"], gm=gm)
        tt, d = jg.esperar(lambda d: d and d[0] in (0x0A, 0x14, 0x16), 30)
    except Exception as e:  # noqa: BLE001
        etapa("entrar no mundo 7172", False, erro=repr(e))
        return r
    entrou = d is not None and d[0] == 0x0A
    etapa("entrar no mundo 7172", entrou, ms=int(((tt or time.time()) - t) * 1000), erro=erro_de(d),
          primeiro_opcode=hex(d[0]) if d else None)
    if not entrou:
        return r
    jg.receber(3)
    mapa = sum(len(x) for _, x in jg.recebidos)
    etapa("recebeu o mapa", mapa > 2000, bytes=mapa)

    # andar: tenta as 4 direcoes ate uma andar (0x6D = criatura andou)
    andou, tempos = False, []
    for direcao in (0x66, 0x68, 0x67, 0x65, 0x66, 0x68):
        t = time.time()
        jg.andar(direcao)
        tt, d = jg.esperar(lambda d: d and d[0] in (0x6D, 0xB5), 3)
        if d and d[0] == 0x6D:
            andou = True
            tempos.append(int((tt - t) * 1000))
            time.sleep(0.4)
    etapa("andar (resposta do servidor)", andou, passos=len(tempos), ms_por_passo=tempos)

    t = time.time()
    jg.falar("oi, teste do robo")
    tt, d = jg.esperar(lambda d: d and d[0] == 0xAA, 5)
    etapa("falar no chat", d is not None, ms=int(((tt or time.time()) - t) * 1000) if d else None)

    if gm:
        antes = len(jg.recebidos)
        jg.falar("/comandos")
        jg.receber(4)
        etapa("admin: /comandos abre a lista", any(b"Comandos de administrador" in x for _, x in jg.recebidos[antes:]))
        antes = len(jg.recebidos)
        jg.falar("/i 2160, 1")  # cria 1 crystal coin
        jg.receber(3)
        novos = [x for _, x in jg.recebidos[antes:] if x]
        criou = any(op in x for x in novos for op in (b"\x78", b"\x70", b"\x83")) and not any(
            b"There is no item" in x for x in novos)
        etapa("admin: /i cria item", criou, pacotes=len(novos))
        jg.falar("/i 2400")  # magic sword (vai para a mao se estiver livre)
        jg.receber(2)
        antes = len(jg.recebidos)
        jg.falar("/clonar 2" if clonar else "oi")
        jg.receber(3)
        txt = b"".join(x for _, x in jg.recebidos[antes:])
        pos = txt.find(b"Clonado")
        etapa("admin: /clonar copia o item da mao", pos >= 0,
              resposta=txt[pos:pos + 40].decode("latin-1", "replace") if pos >= 0 else None,
              pediu_item_na_mao=b"Segure" in txt)
        antes = len(jg.recebidos)
        jg.falar("/a 1")
        jg.receber(2)
        moveu = any(x and x[0] in (0x6C, 0x6D, 0x64, 0x65, 0x66, 0x67, 0x68) for _, x in jg.recebidos[antes:])
        etapa("admin: /a teletransporta", moveu)
        jg.falar("/t")
        jg.receber(2)
        # magias automaticas (servidor) respondem ao comando
        antes = len(jg.recebidos)
        jg.falar("!automagia")
        jg.receber(3)
        txt = b"".join(x for _, x in jg.recebidos[antes:])
        etapa("magias automaticas: !automagia responde", b"Magias automaticas" in txt)
        for cmd, trecho in (("!autocura", b"[Cura automatica] magia de cura"), ("!autocura off", b"DESLIGADAS"), ("!autocura on", b"LIGADAS"),
                            ("!autopocao", b"pocoes (vida abaixo de 50%"),
                            ("!loot", b"[Loot] Autoloot: sim"), ("!loot raros", b"Itens raros: nao"), ("!loot raros", b"Itens raros: sim"),
                            ("!hunt", b"[Hunt]"), ("!venderloot add, magic sword", b"entrou na lista"),
                            ("!venderloot lista", b"magic sword"), ("!venderloot", b"[Venda]"),
                            ("!depot add, 2160", b"entrou na lista"), ("!depot", b"[Depot]")):
            antes = len(jg.recebidos)
            jg.falar(cmd)
            jg.receber(3)
            txt = b"".join(x for _, x in jg.recebidos[antes:])
            etapa("comando %s responde" % cmd, trecho in txt)
        # acentos: o cliente 8.60 desenha latin-1. Mensagem de script salvo em UTF-8 (autoloot.lua
        # do Baiak: "Nao tem item...") tem que chegar em latin-1, sem as letras trocadas.
        antes = len(jg.recebidos)
        jg.falar("!autoloot add, itemquenaoexiste")
        jg.receber(3)
        txt = b"".join(x for _, x in jg.recebidos[antes:])
        etapa("acento chega em latin-1 (sem letras trocadas)", b"N\xe3o tem item" in txt and b"N\xc3\xa3o" not in txt,
              trecho=txt[txt.find(b"tem item") - 6:txt.find(b"tem item") + 10].hex() if b"tem item" in txt else None)
        # NPCs novos no templo: so conversam quando o jogador toca neles (o jogo diz "hi")
        for npc, trecho in (("Mercador Ze", b"Compro"), ("Ferreiro Joaquim", b"armas"), ("Felipe", b"Felipe"), ("Guia Lia", b"iniciante")):
            antes = len(jg.recebidos)
            jg.falar("/goto " + npc)
            jg.receber(4)
            sozinho = b"".join(x for _, x in jg.recebidos[antes:])
            etapa("NPC %s nao puxa conversa sozinho" % npc, not (trecho in sozinho and b"{" in sozinho))
            antes = len(jg.recebidos)
            jg.falar("hi")
            jg.receber(3)
            txt = b"".join(x for _, x in jg.recebidos[antes:])
            etapa("NPC %s responde ao toque (hi) com opcoes" % npc, trecho in txt and b"{" in txt,
                  trecho=txt[txt.find(b"{") - 40:txt.find(b"{") + 40].decode("latin-1", "replace") if b"{" in txt else None)
            if npc != "Guia Lia":
                jg.falarNpc("bye")
                jg.receber(1)
        antes = len(jg.recebidos)
        jg.falarNpc("iniciante")
        jg.receber(2)
        jg.falarNpc("rotworm")
        jg.receber(3)
        respostas = b"".join(x for _, x in jg.recebidos[antes:])
        antes = len(jg.recebidos)
        jg.falar("/pos")
        jg.receber(2)
        pos = b"".join(x for _, x in jg.recebidos[antes:])
        i = pos.find(b"posi")
        etapa("Guia Lia leva para a hunt (rotworm)", b"979, 1217, 8" in pos,
              posicao=pos[i:i + 50].decode("latin-1", "replace") if i >= 0 else None,
              guia=respostas[respostas.find(b"Hunts"):respostas.find(b"Hunts") + 60].decode("latin-1", "replace") if b"Hunts" in respostas else None)
        # nome em cima do teleporte de volta (aparece a cada 3,5 s para quem esta perto)
        antes = len(jg.recebidos)
        jg.receber(5)
        txt = b"".join(x for _, x in jg.recebidos[antes:])
        etapa("teleporte de volta da hunt tem nome (Templo)", b"Templo" in txt)
        # da hunt de volta ao templo com !templo
        antes = len(jg.recebidos)
        jg.falar("!templo")
        jg.receber(3)
        txt = b"".join(x for _, x in jg.recebidos[antes:])
        etapa("!templo volta da hunt para o templo", b"[Templo] Voce voltou" in txt,
              resposta=txt[txt.find(b"[Templo]"):txt.find(b"[Templo]") + 60].decode("latin-1", "replace") if b"[Templo]" in txt else None)
        jg.falar("/t")
        jg.receber(2)
        # Mestre das Classes: evolucao de classe por 100.000 gold (4 niveis, ataque e defesa ate 10x)
        def conversa(fala, espera=3, npc=True):
            antes = len(jg.recebidos)
            (jg.falarNpc if npc else jg.falar)(fala)
            jg.receber(espera)
            return b"".join(x for _, x in jg.recebidos[antes:])
        jg.falar("/goto Mestre das Classes")
        jg.receber(3)
        txt = conversa("hi", npc=False)
        etapa("Mestre das Classes responde com opcoes", b"evoluo sua classe" in txt and b"{evoluir}" in txt)
        txt = conversa("niveis")
        etapa("Mestre das Classes explica os 4 niveis", b"nivel 4 = 10x" in txt)
        txt = conversa("evoluir")
        etapa("Mestre das Classes oferece a Evolucao I", b"Evolucao I (ataque e defesa 2x)" in txt)
        txt = conversa("sim")
        if b"precisa de" in txt and b"gold" in txt:  # sem dinheiro: mochila + 10 crystal coins e tenta de novo
            jg.falar("/i 1988")  # backpack (as moedas caem no chao se nao houver espaco)
            jg.receber(2)
            jg.falar("/i 2160, 10")
            jg.receber(2)
            conversa("evoluir")
            txt = conversa("sim")
        etapa("compra a Evolucao I por 100.000 gold", b"Agora voce tem a Evolucao I" in txt,
              resposta=txt[txt.find(b"Mestre"):txt.find(b"Mestre") + 80].decode("latin-1", "replace") if b"Mestre" in txt else None)
        jg.falarNpc("bye")
        jg.receber(1)
        txt = conversa("!evolucao", npc=False)
        etapa("!evolucao mostra o nivel e o brilho da arma", b"[Evolucao]" in txt and b"ataque contra monstros e defesa 2x" in txt and b"brilho verde" in txt)
        txt = conversa("!classicas", npc=False)
        etapa("guia confirma portais e baus das tres salas", all(nome in txt for nome in
              (b"Demon Helmet", b"Annihilator", b"Pits of Inferno")) and b"Sala indisponivel" not in txt)
        # Armaduras novas: o NPC do Arsenal lista e vende (level 200 nao alcanca o level 600 exigido)
        jg.falar("/goto Arsenal Ascensao")
        jg.receber(3)
        conversa("hi", npc=False)
        txt = conversa("armaduras")
        etapa("Arsenal Ascensao lista as armaduras novas", all(chave in txt for chave in (b"{brasas}", b"{vazio}", b"{cinzas}", b"{soberano}", b"{infinito}")),
              resposta=txt[txt.find(b"Conjuntos"):txt.find(b"Conjuntos") + 90].decode("latin-1", "replace") if b"Conjuntos" in txt else None)
        txt = conversa("brasas")
        etapa("Arsenal Ascensao mostra o conjunto das Brasas", b"Armadura das Brasas (armadura 26)" in txt)
        txt = conversa("sim")
        etapa("compra do conjunto exige level 600", b"precisa de level 600" in txt,
              resposta=txt[txt.find(b"Arsenal"):txt.find(b"Arsenal") + 90].decode("latin-1", "replace") if b"Arsenal" in txt else None)
        txt = conversa("armas")
        conversa("espada")
        conversa("patamar 1")
        txt = conversa("sim")
        etapa("loja de armas do Arsenal responde (sem 'indisponivel')", b"indisponivel" not in txt and (b"Precisa de" in txt or b"entregue" in txt),
              resposta=txt[txt.find(b"Arsenal"):txt.find(b"Arsenal") + 90].decode("latin-1", "replace") if b"Arsenal" in txt else None)
        jg.falarNpc("bye")
        jg.receber(1)
        # o item novo existe no servidor e chega ao cliente com o id novo (11704): cria e abre a mochila
        antes = len(jg.recebidos)
        jg.falar("/i 12661")
        jg.receber(3)
        # usar a mochila (slot 3; backpack 1988 = 2854 no cliente) abre o conteudo com os ids do cliente
        jg.c.enviar(b"\x82" + struct.pack("<HHBHBB", 0xFFFF, 3, 0, 2854, 0, 0))
        jg.receber(3)
        bruto = b"".join(x for _, x in jg.recebidos[antes:])
        etapa("armadura nova (12661) criada e enviada com o desenho novo (11704)", struct.pack("<H", 11704) in bruto
              and b"There is no item" not in bruto,
              erro="sem o item" if b"There is no item" in bruto else None)
        jg.falar("/t")
        jg.receber(2)

    jg.receber(2)
    jg.sair()
    etapa("sair do jogo", True)
    if gm:
        time.sleep(2)
        testar_quadro(destino, p["porta"], conta, senha, p["nome"], etapa)
    return r


def opcodes_81(pacotes):
    """Mensagens do quadro de vendas (opcode estendido 81) dentro dos pacotes recebidos."""
    achados = []
    for d in pacotes:
        i = 0
        while True:
            i = d.find(b"\x32\x51", i)
            if i < 0 or i + 4 > len(d):
                break
            (n,) = struct.unpack_from("<H", d, i + 2)
            s = d[i + 4:i + 4 + n]
            if len(s) == n and (s.startswith((b"quadro|", b"mapa|", b"espera|")) or s in (b"vendido", b"expirou", b"erro")):
                achados.append(s.decode("latin-1"))
                i += 4 + n
            else:
                i += 1
    return achados


def testar_quadro(host, porta, conta, senha, nome, etapa):
    """Quadro de vendas como o OTClient: abre a mochila, confere o mapa (iguais) e vende."""
    try:
        jg = Jogo(host, porta, conta, senha, nome, gm=True, sistema=OS_OTCLIENT)
        # com o OTClient o servidor pode mandar antes o aviso 0x32 0x00 (4 bytes) no mesmo pacote
        sem_aviso = lambda d: d[4:] if d and d[:2] == b"\x32\x00" else d  # noqa: E731
        _, d = jg.esperar(lambda d: d and sem_aviso(d)[:1] in (b"\x0a", b"\x14", b"\x16"), 30)
        d = sem_aviso(d) if d else d
    except Exception as e:  # noqa: BLE001
        etapa("quadro de vendas: entrar como OTClient", False, erro=repr(e))
        return
    if not (d and d[0] == 0x0A):
        etapa("quadro de vendas: entrar como OTClient", False, erro=erro_de(d))
        return
    jg.receber(3)
    # mochila primeiro; as espadas enchem as maos e as demais vao para a mochila
    for cmd in ("/i 1988", "/i 2376", "/i 2376", "/i 2376", "/i 2376"):
        jg.falar(cmd)
        jg.receber(1.5)

    def pedir(s, espera=3):
        antes = len(jg.recebidos)
        jg.opcode(81, s)
        jg.receber(espera)
        return opcodes_81([x for _, x in jg.recebidos[antes:] if x]), b"".join(x for _, x in jg.recebidos[antes:] if x)

    r, _ = pedir("abrir:mochila")
    quadro = next((x for x in r if x.startswith("quadro|")), None)
    mapa = next((x for x in r if x.startswith("mapa|")), None)
    etapa("quadro de vendas abre a mochila (lista + mapa)", bool(quadro and mapa),
          quadro=(quadro or "")[:90], mapa=(mapa or "")[:120])
    if not (quadro and mapa):
        jg.sair()
        return
    token = quadro.split("|")[1]
    entradas = [e.split(",") for e in mapa.split("|", 3)[3].split(";") if e]
    grupos = {}
    for i, (_, g, tipo) in enumerate(entradas, 1):
        if tipo == "0":
            grupos.setdefault(g, []).append(i)
    iguais = max(grupos.values(), key=len, default=[])
    etapa("mapa agrupa as pecas iguais (swords)", len(iguais) >= 2, itens=len(entradas), grupos=len(grupos))
    if len(iguais) >= 2:
        r, txt = pedir("vender:%s:%s" % (token, ",".join(map(str, iguais))))
        etapa("quadro vende todas as pecas iguais marcadas", "vendido" in r and b"vendido(s) por" in txt, resposta=r,
              mensagem=txt[txt.find(b"[Quadro"):txt.find(b"[Quadro") + 80].decode("latin-1", "replace") if b"[Quadro" in txt else None)
        r, _ = pedir("abrir:mochila")
        q2 = next((x for x in r if x.startswith("quadro|")), None)
        if q2:
            r, _ = pedir("vender:%s:1" % q2.split("|")[1])
            etapa("intervalo de 10 s entre vendas mantem a selecao", any(x.startswith("espera|") for x in r), resposta=r)
    jg.sair()
    etapa("quadro de vendas: sair", True)


if __name__ == "__main__":
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    saida = None
    if "--saida" in sys.argv:
        saida = sys.argv[sys.argv.index("--saida") + 1]
        args.remove(saida)
    res = testar(args[0], args[1], args[2], gm="--gm" in sys.argv, clonar="--sem-clonar" not in sys.argv)
    if saida:
        with open(saida, "w") as f:
            json.dump(res, f, ensure_ascii=False, indent=1)
    sys.exit(0 if res["ok"] else 1)
