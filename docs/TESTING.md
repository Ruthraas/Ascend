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
