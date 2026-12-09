-- Duas hunts adicionais, sem modificar o mapa existente.
local hunts={
 {nome='Fortaleza Astral',centro=Position(45000,30000,7),entrada=Position(29988,30005,7),level=1600,evo=4,tier=5,arsenalIndice=6,garantiaIndice=20,chance=0.015,respawn=50,monstros={'Vigia Astral','Devastador Astral'}},
 {nome='Abismo Eterno',centro=Position(45200,30000,7),entrada=Position(30012,30005,7),level=2600,evo=4,tier=6,arsenalIndice=7,garantiaIndice=21,chance=0.02,respawn=55,monstros={'Sentinela do Vazio','Tirano do Vazio'}},
}
local ativas={}
local function pos(p,x,y)return Position(p.x+x,p.y+y,p.z)end
local function portal(p,aid)
 local tile=Tile(p)
 if not tile or not tile:getGround() or tile:getTopCreature() or #(tile:getItems() or {})>0 then return nil end
 local item=Game.createItem(1387,1,p)
 if item then item:setActionId(aid) end
 return item
end
local inicio=GlobalEvent('JVHuntsAvancadasInicio');inicio:type('startup')
function inicio.onStartup()
 if not JV_ASCENSAO or not JV_ASCENSAO.hub then print('[Hunts avancadas] Sala de hunts indisponivel.');return true end
 for i,h in ipairs(hunts) do
  local ok=true
  for _,nome in ipairs(h.monstros) do if not MonsterType(nome) then ok=false end end
  local entrada=Tile(h.entrada)
  if not entrada or not entrada:getGround() or entrada:getTopCreature() or #(entrada:getItems() or {})>0 then ok=false end
  if ok and JV_ASCENSAO.salaLivre(h.centro,14) and JV_ASCENSAO.criarSala(h.centro,14) then
   local saida=portal(pos(h.centro,-12,0),48410+i)
   local dentro=saida and portal(h.entrada,48400+i)
   if dentro then
    ativas[i]=true
    for _,nome in ipairs(h.monstros) do JV_ASCENSAO.monstros[nome]=h end
    for n=1,20 do
     local col=(n-1)%5;local linha=math.floor((n-1)/5)
     JV_ASCENSAO.slots[#JV_ASCENSAO.slots+1]={hunt=h,nome=h.monstros[(n-1)%#h.monstros+1],pos=pos(h.centro,-7+col*4,-9+linha*5)}
    end
   else if saida then saida:remove() end;print('[Hunts avancadas] Portal indisponivel: '..h.nome) end
  else print('[Hunts avancadas] Area ou entrada indisponivel: '..h.nome) end
 end
 return true
end
inicio:register()
local passo=MoveEvent();passo:type('stepin')
function passo.onStepIn(c,item,position,origem)
 local p=c:getPlayer();if not p then return true end
 local aid=item:getActionId();local sair=aid>=48411;local i=sair and aid-48410 or aid-48400;local h=hunts[i]
 if not h or not ativas[i] or p:isPzLocked() or (not sair and (p:getLevel()<h.level or JV_EVOLUCAO.nivel(p)<h.evo)) then
  if h then p:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE,h.nome..': level '..h.level..' e Evolucao '..h.evo..'; sem bloqueio PvP.') end
  p:teleportTo(origem,true);return true
 end
 local centro=sair and Position(30000,30003,7) or pos(h.centro,-9,0)
 local destino=JV_ASCENSAO.livre(p,centro,2)
 if not destino or not p:teleportTo(destino) then p:teleportTo(origem,true) else destino:sendMagicEffect(CONST_ME_TELEPORT) end
 return true
end
passo:aid(48401,48402,48411,48412);passo:register()
local nomes=GlobalEvent('JVHuntsAvancadasNomes')
function nomes.onThink()
 for i,h in ipairs(hunts) do if ativas[i] then
  for _,p in ipairs(Game.getSpectators(h.entrada,false,true,7,7,7,7)) do p:say(h.nome..' Lv '..h.level,TALKTYPE_MONSTER_SAY,false,p,h.entrada) end
 end end
 return true
end
nomes:interval(3500);nomes:register()
