# Ascend

Treinador desktop offline de FPS para Windows 10 e 11 x64. O primeiro perfil é para VALORANT, com exercícios de mira e aprendizado em português brasileiro e inglês.

## Executar no Windows

Abra o executável portátil `Ascend.exe` diretamente ou execute o instalador `Ascend-0.1.0-windows-x64-setup.exe` e abra o Ascend pelo menu Iniciar. O aplicativo funciona offline e dispensa conta e editor.

Quando houver um arquivo `SHA256SUMS.txt` junto ao download, compare o hash do executável com a linha correspondente. Para verificar o instalador, use o nome dele no comando.

```powershell
Get-FileHash -Algorithm SHA256 .\Ascend.exe
```

Consulte as [notas da versão](CHANGELOG.md) e acompanhe a [validação da primeira distribuição](https://github.com/Ruthraas/Ascend/issues/55).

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

## Instalador do Windows

O executável portátil pode ser aberto diretamente. Para empacotar o mesmo executável, rode o workflow **Windows build** com a entrada `installer_version` no formato `0.1.0`, ou use o compilador do Inno Setup 6.7.4 após a exportação. [Inno Setup](https://jrsoftware.org/inno-setup/downloads)

```powershell
./packaging/windows/Build-Installer.ps1 -Iscc "C:/caminho/ISCC.exe" -Executable build/Ascend.exe -Version 0.1.0 -OutputDirectory build/installer
```

O instalador funciona offline e instala para o usuário atual em `%LOCALAPPDATA%/Programs/Ascend` por padrão. Atualizações usam a mesma identidade do instalador. As configurações e o histórico ficam no diretório de dados do usuário e são preservados na atualização e na desinstalação.

O workflow testa instalação inicial, inicialização bloqueada para rede, atualização e desinstalação em um runner Windows separado do build do Godot. Para testar a troca entre dois executáveis diferentes em uma máquina de testes, use `packaging/windows/Test-Installer.ps1` com `-PreviousExecutable`, além de `-Executable` e `-Iscc`. O teste precisa de permissão para adicionar e remover uma regra temporária de firewall.

## Configurações

Use o menu **Configurações** para ajustar a mira do perfil ativo, vídeo, áudio, controles, idioma e a preferência de movimento reduzido. Salve os ajustes de mira na seção do jogo e use **Aplicar configurações** para as demais preferências. Alterações de vídeo voltam ao estado anterior se forem canceladas ou se o tempo de confirmação acabar.

- [Visão](docs/VISION.md)
- [Arquitetura](docs/ARCHITECTURE.md)
- [Roadmap](docs/ROADMAP.md)
- [Contribuição](CONTRIBUTING.md)
- [Issues](https://github.com/Ruthraas/Ascend/issues)
