# Aim Engine

Uma cena de sessão recebe perfil de jogo, regras, seed opcional e duração. Capture movimento relativo do mouse em modo capturado e aplique deslocamento angular por contagem, independente do delta. Separe yaw e pitch, limite pitch e valide o FOV e a conversão do perfil com fixtures de rotação. Libere a captura em pausa e perda de foco.

Use raycast no ambiente próprio. O ciclo de vida do alvo vai do agendamento à ativação, acerto ou expiração e devolução ao pool. Separe critérios de spawn, pontuação e encerramento. Registre eventos com relógio monotônico, ids de alvos e unidade explícita. Reiniciar limpa a sessão e preserva o perfil.

Classic, Rhythm e Combat fornecem regras de exercício. O motor é responsável por entrada, câmera, disparo, colisão, alvos e telemetria.

## Arena de treino

Instancie `training/aim/arena/training_arena.tscn` para obter o cenário básico. A área interna mede 20 × 28 m, com limite vertical de 4,5 m. O piso está em Y = 0. As seis superfícies de limite usam corpos estáticos na camada 1. As marcações servem de referência visual e deixam a área de treino livre.

Os pontos `SpawnPoints/Start` e `SpawnPoints/AlternateStart` ficam ao nível do piso e apontam para −Z. Use a altura do corpo e da câmera do modo de treino ao instanciar o jogador. Para inspecionar a arena com uma câmera fixa, abra `training/aim/arena/arena_preview.tscn` como cena independente.
