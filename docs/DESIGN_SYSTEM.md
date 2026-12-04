# Design system

Centralize Theme e tokens em ui. Comece com superfícies escuras, texto de alto contraste, um acento para ações e estados com rótulo ou ícone além da cor. Defina variações de botão, campo, controle deslizante, cartão e texto com foco visível, estados desabilitado e pressionado.

Use containers, expansão e rolagem para resize e escalonamento. Valide teclado, retorno de foco, texto longo em en/pt-BR e opção de reduzir movimento. Padronize estados vazio, carregando, erro e sucesso. A tela de treino prioriza alvos, mira e sinais essenciais.

## Recursos

O tema compartilhado está em [ui/ascend_theme.tres](../ui/ascend_theme.tres). Use as variações `CardPanel`, `TitleLabel` e `MutedLabel` nos controles correspondentes. As cores de texto, superfície, ação e foco são definidas no próprio Theme.

Abra [ui/theme_preview.tscn](../ui/theme_preview.tscn) como cena independente. Use Tab e Shift+Tab para percorrer controles, Espaço para alternar a seleção e as setas para ajustar o controle deslizante. A amostra também mostra os estados desabilitado e somente leitura.

## Atualização visual do App Shell e dashboard

A sidebar e o cabeçalho preservam as rotas existentes. Os recursos de tema em `ui/ascend_theme.tres` definem a paleta escura, os estados dos controles e o destaque rosa. Inter é distribuída sob OFL com a licença em `assets/ascend/Inter-OFL.txt`. A marca e os ícones são vetores originais do Ascend. O banner usa um retrato original gerado para o projeto, codificado em WebP.

O dashboard usa apenas sessões locais. A precisão pondera acertos por disparos. Reação e variabilidade são médias das amostras disponíveis por sessão. As barras mostram minutos registrados por dia. Os atalhos iniciam sessões existentes de 30 segundos na dificuldade normal. A sequência educacional aparece sem atribuição enquanto o progresso da academia não estiver disponível.

O HUD de treino usa o painel ArenaHud com cronômetro em rosa. Durante a sessão ele fica no canto; a pausa e os resultados centralizam o painel sobre uma camada escura. As salas usam materiais grafite e demarcações em vermelho. Os alvos têm emissão discreta para manter contraste com a arena.

## Crosshair Lab

Escolha uma das três predefinições e edite cor, espessura, comprimento, espaçamento, contorno e ponto central. **Salvar e ativar predefinição** grava e aplica à arena. **Salvar e testar no treino** abre a arena e oferece retorno ao laboratório ao pausar. A prévia e o treino usam a mesma geometria em pixels de interface, centralizada na área disponível. O contorno escolhe branco ou preto pelo contraste com a cor dos traços. A prévia mostra superfícies clara e escura para comparar a legibilidade.
