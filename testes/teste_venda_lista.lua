-- Venda real: todos os itens, moedas e sacolas, alem da modalidade por lista.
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
local comum=objeto(2183);local raro=objeto(2183,{attrs={jvLootRaro=1}});local pessoal=objeto(2400)
local pocoes=objeto(7620,{stack=true,count=4});local sempreco=objeto(9999,{stack=true,count=2});local moeda=objeto(2148,{stack=true,count=100,worth=100})
local bolsa=saco({pessoal,pocoes,sempreco,moeda});local mochila=saco({comum,raro,bolsa});p.inventario[10]=mochila
cmd.onSay(p,'!venderloot','tudo mochila')
assert(comum.removido and raro.removido and pessoal.removido and pocoes.removido and sempreco.removido and moeda.removido and bolsa.removido)
assert(not mochila.removido,'vendeu mochila principal')
assert(p.banco==3000+3000+10000+200+200000+100+20,'precos, moedas ou quantidade incorretos: '..p.banco)
liberar()
local falha=objeto(2183,{fail=true});local escondido=saco({falha});depot=saco({escondido},{pickup=false})
local antes=p.banco;cmd.onSay(p,'!venderloot','tudo depot')
assert(not falha.removido and not escondido.removido and p.banco==antes,'removeu bolsa com item nao vendido')
liberar();falha.fail=false;cmd.onSay(p,'!venderloot','tudo depot')
assert(falha.removido and escondido.removido and not depot.removido and p.banco==antes+3020,'depot ou bolsa incorretos')
liberar()
local r=objeto(2183,{attrs={jvAscensaoTier=8}});local c=objeto(2183);p.inventario[10]=saco({r,c});p.dados[79100]=2183
antes=p.banco;cmd.onSay(p,'!venderloot','mochila')
assert(c.removido and not r.removido and p.banco==antes+3000,'lista nao preservou raro')
liberar();cmd.onSay(p,'!venderloot','mochila raros');assert(r.removido,'raro escolhido nao vendido')
liberar()
-- Preco de mercado registrado e consultado uma vez por ID.
local consultas=0;db={storeQuery=function(q)consultas=consultas+1;assert(q:find('`state`=3'));return 10 end}
result={getNumber=function(_,campo)assert(campo=='price');return 777 end,free=function()end}
local m1,m2=objeto(9001),objeto(9001);p.inventario[10]=saco({m1,m2});antes=p.banco
cmd.onSay(p,'!venderloot','tudo mochila')
assert(m1.removido and m2.removido and p.banco==antes+1554 and consultas==1,'preco historico de mercado')
liberar();db=nil;result=nil
local protegido=objeto(2400);p.inventario[10]=saco({protegido});p.bank=9007199254740991;p.banco=9007199254740991
cmd.onSay(p,'!venderloot','tudo mochila');assert(not protegido.removido,'removeu item acima do limite seguro do banco')
print('OK: venda total, preco de compra, fallback, moedas, raros, bolsas, falhas e limite do banco')
