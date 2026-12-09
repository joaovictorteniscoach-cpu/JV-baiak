"""Valida o comportamento real do patch e a lista de magias do servidor."""
from pathlib import Path
import sys
from lupa.lua51 import LuaRuntime

fonte = Path(sys.argv[1])
logic = (fonte / 'modules/game_actionbar/logics/ActionButtonLogic.lua').read_text()
parte = logic[logic.index('-- As magias do servidor 8.60'):logic.index('-- /*=============================================\n-- =            Hotkeys')]
lua = LuaRuntime()
lua.execute('''
g_game={isOnline=function() return true end}
actionBars={};spellListData={};player={getMana=function()return 0 end,getLevel=function()return 1 end,getSoul=function()return 0 end,getVocation=function()return 12 end}
function translateVocation(x)return x end
function table.contains(t,v) for _,x in ipairs(t) do if x==v then return true end end return false end
''')
check = lua.execute(parte + '\nreturn playerCanUseSpell')
spell = lua.table_from({'words':'exori','needLearn':True,'id':123,'level':100,'mana':100})
assert not check(spell)
lua.globals().setJVKnownSpells(lua.table_from({'exori':True}))
assert check(spell), 'lista 8.60 nao liberou a indicacao'
assert not check(lua.table_from({'words':'exura','needLearn':True,'id':124})), 'liberou magia ausente'
lua.globals().setJVKnownSpells(None)
assert not check(spell), 'vazou a lista para outra sessao'
for name in ('actionbar.otui','sideactionbar.otui'):
 text=(fonte/'modules/game_actionbar/otui'/name).read_text()
 assert text.count('id: gray\n      phantom: true')==1
 assert text.count('id: gray\n        phantom: true')==1
print('OK: magias confirmadas pelo servidor e camadas de hotkey sem capturar cliques')
