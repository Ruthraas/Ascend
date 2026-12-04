# Recursos da Map Academy

## Decisão inicial

A primeira versão usa uma planta de treino original, desenhada para o Ascend, com nomes, ícones, textos e marcadores próprios. O cenário ensina princípios de navegação e posicionamento sem reproduzir a geometria de mapas comerciais. Revise o inventário novamente quando os arquivos previstos forem produzidos.

A Riot restringe o uso da sua propriedade intelectual em aplicativos, incluindo mapas, ícones e marcas. O Developer Portal oferece um catálogo público no contexto das ferramentas para desenvolvedores. Para o Ascend, qualquer recurso da Riot fica fora do pacote inicial. Uma futura proposta de incorporação precisa registrar a autorização específica para redistribuição no aplicativo desktop e as condições de atribuição. O projeto usa conteúdo local e não consulta a API da Riot. [Diretrizes da Riot](https://www.riotgames.com/en/legal) · [Política de API de VALORANT](https://developer.riotgames.com/docs/valorant) · [Termos de Serviço](https://www.riotgames.com/en/terms-of-service)

## Inventário do primeiro cenário

| Candidato | Procedência e evidência prevista | Decisão |
| --- | --- | --- |
| Planta vetorial e geometria 2D | Novo cenário original. Arquivo-fonte e autoria registrados na revisão da #48. | Aceitável após verificar o arquivo e a autoria. |
| Símbolos, callouts, áreas de objetivo e categorias de marcadores | Formas, dados e textos originais criados na #49. O PR identifica cada arquivo-fonte. | Aceitáveis após revisar os recursos. |
| Guias e traduções | Redação original para o cenário inicial, com arquivos em português brasileiro e inglês na #50. | Aceitáveis após revisão de conteúdo. |
| Plantas, capturas, texturas, modelos, ícones, marcas ou material extraído da Riot | Ativos oficiais, inclusive os obtidos do cliente ou do catálogo público. Nenhuma autorização específica registrada. | Fora do pacote inicial. |
| Recursos e guias de terceiros, mesmo gratuitos | Fonte e titular ainda não apresentados. | Fora do pacote inicial. |

Ao editar o inventário, registre o caminho do recurso, sua autoria ou titular, a fonte, a licença ou referência verificável de autorização quando aplicável, e a decisão de uso. Confira se a autorização cobre cópia, adaptação quando necessária e redistribuição no executável. Antes de empacotar, revise os arquivos, textos e imagens incluídos com o inventário. Material sem procedência verificável fica de fora.

## Cenários disponíveis

Átrio e Travessia são plantas originais criadas para o Ascend na #48. Os arquivos-fonte são `maps/content/atrium.json` e `maps/content/crossing.json`. Ambos usam retângulos, pontos e nomes próprios. A renderização usa primitivas do Godot e não inclui imagens de terceiros.

Os marcadores de Átrio e Travessia são dados originais da #49, armazenados nas mesmas plantas. As traduções estão em `localization/en.po` e `localization/pt_BR.po`. Cobalto, Sílex, Radar e Bastião são agentes fictícios de treino identificados pelo papel tático. Marcadores sem agente ou situação são gerais e continuam visíveis sob esses filtros.

Os seis guias da #50 foram escritos para as plantas originais. Selecione um ponto no mapa ou use a lista de marcadores pelo teclado. Os textos localizados abordam rota, plant, posicionamento, ângulos, pós-plant e retake.
