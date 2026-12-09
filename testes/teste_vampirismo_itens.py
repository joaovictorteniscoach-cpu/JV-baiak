"""Compila e executa o trecho de vampirismo do patch com stubs do motor."""
from pathlib import Path
import subprocess
import tempfile

ROOT=Path(__file__).resolve().parents[1]
patch=(ROOT/'servidor-imagem/patches/0012-vampirismo-equipamento.patch').read_text()
lines=[x[1:] for x in patch.splitlines() if (x.startswith('+') and not x.startswith('+++')) or x.startswith(' ')]
source='\n'.join(lines)
source=source[source.index('Monster* vampTarget'):]
source=source[:source.rindex('\n\t\t}')+4]
cpp='''#include <algorithm>
#include <cstdint>
#include <cassert>
#include <map>
#include <string>
#include <initializer_list>
namespace boost { template<typename T> const T* get(const int64_t* n){return n;} }
enum slots_t {CONST_SLOT_HEAD,CONST_SLOT_NECKLACE,CONST_SLOT_ARMOR,CONST_SLOT_RIGHT,CONST_SLOT_LEFT,CONST_SLOT_LEGS,CONST_SLOT_FEET,CONST_SLOT_RING};
constexpr int CONDITION_REGENERATION=1,CONDITIONID_COMBAT=0,ITEM_ATTRIBUTE_CUSTOM=1;
struct Attribute {int64_t value;};
struct Item {std::map<std::string,Attribute> attrs; bool hasAttribute(int){return !attrs.empty();} const Attribute* getCustomAttribute(const char* k){auto i=attrs.find(k);return i==attrs.end()?nullptr:&i->second;}};
struct Monster {bool summon=false;void* getMaster(){return summon?this:nullptr;}};
struct Target {Monster* m;Monster* getMonster(){return m;}};
struct Player {int hp=500,maxhp=1000;bool active=false;Item* slots[8]={};int getHealth(){return hp;}int getMaxHealth(){return maxhp;}Item* getInventoryItem(slots_t s){return slots[s];}bool getCondition(int,int,int id){return active&&id==8420;}void gainHealth(Player*,int n){hp=std::min(maxhp,hp+n);}};
void aplicar(Player* attackerPlayer,Target* target,int32_t realDamage){
'''+source+'''
}
int main(){
 Player p;Monster m;Target t{&m};Item a,b;
 a.attrs["jvplus"]={1};b.attrs["jvascensaotier"]={8};p.slots[CONST_SLOT_RIGHT]=&a;
 aplicar(&p,&t,10000);assert(p.hp==525); // +1: 0.25%
 p.slots[CONST_SLOT_ARMOR]=&b;aplicar(&p,&t,1000);assert(p.hp==555); // max +8: 3%, sem somar
 p.active=true;aplicar(&p,&t,10000);assert(p.hp==655); // magia e item, limite por golpe
 p.active=false;b.attrs["jvascensaotier"]={99999};aplicar(&p,&t,1000);assert(p.hp==685); // limite +8
 m.summon=true;aplicar(&p,&t,1000);assert(p.hp==685);
 m.summon=false;t.m=nullptr;aplicar(&p,&t,1000);assert(p.hp==685); // alvo jogador
 p.hp=0;t.m=&m;aplicar(&p,&t,1000);assert(p.hp==0);
}
'''
with tempfile.TemporaryDirectory() as tmp:
 path=Path(tmp)/'teste.cpp';path.write_text(cpp)
 subprocess.run(['g++','-std=c++17',str(path),'-o',str(Path(tmp)/'teste')],check=True)
 subprocess.run([str(Path(tmp)/'teste')],check=True)
print('OK: vampirismo por item, dano efetivo, limite, magia, PvP e invocacoes')
