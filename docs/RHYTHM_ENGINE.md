# Rhythm Engine

O caminho mínimo gera batidas com BPM manual. Para arquivos locais, analise MP3/WAV/OGG em trabalho assíncrono e produza uma lista de tempos, segmentos de tempo e confiança. Indexe cache pelo conteúdo e pela versão do algoritmo. Mantenha ajustes do usuário separados da análise bruta.

Agende alvos pelo relógio de reprodução, com compensação de latência calibrada. Reconstrua a posição do agendador após pausa ou seek. Beatmaps versionados descrevem eventos e dificuldades. Pontuação combina janelas de timing, precisão e combos. Guarde recordes por beatmap e dificuldade.

Distribua apenas fixtures próprias ou autorizadas. Use casos sintéticos de BPM fixo, mudança de andamento, silêncio e offset conhecido.

## Metrônomo manual

Abra **Rhythm Aim**, escolha um andamento inteiro de 30 a 300 BPM e inicie o metrônomo. A primeira batida ocorre no início, e cada batida seguinte usa o tempo absoluto da sua posição na grade. A conversão para microssegundos arredonda cada posição para cima, com erro inferior a um microssegundo para cada batida, sem acumular arredondamentos. Após um quadro atrasado, o painel pula as batidas atrasadas e toca apenas a atual. O som usa um pulso gerado pelo aplicativo, sem arquivos externos. A entrega do pulso ainda depende da atualização da interface e da saída de áudio.

## Treino com alvos e calibração

Selecione **Treinar com alvos** em Rhythm Aim. O treino começa em pausa e usa uma faixa de pulsos de 30 segundos. Em pausa, você pode informar uma posição e aplicá-la. Reiniciar volta ao início e mantém o ajuste durante o treino. O alvo atual segue a última batida da posição de reprodução, inclusive depois de avançar ou voltar.

A leitura compensa a latência estimada da saída de áudio. Em pausa, use **Atraso dos alvos** para calibrar de −250 a +250 ms. Um valor positivo atrasa os alvos. O valor da saída é a estimativa do driver. A calibração manual também pode levar em conta a diferença percebida entre áudio e imagem. [Relógio de áudio no Godot](https://docs.godotengine.org/en/stable/tutorials/audio/sync_with_audio.html)

Na execução local de referência, o WASAPI reportou 10,0 ms de latência de saída. Durante nove batidas a 120 BPM a 60 passos de física por segundo, a atualização do alvo chegou entre 0,45 e 20,04 ms depois da batida estimada. A comparação usou o relógio registrado pelo aplicativo. Atraso acústico e latência do monitor exigem medição externa.

### Prévia de áudio local

O seletor aceita MP3, WAV RIFF e OGG Vorbis com até 32 MiB. A leitura e a criação do stream são feitas sob demanda em uma thread de trabalho. A faixa fica no computador e não é copiada para a biblioteca. As três fixtures de teste são tons sintéticos originais de 440 Hz gerados com FFmpeg e não fazem parte do executável.

### Análise de andamento

A análise mistura até os primeiros 180 segundos de áudio local em janelas de 10 ms, fora da thread principal. Ela identifica ataques por aumento de energia, estima BPM pela mediana dos intervalos válidos e indica mudança quando três intervalos consecutivos confirmam o novo andamento. A regularidade mede a proporção de intervalos compatíveis com a mediana. Pulsos fracos, síncopes e subdivisões podem alterar a estimativa. As fixtures sintéticas verificam silêncio, 120 BPM, transição para 80 BPM e offset com tolerâncias de 1 BPM e 12 ms. [Decodificação por AudioStreamPlayback](https://docs.godotengine.org/en/stable/classes/class_audiostreamplayback.html#class-audiostreamplayback-method-mix-audio)

### Beatmaps

O documento v1 guarda os pulsos originais em microssegundos, duração, BPM manual opcional, offset e dificuldade. A geração refaz os eventos em ordem sem modificar os pulsos originais. BPM zero preserva o andamento detectado. BPM manual cria uma grade a partir do primeiro pulso. Fácil usa pulsos alternados e alvos centrais. Normal alterna os pontos da arena. Difícil alterna alvos laterais com janela de 240 ms.

### Pontuação

Um acerto vale 200 pontos até 50 ms, 150 até 150 ms e 100 até 250 ms da batida. Erros, janelas excedidas e pulsos sem acerto quebram o combo. A precisão mostra a fração de disparos que acertaram. Os recordes aceitam empates e são comparados por beatmap e dificuldade, ou por BPM no metrônomo. A sessão inteira precisa ser concluída sem seek nem alteração da calibração durante a execução.

### Biblioteca e cache

A biblioteca referencia o arquivo original e usa SHA-256 do conteúdo para reutilizar a análise da versão atual. Reabra a mesma faixa em outro caminho para atualizar a referência. Alterar o conteúdo cria outra entrada de cache e substitui a referência anterior naquele caminho. Remover uma faixa apaga sua referência e seu cache, preservando o áudio e os recordes. Cancelar descarta o resultado da operação em andamento.
