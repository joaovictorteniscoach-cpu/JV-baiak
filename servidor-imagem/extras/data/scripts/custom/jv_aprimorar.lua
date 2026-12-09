-- Melhora a instancia equipada, preservando o item original e seus atributos.
JV_APRIMORAR=JV_APRIMORAR or {}
local U=JV_APRIMORAR
local retorno={0.25,0.50,0.75,1.00,1.50,2.00,2.50,3.00}
local campos={{ITEM_ATTRIBUTE_ATTACK,'getAttack','jvPlusBaseAtk'},
 {ITEM_ATTRIBUTE_DEFENSE,'getDefense','jvPlusBaseDef'}, {ITEM_ATTRIBUTE_ARMOR,'getArmor','jvPlusBaseArm'}}
local slots={armadura=CONST_SLOT_ARMOR,capacete=CONST_SLOT_HEAD,pernas=CONST_SLOT_LEGS,botas=CONST_SLOT_FEET}
local armas={[WEAPON_SWORD]=true,[WEAPON_AXE]=true,[WEAPON_CLUB]=true,[WEAPON_DISTANCE]=true,[WEAPON_WAND]=true}
local function mensagem(p,t)p:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE,'[Aprimorar] '..t)end
local function escolher(p,qual)
 if slots[qual] then return p:getSlotItem(slots[qual]) end
 if qual~='arma' and qual~='escudo' then return nil end
 for _,slot in ipairs({CONST_SLOT_RIGHT,CONST_SLOT_LEFT}) do
  local item=p:getSlotItem(slot)
  if item then
   local tipo=ItemType(item:getId()):getWeaponType()
   if (qual=='arma' and armas[tipo]) or (qual=='escudo' and tipo==WEAPON_SHIELD) then return item end
  end
 end
end
function U.melhorar(p,qual)
 local item=escolher(p,qual)
 if not item then mensagem(p,'Equipe '..qual..' antes de aprimorar.');return false end
 local tipo=ItemType(item:getId())
 if (item.getUniqueId and item:getUniqueId()>0) or (item.getCount and item:getCount()~=1) then
  mensagem(p,'Este item nao pode ser aprimorado.');return false
 end
 local atual=tonumber(item:getCustomAttribute('jvPlus') or 0) or 0
 if atual<0 or atual~=math.floor(atual) or atual>=8 then mensagem(p,'Este item ja esta no limite +8 ou tem dados invalidos.');return false end
 local proximo=atual+1
 local valor=100000*proximo*proximo
 local saldo=p:getBankBalance()
 if saldo<valor then mensagem(p,'Para +'..proximo..' precisa de '..valor..' gold no banco.');return false end
 local bases={}
 for i,c in ipairs(campos) do
  local base=item:getCustomAttribute(c[3])
  if base==nil then base=item:hasAttribute(c[1]) and item:getAttribute(c[1]) or tipo[c[2]](tipo) end
  bases[i]=math.max(0,tonumber(base) or 0)
 end
 local nome=item:getCustomAttribute('jvPlusNome')
 if not nome then
  nome=item:getAttribute(ITEM_ATTRIBUTE_NAME)
  if not nome or nome=='' then nome=tipo:getName() end
 end
 local descricao=item:getCustomAttribute('jvPlusDescricao')
 if descricao==nil then descricao=item:getAttribute(ITEM_ATTRIBUTE_DESCRIPTION) or '' end
 -- Os valores partem sempre da instancia antes da primeira melhoria, sem
 -- multiplicar novamente um bonus anterior nem apagar recompensas especiais.
 for i,c in ipairs(campos) do
  item:setCustomAttribute(c[3],bases[i])
  if bases[i]>0 then item:setAttribute(c[1],math.ceil(bases[i]*(1+0.05*proximo))) end
 end
 item:setCustomAttribute('jvPlusNome',nome)
 item:setCustomAttribute('jvPlusDescricao',descricao)
 item:setCustomAttribute('jvPlus',proximo)
 item:setAttribute(ITEM_ATTRIBUTE_NAME,nome..' +'..proximo)
 item:setAttribute(ITEM_ATTRIBUTE_DESCRIPTION,descricao..' Aprimoramento +'..proximo..': atributos basicos +'..(proximo*5)..'%.')
 p:setBankBalance(saldo-valor)
 mensagem(p,string.format('%s aprimorado para +%d por %d gold. Este patamar oferece %.2f%% de retorno de vida; vale o maior item equipado.',nome,proximo,valor,retorno[proximo]))
 return true
end
local comando=TalkAction('!aprimorar')
function comando.onSay(p,words,param)
 local qual=(param or ''):lower():gsub('^%s+',''):gsub('%s+$','')
 if qual=='arma' or qual=='escudo' or slots[qual] then U.melhorar(p,qual)
 else mensagem(p,'Use !aprimorar arma, escudo, armadura, capacete, pernas ou botas. Cada etapa custa 100000 x nivel ao quadrado no banco; sucesso garantido ate +8.') end
 return false
end
comando:separator(' ');comando:register()
