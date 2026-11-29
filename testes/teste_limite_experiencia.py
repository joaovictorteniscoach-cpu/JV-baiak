"""Compila os trechos reais do motor que limitam e escalonam a experiencia."""
from pathlib import Path
import subprocess,sys,tempfile
fonte=Path(sys.argv[1])/'src/player.cpp'
s=fonte.read_text(encoding='latin-1')
start=s.index('void Player::addExperience(');end=s.index('void Player::removeExperience(',start);func=s[start:end]
a=func.index('constexpr uint32_t maxLevelJV = 4200;');b=func.index('\n\tuint64_t currLevelExp',a)
c=func.index('const uint64_t limiteJV');d=func.index('\n\texperience += exp;',c)+len('\n\texperience += exp;')
assert 'eventPlayerOnGainExperience' in func and func.index('eventPlayerOnGainExperience')<c
assert 'if (level >= maxLevelJV)' in func and 'levelPercent = 100;' in func
codigo=r'''
#include <algorithm>
#include <cassert>
#include <cstdint>
struct Creature {bool monstro=false,invocado=false;void* getMonster(){return monstro?this:nullptr;}void*getMaster(){return invocado?this:nullptr;}};
struct Player {
 uint32_t level=1;uint64_t experience=0;int levelPercent=0;int stat=0;
 void sendStats(){++stat;}
 static uint64_t getExpForLevel(uint64_t lv){return (((lv-6ULL)*lv+17ULL)*lv-12ULL)/6ULL*100ULL;}
 void ganhar(Creature*source,uint64_t exp){
'''+func[a:b]+func[c:d]+r'''
 }
};
int main(){
 Creature m;m.monstro=true;Creature inv;inv.monstro=true;inv.invocado=true;Creature pvp;
 Player p;p.level=100;p.experience=Player::getExpForLevel(100);auto antes=p.experience;p.ganhar(&m,1000);assert(p.experience-antes==1000);
 p.level=1000;p.experience=Player::getExpForLevel(1000);antes=p.experience;p.ganhar(&m,1000);assert(p.experience-antes==1219);
 p.level=1200;p.experience=Player::getExpForLevel(1200);antes=p.experience;p.ganhar(&m,1000);assert(p.experience-antes==1268);
 p.experience=antes;p.ganhar(&inv,1000);assert(p.experience-antes==1000);
 p.experience=antes;p.ganhar(&pvp,1000);assert(p.experience-antes==1000);
 p.experience=antes;p.ganhar(nullptr,1000);assert(p.experience-antes==1000);
 p.level=4199;p.experience=Player::getExpForLevel(4200)-25;p.ganhar(&m,UINT64_MAX);assert(p.experience==Player::getExpForLevel(4200));
 p.level=4200;antes=p.experience;p.ganhar(&m,UINT64_MAX);assert(p.experience==antes&&p.levelPercent==100);
 p.level=4300;p.experience=Player::getExpForLevel(4300);antes=p.experience;p.ganhar(&m,1000);assert(p.level==4300&&p.experience==antes);
}
'''
with tempfile.TemporaryDirectory() as tmp:
    cpp=Path(tmp)/'limite.cpp';exe=Path(tmp)/'limite';cpp.write_text(codigo)
    subprocess.run(['g++','-std=c++17','-Wall','-Wextra','-Werror',str(cpp),'-o',str(exe)],check=True)
    subprocess.run([str(exe)],check=True)
print('OK: XP proporcional, PvP, invocacao, limite 4200, overflow e personagem anterior')
