# Ascensão: classes, hunts e equipamentos

Guia das evoluções e hunts de Ascensão. Mantém auto pot, auto ataque, autoloot, poções infinitas, mapa existente e interface. As mudanças de outfit usam desenhos clássicos 8.60, sem arquivos de sprites novos.

## O que foi encontrado na versão atual

Base revisada: `74d60fa`, de 21/11/2026. O Mestre das Classes já oferece quatro evoluções (2×, 4×, 7× e 10×), antes por 100k cada e sem level mínimo. Os monstros base receberam vida em dobro e depois tiveram essa vida aumentada mais dez vezes pelo instalador. As quatro vocações têm três nomes de promoção na base, mas essas promoções mantêm os mesmos multiplicadores físicos.

As promoções originais continuam: Knight → Elite Knight → Rageful Knight; Paladin → Royal Paladin → Glorious Paladin; Sorcerer → Master Sorcerer → Masterful Sorcerer; Druid → Elder Druid → Ancient Druid. A Ascensão funciona em paralelo e não troca a vocação, evitando perder magias, equipamentos ou compatibilidade do cliente.

## Evoluções

| Evolução | Level para comprar | Gold | Hit contra monstro | Ataque básico | Bônus de movimento |
|---|---:|---:|---:|---:|---:|
| I | 200 | 100k | 2× | 320 ms | +20 |
| II | 400 | 300k | 4× | 285 ms | +40 |
| III | 600 | 700k | 7× | 250 ms | +60 |
| IV | 800 | 1,5kk | 10× | 220 ms | +80 |

O gold pode vir da mochila e do banco. A confirmação verifica o level antes de cobrar. Quem já tem evolução mantém sua compra, mesmo abaixo do novo level mínimo. O bônus de movimento é em unidades internas de velocidade, não porcentagem. As magias mantêm seus cooldowns; a velocidade afeta os ataques básicos. Os intervalos consideram a vocação e nunca passam do limite de 200 ms.

O motor base consulta ataques periódicos a cada segundo. O patch 0006 cria uma única verificação por jogador com intervalo configurado, preservando `lastAttack`, pacificação e parada do combate. Isso torna a velocidade efetiva, sem múltiplos temporizadores sobrepostos. Por isso os multiplicadores da tabela são por hit, não uma promessa de DPS total.

`!evolucao` mostra o título e a maestria. No Mestre das Classes, use `niveis` e `evoluir`.

**Efeito na arma:** com evolução, cada ataque básico em monstro brilha com a cor do nível (I verde, II azul, III roxo, IV dourado, V fogo, VI gelo, VII sombrio, VIII celeste). O Knight solta o giro da própria arma (espada, machado ou clava) e Paladin e magos ganham um projétil extra. No máximo um efeito a cada 0,45 s por jogador; magias não recebem o brilho.

| Classe | I | II | III | IV |
|---|---|---|---|---|
| Knight | Cavaleiro Desperto | Guardião de Ferro | Cavaleiro Abissal | Titã da Guerra |
| Paladin | Atirador Desperto | Sentinela Real | Rastreador Astral | Executor Divino |
| Sorcerer | Canalizador | Piromante | Arcanista | Arquimago |
| Druid | Naturalista | Guardião das Raízes | Xamã Ancestral | Avatar da Natureza |

Cada classe usa seu outfit clássico masculino/feminino. As etapas mudam a cor e os addons (0, 1, 2 e 3); o addon é liberado no personagem. O topo tem cor dourada. O bônus não se acumula a cada login e não substitui as outras condições de velocidade.

Após evoluir, subir level e treinar skills/magic level continuam aumentando o dano pelas fórmulas originais. Além disso, cada 50 abates nas hunts novas concede uma maestria de +2% de dano PvE, até dez ranks (+20%). Em dupla/party, participantes vivos próximos recebem progresso, sem duplicar o líder ou premiar personagens distantes. Invocações de jogadores não servem para farmar maestria ou raros.

Exemplo: um hit que causaria 1.000 contra o mesmo monstro passa a 2.000, 4.000, 7.000 e 10.000 pelas evoluções. Com maestria máxima, chega a 12.000 antes de considerar alterações de equipamento/crítico. Não é uma medição de personagem real. O bônus de ataque não se aplica contra jogadores; a defesa existente continua funcionando.

## Hunts depois do Demon

| Hunt | Entrada | Principais criaturas | Vida do andar 1 ao 5 | Maior hit corporal do andar 1 ao 5 |
|---|---|---|---|---|
| Caverna Infernal | Lv 300, Evo I | Demônio Ascendido, Arauto das Brasas e Master Snoop | 38.889 → 138.889 | 180 → 550 |
| Forja Abissal | Lv 600, Evo II | Colosso Abissal, Cavaleiro do Abismo e Dr Dre | 77.778 → 277.778 | 350 → 1.000 |
| Cripta Ancestral | Lv 650, Evo II | Guardião Ancestral, Vigia da Cripta e Mr 420 | 111.111 → 416.667 | 500 → 1.450 |
| Covil dos Titãs | Lv 800, Evo III | Titã Profanado, Dragão das Ruínas e O.G Chef | 166.667 → 666.667 | 700 → 2.000 |
| Trono Infernal | Lv 1.000, Evo IV | Guardas e Soberano Infernal | 222.222 → 1.666.667 | 900 → 2.600 |

As quatro hunts comuns têm sete andares. O sexto e o sétimo usam variantes mais fortes, com respectivamente 20% e 40% mais vida e 15% e 30% mais dano corporal que as versões do quinto andar. O Trono Infernal tem oito andares. Cada área foi calibrada para tentativa solo com a evolução exigida, também podendo ser feita em dupla. O dano real depende de equipamento, evolução e resistência; estes são valores iniciais para validar em jogo, não uma garantia de sobrevivência. Os sprites existentes não mudam.

O portal de Ascensão é colocado em um tile vazio perto do templo de Thunder City e leva a um salão com nove portais de hunts identificados. Em cada andar, o portal à direita avança e o da esquerda volta ao anterior; há também retorno ao templo junto à entrada de cada andar. `!ascensao` lista as hunts e `!ascensao 1` até `!ascensao 9` permitem viajar a partir do templo/salão. Não são atalhos para fugir de qualquer local do mapa.

`!missao` mostra a tarefa diária da Ascensão: 50 abates válidos, com crédito para participantes vivos e próximos. `!missao resgatar` envia 50.000 moedas ao banco uma vez por dia; o progresso reinicia à meia-noite UTC. A tarefa usa as mesmas regras de participação e proteção contra invocações dos fragmentos.

**Vampirismo:** a partir do level 200, todas as vocações podem usar `utito vita sanguis` (250 de mana, duração de 20 segundos e recarga de 2 segundos). Recupera 10% do dano efetivo causado a monstros não invocados, limitado a 10% da vida máxima por acerto. Não funciona em PvP nem com dano de invocações. O valor é aplicado depois de defesas e limitado à vida restante do monstro. O balanceamento inicial deve ser acompanhado em jogo.

As salas são criadas no startup em áreas reservadas, com chão de mármore e paredes clássicas. O sistema confere todos os tiles antes de criar a sala; se houver colisão com mapa customizado, a área fica indisponível. Não substitui o mapa OTBM, casas ou hunts existentes. As hunts comuns têm 6, 8, 10, 12, 14, 16 e 18 monstros por andar. No quinto andar do Trono há dois Soberanos; nos três últimos andares há seis bosses por andar, dois de cada tipo, com respawn de 150 segundos. As demais hunts mantêm seus intervalos de respawn. Parte nasce a poucos quadrados da chegada e os demais ficam espalhados. Não há spawn forçado sobre jogadores. A chegada escolhe tile livre e evita o portal de retorno, inclusive para a segunda pessoa da dupla.

Das 67 entradas antigas identificadas como hunts no mapa fixado, dez tinham zero ou um monstro a até sete quadrados da chegada. Cada uma recebeu até dois monstros evoluídos da família daquela hunt, em posições acessíveis e fora de zonas protegidas, casas e teleportes. Entradas para templos, cidades, eventos e o boss Ashmunrah não recebem reforços. Se o portal da VPS tiver outro destino ou faltar posição segura, o reforço é ignorado e o servidor registra o motivo no log. As oito variantes usam o sprite original, aproximadamente 35% mais vida que a versão base já dobrada, 30% mais dano nos valores configurados e 30% mais experiência; conservam o loot da família e não concedem fragmentos da Ascensão. Os bônus não se aplicam a todos os ataques especiais que não usam valores numéricos no XML.

## Itens raros proporcionais

Além dos reforços abaixo, o [Arsenal de Ascensão](ARSENAL.md) adiciona 28 armas nomeadas por classe, com quatro patamares, dano real crescente, drops e conquista garantida por fragmentos. Use `!arsenal` para consultar a coleção e escolher a próxima arma.

Os drops especiais usam itens existentes: Magic Sword, Magic Longsword, Thunder Hammer, Solar Axe, Royal Crossbow, Warsinger Bow, Wand of Voodoo, Hailstorm Rod, Magic Plate Armor, Golden Helmet, Demon Legs, Great Shield e Golden Boots.

| Reforço | Atributos base | Chance de um item especial por tentativa |
|---|---:|---:|
| I | +10% | Caverna: 0,5% |
| II | +20% | Forja: 0,8%; Cripta: 1% |
| III | +35% | Covil: 1,2% |
| IV | +50% | Soberano: 15% |

São oito tentativas independentes por abate para escolher um dos treze itens; em cada tentativa, a chance de um item específico é a chance da tabela dividida por treze. Essas tentativas especiais não são multiplicadas pelo rate global nem por boosters. A partir do sexto andar, a chance da tabela cresce 10% do valor-base por andar.

Ataque, defesa e armadura são atributos reais da instância; itens normais do mesmo ID não são alterados. Por exemplo: Magic Sword 48/35 → 72/53 no reforço IV; Magic Plate Armor 17 → 26. Não se multiplica novamente um item já reforçado. O desenho é o mesmo, com descrição nativa do reforço.

Wands/rods e distância recebem poder proporcional nas suas fórmulas de dano, usando o melhor bônus equipado, sem somar duas armas. No Knight, o aumento já entra pelos atributos da arma, sem duplicar esse bônus.

O item nasce no corpo, preserva o dono do loot e é reconhecido como raro pelo autoloot. A regra de ignorar continua tendo precedência. A venda inclui apenas tipos escolhidos na lista; itens equipados ficam protegidos. Veja as condições em [Arsenal de Ascensão](ARSENAL.md).

## Instalação e testes

Todas as regras estão em `servidor-imagem/extras/data/lib/jv_progressao.lua`. A storage de evolução continua 79500; a maestria usa 79600, sem reutilizar autoloot, cura ou hunt.

O instalador registra os novos XMLs sem duplicação, aplica o patch nativo e reinicia o servidor quando os scripts mudam. É necessário compilar o servidor; não basta copiar os arquivos Lua. Faça backup antes de atualizar. Esta versão deve ser revisada/testada antes de integrar à main e atualizar a VPS.

```bash
python -m pip install lupa==2.6
python -c "from pathlib import Path; from lupa.lua51 import LuaRuntime; LuaRuntime().execute(Path('testes/teste_progressao.lua').read_text())"
python testes/preparar_servidor_testes.py /tmp/servidor-progressao
python testes/teste_intervalo_evolucao.py /tmp/servidor-progressao
python testes/teste_ascensao_arquivos.py /tmp/servidor-progressao
```

Os testes executam o Lua real, compilam as funções C++ reais do ataque e conferem os dados da versão fixada. Ainda é necessário conferir o combate, sprites, teleporte e dificuldade no cliente/servidor em execução antes de declarar o balanceamento final.

O portal antigo `Bosses` de Premia fica na sala de portais ao sair do templo. Ele leva ao salao das hunts novas; os quatro portais de bosses ficam na fileira inferior, identificados por modelos de Orshabaal, Ferumbras, Morgaroth e Ghazbaran. Exigem level 300 e cada sala tem quatro bosses separados em uma sala ampliada e um portal de retorno ao templo. A chegada fica afastada dos bosses para facilitar atrair um por vez. Os monstros mantêm os drops originais, com reaparecimento de 75 segundos apos a morte. No mapa original, o portal antes tinha sido ligado por engano a sala de NPCs; a correcao preserva destinos personalizados diferentes desse erro conhecido.

Os portais **Spot 2** são áreas independentes para Caverna Infernal, Forja Abissal, Cripta Ancestral e Covil dos Titãs. Cada um tem sete andares, os mesmos monstros, requisitos e probabilidades do spot original. Os fragmentos e a garantia de loot são compartilhados com a hunt correspondente.

Os spawns registrados de bosses do mapa e de Juggernaut também têm o intervalo reduzido à metade, uma única vez em cada posição; a regra não altera os monstros comuns. As salas dos quatro bosses usam 75 segundos; o Trono do Soberano mantém 150 segundos.

### Novas criaturas e andares finais

A partir do quinto andar da Caverna Infernal e seu Spot 2 aparecem **Batedor das Cinzas** (100.000 de vida, hit corporal até 400) e **Carrasco das Cinzas** (180.556, até 700). A partir do quinto andar do Covil dos Titãs e seu Spot 2 aparecem **Guardião das Ruínas** (472.222, até 1.400) e **Devastador das Ruínas** (833.333, até 2.500). Esses valores são antes das defesas e da evolução.

No Trono Infernal, o portal da direita do quinto andar leva ao sexto: há dois **Reis das Cinzas** (2.166.667 de vida cada), dois **Lordes do Abismo** (2.333.333) e dois **Imperadores Infernais** (2.500.000). Os andares sete e oito têm versões com 20% e 40% mais vida e 15% e 30% mais dano corporal. Eles nascem separados e voltam após 150 segundos. Os portais avançam e retornam entre andares; acima da entrada há retorno ao templo. Entrada: level 1.000 e Evolução IV. A dificuldade solo precisa de observação em jogo.

As criaturas novas deixam somente moedas e peças valiosas no loot normal. Os bosses dos três últimos andares podem deixar Magic Plate Armor e Great Shield; as outras criaturas novas podem deixar Demon Armor e Demon Helmet. Os drops especiais e as garantias de armas de Ascensão continuam, independentes do loot global. As chances do loot normal variam com o rate e os bônus do servidor. A limpeza de itens inúteis aplica-se às criaturas novas; os itens possíveis nos drops anteriores foram preservados.

Depois do aumento anterior de vida, a vida atual de animais e monstros foi dividida por 1,8 uma única vez; o multiplicador de vida não altera dano nem experiência por abate. As novas variantes dos últimos andares recebem seus próprios bônus de dano e experiência. O aumento é aplicado uma única vez por arquivo e inclui as variantes geradas, as hunts e os bosses.

O loot normal e as recompensas dos bosses têm oito rolagens independentes por morte, usando as chances e os boosts já existentes. O resultado é em média oito vezes a quantidade anterior, não uma garantia de oito itens específicos em cada morte. Quando o corpo enche, bolsas dentro dele guardam o excedente; o autoloot continua respeitando as exclusões de cada item.

### Hunts no mapa original

Os portais **Groove Perdido** (level 600, Evolução II) e **Domínio da Fumaça** (level 1000, Evolução IV) ficam no salão de hunts. As áreas usam pisos do mapa original, com 16 monstros no Groove e 15 no Domínio, retorno ao salão e loot de moedas e itens raros. Se a área ou o portal estiverem ocupados em um mapa personalizado, a hunt correspondente fica desativada e o motivo aparece no log.

### Baús antigos sem recompensa

No mapa original, nove baús em torno de `1145–1167, 186–188, 7` tinham identificadores sem ação ou conteúdo. Um teleporte em `1124,180,7` leva à área, e o portal em `1170,190,7` leva para `403,1241,7`. Foram cadastradas recompensas **novas**, uma retirada por personagem e por baú: demon helmet, magic plate armor, great shield, magic sword, solar axe, thunder hammer, warsinger bow, wand of voodoo e hailstorm rod. O baú da cabana em `1101,1375,7` concede cinco crystal coins uma vez. As recompensas não foram recuperadas de um registro antigo: esse registro não existe nos arquivos examinados. Se faltar espaço ou capacidade, a retirada continua disponível. A alavanca da Annihilator da Medusa aceita de um a cinco jogadores nas posições de entrada e mantém o intervalo de quatro horas. O sistema verifica as coordenadas e não atribui esses prêmios a baús em outros lugares de mapas personalizados.

### Dano por nível e desafios novos

O nível máximo é 4.200. Personagens já acima desse nível conservam seu nível e sua experiência, mas não recebem mais experiência enquanto estiverem no limite ou acima dele.

Resistência enfrentada e experiência por abate crescem conforme o nível de cada jogador: 100% até o nível 100, aproximadamente 122% no nível 1000 e 200% no nível 4200. Os estágios de experiência e bônus existentes continuam sendo aplicados antes do ajuste. A resistência é calculada sobre os golpes de cada jogador: a vida e a barra reais do monstro continuam compartilhadas. Assim, numa dupla, o nível maior de um jogador não altera o dano recebido ou o progresso de dano do outro. O dano direto de monstros recebe ainda multiplicador 1,2 após a escala de nível; PvP, invocações de jogadores e danos ambientais sem atacante identificado não recebem o ajuste. O combate solo nos níveis altos precisa ser acompanhado em jogo.

Os baús dos desafios ficam no salão de hunts, ou use `!desafios` e `!desafios resgatar, 1`, `2` até `8`. Cada personagem recebe cada conjunto uma vez; se não houver espaço ou capacidade, poderá tentar novamente. Participantes vivos da party na mesma área recebem o progresso.

| Desafio | Onde e entrada | Meta | Recompensa |
|---|---|---|---|
| Prova das Brasas | Groove Perdido; lv 600 e Evo II | 20 Guardiões das Brasas | Armadura das Brasas (arm 26) e Escudo das Brasas (def 48) |
| Caçada Abissal | Groove Perdido; lv 600 e Evo II | 25 Caçadores Abissais | Armadura Abissal (arm 32) e Escudo Abissal (def 56) |
| Julgamento Celestial | Domínio da Fumaça; lv 1000 e Evo IV | 30 Arautos Celestiais | Armadura Celestial (arm 40) e Escudo Celestial (def 65) |

Os oito conjuntos usam os IDs 12661 a 12676. Brasas, Abissal e Celestial vêm das [artes conceituais](artes/conjuntos-conceito.png). Astral e Vazio são variações de cor. Os três conjuntos do Trono usam pixel art própria. Para vestir, o servidor exige o level do desafio. O instalador registra os itens no `items.otb`, `items.xml` e `movements.xml`, e o jogo do navegador e os clientes de PC e Android recebem as figuras no `Tibia.dat`/`Tibia.spr` ao serem montados (ferramenta e figuras em `clientes/visual/itens-novos/`). Quem usa o cliente de PC ou Android antigo precisa baixá-lo de novo no site para ver o desenho.

Além dos desafios, os conjuntos podem ser comprados no NPC **Arsenal Ascensao** (diga `armaduras`), com o mesmo level e evolução do desafio: Brasas 2kk, Abissal 4kk, Celestial 30kk, Astral 120kk e Vazio 480kk. Para os conjuntos VI a VIII diga `cinzas` (700 milhões), `soberano` (1 bilhão) ou `infinito` (1,5 bilhão). Comprar não marca o desafio como resgatado.

## Conjuntos do Trono Infernal

| Conjunto | Level / evolução | Andar e meta | Arm / Def |
|---|---|---|---|
| VI · Cinzas | 3000 / VI | 6º, 12 Reis das Cinzas | 68 / 96 |
| VII · Soberania | 3500 / VII | 7º, 16 Lordes do Abismo A7 | 80 / 110 |
| VIII · Infinito | 4000 / VIII | 8º, 20 Imperadores Infernais A8 | 94 / 126 |

Os baús ficam na parede norte do salão de hunts, atrás dos portais dos spots, em y=29985 e x=29992, 30000 e 30008. Consulte `!desafios` ou use `!desafios resgatar, 6`, `7` ou `8`. Cada prêmio contém armadura e escudo com o nome da classe. A evolução vale para comprar, progredir e resgatar. Os atributos são iguais entre classes.

## Hunts avançadas e baús

Na sala de hunts há dois portais adicionais: Fortaleza Astral (level 1600, Evolução IV) e Abismo Eterno (level 2600, Evolução IV). Cada sala possui 20 posições de monstros, portal de retorno e áreas isoladas que não alteram o mapa original. A primeira abriga Vigias e Devastadores Astrais; a segunda, Sentinelas e Tiranos do Vazio. Cada área pode conceder armas do patamar V ou VI e fragmentos do respectivo patamar.

Dois baús adicionais no salão concedem conjuntos de armadura e escudo da classe: Conquista Astral exige 30 Devastadores Astrais e a Prova do Vazio, 40 Tiranos do Vazio. `!desafios` mostra o progresso e `!desafios resgatar, 4` ou `!desafios resgatar, 5` permite resgatar depois dos requisitos. Clicar no baú sem completar agora informa o número de abates, level e evolução exigidos. As peças só entram na venda se seu tipo estiver na lista e não estiver equipado. O teste automatizado não substitui a conferência dos demais baús no mapa real.

## Aprimoramento e retorno de vida

`!aprimorar` explica o sistema. Use `!aprimorar arma`, `escudo`, `armadura`, `capacete`, `pernas` ou `botas` para aprimorar a peça equipada. Cada etapa tem sucesso garantido, vai até +8 e custa `100.000 × nível²` em gold do banco. Cada +1 acrescenta 5% aos atributos básicos de ataque, defesa e armadura da própria peça, calculados a partir dos valores anteriores ao primeiro aprimoramento. A melhoria também reforça magias ofensivas; para wands comuns, reforça o ataque básico. Atributos especiais existentes são preservados. Não altera os desenhos.

Equipamentos com patamar de Ascensão ou aprimoramento concedem retorno de vida ao causar dano efetivo em monstros não invocados. Usa-se o maior patamar equipado, sem somar várias peças: +1 0,25%, +2 0,5%, +3 0,75%, +4 1%, +5 1,5%, +6 2%, +7 2,5% e +8 3%. Peça marcada como rara, mas sem patamar, concede 0,25%. A magia Vampirismo existente pode somar 10%, com recuperação total limitada a 10% da vida máxima por golpe. PvP, dano ambiental e monstros invocados não geram retorno. Valores fracionários abaixo de 1 ponto são arredondados para baixo.

O treino automático nas salas de trainers dá 1,5× as tentativas de skill e o progresso de magic level que dava antes, alternando frações entre ciclos. Ganhos vindos de ataques manuais e outras fontes mantêm suas regras próprias.

## Bots de teste

Quatro personagens (Bot Cavaleiro, Bot Paladino, Bot Feiticeiro e Bot Druida) upam sozinhos para medir o desenvolvimento do jogo. O cérebro fica no servidor (`data/scripts/custom/jv_bots.lua`) e só vale para personagens marcados pelo instalador (storage 79900, gravada direto no banco). Eles escolhem a hunt da Guia Lia pelo level (com 25% de folga; depois as de Ascensão), atacam o monstro mais perto, usam a cura, as poções e as magias automáticas de qualquer jogador, voltam ao templo com pouca vida, vendem o loot comum a cada 5 minutos e compram a próxima evolução com as regras do Mestre das Classes. Paladino recebe throwing stars de graça. Duas mortes na mesma hunt em 30 minutos fazem o bot só voltar lá com 50 levels a mais.

A cada 20 segundos o bot compra com o próprio gold (mochila + banco) o que um jogador compraria: mochila, poções da vocação e do level (knight leva 200 de vida e 50 de mana; magos 250 de mana; repõe quando cai abaixo de 30%), espada do knight (espada inicial até o 79, magic sword do 80) e a melhor arma do Arsenal liberada pelo level e pela evolução (knight espada, feiticeiro cetro, druida bastão, com os preços da Loja do Arsenal; o paladino segue com as throwing stars). Sem isso o knight ficava sem poção, voltava ao templo antes de matar e travava. Os bots não lutam com jogadores: o instalador bloqueia, no `Creature:onTargetCombat`, qualquer ataque (inclusive magia de área) de bot para jogador, de jogador para bot e entre bots.

Primeiro teste (17 e 18/12, 27 h): paladino lv 579, druida 500, feiticeiro 458 (todos na Evolução 2, com 220 a 306 kk no banco); o knight travou no lv 160 por falta de poção. As mortes mostraram três spots da Guia Lia com monstros muito acima do level indicado, que passaram a pedir mais level: Wyvern 80 → 200 (Dark Torturer, Betrayed Wraith, Lost Soul e Blightwalker no mesmo lugar), Ancient Scarab 80 → 150 (Ashmunrah) e Destroyer 250 → 400 (Grim Reaper, Hand of Cursed Fate, Juggernaut e Orshabaal).

Na VPS, o serviço `jvbaiak-bots` mantém as conexões (`servidor-imagem/ferramentas/jv_bots_cliente.py`). Ele segue o arquivo `servidor-imagem/bots.txt` do GitHub (primeira linha `ligado` ou `desligado`, conferido a cada 5 minutos). O progresso fica na tabela `jv_bots_historico` e aparece no site em `/bots` (e `/bots.json`). Comandos: `sudo jvbaiak bots status|ligar|desligar`. As contas `jvbot...` e o nome "Bot" ficam reservados no site.

## Salas clássicas

No templo de Thunder City, entre em **Hunts Novas**. A partir da chegada no salão, ande duas casas para a direita e oito para cima, desviando da fileira de hunts. Os portais ficam em y=29995, z=7. Use `!classicas` para consultar os objetivos e o progresso salvo. As salas são adaptações para solo ou grupo e preservam as quests do mapa original.

| Portal de oeste a leste | Level / evolução | Objetivo na sala | Baú |
|---|---|---|---|
| Demon Helmet (x=29994) | 400 / I | Derrotar 3 Demons | Elmo das Cinzas, Arm 16 |
| Annihilator (x=30000) | 1000 / IV | Derrotar 6 criaturas entre Demons e Juggernauts | Arma IV da classe, espada, arco, cetro ou bastão |
| Pits of Inferno (x=30006) | 1600 / V | Romper três selos derrotando um Demon, um Juggernaut e um Devastador Astral | Escudo dos Três Selos, Def 80 |

A saída oeste volta ao salão. O baú leste entrega um prêmio por personagem por missão. Se faltar espaço ou capacidade, libere a mochila e tente novamente. Os abates contam para o responsável pelo maior dano (ou pelo golpe final se o primeiro não estiver disponível) e membros vivos do grupo que cumpram os requisitos dentro da sala. Os monstros reaparecem após cerca de 35 segundos. O progresso sobrevive à saída e à reconexão.

As salas usam centros em x=46100, 46200 e 46300, y=30000, z=7. Ocupação prévia impede a abertura do respectivo portal. AIDs 48501–48503, 48511–48513 e 48521–48523, storages 84200–84229. Para verificar em produção, consulte o guia, percorra os três retornos, complete cada objetivo e confira que uma segunda abertura não duplica a recompensa.
