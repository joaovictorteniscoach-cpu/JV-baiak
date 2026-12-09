CONST_SLOT_HEAD,CONST_SLOT_ARMOR,CONST_SLOT_LEGS,CONST_SLOT_FEET,CONST_SLOT_RIGHT,CONST_SLOT_LEFT=1,4,7,8,5,6
WEAPON_SWORD,WEAPON_AXE,WEAPON_CLUB,WEAPON_DISTANCE,WEAPON_WAND,WEAPON_SHIELD=1,2,3,4,5,6
ITEM_ATTRIBUTE_ATTACK,ITEM_ATTRIBUTE_DEFENSE,ITEM_ATTRIBUTE_ARMOR,ITEM_ATTRIBUTE_NAME,ITEM_ATTRIBUTE_DESCRIPTION=10,11,12,13,14
MESSAGE_STATUS_CONSOLE_BLUE=1
local cmd
function TalkAction()cmd={separator=function()end,register=function()end};return cmd end
local tipos={[1]={atk=100,def=40,arm=0,weapon=1},[2]={atk=0,def=60,arm=0,weapon=6},[3]={atk=0,def=0,arm=30,weapon=0},[4]={atk=0,def=0,arm=0,weapon=5}}
function ItemType(id)local t=tipos[id];return{getAttack=function()return t.atk end,getDefense=function()return t.def end,getArmor=function()return t.arm end,getWeaponType=function()return t.weapon end,getName=function()return 'Item '..id end}end
local function item(id)
 local x={attrs={},custom={},id=id}
 function x:getId()return self.id end
 function x:getCount()return 1 end
 function x:getUniqueId()return 0 end
 function x:getCustomAttribute(k)return self.custom[k]end
 function x:setCustomAttribute(k,v)self.custom[k]=v end
 function x:hasAttribute(k)return self.attrs[k]~=nil end
 function x:getAttribute(k)return self.attrs[k] or (k==ITEM_ATTRIBUTE_NAME and '' or k==ITEM_ATTRIBUTE_DESCRIPTION and '' or 0)end
 function x:setAttribute(k,v)self.attrs[k]=v end
 return x
end
local p={itens={},bank=100000000}
function p:getSlotItem(s)return self.itens[s]end
function p:getBankBalance()return self.bank end
function p:setBankBalance(v)self.bank=v end
function p:sendTextMessage(_,s)self.msg=s end
dofile('servidor-imagem/extras/data/scripts/custom/jv_aprimorar.lua')
local arma=item(1);arma.attrs[ITEM_ATTRIBUTE_ATTACK]=120;arma.attrs[ITEM_ATTRIBUTE_NAME]='Espada Especial';arma.attrs[ITEM_ATTRIBUTE_DESCRIPTION]='Premio raro.'
p.itens[CONST_SLOT_RIGHT]=arma
local gasto=0
for n=1,8 do
 assert(JV_APRIMORAR.melhorar(p,'arma'));gasto=gasto+100000*n*n
 assert(arma.custom.jvPlus==n and arma.attrs[ITEM_ATTRIBUTE_NAME]=='Espada Especial +'..n)
 assert(arma.attrs[ITEM_ATTRIBUTE_ATTACK]==math.ceil(120*(1+0.05*n)))
 assert(arma.attrs[ITEM_ATTRIBUTE_DEFENSE]==math.ceil(40*(1+0.05*n)))
 assert(arma.attrs[ITEM_ATTRIBUTE_DESCRIPTION]:find('Premio raro.'))
end
assert(p.bank==100000000-gasto)
assert(not JV_APRIMORAR.melhorar(p,'arma') and p.bank==100000000-gasto,'ultrapassou +8')
local escudo=item(2);p.itens[CONST_SLOT_LEFT]=escudo
assert(JV_APRIMORAR.melhorar(p,'escudo') and escudo.attrs[ITEM_ATTRIBUTE_DEFENSE]==63)
local roupa=item(3);p.itens[CONST_SLOT_ARMOR]=roupa
assert(JV_APRIMORAR.melhorar(p,'armadura') and roupa.attrs[ITEM_ATTRIBUTE_ARMOR]==32)
local wand=item(4);p.itens[CONST_SLOT_RIGHT]=wand
assert(JV_APRIMORAR.melhorar(p,'arma') and wand.custom.jvPlus==1,'wand nao aprimorou')
p.bank=0;assert(not JV_APRIMORAR.melhorar(p,'arma') and wand.custom.jvPlus==1,'sem saldo alterou item')
cmd.onSay(p,'!aprimorar','');assert(p.msg:find('sucesso garantido'))
print('OK: melhoria de arma, escudo, armadura e wand ate +8, custo e atributos individuais')
