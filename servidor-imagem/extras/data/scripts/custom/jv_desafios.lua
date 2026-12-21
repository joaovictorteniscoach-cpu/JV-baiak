-- Missoes de abate individuais; os premios sao entregues uma unica vez.
-- Armaduras e escudos tem desenho proprio (itens 12661-12676, ver clientes/visual/itens-novos);
-- tambem podem ser comprados no NPC Arsenal Ascensao com o level e a evolucao exigidos.
JV_DESAFIOS = JV_DESAFIOS or {}
local D=JV_DESAFIOS
local MSG=MESSAGE_STATUS_CONSOLE_BLUE
D.quests={
 {nome='Prova das Brasas',hunt='Groove Perdido',monstro='Guardiao das Brasas',meta=20,level=600,evo=2,progresso=84010,resgatado=84110,
  armadura={id=12661,nome='Armadura das Brasas',valor=26},escudo={id=12662,nome='Escudo das Brasas',valor=48},preco=2000000},
 {nome='Cacada Abissal',hunt='Groove Perdido',monstro='Cacador Abissal',meta=25,level=600,evo=2,progresso=84011,resgatado=84111,
  armadura={id=12663,nome='Armadura Abissal',valor=32},escudo={id=12664,nome='Escudo Abissal',valor=56},preco=4000000},
 {nome='Julgamento Celestial',hunt='Dominio da Fumaca',monstro='Arauto Celestial',meta=30,level=1000,evo=4,progresso=84012,resgatado=84112,
  armadura={id=12665,nome='Armadura Celestial',valor=40},escudo={id=12666,nome='Escudo Celestial',valor=65},preco=30000000},
 {nome='Conquista Astral',hunt='Fortaleza Astral',monstro='Devastador Astral',meta=30,level=1600,evo=4,progresso=84013,resgatado=84113, porClasse=true,
  armadura={id=12667,nome='Armadura Astral',valor=48},escudo={id=12668,nome='Escudo Astral',valor=74},preco=120000000},
 {nome='Prova do Vazio',hunt='Abismo Eterno',monstro='Tirano do Vazio',meta=40,level=2600,evo=4,progresso=84014,resgatado=84114, porClasse=true,
  armadura={id=12669,nome='Armadura do Vazio',valor=58},escudo={id=12670,nome='Escudo do Vazio',valor=85},preco=480000000},
 {nome='Trono 6',hunt='Trono Infernal - andar 6',monstro='Rei das Cinzas',meta=12,level=3000,evo=6,progresso=84015,resgatado=84115,porClasse=true,tier=6,
  armadura={id=12671,nome='Armadura das Cinzas',valor=68},escudo={id=12672,nome='Escudo das Cinzas',valor=96},preco=700000000},
 {nome='Trono 7',hunt='Trono Infernal - andar 7',monstro='Lorde do Abismo A7',meta=16,level=3500,evo=7,progresso=84016,resgatado=84116,porClasse=true,tier=7,
  armadura={id=12673,nome='Armadura da Soberania',valor=80},escudo={id=12674,nome='Escudo da Soberania',valor=110},preco=1000000000},
 {nome='Trono 8',hunt='Trono Infernal - andar 8',monstro='Imperador Infernal A8',meta=20,level=4000,evo=8,progresso=84017,resgatado=84117,porClasse=true,tier=8,
  armadura={id=12675,nome='Armadura do Infinito',valor=94},escudo={id=12676,nome='Escudo do Infinito',valor=126},preco=1500000000},
}
local function avisar(p,m) p:sendTextMessage(MSG,'[Desafios] '..m) end
function D.abate(p,nome)
 for i,q in ipairs(D.quests) do
  if q.monstro==nome and p:getLevel()>=q.level and JV_EVOLUCAO.nivel(p)>=q.evo then
   local antes=math.max(0,p:getStorageValue(q.progresso))
   if antes<q.meta then
    p:setStorageValue(q.progresso,antes+1)
    if antes+1==q.meta then avisar(p,q.nome..' concluida! Use !desafios resgatar, '..i..'.') end
   end
  end
 end
end
local function criar(container,definicao,campo,tier)
 local item=container:addItem(definicao.id,1)
 if not item then return nil end
 item:setAttribute(ITEM_ATTRIBUTE_NAME,definicao.nome)
 item:setAttribute(campo,definicao.valor)
 item:setAttribute(ITEM_ATTRIBUTE_DESCRIPTION,'Recompensa de desafio. '..(campo==ITEM_ATTRIBUTE_ARMOR and 'Armadura ' or 'Defesa ')..definicao.valor..'.')
 item:setCustomAttribute('jvLootRaro',1)
 item:setCustomAttribute('jvAscensaoTier',tier or 4)
 return item
end
-- Prepara o conjunto inteiro em bolsa virtual e entrega; devolve false e o motivo se falhar.
function D.entregar(p,q)
 local bolsa=Game.createItem(1988,1)
 if not bolsa then return false,'Nao foi possivel preparar o conjunto.' end
 local armadura,escudo=q.armadura,q.escudo
 if q.porClasse then
  local classe=p:getVocation():getClientId()
  local nomes={[1]='Cavaleiro',[2]='Paladino',[3]='Mago',[4]='Druida'}
  local nome=nomes[classe]
  if not nome then bolsa:remove();return false,'Sua classe nao possui conjunto cadastrado.' end
  armadura={id=q.armadura.id,nome=q.armadura.nome..' - '..nome,valor=q.armadura.valor}
  escudo={id=q.escudo.id,nome=q.escudo.nome..' - '..nome,valor=q.escudo.valor}
 end
 if not criar(bolsa,armadura,ITEM_ATTRIBUTE_ARMOR,q.tier) or not criar(bolsa,escudo,ITEM_ATTRIBUTE_DEFENSE,q.tier) then
  bolsa:remove();return false,'Nao foi possivel preparar o conjunto.'
 end
 if p:addItemEx(bolsa,false)~=RETURNVALUE_NOERROR then
  bolsa:remove();return false,'Libere espaco e capacidade para receber o conjunto.'
 end
 return true,bolsa
end
-- Compra no NPC Arsenal Ascensao: exige level e evolucao do desafio; cobra so depois de entregar.
function D.comprar(p,indice)
 local q=D.quests[indice]
 if not q or not q.preco then return false,'Conjunto invalido.' end
 if p:getLevel()<q.level or JV_EVOLUCAO.nivel(p)<q.evo then
  return false,'Para o conjunto '..q.nome..' precisa de level '..q.level..' e Evolucao '..q.evo..'.'
 end
 local dinheiro,banco=p:getMoney(),p:getBankBalance()
 if dinheiro+banco<q.preco then return false,'Precisa de '..q.preco..' gold na mochila e no banco.' end
 local ok,entrega=D.entregar(p,q)
 if not ok then return false,entrega end
 local daMochila=math.min(dinheiro,q.preco)
 if daMochila>0 and not p:removeMoney(daMochila) then
  entrega:remove()
  return false,'Pagamento recusado. Tente novamente.'
 end
 if q.preco>daMochila then p:setBankBalance(banco-(q.preco-daMochila)) end
 return true,'Conjunto '..q.armadura.nome..' e '..q.escudo.nome..' entregue na mochila.'
end
function D.resgatar(p,indice)
 local q=D.quests[indice]
 if not q then avisar(p,'Use !desafios resgatar, 1 a '..#D.quests..'.');return false end
 if p:getStorageValue(q.resgatado)==1 then avisar(p,'Voce ja recebeu este conjunto.');return false end
 if p:getLevel()<q.level or JV_EVOLUCAO.nivel(p)<q.evo or math.max(0,p:getStorageValue(q.progresso))<q.meta then
  avisar(p,q.nome..': '..math.max(0,p:getStorageValue(q.progresso))..'/'..q.meta..' '..q.monstro..'; precisa de level '..q.level..' e Evolucao '..q.evo..'.');return false
 end
 -- Prepara o conjunto inteiro em bolsa virtual; nunca marca a quest se falhar.
 local ok,erro=D.entregar(p,q)
 if not ok then avisar(p,erro);return false end
 p:setStorageValue(q.resgatado,1)
 avisar(p,'Conjunto de '..q.nome..' entregue na mochila.')
 return true
end
local comando=TalkAction('!desafios')
function comando.onSay(p,words,param)
 local texto=(param or ''):lower()
 local indice=texto:match('^%s*resgatar%s*,%s*(%d+)%s*$')
 if indice then D.resgatar(p,tonumber(indice));return false end
 local linhas={'DESAFIOS DE ASCENSAO','Derrote os monstros indicados e resgate o conjunto no bau do salao de hunts ou pelo comando.'}
 for i,q in ipairs(D.quests) do
  local atual=math.min(q.meta,math.max(0,p:getStorageValue(q.progresso)))
  linhas[#linhas+1]=string.format('%d. %s (%s): %s %d/%d. Lv %d, Evo %d. Premio: %s e %s. %s',i,q.nome,q.hunt,q.monstro,atual,q.meta,q.level,q.evo,q.armadura.nome,q.escudo.nome,p:getStorageValue(q.resgatado)==1 and 'Ja resgatado.' or ('Use !desafios resgatar, '..i..'.'))
 end
 p:showTextDialog(1950,table.concat(linhas,'\n'),false)
 return false
end
comando:separator(' ');comando:register()

-- Baus fixos no salao das hunts (item imovel 5675); comando segue disponivel.
local HUB=dofile('data/lib/jv_progressao.lua').hub
local AID=48300
local offsets={-6,0,6,-12,12,-8,0,8}
local function localBau(i) return Position(HUB.x+offsets[i],HUB.y+(i<=5 and 14 or -15),HUB.z) end
local acao=Action()
function acao.onUse(p,item,fromPosition)
 local i=item:getActionId()-AID
 if i<1 or i>#D.quests then return false end
 local pos=localBau(i)
 if not fromPosition or fromPosition.x~=pos.x or fromPosition.y~=pos.y or fromPosition.z~=pos.z then return false end
 D.resgatar(p,i)
 return true
end
acao:aid(48301,48302,48303,48304,48305,48306,48307,48308);acao:register()
local inicio=GlobalEvent('JVDesafiosBaus')
inicio:type('startup')
function inicio.onStartup()
 if not JV_ASCENSAO or not JV_ASCENSAO.hub then return true end
 for i=1,#D.quests do
  local pos=localBau(i);local tile=Tile(pos)
  if tile and tile:getGround() and not tile:getTopCreature() and #(tile:getItems() or {})==0 then
   local bau=Game.createItem(5675,1,pos)
   if bau then bau:setActionId(AID+i) else print('[Desafios] Falha ao criar bau '..i..'.') end
  else print('[Desafios] Local ocupado para bau '..i..'; comando !desafios continua disponivel.') end
 end
 return true
end
inicio:register()
local rotulos=GlobalEvent('JVDesafiosNomes')
function rotulos.onThink()
 if not JV_ASCENSAO or not JV_ASCENSAO.hub then return true end
 for i,q in ipairs(D.quests) do
  local pos=localBau(i);local tile=Tile(pos);local bau=tile and tile:getItemById(5675)
  if bau and bau:getActionId()==AID+i then
   for _,player in ipairs(Game.getSpectators(pos,false,true,7,7,7,7)) do
    player:say(q.nome,TALKTYPE_MONSTER_SAY,false,player,pos)
   end
  end
 end
 return true
end
rotulos:interval(5000);rotulos:register()
