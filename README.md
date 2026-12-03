# Ascend

Treinador desktop offline de FPS para Windows 10 e 11 x64. O primeiro perfil é para VALORANT, com exercícios de mira e aprendizado em português brasileiro e inglês.

## Ambiente de desenvolvimento

Use o Godot 4.7.2 estável (edição padrão) e os templates de exportação da mesma versão. Abra o arquivo `project.godot` no editor para executar a cena inicial. [Distribuição oficial do Godot 4.7.2](https://godotengine.org/download/archive/4.7.2-stable/)

A importação headless pode ser verificada na raiz do checkout.

```powershell
godot --version
godot --headless --editor --path . --import
```

O preset Windows Desktop gera um executável x64 com os recursos incorporados. Após instalar os templates pelo editor, indique o destino no comando de exportação.

```powershell
New-Item -ItemType Directory -Force build | Out-Null
godot --headless --path . --export-release "Windows Desktop" build/Ascend.exe
```

## Configurações

Use o menu **Configurações** para ajustar a mira do perfil ativo, vídeo, áudio, controles, idioma e a preferência de movimento reduzido. Salve os ajustes de mira na seção do jogo e use **Aplicar configurações** para as demais preferências. Alterações de vídeo voltam ao estado anterior se forem canceladas ou se o tempo de confirmação acabar.

- [Visão](docs/VISION.md)
- [Arquitetura](docs/ARCHITECTURE.md)
- [Roadmap](docs/ROADMAP.md)
- [Contribuição](CONTRIBUTING.md)
- [Issues](https://github.com/Ruthraas/Ascend/issues)
