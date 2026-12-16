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
Q.acao.onClick();assert(Q.revisando and Q.acao.texto:find('12.000',1,true) and enviados[#enviados]=='abrir:mochila','vendeu sem revisao')
Q.acao.onClick();assert(enviados[#enviados]=='vender:8:1' and not Q.token,'confirmacao incorreta')
callback(nil,81,'vendido');assert(not Q.marcados[1] and Q.ajuda.texto:find('concluida') and enviados[#enviados]=='abrir:mochila','sem recarga apos vender')
Q.abrirOrigem('depot');assert(enviados[#enviados]=='abrir:depot')
callback(nil,81,'quadro|9|1|1|0|mochila|1,2500,1,1,0,0,41')
assert(not Q.token,'resposta atrasada trocou origem')
callback(nil,81,'quadro|10|1|1|0|depot|1,2500,1,1,0,0,41');Q.linhas[1].botao.onClick();Q.acao.onClick();Q.acao.onClick()
callback(nil,81,'erro');assert(Q.info.texto:find('nao concluida'),'erro sem retorno visual')
eventos.onGameEnd();assert(not Q.janela and not Q.token,'vazou sessao')
-- Iguais, Todos, Limpar e Vender tudo usam o mapa (todas as paginas).
eventos.onGameEnd();Q.alternar();assert(enviados[#enviados]=='abrir:mochila')
callback(nil,81,'quadro|20|1|2|0|mochila|1,2500,1,100,0,0,41|2,2600,1,50,0,0,42|3,2500,1,100,0,0,41|4,2700,1,10,0,0,43|5,2800,1,900,3,0,44')
callback(nil,81,'mapa|20|mochila|100,1,0;50,2,0;100,1,0;10,3,3;900,4,1;100,1,0;7,5,0')
assert(Q.info.texto:find('7 itens'),'total de itens do mapa')
assert(Q.linhas[1].iguais.visible,'botao iguais oculto')
Q.linhas[1].iguais.onClick()
assert(Q.marcados[1] and Q.marcados[3] and Q.marcados[6] and not Q.marcados[2],'iguais nao marcou a outra pagina')
Q.acao.onClick();assert(Q.acao.texto:find('Confirmar 3 por 300 gp',1,true),'total dos iguais: '..Q.acao.texto)
Q.linhas[1].iguais.onClick();assert(not Q.marcados[1] and not Q.marcados[3] and not Q.marcados[6] and not Q.revisando,'iguais nao desmarcou')
Q.botaoTodos.onClick()
assert(Q.marcados[1] and Q.marcados[2] and Q.marcados[3] and Q.marcados[6] and Q.marcados[7] and not Q.marcados[4] and not Q.marcados[5],'todos marcou suprimento ou raro')
assert(Q.ajuda.texto:find('2 ficaram de fora',1,true),'aviso dos protegidos')
Q.botaoLimpar.onClick();assert(next(Q.marcados)==nil,'limpar')
Q.botaoTudo.onClick();assert(Q.revisando and Q.acao.texto:find('Confirmar 5 por 357 gp',1,true),'vender tudo sem revisao: '..Q.acao.texto)
Q.acao.onClick();assert(enviados[#enviados]=='vender:20:1,2,3,6,7' and not Q.token,'vender tudo enviou: '..enviados[#enviados])
callback(nil,81,'espera|20|7');assert(Q.token==20 and Q.revisando and Q.ajuda.texto:find('7 s',1,true),'intervalo perdeu a selecao')
Q.acao.onClick();assert(enviados[#enviados]=='vender:20:1,2,3,6,7','confirmar de novo apos intervalo')
callback(nil,81,'mapa|99|depot|1,1,0');assert(Q.mapa.token==20,'mapa de outra origem aceito')
JVLayout=nil;eventos.onGameEnd();Q.alternar();assert(Q.janela and Q.janela.size.width==300 and Q.janela.size.height==376, 'janela PC/Android indisponivel')
print('OK: quadro visual, imagens, selecao por peca, iguais, todos, vender tudo, intervalo, revisao, deposito e erro')
