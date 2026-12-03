# Testes

Use execução headless no CI para importação e testes determinísticos. Cubra schemas, migrações, entradas inválidas, fórmulas de sensibilidade, trajetória angular com taxas de quadros distintas, pontuação e análise de áudio sintético.

Inclua integração de sessão completa, perda de foco, restart, escrita interrompida, histórico e navegação. Em Windows 10 e 11 x64, valide o executável offline em máquina sem editor Godot. Registre validações manuais de teclado, idiomas, resolução, latência de áudio e desempenho com o cenário e build usados.

## Diagnóstico local

O Ascend usa `LocalLog.record()` na inicialização. O log registra data e hora UTC, nível, evento e código de erro do Godot. Os níveis são `DEBUG`, `INFO`, `WARNING` e `ERROR`. Eventos são enumerados em `core/local_log_sink.gd`. A interface recebe códigos em vez de texto livre, de modo que caminhos, conteúdo de arquivos pessoais e outros dados arbitrários ficam fora dos arquivos de diagnóstico.

Consulte `user://diagnostics/ascend.jsonl` e `ascend.previous.jsonl`. O aplicativo conserva o arquivo atual e o anterior, com até 128 KiB por arquivo. As gravações são serializadas dentro de cada processo. A falha de gravação na inicialização aparece no console com uma orientação para verificar permissões e espaço em disco. A captura genérica em arquivo do Godot fica desativada e mensagens do editor continuam disponíveis no console. [Logging do Godot](https://docs.godotengine.org/en/4.7/tutorials/scripting/logging.html)
