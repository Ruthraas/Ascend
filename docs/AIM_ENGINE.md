# Aim Engine

Uma cena de sessão recebe perfil de jogo, regras, seed opcional e duração. Capture movimento relativo do mouse em modo capturado e aplique deslocamento angular por contagem, independente do delta. Separe yaw e pitch, limite pitch e valide o FOV e a conversão do perfil com fixtures de rotação. Libere a captura em pausa e perda de foco.

Use raycast no ambiente próprio. O ciclo de vida do alvo vai do agendamento à ativação, acerto ou expiração e devolução ao pool. Separe critérios de spawn, pontuação e encerramento. Registre eventos com relógio monotônico, ids de alvos e unidade explícita. Reiniciar limpa a sessão e preserva o perfil.

Classic, Rhythm e Combat fornecem regras de exercício. O motor é responsável por entrada, câmera, disparo, colisão, alvos e telemetria.

## Arena de treino

Instancie `training/aim/arena/training_arena.tscn` para obter o cenário básico. A área interna mede 20 × 28 m, com limite vertical de 4,5 m. O piso está em Y = 0. As seis superfícies de limite usam corpos estáticos na camada 1. As marcações servem de referência visual e deixam a área de treino livre.

Os pontos `SpawnPoints/Start` e `SpawnPoints/AlternateStart` ficam ao nível do piso e apontam para −Z. Use a altura do corpo e da câmera do modo de treino ao instanciar o jogador. Para inspecionar a arena, abra `training/aim/arena/arena_preview.tscn` como cena independente.

## Câmera FPS

Instancie `training/aim/camera/fps_camera.tscn` na altura dos olhos. A raiz gira no eixo horizontal, e o nó `Pitch` gira no eixo vertical, limitado a ±89°. Cada evento usa `screen_relative` e aplica a rotação sem multiplicar pelo tempo de quadro. [Entrada de mouse no Godot](https://docs.godotengine.org/en/4.7/classes/class_inputeventmousemotion.html)

A prévia carrega as preferências do perfil VALORANT. A rotação em graus por contagem é o coeficiente do perfil multiplicado pela sensibilidade salva. O DPI descreve o mouse do jogador. A câmera usa o FOV horizontal em graus e conserva esse ângulo quando a proporção da janela muda. O Godot aceita valores de 1° a 179°. Valores previamente salvos fora desse intervalo são ajustados ao limite mais próximo, preservando as demais preferências. [Projeção Camera3D](https://docs.godotengine.org/en/4.7/classes/class_camera3d.html)

A prévia da arena captura o cursor com um clique. Esc, perda de foco, pausa ou remoção da câmera restauram o modo anterior do cursor e a acumulação de entrada. Cenas de treino podem controlar a captura por `capture_mouse()` e `release_mouse()`.

## Movimentação FPS

`training/aim/player/fps_player.tscn` reúne a cápsula de colisão e a câmera FPS. Instancie o corpo ao nível do piso em um dos pontos de entrada. A velocidade é aplicada no passo de física. A direção segue o yaw da câmera e as diagonais mantêm a velocidade máxima do movimento em linha reta. O motor do Godot resolve contato com o piso, paredes, obstáculos e deslizamento. [CharacterBody3D no Godot](https://docs.godotengine.org/en/4.7/classes/class_characterbody3d.html)

Na prévia da arena, clique para capturar e use WASD e Espaço, ou os controles salvos, para andar e pular. Esc libera o cursor e suspende os comandos de movimento.

## Disparo simulado

O jogador lê a ação `fire` enquanto a câmera está capturando o mouse. O emissor guarda a posição e a direção da câmera no instante da pressão e consulta o espaço físico no passo seguinte. Pressões repetidas sem soltar o controle geram um único disparo. Ao liberar a captura, as entradas pendentes são descartadas.

O raio percorre até 30 m por padrão. A camada 1 contém oclusores da arena, a camada 2 contém o jogador e a camada 3 contém os alvos. O primeiro contato resolve o disparo como acerto ou bloqueio. A ausência de contato resolve como erro. Cada consulta emite um `shot_resolved` com origem, ponto final, resultado e colisor, quando houver. [Consultas de raio no Godot](https://docs.godotengine.org/en/4.7/classes/class_physicsrayqueryparameters3d.html)

## Reutilização de alvos

`TargetPool` pré-carrega as instâncias ao entrar na cena. Chame `spawn(posição_local, duração)` no passo de física. A esfera deve caber nos limites da área e ficar livre de paredes, jogadores e outros alvos. A rotina retorna `null` em caso de posição inválida ou capacidade esgotada.

Ao expirar ou ser devolvido com `release(alvo)`, o alvo some e sai da camada de colisão. A prévia devolve o alvo após um acerto e reutiliza a mesma instância em três posições. O disparo ignora um alvo devolvido mesmo quando a consulta seguinte acontece no mesmo passo de física.

## Tempo de sessão

`SessionClock` mede tempo ativo em microssegundos com um relógio monotônico. Pausar congela a contagem e o tempo de vida dos alvos. Retomar usa a duração restante. Encerrar emite uma única notificação, tanto pelo botão quanto ao atingir o limite. [Relógio monotônico do Godot](https://docs.godotengine.org/en/4.7/classes/class_time.html)

A prévia inicia uma sessão de 30 segundos. Os botões permitem pausar, retomar, encerrar e reiniciar. Esc ou perda de foco pausam a sessão e liberam a captura do mouse. Reiniciar volta ao primeiro ponto, esvazia a fila de disparos, limpa o feedback e devolve os alvos ao pool. A câmera mantém a sensibilidade e o FOV do perfil.

## Métricas de mira

A arena registra um evento por disparo resolvido e mantém o resumo da sessão em memória. O painel exibe as métricas ao pausar ou encerrar. O timestamp é o tempo ativo da sessão em microssegundos no instante da pressão. Acertos contam para a precisão. Bloqueios e disparos sem contato contam como erros, com resultados distintos nos eventos.

A reação mede o intervalo da aparição até o disparo que acerta a mesma ativação do alvo. O erro angular em graus compara a direção do disparo com a direção do centro do alvo ativo no instante da pressão. Eventos sem alvo ou sem uma direção válida não entram na média angular. Uma média sem amostras aparece como traço. A precisão começa em 0% e reiniciar limpa os eventos.

## Sessões Classic Aim

No menu Classic Aim, escolha a duração em segundos e a dificuldade, depois inicie a sessão na arena. A duração aceita inteiros de 1 a 3.600 segundos. As dificuldades Fácil, Normal e Difícil dão aos alvos respectivamente 4,5 s, 3 s e 1,5 s antes de expirar. A prévia Classic usa os mesmos controles, perfil e cronômetro do Aim Engine.

A pontuação soma 100 pontos por acerto e desconta 25 por erro, incluindo disparos bloqueados. O resultado mínimo é zero. A pontuação aparece ao pausar ou encerrar e volta a zero ao reiniciar.

## Gridshot

Selecione Gridshot no Classic Aim. A grade tem nove células e mantém até três alvos ativos, um por célula. Ao acertar ou expirar, o pool recebe o alvo e o próximo passo de física tenta ocupar uma célula livre. Células bloqueadas são ignoradas. Se a grade atingir o limite ou ficar sem posição válida, a reposição espera uma vaga.

A sessão sorteia posições com uma seed. Reiniciar aplica a mesma seed na mesma versão do Godot. Uma nova sessão sorteia outra. O erro angular usa o alvo ativo mais alinhado à direção da mira. Ao encerrar, todos os alvos são desativados e a reposição para. [RandomNumberGenerator no Godot](https://docs.godotengine.org/en/4.7/classes/class_randomnumbergenerator.html)

## Microshot

Selecione Microshot no Classic Aim. O primeiro alvo aparece no centro, a 6 m do ponto de vista inicial. Cada reposição parte da posição anterior e desloca o alvo entre 1,5° e 3°, medidos a partir do ponto de vista inicial. O motor tenta outras direções quando uma posição sai da área do exercício ou está bloqueada. Reiniciar a sessão restaura a seed.

## Tracking

Selecione Tracking no Classic Aim. Siga o alvo com a mira a partir da posição inicial. A dificuldade ajusta a velocidade da trajetória. O motor amostra a mira a cada passo de física e contabiliza o intervalo até a próxima amostra quando a mira estava no alvo. O resultado mostra o tempo acumulado e a porcentagem da sessão ativa. Pausar congela a trajetória e a contagem. Reiniciar volta ao início e zera o resultado.

## Resultados do Classic Aim

Ao encerrar ou atingir o limite da sessão, o painel mostra pontuação, acertos, erros e precisão dos exercícios de disparo. Uma sessão sem disparos tem pontuação zero e precisão indisponível. Tracking mostra o tempo e a porcentagem no alvo. Use Reiniciar para repetir a configuração ou Menu para voltar ao menu principal.

## Calculadoras e conversão

O Sensitivity Lab lê a sensibilidade e o DPI salvos ao abrir pela primeira vez. A calculadora não altera essas configurações. eDPI é sensibilidade × DPI. A distância em cm/360° é 360 × 2,54 / (eDPI × coeficiente horizontal do perfil). Para converter, o painel calcula a sensibilidade que produz a mesma distância no jogo e DPI de destino. VALORANT é o perfil distribuído inicialmente. A fórmula também aceita outros pares de perfis válidos quando disponíveis.

## Comparação de sensibilidade

A comparação usa 90% e 110% da sensibilidade informada. A ordem é baixa, alta, alta, baixa. Em cada bloco, há amostras de 10 segundos de flicks curtos, longos e microajustes. A posição do jogador fica fixa. Os flicks usam a mesma sequência por tarefa e os microajustes usam a mesma seed em todos os blocos. Mantenha o DPI físico do mouse igual ao informado.

Os resultados completos são gravados em `user://sensitivity_history/` com ID da comparação, ordem, repetição, tarefa, sensibilidade, DPI e métricas. Reiniciar descarta a tentativa vigente e mantém a ordem. Encerrar a comparação preserva amostras completas. O Sensitivity Lab mostra as amostras recentes e mantém as preferências do perfil intactas.

### Análise da comparação

A análise usa o primeiro disparo por ativação. O erro assinado é a projeção angular no sentido da mira inicial para o centro do alvo. Um erro acima de +0,1° indica que a mira passou do alvo e abaixo de −0,1° indica que ficou antes. Movimentos com direção inicial a menos de 0,1° do centro ou disparos fora do hemisfério do alvo não fornecem uma medida assinada. A estabilidade usa o desvio padrão desses erros por amostra.

São exigidas 12 amostras com pelo menos três erros assinados cada. A regra compara seis pares da mesma tarefa e repetição. Uma configuração se destaca em um par se melhorar a precisão em pelo menos 5 pontos percentuais ou reduzir a dispersão ou o viés absoluto em pelo menos 0,25°, sem piorar outra métrica além do respectivo limiar. Diferenças pequenas em todos os pares indicam empate. Resultados conflitantes ou inconsistentes indicam confiança baixa. Com cinco ou mais pares favoráveis e nenhum contrário, a faixa para reteste fica entre a configuração vencedora e o ponto médio das testadas. Essa regra exploratória não é um intervalo estatístico nem altera as configurações.

## Combat Aim

A arena usa aceleração horizontal própria. Strafe pontua com velocidade lateral de pelo menos 2,5 m/s. Parar e atirar exige velocidade de até 0,5 m/s dentro de 400 ms após um strafe. Deadzoning exige a mesma velocidade em até 180 ms após inverter a direção ainda em movimento. O disparo precisa acontecer com o jogador no chão. Essas janelas pertencem ao simulador Ascend.

Peek Training usa cobertura original, com tempo exposto contado pela linha de visão até o centro do alvo. Jiggle Peek exige saída lateral de até 1,65 m e acerto nos primeiros 350 ms de exposição. Wide Swing exige pelo menos 2 m de deslocamento e 2,5 m/s laterais.

Crosshair Placement alterna referências a 1,65 m; Head Tracking move uma referência lateralmente na mesma altura. O HUD mostra o desvio angular médio durante a captura do mouse.

One Tap exige um intervalo de 280 ms. Burst Control permite três disparos por rajada e exige 320 ms para reabrir a rajada. Spray Control repete ao segurar, limita o grupo a oito disparos e exige pausa de 400 ms. Trigger Discipline verifica a mira sobre um alvo ativo.

O duelo usa um bot local que reage enquanto tem linha de visão. Um acerto vence o duelo. Três acertos do bot ou o término do relógio encerram a tentativa. As dificuldades mudam a demora da reação.

## Custom Aim

O editor valida de um a seis alvos simultâneos. Distância frontal e raio são medidos em metros a partir da posição fixa de treino. O movimento lateral percorre a mesma faixa em sentidos alternados e usa a velocidade informada. A reposição começa a contar após o acerto ou o vencimento da vida do alvo, definida pela dificuldade. Pontos por acerto e penalidade por erro afetam o placar da sessão, com mínimo de zero.

Reiniciar repete a configuração. Voltar pelo menu da arena reabre o editor com os mesmos campos. A #45 trata da biblioteca de presets e do compartilhamento.

Os presets do Custom Aim ficam no diretório de dados local. Salvar adiciona os campos atuais à lista. Selecionar um preset restaura a configuração no editor. A troca usa JSON no formato `ascend.custom_exercise`, versão 1, com nome e parâmetros validados pelos mesmos limites do editor. Importações inválidas, versões desconhecidas e nomes já existentes não alteram a biblioteca. A exportação exige um destino JSON novo.
