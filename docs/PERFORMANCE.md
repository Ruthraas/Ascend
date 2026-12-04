# Performance

Metas iniciais a medir em builds release: distribuição <150 MB, RAM no menu <150 MB, RAM em treino <400 MB e 144 FPS em hardware compatível. Registre tamanho do .exe e do instalador, working set, picos, FPS, frame time p95, tempo até menu interativo e variação de memória após reinícios repetidos.

Documente hardware, driver, Windows, versão do build, renderizador, resolução, limites de FPS e cenário. Compare menu frio, menu ocioso, sessão com alvos e análise musical simultânea. Carregue módulos sob demanda, reutilize alvos e mova análise de áudio para fora da thread principal.

## Primeira medição do Aim Engine

Amostra de 3 de dezembro de 2026 no commit `369aa1b`, com Godot 4.7.2 release, Compatibility e OpenGL 3.3. Ryzen 5 5600G, GeForce RTX 3060 com driver 621.40, 15,87 GiB de RAM visível e Windows 11 Pro build 26300. Foram três processos por cenário, a 1920 × 1080, sem VSync ou limite de FPS, com janela fora da área visível, 1 segundo de aquecimento e 4 segundos de coleta.

| Cenário | FPS médio, faixa | Quadro p95, faixa | Working set médio, faixa | Pico de working set |
| --- | ---: | ---: | ---: | ---: |
| Menu ocioso | 699,60–1456,86 | 1,79–4,06 ms | 156,11–158,58 MiB | 158,81 MiB |
| Arena com movimento e disparos | 214,99–244,24 | 11,42–12,19 ms | 176,10–245,55 MiB | 248,58 MiB |
| Arena com 30 reinícios por execução | 223,70–296,40 | 7,00–10,96 ms | 175,83–180,31 MiB | 182,20 MiB |

O executável sem instrumentação tinha 109.228.296 bytes. O primeiro quadro do menu apareceu entre 912 e 1.144 ms após o início do processo. Nos 60 disparos simulados, o p95 da pressão aceita até a resolução variou entre 15,54 e 17,76 ms por execução. Após 30 reinícios, o working set médio variou de −0,11 a +0,68 MiB em relação à amostra inicial.

Nesse equipamento, o tamanho ficou abaixo de 150 MB e a RAM em treino abaixo de 400 MB. O menu excedeu 150 MB de RAM. A média em arena ultrapassou 144 FPS, com quadros p95 acima do orçamento de 6,94 ms para sustentar essa cadência. A latência cobre a fila interna e o passo de física. A medição fora da área visível exclui latência do mouse, apresentação no monitor e condições reais de uso. Os 30 reinícios por execução cobrem uma amostra curta de estabilidade de memória. A análise musical e o instalador serão medidos quando estiverem disponíveis.

### Reproduzir

Use o binário de console do Godot e os templates de exportação da mesma versão. Na raiz do checkout, execute o script, que cria uma compilação instrumentada em um checkout isolado e grava os resultados individuais em `build/aim-benchmark-*/report.json`.

```powershell
./tests/benchmarks/run_aim_benchmark.ps1 -Godot C:/caminho/para/godot_console.exe -Runs 3
```

A arena percorre strafes a 60 passos de física por segundo e solicita um disparo a cada 200 ms. O cenário de reinício faz 30 reinícios e compara amostras do working set antes e depois. A suíte headless verifica a invariância da sensibilidade com o mesmo replay a 30, 60 e 144 FPS.

## Histórico local

Classic Aim grava um arquivo JSON versionado por sessão finalizada em `user://session_history/`. A gravação usa um temporário no mesmo diretório, flush e renomeação. Uma gravação interrompida antes da renomeação deixa o temporário fora da leitura do histórico. Reenviar o mesmo registro com o mesmo ID não cria uma segunda sessão. A leitura adapta o formato plano v0 em memória e preserva o arquivo original. Versões desconhecidas ficam no disco para uma versão compatível do Ascend.

SQLite foi avaliado para consultas e índices. Na etapa atual, cada sessão gera apenas um pequeno resumo, e arquivos independentes evitam regravar todo o histórico. A leitura percorre os arquivos quando solicitada. Reavalie SQLite quando o volume do histórico ou as consultas de evolução justificarem índices e a dependência nativa.

A tela Desempenho lista sessões da mais recente para a mais antiga, com filtros de exercício, dificuldade e recordes pessoais. Para concorrer a recorde, a sessão deve chegar à duração configurada e registrar disparos ou tempo positivo no alvo. Cada grupo compara o mesmo jogo, exercício, dificuldade e duração. Vence a maior pontuação nos exercícios de disparo ou o maior tempo no alvo no Tracking. Todos os empates no maior valor recebem a marca de recorde pessoal.

## Evolução

O gráfico mostra até 30 sessões que correspondem aos filtros, em ordem cronológica. Uma marca no eixo indica uma sessão sem amostra e o traçado é interrompido nesse ponto. A escala usa zero como base e 100% como teto para precisão. As demais métricas usam o maior valor da janela arredondado para cima, com teto mínimo de 1.

- Precisão é a porcentagem de acertos entre os disparos.
- Reação média e variação da reação usam milissegundos. A variação é o desvio padrão populacional e exige dois tempos de reação.
- Velocidade é a quantidade de acertos por minuto de sessão ativa.
- Microajuste é a média dos deslocamentos angulares maiores que zero e de até 3° entre um erro e o disparo seguinte contra a mesma ativação de alvo. A métrica mede as poses dos disparos.
- Erro angular médio é a distância angular até o centro do alvo, em graus, nas amostras válidas.

As sessões gravadas antes da coleta de variação da reação e microajustes apresentam lacunas nessas séries. Tracking não produz amostras para as métricas de disparo.

## Rotina e recomendações

A rotina diária pede uma sessão completa de Gridshot, Microshot e Tracking. A data local é gravada no fim da sessão. Para registros antigos, o painel converte o horário UTC usando o fuso atual. Os três treinos mais recentes abrem a configuração original com uma nova seed.

A recomendação usa até cinco sessões completas com amostras por modalidade. Com pelo menos três sessões de disparo e 30 disparos, precisão abaixo de 70% sugere Microshot. Com pelo menos três sessões de Tracking e tempo no alvo inferior a 60%, sugere Tracking quando a regra de precisão não se aplica. Os percentuais são ponderados pelo número de disparos ou pelo tempo ativo. Na ausência de uma recomendação por métricas, o painel sugere o próximo exercício pendente.
