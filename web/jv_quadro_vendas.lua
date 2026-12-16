-- Selecao visual por instancia. A lista em lote continua independente.
-- "Iguais" marca todas as pecas iguais a da linha; "Todos" marca o loot comum;
-- "Vender tudo" marca o loot comum e ja mostra o total para confirmar.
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
local function agoraMs()
 if g_clock and g_clock.millis then return g_clock.millis() end
 return os.time()*1000
end
-- 1234567 -> 1.234.567
local function ouro(v)
 local s=string.format('%.0f',v or 0)
 local r=s:reverse():gsub('(%d%d%d)','%1.'):reverse()
 return (r:gsub('^%.',''))
end
-- Valor curto para caber na linha: 15.000 -> 15k, 1.500.000 -> 1,5kk
local function curto(v)
 v=v or 0
 if v>=1000000 then return (string.format('%.1f',v/1000000):gsub('%.0$',''):gsub('%.',','))..'kk' end
 if v>=10000 then return math.floor(v/1000)..'k' end
 return ouro(v)
end
-- Mapa do servidor (todas as pecas): so vale para a abertura atual.
local function mapaAtual()
 if Q.mapa and Q.token and Q.mapa.token==Q.token then return Q.mapa end
end
local function valorDe(n)
 local m=mapaAtual()
 if m and m.itens[n] then return m.itens[n].valor end
 return (Q.dados[n] and Q.dados[n].valor) or 0
end
local function selecionados()
 local indices={}
 for n in pairs(Q.marcados or {}) do indices[#indices+1]=n end
 table.sort(indices)
 return indices
end
local function desenhar()
 if not disponivel(Q.janela) then return end
 local escolhidos=selecionados();local total=0
 for _,n in ipairs(escolhidos) do total=total+valorDe(n) end
 local m=mapaAtual()
 Q.info:setText((Q.origem=='depot' and 'Deposito' or 'Mochila')..' - pag. '..(Q.pagina or 1)..'/'..(Q.paginas or 1)..
  (m and (' - '..m.n..' itens') or '')..(Q.limitado and ' (limite 300)' or ''))
 if Q.token and Q.visiveis and #Q.visiveis==0 then Q.info:setText('Nenhum item disponivel neste recipiente.') end
 for i=1,5 do
  local linha=Q.linhas[i];local e=Q.visiveis and Q.visiveis[i]
  if e then
   linha.botao:show();linha.icone:show();linha.iguais:show()
   local bonus=(e.plus>0 and not e.nome:match('%+'..e.plus..'$')) and (' +'..e.plus) or ((e.plus==0 and e.tier>0) and (' T'..e.tier) or '')
   linha.botao:setText((Q.marcados[e.indice] and '[X] ' or '[ ] ')..e.nome..bonus..(e.quantidade>1 and (' x'..e.quantidade) or '')..' - '..curto(e.valor))
   pcall(function() linha.icone:setItemId(e.sprite) end)
  else linha.botao:hide();linha.icone:hide();linha.iguais:hide() end
 end
 if Q.revisando then Q.acao:setText('Confirmar '..#escolhidos..' por '..ouro(total)..' gp')
 else Q.acao:setText('Revisar venda ('..#escolhidos..')') end
 if disponivel(Q.ajuda) then Q.ajuda:setText(Q.aviso or 'Toque para marcar. Iguais marca todas as pecas iguais.') end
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
 Q.origem=origem;Q.token=nil;Q.marcados={};Q.dados={};Q.visiveis={};Q.revisando=false;Q.mapa=nil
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
 Q.revisando=false;Q.aviso=nil;desenhar()
end
-- Marca (ou desmarca, se ja estavam todas marcadas) as pecas iguais a da linha.
function Q.iguais(i)
 local e=Q.visiveis and Q.visiveis[i]
 if not e or not Q.token then return end
 local alvo={};local m=mapaAtual()
 if m and m.itens[e.indice] then
  local g=m.itens[e.indice].grupo
  for n,r in pairs(m.itens) do if r.grupo==g then alvo[#alvo+1]=n end end
 else
  for n,r in pairs(Q.dados) do
   if r.sprite==e.sprite and r.nome==e.nome and r.plus==e.plus and r.tier==e.tier then alvo[#alvo+1]=n end
  end
 end
 local todas=true
 for _,n in ipairs(alvo) do if not Q.marcados[n] then todas=false;break end end
 for _,n in ipairs(alvo) do Q.marcados[n]=(not todas) or nil end
 Q.revisando=false
 Q.aviso=(todas and 'Desmarcadas ' or 'Marcadas ')..#alvo..' pecas iguais a '..e.nome..'.'
 desenhar()
end
-- Loot comum: sem moedas, runas, pocoes, municao, ferramentas, aprimorados e raros.
local function marcarComuns()
 Q.marcados={};local n,fora=0,0
 local m=mapaAtual()
 if m then
  for k,r in pairs(m.itens) do if r.tipo==0 then Q.marcados[k]=true;n=n+1 else fora=fora+1 end end
 else
  for k,r in pairs(Q.dados) do if r.plus==0 and r.tier==0 then Q.marcados[k]=true;n=n+1 else fora=fora+1 end end
 end
 return n,fora
end
local function avisoFora(fora)
 return fora>0 and (' '..fora..' ficaram de fora: moedas, runas, pocoes, ferramentas e raros.') or ''
end
function Q.todos()
 if not Q.token then return end
 local n,fora=marcarComuns();Q.revisando=false
 Q.aviso=n..' marcados.'..avisoFora(fora)
 desenhar()
end
function Q.limpar()
 Q.marcados={};Q.revisando=false;Q.aviso='Selecao limpa.';desenhar()
end
function Q.venderTudo()
 if not Q.token then return end
 local n,fora=marcarComuns()
 if n==0 then Q.revisando=false;Q.aviso='Nenhum loot comum para vender.'..avisoFora(fora);desenhar();return end
 Q.revisando=true;Q.aviso='Confira o total e toque em Confirmar.'..avisoFora(fora)
 desenhar()
end
function Q.confirmar()
 if not Q.token then return end
 local itens=selecionados()
 if #itens==0 then Q.aviso='Selecione ao menos um item.';desenhar();return end
 if not Q.revisando then Q.revisando=true;Q.aviso='Confira o total e toque em Confirmar.';desenhar();return end
 local textos={};for _,n in ipairs(itens) do textos[#textos+1]=tostring(n) end
 enviar('vender:'..Q.token..':'..table.concat(textos,','))
 Q.pendente=Q.token;Q.revisando=false;Q.token=nil;Q.info:setText('Aguardando o servidor...')
end
local function fechar()
 if Q.token then enviar('fechar:'..Q.token..':0') end
 Q.token=nil;Q.aberta=false
 if disponivel(Q.janela) then Q.janela:hide() end
end
local function criar()
 if disponivel(Q.janela) then return Q.janela end
 local w
 if JVLayout and JVLayout.novaJanela then
  w=JVLayout.novaJanela('jvQuadroVendas','Quadro de vendas',270,322,'quadro_vendas',fechar)
 else
  w=g_ui.createWidget('MainWindow',rootWidget);w:setId('jvQuadroVendas');w:setText('Quadro de vendas');w:setSize({width=300,height=376})
 end
 Q.janela=w;Q.linhas={};Q.marcados={};Q.dados={};Q.visiveis={}
 botao(w,'Mochila',0,0,90,24,function()Q.aviso=nil;Q.abrirOrigem('mochila')end)
 botao(w,'Deposito',94,0,90,24,function()Q.aviso=nil;Q.abrirOrigem('depot')end)
 Q.botaoFechar=botao(w,'Fechar',188,0,80,24,fechar)
 Q.info=g_ui.createWidget('Label',w);posicao(Q.info,0,27,268,20)
 for i=1,5 do
  local indice=i
  local b=botao(w,'',0,48+(i-1)*37,214,34,function()Q.marcar(indice)end)
  -- texto alinhado a esquerda (depois do icone): o [X] sempre aparece
  pcall(function()b:setTextAlign(AlignLeftCenter or AlignLeft)end);pcall(function()b:setTextOffset({x=44,y=0})end)
  local icone=g_ui.createWidget('Item',b);posicao(icone,2,1,30,30)
  pcall(function()icone:setVirtual(true)end);pcall(function()icone:setPhantom(true)end)
  local iguais=botao(w,'Iguais',218,48+(i-1)*37,50,34,function()Q.iguais(indice)end)
  Q.linhas[i]={botao=b,icone=icone,iguais=iguais}
 end
 botao(w,'<',0,235,40,24,function()Q.mudarPagina(-1)end)
 botao(w,'>',44,235,40,24,function()Q.mudarPagina(1)end)
 Q.acao=botao(w,'Revisar venda (0)',88,235,180,24,Q.confirmar)
 Q.botaoTodos=botao(w,'Todos',0,263,86,24,Q.todos)
 Q.botaoLimpar=botao(w,'Limpar',90,263,86,24,Q.limpar)
 Q.botaoTudo=botao(w,'Vender tudo',180,263,88,24,Q.venderTudo)
 Q.ajuda=g_ui.createWidget('Label',w);posicao(Q.ajuda,0,291,268,30)
 pcall(function()Q.ajuda:setTextWrap(true)end)
 if JVLayout and JVLayout.terminarJanela then JVLayout.terminarJanela(w) end
 desenhar();return w
end
function Q.alternar()
 if not g_game.isOnline() then return end
 local w=criar()
 if w:isVisible() and Q.aberta then fechar();return end
 w:show();w:raise();Q.aberta=true;Q.aviso=nil;Q.abrirOrigem('mochila')
 if JVLayout and JVLayout.dentroDaTela then pcall(JVLayout.dentroDaTela,w) end
 -- registro para o teste do navegador: posicao da janela e dos botoes novos
 if scheduleEvent and g_logger then scheduleEvent(function()
  if not disponivel(Q.janela) or not Q.janela:isVisible() then return end
  local function r(x) local q=(x and not x:isDestroyed()) and x:getRect() or {x=0,y=0,width=0,height=0};return string.format('%d,%d,%d,%d',q.x,q.y,q.width,q.height) end
  local s=rootWidget:getSize()
  g_logger.info(string.format('JV_QUADRO aberta root=%d,%d janela=%s tudo=%s iguais=%s fechar=%s',s.width,s.height,r(Q.janela),r(Q.botaoTudo),r(Q.linhas[1] and Q.linhas[1].iguais),r(Q.botaoFechar)))
 end,400) end
end
-- Depois de vender (ou se os itens mudaram), recarrega a origem sozinho.
local function recarregar(aviso)
 Q.aviso=aviso
 if disponivel(Q.janela) and Q.janela:isVisible() and Q.aberta and Q.origem and agoraMs()-(Q.ultimaRecarga or -10000)>=1500 then
  Q.ultimaRecarga=agoraMs();Q.abrirOrigem(Q.origem);return true
 end
end
local function receber(_,opcode,buffer)
 if opcode~=OPCODE then return end
 if buffer=='vendido' or buffer=='expirou' or buffer=='erro' then
  Q.token=nil;Q.pendente=nil;Q.marcados={};Q.dados={};Q.visiveis={};Q.revisando=false;Q.mapa=nil
  local aviso=buffer=='vendido' and 'Venda concluida! Lista atualizada.' or (buffer=='erro' and 'Venda nao concluida. Veja a mensagem no chat.' or 'Os itens mudaram: lista atualizada.')
  if buffer=='erro' or not recarregar(aviso) then
   Q.aviso=aviso;desenhar()
   if disponivel(Q.info) then Q.info:setText(buffer=='vendido' and 'Venda concluida. Toque em Mochila ou Deposito.' or (buffer=='erro' and 'Venda nao concluida.' or 'Itens mudaram. Toque em Mochila ou Deposito.')) end
  end
  return
 end
 local partes={};for p in tostring(buffer or ''):gmatch('[^|]+') do partes[#partes+1]=p end
 if partes[1]=='espera' then
  -- Intervalo entre vendas: a selecao continua; basta confirmar de novo.
  local token,resta=tonumber(partes[2]),tonumber(partes[3]) or 0
  if token and token==Q.pendente then
   Q.token=token;Q.pendente=nil;Q.revisando=true
   Q.aviso='Aguarde '..resta..' s e toque em Confirmar de novo.';desenhar()
  end
  return
 end
 if partes[1]=='mapa' then
  local token,origem=tonumber(partes[2]),partes[3]
  if not token or origem~=Q.origem then return end
  local m={token=token,origem=origem,itens={},n=0}
  for entrada in tostring(partes[4] or ''):gmatch('[^;]+') do
   m.n=m.n+1
   local v,g,t=entrada:match('^(%d+),(%d+),(%d+)$')
   if v then m.itens[m.n]={valor=tonumber(v),grupo=tonumber(g),tipo=tonumber(t)} end
  end
  Q.mapa=m;desenhar()
  return
 end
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
  Q.janela,Q.aberta,Q.token,Q.pendente,Q.marcados,Q.dados,Q.visiveis,Q.mapa,Q.aviso=nil,false,nil,nil,{},{},{},nil,nil
 end})
end
function Q.parar()
 if not Q.ligado then return end
 pcall(ProtocolGame.unregisterExtendedOpcode,OPCODE);Q.ligado=false
 if Q.botao then pcall(function()Q.botao:destroy()end);Q.botao=nil end
 if disponivel(Q.janela) then pcall(function()Q.janela:destroy()end)end
 Q.janela=nil
end
