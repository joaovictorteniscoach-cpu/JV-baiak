-- Quadro visual de venda: selecao explicita por instancia, separada da lista em lote.
local Q={sessoes={},sequencia=0}
local OPCODE,MAX_ITENS,POR_PAGINA,VALIDADE,ESPERA=81,300,5,180,79005
local MSG=MESSAGE_STATUS_CONSOLE_BLUE
local function msg(p,s)p:sendTextMessage(MSG,'[Quadro de venda] '..s)end
local function enviar(p,s)if p:isUsingOtClient() then p:sendExtendedOpcode(OPCODE,s) end end
local function codificar(s)
 return (tostring(s or ''):sub(1,100):gsub('.',function(c)return string.format('%02X',c:byte()) end))
end
local function obterRaiz(p,origem)
 if origem=='mochila' then return p:getSlotItem(CONST_SLOT_BACKPACK) end
 if origem=='depot' then local t=p:getTown();return t and p:getDepotChest(t:getId(),false) end
end
-- Mesmas imagens 8.60 das armas da Ascensao enviadas pelo patch do motor.
local visuais={
 espada={2400,7383,7417,7418,2400},machado={8925,2431,7412,7434,8925},
 martelo={2421,7422,7437,7415,2421},arco={8854,2456,7438,8857,8854},
 besta={8851,2455,8849,8850,8851},cetro={8922,2188,2189,8921,8922},
 bastao={2183,2186,8911,8912,2183},
}
local function sprite(item)
 local tag=item:getCustomAttribute('jvarmaid')
 if type(tag)=='string' then
  local chave,n=tag:match('^(%a+):([1-4])$')
  local v=visuais[chave]
  if v and item:getId()==v[1] then
   local tipo=ItemType(v[tonumber(n)+1]);local id=tipo and tipo:getClientId()
   if id and id>0 then return id end
  end
 end
 return item:getType():getClientId()
end
local function assinatura(item)
 local atributos={ITEM_ATTRIBUTE_NAME,ITEM_ATTRIBUTE_ATTACK,ITEM_ATTRIBUTE_DEFENSE,ITEM_ATTRIBUTE_ARMOR,ITEM_ATTRIBUTE_DESCRIPTION}
 local partes={item:getId(),item:getCount(),item:getWorth()}
 for _,a in ipairs(atributos) do partes[#partes+1]=item:getAttribute(a) or '' end
 for _,k in ipairs({'jvPlus','jvAscensaoTier','jvarmaid','jvLootRaro','jvPlusBaseAtk','jvPlusBaseDef','jvPlusBaseArm'}) do
  partes[#partes+1]=item:getCustomAttribute(k) or ''
 end
 for i=1,#partes do partes[i]=tostring(partes[i]);partes[i]=#partes[i]..':'..partes[i] end
 return table.concat(partes,'|')
end
local function vendavel(item)
 if not item:isContainer() then return true end
 return item:getSize()==0 and item:getType():isPickupable()
end
local function resolver(raiz,caminho)
 local c=raiz
 for i,n in ipairs(caminho) do
  if not c or not c:isContainer() then return nil end
  local item=c:getItem(n)
  if i==#caminho then return item end
  c=item
 end
end
local function paginar(p,s,pagina)
 local total=math.max(1,math.ceil(#s.itens/POR_PAGINA))
 pagina=math.max(1,math.min(total,pagina))
 local raiz=obterRaiz(p,s.origem)
 if not raiz or raiz~=s.raiz then Q.sessoes[p:getId()]=nil;enviar(p,'expirou');return end
 local linhas={'quadro',s.token,pagina,total,s.limite and 1 or 0,s.origem}
 for n=(pagina-1)*POR_PAGINA+1,math.min(#s.itens,pagina*POR_PAGINA) do
  local e=s.itens[n]
  local item=resolver(raiz,e.caminho)
  if not item or item~=e.ref or not vendavel(item) or assinatura(item)~=e.marca then
   Q.sessoes[p:getId()]=nil;enviar(p,'expirou');return
  end
  if not e.valor then e.valor,e.quantidade=JV_HUNT.precoVenda(item,s.cache) end
  linhas[#linhas+1]=table.concat({n,e.sprite,e.quantidade,string.format('%.0f',e.valor),e.plus,e.tier,codificar(e.nome)},',')
 end
 enviar(p,table.concat(linhas,'|'))
end
local function abrir(p,origem)
 local raiz=obterRaiz(p,origem)
 if not raiz or not raiz:isContainer() or not JV_HUNT or not JV_HUNT.precoVenda then msg(p,'Mochila ou deposito indisponivel.');enviar(p,'erro');return end
 local itens={}
 local truncado=false
 local function percorrer(c,caminho,profundidade)
  if profundidade>12 then truncado=true;return end
  for i=0,c:getSize()-1 do
   local item=c:getItem(i)
   if item then
    local pth={unpack(caminho)};pth[#pth+1]=i
    if item:isContainer() and not vendavel(item) then percorrer(item,pth,profundidade+1)
    else
     local plus=math.max(0,math.min(8,math.floor(tonumber(item:getCustomAttribute('jvPlus') or 0) or 0)))
     local tier=math.max(0,math.min(8,math.floor(tonumber(item:getCustomAttribute('jvAscensaoTier') or 0) or 0)))
     local especial=plus>0 or tier>0 or item:getCustomAttribute('jvarmaid')~=nil
     local indice
     if #itens<MAX_ITENS then indice=#itens+1
     else
      truncado=true
      if especial then for n=#itens,1,-1 do if not itens[n].especial then indice=n;break end end end
     end
     if indice then
      local nome=item:getAttribute(ITEM_ATTRIBUTE_NAME)
      if not nome or nome=='' then nome=item:getType():getName() end
      itens[indice]={ref=item,caminho=pth,marca=assinatura(item),especial=especial,
       sprite=sprite(item),nome=nome,plus=plus,tier=tier}
     end
    end
   end
  end
 end
 percorrer(raiz,{},0)
 Q.sequencia=Q.sequencia+1
 local s={token=Q.sequencia,raiz=raiz,origem=origem,itens=itens,cache={mercado={}},limite=truncado,expira=os.time()+VALIDADE}
 local cid=p:getId()
 Q.sessoes[cid]=s
 local token=s.token
 if addEvent then addEvent(function() local atual=Q.sessoes[cid];if atual and atual.token==token then Q.sessoes[cid]=nil end end,(VALIDADE+1)*1000) end
 paginar(p,s,1)
end
local function vender(p,s,indices)
 if p:getStorageValue(ESPERA)>os.time() then msg(p,'Aguarde o intervalo de venda.');Q.sessoes[p:getId()]=nil;enviar(p,'erro');return end
 local raiz=obterRaiz(p,s.origem)
 if not raiz or raiz~=s.raiz then msg(p,'O recipiente mudou. Atualize o quadro.');Q.sessoes[p:getId()]=nil;enviar(p,'expirou');return end
 local escolhidos,vistos,cache={}, {},{mercado={}}
 for codigo in indices:gmatch('[^,]+') do
  local n=tonumber(codigo)
  if not n or n~=math.floor(n) or n<1 or n>#s.itens or vistos[n] then msg(p,'Selecao invalida.');Q.sessoes[p:getId()]=nil;enviar(p,'erro');return end
  vistos[n]=true
  local e=s.itens[n];local item=resolver(raiz,e.caminho)
  if not item or item~=e.ref or not vendavel(item) or assinatura(item)~=e.marca then
   msg(p,'Os itens mudaram. Atualize o quadro antes de vender.');Q.sessoes[p:getId()]=nil;enviar(p,'expirou');return
  end
  local valor,qtd=JV_HUNT.precoVenda(item,cache)
  if valor~=e.valor or qtd~=e.quantidade then msg(p,'O preco mudou. Atualize o quadro antes de vender.');Q.sessoes[p:getId()]=nil;enviar(p,'expirou');return end
  escolhidos[#escolhidos+1]={item=item,valor=valor,qtd=qtd}
 end
 if #escolhidos==0 or #escolhidos>MAX_ITENS then msg(p,'Selecione pelo menos um item.');Q.sessoes[p:getId()]=nil;enviar(p,'erro');return end
 local soma=0
 for _,e in ipairs(escolhidos) do soma=soma+e.valor end
 if soma<0 or soma>9007199254740991-p:getBankBalance() then msg(p,'A venda ultrapassaria o limite seguro do banco.');Q.sessoes[p:getId()]=nil;enviar(p,'erro');return end
 -- Guarda as referencias apenas nesta chamada; cada item foi localizado e validado agora.
 local ouro,n=0,0
 for _,e in ipairs(escolhidos) do if e.item:remove() then ouro=ouro+e.valor;n=n+e.qtd end end
 Q.sessoes[p:getId()]=nil
 if n>0 then
  p:setBankBalance(p:getBankBalance()+ouro);p:setStorageValue(ESPERA,os.time()+60)
  local stats=JV_HUNT.sessao and JV_HUNT.sessao[p:getGuid()]
  if stats then stats.venda=(stats.venda or 0)+ouro end
  msg(p,string.format('%d item(ns) vendido(s) por %.0f gold. Itens que nao puderam ser removidos ficaram guardados.',n,ouro))
 else msg(p,'Nenhum item selecionado pode ser removido.') end
 enviar(p,'vendido')
end
local pedido=CreatureEvent('JVQuadroVendas')
function pedido.onExtendedOpcode(p,opcode,buffer)
 if opcode~=OPCODE then return true end
 buffer=type(buffer)=='string' and buffer or ''
 if buffer=='abrir:mochila' then abrir(p,'mochila');return true end
 if buffer=='abrir:depot' then abrir(p,'depot');return true end
 local acao,token,resto=buffer:match('^(%a+):(%d+):([%d,]+)$')
 local s=Q.sessoes[p:getId()]
 if not s or not token or tonumber(token)~=s.token or os.time()>s.expira then
  Q.sessoes[p:getId()]=nil;enviar(p,'expirou');return true
 end
 if acao=='pagina' then paginar(p,s,tonumber(resto) or 1)
 elseif acao=='vender' then vender(p,s,resto)
 elseif acao=='fechar' then Q.sessoes[p:getId()]=nil end
 return true
end
pedido:register()
local entrar=CreatureEvent('JVQuadroVendasLogin')
function entrar.onLogin(p)p:registerEvent('JVQuadroVendas');p:registerEvent('JVQuadroVendasSair');return true end
entrar:register()
local sair=CreatureEvent('JVQuadroVendasSair')
function sair.onLogout(p)Q.sessoes[p:getId()]=nil;return true end
sair:register()
