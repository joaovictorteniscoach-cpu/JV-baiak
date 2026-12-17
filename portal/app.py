"""JV Baiak - portal do servidor.

Contas, personagens, quem esta online, ranking, mortes, guilds, casas,
informacoes do servidor (rates, eventos, comandos) e downloads.

Pensado para celular primeiro. Fala direto com o banco do TFS 1.3 (Baiak Thunder).
"""
from __future__ import annotations

import base64
import hashlib
import hmac
import json
import math
import os
import re
import secrets
import socket
import threading
import time
import urllib.parse
import urllib.request
from collections import defaultdict, deque
from contextlib import contextmanager

from datetime import datetime
from zoneinfo import ZoneInfo

from flask import Flask, abort, redirect, render_template, request, send_from_directory, session, url_for

import infos

NOME_SERVIDOR = os.environ.get("NOME_SERVIDOR", "JV Baiak")
ENDERECO = os.environ.get("ENDERECO_SERVIDOR", "127.0.0.1")
SERVIDOR_JOGO = os.environ.get("SERVIDOR_JOGO", "servidor")
PASTA_DOWNLOADS = os.environ.get("PASTA_DOWNLOADS", os.path.join(os.path.dirname(__file__), "downloads"))
ARQ_BASE = re.sub(r"[^A-Za-z0-9]", "", NOME_SERVIDOR)
URL_WEB = os.environ.get("URL_WEB", "")  # cliente web (modo HTTPS), se ativado
ATRAS_DE_PROXY = os.environ.get("ATRAS_DE_PROXY") == "1"
# Identidade do site: os fundadores e a familia (mude no .env se quiser)
FUNDADORES = os.environ.get("FUNDADORES", "João Victor e Henrique")
FAMILIA = os.environ.get("FAMILIA", "Carnacini Soubihe")
# "Entrar com Google": so liga se os dois valores existirem (jvbaiak google ...)
GOOGLE_ID = os.environ.get("GOOGLE_CLIENT_ID", "").strip()
GOOGLE_SEGREDO = os.environ.get("GOOGLE_CLIENT_SECRET", "").strip()
URL_SITE = os.environ.get("URL_SITE", "").rstrip("/")
GOOGLE_ATIVO = bool(GOOGLE_ID and GOOGLE_SEGREDO and URL_SITE)
CONFIG_LUA = os.environ.get("CONFIG_LUA", "/srv/config.lua")
PASTA_DATA = os.environ.get("PASTA_DATA", "/srv/data")
FUSO = ZoneInfo(infos.FUSO)
CIDADES = {1: "Thunder City", 2: "Jamila Island", 3: "Akravi", 4: "Al Arar", 5: "Bhark",
           6: "Wintermere", 7: "Shadow Wood", 8: "Premia"}
GRUPOS_VOCACAO = {"sorcerer": (1, 5), "druid": (2, 6), "paladin": (3, 7), "knight": (4, 8)}

VOCACOES = {
    0: "Sem vocacao", 1: "Sorcerer", 2: "Druid", 3: "Paladin", 4: "Knight",
    5: "Master Sorcerer", 6: "Elder Druid", 7: "Royal Paladin", 8: "Elite Knight",
}
RANKINGS = {
    "level": ("Level", "level", "experience"),
    "magia": ("Magic Level", "maglevel", "manaspent"),
    "sword": ("Sword", "skill_sword", "skill_sword_tries"),
    "axe": ("Axe", "skill_axe", "skill_axe_tries"),
    "club": ("Club", "skill_club", "skill_club_tries"),
    "distance": ("Distance", "skill_dist", "skill_dist_tries"),
    "shielding": ("Shielding", "skill_shielding", "skill_shielding_tries"),
    "fist": ("Fist", "skill_fist", "skill_fist_tries"),
}
# Personagem novo: level 8 (mesmos valores dos "samples" classicos do TFS 8.60)
NOVO_PERSONAGEM = {"level": 8, "experience": 4200, "health": 185, "healthmax": 185,
                   "mana": 35, "manamax": 35, "cap": 470, "soul": 100, "town_id": 1}
VISUAL = {0: 136, 1: 128}  # sexo 0 = feminino, 1 = masculino
MAX_PERSONAGENS = 10
PALAVRAS_PROIBIDAS = {"gm", "god", "cm", "adm", "admin", "administrador", "tutor", "owner",
                      "dono", "staff", "suporte", "support", "gamemaster", "account", "manager", "bot"}

app = Flask(__name__)
app.secret_key = os.environ.get("PORTAL_SEGREDO") or secrets.token_hex(32)
app.config.update(SESSION_COOKIE_HTTPONLY=True, SESSION_COOKIE_SAMESITE="Lax",
                  MAX_CONTENT_LENGTH=64 * 1024)
if ATRAS_DE_PROXY:
    # Atras do Caddy (HTTPS): o IP real do jogador vem no X-Forwarded-For
    from werkzeug.middleware.proxy_fix import ProxyFix

    app.wsgi_app = ProxyFix(app.wsgi_app, x_for=1, x_proto=1, x_host=1)
    app.config["SESSION_COOKIE_SECURE"] = True


# --------------------------------------------------------------------------- banco
class Banco:
    """Conexao simples por requisicao. Em producao usa PyMySQL."""

    def __init__(self, conectar, marcador="%s"):
        self._conectar = conectar
        self._marcador = marcador

    def _sql(self, sql):
        return sql if self._marcador == "%s" else sql.replace("%s", self._marcador)

    @contextmanager
    def transacao(self):
        con = self._conectar()
        try:
            cur = con.cursor()
            yield _Cursor(cur, self._sql)
            con.commit()
        except Exception:
            con.rollback()
            raise
        finally:
            con.close()

    def um(self, sql, params=()):
        with self.transacao() as c:
            return c.um(sql, params)

    def todos(self, sql, params=()):
        with self.transacao() as c:
            return c.todos(sql, params)


class _Cursor:
    def __init__(self, cur, conv):
        self._cur, self._conv = cur, conv

    def executa(self, sql, params=()):
        self._cur.execute(self._conv(sql), params)
        return self._cur.lastrowid

    def um(self, sql, params=()):
        self._cur.execute(self._conv(sql), params)
        return self._cur.fetchone()

    def todos(self, sql, params=()):
        self._cur.execute(self._conv(sql), params)
        return self._cur.fetchall()


def _conectar_mysql():
    import pymysql  # importado aqui para os testes nao precisarem dele

    return pymysql.connect(host=os.environ.get("DB_HOST", "db"), user=os.environ.get("DB_USUARIO", "jvbaiak"),
                           password=os.environ.get("DB_SENHA", ""), database=os.environ.get("DB_NOME", "jvbaiak"),
                           charset="utf8", connect_timeout=5, autocommit=False)


banco = Banco(_conectar_mysql)


# ------------------------------------------------------------------- utilidades
class LimiteDeTaxa:
    """Limita quantas contas/personagens um mesmo IP cria por janela de tempo."""

    def __init__(self, maximo, janela_s):
        self.maximo, self.janela = maximo, janela_s
        self._hist = defaultdict(deque)
        self._trava = threading.Lock()

    def _fila(self, chave):
        agora = time.monotonic()
        fila = self._hist[chave]
        while fila and agora - fila[0] >= self.janela:
            fila.popleft()
        return fila, agora

    def permite(self, chave):
        """Conta uma tentativa; False se o limite ja foi atingido."""
        with self._trava:
            fila, agora = self._fila(chave)
            if len(fila) >= self.maximo:
                return False
            fila.append(agora)
            return True

    def esgotado(self, chave):
        """So consulta, sem contar tentativa."""
        with self._trava:
            return len(self._fila(chave)[0]) >= self.maximo

    def espera(self, chave):
        """Segundos até liberar a próxima tentativa; não altera a contagem."""
        with self._trava:
            fila, agora = self._fila(chave)
            if len(fila) < self.maximo:
                return 0
            return max(1, math.ceil(self.janela - (agora - fila[0])))


def resposta_limite(template, espera, motivo, **contexto):
    minutos = math.ceil(espera / 60)
    erro = f"{motivo} Tente novamente em {minutos} min."
    return render_template(template, erro=erro, **contexto), 429, {"Retry-After": str(espera)}


limite_criacao = LimiteDeTaxa(maximo=10, janela_s=3600)  # contas/personagens criados com sucesso por IP
limite_login = LimiteDeTaxa(maximo=10, janela_s=900)  # tentativas de login erradas por IP
_status_cache = {"t": 0.0, "online": False}


def servidor_online():
    agora = time.monotonic()
    if agora - _status_cache["t"] > 15:
        try:
            with socket.create_connection((SERVIDOR_JOGO, 7171), timeout=1.5):
                _status_cache["online"] = True
        except OSError:
            _status_cache["online"] = False
        _status_cache["t"] = agora
    return _status_cache["online"]


def sha1(texto):
    return hashlib.sha1(texto.encode("utf-8")).hexdigest()


def validar_conta(nome):
    nome = (nome or "").strip().lower()
    if not re.fullmatch(r"[a-z0-9]{4,20}", nome):
        return None, "A conta deve ter de 4 a 20 letras ou numeros, sem espacos."
    if nome.startswith("jvbot"):
        return None, "Esse nome de conta e reservado. Escolha outro."
    return nome, None


def validar_senha(senha, repetida):
    senha = senha or ""
    if not re.fullmatch(r"[\x21-\x7e]{6,29}", senha):
        return "A senha deve ter de 6 a 29 caracteres, sem espacos e sem acentos."
    if senha != repetida:
        return "As senhas nao conferem."
    return None


def validar_personagem(nome):
    nome = re.sub(r"\s+", " ", (nome or "").strip())
    if not re.fullmatch(r"[A-Za-z ]{3,20}", nome):
        return None, "O nome do personagem deve ter de 3 a 20 letras (sem acentos ou numeros)."
    palavras = nome.split(" ")
    if len(palavras) > 3 or any(len(p) < 2 for p in palavras):
        return None, "Use no maximo 3 palavras, cada uma com pelo menos 2 letras."
    if any(p.lower() in PALAVRAS_PROIBIDAS for p in palavras):
        return None, "Esse nome nao e permitido."
    if re.search(r"(.)\1\1", nome.lower()):
        return None, "O nome nao pode repetir a mesma letra 3 vezes seguidas."
    return " ".join(p[:1].upper() + p[1:].lower() for p in palavras), None


def ler_escolhas(form):
    try:
        vocacao = int(form.get("vocacao", ""))
        sexo = int(form.get("sexo", ""))
    except ValueError:
        return None, None, "Escolha a vocacao e o sexo."
    if vocacao not in (1, 2, 3, 4) or sexo not in (0, 1):
        return None, None, "Escolha a vocacao e o sexo."
    return vocacao, sexo, None


def inserir_personagem(cur, conta_id, nome, vocacao, sexo):
    v = NOVO_PERSONAGEM
    cur.executa(
        "INSERT INTO players (name, account_id, group_id, vocation, sex, level, experience, health, healthmax,"
        " mana, manamax, cap, soul, town_id, looktype, lookhead, lookbody, looklegs, lookfeet, conditions)"
        " VALUES (%s, %s, 1, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, 78, 68, 58, 76, %s)",
        (nome, conta_id, vocacao, sexo, v["level"], v["experience"], v["health"], v["healthmax"],
         v["mana"], v["manamax"], v["cap"], v["soul"], v["town_id"], VISUAL[sexo], b""),
    )


def ip_cliente():
    return request.remote_addr or "?"


# ----------------------------------------------------------------- seguranca
@app.before_request
def _csrf():
    if "csrf" not in session:
        session["csrf"] = secrets.token_urlsafe(24)
    if request.method == "POST":
        enviado = request.form.get("csrf", "")
        if not hmac.compare_digest(enviado, session["csrf"]):
            abort(400)


@app.after_request
def _cabecalhos(resp):
    resp.headers["Content-Security-Policy"] = "default-src 'self'; img-src 'self' data:; style-src 'self'"
    resp.headers["X-Frame-Options"] = "DENY"
    resp.headers["X-Content-Type-Options"] = "nosniff"
    resp.headers["Referrer-Policy"] = "same-origin"
    return resp


def _iniciais(texto, separador=None):
    partes = [p for p in (re.split(separador, texto) if separador else texto.split()) if p.strip()]
    letras = [p.strip()[0].upper() for p in partes][:2]
    return (letras + ["", ""])[:2]


INICIAIS_FUNDADORES = _iniciais(FUNDADORES, r"\s+e\s+|\s*&\s*|\s*,\s*")
INICIAIS_FAMILIA = "".join(_iniciais(FAMILIA))


@app.context_processor
def _globais():
    return {"nome_servidor": NOME_SERVIDOR, "endereco": ENDERECO, "csrf": session.get("csrf", ""),
            "vocacoes": VOCACOES, "url_web": URL_WEB, "cidades": CIDADES,
            "conta_logada": session.get("conta_nome"), "pagina": request.endpoint,
            "fundadores": FUNDADORES, "familia": FAMILIA, "iniciais": INICIAIS_FUNDADORES,
            "iniciais_familia": INICIAIS_FAMILIA, "google_ativo": GOOGLE_ATIVO}


@app.template_filter("data")
def _filtro_data(ts):
    if not ts:
        return "nunca"
    return datetime.fromtimestamp(int(ts), FUSO).strftime("%d/%m/%Y %H:%M")


@app.template_filter("ha")
def _filtro_ha(ts):
    """'há 5 min', 'há 2 h', 'há 3 dias'."""
    if not ts:
        return "nunca"
    seg = max(0, int(time.time()) - int(ts))
    if seg < 60:
        return "agora"
    if seg < 3600:
        return f"há {seg // 60} min"
    if seg < 86400:
        return f"há {seg // 3600} h"
    return f"há {seg // 86400} dia{'s' if seg >= 172800 else ''}"


@app.template_filter("milhar")
def _filtro_milhar(n):
    return f"{int(n or 0):,}".replace(",", ".")


@app.template_filter("horas")
def _filtro_horas(seg):
    seg = int(seg or 0)
    return f"{seg // 3600} h {seg % 3600 // 60} min"


def consulta(sql, params=(), padrao=None, um=False):
    """Consulta que nunca derruba a pagina (banco ainda subindo, tabela vazia etc.)."""
    try:
        return banco.um(sql, params) if um else banco.todos(sql, params)
    except Exception:
        app.logger.exception("falha na consulta")
        return padrao


# --------------------------------------------------------------------- paginas
@app.get("/")
def inicio():
    online = consulta("SELECT COUNT(*) FROM players_online", um=True)
    recorde = consulta("SELECT value FROM server_config WHERE config = 'players_record'", um=True)
    top = consulta("SELECT name, level, vocation FROM players WHERE group_id < 2 ORDER BY experience DESC LIMIT 5", padrao=[])
    mortes = consulta(SQL_MORTES + " LIMIT 5", padrao=[])
    eventos = infos.proximos_eventos(infos.agenda(PASTA_DATA))
    return render_template("inicio.html", no_ar=servidor_online(), online=online[0] if online else None,
                           recorde=recorde[0] if recorde else None, top=top, mortes=mortes, eventos=eventos,
                           srv=infos.info_servidor(CONFIG_LUA))


@app.route("/criar-conta", methods=["GET", "POST"])
def criar_conta():
    if request.method == "GET":
        return render_template("criar_conta.html", erro=None, f={})
    f = request.form
    conta, erro = validar_conta(f.get("conta"))
    erro = erro or validar_senha(f.get("senha"), f.get("senha2"))
    personagem, erro_p = validar_personagem(f.get("personagem"))
    erro = erro or erro_p
    vocacao, sexo, erro_v = ler_escolhas(f)
    erro = erro or erro_v
    email = (f.get("email") or "").strip()[:255]
    if not erro and email and not re.fullmatch(r"[^@\s]+@[^@\s]+\.[^@\s]+", email):
        erro = "E-mail invalido (ou deixe em branco)."
    espera = limite_criacao.espera(ip_cliente())
    if not erro and espera:
        return resposta_limite("criar_conta.html", espera, "Muitas contas criadas pela sua conexão.", f=f)
    if not erro:
        try:
            with banco.transacao() as cur:
                if cur.um("SELECT id FROM accounts WHERE name = %s", (conta,)):
                    erro = "Essa conta ja existe. Escolha outro nome."
                elif cur.um("SELECT id FROM players WHERE name = %s", (personagem,)):
                    erro = "Ja existe um personagem com esse nome."
                else:
                    conta_id = cur.executa(
                        "INSERT INTO accounts (name, password, type, premdays, email, creation)"
                        " VALUES (%s, %s, 1, 0, %s, %s)", (conta, sha1(f.get("senha")), email, int(time.time())))
                    inserir_personagem(cur, conta_id, personagem, vocacao, sexo)
            if not erro:
                limite_criacao.permite(ip_cliente())
        except Exception:
            app.logger.exception("falha ao criar conta")
            erro = "Nao foi possivel criar a conta agora. Tente de novo em instantes."
    if erro:
        return render_template("criar_conta.html", erro=erro, f=f), 400
    return render_template("pronto.html", conta=conta, personagem=personagem)


@app.route("/novo-personagem", methods=["GET", "POST"])
def novo_personagem():
    if request.method == "GET":
        return render_template("novo_personagem.html", erro=None, f={})
    f = request.form
    conta, erro = validar_conta(f.get("conta"))
    personagem, erro_p = validar_personagem(f.get("personagem"))
    erro = erro or erro_p
    vocacao, sexo, erro_v = ler_escolhas(f)
    erro = erro or erro_v
    ip = ip_cliente()
    espera_login = limite_login.espera(ip)
    espera_criacao = limite_criacao.espera(ip)
    if not erro and espera_login:
        return resposta_limite("novo_personagem.html", espera_login, "Muitas senhas incorretas.", f=f)
    if not erro and espera_criacao:
        return resposta_limite("novo_personagem.html", espera_criacao, "Muitos personagens criados pela sua conexão.", f=f)
    if not erro:
        try:
            with banco.transacao() as cur:
                linha = cur.um("SELECT id, password FROM accounts WHERE name = %s", (conta,))
                if not linha or not hmac.compare_digest(linha[1], sha1(f.get("senha") or "")):
                    limite_login.permite(ip)
                    erro = "Conta ou senha incorretas."
                elif cur.um("SELECT COUNT(*) FROM players WHERE account_id = %s", (linha[0],))[0] >= MAX_PERSONAGENS:
                    erro = f"Cada conta pode ter no maximo {MAX_PERSONAGENS} personagens."
                elif cur.um("SELECT id FROM players WHERE name = %s", (personagem,)):
                    erro = "Ja existe um personagem com esse nome."
                else:
                    inserir_personagem(cur, linha[0], personagem, vocacao, sexo)
            if not erro:
                limite_criacao.permite(ip)
        except Exception:
            app.logger.exception("falha ao criar personagem")
            erro = "Nao foi possivel criar o personagem agora. Tente de novo em instantes."
    if erro:
        return render_template("novo_personagem.html", erro=erro, f=f), 400
    return render_template("pronto.html", conta=conta, personagem=personagem)


@app.get("/ranking")
def ranking():
    tipo = request.args.get("tipo", "level")
    if tipo not in RANKINGS:
        tipo = "level"
    voc = request.args.get("voc", "")
    if voc not in GRUPOS_VOCACAO:
        voc = ""
    titulo, coluna, desempate = RANKINGS[tipo]
    # coluna vem de uma lista fixa (RANKINGS), nunca do usuario
    sql = f"SELECT name, vocation, level, {coluna} FROM players WHERE group_id < 2"
    params = ()
    if voc:
        sql += " AND vocation IN (%s, %s)"
        params = GRUPOS_VOCACAO[voc]
    linhas = consulta(sql + f" ORDER BY {coluna} DESC, {desempate} DESC LIMIT 50", params, padrao=[])
    return render_template("ranking.html", linhas=linhas, tipo=tipo, titulo=titulo, rankings=RANKINGS,
                           voc=voc, grupos=GRUPOS_VOCACAO)


SQL_MORTES = ("SELECT p.name, d.time, d.level, d.killed_by, d.is_player, d.mostdamage_by, "
              "d.mostdamage_is_player, d.unjustified FROM player_deaths d JOIN players p ON p.id = d.player_id "
              "ORDER BY d.time DESC")


@app.get("/online")
def online():
    jogadores = consulta("SELECT p.name, p.level, p.vocation FROM players p "
                         "JOIN players_online o ON o.player_id = p.id ORDER BY p.level DESC", padrao=[])
    recorde = consulta("SELECT value FROM server_config WHERE config = 'players_record'", um=True)
    return render_template("online.html", jogadores=jogadores, recorde=recorde[0] if recorde else None,
                           no_ar=servidor_online())


@app.get("/personagem")
def personagem():
    nome = re.sub(r"\s+", " ", (request.args.get("nome") or "").strip())[:30]
    if not nome:
        return render_template("personagem.html", p=None, nome="", sugestoes=[])
    p = consulta("SELECT id, name, level, vocation, maglevel, skill_fist, skill_club, skill_sword, skill_axe, "
                 "skill_dist, skill_shielding, skill_fishing, town_id, lastlogin, sex, onlinetime, group_id "
                 "FROM players WHERE name = %s", (nome,), um=True)
    if not p:
        sugestoes = consulta("SELECT name FROM players WHERE name LIKE %s ORDER BY level DESC LIMIT 10",
                             ("%" + nome.replace("%", "").replace("_", "") + "%",), padrao=[])
        return render_template("personagem.html", p=None, nome=nome, sugestoes=sugestoes), 404
    pid = p[0]
    guild = consulta("SELECT g.id, g.name, r.name FROM guild_membership m JOIN guilds g ON g.id = m.guild_id "
                     "JOIN guild_ranks r ON r.id = m.rank_id WHERE m.player_id = %s", (pid,), um=True)
    mortes = consulta("SELECT time, level, killed_by, is_player, mostdamage_by, mostdamage_is_player, unjustified "
                      "FROM player_deaths WHERE player_id = %s ORDER BY time DESC LIMIT 10", (pid,), padrao=[])
    casa = consulta("SELECT name, town_id FROM houses WHERE owner = %s", (pid,), um=True)
    esta_online = consulta("SELECT 1 FROM players_online WHERE player_id = %s", (pid,), um=True)
    return render_template("personagem.html", p=p, nome=nome, guild=guild, mortes=mortes, casa=casa,
                           esta_online=bool(esta_online), sugestoes=[])


@app.get("/mortes")
def mortes():
    return render_template("mortes.html", mortes=consulta(SQL_MORTES + " LIMIT 50", padrao=[]))


@app.get("/guilds")
def guilds():
    lista = consulta("SELECT g.id, g.name, g.motd, g.creationdata, p.name, COUNT(m.player_id) AS membros "
                     "FROM guilds g JOIN players p ON p.id = g.ownerid "
                     "LEFT JOIN guild_membership m ON m.guild_id = g.id "
                     "GROUP BY g.id, g.name, g.motd, g.creationdata, p.name ORDER BY membros DESC, g.name",
                     padrao=[])
    return render_template("guilds.html", guilds=lista)


@app.get("/guild/<int:gid>")
def guild(gid):
    g = consulta("SELECT g.id, g.name, g.motd, g.creationdata, p.name FROM guilds g "
                 "JOIN players p ON p.id = g.ownerid WHERE g.id = %s", (gid,), um=True)
    if not g:
        abort(404)
    membros = consulta("SELECT p.name, p.level, p.vocation, r.name, m.nick, "
                       "(SELECT COUNT(*) FROM players_online o WHERE o.player_id = p.id) "
                       "FROM guild_membership m JOIN players p ON p.id = m.player_id "
                       "JOIN guild_ranks r ON r.id = m.rank_id WHERE m.guild_id = %s "
                       "ORDER BY r.level DESC, p.level DESC", (gid,), padrao=[])
    guerras = consulta("SELECT name1, name2, status, started FROM guild_wars "
                       "WHERE (guild1 = %s OR guild2 = %s) ORDER BY started DESC LIMIT 10", (gid, gid), padrao=[])
    return render_template("guild.html", g=g, membros=membros, guerras=guerras)


@app.get("/casas")
def casas():
    try:
        cidade = int(request.args.get("cidade", "0"))
    except ValueError:
        cidade = 0
    sql = ("SELECT h.name, h.town_id, h.size, h.rent, h.beds, p.name FROM houses h "
           "LEFT JOIN players p ON p.id = h.owner")
    params = ()
    if cidade:
        sql += " WHERE h.town_id = %s"
        params = (cidade,)
    lista = consulta(sql + " ORDER BY h.town_id, h.name", params, padrao=[])
    livres = sum(1 for c in lista if not c[5])
    return render_template("casas.html", casas=lista, cidade=cidade, livres=livres)


@app.get("/servidor")
def servidor():
    eventos = infos.agenda(PASTA_DATA)
    return render_template("servidor.html", srv=infos.info_servidor(CONFIG_LUA), eventos=eventos,
                           resumo_dias=infos.resumo_dias, comandos=infos.COMANDOS,
                           save=infos.horario_save(PASTA_DATA))


# ------------------------------------------------------------------ minha conta
def conta_atual():
    cid = session.get("conta_id")
    if not cid:
        return None
    return consulta("SELECT id, name, email, creation FROM accounts WHERE id = %s", (cid,), um=True)


@app.route("/conta", methods=["GET", "POST"])
def conta():
    if request.method == "POST":
        nome = (request.form.get("conta") or "").strip().lower()
        senha = request.form.get("senha") or ""
        ip = ip_cliente()
        espera = limite_login.espera(ip)
        if espera:
            return resposta_limite("login.html", espera, "Muitas senhas incorretas.", nome=nome)
        linha = consulta("SELECT id, name, password FROM accounts WHERE name = %s", (nome,), um=True)
        if not linha or not hmac.compare_digest(linha[2], sha1(senha)):
            limite_login.permite(ip)
            return render_template("login.html", erro="Conta ou senha incorretas.", nome=nome), 401
        session.clear()
        session.update(conta_id=linha[0], conta_nome=linha[1], csrf=secrets.token_urlsafe(24))
        return redirect(url_for("conta"))
    c = conta_atual()
    if not c:
        session.pop("conta_id", None)
        session.pop("conta_nome", None)
        return render_template("login.html", erro=None, nome="")
    personagens = consulta("SELECT p.name, p.level, p.vocation, p.lastlogin, "
                           "(SELECT COUNT(*) FROM players_online o WHERE o.player_id = p.id) "
                           "FROM players p WHERE p.account_id = %s ORDER BY p.level DESC", (c[0],), padrao=[])
    return render_template("conta.html", c=c, personagens=personagens, msg=request.args.get("msg"),
                           max_personagens=MAX_PERSONAGENS, erro=None, f={}, **extras_conta(c))


@app.post("/conta/sair")
def sair():
    session.clear()
    return redirect(url_for("inicio"))


@app.post("/conta/senha")
def trocar_senha():
    c = conta_atual()
    if not c:
        return redirect(url_for("conta"))
    f = request.form
    erro = None
    if not session.get("via_google"):  # entrou pelo Google: ja provou quem e
        linha = consulta("SELECT password FROM accounts WHERE id = %s", (c[0],), um=True)
        if not linha or not hmac.compare_digest(linha[0], sha1(f.get("atual") or "")):
            erro = "A senha atual está errada."
    erro = erro or validar_senha(f.get("nova"), f.get("nova2"))
    if not erro:
        try:
            with banco.transacao() as cur:
                cur.executa("UPDATE accounts SET password = %s WHERE id = %s", (sha1(f.get("nova")), c[0]))
        except Exception:
            app.logger.exception("falha ao trocar senha")
            erro = "Não foi possível trocar a senha agora."
    if not erro:
        session.pop("definir_senha", None)
    if erro:
        personagens = consulta("SELECT p.name, p.level, p.vocation, p.lastlogin, 0 FROM players p "
                               "WHERE p.account_id = %s ORDER BY p.level DESC", (c[0],), padrao=[])
        return render_template("conta.html", c=c, personagens=personagens, msg=None, erro=erro,
                               max_personagens=MAX_PERSONAGENS, f={}, **extras_conta(c)), 400
    return redirect(url_for("conta", msg="Senha alterada."))


@app.post("/conta/personagem")
def criar_personagem_logado():
    c = conta_atual()
    if not c:
        return redirect(url_for("conta"))
    f = request.form
    personagem, erro = validar_personagem(f.get("personagem"))
    vocacao, sexo, erro_v = ler_escolhas(f)
    erro = erro or erro_v
    espera = limite_criacao.espera(ip_cliente())
    if not erro and espera:
        personagens = consulta("SELECT p.name, p.level, p.vocation, p.lastlogin, 0 FROM players p "
                               "WHERE p.account_id = %s ORDER BY p.level DESC", (c[0],), padrao=[])
        return resposta_limite("conta.html", espera, "Muitos personagens criados pela sua conexão.",
                               c=c, personagens=personagens, msg=None, max_personagens=MAX_PERSONAGENS,
                               f=f, **extras_conta(c))
    if not erro:
        try:
            with banco.transacao() as cur:
                if cur.um("SELECT COUNT(*) FROM players WHERE account_id = %s", (c[0],))[0] >= MAX_PERSONAGENS:
                    erro = f"Cada conta pode ter no máximo {MAX_PERSONAGENS} personagens."
                elif cur.um("SELECT id FROM players WHERE name = %s", (personagem,)):
                    erro = "Já existe um personagem com esse nome."
                else:
                    inserir_personagem(cur, c[0], personagem, vocacao, sexo)
            if not erro:
                limite_criacao.permite(ip_cliente())
        except Exception:
            app.logger.exception("falha ao criar personagem")
            erro = "Não foi possível criar o personagem agora."
    if erro:
        personagens = consulta("SELECT p.name, p.level, p.vocation, p.lastlogin, 0 FROM players p "
                               "WHERE p.account_id = %s ORDER BY p.level DESC", (c[0],), padrao=[])
        return render_template("conta.html", c=c, personagens=personagens, msg=None, erro=erro,
                               max_personagens=MAX_PERSONAGENS, f=f, **extras_conta(c)), 400
    return redirect(url_for("conta", msg=f"Personagem {personagem} criado."))


# ------------------------------------------------------------ entrar com Google
# Fluxo "authorization code" no servidor (sem JavaScript do Google na pagina).
# A conta do jogo continua com nome + senha (o cliente 8.60 so entende isso);
# o Google serve para criar a conta, entrar no site e definir a senha do jogo.
SQL_TABELA_GOOGLE = ("CREATE TABLE IF NOT EXISTS jv_google (sub VARCHAR(64) NOT NULL PRIMARY KEY, "
                     "account_id INT NOT NULL, email VARCHAR(255) NOT NULL DEFAULT '', criado INT NOT NULL DEFAULT 0)")
_tabela_google = {"ok": False}


def tabela_google():
    if not _tabela_google["ok"]:
        with banco.transacao() as cur:
            cur.executa(SQL_TABELA_GOOGLE)
        _tabela_google["ok"] = True


def extras_conta(c):
    g = None
    if GOOGLE_ATIVO:
        try:
            tabela_google()
            g = banco.um("SELECT email FROM jv_google WHERE account_id = %s", (c[0],))
        except Exception:
            app.logger.exception("falha ao ler vinculo do Google")
    return {"google_email": g[0] if g else None, "via_google": bool(session.get("via_google")),
            "definir_senha": bool(session.get("definir_senha"))}


def _google_trocar_codigo(codigo):
    """Troca o codigo pelo id_token direto com o Google (HTTPS). Devolve os dados do usuario."""
    corpo = urllib.parse.urlencode({
        "code": codigo, "client_id": GOOGLE_ID, "client_secret": GOOGLE_SEGREDO,
        "redirect_uri": URL_SITE + "/conta/google/retorno", "grant_type": "authorization_code",
    }).encode()
    req = urllib.request.Request("https://oauth2.googleapis.com/token", data=corpo,
                                 headers={"Content-Type": "application/x-www-form-urlencoded"})
    with urllib.request.urlopen(req, timeout=10) as r:
        resposta = json.loads(r.read().decode())
    return ler_id_token(resposta.get("id_token", ""))


def ler_id_token(token):
    # Recebido direto do Google por HTTPS, entao basta conferir os campos (OpenID Connect 3.1.3.7)
    partes = token.split(".")
    if len(partes) != 3:
        raise ValueError("id_token invalido")
    meio = partes[1] + "=" * (-len(partes[1]) % 4)
    return json.loads(base64.urlsafe_b64decode(meio).decode())


def validar_dados_google(dados, nonce):
    if dados.get("iss") not in ("accounts.google.com", "https://accounts.google.com"):
        return "resposta do Google com emissor estranho"
    if dados.get("aud") != GOOGLE_ID:
        return "resposta do Google para outro aplicativo"
    if int(dados.get("exp", 0)) < time.time():
        return "resposta do Google expirada"
    if not nonce or not hmac.compare_digest(str(dados.get("nonce", "")), nonce):
        return "resposta do Google nao confere"
    if not dados.get("sub") or not dados.get("email") or not dados.get("email_verified"):
        return "a conta Google precisa ter e-mail confirmado"
    return None


def nome_conta_do_email(email, existe):
    """'Joao.Victor+x@gmail.com' -> 'joaovictor' (ou joaovictor27 se ja existir)."""
    base = re.sub(r"[^a-z0-9]", "", email.split("@")[0].split("+")[0].lower())[:16] or "jogador"
    if len(base) < 4:
        base = (base + "jogador")[:8]
    nome = base
    for _ in range(50):
        if not existe(nome):
            return nome
        nome = f"{base}{secrets.randbelow(9000) + 100}"
    raise RuntimeError("nao achei nome livre")


def entrar_na_sessao(conta_id, conta_nome, **extra):
    session.clear()
    session.update(conta_id=conta_id, conta_nome=conta_nome, csrf=secrets.token_urlsafe(24), **extra)


@app.get("/conta/google")
def google_inicio():
    if not GOOGLE_ATIVO:
        return redirect(url_for("conta"))
    estado, nonce = secrets.token_urlsafe(24), secrets.token_urlsafe(24)
    session["g_estado"], session["g_nonce"] = estado, nonce
    params = {"client_id": GOOGLE_ID, "redirect_uri": URL_SITE + "/conta/google/retorno", "response_type": "code",
              "scope": "openid email profile", "state": estado, "nonce": nonce, "prompt": "select_account"}
    return redirect("https://accounts.google.com/o/oauth2/v2/auth?" + urllib.parse.urlencode(params))


@app.get("/conta/google/retorno")
def google_retorno():
    if not GOOGLE_ATIVO:
        return redirect(url_for("conta"))
    estado = session.pop("g_estado", None)
    nonce = session.pop("g_nonce", None)
    erro = None
    if request.args.get("error"):
        erro = "Você cancelou o login com o Google."
    elif not estado or not hmac.compare_digest(request.args.get("state", ""), estado):
        erro = "O login com o Google expirou. Tente de novo."
    dados = {}
    if not erro:
        try:
            dados = _google_trocar_codigo(request.args.get("code", ""))
            erro = validar_dados_google(dados, nonce)
        except Exception:
            app.logger.exception("falha no login com Google")
            erro = "Não consegui falar com o Google agora. Tente de novo em instantes."
    if erro:
        return render_template("login.html", erro=erro, nome=""), 400
    sub, email = str(dados["sub"]), str(dados["email"]).lower()[:255]
    try:
        tabela_google()
        with banco.transacao() as cur:
            ligado = cur.um("SELECT a.id, a.name FROM jv_google g JOIN accounts a ON a.id = g.account_id "
                            "WHERE g.sub = %s", (sub,))
            if ligado:
                conta_id, conta_nome, nova = ligado[0], ligado[1], False
            elif session.get("conta_id"):
                conta_id, conta_nome, nova = session["conta_id"], session.get("conta_nome"), False
                cur.executa("INSERT INTO jv_google (sub, account_id, email, criado) VALUES (%s, %s, %s, %s)",
                            (sub, conta_id, email, int(time.time())))
            else:
                espera = limite_criacao.espera(ip_cliente())
                if espera:
                    return resposta_limite("login.html", espera, "Muitas contas criadas pela sua conexão.", nome="")
                conta_nome = nome_conta_do_email(
                    email, lambda n: cur.um("SELECT id FROM accounts WHERE name = %s", (n,)) is not None)
                conta_id = cur.executa(
                    "INSERT INTO accounts (name, password, type, premdays, email, creation) VALUES (%s, %s, 1, 0, %s, %s)",
                    (conta_nome, sha1(secrets.token_urlsafe(32)), email, int(time.time())))
                cur.executa("INSERT INTO jv_google (sub, account_id, email, criado) VALUES (%s, %s, %s, %s)",
                            (sub, conta_id, email, int(time.time())))
                nova = True
    except Exception:
        app.logger.exception("falha ao salvar login com Google")
        return render_template("login.html", erro="Não foi possível entrar agora. Tente de novo.", nome=""), 500
    if nova:
        limite_criacao.permite(ip_cliente())
        entrar_na_sessao(conta_id, conta_nome, via_google=True, definir_senha=True)
        return redirect(url_for("conta", msg=f"Conta {conta_nome} criada com o Google. Agora escolha a senha do jogo."))
    ja_logado = session.get("conta_id") == conta_id and not ligado
    entrar_na_sessao(conta_id, conta_nome, via_google=True)
    return redirect(url_for("conta", msg="Google ligado à sua conta." if ja_logado else None))


@app.get("/baixar")
def baixar():
    ua = (request.headers.get("User-Agent") or "").lower()
    if "iphone" in ua or "ipad" in ua:
        aparelho = "ios"
    elif "android" in ua:
        aparelho = "android"
    else:
        aparelho = "pc"
    arquivos = {
        "android": f"{ARQ_BASE}-Android.apk",
        "windows": f"{ARQ_BASE}-Windows.zip",
    }
    disponivel = {k: os.path.isfile(os.path.join(PASTA_DOWNLOADS, v)) for k, v in arquivos.items()}
    return render_template("baixar.html", aparelho=aparelho, arquivos=arquivos, disponivel=disponivel)


@app.get("/downloads/<path:arquivo>")
def downloads(arquivo):
    if arquivo not in (f"{ARQ_BASE}-Android.apk", f"{ARQ_BASE}-Windows.zip", "SHA256SUMS.txt"):
        abort(404)
    return send_from_directory(PASTA_DOWNLOADS, arquivo, as_attachment=True, max_age=300)


# ------------------------------------------------------------- bots de teste
# Personagens marcados pelo instalador (storage 79900) que upam sozinhos; o servidor
# grava o progresso em jv_bots_historico a cada 5 minutos (data/scripts/custom/jv_bots.lua).
SQL_BOTS = ("SELECT p.name, p.vocation, p.level, p.experience, p.balance, p.maglevel, "
            "p.skill_sword, p.skill_axe, p.skill_club, p.skill_dist, "
            "IFNULL((SELECT value FROM player_storage s WHERE s.player_id = p.id AND s.`key` = 79500), 0), "
            "IFNULL((SELECT value FROM player_storage s WHERE s.player_id = p.id AND s.`key` = 79901), 0), "
            "IFNULL((SELECT value FROM player_storage s WHERE s.player_id = p.id AND s.`key` = 79902), 0), "
            "EXISTS(SELECT 1 FROM players_online o WHERE o.player_id = p.id) "
            "FROM players p JOIN player_storage b ON b.player_id = p.id AND b.`key` = 79900 AND b.value = 1 "
            "ORDER BY p.level DESC")


def dados_bots(dias=7):
    atuais = []
    for nome, voc, level, exp, banco, ml, espada, machado, clava, dist, evo, mortes, abates, online in \
            consulta(SQL_BOTS, padrao=[]) or []:
        atuais.append({"nome": nome, "vocacao": VOCACOES.get(voc, "?"), "level": level, "experiencia": exp,
                       "banco": banco, "maglevel": ml, "melee": max(espada, machado, clava), "distancia": dist,
                       "evolucao": max(0, evo), "mortes": max(0, mortes), "abates": max(0, abates), "online": bool(online)})
    desde = int(time.time()) - dias * 86400
    linhas = consulta("SELECT quando, nome, level, evolucao, banco, mortes, abates, hunt, skill, maglevel, evento "
                      "FROM jv_bots_historico WHERE quando > %s ORDER BY quando", (desde,), padrao=[]) or []
    historico = [{"quando": q, "nome": n, "level": lv, "evolucao": e, "banco": b, "mortes": m, "abates": a,
                  "hunt": h, "skill": s, "maglevel": ml, "evento": ev}
                 for q, n, lv, e, b, m, a, h, s, ml, ev in linhas]
    return {"bots": atuais, "historico": historico, "agora": int(time.time())}


def grafico_bots(historico, largura=640, altura=220):
    """Linhas de level por bot em SVG simples (sem JavaScript)."""
    series = defaultdict(list)
    for h in historico:
        series[h["nome"]].append((h["quando"], h["level"]))
    if not series:
        return None
    t0 = min(p[0][0] for p in series.values())
    t1 = max(p[-1][0] for p in series.values())
    lmax = max(max(lv for _, lv in p) for p in series.values())
    t1 = max(t1, t0 + 60)
    cores = ["#c0392b", "#2e86c1", "#8e44ad", "#27ae60", "#d68910", "#566573"]
    linhas = []
    for i, (nome, pontos) in enumerate(sorted(series.items())):
        pts = " ".join("%.1f,%.1f" % (40 + (q - t0) / (t1 - t0) * (largura - 50), altura - 20 - lv / max(lmax, 1) * (altura - 40))
                       for q, lv in pontos)
        linhas.append({"nome": nome, "cor": cores[i % len(cores)], "pontos": pts, "ultimo": pontos[-1][1]})
    horas = (t1 - t0) / 3600
    return {"largura": largura, "altura": altura, "linhas": linhas, "lmax": lmax, "horas": horas}


@app.get("/bots")
def bots():
    d = dados_bots()
    eventos = [h for h in d["historico"] if h["evento"]][-30:][::-1]
    return render_template("bots.html", bots=d["bots"], eventos=eventos, grafico=grafico_bots(d["historico"]),
                           no_ar=servidor_online())


@app.get("/bots.json")
def bots_json():
    return dados_bots()


@app.get("/saude")
def saude():
    return {"ok": True}


if __name__ == "__main__":
    app.run(host="127.0.0.1", port=8000, debug=False)
