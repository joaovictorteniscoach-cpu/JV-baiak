-- Venda limitada a lista, incluindo comandos antigos, e nunca equipamentos vestidos.
dofile('testes/teste_progressao.lua')
local T=JV_TEST_PROGRESSAO;local p=T.player(1);local cmd=T.comandos['!venderloot']
local function objeto(id,opts)
 opts=opts or {};local i={id=id,attrs=opts.attrs or {},filhos=opts.filhos,removido=false,fail=opts.fail}
 function i:getId()return self.id end
 function i:getCustomAttribute(k)return self.attrs[k]end
 function i:isContainer()return self.filhos~=nil end
 function i:getSize()return #self.filhos end
 function i:getItem(n)return self.filhos[n+1]end
 function i:getType()return{isStackable=function()return opts.stack or false end,isPickupable=function()return opts.pickup~=false end}end
 function i:getCount()return opts.count or 1 end
 function i:getWorth()return opts.worth or 0 end
 function i:remove()
  if self.fail then return false end
  self.removido=true
  if self.parent then for n,v in ipairs(self.parent.filhos)do if v==self then table.remove(self.parent.filhos,n);break end end end
  return true
 end
 if i.filhos then for _,x in ipairs(i.filhos)do x.parent=i end end
 return i
end
local function saco(items,opts)opts=opts or {};opts.filhos=items;return objeto(1988,opts)end
local function liberar()p.dados[79005]=0 end
p.getTown=function()return{getId=function()return 1 end}end
local depot;p.getDepotChest=function(_,id,criar)assert(id==1 and not criar);return depot end
JV_PRECOS={[2183]=3000,[2400]=10000};JV_HUNT.precosCompra={[7620]=50,[1988]=20}
-- Mesmo os aliases historicos com a palavra tudo devem proteger lista vazia.
local vazio=objeto(2183);p.inventario[10]=saco({vazio});p.dados[79100]=-1
cmd.onSay(p,'!venderloot','tudo mochila')
assert(not vazio.removido and p.msg:find('Lista vazia'),'alias tudo ignorou lista vazia')
local normal=objeto(2183);local raro=objeto(2183,{attrs={jvAscensaoTier=8}});local fora=objeto(2400)
local pocao=objeto(7620,{stack=true,count=4});local moeda=objeto(2148,{stack=true,count=100,worth=100})
local bolsa=saco({raro,fora,pocao,moeda});local mochila=saco({normal,bolsa});p.inventario[10]=mochila
local vestido=objeto(2183,{attrs={jvAscensaoTier=8}});p.inventario[5]=vestido
p.dados[79100]=2183;local antes=p.banco
cmd.onSay(p,'!venderloot','tudo mochila')
assert(normal.removido and raro.removido and not fora.removido and not pocao.removido and not moeda.removido)
assert(not bolsa.removido and not mochila.removido and not vestido.removido and p.banco==antes+6000,'vendeu fora da lista ou equipamento vestido')
liberar()
-- Outros itens listados sao vendidos com seus precos e moedas transferidas.
p.dados[79101]=7620;p.dados[79102]=2148;antes=p.banco
cmd.onSay(p,'!venderloot','mochila')
assert(pocao.removido and moeda.removido and not fora.removido and p.banco==antes+300,'preco de compra ou moedas')
liberar()
local falha=objeto(2183,{fail=true});local interior=saco({falha,fora});depot=saco({interior},{pickup=false})
p.dados[79103]=1988;antes=p.banco;cmd.onSay(p,'!venderloot','tudo depot')
assert(not falha.removido and not interior.removido and not fora.removido and p.banco==antes,'removeu bolsa com itens restantes')
liberar();falha.fail=false;cmd.onSay(p,'!venderloot','depot')
assert(falha.removido and not interior.removido and not fora.removido and p.banco==antes+3000,'depot nao respeitou conteudo fora da lista')
liberar();p.dados[79104]=2400;antes=p.banco;cmd.onSay(p,'!venderloot','depot')
assert(fora.removido and interior.removido and not depot.removido and p.banco==antes+10020,'bolsa listada nao foi vendida vazia')
liberar()
local consultas=0;db={storeQuery=function(q)consultas=consultas+1;assert(q:find('`state`=3'));return 10 end}
result={getNumber=function(_,campo)assert(campo=='price');return 777 end,free=function()end}
local m1,m2=objeto(9001),objeto(9001);p.inventario[10]=saco({m1,m2});p.dados[79105]=9001;antes=p.banco
cmd.onSay(p,'!venderloot','tudo mochila')
assert(m1.removido and m2.removido and p.banco==antes+1554 and consultas==1,'mercado')
liberar();db=nil;result=nil
local limite=objeto(2400);p.inventario[10]=saco({limite});p.banco=9007199254740991
cmd.onSay(p,'!venderloot','tudo mochila');assert(not limite.removido,'removeu item acima do limite do banco')
print('OK: apenas lista, aliases antigos, equipados, bolsas, raros e precos')
