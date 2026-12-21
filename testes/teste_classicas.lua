dofile('testes/teste_progressao.lua')
local T=JV_TEST_PROGRESSAO
ITEM_ATTRIBUTE_NAME,ITEM_ATTRIBUTE_ARTICLE=20,21
dofile('data/scripts/custom/jv_arsenal.lua')
local passo,acao
function MoveEvent()passo={type=function()end,aid=function()end,register=function()end};return passo end
function Action()acao={aid=function()end,register=function()end};return acao end
local criar=Game.createMonster
function Game.createMonster(nome,pos,...)
 local m=criar(nome,pos,...)
 function m:registerEvent(e)self.evento=e end
 function m:getPosition()return pos end
 function m:getMaster()end
 return m
end
dofile('data/scripts/custom/jv_classicas.lua')
local H=JV_ASCENSAO
local antes=#H.slots
T.globais.JVClassicasInicio.onStartup()
assert(#H.slots==antes+12)
local p=T.player(1)
local dupla=T.player(2);dupla.guid=2
p.party={getLeader=function()return p end,getMembers=function()return{p,dupla}end}
local bag={itens={},isContainer=function()return true end,addItemEx=function(self,i)
 if self.cheia then return 1 end
 self.itens[#self.itens+1]=i;return 0
end}
p.inventario[10]=bag
local function pisar(pos)
 local tp=assert(Tile(pos):getItemById(1387))
 passo.onStepIn(p,tp,pos,p.localidade)
end
local function matar(s)
 local m=assert(Monster(s.id))
 assert(m.evento=='JVClassicasMorte')
 T.eventos[m.evento].onDeath(m,nil,p,p)
end
for i,meta in ipairs({3,6,3}) do
 local key=84200+(i-1)*10
 local entrada=Position(30000+6*(i-2),29995,7)
 local centro=46000+100*i
 local original=p.localidade
 p.nivel=1;p.dados[T.P.storage]=8
 pisar(entrada);assert(p.localidade==original)
 p.nivel=4200;p.dados[T.P.storage]=0
 pisar(entrada);assert(p.localidade==original)
 p.dados[T.P.storage]=8;p.locked=true
 pisar(entrada);assert(p.localidade==original);p.locked=false
 pisar(entrada);assert(p.localidade.x==centro-8)
 dupla.localidade=p.localidade;dupla.nivel=4200;dupla.dados[T.P.storage]=8
 local pos=Position(centro+10,30000,7)
 local bau=assert(Tile(pos):getItemById(5675))
 p.localidade=Position(centro+9,30000,7)
 acao.onUse(p,bau,pos);assert(#bag.itens==i-1)
 for j=1,meta do
  local slot=H.slots[antes+j]
  matar(slot)
  if i==3 and j==1 then
   matar(slot);matar(slot);acao.onUse(p,bau,pos);assert(#bag.itens==i-1)
  elseif i<3 then assert(p.dados[key]==j and dupla.dados[key]==j) end
 end
 antes=antes+meta
 assert(not acao.onUse(p,bau,entrada))
 bag.cheia=true;acao.onUse(p,bau,pos);assert(p:getStorageValue(key+9)~=1 and #bag.itens==i-1)
 bag.cheia=false;acao.onUse(p,bau,pos);acao.onUse(p,bau,pos)
 assert(#bag.itens==i and p.dados[key+9]==1 and dupla:getStorageValue(key+9)~=1)
 assert(bag.itens[i]:getId()==({2493,2400,2522})[i])
 if i==2 then assert(bag.itens[i]:getCustomAttribute('jvarmaid')=='espada:4') end
 pisar(Position(centro-10,30000,7));assert(p.localidade.y==29997)
end
T.comandos['!classicas'].onSay(p);assert(p.dialogo:find('Pits of Inferno'))
print('OK: tres salas, portais, requisitos, grupo, selos, mochila cheia e resgate unico')
-- Conferir a rota real do guia, a saida bloqueada e a volta sem perder progresso.
local guia=T.player(1);guia.nivel=4200;guia.dados[T.P.storage]=8
for y=30003,29995,-1 do
 local t=assert(Tile(Position(30002,y,7)))
 assert(t:getGround() and not t:getItemById(1387) and not t:getItemById(1050))
end
local entrada=Position(29994,29995,7)
local tp=Tile(entrada):getItemById(1387)
local livre=H.livre;H.livre=function()return nil end
local origem=Position(29994,29996,7)
passo.onStepIn(guia,tp,entrada,origem);assert(guia.localidade==origem)
H.livre=livre
passo.onStepIn(guia,tp,entrada,origem)
local primeiro=H.slots[#H.slots-11]
local m=Monster(primeiro.id)
local morte=T.eventos.JVClassicasMorte
morte.onDeath(m,nil,guia,guia);assert(guia.dados[84200]==1)
local saida=Position(46090,30000,7)
passo.onStepIn(guia,Tile(saida):getItemById(1387),saida,guia.localidade)
morte.onDeath(m,nil,guia,guia);assert(guia.dados[84200]==1)
passo.onStepIn(guia,tp,entrada,origem);assert(guia.msg:find('1/3',1,true))
print('OK: rota, destino ocupado, abate fora da sala e retorno com progresso')

local portal=Tile(entrada):getItemById(1387)
portal:setActionId(0)
T.comandos['!classicas'].onSay(guia)
assert(guia.dialogo:find('Sala indisponivel.',1,true),'guia aceitou portal com acao ausente')
portal:setActionId(48501)
T.comandos['!classicas'].onSay(guia)
assert(not guia.dialogo:find('Sala indisponivel.',1,true))
