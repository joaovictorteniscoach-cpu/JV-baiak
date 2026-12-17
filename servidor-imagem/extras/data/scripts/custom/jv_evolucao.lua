-- ============================================================================
-- JV Baiak - EVOLUCAO DE CLASSE (efeito no combate)
--  Comprada no Mestre das Classes; levels, precos, outfits e velocidades em jv_progressao.lua.
--    nivel 1 = 2x | nivel 2 = 4x | nivel 3 = 7x | nivel 4 = 10x | niveis 5 a 8 = 12x a 18x
--  * Ataque: o dano que voce (ou sua invocacao) causa em MONSTROS e multiplicado.
--    Contra jogadores o ataque continua normal.
--  * Defesa: todo dano que voce recebe (monstro ou jogador, vida e mana) e dividido.
--  !evolucao mostra o seu nivel.
--  Os monstros tem o dobro de vida (instalador: ferramentas/vida_monstros.py).
--  O evento de ataque e ligado no monstro quando um jogador o ataca
--  (data/events/scripts/creature.lua, Creature:onTargetCombat, colocado pelo instalador).
-- ============================================================================
JV_EVOLUCAO = JV_EVOLUCAO or {}
local E = JV_EVOLUCAO
local P = dofile('data/lib/jv_progressao.lua')
local STORAGE, MULT = P.storage, P.multiplicadores
E.aplicados = {}
local NOMES = {"Evolucao I", "Evolucao II", "Evolucao III", "Evolucao IV", "Evolucao V", "Evolucao VI", "Evolucao VII", "Evolucao VIII"}

function E.nivel(player)
	return math.max(0, math.min(#MULT, player:getStorageValue(STORAGE)))
end

function E.multiplicador(player)
	local n = E.nivel(player)
	return n > 0 and MULT[n] or 1
end

function E.maestria(player)
    return math.min(P.maxMaestria, math.floor(math.max(0, player:getStorageValue(P.storageAbates)) / P.abatesPorMaestria))
end

function E.nome(player)
    local c = P.classes[player:getVocation():getClientId()]
    local n = E.nivel(player)
    return c and n > 0 and c.nomes[n] or 'Sem evolucao'
end

function E.ataque(player,origin)
    if JV_ARSENAL and not JV_ARSENAL.equipamentoValido(player) then return 0 end
    local fator = 1 + E.maestria(player) * P.bonusMaestria
    -- Arcos/crossbows e wands/rods usam formulas proprias: o reforco tambem
    -- chega a essas classes; nao somar duas armas nem duplicar bonus melee.
    if player:getVocation():getClientId() ~= 1 then
        local poder = 1
        for _, slot in ipairs({CONST_SLOT_LEFT, CONST_SLOT_RIGHT}) do
            local item = player:getSlotItem(slot)
            if item then
                local novo=JV_ARSENAL and JV_ARSENAL.bonus(player,item,origin)
                poder=math.max(poder,novo or math.min(P.reforco[#P.reforco],tonumber(item:getCustomAttribute('jvAscensaoPoder')) or 1))
            end
        end
        fator = fator * poder
    end
    -- Magias ofensivas usam a melhoria da melhor arma; dano basico de wand
    -- comum tambem precisa dela. Armas de arsenal ja usam ataque real no motor.
    local melhoria=0
    for _,slot in ipairs({CONST_SLOT_LEFT,CONST_SLOT_RIGHT}) do
        local item=player:getSlotItem(slot)
        if item then
            local n=math.max(0,math.min(8,tonumber(item:getCustomAttribute('jvPlus')) or 0))
            local arma=ItemType(item:getId()):getWeaponType()
            local ehArma=arma==WEAPON_SWORD or arma==WEAPON_AXE or arma==WEAPON_CLUB or arma==WEAPON_DISTANCE or arma==WEAPON_WAND
            local especial=JV_ARSENAL and JV_ARSENAL.identificar(item)
            if ehArma and (origin==ORIGIN_SPELL or (origin==ORIGIN_WAND and arma==WEAPON_WAND and not especial)) then
                melhoria=math.max(melhoria,n)
            end
        end
    end
    return E.multiplicador(player) * fator * (1+0.05*melhoria)
end

function E.aplicar(player)
    local n = E.nivel(player)
    local classe = P.classes[player:getVocation():getClientId()]
    if n == 0 or not classe then return end
    local chave = table.concat({n, player:getVocation():getId(), player:getSex()}, ':')
    if E.aplicados[player:getId()] == chave then return end
    player:setAttackSpeed(math.max(200, math.min(player:getVocation():getAttackSpeed(), P.intervalo[n])))
    player:removeCondition(CONDITION_HASTE, CONDITIONID_DEFAULT, P.storage)
    local cond = Condition(CONDITION_HASTE, CONDITIONID_DEFAULT)
    cond:setParameter(CONDITION_PARAM_SUBID, P.storage)
    cond:setParameter(CONDITION_PARAM_TICKS, -1)
    cond:setParameter(CONDITION_PARAM_SPEED, P.movimento[n])
    player:addCondition(cond)
    local outfit = player:getOutfit()
    outfit.lookType = classe.outfits[player:getSex() == 0 and 1 or 2]
    outfit.lookAddons, outfit.lookBody = P.addons[n], P.cores[n]
    outfit.lookHead, outfit.lookLegs, outfit.lookFeet = 0, P.cores[n], 0
    if P.addons[n] > 0 then player:addOutfitAddon(outfit.lookType, P.addons[n]) end
    player:setOutfit(outfit)
    E.aplicados[player:getId()] = chave
end

-- Abates creditados uma vez por morte nas hunts de ascensao. Em party, quem
-- participa perto recebe progresso; personagens distantes ou mortos nao recebem.
function E.abate(player)
    local atual = math.max(0, player:getStorageValue(P.storageAbates))
    local antes = E.maestria(player)
    player:setStorageValue(P.storageAbates, math.min(P.abatesPorMaestria * P.maxMaestria, atual + 1))
    if E.maestria(player) > antes then
        player:sendTextMessage(MESSAGE_EVENT_ADVANCE, '[Maestria] Rank ' .. E.maestria(player) .. ': +' .. (E.maestria(player) * 2) .. '% de dano contra monstros.')
    end
end

local aplicar = GlobalEvent('JVEvolucaoAplicar')
function aplicar.onThink()
    for _, player in ipairs(Game.getPlayers()) do E.aplicar(player) end
    return true
end
aplicar:interval(1000); aplicar:register()
local sair = CreatureEvent('JVEvolucaoSair')
function sair.onLogout(player) E.aplicados[player:getId()] = nil; E.ultimoEfeito[player:getId()] = nil; return true end
sair:register()

-- quem bateu: o jogador, ou o dono da invocacao
local function jogadorDe(attacker)
	if not attacker then return nil end
	if attacker:isPlayer() then return attacker end
	local dono = attacker:getMaster()
	if dono and dono:isPlayer() then return dono end
	return nil
end

local function dividir(valor, m)
	if valor == 0 or m <= 1 then return valor end
	local sinal = valor < 0 and -1 or 1
	return sinal * math.max(1, math.floor(math.abs(valor) / m))
end

-- Uma curva continua por jogador: 1x no nivel 100 ate 2x no nivel 4200.
function E.escalaNivel(player)
    return 1 + math.min(4100, math.max(0, player:getLevel()-100))/4100
end

-- Efeito na arma: o ataque basico de quem tem evolucao brilha com a cor do nivel.
-- Knight solta o giro da propria arma (espada, machado ou clava); Paladin e magos
-- ganham um projetil extra. Limite de um efeito a cada 450 ms por jogador.
E.EFEITOS = {
	{nome = 'verde',    alvo = CONST_ME_MAGIC_GREEN,  tiro = CONST_ANI_SMALLEARTH},
	{nome = 'azul',     alvo = CONST_ME_ENERGYHIT,    tiro = CONST_ANI_ENERGY},
	{nome = 'roxo',     alvo = CONST_ME_PURPLEENERGY, tiro = CONST_ANI_DEATH},
	{nome = 'dourado',  alvo = CONST_ME_HOLYDAMAGE,   tiro = CONST_ANI_SMALLHOLY},
	{nome = 'fogo',     alvo = CONST_ME_FIREATTACK,   tiro = CONST_ANI_FIRE},
	{nome = 'gelo',     alvo = CONST_ME_ICEATTACK,    tiro = CONST_ANI_SMALLICE},
	{nome = 'sombrio',  alvo = CONST_ME_MORTAREA,     tiro = CONST_ANI_SUDDENDEATH},
	{nome = 'celeste',  alvo = CONST_ME_HOLYAREA,     tiro = CONST_ANI_HOLY},
}
local GIRO = {}
for arma, giro in pairs({sword = 'WHIRLWINDSWORD', axe = 'WHIRLWINDAXE', club = 'WHIRLWINDCLUB'}) do
	local tipo = _G['WEAPON_' .. arma:upper()]
	if tipo then GIRO[tipo] = _G['CONST_ANI_' .. giro] end
end
E.ultimoEfeito = {}
local function agoraMs() return os.mtime and os.mtime() or os.time() * 1000 end
function E.efeito(player, alvo, origin)
	if origin ~= ORIGIN_MELEE and origin ~= ORIGIN_RANGED and (ORIGIN_WAND == nil or origin ~= ORIGIN_WAND) then return end
	local n = E.nivel(player)
	local fx = n > 0 and E.EFEITOS[math.min(n, #E.EFEITOS)]
	if not fx then return end
	local agora, id = agoraMs(), player:getId()
	if agora - (E.ultimoEfeito[id] or 0) < 450 then return end
	E.ultimoEfeito[id] = agora
	local de, para = player:getPosition(), alvo:getPosition()
	local tiro = fx.tiro
	if player:getVocation():getClientId() == 1 then
		for _, slot in ipairs({CONST_SLOT_LEFT, CONST_SLOT_RIGHT}) do
			local item = player:getSlotItem(slot)
			local giro = item and GIRO[ItemType(item:getId()):getWeaponType()]
			if giro then tiro = giro break end
		end
	end
	if tiro and de.z == para.z then de:sendDistanceEffect(para, tiro) end
	if fx.alvo then para:sendMagicEffect(fx.alvo) end
end
function E.nomeEfeito(player)
	local n = E.nivel(player)
	return n > 0 and E.EFEITOS[math.min(n, #E.EFEITOS)].nome or nil
end

-- ataque: ligado no monstro
local dano = CreatureEvent("JVEvolucaoDano")
function dano.onHealthChange(creature, attacker, primaryDamage, primaryType, secondaryDamage, secondaryType, origin)
	if primaryType == COMBAT_HEALING or not creature:isMonster() then
		return primaryDamage, primaryType, secondaryDamage, secondaryType
	end
	local player = jogadorDe(attacker)
	if not player then return primaryDamage, primaryType, secondaryDamage, secondaryType end
	local m = E.ataque(player,origin)
	if m==0 then return 0,primaryType,0,secondaryType end
	if attacker == player and primaryDamage ~= 0 then E.efeito(player, creature, origin) end
	-- A resistencia e individual: a vida real e a barra do monstro continuam
	-- compartilhadas; cada jogador enfrenta uma vida efetiva proporcional ao nivel.
	local mestre=creature:getMaster()
	local escala=(mestre and mestre:isPlayer()) and 1 or E.escalaNivel(player)
	local function ataque(valor,tipo)
		if valor==0 or tipo==COMBAT_HEALING then return valor end
		local sinal=valor<0 and -1 or 1
		return sinal*math.max(1,math.min(2147483647,math.floor(math.abs(valor)*m/escala+0.5)))
	end
	return ataque(primaryDamage,primaryType), primaryType, ataque(secondaryDamage,secondaryType), secondaryType
end
dano:register()

-- O dano de cada monstro e calculado para o alvo atingido, nao para a party.
-- Invocacoes de jogadores, dano ambiental e PvP nao recebem este ajuste.
function E.escalaMonstro(player, atacante)
    if not atacante or not atacante:isMonster() then return 1 end
    local atual = atacante
    for _=1,16 do
        local mestre=atual:getMaster()
        if not mestre then break end
        if mestre:isPlayer() then return 1 end
        atual=mestre
    end
    return 1.2 * E.escalaNivel(player)
end
local function proteger(valor, tipo, multiplicador, escala)
    if tipo == COMBAT_HEALING then return valor end
    local sinal=valor<0 and -1 or 1
    return dividir(sinal*math.min(2147483647,math.floor(math.abs(valor)*escala+0.5)), multiplicador)
end

-- defesa: ligada no jogador
local defesa = CreatureEvent("JVEvolucaoDefesa")
function defesa.onHealthChange(creature, attacker, primaryDamage, primaryType, secondaryDamage, secondaryType, origin)
	if primaryType == COMBAT_HEALING or not creature:isPlayer() then
		return primaryDamage, primaryType, secondaryDamage, secondaryType
	end
	local m = E.multiplicador(creature)
	local dono=jogadorDe(attacker)
	if dono and JV_ARSENAL and not JV_ARSENAL.equipamentoValido(dono) then return 0,primaryType,0,secondaryType end
	local escala = E.escalaMonstro(creature, attacker)
	return proteger(primaryDamage, primaryType, m, escala), primaryType, proteger(secondaryDamage, secondaryType, m, escala), secondaryType
end
defesa:register()

local defesaMana = CreatureEvent("JVEvolucaoMana")
function defesaMana.onManaChange(creature, attacker, primaryDamage, primaryType, secondaryDamage, secondaryType, origin)
	if not creature:isPlayer() then
		return primaryDamage, primaryType, secondaryDamage, secondaryType
	end
	local dono=jogadorDe(attacker)
	if primaryType~=COMBAT_HEALING and dono and JV_ARSENAL and not JV_ARSENAL.equipamentoValido(dono) then
		return 0,primaryType,0,secondaryType
	end
	local m = E.multiplicador(creature)
	local escala = E.escalaMonstro(creature, attacker)
	return proteger(primaryDamage, primaryType, m, escala), primaryType, proteger(secondaryDamage, secondaryType, m, escala), secondaryType
end
defesaMana:register()

local entrar = CreatureEvent("JVEvolucaoLogin")
function entrar.onLogin(player)
	player:registerEvent("JVEvolucaoDefesa")
	player:registerEvent("JVEvolucaoMana")
	player:registerEvent("JVEvolucaoSair")
	E.aplicados[player:getId()] = nil
	E.aplicar(player)
	local n = E.nivel(player)
	if n > 0 then
		player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, string.format("[Evolucao] %s: ataque e defesa %dx.", E.nome(player), MULT[n]))
	end
	return true
end
entrar:register()

local comando = TalkAction("!evolucao")
function comando.onSay(player, words, param)
	local n = E.nivel(player)
	local texto
	if n == 0 then
		texto = "[Evolucao] Voce ainda nao tem evolucao de classe. Fale com o Mestre das Classes no templo de Thunder City (a partir do level 200)."
	else
		texto = string.format("[Evolucao] %s: ataque contra monstros e defesa %dx. Arma com brilho %s.", E.nome(player), MULT[n], E.nomeEfeito(player))
		if n < #MULT then
			texto = texto .. string.format(" Proxima: %s (%dx) no Mestre das Classes (diga niveis).", NOMES[n + 1], MULT[n + 1])
		end
	end
	texto = texto .. string.format(' Maestria %d/%d. !ascensao lista as novas hunts; !arsenal mostra suas proximas armas.', E.maestria(player), P.maxMaestria)
	player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, texto)
	return false
end
comando:register()
