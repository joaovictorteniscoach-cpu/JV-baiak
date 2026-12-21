-- As armas sao instancias proprias: a loja padrao so entregaria o item base.
local handler=NpcHandler:new(KeywordHandler:new())
NpcSystem.parseParameters(handler)
local C=dofile('data/lib/jv_arsenal.lua')
local escolha={}
function onCreatureAppear(cid) handler:onCreatureAppear(cid) end
function onCreatureDisappear(cid) escolha[cid]=nil;handler:onCreatureDisappear(cid) end
function onCreatureSay(cid,tipo,msg) handler:onCreatureSay(cid,tipo,msg) end
function onThink() handler:onThink() end
local function obter(chave)
 for _,f in ipairs(C.familias) do if f.chave==chave then return f end end
end
-- Conjuntos de armadura e escudo (os mesmos dos desafios), com desenho proprio.
local CONJUNTOS={brasas=1,abissal=2,celestial=3,astral=4,vazio=5,cinzas=6,soberano=7,infinito=8}
local function ouro(v) local s=tostring(v):reverse():gsub('(%d%d%d)','%1.'):reverse();return (s:gsub('^%.','')) end
local function falar(cid,tipo,msg)
 if not handler:isFocused(cid) then return false end
 local player=Player(cid);if not player then return false end
 local texto=msg:lower():gsub('^%s+',''):gsub('%s+$','')
 local pedido=escolha[cid]
 if pedido and pedido.ate<os.time() then escolha[cid]=nil;pedido=nil end
 if texto=='loja' or texto=='trade' or texto=='armas' or texto=='familias' then
  escolha[cid]=nil
  handler:say('Escolha {espada}, {machado}, {martelo}, {arco}, {besta}, {cetro} ou {bastao}. Existem 8 patamares; o item exige level e evolucao para equipar.',cid)
 elseif obter(texto) then
  escolha[cid]={familia=texto,ate=os.time()+60}
  handler:say('Escolha {patamar 1}, {patamar 2}, {patamar 3}, {patamar 4}, {patamar 5} ou {patamar 6}, {patamar 7} ou {patamar 8}. Consulte o preco ao escolher.',cid)
 elseif texto:match('^patamar%s+[1-8]$') and pedido and pedido.familia then
  local n=tonumber(texto:match('%d'));local f=obter(pedido.familia)
  pedido.n=n;pedido.ate=os.time()+60
  handler:say(f.nomes[n]..' custa '..C.precosLoja[n]..' gold. Para equipar: level '..C.levels[n]..', Evolucao '..C.evolucoes[n]..' e vocacao da arma. Confirmar? {sim} ou {nao}.',cid)
 elseif texto=='sim' and pedido and (pedido.n or pedido.conjunto) then
  escolha[cid]=nil
  if not pedido.conjunto and (not JV_ARSENAL or not JV_ARSENAL.comprar) then handler:say("A loja esta indisponivel; tente mais tarde.",cid);return true end
  if pedido.conjunto then
   if not JV_DESAFIOS or not JV_DESAFIOS.comprar then handler:say('A loja esta indisponivel; tente mais tarde.',cid);return true end
   local ok,retorno=JV_DESAFIOS.comprar(player,pedido.conjunto)
   handler:say(retorno..(ok and ' Veja outras {armaduras} ou {armas} quando quiser.' or ''),cid)
   return true
  end
  local ok,retorno=JV_ARSENAL.comprar(player,pedido.familia,pedido.n)
  handler:say(retorno..(ok and ' Escolha outras {armas} quando quiser.' or ''),cid)
 elseif texto=='armaduras' or texto=='armadura' or texto=='conjuntos' or texto=='escudos' then
  escolha[cid]=nil
  local partes={}
  if JV_DESAFIOS and JV_DESAFIOS.quests then
   for chave,i in pairs(CONJUNTOS) do
    local q=JV_DESAFIOS.quests[i]
    if q then partes[i]='{'..chave..'} Lv '..q.level end
   end
  end
  handler:say('Conjuntos de armadura e escudo: '..table.concat(partes,', ')..'. Escolha para ver preco e evolucao ou veja {desafios}.',cid)
 elseif CONJUNTOS[texto] then
  local q=JV_DESAFIOS and JV_DESAFIOS.quests and JV_DESAFIOS.quests[CONJUNTOS[texto]]
  if not q then handler:say('A loja esta indisponivel; tente mais tarde.',cid);return true end
  escolha[cid]={conjunto=CONJUNTOS[texto],ate=os.time()+60}
  handler:say(q.armadura.nome..' (armadura '..q.armadura.valor..') e '..q.escudo.nome..' (defesa '..q.escudo.valor..') por '..ouro(q.preco)..' gold. Requer level '..q.level..' e Evolucao '..q.evo..'. Confirmar? {sim} ou {nao}.',cid)
 elseif texto=='desafios' then
  handler:say('Use !desafios para ver as metas. Cada desafio concluido da o conjunto uma vez, sem custo.',cid)
 elseif texto=='nao' then escolha[cid]=nil;handler:say('Compra cancelada. Veja as {armas} quando quiser.',cid)
 else return false end
 return true
end
handler:setMessage(MESSAGE_GREET,'Ola |PLAYERNAME|! Vendo as {armas} e as {armaduras} de Ascensao. Aceito gold da mochila e do banco.')
handler:setMessage(MESSAGE_FAREWELL,'Ate mais!')
handler:setMessage(MESSAGE_WALKAWAY,'Ate mais!')
handler:setCallback(CALLBACK_ONRELEASEFOCUS,function(cid) escolha[cid]=nil;return true end)
handler:setCallback(CALLBACK_MESSAGE_DEFAULT,falar)
handler:addModule(FocusModule:new())
