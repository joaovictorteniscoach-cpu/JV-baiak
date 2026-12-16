# Atualização de jogabilidade — visual preservado

Esta atualização mantém os sprites, o mapa, os ícones e a organização da interface.

- **Parar**, na janela Combate, desliga a caça e as magias automáticas de ataque antes de cancelar ataque/perseguição. O personagem não volta a atacar sozinho no próximo ciclo. Para retomar, ligue a espada. Auto cura e auto pot continuam independentes.
- **Cura/auto pot**: o botão usa o estado confirmado pelo servidor, aguarda a resposta ao clicar e limpa o estado ao trocar de personagem. Cliques repetidos durante a espera não enviam outra alternância.
- **Autoloot**: exclusões por item ficam salvas no personagem e prevalecem sobre dinheiro, raros, caros, lista e envio ao depot. As categorias e a lista antiga continuam funcionando.
- **Poções infinitas**: a atualização define `removeChargesFromPotions = false` uma vez na instalação existente. Vale para uso manual e auto pot, mantendo a necessidade de possuir a poção, os requisitos de vocação/nível e os intervalos. Não altera regras de runas ou munição.

## Evolução de classe (Mestre das Classes)

- NPC **Mestre das Classes** no templo de Thunder City, à esquerda do templo (988, 1213, 7). Toque nele e escolha **evoluir** ou **niveis**.
- 4 níveis, **100.000 gold cada** (mochila e/ou banco), sem level mínimo: nível 1 = 2x, nível 2 = 4x, nível 3 = 7x, nível 4 = 10x.
- **Ataque**: o dano que você (ou sua invocação) causa em monstros é multiplicado. Contra jogadores o ataque continua normal.
- **Defesa**: todo dano recebido (monstro ou jogador, vida e mana) é dividido pelo mesmo número.
- **Vida dos animais e monstros dividida por 1,8** em relação à atualização anterior; loot com oito rolagens.
- `!evolucao` mostra o seu nível.

## Atualizar pelo SSH

Na VPS que já está instalada em `/opt/jvbaiak`, execute:

```bash
sudo jvbaiak atualizar
```

O comando existente faz backup e atualiza a partir da `main` do GitHub. O servidor precisa reiniciar para carregar os scripts novos, e o cliente web é recompilado em segundo plano. A instalação preserva contas, personagens e o mapa existente. Não use os arquivos antigos `jv8.txt` ou `opcao2.txt`: eles apontam para outras revisões.

Andamento: https://bayakjh.duckdns.org/jogar/atualizacao.txt

## Ignorar e permitir itens

Use o chat existente; nenhuma janela foi redesenhada:

```text
!loot ignorar, royal helmet
!loot ignorar, 2498
!loot ignorados
!loot permitir, royal helmet
```

Os dois primeiros são alternativas para o mesmo item. `permitir` retira a exclusão; a coleta volta a depender das categorias e da sua lista. A lista de ignorados aceita até 100 itens por personagem. `!autoloot remove` continua retirando apenas da lista antiga e não cria uma exclusão.

## Conferência após atualizar

Reabra o jogo para carregar o cliente novo. Com auto ataque ligado, use Combate > Parar e confira que ele não volta a atacar; religue a espada para retomar. Confira que auto pot continua ativo se já estava ativo. Troque de personagem e aguarde o estado confirmado do botão de cura. Ignore um item caro/raro, confira que fica no corpo e use `permitir` para restaurar a regra anterior. Teste uma poção manualmente e outra pelo auto pot; a quantidade não deve diminuir.

## Testes do código

```bash
lua5.1 testes/teste_jogabilidade.lua
python -m unittest discover -s testes -p 'teste_instalador_*.py'
node testes/teste_controles_web.cjs
```

Os testes de jogabilidade executam os módulos Lua reais com dependências controladas. Não substituem a conferência no aparelho e no servidor depois da atualização.

O personagem não é desconectado por inatividade e a tentativa de retorno automático continua disponível após mais de uma hora. O navegador ou o sistema do celular ainda pode suspender a página ou a rede: ao voltar, o cliente pode precisar reconectar. Sair manualmente continua encerrando a sessão.

### Limites de cura e poções

No navegador, abra **Comandos → Ajustar cura e mana** e use os botões de menos e mais para escolher os limites em passos de 5%. A janela mostra os valores confirmados pelo servidor. As preferências ficam salvas por personagem. O padrão continua sendo magia de cura abaixo de 70% de vida, poção de vida abaixo de 50% e poção de mana abaixo de 30%.

Em qualquer cliente, é possível escolher valores inteiros de 1 a 100 pelo chat: `!autocura magia,80`, `!autopocao vida,75` e `!autopocao mana,60`. `!autocura` e `!autopocao` mostram os valores e os estados atuais; os comandos `on` e `off` continuam disponíveis. O limite determina quando usar, não quantos pontos a poção restaura. A poção precisa estar na mochila e a cura não atua em zona de proteção.

A correção evita bloquear uma magia automática por 30 segundos após uma falha temporária e tenta outra magia de cura disponível. A automação de poções funciona mesmo se o servidor estiver sem a função de lançar magias. Para lançar magias, o servidor ainda precisa do patch do motor, mana, nível, vocação, alvo e tempo de recarga adequados.

### Atalhos e magias

A barra do navegador considera como disponíveis as magias que o servidor envia para o personagem, pois a lista de vocações e níveis do cliente moderno pode ser diferente da versão 8.60 do servidor. A indicação visual não substitui as regras do servidor: mana, exaustão e alvo ainda são conferidos ao usar a magia. As camadas cinzas dos atalhos não recebem o toque. A lista é descartada ao trocar de personagem.

Magias comuns de ataque, cura e suporte, inclusive o Vampirismo, têm recarga
máxima de 2 segundos. Recargas que já são menores não aumentam. Runas e magias
especiais mantêm suas regras próprias. O ajuste roda no servidor e funciona para todos
os clientes, sem baixar outro cliente.
