# Planejamento de expansões

As issues ligadas registram decisões de escopo e dependências. Os testes descritos aqui são critérios para protótipos futuros. As expansões ficam fora da primeira release.

## Classic Aim ([#56](https://github.com/Ruthraas/Ascend/issues/56))

Reutilizar câmera, disparo, pool de alvos, tempo de sessão, métricas e painel de resultados. Cada modalidade define geração, validade e pontuação. Usar seed fixa, relógio simulado e as seguintes fixtures.

| Ordem | Modalidade | Caso de referência |
| --- | --- | --- |
| 1 | Flickshot | Alvos alternam lados em ordem, um ativo por vez. Um acerto antecipado avança somente uma casa. |
| 2 | Target Switching | Três alvos ativos, uma ordem destacada. Acertar fora da ordem conta erro sem avançar. |
| 3 | Pixelshot | Alvo de raio pequeno e distância fixa. Raios sintéticos tangente e fora do raio têm resultados distintos. |
| 4 | Precision | Janela fixa e peso por distância do centro. Dois acertos ordenados pela distância produzem pontuação monotônica. |
| 5 | Reaction | Atraso aleatório por seed. Tentativa antes do aparecimento é inválida. Medir diferença entre aparecimento e primeiro acerto. |
| 6 | Strafe Tracking | Alvo lateral com inversão. Comparar tempo na área do alvo em duas repetições com o mesmo relógio e input. |

## Rhythm Aim ([#57](https://github.com/Ruthraas/Ascend/issues/57))

Prototipar primeiro Flick e Micro sobre eventos discretos do mesmo beatmap de referência. Depois, testar Tracking e Strafe com intervalos. As quatro variantes usam o relógio de reprodução e as tolerâncias da #37. Comparar a reprodução integral e um seek que comece no meio da faixa. Pausa e retomada preservam os eventos já pontuados.

| Protótipo | Janela e verificação |
| --- | --- |
| Flick | Um alvo destacado por batida. Testar um disparo dentro, na fronteira e fora da janela. |
| Micro | Alvos próximos em batidas consecutivas. Alternar direção com seed fixa e verificar que uma batida aceita uma única pontuação. |
| Tracking | Contato acumulado num intervalo do beatmap. Uma fixture com contato parcial calcula a fração usando apenas o intervalo ativo. |
| Strafe | Alternância lateral nos marcadores do beatmap. Um input atrasado só afeta o intervalo correspondente. |

## Competitive Academy ([#58](https://github.com/Ruthraas/Ascend/issues/58))

Cada etapa interna representa prática demonstrada. A conclusão não prevê patente competitiva. Usar guias interativos da #50 e rubricas locais com objetivo, evidência e possibilidade de repetir.

| Etapa | Pré-requisito pedagógico | Objetivo verificável |
| --- | --- | --- |
| Níveis 1–5 | Nenhum | Configurar controle, reconhecer objetivos, mover, parar e acertar um alvo por vez. |
| Níveis 6–10 | 1–5 | Distinguir funções de armas, explicar compra básica e executar dois movimentos guiados. |
| Níveis 11–15 | 6–10 | Reconhecer funções de agentes e habilidades e escolher uma resposta para um cenário. |
| Níveis 16–20 | 11–15 | Dar callouts claros, replanejar com uma informação nova e demonstrar disciplina entre rodadas. |
| Ferro | 16–20 | Executar o básico sob tempo e explicar o próprio erro. |
| Bronze | Ferro | Cooperar na compra e escolher posicionamento que proteja o objetivo. |
| Prata | Bronze | Usar habilidades e comunicação para assumir ou ceder espaço. |
| Ouro | Prata | Coordenar trades e retomar espaço com um colega. |
| Platina | Ouro | Escolher rotação com informação incompleta e justificar o risco. |
| Diamante | Platina | Alternar padrões e explicar o efeito sobre o controle territorial. |
| Ascendente | Diamante | Coordenar equipe em retomadas e preparar uma opção para o pós-plant. |
| Imortal | Ascendente | Aplicar uma rubrica de clutch e comparar duas alternativas durante a revisão. |
| Radiante | Imortal | Liderar plano adaptativo e rever decisões com evidências de várias sessões. |

Revisar com quatro amostras. Um iniciante conclui 1–5 com instruções autoexplicativas. Uma decisão de compra em Bronze usa vocabulário apresentado nos níveis 6–10. Um exercício Ouro de trade exige cooperação. Um clutch em Imortal exige comparação com alternativa. Conferir que fundamentos, armas, economia, movimentação, agentes, habilidades, comunicação, leitura de jogo, posicionamento, território, trades, clutches, equipe e disciplina aparecem antes de serem exigidos.

## Ambientes 3D ([#59](https://github.com/Ruthraas/Ascend/issues/59))

Autorar blocos próprios no Blender e exportar GLB para importação em Godot. Conservar o fonte, versão do exportador, autoria e permissões conforme a [política da Map Academy](MAP_ACADEMY.md). Relacionar marcadores 2D e pontos 3D por IDs estáveis. Validar a transformação com três pontos de referência, incluindo um desalinhado dos outros dois. [Importação 3D no Godot](https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/importing_3d_scenes/available_formats.html)

O cenário de referência é uma arena original de um piso com três salas e rota de 60 segundos repetível. Começar com até 50 mil triângulos visíveis e 100 chamadas de desenho, comparando com a arena atual no mesmo build e hardware. Medir três execuções em 1080p no Compatibility Renderer, com tempo de carregamento, frame time p95, memória de pico e tamanho incremental. Rever orçamento com a medição antes de autorar novos cenários.

## Treinos complementares ([#60](https://github.com/Ruthraas/Ascend/issues/60))

| Módulo | Exercício e apoio educacional | Dependência e evidência |
| --- | --- | --- |
| Sound Trainer | Identificar setor e distância de sinais sonoros próprios. O guia explica pistas e limites do equipamento. | Áudio local e conteúdo autorizado. Matriz de respostas por setor e teste com volumes igualados. |
| Economy Trainer | Escolher compra com orçamento e objetivo sintéticos. A lição explica motivos de compra e economia. | Vocabulário da Academy. Quatro rodadas fixas com orçamento esperado e explicação da escolha. |
| Decision Trainer | Escolher ação num estado de jogo fictício com informação limitada. A revisão mostra consequências de alternativas. | Marcadores e rubricas da Academy. Três cenários repetidos para verificar justificativa e consistência. |
| Clutch Academy | Exercitar prioridade e comunicação em etapas curtas. A lição discute opções e revisão pós-rodada. | Decision Trainer e guias de posicionamento. Dois cenários pareados com rubrica por objetivo, tempo e informação. |

## VOD Review local ([#61](https://github.com/Ruthraas/Ascend/issues/61))

Selecionar um vídeo local, reproduzir, pausar e registrar marcadores em milissegundos com texto e categoria. Persistir referência ao vídeo e notas em arquivo versionado local. Se o arquivo mudar de local, oferecer religação. Mantê-lo fora dos arquivos exportados de anotações.

Ogg Theora `.ogv` é o primeiro formato a validar com o player nativo. O protótipo mede leitura da posição e navegação temporal antes de prometer seek preciso. MP4 e WebM ficam para avaliação de decodificador e empacotamento. Validar com uma gravação original de 30 segundos com relógio sobreposto, uma cópia renomeada e um arquivo truncado. Usar material produzido pelo projeto ou com autorização registrada. [Formatos de vídeo no Godot](https://docs.godotengine.org/en/stable/tutorials/animation/playing_videos.html)

## Rotinas adaptativas ([#62](https://github.com/Ruthraas/Ascend/issues/62))

Começar com precisão, tempo no alvo e frequência de conclusão nas sessões locais comparáveis. Segmentar pelo jogo, exercício e dificuldade. A janela inicial usa até cinco sessões válidas, pelo menos três sessões e, para disparos, 30 tentativas. Preservar a rotina fixa da #28 até atingir a amostra mínima. Exibir qual métrica motivou a mudança, intervalo observacional e opção de manter o exercício anterior.

Avaliar com histórico vazio, duas sessões, desempenho estável, queda consistente, melhora recente e mudança de dificuldade. Reproduzir o mesmo histórico duas vezes e exigir a mesma explicação. Uma sessão atípica não deve inverter a recomendação. Verificar a taxa de mudanças sem benefício observável num piloto voluntário antes de ampliar os sinais.

## Perfis de outros jogos ([#63](https://github.com/Ruthraas/Ascend/issues/63))

Primeiro candidato para estudo: Counter-Strike 2, por permitir validar a conversão de sensibilidade em um perfil separado. Confirmar coeficiente e fonte verificável e revisar permissões antes de incorporar qualquer conteúdo. O contrato exige ID estável, defaults, coeficiente horizontal por unidade de sensibilidade, fonte, versão e arquivos isolados por perfil. A conversão mantém distância por volta e rejeita coeficiente ausente ou DPI inválido.

Preparar duas fixtures sintéticas com coeficientes diferentes, verificar conversão de ida e volta com tolerância e confirmar que alterar idioma, DPI ou sensibilidade de uma não modifica a outra. Incluir perfil antigo migrável e versão desconhecida. Nenhuma etapa exige consultar processo, conta, telemetria ou cliente do jogo.

## Conteúdo comunitário ([#64](https://github.com/Ruthraas/Ascend/issues/64))

Planejar extensão do contrato de presets da #45. Começar com importação e exportação manuais de um pacote de dados versionado. Manifesto com ID, versão, autor, licença, fonte, idioma e lista de arquivos com hash. Exibir origem e alterações antes de confirmar a instalação. Conteúdo sem autorização verificável fica em rascunho. Curadoria registra motivos de rejeição e remoção de uma revisão, preservando versões instaladas até a decisão local do usuário.

Casos de importação planejados: pacote válido, versão futura, arquivo ausente, checksum divergente, caminho fora do destino, entradas duplicadas e pacote maior que o limite. Validar schema e conteúdo em área temporária e publicar a revisão antiga ou nova inteira. A #45 deve estabilizar o formato de presets antes de fechar a decisão sobre compatibilidade.

## Sincronização ([#65](https://github.com/Ruthraas/Ascend/issues/65))

Fluxo planejado. O usuário escolhe ativar, vê quais tipos de dados sairiam do dispositivo e seleciona o que sincronizar. Com a opção desligada, o app continua local. Desativar interrompe envios e preserva cópias locais. A exclusão remota é explícita e aceita tentativa posterior em caso de falha de rede.

O cliente local é a fonte de trabalho. Sessões são imutáveis por ID, com reenvio idempotente. Para preferências em conflito, mesclar campos independentes e mostrar os valores concorrentes para escolha quando o mesmo campo mudou. Exclusões usam marcador de remoção versionado, com retenção e confirmação de propagação. Migrar uma cópia e validar schema antes de trocar a versão ativa.

Testar duas máquinas offline alterando campos iguais e diferentes, reenvio de uma sessão, deleção concorrente, revogação de consentimento com fila pendente e servidor em versão anterior. Nenhuma tentativa deve bloquear o uso da cópia local. O provedor, os limites de retenção e a gestão de credenciais ficam para validação antes da implementação.
