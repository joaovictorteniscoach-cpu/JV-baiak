# Arsenal de Ascensão

56 armas com nomes próprios, requisitos e atributos individuais, em sete famílias e oito patamares. Os patamares V e VI exigem a quarta evolução e level mais alto. As imagens aproveitam desenhos existentes no cliente 8.60; as armas V a VIII usam o desenho clássico da família. O servidor preserva os IDs reais, os atributos das armas já obtidas e os itens clássicos; não é necessário outro pacote de sprites.

## Poder e requisitos

| Patamar | Level | Evolução mínima | Origem | Fragmentos para escolher uma arma |
|---|---:|---:|---|---:|
| I | 400 | I | Caverna Infernal | 200 |
| II | 600 | II | Forja Abissal / Cripta Ancestral | 250 |
| III | 800 | III | Covil dos Titãs | 300 |
| IV | 1000 | IV | Soberano Infernal | 12 |
| V | 1600 | IV | Fortaleza Astral | 100 |
| VI | 2600 | IV | Abismo Eterno | 150 |
| VII | 3300 | VII | Loja do Arsenal | — |
| VIII | 4000 | VIII | Loja do Arsenal | — |

A evolução pode ser comprada antes desses levels; a arma é outra conquista. As variantes exigem a classe, level e evolução para equipar e atacar. Podem ser guardadas na mochila e negociadas entre jogadores. Os requisitos também são conferidos a cada ataque, inclusive após perda de level.

| Família / classe | I | II | III | IV |
|---|---|---|---|---|
| Espadas / Knight | Atk 65 / Def 40 | 78 / 44 | 94 / 48 | 112 / 54 |
| Machados / Knight | Atk 72 / Def 35 | 87 / 39 | 105 / 44 | 126 / 50 |
| Martelos / Knight | Atk 69 / Def 39 | 83 / 43 | 100 / 48 | 120 / 54 |
| Arcos / Paladin | Atk 10 | 18 | 28 | 42 |
| Bestas / Paladin | Atk 12 | 21 | 32 | 48 |
| Cetros / Sorcerer | Dano base 98–140 | 129–185 | 168–240 | 217–310 |
| Bastões / Druid | Dano base 94–135 | 126–180 | 164–235 | 210–300 |

Arco e besta somam o ataque à munição. Armas de Paladin também concedem +15% / +30% / +45% / +65% ao dano de distância e magias contra monstros. Cetros e bastões têm a faixa de ataque básico aplicada no motor e os mesmos percentuais nas magias ofensivas PvE. Não aumentam cura. O melhor bônus equipado prevalece; não se somam duas armas e o ataque básico mágico não recebe o percentual de magia novamente. No Knight, o ganho já entra no ataque/defesa reais.

Esses valores precedem skills, magic level, resistências, evolução e maestria. Não representam um hit final garantido nem um teste de equilíbrio concluído. Os bônus de evolução/maestria/poder continuam exclusivos do dano contra monstros; os atributos físicos da arma valem nas fórmulas normais.

Os novos patamares V e VI têm ataque/defesa respectivamente: espada 130/60 e 155/68; machado 145/56 e 172/64; martelo 139/60 e 165/68; arco 55 e 70; besta 62 e 78; cetro 370 e 440 de dano base máximo; bastão 360 e 430. Arco, besta, cetro e bastão concedem +85% e +110% às respectivas magias/dano PvE. Consulte `!arsenal` para os nomes e requisitos. As armas I a VI podem ser conquistadas nas hunts ou compradas do NPC; VII e VIII estão disponíveis pela loja.

## Coleção

| Família | I | II | III | IV |
|---|---|---|---|---|
| Espada | Lâmina do Despertar | Espada do Guardião de Ferro | Lâmina do Cavaleiro Abissal | Espada do Titã da Guerra |
| Machado | Machado do Despertar | Machado do Guardião de Ferro | Cutelo Abissal | Machado do Titã da Guerra |
| Martelo | Martelo do Despertar | Martelo do Guardião de Ferro | Quebraosso Abissal | Martelo do Titã da Guerra |
| Arco | Arco do Atirador Desperto | Arco da Sentinela Real | Arco do Rastreador Astral | Arco do Executor Divino |
| Besta | Besta do Atirador Desperto | Besta da Sentinela Real | Besta do Rastreador Astral | Besta do Executor Divino |
| Cetro | Cetro do Canalizador | Cetro do Piromante | Cetro do Arcanista | Cetro do Arquimago |
| Bastão | Bastão do Naturalista | Bastão do Guardião das Raízes | Bastão do Xamã Ancestral | Bastão do Avatar da Natureza |

Os nomes no protocolo usam letras sem acento, compatíveis com o cliente existente. Espada usa Magic Sword (2400), machado Solar Axe (8925), martelo Thunder Hammer (2421), arco Warsinger Bow (8854), besta Royal Crossbow (8851), cetro Wand of Voodoo (8922) e bastão Hailstorm Rod (2183). Cada instância guarda `jvarmaid=familia:patamar`; não altera o cadastro global do item base.

## Conquista por drop e por fragmentos

Oito tentativas independentes, além dos treze raros reforçados, podem criar armas da coleção no corpo:

| Hunt | Chance por tentativa | Patamar |
|---|---:|---|
| Caverna Infernal | 0,35% | I |
| Forja Abissal | 0,50% | II |
| Cripta Ancestral | 0,75% | II |
| Covil dos Titãs | 1% | III |
| Soberano Infernal | 12% | IV |
| Fortaleza Astral | 1,5% | V |
| Abismo Eterno | 2% | VI |
| Demon comum | 2% | I |
| Juggernaut comum | 5% | II |

Cada tentativa escolhe uma das sete famílias com igual chance e não é multiplicada pelo loot global nem por boosters. São oito tentativas por morte; pode não cair arma ou podem cair várias na mesma morte. Nas hunts comuns e nos guardas do Trono, os andares 1–4 têm respectivamente 60%, 70%, 80% e 90% da chance mostrada; o quinto usa 100%, o sexto 110% e o sétimo 120%. Para evitar azar prolongado, o jogador recebe uma arma até o 20º abate qualificado sem arma na mesma hunt, ou até o 5º abate do Soberano. Demon e Juggernaut têm contadores individuais e garantia no 20º abate de cada espécie. A garantia conta para o jogador que causou mais dano ou, se ele não estiver disponível, para quem deu o golpe final. Os guardas do Trono e o Soberano têm contadores separados. A garantia só zera quando o item é criado no corpo; se não houver espaço para criar o item mesmo nas bolsas de excedente, ela permanece para a próxima morte. Pode cair arma de outra classe para troca. O drop no corpo respeita as regras existentes de dono e coleta.

As armas de Demon e Juggernaut seguem os requisitos da tabela: por exemplo, uma arma I pode cair antes do level 400, mas só pode ser equipada a partir do level 400 e Evolução I. Essas mortes não dão fragmentos de hunt. Invocações de jogadores não dão o drop especial.

Cada abate qualificado também dá um fragmento individual do patamar da hunt. Participantes vivos da party a até 20 tiles e no mesmo andar recebem progresso; líder duplicado e personagens distantes não recebem duas vezes. Não é necessário shared experience. Monstros invocados por jogadores não concedem progresso. O patamar IV é conquistado no Soberano e nos chefes finais do Trono. Fragmentos ficam salvos em storages separadas (79610–79615), não ocupam mochila e não são convertidos entre patamares.

`!arsenal` abre o catálogo nativo da própria classe, com saldo, requisitos, origem, poder e comando de cada arma. Exemplo: `!arsenal resgatar, cetro, 4`. Famílias: `espada`, `machado`, `martelo`, `arco`, `besta`, `cetro`, `bastao`. O resgate exige os fragmentos, requisitos e mochila equipada com espaço/capacidade; cobra somente após entregar a arma, sem jogá-la no chão. Assim há uma meta de conquista mesmo quando o drop não vem.

O autoloot reconhece as armas como raras; a venda inclui armas raras somente se o seu tipo estiver na lista. Itens equipados nunca entram na venda. A lista de ignorados prevalece. Os filtros do servidor continuam usando o ID real da família. As hotkeys do cliente usam a imagem exibida: se houver na mochila um item clássico com a mesma imagem, a seleção por hotkey pode ser ambígua; mova a arma diretamente pela mochila nesses casos.

## Venda por lista

A venda da mochila ou do depósito inclui somente itens cujo tipo está na lista de venda. Os botões **Vender lista mochila** e **Vender lista depot** seguem essa regra, assim como os comandos antigos `!venderloot tudo mochila` e `!venderloot tudo depot`. Se a lista estiver vazia, nada é vendido. Os itens equipados, incluindo a mochila equipada, nunca são vendidos.

Use `!venderloot add, nome` para incluir um tipo, `!venderloot remover, nome` para retirar e `!venderloot lista` para conferir. O menu do item também permite adicionar. Raros, aprimorados, poções e moedas são vendidos se seu tipo estiver listado e o item estiver dentro da mochila ou depósito selecionado. Uma bolsa listada só é vendida quando estiver vazia; o conteúdo não listado permanece guardado.

A lista usa o ID base do item, compartilhado por variantes clássicas e aprimoradas. Ao listar uma família, todas as variantes dela que estiverem no recipiente escolhido podem ser vendidas. Itens vestidos permanecem protegidos mesmo quando o tipo está na lista.

O preço segue esta ordem: preço de venda cadastrado, menor preço de compra nas lojas NPC (XML e scripts Lua das lojas, como runas, poções e wands), nas alavancas de runas, poções e itens e nos comandos de compra (`!aol`, `!machete`), última negociação aceita do mercado, ou 100.000 gold por unidade quando não houver preço cadastrado. Itens criados por magia (comida do `exevo pan`, runas e flechas conjuradas) que nenhuma loja vende valem o preço do material gasto ou 1 gold, para não gerar dinheiro infinito. Moedas listadas vão para o banco pelo próprio valor. Há intervalo de 10 segundos entre vendas bem-sucedidas.

## Quadro visual de vendas

No navegador, abra **Comandos → Quadro de vendas**; no PC/Android, use o botão de loja ou o menu do item. Escolha mochila ou depósito e toque nas peças que deseja vender. Cada linha mostra o ícone, o nome, o nível de aprimoramento, a quantidade e o preço. Toque em **Revisar venda** e confira o total antes de confirmar.

Atalhos de seleção (valem para todas as páginas):

- **Iguais**, ao lado de cada linha: marca todas as peças iguais àquela (mesmo item, nome, aprimoramento e patamar). Tocar de novo desmarca.
- **Todos**: marca o loot comum. Moedas, runas, poções, munição, ferramentas (rope, shovel, pick, machete, scythe, fishing rod), peças aprimoradas, armas de Ascensão e raros ficam de fora; marque-os um por um ou com **Iguais** se quiser vender.
- **Limpar**: desmarca tudo.
- **Vender tudo**: marca o loot comum e já mostra **Confirmar N por X gp**; um toque confirma.

Depois de vender, o quadro recarrega sozinho. Se faltar tempo do intervalo entre vendas, a seleção continua marcada: espere os segundos indicados e toque em **Confirmar** de novo. O quadro é uma seleção individual para essa venda: ele não altera a lista persistente usada pelos botões de venda em lote. Itens equipados não aparecem.

A cotação usa as mesmas regras de preço da venda por lista e não adiciona um valor extra por aprimoramento. A seleção expira após três minutos; se uma peça mudar, o recipiente for trocado ou o preço mudar, atualize antes de vender. O quadro exibe até 300 itens, prioriza peças aprimoradas quando há mais itens e informa esse limite. Bolsas só aparecem quando estiverem vazias. O servidor valida a identidade e o estado das peças no momento da confirmação.

## Validação e atualização

Regras editáveis: `data/lib/jv_arsenal.lua`. Comandos/resgate: `data/scripts/custom/jv_arsenal.lua`. O patch nativo 0007 valida equipamentos e faz wands/rods usarem a faixa de dano da variante, mantendo as armas normais com suas fórmulas originais. Inclui leitura/remoção compatível com chaves de atributos antigos em caixa mista. A atualização exige recompilar o servidor pelo instalador; copiar apenas Lua é insuficiente.

Testes executáveis:

```bash
python -m pip install lupa==2.6
python -c "from pathlib import Path; from lupa.lua51 import LuaRuntime; LuaRuntime().execute(Path('testes/teste_arsenal.lua').read_text())"
python testes/preparar_servidor_testes.py /tmp/servidor-progressao
python testes/teste_arsenal_motor.py /tmp/servidor-progressao
python testes/teste_ascensao_arquivos.py /tmp/servidor-progressao
```

Os testes cobrem as 56 variantes, requisitos, bônus por origem de dano, perda de level, resgate sem duplicação, falhas de capacidade/criação, fragmentos por patamar, dupla e seleção da venda por lista. O teste C++ compila as funções reais extraídas do código com os patches e confere o dano básico de wand/rod, requisitos e atributos. Também conferimos os IDs/tipos no XML da base fixada. Esses checks não substituem uma hunt real com personagens e equipamentos representativos para ajustar a dificuldade final.

O NPC **Arsenal Ascensão**, junto ao Mestre das Classes no templo de Thunder City, vende as armas dos oito patamares: diga {armas}, escolha a família e o patamar e confirme {sim}. Os preços de I a VIII são 500.000, 2.000.000, 8.000.000, 30.000.000, 120.000.000, 480.000.000, 900.000.000 e 1.500.000.000 gold; são aceitos valores da mochila e do banco. Comprar não exige o level da arma, mas equipá-la exige a classe, o level e a evolução indicados na tabela. As armas VII e VIII são vendidas na loja e não têm drop ou fragmentos próprios.

O **Mestre das Classes** oferece evoluções I a VIII nos levels 200, 400, 600, 800, 1200, 2000, 3000 e 4000. A progressão anterior e os requisitos dos itens V e VI são preservados. As evoluções aumentam o dano contra monstros, a defesa e a velocidade; o intervalo de ataque chega ao limite de 200 ms. Os valores ainda devem ser equilibrados em combate real.

A armadura equipada pode ser aprimorada em oito etapas com `!aprimorar armadura`, de +1 a +8. Cada etapa aumenta em 5% os atributos básicos da peça, até 40%; o custo é `100.000 × nível²` em gold do banco. Armas, escudos, capacetes, pernas e botas também aceitam esse aprimoramento. Esses níveis +1 a +8 são separados dos patamares das armas e das evoluções de classe.
