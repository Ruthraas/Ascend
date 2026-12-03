# Arquitetura

Godot 4 estável com versão e templates fixados no bootstrap, GDScript tipado, Control e Compatibility Renderer. GitHub Actions valida e exporta Windows x86_64. Blender atende aos recursos 3D próprios, e Inno Setup entra na primeira release. [Exportação Windows](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_windows.html)

| Diretórios | Responsabilidade |
| --- | --- |
| app, ui, localization | Composição, navegação, componentes e traduções |
| core, games | Contratos compartilhados e perfis versionados por jogo |
| training, labs | Motor de mira, modalidades, edição e calibração |
| academy, maps, assets | Conteúdo educacional, visualização e recursos |
| audio | Reprodução, relógio, análise e cache |
| analytics, storage | Agregação de métricas, histórico e persistência |
| tests, docs | Validação e orientação técnica |

O aplicativo compõe serviços e injeta dependências nas cenas de módulo. Cenas usam sinais para resultados e navegação. Training consome perfil e configuração e emite resultado tipado. Analytics interpreta resultados e o adaptador de armazenamento persiste o histórico. Audio entrega eventos temporais ao Rhythm Aim sem controlar regras de alvos. Core desconhece UI e os módulos consumidores.

JSON versionado armazena configurações, perfis, presets e conteúdo. Grave em user:// usando arquivo temporário e substituição com recuperação, com defaults para dados ausentes e migrações explícitas. Use SQLite quando histórico e consultas justificarem a dependência, com migrações transacionais e testes de importação. Limite GDExtension C++ a necessidades medidas.

## Preferências locais

`SettingsStore` carrega e salva `user://settings.json`. A versão 1 agrupa as preferências em `preferences`. Os valores iniciais seguem o idioma do sistema, abrem em janela, deixam o FPS sem limite, mantêm volume integral e movimento normal. A leitura preenche campos ausentes e converte o formato plano explicitamente marcado como versão 0. O próximo salvamento usa o formato atual.

Cada atualização grava um temporário no mesmo diretório e só o publica após fechar o arquivo. A cópia `settings.json.bak` só é atualizada a partir de um arquivo principal válido. Se o principal estiver ausente ou inválido, a leitura tenta a cópia e, depois, os valores padrão. Arquivos de versão posterior são preservados e bloqueiam a gravação.

### Perfis por jogo

`GameProfile.load_profile()` abre o perfil VALORANT em `games/profiles/valorant.json`. O contrato v1 identifica o jogo e registra o coeficiente horizontal em graus por contagem do mouse à sensibilidade 1, sua fonte e os valores iniciais de sensibilidade, DPI e FOV horizontal. O coeficiente de VALORANT é a estimativa publicada pelo KovaaK’s. Os valores iniciais são presets do Ascend. [Conversor do KovaaK’s](https://kovaaks.com/kovaaks/sens-converter)

`profile.settings_store()` reutiliza a recuperação do armazenamento global com esquema próprio. Cada ID usa `user://settings-<id>.json`, mantendo preferências independentes ao trocar de jogo. Os perfis distribuídos ficam no executável. Recursos ausentes, inválidos ou de outra versão retornam `null`.
