# FF2 Bot Brain 0.12.0

Versão de teste para TF2 com SourceMod 1.12.0.7267 e Freak Fortress 2 Rewrite 1.3.319. O ZIP inclui o SMX, o fonte, a configuração, os cabeçalhos de compilação e os testes. O comportamento em partida e a estabilidade no servidor ainda precisam de validação.

## Instalar ou voltar à versão anterior

1. Guarde o plugin antigo fora da pasta de plugins ativos. Com o servidor parado, substitua apenas `tf/addons/sourcemod/plugins/ff2_bot_brain.smx`. Se o servidor estiver ligado, use `sm plugins unload ff2_bot_brain` antes da troca e `sm plugins load ff2_bot_brain` depois. Mantenha uma única cópia ativa.
2. Preserve seus NAVs e arquivos de configuração. Nenhuma linha nova é necessária para atualizar a 0.11.0. Para uma instalação nova, use a pasta `tf` do ZIP. Não instale as pastas `testes`, `compilar` ou `servidor`.
3. Comece em um mapa novo para medir a rodada desde a abertura. Com o Hale vivo, confira 0.12.0, `API=1`, `mode=2`, `active=1` e se o contador `cmds` avança. Para suspender o controle e os dois prazos, use `sm_ff2brain_enable 0`. Para reverter, descarregue o plugin, restaure o SMX guardado e inicie outro mapa.

```text
sm plugins info ff2_bot_brain
sm_ff2brain_runtime
sm_ff2brain_status
sm_ff2brain_travel
sm_ff2brain_bots
sm_ff2brain_diag
```

## O que conferir primeiro na 0.12.0

A atualização usa os mesmos 67 ajustes da 0.11.0. Mantive o cuidado com o inventário e a regeneração. O pacote não altera os arquivos do FF2R, a cota de bots ou os mapas. Para os novos trajetos, deixe `sm_ff2brain_explore`, `sm_ff2brain_learn`, `sm_ff2brain_pads` e `sm_ff2brain_high_sentry` em 1.

### Por que o engenheiro parecia não construir

No log de Crevice, um engenheiro tinha 26 rejeições e só um pedido de construção. O outro já tinha sentinela nível 3. Uma falha de movimento podia descartar o local antes de o bot sequer testar o holograma. O contador de rejeições também bloqueava a busca inicial por altura depois da primeira falha. Agora há um prazo para a aproximação, outro para testar a construção e uma saída local. A ameaça imediata ainda interrompe o serviço.

A seleção considera altura, acesso, cobertura, metal, risco, distância do nascimento e outros engenheiros. O peso da altura aumentou e a busca de candidatos no grafo passou de 2.180 para 3.230 HU. O engenheiro também verifica se há um desnível útil em volta dele, mesmo em mapas onde o próprio spawn começa alto. Depois de duas tentativas de local frustradas ou de oito segundos desde o início da busca, o bot prioriza construir perto de onde chegou. Esses oito segundos limitam novas buscas. Um trajeto já escolhido pode continuar enquanto houver progresso. O holograma e o servidor precisam autorizar a obra. Não há criação artificial de objetos, teleporte corretivo ou concessão de metal.

### Como saber se o desvio resolveu

No comando `sm_ff2brain_travel`, compare duas leituras do mesmo bot vivo com intervalo de cinco a dez segundos. O diagnóstico antigo em `sm_ff2brain_diag` trocou o nome `exits` por `detours`, pois media decisões. O bloco novo `[Rota]` mede separadamente as tentativas do controlador novo.

| Campo | Como interpretar |
|---|---|
| `tentativas`, `saiu`, `falhou` | Desvios iniciados, com deslocamento confirmado no chão e encerrados por prazo ou destino inseguro. Uma manobra interrompida por combate ou outra tarefa pode ficar sem resultado. Sair do ponto não garante que o alvo tenha sido alcançado. |
| `ativo`, `rotasLongas` | Tempo restante da manobra e quantidade de planos por uma sequência de pontos conectados. |
| `pulosVetados` | Tentativas de repetir pulos comuns que o limitador recusou. A perseguição deixou de pedir pulinhos por distância. `jumpVeto` é separado e se refere à habilidade. |
| `porta`, `lift`, `miss`, `launches` | Etapa de saída do spawn em Crevice, plataforma escolhida, tentativas que venceram o prazo e impulsos observados. O valor -1 em `porta` indica fim do guia, inclusive por desistência. |
| `eixo`, `fase`, `subiu`, `pousou`, `errou` | Em 2FortDesk, eixo escolhido, fase da aproximação, passagens acima do piso, contatos com o chão na altura esperada e interrupções ou prazos vencidos. Uma chegada perto do gatilho não conta como pouso. |
| `[Oficina]` | Tempo desde o início do projeto, escolhas de posição elevada, propostas locais, mudanças de posição e quantidade de pontos novos da amostragem geral do mapa. Uma proposta local em terreno elevado conta nos dois campos. Para confirmar a obra procure `built`, `placed` e `level` em `sm_ff2brain_diag`. |

### Três percursos para testar no servidor

1. Em **Crevice**, observe o RED passando pelas duas portas. A varanda externa tem visão sobre a aproximação e uma caixa de metal. Se já estiver reservada ou tiver sido usada pelo mesmo bot, o próximo engenheiro pode procurar outra posição após validar a descida. No fundo, confira a aproximação pelos lados fechados e a correção de curso depois da saída. Se o bot ficar numa pedra, procure `rock-down`, `branch-route` ou `new-route`.
2. Em **2FortDesk**, observe os dois livros. A sequência é `book-entry`, `book-axis` e `book-land`. O bot busca a linha livre dentro da abertura, corrige o movimento a cada comando e tenta sair da vertical do furo para pousar no livro. O número `pousou` é mais útil que a contagem de tentativas.
3. Em **Minegay**, observe uma sentinela após a saída e a tentativa de subir a escada. Compare duas rodadas. A altura é uma preferência. Um local mais baixo continua aceitável se o alto estiver bloqueado, perigoso ou inacessível.

A memória curta procura oscilação local. A longa detecta o retorno a um ponto após se afastar mais de 335 HU. O desvio pode avaliar até 192 áreas conectadas e manter até 32 passos. A busca principal A* continua disponível. Em mapas sem NAV, o plugin expande o grafo a partir dos jogadores, plataformas e regiões próximas a caixas e kits. Também usa quadros livres com orçamento próprio de até 0,78 ms como alvo. É um limite de trabalho cooperativo, sem garantia de tempo máximo por quadro. Essa descoberta não equivale à leitura integral da geometria e pode deixar regiões isoladas.

## Tempo de rodada e espectadores

- **Teto de 10 minutos.** O modo FF2R 2 com o Brain ativo pede empate ao chegar a 600 segundos de combate. `sm_ff2brain_limit` aceita de 60 a 600. O relógio usa o início da Arena ou o primeiro ciclo ativo disponível. Carregar o plugin no meio da partida perde o tempo anterior. Espera por jogadores fica de fora. O limite é verificado a cada ciclo de decisão.
- **Duelos de bots.** Se há humanos conectados no jogo, todos fora de combate, e os dois times ainda têm bots vivos, o chat avisa que restam até 45 segundos. A eliminação normal ainda pode decidir a partida. Um humano voltando à luta, inclusive por revive, cancela esse prazo. A presença de um espectador humano também conta. Sem humanos, só corre o limite geral. `sm_ff2brain_duel 0` desliga a contagem curta. A faixa é de 0 a 240 segundos e o prazo mais curto sempre vence.
- **Encerramento.** Na expiração, o Brain envia um pedido neutro a uma entidade temporária `game_round_win`. Se `mp_stalemate_enable` estiver ligado, desliga-o somente durante esse pedido e restaura o valor em seguida para evitar prorrogação. O pedido de empate preserva as equipes e o tempo do mapa, sem matar bots. Se não observar o fim da rodada, tenta até três vezes. Regras externas podem interferir. Confirme em uma rodada de teste com `sm_ff2brain_limit 60`, depois restaure `sm_ff2brain_limit 600`.

## Como verificar as mudanças de navegação

O comando `sm_ff2brain_travel` mostra o mapa reconhecido, o prazo geral em `remaining`, o prazo curto em `duel` e os contadores dos bots vivos. Um relógio em −1 está inativo. O parâmetro `sm_ff2brain_explore 1` habilita as rotinas extras de navegação. Os perfis locais são específicos dos nomes exatos `vsh_minegay_ff2` e `vsh_crevice_ff2`. Outros mapas continuam usando as regras gerais e suas próprias entidades, com NAV quando disponível.

| Situação | Comportamento e evidência |
|---|---|
| RED em Minegay | As posições iniciais convergem para o centro da passagem de 64 HU. A IA reduz a correção lateral perto da porta. A abertura depende do gatilho do mapa. Confira `mine=1` e `door-centre`. |
| Hale na caixa BLU | A barreira tem 100 de vida no BSP analisado. `breach` aproxima o bot, seleciona a melee e pede o golpe. `hitsCmd` conta intenções. Observe a remoção da barreira em jogo. O reconhecimento geral também sonda objetos danificáveis no caminho bloqueado. O bot não executa Break ou Kill. Se não constatar dano por 2,65 s, evita repetir no mesmo objeto por 6 s. |
| Escada de blocos | `align-stairs`, `step-up` e `steps` mostram alinhamento e comandos de pulo com agachamento. O bot verifica face, altura, apoio e teto. Quando não sobe, faz uma pausa para tentar outro caminho. Degraus de blocos são diferentes de escadas verticais de mão. |
| Fundo de Crevice | Perto do fundo, prioriza uma plataforma até perder o progresso, conseguir o impulso ou encontrar uma ameaça próxima. A sequência pode incluir `pad-priority`, `pad-around`, `pad-align`, `pad-in` e `pad-rise`. Confira `pads=7` no BSP analisado. `miss` indica nova tentativa, `launches` indica subida observada. Uma placa desativada em repouso ainda pode ser acionada ao pisar. |
| Hale sob fogo e em voo | `jumpVeto` registra recusas de superpulo normal. O controlador considera altura, distância, tiro recente, sentinelas e os lançadores. `air` registra correções no ar. Calcula o avanço do alvo e testa o chão ao redor do pouso. Se a previsão ultrapassa a ilha, reduz a antecipação. `down` conta ordens de queda rápida. Em `special_weighdown`, respeita o atraso, procura piso, mira para baixo e pede Ctrl. A habilidade, o TF2 e o mapa determinam o resultado. |
| Soldier em perigo | Pode tentar a fuga com o lança-foguetes padrão. Procura trajetórias de 413 ou 305 HU com teto e chão livres. Em `RJ`, compare `plan`, `noLane`, `press`, `launch` e `aborted`. O disparo e o impulso são etapas diferentes. O último `reason` indica 1 para condição inicial, 2 para vida ou distância adicional, 3 para arma ou munição, 4 para trajetória recusada, 5 para preparação, 6 para envio dos botões e 7 para impulso observado. Pode mudar na decisão seguinte. |
| Engineer | Antes da primeira sentry, tenta uma rota mais alta. Considera caixas, campo de tiro, risco, caminho e proximidade do local anterior. Em Minegay, alterna a tentativa pela escada com a busca geral. `access-high` e `survey-nest` mostram deslocamento. A busca geral recebe até 6,7 s dentro do prazo de novas tentativas. A aproximação especial também depende do tempo desde a primeira decisão. Sem posição viável ou sob ameaça, pode construir mais perto. Verifique a construção efetiva no histórico de `sm_ff2brain_diag`. |

## Estabilidade e inventário

O log recebido mostra timeout de um cliente e a troca para Military Area. Há uma seção sem fechamento em `ff2_votekill.phrases.txt`, apontada na linha 110. O servidor continuou registrando eventos depois disso. A última linha informa a remoção do Crowbar. O trecho não contém a pilha de uma queda do processo. Verifique o fechamento das seções no arquivo original em `tf/addons/sourcemod/translations`. A origem da falha continua indeterminada.

A revisão cancela ordens de vidas anteriores, interrompe o temporizador na troca de mapa, inicia o controle depois dos CFGs e limita o trabalho de expansão de caminhos. O controlador de acessórios deixou de calcular uma chamada virtual por deslocamento. Para o primeiro teste, deixei duas intervenções de inventário desativadas.

| Parâmetro | Efeito |
|---|---|
| `sm_ff2brain_inventory 0` | Preserva os equipamentos recebidos. Não distribui Crossbow, variantes, escudos ou Canhoneiras. Pode usar os itens compatíveis já equipados. O salto defensivo do Soldier funciona com a arma padrão. |
| `sm_ff2brain_inventory 1` | Permite equipar armas com TF2Items, incluindo a Crossbow com `sm_ff2brain_crossbow 1`. Para testar só a distribuição da Crossbow, use também `sm_ff2brain_sets 0`. |
| `sm_ff2brain_inventory 2` | Além das armas, permite acessórios quando a função opcional `TF2Util_EquipPlayerWearable` está disponível. Veja `wearableAPI` no diagnóstico. Sem ela, o bot mantém a secundária. |
| `sm_ff2brain_regen 0` | Solicita classes na preparação. A classe efetiva depende do jogo e do FF2R. Para tentar corrigir as divergências na abertura, use 1. A cota de Medics é uma meta da escala e pode divergir se outra rotina definir classes. |
| `sm_ff2brain_log 1` | Diário em `tf/addons/sourcemod/logs/ff2brain_AAAAMMDD.log`, com a data de abertura do mapa. Registra configuração, atividade a cada 20 s durante combate e transições. O nível 2 inclui operações de inventário. O nível 0 desliga o diário. |

Depois de um teste com os padrões, altere uma opção por vez e observe a rodada seguinte. O comando `sm_ff2brain_runtime` mostra o arquivo de log, a API, o tempo máximo por lote, o trabalho adiado e as ordens descartadas. Se houver nova interrupção, os últimos eventos do diário, o log do painel e um eventual relatório do processo ajudam a separar as causas.

O console também recusou `tf_bot_reevaluate_class_in_spawnroom` diretamente. Se quiser fixá-lo no server.cfg, use `sm_cvar tf_bot_reevaluate_class_in_spawnroom 0`. Houve ainda uma linha de comando desconhecido para `ff2_shield_type`. O Brain não precisa desse comando. Preserve sua quota de bots. O exemplo opcional de quatro bots na pasta servidor serve para instalações novas.

## Outros testes de combate


Comece com `sm_ff2brain_status` e `sm_ff2brain_diag`. Se algo travar, tire duas amostras com cerca de três segundos de intervalo, ainda com o bot vivo. Os números de foco e alvo representam índices de clientes. O identificador `uid` é diferente.

| Cenário | O que conferir |
|---|---|
| Um Heavy se afasta da sentinela enquanto outro jogador chega por trás do Hale | Com o foco antigo distante, uma pista de som próxima pode interromper a mira em `near-sound`. O Hale vira, adquire o contato e tenta atacar. Compare `target`, `focus`, `turnLeft` e `[Facing]`. Foco zero é normal quando mira uma construção ou investiga um som. |
| Hale na capa inferior de um livro, sem adversário visível | Ao permanecer na mesma região por cerca de 1,55 s durante a busca, reavalia piso, teto e saídas. Procure `shelf-exit`, `clear-overhang` ou `hunt-detour`. `lostStalls` registra estagnações sem alvo. `shelfDrops` conta descidas escolhidas e `roofVeto` registra recusas de salto. A câmera olha na direção da saída. |
| Gray invoca robôs | Veja `[Squad] robots`, `busters`, `primed` e `[Facing] addLocks`. A equipe pode trocar um Hale distante por uma invocação visível próxima ou ameaçando a defesa. O robô explosivo recebe peso extra antes de armar. Após armar, os bots na área tentam sair em `evade-buster`. |
| Demoman a 400–1.190 HU de um alvo no chão | `sticky-charge` prepara a bomba. Compare `[Combat] release` (soltura), `tracked` (entidade com dono reconhecido) e `detCmd` (comando de detonação). Se houver solturas sem entidades, investigue a arma e os plugins de inventário. Explosões e dano dependem do jogo. |
| Demo com espada e escudo | `shield-run`, `sword-reach`, `sword-strike` e `sword-withdraw` indicam aproximação, tentativa de golpe e retirada. Os indicadores `rush` e `swing` contam pedidos. O alvo ainda pode acertar o Demo. |
| Pyro empurra o Hale | `blast-back` ordena recuo durante aproximadamente 1,16 s. `blastCmd` registra um comando alinhado. Um plugin pode mudar o custo ou a recarga. |
| Dois ou três Medics e marcadores em lugares distintos | `[Squad]` mostra a última escala. `[Revival] claims` mede tarefas assumidas e `beamGainSamples` mede aumentos de HP com o feixe conectado. O histórico de nascimento do dono ajuda a confirmar o revive. A prioridade considera a duração restante estimada, o progresso e Medics mortos. A escolha retém um marcador alcançável, evita duplicar a reserva e pode interromper coleta ou patrulha. Perigo local ainda tem prioridade. |
| Atravesse a base do Engineer e destrua a torre | `eng-cover` mantém a sentinela no meio. `eng-orbit` tenta acompanhar o movimento do Hale. Torre sem munição, muito danificada, fora de alcance ou destruída pode resultar em `tele-escape` ou `eng-escape`. Veja `[Base] pivots` e `retreatLeft`. |
| Spawn com rampas e pisos superiores | `sentry-climb`, `sniper-high` e `heavy-high` indicam rotas selecionadas. O Heavy abastecido também pode buscar altura próxima com visão da base e do alvo e entrar em `guard-high`. A construção depende da prévia do TF2. `heightChecks` indica buscas e `plotsClosed` conta regiões temporariamente descartadas. |

### Controles de combate

| Opção | Padrão | Função |
|---|---|---|
| `sm_ff2brain_eye_control` | 1 | Corrige a divergência entre o ângulo já suavizado e a visão medida do bot. Requer `sm_ff2brain_aim_sync 1` e velocidade angular positiva. Para comparar com a correção anterior, teste 0. |
| `sm_ff2brain_medic_cap` | 3 | Limita as vagas preenchidas por bots. Cada Medic humano desconta uma vaga. Aplica-se na preparação com escala ativa. |
| `sm_ff2brain_stickies` | 1 | Usa o ciclo de carga e detonação por proximidade para lançadores compatíveis. Zero conserva a seleção de armas genérica. |
| `sm_ff2brain_knight` | 1 | Permite escudos, investida e manejo de espada. Teste 0 antes de uma nova rodada se o servidor conflitar com os acessórios. |
| `sm_ff2brain_ballistics` | 1 | Habilita cálculo iterativo na mira comum e testes de obstrução para granadas. As stickies dedicadas fazem o cálculo próprio. |
| `sm_ff2brain_formation` | 1 | Ativa a nova pontuação de ameaças, defesa da torre, busca de posição de tiro elevada e avaliação das rotas de fuga. A construção alta também depende de `sm_ff2brain_high_sentry`. |

### Limites e interpretação

A mira considera a direção dos olhos lida no servidor e a direção já suavizada. `drift32` conta correções de desvios acima de 32°, `blocked` registra divergências persistentes em comandos de combate. Para saber se o espectador vê a mesma coisa, acompanhe uma virada em primeira pessoa. Manobras especiais, recuos e tiro lateral podem separar intencionalmente a câmera e a direção de deslocamento.

A identificação de invocações cobre clientes vivos de time adversário, incluindo minions FF2R, companheiros do boss e robôs reconhecidos pela habilidade ou modelo. O marcador 2 de minion morto é excluído. O adaptador do explosivo usa `rage_sentry_buster`, o estado de movimento e as condições do subplugin Gray. Entidades NPC sem slot de cliente ou habilidades com outros sinais precisam de integração específica.

O cálculo dos projéteis considera velocidade, tempo até o encontro, movimento do alvo, gravidade e impulso vertical das granadas. Testa o arco em segmentos. O modelo é aproximado. Arrasto, dispersão, colisões, mudança de direção e atributos customizados podem alterar o ponto de impacto. A detonação dedicada verifica as próprias bombas por referência de entidade, o tempo de armação, adversários próximos e o risco para o atirador. O Scottish Resistance, que exige seleção de bombas, e o Sticky Jumper ficam fora dessa rotina.

A busca por altura considera acesso, espaço, ameaça e visibilidade. O Engineer registra até cinco regiões de recusa por 32 segundos, além das prévias individuais. A fuga avalia continuidade do piso e saídas laterais. Uma área alta isolada, um canto sem chão ou um teleportador ocupado podem ser descartados.

## Outros testes de câmera e suporte

No console, procure a linha `[Tactics]` de `sm_ff2brain_status`. O padrão é `turn=300 reaction=0.22 support=1 sets=1 bootsAPI=1 rj=2` quando a chamada de equipar acessórios foi preparada. A opção antiga de 540°/s no CFG continua valendo se você a mantiver.

| Situação | O que observar em `sm_ff2brain_diag` |
|---|---|
| Apareça parado atrás do Hale. Em seguida corra ou cause dano. | O Hale pode investigar o som ou varrer o ambiente. A perseguição de um jogador exige visão e tempo de reação. `[Sense] searches` conta decisões de busca, `held` conta ataques retidos pela percepção e `[Motion] held` conta os retidos pela virada. |
| Faça o Hale passar perto de um marcador. | As sondagens ignoram o marcador, mas mantêm o piso, construções e obstáculos. Se o boss insistir parado ali, ele tenta uma saída curta. `[Sense] markers` conta desvios desse tipo. `[Tactics] markerFilters` só aumenta se o motor entregar o marcador ao filtro. Zero é possível. |
| Repita uma perseguição em volta de uma rampa. | O bot lembra até quatro ligações problemáticas por seis segundos. Após bloqueios repetidos, tenta completar um desvio lateral antes de insistir na direção anterior. `[Sense] bypass` conta desvios iniciados. As proteções contra bordas e dano continuam ativas. |
| Use o Epic Scout como boss bot e fique visível a 500–900 HU. | Busque a pistola real, o carregador diminuindo e `[Sense] confirmed` avançando. Se houver comandos contínuos sem consumo, `jam` sobe e `rush` indica o tempo de avanço forçado. Perto, no mesmo piso, ele prefere a melee abaixo de 272 HU. |
| Aproxime-se do Soldier em campo aberto. | `[RJ] attempts` conta a emissão conjunta de tiro, salto e agachamento. `launched` exige saída do chão e condição de salto por explosão ou velocidade vertical com consumo de foguete. `swings` conta comandos válidos com a pá no ar. Confira a morte ou o dano no jogo para saber se acertou. |
| Avance sobre a sentinela com a dupla Heavy e Medic. | Observe `guard-dispenser`, `guard-engineer` ou `guard-kite`. O Medic pode recuar (`medic-escape`) ou acionar a Über. Em segurança, um marcador alcançável ainda tem prioridade. |

**Limites da percepção.** O novo campo visual controla a seleção de jogadores pelo boss. Há uma memória curta de 2,5 s da última posição. Um som fornece uma direção aproximada. Os REDs ainda usam o estado do jogo para planejar o deslocamento e avaliar ameaças. A mira comum tem limite de giro e trava de disparo. Habilidades com ângulos exigidos pelo FF2R, como a soltura do superpulo, conservam o movimento próprio. O NextBot e o espectador podem apresentar diferenças. O filtro do marcador afeta apenas as verificações do Brain. A interação de revive e a colisão do servidor continuam sob controle do TF2 e dos plugins do servidor.

### Equipamento e salto

Somente bots mercenários elegíveis recebem os perfis. O Brain tenta substituir itens padrão em slots específicos e mantém itens não reconhecidos. A troca de armas, incluindo a Crossbow, requer `sm_ff2brain_inventory 1` ou 2. O uso de acessórios adicionais requer o modo 2 e a API TF2Utils. O equipamento é solicitado após a aplicação do inventário. Outros plugins e o FF2R podem rejeitar ou substituir uma escolha. Confira o item aplicado em `[Kit] item`, a quantidade em `changed` e as trocas omitidas em `skipped`. As Canhoneiras aparecem em `[RJ] boots`. O perfil zero mantém o equipamento recebido.

| Classe | Perfis além do inventário original |
|---|---|
| Soldier | Lança-foguetes recebido com Canhoneiras (133) e Pá-Raquedista (416), Caixa Preta (228), inventário original, Liberty Launcher (414) e Direct Hit (127), em ciclo por posição. |
| Heavy | Tomislav (424), Natascha (41), Brass Beast (312) ou Huo-Long Heater (811). |
| Engineer | Jag (329), Frontier Justice (141) ou Southern Hospitality (155). O PDA é mantido. |
| Medic | Ubersaw (37), Amputator (304) ou Solemn Vow (413), mantendo a Medi Gun e a opção da Crossbow (305). |
| Demoman | Iron Bomber (1151), Loch-n-Load (308), Quickiebomb Launcher (1150) ou os pares Chargin’ Targe (131) com Eyelander (132) e Splendid Screen (406) com Claidheamh Mòr (327). Os pares mantêm o lançador de granadas. |
| Scout | Force-A-Nature (45), Soda Popper (448), Baby Face’s Blaster (772) ou Back Scatter (1103). |
| Pyro | Degreaser (215), Backburner (40), Flare Gun (39) ou Detonator (351). |
| Sniper | Sydney Sleeper (230), Bazaar Bargain (402) ou Machina (526). |

O Demoman alterna seis perfis, dois com escudo. O escudo ocupa o mesmo slot do lançador de stickies. A troca só é tentada com itens de origem reconhecidos e a chamada de acessório disponível. A troca de cada slot é verificada separadamente. Um bloqueio do servidor pode deixar um conjunto parcial. Perfis alternativos usam as mecânicas da classe. Habilidades especiais como a detonação manual do Detonator e a provocação de cura do Amputator não têm controlador dedicado.

As outras classes alternam conforme a rodada e a posição entre bots da mesma classe. O ciclo automático continua sem Spy. O plugin pede os atributos originais da arma ao TF2Items. Modificadores que o servidor aplica apenas na distribuição inicial podem precisar ser conferidos nas variantes. As Canhoneiras e os escudos dependem de `TF2Util_EquipPlayerWearable`. Se essa função estiver ausente, a IA preserva a secundária. Se um conjunto conflitar com o servidor, desative a troca e teste após nova aplicação do inventário.

O Soldier considera a fuga entre 82 e 625 HU de uma ameaça visível, com verificações adicionais acima de 410 HU. Exige foguete carregado, chão, espaço acima e amostras de piso na chegada. O mínimo conservador é 105 HP ou 65 com Canhoneiras confirmadas pelo Brain. A tentativa ofensiva requer mais de 410 e até 625 HU, pelo menos 150 HP, alvo relativamente estável, Canhoneiras e a pá. Depois de decolar ele prepara a arma, exige a condição de salto por explosão e tenta um golpe na descida ou perto do ápice. Um teto, atraso de troca, perda de visão ou mudança de posição pode cancelar a manobra. O jogo decide o impulso, dano, acerto e crítico. A trajetória é uma estimativa, sem garantia de pouso.

| Controle | Padrão | Efeito |
|---|---|---|
| `sm_ff2brain_reaction` | 0.22 | Atraso visual em segundos, até 0,55. Zero desliga o novo filtro de percepção. |
| `sm_ff2brain_sets` | 1 | Trocas de armas. A Crossbow tem controle separado. |
| `sm_ff2brain_gunboats` | 1 | Tenta equipar Canhoneiras no primeiro perfil de Soldier. |
| `sm_ff2brain_rocket_jump` | 2 | 0 desliga, 1 só fuga, 2 também tenta o ataque aéreo. |
| `sm_ff2brain_support` | 1 | Coordena a defesa do Heavy e a avaliação de perigo do Medic junto à base. |

## Engineer de suporte

No log da 0.8.0 o Engineer recebeu 200 de metal de caixas e 65 do dispenser. A sentinela estava no nível 1 com 190 investidos quando ele fugiu. A prioridade de manutenção continua ativa. A defesa do Heavy tenta deixar espaço para a chave.

O Engineer interrompe o serviço para fugir do Hale. Tenta um teleporter pronto com saída mais segura ou procura distância a pé, inclusive quando a própria sentinela dificulta a saída. Depois da ameaça, reavalia as construções. O temporizador geral de flanco não pode ordená-lo a perseguir um inimigo. Ele ainda pode se defender em fuga e atirar da base quando estiver livre.

Durante a coleta, a volta e a manutenção, ele mantém a chave como ferramenta preferida. Testa um passo curto, escolhe um lado se a passagem estiver bloqueada e tenta manter o contorno até sair da quina. Para deixar uma sobreposição inicial, só permite ignorar a colisão da própria construção se o deslocamento sair da área ocupada sem avançar para o centro. Continua verificando a outra construção, chão, obstáculos e perigos conhecidos. A aproximação assume dimensões usuais da sentinela e do dispenser. Construções personalizadas podem exigir ajustes.

Se já estiver ao alcance, o bot pode aproveitar os últimos pontos de metal antes de sair. Considera a distância à caixa, o estoque do dispenser, a posição da base e o risco. Uma caixa próxima pode vencer um dispenser distante. O ponto de espera requer visão, desnível pequeno e até 66 HU na horizontal. Se não houver ganho, o controlador tenta trocar de fonte. O nível 3 da sentinela normal continua prioritário sobre iniciar o teleporter. Reparos, sapper, falta de munição e ameaças podem interromper a melhoria. A minissentinela não admite melhoria. O jogo aplica os custos, os golpes e os ganhos de metal.

### Como conferir o resultado

Com o Hale distante, compare duas saídas de `sm_ff2brain_diag` com 5 a 10 segundos de intervalo enquanto o mesmo bot estiver vivo. Depois aproxime o Hale e afaste-o de novo.

| Campo | O que observar |
|---|---|
| `[Nest] level` e `invested` | O metal investido no nível atual deve aumentar. Na mudança de nível, pode voltar a zero. |
| `[Support] sentryDelta` | Soma dos avanços observados na mesma entidade, supondo 200 por nível. Inclui trabalho de qualquer aliado. É uma estimativa para custos personalizados. |
| `[Support] around`, `outward` e `noExit` | Decisões de contorno, saídas de sobreposição e buscas locais sem passo válido. São pedidos de movimento. |
| `[Workshop] packGain` e `dispGain` | Ganhos de metal observados e atribuídos por proximidade e objetivo. Se mais de uma fonte estiver perto, a atribuição é aproximada. |
| `[Support] gainEvents` e `lastSource` | Aumentos de metal e índice da fonte pretendida na última coleta. Um índice negativo indica que a fonte não estava disponível para identificação. |
| `[Tower] shells`, `rockets` e `fillSamples` | Munição e aumentos observados durante o serviço. |
| `eng-escape`, `tele-escape` e `repair-upgrade` | Fuga a pé, uso da entrada ou retomada do serviço. Verifique também a variação de distância ao Hale. |

## Rampas e câmera

A área NAV usa a altura interpolada dos quatro cantos na consulta de proximidade. Em uma subida que parece bloqueada, o controlador mede o chão em trechos de até 26 HU, compara as inclinações e testa espaço para o corpo acompanhando o piso. O freio de borda pode reavaliar o mesmo trecho. Degraus altos, vãos, obstáculos e volumes de dano continuam separados. Os testes do mapa usam o BSP do FastDL e a malha interna de 238 áreas. O servidor informou 247. O pacote não instala mapas ou NAVs.

Na visão normal o bot faz a curva pelo caminho angular mais curto, acelera e reduz a velocidade ao alinhar. O comando continua levando o corpo na direção do movimento solicitada e pode segurar o ataque primário durante a virada. A soltura do superpulo e regras com ângulo próprio conservam o controle da habilidade. O NextBot, efeitos externos ou correções de visão podem produzir movimentos diferentes no espectador.

| Opção ou indicador | Uso |
|---|---|
| `sm_ff2brain_turn_rate 300` | Velocidade máxima em graus por segundo. Teste 240 para uma virada mais lenta. Valores positivos usam 30 a 1440. Zero desliga a suavização. |
| `[Motion] rampSteps` e `rampProbes` | Direções aceitas por verificação de inclinação e intervenções de freio evitadas. Um trecho suave pode passar pela verificação comum. |
| `[Motion] turnLeft` e `held` | Erro angular restante em graus e comandos de ataque suprimidos durante o alinhamento. |

Os resultados e os limites da simulação estão em `testes/VALIDACAO.md`. As coordenadas do 2FortDesk aparecem somente nos testes. O plugin usa as entidades, a geometria e as áreas disponíveis em cada mapa.

A leitura de restrições inclui `func_respawnroom` e `func_nobuild`. O cálculo usa as caixas envolventes. Em volumes irregulares pode recusar espaço livre. O jogo continua decidindo se a posição é válida. A IA memoriza até oito posicionamentos rejeitados por bot durante 13,5 segundos e leva o tipo de construção em consideração na escolha seguinte.

### Desnível e risco

A volta à base pode incluir uma descida controlada. O Engineer procura outra direção se a saída estiver coberta ou sem chão. Verifica o espaço, a altura, as laterais, o piso inferior, a área de pouso, os perigos detectados e a distância ao adversário. A manobra especial exige pelo menos 60 HP. A altura máxima é reduzida com gravidade elevada. O limite de queda normal das outras classes permanece igual. O movimento resulta de comandos de direção. O plugin não muda a posição nem injeta velocidade no Engineer.

Uma aproximação visível do Hale interrompe o trabalho. A velocidade do inimigo pode antecipar a reação. O bot prioriza uma entrada segura e pronta se já houver um par de teleporters. Sem esse recurso, procura uma linha de fuga com piso e espaço para correr. Paredes, inimigos, habilidades e obstáculos móveis ainda podem impedir a fuga.

| ConVar | Padrão | Ajuste |
|---|---|---|
| `sm_ff2brain_eng_drop` | 260 | Limite em HU só para a descida inspecionada do Engineer durante o retorno. 0 desativa. A descida entre o livro e a mesa no BSP testado mede 256 HU. |
| `sm_ff2brain_eng_evade` | 520 | Distância de reação em HU com visão do Hale, de 300 a 800. A aproximação rápida, dano recente e contato próximo no mesmo piso podem antecipar a decisão. |

### Diagnóstico em partida

1. Deixe o Engineer construir com o Hale afastado. Rode `sm_ff2brain_diag` duas vezes com alguns segundos de intervalo. Acompanhe o metal, `[Nest]` e os eventos `upgrade`.
2. Se ele subir no livro, observe `[Return] towerDZ`. Um valor negativo indica sentry abaixo. Confira se diminui a diferença de altura e depois `towerDist`. Procure os estados `nest-descent`, `work-around`, `avoid-lift` e `repair-upgrade`.
3. Aproxime o Hale no mesmo andar. Observe `eng-escape` ou `tele-escape` e o contador `evasions`. Afaste o boss para verificar o retorno.
4. Se o Engineer travar, preserve as duas saídas do diagnóstico enquanto ele ainda estiver vivo. O modo `sm_ff2brain_debug 1` registra tentativas de desvio e fuga. Desligue com `sm_ff2brain_debug 0` ao terminar.

| Seção | Significado |
|---|---|
| `[Zones]` | Quantidade de volumes por tipo. O total `no-build` inclui as zonas de spawn detectadas. |
| `[Return]` | Altura do bot, distância à sentry e ao dispenser, diferença vertical para a sentry, entidade atendida, segundos desde o último ataque pedido com a chave, bloqueios e desvios. `changes` registra aumentos de nível ou de investimento observados durante o trabalho. |
| `[Workshop]` | Descidas iniciadas, pousos observados na altura esperada, cancelamentos, desvios de impulso, fugas, posicionamentos inválidos e eventos de melhoria da sentry. `packGain` e `dispGain` registram metal recebido próximo ao destino ou ao dispenser. São estimativas, não a origem comprovada de cada unidade. |
| `[Tower]` | Munição, recarga e investimento na sentry. `toolTimeouts` inclui falhas de aproximação e de trabalho. |
| `[Metal]` e `[Work]` | Viagens solicitadas, destino, metal ganho e uso da chave. Aumento de vida do prédio durante a montagem pode ocorrer sem a chave. |

A sentry entra na lista de manutenção mesmo com vida cheia. A prioridade aumenta quando restam até 24 balas. A rotina normal considera menos de 78 balas no nível 1, menos de 108 nos níveis 2 e 3, ou menos de 8 foguetes no nível 3. Durante a reposição tenta manter a tarefa até recuperar uma reserva maior. O Engineer precisa estar ao alcance com a chave e ter metal disponível. O controlador observa o resultado de cada aproximação e pode mudar o ângulo. Dano imediato, sapper e perigos podem mudar as prioridades.

### Suprimentos dos mercenários

A busca começa com mais reserva nas armas de combate e leva em conta a secundária. Para metal, a IA pode emendar uma segunda caixa próxima antes de voltar. O bot testa acessos alternativos à caixa, lembra de até quatro destinos ruins por um período curto e pode trocar de fonte. O Medic preserva resgates e pode interromper o reabastecimento da Crossbow para retomar o feixe. A política de itens dos mercenários não se aplica a minions. O FF2R pode impedir a coleta deles.

### Epic Scout e alvos em outro andar

No `epicscout.cfg` fornecido, a pistola inicial tem índice 209, com 12 balas e 36 de reserva. O subplugin `ff2r_epic_abilities.sp` cria outra entidade como arma de índice 200 para a habilidade `special_razorback_shield`. O atributo `no_attack` impede o disparo. Os 225 que aparecem no carregador representam a durabilidade de 2.250 dividida por dez. A seleção de tiro e o cálculo de munição útil agora excluem essa entidade usando a habilidade, a classe da arma e o índice. Isso preserva o escudo e permite escolher a pistola ou outra arma utilizável. O log recebido tem um humano como boss. Essa causa foi reproduzida em simulação com as duas armas, sem confirmação em partida.

A carga, recarga e atraso de `special_mobility` nessa configuração valem 9999.9. A IA tenta usar o pulo duplo e o pulo de parede disponível. Se o adversário está perto na horizontal, mas há uma plataforma no caminho, o bot procura uma passagem lateral com espaço acima antes de tentar subir. Também considera outra rota, posição de tiro ou alvo. A posição e a velocidade continuam sob a física do TF2 e das habilidades. Saltos podem falhar numa quina, num objeto que não conte como parede ou sob uma cobertura muito larga.

As habilidades AMS são lidas pelas chaves de efeito. No Epic Scout recebido, o slot 10 repõe a pistola e sorteia uma arma com custo de 100, o 11 permite esquivar de balas por 50 e o 12 permite desarmar por 75. Com a opção de duelo ativa, o bot pode considerar esses efeitos contra um adversário, conforme a munição, os ataques recebidos, a arma do alvo, o custo e a recarga. A RAGE de área mantém a regra de grupo por padrão.

### Opções de construção e AMS

| ConVar | Padrão | Efeito |
|---|---|---|
| `sm_ff2brain_site_timeout` | 2.4 | Segundos sem aproximação ao ponto comum de construção, de 1,2 a 6. |
| `sm_ff2brain_stock` | 120 | Meta de metal para aproveitar uma caixa extra próxima durante as melhorias, de 50 a 200. O bot pode voltar antes. |
| `sm_ff2brain_gear_ams` | 1 | Permite considerar os três efeitos situacionais em duelo. Com 0, usa a seleção geral. |

## Outros comportamentos para conferir no BUNKER

| Situação | Decisão esperada | Como conferir |
|---|---|---|
| Hale de costas | Requer contato visual, suaviza a virada e limita as correções a pequenos passos quando o desvio persiste. O superpulo conserva o controle da inclinação. | Compare `[Watch] target`, `focus`, `yawPitchError` e `corrected`. O erro é a última amostra antes da correção. |
| Soldier rodando ou Hale preso | Procura outra linha de tiro, testa um desvio e, onde houver apoio seguro, avalia uma descida. O bot ainda tenta atirar durante o reposicionamento. | `loops` conta detecções, `exits` conta manobras iniciadas. `travel` é a distância acumulada e `net` é o deslocamento desde o início da janela. `lastDamage` mostra segundos desde o último dano registrado, ou -1. Procure `loop-flank` e `shelf-exit`. |
| Engineer sem metal | Procura caixa enquanto a sentry se monta, evita esperar por um dispenser vazio e troca de objetivo se a aproximação falhar. | `[Metal] boxTrips` conta trajetos iniciados. Observe `distance`, `failedRoutes`, o ganho em `[Work] gained` e a evolução de `[Nest] level` e `invested`. |
| Engineer com uma base segura | Considera saída distante e entrada ao lado da sentry. Quando a ameaça se aproxima, procura uma entrada pronta com saída mais segura. | `[Nest] exit` e `entrance` devem mostrar entidades válidas. Observe `hide-exit`, `build-exit`, `build-entrance` e `tele-escape`. |
| Medic com aliado ferido distante | Pede a Crossbow, mira prevendo o deslocamento e tenta disparar. Mantém a Medi Gun para o atendimento próximo e os resgates. | Confira `[Roles] tf2items=1` e `[Bolt] primary=305`. `requests` mede pedidos de disparo. `healEvents` é uma estimativa por alvo e intervalo, que pode incluir cura por feixe. `rescueReplans` indica mudanças de posição para tentar conectar o feixe ao marcador. |
| Boss chama reforços | O bot convocado caça alvos, tenta destruir sentries, avança e evita Über próxima. | Confira `[Role] summon=1 control=1` e os estados `minion-hunt`, `minion-fire`, `minion-evade` ou `push-lane`. |
| Sniper pressionado | Procura um local com visão, altura e cobertura lateral. Pode abrir mão da coleta quando precisa recuar. | Procure `sniper-watch`, `sniper-perch` e `sniper-distance`. A distância preferida é 1.350 HU. |

### Quem escolhe as classes

O Rewrite escolhe o boss e as equipes. A escala usa o número de bots mercenários, excluindo o boss e os minions. Com `sm_ff2brain_roster 1` e um boss bot, os dois primeiros mercenários são Engineer e Heavy. A primeira vaga de Medic vem na terceira posição. Com boss humano ou `sm_ff2brain_roster 2`, vem na primeira. As vagas seguintes aparecem nas posições 6 e 11. A sequência dos outros é Engineer, Heavy, Demoman, Soldier, Scout, Pyro e Sniper, repetindo conforme necessário.

| Bots mercenários | Sem Medic humano | 1 humano Medic | 2 humanos Medics | 3 ou mais humanos Medics |
|---|---|---|---|---|
| 1–2 com Hale bot no modo 1 | 0 | 0 | 0 | 0 |
| Demais casos até 5 | 1 | 0 | 0 | 0 |
| 6–10 | 2 | 1 | 0 | 0 |
| 11 ou mais | 3 | 2 | 1 | 0 |

Os números da tabela são de bots Medic com o teto padrão. Jogadores podem escolher qualquer classe. O modo 0 preserva a escolha nativa e desliga a escala e seu limite. A contagem vale para a preparação e a abertura da rodada. O plugin grava a classe desejada. Apenas com `sm_ff2brain_regen 1` tenta também forçar a classe e regenerar o bot na preparação ou abertura. Não força troca em sobreviventes após mortes, revives, conversões ou entradas no meio de uma rodada. Em Boss vs Boss não impõe a escala final. Um Spy fora da escala fica com o comportamento nativo, salvo como boss ou invocação.

### Outras opções

| ConVar | Padrão | Uso |
|---|---|---|
| `sm_ff2brain_roster` | 1 | Escala acima, aplicada na próxima preparação. |
| `sm_ff2brain_crossbow` | 1 | Com inventory 1 ou 2, usa TF2Items para a arma primária do Medic bot mercenário. Desligar interrompe as novas trocas e a cura intencional por flecha. A arma já equipada pode durar até a próxima regeneração. |
| `sm_ff2brain_minions` | 1 | Assume os bots convocados vivos. |
| `sm_ff2brain_loop_time` | 4.6 | Tempo em segundos para avaliar falta de progresso, entre 2,5 e 14. |
| `sm_ff2brain_sniper_range` | 1350 | Distância preferida, de 700 a 3.200 HU. |
| `sm_ff2brain_metal_radius` | 1250 | Raio de busca local e distância máxima da caixa à sentry existente, de 250 a 2.600 HU. |
| `sm_ff2brain_aim_sync` | 1 | Corrige a visão do bot com desvio grande. Use 0 para isolar conflito com outro plugin de câmera. O rastreamento por comando continua. |

Para equipar o Medic, a IA aguarda a aplicação do inventário e verifica o slot primário. Se a Crossbow já estiver lá, mantém a arma. Com `sm_ff2brain_inventory` em 1 ou 2 e TF2Items disponível, tenta criar o item 305 e só depois solta a primária antiga. Se falhar ao equipar, tenta restaurar a anterior. Limite de três tentativas por vida. A IA não força a troca em humanos, minions ou bosses e não altera o inventário da conta. Outro plugin pode substituir a arma. Sem TF2Items o restante da IA funciona, inclusive o uso de uma Crossbow já equipada. O objetivo é manter a Crossbow como primária, com o feixe disponível para ressuscitar e curar de perto.

A janela de movimento considera aproximação, distância percorrida, retorno aos mesmos pontos, dano e progresso do trabalho. A janela pode reiniciar durante saltos, uso de habilidades e mudanças de objetivo. A aproximação de um prédio possui monitor próprio. O monitor preserva resgates e manutenção com progresso. O Medic preso a caminho de um marcador tenta outra posição para conectar o feixe. As decisões de descida local verificam o chão e o espaço de pouso, com limite de 242 HU ou 470 HU para um boss com mais de 240 HP. O Medic mercenário fica fora dessa manobra. O retorno do Engineer tem a verificação adicional documentada acima. A sincronização da mira usa apenas os ângulos, sem mudar posição ou velocidade.

### Mortes no spawn

Com `sm_ff2brain_spawn_guard 1` e o plugin ligado, o Brain mantém `tf_bot_reevaluate_class_in_spawnroom` em 0 durante o modo FF2R 2, inclusive na preparação. O ajuste afeta os bots do servidor. Se o Brain mudou o valor de 1 para 0, tenta restaurá-lo ao sair do modo, desativar o controle ou descarregar o plugin. Se já estava em 0, deixa em 0. Para isolar esse efeito use `sm_ff2brain_spawn_guard 0`. Não é preciso ativar sv_cheats. O valor relatado em `[CVar]` é o que vale. Em `[Map]`, `writes` conta intervenções e `suicides` conta mortes com o próprio UID e código 6 desde o carregamento do mapa.

Um dos diagnósticos anteriores registrou `tf_bot_quota_mode=fill`, quota 8 e `tf_bot_reevaluate_class_in_spawnroom=0`. O contador `suicides=3` é acumulado no mapa. O trecho recente de histórico não basta para atribuir a causa dessas três mortes. A atualização preserva os controles de spawn e as regras de equipes. O arquivo de referência em `servidor` é opcional para instalações novas.

### Como interpretar as decisões

- **Hale**. Em `[Run]`, `lane` informa se houve preparação da corrida. `speed` é a componente horizontal em HU/s na direção escolhida na última soltura normal. `releases` conta as solturas com corrida, `aborted` conta cancelamentos por velocidade ou espaço e `takeoffs` registra observações de subida acima de 305 HU/s logo depois. Uma força externa pode alterar a medição. Só haverá números de corrida quando o boss for bot.
- **Resgate**. Em `[Map]`, `markersSeen` conta entidades observadas com dono, `gone` conta desaparecimentos e `hpIncreases` conta amostras de aumento de vida, inclusive por outro Medic. `marker+`, `revive-start`, `marker-beam` e `marker-` ajudam a distinguir existência, escolha, ganho inicial de vida e remoção. `ownerAlive=1` indica dono vivo quando a remoção foi observada. Isso também pode ocorrer por outro tipo de respawn. O histórico guarda os últimos 24 eventos.
- **Engineer**. `[Nest]` mostra o local alto em busca, o nível da sentry, o metal investido no nível atual, o estoque do dispenser e as duas pontas do teleporter. Em `[Work]`, compare `goalMetal`, `trips`, `gained`, `toolSamples`, `changes` e `retries`. São respectivamente a meta, ciclos de busca, aumentos observados de metal, decisões de bater com a chave, variações de vida ou melhoria e tentativas de mudar o ângulo. Uma variação pode ocorrer enquanto outra pessoa ajuda ou a construção avança sozinha. O evento `upgrade` é a confirmação mais direta.
- **Navegação**. `ledgeHits` conta bloqueios recentes agrupados na borda e zera ao tentar o desvio. `detours` conta os desvios iniciados. `vaults` conta tentativas de pulo curto. Quando uma classe com alcance mantém a mira em posição vantajosa, procure `overwatch` e o aumento de `attackTicks`.

| [Rescue] reason | Interpretação |
|---|---|
| engaged | O Medic escolheu o marcador. Verifique `linked`, `connections` e o HP para saber se o feixe chegou. |
| none | Não havia marcador na última decisão. |
| unsafe | O próprio Medic estava em risco. |
| owner-or-team | O marcador não tinha dono morto e válido na mesma equipe ou deixou de existir. |
| busy-or-retry | Outro bot assumiu ou o Medic acaba de falhar nessa tentativa. |
| settling | O Revive Markers ainda pode estar posicionando a entidade. |
| range | O alvo ficou fora do raio de busca. |
| no-safe-route | Não achou posição de cura segura e acessível dentro do orçamento desta decisão. Tenta novamente. |
| no-medigun | O slot secundário não contém uma Medi Gun reconhecida. |
| no-progress | Houve bloqueio ou falta de progresso. O Medic fará nova tentativa após uma breve pausa. |

No Revive Markers 1.7.1, `revivemarkers_drop_for_one_team 1` permite somente RED. O log também mostra a restrição de presença de Medic e o limite de um resgate por jogador. O valor 30 de `revivemarkers_decay_time` controla expiração. O posicionamento inicial no código público é separado, com temporizador de 0,1 s. A IA não muda as configurações do Revive Markers nem concede ressuscitação direta.

## O que observar nesta versão

| Situação | Sinais nos comandos de diagnóstico |
|---|---|
| Engineer abre e fecha o construtor | `build=2/0` indica sentry, `0/0` dispenser, `1/0` entrada e `1/1` saída. O estado 2 permite colocar. O 3 é uma posição inválida. Pedaços do ciclo aparecem como `build-site`, `place-confirm` e `repair-upgrade`. Compare `requests` com `placed` e os eventos `built`. |
| Engineer em perigo | `eng-escape` indica recuo e `tele-escape` indica aproximação de uma entrada pronta com saída mais segura. A travessia depende do teleporter real. |
| Medic deixou um morto | Confira `markers` e as linhas `[Marker]`. Se estiverem vazias, verifique o Revive Markers e o momento em que ele cria a entidade. `markersChecked` conta avaliações, `jobs` conta inícios de resgate, `linked` mostra o alvo real e `markerHP` mostra o progresso observado. |
| Epic Scout não atirou | Compare `gun`, `want`, `clip`, `reserve2`, `suppressed` e `fireProgress`. O último mede alterações de munição ou do tempo do próximo disparo. Não comprova acerto. |
| Pouca vida, munição ou metal | Procure `get-health`, `get-ammo`, `get-metal` e `wait-dispenser`. Acompanhe HP e reservas antes e depois. `supply` vale 0 sem destino, 1 para vida, 2 para munição e 3 para metal. |
| Borda e obstáculo móvel | `brake-edge`, `ledge-stop`, `recover-air` e `escape-hazard` indicam intervenções. `moving` conta volumes previstos em movimento no último ciclo. Os contadores de freio medem tentativas. |
| Rotação pelo mapa | `flank` e `high-ground` identificam o deslocamento. `boss-descent` é uma descida deliberada do boss para um piso verificado abaixo. |

Os contadores individuais são reiniciados ao morrer, nascer ou mudar de boss. Para gravar uma rodada no log do SourceMod, use `sm_ff2brain_debug 1` e volte a 0 no fim. Guarde também a saída dos três comandos de diagnóstico. Um registro de `timed out` mostra a perda da conexão. Ele não determina se houve falha do servidor, do cliente, da rota de rede ou do plugin.

## Compatibilidade e compilação opcional

O servidor alvo usa TF2, SourceMod 1.12.0.7267, Metamod:Source 1.12, FF2R 1.3.319, SDKTools, SDKHooks e TF2 Tools. A entrega das armas usa a extensão opcional TF2Items, já listada no servidor. Não é necessário instalar cabeçalhos do TF2Items. O plugin dispensa VScript, DHooks e extensões de navegação. As dependências normais das habilidades de cada boss continuam valendo.

O pacote traz os cabeçalhos de desenvolvimento do FF2R em `compilar/include`, separados para não sobrescrever os instalados. Os demais includes vêm do SourceMod. No Windows, arraste o `spcomp.exe` da sua instalação do SourceMod sobre `compilar/compilar.bat`. No Linux, na raiz do pacote extraído, rode o comando abaixo, ajustando o caminho. O binário recompilado sai em `compilar/ff2_bot_brain.smx`. Substitua o instalado apenas se quiser usar sua recompilação.

```bash
sh compilar/compilar.sh /caminho/para/tf/addons/sourcemod/scripting/spcomp64
```

Quem já tem os includes pode compilar o fonte em `tf/addons/sourcemod/scripting` com `spcomp.exe -E ff2_bot_brain.sp -i include`. O compilador oficial usado aqui foi o spcomp64 do pacote 1.12.0.7267, revisão a691828de. O arquivo SMX contém bytecode do SourcePawn. O servidor com JIT x86 ainda precisa ser testado ao vivo.

## Como o Hale decide

- O controlador consulta o BossData do cliente. Não há tabela de nomes de personagens. Reavalia as capacidades durante a partida e limpa o estado na troca de boss, vida, mapa ou usuário do slot.
- O alvo depende da proximidade, visão, classe, sentry existente, dano recente causado àquele boss e continuidade da perseguição. Um inimigo visível a menos de 160 HU ganha prioridade de contato. A ameaça do dano decai com o tempo. Alvos ocultos por invisibilidade são ignorados, exceto quando revelados. A IA conhece a posição dos jogadores fora da visão para planejar rotas, uma escolha deliberada para o nível de dificuldade pedido.
- O Hale corpo a corpo continua fechando a distância. O ataque usa um alcance estimado de 96 HU para antecipar o golpe. Golpes, alcance modificado e registro do acerto continuam no jogo. A seleção confere slots e entidades de armas do boss, munição e recarga. O Epic Scout fornecido tem pistola 209 e taco 1127. O bot tenta a pistola a média distância e troca para melee no contato. Uma arma que não entra em uso ou fica sem progresso pode perder prioridade por quatro segundos. O controlador limita temporariamente a troca automática da arma em uso pelo NextBot. A IA do boss só usa o equipamento fornecido pelo jogo e pelo FF2R. Uma arma com comportamento personalizado pode precisar de adaptação.
- Recua de adversários invulneráveis visíveis próximos, calcula a aproximação de Soldier em salto explosivo ou com Market Gardener e tenta desviar da queda. Para o próprio Goomba, tenta alinhar a trajetória sobre o alvo. A detecção de contato, velocidade mínima, imunidade e dano pertencem ao Goomba.
- A RAGE comum pede dois inimigos vulneráveis no raio, visíveis e agrupados. A área de stun lida do boss prevalece sobre o raio padrão. A opção de exceção vem desligada. O FF2R 1.3.319 chama o uso automático para bots dentro de OnPlayerRunCmd. A IA bloqueia temporariamente o gasto pelo campo ragemode quando a barra está pronta e as condições faltam, restaurando o modo ao fim do comando. Quando liberada, o próprio Rewrite processa a RAGE comum. Não há chamada gratuita ao slot 0. A proteção cobre essa rotina do núcleo. Ativações independentes por terceiros e habilidades passivas ou de perda de vida continuam com os subplugins.
- O adaptador de special_mobility diferencia carga parcial, carga completa, botão, recarga, emergência e destinos permitidos. O salto normal começa com espaço para correr, mantém o deslocamento durante a carga e mede a velocidade projetada na direção escolhida ao soltar. Exige pelo menos 145 HU/s e uma direção suficientemente alinhada. Se faltar velocidade, espera por até 0,38 s adicionais ou cancela a tentativa pelo ângulo de visão. Guia o início do voo por até 0,56 s. Emergências e alvos praticamente na vertical podem dispensar a corrida. O Default Abilities multiplica a velocidade horizontal real. O Brain não injeta impulso. No teleporte busca a direção do alvo. Se ambos estão configurados, a carga normal de salto termina antes do limiar do teleporte. O controlador respeita recargas muito longas e evita insistir em carga normal acima de 30 segundos.
- O escudo usa o remapeamento de special_democharge conforme a ordem de carregamento do Default Abilities. Também há tentativas de âncora em contato, weighdown na descida, salto na parede, impulsos aéreos e teleporte Danmaku. A contagem Danmaku começa ao receber o evento da habilidade. Em recarga do plugin com cargas anteriores, pode ser preciso aguardar a próxima ativação.
- O banco de habilidades AMS e o menu com mana usam os custos, as flags suportadas, os intervalos e os slots configurados. A IA seleciona o efeito e chama os slots de efeito após o débito. Invocações podem ocorrer sem grupo quando há morto elegível. Menus limitados ou vinculados a arma são deixados de fora. Modos personalizados de seleção, som, recusa e efeitos especiais de interface não são reproduzidos integralmente. O subplugin decide quem nasce como minion. O controlador trata minions vivos do tipo 1 e combatentes sem BossData no time de um boss sem boss adversário como invocações. Ignora o tipo 2, marcado como morto. Um clone com BossData e prioridade normal de boss pode usar o controlador de boss.

## Classes da equipe mercenária

O time é identificado pela oposição ao boss. O ciclo configurado exclui Spy. Jogadores reais não recebem comandos da IA.

| Classe | Comportamento a observar |
|---|---|
| Medic | Prioriza o marcador seguro, inclusive durante uma Über já ativa. Depois considera cura distante com a Crossbow, chamado humano e parceiro. Uma emergência ou Über em curso pode manter a Medi Gun. Procura soltar e retomar o feixe ao mudar de alvo. Evita duplicar o atendimento. Tenta usar Über de defesa ou de avanço. |
| Engineer | Avalia espaço, caixas, linhas de tiro, vizinhança de outras sentries e volumes func_nobuild. Pede a sentry, mantém o ângulo e espera o modelo de posicionamento válido, o fim da animação e o comando de ataque. Reposiciona após tentativas inválidas. Busca metal, acelera a construção, repara, monta dispenser e tenta melhorar a sentry. Quando há condições, tenta um par de teleporters com saída afastada. Pode interromper a tarefa para se defender. O transporte manual de um prédio já carregado fica com a IA nativa. |
| Heavy | Usa o dispenser, a sentinela ou o Engineer como referência e tenta manter livre o espaço de manutenção. Pode avançar com Über. |
| Scout | Flanqueia, alterna lados, tenta saltos no ar e procura ficar no alcance da arma. |
| Soldier e Demoman | Antecipam movimento para projéteis, tentam manter distância de explosões e se aproximam se estiverem longe demais. |
| Pyro | Aproxima-se para chamas, considera a secundária e usa airblast defensivo quando o alvo entra em contato. |
| Sniper | Busca uma linha de tiro, tenta zoom e mira na cabeça, recua se o boss encurtar a distância. |

O Medic considera Heavy, Demoman, Pyro, Engineer, Sniper, Medic e os demais, nessa ordem de peso. Distância extrema, vida crítica, outro feixe ativo e continuidade podem mudar a decisão. O excedente de 125% vale para o atendimento solicitado. Após a pausa, um humano também pode voltar a ser o parceiro normal do Medic. Um chamado dura até 7 segundos. A distância inicial padrão é 1100 HU, a de marcadores é 3600 HU e o raio de risco em local exposto é 305 HU. Esses dois últimos valores substituem 2050 e 520 do CFG antigo. Sob cobertura usa 68% desse raio. A rota de resgate evita quedas e lançadores. Se o feixe já alcança o alvo, a IA tenta curá-lo de onde está. Caso contrário, busca um ponto de onde o Medic tenha chão e visão do marcador. Pode tentar curar de longe mesmo com o boss próximo ao marcador quando a posição do Medic é segura. A rota considera os dois melhores candidatos da decisão. Para reviver, ela tenta alternar o ponto de mira e mede a vida do marcador. A IA reavalia o trajeto, a distância e o alvo. Usa a Medi Gun sobre entity_revive_marker. Não força respawn nem ignora permissões, atraso ou consentimento do plugin de reviver.

O Engineer tenta primeiro uma posição elevada aproveitável. Altura, necessidade de salto, indicação da malha, espaço para o modelo, munição e campo de tiro pesam na escolha. Se a subida falhar, tenta uma área aberta. Depois da sentry e do dispenser, trabalha nas melhorias. Com os dois funcionando, prioriza a sentry normal até o nível 3, depois avalia o teleporter. Pode completar um par iniciado ou antecipar o projeto se a sentry não admitir melhorias, como ocorre com a minissentinela. A saída planejada fica de 465 a 1.810 HU da sentry. A entrada fica perto dela. Depois tenta melhorar o dispenser e mantém a sentry abastecida. Perigo, sapper, dano, falta de metal e restrições de construção podem interromper o plano. Se faltar uma localização viável para a saída, o Engineer pode adiantar o dispenser e voltar a procurá-la. Ao escolher a saída, tenta encontrar cobertura, distância do boss e uma rota de volta. O local pode continuar exposto em um mapa aberto. Na fuga reduz a velocidade e para sobre a entrada. Abandona uma tentativa bloqueada após cerca de 1,1 s. A saída requer rota, espaço, metal e distância do perigo. A minissentinela não recebe tentativas de melhoria. Construções e reparos estão sujeitos aos custos e restrições do jogo, do mapa e do FF2R. O comportamento pode variar com equipamento modificado.

As classes mercenárias controladas consideram kits, caixas, munição caída e dispensers ativos. O padrão para buscar vida é abaixo de 60%. O Medic é mais conservador na procura de itens enquanto tem trabalho. O Engineer separa o metal da munição das armas. Quando precisa de metal, dá preferência a um dispenser abastecido ou a caixas acessíveis, mantém a tarefa entre coletas e evita temporariamente até quatro destinos que falharam. Com foguetes carregados e um bom ângulo do alto, o Soldier pode adiar a reposição por até 0,65 s. A IA abandona um destino se o item some, se o acesso se torna perigoso ou se o prazo acaba. Outras classes podem revidar durante o trajeto. A procura de posições elevadas e flancos considera altura, campo de visão, classes, aliados por perto e áreas já visitadas. A probabilidade padrão de 74% se aplica às oportunidades de patrulha, não a cada decisão. Resgate, perigo imediato, suprimentos e tarefas de construção podem adiar a exploração.

## Navegação

O plugin tenta ler `maps/<mapa>.nav` do TF2, versão 16 e subversão 1 ou 2. Usa grafo dirigido, busca A* com limites, cache de caminho e desvios locais por colisão. Uma aresta emperrada pode ficar temporariamente fora da busca. Até três buscas começam por ciclo, com uma verificação adicional de trabalho já feito e limite de 2400 expansões por busca. Há limites de 128 etapas por caminho, 11776 áreas lidas do arquivo, 12288 nós totais e 80000 conexões. Escadas verticais da malha não são processadas. Mapas antigos, enormes ou com dados incompatíveis podem cair no modo local.

No BSP de `vsh_2fortdesk_ff2` obtido do FastDL do administrador, o arquivo interno se chama `maps/vsh_2fortdesk_v8.nav`. A IA tenta o nome normal do mapa primeiro. Se estiver ausente e a leitura via sistema de arquivos do jogo funcionar, usa a malha alternativa com 238 áreas e 945 ligações. Veja `[alias 2fortdesk_v8]` em `sm_ff2brain_status`. Desative com `sm_ff2brain_nav_alias 0` e rode `sm_ff2brain_scan` se estiver em outra revisão do mapa. A leitura pelo Brain não instala a malha para o NextBot.

O poço do BSP analisado tem um volume de dano 5000 para RED com topo em Z = -512 e um teleporte distinto para BLU. Dos nove volumes de dano, oito acompanham outros objetos. A malha embutida tem rotas dirigidas do spawn RED para 14 das 20 caixas e 6 dos 10 kits. Em mapas com até 1700 nós, o plugin tenta conferir as ligações a partir da área atual para filtrar destinos isolados. Só descarta com base nessa verificação quando a busca completa termina dentro do orçamento de até 720 áreas. O acesso muda conforme o local de partida e as conexões aprendidas.

O registro recebido mostra 247 áreas carregadas. O teste local cobriu a malha de 238 áreas do BSP. Não substitua a malha do seu servidor pela interna para testar a IA.

Ao detectar freios repetidos na mesma borda, o controlador procura uma saída lateral com chão e espaço, mantém esse destino por até 1,37 s e conserva a mira de combate. Em pequenos desníveis de 21 a 60 HU pode tentar um pulo agachado após conferir passagem e chão atrás do degrau. Um desnível maior exige uma rota ou habilidade adequada. O chefe também considera descidas intermediárias com alvo visível e região de pouso verificada. Para sair de um ciclo, outras classes podem usar a descida local descrita acima. Esses testes são locais e não simulam a trajetória física completa.

O controle de movimento testa o chão na direção planejada e na direção da velocidade do bot. Há uma segunda checagem entre decisões. O Medic tem limite local de 62 HU. O padrão para descidas planejadas comuns é de até 112 HU. O Engineer pode usar o limite separado de retorno à base. O Hale em busca pode sair de uma saliência sem alvo confirmado. Testa duas distâncias, coluna de descida, amostras de chão e espaço de chegada. O limite dessa manobra é de 470 HU para o Hale acima de 240 HP e 242 HU nos demais casos elegíveis. Saltos, impulsos e perda de controle ainda podem causar quedas.

O plugin atualiza volumes de dano e tenta prever por cerca de 0,3 s o movimento de até 96 objetos sólidos, incluindo trens, portas e objetos físicos. Evita a região ocupada ou prevista e marca temporariamente locais de dano ambiental reconhecido. O cálculo é conservador para filtros de equipe, usa caixas alinhadas aos eixos e não simula perfeitamente a rotação, os scripts, a animação ou uma mudança brusca de direção. Não há sincronização automática com o horário de plataformas. A varredura manual recarrega a malha e as regras. As lembranças temporárias de dano expiram ou são limpas na troca de mapa.

Sem NAV o plugin registra trajetos no chão e sonda espaço caminhável a partir das áreas descobertas. A expansão é gradual e limitada. Não gera um arquivo NAV para o TF2. Um mapa sem malha pode afetar a própria capacidade dos bots nativos de entrar e jogar.

Em trigger_push, trigger_catapult, trigger_multiple e trigger_teleport, o controlador observa a entrada e procura evidência de impulso ou teleporte e posterior chegada com vida. Uma chegada observada pode gerar uma ligação em um único sentido. As tentativas de chegar a uma plataforma desconhecida são heurísticas. Um destino aprendido pode variar conforme direção, velocidade, classe e outros empurrões. Não há garantia da primeira travessia, da volta, de plataformas móveis ou de saltos entre todas as ilhas. O aprendizado é mantido em memória no mapa atual e é descartado ao trocar de mapa, recarregar o plugin ou usar o comando de nova varredura.

No BSP de vsh_crevice_ff2 analisado havia sete lançadores, quatro empurrões fracos, um grande volume descendente e nenhum NAV embutido. Um NAV externo do seu servidor ainda pode existir. O perfil de Crevice reconhece o nome do mapa e o nível inferior. Descobre a localização das placas em tempo de execução. Exclui grandes volumes e forças fracas conhecidas da lista de lançadores candidatos. Não altera a física, não dá dano artificial e não teleporta o bot por fora da habilidade.

## Ajustes sem recompilar

O arquivo `tf/cfg/sourcemod/ff2_bot_brain.cfg` reúne as 67 ConVars e os valores iniciais. Mude pelo console do servidor para testar e grave no arquivo para persistir.

- O valor de `sm_ff2brain_jump_speed` aceita 50 a 320 HU/s. Comece com 145 e use `[Run]` para avaliar. Para testar separadamente a busca de altura e os desvios use `sm_ff2brain_high_sentry 0` e `sm_ff2brain_edge_memory 0`. O freio de segurança continua funcionando.
- Para isolar papéis, use `sm_ff2brain_boss_enable 0`, `sm_ff2brain_red_enable 0`, `sm_ff2brain_spells 0` ou `sm_ff2brain_build 0`. A última deixa todo o Engineer nativo.
- Para permitir RAGE comum no último adversário ou abaixo de 24% de vida, use `sm_ff2brain_rage_exception 1`. Ainda exige um alvo vulnerável na área.
- Para testar separadamente, desligue a previsão de sólidos móveis com `sm_ff2brain_movers 0` ou a construção do par de teleporters com `sm_ff2brain_teleporter 0`. Os volumes de dano continuam sendo atualizados.
- Com oito ou mais bots sob controle, cada lote processa até dois. Com menos de oito, processa até três. A contagem de sondagens também pode encerrar um lote antecipadamente. `sm_ff2brain_budget_ms 2.5` é um limite flexível para novas buscas e expansão da malha no quadro. Uma tarefa já iniciada, a leitura de entidades e outras rotinas podem ultrapassá-lo. `slicePeak` indica o maior tempo de um lote medido desde o início do mapa. `budgetHits` conta interrupções pelo limite. Não é uma medição do tempo total do servidor.
- Se o custo da IA ficar alto, compare `sm_ff2brain_searches 1` e `sm_ff2brain_tick 0.18` com os padrões de 3 e 0.12. Verifique também a carga real do servidor. O tempo mostrado pelo plugin mede o ciclo de decisões e exclui o trabalho por comando e parte dos eventos.
- Os impulsos aéreos são pedidos de botão. O jogo ou a habilidade precisam conceder os pulos. A chave triple de bosses antigos é de dano, portanto ficou fora dessa detecção.

### Habilidades futuras

A primeira escolha é reutilizar os adaptadores existentes. Para uma habilidade de botão diferente, abra `addons/sourcemod/configs/ff2_bot_brain_abilities.cfg`. Troque o nome da seção de exemplo pelo nome exato da habilidade e ative `enabled`. As regras são opcionais, até 24. Use `sm_ff2brain_scan` entre rodadas para atualizar. O comando também descarta os caminhos aprendidos.

| Campo | Significado |
|---|---|
| button | Índice do bit. 1 pula, 2 agacha, 11 usa M2, 13 recarrega, 25 usa ataque especial. -1 somente declara impulsos extras. |
| air_jumps | Tentativas adicionais no ar, limitadas pela ConVar global. |
| hold e release_pitch | Segundos segurando e inclinação na soltura. Omitir a inclinação mantém a mira normal. |
| min_distance e max_distance | Intervalo em HU até o alvo. |
| ground, sight e escape | Exigir chão, exigir visão e usar somente em evasão. escape em 0 escolhe combate normal. |
| interval | Pausa mínima após soltar. A habilidade continua responsável pelo cooldown real. |
| min_rage, min_group e radius | Carga mínima, quantidade mínima de adversários agrupados e raio de avaliação. |

A regra extra só pressiona botões. Não inventa a sequência de um plugin desconhecido nem concede seus recursos. Não cadastre ações que disputem a mesma tecla com outra habilidade sem testar. Atributos opcionais no topo do boss, se preservados pelo FF2R, são `brain_air_jumps` e `brain_rage_radius`.

## Outros testes de integração

1. Teste primeiro com um boss bot. Observe `[Run]` ao começar uma perseguição longa. Depois jogue como Hale e observe os REDs, com um Medic vivo e uma morte normal. Confira `tf_bot_reevaluate_class_in_spawnroom=0`. Em 2FortDesk, confira a malha carregada, aproxime o Hale da borda e observe se o Medic freia. O mapa pode ter uma malha externa no servidor diferente da embutida.
2. Dê tempo e espaço ao Engineer, depois aproxime o Hale durante a construção. Confira metal, pedidos, eventos de construção, melhoria e reação ao perigo. A dupla de teleporters requer uma rodada longa.
3. Com o Hale longe, deixe um RED morrer em chão acessível ao Medic. Verifique se há um marcador de verdade e se a vida dele aumenta. Repita aproximando o boss durante o resgate.
4. Teste o Epic Scout a cerca de 500 HU e depois abaixo de 100 HU. Observe qual arma está de fato equipada.
5. Compare o comportamento com pouca vida e com pouca munição e use `sm_ff2brain_diag` logo após uma morte inesperada.

### Outros testes de habilidades

1. Carregue a versão em uma partida de teste sem outro controlador de bots. Use o Saxton Hale. Confira a perseguição dos últimos metros, a recarga inicial, o superpulo e o gasto da RAGE com um e depois dois alvos em visão.
2. Teste o HHH para teleporte, o Demopan para a troca de botões, Epic Scout para AMS, Gray Mann para mana e invocação com um morto elegível e Blitzkrieg para as cargas de teleporte. Observe o alvo e os contadores antes e depois do uso.
3. Chame um Medic ferido com o boss distante. Confira se o atendimento termina, se outro médico pode cuidar de um marcador e se a aproximação do Hale interrompe um resgate perigoso. Dê tempo ao Engineer para obter metal. Observe se o Heavy volta ao dispenser.
4. Em Crevice, atravesse um lançador, pouse vivo e confira se `links` aumenta. Consulte a lista de bots quando um deles parar, escolher o alvo errado ou falhar no lançamento.
5. Se algo falhar, ligue `sm_ff2brain_debug 1` por uma rodada, desligue com `sm_ff2brain_debug 0` e guarde a saída dos três comandos de diagnóstico e eventuais trechos do log de erros do SourceMod. Informe mapa, personagem e o que estava acontecendo.

Em `sm_ff2brain_status`, `attempts` é o número de tentativas de mobilidade. `used` conta eventos de habilidades de RAGE agrupados no tempo. `casts` conta pedidos de feitiço. Em `sm_ff2brain_bots`, `cmds` e `attackTicks` medem comandos e ticks com ataque solicitado. Nenhum desses contadores confirma dano, morte ou sucesso físico. Um job negativo pode identificar um marcador por referência de entidade.

## Referências de implementação

- [Entidade game_round_win no SDK da Valve](https://github.com/ValveSoftware/source-sdk-2013/blob/master/src/game/server/tf/entity_roundwin.cpp) e [regras de encerramento da rodada](https://github.com/ValveSoftware/source-sdk-2013/blob/master/src/game/shared/teamplayroundbased_gamerules.cpp). Foram consultadas as funções RoundWin e SetStalemate.
- Para a navegação, usei as cópias de vsh_minegay_ff2, vsh_crevice_ff2, vsh_military_area_ff2 e vsh_2fortdesk_ff2 disponíveis no [FastDL informado](https://github.com/Becker78/ff2/tree/main/maps). Os hashes dos BSP testados estão em `testes/resultado.txt`.

- [Restrições de construção no SDK da Valve](https://github.com/ValveSoftware/source-sdk-2013/blob/master/src/game/server/tf/tf_obj.cpp) e [regras de dano de queda](https://github.com/ValveSoftware/source-sdk-2013/blob/master/src/game/shared/tf/tf_gamerules.cpp).
- [Manutenção da sentry no SDK da Valve](https://github.com/ValveSoftware/source-sdk-2013/blob/master/src/game/server/tf/tf_obj_sentrygun.cpp).
- [API pública do TF2Items](https://github.com/asherkin/TF2Items/blob/master/pawn/tf2items.inc) e [implementação nativa](https://github.com/asherkin/TF2Items/blob/master/extension/extension.cpp) para a criação de armas com os atributos do item.
- [Índices do TF2](https://wiki.alliedmods.net/Team_Fortress_2_Item_Definition_Indexes) para os slots e as classes das entidades.
- [FF2 Rewrite 1.3.319](https://github.com/Batfoxkid/Freak-Fortress-2-Rewrite/tree/1.3.319/addons/sourcemod/scripting) e os 13 personagens e cinco subplugins fornecidos pelo administrador.
- [SourceMod 1.12](https://sm.alliedmods.net/smdrop/1.12/) e [OnPlayerRunCmd](https://sourcemod.net/new-api/sdktools_hooks/OnPlayerRunCmd).
- [NAV do Source SDK](https://github.com/ValveSoftware/source-sdk-2013/blob/master/src/game/server/nav_file.cpp) e [Medi Gun](https://github.com/ValveSoftware/source-sdk-2013/blob/master/src/game/shared/tf/tf_weapon_medigun.cpp).
- [Goomba TF2](https://github.com/Flyflo/SM-Goomba-Stomp-Addons) e [Revive Markers de Wolvan](https://forums.alliedmods.net/showthread.php?t=244208).
- [Arquivos NAV usados nos testes](https://github.com/jiimjaam/tf-navmesh). Não são instalados ou redistribuídos no pacote.

- [Gerenciador de bots](https://github.com/ValveSoftware/source-sdk-2013/blob/master/src/game/server/tf/bot/tf_bot_manager.cpp), [troca de classe](https://github.com/ValveSoftware/source-sdk-2013/blob/master/src/game/server/tf/bot/behavior/tf_bot_behavior.cpp), [implementação do bot](https://github.com/ValveSoftware/source-sdk-2013/blob/master/src/game/server/tf/bot/tf_bot.cpp) e [construtor do Engineer](https://github.com/ValveSoftware/source-sdk-2013/blob/master/src/game/server/tf/tf_weapon_builder.cpp) no SDK da Valve.
- [Revive Markers público](https://github.com/Wolvan/SourceModPlugins/blob/a94f4c6559c1e23b0dd98aca6f8ae82b17dc3182/ReviveMarkers/ReviveMarkers.sp). A revisão consultada declara 1.7.1, mesma versão relatada no diagnóstico. O Brain procura a entidade de jogo e só consulta as ConVars existentes.
- [Dispenser](https://github.com/ValveSoftware/source-sdk-2013/blob/master/src/game/server/tf/tf_obj_dispenser.cpp) e [teleporter](https://github.com/ValveSoftware/source-sdk-2013/blob/master/src/game/server/tf/tf_obj_teleporter.cpp) no SDK da Valve.
- [BSP do FastDL](https://raw.githubusercontent.com/Becker78/ff2/main/maps/vsh_2fortdesk_ff2.bsp.bz2) analisado separadamente. Os arquivos do mapa não acompanham o plugin.

- [Disparo de projéteis](https://github.com/ValveSoftware/source-sdk-2013/blob/master/src/game/shared/tf/tf_weaponbase_gun.cpp), [lançador de stickies](https://github.com/ValveSoftware/source-sdk-2013/blob/master/src/game/shared/tf/tf_weapon_pipebomblauncher.cpp) e [espadas](https://github.com/ValveSoftware/source-sdk-2013/blob/master/src/game/shared/tf/tf_weapon_sword.cpp) do Source SDK.

O código do plugin é distribuído sob GPL-3.0-or-later. Os dois cabeçalhos do projeto FF2R estão em compilar/include, sem alterações. Os avisos originais desses arquivos permanecem válidos.
