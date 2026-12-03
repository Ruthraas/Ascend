# Aim Engine

Uma cena de sessão recebe perfil de jogo, regras, seed opcional e duração. Capture movimento relativo do mouse em modo capturado e aplique deslocamento angular por contagem, independente do delta. Separe yaw e pitch, limite pitch e valide o FOV e a conversão do perfil com fixtures de rotação. Libere a captura em pausa e perda de foco.

Use raycast no ambiente próprio. O ciclo de vida do alvo vai do agendamento à ativação, acerto ou expiração e devolução ao pool. Separe critérios de spawn, pontuação e encerramento. Registre eventos com relógio monotônico, ids de alvos e unidade explícita. Reiniciar limpa a sessão e preserva o perfil.

Classic, Rhythm e Combat fornecem regras de exercício. O motor é responsável por entrada, câmera, disparo, colisão, alvos e telemetria.
