# **CleanTools Plus**

**Script completo e unificado de manutenção, reparo e otimização para Windows 10/11**

![Batch Script](https://img.shields.io/badge/Batch-Script-4D4D4D?logo=windows&logoColor=blue)
![Platform](https://img.shields.io/badge/Platform-Windows%2010%20%2F%2011-0078D6)
![Version](https://img.shields.io/badge/Version-8.0-green)

---

## 📌 Descrição

O **CleanTools Plus** é um utilitário em **Batch (CMD)** consolidado em um único arquivo ([`CleanTools-Plus.bat`](CleanTools-Plus.bat)), pensado para técnicos de TI, administradores de sistemas e usuários avançados.

- **Arquivo único e portátil:** sem instalação, sem dependências de outros `.bat`.
- **Módulo técnico embutido:** o PowerShell v1.1.0 (3.785 linhas) vai codificado em base64 dentro do próprio `.bat` e é reconstruído em execução.
- **Elevação automática:** solicita privilégios de administrador (UAC) ao iniciar.
- **Execução segura:** confirmações antes das principais ações destrutivas ou irreversíveis; nunca apaga pastas pessoais (como `Downloads` ou `Documentos`). A limpeza simples esvazia a Lixeira.
- **Logs organizados:** tudo é registrado em `CleanToolsData\Logs\cleantools.log` ao lado do script.
- **Compatível com Windows 11 moderno:** utiliza PowerShell/CIM no lugar do comando obsoleto `wmic`.

Este repositório contém apenas três arquivos: [`CleanTools-Plus.bat`](CleanTools-Plus.bat), [`README.md`](README.md) e [`COMO-USAR.md`](COMO-USAR.md). Versões e scripts antigos foram removidos; o script não depende de nenhum outro `.bat` nem de `.ps1` externo.

Para instruções detalhadas de cada opção, fluxos recomendados e solução de problemas, consulte o guia [**COMO-USAR.md**](COMO-USAR.md).

---

## ⚙️ Funcionalidades

### 1. Limpeza do Sistema
- **Limpeza simples:** pastas temporárias (`TEMP`, `Windows\Temp`, `Users\Public\Temp`), cache e `Code Cache` de todos os perfis de **Chrome, Edge, Brave, Vivaldi e Firefox**, Opera, Lixeira e cache DNS.
- **Limpeza completa:** inclui a limpeza simples e esvazia o cache de downloads do Windows Update (com confirmação).
- **Cache de terceiros:** Spotify, OBS Studio, VS Code, VLC, GIMP, Audacity, GitHub Desktop, DaVinci Resolve, OneDrive logs, VMware, CrashDumps, miniaturas do Explorer e outros.
- **Limpeza de Disco (`cleanmgr`):** acesso rápido à ferramenta gráfica do Windows.

### 2. Reparo do Sistema
- **DISM** (`/CheckHealth`, `/ScanHealth`, `/RestoreHealth`, fonte externa, modo offline e `/StartComponentCleanup`) e **SFC** (`/scannow` e `/verifyonly`), além do modo sequencial recomendado.
- **Windows Update:** reset seguro renomeando `SoftwareDistribution` e `catroot2` (reversível).
- **Microsoft Store e apps:** re-registro de pacotes AppX.
- **.NET Framework 3.5**, **Windows Defender** (atualização de definições), **WMI**, **Firewall**, **Explorador de Arquivos**, **Fila de Impressão**, **Rede (TCP/IP + Winsock + DNS)** e reinício de qualquer serviço pelo nome.
- **Avançado (com confirmação por extenso):** `bootrec`, `chkdsk C: /f /r` e `secedit`.

### 3. Otimizações do Windows
- **SSD / HDD:** ativação do TRIM e desativação da desfragmentação agendada em SSDs, ou desfragmentação clássica em HDDs.
- **Rede:** ajustes TCP/IP básicos e avançados.
- **Energia e hardware:** plano Alto Desempenho, perfil equilibrado para AMD Ryzen, modo para jogos (inclui ajuste de TDR) e limpeza de memória standby (via RAMMap, se presente).
- **Interface, serviços e privacidade:** ajustes visuais e de resposta do sistema, listagem de inicialização via CIM, redução de telemetria e desativação de serviços não essenciais (`Fax`, `XblGameSave`, `DiagTrack`).
- **Reversão:** opção dedicada para restaurar as principais otimizações ao padrão.

### 4. Drivers e Dispositivos
- **Backup e restauração:** exportação via `DISM` e reinstalação via `pnputil` na pasta `CleanToolsData\Drivers`.
- Controle para impedir a busca automática de drivers pelo Windows Update (sem bloquear atualizações do sistema).
- Atalhos para Gerenciador de Dispositivos, DriverStore Explorer e páginas oficiais de suporte.

### 5. Atualizações de Programas e Sistema
- Listagem e atualização em lote via **winget** e **Chocolatey**.
- Atualização do **WSL2**, instalador do Chocolatey, link oficial do App Installer (`winget`) e acesso ao Windows Update.

### 6. Ferramentas Avançadas e Informações
- Atalhos para Process Explorer, `regedit`, Gerenciador de Dispositivos, Visualizador de Eventos, Monitor de Recursos, Diagnóstico de Memória (`mdsched.exe`), `msinfo32`, `msconfig`, `services.msc`, `wf.msc`, `taskschd.msc`, `ncpa.cpl`, diagnósticos de rede e shells administrativos.
- Monitoramento de CPU, RAM, disco, top 10 processos por CPU, top 15 por RAM e geração de listas completas de processos/serviços em `CleanToolsData\Logs\`.
- Submenu de **Chrome Flags** e controle seguro de desligamento/reinício (`shutdown` com confirmação por extenso e opção de cancelar).

### 7. Instalação de Programas
- **21 programas curados** instaláveis individualmente ou em lote via **winget** ou **Chocolatey** (Chrome, AnyDesk, TeamViewer, Bitwarden, Foxit Reader, GIMP, Notepad++, VS Code, GitHub Desktop, VLC, Spotify, 7-Zip, K-Lite Codec Pack Mega, Java JRE, Git, WSL, PowerShell 7, OnlyOffice, OBS Studio, PeaZip e Angry IP Scanner).
- Acesso direto a **18 páginas oficiais/GitHub** de utilitários confiáveis.

### 8. Modo Completo
Executa em sequência automatizada: limpeza completa → cache de terceiros → reparo sequencial (DISM + SFC) → backup de drivers → atualização de programas (`winget` + `Chocolatey`).

### 9. Manutenção Técnica Avançada (PowerShell embutido)

- Acesso pelo **menu principal → 11** ou **Ferramentas → 25**.
- O módulo técnico v1.1.0 (3.785 linhas) está **embutido em base64 ASCII** no `.bat`; em execução ele é gravado como `CleanToolsData\Ferramentas\manutencao-windows-tecnico.ps1` e aberto com `powershell -NoProfile -ExecutionPolicy Bypass -File`.
- **16 módulos:** atualizações, pacotes, correção de pacotes, DISM/SFC, Windows Update, limpeza, rede, disco, CPU/RAM, eventos, serviços, segurança, backup/exportações, relatório completo, ferramentas extras e recuperação avançada.
- Inclui **dry-run** (opção `D`), confirmação crítica com `EU ENTENDO`, sanitização de entrada e logs próprios em `CleanToolsData\Tecnico\Logs\` (ou `C:\ManutencaoTecnico\Logs\` se o `.ps1` for executado sozinho).
- O arquivo `.ps1` é regravado a cada execução; o `.bat` continua 100% ASCII/CRLF e o arquivo temporário `.b64` é apagado após a decodificação.
- Antes de executar, o `.bat` valida o **SHA-256** do arquivo reconstruído e pede confirmação explícita (`S`); se o hash divergir, a execução é abortada.

---

## 🚀 Início Rápido

1. Baixe o arquivo [`CleanTools-Plus.bat`](CleanTools-Plus.bat) (ou clone o repositório):
   ```cmd
   git clone https://github.com/braulioreis27/cleantools-plus.git
   ```
2. Dê dois cliques em `CleanTools-Plus.bat` (aceite a solicitação do UAC).
3. Escolha a opção desejada no menu.

Veja o guia completo em [**COMO-USAR.md**](COMO-USAR.md).

---

## 📁 Estrutura gerada em execução

Ao ser executado, o script cria ao lado dele apenas a pasta:

```
CleanToolsData\
├── Logs\         # cleantools.log, processos.txt, servicos.txt, programas_inicializacao.txt
├── Drivers\      # backup exportado de drivers
├── Tecnico\      # Logs\, Relatorios\, Backup\ e Exportados\ do modulo PowerShell
└── Ferramentas\  # procexp.exe, RAMMap.exe e manutencao-windows-tecnico.ps1 (reconstruído)
```

Versões antigas gravavam dados em `Desktop\Logs`, `Desktop\Backups`, `Desktop\Drivers` e `Desktop\Ferramentas`. A v8 não lê nem grava nesses caminhos: copie manualmente qualquer backup antigo para `CleanToolsData\Drivers` se quiser restaurá-lo pela opção Drivers → 2.

---

## ⚠️ Aviso

Este script executa alterações administrativas no sistema (registro, serviços, planos de energia e limpeza de cache). Antes de usar opções avançadas de reparo ou formatação, recomenda-se criar um Ponto de Restauração do Windows e realizar o backup de drivers.

O **módulo técnico avançado** é mais abrangente e pode fazer mudanças profundas; prefira o dry-run (`D`) e leia cada confirmação antes de digitar `EU ENTENDO`. Ele inclui recursos sensíveis como `DISM /ResetBase`, alteração do tipo de inicialização de serviços, criação de usuário de teste, reparo de associações de arquivo e `netsh wlan ... key=clear` (que mostra senhas Wi-Fi na tela). Seus logs ficam em `CleanToolsData\Tecnico\Logs\`, separados do `CleanToolsData\Logs\cleantools.log`.

---

## 📝 Sobre

Desenvolvido por **Braulio Reis** ([braulioreis27](https://github.com/braulioreis27)).
Categorias de cache de aplicativos inspiradas em scripts públicos da comunidade.
