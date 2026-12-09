local callback,eventos,enviados={},nil,{}
local W={};W.__index=W
function W:new()return setmetatable({visible=true,destroyed=false},self)end
function W:setId(v)self.id=v end;function W:setText(v)self.texto=v end
function W:setSize(v)self.size=v end;function W:addAnchor()end
function W:setMarginLeft()end;function W:setMarginTop()end
function W:setItemId(v)self.item=v end;function W:setVirtual()end;function W:setPhantom()end
function W:setTextOffset()end;function W:show()self.visible=true end;function W:hide()self.visible=false end
function W:raise()end;function W:isVisible()return self.visible end;function W:isDestroyed()return self.destroyed end
function W:destroy()self.destroyed=true end
rootWidget=W:new();AnchorTop,AnchorLeft=1,2
g_ui={createWidget=function()return W:new()end}
g_game={isOnline=function()return true end,getProtocolGame=function()return{sendExtendedOpcode=function(_,op,s)assert(op==81);enviados[#enviados+1]=s end}end}
ProtocolGame={registerExtendedOpcode=function(op,f)assert(op==81);callback=f end,unregisterExtendedOpcode=function()end}
modules={};JVLayout={novaJanela=function()return W:new()end,terminarJanela=function()end}
function connect(_,e)eventos=e end
dofile('web/jv_quadro_vendas.lua');JVQuadroVendas.iniciar();local Q=JVQuadroVendas
Q.alternar();assert(enviados[#enviados]=='abrir:mochila')
callback(nil,81,'quadro|8|1|1|0|mochila|1,2500,1,12000,8,4,457370616461202B38|2,2600,2,500,0,0,4974656D')
assert(Q.linhas[1].icone.item==2500 and Q.linhas[1].botao.texto:find('Espada %+8'))
assert(not Q.linhas[1].botao.texto:find('%+8 %+8'),'nivel duplicado')
Q.linhas[1].botao.onClick();assert(Q.marcados[1] and not Q.marcados[2])
Q.acao.onClick();assert(Q.revisando and Q.acao.texto:find('12000') and enviados[#enviados]=='abrir:mochila','vendeu sem revisao')
Q.acao.onClick();assert(enviados[#enviados]=='vender:8:1' and not Q.token,'confirmacao incorreta')
callback(nil,81,'vendido');assert(not Q.marcados[1] and Q.info.texto:find('concluida'))
Q.abrirOrigem('depot');assert(enviados[#enviados]=='abrir:depot')
callback(nil,81,'quadro|9|1|1|0|mochila|1,2500,1,1,0,0,41')
assert(not Q.token,'resposta atrasada trocou origem')
callback(nil,81,'quadro|10|1|1|0|depot|1,2500,1,1,0,0,41');Q.linhas[1].botao.onClick();Q.acao.onClick();Q.acao.onClick()
callback(nil,81,'erro');assert(Q.info.texto:find('nao concluida'),'erro sem retorno visual')
eventos.onGameEnd();assert(not Q.janela and not Q.token,'vazou sessao')
JVLayout=nil;Q.alternar();assert(Q.janela and Q.janela.size.width==300 and Q.janela.size.height==340, 'janela PC/Android indisponivel')
print('OK: quadro visual, imagens, selecao por peca, revisao, deposito e erro')
