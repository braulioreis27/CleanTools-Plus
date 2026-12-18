# Como usar o CleanTools Plus

Script **único** de manutenção do Windows 10/11 em Batch (CMD): limpeza, reparo, otimização, drivers, atualizações, instalação de programas e ferramentas avançadas — tudo em um só arquivo, [`CleanTools-Plus.bat`](CleanTools-Plus.bat), sem instalar nada.

---

## 1. Requisitos

| Item | Detalhe |
|---|---|
| Sistema | Windows 10 ou Windows 11 (64 bits) |
| Permissão | Administrador — o script pede elevação sozinho (janela do UAC) |
| Internet | Necessária para `winget`, Chocolatey, DISM online e downloads |
| PowerShell | 5.1+ para o módulo técnico embutido (menu 11) |
| Espaço | Poucos MB para logs; o backup de drivers ocupa o tamanho dos seus drivers |

> Execute o script a partir de uma pasta **gravável** (ex.: Downloads, Documentos ou a pasta do projeto). Ele cria a pasta `CleanToolsData` ao lado do `.bat` para logs e backup de drivers. Evite deixá-lo dentro de `C:\Program Files`.

## 2. Como executar

1. Baixe/clone o repositório ou copie apenas o `CleanTools-Plus.bat`.
2. Dê **dois cliques** no arquivo (ou botão direito → *Executar como administrador*).
3. Se aparecer a janela do UAC, clique em **Sim** — uma cópia elevada é aberta automaticamente.
4. Navegue pelos menus digitando o número da opção e pressionando Enter. `0` volta/sai.

Opcional, pelo terminal (já como administrador):

```bat
.\CleanTools-Plus.bat
```

---

## 3. Mapa dos menus

### Menu principal

| Opção | O que faz |
|---|---|
| 1 | Limpeza do Sistema |
| 2 | Reparo do Sistema (SFC / DISM / serviços) |
| 3 | Otimizações do Windows (SSD, rede, energia...) |
| 4 | Drivers (backup, restauração, gerenciador) |
| 5 | Atualizações (Windows, winget, chocolatey) |
| 6 | Ferramentas Avançadas |
| 7 | Instalação de Programas |
| 8 | Informações do Sistema |
| 9 | Modo Completo (limpeza + reparo + drivers + updates) |
| 10 | Sobre o Projeto |
| 11 | Manutencao Tecnica Avancada (modulo PowerShell embutido) |
| 0 | Sair |

### 1 — Limpeza do Sistema

| Opção | O que faz |
|---|---|
| 1 Limpeza simples | Temporários do usuário/Windows/Público, cache e Code Cache de todos os perfis de Chrome, Edge, Brave, Vivaldi e Firefox, Lixeira e cache DNS |
| 2 Limpeza completa | Tudo da simples **+** esvazia o cache de download do Windows Update (pede confirmação) |
| 3 Cache de terceiros | Cache de dezenas de apps: Spotify, OBS, VS Code, VLC, GIMP, Audacity, GitHub Desktop/CLI, DaVinci, OneDrive logs, VMware, CrashDumps, miniaturas do Explorer etc. |
| 4 Limpeza de Disco | Abre o `cleanmgr` gráfico do Windows para você marcar o que apagar |

> **O que a limpeza NÃO faz:** não apaga sua pasta Downloads, Documentos ou arquivos pessoais, não varre o disco inteiro e não apaga logs de eventos/diagnóstico do Windows.

### 2 — Reparo do Sistema

| Opção | O que faz |
|---|---|
| 1–3 DISM Check/Scan/RestoreHealth | Verifica e repara a imagem do Windows |
| 4 SFC /scannow | Verifica e repara os arquivos do sistema |
| 5 Sequencial recomendado | DISM completo + SFC em sequência (o mais usado) |
| 6 DISM com fonte externa | RestoreHealth usando uma ISO/pasta `sources\sxs` montada |
| 7 .NET Framework 3.5 | Habilita o NetFx3 (apps legados) |
| 8 Reset do Windows Update | Para os serviços e **renomeia** `SoftwareDistribution`/`catroot2` (dá para desfazer) |
| 9–10 Microsoft Store / apps | Re-registra pacotes AppX (cura Store, Menu Iniciar e apps quebrados) |
| 11 Defender | Atualiza as definições do antivírus |
| 12 Verificação de registro | `SFC /verifyonly` (somente leitura) |
| 13 WMI | Verifica o repositório; redefinir só se estiver inconsistente |
| 14 Firewall | Volta as regras do Firewall do Windows ao padrão |
| 15 Explorador | Reinicia o Explorer (ícone/barra travados) |
| 16 Impressão | Limpa a fila de impressão travada (spooler) |
| 17 Rede | Reset TCP/IP + Winsock, renova o IP e limpa o DNS (reinicie depois) |
| 18 Serviço pelo nome | Reinicia qualquer serviço digitando o nome técnico (ex.: `bits`, `WSearch`, `bthserv`) |
| 19 Boot (bootrec) | Repara MBR/BCD — **cuidado**, pode não se aplicar a PCs UEFI modernos |
| 20 CHKDSK C: | Verifica/repara o disco — **lento** (pode levar horas), pede reinicio |
| 21 Limpeza de componentes | `DISM /StartComponentCleanup` (libera espaço do WinSxS; irreversível) |
| 22 DISM offline | Repara a imagem de `C:\` a partir de uma fonte externa |
| 23 Segurança padrão (secedit) | Restaura as ACLs padrão do Windows — **cuidado**, altera permissões de todo o sistema |

### 3 — Otimizações do Windows

| Opção | O que faz |
|---|---|
| 1 SSD | Garante o TRIM ativo, desliga a desfragmentação agendada e roda o retrim |
| 2 HDD | Desfragmentação clássica do `C:` (somente HDD — em SSD use a opção 1) |
| 3 Rede básica | Reset da pilha TCP/IP + ajustes conservadores (autotuning, RSS, ECN) |
| 4 Energia | Plano Alto Desempenho, sem suspensão automática (aumenta o consumo) |
| 5 AMD Ryzen 5 3500U | Plano equilibrado + prioridade do Explorer + ajustes de cache/rede |
| 6 RAM | Esvazia a standby list com o RAMMap (Sysinternals), se ele existir |
| 7 Serviços | Desativa Fax e XblGameSave (Xbox) e abre o `services.msc` |
| 8 Inicialização | Lista os programas do boot em arquivo e abre o Gerenciador de Tarefas |
| 9 Ajustes visuais | Tema escuro/transparência, menus sem atraso, resposta ao encerrar, sem delay de inicialização |
| 10 Privacidade | Telemetria mínima, sem anúncios/sugestões, sem CEIP, notificações/foco desativados, DiagTrack desligado |
| 11 Para jogos | Encerra OneDrive/Phone Link, plano de alto desempenho, TCP de baixa latência, TDR de GPU em 10s |
| 12 Rede avançada | Pilha TCP agressiva (experimental) |
| 13 **Reverter otimizações** | Restaura plano de energia, defrag agendado, Fax/XblGameSave/DiagTrack, visual básico e autotuning TCP; ajustes avançados exigem reversão manual |

### 4 — Drivers

| Opção | O que faz |
|---|---|
| 1 Backup | Exporta todos os drivers de terceiros para `CleanToolsData\Drivers` |
| 2 Restaurar | Reinstala os `.inf` do backup com `pnputil` |
| 3 Não buscar no WU | Impede só a *busca de drivers* no Windows Update (o WU em si continua) |
| 4 Gerenciador de Dispositivos | Abre o `devmgmt.msc` (dispositivos com problema/marcação) |
| 5 DriverStore Explorer | Abre o executável, se estiver instalado |
| 6 Abrir pasta do backup | Abre `CleanToolsData\Drivers` no Explorer |
| 7 Pasta de downloads do WU | Abre `SoftwareDistribution\Download` |
| 8 Instalar DriverStore Explorer | Via winget (`Rufus.DriverStoreExplorer`) |
| 9 My ASUS / 10 ScreenXpert | Páginas da Microsoft Store dos utilitários ASUS |
| 11 Logi Options+ | Instala via winget (`Logitech.LogiOptionsPlus`) |
| 12–14 Suporte oficial | AMD Ryzen 5 3500U, chipset AMD A320 e ASUS M515DA |

> Faça um **backup de drivers antes de formatar** (opção 1) e guarde a pasta `CleanToolsData\Drivers` em outro lugar (pendrive/nuvem).

### 5 — Atualizações

| Opção | O que faz |
|---|---|
| 1 Windows Update | Abre a tela oficial de configurações do Windows Update |
| 2–3 winget | Lista atualizações / atualiza tudo (`winget upgrade --all`) |
| 4–5 Chocolatey | Lista desatualizados / atualiza tudo (`choco upgrade all -y`) |
| 6 Tudo | winget + Chocolatey em sequência |
| 7 WSL2 | `wsl --update` |
| 8 Chocolatey | Instala/verifica o Chocolatey (instalador oficial da comunidade) |
| 9 winget | Verifica; se faltar, abre a página do App Installer da Microsoft |

### 6 — Ferramentas Avançadas

Atalhos diretos para: Process Explorer (se presente), `regedit`, Gerenciador de Dispositivos, Visualizador de Eventos, limpar DNS, Monitor de Recursos, uso de CPU/RAM, Gerenciador de Tarefas, CMD/PowerShell/Windows Terminal (admin), Gerenciador de Discos, `msinfo32`, `msconfig`, `services.msc`, conexões de rede (`ncpa.cpl`), **Chrome Flags** submenu, **Reiniciar/Desligar/Cancelar desligamento** (exige digitar CONFIRMAR), diagnóstico de rede, Firewall (`wf.msc`), Agendador de Tarefas, Bluetooth (`bthprops.cpl`), Diagnóstico de Memória (`mdsched.exe`, opção 24), **Manutencao Tecnica Avancada** (opção 25) e CCleaner (se instalado, abre a interface — nada é apagado automaticamente). A opção 7 mostra CPU/RAM/disco, top 15 processos por RAM e top 10 por CPU, além de salvar `processos.txt` e `servicos.txt` em `CleanToolsData\Logs\`.

### 7 — Instalação de Programas

21 programas curados, instaláveis **um a um** ou **todos em lote**, via winget ou Chocolatey:

Chrome, AnyDesk, TeamViewer, Bitwarden, Foxit Reader, GIMP, Notepad++, VS Code, GitHub Desktop, VLC, Spotify, 7-Zip, K-Lite Codec Pack Mega, Java (JRE), Git, WSL, PowerShell 7, OnlyOffice, OBS Studio, PeaZip e Angry IP Scanner.

A opção 5 abre 18 páginas oficiais/GitHub de download (Sysinternals, OBS, VirtualBox, Android Platform-Tools, Bulk Crap Uninstaller, DaVinci Resolve, VC++ Redistributable, Free Download Manager, RustDesk, WinUtil, CrapFixer, ADB App Control, Windows Memory Cleaner, DriverStore Explorer, OCCT, RyTuneX, VC++ All-in-One e o GitHub deste projeto).

### 8 — Informações do Sistema

Sistema operacional, fabricante/modelo, CPU e RAM via PowerShell/CIM, além do `systeminfo` completo.

### 9 — Modo Completo

Sequência automática (com confirmação inicial): limpeza completa → cache de apps → DISM+SFC sequencial → **backup de drivers** → atualização de programas (winget + Chocolatey). Pode levar bastante tempo. Ao final, reinicie o computador.

### 11 — Manutenção Técnica Avançada (PowerShell embutido)

Acessível pelo menu principal → **11** ou Ferramentas → **25**. O CleanTools reconstrói `CleanToolsData\Ferramentas\manutencao-windows-tecnico.ps1` a partir do payload base64 embutido e abre o menu do módulo técnico v1.1.0.

| Opção | O que faz |
|---|---|
| 1 | Regrava o `.ps1` e executa o módulo técnico |
| 2 | Apenas regrava o `.ps1` em `CleanToolsData\Ferramentas\` |
| 3 | Abre a pasta `CleanToolsData\Ferramentas\` |
| 0 | Voltar |

O módulo reúne 16 áreas: atualizações, pacotes, correção de pacotes, DISM/SFC, Windows Update, limpeza, rede, disco, CPU/RAM, eventos, serviços, segurança, backup/exportações, relatório completo, ferramentas extras e recuperação avançada.

**Use com cuidado:** quando o módulo oferecer, digite `D` para **dry-run** (simulação) antes de aplicar. Operações críticas pedem a confirmação por extenso `EU ENTENDO`. O CleanTools ainda pede uma confirmação `S` antes de abrir o módulo, valida o SHA-256 do `.ps1` reconstruído e aborta se o hash divergir. Os logs próprios ficam em `CleanToolsData\Tecnico\Logs\` (se executado sozinho, o módulo usa `C:\ManutencaoTecnico\Logs\`).

Não é necessário baixar nada: o `.ps1` não existe mais como arquivo separado no repositório. Ele é reconstruído e substituído a cada execução; o arquivo temporário `.b64` é removido após a decodificação.

---

## 4. Logs e pastas geradas

Tudo fica em `CleanToolsData\` ao lado do `.bat`:

```
CleanToolsData\
├── Logs\
│   ├── cleantools.log            # registro de tudo que foi executado
│   ├── processos.txt             # lista completa (Ferramentas 7)
│   ├── servicos.txt              # lista completa (Ferramentas 7)
│   ├── programas_inicializacao.txt
│   └── defltbase.sdb             # banco do secedit (se usado)
├── Drivers\                      # backup de drivers (menu Drivers 1)
└── Ferramentas\                  # procexp.exe / RAMMap.exe e manutencao-windows-tecnico.ps1 (reconstruído)

O módulo técnico também grava logs, relatórios, backups e exportações em `CleanToolsData\Tecnico\`.
```

Para ver onde está o log, olhe o topo do menu principal.

> Versões antigas usavam `Desktop\Logs`, `Desktop\Backups`, `Desktop\Drivers`, `Desktop\Ferramentas` e `Desktop\Instaladores`. A v8 não lê nem grava nesses caminhos. Se você tinha um backup de drivers antigo, copie-o para `CleanToolsData\Drivers` antes de usar Drivers → 2.

## 5. Ferramentas externas opcionais

O script funciona sozinho, mas algumas funções usam ferramentas que **não vêm embutidas**. Se elas não existirem, o script avisa e abre a página oficial — nada quebra:

| Ferramenta | Usada em | Onde o script procura |
|---|---|---|
| Process Explorer (`procexp.exe`) | Ferramentas 1 | Ao lado do `.bat` e em `CleanToolsData\Ferramentas\` |
| RAMMap (`RAMMap.exe`) | Otimizações 6 | `CleanToolsData\Ferramentas\` e `C:\Tools\` |
| DriverStore Explorer | Drivers 5/8 | `CleanToolsData\Ferramentas\`, ao lado do `.bat`, `C:\Tools\` ou via winget |
| winget | Atualizações/Instalação | Instalado com o App Installer da Microsoft (menu 5 → 9) |
| Chocolatey (`choco`) | Atualizações/Instalação | Instalado pela opção 8 do menu Atualizações |
| CCleaner | Ferramentas 23 | `C:\Program Files\CCleaner\` (só abre; não apaga nada sozinho) |
| Módulo técnico PowerShell | Menu 11 / Ferramentas 25 | **Embutido em base64 no `.bat`**; reconstruído em `CleanToolsData\Ferramentas\` |

## 6. Segurança — o que ele faz e o que ele NÃO faz

- **Confirmações:** ações destrutivas relevantes pedem confirmação (`S`), e reiniciar/desligar/secedit/chkdsk/boot exigem digitar **CONFIRMAR**. A limpeza simples esvazia a Lixeira sem confirmação adicional. Qualquer outra resposta cancela.
- **Não apaga** Downloads, Documentos, fotos ou arquivos pessoais; não apaga logs de eventos do Windows; não desliga o antivírus nem bloqueia o Windows Update.
- **Backup antes de mexer:** faça um ponto de restauração do Windows e o backup de drivers (menu 4 → 1) antes de reparos grandes ou formatação.
- **Otimizações:** a opção 13 do menu Otimizações restaura plano de energia, defrag agendado, Fax/XblGameSave/DiagTrack, visual básico e autotuning TCP. Ajustes avançados como tema/taskbar, timeouts AC/DC, `TdrDelay`, `LargeSystemCache`, CEIP/consentimentos, ECN/timestamps e outros parâmetros TCP não são desfeitos automaticamente e exigem reversão manual. Para reverter a opção Drivers → 3, ajuste manualmente `SearchOrderConfig = 2` em `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\DriverSearching` via `regedit`.
- **Módulo técnico avançado:** é mais profundo que as rotinas padrão. Use dry-run (`D`), leia os avisos e só digite `EU ENTENDO` quando tiver certeza. Algumas funções são especialmente sensíveis: `DISM /ResetBase` (irreversível), mudança de `StartupType` de serviços, criação de usuário de teste, reparo de associações e `netsh wlan ... key=clear` (exibe senhas Wi-Fi — não compartilhe a tela). Logs em `CleanToolsData\Tecnico\Logs\`. Quando lançado pelo CleanTools, o módulo não limpa a tela e recebe o caminho base por variável de ambiente; executado sozinho, usa `C:\ManutencaoTecnico\`.
- Use por sua conta e risco. É uma ferramenta de administrador: mudanças de registro/serviços afetam o sistema inteiro.

## 7. Fluxos recomendados

**Manutenção mensal rápida**
Limpeza simples → Reparo sequencial (5) → reiniciar.

**PC lento ao ligar**
Otimizações → Inicialização (8) → desative itens desnecessários na aba *Inicializar* do Gerenciador de Tarefas.

**Pós-formatação**
Drivers → backup (para a próxima) → Atualizações → tudo (6) → Instalação de Programas → todos via winget (3) → reiniciar.

**Windows Update travado**
Reparo → Reset do Windows Update (8) → abrir a tela do WU (Atualizações → 1) → reiniciar.

## 8. Solução de problemas

| Sintoma | O que fazer |
|---|---|
| A janela fecha sozinha / nada acontece | Execute pelo Prompt de Comando como administrador para ver o erro e confira `CleanToolsData\Logs\cleantools.log` |
| UAC não aparece ou nega | Confirme que sua conta é administradora ou peça a senha de um admin; o script precisa de elevação |
| "winget/chocolatey não encontrado" | Menu Atualizações → 9 (winget) ou 8 (Chocolatey) |
| DISM RestoreHealth falha sem internet | Monte uma ISO do Windows 10/11 e use Reparo → 6 (fonte externa) ou 22 (offline) |
| Assistente de rede (msdt) não abre | Normal em builds novas do Windows 11; use Reparo → 17 (reset de rede) |
| RAMMap/Process Explorer "não encontrado" | Baixe da Sysinternals e coloque o `.exe` em `CleanToolsData\Ferramentas\` |
| Caracteres estranhos/acentos quebrados ao editar | O `.bat` é ASCII puro com finais CRLF de propósito: **não** adicione acentos nem salve com finais LF, senão o CMD pode falhar nos `goto`/`call` |

## 9. Como desinstalar

1. (Opcional) Menu Otimizações → 13 para reverter as otimizações aplicadas.
2. Feche o script e apague o `CleanTools-Plus.bat` e a pasta `CleanToolsData\` (se quiser manter o backup de drivers, copie a pasta `Drivers` antes).

Não há nada instalado no sistema além das mudanças feitas pelas próprias opções de menu (serviços, registro, planos de energia) — todas documentadas acima.

## 10. Para quem edita o código

Convenções do arquivo (documentadas também no cabeçalho dele):

- Arquivo **100% ASCII** e **CRLF** — o CMD lê o `.bat` na codepage OEM.
- Cada tela/ação é uma subrotina `:NomePascal`, terminada em `exit /b`. Menus são loops (`goto` para o próprio label).
- Ações **não** pedem confirmação nem dão `pause`: quem chama confirma antes (`:Confirmar`/`:ConfirmarTexto`) e o pause é centralizado em `:Aguardar`, controlado pela variável `PAUSA` (cada rotina que altera `PAUSA` usa sua **própria** variável de salvamento, ex.: `PAUSA_REPARO`, para não quebrar chamadas aninhadas como o Modo Completo).
- **Não reutilize a variável `OP` dentro de submenus chamados por um menu-pai** — o pai continua comparando `OP` após a chamada retornar e pode disparar a opção errada. Use nomes próprios (ex.: `NUM` em InstalarUmWinget/Choco, `SVC` em serviços, `SRC` em fontes DISM).
- Registre as ações com `call :Log` e capture `%ERRORLEVEL%` na linha imediatamente seguinte ao comando externo.
- Para adicionar um programa à lista: inclua o nome em `:MostrarListaProgramas` e os IDs (winget e chocolatey) em `:InstalarWingetPorNumero` / `:InstalarChocoPorNumero` — os lotes fazem loop por essas rotinas.
