-- Cerebro dos bots (jv_bots.lua) com a API do TFS simulada. Executar na raiz do repositorio.
local originalDofile=dofile
function dofile(p) return originalDofile('servidor-imagem/extras/'..p) end
local P=dofile('data/lib/jv_progressao.lua')
local eventos,globais={},{}
function CreatureEvent(n) local e={register=function()end};eventos[n]=e;return e end
function GlobalEvent(n) local e={register=function()end,interval=function()end,type=function()end};globais[n]=e;return e end
CONST_SLOT_LEFT,CONST_SLOT_RIGHT,CONST_SLOT_BACKPACK=5,6,3
SKILL_SWORD,SKILL_AXE,SKILL_CLUB,SKILL_DISTANCE=2,3,1,4
CONST_ME_TELEPORT,CONST_ME_FIREWORK_YELLOW=11,29
TILESTATE_PROTECTIONZONE,TILESTATE_BLOCKSOLID,TILESTATE_BLOCKPATH=1,2,4
local sqls={}
db={query=function(s)sqls[#sqls+1]=s;return true end,escapeString=function(s)return "'"..s.."'" end}
local efeitos=0
function Position(x,y,z)return{x=x,y=y,z=z,sendMagicEffect=function()efeitos=efeitos+1 end}end
function Tile(p)return{getGround=function()return true end,hasFlag=function()return false end,getHouse=function()end,getTopCreature=function()end}end
local relogio=1000
os.time=function()return relogio end
local monstros={}
Game={getSpectators=function(pos)return monstros end,getPlayers=function()return {} end}
JV_HUNT={precoVenda=function(item)return item.preco end}
local function item(id,preco,extra)
 local i={id=id,preco=preco,attrs=extra or {},removido=false}
 function i:getId()return self.id end
 function i:getCustomAttribute(k)return self.attrs[k] end
 function i:getType()return{getName=function()return 'coisa' end,isRune=function()return false end}end
 function i:isContainer()return false end
 function i:remove()self.removido=true end
 function i:getCount()return self.count or 1 end
 function i:transform(id,n)self.count=n end
 return i
end
local function bolsa(itens)
 local b={itens=itens}
 function b:isContainer()return true end
 function b:getSize()return #self.itens end
 function b:getItem(i)return self.itens[i+1] end
 return b
end
local function bot(classe)
 local p={dados={[79900]=1},classe=classe,nivel=8,hp=100,hpMax=100,pos=Position(1000,1000,7),banco=0,money=0,slots={},id=classe}
 function p:isPlayer()return true end
 function p:getStorageValue(k)return self.dados[k] or -1 end
 function p:setStorageValue(k,v)self.dados[k]=v end
 function p:getId()return self.id end
 function p:getName()return 'Bot '..self.classe end
 function p:getVocation()return{getClientId=function()return p.classe end}end
 function p:getLevel()return self.nivel end
 function p:getExperience()return 0 end
 function p:getHealth()return self.hp end
 function p:getMaxHealth()return self.hpMax end
 function p:getPosition()return self.pos end
 function p:teleportTo(pos)self.pos=Position(pos.x,pos.y,pos.z);self.teleportes=(self.teleportes or 0)+1;return true end
 function p:getTown()return{getTemplePosition=function()return Position(988,1213,7)end}end
 function p:setTarget(m)self.alvo=m end
 function p:getTarget()return self.alvo end
 function p:setFollowCreature(m)self.seguindo=m end
 function p:getSkillLevel()return 10 end
 function p:getMagicLevel()return 0 end
 function p:getBankBalance()return self.banco end
 function p:setBankBalance(v)self.banco=v end
 function p:getMoney()return self.money end
 function p:removeMoney(v)if v>self.money then return false end;self.money=self.money-v;return true end
 function p:getSlotItem(s)return self.slots[s] end
 function p:addItem(id,n,_,_,slot)local i=item(id,0);i.count=n;self.slots[slot]=i;return i end
 function p:registerEvent()end
 function p:save()self.salvo=true end
 function p:feed()end
 function p:sendTextMessage(t,m)self.msg=m end
 return p
end
local function monstro(id,x,y,vida)
 local m={id=id,pos=Position(x,y,7),vida=vida or 100}
 function m:isMonster()return true end
 function m:getMaster()return nil end
 function m:getHealth()return self.vida end
 function m:getId()return self.id end
 function m:getPosition()return self.pos end
 function m:getName()return "Rotworm" end
 return m
end
dofile('data/scripts/custom/jv_bots.lua')
local B=JV_BOTS

-- So personagens marcados pelo instalador
local k=bot(1)
assert(B.eh(k))
local comum=bot(1);comum.dados[79900]=nil;assert(not B.eh(comum))
eventos.JVBotsLogin.onLogin(k)
assert(k.dados[79003]==1 and k.dados[79010]==1 and k.dados[79011]==1 and k.dados[79201]==1,'nao ligou magias/autoloot')
assert(eventos.JVBotsLogin.onLogin(comum) and comum.dados[79003]==nil,'mexeu em jogador comum')

-- Hunt pelo level com folga de 25%
local s=B.estado[k:getId()]
assert(B.escolherHunt(k,s).nome=='Rotworm')
k.nivel=10;assert(B.escolherHunt(k,s).nome=='Swamp Troll')
k.nivel=100;assert(B.escolherHunt(k,s).nome=='Dragon' or B.escolherHunt(k,s).level==80)
k.nivel=8

-- Primeiro pensamento: vai para a hunt; depois ataca o monstro mais perto
B.pensar(k)
assert(k.pos.x==979 and k.pos.y==1217 and k.pos.z==8,'nao foi para a hunt')
local perto,longe=monstro(1,980,1217),monstro(2,984,1219)
monstros={longe,perto}
relogio=relogio+1;B.pensar(k)
assert(k.alvo==perto and k.seguindo==perto,'knight nao atacou o mais perto')
-- Sem progresso por 12 s: troca de alvo e ignora o antigo
relogio=relogio+13;B.pensar(k)
assert(k.alvo==nil,'nao largou alvo inalcancavel')
relogio=relogio+1;B.pensar(k)
assert(k.alvo==longe,'nao escolheu outro alvo')
-- Mago chega perto e para a 3 quadrados
local mago=bot(3);eventos.JVBotsLogin.onLogin(mago);B.pensar(mago)
monstros={monstro(3,981,1217)};mago.pos=Position(979,1217,8)
relogio=relogio+1;B.pensar(mago)
assert(mago.alvo and mago.seguindo==nil,'mago seguiu mesmo perto')
-- Vida baixa: templo e descanso
k.hp=20;relogio=relogio+1;B.pensar(k)
assert(k.pos.x==988 and k.pos.y==1213 and s.descanso,'nao fugiu para o templo')
k.hp=95;relogio=relogio+1;B.pensar(k);assert(not s.descanso)

-- Venda do loot comum: protegidos, kit e ferramentas ficam
local loot,raro,corda,pocao=item(5878,500),item(2400,9999,{jvAscensaoTier=1}),item(2120,50),item(7620,45)
k.slots[CONST_SLOT_BACKPACK]=bolsa({loot,raro,corda,pocao})
assert(B.vender(k)==500 and k.banco==500)
assert(loot.removido and not raro.removido and not corda.removido and not pocao.removido)

-- Evolucao: precisa de level e gold (mochila + banco), igual ao Mestre das Classes
k.nivel=P.levels[1]-1;k.banco=P.precos[1];assert(not B.evoluir(k))
k.nivel=P.levels[1];k.banco=P.precos[1]-10;k.money=10
assert(B.evoluir(k) and k.dados[P.storage]==1 and k.banco==0 and k.money==0)
assert(sqls[#sqls]:find('Comprou a Evolucao 1'),'evolucao nao gravada no historico')

-- Paladino: repoe as throwing stars
local pal=bot(2);B.municao(pal)
assert(pal.slots[CONST_SLOT_LEFT] and pal.slots[CONST_SLOT_LEFT].count==100)
pal.slots[CONST_SLOT_LEFT].count=10;B.municao(pal);assert(pal.slots[CONST_SLOT_LEFT].count==100)

-- Mortes: conta e evita a hunt depois de duas mortes em 30 min
s.hunt={nome='Rotworm'}
eventos.JVBotsMorte.onDeath(k,nil,monstro(9,1,1,1))
eventos.JVBotsMorte.onDeath(k,nil,nil)
assert(k.dados[B.MORTES]==2 and s.penalidade['Rotworm']==k.nivel+50)
eventos.JVBotsAbate.onKill(k,monstro(10,1,1));assert(k.dados[B.ABATES]==1)
-- Historico com nome e hunt escapados
B.gravar(k,"x");assert(sqls[#sqls]:find("INSERT INTO `jv_bots_historico`") and sqls[#sqls]:find("'Bot 1'"))
globais.JVBotsTabela.onStartup();assert(sqls[#sqls]:find('CREATE TABLE IF NOT EXISTS `jv_bots_historico`'))
print('OK: bots so marcados, hunt por level, alvo, mago a distancia, fuga, venda, evolucao, municao, mortes e historico')
