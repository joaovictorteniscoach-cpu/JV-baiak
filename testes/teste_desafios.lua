dofile('testes/teste_progressao.lua')
local T=JV_TEST_PROGRESSAO
ITEM_ATTRIBUTE_NAME,ITEM_ATTRIBUTE_ARTICLE=20,21
local falhaCriar=false;local falhaItem=0;local bolsaAtual
local criarNoMapa=Game.createItem
Game.createItem=function(id,quantidade,pos)
 if pos then return criarNoMapa(id,quantidade,pos) end
 if falhaCriar then return nil end
 assert(id==1988)
 local bolsa={items={},removida=false}
 function bolsa:addItem(id)
  if #self.items+1==falhaItem then return nil end
  local i=T.item(id);self.items[#self.items+1]=i;return i
 end
 function bolsa:remove()self.removida=true end
 bolsaAtual=bolsa;return bolsa
end
local acao
function Action() acao={aid=function()end,register=function()end};return acao end
dofile('data/scripts/custom/jv_desafios.lua')
local D=JV_DESAFIOS
T.globais.JVDesafiosBaus.onStartup()
for i=1,3 do local pos=Position(30000+(i-2)*6,30014,7);local bau=Tile(pos):getItemById(5675);assert(bau and bau:getActionId()==48300+i) end
local p=T.player();p.nivel=600;p.dados[T.P.storage]=2
function p:addItemEx(item,drop)assert(drop==false);self.entrega=item;return self.cheio and 1 or 0 end
T.comandos['!desafios'].onSay(p,'!desafios','')
assert(p.dialogo:find('Groove Perdido') and p.dialogo:find('Dominio da Fumaca') and p.dialogo:find('resgatar'))
local q=D.quests[1]
for i=1,q.meta do D.abate(p,q.monstro) end
assert(p:getStorageValue(q.progresso)==q.meta)
D.abate(p,q.monstro);assert(p:getStorageValue(q.progresso)==q.meta)
assert(not D.resgatar(p,9))
p.cheio=true;assert(not D.resgatar(p,1) and bolsaAtual.removida and p:getStorageValue(q.resgatado)~=1)
p.cheio=false;falhaItem=2;assert(not D.resgatar(p,1) and bolsaAtual.removida and p:getStorageValue(q.resgatado)~=1)
falhaItem=0;falhaCriar=true;assert(not D.resgatar(p,1) and p:getStorageValue(q.resgatado)~=1)
falhaCriar=false;assert(D.resgatar(p,1) and p:getStorageValue(q.resgatado)==1)
assert(#p.entrega.items==2 and p.entrega.items[1].attrs[ITEM_ATTRIBUTE_ARMOR]==26 and p.entrega.items[2].attrs[ITEM_ATTRIBUTE_DEFENSE]==48)
assert(p.entrega.items[1]:getCustomAttribute('jvLootRaro')==1)
assert(not D.resgatar(p,1),'resgate duplicado')
p.nivel=1000;p.dados[T.P.storage]=4
for indice=2,3 do
 local quest=D.quests[indice];p.dados[quest.progresso]=quest.meta
 assert(D.resgatar(p,indice) and p:getStorageValue(quest.resgatado)==1)
 assert(#p.entrega.items==2 and p.entrega.items[1].attrs[ITEM_ATTRIBUTE_ARMOR]==quest.armadura.valor and p.entrega.items[2].attrs[ITEM_ATTRIBUTE_DEFENSE]==quest.escudo.valor)
 assert(not D.resgatar(p,indice),'resgate duplicado da quest '..indice)
end
assert(acao.onUse(p,{getActionId=function()return 48301 end},{x=29994,y=30014,z=7})==true)
assert(acao.onUse(p,{getActionId=function()return 48301 end},{x=1,y=1,z=7})==false)
local outro=T.player();outro.nivel=599;outro.dados[T.P.storage]=2
D.abate(outro,q.monstro);assert(outro:getStorageValue(q.progresso)==-1)
outro.nivel=600;outro.dados[T.P.storage]=1;D.abate(outro,q.monstro);assert(outro:getStorageValue(q.progresso)==-1)
outro.dados[T.P.storage]=2;D.abate(outro,'outro');assert(outro:getStorageValue(q.progresso)==-1)
assert(D.quests[2].progresso~=q.progresso and D.quests[3].resgatado~=q.resgatado)
for classe=1,4 do
 local jogador=T.player(classe);jogador.nivel=4200;jogador.dados[T.P.storage]=4
 function jogador:addItemEx(item)self.entrega=item;return 0 end
 for indice=4,5 do
  local quest=D.quests[indice];jogador.dados[quest.progresso]=quest.meta
  assert(D.resgatar(jogador,indice),'premio de classe nao entregue')
  assert(#jogador.entrega.items==2 and jogador.entrega.items[1]:getCustomAttribute('jvLootRaro')==1)
  assert(jogador.entrega.items[1].attrs[ITEM_ATTRIBUTE_NAME]:find(({[1]='Cavaleiro',[2]='Paladino',[3]='Mago',[4]='Druida'})[classe]))
  assert(not D.resgatar(jogador,indice),'entrega duplicada')
 end
end
for i,offset in ipairs({-6,0,6,-12,12}) do
 local bau=assert(Tile(Position(30000+offset,30014,7)):getItemById(5675))
 assert(bau:getActionId()==48300+i)
end
local a,b=T.player(),T.player();a.guid=51;b.guid=52;a.nivel=1000;b.nivel=1000
 a.dados[T.P.storage]=4;b.dados[T.P.storage]=4;b.localidade=a.localidade
 a.party={getMembers=function()return{a,b}end,getLeader=function()return a end}
local terceiro=D.quests[3];JV_ASCENSAO.monstros[terceiro.monstro]={tier=4,chance=0,arsenalIndice=5}
local criatura={getName=function()return terceiro.monstro end,getMaster=function()end,getPosition=function()return a.localidade end}
T.eventos.JVAscensaoMorte.onDeath(criatura,nil,a,a)
assert(a:getStorageValue(terceiro.progresso)==1 and b:getStorageValue(terceiro.progresso)==1,'abate em dupla nao creditou os dois')
-- Itens com desenho proprio (12661-12670) e compra no NPC Arsenal com level, evolucao e gold.
for i,q2 in ipairs(D.quests) do
 assert(q2.armadura.id==12659+2*i and q2.escudo.id==12660+2*i,'id do item novo errado no desafio '..i)
 assert(q2.preco and q2.preco>0)
end
local comprador=T.player();comprador.nivel=599;comprador.dados[T.P.storage]=2;comprador.money=1000000;comprador.banco=1500000
function comprador:addItemEx(item)self.entrega=item;return 0 end
local ok,msg=D.comprar(comprador,1);assert(not ok and msg:find('level 600'))
comprador.nivel=600;comprador.dados[T.P.storage]=1
ok,msg=D.comprar(comprador,1);assert(not ok and msg:find('Evolucao 2'))
comprador.dados[T.P.storage]=2;comprador.banco=500000
ok,msg=D.comprar(comprador,1);assert(not ok and msg:find('2000000') and not comprador.entrega)
comprador.banco=1500000
ok,msg=D.comprar(comprador,1);assert(ok,msg)
assert(comprador.money==0 and comprador.banco==500000,'pagamento mochila + banco')
assert(comprador.entrega.items[1].id==12661 and comprador.entrega.items[2].id==12662)
assert(comprador:getStorageValue(D.quests[1].resgatado)~=1,'compra nao pode marcar o desafio')
print('OK: desafios independentes, creditos, itens, mochila cheia, resgate unico e compra no Arsenal')

-- Os alvos precisam existir nos andares gerados, com o nome usado no evento de morte.
local alvos={'Rei das Cinzas','Lorde do Abismo A7','Imperador Infernal A8'}
local palavras={'cinzas','soberano','infinito'}
local fala,resposta,cliente
NpcHandler={new=function()return{
 isFocused=function()return true end,say=function(_,t)resposta=t end,
 setMessage=function()end,setCallback=function(_,k,f)if k==CALLBACK_MESSAGE_DEFAULT then fala=f end end,
 addModule=function()end}end}
CALLBACK_ONRELEASEFOCUS=2
Player=function()return cliente end
dofile('data/npc/scripts/jv_loja_arsenal.lua')
for k,nome in ipairs(alvos) do
 local i=k+5
 local quest=D.quests[i]
 local h=assert(JV_ASCENSAO.monstros[nome])
 assert(h.andar==i and h.boss and quest.monstro==nome)
 local pos=Position(30000+(k-2)*8,29985,7)
 local bau=assert(Tile(pos):getItemById(5675))
 assert(bau:getActionId()==48300+i)
 for classe=1,4 do
  local j=T.player(classe);j.nivel=quest.level-1;j.dados[T.P.storage]=i
  j.banco=quest.preco
  function j:addItemEx(item,drop)assert(drop==false);self.entrega=item;return self.cheio and 1 or 0 end
  cliente=j
  assert(not D.comprar(j,i))
  j.nivel=quest.level;j.dados[T.P.storage]=i-1
  assert(not D.comprar(j,i));D.abate(j,nome);assert(j:getStorageValue(quest.progresso)==-1)
  j.dados[T.P.storage]=i
  j.cheio=true;assert(not D.comprar(j,i) and j.banco==quest.preco and j.entrega.removida)
  j.cheio=false
  fala(51,1,'armaduras');assert(resposta:find('{'..palavras[k]..'}',1,true))
  fala(51,1,palavras[k]);assert(resposta:find(quest.escudo.nome,1,true))
  fala(51,1,'sim');assert(j.banco==0 and j:getStorageValue(quest.resgatado)==-1)
  local compra=j.entrega
  local boss={getName=function()return nome end,getMaster=function()end,getPosition=function()return j.localidade end}
  for n=1,quest.meta do T.eventos.JVAscensaoMorte.onDeath(boss,nil,j,j) end
  assert(j.dados[quest.progresso]==quest.meta)
  assert(not acao.onUse(j,bau,Position(1,1,7)))
  j.cheio=true;acao.onUse(j,bau,pos);assert(j.entrega.removida and j:getStorageValue(quest.resgatado)==-1)
  j.cheio=false;acao.onUse(j,bau,pos)
  local premio=j.entrega
  assert(premio~=compra and j.dados[quest.resgatado]==1)
  acao.onUse(j,bau,pos);assert(j.entrega==premio)
  for _,b in ipairs({compra,premio}) do
   assert(#b.items==2 and b.items[1].id==quest.armadura.id and b.items[2].id==quest.escudo.id)
   assert(b.items[1].attrs[ITEM_ATTRIBUTE_ARMOR]==quest.armadura.valor)
   assert(b.items[2].attrs[ITEM_ATTRIBUTE_DEFENSE]==quest.escudo.valor)
   for _,peca in ipairs(b.items) do
    assert(peca:getCustomAttribute('jvAscensaoTier')==i)
    assert(peca.attrs[ITEM_ATTRIBUTE_NAME]:find(({'Cavaleiro','Paladino','Mago','Druida'})[classe]))
   end
  end
 end
end
cliente.money=1;cliente.banco=D.quests[8].preco-1
function cliente:removeMoney()return false end
assert(not D.comprar(cliente,8) and cliente.entrega.removida and cliente.banco==D.quests[8].preco-1)
print('OK: Trono VI a VIII, compras, abates, baus e quatro classes')
