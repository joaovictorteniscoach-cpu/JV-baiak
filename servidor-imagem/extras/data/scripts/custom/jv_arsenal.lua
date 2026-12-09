-- Catalogo, conquista e venda de armas com atributos individuais e sprites 8.60.
JV_ARSENAL = JV_ARSENAL or {}
local A=JV_ARSENAL
local C=dofile('data/lib/jv_arsenal.lua')
local MSG=MESSAGE_STATUS_CONSOLE_BLUE
local function avisar(p,t) p:sendTextMessage(MSG,'[Arsenal] '..t) end
local function familia(chave)
    for _,f in ipairs(C.familias)do if f.chave==chave then return f end end
end
function A.identificar(item)
    local id=item and item:getCustomAttribute('jvarmaid')
    if type(id)~='string' then return nil end
    local chave,n=id:match('^(%a+):([1-8])$')
    local f=familia(chave);n=tonumber(n)
    if f and f.item==item:getId() then return f,n end
end
function A.podeUsar(player,item)
    if not item or not item:getCustomAttribute('jvarmaid') then return true end
    local f,n=A.identificar(item)
    if not f then return false end
    return player:getVocation():getClientId()==f.classe and player:getLevel()>=C.levels[n]
        and player:getStorageValue(C.evoStorage)>=C.evolucoes[n]
end
function A.equipamentoValido(player)
    for _,s in ipairs({CONST_SLOT_LEFT,CONST_SLOT_RIGHT})do
        if not A.podeUsar(player,player:getSlotItem(s)) then return false end
    end
    return true
end
function A.bonus(player,item,origin)
    local f,n=A.identificar(item)
    if not f or not A.podeUsar(player,item) then return nil end
    if f.classe==2 and (origin==ORIGIN_RANGED or origin==ORIGIN_SPELL) then return C.distancia[n] end
    if f.magico and origin==ORIGIN_SPELL then return C.magia[n] end
    -- Melee ja usa o ataque real; wand/rod usa a faixa real no motor.
    return 1
end
local function detalhes(f,n)
    local s
    if f.magico then
        s=math.floor(f.ataque[n]*7/10)..'-'..f.ataque[n]..' de dano base; magias PvE +'..math.floor((C.magia[n]-1)*100+0.5)..'%'
    elseif f.classe==2 then
        s='Atk '..f.ataque[n]..' (soma a municao); dano PvE +'..math.floor((C.distancia[n]-1)*100+0.5)..'%'
    else s='Atk '..f.ataque[n]..' / Def '..f.defesa[n] end
    return s..'. Lv '..C.levels[n]..', Evolucao '..C.evolucoes[n]..'.'
end
function A.criar(chave,n,container)
    local f=familia(chave)
    if not f or type(n)~='number' or n~=math.floor(n) or n<1 or n>#C.levels then return nil end
    -- Marca o item antes de coloca-lo no corpo para que clientes com o corpo
    -- aberto recebam a imagem correta desde a primeira atualizacao.
    local item=Game.createItem(f.item,1)
    if not item then return nil end
    item:setAttribute(ITEM_ATTRIBUTE_NAME,f.nomes[n])
    item:setAttribute(ITEM_ATTRIBUTE_ARTICLE,f.artigo)
    item:setAttribute(ITEM_ATTRIBUTE_ATTACK,f.ataque[n])
    if f.defesa then item:setAttribute(ITEM_ATTRIBUTE_DEFENSE,f.defesa[n]) end
    item:setAttribute(ITEM_ATTRIBUTE_DESCRIPTION,detalhes(f,n)..' Origem: '..C.origem[n]..'. Colecao de Ascensao.')
    item:setCustomAttribute('jvarmaid',f.chave..':'..n)
    item:setCustomAttribute('jvarmaclasse',f.classe)
    item:setCustomAttribute('jvarmalevel',C.levels[n])
    item:setCustomAttribute('jvarmaevolucao',C.evolucoes[n])
    item:setCustomAttribute('jvarmaevostorage',C.evoStorage)
    item:setCustomAttribute('jvAscensaoTier',n) -- autoloot raro; patamar IV protegido na venda
    if container and container:addItemEx(item)~=RETURNVALUE_NOERROR then
        item:remove()
        return nil
    end
    return item
end
local function rolar(corpse,player,chance,tier,storage,limite)
    if not corpse or not chance then return nil end
    local contador=player and math.max(0,player:getStorageValue(storage)) or 0
    local primeiro,quantidade=nil,0
    local function criar()
        local f=C.familias[math.random(#C.familias)]
        local destino=corpse
        if JV_LOOT_MULTIPLO then destino=JV_LOOT_MULTIPLO.destino(corpse) end
        local item=destino and A.criar(f.chave,tier,destino)
        if item then primeiro=primeiro or item;quantidade=quantidade+1 end
    end
    for _=1,8 do
        if math.random(1,1000000)<=math.floor(chance*1000000) then criar() end
    end
    -- Garantia continua contando mortes, nao as oito rolagens da mesma morte.
    if quantidade==0 and player and contador+1>=limite then criar() end
    if player then
        if primeiro then
            player:setStorageValue(storage,0)
            avisar(player,quantidade..' arma(s) rara(s) cairam no corpo. Confira o corpo ou o autoloot.')
        else
            player:setStorageValue(storage,math.min(limite,contador+1))
            if contador+1>=limite then avisar(player,'O corpo nao recebeu a arma rara; a garantia ficou guardada para o proximo abate.') end
        end
    end
    if JV_LOOT_MULTIPLO then JV_LOOT_MULTIPLO.limpar(corpse) end
    return primeiro
end
function A.sortear(corpse,hunt,indice,player)
    local chance=C.chances[indice]
    if not corpse or not chance then return nil end
    if hunt.andar and not hunt.boss then chance=chance*(0.6+0.1*(hunt.andar-1)) end
    return rolar(corpse,player,chance,hunt.tier,79920+(hunt.garantiaIndice or indice),hunt.boss and C.garantiaBoss or C.garantiaHunt)
end
local classico=CreatureEvent('JVArsenalClassico')
function classico.onDeath(creature,corpo,killer,mostDamage)
    if not creature or creature:getMaster() or not corpo then return true end
    local function jogador(atacante)
        if atacante and not atacante:isPlayer() then atacante=atacante:getMaster() end
        return atacante and atacante:isPlayer() and atacante or nil
    end
    local atacante=jogador(mostDamage) or jogador(killer)
    if not atacante or not atacante:isPlayer() then return true end
    local config=C.classicos[creature:getName():lower()]
    if config then rolar(corpo,atacante,config.chance,config.tier,79930+config.tier,C.garantiaClassico) end
    return true
end
classico:register()
function A.creditar(player,hunt)
    if player:getLevel()<hunt.level or player:getStorageValue(C.evoStorage)<hunt.evo then return end
    local key=C.fragmentosStorage+hunt.tier-1
    local antes=math.max(0,player:getStorageValue(key))
    player:setStorageValue(key,math.min(2147483647,antes+1))
    if antes+1==C.custos[hunt.tier] then
        avisar(player,'Voce ja pode escolher uma arma do patamar '..hunt.tier..'. Veja !arsenal.')
    end
end
function A.resgatar(player,chave,n)
    local f=familia(chave)
    if not f or type(n)~='number' or n~=math.floor(n) or n<1 or n>#C.levels then avisar(player,'Use !arsenal resgatar, familia, patamar (1 a 8).');return false end
    if player:getVocation():getClientId()~=f.classe then avisar(player,'Esta familia pertence a outra classe.');return false end
    if player:getLevel()<C.levels[n] or player:getStorageValue(C.evoStorage)<C.evolucoes[n] then
        avisar(player,'Requer level '..C.levels[n]..' e Evolucao '..C.evolucoes[n]..'.');return false
    end
    local custo=C.custos[n]
    if not custo then avisar(player,'Este patamar esta disponivel na loja do Arsenal.');return false end
    local key=C.fragmentosStorage+n-1
    local saldo=math.max(0,player:getStorageValue(key))
    if saldo<custo then avisar(player,'Fragmentos '..n..': '..saldo..'/'..custo..'. Conquiste nas hunts desse patamar.');return false end
    local mochila=player:getSlotItem(CONST_SLOT_BACKPACK)
    if not mochila or not mochila:isContainer() then avisar(player,'Equipe uma mochila com espaco.');return false end
    local item=A.criar(chave,n)
    if not item then avisar(player,'Nao foi possivel criar o item; seus fragmentos foram mantidos.');return false end
    if mochila:addItemEx(item)~=RETURNVALUE_NOERROR then
        item:remove();avisar(player,'Sem espaco ou capacidade; seus fragmentos foram mantidos.');return false
    end
    player:setStorageValue(key,saldo-custo)
    avisar(player,'Conquistou '..f.nomes[n]..'! '..detalhes(f,n))
    return true
end
-- A entrega e feita antes do debito; em qualquer falha o item e removido.
function A.comprar(player,chave,n)
    local f=familia(chave)
    if not f or type(n)~='number' or n~=math.floor(n) or not C.precosLoja[n] then return false,'Item invalido.' end
    local valor=C.precosLoja[n]
    local dinheiro,banco=player:getMoney(),player:getBankBalance()
    if dinheiro+banco<valor then return false,'Precisa de '..valor..' gold na mochila e no banco.' end
    local mochila=player:getSlotItem(CONST_SLOT_BACKPACK)
    if not mochila or not mochila:isContainer() then return false,'Equipe uma mochila com espaco.' end
    local item=A.criar(chave,n)
    if not item then return false,'Nao foi possivel criar a arma.' end
    if mochila:addItemEx(item)~=RETURNVALUE_NOERROR then
        item:remove();return false,'Mochila cheia ou capacidade insuficiente.'
    end
    local daMochila=math.min(dinheiro,valor)
    if daMochila>0 and not player:removeMoney(daMochila) then
        item:remove();return false,'Nao foi possivel retirar o dinheiro.'
    end
    if valor>daMochila then player:setBankBalance(banco-(valor-daMochila)) end
    return true,f.nomes[n]..' entregue. '..detalhes(f,n)
end
function A.catalogo(player)
    local classe=player:getVocation():getClientId()
    local linhas={'ARSENAL DE ASCENSAO - sua proxima conquista','Arma garantida ate 20 abates validos sem arma na mesma hunt; no Soberano, ate 5. Demon e Juggernaut: ate 20 de cada.',
        'A garantia conta para quem teve o maior dano ou, se indisponivel, para quem matou. A arma vai para o corpo; o autoloot pode recolher.',
        'Se o corpo estiver cheio, a garantia continua para o proximo abate. Fragmentos e garantias ficam salvos no personagem.'}
    for n=1,#C.levels do
        local custo=C.custos[n]
        local saldo=custo and math.max(0,player:getStorageValue(C.fragmentosStorage+n-1)) or 0
        linhas[#linhas+1]='\nPATAMAR '..n..' - '..C.origem[n]..(custo and ('\nFragmentos: '..saldo..'/'..custo) or ('\nCompra na loja: '..C.precosLoja[n]..' gold'))
        for _,f in ipairs(C.familias)do if f.classe==classe then
            linhas[#linhas+1]=f.nomes[n]..' - '..detalhes(f,n)..(custo and ('\nEscolher: !arsenal resgatar, '..f.chave..', '..n) or '\nComprar no NPC Arsenal Ascensao.')
        end end
    end
    linhas[#linhas+1]='\nUm fragmento por abate qualificado nas hunts do patamar; IV no Soberano e chefes finais. Dupla proxima recebe para ambos. Fragmentos nao ocupam a mochila. Armas podem ser negociadas; os requisitos continuam valendo.'
    player:showTextDialog(1950,table.concat(linhas,'\n'),false)
end
local comando=TalkAction('!arsenal')
function comando.onSay(player,words,param)
    local texto=(param or ''):lower():gsub('^%s+',''):gsub('%s+$','')
    if texto=='' or texto=='lista' then A.catalogo(player);return false end
    local chave,n=texto:match('^resgatar%s*,%s*(%a+)%s*,%s*(%d+)$')
    if chave then A.resgatar(player,chave,tonumber(n)) else avisar(player,'Use !arsenal ou !arsenal resgatar, familia, patamar.') end
    return false
end
comando:separator(' ');comando:register()
