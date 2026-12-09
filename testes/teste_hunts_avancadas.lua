dofile('testes/teste_progressao.lua')
local T=JV_TEST_PROGRESSAO
local movimento
function MoveEvent() movimento={type=function()end,aid=function()end,register=function()end};return movimento end
local inicioSlots=#JV_ASCENSAO.slots
dofile('data/scripts/custom/jv_hunts_avancadas.lua')
T.globais.JVHuntsAvancadasInicio.onStartup()
assert(#JV_ASCENSAO.slots==inicioSlots+40,'hunts nao criaram 40 monstros')
for i,nome in ipairs({'Vigia Astral','Devastador Astral','Sentinela do Vazio','Tirano do Vazio'}) do
 assert(JV_ASCENSAO.monstros[nome],nome..' nao registrado')
end
for i,x in ipairs({29988,30012}) do
 local portal=assert(Tile(Position(x,30005,7)):getItemById(1387))
 assert(portal:getActionId()==48400+i)
 local p=T.player();p.nivel=({1600,2600})[i];p.dados[T.P.storage]=4
 movimento.onStepIn(p,portal,Position(x,30005,7),Position(x,30004,7))
 assert(p:getPosition().x==({44991,45191})[i],'teleporte de ida falhou')
 local saida=assert(Tile(Position(({44988,45188})[i],30000,7)):getItemById(1387))
 movimento.onStepIn(p,saida,p:getPosition(),p:getPosition())
 assert(p:getPosition().x==30000 and p:getPosition().y==30003,'teleporte de volta falhou')
 p.nivel=p.nivel-1
 movimento.onStepIn(p,portal,Position(x,30005,7),Position(x,30004,7))
 assert(p:getPosition().x==x and p:getPosition().y==30004,'entrada sem level')
end
JV_ASCENSAO.repor()
for i=inicioSlots+1,#JV_ASCENSAO.slots do assert(JV_ASCENSAO.slots[i].id,'monstro nao criado') end
print('OK: 40 monstros, quatro especies, ida, volta e limite de nivel')
