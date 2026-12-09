-- Executa a automacao real com o relogio e a API de servidor controlados.
local comandos,globais,eventos={},{},{}
function TalkAction(n)local t={separator=function()end,register=function()end};comandos[n]=t;return t end
function GlobalEvent(n)local t={interval=function()end,register=function()end};globais[n]=t;return t end
function CreatureEvent(n)local t={register=function()end};eventos[n]=t;return t end
local relogio=100000;os.mtime=function()return relogio end
MESSAGE_STATUS_CONSOLE_BLUE,TALKTYPE_MONSTER_SAY,TALKTYPE_SAY,CONST_ME_MAGIC_BLUE,TILESTATE_PROTECTIONZONE=1,2,3,4,5
configKeys={REMOVE_POTION_CHARGES=1,EMOTE_SPELLS=2};configManager={getBoolean=function()return false end}
function Tile()return{hasFlag=function()return false end}end
local magias={}
function Spell()return{cooldown=function()return 1000 end,groupCooldown=function()return 1000 end,range=function()return 7 end}end
local jogador={storage={},hp=1000,maxhp=1000,mana=1000,maxmana=1000,frascos={[7618]=1,[7620]=1},falas={},opcodes={},casts={}}
function jogador:getStorageValue(k)return self.storage[k] or -1 end
function jogador:setStorageValue(k,v)self.storage[k]=v end
function jogador:isUsingOtClient()return true end
function jogador:sendExtendedOpcode(_,v)self.opcodes[#self.opcodes+1]=v end
function jogador:sendTextMessage(_,v)self.msg=v end
function jogador:getId()return 1 end
function jogador:getLevel()return 1000 end
function jogador:getMagicLevel()return 50 end
function jogador:getInstantSpells()return magias end
function jogador:getVocation()return{getClientId=function()return 1 end}end
function jogador:getItemCount(id)return self.frascos[id] or 0 end
function jogador:getHealth()return self.hp end
function jogador:getMaxHealth()return self.maxhp end
function jogador:getMana()return self.mana end
function jogador:getMaxMana()return self.maxmana end
function jogador:addHealth(v)self.hp=self.hp+v;self.potsVida=(self.potsVida or 0)+1 end
function jogador:addMana(v)self.mana=self.mana+v;self.potsMana=(self.potsMana or 0)+1 end
function jogador:say()end
function jogador:getPosition()return{x=10,y=10,z=7,sendMagicEffect=function()end}end
function jogador:getTarget()return nil end
function jogador:castSpell(w)self.casts[#self.casts+1]=w;return w~='exura vita' end
Game={getPlayers=function()return{jogador}end};Player={castSpell=function()end}
dofile('servidor-imagem/extras/data/scripts/custom/jv_magias.lua')
local t=comandos['!autopocao'];local cura=comandos['!autocura'];local tick=globais.JVMagiasAutomaticas
local function executar()relogio=relogio+3000;tick.onThink(500)end
cura.onSay(jogador,'!autocura','off');t.onSay(jogador,'!autopocao','on')
t.onSay(jogador,'!autopocao','vida,75');t.onSay(jogador,'!autopocao','mana,60');cura.onSay(jogador,'!autocura','magia,85')
assert(jogador.storage[79012]==85 and jogador.storage[79013]==75 and jogador.storage[79014]==60)
assert(jogador.opcodes[#jogador.opcodes]=='limites,85,75,60')
assert(jogador.msg:find('85%%') and jogador.msg:find('75%%') and jogador.msg:find('60%%'))
t.onSay(jogador,'!autopocao','vida,101');assert(jogador.storage[79013]==75,'aceitou 101%')
eventos.JVMagiasPedido.onExtendedOpcode(jogador,79,'limite:mana:55');assert(jogador.storage[79014]==55)
eventos.JVMagiasPedido.onExtendedOpcode(jogador,79,'limite:vida:0');assert(jogador.storage[79013]==75)
jogador.hp=760;jogador.mana=560;executar();assert(not jogador.potsVida and not jogador.potsMana,'bebeu acima do limite')
jogador.hp=740;executar();assert(jogador.potsVida==1,'vida nao usou o limite')
jogador.hp=1000;jogador.mana=540;executar();assert(jogador.potsMana==1,'mana nao usou o limite')
-- A falta do patch de magia nao pode impedir a pocao automatica.
Player.castSpell=nil;jogador.hp=740;jogador.mana=1000;executar();assert(jogador.potsVida==2)
-- Uma cura indisponivel nao deve impedir a proxima cura, nem ficar 30s bloqueada.
Player.castSpell=function()end;t.onSay(jogador,'!autopocao','off');cura.onSay(jogador,'!autocura','on');t.onSay(jogador,'!autopocao','off')
magias={{words='exura vita',mana=100,level=1,mlevel=1},{words='exura gran',mana=50,level=1,mlevel=1}}
jogador.hp=800;jogador.mana=1000;executar()
assert(jogador.casts[1]=='exura vita' and jogador.casts[2]=='exura gran','nao tentou cura disponivel apos falha')
executar();assert(jogador.casts[3]=='exura vita','falha bloqueou magia por tempo excessivo')
-- Magia ofensiva automatica precisa de alvo monstro e mantem PvP separado.
cura.onSay(jogador,'!autocura','off')
magias={{words='exori mort',mana=20,level=1,mlevel=1}}
local alvo={isMonster=function()return true end,getHealth=function()return 100 end,getPosition=function()return{x=12,y=10,z=7}end}
function jogador:getTarget()return alvo end
Game.getSpectators=function()return{}end
comandos['!automagia'].onSay(jogador,'!automagia','on')
local quantidade=#jogador.casts;executar()
assert(#jogador.casts==quantidade+1 and jogador.casts[#jogador.casts]=='exori mort','nao lancou no monstro')
alvo.isMonster=function()return false end;quantidade=#jogador.casts;executar()
assert(#jogador.casts==quantidade,'lancou contra jogador')
print('OK: limites independentes, persistencia por personagem, validacao, pocoes e fallback de magia')
