# Validação do FF2 Bot Brain 0.12.0

## Testes específicos da 0.12.0

A pasta inclui o código dos testes e a saída em `resultado.txt`. Os testes usam a lógica do fonte de produção, uma máquina virtual SourcePawn e substitutos dos nativos do jogo. A simulação não equivale a uma partida. Não medi a taxa de eliminações, a estabilidade em produção ou a redução percentual dos travamentos.

| Cenário | Evidência e limites |
|---|---|
| Retorno ao mesmo lugar | Testei movimento em linha reta, voltas curtas e um círculo amplo. Também simulei uma tentativa que expira sem movimento e outra que chega ao destino, mas só recebe crédito ao tocar o chão. |
| Desvio por outro piso | Um grafo de oito nós oferece dois caminhos e uma ilha alta sem entrada. O algoritmo escolheu a subida ligada ao início, manteve a rota por três passos e considerou o outro ramo ao evitar uma direção. Recusou uma ligação bloqueada. |
| Pulo comum | Duas solicitações repetidas na mesma posição foram vetadas. Uma solicitação deliberada de escada foi preservada. A contagem de pulos numa partida ainda depende da geometria e das habilidades. |
| Saída de Crevice | Oito posições, incluindo coordenadas do diagnóstico, com quatro limites de velocidade. Em 32 de 32 trajetos, a simulação passou pelas duas portas e selecionou uma proposta externa de sentinela. Usei um corpo de 48 HU, apoio de toda a base e colisão com os sólidos estáticos. Portas já abertas. Sem adereços estáticos adicionais, jogadores ou teste de construção no motor. |
| Engenheiro com 26 rejeições | Em piso livre, com o contador de rejeições em 26 e o prazo da busca vencido, a IA preparou a construção local. Os testes anteriores de holograma válido, inválido, troca de ferramenta e investimento foram repetidos. |
| Cercas das sete plataformas | Usei o BSP para verificar com corpo de 48 HU a entrada aberta e a obstrução do lado oposto em cada uma. Também testei quatro aproximações por plataforma em cinco velocidades, 230, 300, 310, 360 e 400 HU/s. Chegaram ao centro 140 de 140 trajetos no modelo com as paredes do mapa e sete pisos planos sintéticos. O teste impede que o ponto inicial fique dentro de uma parede. As quatro origens se adaptam às paredes de cada poço. Não mede a ativação real nem a altura do voo. |
| Aberturas de 2FortDesk | A varredura vertical com corpo de 48 HU detectou a colisão na linha dos dois gatilhos laterais e a passagem livre nas linhas deslocadas. Para as duas laterais, simulei posições e velocidades de aproximação, impulso, correção horizontal, saída e confirmação de pouso. Para o terceiro eixo, testei a abertura e a disponibilidade de chão superior. Não há simulação física contínua do impulso. |
| Pedra em Crevice | A manobra procura um piso mais baixo com caminho e apoio confirmados. O teste de sólidos estáticos não inclui a colisão individual da pedra do print. Essa situação ainda precisa ser conferida no servidor. |

## Cenários da 0.11.0 repetidos nesta revisão

Os dados dos mapas vieram dos BSP do FastDL fornecido. Os comandos foram testados com o código do plugin em uma máquina virtual SourcePawn, usando substitutos locais das funções do jogo. Os arquivos de mapa ficam fora do pacote. Os dois modos de execução passaram pelos mesmos casos.

| Cenário | Resultado e alcance |
|---|---|
| Saída RED em Minegay | O leitor de entidades confirmou a porta de 64 HU, o gatilho e a ordem temporizada de quebra. Simulei a porta aberta com largura de colisão do bot de 48 HU. As 11 posições de nascimento em quatro limites de velocidade permitiram 44 saídas de 44. A simulação move um bot por vez, sem colisão entre jogadores ou lógica de abertura do servidor. |
| Caixa do boss | O BSP confirmou o objeto com 100 HP. O teste simula o resultado do traço contra a entidade e a redução de HP. Verifica ordem de golpe, acompanhamento de dano, desistência sem progresso e recusa com vida zero. Não executa o registro de dano do TF2. |
| Degraus e Engineer | O trajeto de aproximação do Engineer chegou à área da escada em X = 1.216, Y = 55. Dois desníveis inferiores e sete na escada levaram a nove ordens de pulo com agachamento. As nove verificações começam em posições independentes. Falta demonstrar a subida contínua no motor do TF2 e o posicionamento final da sentry. |
| Crevice | As coordenadas dos sete pares de placas e lançadores, os estados iniciais e os tempos de ativação foram conferidos no BSP. A rotina de teste injeta os centros das sete plataformas, simula proximidade, espera e impulso, verifica o bloqueio do Ctrl precoce e a mudança de destino após falha. Não simula os disparos reais dos gatilhos, a malha de terreno deformável ou a passagem completa do fundo até o topo. |
| Previsão de pouso | Testei a queda em duas gravidades, um ponto alto fora de alcance, a queda com velocidade inicial para baixo, um alvo lateral em movimento, o recuo da previsão no limite de um abismo e o bloqueio do Ctrl sobre um vazio. A ação real da habilidade depende do subplugin do boss. |
| Soldier | Verifiquei a fuga solicitada com arma padrão a 495 HU sem Canhoneiras e o comando conjunto com mira já preparada. As demais verificações de preparação, arma e decolagem estão descritas abaixo. |
| Round | Verifiquei os dois prazos, um humano revivendo, ausência de espectadores, eliminação de um time e término pelo menor prazo. Os nativos simulados receberam SetTeam 0, RoundWin e remoção da entidade temporária. É necessário conferir a reação real do servidor ao empate. |
| Military Area sem NAV | Na geometria estática, alimentei a expansão com os 17 pontos de spawn. A simulação ligou os 16 pontos RED ao BLU no grafo em 249 ciclos. O pico foi de 108 sondagens numa etapa de expansão. A busca verifica conectividade e não percorre fisicamente os caminhos. |
| Estabilidade | Foram simulados 30 encerramentos de mapa com trabalho pendente. Verifiquei descarte de ordens antigas, sessão e classe, cancelamento de temporizadores, ausência de regeneração por padrão, rejeição de troca de dono e integridade do inventário. A causa da queda relatada permanece em aberto. |

## Resultado offline

- Compilei o fonte entregue com o compilador oficial SourcePawn 1.12.0.7267 e `-E`, que trata avisos como erros. O verificador de bytecode terminou com código 0. O arquivo da pasta `plugins` é o gerado na compilação de validação.
- A bateria sem BSP passou em 1.912 asserções por execução. Em 2FortDesk, cada metade da simulação de movimento passou em 1.483 asserções. Cada bateria foi executada no modo padrão e no interpretador. Os conjuntos se sobrepõem e os totais não devem ser somados. A bateria de oficina e os cenários gerais de combate rodam fora da execução com BSP. Os 48 trajetos no mapa são divididos pelo sinal da coordenada Y.
- A 300°/s, o giro de 180° chegou ao alvo no comando 47, com intervalos de 15 ms. Verifiquei o limite de 4,52° por comando nesse cenário, a reação a um contato atrás, o bloqueio de tiro antes da confirmação visual, o desaparecimento do alvo e o limite de correção quando a visão externa diverge.
- O teste com o Epic Scout simula o medidor 200, a pistola 209 e a melee 1127. Verifica troca por distância, queda do carregador, bloqueio de uma arma sem consumo e o fim desse bloqueio. Um teste completo de OnPlayerRunCmd verifica a liberação do disparo e sua interrupção após obstrução.
- O teste de caminho simula a criação e a destruição de um marcador, o reaproveitamento do índice e a escolha de um desvio. Verifica o prazo e o isolamento por bot da penalização de uma ligação. A simulação de suporte verifica a escolha do dispenser aliado, a recusa do inimigo, a proteção do Engineer, o recuo do Medic e o pedido de Über.
- Testei perfis de todas as classes, exclusões, falhas de equipamento, restauração de slots e ausência da API de acessório. A simulação exige que o pedido ao TF2Items inclua a preservação dos atributos do item. Não carrega a extensão real.
- Em uma sequência de 63 comandos, a saída do Soldier incluiu uma única combinação de pulo, agachamento e tiro, na amostra 46. Testei também pouca vida, arma vazia, teto baixo, poço, tempo de recarga, ausência de impulso, confirmação de decolagem, troca para a pá e limite de um pedido de golpe por salto. A condição de salto foi simulada pelo bit correspondente em m_nPlayerCondEx2. O teste não simula a explosão real, o crítico ou a atuação da função opcional de acessório do TF2Utils no binário do servidor.
- O ambiente de oficina usa um piso plano, sentinela e dispenser com caixas sólidas de 40 por 40 HU e alturas de 66 e 55 HU, comandos a cada 15 ms, decisões a cada 120 ms e colisão horizontal simplificada. O teste chama a lógica da classe e OnPlayerRunCmd. As funções de teste simulam movimento, recebimento de metal e registro dos golpes. Nenhum desses créditos é aplicado pelo plugin ao jogo.
- O cenário parte de 10 de metal, sentinela a 31 HU, dispenser a 176 HU e uma caixa de tamanho médio atrás das construções. Variei a orientação do conjunto a cada 45° e o estoque de metal entre 0 e 65. Nas 16 combinações, houve contorno, coleta, volta e investimento observado de pelo menos 100. A primeira implementação só passava nas oito posições alinhadas com os eixos. O teste das diagonais motivou a correção da saída de sobreposição.
- Na repetição longa a 45°, com pistola vazia, simulei 650 ms de troca para a chave, até 25 de metal por golpe com intervalo mínimo de 800 ms e reposição da mesma caixa após dez segundos. Houve uma troca de arma, investimento inicial de 10, recebimento de 65 do dispenser e quatro coletas de 100. A simulação chegou ao nível 3, com 400 investidos. As alterações no metal e no nível vêm do simulador, condicionado ao comando de ataque, à ferramenta, à direção e à distância. No servidor, o jogo e os subplugins determinam o resultado.
- Também verifiquei a escolha de uma caixa a 87 HU em vez de um dispenser a 176 HU, a reação a oito direções de ameaça, o cancelamento das outras ordens e a volta à chave. Em uma base completa, com o teleporter desligado, o controlador manteve a posição durante 100 decisões e retomou a reposição ao detectar oito balas na sentinela.
- A regressão anterior esperava tiro durante a busca de metal e espera a 81 HU do dispenser. As novas verificações exigem ausência de ataque durante a coleta, avanço a 81 HU e espera a 58 HU. A verificação de uma caixa atrás do dispenser agora admite a saída lateral quando a direção direta atravessaria o prédio.
- Testei subidas e descidas com inclinações sintéticas de 20%, 40%, 60% e 80%, uma parede sobre a rampa, perigo temporário, um degrau de 49 HU, um poço e a consulta de altura em uma área longa. No BSP, testei trechos nas duas rampas junto a Y = ±704 em ambos os sentidos. Cada passagem tem 14 amostras de posição. O teste verifica intenção de movimento, salto e freio. Não reproduz a aceleração ou as colisões exatas do TF2.
- A rotação de 180° a 540°/s atingiu o destino no comando 32 de uma sequência a 15 ms, sem disparo inicial. O teste verifica o limite de variação, o caminho curto entre 180° e −177°, a repetição no mesmo instante e a desativação da suavização. A observação pelo jogador continua pendente.

### O que foi verificado na 0.10.0

| Cenário | Verificação |
|---|---|
| Mira | O teste mantém o primeiro ângulo em 0°, muda o foco para um jogador a 180° e força uma gravação externa de 0° antes de cada comando. Em 65 comandos de 15 ms, a mudança horizontal ficou abaixo de 4,53° por amostra e todos os 26 comandos com ataque ocorreram dentro da tolerância. A mudança seguinte de alvo bloqueou o ataque. Os olhos e o efeito da correção são simulados. |
| Composição | Cruzei 1–24 bots mercenários, zero a quatro Medics humanos e as duas possibilidades de controle do Hale. Foram 240 combinações com a escala padrão, verificando cotas e ausência de Spy. Também testei o teto zero. |
| Resgate | Verifiquei a interrupção de uma busca por munição e de um desvio para assumir um marcador seguro. Outro Medic não pôde reservá-lo ao mesmo tempo. O aumento simulado de HP com feixe conectado foi contabilizado. A aproximação do inimigo liberou a tarefa. |
| Robôs | A decisão trocou o boss por um minion mais próximo da luta, retomou o boss quando a invocação se afastou e preferiu um Buster identificado antes de armar. Com o estado armado, ordenou recuo. Esses testes injetam as marcações e não executam o código do Gray. |
| Armas | A previsão levou a mira à frente de um alvo lateral e recusou uma trajetória obstruída. O teste percorreu o início da carga, botão mantido, soltura, registro da entidade simulada, tempo de armação por arma, risco próprio, pedido de detonação e mudança de dono. A entrega do escudo foi testada com falha e sucesso simulados, a espada foi equipada, houve pedido de investida, golpe e recuo. O Pyro recuou no airblast e 0,68 s depois. |
| Defesa | O Engineer protegeu-se no lado oposto da torre e mudou de posição com o Hale. Ele rejeitou uma torre sem vida e ordenou fuga quando ela desapareceu com o inimigo a 693 HU. Verifiquei também o descarte de um local de construção recusado. |

### Borda do livro e posições elevadas

Usei os planos de colisão dos dois livros do BSP. O teste coloca o centro do Hale em X = 505, 509 ou 513, Z = 102,1 e cinco pontos de Y em cada lado. A caixa do jogador pode tocar a borda mesmo quando o raio vertical central passa ao lado da capa. O ensaio usa o Hale sem alvo confirmado e com a janela de falta de progresso já vencida.

Com uma distância fixa de busca, a região próxima às rampas falhou em seis das 30 posições. Adicionei outra distância de busca com outros ângulos e amostras de piso ao longo do segmento. Nos 30 pontos, o código recusou a direção obstruída de salto e indicou um piso inferior com movimento para fora e mira acompanhando a saída. O teste verifica o comando após a frenagem. Não há integração de física do Hale até a aterrissagem. As coordenadas foram escolhidas a partir do BSP, sem presumir a posição exata do print.

Em dois inícios de RED próximos de X = 896 e Y = ±128, o planejador encontrou destinos 155 HU mais altos para o Engineer e o Heavy sem base formada. O Sniper encontrou desníveis de 93 e 62 HU. A primeira implementação desistia no primeiro ponto sem rota. A revisão verifica destinos alternativos. Esses testes medem a escolha do destino com o grafo e os sólidos do mapa, sem confirmar a construção, a chegada nem a aprovação pelo TF2. Usam duas posições hipotéticas do adversário, nav interna e sorteio determinístico. As zonas dinâmicas de proibição não estão representadas nessa prova.

A contagem de tempo de uma rodada no host depende da carga real. O limite flexível por quadro e o trabalho por lote não garantem um tempo máximo. Compare `slicePeak`, `budgetHits` e `decision ms` após uma troca de mapa com a mesma quantidade de bots. O teste não mede a duração no JIT x86.

### Regressões mantidas

- A regressão da 0.6.0 que congelava a aproximação à sentry exigia um timeout da ferramenta. A 0.7.0 exige que o bot detecte e inicie um caminho alternativo antes desse timeout. O teste de manutenção durante a aproximação impede que o progresso em combate conte como melhoria.
- A reprodução do The Combine começa com 130 de metal, 305 no dispenser e sentry nível 1. O teste simula o jogo debitando até 25 por golpe e entregando lotes de 60 do dispenser. Verifica 400 de investimento em dois níveis e a ausência de projetos prematuros de teleporter. São consequências simuladas pelo teste. A IA só usa os comandos do bot. Em outro caso faltam 5 para terminar o nível e restam 5 de metal.
- O teste com dispenser vazio verifica escolha de uma caixa segura, desvio de um lançador e ganho observado de 40. Os testes de reação verificam fuga diagonal com obstáculo atrás do bot, cancelamento de construção e da coleta, alvo se aproximando rapidamente, alvo oculto em outro andar e volta à manutenção. Outros cobrem área proibida de construção, expiração de rejeições, volume de dano surgindo no pouso, pouca vida, poço, gravidade alta e isolamento das restrições de caminho do Engineer.
- A simulação do Engineer reproduz a situação de 110 de metal, sentry nível 1 e dispenser ausente, com e sem mudanças de distância. Inclui dano ao adversário durante o bloqueio, descarte do ponto, uso da chave durante o intervalo, nova tentativa local, construção simultânea e prioridade da sentry antes do teleporter. Exercita também a reposição de balas e foguetes com vida cheia e a variação de metal investido.
- As simulações de suprimentos incluem limite de munição, duas caixas seguidas, acessos alternativos, dano e risco, progresso de coleta e retomada do feixe de cura pelo Medic. As de boss incluem escudo no slot de arma e pistola 209 ao mesmo tempo, observação do carregador, escolhas AMS em duelo e tentativas de subida com obstáculos.
- As simulações da 0.5.0 verificam dois ciclos da distribuição de classes, a exclusão de humanos e invocações, falhas de criação e equipamento da Crossbow, preservação da Medi Gun, cura distante e prioridade de um resgate. Também cobrem mira invertida em 180°, percurso circular, avanço útil, dano contínuo, flanco com visão bloqueada, prateleira com piso abaixo, rejeição de queda alta, minions vivos e mortos, retirada de Sniper, prioridade de caixas, troca de caixa sem progresso, uso da chave, momento do teleporter e nova aproximação do marcador.
- Os testes básicos dos andares usam um obstáculo, uma prateleira e um teto sintéticos. A verificação adicional do BSP está descrita abaixo.
- A regressão da 0.4.0 exercita a ativação e restauração da ConVar de spawn, a corrida antes do salto e o envio de controles em OnPlayerRunCmd, o cancelamento por baixa velocidade ou direção incorreta, o desvio lateral com manutenção de ataque, a escolha de altura e a tentativa de salto em um degrau simulado de 49 HU. Também cobre a prioridade do marcador sobre o chamado humano durante uma Über, o retorno ao jogador quando o marcador desaparece, aproximação por alcance do feixe, busca de metal mesmo com estoque zero, coletas sucessivas, progresso da chave, escolha de saída antes da entrada, parada sobre a entrada e a decisão de atirar do alto ou repor foguetes.
- As simulações incluem uma arma primária vazia, uma pistola no inventário fora do slot esperado, melee de perto, arma sem progresso, bloqueio de troca indesejada, tentativa de montagem antes da hora, área inválida, colocação autorizada, tipo e modo do teleporter, reação à aproximação do Hale, chave inglesa, recuperação de metal, vida e munição, item oculto, criação de tarefa de resgate, conexão com marcador, progresso e interrupção por risco. O chão simulado termina em X = 512. O teste verifica se as decisões e o controle entre ciclos interrompem movimento perigoso. O ambiente simulado não tem física completa e não executa os subplugins.
- O leitor aceitou uma malha mínima válida e recusou nove entradas problemáticas, entre elas arquivo truncado, versão incorreta, identificador repetido e vizinho ausente.
- Em 11 malhas reais, seis Arena e cinco VSH, comparei 1.991 consultas de existência de caminho com uma busca em largura independente em Python. Em 1.870 havia caminho e em 121 não havia. A classificação da busca em SourcePawn coincidiu nas 1.991 consultas. Os testes usam portas da equipe RED e os custos do grafo, sem limite de tempo por quadro, obstáculos móveis ou colisões físicas. Não medem comprimento ótimo, realização do trajeto ou taxa de vitória.
- A malha de 2FortDesk embutida no BSP do FastDL contém 238 áreas e 945 ligações. Verifiquei os 42 pontos de spawn RED, as 20 caixas e os 10 kits. A maior distância de um desses itens até o retângulo da área mais próxima foi 0,974 HU, considerando a altura média. A partir da área de spawn RED, 14 caixas e 6 kits tinham rota dirigida. Fiz 30 verificações adicionais desses destinos em SourcePawn com o filtro de conectividade e a busca de caminhos, separadas das 1.991 consultas gerais. Um ponto sem caminho no grafo inicial ainda pode ser atingido por uma mecânica especial ou por conexão aprendida.
- O seu log mostra uma malha de 247 áreas. A malha disponível para este teste tem 238. O BSP tinha nove volumes de dano, oito com entidade pai. O volume inferior possui filtro RED e topo em Z = -512. A análise é dos dados gravados no arquivo. Um servidor pode carregar um NAV externo ou alterar entidades durante a rodada.

A saída do compilador, do verificador e dos testes está em `resultado.txt`. A lista de hashes das malhas está em `mapas.sha256`. O arquivo `arquivos.sha256` na raiz do pacote lista os arquivos entregues, exceto o próprio manifesto.

## Retorno a partir dos livros de 2FortDesk

O programa `desk_geometry.py` extrai as faces de 803 sólidos convexos da geometria estática principal do BSP do FastDL. As funções de teste em `bindings.cpp` realizam interseções de raios e varreduras aproximadas de caixas contra esses planos. Nenhum arquivo de geometria do mapa é instalado. As coordenadas de teste dos livros ficam fora do plugin. O perfil de Minegay, por sua vez, inclui posições de passagem.

A malha interna possui 31 ligações dirigidas com diferença de altura arredondada de 256 HU. O teste amostra 50 pontos em duas grades espelhadas. Dois pontos sem piso e espaço suficiente na altura de referência ficaram de fora. Dos 48 válidos, 36 passaram na procura de uma descida direta e 12 encontraram saída após deslocamento horizontal simulado.

A segunda passagem usa a malha de 238 áreas, três lançadores representados por círculos, dois locais hipotéticos de sentry sob os livros e os movimentos pedidos pelo controlador. O teste calcula uma aproximação do movimento a cada 15 ms, com oito passos por decisão, gravidade de 800 HU/s², limite de velocidade horizontal no chão de 300 HU/s e controle aéreo simplificado. Nas 48 posições de partida houve observação de pouso, aproximação a menos de 65 HU da posição da sentry com visão e pedido de ataque com a chave em até 155 decisões. Estes são cenários simulados com a mesma geometria. Não são partidas de TF2.

O teste de descida no BSP, separado da oficina, não inclui a colisão física com prédios, os outros jogadores, adereços, submodelos, entidades em movimento, a física integral da Source, o custo das consultas no jogo ou o efeito dos subplugins. O posicionamento real dos prédios do print não foi fornecido. O NAV do servidor difere do disponível para o teste. Não se deve interpretar a contagem como taxa de sucesso em jogo.

## Limites da validação

Não executei um servidor TF2 nesta validação. A conexão com o servidor da BedHosting, o NextBot real, o atraso da rede, o registro de acertos, o carregamento do SMX no JIT x86 do servidor, a disponibilidade do arquivo interno via Valve FS, o balanceamento, a interação entre TF2Items, Weapons Manager e FF2R na aplicação do inventário, o comportamento exato do Revive Markers instalado, os custos de CPU em partida e a execução física das construções e travessias permanecem sem confirmação. A mensagem de timeout não basta para atribuir a falha à IA ou a outro componente.

## Como repetir os testes offline

Os arquivos desta pasta são auxiliares de desenvolvimento, não plugins para instalar. O teste de lógica inclui o fonte de produção. O teste da malha chama o mesmo ParseTF e o mesmo Search. Para os nativos ausentes fora do servidor, bindings.cpp dá ao spshell versões mínimas de funções matemáticas, leitura de arquivo, mapas de strings, propriedades de armas, traços simplificados e clientes de teste. A simulação de formatação cobre o campo de carga e nomes rage_new_weapon com sufixo numérico e ignora o conteúdo textual dos eventos. As verificações desses eventos usam contadores e estados.

1. Em uma árvore separada do [SourcePawn](https://github.com/alliedmodders/sourcepawn) na revisão `11b22edb634b9764d19fd28699e03289cfd18520`, com AMTL e AMBuild, execute `python3 testes/install_test_shell.py /caminho/da/arvore` a partir da raiz deste pacote. O auxiliar altera somente o arquivo vm/shell/shell.cpp dessa árvore de teste. Faça isso em uma cópia de desenvolvimento descartável. Não faça alterações no servidor.
2. Construa a árvore com AMBuild. No ambiente Linux x86_64 desta validação foram usados o alvo x86_64 e a remoção de -Werror na compilação C++ da VM devido a avisos de signedness do GCC. Isso não modifica o compilador oficial do plugin ou o SMX. Disponibilize o spshell de teste como ./spshell e o verificador como ./verifier na raiz do pacote.
3. Com o compilador oficial do SourceMod acessível no PATH, use os comandos abaixo. Os NAVs ficam em uma pasta separada chamada mapas e devem corresponder a mapas.sha256.

```bash
./verifier tf/addons/sourcemod/plugins/ff2_bot_brain.smx
spcomp64 -E -icompilar/include -itf/addons/sourcemod/scripting testes/test.sp -otest.smx
spcomp64 -E -icompilar/include -itf/addons/sourcemod/scripting testes/nav.sp -onav.smx
./spshell test.smx
./spshell -i test.smx
python3 testes/check_inputs.py
python3 testes/check_maps.py mapas
python3 testes/check_desk.py vsh_2fortdesk_ff2.bsp mapas/vsh_2fortdesk_v8.nav
NAV_TEST_FILE=mapas/vsh_2fortdesk_v8.nav ./spshell nav.smx
python3 testes/desk_geometry.py vsh_2fortdesk_ff2.bsp desk.brush
for side in -1 1
do
    FF2_DESK_HALF=$side FF2_DESK_BRUSHES=desk.brush NAV_TEST_FILE=mapas/vsh_2fortdesk_v8.nav ./spshell test.smx
    FF2_DESK_HALF=$side FF2_DESK_BRUSHES=desk.brush NAV_TEST_FILE=mapas/vsh_2fortdesk_v8.nav ./spshell -i test.smx
done
python3 testes/check_routes.py vsh_minegay_ff2.bsp
python3 testes/check_routes.py vsh_crevice_ff2.bsp
for map in minegay crevice military_area
do
    python3 testes/desk_geometry.py "vsh_${map}_ff2.bsp" "$map.brush"
    FF2_DESK_BRUSHES="$map.brush" ./spshell test.smx
    FF2_DESK_BRUSHES="$map.brush" ./spshell -i test.smx
done
python3 testes/pit_test.py crevice.brush flat.brush
FF2_DESK_BRUSHES=flat.brush ./spshell test.smx
FF2_DESK_BRUSHES=flat.brush ./spshell -i test.smx
```

Os cenários adicionais são despachados pelo número de sólidos estáticos do arquivo de teste. Use os BSP dos hashes em `resultado.txt`. São 1.277 sólidos em Minegay, 926 em Crevice e 125 em Military Area. Verifique na saída os títulos correspondentes. Não use outra revisão desses mapas para reproduzir as contagens.

Para repetir a inspeção de 2FortDesk use o BSP descompactado e o NAV original de dentro do ZIP na seção 40 do BSP. Use uma compilação otimizada do executável de testes (nesta execução, -O2 para a unidade de compilação do shell). O teste não precisa de acesso ao servidor. A árvore de testes é separada da instalação do SourceMod.
