-- Selecao visual por instancia. A lista em lote continua independente.
JVQuadroVendas=JVQuadroVendas or {}
local Q=JVQuadroVendas
local OPCODE=81
local function enviar(s)
 local protocolo=g_game.getProtocolGame and g_game.getProtocolGame()
 if protocolo and protocolo.sendExtendedOpcode then pcall(function() protocolo:sendExtendedOpcode(OPCODE,s) end) end
end
local function textoSeguro(hex)
 if #hex%2~=0 or hex:find('[^%x]') then return '?' end
 return (hex:gsub('%x%x',function(h)return string.char(tonumber(h,16))end))
end
local function disponivel(w)return w and not w:isDestroyed()end
local function selecionados()
 local indices={}
 for n in pairs(Q.marcados or {}) do indices[#indices+1]=n end
 table.sort(indices)
 return indices
end
local function desenhar()
 if not disponivel(Q.janela) then return end
 local escolhidos=selecionados();local total=0
 for _,n in ipairs(escolhidos) do total=total+((Q.dados[n] and Q.dados[n].valor) or 0) end
 Q.info:setText((Q.origem=='depot' and 'Deposito' or 'Mochila')..' - pag. '..(Q.pagina or 1)..'/'..(Q.paginas or 1)..(Q.limitado and ' (limite 300)' or ''))
 if Q.token and Q.visiveis and #Q.visiveis==0 then Q.info:setText('Nenhum item disponivel neste recipiente.') end
 for i=1,5 do
  local linha=Q.linhas[i];local e=Q.visiveis and Q.visiveis[i]
  if e then
   linha.botao:show();linha.icone:show()
   local bonus=(e.plus>0 and not e.nome:match('%+'..e.plus..'$')) and (' +'..e.plus) or ((e.plus==0 and e.tier>0) and (' T'..e.tier) or '')
   linha.botao:setText((Q.marcados[e.indice] and '[X] ' or '[ ] ')..e.nome..bonus..' x'..e.quantidade..' - '..string.format('%.0f',e.valor)..' gp')
   pcall(function() linha.icone:setItemId(e.sprite) end)
  else linha.botao:hide();linha.icone:hide() end
 end
 if Q.revisando then Q.acao:setText('Confirmar '..#escolhidos..' por '..string.format('%.0f',total)..' gp')
 else Q.acao:setText('Revisar venda ('..#escolhidos..')') end
end
local function posicao(w,x,y,largura,altura)
 w:addAnchor(AnchorTop,'parent',AnchorTop);w:addAnchor(AnchorLeft,'parent',AnchorLeft)
 w:setMarginLeft(x);w:setMarginTop(y);w:setSize({width=largura,height=altura})
end
local function botao(w,texto,x,y,largura,altura,fn)
 local b=g_ui.createWidget('Button',w);posicao(b,x,y,largura,altura);b:setText(texto);b.onClick=fn;return b
end
function Q.abrirOrigem(origem)
 if not g_game.isOnline() then return end
 Q.origem=origem;Q.token=nil;Q.marcados={};Q.dados={};Q.visiveis={};Q.revisando=false
 desenhar();enviar('abrir:'..origem)
end
function Q.mudarPagina(delta)
 if not Q.token then return end
 local pagina=math.max(1,math.min(Q.paginas or 1,(Q.pagina or 1)+delta))
 if pagina~=(Q.pagina or 1) then enviar('pagina:'..Q.token..':'..pagina) end
end
function Q.marcar(i)
 local e=Q.visiveis and Q.visiveis[i]
 if not e or not Q.token then return end
 Q.marcados[e.indice]=not Q.marcados[e.indice] or nil
 Q.revisando=false;desenhar()
end
function Q.confirmar()
 if not Q.token then return end
 local itens=selecionados()
 if #itens==0 then Q.info:setText('Selecione ao menos um item.');return end
 if not Q.revisando then Q.revisando=true;desenhar();return end
 local textos={};for _,n in ipairs(itens) do textos[#textos+1]=tostring(n) end
 enviar('vender:'..Q.token..':'..table.concat(textos,','))
 Q.revisando=false;Q.token=nil;Q.info:setText('Aguardando o servidor...')
end
local function criar()
 if disponivel(Q.janela) then return Q.janela end
 local w
 if JVLayout and JVLayout.novaJanela then
  w=JVLayout.novaJanela('jvQuadroVendas','Quadro de vendas',270,288,'quadro_vendas')
 else
  w=g_ui.createWidget('MainWindow',rootWidget);w:setId('jvQuadroVendas');w:setText('Quadro de vendas');w:setSize({width=300,height=340})
 end
 Q.janela=w;Q.linhas={};Q.marcados={};Q.dados={};Q.visiveis={}
 botao(w,'Mochila',0,0,90,24,function()Q.abrirOrigem('mochila')end)
 botao(w,'Deposito',94,0,90,24,function()Q.abrirOrigem('depot')end)
 botao(w,'Fechar',188,0,80,24,function()if Q.token then enviar('fechar:'..Q.token..':0') end;Q.token=nil;w:hide()end)
 Q.info=g_ui.createWidget('Label',w);posicao(Q.info,0,27,268,20)
 for i=1,5 do
  local indice=i
  local b=botao(w,'',0,48+(i-1)*37,268,34,function()Q.marcar(indice)end)
  pcall(function()b:setTextOffset({x=14,y=0})end)
  local icone=g_ui.createWidget('Item',b);posicao(icone,2,1,30,30)
  pcall(function()icone:setVirtual(true)end);pcall(function()icone:setPhantom(true)end)
  Q.linhas[i]={botao=b,icone=icone}
 end
 botao(w,'<',0,235,40,24,function()Q.mudarPagina(-1)end)
 botao(w,'>',44,235,40,24,function()Q.mudarPagina(1)end)
 Q.acao=botao(w,'Revisar venda (0)',88,235,180,24,Q.confirmar)
 local ajuda=g_ui.createWidget('Label',w);posicao(ajuda,0,264,268,20);ajuda:setText('Selecione, revise e confirme a venda.')
 if JVLayout and JVLayout.terminarJanela then JVLayout.terminarJanela(w) end
 desenhar();return w
end
function Q.alternar()
 if not g_game.isOnline() then return end
 local w=criar()
 if w:isVisible() and Q.aberta then w:hide();Q.aberta=false;return end
 w:show();w:raise();Q.aberta=true;Q.abrirOrigem('mochila')
end
local function receber(_,opcode,buffer)
 if opcode~=OPCODE then return end
 if buffer=='vendido' or buffer=='expirou' or buffer=='erro' then
  Q.token=nil;Q.marcados={};Q.dados={};Q.visiveis={};Q.revisando=false;desenhar()
  if disponivel(Q.info) then Q.info:setText(buffer=='vendido' and 'Venda concluida. Atualize a origem.' or (buffer=='erro' and 'Venda nao concluida. Veja o registro.' or 'Itens mudaram. Atualize a origem.')) end
  return
 end
 local partes={};for p in tostring(buffer or ''):gmatch('[^|]+') do partes[#partes+1]=p end
 if partes[1]~='quadro' then return end
 local token,pagina,paginas,limite=tonumber(partes[2]),tonumber(partes[3]),tonumber(partes[4]),partes[5]
 local origem=partes[6]
 if not token or not pagina or not paginas or (origem~='mochila' and origem~='depot') or origem~=Q.origem then return end
 if Q.token and Q.token~=token then Q.marcados={};Q.dados={} end
 Q.token,Q.pagina,Q.paginas,Q.limitado=token,pagina,paginas,limite=='1';Q.visiveis={}
 for n=7,#partes do
  local a,b,c,d,e,f,h=partes[n]:match('^(%d+),(%d+),(%d+),(%d+),(%d+),(%d+),(%x*)$')
  if a then
   local registro={indice=tonumber(a),sprite=tonumber(b),quantidade=tonumber(c),valor=tonumber(d),plus=tonumber(e),tier=tonumber(f),nome=textoSeguro(h)}
   Q.visiveis[#Q.visiveis+1]=registro;Q.dados[registro.indice]=registro
  end
 end
 desenhar()
end
function Q.iniciar()
 if Q.ligado or not ProtocolGame or not ProtocolGame.registerExtendedOpcode then return end
 Q.ligado=true;ProtocolGame.registerExtendedOpcode(OPCODE,receber)
 pcall(function()
  local menu=modules.client_topmenu
  if menu and menu.addLeftGameButton then Q.botao=menu.addLeftGameButton('jvQuadroVenda','Quadro de vendas','/images/topbuttons/shop',Q.alternar,false,9) end
 end)
 connect(g_game,{onGameEnd=function()
  if disponivel(Q.janela) then pcall(function()Q.janela:destroy()end)end
  Q.janela,Q.aberta,Q.token,Q.marcados,Q.dados,Q.visiveis=nil,false,nil,{},{},{}
 end})
end
function Q.parar()
 if not Q.ligado then return end
 pcall(ProtocolGame.unregisterExtendedOpcode,OPCODE);Q.ligado=false
 if Q.botao then pcall(function()Q.botao:destroy()end);Q.botao=nil end
 if disponivel(Q.janela) then pcall(function()Q.janela:destroy()end)end
 Q.janela=nil
end
