local callback,fim,posto,recebido
local slot={item={getItemId=function()return 0 end},getId=function()return '1.1' end}
local mapping={hotkey='F1'} -- slot com tecla configurada, ainda sem acao
local api={getMapping=function()return mapping end,createOrUpdateText=function(_,_,text,automatico)
 posto=text;assert(automatico);mapping.actionsetting={chatText=text,sendAutomatically=automatico}
end,saveData=function()end}
modules={game_actionbar={actionBars={{tabBar={getChildren=function()return{slot}end}}},ApiJson=api,updateButton=function()end,
 setJVKnownSpells=function(t) recebido=t end}}
ProtocolGame={registerExtendedOpcode=function(op,cb)assert(op==77);callback=cb end}
g_game={getCharacterName=function()return'Teste' end}
g_settings={getNode=function()return{}end,setNode=function()end,save=function()end}
g_logger={info=function()end}
function connect(_,events) if events.onGameEnd then fim=events.onGameEnd end end
function scheduleEvent()end
function cycleEvent()end
function removeEvent()end
JVBarra=nil
dofile('web/jv_barra.lua')
JVBarra.iniciar()
callback(nil,77,'exori;attack;35|exura gran;healing;20')
assert(recebido['exori'] and recebido['exura gran'],'lista nao foi passada ao cliente')
assert(not recebido['exori con'],'incluiu magia nao enviada pelo servidor')
assert(posto=='exura gran','nao preencheu slot com tecla configurada e sem acao')
fim()
assert(recebido==nil and JVBarra.conhecidas==nil,'lista da sessao anterior nao foi removida')
print('OK: lista de magias, slot com hotkey sem acao e troca de sessao')
