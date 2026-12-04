# Rhythm Engine

O caminho mínimo gera batidas com BPM manual. Para arquivos locais, analise MP3/WAV/OGG em trabalho assíncrono e produza uma lista de tempos, segmentos de tempo e confiança. Indexe cache pelo conteúdo e pela versão do algoritmo. Mantenha ajustes do usuário separados da análise bruta.

Agende alvos pelo relógio de reprodução, com compensação de latência calibrada. Reconstrua a posição do agendador após pausa ou seek. Beatmaps versionados descrevem eventos e dificuldades. Pontuação combina janelas de timing, precisão e combos. Guarde recordes por beatmap e dificuldade.

Distribua apenas fixtures próprias ou autorizadas. Use casos sintéticos de BPM fixo, mudança de andamento, silêncio e offset conhecido.

## Metrônomo manual

Abra **Rhythm Aim**, escolha um andamento inteiro de 30 a 300 BPM e inicie o metrônomo. A primeira batida ocorre no início, e cada batida seguinte usa o tempo absoluto da sua posição na grade. A conversão para microssegundos arredonda cada posição para cima, com erro inferior a um microssegundo para cada batida, sem acumular arredondamentos. Após um quadro atrasado, o painel pula as batidas atrasadas e toca apenas a atual. O som usa um pulso gerado pelo aplicativo, sem arquivos externos. A entrega do pulso ainda depende da atualização da interface e da saída de áudio.
