-- Provas independentes do mapa antigo. Cada sala so abre depois do retorno e do bau.
local hub=dofile('data/lib/jv_progressao.lua').hub
local salas={
 {nome='Demon Helmet',lv=400,evo=1,meta=3,alvos={'Demon'},premio='Elmo das Cinzas',id=2493,arm=16,tier=1},
 {nome='Annihilator',lv=1000,evo=4,meta=6,alvos={'Demon','Juggernaut'},premio='Arma da classe IV',tier=4},
 {nome='Pits of Inferno',lv=1600,evo=5,meta=3,alvos={'Demon','Juggernaut','Devastador Astral'},selos=true,premio='Escudo dos Tres Selos',id=2522,def=80,tier=5},
}
local armas={'espada','arco','cetro','bastao'}
local pontos={{1,-6},{4,0},{1,6},{7,-6},{8,0},{7,6}}
local function pos(c,x,y)return Position(c.x+x,c.y+y,c.z)end
local function dentro(p,q)
 local a=p:getPosition()
 return a.z==q.c.z and math.max(math.abs(a.x-q.c.x),math.abs(a.y-q.c.y))<12
end
local function pode(p,q)return p:getLevel()>=q.lv and JV_EVOLUCAO.nivel(p)>=q.evo end
local function msg(p,t)p:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE,'[Classicas] '..t)end
local function progresso(p,q)
 local n=math.max(0,p:getStorageValue(q.key))
 if not q.selos then return math.min(q.meta,n) end
 local total=0
 for i=1,q.meta do if p:getStorageValue(q.key+i)==1 then total=total+1 end end
 return total
end
local function resumo(p,q)
 if p:getStorageValue(q.key+9)==1 then return 'Premio recebido.' end
 local n=progresso(p,q)
 if n>=q.meta then return 'Abra o bau a leste.' end
 local falta={}
 for i,nome in ipairs(q.alvos) do
  if not q.selos or p:getStorageValue(q.key+i)~=1 then falta[#falta+1]=nome end
 end
 return n..'/'..q.meta..(q.selos and ' selos. Falta derrotar um de cada: ' or ' abates na sala: ')..table.concat(falta,', ')
end
local morte=CreatureEvent('JVClassicasMorte')
function morte.onDeath(m,corpo,killer,maior)
 if m:getMaster() then return true end
 local function dono(a)
  if a and not a:isPlayer() then a=a:getMaster() end
  return a and a:isPlayer() and a or nil
 end
 local p=dono(maior) or dono(killer)
 if not p then return true end
 for _,q in ipairs(salas) do
  if q.ativa and dentro(m,q) then
   for _,slot in ipairs(q.slots) do
    if slot.id==m:getId() then
     local vistos={}
     local function contar(j)
      if not j or vistos[j:getGuid()] then return end
      vistos[j:getGuid()]=true
      if j:getHealth()<=0 or not dentro(j,q) or not pode(j,q) or progresso(j,q)>=q.meta then return end
      if q.selos then j:setStorageValue(q.key+slot.alvo,1)
      else j:setStorageValue(q.key,progresso(j,q)+1) end
      msg(j,q.nome..' - '..resumo(j,q))
     end
     contar(p)
     local grupo=p:getParty()
     if grupo then
      contar(grupo:getLeader())
      for _,j in ipairs(grupo:getMembers()) do contar(j) end
     end
     return true
    end
   end
  end
 end
 return true
end
morte:register()

local function criar(id,a,p)
 local t=Tile(p)
 if not t or not t:getGround() or t:getTopCreature() or #(t:getItems() or {})>0 then return end
 local item=Game.createItem(id,1,p)
 if item then item:setActionId(a);return true end
end
local function montar(i,q)
 local H=JV_ASCENSAO
 for _,nome in ipairs(q.alvos) do if not MonsterType(nome) then return false end end
 if not H.criarSala(q.c,12) or not criar(1387,48510+i,q.saida)
  or not criar(5675,48520+i,q.bau) or not criar(1387,48500+i,q.entrada) then return false end
 q.slots={}
 for j=1,q.meta do
  local k=(j-1)%#q.alvos+1
  local s={nome=q.alvos[k],alvo=k,hunt={respawn=35},pos=pos(q.c,pontos[j][1],pontos[j][2]),evento='JVClassicasMorte'}
  q.slots[j]=s
  H.slots[#H.slots+1]=s
 end
 return true
end
for i,q in ipairs(salas) do
 q.key=84200+(i-1)*10
 q.c=Position(46000+100*i,30000,7)
 q.entrada=pos(hub,6*(i-2),-5)
 q.saida=pos(q.c,-10,0)
 q.bau=pos(q.c,10,0)
end
local function estrutura(q,i)
 local function confere(posicao,id,aid)
  local t=Tile(posicao)
  local item=t and t:getItemById(id)
  return item and item:getActionId()==aid
 end
 return q.ativa and confere(q.entrada,1387,48500+i)
  and confere(q.saida,1387,48510+i) and confere(q.bau,5675,48520+i)
end
local inicio=GlobalEvent('JVClassicasInicio')
inicio:type('startup')
function inicio.onStartup()
 if not JV_ASCENSAO or not JV_ASCENSAO.hub then return true end
 for i,q in ipairs(salas) do
  q.ativa=montar(i,q)
  if not q.ativa then print('[Classicas] Indisponivel: '..q.nome) end
 end
 JV_ASCENSAO.repor()
 for i,q in ipairs(salas) do
  local vivos=0
  for _,s in ipairs(q.slots or {}) do if s.id and Monster(s.id) then vivos=vivos+1 end end
  print(string.format('[Classicas] %s - portais e bau %s, monstros %d/%d',q.nome,
   estrutura(q,i) and 'OK' or 'indisponiveis',vivos,q.meta))
 end
 return true
end
inicio:register()

local function mesmo(a,b)return a and a.x==b.x and a.y==b.y and a.z==b.z end
local passo=MoveEvent()
passo:type('stepin')
function passo.onStepIn(c,item,onde,antes)
 local p=c:getPlayer()
 if not p then return true end
 local aid=item:getActionId()
 local sair=aid>48510
 local q=salas[aid-(sair and 48510 or 48500)]
 if not q or not q.ativa or not mesmo(onde,sair and q.saida or q.entrada) then return true end
 local erro
 if p:isPzLocked() then erro='Espere terminar o bloqueio PvP.'
 elseif not sair and not pode(p,q) then erro='Requer level '..q.lv..' e Evolucao '..q.evo..'.' end
 if not erro then
  local destino=JV_ASCENSAO.livre(p,sair and pos(q.entrada,0,2) or pos(q.c,-8,0),2)
  if destino and p:teleportTo(destino) then
   if not sair then msg(p,q.nome..' - '..resumo(p,q)..' Volte pelo portal oeste.') end
   return true
  end
 end
 msg(p,erro or 'Destino ocupado. Tente novamente.')
 p:teleportTo(antes,true)
 return true
end
passo:aid(48501,48502,48503,48511,48512,48513)
passo:register()

local acao=Action()
function acao.onUse(p,item,onde)
 local q=salas[item:getActionId()-48520]
 if not q or not q.ativa or not mesmo(onde,q.bau) or not dentro(p,q) then return false end
 if not pode(p,q) then msg(p,'Confira os requisitos em !classicas.');return true end
 if p:getStorageValue(q.key+9)==1 or progresso(p,q)<q.meta then msg(p,resumo(p,q));return true end
 local bag=p:getSlotItem(CONST_SLOT_BACKPACK)
 if not bag or not bag:isContainer() then msg(p,'Equipe uma mochila.');return true end
 local premio
 if q.id then
  premio=Game.createItem(q.id,1)
  if premio then
   premio:setAttribute(ITEM_ATTRIBUTE_NAME,q.premio)
   premio:setAttribute(q.arm and ITEM_ATTRIBUTE_ARMOR or ITEM_ATTRIBUTE_DEFENSE,q.arm or q.def)
   premio:setCustomAttribute('jvAscensaoTier',q.tier)
   premio:setCustomAttribute('jvLootRaro',1)
  end
 elseif JV_ARSENAL then
  premio=JV_ARSENAL.criar(armas[p:getVocation():getClientId()],q.tier)
 end
 if not premio then msg(p,'Premio indisponivel. Seu progresso foi mantido.');return true end
 if bag:addItemEx(premio)~=RETURNVALUE_NOERROR then
  premio:remove();msg(p,'Libere espaco e capacidade e abra novamente.');return true
 end
 p:setStorageValue(q.key+9,1)
 msg(p,q.premio..' entregue na mochila.')
 return true
end
acao:aid(48521,48522,48523)
acao:register()

local guia=TalkAction('!classicas')
function guia.onSay(p)
 local linhas={'MISSOES CLASSICAS','Templo > Hunts Novas. Da chegada, ande 2 casas a direita e 8 ao norte. Portais da esquerda para a direita.','Apenas abates da sala contam. Grupo vivo na sala recebe junto. Bau a leste, retorno a oeste. Um premio por personagem em cada sala.'}
 for i,q in ipairs(salas) do
  linhas[#linhas+1]=q.nome..' - Lv '..q.lv..' / Evo '..q.evo..' - '..q.premio..'\n'..(estrutura(q,i) and resumo(p,q) or 'Sala indisponivel.')
 end
 p:showTextDialog(1950,table.concat(linhas,'\n\n'),false)
 return false
end
guia:register()
local rotulos=GlobalEvent('JVClassicasNomes')
function rotulos.onThink()
 for _,q in ipairs(salas) do if q.ativa then
  local function rotulo(posicao,nome)
   for _,p in ipairs(Game.getSpectators(posicao,false,true,7,7,7,7)) do
    p:say(nome,TALKTYPE_MONSTER_SAY,false,p,posicao)
   end
  end
  rotulo(q.entrada,q.nome..' '..q.lv)
  rotulo(q.saida,'Voltar')
  rotulo(q.bau,'Premio')
 end end
 return true
end
rotulos:interval(4500)
rotulos:register()
