local eventos={}
function CreatureEvent(n)local e={register=function()end};eventos[n]=e;return e end
CONST_SLOT_BACKPACK,ITEM_ATTRIBUTE_NAME,ITEM_ATTRIBUTE_ATTACK,ITEM_ATTRIBUTE_DEFENSE,ITEM_ATTRIBUTE_ARMOR,ITEM_ATTRIBUTE_DESCRIPTION=10,1,2,3,4,5
MESSAGE_STATUS_CONSOLE_BLUE=1
local function item(id,nome,plus)
 local x={id=id,nome=nome,plus=plus or 0,count=1,valor=id,attrs={}}
 function x:getId()return self.id end;function x:getCount()return self.count end;function x:getWorth()return 0 end
 function x:getAttribute(k)if k==ITEM_ATTRIBUTE_NAME then return self.nome end return self.attrs[k] or 0 end
 function x:getCustomAttribute(k)if k=='jvPlus' then return self.plus end end
 function x:getType()return{getName=function()return self.nome end,getClientId=function()return self.id+100 end}end
 function x:isContainer()return false end
 function x:remove()if self.falha then return false end;self.removido=true;return true end
 return x
end
local function bolsa(lista)
 return{itens=lista,isContainer=function()return true end,getSize=function(s)return #s.itens end,getItem=function(s,i)return s.itens[i+1] end}
end
local comum=item(2400,'Espada',0);local melhor=item(2400,'Espada +8',8);local fora=item(2520,'Escudo +2',2)
local raiz=bolsa({comum,bolsa({melhor}),fora});local vestido=item(2400,'Equipada +8',8)
local p={dados={},banco=0,pacotes={},items={[10]=raiz,[5]=vestido}}
function p:getId()return 5 end;function p:getSlotItem(k)return self.items[k] end
function p:getStorageValue(k)return self.dados[k] or -1 end;function p:setStorageValue(k,v)self.dados[k]=v end
function p:getBankBalance()return self.banco end;function p:setBankBalance(n)self.banco=n end
function p:isUsingOtClient()return true end;function p:sendExtendedOpcode(_,s)self.pacotes[#self.pacotes+1]=s end
function p:sendTextMessage(_,s)self.msg=s end
function p:getTown()return{getId=function()return 1 end}end
function p:getDepotChest()return self.depot end
JV_HUNT={precoVenda=function(i)return i.valor,1 end}
dofile('servidor-imagem/extras/data/scripts/custom/jv_quadro_vendas.lua')
local evento=eventos.JVQuadroVendas
local function pedir(s)evento.onExtendedOpcode(p,81,s)end
local function ultimoQuadro()for i=#p.pacotes,1,-1 do if p.pacotes[i]:find('^quadro|') then return p.pacotes[i] end end end
local function ultimoMapa()for i=#p.pacotes,1,-1 do if p.pacotes[i]:find('^mapa|') then return p.pacotes[i] end end end
local function token()return assert(ultimoQuadro():match('^quadro|(%d+)|')) end
pedir('abrir:mochila');local t=token()
assert(ultimoQuadro():find(',8,0,'),'nivel da melhoria ausente')
assert(p.pacotes[#p.pacotes]==ultimoMapa() and ultimoMapa()=='mapa|'..t..'|mochila|2400,1,0;2400,2,1;2520,3,1','mapa com cotacao, grupo e tipo')
pedir('vender:'..t..':2')
assert(melhor.removido and not comum.removido and not fora.removido and not vestido.removido and p.banco==2400,'nao vendeu apenas a instancia selecionada')
p.dados[79005]=-1;melhor.removido=false
pedir('abrir:mochila');t=token()
-- Mudar a peca no local invalida a venda, mesmo se o item base for identico.
local substituta=item(2400,'Espada +8',8);raiz.itens[2].itens[1]=substituta
pedir('vender:'..t..':2')
assert(not substituta.removido and p.pacotes[#p.pacotes]=='expirou' and p.banco==2400,'vendeu peca trocada')
pedir('abrir:mochila');t=token();fora.plus=3
pedir('vender:'..t..':3');assert(not fora.removido and p.pacotes[#p.pacotes]=='expirou','vendeu atributo alterado')
pedir('abrir:mochila');t=token();pedir('vender:'..t..':1,1');assert(not comum.removido,'aceitou indice repetido')
pedir('abrir:mochila');t=token();pedir('vender:'..t..':9');assert(not comum.removido,'aceitou indice inexistente')
pedir('abrir:mochila');t=token();local velha=raiz;p.items[10]=bolsa({comum});pedir('vender:'..t..':1');assert(not comum.removido and p.pacotes[#p.pacotes]=='expirou','vendeu com mochila trocada');p.items[10]=velha
local depos=item(999,'Item depot',4);p.depot=bolsa({depos});pedir('abrir:depot');t=token();pedir('vender:'..t..':1');assert(depos.removido and not vestido.removido and p.banco==3399,'depot')
-- Selecoes em paginas diferentes continuam individuais.
p.dados[79005]=-1
local muitos={};for i=1,7 do muitos[i]=item(3000+i,'Item '..i,i) end
p.items[10]=bolsa(muitos);pedir('abrir:mochila');t=token()
assert(ultimoQuadro():find('^quadro|'..t..'|1|2|'),'paginacao inicial')
pedir('pagina:'..t..':2');assert(p.pacotes[#p.pacotes]:find('^quadro|'..t..'|2|2|'),'proxima pagina')
local antes=p.banco;pedir('vender:'..t..':1,6')
assert(muitos[1].removido and muitos[6].removido and not muitos[2].removido and p.banco==antes+3001+3006,'selecao em paginas distintas')
-- O mapa ja traz a cotacao de todas as paginas: "Todos" vende sem abrir pagina por pagina.
p.dados[79005]=-1;for _,v in ipairs(muitos) do v.removido=false end
pedir('abrir:mochila');t=token();antes=p.banco
local _,entradas=ultimoMapa():gsub(';',';');assert(entradas==6,'mapa sem todas as pecas')
pedir('vender:'..t..':6')
assert(muitos[6].removido and p.banco==antes+3006,'nao vendeu peca cotada pelo mapa')
-- Intervalo entre vendas: a selecao continua valida e pode ser confirmada depois.
muitos[6].removido=false;pedir('abrir:mochila');t=token();antes=p.banco;pedir('vender:'..t..':1')
assert(p.pacotes[#p.pacotes]:find('^espera|'..t..'|%d+$') and not muitos[1].removido,'sem aviso de intervalo')
p.dados[79005]=-1;pedir('vender:'..t..':1');assert(muitos[1].removido and p.banco==antes+3001,'selecao perdida no intervalo')
assert(p.dados[79005]<=os.time()+10,'intervalo maior que 10 s')
-- Cota mudou: nada e removido; uma falha individual so credita o removido.
p.dados[79005]=-1;local a=item(4001,'A',1);local b=item(4002,'B',2);p.items[10]=bolsa({a,b})
pedir('abrir:mochila');t=token();a.valor=8888;local antesCotacao=p.banco
pedir('vender:'..t..':1,2');assert(not a.removido and not b.removido and p.banco==antesCotacao,'aceitou cotacao diferente')
pedir('abrir:mochila');t=token();b.falha=true;pedir('vender:'..t..':1,2')
assert(a.removido and not b.removido and p.banco==antesCotacao+8888,'credito parcial incorreto')
p.dados[79005]=-1;pedir('abrir:mochila');t=token();pedir('fechar:'..t..':0');pedir('vender:'..t..':2')
assert(not b.removido and p.pacotes[#p.pacotes]=='expirou','sessao fechada permitiu venda')
-- Em deposito cheio, uma peca aprimorada nao fica escondida apos 300 itens comuns.
local cheios={};for i=1,305 do cheios[i]=item(3500+i,'Comum',0) end
local raroTarde=item(9998,'Reliquia +8',8);cheios[306]=raroTarde;p.depot=bolsa(cheios)
pedir('abrir:depot');t=token();assert(ultimoQuadro():find('|1|60|1|depot|',1,true),'limite nao anunciado')
pedir('pagina:'..t..':60');assert(p.pacotes[#p.pacotes]:find(',8,0,52656C6971756961202B38',1,true),'item aprimorado ficou oculto pelo limite')
-- Grupos e tipos: iguais compartilham grupo; moeda, pocao e raro nao entram em "Todos".
p.dados[79005]=-1
local x1,x2=item(5001,'Dragon Scale',0),item(5001,'Dragon Scale',0);local pot=item(7620,'mana potion',0)
local moeda=item(2160,'crystal coin',0);function moeda:getWorth()return 10000 end
local rara=item(5001,'Dragon Scale',0);function rara:getCustomAttribute(k)if k=='jvLootRaro' then return 1 end end
p.items[10]=bolsa({x1,pot,x2,moeda,rara});pedir('abrir:mochila');t=token()
assert(ultimoMapa()=='mapa|'..t..'|mochila|5001,1,0;7620,2,3;5001,1,0;2160,3,2;5001,4,1','grupos e tipos do mapa: '..ultimoMapa())
print('OK: venda individual, preco e nivel, mochila/depot, equipados, selecao desatualizada, mapa, iguais e intervalo')
