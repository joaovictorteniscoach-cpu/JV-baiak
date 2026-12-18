-- ============================================================================
-- JV Baiak - BOTS DE TESTE (personagens que upam sozinhos para medir o jogo)
--  So vale para personagens marcados pelo instalador (storage 79900 = 1, gravada
--  direto no banco; nenhum jogador consegue se marcar). O programa jv_bots_cliente.py
--  na VPS mantem a conexao; aqui no servidor fica o "cerebro":
--    * escolhe a hunt pelo level (as mesmas da Guia Lia; depois as de Ascensao);
--    * procura o monstro mais perto, ataca e segue (magos e paladinos mantem distancia);
--    * usa a cura, as pocoes e as magias automaticas que qualquer jogador usa;
--    * compra com o proprio gold pocoes, mochila, espada (knight) e armas do Arsenal;
--    * nao luta com jogadores (instalar.sh bloqueia o PvP de/para bots no onTargetCombat);
--    * vida baixa: volta ao templo (como o !templo) e descansa;
--    * a cada 5 min vende o loot comum (como o "Vender tudo" do quadro) e grava o progresso;
--    * compra a proxima evolucao quando tem level e gold (mesmas regras do Mestre das Classes).
--  O progresso fica na tabela jv_bots_historico e aparece no site em /bots.
-- ============================================================================
JV_BOTS = JV_BOTS or {estado = {}}
local B = JV_BOTS
local P = dofile('data/lib/jv_progressao.lua')
B.MARCA, B.MORTES, B.ABATES = 79900, 79901, 79902
local VENDER_S, GRAVAR_S, HUNT_S, SUPRIR_S = 300, 300, 60, 20

-- As mesmas hunts da Guia Lia (npc/scripts/jv_guia.lua), em ordem de level (o teste confere).
B.HUNTS = {
	{nome = 'Rotworm', level = 8, pos = {979, 1217, 8}},
	{nome = 'Swamp Troll', level = 8, pos = {1064, 1188, 7}},
	{nome = 'Minotaur', level = 15, pos = {1562, 1636, 7}},
	{nome = 'Cyclops', level = 30, pos = {1678, 1369, 4}},
	{nome = 'Orc Berserker', level = 30, pos = {1030, 1755, 7}},
	{nome = 'Mummy', level = 30, pos = {1924, 1688, 7}},
	{nome = 'Pirata', level = 40, pos = {1970, 1875, 7}},
	{nome = 'Dragon', level = 80, pos = {1790, 1379, 5}},
	{nome = 'Bog Raider', level = 100, pos = {538, 1216, 8}},
	{nome = 'Ancient Scarab', level = 150, pos = {507, 1959, 7}},
	{nome = 'Dragon Lord', level = 200, pos = {403, 1598, 7}},
	{nome = 'Hydra', level = 200, pos = {220, 1702, 6}},
	{nome = 'Frost Dragon', level = 200, pos = {58, 1823, 7}},
	{nome = 'Wyvern', level = 200, pos = {1152, 331, 7}},
	{nome = 'Warlock', level = 250, pos = {1022, 809, 7}},
	{nome = 'Medusa', level = 250, pos = {190, 1815, 7}},
	{nome = 'Nightmare', level = 250, pos = {1713, 1461, 5}},
	{nome = 'Demon', level = 400, pos = {69, 1585, 7}},
	{nome = 'Grim Reaper', level = 400, pos = {49, 1920, 7}},
	{nome = 'Destroyer', level = 400, pos = {1051, 258, 6}},
	{nome = 'Hellhound', level = 500, pos = {1148, 260, 7}},
	{nome = 'Juggernaut', level = 600, pos = {1153, 384, 7}},
}
-- Itens que o bot nunca vende (kit inicial, comida e ferramentas).
local GUARDAR = {[2789] = true, [7618] = true, [7620] = true, [2554] = true, [2120] = true, [2173] = true, [1988] = true, [1987] = true}

local function agora() return os.time() end
local function posicao(t) return Position(t[1], t[2], t[3]) end
local function distancia(a, b) return math.max(math.abs(a.x - b.x), math.abs(a.y - b.y)) end

function B.eh(player)
	return player and player:isPlayer() and player:getStorageValue(B.MARCA) == 1
end

local function classe(player) return player:getVocation():getClientId() end
local function evolucao(player) return math.max(0, math.min(#P.levels, player:getStorageValue(P.storage))) end

local function skillPrincipal(player)
	local c = classe(player)
	if c == 1 then
		return math.max(player:getSkillLevel(SKILL_SWORD), player:getSkillLevel(SKILL_AXE), player:getSkillLevel(SKILL_CLUB))
	elseif c == 2 then
		return player:getSkillLevel(SKILL_DISTANCE)
	end
	return player:getMagicLevel()
end

-- Historico no banco (lido pelo site em /bots).
function B.gravar(player, evento)
	local s = B.estado[player:getId()] or {}
	local sql = string.format(
		"INSERT INTO `jv_bots_historico` (`quando`,`nome`,`level`,`experiencia`,`evolucao`,`banco`,`mortes`,`abates`,`hunt`,`skill`,`maglevel`,`evento`)"
		.. " VALUES (%d,%s,%d,%d,%d,%d,%d,%d,%s,%d,%d,%s)",
		agora(), db.escapeString(player:getName()), player:getLevel(), player:getExperience(), evolucao(player),
		player:getBankBalance(), math.max(0, player:getStorageValue(B.MORTES)), math.max(0, player:getStorageValue(B.ABATES)),
		db.escapeString(s.hunt and s.hunt.nome or 'Templo'), skillPrincipal(player), player:getMagicLevel(), db.escapeString(evento or ''))
	db.query(sql)
end

-- Hunt mais forte permitida, com folga de 25% no level e menos se morreu ali recentemente.
function B.escolherHunt(player, s)
	local lv, evo = player:getLevel(), evolucao(player)
	local melhor
	for _, h in ipairs(B.HUNTS) do
		local exigido = math.max(h.level * 1.25, s.penalidade[h.nome] or 0)
		if lv >= exigido then melhor = h end
	end
	if JV_ASCENSAO and JV_ASCENSAO.entrar then
		for i, h in ipairs(P.hunts or {}) do
			local exigido = math.max(h.level * 1.25, s.penalidade[h.nome] or 0)
			if not h.dupla and lv >= exigido and evo >= (h.evo or 0) then melhor = {nome = h.nome, level = h.level, asc = i} end
		end
	end
	return melhor or B.HUNTS[1]
end

local function templo(player)
	local town = player:getTown()
	return town and town:getTemplePosition()
end

local function pisoLivre(pos)
	local t = Tile(pos)
	return t and t:getGround() and not t:hasFlag(TILESTATE_BLOCKSOLID) and not t:hasFlag(TILESTATE_BLOCKPATH)
		and not t:hasFlag(TILESTATE_PROTECTIONZONE) and not t:getHouse() and not t:getTopCreature()
end

function B.ir(player, s, h)
	s.alvo, s.semMonstro = nil, agora()
	player:setTarget(nil)
	player:setFollowCreature(nil)
	if h.asc then
		local t = templo(player)
		if t then player:teleportTo(t) end
		if not JV_ASCENSAO.entrar(player, h.asc) then
			-- entrada ocupada ou requisito novo: tenta de novo daqui a 100 levels
			s.penalidade[h.nome] = player:getLevel() + 100
			s.hunt, s.proxHunt = nil, agora()
			return
		end
	else
		player:teleportTo(posicao(h.pos))
	end
	player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
	s.centro = player:getPosition()
	s.hunt = h
end

-- Sem monstros por perto: pula para outro piso livre da hunt (ate 10 quadrados do centro).
function B.vagar(player, s)
	local c = s.centro or player:getPosition()
	for _ = 1, 25 do
		local p = Position(c.x + math.random(-10, 10), c.y + math.random(-10, 10), c.z)
		if pisoLivre(p) then
			player:setFollowCreature(nil)
			player:teleportTo(p)
			p:sendMagicEffect(CONST_ME_TELEPORT)
			return true
		end
	end
	return false
end

function B.monstroMaisPerto(player, s)
	local pos, melhor, dist = player:getPosition(), nil, 99
	for _, c in ipairs(Game.getSpectators(pos, false, false, 7, 7, 5, 5)) do
		if c:isMonster() and not c:getMaster() and c:getHealth() > 0 and (s.ignorar[c:getId()] or 0) < agora() then
			local d = distancia(pos, c:getPosition())
			if d < dist then melhor, dist = c, d end
		end
	end
	return melhor, dist
end

-- Paladino: repoe as throwing stars na mao (o jogador compraria no NPC).
function B.municao(player)
	if classe(player) ~= 2 then return end
	for _, slot in ipairs({CONST_SLOT_LEFT, CONST_SLOT_RIGHT}) do
		local item = player:getSlotItem(slot)
		if item and item:getId() == 2399 then
			if item:getCount() < 50 then item:transform(2399, 100) end
			return
		end
	end
	for _, slot in ipairs({CONST_SLOT_LEFT, CONST_SLOT_RIGHT}) do
		if not player:getSlotItem(slot) then player:addItem(2399, 100, false, 1, slot);return end
	end
end

-- ---------------------------------------------------------------------------
-- Suprimentos: o bot compra com o proprio gold (banco) o que um jogador compraria
-- nos NPCs: mochila, pocoes da vocacao/level, espada do knight e, quando liberadas,
-- as armas do Arsenal (mesmos precos, levels e evolucoes da Loja do Arsenal).
-- Sem isso o knight ficava sem pocao, voltava ao templo antes de matar e travava.
-- ---------------------------------------------------------------------------
local ARSENAL = (function()
	local ok, c = pcall(dofile, 'data/lib/jv_arsenal.lua')
	return ok and type(c) == 'table' and c or nil
end)()
B.POCOES = {
	vida = {
		{id = 8473, preco = 310, classes = {[1] = true}, level = 130},
		{id = 7591, preco = 190, classes = {[1] = true}, level = 80},
		{id = 8472, preco = 190, classes = {[2] = true}, level = 80},
		{id = 7588, preco = 100, classes = {[1] = true, [2] = true}, level = 50},
		{id = 7618, preco = 45},
	},
	mana = {
		{id = 7590, preco = 120, classes = {[3] = true, [4] = true}, level = 80},
		{id = 7589, preco = 80, classes = {[2] = true, [3] = true, [4] = true}, level = 50},
		{id = 7620, preco = 50},
	},
}
-- Quantas pocoes o bot leva (repoe quando cai abaixo de 30%): knight gasta vida, magos mana.
B.ESTOQUE = {[1] = {vida = 200, mana = 50}, [2] = {vida = 150, mana = 100}, [3] = {vida = 20, mana = 250}, [4] = {vida = 20, mana = 250}}
B.ESPADAS = {{id = 2400, level = 80, preco = 30000}, {id = 7449, level = 0, preco = 1000}}
B.CHAVE_ARSENAL = {[1] = 'espada', [3] = 'cetro', [4] = 'bastao'} -- paladino segue com as throwing stars

-- Paga com o gold da mochila e do banco (igual ao NPC). false se nao tiver o bastante.
local function pagar(player, valor)
	if valor <= 0 then return true end
	local banco, bolsa = player:getBankBalance(), player:getMoney()
	if banco + bolsa < valor then return false end
	local daBolsa = math.min(bolsa, valor)
	if daBolsa > 0 and not player:removeMoney(daBolsa) then return false end
	if valor > daBolsa then player:setBankBalance(banco - (valor - daBolsa)) end
	return true
end
B.pagar = pagar
local function gold(player) return player:getBankBalance() + player:getMoney() end

function B.mochila(player)
	if player:getSlotItem(CONST_SLOT_BACKPACK) or gold(player) < 20 then return false end
	if player:addItem(1988, 1, false, 1, CONST_SLOT_BACKPACK) then pagar(player, 20); return true end
	return false
end

function B.melhorPocao(player, tipo)
	local c, lv = classe(player), player:getLevel()
	for _, p in ipairs(B.POCOES[tipo]) do
		if (not p.classes or p.classes[c]) and lv >= (p.level or 0) then return p end
	end
end

function B.pocoes(player)
	local estoque = B.ESTOQUE[classe(player)]
	if not estoque or not player:getSlotItem(CONST_SLOT_BACKPACK) then return 0 end
	local gasto = 0
	for _, tipo in ipairs({'vida', 'mana'}) do
		local p, alvo = B.melhorPocao(player, tipo), estoque[tipo]
		local tem = p and player:getItemCount(p.id) or 0
		if p and tem < alvo * 0.3 then
			local falta = math.min(alvo - tem, math.floor(gold(player) / p.preco))
			if falta > 0 then
				player:addItem(p.id, falta, false)
				local comprou = math.max(0, player:getItemCount(p.id) - tem)
				if comprou > 0 and pagar(player, comprou * p.preco) then gasto = gasto + comprou * p.preco end
			end
		end
	end
	return gasto
end

local function armaNaMao(player)
	for _, slot in ipairs({CONST_SLOT_LEFT, CONST_SLOT_RIGHT}) do
		local item = player:getSlotItem(slot)
		if item then
			local t = item:getType():getWeaponType()
			if t ~= WEAPON_NONE and t ~= WEAPON_SHIELD and t ~= WEAPON_AMMO then return item, slot end
		end
	end
end

local function maoLivre(player)
	for _, slot in ipairs({CONST_SLOT_LEFT, CONST_SLOT_RIGHT}) do
		if not player:getSlotItem(slot) then return slot end
	end
end

-- Troca a arma da mao pela nova (a antiga e "vendida" de volta ao NPC: some).
local function trocarArma(player, novo, atual, slot)
	if atual then atual:remove() end
	slot = slot or maoLivre(player)
	if not slot or player:addItemEx(novo, false, slot) ~= RETURNVALUE_NOERROR then
		novo:remove()
		return false
	end
	return true
end

-- Maior patamar do Arsenal liberado pelo level e pela evolucao.
function B.patamarArsenal(player)
	if not ARSENAL then return 0 end
	local lv, evo, n = player:getLevel(), evolucao(player), 0
	for i = 1, #ARSENAL.levels do
		if lv >= ARSENAL.levels[i] and evo >= (ARSENAL.evolucoes[i] or 99) then n = i end
	end
	return n
end

function B.arma(player)
	local c = classe(player)
	local atual, slot = armaNaMao(player)
	local A, chave = JV_ARSENAL, B.CHAVE_ARSENAL[c]
	local nAtual = 0
	if atual and A and A.identificar then
		local f, n = A.identificar(atual)
		if f then nAtual = n end
	end
	if chave and A and A.criar and ARSENAL then
		local n = B.patamarArsenal(player)
		local preco = ARSENAL.precosLoja and ARSENAL.precosLoja[n]
		if n > nAtual and preco and gold(player) >= preco then
			local novo = A.criar(chave, n)
			if novo then
				local nome = novo:getName()
				if trocarArma(player, novo, atual, slot) and pagar(player, preco) then
					B.gravar(player, 'Comprou ' .. nome .. ' (Arsenal ' .. n .. ')')
					print(string.format('[Bots] %s comprou %s (Arsenal %d) no level %d.', player:getName(), nome, n, player:getLevel()))
					return true
				end
				return false
			end
		end
	end
	if c ~= 1 or nAtual > 0 then return false end
	-- Knight sem arma do Arsenal: a melhor espada comum do level.
	for _, e in ipairs(B.ESPADAS) do
		if player:getLevel() >= e.level then
			if atual and atual:getId() == e.id then return false end
			if gold(player) < e.preco then return false end
			local novo = Game.createItem(e.id, 1)
			if novo and trocarArma(player, novo, atual, slot) then pagar(player, e.preco); return true end
			return false
		end
	end
	return false
end

function B.suprir(player)
	B.mochila(player)
	B.municao(player)
	B.pocoes(player)
	B.arma(player)
end

local FERRAMENTA = {[2120] = true, [2553] = true, [2554] = true, [2420] = true, [2550] = true, [2580] = true, [5710] = true}
local function vendavel(item)
	if GUARDAR[item:getId()] or FERRAMENTA[item:getId()] then return false end
	for _, k in ipairs({'jvAscensaoTier', 'jvPlus', 'jvarmaid', 'jvLootRaro', 'jvAscensaoPoder'}) do
		if item:getCustomAttribute(k) ~= nil then return false end
	end
	local tipo = item:getType()
	local runa = false
	pcall(function() runa = tipo:isRune() end)
	local nome = tipo:getName():lower()
	return not runa and not nome:find('potion', 1, true)
end

-- Vende o loot comum da mochila (moedas vao para o banco). Mesmos precos do quadro de vendas.
function B.vender(player)
	if not JV_HUNT or not JV_HUNT.precoVenda then return 0 end
	local mochila = player:getSlotItem(CONST_SLOT_BACKPACK)
	if not mochila or not mochila:isContainer() then return 0 end
	local total, cache, remover = 0, {mercado = {}}, {}
	local function percorrer(c, prof)
		for i = c:getSize() - 1, 0, -1 do
			local item = c:getItem(i)
			if item then
				if item:isContainer() and prof < 6 then
					percorrer(item, prof + 1)
				elseif not item:isContainer() and vendavel(item) then
					local valor = JV_HUNT.precoVenda(item, cache)
					if valor and valor > 0 then total = total + valor; remover[#remover + 1] = item end
				end
			end
		end
	end
	percorrer(mochila, 0)
	for _, item in ipairs(remover) do item:remove() end
	if total > 0 then player:setBankBalance(player:getBankBalance() + total) end
	return total
end

-- Proxima evolucao, com as mesmas regras do Mestre das Classes (level e gold da mochila + banco).
function B.evoluir(player)
	local n = evolucao(player)
	local alvo = n + 1
	if alvo > #P.levels or player:getLevel() < P.levels[alvo] then return false end
	if not pagar(player, P.precos[alvo]) then return false end
	player:setStorageValue(P.storage, alvo)
	if JV_EVOLUCAO and JV_EVOLUCAO.aplicar then JV_EVOLUCAO.aplicar(player) end
	player:getPosition():sendMagicEffect(CONST_ME_FIREWORK_YELLOW)
	B.gravar(player, 'Comprou a Evolucao ' .. alvo)
	print(string.format('[Bots] %s comprou a Evolucao %d no level %d.', player:getName(), alvo, player:getLevel()))
	return true
end

function B.pensar(player)
	local cid, t = player:getId(), agora()
	local s = B.estado[cid]
	if not s then return end
	-- Vida baixa: volta ao templo (como o !templo) e descansa ate 90%.
	if s.descanso then
		if player:getHealth() >= player:getMaxHealth() * 0.9 or t > s.descanso then s.descanso = nil else return end
	elseif player:getHealth() < player:getMaxHealth() * 0.25 then
		local tp = templo(player)
		if tp then
			player:setTarget(nil); player:setFollowCreature(nil)
			player:teleportTo(tp); tp:sendMagicEffect(CONST_ME_TELEPORT)
			s.descanso, s.hunt = t + 60, nil
			return
		end
	end
	if t >= s.proxVenda then s.proxVenda = t + VENDER_S; B.vender(player) end
	if t >= s.proxSuprir then s.proxSuprir = t + SUPRIR_S; B.suprir(player) end
	if t >= s.proxGravar then
		s.proxGravar = t + GRAVAR_S
		pcall(function() player:feed(1200) end)
		B.evoluir(player)
		player:save()
		B.gravar(player)
	end
	if not s.hunt or t >= s.proxHunt then
		s.proxHunt = t + HUNT_S
		local h = B.escolherHunt(player, s)
		if not s.hunt or s.hunt.nome ~= h.nome then B.ir(player, s, h); return end
	end
	-- Longe da hunt (escada, buraco, empurrao): volta ao comeco dela.
	local pos = player:getPosition()
	if s.centro and (pos.z ~= s.centro.z or distancia(pos, s.centro) > 40) then B.ir(player, s, s.hunt); return end
	local alvo = player:getTarget()
	if alvo and alvo:isMonster() and alvo:getHealth() > 0 then
		local vida = alvo:getHealth()
		if s.alvo ~= alvo:getId() then s.alvo, s.vidaAlvo, s.progresso = alvo:getId(), vida, t end
		if vida < s.vidaAlvo then s.vidaAlvo, s.progresso = vida, t end
		if t - s.progresso > 12 then
			-- nao consegue acertar (parede, outro andar, preso): procura outro
			s.ignorar[alvo:getId()] = t + 60
			player:setTarget(nil); player:setFollowCreature(nil); s.alvo = nil
			return
		end
		if classe(player) ~= 1 then
			-- magos e paladinos chegam perto o bastante e param
			if distancia(pos, alvo:getPosition()) > 3 then player:setFollowCreature(alvo) else player:setFollowCreature(nil) end
		end
		s.semMonstro = nil
		return
	end
	local m = B.monstroMaisPerto(player, s)
	if m then
		player:setTarget(m)
		if classe(player) == 1 or distancia(pos, m:getPosition()) > 3 then player:setFollowCreature(m) end
		s.alvo, s.vidaAlvo, s.progresso, s.semMonstro = m:getId(), m:getHealth(), t, nil
		return
	end
	s.semMonstro = s.semMonstro or t
	if t - s.semMonstro >= 15 then s.semMonstro = t; B.vagar(player, s) end
end

local cerebro = GlobalEvent('JVBotsCerebro')
function cerebro.onThink(interval)
	for _, player in ipairs(Game.getPlayers()) do
		if B.eh(player) then
			local ok, erro = pcall(B.pensar, player)
			if not ok then print('[Bots] erro em ' .. player:getName() .. ': ' .. tostring(erro)) end
		end
	end
	return true
end
cerebro:interval(1000)
cerebro:register()

local entrar = CreatureEvent('JVBotsLogin')
function entrar.onLogin(player)
	if not B.eh(player) then return true end
	-- Liga o que qualquer jogador liga: magias de ataque/cura, pocoes e autoloot (dinheiro no banco).
	for _, k in ipairs({79003, 79010, 79011}) do player:setStorageValue(k, 1) end
	for k, v in pairs({[79200] = 1, [79201] = 1, [79202] = 1, [79203] = 1, [79204] = 0, [79205] = 0, [79206] = 0}) do
		player:setStorageValue(k, v)
	end
	player:registerEvent('JVBotsMorte')
	player:registerEvent('JVBotsAbate')
	local t = agora()
	local antigo = B.estado[player:getId()]
	B.estado[player:getId()] = {penalidade = antigo and antigo.penalidade or {}, ignorar = {}, mortes = antigo and antigo.mortes or {},
		proxVenda = t + VENDER_S, proxGravar = t + 30, proxSuprir = t, proxHunt = t}
	return true
end
entrar:register()

local sair = CreatureEvent('JVBotsSair')
function sair.onLogout(player)
	if B.eh(player) then pcall(B.gravar, player, 'Saiu') end
	return true
end
sair:register()

local abate = CreatureEvent('JVBotsAbate')
function abate.onKill(player, alvo)
	if alvo and alvo:isMonster() and not alvo:getMaster() then
		player:setStorageValue(B.ABATES, math.max(0, player:getStorageValue(B.ABATES)) + 1)
	end
	return true
end
abate:register()

local morte = CreatureEvent('JVBotsMorte')
function morte.onDeath(player, corpo, matador)
	-- aviso para o programa de conexao reconectar na hora
	player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, '[BOT] morreu')
	player:setStorageValue(B.MORTES, math.max(0, player:getStorageValue(B.MORTES)) + 1)
	local s = B.estado[player:getId()]
	local nomeMatador = matador and matador:getName() or 'ambiente'
	if s and s.hunt then
		-- Duas mortes na mesma hunt em 30 min: so volta la com 50 levels a mais.
		local t = agora()
		local lista = s.mortes[s.hunt.nome] or {}
		lista[#lista + 1] = t
		local recentes = 0
		for _, q in ipairs(lista) do if t - q < 1800 then recentes = recentes + 1 end end
		s.mortes[s.hunt.nome] = lista
		if recentes >= 2 then s.penalidade[s.hunt.nome] = player:getLevel() + 50 end
	end
	pcall(B.gravar, player, 'Morreu para ' .. nomeMatador .. ' em ' .. (s and s.hunt and s.hunt.nome or '?'))
	return true
end
morte:register()

local inicio = GlobalEvent('JVBotsTabela')
inicio:type('startup')
function inicio.onStartup()
	db.query([[CREATE TABLE IF NOT EXISTS `jv_bots_historico` (
		`id` INT NOT NULL AUTO_INCREMENT, `quando` INT NOT NULL, `nome` VARCHAR(255) NOT NULL,
		`level` INT NOT NULL, `experiencia` BIGINT NOT NULL, `evolucao` INT NOT NULL, `banco` BIGINT NOT NULL,
		`mortes` INT NOT NULL, `abates` INT NOT NULL, `hunt` VARCHAR(64) NOT NULL, `skill` INT NOT NULL,
		`maglevel` INT NOT NULL, `evento` VARCHAR(255) NOT NULL DEFAULT '',
		PRIMARY KEY (`id`), KEY `nome_quando` (`nome`, `quando`)) ENGINE=InnoDB DEFAULT CHARSET=utf8]])
	return true
end
inicio:register()
