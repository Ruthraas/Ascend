# Testes

## Suíte headless

Na raiz do checkout, com o Godot da versão indicada no README, importe o projeto e execute a suíte.

```powershell
godot --headless --editor --path . --import
godot --headless --path . --script res://tests/run.gd
```

O executor imprime o resultado de cada caso e retorna 0 ao passar ou 1 em caso de falha. As fixtures de leitura ficam em `tests/fixtures/` e as gravações usam um diretório temporário descartável. A suíte cobre configurações padrão, recuperação, migração, proteção de versões futuras, validação de perfis e isolamento das preferências por jogo.

## Pipeline Windows

Em PRs e pushes na main, o GitHub Actions importa o projeto, executa a suíte headless e exporta o candidato em Windows x64. O editor e os templates passam pela verificação SHA-256. Um segundo runner inicia o executável em modo headless com tráfego de saída bloqueado para o processo. O artefato Ascend-windows-x64 fica disponível na execução após esse teste.

Use execução headless no CI para importação e testes determinísticos. Cubra schemas, migrações, entradas inválidas, fórmulas de sensibilidade, trajetória angular com taxas de quadros distintas, pontuação e análise de áudio sintético.

Inclua integração de sessão completa, perda de foco, restart, escrita interrompida, histórico e navegação. Em Windows 10 e 11 x64, valide o executável offline em máquina sem editor Godot. Registre validações manuais de teclado, idiomas, resolução, latência de áudio e desempenho com o cenário e build usados.

## Revisão de acessibilidade da v0.1.0

Em PT-BR e inglês, percorra a navegação com Tab e Shift+Tab. Use Enter para abrir Classic Aim, Rhythm Aim e Configurações. Verifique se é possível focar Iniciar treino, Importar música e Reduzir movimento, respectivamente. Alterne a caixa com Espaço e use Esc para retornar ao início.

Repita em 1024 × 600, 1280 × 720, 1366 × 768, 1600 × 900 e 1920 × 1080. Confira o contorno de foco, os nomes localizados dos campos de Classic Aim e o acesso a campos abaixo da primeira tela. Após aplicar a preferência de movimento reduzido, reabra o menu e confirme a persistência.

## Diagnóstico local

O Ascend usa `LocalLog.record()` na inicialização. O log registra data e hora UTC, nível, evento e código de erro do Godot. Os níveis são `DEBUG`, `INFO`, `WARNING` e `ERROR`. Eventos são enumerados em `core/local_log_sink.gd`. A interface recebe códigos em vez de texto livre, de modo que caminhos, conteúdo de arquivos pessoais e outros dados arbitrários ficam fora dos arquivos de diagnóstico.

Consulte `user://diagnostics/ascend.jsonl` e `ascend.previous.jsonl`. O aplicativo conserva o arquivo atual e o anterior, com até 128 KiB por arquivo. As gravações são serializadas dentro de cada processo. A falha de gravação na inicialização aparece no console com uma orientação para verificar permissões e espaço em disco. A captura genérica em arquivo do Godot fica desativada e mensagens do editor continuam disponíveis no console. [Logging do Godot](https://docs.godotengine.org/en/4.7/tutorials/scripting/logging.html)
