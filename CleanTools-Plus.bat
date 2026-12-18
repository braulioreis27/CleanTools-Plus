@echo off
:: ============================================================================
::  CleanTools Plus v8.0 - Script unico de manutencao do Windows 10/11
:: ----------------------------------------------------------------------------
::  Autor ................: Braulio Reis (braulioreis27)
::  Descricao ............: manutencao completa do Windows em um unico
::                          arquivo - limpeza, reparo, otimizacao, drivers,
::                          atualizacoes, instalacao e ferramentas.
::  Categorias de cache de aplicativos adaptadas de script publico de
::  terceiros (baboo.com.br/script); este arquivo e uma implementacao
::  propria e independente, sem codigo copiado de terceiros.
::
::  CONVENCOES DESTA VERSAO (leia antes de editar):
::  1) Arquivo 100%% ASCII e com finais de linha CRLF. Nao use acentos aqui:
::     o CMD le o .bat na codepage OEM e acentos virariam caracteres ruins.
::  2) Cada tela e uma SUBROTINA (:NomePascal). Menus sao loops com "goto"
::     para o proprio label; acoes terminam com "exit /b" (nunca goto menu).
::  3) Acoes NAO pedem confirmacao nem chamam "pause" por conta propria:
::     quem chama (menu ou Modo Completo) confirma antes (ver :Confirmar)
::     e o pause e centralizado em :Aguardar (controlado pela variavel PAUSA).
::  4) Todo comando relevante grava no log via :Log ANTES de executar.
::  5) Apos comandos externos, capture %ERRORLEVEL% na linha seguinte
::     antes de qualquer outro comando (o proximo comando o sobrescreve).
::  6) Dados gerados (logs/backup de drivers) ficam em "CleanToolsData"
::     ao lado deste script - nada e escrito na Area de Trabalho.
:: ============================================================================

:: Impede que variaveis vazem para o shell de quem chamou o script.
setlocal EnableExtensions EnableDelayedExpansion

:: Titulo da janela do console.
title CleanTools Plus v8.0 - Manutencao do Windows

:: Versao exibida no Sobre e no rodape dos menus.
set "VERSION=8.0"

:: Pasta de dados ao lado do script (%~dp0 = pasta do arquivo, com barra).
set "DATA_DIR=%~dp0CleanToolsData"

:: Subpastas usadas pelas rotinas (criadas em :InicializarPastas).
set "LOG_DIR=%DATA_DIR%\Logs"
set "DRIVER_DIR=%DATA_DIR%\Drivers"
set "TOOL_DIR=%DATA_DIR%\Ferramentas"

:: Arquivo de log unico; ":Log" apenas acrescenta linhas nele.
set "LOG_FILE=%LOG_DIR%\cleantools.log"

:: 1 = routines chamam :Aguardar (pause). Modo Completo desliga temporariamente.
set "PAUSA=1"

:: ----------------------------------------------------------------------------
:: FLUXO PRINCIPAL
:: ----------------------------------------------------------------------------
:: Exige administrador: sem admin DISM/SFC/reg falhariam em silencio.
call :VerificarAdmin

:: Cria a arvore CleanToolsData (logs, drivers, ferramentas) se nao existir.
call :InicializarPastas

:: Registra o inicio da sessao no log.
call :Log "=== CleanTools Plus v%VERSION% iniciado por %USERNAME% em %COMPUTERNAME% ==="

:: Entra no menu principal; quando ele retorna, o script termina.
call :MenuPrincipal

:: Encerra a sessao no log...
call :Log "=== CleanTools Plus encerrado ==="

:: ...e sai com sucesso. O "exit /b" impede o CMD de "cair" nas subrotinas.
exit /b 0

:: ============================================================================
::  SUBROTINAS UTILITARIAS (genericas, reutilizadas por todo o script)
:: ============================================================================

:: ----------------------------------------------------------------------------
:: :VerificarAdmin - eleva o proprio script se nao estiver como administrador
:: ----------------------------------------------------------------------------
:: "fltmc" (Filter Manager) so lista filtros com privilegio elevado;
:: erro = sem admin. E mais confiavel que o antigo truque "net session".
:VerificarAdmin
fltmc >nul 2>&1

:: Se houve erro, avisa, relanca elevado e encerra ESTA instancia ("exit" puro).
if errorlevel 1 (
    echo Este script precisa de privilegios de administrador.
    echo Abrindo uma nova copia elevada... se o UAC perguntar, clique em Sim.
    set "__CT_F0=%~f0"
    set "__CT_DP0=%~dp0"
    powershell -NoProfile -Command "Start-Process -FilePath $env:__CT_F0 -WorkingDirectory $env:__CT_DP0 -Verb RunAs"
    exit
)

:: Com admin confirmado, apenas retorna ao fluxo principal.
exit /b 0

:: ----------------------------------------------------------------------------
:: :InicializarPastas - cria CleanToolsData e suas subpastas
:: ----------------------------------------------------------------------------
:InicializarPastas
if not exist "%DATA_DIR%" mkdir "%DATA_DIR%"
if not exist "%LOG_DIR%" mkdir "%LOG_DIR%"
if not exist "%DRIVER_DIR%" mkdir "%DRIVER_DIR%"
if not exist "%TOOL_DIR%" mkdir "%TOOL_DIR%"
exit /b 0

:: ----------------------------------------------------------------------------
:: :Log "texto" - acrescenta uma linha datada no arquivo de log
:: ----------------------------------------------------------------------------
:Log
>>"%LOG_FILE%" echo [%date% %time%] %~1
exit /b 0

:: ----------------------------------------------------------------------------
:: :Aguardar - pausa padrao apos cada acao (respeita a variavel PAUSA)
:: ----------------------------------------------------------------------------
:Aguardar
if "%PAUSA%"=="1" pause
exit /b 0

:: ----------------------------------------------------------------------------
:: :Confirmar "pergunta" - retorno 0 = confirmou, 1 = cancelou
:: Uso:  call :Confirmar "Apagar arquivos X?"
::       if errorlevel 1 exit /b
:: ----------------------------------------------------------------------------
:Confirmar
echo.
echo %~1
set "RESP="
set /p "RESP=Digite S para confirmar (outra tecla cancela): "
if /i "!RESP!"=="S" exit /b 0
echo Operacao cancelada.
exit /b 1

:: ----------------------------------------------------------------------------
:: :ConfirmarTexto - exige digitar CONFIRMAR por extenso (Shutdown/reset WMI)
:: ----------------------------------------------------------------------------
:ConfirmarTexto
echo.
echo %~1
set "RESP="
set /p "RESP=Digite CONFIRMAR para prosseguir: "
if /i "!RESP!"=="CONFIRMAR" exit /b 0
echo Operacao cancelada.
exit /b 1

:: ----------------------------------------------------------------------------
:: :LimparPadrao "caminho-com-curinga" - apaga arquivos casados, sem erro ruidoso
:: Ex.: call :LimparPadrao "%TEMP%\*.*"
:: ----------------------------------------------------------------------------
:LimparPadrao
del /f /s /q "%~1" >nul 2>&1
exit /b 0

:: ----------------------------------------------------------------------------
:: :RegDWORD "chave" "nomeValor" valorNumerico
:: :RegSZ    "chave" "nomeValor" "valorTexto"
:: Atalhos para "reg add" usados nas otimizacoes (um comando por linha).
:: ----------------------------------------------------------------------------
:RegDWORD
reg add "%~1" /v "%~2" /t REG_DWORD /d %~3 /f >nul 2>&1
exit /b 0

:RegSZ
reg add "%~1" /v "%~2" /t REG_SZ /d "%~3" /f >nul 2>&1
exit /b 0

:: ----------------------------------------------------------------------------
:: :ReiniciarServico "NomeServico" - para e inicia um servico do Windows
:: ----------------------------------------------------------------------------
:ReiniciarServico
net stop "%~1" >nul 2>&1
net start "%~1" >nul 2>&1
exit /b 0

:: ----------------------------------------------------------------------------
:: :TemWinget / :TemChoco - gravam TEM_OK=1 (existe) ou TEM_OK=0 (nao existe)
:: Variavel em vez de codigo de saida: um "echo" entre a chamada e o teste
:: poderia zerar o ERRORLEVEL e mascarar o resultado.
:: ----------------------------------------------------------------------------
:TemWinget
where winget >nul 2>&1
if errorlevel 1 goto SemWinget
set "TEM_OK=1"
exit /b 0
:SemWinget
set "TEM_OK=0"
exit /b 0

:TemChoco
where choco >nul 2>&1
if errorlevel 1 goto SemChoco
set "TEM_OK=1"
exit /b 0
:SemChoco
set "TEM_OK=0"
exit /b 0

:: ----------------------------------------------------------------------------
:: :ReiniciarExplorer - encerra e reabre o Explorador (usado apos ajustes)
:: ----------------------------------------------------------------------------
:ReiniciarExplorer
taskkill /f /im explorer.exe >nul 2>&1
start explorer.exe
exit /b 0

:: ============================================================================
::  MENU PRINCIPAL
:: ============================================================================
:MenuPrincipal
cls
echo ==================================================
echo        CLEANTOOLS PLUS v%VERSION% - MANUTENCAO
echo ==================================================
echo  Usuario: %USERNAME%    Computador: %COMPUTERNAME%
echo  Log...: %LOG_FILE%
echo ==================================================
echo  [1]  Limpeza do Sistema
echo  [2]  Reparo do Sistema (SFC / DISM / servicos)
echo  [3]  Otimizacoes do Windows (SSD, rede, energia...)
echo  [4]  Drivers (backup, restauracao, gerenciador)
echo  [5]  Atualizacoes (Windows, winget, chocolatey)
echo  [6]  Ferramentas Avancadas
echo  [7]  Instalacao de Programas
echo  [8]  Informacoes do Sistema
echo  [9]  Modo Completo (limpeza + reparo + drivers + updates)
echo  [10] Sobre o Projeto
echo  [11] Manutencao Tecnica Avancada (PowerShell)
echo  [0]  Sair
echo ==================================================
set "OP_MAIN="
set /p "OP_MAIN=Escolha uma opcao: "

:: Despacho seguro: usa !OP_MAIN! (imune a aspas/& digitados) e volta
:: direto ao :MenuPrincipal apos cada chamada para nunca colidir com 0.
if "!OP_MAIN!"=="1" call :MenuLimpeza & goto MenuPrincipal
if "!OP_MAIN!"=="2" call :MenuReparo & goto MenuPrincipal
if "!OP_MAIN!"=="3" call :MenuOtimizacao & goto MenuPrincipal
if "!OP_MAIN!"=="4" call :MenuDrivers & goto MenuPrincipal
if "!OP_MAIN!"=="5" call :MenuAtualizacoes & goto MenuPrincipal
if "!OP_MAIN!"=="6" call :MenuFerramentas & goto MenuPrincipal
if "!OP_MAIN!"=="7" call :MenuInstalacao & goto MenuPrincipal
if "!OP_MAIN!"=="8" call :InfoSistema & goto MenuPrincipal
if "!OP_MAIN!"=="9" call :ModoCompleto & goto MenuPrincipal
if "!OP_MAIN!"=="10" call :Sobre & goto MenuPrincipal
if "!OP_MAIN!"=="11" call :MenuManutencaoTecnica & goto MenuPrincipal
if "!OP_MAIN!"=="0" exit /b 0

:: Opcao invalida: redesenha o menu.
goto MenuPrincipal

:: ============================================================================
::  1) LIMPEZA
:: ============================================================================
:MenuLimpeza
cls
echo ================ LIMPEZA DO SISTEMA ================
echo  [1] Limpeza simples (Temp, navegadores, Lixeira, DNS)
echo  [2] Limpeza completa (simples + cache do Windows Update)
echo  [3] Limpar cache de aplicativos de terceiros
echo  [4] Limpeza de Disco do Windows (cleanmgr grafico)
echo  [0] Voltar
echo =====================================================
set "OP_SUB="
set /p "OP_SUB=Escolha uma opcao: "
if "!OP_SUB!"=="0" exit /b 0
if "!OP_SUB!"=="1" call :LimpezaSimples & goto MenuLimpeza
if "!OP_SUB!"=="2" call :LimpezaCompletaComConfirmacao & goto MenuLimpeza
if "!OP_SUB!"=="3" call :LimpezaAppsTerceiros & goto MenuLimpeza
if "!OP_SUB!"=="4" call :LimpezaDisco & goto MenuLimpeza
goto MenuLimpeza

:: Wrapper da limpeza completa: pede confirmacao sem duplicar codigo.
:LimpezaCompletaComConfirmacao
call :Confirmar "Limpeza COMPLETA: esvazia o cache do Windows Update (nao baixa de novo). Continuar?"
if errorlevel 1 exit /b 0
call :LimpezaCompleta
exit /b 0

:: ----------------------------------------------------------------------------
:: Limpeza de Disco grafica do Windows: abre o cleanmgr para o usuario
:: marcar o que quer apagar (nada e automatico aqui).
:: ----------------------------------------------------------------------------
:LimpezaDisco
cls
echo --- Limpeza de Disco do Windows ---
where cleanmgr >nul 2>&1
if errorlevel 1 (
    echo Utilitario cleanmgr nao encontrado nesta edicao do Windows.
    call :Aguardar
    exit /b 0
)
call :Log "Inicio: cleanmgr (grafico)"
cleanmgr
call :Log "Fim: cleanmgr (janela fechada pelo usuario)"
call :Aguardar
exit /b 0

:: ----------------------------------------------------------------------------
:: Limpeza simples: temporarios do usuario e do Windows, caches de navegador,
:: Lixeira, cache DNS e arquivos recentes. Nada de pastas pessoais.
:: ----------------------------------------------------------------------------
:LimpezaSimples
cls
echo --- Limpeza simples ---
call :Log "Inicio: limpeza simples"

:: Pasta Temp do usuario e do Windows.
call :LimparPadrao "%TEMP%\*.*"
call :LimparPadrao "%USERPROFILE%\AppData\Local\Temp\*.*"
call :LimparPadrao "C:\Windows\Temp\*.*"
call :LimparPadrao "C:\Users\Public\Temp\*.*"

:: Itens recentes do Explorer (atalhos, nao os arquivos originais).
call :LimparPadrao "%USERPROFILE%\recent\*.*"

:: Caches de navegador (Chrome, Edge, Firefox, Opera, Brave, Vivaldi).
call :LimpezaNavegadores

:: Lixeira e cache DNS.
powershell -NoProfile -Command "Clear-RecycleBin -Force -ErrorAction SilentlyContinue" >nul 2>&1
ipconfig /flushdns >nul 2>&1

echo Limpeza simples concluida.
call :Log "Fim: limpeza simples"
call :Aguardar
exit /b 0

:: ----------------------------------------------------------------------------
:: Limpeza de navegadores: respeita multiplos perfis do Firefox via loop.
:: ----------------------------------------------------------------------------
:LimpezaNavegadores
:: Chrome, Edge, Brave e Vivaldi: TODOS os perfis (loop por pasta de perfil,
:: como faziam os scripts antigos com "Profile*"), nao so o padrao.
for /d %%G in ("%LOCALAPPDATA%\Google\Chrome\User Data\*") do (
    call :LimparPadrao "%%G\Cache\*.*"
    call :LimparPadrao "%%G\Code Cache\*.*"
)
for /d %%G in ("%LOCALAPPDATA%\Microsoft\Edge\User Data\*") do (
    call :LimparPadrao "%%G\Cache\*.*"
    call :LimparPadrao "%%G\Code Cache\*.*"
)
for /d %%G in ("%LOCALAPPDATA%\BraveSoftware\Brave-Browser\User Data\*") do (
    call :LimparPadrao "%%G\Cache\*.*"
    call :LimparPadrao "%%G\Code Cache\*.*"
)
for /d %%G in ("%LOCALAPPDATA%\Vivaldi\User Data\*") do (
    call :LimparPadrao "%%G\Cache\*.*"
    call :LimparPadrao "%%G\Code Cache\*.*"
)
call :LimparPadrao "%APPDATA%\Opera Software\Opera Stable\Cache\*.*"

:: Firefox: um diretorio de perfil por vez ("*.default-release").
for /d %%G in ("%APPDATA%\Mozilla\Firefox\Profiles\*.default-release") do (
    call :LimparPadrao "%%G\cache2\*.*"
)
exit /b 0

:: ----------------------------------------------------------------------------
:: Limpeza completa = simples + cache de download do Windows Update.
:: NOTA: nunca apagar a pasta Downloads do usuario nem varrer a raiz do
:: disco com "*.tmp/.log/.bak" recursivo - destrutivo demais.
:: ----------------------------------------------------------------------------
:LimpezaCompleta
cls
echo --- Limpeza completa ---
call :Log "Inicio: limpeza completa"

:: Reaproveita toda a limpeza simples (sem pausa no meio do caminho).
set "PAUSA_LIMPEZA=%PAUSA%"
set "PAUSA=0"
call :LimpezaSimples
set "PAUSA=%PAUSA_LIMPEZA%"

:: Para o servico, apaga SO o cache baixado (nao a pasta inteira) e reinicia.
net stop wuauserv >nul 2>&1
call :LimparPadrao "C:\Windows\SoftwareDistribution\Download\*"
net start wuauserv >nul 2>&1

echo Limpeza completa concluida.
call :Log "Fim: limpeza completa"
call :Aguardar
exit /b 0

:: ----------------------------------------------------------------------------
:: Cache de aplicativos de terceiros: lista curada apenas com caches
:: descartaveis. Ficam de fora de proposito pastas que podem guardar
:: trabalho do usuario: .git, backups do Notepad++, modelos do Word/Excel
:: e a pasta inteira de aplicativos como %APPDATA%\Audacity.
:: ----------------------------------------------------------------------------
:LimpezaAppsTerceiros
cls
echo --- Limpando cache de aplicativos de terceiros ---
call :Log "Inicio: limpeza de apps de terceiros"

call :LimparPadrao "%LOCALAPPDATA%\FreeDownloadManager.ORG\Free Download Manager\*.*"
call :LimparPadrao "%LOCALAPPDATA%\Audacity\SessionData\*.*"
call :LimparPadrao "%APPDATA%\GIMP\2.10\tmp\*.*"
call :LimparPadrao "%APPDATA%\obs-studio\cache\*.*"
call :LimparPadrao "%APPDATA%\Code\Cache\*.*"
call :LimparPadrao "%APPDATA%\Code\CachedData\*.*"
call :LimparPadrao "%APPDATA%\Code\logs\*.*"
call :LimparPadrao "%APPDATA%\vlc\cache\*.*"
call :LimparPadrao "%APPDATA%\vlc\*thumbs.db"
call :LimparPadrao "%USERPROFILE%\.VirtualBox\*.tmp"
call :LimparPadrao "%LOCALAPPDATA%\LogiOptionsPlus\Cache\*.*"
call :LimparPadrao "%USERPROFILE%\AppData\LocalLow\Sun\Java\Deployment\cache\*.*"
call :LimparPadrao "%APPDATA%\Foxit Software\Foxit Reader\CrashRpt\*.*"
call :LimparPadrao "%APPDATA%\Foxit Software\Foxit Reader\Temp\*.*"
call :LimparPadrao "%APPDATA%\Blackmagic Design\DaVinci Resolve\CacheClip\*.*"
call :LimparPadrao "%LOCALAPPDATA%\BCUninstaller\temp\*.*"
call :LimparPadrao "%APPDATA%\AnyDesk\*tmp*.*"
call :LimparPadrao "%LOCALAPPDATA%\AMD\CN\Cache\*.*"
call :LimparPadrao "%LOCALAPPDATA%\Spotify\Storage\*.*"
call :LimparPadrao "%LOCALAPPDATA%\Spotify\Data\*.*"
call :LimparPadrao "%APPDATA%\GitHub Desktop\Cache\*.*"
call :LimparPadrao "%APPDATA%\Bitwarden\Cache\*.*"
call :LimparPadrao "%LOCALAPPDATA%\GitHubDesktop\Cache\*.*"
call :LimparPadrao "%LOCALAPPDATA%\Microsoft\OneDrive\logs\*.*"
call :LimparPadrao "%LOCALAPPDATA%\VMware\*.*"
call :LimparPadrao "%LOCALAPPDATA%\CrashDumps\*.dmp"
call :LimparPadrao "%APPDATA%\Microsoft\Excel\*.tmp"
call :LimparPadrao "%APPDATA%\Microsoft\Word\*.tmp"
call :LimparPadrao "%APPDATA%\7-Zip\temp\*.*"
call :LimparPadrao "%LOCALAPPDATA%\AdbAppControl\temp\*.*"
call :LimparPadrao "%APPDATA%\Disk SpeedUp\Temp\*.*"
call :LimparPadrao "%LOCALAPPDATA%\Disk SpeedUp\Temp\*.*"
call :LimparPadrao "%APPDATA%\Adobe\Common\Media Cache Files\*.*"
call :LimparPadrao "%LOCALAPPDATA%\TeamViewer\EdgeBrowserControl\*.*"

:: WSL (Ubuntu): o nome da pasta do pacote varia com a versao; "for /d"
:: resolve o curinga intermediario antes de chamar :LimparPadrao.
for /d %%G in ("%LOCALAPPDATA%\Packages\CanonicalGroupLimited.UbuntuonWindows_*") do (
    call :LimparPadrao "%%G\LocalCache\*.*"
)

:: Miniaturas/icones do Explorer (recriados sob demanda pelo Windows).
call :LimparPadrao "%LOCALAPPDATA%\Microsoft\Windows\Explorer\thumbcache_*.db"
call :LimparPadrao "%LOCALAPPDATA%\Microsoft\Windows\Explorer\iconcache_*.db"

echo Limpeza de aplicativos concluida.
call :Log "Fim: limpeza de apps de terceiros"
call :Aguardar
exit /b 0

:: ============================================================================
::  2) REPARO DO SISTEMA
::  Servicos especificos sao tratados por rotina generica
::  (:ReiniciarServico e :RepararServicoPorNome), sem uma label por servico.
:: ============================================================================
:MenuReparo
cls
echo ================= REPARO DO SISTEMA =================
echo  [1]  DISM /CheckHealth   (verificar imagem)
echo  [2]  DISM /ScanHealth    (scan detalhado)
echo  [3]  DISM /RestoreHealth (reparar imagem)
echo  [4]  SFC /scannow        (arquivos do sistema)
echo  [5]  Sequencial recomendado (DISM Check+Scan+Restore + SFC)
echo  [6]  DISM com fonte externa (ISO/pasta do Windows)
echo  [7]  .NET Framework 3.5 (NetFx3)
echo  [8]  Reset do Windows Update (renomeia caches)
echo  [9]  Microsoft Store (re-registrar pacote)
echo  [10] Restaurar aplicativos (re-registrar todos)
echo  [11] Defender: atualizar definicoes
echo  [12] Registro: SFC /verifyonly
echo  [13] WMI: verificar/redefinir repositorio
echo  [14] Firewall: reset de regras (netsh)
echo  [15] Reiniciar o Explorador de Arquivos
echo  [16] Fila de impressao (spooler)
echo  [17] Rede: reset IP/Winsock + DNS
echo  [18] Reiniciar servico pelo nome (BITS, WSearch...)
echo  [19] Inicializacao (bootrec) - CUIDADO
echo  [20] Disco: CHKDSK C: (verificar/reparar)
echo  [21] Limpeza de componentes (DISM StartComponentCleanup)
echo  [22] DISM offline (imagem do Windows)
echo  [23] Seguranca padrao dos arquivos (secedit) - CUIDADO
echo  [0]  Voltar
echo =====================================================
set "OP_SUB="
set /p "OP_SUB=Escolha uma opcao: "
if "!OP_SUB!"=="0" exit /b 0
if "!OP_SUB!"=="1" call :DismCheck & goto MenuReparo
if "!OP_SUB!"=="2" call :DismScan & goto MenuReparo
if "!OP_SUB!"=="3" call :DismRestore & goto MenuReparo
if "!OP_SUB!"=="4" call :SfcScan & goto MenuReparo
if "!OP_SUB!"=="5" call :ReparoSequencial & goto MenuReparo
if "!OP_SUB!"=="6" call :DismFonteExterna & goto MenuReparo
if "!OP_SUB!"=="7" call :DotNet3 & goto MenuReparo
if "!OP_SUB!"=="8" call :ResetWindowsUpdate & goto MenuReparo
if "!OP_SUB!"=="9" call :RepararStore & goto MenuReparo
if "!OP_SUB!"=="10" call :ReregistrarApps & goto MenuReparo
if "!OP_SUB!"=="11" call :DefenderUpdate & goto MenuReparo
if "!OP_SUB!"=="12" call :RegistroVerify & goto MenuReparo
if "!OP_SUB!"=="13" call :ReparoWmi & goto MenuReparo
if "!OP_SUB!"=="14" call :ResetFirewall & goto MenuReparo
if "!OP_SUB!"=="15" call :ReiniciarExplorer & goto MenuReparo
if "!OP_SUB!"=="16" call :ReparoImpressora & goto MenuReparo
if "!OP_SUB!"=="17" call :ReparoRede & goto MenuReparo
if "!OP_SUB!"=="18" call :RepararServicoPorNome & goto MenuReparo
if "!OP_SUB!"=="19" call :ReparoBootConfirm & goto MenuReparo
if "!OP_SUB!"=="20" call :ChkdskDisco & goto MenuReparo
if "!OP_SUB!"=="21" call :LimparComponentes & goto MenuReparo
if "!OP_SUB!"=="22" call :DismOffline & goto MenuReparo
if "!OP_SUB!"=="23" call :SeceditPadrao & goto MenuReparo
goto MenuReparo

:: ----------------------------------------------------------------------------
:: DISM nos tres modos + SFC. Padrao: roda, captura o codigo, avisa e pausa.
:: ----------------------------------------------------------------------------
:DismCheck
cls
echo --- DISM /CheckHealth ---
call :Log "Inicio: DISM CheckHealth"
DISM /Online /Cleanup-Image /CheckHealth
set "RC=%ERRORLEVEL%"
if "%RC%"=="0" echo DISM CheckHealth OK.
if not "%RC%"=="0" echo Problema detectado na imagem (codigo %RC%).
call :Log "Fim: DISM CheckHealth (codigo %RC%)"
call :Aguardar
exit /b 0

:DismScan
cls
echo --- DISM /ScanHealth ---
call :Log "Inicio: DISM ScanHealth"
DISM /Online /Cleanup-Image /ScanHealth
set "RC=%ERRORLEVEL%"
if "%RC%"=="0" echo Nenhuma corrupcao encontrada. 
if not "%RC%"=="0" echo Corrupcao encontrada - rode o RestoreHealth (codigo %RC%).
call :Log "Fim: DISM ScanHealth (codigo %RC%)"
call :Aguardar
exit /b 0

:DismRestore
cls
echo --- DISM /RestoreHealth ---
call :Log "Inicio: DISM RestoreHealth"
DISM /Online /Cleanup-Image /RestoreHealth
set "RC=%ERRORLEVEL%"
if "%RC%"=="0" echo Imagem reparada. Reinicie o computador.
if not "%RC%"=="0" echo Falha no reparo (codigo %RC%). Tente a fonte externa.
call :Log "Fim: DISM RestoreHealth (codigo %RC%)"
call :Aguardar
exit /b 0

:SfcScan
cls
echo --- SFC /scannow ---
call :Log "Inicio: SFC"
sfc /scannow
set "RC=%ERRORLEVEL%"
echo SFC concluido (codigo %RC%). Detalhes: %%WINDIR%%\Logs\CBS\CBS.log
call :Log "Fim: SFC (codigo %RC%)"
call :Aguardar
exit /b 0

:: ----------------------------------------------------------------------------
:: Sequencial recomendado: chama as rotinas acima sem pausas entre elas.
:: ----------------------------------------------------------------------------
:ReparoSequencial
cls
echo --- Reparo sequencial: DISM completo + SFC (pode demorar) ---
call :Log "Inicio: reparo sequencial"
set "PAUSA_REPARO=%PAUSA%"
set "PAUSA=0"
call :DismCheck
call :DismScan
call :DismRestore
call :SfcScan
set "PAUSA=%PAUSA_REPARO%"
echo Sequencia concluida. Recomenda-se reiniciar.
call :Log "Fim: reparo sequencial"
call :Aguardar
exit /b 0

:: ----------------------------------------------------------------------------
:: DISM apontando para uma fonte (install.wim/esd de uma ISO) montada a mao.
:: ----------------------------------------------------------------------------
:DismFonteExterna
cls
echo --- DISM /RestoreHealth com fonte externa ---
call :Log "Inicio: DISM fonte externa"
set "SRC="
set /p "SRC=Informe a pasta/imagem fonte (ex: D:\sources\sxs ou E:\): "
if "%SRC%"=="" echo Nada informado. Cancelando.
if "%SRC%"=="" goto SairFonte
DISM /Online /Cleanup-Image /RestoreHealth /Source:"%SRC%" /LimitAccess
set "RC=%ERRORLEVEL%"
echo DISM com fonte concluido (codigo %RC%).
:SairFonte
call :Log "Fim: DISM fonte externa"
call :Aguardar
exit /b 0

:: ----------------------------------------------------------------------------
:: Habilita o .NET Framework 3.5 (necessario para apps legados).
:: ----------------------------------------------------------------------------
:DotNet3
cls
echo --- Habilitando .NET Framework 3.5 ---
call :Log "Inicio: NetFx3"
DISM /Online /Enable-Feature /FeatureName:NetFx3 /All
set "RC=%ERRORLEVEL%"
if "%RC%"=="0" echo NetFx3 habilitado.
if not "%RC%"=="0" echo Falha (codigo %RC%). Sem internet, monte uma ISO e use a opcao 6.
call :Log "Fim: NetFx3 (codigo %RC%)"
call :Aguardar
exit /b 0

:: ----------------------------------------------------------------------------
:: Reset do Windows Update: RENOMEIA os caches (nao apaga na hora) para
:: poder desfazer, e para os servicos antes/depois.
:: ----------------------------------------------------------------------------
:ResetWindowsUpdate
cls
call :Confirmar "Reset do Windows Update: para servicos e renomeia SoftwareDistribution/catroot2?"
if errorlevel 1 exit /b 0
call :Log "Inicio: reset Windows Update"
net stop wuauserv >nul 2>&1
net stop cryptSvc >nul 2>&1
net stop bits >nul 2>&1
net stop msiserver >nul 2>&1
if exist "%SYSTEMROOT%\SoftwareDistribution" ren "%SYSTEMROOT%\SoftwareDistribution" "SoftwareDistribution.bak%RANDOM%"
if exist "%SYSTEMROOT%\System32\catroot2" ren "%SYSTEMROOT%\System32\catroot2" "catroot2.bak%RANDOM%"
net start wuauserv >nul 2>&1
net start cryptSvc >nul 2>&1
net start bits >nul 2>&1
net start msiserver >nul 2>&1
echo Reset concluido. Pastas antigas renomeadas com sufixo .bak aleatorio - apague apos testar.
call :Log "Fim: reset Windows Update"
call :Aguardar
exit /b 0

:: ----------------------------------------------------------------------------
:: Store e apps: re-registra pacotes AppX (cura Menu Iniciar/Store quebrados).
:: ----------------------------------------------------------------------------
:RepararStore
cls
echo --- Re-registrando Microsoft Store ---
call :Log "Inicio: reparo Store"
powershell -NoProfile -Command "Get-AppxPackage -AllUsers Microsoft.WindowsStore | ForEach-Object { Add-AppxPackage -DisableDevelopmentMode -Register (Join-Path $_.InstallLocation 'AppXManifest.xml') }"
set "RC=%ERRORLEVEL%"
echo Store processada (codigo %RC%).
call :Log "Fim: reparo Store (codigo %RC%)"
call :Aguardar
exit /b 0

:ReregistrarApps
cls
call :Confirmar "Re-registrar TODOS os aplicativos do sistema? Pode demorar."
if errorlevel 1 exit /b 0
call :Log "Inicio: re-registro de apps"
powershell -NoProfile -Command "Get-AppxPackage -AllUsers | ForEach-Object { Add-AppxPackage -DisableDevelopmentMode -Register (Join-Path $_.InstallLocation 'AppXManifest.xml') }"
set "RC=%ERRORLEVEL%"
echo Aplicativos processados (codigo %RC%).
call :Log "Fim: re-registro de apps (codigo %RC%)"
call :Aguardar
exit /b 0

:: ----------------------------------------------------------------------------
:: Defender: apenas atualiza definicoes. Remover as definicoes instaladas
:: e destrutivo e raramente necessario, por isso nao e feito aqui.
:: ----------------------------------------------------------------------------
:DefenderUpdate
cls
echo --- Atualizando definicoes do Defender ---
call :Log "Inicio: Defender update"
if not exist "%ProgramFiles%\Windows Defender\MpCmdRun.exe" (
    echo MpCmdRun.exe nao encontrado nesta instalacao.
    goto FimDefender
)
"%ProgramFiles%\Windows Defender\MpCmdRun.exe" -SignatureUpdate
set "RC=%ERRORLEVEL%"
echo Definicoes atualizadas ^(codigo %RC%^).
:FimDefender
call :Log "Fim: Defender update"
call :Aguardar
exit /b 0

:: ----------------------------------------------------------------------------
:: Registro: nenhuma alteracao e feita no registro sem necessidade. A
:: verificacao real disponivel aqui e o SFC em modo somente leitura.
:: ----------------------------------------------------------------------------
:RegistroVerify
cls
echo --- Verificando arquivos do sistema (SFC /verifyonly) ---
call :Log "Inicio: SFC verifyonly"
sfc /verifyonly
set "RC=%ERRORLEVEL%"
echo Verificacao concluida (codigo %RC%).
call :Log "Fim: SFC verifyonly (codigo %RC%)"
call :Aguardar
exit /b 0

:: ----------------------------------------------------------------------------
:: WMI: verifica o repositorio antes de redefinir (reset e ultimo recurso).
:: ----------------------------------------------------------------------------
:ReparoWmi
cls
echo --- Status do repositorio WMI ---
call :Log "Inicio: reparo WMI"
winmgmt /verifyrepository
set "RC=%ERRORLEVEL%"
if "%RC%"=="0" (
    echo Repositorio WMI consistente ^(codigo 0^).
    goto FimWmi
)
call :ConfirmarTexto "Repositorio WMI inconsistente. Redefinir (pode quebrar ferramentas)?"
if errorlevel 1 goto FimWmi
winmgmt /resetrepository
set "RC=%ERRORLEVEL%"
echo WMI redefinido ^(codigo %RC%^).
:FimWmi
call :Log "Fim: reparo WMI (codigo %RC%)"
call :Aguardar
exit /b 0

:: ----------------------------------------------------------------------------
:: Firewall: volta as regras padrao do Windows.
:: ----------------------------------------------------------------------------
:ResetFirewall
cls
call :Confirmar "Resetar o Firewall do Windows para as regras padrao?"
if errorlevel 1 exit /b 0
call :Log "Inicio: reset firewall"
netsh advfirewall reset
set "RC=%ERRORLEVEL%"
echo Firewall redefinido (codigo %RC%).
call :Log "Fim: reset firewall"
call :Aguardar
exit /b 0

:: ----------------------------------------------------------------------------
:: Impressao: limpa a fila travada reiniciando o spooler.
:: ----------------------------------------------------------------------------
:ReparoImpressora
cls
echo --- Limpando fila de impressao ---
call :Log "Inicio: reparo spooler"
net stop spooler >nul 2>&1
call :LimparPadrao "%SYSTEMROOT%\System32\spool\PRINTERS\*.*"
net start spooler >nul 2>&1
echo Fila limpa.
call :Log "Fim: reparo spooler"
call :Aguardar
exit /b 0

:: ----------------------------------------------------------------------------
:: Rede: reset completo da pilha TCP/IP + DNS (pede reinicio depois).
:: ----------------------------------------------------------------------------
:ReparoRede
cls
call :Confirmar "Reset de rede (IP/Winsock)? Sera preciso reiniciar depois."
if errorlevel 1 exit /b 0
call :Log "Inicio: reparo rede"
netsh int ip reset
netsh winsock reset
echo Renovando endereco IP (a conexao cai por alguns segundos)...
ipconfig /release
ipconfig /renew
ipconfig /flushdns
echo Reset de rede aplicado. Reinicie o computador.
call :Log "Fim: reparo rede"
call :Aguardar
exit /b 0

:: ----------------------------------------------------------------------------
:: Reinicia qualquer servico pelo nome (ex.: BITS, WSearch, bthserv,
:: audiosrv, Spooler), sem precisar de uma rotina para cada servico.
:: ----------------------------------------------------------------------------
:RepararServicoPorNome
cls
echo --- Reiniciar servico ---
echo Exemplos: bits, WSearch, bthserv, audiosrv, spooler, wuauserv, WinDefend
set "SVC="
set /p "SVC=Nome tecnico do servico: "
if "%SVC%"=="" exit /b 0
call :Log "Inicio: reiniciar servico %SVC%"
call :ReiniciarServico "%SVC%"
echo Servico "%SVC%" reiniciado (se existir e permitir).
call :Log "Fim: reiniciar servico %SVC%"
call :Aguardar
exit /b 0

:: ----------------------------------------------------------------------------
:: Boot: MBR/BCD. Avisa sobre UEFI e pede confirmacao por extenso.
:: ----------------------------------------------------------------------------
:ReparoBootConfirm
cls
call :ConfirmarTexto "Reparar inicializacao (bootrec)? Em PCs UEFI modernos o /fixboot pode falhar."
if errorlevel 1 exit /b 0
call :Log "Inicio: reparo boot"
bcdedit /set "{default}" recoveryenabled Yes >nul 2>&1
bootrec /fixmbr
bootrec /fixboot
bootrec /scanos
bootrec /rebuildbcd
echo Bootrec concluido. Reinicie e confira.
call :Log "Fim: reparo boot"
call :Aguardar
exit /b 0

:: ----------------------------------------------------------------------------
:: CHKDSK no C: com /f /r (repara erros e marca setores defeituosos).
:: E LENTO (pode levar horas) e exige reinicio se o volume estiver em uso.
:: ----------------------------------------------------------------------------
:ChkdskDisco
cls
call :ConfirmarTexto "CHKDSK C: /f /r pode demorar MUITO e pede reinicio. Continuar?"
if errorlevel 1 exit /b 0
call :Log "Inicio: chkdsk C: /f /r"
chkdsk C: /f /r
set "RC=%ERRORLEVEL%"
echo CHKDSK concluido (codigo %RC%).
call :Log "Fim: chkdsk (codigo %RC%)"
call :Aguardar
exit /b 0

:: ----------------------------------------------------------------------------
:: Limpeza de componentes: remove versoes antigas de componentes do Windows
:: (WinSxS), apos uma atualizacao problematica pode impedir rollback.
:: ----------------------------------------------------------------------------
:LimparComponentes
cls
call :Confirmar "Limpeza de componentes do Windows (irreversivel)?"
if errorlevel 1 exit /b 0
call :Log "Inicio: DISM StartComponentCleanup"
DISM /Online /Cleanup-Image /StartComponentCleanup
set "RC=%ERRORLEVEL%"
echo Limpeza de componentes concluida (codigo %RC%).
call :Log "Fim: DISM StartComponentCleanup (codigo %RC%)"
call :Aguardar
exit /b 0

:: ----------------------------------------------------------------------------
:: DISM offline: repara a imagem do Windows (C:\) usando uma fonte externa,
:: sem precisar que o sistema esteja inicializado normalmente.
:: ----------------------------------------------------------------------------
:DismOffline
cls
echo --- DISM offline ---
call :Log "Inicio: DISM offline"
set "SRC="
set /p "SRC=Informe a pasta/imagem fonte (ex: E:\sources\sxs): "
if "%SRC%"=="" echo Nada informado. Cancelando.
if "%SRC%"=="" goto FimOffline
call :ConfirmarTexto "Aplicar reparo OFFLINE na imagem de C: com essa fonte?"
if errorlevel 1 goto FimOffline
DISM /Image:C:\ /Cleanup-Image /RestoreHealth /Source:"%SRC%" /LimitAccess
set "RC=%ERRORLEVEL%"
echo DISM offline concluido (codigo %RC%).
:FimOffline
call :Log "Fim: DISM offline"
call :Aguardar
exit /b 0

:: ----------------------------------------------------------------------------
:: Restaura a configuracao de seguranca padrao (defltbase) - para setups com
:: permissoes baguncadas. ATENCAO: altera ACLs de todo o sistema.
:: ----------------------------------------------------------------------------
:SeceditPadrao
cls
call :ConfirmarTexto "Restaurar seguranca PADRAO de arquivos do Windows (secedit)?"
if errorlevel 1 exit /b 0
call :Log "Inicio: secedit defltbase"
secedit /configure /cfg "%SYSTEMROOT%\inf\defltbase.inf" /db "%LOG_DIR%\defltbase.sdb" /verbose
set "RC=%ERRORLEVEL%"
echo Secedit concluido (codigo %RC%). Reinicie o computador.
call :Log "Fim: secedit defltbase (codigo %RC%)"
call :Aguardar
exit /b 0

:: ============================================================================
::  3) OTIMIZACOES
:: ============================================================================
:MenuOtimizacao
cls
echo ================= OTIMIZACOES DO WINDOWS =================
echo  [1]  SSD (TRIM + fim da desfragmentacao agendada)
echo  [2]  HDD (desfragmentacao classica)
echo  [3]  Rede basica (reset + TCP padrao)
echo  [4]  Energia: Alto Desempenho
echo  [5]  AMD Ryzen 5 3500U / equilibrado
echo  [6]  RAM (esvaziar standby list - requer RAMMap)
echo  [7]  Servicos nao essenciais (Fax)
echo  [8]  Inicializacao (listar programas do boot)
echo  [9]  Ajustes visuais/respostas do sistema
echo  [10] Privacidade (telemetria/ads/sugestoes)
echo  [11] Para jogos
echo  [12] Rede avancada (TCP experimental)
echo  [13] Reverter otimizacoes
echo  [0]  Voltar
echo ==========================================================
set "OP_SUB="
set /p "OP_SUB=Escolha uma opcao: "
if "!OP_SUB!"=="0" exit /b 0
if "!OP_SUB!"=="1" call :OtimizarSSD & goto MenuOtimizacao
if "!OP_SUB!"=="2" call :OtimizarHDD & goto MenuOtimizacao
if "!OP_SUB!"=="3" call :OtimizarRede & goto MenuOtimizacao
if "!OP_SUB!"=="4" call :OtimizarEnergia & goto MenuOtimizacao
if "!OP_SUB!"=="5" call :OtimizarRyzen & goto MenuOtimizacao
if "!OP_SUB!"=="6" call :OtimizarRAM & goto MenuOtimizacao
if "!OP_SUB!"=="7" call :ServicosNaoEssenciais & goto MenuOtimizacao
if "!OP_SUB!"=="8" call :ListarBoot & goto MenuOtimizacao
if "!OP_SUB!"=="9" call :AjustesVisuais & goto MenuOtimizacao
if "!OP_SUB!"=="10" call :Privacidade & goto MenuOtimizacao
if "!OP_SUB!"=="11" call :OtimizarJogos & goto MenuOtimizacao
if "!OP_SUB!"=="12" call :RedeAvancada & goto MenuOtimizacao
if "!OP_SUB!"=="13" call :ReverterOtimizacoes & goto MenuOtimizacao
goto MenuOtimizacao

:: ----------------------------------------------------------------------------
:: SSD: garante TRIM ativo, desliga defrag agendado e dispara o retrim.
:: ----------------------------------------------------------------------------
:OtimizarSSD
cls
echo --- Otimizacao SSD ---
call :Log "Inicio: otimizar SSD"
fsutil behavior set DisableDeleteNotify 0
schtasks /Change /TN "\Microsoft\Windows\Defrag\ScheduledDefrag" /Disable
defrag C: /L
echo SSD otimizado (TRIM ativo, sem defrag agendado).
call :Log "Fim: otimizar SSD"
call :Aguardar
exit /b 0

:: ----------------------------------------------------------------------------
:: HDD: desfragmentacao tradicional da unidade C: (interface exibida).
:: ----------------------------------------------------------------------------
:OtimizarHDD
cls
call :Confirmar "Desfragmentar o disco C:? Em SSD use a opcao 1. Continuar?"
if errorlevel 1 exit /b 0
call :Log "Inicio: otimizar HDD"
defrag C: /U /V
echo Desfragmentacao concluida.
call :Log "Fim: otimizar HDD"
call :Aguardar
exit /b 0

:: ----------------------------------------------------------------------------
:: Rede basica: reset da pilha + flush DNS + padroes TCPTcp conservadores.
:: ----------------------------------------------------------------------------
:OtimizarRede
cls
echo --- Otimizacao de rede basica ---
call :Log "Inicio: otimizar rede"
netsh winsock reset
netsh int ip reset
ipconfig /flushdns
netsh interface tcp set global autotuninglevel=normal
netsh interface tcp set global rss=enabled
netsh interface tcp set global ecncapability=enabled
netsh interface tcp set global timestamps=disabled
echo Rede otimizada. Reinicie para aplicar o reset TCP/IP.
call :Log "Fim: otimizar rede"
call :Aguardar
exit /b 0

:: ----------------------------------------------------------------------------
:: Energia: plano de alto desempenho, sem suspensao automatica.
:: Atencao: aumenta consumo/bateria; use a opcao 13 para reverter.
:: ----------------------------------------------------------------------------
:OtimizarEnergia
cls
echo --- Plano de energia: Alto Desempenho ---
call :Log "Inicio: otimizar energia"
powercfg /setactive SCHEME_MIN
powercfg /change standby-timeout-ac 0
powercfg /change standby-timeout-dc 0
powercfg /change monitor-timeout-ac 0
powercfg /change monitor-timeout-dc 5
powercfg /change disk-timeout-ac 0
powercfg /change disk-timeout-dc 10
powercfg /hibernate off
powercfg /setacvalueindex SCHEME_MIN SUB_PROCESSOR PROCTHROTTLEMAX 100
powercfg /setdcvalueindex SCHEME_MIN SUB_PROCESSOR PROCTHROTTLEMAX 100
powercfg /setactive SCHEME_MIN
echo Energia ajustada para desempenho maximo.
call :Log "Fim: otimizar energia"
call :Aguardar
exit /b 0

:: ----------------------------------------------------------------------------
:: Ryzen: plano equilibrado (evita travamentos de idle) + prioridade do
:: Explorer via PowerShell (substitui o "wmic" removido nas versoes novas).
:: ----------------------------------------------------------------------------
:OtimizarRyzen
cls
echo --- Otimizacao AMD Ryzen (ex.: 5 3500U) ---
call :Log "Inicio: otimizar Ryzen"
powercfg /setactive SCHEME_BALANCED
powercfg /change monitor-timeout-ac 0
powercfg /change standby-timeout-ac 0
powercfg /change disk-timeout-ac 0
powershell -NoProfile -Command "(Get-Process -Name explorer -ErrorAction SilentlyContinue).PriorityClass = 'High'"
call :RegDWORD "HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management" "LargeSystemCache" 1
call :RegDWORD "HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management" "SecondLevelDataCache" 512
netsh interface tcp set global autotuninglevel=normal
netsh interface tcp set global rss=enabled
echo Ryzen otimizado.
call :Log "Fim: otimizar Ryzen"
call :Aguardar
exit /b 0

:: ----------------------------------------------------------------------------
:: RAM: esvazia a standby list com o RAMMap da Sysinternals, SE ele existir.
:: Procura em CleanToolsData\Ferramentas e em C:\Tools; se nao achar,
:: apenas avisa (nada e assumido como existente).
:: ----------------------------------------------------------------------------
:OtimizarRAM
cls
echo --- Liberando memoria (standby list) ---
call :Log "Inicio: otimizar RAM"
if exist "%TOOL_DIR%\RAMMap.exe" start /wait "" "%TOOL_DIR%\RAMMap.exe" -command=empty standby
if exist "%TOOL_DIR%\RAMMap.exe" goto RamFim
if exist "C:\Tools\RAMMap.exe" start /wait "" "C:\Tools\RAMMap.exe" -command=empty standby
if exist "C:\Tools\RAMMap.exe" goto RamFim
echo RAMMap nao encontrado. Coloque RAMMap.exe em "%TOOL_DIR%"
echo ou baixe em: https://learn.microsoft.com/sysinternals/downloads/rammap
:RamFim
start taskmgr
call :Log "Fim: otimizar RAM"
call :Aguardar
exit /b 0

:: ----------------------------------------------------------------------------
:: Servicos: SOMENTE servicos com nome tecnico real. Para adicionar um
:: servico a lista: "sc stop <nome>" + "sc config <nome> start= disabled".
:: ----------------------------------------------------------------------------
:ServicosNaoEssenciais
cls
echo --- Servicos nao essenciais ---
call :Log "Inicio: servicos nao essenciais"
sc stop Fax >nul 2>&1
sc config Fax start= disabled
echo Fax desativado (servico de fax/modem, raramente usado).
sc stop XblGameSave >nul 2>&1
sc config XblGameSave start= disabled
echo XblGameSave desativado (jogos Xbox/Game Pass usam save local; reverta na opcao 13 se usar).
echo Para revisar todos os servicos, abrindo services.msc...
start services.msc
call :Log "Fim: servicos nao essenciais"
call :Aguardar
exit /b 0

:: ----------------------------------------------------------------------------
:: Boot: lista o que inicia com o Windows (sem wmic) e abre o Gerenciador
:: de Tarefas, onde os itens sao desativados com seguranca (nada automatico).
:: ----------------------------------------------------------------------------
:ListarBoot
cls
echo --- Programas de inicializacao ---
call :Log "Inicio: listar boot"
powershell -NoProfile -Command "Get-CimInstance Win32_StartupCommand | Select-Object Name,Command,Location | Format-Table -AutoSize | Out-String -Width 220" > "%LOG_DIR%\programas_inicializacao.txt"
echo Lista salva em "%LOG_DIR%\programas_inicializacao.txt"
echo Abrindo o Gerenciador de Tarefas (aba Inicializacao)...
start taskmgr
call :Log "Fim: listar boot"
call :Aguardar
exit /b 0

:: ----------------------------------------------------------------------------
:: Ajustes visuais/resposta: tema escuro, transparencias, menus sem atraso
:: (inclui os ajustes do antigo "SCRIPT DE OTIMIZACAO - REGEDIT").
:: ----------------------------------------------------------------------------
:AjustesVisuais
cls
echo --- Ajustes visuais e de resposta ---
call :Log "Inicio: ajustes visuais"
call :RegDWORD "HKCU\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize" "EnableTransparency" 1
call :RegDWORD "HKCU\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize" "AppsUseLightTheme" 0
call :RegDWORD "HKCU\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize" "SystemUsesLightTheme" 0
call :RegDWORD "HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" "TaskbarAnimations" 0
call :RegDWORD "HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" "ListviewAlphaSelect" 0
call :RegDWORD "HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" "TaskbarSi" 1
call :RegDWORD "HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" "TaskbarAl" 0
call :RegSZ "HKCU\Control Panel\Desktop" "MenuShowDelay" "0"
call :RegSZ "HKCU\Control Panel\Desktop" "HungAppTimeout" "2000"
call :RegSZ "HKCU\Control Panel\Desktop" "WaitToKillAppTimeout" "2000"
call :RegSZ "HKCU\Control Panel\Desktop" "DragFullWindows" "0"
call :RegSZ "HKCU\Control Panel\Desktop" "MenuAnimation" "0"
call :RegSZ "HKCU\Control Panel\Desktop\WindowMetrics" "MinAnimate" "0"
:: Resposta do sistema ao encerrar e atraso de inicializacao.
call :RegSZ "HKLM\SYSTEM\CurrentControlSet\Control" "WaitToKillServiceTimeout" "2000"
call :RegDWORD "HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Serialize" "StartupDelayInMSec" 0
call :RegSZ "HKLM\SOFTWARE\Microsoft\Dfrg\BootOptimizeFunction" "Enable" "Y"
call :RegDWORD "HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management" "ClearPageFileAtShutdown" 0
call :RegDWORD "HKCU\Software\Microsoft\Windows\CurrentVersion\ImmersiveShell" "TabletMode" 0
call :RegDWORD "HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\VisualEffects" "VisualFXSetting" 2
echo Ajustes aplicados. Reiniciando o Explorer para valer...
call :ReiniciarExplorer
call :Log "Fim: ajustes visuais"
call :Aguardar
exit /b 0

:: ----------------------------------------------------------------------------
:: Privacidade: telemetria no minimo, sem anuncios/sugestoes e sem CEIP.
:: Algumas chaves so tem efeito em Windows Pro/Enterprise (Home ignora em
:: silencio) - esta rotina nao falha por causa disso.
:: ----------------------------------------------------------------------------
:Privacidade
cls
echo --- Protecao e privacidade ---
call :Log "Inicio: privacidade"
call :RegDWORD "HKLM\SOFTWARE\Policies\Microsoft\Windows\DataCollection" "AllowTelemetry" 0
call :RegDWORD "HKLM\SOFTWARE\Policies\Microsoft\Windows\DataCollection" "LimitDiagnosticLogCollection" 1
call :RegDWORD "HKCU\Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo" "Enabled" 0
call :RegDWORD "HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager" "SystemPaneSuggestionsEnabled" 0
call :RegDWORD "HKCU\Software\Microsoft\Personalization\Settings" "AcceptedPrivacyPolicy" 0
call :RegDWORD "HKLM\SOFTWARE\Policies\Microsoft\Windows\Windows Search" "AllowCortana" 0
call :RegSZ "HKCU\Software\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\location" "Value" "Deny"
call :RegSZ "HKCU\Software\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\diagnostics" "Value" "Deny"
call :RegDWORD "HKCU\Software\Microsoft\InputPersonalization" "RestrictImplicitTextCollection" 1
call :RegDWORD "HKCU\Software\Microsoft\InputPersonalization" "RestrictImplicitInkCollection" 1
call :RegDWORD "HKCU\Software\Policies\Microsoft\Windows\Explorer" "DisableSearchBoxSuggestions" 1
call :RegDWORD "HKCU\Software\Microsoft\Windows\CurrentVersion\PushNotifications" "ToastEnabled" 0
call :RegDWORD "HKCU\Software\Microsoft\Windows\CurrentVersion\QuietHours" "Enabled" 0
call :RegDWORD "HKCU\Software\Microsoft\Speech_OneCore\Settings\OnlineSpeechPrivacy" "HasAccepted" 0
call :RegDWORD "HKLM\SOFTWARE\Microsoft\Windows\Windows Error Reporting" "Disabled" 1
sc config DiagTrack start= disabled
sc config dmwappushservice start= disabled
sc stop DiagTrack >nul 2>&1
sc stop dmwappushservice >nul 2>&1
schtasks /Change /TN "\Microsoft\Windows\Customer Experience Improvement Program\Consolidator" /Disable
schtasks /Change /TN "\Microsoft\Windows\Customer Experience Improvement Program\KernelCeipTask" /Disable
schtasks /Change /TN "\Microsoft\Windows\Customer Experience Improvement Program\UsbCeip" /Disable
echo Privacidade ajustada.
call :Log "Fim: privacidade"
call :Aguardar
exit /b 0

:: ----------------------------------------------------------------------------
:: Jogos: encerra utilitarios em segundo plano, plano de alto desempenho
:: e ajustes TCP voltados a latencia.
:: ----------------------------------------------------------------------------
:OtimizarJogos
cls
echo --- Otimizacao para jogos ---
call :Log "Inicio: otimizar jogos"
taskkill /F /IM OneDrive.exe >nul 2>&1
taskkill /F /IM YourPhone.exe >nul 2>&1
powershell -NoProfile -Command "(Get-Process -Name explorer -ErrorAction SilentlyContinue).PriorityClass = 'Idle'"
powercfg /setactive SCHEME_MIN
netsh interface tcp set global ecncapability=enabled
netsh interface tcp set global rss=enabled
netsh interface tcp set global timestamps=disabled
netsh interface tcp set global autotuninglevel=disabled
:: Aumenta o tempo ate o Windows reiniciar um driver de video travado
:: (TDR). Padrao e 2s; 10s reduz fechamentos em jogos pesados em GPUs AMD.
call :RegDWORD "HKLM\SYSTEM\CurrentControlSet\Control\GraphicsDrivers" "TdrDelay" 10
call :RegDWORD "HKLM\SYSTEM\CurrentControlSet\Control\GraphicsDrivers" "TdrDdiDelay" 10
echo Modo jogos aplicado (OneDrive/PhoneLink encerrados).
call :Log "Fim: otimizar jogos"
call :Aguardar
exit /b 0

:: ----------------------------------------------------------------------------
:: Rede avancada: pilha TCP agressiva (experimental). Se uma opcao nao
:: existir na sua versao do Windows, o netsh apenas a ignora.
:: ----------------------------------------------------------------------------
:RedeAvancada
cls
echo --- Otimizacao avancada de rede ---
call :Log "Inicio: rede avancada"
netsh interface tcp set global rss=enabled
netsh interface tcp set global autotuninglevel=experimental
netsh interface tcp set global congestionprovider=ctcp
netsh interface tcp set global ecncapability=enabled
netsh interface tcp set global dca=enabled
netsh interface tcp set global timestamps=disabled
netsh interface tcp set global chimney=enabled
echo Rede avancada aplicada.
call :Log "Fim: rede avancada"
call :Aguardar
exit /b 0

:: ----------------------------------------------------------------------------
:: Reverter: desfaz as mudancas mais comuns das rotinas acima.
:: ----------------------------------------------------------------------------
:ReverterOtimizacoes
cls
call :Confirmar "Reverter as otimizacoes aplicadas por este script?"
if errorlevel 1 exit /b 0
call :Log "Inicio: reverter otimizacoes"
schtasks /Change /TN "\Microsoft\Windows\Defrag\ScheduledDefrag" /Enable
sc config Fax start= demand
sc start Fax >nul 2>&1
call :RegSZ "HKCU\Control Panel\Desktop\WindowMetrics" "MinAnimate" "1"
call :RegSZ "HKCU\Control Panel\Desktop" "MenuAnimation" "1"
call :RegSZ "HKCU\Control Panel\Desktop" "MenuShowDelay" "400"
call :RegDWORD "HKLM\SOFTWARE\Policies\Microsoft\Windows\DataCollection" "AllowTelemetry" 1
call :RegDWORD "HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\VisualEffects" "VisualFXSetting" 1
sc config DiagTrack start= demand
sc config dmwappushservice start= demand
sc config XblGameSave start= demand
sc start XblGameSave >nul 2>&1
netsh interface tcp set global autotuninglevel=normal
powercfg /setactive SCHEME_BALANCED
echo Otimizacoes revertidas (plano volta para Equilibrado).
call :Log "Fim: reverter otimizacoes"
call :Aguardar
exit /b 0

:: ============================================================================
::  4) DRIVERS
:: ============================================================================
:MenuDrivers
cls
echo ================== DRIVERS ==================
echo  [1] Backup dos drivers (DISM export)
echo  [2] Restaurar drivers do backup (pnputil)
echo  [3] Nao buscar drivers no Windows Update
echo  [4] Gerenciador de Dispositivos
echo  [5] DriverStore Explorer (se instalado)
echo  [6] Abrir pasta do backup de drivers
echo  [7] Pasta de downloads do Windows Update
echo  [8] Instalar DriverStore Explorer (winget)
echo  [9] My ASUS (Microsoft Store)
echo  [10] ScreenXpert (Microsoft Store)
echo  [11] Logi Options+ (winget)
echo  [12] Suporte AMD Ryzen 5 3500U (site oficial)
echo  [13] Suporte chipset AMD A320 (site oficial)
echo  [14] Suporte ASUS M515DA (site oficial)
echo  [0] Voltar
echo ==============================================
set "OP_SUB="
set /p "OP_SUB=Escolha uma opcao: "
if "!OP_SUB!"=="0" exit /b 0
if "!OP_SUB!"=="1" call :BackupDrivers & goto MenuDrivers
if "!OP_SUB!"=="2" call :RestaurarDrivers & goto MenuDrivers
if "!OP_SUB!"=="3" call :DesativarBuscaDriverWU & goto MenuDrivers
if "!OP_SUB!"=="4" call :AbrirDevMgr & goto MenuDrivers
if "!OP_SUB!"=="5" call :DriverStoreExplorer & goto MenuDrivers
if "!OP_SUB!"=="6" call :AbrirPastaDrivers & goto MenuDrivers
if "!OP_SUB!"=="7" start "" "%SYSTEMROOT%\SoftwareDistribution\Download" & goto MenuDrivers
if "!OP_SUB!"=="8" call :InstalarDriverStoreWinget & goto MenuDrivers
if "!OP_SUB!"=="9" start "" "ms-windows-store://pdp/?productid=9NBLGGH4TLCW" & goto MenuDrivers
if "!OP_SUB!"=="10" start "" "ms-windows-store://pdp/?productid=9NBLGGH4R315" & goto MenuDrivers
if "!OP_SUB!"=="11" call :InstalarLogiWinget & goto MenuDrivers
if "!OP_SUB!"=="12" start "" "https://www.amd.com/pt/support/downloads/drivers.html/processors/ryzen/ryzen-3000-series/amd-ryzen-5-3500u.html" & goto MenuDrivers
if "!OP_SUB!"=="13" start "" "https://www.amd.com/pt/support/downloads/drivers.html/chipsets/am4/a320.html" & goto MenuDrivers
if "!OP_SUB!"=="14" start "" "https://www.asus.com/br/supportonly/m515da/helpdesk_download/" & goto MenuDrivers
goto MenuDrivers

:: ----------------------------------------------------------------------------
:: Backup: exporta todos os drivers de terceiros para CleanToolsData\Drivers.
:: ----------------------------------------------------------------------------
:BackupDrivers
cls
echo --- Backup de drivers ---
call :Log "Inicio: backup drivers"
DISM /Online /Export-Driver /Destination:"%DRIVER_DIR%"
set "RC=%ERRORLEVEL%"
if "%RC%"=="0" echo Backup concluido em "%DRIVER_DIR%".
if not "%RC%"=="0" echo Falha no backup (codigo %RC%).
call :Log "Fim: backup drivers (codigo %RC%)"
call :Aguardar
exit /b 0

:: ----------------------------------------------------------------------------
:: Restauracao: reinstala os .inf do backup (util apos reinstalacao limpa).
:: ----------------------------------------------------------------------------
:RestaurarDrivers
cls
echo Pasta de origem: "%DRIVER_DIR%"
call :Confirmar "Restaurar drivers dessa pasta?"
if errorlevel 1 exit /b 0
call :Log "Inicio: restaurar drivers"
pnputil /scan-devices
pnputil /add-driver "%DRIVER_DIR%\*.inf" /subdirs /install
set "RC=%ERRORLEVEL%"
echo Restauracao concluida (codigo %RC%).
call :Log "Fim: restaurar drivers (codigo %RC%)"
call :Aguardar
exit /b 0

:: ----------------------------------------------------------------------------
:: Impede apenas a BUSCA de drivers no WU. NAO bloqueia o Windows Update
:: inteiro (nada de DisableWindowsUpdateAccess/NoAutoUpdate aqui).
:: ----------------------------------------------------------------------------
:DesativarBuscaDriverWU
cls
call :Log "Inicio: desativar busca de drivers no WU"
call :RegDWORD "HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\DriverSearching" "SearchOrderConfig" 0
echo O Windows nao buscara mais drivers no Windows Update.
echo (Para reverter: SearchOrderConfig = 2, via regedit/avancado.)
call :Log "Fim: desativar busca de drivers no WU"
call :Aguardar
exit /b 0

:AbrirDevMgr
start devmgmt.msc
exit /b 0

:: ----------------------------------------------------------------------------
:: DriverStore Explorer: procura nas pastas usuais; se nao achar, oferece
:: instalar a versao do winget em vez de assumir um caminho fixo.
:: ----------------------------------------------------------------------------
:DriverStoreExplorer
if exist "%TOOL_DIR%\DriverStoreExplorer.exe" goto AbrirDSE
if exist "%~dp0DriverStoreExplorer.exe" start "" "%~dp0DriverStoreExplorer.exe"
if exist "%~dp0DriverStoreExplorer.exe" exit /b 0
if exist "C:\Tools\DriverStoreExplorer.exe" start "" "C:\Tools\DriverStoreExplorer.exe"
if exist "C:\Tools\DriverStoreExplorer.exe" exit /b 0
echo DriverStore Explorer nao encontrado nas pastas usuais.
call :Confirmar "Instalar via winget (Rufus.DriverStoreExplorer)?"
if errorlevel 1 exit /b 0
call :TemWinget
if "%TEM_OK%"=="0" echo winget nao encontrado. Instale o App Installer (opcao Atualizacoes).
if "%TEM_OK%"=="0" exit /b 0
winget install --id Rufus.DriverStoreExplorer -e --accept-package-agreements --accept-source-agreements
call :Aguardar
exit /b 0
:AbrirDSE
start "" "%TOOL_DIR%\DriverStoreExplorer.exe"
exit /b 0

:: Instalacao do DriverStore Explorer pela winget (com verificacao antes).
:InstalarDriverStoreWinget
cls
call :TemWinget
if "%TEM_OK%"=="0" echo winget nao encontrado. Instale pela opcao Atualizacoes.
if "%TEM_OK%"=="0" exit /b 0
call :Confirmar "Instalar DriverStore Explorer via winget?"
if errorlevel 1 exit /b 0
call :Log "Inicio: instalar DriverStore Explorer (winget)"
winget install --id Rufus.DriverStoreExplorer -e --accept-package-agreements --accept-source-agreements
call :Log "Fim: instalar DriverStore Explorer (winget)"
call :Aguardar
exit /b 0

:InstalarLogiWinget
cls
call :TemWinget
if "%TEM_OK%"=="0" echo winget nao encontrado. Instale pela opcao Atualizacoes.
if "%TEM_OK%"=="0" exit /b 0
call :Confirmar "Instalar Logi Options+ (Logitech) via winget?"
if errorlevel 1 exit /b 0
call :Log "Inicio: instalar Logi Options+ (winget)"
winget install --id Logitech.LogiOptionsPlus -e --accept-package-agreements --accept-source-agreements
call :Log "Fim: instalar Logi Options+ (winget)"
call :Aguardar
exit /b 0

:AbrirPastaDrivers
start "" "%DRIVER_DIR%"
exit /b 0

:: ============================================================================
::  5) ATUALIZACOES
:: ============================================================================
:MenuAtualizacoes
cls
echo ============== ATUALIZACOES DE PROGRAMAS ==============
echo  [1]  Windows Update: abrir tela (aviso de updates)
echo  [2]  winget: listar atualizacoes disponiveis
echo  [3]  winget: atualizar tudo
echo  [4]  chocolatey: listar desatualizados
echo  [5]  chocolatey: atualizar tudo
echo  [6]  Atualizar tudo (winget + chocolatey)
echo  [7]  Atualizar WSL2
echo  [8]  Instalar/verificar Chocolatey
echo  [9]  Instalar/verificar winget (App Installer)
echo  [0]  Voltar
echo =======================================================
set "OP_SUB="
set /p "OP_SUB=Escolha uma opcao: "
if "!OP_SUB!"=="0" exit /b 0
if "!OP_SUB!"=="1" call :ConfigWindowsUpdate & goto MenuAtualizacoes
if "!OP_SUB!"=="2" call :WingetListar & goto MenuAtualizacoes
if "!OP_SUB!"=="3" call :WingetAtualizarTudo & goto MenuAtualizacoes
if "!OP_SUB!"=="4" call :ChocoListar & goto MenuAtualizacoes
if "!OP_SUB!"=="5" call :ChocoAtualizarTudo & goto MenuAtualizacoes
if "!OP_SUB!"=="6" call :AtualizarTudoProgramas & goto MenuAtualizacoes
if "!OP_SUB!"=="7" call :AtualizarWSL & goto MenuAtualizacoes
if "!OP_SUB!"=="8" call :InstalarChocolatey & goto MenuAtualizacoes
if "!OP_SUB!"=="9" call :InstalarWinget & goto MenuAtualizacoes
goto MenuAtualizacoes

:: ----------------------------------------------------------------------------
:: Windows Update: NAO fixamos nenhuma build (travar a build deixa o PC
:: sem correcoes de seguranca). Aqui so abrimos a tela oficial.
:: ----------------------------------------------------------------------------
:ConfigWindowsUpdate
cls
echo Abrindo as configuracoes do Windows Update...
call :Log "Abrir tela do Windows Update"
start ms-settings:windowsupdate
call :Aguardar
exit /b 0

:: Cada rotina abaixo verifica a ferramenta antes de rodar (where).

:WingetListar
cls
call :TemWinget
if "%TEM_OK%"=="0" echo winget nao encontrado. Use a opcao 9 para instalar.
if "%TEM_OK%"=="0" goto FimWingetListar
call :Log "Inicio: winget upgrade (listar)"
winget upgrade
call :Log "Fim: winget upgrade (listar)"
:FimWingetListar
call :Aguardar
exit /b 0

:WingetAtualizarTudo
cls
call :TemWinget
if "%TEM_OK%"=="0" echo winget nao encontrado. Use a opcao 9 para instalar.
if "%TEM_OK%"=="0" goto FimWingetTudo
call :Log "Inicio: winget upgrade --all"
winget upgrade --all --accept-package-agreements --accept-source-agreements
set "RC=%ERRORLEVEL%"
echo winget concluido (codigo %RC%).
call :Log "Fim: winget upgrade --all (codigo %RC%)"
:FimWingetTudo
call :Aguardar
exit /b 0

:ChocoListar
cls
call :TemChoco
if "%TEM_OK%"=="0" echo chocolatey nao encontrado. Use a opcao 8 para instalar.
if "%TEM_OK%"=="0" goto FimChocoListar
call :Log "Inicio: choco outdated"
choco outdated
call :Log "Fim: choco outdated"
:FimChocoListar
call :Aguardar
exit /b 0

:ChocoAtualizarTudo
cls
call :TemChoco
if "%TEM_OK%"=="0" echo chocolatey nao encontrado. Use a opcao 8 para instalar.
if "%TEM_OK%"=="0" goto FimChocoTudo
call :Log "Inicio: choco upgrade all"
choco upgrade all -y
set "RC=%ERRORLEVEL%"
echo chocolatey concluido (codigo %RC%).
call :Log "Fim: choco upgrade all (codigo %RC%)"
:FimChocoTudo
call :Aguardar
exit /b 0

:: Reaproveita as duas rotinas acima (sem pausas intermediarias).
:AtualizarTudoProgramas
cls
echo --- Atualizando programas (winget + chocolatey) ---
call :Log "Inicio: atualizar todos os programas"
set "PAUSA_UPD=%PAUSA%"
set "PAUSA=0"
call :WingetAtualizarTudo
call :ChocoAtualizarTudo
set "PAUSA=%PAUSA_UPD%"
echo Atualizacao em lote concluida.
call :Log "Fim: atualizar todos os programas"
call :Aguardar
exit /b 0

:AtualizarWSL
cls
where wsl >nul 2>&1
if errorlevel 1 (
    echo WSL nao encontrado neste sistema.
    goto FimWSL
)
call :Log "Inicio: wsl --update"
wsl --update
call :Log "Fim: wsl --update"
:FimWSL
call :Aguardar
exit /b 0

:: ----------------------------------------------------------------------------
:: Instalacao do Chocolatey pelo instalador oficial (script da comunidade).
:: ----------------------------------------------------------------------------
:InstalarChocolatey
cls
call :TemChoco
if "%TEM_OK%"=="1" echo Chocolatey ja esta instalado.
if "%TEM_OK%"=="1" goto FimChocoInstalar
call :Confirmar "Instalar o Chocolatey agora?"
if errorlevel 1 goto FimChocoInstalar
call :Log "Inicio: instalar chocolatey"
powershell -NoProfile -ExecutionPolicy Bypass -Command "[System.Net.ServicePointManager]::SecurityProtocol = [System.Net.ServicePointManager]::SecurityProtocol -bor 3072; iex ((New-Object System.Net.WebClient).DownloadString('https://community.chocolatey.org/install.ps1'))"
call :Log "Fim: instalar chocolatey"
echo Chocolatey instalado. Feche e reabra o terminal para valer.
:FimChocoInstalar
call :Aguardar
exit /b 0

:: ----------------------------------------------------------------------------
:: Winget vem com o "App Installer" da Microsoft Store; se nao vier, so
:: abrimos a pagina oficial (nada de baixar .appxbundle solto na pasta).
:: ----------------------------------------------------------------------------
:InstalarWinget
cls
call :TemWinget
if "%TEM_OK%"=="1" echo winget ja esta disponivel.
if "%TEM_OK%"=="1" goto FimWingetInstalar
call :Log "Abrir pagina oficial do winget/App Installer"
echo Abrindo a pagina oficial do App Installer (winget)...
start "" "https://aka.ms/getwinget"
:FimWingetInstalar
call :Aguardar
exit /b 0

:: ============================================================================
::  6) FERRAMENTAS AVANCADAS
:: ============================================================================
:MenuFerramentas
cls
echo ================ FERRAMENTAS AVANCADAS =================
echo  [1]  Process Explorer (Sysinternals, se presente)
echo  [2]  Editor do Registro (regedit)
echo  [3]  Gerenciador de Dispositivos
echo  [4]  Visualizador de Eventos
echo  [5]  Limpar cache DNS
echo  [6]  Monitor de Recursos (resmon)
echo  [7]  Uso de CPU/RAM (PowerShell CIM)
echo  [8]  Gerenciador de Tarefas
echo  [9]  Prompt de Comando (admin)
echo  [10] PowerShell (admin)
echo  [11] Windows Terminal (admin)
echo  [12] Gerenciador de Discos
echo  [13] Informacoes do sistema (msinfo32)
echo  [14] Configuracao do Sistema (msconfig)
echo  [15] Servicos (services.msc)
echo  [16] Conexoes de rede (ncpa.cpl)
echo  [17] Chrome Flags (recursos experimentais)
echo  [18] Reiniciar / Desligar / Cancelar desligamento
echo  [19] Diagnostico de rede (assistente)
echo  [20] Firewall do Windows (regras avancadas)
echo  [21] Agendador de Tarefas
echo  [22] Bluetooth (dispositivos)
echo  [23] CCleaner (se instalado)
echo  [24] Diagnostico de memoria (mdsched)
echo  [25] Manutencao Tecnica Avancada (PowerShell)
echo  [0]  Voltar
echo ========================================================
set "OP_SUB="
set /p "OP_SUB=Escolha uma opcao: "
if "!OP_SUB!"=="0" exit /b 0
if "!OP_SUB!"=="1" call :AbrirProcessExplorer & goto MenuFerramentas
if "!OP_SUB!"=="2" start "" regedit.exe & goto MenuFerramentas
if "!OP_SUB!"=="3" start "" devmgmt.msc & goto MenuFerramentas
if "!OP_SUB!"=="4" start "" eventvwr.msc & goto MenuFerramentas
if "!OP_SUB!"=="5" call :FlushDNS & goto MenuFerramentas
if "!OP_SUB!"=="6" start "" resmon.exe & goto MenuFerramentas
if "!OP_SUB!"=="7" call :UsoRecursos & goto MenuFerramentas
if "!OP_SUB!"=="8" start "" taskmgr.exe & goto MenuFerramentas
if "!OP_SUB!"=="9" call :AbrirCmdAdmin & goto MenuFerramentas
if "!OP_SUB!"=="10" call :AbrirPsAdmin & goto MenuFerramentas
if "!OP_SUB!"=="11" call :AbrirWtAdmin & goto MenuFerramentas
if "!OP_SUB!"=="12" start "" diskmgmt.msc & goto MenuFerramentas
if "!OP_SUB!"=="13" start "" msinfo32.exe & goto MenuFerramentas
if "!OP_SUB!"=="14" start "" msconfig.exe & goto MenuFerramentas
if "!OP_SUB!"=="15" start "" services.msc & goto MenuFerramentas
if "!OP_SUB!"=="16" start "" ncpa.cpl & goto MenuFerramentas
if "!OP_SUB!"=="17" call :MenuChromeFlags & goto MenuFerramentas
if "!OP_SUB!"=="18" call :MenuEnergia & goto MenuFerramentas
if "!OP_SUB!"=="19" call :DiagnosticoRede & goto MenuFerramentas
if "!OP_SUB!"=="20" call :AbrirFirewall & goto MenuFerramentas
if "!OP_SUB!"=="21" start "" taskschd.msc & goto MenuFerramentas
if "!OP_SUB!"=="22" start "" bthprops.cpl & goto MenuFerramentas
if "!OP_SUB!"=="23" call :AbrirCCleaner & goto MenuFerramentas
if "!OP_SUB!"=="24" start "" mdsched.exe & goto MenuFerramentas
if "!OP_SUB!"=="25" call :MenuManutencaoTecnica & goto MenuFerramentas
goto MenuFerramentas

:: ----------------------------------------------------------------------------
:: Process Explorer: procura ao lado do script e em CleanToolsData\Ferramentas;
:: nao achando, mostra a pagina oficial (o binario nao vem embutido).
:: ----------------------------------------------------------------------------
:AbrirProcessExplorer
if exist "%~dp0procexp.exe" start "" "%~dp0procexp.exe"
if exist "%~dp0procexp.exe" exit /b 0
if exist "%TOOL_DIR%\procexp.exe" start "" "%TOOL_DIR%\procexp.exe"
if exist "%TOOL_DIR%\procexp.exe" exit /b 0
echo Process Explorer nao encontrado. Abrindo a pagina oficial...
start "" "https://learn.microsoft.com/sysinternals/downloads/process-explorer"
call :Aguardar
exit /b 0

:: Limpa o cache DNS local.
:FlushDNS
cls
echo --- Limpando cache DNS ---
call :Log "Inicio: flushdns"
ipconfig /flushdns
set "RC=%ERRORLEVEL%"
if "%RC%"=="0" echo Cache DNS limpo.
if not "%RC%"=="0" echo Falha ao limpar (codigo %RC%).
call :Log "Fim: flushdns (codigo %RC%)"
call :Aguardar
exit /b 0

:: ----------------------------------------------------------------------------
:: Uso de CPU/RAM/processos via CIM (substitui o "wmic" removido do Windows).
:: ----------------------------------------------------------------------------
:UsoRecursos
cls
echo --- Uso de CPU e memoria ---
call :Log "Inicio: uso de recursos"
powershell -NoProfile -Command "Get-CimInstance Win32_Processor | Select-Object Name,LoadPercentage | Format-List"
powershell -NoProfile -Command "Get-CimInstance Win32_OperatingSystem | Select-Object @{N='RAMtotalMB';E={[math]::Round($_.TotalVisibleMemorySize/1024)}},@{N='RAMlivreMB';E={[math]::Round($_.FreePhysicalMemory/1024)}} | Format-List"
powershell -NoProfile -Command "Get-PSDrive -Name C | Select-Object @{N='DiscoC_UsadoGB';E={[math]::Round($_.Used/1GB,1)}},@{N='DiscoC_LivreGB';E={[math]::Round($_.Free/1GB,1)}} | Format-List"
echo --- Processos (top, por memoria) ---
powershell -NoProfile -Command "Get-Process | Sort-Object WS -Descending | Select-Object -First 15 ProcessName,@{N='RAM_MB';E={[math]::Round($_.WS/1MB)}} | Format-Table -AutoSize"
echo --- Processos (top, por CPU) ---
powershell -NoProfile -Command "Get-Process | Sort-Object CPU -Descending | Select-Object -First 10 ProcessName,CPU | Format-Table -AutoSize"
:: Listas completas em arquivo (processos e servicos).
tasklist /FO LIST > "%LOG_DIR%\processos.txt"
sc query state= all > "%LOG_DIR%\servicos.txt"
echo Listas salvas em "%LOG_DIR%\processos.txt" e "%LOG_DIR%\servicos.txt"
call :Log "Fim: uso de recursos"
call :Aguardar
exit /b 0

:: Como o script ja roda elevado, basta abrir os shells (sem novo UAC).
:AbrirCmdAdmin
start cmd.exe
exit /b 0

:AbrirPsAdmin
start powershell.exe -NoProfile
exit /b 0

:AbrirWtAdmin
where wt >nul 2>&1
if errorlevel 1 (
    echo Windows Terminal nao encontrado. Instale pela Microsoft Store.
    call :Aguardar
    exit /b 0
)
start wt.exe
exit /b 0

:: ----------------------------------------------------------------------------
:: Diagnostico de rede pelo assistente legado (msdt). Em builds novas do
:: Windows 11 ele pode nao existir mais; nesse caso o reset de rede do
:: menu Reparo (opcao 17) e o caminho suportado.
:: ----------------------------------------------------------------------------
:DiagnosticoRede
cls
echo --- Diagnostico de rede ---
call :Log "Inicio: diagnostico de rede (msdt)"
start msdt.exe /id NetworkDiagnosticsNetworkAdapter
echo Se o assistente nao abrir, use Reparo -^> Rede (reset TCP/IP + DNS).
call :Aguardar
exit /b 0

:AbrirFirewall
start wf.msc
start ms-settings:network
exit /b 0

:AbrirCCleaner
if exist "%ProgramFiles%\CCleaner\CCleaner.exe" start "" "%ProgramFiles%\CCleaner\CCleaner.exe"
if exist "%ProgramFiles%\CCleaner\CCleaner.exe" exit /b 0
echo CCleaner nao encontrado em "%ProgramFiles%\CCleaner".
call :Aguardar
exit /b 0

:: ----------------------------------------------------------------------------
:: Chrome Flags: abre o Chrome com um recurso experimental por vez.
:: (Flags mudam entre versoes; se nao fizer efeito, o Chrome as removeu.)
:: ----------------------------------------------------------------------------
:MenuChromeFlags
cls
echo ============ CHROME FLAGS ============
echo  [1] Smooth Scrolling
echo  [2] GPU Rasterization
echo  [3] Zero-Copy Rasterizer
echo  [4] Overlay Scrollbar
echo  [5] Tab Audio Muting
echo  [6] Parallel Downloading
echo  [7] QUIC
echo  [0] Voltar
echo ======================================
set "OP_L3="
set /p "OP_L3=Escolha uma opcao: "
if "!OP_L3!"=="0" exit /b 0
if "!OP_L3!"=="1" start "" chrome.exe --enable-features=SmoothScrolling & goto MenuChromeFlags
if "!OP_L3!"=="2" start "" chrome.exe --enable-features=GPURasterization & goto MenuChromeFlags
if "!OP_L3!"=="3" start "" chrome.exe --enable-features=ZeroCopyRasterizer & goto MenuChromeFlags
if "!OP_L3!"=="4" start "" chrome.exe --enable-features=OverlayScrollbar & goto MenuChromeFlags
if "!OP_L3!"=="5" start "" chrome.exe --enable-features=TabAudioMuting & goto MenuChromeFlags
if "!OP_L3!"=="6" start "" chrome.exe --enable-features=ParallelDownloading & goto MenuChromeFlags
if "!OP_L3!"=="7" start "" chrome.exe --enable-quic & goto MenuChromeFlags
goto MenuChromeFlags

:: ----------------------------------------------------------------------------
:: Energia do PC: desligar/reiniciar exigem digitar CONFIRMAR; ha tambem o
:: cancelamento de um desligamento agendado (shutdown /a).
:: ----------------------------------------------------------------------------
:MenuEnergia
cls
echo ============ ENERGIA DO COMPUTADOR ============
echo  [1] Reiniciar agora (5s de tolerancia)
echo  [2] Desligar agora (5s de tolerancia)
echo  [3] Cancelar desligamento agendado
echo  [0] Voltar
echo ================================================
set "OP_L3="
set /p "OP_L3=Escolha uma opcao: "
if "!OP_L3!"=="0" exit /b 0
if "!OP_L3!"=="1" call :ReiniciarPC & goto MenuEnergia
if "!OP_L3!"=="2" call :DesligarPC & goto MenuEnergia
if "!OP_L3!"=="3" shutdown /a & goto MenuEnergia
goto MenuEnergia

:ReiniciarPC
call :ConfirmarTexto "REINICIAR o computador agora?"
if errorlevel 1 exit /b 0
call :Log "Reiniciar solicitado pelo usuario"
shutdown /r /t 5 /c "CleanTools Plus: reiniciando"
exit /b 0

:DesligarPC
call :ConfirmarTexto "DESLIGAR o computador agora?"
if errorlevel 1 exit /b 0
call :Log "Desligar solicitado pelo usuario"
shutdown /s /t 5 /c "CleanTools Plus: desligando"
exit /b 0

:: ============================================================================
::  7) INSTALACAO DE PROGRAMAS
::  Lista unica de 21 programas, instalavel por winget ou
::  chocolatey, individualmente ou em lote. So IDs oficiais dos repositorios.
:: ============================================================================
:MenuInstalacao
cls
echo ================ INSTALACAO DE PROGRAMAS =================
echo  [1]  Instalar UM programa via winget
echo  [2]  Instalar UM programa via chocolatey
echo  [3]  Instalar TODOS via winget (lote)
echo  [4]  Instalar TODOS via chocolatey (lote)
echo  [5]  Paginas oficiais de download (sysinternals, OBS, VirtualBox...)
echo  [0]  Voltar
echo ==========================================================
set "OP_SUB="
set /p "OP_SUB=Escolha uma opcao: "
if "!OP_SUB!"=="0" exit /b 0
if "!OP_SUB!"=="1" call :InstalarUmWinget & goto MenuInstalacao
if "!OP_SUB!"=="2" call :InstalarUmChoco & goto MenuInstalacao
if "!OP_SUB!"=="3" call :InstalarTodosWinget & goto MenuInstalacao
if "!OP_SUB!"=="4" call :InstalarTodosChoco & goto MenuInstalacao
if "!OP_SUB!"=="5" call :LinksOficiais & goto MenuInstalacao
goto MenuInstalacao

:: Lista exibida antes de pedir o numero (mesma ordem das rotinas PorNumero).
:MostrarListaProgramas
echo  1  Google Chrome
echo  2  AnyDesk
echo  3  TeamViewer
echo  4  Bitwarden
echo  5  Foxit Reader
echo  6  GIMP
echo  7  Notepad++
echo  8  VS Code
echo  9  GitHub Desktop
echo  10 VLC
echo  11 Spotify
echo  12 7-Zip
echo  13 K-Lite Codec Pack Mega
echo  14 Java Runtime (JRE)
echo  15 Git
echo  16 WSL (Ubuntu/Kali Linux)
echo  17 PowerShell 7
echo  18 OnlyOffice
echo  19 OBS Studio
echo  20 PeaZip
echo  21 Angry IP Scanner
exit /b 0

:InstalarUmWinget
cls
call :TemWinget
if "%TEM_OK%"=="0" echo winget nao encontrado. Instale pela opcao Atualizacoes ^> 9.
if "%TEM_OK%"=="0" goto FimInstalarUmWinget
echo --- Instalar via winget ---
call :MostrarListaProgramas
:: Variavel NUM (nao OP!): reutilizar OP aqui faria o menu pai, logo apos
:: esta chamada, interpretar o numero do programa como outra opcao de menu.
set "NUM="
set /p "NUM=Numero do programa (0 cancela): "
if "!NUM!"=="0" exit /b 0
if "!NUM!"=="" exit /b 0
call :Log "Inicio: winget install #!NUM!"
call :InstalarWingetPorNumero "!NUM!"
call :Log "Fim: winget install #!NUM!"
:FimInstalarUmWinget
call :Aguardar
exit /b 0

:InstalarUmChoco
cls
call :TemChoco
if "%TEM_OK%"=="0" echo chocolatey nao encontrado. Instale pela opcao Atualizacoes ^> 8.
if "%TEM_OK%"=="0" goto FimInstalarUmChoco
echo --- Instalar via chocolatey ---
call :MostrarListaProgramas
:: Variavel NUM pelo mesmo motivo explicado em :InstalarUmWinget.
set "NUM="
set /p "NUM=Numero do programa (0 cancela): "
if "!NUM!"=="0" exit /b 0
if "!NUM!"=="" exit /b 0
call :Log "Inicio: choco install #!NUM!"
call :InstalarChocoPorNumero "!NUM!"
call :Log "Fim: choco install #!NUM!"
:FimInstalarUmChoco
call :Aguardar
exit /b 0

:: IDs do winget na ordem da lista acima. Flags de aceite evitam travas.
:InstalarWingetPorNumero
if "%~1"=="1"  winget install --id Google.Chrome -e --accept-package-agreements --accept-source-agreements
if "%~1"=="2"  winget install --id AnyDeskSoftwareGmbH.AnyDesk -e --accept-package-agreements --accept-source-agreements
if "%~1"=="3"  winget install --id TeamViewer.TeamViewer -e --accept-package-agreements --accept-source-agreements
if "%~1"=="4"  winget install --id Bitwarden.Bitwarden -e --accept-package-agreements --accept-source-agreements
if "%~1"=="5"  winget install --id Foxit.FoxitReader -e --accept-package-agreements --accept-source-agreements
if "%~1"=="6"  winget install --id GIMP.GIMP -e --accept-package-agreements --accept-source-agreements
if "%~1"=="7"  winget install --id Notepad++.Notepad++ -e --accept-package-agreements --accept-source-agreements
if "%~1"=="8"  winget install --id Microsoft.VisualStudioCode -e --accept-package-agreements --accept-source-agreements
if "%~1"=="9"  winget install --id GitHub.GitHubDesktop -e --accept-package-agreements --accept-source-agreements
if "%~1"=="10" winget install --id VideoLAN.VLC -e --accept-package-agreements --accept-source-agreements
if "%~1"=="11" winget install --id Spotify.Spotify -e --accept-package-agreements --accept-source-agreements
if "%~1"=="12" winget install --id 7zip.7zip -e --accept-package-agreements --accept-source-agreements
if "%~1"=="13" winget install --id CodecGuide.K-LiteCodecPack.Mega -e --accept-package-agreements --accept-source-agreements
if "%~1"=="14" winget install --id Oracle.JavaRuntimeEnvironment -e --accept-package-agreements --accept-source-agreements
if "%~1"=="15" winget install --id Git.Git -e --accept-package-agreements --accept-source-agreements
if "%~1"=="16" winget install --id Microsoft.WSL -e --accept-package-agreements --accept-source-agreements
if "%~1"=="17" winget install --id Microsoft.PowerShell -e --accept-package-agreements --accept-source-agreements
if "%~1"=="18" winget install --id ONLYOFFICE.DesktopEditors -e --accept-package-agreements --accept-source-agreements
if "%~1"=="19" winget install --id OBSProject.OBSStudio -e --accept-package-agreements --accept-source-agreements
if "%~1"=="20" winget install --id Giorgiotani.Peazip -e --accept-package-agreements --accept-source-agreements
if "%~1"=="21" winget install --id angryziber.AngryIPScanner -e --accept-package-agreements --accept-source-agreements
exit /b 0

:: IDs do chocolatey na mesma ordem.
:InstalarChocoPorNumero
if "%~1"=="1"  choco install googlechrome -y
if "%~1"=="2"  choco install anydesk -y
if "%~1"=="3"  choco install teamviewer -y
if "%~1"=="4"  choco install bitwarden -y
if "%~1"=="5"  choco install foxitreader -y
if "%~1"=="6"  choco install gimp -y
if "%~1"=="7"  choco install notepadplusplus -y
if "%~1"=="8"  choco install vscode -y
if "%~1"=="9"  choco install github-desktop -y
if "%~1"=="10" choco install vlc -y
if "%~1"=="11" choco install spotify -y
if "%~1"=="12" choco install 7zip -y
if "%~1"=="13" choco install k-litecodecpackmega -y
if "%~1"=="14" choco install jre8 -y
if "%~1"=="15" choco install git -y
if "%~1"=="16" choco install wsl -y
if "%~1"=="17" choco install powershell -y
if "%~1"=="18" choco install onlyoffice -y
if "%~1"=="19" choco install obs-studio -y
if "%~1"=="20" choco install peazip -y
if "%~1"=="21" choco install angryip -y
exit /b 0

:: Lotes: repetem a rotina PorNumero de 1 a 14 (nada de lista duplicada).
:InstalarTodosWinget
cls
call :TemWinget
if "%TEM_OK%"=="0" echo winget nao encontrado.
if "%TEM_OK%"=="0" goto FimTodosWinget
call :Confirmar "Instalar os 21 programas via winget?"
if errorlevel 1 exit /b 0
call :Log "Inicio: winget lote"
for %%N in (1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20 21) do call :InstalarWingetPorNumero %%N
echo Lote winget concluido.
call :Log "Fim: winget lote"
:FimTodosWinget
call :Aguardar
exit /b 0

:InstalarTodosChoco
cls
call :TemChoco
if "%TEM_OK%"=="0" echo chocolatey nao encontrado.
if "%TEM_OK%"=="0" goto FimTodosChoco
call :Confirmar "Instalar os 21 programas via chocolatey?"
if errorlevel 1 exit /b 0
call :Log "Inicio: choco lote"
for %%N in (1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20 21) do call :InstalarChocoPorNumero %%N
echo Lote chocolatey concluido.
call :Log "Fim: choco lote"
:FimTodosChoco
call :Aguardar
exit /b 0

:: ----------------------------------------------------------------------------
:: Paginas oficiais/GitHub dos projetos. Ficaram de fora de proposito:
:: os 3 links do terabox (Office 2024, "ativador" e Winrar+ativador -
:: hospedador anonimo, risco alto de malware) e ferramentas que desligam
:: protecoes (Windows Update Blocker, Defender Control da Sordum).
:: ----------------------------------------------------------------------------
:LinksOficiais
cls
echo ============ PAGINAS OFICIAIS DE DOWNLOAD ============
echo  [1]  Sysinternals (Process Explorer / RAMMap)
echo  [2]  OBS Studio
echo  [3]  VirtualBox
echo  [4]  Android Platform-Tools (ADB/Fastboot)
echo  [5]  Bulk Crap Uninstaller (GitHub)
echo  [6]  DaVinci Resolve (Blackmagic)
echo  [7]  Visual C++ Redistributable (Microsoft)
echo  [8]  Free Download Manager
echo  [9]  RustDesk (acesso remoto)
echo  [10] WinUtil (ChrisTitusTech - GitHub)
echo  [11] CrapFixer (GitHub)
echo  [12] ADB App Control
echo  [13] Windows Memory Cleaner (GitHub)
echo  [14] DriverStore Explorer (GitHub)
echo  [15] OCCT (teste de estabilidade)
echo  [16] RyTuneX (GitHub)
echo  [17] Visual C++ All-in-One (TechPowerUp)
echo  [18] CleanTools Plus (GitHub deste projeto)
echo  [0]  Voltar
echo ======================================================
set "OP_L3="
set /p "OP_L3=Escolha uma opcao: "
if "!OP_L3!"=="0" exit /b 0
if "!OP_L3!"=="1" start "" "https://learn.microsoft.com/sysinternals/downloads/process-explorer" & goto LinksOficiais
if "!OP_L3!"=="2" start "" "https://obsproject.com/download" & goto LinksOficiais
if "!OP_L3!"=="3" start "" "https://www.virtualbox.org/wiki/Downloads" & goto LinksOficiais
if "!OP_L3!"=="4" start "" "https://developer.android.com/tools/releases/platform-tools" & goto LinksOficiais
if "!OP_L3!"=="5" start "" "https://github.com/Klocman/Bulk-Crap-Uninstaller/releases" & goto LinksOficiais
if "!OP_L3!"=="6" start "" "https://www.blackmagicdesign.com/products/davinciresolve" & goto LinksOficiais
if "!OP_L3!"=="7" start "" "https://learn.microsoft.com/cpp/windows/latest-supported-vc-redist" & goto LinksOficiais
if "!OP_L3!"=="8" start "" "https://www.freedownloadmanager.org/pt/download.htm" & goto LinksOficiais
if "!OP_L3!"=="9" start "" "https://rustdesk.com/pt/" & goto LinksOficiais
if "!OP_L3!"=="10" start "" "https://github.com/ChrisTitusTech/winutil" & goto LinksOficiais
if "!OP_L3!"=="11" start "" "https://github.com/builtbybel/CrapFixer" & goto LinksOficiais
if "!OP_L3!"=="12" start "" "https://adbappcontrol.com/en/" & goto LinksOficiais
if "!OP_L3!"=="13" start "" "https://github.com/IgorMundstein/WinMemoryCleaner" & goto LinksOficiais
if "!OP_L3!"=="14" start "" "https://github.com/lostindark/DriverStoreExplorer" & goto LinksOficiais
if "!OP_L3!"=="15" start "" "https://www.ocbase.com/download" & goto LinksOficiais
if "!OP_L3!"=="16" start "" "https://github.com/rayenghanmi/RyTuneX" & goto LinksOficiais
if "!OP_L3!"=="17" start "" "https://www.techpowerup.com/download/visual-c-redistributable-runtime-package-all-in-one/" & goto LinksOficiais
if "!OP_L3!"=="18" start "" "https://github.com/braulioreis27/CleanTools-Plus" & goto LinksOficiais
goto LinksOficiais

:: ============================================================================
::  8) INFORMACOES DO SISTEMA
:: ============================================================================
:InfoSistema
cls
echo --- Informacoes do sistema ---
call :Log "Inicio: info sistema"
echo Computador: %COMPUTERNAME%   Usuario: %USERNAME%
echo Data/hora : %date% %time%

:: Sistema operacional e hardware via CIM (sem wmic).
powershell -NoProfile -Command "Get-CimInstance Win32_OperatingSystem | Select-Object Caption,Version,BuildNumber,OSArchitecture | Format-List"
powershell -NoProfile -Command "Get-CimInstance Win32_ComputerSystem | Select-Object Manufacturer,Model,@{N='RAMtotalGB';E={[math]::Round($_.TotalPhysicalMemory/1GB,1)}} | Format-List"
powershell -NoProfile -Command "Get-CimInstance Win32_Processor | Select-Object Name | Format-List"

:: Resumo completo padrao do Windows em seguida (sem filtrar por texto:
:: os rotulos do systeminfo mudam com o idioma do Windows).
echo --- systeminfo completo ---
systeminfo

call :Log "Fim: info sistema"
call :Aguardar
exit /b 0

:: ============================================================================
::  9) MODO COMPLETO + SOBRE
:: ============================================================================
:: Sequencia automatizada: limpeza completa, reparo sequencial, backup de
:: drivers e atualizacao de programas - tudo registrado no mesmo log.
:ModoCompleto
cls
call :Confirmar "MODO COMPLETO: limpeza, DISM+SFC, backup de drivers e updates. Pode demorar muito. Continuar?"
if errorlevel 1 exit /b 0
call :Log "=== INICIO MODO COMPLETO ==="
set "PAUSA_COMPLETO=%PAUSA%"
set "PAUSA=0"
call :LimpezaCompleta
call :LimpezaAppsTerceiros
call :ReparoSequencial
call :BackupDrivers
call :AtualizarTudoProgramas
set "PAUSA=%PAUSA_COMPLETO%"
echo ==================================================
echo  MODO COMPLETO CONCLUIDO
echo  Recomenda-se reiniciar o computador.
echo  Log completo: "%LOG_FILE%"
echo ==================================================
call :Log "=== FIM MODO COMPLETO ==="
call :Aguardar
exit /b 0

:: ----------------------------------------------------------------------------
:: Sobre: autoria e descricao do script.
:: ----------------------------------------------------------------------------
:Sobre
cls
echo ==================================================
echo   CLEANTOOLS PLUS v%VERSION%
echo ==================================================
echo  Script unico de manutencao do Windows 10/11.
echo  Autor original: Braulio Reis (braulioreis27)
echo  Licenca do projeto original: MIT (verifique o repo)
echo.
echo  Manutencao completa em um unico arquivo:
echo   - limpeza e cache de aplicativos
echo   - reparo do sistema (SFC/DISM) e servicos
echo   - otimizacao de SSD, rede, energia e privacidade
echo   - backup/restauracao de drivers
echo   - atualizacoes e instalacao de programas
echo   - ferramentas avancadas e diagnostico
echo   - modulo tecnico PowerShell v1.1.0 embutido
echo.
echo  Caracteristicas:
echo   - menu de reparo sem labels quebradas
echo   - confirmacao antes de apagar/reiniciar/desligar
echo   - nada de apagar Downloads nem varrer todo o disco
echo   - log em CleanToolsData\Logs ao lado do script
echo   - sem "wmic" (usa PowerShell/CIM)
echo   - elevacao automatica como administrador
echo ==================================================
call :Aguardar
exit /b 0

:: ============================================================================
::  11) MANUTENCAO TECNICA AVANCADA (PowerShell embutido)
:: ----------------------------------------------------------------------------
::  Modulo tecnico v1.1.0 (3785 linhas) embutido em base64 ASCII.
::  Fluxo: menu -> :GravarManutencaoTecnica -> powershell -File.
::  Nenhum .ps1 externo e necessario; o arquivo e reconstruido em
::  CleanToolsData\Ferramentas a cada execucao.
:: ============================================================================
:MenuManutencaoTecnica
cls
echo ================= MANUTENCAO TECNICA AVANCADA =================
echo  Modulo tecnico v1.1.0 embutido neste .bat (sem arquivo externo).
echo  Reconstruido em: %TOOL_DIR%\manutencao-windows-tecnico.ps1
echo  [1] Executar modulo tecnico (regrava e abre o menu PowerShell)
echo  [2] Apenas regravar o .ps1 em CleanToolsData\Ferramentas
echo  [3] Abrir pasta Ferramentas
echo  [0] Voltar
echo ===============================================================
set "OP_TEC="
set /p "OP_TEC=Escolha uma opcao: "
if "!OP_TEC!"=="0" exit /b 0
if "!OP_TEC!"=="1" goto TecExecutar
if "!OP_TEC!"=="2" goto TecGravar
if "!OP_TEC!"=="3" goto TecPasta
goto MenuManutencaoTecnica

:TecExecutar
call :GravarManutencaoTecnica
if not "%TEC_OK%"=="1" goto TecFalha
call :Confirmar "Executar o modulo tecnico PowerShell? Ele pode exibir senhas Wi-Fi e criar conta de teste."
if errorlevel 1 goto MenuManutencaoTecnica
set "CLEANTOOLS_TEC_BASE=%DATA_DIR%\Tecnico"
set "CLEANTOOLS_TEC_SEM_CLEAR=1"
call :Log "Executando modulo tecnico PowerShell (v1.1.0)"
echo.
echo Logs do modulo: %CLEANTOOLS_TEC_BASE%\Logs
echo Use D no modulo para dry-run. Atencao: nem todo comando e simulado.
powershell -NoProfile -ExecutionPolicy Bypass -File "%TEC_SCRIPT%"
call :Aguardar
goto MenuManutencaoTecnica

:TecGravar
call :GravarManutencaoTecnica
if not "%TEC_OK%"=="1" goto TecFalha
echo Arquivo reconstruido: %TEC_SCRIPT%
call :Aguardar
goto MenuManutencaoTecnica

:TecPasta
start "" "%TOOL_DIR%"
goto MenuManutencaoTecnica

:TecFalha
echo Nao foi possivel reconstruir o modulo tecnico.
call :Aguardar
goto MenuManutencaoTecnica

:: ----------------------------------------------------------------------------
:: :GravarManutencaoTecnica - reconstrui e valida o SHA-256 do .ps1 embutido
:: ----------------------------------------------------------------------------
:GravarManutencaoTecnica
set "TEC_OK="
set "TEC_B64=%TOOL_DIR%\manutencao-windows-tecnico.b64"
set "TEC_SCRIPT=%TOOL_DIR%\manutencao-windows-tecnico.ps1"
if not exist "%TOOL_DIR%" mkdir "%TOOL_DIR%"
call :Log "Reconstruindo modulo tecnico a partir do payload embutido"
> "%TEC_B64%" echo(77u/PCMKLk5PTUUKICAgIFNjcmlwdCBkZSBtYW51dGVuw6fDo28gV2luZG93cyBwYXJhIHTDqWNu
>> "%TEC_B64%" echo(aWNvIGRlIGluZm9ybcOhdGljYQoKLlZFUlPDg08KICAgIDEuMS4wCgouQVVUT1IKICAgIFTDqWNu
>> "%TEC_B64%" echo(aWNvIGRlIEluZm9ybcOhdGljYSAtIE1hbnRlbmhhIGVzdGUgc2NyaXB0IGF0dWFsaXphZG8KCi5D
>> "%TEC_B64%" echo(T01QQVRJQklMSURBREUKICAgIFdpbmRvd3MgMTAgfCBXaW5kb3dzIDExCiAgICBQb3dlclNoZWxs
>> "%TEC_B64%" echo(IDUuMSBvdSBzdXBlcmlvcgogICAgUmVxdWVyIGV4ZWN1w6fDo28gY29tbyBBZG1pbmlzdHJhZG9y
>> "%TEC_B64%" echo(CgouREVTQ1JJw4fDg08KICAgIFNjcmlwdCBjb21wbGV0bywgbW9kdWxhciBlIHNlZ3VybyBwYXJh
>> "%TEC_B64%" echo(IG1hbnV0ZW7Dp8OjbyBwcmV2ZW50aXZhIGUgY29ycmV0aXZhCiAgICBkZSBjb21wdXRhZG9yZXMg
>> "%TEC_B64%" echo(V2luZG93cyAxMCBlIFdpbmRvd3MgMTEuIEluY2x1aSBkaWFnbsOzc3RpY28sIHJlcGFybywKICAg
>> "%TEC_B64%" echo(IGxpbXBlemEsIGF0dWFsaXphw6fDtWVzLCBiYWNrdXAsIHJlbGF0w7NyaW9zIGUgbXVpdG8gbWFp
>> "%TEC_B64%" echo(cy4KCi5BVklTTyBERSBSRVNQT05TQUJJTElEQURFCiAgICBFc3RlIHNjcmlwdCDDqSBmb3JuZWNp
>> "%TEC_B64%" echo(ZG8gY29tbyBmZXJyYW1lbnRhIGRlIGFwb2lvIGFvIHTDqWNuaWNvIGRlIGluZm9ybcOhdGljYS4K
>> "%TEC_B64%" echo(ICAgIE8gdXNvIMOpIGRlIHRvdGFsIHJlc3BvbnNhYmlsaWRhZGUgZG8gcHJvZmlzc2lvbmFsLiBT
>> "%TEC_B64%" echo(ZW1wcmUgZmHDp2EgYmFja3VwCiAgICBlL291IHBvbnRvIGRlIHJlc3RhdXJhw6fDo28gYW50ZXMg
>> "%TEC_B64%" echo(ZGUgZXhlY3V0YXIgYcOnw7VlcyBjcsOtdGljYXMuCgouUkVDT01FTkRBw4fDg08KICAgIEFudGVz
>> "%TEC_B64%" echo(IGRlIGV4ZWN1dGFyIGHDp8O1ZXMgY3LDrXRpY2FzIChyZXBhcm8gZGUgc2lzdGVtYSwgYWx0ZXJh
>> "%TEC_B64%" echo(w6fDo28gZGUgcmVnaXN0cm8sCiAgICByZWluc3RhbGHDp8OjbyBkZSBjb21wb25lbnRlcyksIGNy
>> "%TEC_B64%" echo(aWUgdW0gcG9udG8gZGUgcmVzdGF1cmHDp8OjbyBvdSBiYWNrdXAKICAgIGNvbXBsZXRvIGRvIHNp
>> "%TEC_B64%" echo(c3RlbWEuCiM+CgojID09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09
>> "%TEC_B64%" echo(PT09PT09PT09PT09PT09PQojIFZBUknDgVZFSVMgR0xPQkFJUwojID09PT09PT09PT09PT09PT09
>> "%TEC_B64%" echo(PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PQoKJFNjcmlwdDpWZXJz
>> "%TEC_B64%" echo(YW8gICAgICAgICA9ICIxLjEuMCIKIyBJbnRlZ3JhZG8gYW8gQ2xlYW5Ub29scyBQbHVzOiBDTEVB
>> "%TEC_B64%" echo(TlRPT0xTX1RFQ19CQVNFIGUgQ0xFQU5UT09MU19URUNfU0VNX0NMRUFSIHNhbyBvcGNpb25haXMu
>> "%TEC_B64%" echo(CiRTY3JpcHQ6QmFzZURpciAgICAgICAgPSBpZiAoJGVudjpDTEVBTlRPT0xTX1RFQ19CQVNFKSB7
>> "%TEC_B64%" echo(ICRlbnY6Q0xFQU5UT09MU19URUNfQkFTRSB9IGVsc2UgeyAiQzpcTWFudXRlbmNhb1RlY25pY28i
>> "%TEC_B64%" echo(IH0KJFNjcmlwdDpMb2dEaXIgICAgICAgICA9IEpvaW4tUGF0aCAkU2NyaXB0OkJhc2VEaXIgIkxv
>> "%TEC_B64%" echo(Z3MiCiRTY3JpcHQ6UmVwb3J0RGlyICAgICAgPSBKb2luLVBhdGggJFNjcmlwdDpCYXNlRGlyICJS
>> "%TEC_B64%" echo(ZWxhdG9yaW9zIgokU2NyaXB0OkJhY2t1cERpciAgICAgID0gSm9pbi1QYXRoICRTY3JpcHQ6QmFz
>> "%TEC_B64%" echo(ZURpciAiQmFja3VwIgokU2NyaXB0OkV4cG9ydERpciAgICAgID0gSm9pbi1QYXRoICRTY3JpcHQ6
>> "%TEC_B64%" echo(QmFzZURpciAiRXhwb3J0YWRvcyIKJFNjcmlwdDpMb2dGaWxlICAgICAgICA9IEpvaW4tUGF0aCAk
>> "%TEC_B64%" echo(U2NyaXB0OkxvZ0RpciAibWFudXRlbmNhby13aW5kb3dzLmxvZyIKJFNjcmlwdDpVcGRhdGVMb2dG
>> "%TEC_B64%" echo(aWxlICA9IEpvaW4tUGF0aCAkU2NyaXB0OkxvZ0RpciAiYXR1YWxpemFjb2VzLSQoR2V0LURhdGUg
>> "%TEC_B64%" echo(LUZvcm1hdCAneXl5eU1NZGQnKS5sb2ciCiRTY3JpcHQ6RElTTUxvZ0ZpbGUgICAgPSBKb2luLVBh
>> "%TEC_B64%" echo(dGggJFNjcmlwdDpMb2dEaXIgImRpc20tc2ZjLSQoR2V0LURhdGUgLUZvcm1hdCAneXl5eU1NZGQn
>> "%TEC_B64%" echo(KS5sb2ciCiRTY3JpcHQ6V2luZ2V0TG9nRmlsZSAgPSBKb2luLVBhdGggJFNjcmlwdDpMb2dEaXIg
>> "%TEC_B64%" echo(IndpbmdldC0kKEdldC1EYXRlIC1Gb3JtYXQgJ3l5eXlNTWRkJykubG9nIgokU2NyaXB0OkNob2Nv
>> "%TEC_B64%" echo(TG9nRmlsZSAgID0gSm9pbi1QYXRoICRTY3JpcHQ6TG9nRGlyICJjaG9jby0kKEdldC1EYXRlIC1G
>> "%TEC_B64%" echo(b3JtYXQgJ3l5eXlNTWRkJykubG9nIgokU2NyaXB0OldVTG9nRmlsZSAgICAgID0gSm9pbi1QYXRo
>> "%TEC_B64%" echo(ICRTY3JpcHQ6TG9nRGlyICJ3aW5kb3dzLXVwZGF0ZS0kKEdldC1EYXRlIC1Gb3JtYXQgJ3l5eXlN
>> "%TEC_B64%" echo(TWRkJykubG9nIgokU2NyaXB0OkxpbXBlemFMb2dGaWxlID0gSm9pbi1QYXRoICRTY3JpcHQ6TG9n
>> "%TEC_B64%" echo(RGlyICJsaW1wZXphLSQoR2V0LURhdGUgLUZvcm1hdCAneXl5eU1NZGQnKS5sb2ciCiRTY3JpcHQ6
>> "%TEC_B64%" echo(UmVzdW1vQXR1YWxpemFjb2VzID0gQHsgV2luZ2V0T2sgPSAwOyBXaW5nZXRGYWxoYSA9IDA7IFdp
>> "%TEC_B64%" echo(bmdldERyeVJ1biA9IDA7IENob2NvT2sgPSAwOyBDaG9jb0ZhbGhhID0gMDsgQ2hvY29EcnlSdW4g
>> "%TEC_B64%" echo(PSAwOyBQcmVjaXNhUmVib290ID0gJGZhbHNlIH0KJFNjcmlwdDpEcnlSdW4gICAgICAgICAgID0g
>> "%TEC_B64%" echo(JGZhbHNlCiRTY3JpcHQ6U25hcFNob3REaXNjbyAgICA9ICRudWxsCiRTY3JpcHQ6Tm9tZUNvbXB1
>> "%TEC_B64%" echo(dGFkb3IgPSAkZW52OkNPTVBVVEVSTkFNRQokU2NyaXB0OlVzdWFyaW9Mb2dhZG8gID0gW1N5c3Rl
>> "%TEC_B64%" echo(bS5FbnZpcm9ubWVudF06OlVzZXJOYW1lCiRTY3JpcHQ6V2luZG93c1ZlcnNhbyAgPSAoR2V0LUl0
>> "%TEC_B64%" echo(ZW1Qcm9wZXJ0eSAtUGF0aCAiSEtMTTpcU09GVFdBUkVcTWljcm9zb2Z0XFdpbmRvd3MgTlRcQ3Vy
>> "%TEC_B64%" echo(cmVudFZlcnNpb24iKS5Qcm9kdWN0TmFtZQokU2NyaXB0OldpbmRvd3NCdWlsZCAgID0gKEdldC1J
>> "%TEC_B64%" echo(dGVtUHJvcGVydHkgLVBhdGggIkhLTE06XFNPRlRXQVJFXE1pY3Jvc29mdFxXaW5kb3dzIE5UXEN1
>> "%TEC_B64%" echo(cnJlbnRWZXJzaW9uIikuQ3VycmVudEJ1aWxkCiRTY3JpcHQ6V2luZG93c0FycXVpdGV0dXJhID0g
>> "%TEC_B64%" echo(KEdldC1DaW1JbnN0YW5jZSAtQ2xhc3NOYW1lIFdpbjMyX1Byb2Nlc3NvciAtRXJyb3JBY3Rpb24g
>> "%TEC_B64%" echo(U2lsZW50bHlDb250aW51ZSB8IFNlbGVjdC1PYmplY3QgLUZpcnN0IDEpLkFkZHJlc3NXaWR0aAoK
>> "%TEC_B64%" echo(IyA9PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09
>> "%TEC_B64%" echo(PT09PT0KIyBGVU7Dh8OVRVMgREUgTE9HIEUgU0HDjURBCiMgPT09PT09PT09PT09PT09PT09PT09
>> "%TEC_B64%" echo(PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09CgpmdW5jdGlvbiBFc2NyZXZl
>> "%TEC_B64%" echo(ci1Mb2cgewogICAgcGFyYW0oW3N0cmluZ10kTWVuc2FnZW0pCiAgICAkRGF0YUxvZyA9IEdldC1E
>> "%TEC_B64%" echo(YXRlIC1Gb3JtYXQgInl5eXktTU0tZGQgSEg6bW06c3MiCiAgICAkTGluaGEgPSAiJERhdGFMb2cg
>> "%TEC_B64%" echo(LSAkTWVuc2FnZW0iCiAgICAkbG9nRGlyID0gU3BsaXQtUGF0aCAkU2NyaXB0OkxvZ0ZpbGUgLVBh
>> "%TEC_B64%" echo(cmVudAogICAgaWYgKC1ub3QgKFRlc3QtUGF0aCAkbG9nRGlyKSkgeyBOZXctSXRlbSAtUGF0aCAk
>> "%TEC_B64%" echo(bG9nRGlyIC1JdGVtVHlwZSBEaXJlY3RvcnkgLUZvcmNlIHwgT3V0LU51bGwgfQogICAgQWRkLUNv
>> "%TEC_B64%" echo(bnRlbnQgLVBhdGggJFNjcmlwdDpMb2dGaWxlIC1WYWx1ZSAkTGluaGEgLUVuY29kaW5nIFVURjgK
>> "%TEC_B64%" echo(fQoKZnVuY3Rpb24gRXNjcmV2ZXItSW5mbyB7CiAgICBwYXJhbShbc3RyaW5nXSRNZW5zYWdlbSkK
>> "%TEC_B64%" echo(ICAgIFdyaXRlLUhvc3QgIltJTkZPXSAkTWVuc2FnZW0iIC1Gb3JlZ3JvdW5kQ29sb3IgQ3lhbgog
>> "%TEC_B64%" echo(ICAgRXNjcmV2ZXItTG9nICJbSU5GT10gJE1lbnNhZ2VtIgp9CgpmdW5jdGlvbiBFc2NyZXZlci1B
>> "%TEC_B64%" echo(dmlzbyB7CiAgICBwYXJhbShbc3RyaW5nXSRNZW5zYWdlbSkKICAgIFdyaXRlLUhvc3QgIltBVklT
>> "%TEC_B64%" echo(T10gJE1lbnNhZ2VtIiAtRm9yZWdyb3VuZENvbG9yIFllbGxvdwogICAgRXNjcmV2ZXItTG9nICJb
>> "%TEC_B64%" echo(QVZJU09dICRNZW5zYWdlbSIKfQoKZnVuY3Rpb24gRXNjcmV2ZXItRXJybyB7CiAgICBwYXJhbShb
>> "%TEC_B64%" echo(c3RyaW5nXSRNZW5zYWdlbSkKICAgIFdyaXRlLUhvc3QgIltFUlJPXSAkTWVuc2FnZW0iIC1Gb3Jl
>> "%TEC_B64%" echo(Z3JvdW5kQ29sb3IgUmVkCiAgICBFc2NyZXZlci1Mb2cgIltFUlJPXSAkTWVuc2FnZW0iCn0KCmZ1
>> "%TEC_B64%" echo(bmN0aW9uIEVzY3JldmVyLVN1Y2Vzc28gewogICAgcGFyYW0oW3N0cmluZ10kTWVuc2FnZW0pCiAg
>> "%TEC_B64%" echo(ICBXcml0ZS1Ib3N0ICJbT0tdICRNZW5zYWdlbSIgLUZvcmVncm91bmRDb2xvciBHcmVlbgogICAg
>> "%TEC_B64%" echo(RXNjcmV2ZXItTG9nICJbT0tdICRNZW5zYWdlbSIKfQoKZnVuY3Rpb24gRXNjcmV2ZXItTG9nQXR1
>> "%TEC_B64%" echo(YWxpemFjYW8gewogICAgcGFyYW0oW3N0cmluZ10kTWVuc2FnZW0pCiAgICAkRGF0YUxvZyA9IEdl
>> "%TEC_B64%" echo(dC1EYXRlIC1Gb3JtYXQgInl5eXktTU0tZGQgSEg6bW06c3MiCiAgICAkTGluaGEgPSAiJERhdGFM
>> "%TEC_B64%" echo(b2cgLSAkTWVuc2FnZW0iCiAgICBBZGQtQ29udGVudCAtUGF0aCAkU2NyaXB0OlVwZGF0ZUxvZ0Zp
>> "%TEC_B64%" echo(bGUgLVZhbHVlICRMaW5oYSAtRW5jb2RpbmcgVVRGOAogICAgRXNjcmV2ZXItTG9nICJbVVBEQVRF
>> "%TEC_B64%" echo(XSAkTWVuc2FnZW0iCn0KCmZ1bmN0aW9uIEVzY3JldmVyLUxvZ0RJU00gewogICAgcGFyYW0oW3N0
>> "%TEC_B64%" echo(cmluZ10kTWVuc2FnZW0pCiAgICAkRGF0YUxvZyA9IEdldC1EYXRlIC1Gb3JtYXQgInl5eXktTU0t
>> "%TEC_B64%" echo(ZGQgSEg6bW06c3MiCiAgICAkTGluaGEgPSAiJERhdGFMb2cgLSAkTWVuc2FnZW0iCiAgICBBZGQt
>> "%TEC_B64%" echo(Q29udGVudCAtUGF0aCAkU2NyaXB0OkRJU01Mb2dGaWxlIC1WYWx1ZSAkTGluaGEgLUVuY29kaW5n
>> "%TEC_B64%" echo(IFVURjgKICAgIEVzY3JldmVyLUxvZyAiW0RJU01dICRNZW5zYWdlbSIKfQoKZnVuY3Rpb24gRXNj
>> "%TEC_B64%" echo(cmV2ZXItTG9nV2luZ2V0IHsKICAgIHBhcmFtKFtzdHJpbmddJE1lbnNhZ2VtKQogICAgJERhdGFM
>> "%TEC_B64%" echo(b2cgPSBHZXQtRGF0ZSAtRm9ybWF0ICJ5eXl5LU1NLWRkIEhIOm1tOnNzIgogICAgJExpbmhhID0g
>> "%TEC_B64%" echo(IiREYXRhTG9nIC0gJE1lbnNhZ2VtIgogICAgQWRkLUNvbnRlbnQgLVBhdGggJFNjcmlwdDpXaW5n
>> "%TEC_B64%" echo(ZXRMb2dGaWxlIC1WYWx1ZSAkTGluaGEgLUVuY29kaW5nIFVURjgKICAgIEVzY3JldmVyLUxvZyAi
>> "%TEC_B64%" echo(W1dJTkdFVF0gJE1lbnNhZ2VtIgp9CgpmdW5jdGlvbiBFc2NyZXZlci1Mb2dDaG9jbyB7CiAgICBw
>> "%TEC_B64%" echo(YXJhbShbc3RyaW5nXSRNZW5zYWdlbSkKICAgICREYXRhTG9nID0gR2V0LURhdGUgLUZvcm1hdCAi
>> "%TEC_B64%" echo(eXl5eS1NTS1kZCBISDptbTpzcyIKICAgICRMaW5oYSA9ICIkRGF0YUxvZyAtICRNZW5zYWdlbSIK
>> "%TEC_B64%" echo(ICAgIEFkZC1Db250ZW50IC1QYXRoICRTY3JpcHQ6Q2hvY29Mb2dGaWxlIC1WYWx1ZSAkTGluaGEg
>> "%TEC_B64%" echo(LUVuY29kaW5nIFVURjgKICAgIEVzY3JldmVyLUxvZyAiW0NIT0NPXSAkTWVuc2FnZW0iCn0KCmZ1
>> "%TEC_B64%" echo(bmN0aW9uIEVzY3JldmVyLUxvZ1dVIHsKICAgIHBhcmFtKFtzdHJpbmddJE1lbnNhZ2VtKQogICAg
>> "%TEC_B64%" echo(JERhdGFMb2cgPSBHZXQtRGF0ZSAtRm9ybWF0ICJ5eXl5LU1NLWRkIEhIOm1tOnNzIgogICAgJExp
>> "%TEC_B64%" echo(bmhhID0gIiREYXRhTG9nIC0gJE1lbnNhZ2VtIgogICAgQWRkLUNvbnRlbnQgLVBhdGggJFNjcmlw
>> "%TEC_B64%" echo(dDpXVUxvZ0ZpbGUgLVZhbHVlICRMaW5oYSAtRW5jb2RpbmcgVVRGOAogICAgRXNjcmV2ZXItTG9n
>> "%TEC_B64%" echo(ICJbV1VdICRNZW5zYWdlbSIKfQoKZnVuY3Rpb24gRXNjcmV2ZXItTG9nTGltcGV6YSB7CiAgICBw
>> "%TEC_B64%" echo(YXJhbShbc3RyaW5nXSRNZW5zYWdlbSkKICAgICREYXRhTG9nID0gR2V0LURhdGUgLUZvcm1hdCAi
>> "%TEC_B64%" echo(eXl5eS1NTS1kZCBISDptbTpzcyIKICAgICRMaW5oYSA9ICIkRGF0YUxvZyAtICRNZW5zYWdlbSIK
>> "%TEC_B64%" echo(ICAgIEFkZC1Db250ZW50IC1QYXRoICRTY3JpcHQ6TGltcGV6YUxvZ0ZpbGUgLVZhbHVlICRMaW5o
>> "%TEC_B64%" echo(YSAtRW5jb2RpbmcgVVRGOAogICAgRXNjcmV2ZXItTG9nICJbTElNUF0gJE1lbnNhZ2VtIgp9Cgpm
>> "%TEC_B64%" echo(dW5jdGlvbiBUZXN0YXItRXhpdENvZGVSZWJvb3QgewogICAgcGFyYW0oW2ludF0kRXhpdENvZGUp
>> "%TEC_B64%" echo(CiAgICBpZiAoJEV4aXRDb2RlIC1lcSAzMDEwIC1vciAkRXhpdENvZGUgLWVxIDE2NDEgLW9yICRF
>> "%TEC_B64%" echo(eGl0Q29kZSAtZXEgMzAxMSkgewogICAgICAgIHJldHVybiAkdHJ1ZQogICAgfQogICAgcmV0dXJu
>> "%TEC_B64%" echo(ICRmYWxzZQp9CgpmdW5jdGlvbiBFeGVjdXRhci1BdHVhbGl6YWNhb0NvbUxvZyB7CiAgICBwYXJh
>> "%TEC_B64%" echo(bSgKICAgICAgICBbc3RyaW5nXSRDb21hbmRvLAogICAgICAgIFtzdHJpbmddJEZlcnJhbWVudGEK
>> "%TEC_B64%" echo(ICAgICkKICAgICRkYXRhSW5pY2lvID0gR2V0LURhdGUKICAgIEVzY3JldmVyLUxvZ0F0dWFsaXph
>> "%TEC_B64%" echo(Y2FvICJJTklDSU86ICRGZXJyYW1lbnRhIC0gJENvbWFuZG8iCiAgICBpZiAoJFNjcmlwdDpEcnlS
>> "%TEC_B64%" echo(dW4pIHsKICAgICAgICBFc2NyZXZlci1BdmlzbyAiW0RSWS1SVU5dICRGZXJyYW1lbnRhIC0gQ29t
>> "%TEC_B64%" echo(YW5kbyBuYW8gZXhlY3V0YWRvOiAkQ29tYW5kbyIKICAgICAgICByZXR1cm4gQHtTdGF0dXMgPSAi
>> "%TEC_B64%" echo(RHJ5UnVuIjsgRXhpdENvZGUgPSAwOyBPdXRwdXQgPSAkbnVsbCB9CiAgICB9CiAgICB0cnkgewog
>> "%TEC_B64%" echo(ICAgICAgICRjb21hbmRvUGFydHMgPSBAKCkKICAgICAgICAkdGVtcCA9ICcnCiAgICAgICAgJHF1
>> "%TEC_B64%" echo(b3RlQ2hhciA9ICRudWxsCiAgICAgICAgJHRva2VuU3RhcnRlZCA9ICRmYWxzZQogICAgICAgIGZv
>> "%TEC_B64%" echo(cmVhY2ggKCRjIGluICRDb21hbmRvLlRyaW0oKS5Ub0NoYXJBcnJheSgpKSB7CiAgICAgICAgICAg
>> "%TEC_B64%" echo(IGlmICgkcXVvdGVDaGFyIC1hbmQgJGMgLWVxICRxdW90ZUNoYXIpIHsgJHF1b3RlQ2hhciA9ICRu
>> "%TEC_B64%" echo(dWxsOyBjb250aW51ZSB9CiAgICAgICAgICAgIGlmICgtbm90ICRxdW90ZUNoYXIgLWFuZCAoJGMg
>> "%TEC_B64%" echo(LWVxICciJyAtb3IgJGMgLWVxICInIikpIHsgJHF1b3RlQ2hhciA9ICRjOyAkdG9rZW5TdGFydGVk
>> "%TEC_B64%" echo(ID0gJHRydWU7IGNvbnRpbnVlIH0KICAgICAgICAgICAgaWYgKCRjIC1lcSAnICcgLWFuZCAtbm90
>> "%TEC_B64%" echo(ICRxdW90ZUNoYXIpIHsgaWYgKCR0ZW1wIC1vciAkdG9rZW5TdGFydGVkKSB7ICRjb21hbmRvUGFy
>> "%TEC_B64%" echo(dHMgKz0gJHRlbXA7ICR0ZW1wID0gJyc7ICR0b2tlblN0YXJ0ZWQgPSAkZmFsc2UgfTsgY29udGlu
>> "%TEC_B64%" echo(dWUgfQogICAgICAgICAgICAkdGVtcCArPSAkYzsgJHRva2VuU3RhcnRlZCA9ICR0cnVlCiAgICAg
>> "%TEC_B64%" echo(ICAgfQogICAgICAgIGlmICgkdGVtcCAtb3IgJHRva2VuU3RhcnRlZCkgeyAkY29tYW5kb1BhcnRz
>> "%TEC_B64%" echo(ICs9ICR0ZW1wIH0KICAgICAgICAkcHJvZ3JhbWEgPSAkY29tYW5kb1BhcnRzWzBdCiAgICAgICAg
>> "%TEC_B64%" echo(JGFyZ3VtZW50b3MgPSBpZiAoJGNvbWFuZG9QYXJ0cy5Db3VudCAtZ3QgMSkgeyAkY29tYW5kb1Bh
>> "%TEC_B64%" echo(cnRzWzEuLigkY29tYW5kb1BhcnRzLkNvdW50LTEpXSB9IGVsc2UgeyBAKCkgfQogICAgICAgICRM
>> "%TEC_B64%" echo(QVNURVhJVENPREUgPSAwCiAgICAgICAgJG91dHB1dCA9ICYgJHByb2dyYW1hICRhcmd1bWVudG9z
>> "%TEC_B64%" echo(IDI+JjEKICAgICAgICAkZXhpdENvZGUgPSAkTEFTVEVYSVRDT0RFCiAgICAgICAgJGR1cmFjYW8g
>> "%TEC_B64%" echo(PSAoR2V0LURhdGUpIC0gJGRhdGFJbmljaW8KICAgICAgICBpZiAoJGV4aXRDb2RlIC1lcSAwKSB7
>> "%TEC_B64%" echo(CiAgICAgICAgICAgIEVzY3JldmVyLUxvZ0F0dWFsaXphY2FvICJTVUNFU1NPOiAkRmVycmFtZW50
>> "%TEC_B64%" echo(YSBjb25jbHVpZGEgZW0gJCgkZHVyYWNhby5NaW51dGVzKW1pbiAkKCRkdXJhY2FvLlNlY29uZHMp
>> "%TEC_B64%" echo(c2VnIgogICAgICAgICAgICByZXR1cm4gQHtTdGF0dXMgPSAiU3VjZXNzbyI7IEV4aXRDb2RlID0g
>> "%TEC_B64%" echo(JGV4aXRDb2RlOyBPdXRwdXQgPSAkb3V0cHV0IH0KICAgICAgICB9IGVsc2UgewogICAgICAgICAg
>> "%TEC_B64%" echo(ICAkcHJlY2lzYVJlYm9vdCA9IFRlc3Rhci1FeGl0Q29kZVJlYm9vdCAtRXhpdENvZGUgJGV4aXRD
>> "%TEC_B64%" echo(b2RlCiAgICAgICAgICAgICRtc2cgPSAiRkFMSEE6ICRGZXJyYW1lbnRhIC0gQ29kaWdvICRleGl0
>> "%TEC_B64%" echo(Q29kZSIKICAgICAgICAgICAgaWYgKCRwcmVjaXNhUmVib290KSB7CiAgICAgICAgICAgICAgICAk
>> "%TEC_B64%" echo(bXNnICs9ICIgKFJFSU5JQ0lBTElaQUNBTyBQRU5ERU5URSAtIG8gaW5zdGFsYWRvciBzb2xpY2l0
>> "%TEC_B64%" echo(YSByZWJvb3QpIgogICAgICAgICAgICAgICAgaWYgKENvbmZpcm1hci1BY2FvICJPIGluc3RhbGFk
>> "%TEC_B64%" echo(b3Igc29saWNpdGEgdW1hIHJlaW5pY2lhbGl6YWNhby4gRGVzZWphIHBlcm1pdGlyIHF1ZSBpbnN0
>> "%TEC_B64%" echo(YWxhZG9yZXMgcmVpbmljaWVtIG8gc2lzdGVtYT8iKSB7CiAgICAgICAgICAgICAgICAgICAgJG1z
>> "%TEC_B64%" echo(ZyArPSAiICh1c3VhcmlvIHBlcm1pdGl1IHJlYm9vdCkiCiAgICAgICAgICAgICAgICAgICAgJFNj
>> "%TEC_B64%" echo(cmlwdDpSZXN1bW9BdHVhbGl6YWNvZXMuUHJlY2lzYVJlYm9vdCA9ICR0cnVlCiAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICB9IGVsc2UgewogICAgICAgICAgICAgICAgICAgICRtc2cgKz0gIiAodXN1YXJpbyBORUdP
>> "%TEC_B64%" echo(VSByZWJvb3QpIgogICAgICAgICAgICAgICAgICAgICRwcmVjaXNhUmVib290ID0gJGZhbHNlCiAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICB9CiAgICAgICAgICAgIH0KICAgICAgICAgICAgRXNjcmV2ZXItTG9nQXR1
>> "%TEC_B64%" echo(YWxpemFjYW8gJG1zZwogICAgICAgICAgICByZXR1cm4gQHtTdGF0dXMgPSAiRmFsaGEiOyBFeGl0
>> "%TEC_B64%" echo(Q29kZSA9ICRleGl0Q29kZTsgUHJlY2lzYVJlYm9vdCA9ICRwcmVjaXNhUmVib290OyBPdXRwdXQg
>> "%TEC_B64%" echo(PSAkb3V0cHV0IH0KICAgICAgICB9CiAgICB9IGNhdGNoIHsKICAgICAgICAkZHVyYWNhbyA9IChH
>> "%TEC_B64%" echo(ZXQtRGF0ZSkgLSAkZGF0YUluaWNpbwogICAgICAgIEVzY3JldmVyLUxvZ0F0dWFsaXphY2FvICJF
>> "%TEC_B64%" echo(UlJPOiAkRmVycmFtZW50YSAtICQoJF8uRXhjZXB0aW9uLk1lc3NhZ2UpIgogICAgICAgIHJldHVy
>> "%TEC_B64%" echo(biBAe1N0YXR1cyA9ICJFcnJvIjsgRXhpdENvZGUgPSAtMTsgT3V0cHV0ID0gJF8uRXhjZXB0aW9u
>> "%TEC_B64%" echo(Lk1lc3NhZ2UgfQogICAgfQp9CgpmdW5jdGlvbiBQYXVzYXIgewogICAgV3JpdGUtSG9zdCAiIgog
>> "%TEC_B64%" echo(ICAgV3JpdGUtSG9zdCAiUHJlc3Npb25lIEVudGVyIHBhcmEgY29udGludWFyLi4uIiAtRm9yZWdy
>> "%TEC_B64%" echo(b3VuZENvbG9yIEdyYXkKICAgIFt2b2lkXVtTeXN0ZW0uQ29uc29sZV06OlJlYWRMaW5lKCkKfQoK
>> "%TEC_B64%" echo(IyA9PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09
>> "%TEC_B64%" echo(PT09PT0KIyBGVU7Dh8ODTyBERSBDT05GSVJNQcOHw4NPCiMgPT09PT09PT09PT09PT09PT09PT09
>> "%TEC_B64%" echo(PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09CgpmdW5jdGlvbiBDb25maXJt
>> "%TEC_B64%" echo(YXItQWNhbyB7CiAgICBwYXJhbShbc3RyaW5nXSRNZW5zYWdlbSkKICAgIFdyaXRlLUhvc3QgIiIK
>> "%TEC_B64%" echo(ICAgIFdyaXRlLUhvc3QgIkNvbmZpcm1hw6fDo28gbmVjZXNzw6FyaWE6IiAtRm9yZWdyb3VuZENv
>> "%TEC_B64%" echo(bG9yIFllbGxvdwogICAgV3JpdGUtSG9zdCAiJE1lbnNhZ2VtIiAtRm9yZWdyb3VuZENvbG9yIFdo
>> "%TEC_B64%" echo(aXRlCiAgICBkbyB7CiAgICAgICAgJHJlc3Bvc3RhID0gUmVhZC1Ib3N0ICJEaWdpdGUgUyAoU2lt
>> "%TEC_B64%" echo(KSBvdSBOIChOYW8pIgogICAgICAgIGlmICgkbnVsbCAtZXEgJHJlc3Bvc3RhIC1hbmQgW0NvbnNv
>> "%TEC_B64%" echo(bGVdOjpJc0lucHV0UmVkaXJlY3RlZCkgewogICAgICAgICAgICBFc2NyZXZlci1BdmlzbyAiRW50
>> "%TEC_B64%" echo(cmFkYSBlbmNlcnJhZGEgKEVPRik7IGFjYW8gY2FuY2VsYWRhLiIKICAgICAgICAgICAgcmV0dXJu
>> "%TEC_B64%" echo(ICRmYWxzZQogICAgICAgIH0KICAgIH0gd2hpbGUgKCRyZXNwb3N0YSAtbm90bWF0Y2ggJ15bU3NO
>> "%TEC_B64%" echo(bl0kJykKICAgIGlmICgkcmVzcG9zdGEgLWVxICJTIiAtb3IgJHJlc3Bvc3RhIC1lcSAicyIpIHsK
>> "%TEC_B64%" echo(ICAgICAgICByZXR1cm4gJHRydWUKICAgIH0KICAgIEVzY3JldmVyLUluZm8gIkFjYW8gY2FuY2Vs
>> "%TEC_B64%" echo(YWRhIHBlbG8gdXN1YXJpby4iCiAgICByZXR1cm4gJGZhbHNlCn0KCmZ1bmN0aW9uIENvbmZpcm1h
>> "%TEC_B64%" echo(ci1BY2FvQ3JpdGljYSB7CiAgICBwYXJhbShbc3RyaW5nXSRNZW5zYWdlbSkKICAgIFdyaXRlLUhv
>> "%TEC_B64%" echo(c3QgIiIKICAgIFdyaXRlLUhvc3QgIj09PSBBVEVOw4fDg086IEHDh8ODTyBDUsONVElDQSA9PT0i
>> "%TEC_B64%" echo(IC1Gb3JlZ3JvdW5kQ29sb3IgUmVkIC1CYWNrZ3JvdW5kQ29sb3IgQmxhY2sKICAgIFdyaXRlLUhv
>> "%TEC_B64%" echo(c3QgIiRNZW5zYWdlbSIgLUZvcmVncm91bmRDb2xvciBXaGl0ZQogICAgV3JpdGUtSG9zdCAiIgog
>> "%TEC_B64%" echo(ICAgV3JpdGUtSG9zdCAiUGFyYSBjb25maXJtYXIsIGRpZ2l0ZSBleGF0YW1lbnRlOiBFVSBFTlRF
>> "%TEC_B64%" echo(TkRPIiAtRm9yZWdyb3VuZENvbG9yIFJlZAogICAgJHJlc3Bvc3RhID0gUmVhZC1Ib3N0CiAgICBp
>> "%TEC_B64%" echo(ZiAoJHJlc3Bvc3RhIC1lcSAiRVUgRU5URU5ETyIpIHsKICAgICAgICByZXR1cm4gJHRydWUKICAg
>> "%TEC_B64%" echo(IH0gZWxzZSB7CiAgICAgICAgRXNjcmV2ZXItQXZpc28gIkHDp8OjbyBjcsOtdGljYSBjYW5jZWxh
>> "%TEC_B64%" echo(ZGEuIERpZ2l0ZSAnRVUgRU5URU5ETycgcGFyYSBjb25maXJtYXIuIgogICAgICAgIHJldHVybiAk
>> "%TEC_B64%" echo(ZmFsc2UKICAgIH0KfQoKIyA9PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09
>> "%TEC_B64%" echo(PT09PT09PT09PT09PT09PT09PT0KIyBGVU7Dh8OVRVMgREUgQ0FCRcOHQUxITyBFIFZBTElEQcOH
>> "%TEC_B64%" echo(w4NPCiMgPT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09
>> "%TEC_B64%" echo(PT09PT09PT09CgpmdW5jdGlvbiBNb3N0cmFyLUNhYmVjYWxobyB7CiAgICAkZGF0YUhvcmFBdHVh
>> "%TEC_B64%" echo(bCA9IEdldC1EYXRlIC1Gb3JtYXQgInl5eXktTU0tZGQgSEg6bW06c3MiCiAgICBXcml0ZS1Ib3N0
>> "%TEC_B64%" echo(ICJgbj09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09
>> "%TEC_B64%" echo(PT09PT09PSIgLUZvcmVncm91bmRDb2xvciBHcmVlbgogICAgV3JpdGUtSG9zdCAiICBTY3JpcHQg
>> "%TEC_B64%" echo(ZGUgbWFudXRlbsOnw6NvIFdpbmRvd3MgcGFyYSB0w6ljbmljbyBkZSBpbmZvcm3DoXRpY2EiIC1G
>> "%TEC_B64%" echo(b3JlZ3JvdW5kQ29sb3IgR3JlZW4KICAgIFdyaXRlLUhvc3QgIiAgVmVyc8OjbyAkU2NyaXB0OlZl
>> "%TEC_B64%" echo(cnNhbyIgLUZvcmVncm91bmRDb2xvciBHcmVlbgogICAgV3JpdGUtSG9zdCAiPT09PT09PT09PT09
>> "%TEC_B64%" echo(PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09IiAtRm9yZWdy
>> "%TEC_B64%" echo(b3VuZENvbG9yIEdyZWVuCiAgICBXcml0ZS1Ib3N0ICIgIERhdGEgZSBob3JhIDogJGRhdGFIb3Jh
>> "%TEC_B64%" echo(QXR1YWwiIC1Gb3JlZ3JvdW5kQ29sb3IgV2hpdGUKICAgIFdyaXRlLUhvc3QgIiAgQ29tcHV0YWRv
>> "%TEC_B64%" echo(ciAgOiAkU2NyaXB0Ok5vbWVDb21wdXRhZG9yIiAtRm9yZWdyb3VuZENvbG9yIFdoaXRlCiAgICBX
>> "%TEC_B64%" echo(cml0ZS1Ib3N0ICIgIFVzdcOhcmlvICAgICA6ICRTY3JpcHQ6VXN1YXJpb0xvZ2FkbyIgLUZvcmVn
>> "%TEC_B64%" echo(cm91bmRDb2xvciBXaGl0ZQogICAgV3JpdGUtSG9zdCAiICBXaW5kb3dzICAgICA6ICRTY3JpcHQ6
>> "%TEC_B64%" echo(V2luZG93c1ZlcnNhbyIgLUZvcmVncm91bmRDb2xvciBXaGl0ZQogICAgV3JpdGUtSG9zdCAiICBC
>> "%TEC_B64%" echo(dWlsZCAgICAgICA6ICRTY3JpcHQ6V2luZG93c0J1aWxkIiAtRm9yZWdyb3VuZENvbG9yIFdoaXRl
>> "%TEC_B64%" echo(CiAgICBXcml0ZS1Ib3N0ICIgIEFycXVpdGV0dXJhIDogJFNjcmlwdDpXaW5kb3dzQXJxdWl0ZXR1
>> "%TEC_B64%" echo(cmEgYml0cyIgLUZvcmVncm91bmRDb2xvciBXaGl0ZQogICAgV3JpdGUtSG9zdCAiICBQb3dlclNo
>> "%TEC_B64%" echo(ZWxsICA6ICQoJFBTVmVyc2lvblRhYmxlLlBTVmVyc2lvbikiIC1Gb3JlZ3JvdW5kQ29sb3IgV2hp
>> "%TEC_B64%" echo(dGUKICAgIGlmICgkU2NyaXB0OkRyeVJ1bikgewogICAgICAgIFdyaXRlLUhvc3QgIiAgPj4+IE1P
>> "%TEC_B64%" echo(RE8gU0lNVUxBw4fDg08gKERSWS1SVU4pIEFUSVZBRE8gPDw8IiAtRm9yZWdyb3VuZENvbG9yIE1h
>> "%TEC_B64%" echo(Z2VudGEgLUJhY2tncm91bmRDb2xvciBCbGFjawogICAgfQogICAgV3JpdGUtSG9zdCAiPT09PT09
>> "%TEC_B64%" echo(PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09IiAt
>> "%TEC_B64%" echo(Rm9yZWdyb3VuZENvbG9yIEdyZWVuCiAgICBXcml0ZS1Ib3N0ICIiCn0KCmZ1bmN0aW9uIFRlc3Rh
>> "%TEC_B64%" echo(ci1BZG1pbmlzdHJhZG9yIHsKICAgICRpZGVudGl0eSA9IFtTZWN1cml0eS5QcmluY2lwYWwuV2lu
>> "%TEC_B64%" echo(ZG93c0lkZW50aXR5XTo6R2V0Q3VycmVudCgpCiAgICAkcHJpbmNpcGFsID0gTmV3LU9iamVjdCBT
>> "%TEC_B64%" echo(ZWN1cml0eS5QcmluY2lwYWwuV2luZG93c1ByaW5jaXBhbCgkaWRlbnRpdHkpCiAgICAkYWRtaW5S
>> "%TEC_B64%" echo(b2xlID0gW1NlY3VyaXR5LlByaW5jaXBhbC5XaW5kb3dzQnVpbHRJblJvbGVdOjpBZG1pbmlzdHJh
>> "%TEC_B64%" echo(dG9yCiAgICBpZiAoLW5vdCAkcHJpbmNpcGFsLklzSW5Sb2xlKCRhZG1pblJvbGUpKSB7CiAgICAg
>> "%TEC_B64%" echo(ICAgV3JpdGUtSG9zdCAiIgogICAgICAgIFdyaXRlLUhvc3QgIkVSUk86IEVzdGUgc2NyaXB0IGRl
>> "%TEC_B64%" echo(dmUgc2VyIGV4ZWN1dGFkbyBjb21vIEFkbWluaXN0cmFkb3IhIiAtRm9yZWdyb3VuZENvbG9yIFJl
>> "%TEC_B64%" echo(ZCAtQmFja2dyb3VuZENvbG9yIEJsYWNrCiAgICAgICAgV3JpdGUtSG9zdCAiIgogICAgICAgIFdy
>> "%TEC_B64%" echo(aXRlLUhvc3QgIkNsaXF1ZSBjb20gbyBib3TDo28gZGlyZWl0byBubyBQb3dlclNoZWxsIGUgc2Vs
>> "%TEC_B64%" echo(ZWNpb25lIiAtRm9yZWdyb3VuZENvbG9yIFllbGxvdwogICAgICAgIFdyaXRlLUhvc3QgIidFeGVj
>> "%TEC_B64%" echo(dXRhciBjb21vIGFkbWluaXN0cmFkb3InIGUgdGVudGUgbm92YW1lbnRlLiIgLUZvcmVncm91bmRD
>> "%TEC_B64%" echo(b2xvciBZZWxsb3cKICAgICAgICBXcml0ZS1Ib3N0ICIiCiAgICAgICAgRXNjcmV2ZXItTG9nICJb
>> "%TEC_B64%" echo(RVJST10gU2NyaXB0IGV4ZWN1dGFkbyBzZW0gcHJpdmlsw6lnaW9zIGRlIGFkbWluaXN0cmFkb3Iu
>> "%TEC_B64%" echo(IgogICAgICAgIFBhdXNhcgogICAgICAgIGV4aXQgMQogICAgfQogICAgRXNjcmV2ZXItTG9nICJb
>> "%TEC_B64%" echo(SU5GT10gVmVyaWZpY2HDp8OjbyBkZSBhZG1pbmlzdHJhZG9yOiBPSyIKfQoKZnVuY3Rpb24gVGVz
>> "%TEC_B64%" echo(dGFyLVdpbmRvd3MgewogICAgJHZlcnNhb0F0dWFsID0gW2ludF0kU2NyaXB0OldpbmRvd3NCdWls
>> "%TEC_B64%" echo(ZAogICAgaWYgKCR2ZXJzYW9BdHVhbCAtbHQgMTAyNDApIHsKICAgICAgICBFc2NyZXZlci1FcnJv
>> "%TEC_B64%" echo(ICJTaXN0ZW1hIG9wZXJhY2lvbmFsIG7Do28gY29tcGF0w612ZWwuIEVzdGUgc2NyaXB0IHJlcXVl
>> "%TEC_B64%" echo(ciBXaW5kb3dzIDEwIG91IHN1cGVyaW9yLiIKICAgICAgICBQYXVzYXIKICAgICAgICBleGl0IDEK
>> "%TEC_B64%" echo(ICAgIH0KICAgIEVzY3JldmVyLUxvZyAiW0lORk9dIFZlcmlmaWNhw6fDo28gZGUgdmVyc8OjbyBk
>> "%TEC_B64%" echo(byBXaW5kb3dzOiBPSyAoQnVpbGQgJHZlcnNhb0F0dWFsKSIKfQoKZnVuY3Rpb24gVGVzdGFyLUNv
>> "%TEC_B64%" echo(bWFuZG8gewogICAgcGFyYW0oW3N0cmluZ10kQ29tYW5kbykKICAgICRlbmNvbnRyYWRvID0gR2V0
>> "%TEC_B64%" echo(LUNvbW1hbmQgJENvbWFuZG8gLUVycm9yQWN0aW9uIFNpbGVudGx5Q29udGludWUKICAgIHJldHVy
>> "%TEC_B64%" echo(biAoJG51bGwgLW5lICRlbmNvbnRyYWRvKQp9CgpmdW5jdGlvbiBTYW5pdGl6YXItSW5wdXQgewog
>> "%TEC_B64%" echo(ICAgcGFyYW0oW3N0cmluZ10kVmFsb3IpCiAgICBpZiAoW3N0cmluZ106OklzTnVsbE9yV2hpdGVT
>> "%TEC_B64%" echo(cGFjZSgkVmFsb3IpKSB7IHJldHVybiAiIiB9CiAgICByZXR1cm4gKCRWYWxvciAtcmVwbGFjZSAn
>> "%TEC_B64%" echo(WzsmfGAkKCk8PiUqP1xuXHJdJywgJycpCn0KCmZ1bmN0aW9uIFRlc3Rhci1Fc3BhY29EaXNjbyB7
>> "%TEC_B64%" echo(CiAgICBwYXJhbShbc3RyaW5nXSRDYW1pbmhvLCBbaW50XSRNaW5pbW9NQiA9IDUwMCkKICAgIHRy
>> "%TEC_B64%" echo(eSB7CiAgICAgICAgJGRyaXZlID0gKEdldC1JdGVtICRDYW1pbmhvKS5QU0RyaXZlCiAgICAgICAg
>> "%TEC_B64%" echo(JGxpdnJlTUIgPSBbbWF0aF06OlJvdW5kKCRkcml2ZS5GcmVlIC8gMU1CLCAwKQogICAgICAgIGlm
>> "%TEC_B64%" echo(ICgkbGl2cmVNQiAtbHQgJE1pbmltb01CKSB7CiAgICAgICAgICAgIEVzY3JldmVyLUVycm8gIkVz
>> "%TEC_B64%" echo(cGFjbyBlbSBkaXNjbyBpbnN1ZmljaWVudGUgZW0gJCgkZHJpdmUuTmFtZSk6IGRpc3Bvbml2ZWwg
>> "%TEC_B64%" echo(JGxpdnJlTUIgTUIsIG5lY2Vzc2FyaW8gbWluaW1vICRNaW5pbW9NQiBNQi4iCiAgICAgICAgICAg
>> "%TEC_B64%" echo(IHJldHVybiAkZmFsc2UKICAgICAgICB9CiAgICAgICAgcmV0dXJuICR0cnVlCiAgICB9IGNhdGNo
>> "%TEC_B64%" echo(IHsKICAgICAgICBFc2NyZXZlci1BdmlzbyAiTmFvIGZvaSBwb3NzaXZlbCB2ZXJpZmljYXIgbyBl
>> "%TEC_B64%" echo(c3BhY28gZW0gJENhbWluaG87IGFzc3VtaW5kbyBpbnN1ZmljaWVudGUuIgogICAgICAgIHJldHVy
>> "%TEC_B64%" echo(biAkZmFsc2UKICAgIH0KfQoKZnVuY3Rpb24gVGVzdGFyLVJlYm9vdFBlbmRlbnRlIHsKICAgICRw
>> "%TEC_B64%" echo(ZW5kZW50ZSA9ICRmYWxzZQogICAgJHJlYm9vdEtleXMgPSBAKAogICAgICAgICJIS0xNOlxTT0ZU
>> "%TEC_B64%" echo(V0FSRVxNaWNyb3NvZnRcV2luZG93c1xDdXJyZW50VmVyc2lvblxXaW5kb3dzVXBkYXRlXEF1dG8g
>> "%TEC_B64%" echo(VXBkYXRlXFJlYm9vdFJlcXVpcmVkIiwKICAgICAgICAiSEtMTTpcU09GVFdBUkVcTWljcm9zb2Z0
>> "%TEC_B64%" echo(XFdpbmRvd3NcQ3VycmVudFZlcnNpb25cQ29tcG9uZW50IEJhc2VkIFNlcnZpY2luZ1xSZWJvb3RQ
>> "%TEC_B64%" echo(ZW5kaW5nIiwKICAgICAgICAiSEtMTTpcU09GVFdBUkVcTWljcm9zb2Z0XFdpbmRvd3NcQ3VycmVu
>> "%TEC_B64%" echo(dFZlcnNpb25cV2luZG93c1VwZGF0ZVxBdXRvIFVwZGF0ZVxQb3N0UmVib290UmVwb3J0aW5nIiwK
>> "%TEC_B64%" echo(ICAgICAgICAiSEtMTTpcU1lTVEVNXEN1cnJlbnRDb250cm9sU2V0XENvbnRyb2xcU2Vzc2lvbiBN
>> "%TEC_B64%" echo(YW5hZ2VyXFBlbmRpbmdGaWxlUmVuYW1lT3BlcmF0aW9ucyIKICAgICkKICAgIGZvcmVhY2ggKCRr
>> "%TEC_B64%" echo(ZXkgaW4gJHJlYm9vdEtleXMpIHsKICAgICAgICBpZiAoJGtleSAtbGlrZSAiKlBlbmRpbmdGaWxl
>> "%TEC_B64%" echo(UmVuYW1lT3BlcmF0aW9ucyIpIHsKICAgICAgICAgICAgJHBmcm8gPSBHZXQtSXRlbVByb3BlcnR5
>> "%TEC_B64%" echo(IC1QYXRoICRrZXkgLUVycm9yQWN0aW9uIFNpbGVudGx5Q29udGludWUKICAgICAgICAgICAgaWYg
>> "%TEC_B64%" echo(KCRwZnJvIC1hbmQgQCgkcGZyby5QZW5kaW5nRmlsZVJlbmFtZU9wZXJhdGlvbnMpLkNvdW50IC1n
>> "%TEC_B64%" echo(dCAwKSB7ICRwZW5kZW50ZSA9ICR0cnVlOyBicmVhayB9CiAgICAgICAgfSBlbHNlaWYgKFRlc3Qt
>> "%TEC_B64%" echo(UGF0aCAka2V5KSB7ICRwZW5kZW50ZSA9ICR0cnVlOyBicmVhayB9CiAgICB9CiAgICBpZiAoVGVz
>> "%TEC_B64%" echo(dC1QYXRoICJIS0xNOlxTT0ZUV0FSRVxNaWNyb3NvZnRcV2luZG93c1xDdXJyZW50VmVyc2lvblxS
>> "%TEC_B64%" echo(dW5PbmNlIiAtRXJyb3JBY3Rpb24gU2lsZW50bHlDb250aW51ZSkgewogICAgICAgICRydW5PbmNl
>> "%TEC_B64%" echo(ID0gR2V0LUl0ZW1Qcm9wZXJ0eSAiSEtMTTpcU09GVFdBUkVcTWljcm9zb2Z0XFdpbmRvd3NcQ3Vy
>> "%TEC_B64%" echo(cmVudFZlcnNpb25cUnVuT25jZSIgLUVycm9yQWN0aW9uIFNpbGVudGx5Q29udGludWUKICAgICAg
>> "%TEC_B64%" echo(ICBpZiAoJHJ1bk9uY2UgLWFuZCAoJHJ1bk9uY2UuUFNPYmplY3QuUHJvcGVydGllcyB8IFdoZXJl
>> "%TEC_B64%" echo(LU9iamVjdCB7ICRfLk5hbWUgLW1hdGNoICd3aW5zb2NrfHJlYm9vdHxyZXN0YXJ0JyB9KSkgeyAk
>> "%TEC_B64%" echo(cGVuZGVudGUgPSAkdHJ1ZSB9CiAgICB9CiAgICBpZiAoJHBlbmRlbnRlKSB7CiAgICAgICAgRXNj
>> "%TEC_B64%" echo(cmV2ZXItQXZpc28gIkjDoSB1bWEgcmVpbmljaWFsaXphw6fDo28gcGVuZGVudGUgbm8gc2lzdGVt
>> "%TEC_B64%" echo(YS4iCiAgICB9IGVsc2UgewogICAgICAgIEVzY3JldmVyLUluZm8gIk5lbmh1bWEgcmVpbmljaWFs
>> "%TEC_B64%" echo(aXphw6fDo28gcGVuZGVudGUgZGV0ZWN0YWRhLiIKICAgIH0KICAgIHJldHVybiAkcGVuZGVudGUK
>> "%TEC_B64%" echo(fQoKZnVuY3Rpb24gQmFja3VwLVJlZ2lzdHJvIHsKICAgIHBhcmFtKAogICAgICAgIFtzdHJpbmdd
>> "%TEC_B64%" echo(JENhbWluaG8sCiAgICAgICAgW3N0cmluZ10kQXJxdWl2b1NhaWRhCiAgICApCiAgICBpZiAoLW5v
>> "%TEC_B64%" echo(dCAkQXJxdWl2b1NhaWRhKSB7CiAgICAgICAgJG5vbWVMaW1wbyA9ICgkQ2FtaW5obyAtcmVwbGFj
>> "%TEC_B64%" echo(ZSAnW1xcLzoqPyI8PnxdJywgJ18nKSAtcmVwbGFjZSAnXkhLTE1ffF5IS0NVX3xeSEtDUl98XkhL
>> "%TEC_B64%" echo(VV98XkhLQ0NfJywgJycKICAgICAgICAkQXJxdWl2b1NhaWRhID0gIiRTY3JpcHQ6QmFja3VwRGly
>> "%TEC_B64%" echo(XHJlZy1iYWNrdXAtJG5vbWVMaW1wby0kKEdldC1EYXRlIC1Gb3JtYXQgJ3l5eXlNTWRkLUhIbW1z
>> "%TEC_B64%" echo(cycpLnJlZyIKICAgIH0KICAgIHRyeSB7CiAgICAgICAgRXNjcmV2ZXItSW5mbyAiRmF6ZW5kbyBi
>> "%TEC_B64%" echo(YWNrdXAgZG8gcmVnaXN0cm86ICRDYW1pbmhvIgogICAgICAgICRjaGF2ZVJlZyA9ICRDYW1pbmhv
>> "%TEC_B64%" echo(IC1yZXBsYWNlICdeKEhLTE18SEtDVXxIS0NSfEhLVXxIS0NDKTonLCAnJDEnCiAgICAgICAgcmVn
>> "%TEC_B64%" echo(IGV4cG9ydCAiJGNoYXZlUmVnIiAiJEFycXVpdm9TYWlkYSIgL3kgMj4mMSB8IE91dC1OdWxsCiAg
>> "%TEC_B64%" echo(ICAgICAgaWYgKFRlc3QtUGF0aCAkQXJxdWl2b1NhaWRhKSB7CiAgICAgICAgICAgIEVzY3JldmVy
>> "%TEC_B64%" echo(LVN1Y2Vzc28gIkJhY2t1cCBkbyByZWdpc3RybyBzYWx2byBlbTogJEFycXVpdm9TYWlkYSIKICAg
>> "%TEC_B64%" echo(ICAgICAgICAgcmV0dXJuICRBcnF1aXZvU2FpZGEKICAgICAgICB9IGVsc2UgewogICAgICAgICAg
>> "%TEC_B64%" echo(ICBFc2NyZXZlci1FcnJvICJGYWxoYSBhbyBleHBvcnRhciByZWdpc3RybyBkZTogJENhbWluaG8i
>> "%TEC_B64%" echo(CiAgICAgICAgICAgIHJldHVybiAkbnVsbAogICAgICAgIH0KICAgIH0gY2F0Y2ggewogICAgICAg
>> "%TEC_B64%" echo(IEVzY3JldmVyLUVycm8gIkZhbGhhIGFvIGZhemVyIGJhY2t1cCBkbyByZWdpc3RybzogJCgkXy5F
>> "%TEC_B64%" echo(eGNlcHRpb24uTWVzc2FnZSkiCiAgICAgICAgcmV0dXJuICRudWxsCiAgICB9Cn0KCmZ1bmN0aW9u
>> "%TEC_B64%" echo(IENyaWFyLVBhc3RhcyB7CiAgICAkcGFzdGFzID0gQCgkU2NyaXB0OkJhc2VEaXIsICRTY3JpcHQ6
>> "%TEC_B64%" echo(TG9nRGlyLCAkU2NyaXB0OlJlcG9ydERpciwgJFNjcmlwdDpCYWNrdXBEaXIsICRTY3JpcHQ6RXhw
>> "%TEC_B64%" echo(b3J0RGlyKQogICAgZm9yZWFjaCAoJHBhc3RhIGluICRwYXN0YXMpIHsKICAgICAgICBpZiAoLW5v
>> "%TEC_B64%" echo(dCAoVGVzdC1QYXRoICRwYXN0YSkpIHsKICAgICAgICAgICAgTmV3LUl0ZW0gLVBhdGggJHBhc3Rh
>> "%TEC_B64%" echo(IC1JdGVtVHlwZSBEaXJlY3RvcnkgLUZvcmNlIHwgT3V0LU51bGwKICAgICAgICAgICAgRXNjcmV2
>> "%TEC_B64%" echo(ZXItTG9nICJbSU5GT10gUGFzdGEgY3JpYWRhOiAkcGFzdGEiCiAgICAgICAgfQogICAgfQogICAg
>> "%TEC_B64%" echo(aWYgKC1ub3QgKFRlc3QtUGF0aCAkU2NyaXB0OkxvZ0ZpbGUpKSB7CiAgICAgICAgTmV3LUl0ZW0g
>> "%TEC_B64%" echo(LVBhdGggJFNjcmlwdDpMb2dGaWxlIC1JdGVtVHlwZSBGaWxlIC1Gb3JjZSB8IE91dC1OdWxsCiAg
>> "%TEC_B64%" echo(ICB9CiAgICBFc2NyZXZlci1JbmZvICJFc3RydXR1cmEgZGUgcGFzdGFzIHZlcmlmaWNhZGEgZW0g
>> "%TEC_B64%" echo(JFNjcmlwdDpCYXNlRGlyIgp9CgpmdW5jdGlvbiBDcmlhci1Qb250b1Jlc3RhdXJhY2FvIHsKICAg
>> "%TEC_B64%" echo(IGlmIChDb25maXJtYXItQWNhbyAiRGVzZWphIGNyaWFyIHVtIHBvbnRvIGRlIHJlc3RhdXJhY2Fv
>> "%TEC_B64%" echo(IGRvIHNpc3RlbWE/IikgewogICAgICAgIHRyeSB7CiAgICAgICAgICAgIEVuYWJsZS1Db21wdXRl
>> "%TEC_B64%" echo(clJlc3RvcmUgLURyaXZlICJDOlwiIC1FcnJvckFjdGlvbiBTdG9wCiAgICAgICAgICAgIENoZWNr
>> "%TEC_B64%" echo(cG9pbnQtQ29tcHV0ZXIgLURlc2NyaXB0aW9uICJQb250byBkZSByZXN0YXVyYWNhbyAtIFNjcmlw
>> "%TEC_B64%" echo(dCBtYW51dGVuY2FvICQoR2V0LURhdGUgLUZvcm1hdCAneXl5eS1NTS1kZCBISDptbScpIiAtUmVz
>> "%TEC_B64%" echo(dG9yZVBvaW50VHlwZSBBUFBMSUNBVElPTl9JTlNUQUxMCiAgICAgICAgICAgIEVzY3JldmVyLVN1
>> "%TEC_B64%" echo(Y2Vzc28gIlBvbnRvIGRlIHJlc3RhdXJhY2FvIGNyaWFkbyBjb20gc3VjZXNzby4iCiAgICAgICAg
>> "%TEC_B64%" echo(fSBjYXRjaCB7CiAgICAgICAgICAgIEVzY3JldmVyLUVycm8gIk5hbyBmb2kgcG9zc2l2ZWwgY3Jp
>> "%TEC_B64%" echo(YXIgcG9udG8gZGUgcmVzdGF1cmFjYW86ICQoJF8uRXhjZXB0aW9uLk1lc3NhZ2UpIgogICAgICAg
>> "%TEC_B64%" echo(ICAgICBFc2NyZXZlci1BdmlzbyAiVmVyaWZpcXVlIHNlIGEgUHJvdGVjYW8gZG8gU2lzdGVtYSBl
>> "%TEC_B64%" echo(c3RhIGhhYmlsaXRhZGEgZW0gQzoiCiAgICAgICAgfQogICAgfQp9CgpmdW5jdGlvbiBFeGVjdXRh
>> "%TEC_B64%" echo(ci1Db21hbmRvIHsKICAgIHBhcmFtKAogICAgICAgIFtzdHJpbmddJENvbWFuZG8sCiAgICAgICAg
>> "%TEC_B64%" echo(W3N0cmluZ10kRGVzY3JpY2FvLAogICAgICAgIFtzd2l0Y2hdJENyaXRpY28KICAgICkKICAgIEVz
>> "%TEC_B64%" echo(Y3JldmVyLUluZm8gIkV4ZWN1dGFuZG86ICREZXNjcmljYW8iCiAgICBFc2NyZXZlci1Mb2cgIltD
>> "%TEC_B64%" echo(T01BTkRPXSAkQ29tYW5kbyIKICAgIFdyaXRlLUhvc3QgIkNvbWFuZG86ICRDb21hbmRvIiAtRm9y
>> "%TEC_B64%" echo(ZWdyb3VuZENvbG9yIEdyYXkKICAgIGlmICgkU2NyaXB0OkRyeVJ1bikgewogICAgICAgIEVzY3Jl
>> "%TEC_B64%" echo(dmVyLUF2aXNvICJbRFJZLVJVTl0gQ29tYW5kbyBuYW8gZXhlY3V0YWRvIChtb2RvIHNpbXVsYWNh
>> "%TEC_B64%" echo(byBhdGl2bykuIgogICAgICAgIHJldHVybiAkbnVsbAogICAgfQogICAgaWYgKCRDcml0aWNvIC1h
>> "%TEC_B64%" echo(bmQgLW5vdCAoQ29uZmlybWFyLUFjYW8gIkNvbmZpcm1hIGEgZXhlY3XDp8OjbyBkZXN0ZSBjb21h
>> "%TEC_B64%" echo(bmRvPyIpKSB7CiAgICAgICAgcmV0dXJuICRudWxsCiAgICB9CiAgICB0cnkgewogICAgICAgICRj
>> "%TEC_B64%" echo(b21hbmRvUGFydHMgPSBAKCkKICAgICAgICAkdGVtcCA9ICcnCiAgICAgICAgJHF1b3RlQ2hhciA9
>> "%TEC_B64%" echo(ICRudWxsCiAgICAgICAgJHRva2VuU3RhcnRlZCA9ICRmYWxzZQogICAgICAgIGZvcmVhY2ggKCRj
>> "%TEC_B64%" echo(IGluICRDb21hbmRvLlRyaW0oKS5Ub0NoYXJBcnJheSgpKSB7CiAgICAgICAgICAgIGlmICgkcXVv
>> "%TEC_B64%" echo(dGVDaGFyIC1hbmQgJGMgLWVxICRxdW90ZUNoYXIpIHsgJHF1b3RlQ2hhciA9ICRudWxsOyBjb250
>> "%TEC_B64%" echo(aW51ZSB9CiAgICAgICAgICAgIGlmICgtbm90ICRxdW90ZUNoYXIgLWFuZCAoJGMgLWVxICciJyAt
>> "%TEC_B64%" echo(b3IgJGMgLWVxICInIikpIHsgJHF1b3RlQ2hhciA9ICRjOyAkdG9rZW5TdGFydGVkID0gJHRydWU7
>> "%TEC_B64%" echo(IGNvbnRpbnVlIH0KICAgICAgICAgICAgaWYgKCRjIC1lcSAnICcgLWFuZCAtbm90ICRxdW90ZUNo
>> "%TEC_B64%" echo(YXIpIHsgaWYgKCR0ZW1wIC1vciAkdG9rZW5TdGFydGVkKSB7ICRjb21hbmRvUGFydHMgKz0gJHRl
>> "%TEC_B64%" echo(bXA7ICR0ZW1wID0gJyc7ICR0b2tlblN0YXJ0ZWQgPSAkZmFsc2UgfTsgY29udGludWUgfQogICAg
>> "%TEC_B64%" echo(ICAgICAgICAkdGVtcCArPSAkYzsgJHRva2VuU3RhcnRlZCA9ICR0cnVlCiAgICAgICAgfQogICAg
>> "%TEC_B64%" echo(ICAgIGlmICgkdGVtcCAtb3IgJHRva2VuU3RhcnRlZCkgeyAkY29tYW5kb1BhcnRzICs9ICR0ZW1w
>> "%TEC_B64%" echo(IH0KICAgICAgICAkcHJvZ3JhbWEgPSAkY29tYW5kb1BhcnRzWzBdCiAgICAgICAgJGFyZ3VtZW50
>> "%TEC_B64%" echo(b3MgPSBpZiAoJGNvbWFuZG9QYXJ0cy5Db3VudCAtZ3QgMSkgeyAkY29tYW5kb1BhcnRzWzEuLigk
>> "%TEC_B64%" echo(Y29tYW5kb1BhcnRzLkNvdW50LTEpXSB9IGVsc2UgeyBAKCkgfQogICAgICAgICRMQVNURVhJVENP
>> "%TEC_B64%" echo(REUgPSAwCiAgICAgICAgJHJlc3VsdGFkbyA9ICYgJHByb2dyYW1hICRhcmd1bWVudG9zIDI+JjEK
>> "%TEC_B64%" echo(ICAgICAgICAkZXhpdENvZGUgPSAkTEFTVEVYSVRDT0RFCiAgICAgICAgaWYgKCRleGl0Q29kZSAt
>> "%TEC_B64%" echo(ZXEgMCkgewogICAgICAgICAgICBFc2NyZXZlci1TdWNlc3NvICIkRGVzY3JpY2FvIGNvbmNsdWlk
>> "%TEC_B64%" echo(by4iCiAgICAgICAgfSBlbHNlIHsKICAgICAgICAgICAgRXNjcmV2ZXItRXJybyAiJERlc2NyaWNh
>> "%TEC_B64%" echo(byBmYWxob3UgKGNvZGlnbyAkZXhpdENvZGUpLiIKICAgICAgICB9CiAgICAgICAgcmV0dXJuICRy
>> "%TEC_B64%" echo(ZXN1bHRhZG8KICAgIH0gY2F0Y2ggewogICAgICAgIEVzY3JldmVyLUVycm8gIkZhbGhhIGFvIGV4
>> "%TEC_B64%" echo(ZWN1dGFyICREZXNjcmljYW8gOiAkKCRfLkV4Y2VwdGlvbi5NZXNzYWdlKSIKICAgICAgICByZXR1
>> "%TEC_B64%" echo(cm4gJG51bGwKICAgIH0KfQoKZnVuY3Rpb24gVGVzdGFyLU1vZG9TaW11bGFjYW8gewogICAgcGFy
>> "%TEC_B64%" echo(YW0oW3N0cmluZ10kQWNhbykKICAgIGlmICgkU2NyaXB0OkRyeVJ1bikgewogICAgICAgIEVzY3Jl
>> "%TEC_B64%" echo(dmVyLUF2aXNvICJbRFJZLVJVTl0gQWNhbyBuYW8gZXhlY3V0YWRhIChtb2RvIHNpbXVsYWNhbyk6
>> "%TEC_B64%" echo(ICRBY2FvIgogICAgICAgIHJldHVybiAkdHJ1ZQogICAgfQogICAgcmV0dXJuICRmYWxzZQp9Cgpm
>> "%TEC_B64%" echo(dW5jdGlvbiBSZW1vdmVyLUl0ZW1TZWd1cm8gewogICAgcGFyYW0oCiAgICAgICAgW3N0cmluZ10k
>> "%TEC_B64%" echo(Q2FtaW5obywKICAgICAgICBbc3RyaW5nXSREZXNjcmljYW8KICAgICkKICAgIGlmIChUZXN0YXIt
>> "%TEC_B64%" echo(TW9kb1NpbXVsYWNhbyAkRGVzY3JpY2FvKSB7IHJldHVybiB9CiAgICBSZW1vdmUtSXRlbSAtUGF0
>> "%TEC_B64%" echo(aCAkQ2FtaW5obyAtUmVjdXJzZSAtRm9yY2UgLUVycm9yQWN0aW9uIFNpbGVudGx5Q29udGludWUK
>> "%TEC_B64%" echo(fQoKIyA9PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09
>> "%TEC_B64%" echo(PT09PT09PT0KIyBNw5NEVUxPIDEgLSBBVFVBTElaQcOHw5VFUwojID09PT09PT09PT09PT09PT09
>> "%TEC_B64%" echo(PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PQoKZnVuY3Rpb24gTWVu
>> "%TEC_B64%" echo(dS1BdHVhbGl6YWNvZXMgewogICAgZG8gewogICAgICAgIE1vc3RyYXItQ2FiZWNhbGhvCiAgICAg
>> "%TEC_B64%" echo(ICAgV3JpdGUtSG9zdCAiPT09IDEuIEFUVUFMSVpBw4fDlUVTIERPIFdJTkRPV1MsIFdJTkdFVCBF
>> "%TEC_B64%" echo(IENIT0NPTEFURVkgPT09IiAtRm9yZWdyb3VuZENvbG9yIFllbGxvdwogICAgICAgIFdyaXRlLUhv
>> "%TEC_B64%" echo(c3QgIiIKICAgICAgICBXcml0ZS1Ib3N0ICIgMS4gVmVyaWZpY2FyIGF0dWFsaXphw6fDtWVzIHBl
>> "%TEC_B64%" echo(bmRlbnRlcyBkbyBXaW5kb3dzIgogICAgICAgIFdyaXRlLUhvc3QgIiAyLiBNb3N0cmFyIGhpc3TD
>> "%TEC_B64%" echo(s3JpY28gZGUgYXR1YWxpemHDp8O1ZXMgaW5zdGFsYWRhcyIKICAgICAgICBXcml0ZS1Ib3N0ICIg
>> "%TEC_B64%" echo(My4gQWJyaXIgcGFpbmVsIGRvIFdpbmRvd3MgVXBkYXRlIgogICAgICAgIFdyaXRlLUhvc3QgIiA0
>> "%TEC_B64%" echo(LiBWZXJpZmljYXIgcmVpbmljaWFsaXphw6fDo28gcGVuZGVudGUiCiAgICAgICAgV3JpdGUtSG9z
>> "%TEC_B64%" echo(dCAiIDUuIEluZm9ybWHDp8O1ZXMgZG8gV2luZ2V0IgogICAgICAgIFdyaXRlLUhvc3QgIiA2LiBB
>> "%TEC_B64%" echo(dHVhbGl6YXIgZm9udGVzIGRvIFdpbmdldCIKICAgICAgICBXcml0ZS1Ib3N0ICIgNy4gTGlzdGFy
>> "%TEC_B64%" echo(IGFwbGljYXRpdm9zIGNvbSBhdHVhbGl6YcOnw6NvIHZpYSBXaW5nZXQiCiAgICAgICAgV3JpdGUt
>> "%TEC_B64%" echo(SG9zdCAiIDguIEF0dWFsaXphciB0b2RvcyBvcyBhcGxpY2F0aXZvcyB2aWEgV2luZ2V0IChub3Jt
>> "%TEC_B64%" echo(YWwpIgogICAgICAgIFdyaXRlLUhvc3QgIiA5LiBBdHVhbGl6YXIgdG9kb3Mgb3MgYXBsaWNhdGl2
>> "%TEC_B64%" echo(b3MgdmlhIFdpbmdldCAoc2lsZW5jaW9zbykiCiAgICAgICAgV3JpdGUtSG9zdCAiMTAuIEluZm9y
>> "%TEC_B64%" echo(bWHDp8O1ZXMgZG8gQ2hvY29sYXRleSIKICAgICAgICBXcml0ZS1Ib3N0ICIxMS4gTGlzdGFyIHBh
>> "%TEC_B64%" echo(Y290ZXMgQ2hvY29sYXRleSBkZXNhdHVhbGl6YWRvcyIKICAgICAgICBXcml0ZS1Ib3N0ICIxMi4g
>> "%TEC_B64%" echo(QXR1YWxpemFyIHRvZG9zIG9zIHBhY290ZXMgQ2hvY29sYXRleSIKICAgICAgICBXcml0ZS1Ib3N0
>> "%TEC_B64%" echo(ICIxMy4gQXR1YWxpemFyIG8gcHLDs3ByaW8gQ2hvY29sYXRleSIKICAgICAgICBXcml0ZS1Ib3N0
>> "%TEC_B64%" echo(ICIxNC4gVmVyaWZpY2FyIGUgY29ycmlnaXIgV2luZG93cyBVcGRhdGUiCiAgICAgICAgV3JpdGUt
>> "%TEC_B64%" echo(SG9zdCAiMTUuIE1vc3RyYXIgcmVzdW1vIGRhcyBhdHVhbGl6YcOnw7VlcyAobG9nIGRlIGhvamUp
>> "%TEC_B64%" echo(IgogICAgICAgIFdyaXRlLUhvc3QgIiAwLiBWb2x0YXIgYW8gbWVudSBwcmluY2lwYWwiCiAgICAg
>> "%TEC_B64%" echo(ICAgV3JpdGUtSG9zdCAiIgogICAgICAgICRvcGNhbyA9IFJlYWQtSG9zdCAiRXNjb2xoYSB1bWEg
>> "%TEC_B64%" echo(b3DDp8OjbyIKICAgICAgICBpZiAoJG51bGwgLWVxICRvcGNhbyAtYW5kIFtDb25zb2xlXTo6SXNJ
>> "%TEC_B64%" echo(bnB1dFJlZGlyZWN0ZWQpIHsgYnJlYWsgfQoKICAgICAgICBzd2l0Y2ggKCRvcGNhbykgewogICAg
>> "%TEC_B64%" echo(ICAgICAgICAiMSIgewogICAgICAgICAgICAgICAgRXNjcmV2ZXItSW5mbyAiVmVyaWZpY2FuZG8g
>> "%TEC_B64%" echo(YXR1YWxpemHDp8O1ZXMgcGVuZGVudGVzLi4uIgogICAgICAgICAgICAgICAgdHJ5IHsKICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAkdXBkYXRlU2Vzc2lvbiA9IE5ldy1PYmplY3QgLUNvbU9iamVjdCBNaWNy
>> "%TEC_B64%" echo(b3NvZnQuVXBkYXRlLlNlc3Npb24KICAgICAgICAgICAgICAgICAgICAkdXBkYXRlU2VhcmNoZXIg
>> "%TEC_B64%" echo(PSAkdXBkYXRlU2Vzc2lvbi5DcmVhdGVVcGRhdGVTZWFyY2hlcigpCiAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgJHNlYXJjaFJlc3VsdCA9ICR1cGRhdGVTZWFyY2hlci5TZWFyY2goIklzSW5zdGFsbGVkPTAi
>> "%TEC_B64%" echo(KQogICAgICAgICAgICAgICAgICAgIGlmICgkc2VhcmNoUmVzdWx0LlVwZGF0ZXMuQ291bnQgLWVx
>> "%TEC_B64%" echo(IDApIHsKICAgICAgICAgICAgICAgICAgICAgICAgRXNjcmV2ZXItU3VjZXNzbyAiTmVuaHVtYSBh
>> "%TEC_B64%" echo(dHVhbGl6YWNhbyBwZW5kZW50ZSBlbmNvbnRyYWRhLiIKICAgICAgICAgICAgICAgICAgICB9IGVs
>> "%TEC_B64%" echo(c2UgewogICAgICAgICAgICAgICAgICAgICAgICBXcml0ZS1Ib3N0ICJBdHVhbGl6YcOnw7VlcyBw
>> "%TEC_B64%" echo(ZW5kZW50ZXM6IiAtRm9yZWdyb3VuZENvbG9yIFllbGxvdwogICAgICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICBmb3IgKCRpID0gMDsgJGkgLWx0ICRzZWFyY2hSZXN1bHQuVXBkYXRlcy5Db3VudDsgJGkrKykg
>> "%TEC_B64%" echo(ewogICAgICAgICAgICAgICAgICAgICAgICAgICAgV3JpdGUtSG9zdCAiICAtICQoJHNlYXJjaFJl
>> "%TEC_B64%" echo(c3VsdC5VcGRhdGVzWyRpXS5UaXRsZSkiIC1Gb3JlZ3JvdW5kQ29sb3IgV2hpdGUKICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgfQogICAgICAgICAgICAgICAgICAgICAgICBFc2NyZXZlci1JbmZvICIk
>> "%TEC_B64%" echo(KCRzZWFyY2hSZXN1bHQuVXBkYXRlcy5Db3VudCkgYXR1YWxpemFjYW8ob2VzKSBwZW5kZW50ZShz
>> "%TEC_B64%" echo(KS4iCiAgICAgICAgICAgICAgICAgICAgfQogICAgICAgICAgICAgICAgfSBjYXRjaCB7CiAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgRXNjcmV2ZXItRXJybyAiTmFvIGZvaSBwb3NzaXZlbCB2ZXJpZmljYXIg
>> "%TEC_B64%" echo(YXR1YWxpemFjb2VzOiAkKCRfLkV4Y2VwdGlvbi5NZXNzYWdlKSIKICAgICAgICAgICAgICAgIH0K
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgIFBhdXNhcgogICAgICAgICAgICB9CiAgICAgICAgICAgICIyIiB7CiAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICBFc2NyZXZlci1JbmZvICJCdXNjYW5kbyBoaXN0b3JpY28gZGUgYXR1YWxp
>> "%TEC_B64%" echo(emFjb2VzICh1bHRpbWFzIDIwKS4uLiIKICAgICAgICAgICAgICAgIHRyeSB7CiAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgJHNlc3Npb24gPSBOZXctT2JqZWN0IC1Db21PYmplY3QgTWljcm9zb2Z0LlVwZGF0
>> "%TEC_B64%" echo(ZS5TZXNzaW9uCiAgICAgICAgICAgICAgICAgICAgJHNlYXJjaGVyID0gJHNlc3Npb24uQ3JlYXRl
>> "%TEC_B64%" echo(VXBkYXRlU2VhcmNoZXIoKQogICAgICAgICAgICAgICAgICAgICRoaXN0b3J5ID0gJHNlYXJjaGVy
>> "%TEC_B64%" echo(LlF1ZXJ5SGlzdG9yeSgwLCAyMCkKICAgICAgICAgICAgICAgICAgICBmb3JlYWNoICgkZW50cnkg
>> "%TEC_B64%" echo(aW4gJGhpc3RvcnkpIHsKICAgICAgICAgICAgICAgICAgICAgICAgJGRhdGEgPSAkZW50cnkuRGF0
>> "%TEC_B64%" echo(ZQogICAgICAgICAgICAgICAgICAgICAgICAkdGl0dWxvID0gJGVudHJ5LlRpdGxlCiAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgIFdyaXRlLUhvc3QgIiRkYXRhIC0gJHRpdHVsbyIgLUZvcmVncm91bmRD
>> "%TEC_B64%" echo(b2xvciBXaGl0ZQogICAgICAgICAgICAgICAgICAgIH0KICAgICAgICAgICAgICAgIH0gY2F0Y2gg
>> "%TEC_B64%" echo(ewogICAgICAgICAgICAgICAgICAgIEVzY3JldmVyLUVycm8gIk5hbyBmb2kgcG9zc2l2ZWwgb2J0
>> "%TEC_B64%" echo(ZXIgaGlzdG9yaWNvOiAkKCRfLkV4Y2VwdGlvbi5NZXNzYWdlKSIKICAgICAgICAgICAgICAgIH0K
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgIFBhdXNhcgogICAgICAgICAgICB9CiAgICAgICAgICAgICIzIiB7CiAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICBFc2NyZXZlci1JbmZvICJBYnJpbmRvIHBhaW5lbCBkbyBXaW5kb3dzIFVw
>> "%TEC_B64%" echo(ZGF0ZS4uLiIKICAgICAgICAgICAgICAgIFN0YXJ0LVByb2Nlc3MgbXMtc2V0dGluZ3M6d2luZG93
>> "%TEC_B64%" echo(c3VwZGF0ZQogICAgICAgICAgICAgICAgUGF1c2FyCiAgICAgICAgICAgIH0KICAgICAgICAgICAg
>> "%TEC_B64%" echo(IjQiIHsKICAgICAgICAgICAgICAgIFRlc3Rhci1SZWJvb3RQZW5kZW50ZQogICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgUGF1c2FyCiAgICAgICAgICAgIH0KICAgICAgICAgICAgIjUiIHsKICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(IGlmIChUZXN0YXItQ29tYW5kbyAid2luZ2V0IikgewogICAgICAgICAgICAgICAgICAgIEVzY3Jl
>> "%TEC_B64%" echo(dmVyLUluZm8gIldpbmdldCBpbnN0YWxhZG8uIEV4aWJpbmRvIGluZm9ybWFjb2VzLi4uIgogICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgIHdpbmdldCAtLXZlcnNpb24KICAgICAgICAgICAgICAgICAgICBXcml0
>> "%TEC_B64%" echo(ZS1Ib3N0ICIiCiAgICAgICAgICAgICAgICAgICAgd2luZ2V0IC0taW5mbwogICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgIEVzY3JldmVyLUxvZyAiW0lORk9dIFdpbmdldCB2ZXJzYW8gb2J0aWRhLiIKICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgIH0gZWxzZSB7CiAgICAgICAgICAgICAgICAgICAgRXNjcmV2ZXItQXZpc28gIldp
>> "%TEC_B64%" echo(bmdldCBuYW8gZXN0YSBpbnN0YWxhZG8gbmVzdGUgc2lzdGVtYS4iCiAgICAgICAgICAgICAgICB9
>> "%TEC_B64%" echo(CiAgICAgICAgICAgICAgICBQYXVzYXIKICAgICAgICAgICAgfQogICAgICAgICAgICAiNiIgewog
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgaWYgKFRlc3Rhci1Db21hbmRvICJ3aW5nZXQiKSB7CiAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgRXNjcmV2ZXItSW5mbyAiQXR1YWxpemFuZG8gZm9udGVzIGRvIFdpbmdldC4uLiIK
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICBFeGVjdXRhci1Db21hbmRvIC1Db21hbmRvICJ3aW5nZXQgc291
>> "%TEC_B64%" echo(cmNlIHVwZGF0ZSIgLURlc2NyaWNhbyAiQXR1YWxpemFjYW8gZGUgZm9udGVzIFdpbmdldCIKICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgIH0gZWxzZSB7CiAgICAgICAgICAgICAgICAgICAgRXNjcmV2ZXItRXJybyAi
>> "%TEC_B64%" echo(V2luZ2V0IG5hbyBlc3RhIGluc3RhbGFkby4iCiAgICAgICAgICAgICAgICB9CiAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICBQYXVzYXIKICAgICAgICAgICAgfQogICAgICAgICAgICAiNyIgewogICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgaWYgKFRlc3Rhci1Db21hbmRvICJ3aW5nZXQiKSB7CiAgICAgICAgICAgICAgICAgICAgRXNj
>> "%TEC_B64%" echo(cmV2ZXItSW5mbyAiTGlzdGFuZG8gYXR1YWxpemFjb2VzIGRpc3Bvbml2ZWlzIHZpYSBXaW5nZXQu
>> "%TEC_B64%" echo(Li4iCiAgICAgICAgICAgICAgICAgICAgd2luZ2V0IHVwZ3JhZGUKICAgICAgICAgICAgICAgIH0g
>> "%TEC_B64%" echo(ZWxzZSB7CiAgICAgICAgICAgICAgICAgICAgRXNjcmV2ZXItRXJybyAiV2luZ2V0IG5hbyBlc3Rh
>> "%TEC_B64%" echo(IGluc3RhbGFkby4iCiAgICAgICAgICAgICAgICB9CiAgICAgICAgICAgICAgICBQYXVzYXIKICAg
>> "%TEC_B64%" echo(ICAgICAgICAgfQogICAgICAgICAgICAiOCIgewogICAgICAgICAgICAgICAgaWYgKFRlc3Rhci1D
>> "%TEC_B64%" echo(b21hbmRvICJ3aW5nZXQiKSB7CiAgICAgICAgICAgICAgICAgICAgaWYgKENvbmZpcm1hci1BY2Fv
>> "%TEC_B64%" echo(ICJEZXNlamEgYXR1YWxpemFyIFRPRE9TIG9zIGFwbGljYXRpdm9zIHZpYSBXaW5nZXQ/Iikgewog
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICAgICBFc2NyZXZlci1JbmZvICJBVEVOQ0FPOiBBbGd1bnMgaW5z
>> "%TEC_B64%" echo(dGFsYWRvcmVzIHBvZGVtIHNvbGljaXRhciByZWluaWNpYWxpemFjYW8uIgogICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAkcmVzdWx0YWRvID0gRXhlY3V0YXItQXR1YWxpemFjYW9Db21Mb2cgLUNvbWFu
>> "%TEC_B64%" echo(ZG8gIndpbmdldCB1cGdyYWRlIC0tYWxsIC0tYWNjZXB0LXBhY2thZ2UtYWdyZWVtZW50cyAtLWFj
>> "%TEC_B64%" echo(Y2VwdC1zb3VyY2UtYWdyZWVtZW50cyIgLUZlcnJhbWVudGEgIldpbmdldCIKICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgaWYgKCRyZXN1bHRhZG8uU3RhdHVzIC1lcSAiRHJ5UnVuIikgeyAkU2NyaXB0
>> "%TEC_B64%" echo(OlJlc3Vtb0F0dWFsaXphY29lcy5XaW5nZXREcnlSdW4rKyB9CiAgICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgIGVsc2VpZiAoJHJlc3VsdGFkby5TdGF0dXMgLWVxICJTdWNlc3NvIiAtb3IgJHJlc3VsdGFk
>> "%TEC_B64%" echo(by5QcmVjaXNhUmVib290KSB7ICRTY3JpcHQ6UmVzdW1vQXR1YWxpemFjb2VzLldpbmdldE9rKysg
>> "%TEC_B64%" echo(fQogICAgICAgICAgICAgICAgICAgICAgICBlbHNlIHsgJFNjcmlwdDpSZXN1bW9BdHVhbGl6YWNv
>> "%TEC_B64%" echo(ZXMuV2luZ2V0RmFsaGErKyB9CiAgICAgICAgICAgICAgICAgICAgICAgIGlmICgkcmVzdWx0YWRv
>> "%TEC_B64%" echo(LlByZWNpc2FSZWJvb3QpIHsgJFNjcmlwdDpSZXN1bW9BdHVhbGl6YWNvZXMuUHJlY2lzYVJlYm9v
>> "%TEC_B64%" echo(dCA9ICR0cnVlIH0KICAgICAgICAgICAgICAgICAgICAgICAgRXNjcmV2ZXItSW5mbyAiTG9nIHNh
>> "%TEC_B64%" echo(bHZvIGVtICRTY3JpcHQ6VXBkYXRlTG9nRmlsZSIKICAgICAgICAgICAgICAgICAgICB9CiAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICB9IGVsc2UgewogICAgICAgICAgICAgICAgICAgIEVzY3JldmVyLUVycm8gIldp
>> "%TEC_B64%" echo(bmdldCBuYW8gZXN0YSBpbnN0YWxhZG8uIgogICAgICAgICAgICAgICAgfQogICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgUGF1c2FyCiAgICAgICAgICAgIH0KICAgICAgICAgICAgIjkiIHsKICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(IGlmIChUZXN0YXItQ29tYW5kbyAid2luZ2V0IikgewogICAgICAgICAgICAgICAgICAgIGlmIChD
>> "%TEC_B64%" echo(b25maXJtYXItQWNhbyAiRGVzZWphIGF0dWFsaXphciB0b2RvcyBvcyBhcGxpY2F0aXZvcyB2aWEg
>> "%TEC_B64%" echo(V2luZ2V0IGVtIG1vZG8gc2lsZW5jaW9zbz8iKSB7CiAgICAgICAgICAgICAgICAgICAgICAgICRy
>> "%TEC_B64%" echo(ZXN1bHRhZG8gPSBFeGVjdXRhci1BdHVhbGl6YWNhb0NvbUxvZyAtQ29tYW5kbyAid2luZ2V0IHVw
>> "%TEC_B64%" echo(Z3JhZGUgLS1hbGwgLS1zaWxlbnQgLS1hY2NlcHQtcGFja2FnZS1hZ3JlZW1lbnRzIC0tYWNjZXB0
>> "%TEC_B64%" echo(LXNvdXJjZS1hZ3JlZW1lbnRzIiAtRmVycmFtZW50YSAiV2luZ2V0IChzaWxlbmNpb3NvKSIKICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICAgaWYgKCRyZXN1bHRhZG8uU3RhdHVzIC1lcSAiRHJ5UnVuIikg
>> "%TEC_B64%" echo(eyAkU2NyaXB0OlJlc3Vtb0F0dWFsaXphY29lcy5XaW5nZXREcnlSdW4rKyB9CiAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgIGVsc2VpZiAoJHJlc3VsdGFkby5TdGF0dXMgLWVxICJTdWNlc3NvIiAtb3Ig
>> "%TEC_B64%" echo(JHJlc3VsdGFkby5QcmVjaXNhUmVib290KSB7ICRTY3JpcHQ6UmVzdW1vQXR1YWxpemFjb2VzLldp
>> "%TEC_B64%" echo(bmdldE9rKysgfQogICAgICAgICAgICAgICAgICAgICAgICBlbHNlIHsgJFNjcmlwdDpSZXN1bW9B
>> "%TEC_B64%" echo(dHVhbGl6YWNvZXMuV2luZ2V0RmFsaGErKyB9CiAgICAgICAgICAgICAgICAgICAgICAgIGlmICgk
>> "%TEC_B64%" echo(cmVzdWx0YWRvLlByZWNpc2FSZWJvb3QpIHsgJFNjcmlwdDpSZXN1bW9BdHVhbGl6YWNvZXMuUHJl
>> "%TEC_B64%" echo(Y2lzYVJlYm9vdCA9ICR0cnVlIH0KICAgICAgICAgICAgICAgICAgICAgICAgRXNjcmV2ZXItSW5m
>> "%TEC_B64%" echo(byAiTG9nIHNhbHZvIGVtICRTY3JpcHQ6VXBkYXRlTG9nRmlsZSIKICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICB9CiAgICAgICAgICAgICAgICB9IGVsc2UgewogICAgICAgICAgICAgICAgICAgIEVzY3JldmVy
>> "%TEC_B64%" echo(LUVycm8gIldpbmdldCBuYW8gZXN0YSBpbnN0YWxhZG8uIgogICAgICAgICAgICAgICAgfQogICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgUGF1c2FyCiAgICAgICAgICAgIH0KICAgICAgICAgICAgIjEwIiB7CiAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICBpZiAoVGVzdGFyLUNvbWFuZG8gImNob2NvIikgewogICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgIEVzY3JldmVyLUluZm8gIkNob2NvbGF0ZXkgaW5zdGFsYWRvLiBWZXJzYW86IgogICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgIGNob2NvIC0tdmVyc2lvbgogICAgICAgICAgICAgICAgfSBlbHNlIHsKICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICBFc2NyZXZlci1BdmlzbyAiQ2hvY29sYXRleSBuYW8gZXN0YSBpbnN0
>> "%TEC_B64%" echo(YWxhZG8gbmVzdGUgc2lzdGVtYS4iCiAgICAgICAgICAgICAgICB9CiAgICAgICAgICAgICAgICBQ
>> "%TEC_B64%" echo(YXVzYXIKICAgICAgICAgICAgfQogICAgICAgICAgICAiMTEiIHsKICAgICAgICAgICAgICAgIGlm
>> "%TEC_B64%" echo(IChUZXN0YXItQ29tYW5kbyAiY2hvY28iKSB7CiAgICAgICAgICAgICAgICAgICAgRXNjcmV2ZXIt
>> "%TEC_B64%" echo(SW5mbyAiTGlzdGFuZG8gcGFjb3RlcyBDaG9jb2xhdGV5IGRlc2F0dWFsaXphZG9zLi4uIgogICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgIGNob2NvIG91dGRhdGVkCiAgICAgICAgICAgICAgICB9IGVsc2Ugewog
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgIEVzY3JldmVyLUVycm8gIkNob2NvbGF0ZXkgbmFvIGVzdGEgaW5z
>> "%TEC_B64%" echo(dGFsYWRvLiIKICAgICAgICAgICAgICAgIH0KICAgICAgICAgICAgICAgIFBhdXNhcgogICAgICAg
>> "%TEC_B64%" echo(ICAgICB9CiAgICAgICAgICAgICIxMiIgewogICAgICAgICAgICAgICAgaWYgKFRlc3Rhci1Db21h
>> "%TEC_B64%" echo(bmRvICJjaG9jbyIpIHsKICAgICAgICAgICAgICAgICAgICBpZiAoQ29uZmlybWFyLUFjYW8gIkRl
>> "%TEC_B64%" echo(c2VqYSBhdHVhbGl6YXIgVE9ET1Mgb3MgcGFjb3RlcyBDaG9jb2xhdGV5PyIpIHsKICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgJHJlc3VsdGFkbyA9IEV4ZWN1dGFyLUF0dWFsaXphY2FvQ29tTG9nIC1D
>> "%TEC_B64%" echo(b21hbmRvICJjaG9jbyB1cGdyYWRlIGFsbCAteSIgLUZlcnJhbWVudGEgIkNob2NvbGF0ZXkgKHRv
>> "%TEC_B64%" echo(ZG9zKSIKICAgICAgICAgICAgICAgICAgICAgICAgaWYgKCRyZXN1bHRhZG8uU3RhdHVzIC1lcSAi
>> "%TEC_B64%" echo(RHJ5UnVuIikgeyAkU2NyaXB0OlJlc3Vtb0F0dWFsaXphY29lcy5DaG9jb0RyeVJ1bisrIH0KICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICAgZWxzZWlmICgkcmVzdWx0YWRvLlN0YXR1cyAtZXEgIlN1Y2Vz
>> "%TEC_B64%" echo(c28iIC1vciAkcmVzdWx0YWRvLlByZWNpc2FSZWJvb3QpIHsgJFNjcmlwdDpSZXN1bW9BdHVhbGl6
>> "%TEC_B64%" echo(YWNvZXMuQ2hvY29PaysrIH0KICAgICAgICAgICAgICAgICAgICAgICAgZWxzZSB7ICRTY3JpcHQ6
>> "%TEC_B64%" echo(UmVzdW1vQXR1YWxpemFjb2VzLkNob2NvRmFsaGErKyB9CiAgICAgICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(IGlmICgkcmVzdWx0YWRvLlByZWNpc2FSZWJvb3QpIHsgJFNjcmlwdDpSZXN1bW9BdHVhbGl6YWNv
>> "%TEC_B64%" echo(ZXMuUHJlY2lzYVJlYm9vdCA9ICR0cnVlIH0KICAgICAgICAgICAgICAgICAgICAgICAgRXNjcmV2
>> "%TEC_B64%" echo(ZXItSW5mbyAiTG9nIHNhbHZvIGVtICRTY3JpcHQ6VXBkYXRlTG9nRmlsZSIKICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICB9CiAgICAgICAgICAgICAgICB9IGVsc2UgewogICAgICAgICAgICAgICAgICAgIEVz
>> "%TEC_B64%" echo(Y3JldmVyLUVycm8gIkNob2NvbGF0ZXkgbmFvIGVzdGEgaW5zdGFsYWRvLiIKICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgIH0KICAgICAgICAgICAgICAgIFBhdXNhcgogICAgICAgICAgICB9CiAgICAgICAgICAgICIx
>> "%TEC_B64%" echo(MyIgewogICAgICAgICAgICAgICAgaWYgKFRlc3Rhci1Db21hbmRvICJjaG9jbyIpIHsKICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICBpZiAoQ29uZmlybWFyLUFjYW8gIkRlc2VqYSBhdHVhbGl6YXIgbyBwcm9w
>> "%TEC_B64%" echo(cmlvIENob2NvbGF0ZXk/IikgewogICAgICAgICAgICAgICAgICAgICAgICAkcmVzdWx0YWRvID0g
>> "%TEC_B64%" echo(RXhlY3V0YXItQXR1YWxpemFjYW9Db21Mb2cgLUNvbWFuZG8gImNob2NvIHVwZ3JhZGUgY2hvY29s
>> "%TEC_B64%" echo(YXRleSAteSIgLUZlcnJhbWVudGEgIkNob2NvbGF0ZXkgKHByb3ByaW8pIgogICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICBpZiAoJHJlc3VsdGFkby5TdGF0dXMgLWVxICJEcnlSdW4iKSB7ICRTY3JpcHQ6
>> "%TEC_B64%" echo(UmVzdW1vQXR1YWxpemFjb2VzLkNob2NvRHJ5UnVuKysgfQogICAgICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICBlbHNlaWYgKCRyZXN1bHRhZG8uU3RhdHVzIC1lcSAiU3VjZXNzbyIgLW9yICRyZXN1bHRhZG8u
>> "%TEC_B64%" echo(UHJlY2lzYVJlYm9vdCkgeyAkU2NyaXB0OlJlc3Vtb0F0dWFsaXphY29lcy5DaG9jb09rKysgfQog
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICAgICBlbHNlIHsgJFNjcmlwdDpSZXN1bW9BdHVhbGl6YWNvZXMu
>> "%TEC_B64%" echo(Q2hvY29GYWxoYSsrIH0KICAgICAgICAgICAgICAgICAgICAgICAgaWYgKCRyZXN1bHRhZG8uUHJl
>> "%TEC_B64%" echo(Y2lzYVJlYm9vdCkgeyAkU2NyaXB0OlJlc3Vtb0F0dWFsaXphY29lcy5QcmVjaXNhUmVib290ID0g
>> "%TEC_B64%" echo(JHRydWUgfQogICAgICAgICAgICAgICAgICAgICAgICBFc2NyZXZlci1JbmZvICJMb2cgc2Fsdm8g
>> "%TEC_B64%" echo(ZW0gJFNjcmlwdDpVcGRhdGVMb2dGaWxlIgogICAgICAgICAgICAgICAgICAgIH0KICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgIH0gZWxzZSB7CiAgICAgICAgICAgICAgICAgICAgRXNjcmV2ZXItRXJybyAiQ2hvY29s
>> "%TEC_B64%" echo(YXRleSBuYW8gZXN0YSBpbnN0YWxhZG8uIgogICAgICAgICAgICAgICAgfQogICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgUGF1c2FyCiAgICAgICAgICAgIH0KICAgICAgICAgICAgIjE0IiB7CiAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICBFc2NyZXZlci1JbmZvICJWZXJpZmljYW5kbyBzZXJ2aWNvcyBkbyBXaW5kb3dzIFVwZGF0ZS4u
>> "%TEC_B64%" echo(LiIKICAgICAgICAgICAgICAgICRzdmNzID0gQCgid3VhdXNlcnYiLCAiYml0cyIsICJjcnlwdHN2
>> "%TEC_B64%" echo(YyIsICJtc2lzZXJ2ZXIiLCAidXNvc3ZjIiwgIldhYVNNZWRpY1N2YyIpCiAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICBmb3JlYWNoICgkc3ZjIGluICRzdmNzKSB7CiAgICAgICAgICAgICAgICAgICAgJHN0YXR1cyA9
>> "%TEC_B64%" echo(IEdldC1TZXJ2aWNlIC1OYW1lICRzdmMgLUVycm9yQWN0aW9uIFNpbGVudGx5Q29udGludWUKICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICBpZiAoJHN0YXR1cykgewogICAgICAgICAgICAgICAgICAgICAgICBX
>> "%TEC_B64%" echo(cml0ZS1Ib3N0ICIgICRzdmMgOiAkKCRzdGF0dXMuU3RhdHVzKSIgLUZvcmVncm91bmRDb2xvciBX
>> "%TEC_B64%" echo(aGl0ZQogICAgICAgICAgICAgICAgICAgIH0gZWxzZSB7CiAgICAgICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(IFdyaXRlLUhvc3QgIiAgJHN2YyA6IE5hbyBlbmNvbnRyYWRvIiAtRm9yZWdyb3VuZENvbG9yIEdy
>> "%TEC_B64%" echo(YXkKICAgICAgICAgICAgICAgICAgICB9CiAgICAgICAgICAgICAgICB9CiAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICBpZiAoKENvbmZpcm1hci1BY2FvICJEZXNlamEgcmVpbmljaWFyIHRvZG9zIG9zIHNlcnZpY29z
>> "%TEC_B64%" echo(IGRvIFdpbmRvd3MgVXBkYXRlPyIpIC1hbmQgKC1ub3QgKFRlc3Rhci1Nb2RvU2ltdWxhY2FvICJS
>> "%TEC_B64%" echo(ZWluaWNpYXIgc2Vydmljb3MgZG8gV2luZG93cyBVcGRhdGUiKSkpIHsKICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICBmb3JlYWNoICgkc3ZjIGluICRzdmNzKSB7CiAgICAgICAgICAgICAgICAgICAgICAgICRz
>> "%TEC_B64%" echo(ID0gR2V0LVNlcnZpY2UgLU5hbWUgJHN2YyAtRXJyb3JBY3Rpb24gU2lsZW50bHlDb250aW51ZQog
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICAgICBpZiAoJHMgLWFuZCAkcy5TdGF0dXMgLWVxICJSdW5uaW5n
>> "%TEC_B64%" echo(IikgewogICAgICAgICAgICAgICAgICAgICAgICAgICAgUmVzdGFydC1TZXJ2aWNlIC1OYW1lICRz
>> "%TEC_B64%" echo(dmMgLUZvcmNlCiAgICAgICAgICAgICAgICAgICAgICAgICAgICBFc2NyZXZlci1JbmZvICJTZXJ2
>> "%TEC_B64%" echo(aWNvICRzdmMgcmVpbmljaWFkby4iCiAgICAgICAgICAgICAgICAgICAgICAgIH0gZWxzZWlmICgk
>> "%TEC_B64%" echo(cykgewogICAgICAgICAgICAgICAgICAgICAgICAgICAgU3RhcnQtU2VydmljZSAtTmFtZSAkc3Zj
>> "%TEC_B64%" echo(CiAgICAgICAgICAgICAgICAgICAgICAgICAgICBFc2NyZXZlci1JbmZvICJTZXJ2aWNvICRzdmMg
>> "%TEC_B64%" echo(aW5pY2lhZG8uIgogICAgICAgICAgICAgICAgICAgICAgICB9CiAgICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(fQogICAgICAgICAgICAgICAgICAgIEVzY3JldmVyLVN1Y2Vzc28gIlNlcnZpY29zIGRvIFdpbmRv
>> "%TEC_B64%" echo(d3MgVXBkYXRlIHJlaW5pY2lhZG9zIGUgdmVyaWZpY2Fkb3MuIgogICAgICAgICAgICAgICAgfQog
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgUGF1c2FyCiAgICAgICAgICAgIH0KICAgICAgICAgICAgIjE1IiB7CiAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICBFc2NyZXZlci1JbmZvICJSZXN1bW8gZGFzIGF0dWFsaXphY29lcyBkZXN0
>> "%TEC_B64%" echo(YSBzZXNzYW86IgogICAgICAgICAgICAgICAgV3JpdGUtSG9zdCAiIgogICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(V3JpdGUtSG9zdCAiV2luZ2V0ICAgICAtIFN1Y2Vzc286ICQoJFNjcmlwdDpSZXN1bW9BdHVhbGl6
>> "%TEC_B64%" echo(YWNvZXMuV2luZ2V0T2spIHwgRmFsaGE6ICQoJFNjcmlwdDpSZXN1bW9BdHVhbGl6YWNvZXMuV2lu
>> "%TEC_B64%" echo(Z2V0RmFsaGEpIHwgU2ltdWxhZG86ICQoJFNjcmlwdDpSZXN1bW9BdHVhbGl6YWNvZXMuV2luZ2V0
>> "%TEC_B64%" echo(RHJ5UnVuKSIgLUZvcmVncm91bmRDb2xvciBXaGl0ZQogICAgICAgICAgICAgICAgV3JpdGUtSG9z
>> "%TEC_B64%" echo(dCAiQ2hvY29sYXRleSAtIFN1Y2Vzc286ICQoJFNjcmlwdDpSZXN1bW9BdHVhbGl6YWNvZXMuQ2hv
>> "%TEC_B64%" echo(Y29PaykgfCBGYWxoYTogJCgkU2NyaXB0OlJlc3Vtb0F0dWFsaXphY29lcy5DaG9jb0ZhbGhhKSB8
>> "%TEC_B64%" echo(IFNpbXVsYWRvOiAkKCRTY3JpcHQ6UmVzdW1vQXR1YWxpemFjb2VzLkNob2NvRHJ5UnVuKSIgLUZv
>> "%TEC_B64%" echo(cmVncm91bmRDb2xvciBXaGl0ZQogICAgICAgICAgICAgICAgaWYgKCRTY3JpcHQ6UmVzdW1vQXR1
>> "%TEC_B64%" echo(YWxpemFjb2VzLlByZWNpc2FSZWJvb3QpIHsKICAgICAgICAgICAgICAgICAgICBXcml0ZS1Ib3N0
>> "%TEC_B64%" echo(ICJSRUlOSUNJQUxJWkFDQU8gUEVOREVOVEUgZGV0ZWN0YWRhIGVtIHVtYSBvdSBtYWlzIGF0dWFs
>> "%TEC_B64%" echo(aXphY29lcy4iIC1Gb3JlZ3JvdW5kQ29sb3IgUmVkCiAgICAgICAgICAgICAgICB9IGVsc2Ugewog
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgIFdyaXRlLUhvc3QgIk5lbmh1bWEgcmVpbmljaWFsaXphY2FvIHBl
>> "%TEC_B64%" echo(bmRlbnRlIGRldGVjdGFkYSBuYXMgYXR1YWxpemFjb2VzLiIgLUZvcmVncm91bmRDb2xvciBHcmVl
>> "%TEC_B64%" echo(bgogICAgICAgICAgICAgICAgfQogICAgICAgICAgICAgICAgV3JpdGUtSG9zdCAiIgogICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgRXNjcmV2ZXItSW5mbyAiTG9nIGNvbXBsZXRvIGVtOiAkU2NyaXB0OlVwZGF0ZUxv
>> "%TEC_B64%" echo(Z0ZpbGUiCiAgICAgICAgICAgICAgICBpZiAoVGVzdC1QYXRoICRTY3JpcHQ6VXBkYXRlTG9nRmls
>> "%TEC_B64%" echo(ZSkgewogICAgICAgICAgICAgICAgICAgIGlmIChDb25maXJtYXItQWNhbyAiRGVzZWphIGV4aWJp
>> "%TEC_B64%" echo(ciBvIGxvZyBkZSBhdHVhbGl6YWNvZXM/IikgewogICAgICAgICAgICAgICAgICAgICAgICBHZXQt
>> "%TEC_B64%" echo(Q29udGVudCAkU2NyaXB0OlVwZGF0ZUxvZ0ZpbGUKICAgICAgICAgICAgICAgICAgICB9CiAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICB9CiAgICAgICAgICAgICAgICBQYXVzYXIKICAgICAgICAgICAgfQogICAgICAg
>> "%TEC_B64%" echo(ICAgICBkZWZhdWx0IHsgRXNjcmV2ZXItQXZpc28gIk9wY2FvIGludmFsaWRhLiI7IFBhdXNhciB9
>> "%TEC_B64%" echo(CiAgICAgICAgfQogICAgfSB3aGlsZSAoJG9wY2FvIC1uZSAiMCIpCn0KCiMgPT09PT09PT09PT09
>> "%TEC_B64%" echo(PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09CiMgTcOTRFVM
>> "%TEC_B64%" echo(TyAyIC0gSU5TVEFMQcOHw4NPIEUgR0VSRU5DSUFNRU5UTyBERSBQQUNPVEVTCiMgPT09PT09PT09
>> "%TEC_B64%" echo(PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09CgpmdW5j
>> "%TEC_B64%" echo(dGlvbiBNZW51LUdlcmVuY2lhclBhY290ZXMgewogICAgZG8gewogICAgICAgIE1vc3RyYXItQ2Fi
>> "%TEC_B64%" echo(ZWNhbGhvCiAgICAgICAgV3JpdGUtSG9zdCAiPT09IDIuIElOU1RBTEHDh8ODTyBFIEdFUkVOQ0lB
>> "%TEC_B64%" echo(TUVOVE8gREUgUEFDT1RFUyA9PT0iIC1Gb3JlZ3JvdW5kQ29sb3IgWWVsbG93CiAgICAgICAgV3Jp
>> "%TEC_B64%" echo(dGUtSG9zdCAiIgogICAgICAgIFdyaXRlLUhvc3QgIiAxLiBJbnN0YWxhciBXaW5nZXQgKE1pY3Jv
>> "%TEC_B64%" echo(c29mdCBBcHAgSW5zdGFsbGVyKSIKICAgICAgICBXcml0ZS1Ib3N0ICIgMi4gSW5zdGFsYXIgQ2hv
>> "%TEC_B64%" echo(Y29sYXRleSIKICAgICAgICBXcml0ZS1Ib3N0ICIgMy4gSW5zdGFsYXIgcGFjb3RlIGVzcGVjw61m
>> "%TEC_B64%" echo(aWNvIHZpYSBXaW5nZXQiCiAgICAgICAgV3JpdGUtSG9zdCAiIDQuIEluc3RhbGFyIHBhY290ZSBl
>> "%TEC_B64%" echo(c3BlY8OtZmljbyB2aWEgQ2hvY29sYXRleSIKICAgICAgICBXcml0ZS1Ib3N0ICIgNS4gQnVzY2Fy
>> "%TEC_B64%" echo(IHBhY290ZSB2aWEgV2luZ2V0IgogICAgICAgIFdyaXRlLUhvc3QgIiA2LiBCdXNjYXIgcGFjb3Rl
>> "%TEC_B64%" echo(IHZpYSBDaG9jb2xhdGV5IgogICAgICAgIFdyaXRlLUhvc3QgIiA3LiBMaXN0YXIgYXBwcyBpbnN0
>> "%TEC_B64%" echo(YWxhZG9zIHZpYSBXaW5nZXQiCiAgICAgICAgV3JpdGUtSG9zdCAiIDguIExpc3RhciBwYWNvdGVz
>> "%TEC_B64%" echo(IENob2NvbGF0ZXkgaW5zdGFsYWRvcyIKICAgICAgICBXcml0ZS1Ib3N0ICIgOS4gRXhwb3J0YXIg
>> "%TEC_B64%" echo(bGlzdGEgV2luZ2V0IgogICAgICAgIFdyaXRlLUhvc3QgIjEwLiBFeHBvcnRhciBsaXN0YSBDaG9j
>> "%TEC_B64%" echo(b2xhdGV5IgogICAgICAgIFdyaXRlLUhvc3QgIjExLiBJbXBvcnRhciBsaXN0YSBXaW5nZXQiCiAg
>> "%TEC_B64%" echo(ICAgICAgV3JpdGUtSG9zdCAiMTIuIEluc3RhbGFyIHBhY290ZSBkZSBmZXJyYW1lbnRhcyBwb3Ig
>> "%TEC_B64%" echo(cGVyZmlsIgogICAgICAgIFdyaXRlLUhvc3QgIiAwLiBWb2x0YXIgYW8gbWVudSBwcmluY2lwYWwi
>> "%TEC_B64%" echo(CiAgICAgICAgV3JpdGUtSG9zdCAiIgogICAgICAgICRvcGNhbyA9IFJlYWQtSG9zdCAiRXNjb2xo
>> "%TEC_B64%" echo(YSB1bWEgb3DDp8OjbyIKICAgICAgICBpZiAoJG51bGwgLWVxICRvcGNhbyAtYW5kIFtDb25zb2xl
>> "%TEC_B64%" echo(XTo6SXNJbnB1dFJlZGlyZWN0ZWQpIHsgYnJlYWsgfQoKICAgICAgICBzd2l0Y2ggKCRvcGNhbykg
>> "%TEC_B64%" echo(ewogICAgICAgICAgICAiMSIgewogICAgICAgICAgICAgICAgRXNjcmV2ZXItSW5mbyAiVmVyaWZp
>> "%TEC_B64%" echo(Y2FuZG8gZGlzcG9uaWJpbGlkYWRlIGRvIFdpbmdldC4uLiIKICAgICAgICAgICAgICAgIGlmIChU
>> "%TEC_B64%" echo(ZXN0YXItQ29tYW5kbyAid2luZ2V0IikgewogICAgICAgICAgICAgICAgICAgIEVzY3JldmVyLVN1
>> "%TEC_B64%" echo(Y2Vzc28gIldpbmdldCBqYSBlc3RhIGluc3RhbGFkby4iCiAgICAgICAgICAgICAgICB9IGVsc2Ug
>> "%TEC_B64%" echo(ewogICAgICAgICAgICAgICAgICAgIEVzY3JldmVyLUF2aXNvICJXaW5nZXQgbmFvIGVuY29udHJh
>> "%TEC_B64%" echo(ZG8uIFRlbnRhbmRvIHJlcGFyYXIgbyBBcHAgSW5zdGFsbGVyLi4uIgogICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICRtb2R1bG9XaW5HZXQgPSBHZXQtTW9kdWxlIC1OYW1lIE1pY3Jvc29mdC5XaW5HZXQuQ2xp
>> "%TEC_B64%" echo(ZW50IC1MaXN0QXZhaWxhYmxlCiAgICAgICAgICAgICAgICAgICAgaWYgKCRtb2R1bG9XaW5HZXQp
>> "%TEC_B64%" echo(IHsKICAgICAgICAgICAgICAgICAgICAgICAgRXNjcmV2ZXItSW5mbyAiTW9kdWxvIE1pY3Jvc29m
>> "%TEC_B64%" echo(dC5XaW5HZXQuQ2xpZW50IGVuY29udHJhZG8uIFRlbnRhbmRvIHJlcGFyYXIgbyBXaW5nZXQuLi4i
>> "%TEC_B64%" echo(CiAgICAgICAgICAgICAgICAgICAgICAgIHRyeSB7CiAgICAgICAgICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICBSZXBhaXItV2luR2V0UGFja2FnZU1hbmFnZXIgLUZvcmNlIC1MYXRlc3QgLUVycm9yQWN0aW9u
>> "%TEC_B64%" echo(IFN0b3AKICAgICAgICAgICAgICAgICAgICAgICAgICAgIEVzY3JldmVyLVN1Y2Vzc28gIldpbmdl
>> "%TEC_B64%" echo(dCByZXBhcmFkbyBjb20gc3VjZXNzby4iCiAgICAgICAgICAgICAgICAgICAgICAgIH0gY2F0Y2gg
>> "%TEC_B64%" echo(ewogICAgICAgICAgICAgICAgICAgICAgICAgICAgRXNjcmV2ZXItRXJybyAiUmVwYXJvIGF1dG9t
>> "%TEC_B64%" echo(YXRpY28gZmFsaG91OiAkKCRfLkV4Y2VwdGlvbi5NZXNzYWdlKSIKICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgfQogICAgICAgICAgICAgICAgICAgIH0gZWxzZSB7CiAgICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgIEVzY3JldmVyLUF2aXNvICJJbnN0YWxlIG8gQXBwIEluc3RhbGxlciBwZWxhIE1pY3Jvc29m
>> "%TEC_B64%" echo(dCBTdG9yZToiCiAgICAgICAgICAgICAgICAgICAgICAgIFdyaXRlLUhvc3QgIiAgaHR0cHM6Ly9h
>> "%TEC_B64%" echo(cHBzLm1pY3Jvc29mdC5jb20vZGV0YWlsLzlOQkxHR0g0Tk5TMSIgLUZvcmVncm91bmRDb2xvciBD
>> "%TEC_B64%" echo(eWFuCiAgICAgICAgICAgICAgICAgICAgICAgIEVzY3JldmVyLUF2aXNvICJPdSBleGVjdXRlIG5v
>> "%TEC_B64%" echo(IFBvd2VyU2hlbGw6IgogICAgICAgICAgICAgICAgICAgICAgICBXcml0ZS1Ib3N0ICIgIEluc3Rh
>> "%TEC_B64%" echo(bGwtUGFja2FnZVByb3ZpZGVyIC1OYW1lIE51R2V0IC1Gb3JjZSIgLUZvcmVncm91bmRDb2xvciBH
>> "%TEC_B64%" echo(cmF5CiAgICAgICAgICAgICAgICAgICAgICAgIFdyaXRlLUhvc3QgIiAgSW5zdGFsbC1Nb2R1bGUg
>> "%TEC_B64%" echo(LU5hbWUgTWljcm9zb2Z0LldpbkdldC5DbGllbnQgLUZvcmNlIC1SZXBvc2l0b3J5IFBTR2FsbGVy
>> "%TEC_B64%" echo(eSAtQWxsb3dDbG9iYmVyIiAtRm9yZWdyb3VuZENvbG9yIEdyYXkKICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgV3JpdGUtSG9zdCAiICBSZXBhaXItV2luR2V0UGFja2FnZU1hbmFnZXIgLUZvcmNlIC1M
>> "%TEC_B64%" echo(YXRlc3QiIC1Gb3JlZ3JvdW5kQ29sb3IgR3JheQogICAgICAgICAgICAgICAgICAgIH0KICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgIH0KICAgICAgICAgICAgICAgIFBhdXNhcgogICAgICAgICAgICB9CiAgICAgICAg
>> "%TEC_B64%" echo(ICAgICIyIiB7CiAgICAgICAgICAgICAgICBFc2NyZXZlci1BdmlzbyAiQSBpbnN0YWxhY2FvIGRv
>> "%TEC_B64%" echo(IENob2NvbGF0ZXkgcmVxdWVyIGEgZXhlY3VjYW8gZGUgdW0gc2NyaXB0IG9maWNpYWwgKGh0dHBz
>> "%TEC_B64%" echo(Oi8vY2hvY29sYXRleS5vcmcvaW5zdGFsbCkiCiAgICAgICAgICAgICAgICBFc2NyZXZlci1Bdmlz
>> "%TEC_B64%" echo(byAiTyBzY3JpcHQgb2ZpY2lhbCBzZXJhIGJhaXhhZG8gZSBleGVjdXRhZG8gZG8gc2l0ZSBjaG9j
>> "%TEC_B64%" echo(b2xhdGV5Lm9yZy4iCiAgICAgICAgICAgICAgICAkcG9sID0gR2V0LUV4ZWN1dGlvblBvbGljeQog
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgV3JpdGUtSG9zdCAiUG9saXRpY2EgZGUgZXhlY3VjYW8gYXR1YWw6ICRw
>> "%TEC_B64%" echo(b2wiIC1Gb3JlZ3JvdW5kQ29sb3IgV2hpdGUKICAgICAgICAgICAgICAgIGlmIChDb25maXJtYXIt
>> "%TEC_B64%" echo(QWNhb0NyaXRpY2EgIkRlc2VqYSByZWFsbWVudGUgaW5zdGFsYXIgbyBDaG9jb2xhdGV5PyBVbSBz
>> "%TEC_B64%" echo(Y3JpcHQgZXh0ZXJubyBzZXJhIGV4ZWN1dGFkby4iKSB7CiAgICAgICAgICAgICAgICAgICAgaWYg
>> "%TEC_B64%" echo(KCRwb2wgLW5lICJVbnJlc3RyaWN0ZWQiIC1hbmQgJHBvbCAtbmUgIkJ5cGFzcyIpIHsKICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgRXNjcmV2ZXItQXZpc28gIkFsdGVyYW5kbyBwb2xpdGljYSBkZSBl
>> "%TEC_B64%" echo(eGVjdWNhbyBwYXJhIEJ5cGFzcyAoc2Vzc2FvIGF0dWFsKS4uLiIKICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgU2V0LUV4ZWN1dGlvblBvbGljeSAtU2NvcGUgUHJvY2VzcyAtRXhlY3V0aW9uUG9saWN5
>> "%TEC_B64%" echo(IEJ5cGFzcyAtRm9yY2UKICAgICAgICAgICAgICAgICAgICB9CiAgICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(dHJ5IHsKICAgICAgICAgICAgICAgICAgICAgICAgW1N5c3RlbS5OZXQuU2VydmljZVBvaW50TWFu
>> "%TEC_B64%" echo(YWdlcl06OlNlY3VyaXR5UHJvdG9jb2wgPSBbU3lzdGVtLk5ldC5TZXJ2aWNlUG9pbnRNYW5hZ2Vy
>> "%TEC_B64%" echo(XTo6U2VjdXJpdHlQcm90b2NvbCAtYm9yIDMwNzIKICAgICAgICAgICAgICAgICAgICAgICAgJGNo
>> "%TEC_B64%" echo(b2NvVXJsID0gJ2h0dHBzOi8vY29tbXVuaXR5LmNob2NvbGF0ZXkub3JnL2luc3RhbGwucHMxJwog
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICAgICAkY2hvY29UZW1wRmlsZSA9ICIkZW52OlRFTVBcY2hvY28t
>> "%TEC_B64%" echo(aW5zdGFsbC0kKEdldC1EYXRlIC1Gb3JtYXQgJ3l5eXlNTWRkLUhIbW1zcycpLnBzMSIKICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgRXNjcmV2ZXItSW5mbyAiQmFpeGFuZG8gc2NyaXB0IGRlIGluc3Rh
>> "%TEC_B64%" echo(bGFjYW8gZG8gQ2hvY29sYXRleS4uLiIKICAgICAgICAgICAgICAgICAgICAgICAgSW52b2tlLVdl
>> "%TEC_B64%" echo(YlJlcXVlc3QgLVVyaSAkY2hvY29VcmwgLU91dEZpbGUgJGNob2NvVGVtcEZpbGUgLVVzZUJhc2lj
>> "%TEC_B64%" echo(UGFyc2luZyAtRXJyb3JBY3Rpb24gU3RvcAogICAgICAgICAgICAgICAgICAgICAgICBXcml0ZS1I
>> "%TEC_B64%" echo(b3N0ICJTY3JpcHQgc2Fsdm8gZW06ICRjaG9jb1RlbXBGaWxlIiAtRm9yZWdyb3VuZENvbG9yIEdy
>> "%TEC_B64%" echo(YXkKICAgICAgICAgICAgICAgICAgICAgICAgRXNjcmV2ZXItQXZpc28gIk8gc2NyaXB0IG9maWNp
>> "%TEC_B64%" echo(YWwgZG8gQ2hvY29sYXRleSBzZXJhIGV4ZWN1dGFkby4gVmVyaWZpcXVlIG8gY29udGV1ZG8gYW50
>> "%TEC_B64%" echo(ZXMgZGUgcHJvc3NlZ3Vpci4iCiAgICAgICAgICAgICAgICAgICAgICAgIFdyaXRlLUhvc3QgIlVS
>> "%TEC_B64%" echo(TCBkZSBvcmlnZW06ICRjaG9jb1VybCIgLUZvcmVncm91bmRDb2xvciBHcmF5CiAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgIGlmIChDb25maXJtYXItQWNhb0NyaXRpY2EgIkRlc2VqYSBleGVjdXRhciBv
>> "%TEC_B64%" echo(IHNjcmlwdCBiYWl4YWRvIGUgaW5zdGFsYXIgbyBDaG9jb2xhdGV5PyIpIHsKICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgIEVzY3JldmVyLUluZm8gIkV4ZWN1dGFuZG8gc2NyaXB0IGRlIGluc3Rh
>> "%TEC_B64%" echo(bGFjYW8uLi4iCiAgICAgICAgICAgICAgICAgICAgICAgICAgICAmICRjaG9jb1RlbXBGaWxlCiAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICAgICAgICBSZW1vdmUtSXRlbSAkY2hvY29UZW1wRmlsZSAtRm9y
>> "%TEC_B64%" echo(Y2UgLUVycm9yQWN0aW9uIFNpbGVudGx5Q29udGludWUKICAgICAgICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgIEVzY3JldmVyLVN1Y2Vzc28gIkNob2NvbGF0ZXkgaW5zdGFsYWRvIGNvbSBzdWNlc3NvLiIK
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICAgICAgfSBlbHNlIHsKICAgICAgICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgIEVzY3JldmVyLUF2aXNvICJJbnN0YWxhY2FvIGNhbmNlbGFkYS4gTyBzY3JpcHQgcGVybWFu
>> "%TEC_B64%" echo(ZWNlIGVtOiAkY2hvY29UZW1wRmlsZSIKICAgICAgICAgICAgICAgICAgICAgICAgfQogICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgIH0gY2F0Y2ggewogICAgICAgICAgICAgICAgICAgICAgICBFc2NyZXZlci1F
>> "%TEC_B64%" echo(cnJvICJGYWxoYSBhbyBpbnN0YWxhciBDaG9jb2xhdGV5OiAkKCRfLkV4Y2VwdGlvbi5NZXNzYWdl
>> "%TEC_B64%" echo(KSIKICAgICAgICAgICAgICAgICAgICB9CiAgICAgICAgICAgICAgICB9CiAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICBQYXVzYXIKICAgICAgICAgICAgfQogICAgICAgICAgICAiMyIgewogICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(aWYgKFRlc3Rhci1Db21hbmRvICJ3aW5nZXQiKSB7CiAgICAgICAgICAgICAgICAgICAgJHBhY290
>> "%TEC_B64%" echo(ZSA9IFNhbml0aXphci1JbnB1dCAoUmVhZC1Ib3N0ICJEaWdpdGUgbyBJRCBvdSBub21lIGRvIHBh
>> "%TEC_B64%" echo(Y290ZSAoZXg6IDd6aXAuN3ppcCkiKQogICAgICAgICAgICAgICAgICAgIGlmICgkcGFjb3RlKSB7
>> "%TEC_B64%" echo(CiAgICAgICAgICAgICAgICAgICAgICAgICRudWxsID0gRXhlY3V0YXItQ29tYW5kbyAtQ29tYW5k
>> "%TEC_B64%" echo(byAid2luZ2V0IGluc3RhbGwgLS1pZCAkcGFjb3RlIC0tYWNjZXB0LXBhY2thZ2UtYWdyZWVtZW50
>> "%TEC_B64%" echo(cyAtLWFjY2VwdC1zb3VyY2UtYWdyZWVtZW50cyIgLURlc2NyaWNhbyAiSW5zdGFsYXIgcGFjb3Rl
>> "%TEC_B64%" echo(ICRwYWNvdGUgdmlhIFdpbmdldCIKICAgICAgICAgICAgICAgICAgICB9CiAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICB9IGVsc2UgewogICAgICAgICAgICAgICAgICAgIEVzY3JldmVyLUVycm8gIldpbmdldCBuYW8g
>> "%TEC_B64%" echo(ZXN0YSBpbnN0YWxhZG8uIgogICAgICAgICAgICAgICAgfQogICAgICAgICAgICAgICAgUGF1c2Fy
>> "%TEC_B64%" echo(CiAgICAgICAgICAgIH0KICAgICAgICAgICAgIjQiIHsKICAgICAgICAgICAgICAgIGlmIChUZXN0
>> "%TEC_B64%" echo(YXItQ29tYW5kbyAiY2hvY28iKSB7CiAgICAgICAgICAgICAgICAgICAgJHBhY290ZSA9IFNhbml0
>> "%TEC_B64%" echo(aXphci1JbnB1dCAoUmVhZC1Ib3N0ICJEaWdpdGUgbyBub21lIGRvIHBhY290ZSAoZXg6IDd6aXAp
>> "%TEC_B64%" echo(IikKICAgICAgICAgICAgICAgICAgICBpZiAoJHBhY290ZSkgewogICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAkbnVsbCA9IEV4ZWN1dGFyLUNvbWFuZG8gLUNvbWFuZG8gImNob2NvIGluc3RhbGwgJHBh
>> "%TEC_B64%" echo(Y290ZSAteSIgLURlc2NyaWNhbyAiSW5zdGFsYXIgcGFjb3RlICRwYWNvdGUgdmlhIENob2NvbGF0
>> "%TEC_B64%" echo(ZXkiCiAgICAgICAgICAgICAgICAgICAgfQogICAgICAgICAgICAgICAgfSBlbHNlIHsKICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICBFc2NyZXZlci1FcnJvICJDaG9jb2xhdGV5IG5hbyBlc3RhIGluc3RhbGFk
>> "%TEC_B64%" echo(by4iCiAgICAgICAgICAgICAgICB9CiAgICAgICAgICAgICAgICBQYXVzYXIKICAgICAgICAgICAg
>> "%TEC_B64%" echo(fQogICAgICAgICAgICAiNSIgewogICAgICAgICAgICAgICAgaWYgKFRlc3Rhci1Db21hbmRvICJ3
>> "%TEC_B64%" echo(aW5nZXQiKSB7CiAgICAgICAgICAgICAgICAgICAgJHRlcm1vID0gU2FuaXRpemFyLUlucHV0IChS
>> "%TEC_B64%" echo(ZWFkLUhvc3QgIkRpZ2l0ZSBvIHRlcm1vIGRlIGJ1c2NhIikKICAgICAgICAgICAgICAgICAgICBp
>> "%TEC_B64%" echo(ZiAoJHRlcm1vKSB7CiAgICAgICAgICAgICAgICAgICAgICAgIHdpbmdldCBzZWFyY2ggJHRlcm1v
>> "%TEC_B64%" echo(CiAgICAgICAgICAgICAgICAgICAgfQogICAgICAgICAgICAgICAgfSBlbHNlIHsKICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICBFc2NyZXZlci1FcnJvICJXaW5nZXQgbmFvIGVzdGEgaW5zdGFsYWRvLiIKICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgIH0KICAgICAgICAgICAgICAgIFBhdXNhcgogICAgICAgICAgICB9CiAgICAg
>> "%TEC_B64%" echo(ICAgICAgICI2IiB7CiAgICAgICAgICAgICAgICBpZiAoVGVzdGFyLUNvbWFuZG8gImNob2NvIikg
>> "%TEC_B64%" echo(ewogICAgICAgICAgICAgICAgICAgICR0ZXJtbyA9IFNhbml0aXphci1JbnB1dCAoUmVhZC1Ib3N0
>> "%TEC_B64%" echo(ICJEaWdpdGUgbyB0ZXJtbyBkZSBidXNjYSIpCiAgICAgICAgICAgICAgICAgICAgaWYgKCR0ZXJt
>> "%TEC_B64%" echo(bykgewogICAgICAgICAgICAgICAgICAgICAgICBjaG9jbyBzZWFyY2ggJHRlcm1vCiAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgfQogICAgICAgICAgICAgICAgfSBlbHNlIHsKICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICBFc2NyZXZlci1FcnJvICJDaG9jb2xhdGV5IG5hbyBlc3RhIGluc3RhbGFkby4iCiAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICB9CiAgICAgICAgICAgICAgICBQYXVzYXIKICAgICAgICAgICAgfQogICAgICAgICAg
>> "%TEC_B64%" echo(ICAiNyIgewogICAgICAgICAgICAgICAgaWYgKFRlc3Rhci1Db21hbmRvICJ3aW5nZXQiKSB7CiAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgd2luZ2V0IGxpc3QKICAgICAgICAgICAgICAgIH0gZWxzZSB7CiAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgRXNjcmV2ZXItRXJybyAiV2luZ2V0IG5hbyBlc3RhIGluc3RhbGFk
>> "%TEC_B64%" echo(by4iCiAgICAgICAgICAgICAgICB9CiAgICAgICAgICAgICAgICBQYXVzYXIKICAgICAgICAgICAg
>> "%TEC_B64%" echo(fQogICAgICAgICAgICAiOCIgewogICAgICAgICAgICAgICAgaWYgKFRlc3Rhci1Db21hbmRvICJj
>> "%TEC_B64%" echo(aG9jbyIpIHsKICAgICAgICAgICAgICAgICAgICBjaG9jbyBsaXN0IC0tbG9jYWwtb25seQogICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgfSBlbHNlIHsKICAgICAgICAgICAgICAgICAgICBFc2NyZXZlci1FcnJvICJD
>> "%TEC_B64%" echo(aG9jb2xhdGV5IG5hbyBlc3RhIGluc3RhbGFkby4iCiAgICAgICAgICAgICAgICB9CiAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICBQYXVzYXIKICAgICAgICAgICAgfQogICAgICAgICAgICAiOSIgewogICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgaWYgKFRlc3Rhci1Db21hbmRvICJ3aW5nZXQiKSB7CiAgICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(JGFycXVpdm8gPSAiJFNjcmlwdDpFeHBvcnREaXJcd2luZ2V0LWFwcHMuanNvbiIKICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICBFeGVjdXRhci1Db21hbmRvIC1Db21hbmRvICJ3aW5nZXQgZXhwb3J0IC1vICRh
>> "%TEC_B64%" echo(cnF1aXZvIiAtRGVzY3JpY2FvICJFeHBvcnRhY2FvIFdpbmdldCIKICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICBFc2NyZXZlci1JbmZvICJBcnF1aXZvIGV4cG9ydGFkbzogJGFycXVpdm8iCiAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICB9IGVsc2UgewogICAgICAgICAgICAgICAgICAgIEVzY3JldmVyLUVycm8gIldpbmdldCBu
>> "%TEC_B64%" echo(YW8gZXN0YSBpbnN0YWxhZG8uIgogICAgICAgICAgICAgICAgfQogICAgICAgICAgICAgICAgUGF1
>> "%TEC_B64%" echo(c2FyCiAgICAgICAgICAgIH0KICAgICAgICAgICAgIjEwIiB7CiAgICAgICAgICAgICAgICBpZiAo
>> "%TEC_B64%" echo(VGVzdGFyLUNvbWFuZG8gImNob2NvIikgewogICAgICAgICAgICAgICAgICAgICRhcnF1aXZvID0g
>> "%TEC_B64%" echo(IiRTY3JpcHQ6RXhwb3J0RGlyXGNob2NvbGF0ZXktcGFjb3Rlcy50eHQiCiAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgaWYgKC1ub3QgKFRlc3Rhci1Nb2RvU2ltdWxhY2FvICJFeHBvcnRhciBsaXN0YSBDaG9j
>> "%TEC_B64%" echo(b2xhdGV5IikpIHsKICAgICAgICAgICAgICAgICAgICAgICAgY2hvY28gbGlzdCAtLWxvY2FsLW9u
>> "%TEC_B64%" echo(bHkgfCBPdXQtRmlsZSAkYXJxdWl2byAtRW5jb2RpbmcgVVRGOAogICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICBFc2NyZXZlci1TdWNlc3NvICJMaXN0YSBDaG9jb2xhdGV5IGV4cG9ydGFkYSBwYXJhICRh
>> "%TEC_B64%" echo(cnF1aXZvIgogICAgICAgICAgICAgICAgICAgIH0KICAgICAgICAgICAgICAgIH0gZWxzZSB7CiAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgRXNjcmV2ZXItRXJybyAiQ2hvY29sYXRleSBuYW8gZXN0YSBpbnN0
>> "%TEC_B64%" echo(YWxhZG8uIgogICAgICAgICAgICAgICAgfQogICAgICAgICAgICAgICAgUGF1c2FyCiAgICAgICAg
>> "%TEC_B64%" echo(ICAgIH0KICAgICAgICAgICAgIjExIiB7CiAgICAgICAgICAgICAgICBpZiAoVGVzdGFyLUNvbWFu
>> "%TEC_B64%" echo(ZG8gIndpbmdldCIpIHsKICAgICAgICAgICAgICAgICAgICAkYXJxdWl2byA9IFJlYWQtSG9zdCAi
>> "%TEC_B64%" echo(Q2FtaW5obyBjb21wbGV0byBkbyBhcnF1aXZvIC5qc29uIGEgaW1wb3J0YXIiCiAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgaWYgKCRhcnF1aXZvIC1hbmQgKFRlc3QtUGF0aCAkYXJxdWl2bykpIHsKICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgaWYgKENvbmZpcm1hci1BY2FvICJEZXNlamEgaW1wb3J0YXIgYSBs
>> "%TEC_B64%" echo(aXN0YSBXaW5nZXQgZGUgJGFycXVpdm8/IE9zIGFwbGljYXRpdm9zIHNlcmFvIGluc3RhbGFkb3Mu
>> "%TEC_B64%" echo(IikgewogICAgICAgICAgICAgICAgICAgICAgICAgICAgJG51bGwgPSBFeGVjdXRhci1Db21hbmRv
>> "%TEC_B64%" echo(IC1Db21hbmRvICJ3aW5nZXQgaW1wb3J0IC1pIGAiJGFycXVpdm9gIiIgLURlc2NyaWNhbyAiSW1w
>> "%TEC_B64%" echo(b3J0YXIgbGlzdGEgV2luZ2V0IGRlICRhcnF1aXZvIgogICAgICAgICAgICAgICAgICAgICAgICB9
>> "%TEC_B64%" echo(CiAgICAgICAgICAgICAgICAgICAgfSBlbHNlIHsKICAgICAgICAgICAgICAgICAgICAgICAgRXNj
>> "%TEC_B64%" echo(cmV2ZXItRXJybyAiQXJxdWl2byBuYW8gZW5jb250cmFkbyBvdSBjYW1pbmhvIGludmFsaWRvLiIK
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICB9CiAgICAgICAgICAgICAgICB9IGVsc2UgewogICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgIEVzY3JldmVyLUVycm8gIldpbmdldCBuYW8gZXN0YSBpbnN0YWxhZG8uIgogICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgfQogICAgICAgICAgICAgICAgUGF1c2FyCiAgICAgICAgICAgIH0KICAgICAg
>> "%TEC_B64%" echo(ICAgICAgIjEyIiB7CiAgICAgICAgICAgICAgICBXcml0ZS1Ib3N0ICIiCiAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICBXcml0ZS1Ib3N0ICJQZXJmaXMgZGUgaW5zdGFsYWNhbyBkZSBmZXJyYW1lbnRhczoiIC1Gb3Jl
>> "%TEC_B64%" echo(Z3JvdW5kQ29sb3IgWWVsbG93CiAgICAgICAgICAgICAgICBXcml0ZS1Ib3N0ICIiCiAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICBXcml0ZS1Ib3N0ICIgIGEpIEJhc2ljbyAgICAgICAgICAoN3ppcCwgQ2hyb21lLCBG
>> "%TEC_B64%" echo(aXJlZm94LCBOb3RlcGFkKyssIFZMQykiCiAgICAgICAgICAgICAgICBXcml0ZS1Ib3N0ICIgIGIp
>> "%TEC_B64%" echo(IFN1cG9ydGUgcmVtb3RvICAoQW55RGVzaywgUnVzdERlc2spIgogICAgICAgICAgICAgICAgV3Jp
>> "%TEC_B64%" echo(dGUtSG9zdCAiICBjKSBEaWFnbm9zdGljbyBIVyAgKENQVS1aLCBHUFUtWiwgQ3J5c3RhbERpc2tJ
>> "%TEC_B64%" echo(bmZvLCBIV2lORk8pIgogICAgICAgICAgICAgICAgV3JpdGUtSG9zdCAiICBkKSBSZWRlICAgICAg
>> "%TEC_B64%" echo(ICAgICAgKFdpcmVzaGFyaywgUHVUVFksIFdpblNDUCwgQWR2YW5jZWQgSVAgU2Nhbm5lcikiCiAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICBXcml0ZS1Ib3N0ICIgIGUpIEVzY3JpdG9yaW8gICAgICAoTGlicmVPZmZp
>> "%TEC_B64%" echo(Y2UsIFBERjI0LCBPbmx5T2ZmaWNlKSIKICAgICAgICAgICAgICAgIFdyaXRlLUhvc3QgIiAgZikg
>> "%TEC_B64%" echo(Q29tcGxldG8gICAgICAgICh0b2RvcyBvcyBhY2ltYSArIFN5c2ludGVybmFscywgR2l0LCBWU0Nv
>> "%TEC_B64%" echo(ZGUsIFBvd2VyVG95cykiCiAgICAgICAgICAgICAgICBXcml0ZS1Ib3N0ICIgIGcpIFBlcnNvbmFs
>> "%TEC_B64%" echo(aXphZG8gICAoZGlnaXRhciBJRHMgbWFudWFsbWVudGUpIgogICAgICAgICAgICAgICAgV3JpdGUt
>> "%TEC_B64%" echo(SG9zdCAiIgogICAgICAgICAgICAgICAgJHBlcmZpbCA9IFJlYWQtSG9zdCAiRXNjb2xoYSB1bSBw
>> "%TEC_B64%" echo(ZXJmaWwgKGEtZykiCiAgICAgICAgICAgICAgICBpZiAoLW5vdCAkcGVyZmlsKSB7IGJyZWFrIH0K
>> "%TEC_B64%" echo(CiAgICAgICAgICAgICAgICAkcGFjb3Rlc1dpbmdldCA9IEAoKQogICAgICAgICAgICAgICAgJHBh
>> "%TEC_B64%" echo(Y290ZXNDaG9jbyA9IEAoKQogICAgICAgICAgICAgICAgc3dpdGNoICgkcGVyZmlsKSB7CiAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgImEiIHsKICAgICAgICAgICAgICAgICAgICAgICAgJHBhY290ZXNXaW5n
>> "%TEC_B64%" echo(ZXQgPSBAKCI3emlwLjd6aXAiLCJHb29nbGUuQ2hyb21lIiwiTW96aWxsYS5GaXJlZm94IiwiTm90
>> "%TEC_B64%" echo(ZXBhZCsrLk5vdGVwYWQrKyIsIlZpZGVvTEFOLlZMQyIpCiAgICAgICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICRwYWNvdGVzQ2hvY28gPSBAKCI3emlwIiwiZ29vZ2xlY2hyb21lIiwiZmlyZWZveCIsIm5vdGVw
>> "%TEC_B64%" echo(YWRwbHVzcGx1cyIsInZsYyIpCiAgICAgICAgICAgICAgICAgICAgfQogICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICJiIiB7CiAgICAgICAgICAgICAgICAgICAgICAgICRwYWNvdGVzV2luZ2V0ID0gQCgiQW55
>> "%TEC_B64%" echo(RGVza1NvZnR3YXJlR21iSC5BbnlEZXNrIiwiUnVzdERlc2suUnVzdERlc2siKQogICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAkcGFjb3Rlc0Nob2NvID0gQCgiYW55ZGVzayIsInJ1c3RkZXNrIikKICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICB9CiAgICAgICAgICAgICAgICAgICAgImMiIHsKICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgJHBhY290ZXNXaW5nZXQgPSBAKCJDUFVJRC5DUFUtWiIsIlRlY2hQb3dlclVw
>> "%TEC_B64%" echo(LkdQVS1aIiwiQ3J5c3RhbERld1dvcmxkLkNyeXN0YWxEaXNrSW5mbyIpCiAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICRwYWNvdGVzQ2hvY28gPSBAKCJjcHUteiIsImdwdS16IiwiY3J5c3RhbGRpc2tp
>> "%TEC_B64%" echo(bmZvIikKICAgICAgICAgICAgICAgICAgICB9CiAgICAgICAgICAgICAgICAgICAgImQiIHsKICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICAgJHBhY290ZXNXaW5nZXQgPSBAKCJXaXJlc2hhcmtGb3VuZGF0
>> "%TEC_B64%" echo(aW9uLldpcmVzaGFyayIsIlB1VFRZLlB1VFRZIiwiV2luU0NQLldpblNDUCIpCiAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICRwYWNvdGVzQ2hvY28gPSBAKCJ3aXJlc2hhcmsiLCJwdXR0eSIsIndpbnNj
>> "%TEC_B64%" echo(cCIpCiAgICAgICAgICAgICAgICAgICAgfQogICAgICAgICAgICAgICAgICAgICJlIiB7CiAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICRwYWNvdGVzV2luZ2V0ID0gQCgiVGhlRG9jdW1lbnRGb3VuZGF0
>> "%TEC_B64%" echo(aW9uLkxpYnJlT2ZmaWNlIiwicGRmZm9yZ2UuUERGMjQiLCJPTkxZT0ZGSUNFLk9ubHlPZmZpY2Ui
>> "%TEC_B64%" echo(KQogICAgICAgICAgICAgICAgICAgICAgICAkcGFjb3Rlc0Nob2NvID0gQCgibGlicmVvZmZpY2Ui
>> "%TEC_B64%" echo(LCJwZGYyNCIsIm9ubHlvZmZpY2UiKQogICAgICAgICAgICAgICAgICAgIH0KICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAiZiIgewogICAgICAgICAgICAgICAgICAgICAgICAkcGFjb3Rlc1dpbmdldCA9IEAo
>> "%TEC_B64%" echo(Ijd6aXAuN3ppcCIsIkdvb2dsZS5DaHJvbWUiLCJNb3ppbGxhLkZpcmVmb3giLCJOb3RlcGFkKysu
>> "%TEC_B64%" echo(Tm90ZXBhZCsrIiwKICAgICAgICAgICAgICAgICAgICAgICAgICAgICJWaWRlb0xBTi5WTEMiLCJB
>> "%TEC_B64%" echo(bnlEZXNrU29mdHdhcmVHbWJILkFueURlc2siLCJSdXN0RGVzay5SdXN0RGVzayIsCiAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICAiTWljcm9zb2Z0LlBvd2VyVG95cyIsIk1pY3Jvc29mdC5TeXNp
>> "%TEC_B64%" echo(bnRlcm5hbHMiLCJDUFVJRC5DUFUtWiIsCiAgICAgICAgICAgICAgICAgICAgICAgICAgICAiVGVj
>> "%TEC_B64%" echo(aFBvd2VyVXAuR1BVLVoiLCJDcnlzdGFsRGV3V29ybGQuQ3J5c3RhbERpc2tJbmZvIiwKICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICAgICJXaXJlc2hhcmtGb3VuZGF0aW9uLldpcmVzaGFyayIsIlB1
>> "%TEC_B64%" echo(VFRZLlB1VFRZIiwiV2luU0NQLldpblNDUCIsCiAgICAgICAgICAgICAgICAgICAgICAgICAgICAi
>> "%TEC_B64%" echo(R2l0LkdpdCIsIk1pY3Jvc29mdC5WaXN1YWxTdHVkaW9Db2RlIikKICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgJHBhY290ZXNDaG9jbyA9IEAoIjd6aXAiLCJnb29nbGVjaHJvbWUiLCJmaXJlZm94Iiwi
>> "%TEC_B64%" echo(bm90ZXBhZHBsdXNwbHVzIiwidmxjIiwKICAgICAgICAgICAgICAgICAgICAgICAgICAgICJhbnlk
>> "%TEC_B64%" echo(ZXNrIiwicnVzdGRlc2siLCJwb3dlcnRveXMiLCJzeXNpbnRlcm5hbHMiLCJjcHUteiIsCiAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICAgICAiZ3B1LXoiLCJjcnlzdGFsZGlza2luZm8iLCJ3aXJlc2hh
>> "%TEC_B64%" echo(cmsiLCJwdXR0eSIsIndpbnNjcCIsCiAgICAgICAgICAgICAgICAgICAgICAgICAgICAiZ2l0Iiwi
>> "%TEC_B64%" echo(dnNjb2RlIikKICAgICAgICAgICAgICAgICAgICB9CiAgICAgICAgICAgICAgICAgICAgImciIHsK
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICAgICAgJGVudHJhZGEgPSBTYW5pdGl6YXItSW5wdXQgKFJlYWQt
>> "%TEC_B64%" echo(SG9zdCAiRGlnaXRlIG9zIElEcyBzZXBhcmFkb3MgcG9yIGVzcGFjbyAoZXg6IDd6aXAuN3ppcCBH
>> "%TEC_B64%" echo(b29nbGUuQ2hyb21lKSIpCiAgICAgICAgICAgICAgICAgICAgICAgIGlmICgkZW50cmFkYSkgewog
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICAgICAgICAgJHBhY290ZXNXaW5nZXQgPSAkZW50cmFkYSAtc3Bs
>> "%TEC_B64%" echo(aXQgJ1xzKycKICAgICAgICAgICAgICAgICAgICAgICAgfQogICAgICAgICAgICAgICAgICAgIH0K
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgIH0KICAgICAgICAgICAgICAgIGlmICgkcGFjb3Rlc1dpbmdldC5Db3Vu
>> "%TEC_B64%" echo(dCAtZ3QgMCAtYW5kIChUZXN0YXItQ29tYW5kbyAid2luZ2V0IikpIHsKICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICBpZiAoQ29uZmlybWFyLUFjYW8gIkluc3RhbGFyICQoJHBhY290ZXNXaW5nZXQuQ291bnQp
>> "%TEC_B64%" echo(IHBhY290ZShzKSB2aWEgV2luZ2V0PyIpIHsKICAgICAgICAgICAgICAgICAgICAgICAgJG9rUGVy
>> "%TEC_B64%" echo(ZmlsID0gMDsgJGZhbGhhUGVyZmlsID0gMAogICAgICAgICAgICAgICAgICAgICAgICBmb3JlYWNo
>> "%TEC_B64%" echo(ICgkcGtnIGluICRwYWNvdGVzV2luZ2V0KSB7CiAgICAgICAgICAgICAgICAgICAgICAgICAgICAk
>> "%TEC_B64%" echo(cmVzUGVyZmlsID0gRXhlY3V0YXItQXR1YWxpemFjYW9Db21Mb2cgLUNvbWFuZG8gIndpbmdldCBp
>> "%TEC_B64%" echo(bnN0YWxsIC0taWQgJHBrZyAtLWFjY2VwdC1wYWNrYWdlLWFncmVlbWVudHMgLS1hY2NlcHQtc291
>> "%TEC_B64%" echo(cmNlLWFncmVlbWVudHMgLS1zaWxlbnQiIC1GZXJyYW1lbnRhICJXaW5nZXQgJHBrZyIKICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICAgIGlmICgkcmVzUGVyZmlsLlN0YXR1cyAtZXEgIlN1Y2Vzc28i
>> "%TEC_B64%" echo(IC1vciAkcmVzUGVyZmlsLlN0YXR1cyAtZXEgIkRyeVJ1biIgLW9yICRyZXNQZXJmaWwuUHJlY2lz
>> "%TEC_B64%" echo(YVJlYm9vdCkgeyAkb2tQZXJmaWwrKyB9IGVsc2UgeyAkZmFsaGFQZXJmaWwrKyB9CiAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgIH0KICAgICAgICAgICAgICAgICAgICAgICAgaWYgKCRmYWxoYVBlcmZp
>> "%TEC_B64%" echo(bCAtZXEgMCkgeyBFc2NyZXZlci1TdWNlc3NvICJQZXJmaWwgJyRwZXJmaWwnIGluc3RhbGFkbyB2
>> "%TEC_B64%" echo(aWEgV2luZ2V0ICgkb2tQZXJmaWwgb2spLiIgfSBlbHNlIHsgRXNjcmV2ZXItQXZpc28gIlBlcmZp
>> "%TEC_B64%" echo(bCAnJHBlcmZpbCcgdmlhIFdpbmdldCBjb20gZmFsaGFzOiAkb2tQZXJmaWwgb2ssICRmYWxoYVBl
>> "%TEC_B64%" echo(cmZpbCBmYWxoYShzKS4iIH0KICAgICAgICAgICAgICAgICAgICB9CiAgICAgICAgICAgICAgICB9
>> "%TEC_B64%" echo(IGVsc2VpZiAoJHBhY290ZXNDaG9jby5Db3VudCAtZ3QgMCAtYW5kIChUZXN0YXItQ29tYW5kbyAi
>> "%TEC_B64%" echo(Y2hvY28iKSkgewogICAgICAgICAgICAgICAgICAgIGlmIChDb25maXJtYXItQWNhbyAiV2luZ2V0
>> "%TEC_B64%" echo(IG5hbyBkaXNwb25pdmVsLiBJbnN0YWxhciAkKCRwYWNvdGVzQ2hvY28uQ291bnQpIHBhY290ZShz
>> "%TEC_B64%" echo(KSB2aWEgQ2hvY29sYXRleT8iKSB7CiAgICAgICAgICAgICAgICAgICAgICAgICRva1BlcmZpbCA9
>> "%TEC_B64%" echo(IDA7ICRmYWxoYVBlcmZpbCA9IDAKICAgICAgICAgICAgICAgICAgICAgICAgZm9yZWFjaCAoJHBr
>> "%TEC_B64%" echo(ZyBpbiAkcGFjb3Rlc0Nob2NvKSB7CiAgICAgICAgICAgICAgICAgICAgICAgICAgICAkcmVzUGVy
>> "%TEC_B64%" echo(ZmlsID0gRXhlY3V0YXItQXR1YWxpemFjYW9Db21Mb2cgLUNvbWFuZG8gImNob2NvIGluc3RhbGwg
>> "%TEC_B64%" echo(JHBrZyAteSIgLUZlcnJhbWVudGEgIkNob2NvbGF0ZXkgJHBrZyIKICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgIGlmICgkcmVzUGVyZmlsLlN0YXR1cyAtZXEgIlN1Y2Vzc28iIC1vciAkcmVzUGVy
>> "%TEC_B64%" echo(ZmlsLlN0YXR1cyAtZXEgIkRyeVJ1biIgLW9yICRyZXNQZXJmaWwuUHJlY2lzYVJlYm9vdCkgeyAk
>> "%TEC_B64%" echo(b2tQZXJmaWwrKyB9IGVsc2UgeyAkZmFsaGFQZXJmaWwrKyB9CiAgICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgIH0KICAgICAgICAgICAgICAgICAgICAgICAgaWYgKCRmYWxoYVBlcmZpbCAtZXEgMCkgeyBF
>> "%TEC_B64%" echo(c2NyZXZlci1TdWNlc3NvICJQZXJmaWwgJyRwZXJmaWwnIGluc3RhbGFkbyB2aWEgQ2hvY29sYXRl
>> "%TEC_B64%" echo(eSAoJG9rUGVyZmlsIG9rKS4iIH0gZWxzZSB7IEVzY3JldmVyLUF2aXNvICJQZXJmaWwgJyRwZXJm
>> "%TEC_B64%" echo(aWwnIHZpYSBDaG9jb2xhdGV5IGNvbSBmYWxoYXM6ICRva1BlcmZpbCBvaywgJGZhbGhhUGVyZmls
>> "%TEC_B64%" echo(IGZhbGhhKHMpLiIgfQogICAgICAgICAgICAgICAgICAgIH0KICAgICAgICAgICAgICAgIH0gZWxz
>> "%TEC_B64%" echo(ZSB7CiAgICAgICAgICAgICAgICAgICAgRXNjcmV2ZXItRXJybyAiTmVuaHVtIGdlcmVuY2lhZG9y
>> "%TEC_B64%" echo(IGRlIHBhY290ZXMgZGlzcG9uaXZlbCBwYXJhIGVzdGUgcGVyZmlsLiIKICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(IH0KICAgICAgICAgICAgICAgIFBhdXNhcgogICAgICAgICAgICB9CiAgICAgICAgICAgIGRlZmF1
>> "%TEC_B64%" echo(bHQgeyBFc2NyZXZlci1BdmlzbyAiT3BjYW8gaW52YWxpZGEuIjsgUGF1c2FyIH0KICAgICAgICB9
>> "%TEC_B64%" echo(CiAgICB9IHdoaWxlICgkb3BjYW8gLW5lICIwIikKfQoKIyA9PT09PT09PT09PT09PT09PT09PT09
>> "%TEC_B64%" echo(PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT0KIyBNw5NEVUxPIDMgLSBDT1JS
>> "%TEC_B64%" echo(RcOHw4NPIERFIFBBQ09URVMKIyA9PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09
>> "%TEC_B64%" echo(PT09PT09PT09PT09PT09PT09PT09PT0KCmZ1bmN0aW9uIE1lbnUtQ29ycmlnaXJQYWNvdGVzIHsK
>> "%TEC_B64%" echo(ICAgIGRvIHsKICAgICAgICBNb3N0cmFyLUNhYmVjYWxobwogICAgICAgIFdyaXRlLUhvc3QgIj09
>> "%TEC_B64%" echo(PSAzLiBDT1JSRcOHw4NPIERFIFBBQ09URVMgV0lOR0VUIEUgQ0hPQ09MQVRFWSA9PT0iIC1Gb3Jl
>> "%TEC_B64%" echo(Z3JvdW5kQ29sb3IgWWVsbG93CiAgICAgICAgV3JpdGUtSG9zdCAiIgogICAgICAgIFdyaXRlLUhv
>> "%TEC_B64%" echo(c3QgIiAxLiBEaWFnbm9zdGljYXIgV2luZ2V0IgogICAgICAgIFdyaXRlLUhvc3QgIiAyLiBSZXNl
>> "%TEC_B64%" echo(dGFyIGZvbnRlcyBkbyBXaW5nZXQiCiAgICAgICAgV3JpdGUtSG9zdCAiIDMuIFJlcGFyYXIgV2lu
>> "%TEC_B64%" echo(Z2V0IChNaWNyb3NvZnQuV2luR2V0LkNsaWVudCkiCiAgICAgICAgV3JpdGUtSG9zdCAiIDQuIFJl
>> "%TEC_B64%" echo(cGFyYXIgYXBsaWNhdGl2byBlc3BlY2lmaWNvIHZpYSBXaW5nZXQiCiAgICAgICAgV3JpdGUtSG9z
>> "%TEC_B64%" echo(dCAiIDUuIFJlaW5zdGFsYXIgcGFjb3RlIHZpYSBXaW5nZXQiCiAgICAgICAgV3JpdGUtSG9zdCAi
>> "%TEC_B64%" echo(IDYuIERpYWdub3N0aWNhciBDaG9jb2xhdGV5IgogICAgICAgIFdyaXRlLUhvc3QgIiA3LiBMaW1w
>> "%TEC_B64%" echo(YXIgY2FjaGUgQ2hvY29sYXRleSIKICAgICAgICBXcml0ZS1Ib3N0ICIgOC4gUmVpbnN0YWxhciBw
>> "%TEC_B64%" echo(YWNvdGUgdmlhIENob2NvbGF0ZXkiCiAgICAgICAgV3JpdGUtSG9zdCAiIDkuIFZlcmlmaWNhciBs
>> "%TEC_B64%" echo(b2dzIENob2NvbGF0ZXkiCiAgICAgICAgV3JpdGUtSG9zdCAiMTAuIEF0dWFsaXphciBwYWNvdGUg
>> "%TEC_B64%" echo(ZXNwZWNpZmljbyB2aWEgV2luZ2V0IgogICAgICAgIFdyaXRlLUhvc3QgIjExLiBBdHVhbGl6YXIg
>> "%TEC_B64%" echo(cGFjb3RlIGVzcGVjaWZpY28gdmlhIENob2NvbGF0ZXkiCiAgICAgICAgV3JpdGUtSG9zdCAiMTIu
>> "%TEC_B64%" echo(IEZpeGFyL0Rlc3RyYW5jYXIgdmVyc2FvIGRlIHBhY290ZSAoY2hvY28gcGluKSIKICAgICAgICBX
>> "%TEC_B64%" echo(cml0ZS1Ib3N0ICIxMy4gQXR1YWxpemFyIG8gcHJvcHJpbyBDaG9jb2xhdGV5IgogICAgICAgIFdy
>> "%TEC_B64%" echo(aXRlLUhvc3QgIjE0LiBWZXJpZmljYXIgcGFjb3RlcyBDaG9jbyBxdWVicmFkb3MvaW5jb21wbGV0
>> "%TEC_B64%" echo(b3MiCiAgICAgICAgV3JpdGUtSG9zdCAiMTUuIE9yaWVudGFjYW86IENob2NvbGF0ZXkgY29ycm9t
>> "%TEC_B64%" echo(cGlkbyAvIHJlaW5zdGFsYWNhbyIKICAgICAgICBXcml0ZS1Ib3N0ICIgMC4gVm9sdGFyIGFvIG1l
>> "%TEC_B64%" echo(bnUgcHJpbmNpcGFsIgogICAgICAgIFdyaXRlLUhvc3QgIiIKICAgICAgICAkb3BjYW8gPSBSZWFk
>> "%TEC_B64%" echo(LUhvc3QgIkVzY29saGEgdW1hIG9ww6fDo28iCiAgICAgICAgaWYgKCRudWxsIC1lcSAkb3BjYW8g
>> "%TEC_B64%" echo(LWFuZCBbQ29uc29sZV06OklzSW5wdXRSZWRpcmVjdGVkKSB7IGJyZWFrIH0KCiAgICAgICAgc3dp
>> "%TEC_B64%" echo(dGNoICgkb3BjYW8pIHsKICAgICAgICAgICAgIjEiIHsKICAgICAgICAgICAgICAgIGlmIChUZXN0
>> "%TEC_B64%" echo(YXItQ29tYW5kbyAid2luZ2V0IikgewogICAgICAgICAgICAgICAgICAgICRpbmZvID0gd2luZ2V0
>> "%TEC_B64%" echo(IC0taW5mbyAyPiYxCiAgICAgICAgICAgICAgICAgICAgJGluZm8KICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICBXcml0ZS1Ib3N0ICIiCiAgICAgICAgICAgICAgICAgICAgJGxvZ1BhdGggPSAkaW5mbyB8IFNl
>> "%TEC_B64%" echo(bGVjdC1TdHJpbmcgIldpbmRvd3MgUGFja2FnZSBNYW5hZ2VyIExvZ3N8TG9nc3xsb2cuKmZvbGRl
>> "%TEC_B64%" echo(ciIgLUNhc2VTZW5zaXRpdmU6JGZhbHNlCiAgICAgICAgICAgICAgICAgICAgaWYgKCRsb2dQYXRo
>> "%TEC_B64%" echo(KSB7CiAgICAgICAgICAgICAgICAgICAgICAgIFdyaXRlLUhvc3QgIlBhc3RhIGRlIGxvZ3MgZG8g
>> "%TEC_B64%" echo(V2luZ2V0OiIgLUZvcmVncm91bmRDb2xvciBZZWxsb3cKICAgICAgICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(V3JpdGUtSG9zdCAiICAkbG9nUGF0aCIgLUZvcmVncm91bmRDb2xvciBDeWFuCiAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgfSBlbHNlIHsKICAgICAgICAgICAgICAgICAgICAgICAgV3JpdGUtSG9zdCAiUGFz
>> "%TEC_B64%" echo(dGEgZGUgbG9ncyBkbyBXaW5nZXQ6ICVMT0NBTEFQUERBVEElXFBhY2thZ2VzXE1pY3Jvc29mdC5E
>> "%TEC_B64%" echo(ZXNrdG9wQXBwSW5zdGFsbGVyXzh3ZWt5YjNkOGJid2VcTG9jYWxTdGF0ZVxEaWFnT3V0cHV0RGly
>> "%TEC_B64%" echo(IiAtRm9yZWdyb3VuZENvbG9yIEN5YW4KICAgICAgICAgICAgICAgICAgICB9CiAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgV3JpdGUtSG9zdCAiIgogICAgICAgICAgICAgICAgICAgIHdpbmdldCBzb3VyY2Ug
>> "%TEC_B64%" echo(bGlzdAogICAgICAgICAgICAgICAgICAgIEVzY3JldmVyLUxvZ1dpbmdldCAiRGlhZ25vc3RpY28g
>> "%TEC_B64%" echo(V2luZ2V0IGV4ZWN1dGFkbyIKICAgICAgICAgICAgICAgICAgICBpZiAoQ29uZmlybWFyLUFjYW8g
>> "%TEC_B64%" echo(IkRlc2VqYSB0YW1iZW0gYXR1YWxpemFyIGFzIGZvbnRlcyBkbyBXaW5nZXQ/IikgewogICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAkbnVsbCA9IEV4ZWN1dGFyLUNvbWFuZG8gLUNvbWFuZG8gIndpbmdl
>> "%TEC_B64%" echo(dCBzb3VyY2UgdXBkYXRlIiAtRGVzY3JpY2FvICJBdHVhbGl6YXIgZm9udGVzIGRvIFdpbmdldCAo
>> "%TEC_B64%" echo(ZGlhZ25vc3RpY28pIgogICAgICAgICAgICAgICAgICAgIH0KICAgICAgICAgICAgICAgIH0gZWxz
>> "%TEC_B64%" echo(ZSB7CiAgICAgICAgICAgICAgICAgICAgRXNjcmV2ZXItRXJybyAiV2luZ2V0IG5hbyBlc3RhIGlu
>> "%TEC_B64%" echo(c3RhbGFkby4iCiAgICAgICAgICAgICAgICB9CiAgICAgICAgICAgICAgICBQYXVzYXIKICAgICAg
>> "%TEC_B64%" echo(ICAgICAgfQogICAgICAgICAgICAiMiIgewogICAgICAgICAgICAgICAgaWYgKFRlc3Rhci1Db21h
>> "%TEC_B64%" echo(bmRvICJ3aW5nZXQiKSB7CiAgICAgICAgICAgICAgICAgICAgaWYgKENvbmZpcm1hci1BY2FvQ3Jp
>> "%TEC_B64%" echo(dGljYSAiRGVzZWphIHJlc2V0YXIgVE9EQVMgYXMgZm9udGVzIGRvIFdpbmdldD8gSXNzbyBwb2Rl
>> "%TEC_B64%" echo(IGV4aWdpciBjb25maWd1cmFjYW8gcG9zdGVyaW9yLiIpIHsKICAgICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgJG51bGwgPSBFeGVjdXRhci1Db21hbmRvIC1Db21hbmRvICJ3aW5nZXQgc291cmNlIHJlc2V0
>> "%TEC_B64%" echo(IC0tZm9yY2UiIC1EZXNjcmljYW8gIlJlc2V0YXIgZm9udGVzIGRvIFdpbmdldCIKICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgRXNjcmV2ZXItTG9nV2luZ2V0ICJGb250ZXMgV2luZ2V0IHJlc2V0YWRh
>> "%TEC_B64%" echo(cyIKICAgICAgICAgICAgICAgICAgICAgICAgRXNjcmV2ZXItU3VjZXNzbyAiRm9udGVzIFdpbmdl
>> "%TEC_B64%" echo(dCByZWRlZmluaWRhcy4iCiAgICAgICAgICAgICAgICAgICAgfQogICAgICAgICAgICAgICAgfSBl
>> "%TEC_B64%" echo(bHNlIHsKICAgICAgICAgICAgICAgICAgICBFc2NyZXZlci1FcnJvICJXaW5nZXQgbmFvIGVzdGEg
>> "%TEC_B64%" echo(aW5zdGFsYWRvLiIKICAgICAgICAgICAgICAgIH0KICAgICAgICAgICAgICAgIFBhdXNhcgogICAg
>> "%TEC_B64%" echo(ICAgICAgICB9CiAgICAgICAgICAgICIzIiB7CiAgICAgICAgICAgICAgICBFc2NyZXZlci1JbmZv
>> "%TEC_B64%" echo(ICJWZXJpZmljYW5kbyBtb2R1bG8gTWljcm9zb2Z0LldpbkdldC5DbGllbnQuLi4iCiAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAkbW9kdWxvID0gR2V0LU1vZHVsZSAtTmFtZSBNaWNyb3NvZnQuV2luR2V0LkNsaWVu
>> "%TEC_B64%" echo(dCAtTGlzdEF2YWlsYWJsZQogICAgICAgICAgICAgICAgaWYgKC1ub3QgJG1vZHVsbykgewogICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgIEVzY3JldmVyLUF2aXNvICJNb2R1bG8gTWljcm9zb2Z0LldpbkdldC5D
>> "%TEC_B64%" echo(bGllbnQgbmFvIGVuY29udHJhZG8uIgogICAgICAgICAgICAgICAgICAgIGlmIChDb25maXJtYXIt
>> "%TEC_B64%" echo(QWNhbyAiRGVzZWphIGluc3RhbGFyIG8gbW9kdWxvIE1pY3Jvc29mdC5XaW5HZXQuQ2xpZW50PyIp
>> "%TEC_B64%" echo(IHsKICAgICAgICAgICAgICAgICAgICAgICAgdHJ5IHsKICAgICAgICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgIEluc3RhbGwtUGFja2FnZVByb3ZpZGVyIC1OYW1lIE51R2V0IC1Gb3JjZSAtRXJyb3JBY3Rp
>> "%TEC_B64%" echo(b24gU2lsZW50bHlDb250aW51ZQogICAgICAgICAgICAgICAgICAgICAgICAgICAgSW5zdGFsbC1N
>> "%TEC_B64%" echo(b2R1bGUgLU5hbWUgTWljcm9zb2Z0LldpbkdldC5DbGllbnQgLUZvcmNlIC1SZXBvc2l0b3J5IFBT
>> "%TEC_B64%" echo(R2FsbGVyeSAtQWxsb3dDbG9iYmVyCiAgICAgICAgICAgICAgICAgICAgICAgICAgICBFc2NyZXZl
>> "%TEC_B64%" echo(ci1Mb2dXaW5nZXQgIk1vZHVsbyBNaWNyb3NvZnQuV2luR2V0LkNsaWVudCBpbnN0YWxhZG8iCiAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICAgICAgICBFc2NyZXZlci1TdWNlc3NvICJNb2R1bG8gTWljcm9z
>> "%TEC_B64%" echo(b2Z0LldpbkdldC5DbGllbnQgaW5zdGFsYWRvLiIKICAgICAgICAgICAgICAgICAgICAgICAgfSBj
>> "%TEC_B64%" echo(YXRjaCB7CiAgICAgICAgICAgICAgICAgICAgICAgICAgICBFc2NyZXZlci1FcnJvICJGYWxoYSBh
>> "%TEC_B64%" echo(byBpbnN0YWxhciBtb2R1bG86ICQoJF8uRXhjZXB0aW9uLk1lc3NhZ2UpIgogICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICB9CiAgICAgICAgICAgICAgICAgICAgfQogICAgICAgICAgICAgICAgfSBlbHNl
>> "%TEC_B64%" echo(IHsKICAgICAgICAgICAgICAgICAgICBFc2NyZXZlci1JbmZvICJNb2R1bG8gTWljcm9zb2Z0Lldp
>> "%TEC_B64%" echo(bkdldC5DbGllbnQgZW5jb250cmFkby4gRXhlY3V0YW5kbyByZXBhcm8uLi4iCiAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgdHJ5IHsKICAgICAgICAgICAgICAgICAgICAgICAgUmVwYWlyLVdpbkdldFBhY2th
>> "%TEC_B64%" echo(Z2VNYW5hZ2VyIC1Gb3JjZSAtTGF0ZXN0CiAgICAgICAgICAgICAgICAgICAgICAgIEVzY3JldmVy
>> "%TEC_B64%" echo(LUxvZ1dpbmdldCAiV2luZ2V0IHJlcGFyYWRvIHZpYSBSZXBhaXItV2luR2V0UGFja2FnZU1hbmFn
>> "%TEC_B64%" echo(ZXIiCiAgICAgICAgICAgICAgICAgICAgICAgIEVzY3JldmVyLVN1Y2Vzc28gIlJlcGFybyBkbyBX
>> "%TEC_B64%" echo(aW5nZXQgY29uY2x1aWRvLiIKICAgICAgICAgICAgICAgICAgICB9IGNhdGNoIHsKICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgRXNjcmV2ZXItRXJybyAiRmFsaGEgbm8gcmVwYXJvOiAkKCRfLkV4Y2Vw
>> "%TEC_B64%" echo(dGlvbi5NZXNzYWdlKSIKICAgICAgICAgICAgICAgICAgICB9CiAgICAgICAgICAgICAgICB9CiAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICBQYXVzYXIKICAgICAgICAgICAgfQogICAgICAgICAgICAiNCIgewogICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgaWYgKFRlc3Rhci1Db21hbmRvICJ3aW5nZXQiKSB7CiAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgJGlkID0gU2FuaXRpemFyLUlucHV0IChSZWFkLUhvc3QgIkRpZ2l0ZSBvIElEIGRvIHBh
>> "%TEC_B64%" echo(Y290ZSBwYXJhIHJlcGFyYXIiKQogICAgICAgICAgICAgICAgICAgIGlmICgkaWQpIHsKICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgJG51bGwgPSBFeGVjdXRhci1Db21hbmRvIC1Db21hbmRvICJ3aW5n
>> "%TEC_B64%" echo(ZXQgcmVwYWlyIC0taWQgJGlkIiAtRGVzY3JpY2FvICJSZXBhcmFyIHBhY290ZSAkaWQgdmlhIFdp
>> "%TEC_B64%" echo(bmdldCIKICAgICAgICAgICAgICAgICAgICAgICAgRXNjcmV2ZXItTG9nV2luZ2V0ICJSZXBhcm8g
>> "%TEC_B64%" echo(ZXhlY3V0YWRvIHBhcmEgJGlkIgogICAgICAgICAgICAgICAgICAgIH0KICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(IH0gZWxzZSB7CiAgICAgICAgICAgICAgICAgICAgRXNjcmV2ZXItRXJybyAiV2luZ2V0IG5hbyBl
>> "%TEC_B64%" echo(c3RhIGluc3RhbGFkby4iCiAgICAgICAgICAgICAgICB9CiAgICAgICAgICAgICAgICBQYXVzYXIK
>> "%TEC_B64%" echo(ICAgICAgICAgICAgfQogICAgICAgICAgICAiNSIgewogICAgICAgICAgICAgICAgaWYgKFRlc3Rh
>> "%TEC_B64%" echo(ci1Db21hbmRvICJ3aW5nZXQiKSB7CiAgICAgICAgICAgICAgICAgICAgJGlkID0gU2FuaXRpemFy
>> "%TEC_B64%" echo(LUlucHV0IChSZWFkLUhvc3QgIkRpZ2l0ZSBvIElEIGRvIHBhY290ZSBwYXJhIHJlaW5zdGFsYXIi
>> "%TEC_B64%" echo(KQogICAgICAgICAgICAgICAgICAgIGlmICgkaWQgLWFuZCAoQ29uZmlybWFyLUFjYW8gIkRlc2Vq
>> "%TEC_B64%" echo(YSBkZXNpbnN0YWxhciBlIHJlaW5zdGFsYXIgbyBwYWNvdGUgJGlkPyIpKSB7CiAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgIGlmIChUZXN0YXItRXNwYWNvRGlzY28gLUNhbWluaG8gIkM6XCIgLU1pbmlt
>> "%TEC_B64%" echo(b01CIDIwNDgpIHsKICAgICAgICAgICAgICAgICAgICAgICAgICAgICRudWxsID0gRXhlY3V0YXIt
>> "%TEC_B64%" echo(Q29tYW5kbyAtQ29tYW5kbyAid2luZ2V0IHVuaW5zdGFsbCAtLWlkICRpZCIgLURlc2NyaWNhbyAi
>> "%TEC_B64%" echo(RGVzaW5zdGFsYXIgJGlkIChyZWluc3RhbGFjYW8pIgogICAgICAgICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgJG51bGwgPSBFeGVjdXRhci1Db21hbmRvIC1Db21hbmRvICJ3aW5nZXQgaW5zdGFsbCAtLWlk
>> "%TEC_B64%" echo(ICRpZCAtLWFjY2VwdC1wYWNrYWdlLWFncmVlbWVudHMgLS1hY2NlcHQtc291cmNlLWFncmVlbWVu
>> "%TEC_B64%" echo(dHMiIC1EZXNjcmljYW8gIlJlaW5zdGFsYXIgJGlkIgogICAgICAgICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgaWYgKCRTY3JpcHQ6RHJ5UnVuIC1vciAkTEFTVEVYSVRDT0RFIC1lcSAwKSB7CiAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICAgICAgRXNjcmV2ZXItTG9nV2luZ2V0ICJSZWluc3RhbGFjYW8g
>> "%TEC_B64%" echo(Y29uY2x1aWRhIGRlICRpZCIKICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICBFc2NyZXZl
>> "%TEC_B64%" echo(ci1TdWNlc3NvICJSZWluc3RhbGFjYW8gY29uY2x1aWRhLiIKICAgICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgIH0gZWxzZSB7CiAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgRXNjcmV2ZXIt
>> "%TEC_B64%" echo(RXJybyAiUmVpbnN0YWxhY2FvIGRlICRpZCBmYWxob3UgKGNvZGlnbyAkTEFTVEVYSVRDT0RFKS4i
>> "%TEC_B64%" echo(CiAgICAgICAgICAgICAgICAgICAgICAgICAgICB9CiAgICAgICAgICAgICAgICAgICAgICAgIH0K
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICB9CiAgICAgICAgICAgICAgICB9IGVsc2UgewogICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgIEVzY3JldmVyLUVycm8gIldpbmdldCBuYW8gZXN0YSBpbnN0YWxhZG8uIgogICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgfQogICAgICAgICAgICAgICAgUGF1c2FyCiAgICAgICAgICAgIH0KICAgICAg
>> "%TEC_B64%" echo(ICAgICAgIjYiIHsKICAgICAgICAgICAgICAgIGlmIChUZXN0YXItQ29tYW5kbyAiY2hvY28iKSB7
>> "%TEC_B64%" echo(CiAgICAgICAgICAgICAgICAgICAgY2hvY28gLS12ZXJzaW9uCiAgICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(V3JpdGUtSG9zdCAiIgogICAgICAgICAgICAgICAgICAgIGNob2NvIGZlYXR1cmUgbGlzdAogICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgIFdyaXRlLUhvc3QgIiIKICAgICAgICAgICAgICAgICAgICBjaG9jbyBz
>> "%TEC_B64%" echo(b3VyY2UgbGlzdAogICAgICAgICAgICAgICAgICAgIFdyaXRlLUhvc3QgIiIKICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICBjaG9jbyBjb25maWcgbGlzdAogICAgICAgICAgICAgICAgICAgIEVzY3JldmVyLUxv
>> "%TEC_B64%" echo(Z0Nob2NvICJEaWFnbm9zdGljbyBDaG9jb2xhdGV5IGV4ZWN1dGFkbyIKICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(IH0gZWxzZSB7CiAgICAgICAgICAgICAgICAgICAgRXNjcmV2ZXItRXJybyAiQ2hvY29sYXRleSBu
>> "%TEC_B64%" echo(YW8gZXN0YSBpbnN0YWxhZG8uIgogICAgICAgICAgICAgICAgfQogICAgICAgICAgICAgICAgUGF1
>> "%TEC_B64%" echo(c2FyCiAgICAgICAgICAgIH0KICAgICAgICAgICAgIjciIHsKICAgICAgICAgICAgICAgIGlmIChU
>> "%TEC_B64%" echo(ZXN0YXItQ29tYW5kbyAiY2hvY28iKSB7CiAgICAgICAgICAgICAgICAgICAgaWYgKENvbmZpcm1h
>> "%TEC_B64%" echo(ci1BY2FvICJEZXNlamEgbGltcGFyIG8gY2FjaGUgZG8gQ2hvY29sYXRleT8iKSB7CiAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICRudWxsID0gRXhlY3V0YXItQ29tYW5kbyAtQ29tYW5kbyAiY2hvY28g
>> "%TEC_B64%" echo(Y2FjaGUgcmVtb3ZlIiAtRGVzY3JpY2FvICJMaW1wYXIgY2FjaGUgZG8gQ2hvY29sYXRleSIKICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICAgaWYgKCRTY3JpcHQ6RHJ5UnVuIC1vciAkTEFTVEVYSVRDT0RF
>> "%TEC_B64%" echo(IC1lcSAwKSB7CiAgICAgICAgICAgICAgICAgICAgICAgICAgICBFc2NyZXZlci1Mb2dDaG9jbyAi
>> "%TEC_B64%" echo(Q2FjaGUgQ2hvY29sYXRleSBsaW1wbyIKICAgICAgICAgICAgICAgICAgICAgICAgICAgIEVzY3Jl
>> "%TEC_B64%" echo(dmVyLVN1Y2Vzc28gIkNhY2hlIENob2NvbGF0ZXkgbGltcG8uIgogICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICB9IGVsc2UgewogICAgICAgICAgICAgICAgICAgICAgICAgICAgRXNjcmV2ZXItRXJybyAi
>> "%TEC_B64%" echo(RmFsaGEgYW8gbGltcGFyIG8gY2FjaGUgZG8gQ2hvY29sYXRleSAoY29kaWdvICRMQVNURVhJVENP
>> "%TEC_B64%" echo(REUpLiIKICAgICAgICAgICAgICAgICAgICAgICAgfQogICAgICAgICAgICAgICAgICAgIH0KICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgIH0gZWxzZSB7CiAgICAgICAgICAgICAgICAgICAgRXNjcmV2ZXItRXJybyAi
>> "%TEC_B64%" echo(Q2hvY29sYXRleSBuYW8gZXN0YSBpbnN0YWxhZG8uIgogICAgICAgICAgICAgICAgfQogICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgUGF1c2FyCiAgICAgICAgICAgIH0KICAgICAgICAgICAgIjgiIHsKICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgIGlmIChUZXN0YXItQ29tYW5kbyAiY2hvY28iKSB7CiAgICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(JHBhY290ZSA9IFNhbml0aXphci1JbnB1dCAoUmVhZC1Ib3N0ICJEaWdpdGUgbyBub21lIGRvIHBh
>> "%TEC_B64%" echo(Y290ZSBwYXJhIHJlaW5zdGFsYXIiKQogICAgICAgICAgICAgICAgICAgIGlmICgkcGFjb3RlIC1h
>> "%TEC_B64%" echo(bmQgKENvbmZpcm1hci1BY2FvICJEZXNlamEgZGVzaW5zdGFsYXIgZSByZWluc3RhbGFyICRwYWNv
>> "%TEC_B64%" echo(dGU/IikpIHsKICAgICAgICAgICAgICAgICAgICAgICAgaWYgKFRlc3Rhci1Fc3BhY29EaXNjbyAt
>> "%TEC_B64%" echo(Q2FtaW5obyAiQzpcIiAtTWluaW1vTUIgMjA0OCkgewogICAgICAgICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgJG51bGwgPSBFeGVjdXRhci1Db21hbmRvIC1Db21hbmRvICJjaG9jbyB1bmluc3RhbGwgJHBh
>> "%TEC_B64%" echo(Y290ZSAteSIgLURlc2NyaWNhbyAiRGVzaW5zdGFsYXIgJHBhY290ZSAocmVpbnN0YWxhY2FvKSIK
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICAgICAgICAgICRudWxsID0gRXhlY3V0YXItQ29tYW5kbyAtQ29t
>> "%TEC_B64%" echo(YW5kbyAiY2hvY28gaW5zdGFsbCAkcGFjb3RlIC15IiAtRGVzY3JpY2FvICJSZWluc3RhbGFyICRw
>> "%TEC_B64%" echo(YWNvdGUiCiAgICAgICAgICAgICAgICAgICAgICAgICAgICBpZiAoJFNjcmlwdDpEcnlSdW4gLW9y
>> "%TEC_B64%" echo(ICRMQVNURVhJVENPREUgLWVxIDApIHsKICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICBF
>> "%TEC_B64%" echo(c2NyZXZlci1Mb2dDaG9jbyAiUmVpbnN0YWxhY2FvIGNvbmNsdWlkYSBkZSAkcGFjb3RlIgogICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICAgICAgICAgIEVzY3JldmVyLVN1Y2Vzc28gIlJlaW5zdGFsYWNh
>> "%TEC_B64%" echo(byBjb25jbHVpZGEuIgogICAgICAgICAgICAgICAgICAgICAgICAgICAgfSBlbHNlIHsKICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICAgICAgICBFc2NyZXZlci1FcnJvICJSZWluc3RhbGFjYW8gZGUg
>> "%TEC_B64%" echo(JHBhY290ZSBmYWxob3UgKGNvZGlnbyAkTEFTVEVYSVRDT0RFKS4iCiAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICB9CiAgICAgICAgICAgICAgICAgICAgICAgIH0KICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICB9CiAgICAgICAgICAgICAgICB9IGVsc2UgewogICAgICAgICAgICAgICAgICAgIEVzY3JldmVy
>> "%TEC_B64%" echo(LUVycm8gIkNob2NvbGF0ZXkgbmFvIGVzdGEgaW5zdGFsYWRvLiIKICAgICAgICAgICAgICAgIH0K
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgIFBhdXNhcgogICAgICAgICAgICB9CiAgICAgICAgICAgICI5IiB7CiAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAkbG9nQ2hvY28gPSAiQzpcUHJvZ3JhbURhdGFcY2hvY29sYXRleVxsb2dz
>> "%TEC_B64%" echo(XGNob2NvbGF0ZXkubG9nIgogICAgICAgICAgICAgICAgaWYgKFRlc3QtUGF0aCAkbG9nQ2hvY28p
>> "%TEC_B64%" echo(IHsKICAgICAgICAgICAgICAgICAgICBFc2NyZXZlci1JbmZvICJFeGliaW5kbyB1bHRpbWFzIDUw
>> "%TEC_B64%" echo(IGxpbmhhcyBkbyBsb2cgQ2hvY29sYXRleS4uLiIKICAgICAgICAgICAgICAgICAgICBHZXQtQ29u
>> "%TEC_B64%" echo(dGVudCAkbG9nQ2hvY28gLVRhaWwgNTAKICAgICAgICAgICAgICAgIH0gZWxzZSB7CiAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgRXNjcmV2ZXItQXZpc28gIkxvZyBDaG9jb2xhdGV5IG5hbyBlbmNvbnRyYWRv
>> "%TEC_B64%" echo(IGVtICRsb2dDaG9jbyIKICAgICAgICAgICAgICAgICAgICBFc2NyZXZlci1JbmZvICJMb2cgZG8g
>> "%TEC_B64%" echo(bW9kdWxvIDMgZGlzcG9uaXZlbCBlbTogJFNjcmlwdDpDaG9jb0xvZ0ZpbGUiCiAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICB9CiAgICAgICAgICAgICAgICBQYXVzYXIKICAgICAgICAgICAgfQogICAgICAgICAgICAi
>> "%TEC_B64%" echo(MTAiIHsKICAgICAgICAgICAgICAgIGlmIChUZXN0YXItQ29tYW5kbyAid2luZ2V0IikgewogICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICRpZCA9IFNhbml0aXphci1JbnB1dCAoUmVhZC1Ib3N0ICJEaWdpdGUg
>> "%TEC_B64%" echo(byBJRCBkbyBwYWNvdGUgcGFyYSBhdHVhbGl6YXIgKGV4OiA3emlwLjd6aXApIikKICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICBpZiAoJGlkKSB7CiAgICAgICAgICAgICAgICAgICAgICAgICRudWxsID0gRXhl
>> "%TEC_B64%" echo(Y3V0YXItQ29tYW5kbyAtQ29tYW5kbyAid2luZ2V0IHVwZ3JhZGUgLS1pZCAkaWQgLS1hY2NlcHQt
>> "%TEC_B64%" echo(cGFja2FnZS1hZ3JlZW1lbnRzIC0tYWNjZXB0LXNvdXJjZS1hZ3JlZW1lbnRzIiAtRGVzY3JpY2Fv
>> "%TEC_B64%" echo(ICJBdHVhbGl6YXIgcGFjb3RlICRpZCB2aWEgV2luZ2V0IgogICAgICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICBFc2NyZXZlci1Mb2dXaW5nZXQgIlVwZ3JhZGUgZXhlY3V0YWRvIHBhcmEgJGlkIgogICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgIH0KICAgICAgICAgICAgICAgIH0gZWxzZSB7CiAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgRXNjcmV2ZXItRXJybyAiV2luZ2V0IG5hbyBlc3RhIGluc3RhbGFkby4iCiAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICB9CiAgICAgICAgICAgICAgICBQYXVzYXIKICAgICAgICAgICAgfQogICAgICAgICAgICAi
>> "%TEC_B64%" echo(MTEiIHsKICAgICAgICAgICAgICAgIGlmIChUZXN0YXItQ29tYW5kbyAiY2hvY28iKSB7CiAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgJHBhY290ZSA9IFNhbml0aXphci1JbnB1dCAoUmVhZC1Ib3N0ICJEaWdp
>> "%TEC_B64%" echo(dGUgbyBub21lIGRvIHBhY290ZSBwYXJhIGF0dWFsaXphciAoZXg6IDd6aXApIikKICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICBpZiAoJHBhY290ZSkgewogICAgICAgICAgICAgICAgICAgICAgICAkbnVsbCA9
>> "%TEC_B64%" echo(IEV4ZWN1dGFyLUNvbWFuZG8gLUNvbWFuZG8gImNob2NvIHVwZ3JhZGUgJHBhY290ZSAteSIgLURl
>> "%TEC_B64%" echo(c2NyaWNhbyAiQXR1YWxpemFyIHBhY290ZSAkcGFjb3RlIHZpYSBDaG9jb2xhdGV5IgogICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICBFc2NyZXZlci1Mb2dDaG9jbyAiVXBncmFkZSBleGVjdXRhZG8gcGFy
>> "%TEC_B64%" echo(YSAkcGFjb3RlIgogICAgICAgICAgICAgICAgICAgIH0KICAgICAgICAgICAgICAgIH0gZWxzZSB7
>> "%TEC_B64%" echo(CiAgICAgICAgICAgICAgICAgICAgRXNjcmV2ZXItRXJybyAiQ2hvY29sYXRleSBuYW8gZXN0YSBp
>> "%TEC_B64%" echo(bnN0YWxhZG8uIgogICAgICAgICAgICAgICAgfQogICAgICAgICAgICAgICAgUGF1c2FyCiAgICAg
>> "%TEC_B64%" echo(ICAgICAgIH0KICAgICAgICAgICAgIjEyIiB7CiAgICAgICAgICAgICAgICBpZiAoLW5vdCAoVGVz
>> "%TEC_B64%" echo(dGFyLUNvbWFuZG8gImNob2NvIikpIHsKICAgICAgICAgICAgICAgICAgICBFc2NyZXZlci1FcnJv
>> "%TEC_B64%" echo(ICJDaG9jb2xhdGV5IG5hbyBlc3RhIGluc3RhbGFkby4iCiAgICAgICAgICAgICAgICB9IGVsc2Ug
>> "%TEC_B64%" echo(ewogICAgICAgICAgICAgICAgICAgIFdyaXRlLUhvc3QgIiIKICAgICAgICAgICAgICAgICAgICBX
>> "%TEC_B64%" echo(cml0ZS1Ib3N0ICIgIGEpIExpc3RhciBwYWNvdGVzIGZpeGFkb3MgKHBpbiBsaXN0KSIgLUZvcmVn
>> "%TEC_B64%" echo(cm91bmRDb2xvciBXaGl0ZQogICAgICAgICAgICAgICAgICAgIFdyaXRlLUhvc3QgIiAgYikgRml4
>> "%TEC_B64%" echo(YXIgdmVyc2FvIGRlIHVtIHBhY290ZSAocGluIGFkZCkiIC1Gb3JlZ3JvdW5kQ29sb3IgV2hpdGUK
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICBXcml0ZS1Ib3N0ICIgIGMpIERlc3RyYW5jYXIgdmVyc2FvIGRl
>> "%TEC_B64%" echo(IHVtIHBhY290ZSAocGluIHJlbW92ZSkiIC1Gb3JlZ3JvdW5kQ29sb3IgV2hpdGUKICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAkYWNhb1BpbiA9IFJlYWQtSG9zdCAiRXNjb2xoYSAoYS1jKSIKICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICBzd2l0Y2ggKCRhY2FvUGluKSB7CiAgICAgICAgICAgICAgICAgICAgICAgICJh
>> "%TEC_B64%" echo(IiB7IGNob2NvIHBpbiBsaXN0IH0KICAgICAgICAgICAgICAgICAgICAgICAgImIiIHsKICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICAgICRwa2cgPSBSZWFkLUhvc3QgIkRpZ2l0ZSBvIG5vbWUgZG8g
>> "%TEC_B64%" echo(cGFjb3RlIHBhcmEgZml4YXIiCiAgICAgICAgICAgICAgICAgICAgICAgICAgICBpZiAoJHBrZykg
>> "%TEC_B64%" echo(eyAkbnVsbCA9IEV4ZWN1dGFyLUNvbWFuZG8gLUNvbWFuZG8gImNob2NvIHBpbiBhZGQgLW4gJHBr
>> "%TEC_B64%" echo(ZyIgLURlc2NyaWNhbyAiRml4YXIgdmVyc2FvIGRlICRwa2ciIH0KICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgfQogICAgICAgICAgICAgICAgICAgICAgICAiYyIgewogICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgJHBrZyA9IFJlYWQtSG9zdCAiRGlnaXRlIG8gbm9tZSBkbyBwYWNvdGUgcGFyYSBk
>> "%TEC_B64%" echo(ZXN0cmFuY2FyIgogICAgICAgICAgICAgICAgICAgICAgICAgICAgaWYgKCRwa2cpIHsgJG51bGwg
>> "%TEC_B64%" echo(PSBFeGVjdXRhci1Db21hbmRvIC1Db21hbmRvICJjaG9jbyBwaW4gcmVtb3ZlIC1uICRwa2ciIC1E
>> "%TEC_B64%" echo(ZXNjcmljYW8gIkRlc3RyYW5jYXIgdmVyc2FvIGRlICRwa2ciIH0KICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgfQogICAgICAgICAgICAgICAgICAgIH0KICAgICAgICAgICAgICAgICAgICBFc2NyZXZl
>> "%TEC_B64%" echo(ci1Mb2dDaG9jbyAiT3BlcmFjYW8gcGluIGV4ZWN1dGFkYSIKICAgICAgICAgICAgICAgIH0KICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgIFBhdXNhcgogICAgICAgICAgICB9CiAgICAgICAgICAgICIxMyIgewogICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgaWYgKFRlc3Rhci1Db21hbmRvICJjaG9jbyIpIHsKICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICBFc2NyZXZlci1JbmZvICJBdHVhbGl6YW5kbyBmb250ZXMgZG8gQ2hvY29sYXRleS4uLiIK
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICBjaG9jbyBzb3VyY2UgbGlzdAogICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(IFdyaXRlLUhvc3QgIiIKICAgICAgICAgICAgICAgICAgICBpZiAoQ29uZmlybWFyLUFjYW8gIkRl
>> "%TEC_B64%" echo(c2VqYSBhdHVhbGl6YXIgbyBwcm9wcmlvIENob2NvbGF0ZXk/IikgewogICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAkbnVsbCA9IEV4ZWN1dGFyLUNvbWFuZG8gLUNvbWFuZG8gImNob2NvIHVwZ3JhZGUg
>> "%TEC_B64%" echo(Y2hvY29sYXRleSAteSIgLURlc2NyaWNhbyAiQXR1YWxpemFyIG8gcHJvcHJpbyBDaG9jb2xhdGV5
>> "%TEC_B64%" echo(IgogICAgICAgICAgICAgICAgICAgICAgICBpZiAoJFNjcmlwdDpEcnlSdW4gLW9yICRMQVNURVhJ
>> "%TEC_B64%" echo(VENPREUgLWVxIDApIHsKICAgICAgICAgICAgICAgICAgICAgICAgICAgIEVzY3JldmVyLUxvZ0No
>> "%TEC_B64%" echo(b2NvICJDaG9jb2xhdGV5IGF0dWFsaXphZG8iCiAgICAgICAgICAgICAgICAgICAgICAgICAgICBF
>> "%TEC_B64%" echo(c2NyZXZlci1TdWNlc3NvICJDaG9jb2xhdGV5IGF0dWFsaXphZG8uIgogICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICB9IGVsc2UgewogICAgICAgICAgICAgICAgICAgICAgICAgICAgRXNjcmV2ZXItRXJy
>> "%TEC_B64%" echo(byAiRmFsaGEgYW8gYXR1YWxpemFyIG8gQ2hvY29sYXRleSAoY29kaWdvICRMQVNURVhJVENPREUp
>> "%TEC_B64%" echo(LiIKICAgICAgICAgICAgICAgICAgICAgICAgfQogICAgICAgICAgICAgICAgICAgIH0KICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgIH0gZWxzZSB7CiAgICAgICAgICAgICAgICAgICAgRXNjcmV2ZXItRXJybyAiQ2hv
>> "%TEC_B64%" echo(Y29sYXRleSBuYW8gZXN0YSBpbnN0YWxhZG8uIgogICAgICAgICAgICAgICAgfQogICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgUGF1c2FyCiAgICAgICAgICAgIH0KICAgICAgICAgICAgIjE0IiB7CiAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICBpZiAoVGVzdGFyLUNvbWFuZG8gImNob2NvIikgewogICAgICAgICAgICAgICAgICAgIEVz
>> "%TEC_B64%" echo(Y3JldmVyLUluZm8gIlZlcmlmaWNhbmRvIHBhY290ZXMgQ2hvY29sYXRleS4uLiIKICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICB0cnkgewogICAgICAgICAgICAgICAgICAgICAgICAkcGFjb3RlcyA9IGNob2Nv
>> "%TEC_B64%" echo(IGxpc3QgLS1sb2NhbC1vbmx5IC0tbGltaXQtb3V0cHV0IDI+JjEKICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgJHByb2JsZW1hcyA9IEAoKQogICAgICAgICAgICAgICAgICAgICAgICBmb3JlYWNoICgk
>> "%TEC_B64%" echo(cCBpbiAkcGFjb3RlcykgewogICAgICAgICAgICAgICAgICAgICAgICAgICAgaWYgKCRwIC1tYXRj
>> "%TEC_B64%" echo(aCAnXihcUyspXHMrKFxTKyknKSB7CiAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgJHBr
>> "%TEC_B64%" echo(Z05hbWUgPSAkbWF0Y2hlc1sxXQogICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICRwa2dW
>> "%TEC_B64%" echo(ZXIgPSAkbWF0Y2hlc1syXQogICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICRpbmZvUGtn
>> "%TEC_B64%" echo(ID0gY2hvY28gaW5mbyAkcGtnTmFtZSAtLWxvY2FsLW9ubHkgMj4mMSB8IE91dC1TdHJpbmcKICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICAgICAgICAgICBpZiAoJGluZm9Qa2cgLW1hdGNoICJub3QgaW5z
>> "%TEC_B64%" echo(dGFsbGVkfG4vYSIpIHsKICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgJHByb2Js
>> "%TEC_B64%" echo(ZW1hcyArPSAkcGtnTmFtZQogICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgIH0KICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICAgIH0KICAgICAgICAgICAgICAgICAgICAgICAgfQogICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICBpZiAoJHByb2JsZW1hcy5Db3VudCAtZ3QgMCkgewogICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgV3JpdGUtSG9zdCAiUGFjb3RlcyBwb3NzaXZlbG1lbnRlIHF1ZWJy
>> "%TEC_B64%" echo(YWRvcy9pbmNvbXBsZXRvczoiIC1Gb3JlZ3JvdW5kQ29sb3IgUmVkCiAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICBmb3JlYWNoICgkcCBpbiAkcHJvYmxlbWFzKSB7IFdyaXRlLUhvc3QgIiAgJHAi
>> "%TEC_B64%" echo(IC1Gb3JlZ3JvdW5kQ29sb3IgV2hpdGUgfQogICAgICAgICAgICAgICAgICAgICAgICB9IGVsc2Ug
>> "%TEC_B64%" echo(ewogICAgICAgICAgICAgICAgICAgICAgICAgICAgJHRvdGFsUGtncyA9ICgkcGFjb3RlcyB8IE1l
>> "%TEC_B64%" echo(YXN1cmUtT2JqZWN0KS5Db3VudAogICAgICAgICAgICAgICAgICAgICAgICAgICAgRXNjcmV2ZXIt
>> "%TEC_B64%" echo(SW5mbyAiTmVuaHVtIHBhY290ZSBxdWVicmFkbyBkZXRlY3RhZG8uIFRvdGFsOiAkdG90YWxQa2dz
>> "%TEC_B64%" echo(IHBhY290ZXMgaW5zdGFsYWRvcy4iCiAgICAgICAgICAgICAgICAgICAgICAgIH0KICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgRXNjcmV2ZXItTG9nQ2hvY28gIlZlcmlmaWNhY2FvIGRlIHBhY290ZXMg
>> "%TEC_B64%" echo(cXVlYnJhZG9zIGNvbmNsdWlkYSIKICAgICAgICAgICAgICAgICAgICB9IGNhdGNoIHsKICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgRXNjcmV2ZXItRXJybyAiRmFsaGEgYW8gdmVyaWZpY2FyIHBhY290
>> "%TEC_B64%" echo(ZXM6ICQoJF8uRXhjZXB0aW9uLk1lc3NhZ2UpIgogICAgICAgICAgICAgICAgICAgIH0KICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgIH0gZWxzZSB7CiAgICAgICAgICAgICAgICAgICAgRXNjcmV2ZXItRXJybyAiQ2hv
>> "%TEC_B64%" echo(Y29sYXRleSBuYW8gZXN0YSBpbnN0YWxhZG8uIgogICAgICAgICAgICAgICAgfQogICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgUGF1c2FyCiAgICAgICAgICAgIH0KICAgICAgICAgICAgIjE1IiB7CiAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICBXcml0ZS1Ib3N0ICIiCiAgICAgICAgICAgICAgICBXcml0ZS1Ib3N0ICJPUklFTlRBQ0FP
>> "%TEC_B64%" echo(OiBDSE9DT0xBVEVZIENPUlJPTVBJRE8gLyBSRUlOU1RBTEFDQU8iIC1Gb3JlZ3JvdW5kQ29sb3Ig
>> "%TEC_B64%" echo(WWVsbG93CiAgICAgICAgICAgICAgICBXcml0ZS1Ib3N0ICIiCiAgICAgICAgICAgICAgICBXcml0
>> "%TEC_B64%" echo(ZS1Ib3N0ICJTZSBvIENob2NvbGF0ZXkgZXN0aXZlciBjb3Jyb21waWRvIChjb21hbmRvcyBmYWxo
>> "%TEC_B64%" echo(YW0sIHBhY290ZXMgcXVlYnJhZG9zKToiIC1Gb3JlZ3JvdW5kQ29sb3IgV2hpdGUKICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgIFdyaXRlLUhvc3QgIiIKICAgICAgICAgICAgICAgIFdyaXRlLUhvc3QgIlBhc3NvIDEg
>> "%TEC_B64%" echo(LSBCYWNrdXAgZG9zIHBhY290ZXMgaW5zdGFsYWRvczoiIC1Gb3JlZ3JvdW5kQ29sb3IgQ3lhbgog
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgV3JpdGUtSG9zdCAiICBjaG9jbyBsaXN0IC0tbG9jYWwtb25seSAtLWxp
>> "%TEC_B64%" echo(bWl0LW91dHB1dCA+ICRTY3JpcHQ6RXhwb3J0RGlyXGNob2NvLWJhY2t1cC50eHQiIC1Gb3JlZ3Jv
>> "%TEC_B64%" echo(dW5kQ29sb3IgR3JheQogICAgICAgICAgICAgICAgV3JpdGUtSG9zdCAiIgogICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgV3JpdGUtSG9zdCAiUGFzc28gMiAtIFJlaW5zdGFsYWNhbyBjb250cm9sYWRhIGRvIENob2Nv
>> "%TEC_B64%" echo(bGF0ZXk6IiAtRm9yZWdyb3VuZENvbG9yIEN5YW4KICAgICAgICAgICAgICAgIFdyaXRlLUhvc3Qg
>> "%TEC_B64%" echo(IiAgT3BjYW8gMTogRGVzaW5zdGFsYXIgbyBDaG9jb2xhdGV5IGUgaW5zdGFsYXIgbm92YW1lbnRl
>> "%TEC_B64%" echo(IChvcGNhbyAyIGRvIE1vZHVsbyAyKS4iIC1Gb3JlZ3JvdW5kQ29sb3IgR3JheQogICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgV3JpdGUtSG9zdCAiICBPcGNhbyAyOiBSZXBhcmFyIGEgaW5zdGFsYWNhbyBleGVjdXRh
>> "%TEC_B64%" echo(bmRvIG8gc2NyaXB0IG9maWNpYWwgbm92YW1lbnRlLiIgLUZvcmVncm91bmRDb2xvciBHcmF5CiAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICBXcml0ZS1Ib3N0ICIiCiAgICAgICAgICAgICAgICBXcml0ZS1Ib3N0ICJB
>> "%TEC_B64%" echo(VEVOQ0FPIC0gTlVOQ0EgcmVtb3ZhIG1hbnVhbG1lbnRlIGEgcGFzdGEgQzpcUHJvZ3JhbURhdGFc
>> "%TEC_B64%" echo(Y2hvY29sYXRleSIgLUZvcmVncm91bmRDb2xvciBSZWQKICAgICAgICAgICAgICAgIFdyaXRlLUhv
>> "%TEC_B64%" echo(c3QgInNlbSBhbnRlcyBmYXplciBiYWNrdXAgY29tcGxldG8gZSB0ZXIgY2VydGV6YSBkZSBxdWUg
>> "%TEC_B64%" echo(ZGVzZWphIHJlbW92ZXIiIC1Gb3JlZ3JvdW5kQ29sb3IgUmVkCiAgICAgICAgICAgICAgICBXcml0
>> "%TEC_B64%" echo(ZS1Ib3N0ICJ0b2RvcyBvcyBwYWNvdGVzIGUgY29uZmlndXJhY29lcyBkbyBDaG9jb2xhdGV5LiIg
>> "%TEC_B64%" echo(LUZvcmVncm91bmRDb2xvciBSZWQKICAgICAgICAgICAgICAgIFdyaXRlLUhvc3QgIiIKICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgIFdyaXRlLUhvc3QgIlNlIHByZWNpc2FyIHJlbW92ZXIgY29tcGxldGFtZW50ZSwg
>> "%TEC_B64%" echo(ZXhlY3V0ZSBBTlRFUzoiIC1Gb3JlZ3JvdW5kQ29sb3IgWWVsbG93CiAgICAgICAgICAgICAgICBX
>> "%TEC_B64%" echo(cml0ZS1Ib3N0ICIgIDEuIEV4cG9ydGFyIGxpc3RhIGRlIHBhY290ZXM6IGNob2NvIGxpc3QgLS1s
>> "%TEC_B64%" echo(b2NhbC1vbmx5IC0tbGltaXQtb3V0cHV0ID4gbGlzdGEudHh0IiAtRm9yZWdyb3VuZENvbG9yIEdy
>> "%TEC_B64%" echo(YXkKICAgICAgICAgICAgICAgIFdyaXRlLUhvc3QgIiAgMi4gUmVtb3ZlciBjYWRhIHBhY290ZTog
>> "%TEC_B64%" echo(Y2hvY28gdW5pbnN0YWxsIFBBQ09URSAteSIgLUZvcmVncm91bmRDb2xvciBHcmF5CiAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICBXcml0ZS1Ib3N0ICIgIDMuIFJlbW92ZXIgcGFzdGE6IFJlbW92ZS1JdGVtICdDOlxQ
>> "%TEC_B64%" echo(cm9ncmFtRGF0YVxjaG9jb2xhdGV5JyAtUmVjdXJzZSAtRm9yY2UiIC1Gb3JlZ3JvdW5kQ29sb3Ig
>> "%TEC_B64%" echo(R3JheQogICAgICAgICAgICAgICAgV3JpdGUtSG9zdCAiICAgICAoYXBlbmFzIHNlIHRpdmVyIGFi
>> "%TEC_B64%" echo(c29sdXRhIGNlcnRlemEpIiAtRm9yZWdyb3VuZENvbG9yIFJlZAogICAgICAgICAgICAgICAgV3Jp
>> "%TEC_B64%" echo(dGUtSG9zdCAiIgogICAgICAgICAgICAgICAgV3JpdGUtSG9zdCAiUGFzc28gMyAtIFJlaW5zdGFs
>> "%TEC_B64%" echo(YXIgYSBwYXJ0aXIgZG8gYmFja3VwOiIgLUZvcmVncm91bmRDb2xvciBDeWFuCiAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICBXcml0ZS1Ib3N0ICIgIDEuIEluc3RhbGFyIENob2NvbGF0ZXkgKG9wY2FvIDIgZG8gTW9k
>> "%TEC_B64%" echo(dWxvIDIpIiAtRm9yZWdyb3VuZENvbG9yIEdyYXkKICAgICAgICAgICAgICAgIFdyaXRlLUhvc3Qg
>> "%TEC_B64%" echo(IiAgMi4gSW1wb3J0YXIgbGlzdGE6IGZvcmVhY2ggKFwkcCBpbiBHZXQtQ29udGVudCBsaXN0YS50
>> "%TEC_B64%" echo(eHQpIHsgY2hvY28gaW5zdGFsbCBcJHAgLXkgfSIgLUZvcmVncm91bmRDb2xvciBHcmF5CiAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICBQYXVzYXIKICAgICAgICAgICAgfQogICAgICAgICAgICBkZWZhdWx0IHsgRXNj
>> "%TEC_B64%" echo(cmV2ZXItQXZpc28gIk9wY2FvIGludmFsaWRhLiI7IFBhdXNhciB9CiAgICAgICAgfQogICAgfSB3
>> "%TEC_B64%" echo(aGlsZSAoJG9wY2FvIC1uZSAiMCIpCn0KCiMgPT09PT09PT09PT09PT09PT09PT09PT09PT09PT09
>> "%TEC_B64%" echo(PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09CiMgTcOTRFVMTyA0IC0gRElTTSwgU0ZDIEUg
>> "%TEC_B64%" echo(UkVQQVJBw4fDg08KIyA9PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09
>> "%TEC_B64%" echo(PT09PT09PT09PT09PT09PT0KCmZ1bmN0aW9uIE1lbnUtRGlzbVNmYyB7CiAgICBkbyB7CiAgICAg
>> "%TEC_B64%" echo(ICAgTW9zdHJhci1DYWJlY2FsaG8KICAgICAgICBXcml0ZS1Ib3N0ICI9PT0gNC4gRElTTSwgU0ZD
>> "%TEC_B64%" echo(IEUgUkVQQVJBw4fDg08gRE8gU0lTVEVNQSA9PT0iIC1Gb3JlZ3JvdW5kQ29sb3IgWWVsbG93CiAg
>> "%TEC_B64%" echo(ICAgICAgV3JpdGUtSG9zdCAiIgogICAgICAgIFdyaXRlLUhvc3QgIiAxLiBESVNNIENoZWNrSGVh
>> "%TEC_B64%" echo(bHRoIChkaWFnbm9zdGljbyByYXBpZG8pIgogICAgICAgIFdyaXRlLUhvc3QgIiAyLiBESVNNIFNj
>> "%TEC_B64%" echo(YW5IZWFsdGggKGRpYWdub3N0aWNvIGNvbXBsZXRvKSIKICAgICAgICBXcml0ZS1Ib3N0ICIgMy4g
>> "%TEC_B64%" echo(RElTTSBSZXN0b3JlSGVhbHRoIChyZXBhcm8gb25saW5lKSIKICAgICAgICBXcml0ZS1Ib3N0ICIg
>> "%TEC_B64%" echo(NC4gU0ZDIC9TY2FuTm93ICh2ZXJpZmljYWRvciBkZSBhcnF1aXZvcykiCiAgICAgICAgV3JpdGUt
>> "%TEC_B64%" echo(SG9zdCAiIDUuIFNlcXVlbmNpYSByZWNvbWVuZGFkYSBkZSByZXBhcm8gKDEgLT4gMiAtPiAzIC0+
>> "%TEC_B64%" echo(IDQpIgogICAgICAgIFdyaXRlLUhvc3QgIiA2LiBBbmFsaXNhciBDb21wb25lbnQgU3RvcmUgKFdp
>> "%TEC_B64%" echo(blN4UykiCiAgICAgICAgV3JpdGUtSG9zdCAiIDcuIExpbXBhciBDb21wb25lbnQgU3RvcmUgKFN0
>> "%TEC_B64%" echo(YXJ0Q29tcG9uZW50Q2xlYW51cCkiCiAgICAgICAgV3JpdGUtSG9zdCAiIDguIExpbXBhciBDb21w
>> "%TEC_B64%" echo(b25lbnQgU3RvcmUgY29tIFJlc2V0QmFzZSAoQVZBTkNBRE8pIgogICAgICAgIFdyaXRlLUhvc3Qg
>> "%TEC_B64%" echo(IiA5LiBBYnJpciBsb2dzIENCUyBlIERJU00iCiAgICAgICAgV3JpdGUtSG9zdCAiMTAuIERJU00g
>> "%TEC_B64%" echo(UmVzdG9yZUhlYWx0aCBjb20gZm9udGUgcGVyc29uYWxpemFkYSAoSVNPL1dJTSkiCiAgICAgICAg
>> "%TEC_B64%" echo(V3JpdGUtSG9zdCAiMTEuIFZlcmlmaWNhciBDQlMubG9nIGVtIGJ1c2NhIGRlIGNvcnJ1cGNvZXMg
>> "%TEC_B64%" echo(ZGV0ZWN0YWRhcyIKICAgICAgICBXcml0ZS1Ib3N0ICIgMC4gVm9sdGFyIGFvIG1lbnUgcHJpbmNp
>> "%TEC_B64%" echo(cGFsIgogICAgICAgIFdyaXRlLUhvc3QgIiIKICAgICAgICAkb3BjYW8gPSBSZWFkLUhvc3QgIkVz
>> "%TEC_B64%" echo(Y29saGEgdW1hIG9ww6fDo28iCiAgICAgICAgaWYgKCRudWxsIC1lcSAkb3BjYW8gLWFuZCBbQ29u
>> "%TEC_B64%" echo(c29sZV06OklzSW5wdXRSZWRpcmVjdGVkKSB7IGJyZWFrIH0KCiAgICAgICAgc3dpdGNoICgkb3Bj
>> "%TEC_B64%" echo(YW8pIHsKICAgICAgICAgICAgIjEiIHsKICAgICAgICAgICAgICAgIEV4ZWN1dGFyLUNvbWFuZG8g
>> "%TEC_B64%" echo(LUNvbWFuZG8gIkRJU00gL09ubGluZSAvQ2xlYW51cC1JbWFnZSAvQ2hlY2tIZWFsdGgiIC1EZXNj
>> "%TEC_B64%" echo(cmljYW8gIkRJU00gQ2hlY2tIZWFsdGgiCiAgICAgICAgICAgICAgICBQYXVzYXIKICAgICAgICAg
>> "%TEC_B64%" echo(ICAgfQogICAgICAgICAgICAiMiIgewogICAgICAgICAgICAgICAgRXhlY3V0YXItQ29tYW5kbyAt
>> "%TEC_B64%" echo(Q29tYW5kbyAiRElTTSAvT25saW5lIC9DbGVhbnVwLUltYWdlIC9TY2FuSGVhbHRoIiAtRGVzY3Jp
>> "%TEC_B64%" echo(Y2FvICJESVNNIFNjYW5IZWFsdGgiCiAgICAgICAgICAgICAgICBQYXVzYXIKICAgICAgICAgICAg
>> "%TEC_B64%" echo(fQogICAgICAgICAgICAiMyIgewogICAgICAgICAgICAgICAgaWYgKENvbmZpcm1hci1BY2FvICJE
>> "%TEC_B64%" echo(ZXNlamEgZXhlY3V0YXIgbyBESVNNIFJlc3RvcmVIZWFsdGg/IElzc28gcG9kZSBsZXZhciB2YXJp
>> "%TEC_B64%" echo(b3MgbWludXRvcy4iKSB7CiAgICAgICAgICAgICAgICAgICAgRXhlY3V0YXItQ29tYW5kbyAtQ29t
>> "%TEC_B64%" echo(YW5kbyAiRElTTSAvT25saW5lIC9DbGVhbnVwLUltYWdlIC9SZXN0b3JlSGVhbHRoIiAtRGVzY3Jp
>> "%TEC_B64%" echo(Y2FvICJESVNNIFJlc3RvcmVIZWFsdGgiCiAgICAgICAgICAgICAgICB9CiAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICBQYXVzYXIKICAgICAgICAgICAgfQogICAgICAgICAgICAiNCIgewogICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(aWYgKENvbmZpcm1hci1BY2FvICJEZXNlamEgZXhlY3V0YXIgU0ZDIC9TY2FuTm93PyBQb2RlIGxl
>> "%TEC_B64%" echo(dmFyIHZhcmlvcyBtaW51dG9zLiIpIHsKICAgICAgICAgICAgICAgICAgICBFeGVjdXRhci1Db21h
>> "%TEC_B64%" echo(bmRvIC1Db21hbmRvICJzZmMgL3NjYW5ub3ciIC1EZXNjcmljYW8gIlNGQyBTY2FuTm93IgogICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgIFRlc3Rhci1SZWJvb3RQZW5kZW50ZQogICAgICAgICAgICAgICAgfQog
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgUGF1c2FyCiAgICAgICAgICAgIH0KICAgICAgICAgICAgIjUiIHsKICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgIGlmIChDb25maXJtYXItQWNhbyAiRGVzZWphIGV4ZWN1dGFyIGEgc2VxdWVu
>> "%TEC_B64%" echo(Y2lhIGNvbXBsZXRhIGRlIHJlcGFybyAoRElTTSArIFNGQyk/IFBvZGUgbGV2YXIgdmFyaW9zIG1p
>> "%TEC_B64%" echo(bnV0b3MuIikgewogICAgICAgICAgICAgICAgICAgICRzZXFPayA9ICR0cnVlCiAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgRXNjcmV2ZXItSW5mbyAiRXRhcGEgMS81OiBESVNNIENoZWNrSGVhbHRoLi4uIgog
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgIEVzY3JldmVyLUxvZ0RJU00gIklOSUNJTzogRElTTSBDaGVja0hl
>> "%TEC_B64%" echo(YWx0aCIKICAgICAgICAgICAgICAgICAgICAkbnVsbCA9IEV4ZWN1dGFyLUNvbWFuZG8gLUNvbWFu
>> "%TEC_B64%" echo(ZG8gIkRJU00gL09ubGluZSAvQ2xlYW51cC1JbWFnZSAvQ2hlY2tIZWFsdGgiIC1EZXNjcmljYW8g
>> "%TEC_B64%" echo(IkRJU00gQ2hlY2tIZWFsdGgiCiAgICAgICAgICAgICAgICAgICAgaWYgKC1ub3QgJFNjcmlwdDpE
>> "%TEC_B64%" echo(cnlSdW4gLWFuZCAkTEFTVEVYSVRDT0RFIC1uZSAwKSB7ICRzZXFPayA9ICRmYWxzZTsgRXNjcmV2
>> "%TEC_B64%" echo(ZXItRXJybyAiRElTTSBDaGVja0hlYWx0aCBmYWxob3UgKGNvZGlnbyAkTEFTVEVYSVRDT0RFKS4i
>> "%TEC_B64%" echo(IH0KICAgICAgICAgICAgICAgICAgICBFc2NyZXZlci1Mb2dESVNNICJGSU06IERJU00gQ2hlY2tI
>> "%TEC_B64%" echo(ZWFsdGgiCiAgICAgICAgICAgICAgICAgICAgRXNjcmV2ZXItSW5mbyAiRXRhcGEgMi81OiBESVNN
>> "%TEC_B64%" echo(IFNjYW5IZWFsdGguLi4iCiAgICAgICAgICAgICAgICAgICAgRXNjcmV2ZXItTG9nRElTTSAiSU5J
>> "%TEC_B64%" echo(Q0lPOiBESVNNIFNjYW5IZWFsdGgiCiAgICAgICAgICAgICAgICAgICAgJG51bGwgPSBFeGVjdXRh
>> "%TEC_B64%" echo(ci1Db21hbmRvIC1Db21hbmRvICJESVNNIC9PbmxpbmUgL0NsZWFudXAtSW1hZ2UgL1NjYW5IZWFs
>> "%TEC_B64%" echo(dGgiIC1EZXNjcmljYW8gIkRJU00gU2NhbkhlYWx0aCIKICAgICAgICAgICAgICAgICAgICBpZiAo
>> "%TEC_B64%" echo(LW5vdCAkU2NyaXB0OkRyeVJ1biAtYW5kICRMQVNURVhJVENPREUgLW5lIDApIHsgJHNlcU9rID0g
>> "%TEC_B64%" echo(JGZhbHNlOyBFc2NyZXZlci1FcnJvICJESVNNIFNjYW5IZWFsdGggZmFsaG91IChjb2RpZ28gJExB
>> "%TEC_B64%" echo(U1RFWElUQ09ERSkuIiB9CiAgICAgICAgICAgICAgICAgICAgRXNjcmV2ZXItTG9nRElTTSAiRklN
>> "%TEC_B64%" echo(OiBESVNNIFNjYW5IZWFsdGgiCiAgICAgICAgICAgICAgICAgICAgRXNjcmV2ZXItSW5mbyAiRXRh
>> "%TEC_B64%" echo(cGEgMy81OiBESVNNIFJlc3RvcmVIZWFsdGguLi4iCiAgICAgICAgICAgICAgICAgICAgRXNjcmV2
>> "%TEC_B64%" echo(ZXItTG9nRElTTSAiSU5JQ0lPOiBESVNNIFJlc3RvcmVIZWFsdGgiCiAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgJG51bGwgPSBFeGVjdXRhci1Db21hbmRvIC1Db21hbmRvICJESVNNIC9PbmxpbmUgL0NsZWFu
>> "%TEC_B64%" echo(dXAtSW1hZ2UgL1Jlc3RvcmVIZWFsdGgiIC1EZXNjcmljYW8gIkRJU00gUmVzdG9yZUhlYWx0aCIK
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICBpZiAoLW5vdCAkU2NyaXB0OkRyeVJ1biAtYW5kICRMQVNURVhJ
>> "%TEC_B64%" echo(VENPREUgLW5lIDApIHsgJHNlcU9rID0gJGZhbHNlOyBFc2NyZXZlci1FcnJvICJESVNNIFJlc3Rv
>> "%TEC_B64%" echo(cmVIZWFsdGggZmFsaG91IChjb2RpZ28gJExBU1RFWElUQ09ERSkuIiB9CiAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgRXNjcmV2ZXItTG9nRElTTSAiRklNOiBESVNNIFJlc3RvcmVIZWFsdGgiCiAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgRXNjcmV2ZXItSW5mbyAiRXRhcGEgNC81OiBTRkMgU2Nhbk5vdy4uLiIKICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICBFc2NyZXZlci1Mb2dESVNNICJJTklDSU86IFNGQyBTY2FuTm93Igog
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICRudWxsID0gRXhlY3V0YXItQ29tYW5kbyAtQ29tYW5kbyAic2Zj
>> "%TEC_B64%" echo(IC9zY2Fubm93IiAtRGVzY3JpY2FvICJTRkMgU2Nhbk5vdyIKICAgICAgICAgICAgICAgICAgICBp
>> "%TEC_B64%" echo(ZiAoLW5vdCAkU2NyaXB0OkRyeVJ1biAtYW5kICRMQVNURVhJVENPREUgLW5lIDApIHsgJHNlcU9r
>> "%TEC_B64%" echo(ID0gJGZhbHNlOyBFc2NyZXZlci1FcnJvICJTRkMgU2Nhbk5vdyBmYWxob3UgKGNvZGlnbyAkTEFT
>> "%TEC_B64%" echo(VEVYSVRDT0RFKS4iIH0KICAgICAgICAgICAgICAgICAgICBFc2NyZXZlci1Mb2dESVNNICJGSU06
>> "%TEC_B64%" echo(IFNGQyBTY2FuTm93IgogICAgICAgICAgICAgICAgICAgIEVzY3JldmVyLUluZm8gIkV0YXBhIDUv
>> "%TEC_B64%" echo(NTogVmVyaWZpY2FuZG8gcmVpbmljaWFsaXphY2FvIHBlbmRlbnRlLi4uIgogICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgIFRlc3Rhci1SZWJvb3RQZW5kZW50ZQogICAgICAgICAgICAgICAgICAgIGlmICgkc2Vx
>> "%TEC_B64%" echo(T2spIHsgRXNjcmV2ZXItU3VjZXNzbyAiU2VxdWVuY2lhIGRlIHJlcGFybyBjb25jbHVpZGEuIiB9
>> "%TEC_B64%" echo(IGVsc2UgeyBFc2NyZXZlci1FcnJvICJTZXF1ZW5jaWEgZGUgcmVwYXJvIGNvbmNsdWlkYSBDT00g
>> "%TEC_B64%" echo(RkFMSEFTICh2ZXJpZmlxdWUgRElTTS5sb2cvQ0JTLmxvZykuIiB9CiAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgRXNjcmV2ZXItTG9nRElTTSAiU2VxdWVuY2lhIGNvbXBsZXRhIGRlIHJlcGFybyBleGVjdXRh
>> "%TEC_B64%" echo(ZGEgKERJU00gQ2hlY2tIZWFsdGggKyBTY2FuSGVhbHRoICsgUmVzdG9yZUhlYWx0aCArIFNGQykg
>> "%TEC_B64%" echo(LSBzdWNlc3NvPSRzZXFPayIKICAgICAgICAgICAgICAgIH0KICAgICAgICAgICAgICAgIFBhdXNh
>> "%TEC_B64%" echo(cgogICAgICAgICAgICB9CiAgICAgICAgICAgICI2IiB7CiAgICAgICAgICAgICAgICBFeGVjdXRh
>> "%TEC_B64%" echo(ci1Db21hbmRvIC1Db21hbmRvICJESVNNIC9PbmxpbmUgL0NsZWFudXAtSW1hZ2UgL0FuYWx5emVD
>> "%TEC_B64%" echo(b21wb25lbnRTdG9yZSIgLURlc2NyaWNhbyAiQW5hbGlzZSBkYSBDb21wb25lbnQgU3RvcmUiCiAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICBQYXVzYXIKICAgICAgICAgICAgfQogICAgICAgICAgICAiNyIgewogICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgaWYgKENvbmZpcm1hci1BY2FvICJEZXNlamEgbGltcGFyIGEgQ29tcG9uZW50
>> "%TEC_B64%" echo(IFN0b3JlPyAoU3RhcnRDb21wb25lbnRDbGVhbnVwKSIpIHsKICAgICAgICAgICAgICAgICAgICBF
>> "%TEC_B64%" echo(eGVjdXRhci1Db21hbmRvIC1Db21hbmRvICJESVNNIC9PbmxpbmUgL0NsZWFudXAtSW1hZ2UgL1N0
>> "%TEC_B64%" echo(YXJ0Q29tcG9uZW50Q2xlYW51cCIgLURlc2NyaWNhbyAiTGltcGV6YSBDb21wb25lbnQgU3RvcmUi
>> "%TEC_B64%" echo(CiAgICAgICAgICAgICAgICB9CiAgICAgICAgICAgICAgICBQYXVzYXIKICAgICAgICAgICAgfQog
>> "%TEC_B64%" echo(ICAgICAgICAgICAiOCIgewogICAgICAgICAgICAgICAgaWYgKENvbmZpcm1hci1BY2FvQ3JpdGlj
>> "%TEC_B64%" echo(YSAiRGVzZWphIGV4ZWN1dGFyIERJU00gY29tIFJlc2V0QmFzZT8gSXNzbyByZW1vdmUgYSBwb3Nz
>> "%TEC_B64%" echo(aWJpbGlkYWRlIGRlIGRlc2luc3RhbGFyIGF0dWFsaXphY29lcyBhbnRpZ2FzLiBOYW8gc2VyYSBw
>> "%TEC_B64%" echo(b3NzaXZlbCByZXZlcnRlciBhcG9zIGVzc2Egb3BlcmFjYW8uIikgewogICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgIEV4ZWN1dGFyLUNvbWFuZG8gLUNvbWFuZG8gIkRJU00gL09ubGluZSAvQ2xlYW51cC1JbWFn
>> "%TEC_B64%" echo(ZSAvU3RhcnRDb21wb25lbnRDbGVhbnVwIC9SZXNldEJhc2UiIC1EZXNjcmljYW8gIlJlc2V0QmFz
>> "%TEC_B64%" echo(ZSIKICAgICAgICAgICAgICAgIH0KICAgICAgICAgICAgICAgIFBhdXNhcgogICAgICAgICAgICB9
>> "%TEC_B64%" echo(CiAgICAgICAgICAgICI5IiB7CiAgICAgICAgICAgICAgICBFc2NyZXZlci1JbmZvICJVbHRpbWFz
>> "%TEC_B64%" echo(IDUwIGxpbmhhcyBkbyBDQlMubG9nOiIKICAgICAgICAgICAgICAgIGlmIChUZXN0LVBhdGggIkM6
>> "%TEC_B64%" echo(XFdpbmRvd3NcTG9nc1xDQlNcQ0JTLmxvZyIpIHsKICAgICAgICAgICAgICAgICAgICB0cnkgeyBH
>> "%TEC_B64%" echo(ZXQtQ29udGVudCAiQzpcV2luZG93c1xMb2dzXENCU1xDQlMubG9nIiAtVGFpbCA1MCAtRXJyb3JB
>> "%TEC_B64%" echo(Y3Rpb24gU3RvcCB9IGNhdGNoIHsgRXNjcmV2ZXItQXZpc28gIk5hbyBmb2kgcG9zc2l2ZWwgbGVy
>> "%TEC_B64%" echo(IENCUy5sb2cgKGFycXVpdm8gcG9kZSBlc3RhciBlbSB1c28pLiIgfQogICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(fSBlbHNlIHsKICAgICAgICAgICAgICAgICAgICBFc2NyZXZlci1BdmlzbyAiQ0JTLmxvZyBuYW8g
>> "%TEC_B64%" echo(ZW5jb250cmFkby4iCiAgICAgICAgICAgICAgICB9CiAgICAgICAgICAgICAgICBXcml0ZS1Ib3N0
>> "%TEC_B64%" echo(ICIiCiAgICAgICAgICAgICAgICBFc2NyZXZlci1JbmZvICJVbHRpbWFzIDUwIGxpbmhhcyBkbyBE
>> "%TEC_B64%" echo(SVNNLmxvZzoiCiAgICAgICAgICAgICAgICBpZiAoVGVzdC1QYXRoICJDOlxXaW5kb3dzXExvZ3Nc
>> "%TEC_B64%" echo(RElTTVxkaXNtLmxvZyIpIHsKICAgICAgICAgICAgICAgICAgICB0cnkgeyBHZXQtQ29udGVudCAi
>> "%TEC_B64%" echo(QzpcV2luZG93c1xMb2dzXERJU01cZGlzbS5sb2ciIC1UYWlsIDUwIC1FcnJvckFjdGlvbiBTdG9w
>> "%TEC_B64%" echo(IH0gY2F0Y2ggeyBFc2NyZXZlci1BdmlzbyAiTmFvIGZvaSBwb3NzaXZlbCBsZXIgRElTTS5sb2cg
>> "%TEC_B64%" echo(KGFycXVpdm8gcG9kZSBlc3RhciBlbSB1c28pLiIgfQogICAgICAgICAgICAgICAgfSBlbHNlIHsK
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICBFc2NyZXZlci1BdmlzbyAiRElTTS5sb2cgbmFvIGVuY29udHJh
>> "%TEC_B64%" echo(ZG8uIgogICAgICAgICAgICAgICAgfQogICAgICAgICAgICAgICAgUGF1c2FyCiAgICAgICAgICAg
>> "%TEC_B64%" echo(IH0KICAgICAgICAgICAgIjEwIiB7CiAgICAgICAgICAgICAgICBpZiAoQ29uZmlybWFyLUFjYW9D
>> "%TEC_B64%" echo(cml0aWNhICJEZXNlamEgZXhlY3V0YXIgRElTTSBSZXN0b3JlSGVhbHRoIGNvbSBmb250ZSBwZXJz
>> "%TEC_B64%" echo(b25hbGl6YWRhPyBWb2NlIHByZWNpc2FyYSBmb3JuZWNlciBvIGNhbWluaG8gZGUgdW1hIElTTy9X
>> "%TEC_B64%" echo(SU0uIikgewogICAgICAgICAgICAgICAgICAgICRmb250ZSA9IFJlYWQtSG9zdCAiRGlnaXRlIG8g
>> "%TEC_B64%" echo(Y2FtaW5obyBjb21wbGV0byBkYSBJU08gb3UgV0lNIChleDogRDpcc291cmNlc1xpbnN0YWxsLndp
>> "%TEC_B64%" echo(bSkiCiAgICAgICAgICAgICAgICAgICAgaWYgKFRlc3QtUGF0aCAkZm9udGUpIHsKICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgJGluZGV4ID0gUmVhZC1Ib3N0ICJEaWdpdGUgbyBpbmRpY2UgZGEgZWRp
>> "%TEC_B64%" echo(Y2FvIChwYWRyYW86IDEpIgogICAgICAgICAgICAgICAgICAgICAgICBpZiAoJGluZGV4IC1ub3Rt
>> "%TEC_B64%" echo(YXRjaCAnXlxkKyQnKSB7ICRpbmRleCA9IDEgfQogICAgICAgICAgICAgICAgICAgICAgICBFc2Ny
>> "%TEC_B64%" echo(ZXZlci1JbmZvICJFeGVjdXRhbmRvIERJU00gUmVzdG9yZUhlYWx0aCBjb20gZm9udGU6ICRmb250
>> "%TEC_B64%" echo(ZSAoaW5kaWNlICRpbmRleCkuLi4iCiAgICAgICAgICAgICAgICAgICAgICAgICRudWxsID0gRXhl
>> "%TEC_B64%" echo(Y3V0YXItQ29tYW5kbyAtQ29tYW5kbyAiRElTTSAvT25saW5lIC9DbGVhbnVwLUltYWdlIC9SZXN0
>> "%TEC_B64%" echo(b3JlSGVhbHRoIC9Tb3VyY2U6YCIkZm9udGVgIiAvSW5kZXg6JGluZGV4IC9MaW1pdEFjY2VzcyIg
>> "%TEC_B64%" echo(LURlc2NyaWNhbyAiRElTTSBSZXN0b3JlSGVhbHRoIChmb250ZSBwZXJzb25hbGl6YWRhKSIKICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICAgRXNjcmV2ZXItTG9nRElTTSAiRElTTSBSZXN0b3JlSGVhbHRo
>> "%TEC_B64%" echo(IGNvbSBmb250ZSBwZXJzb25hbGl6YWRhOiAkZm9udGUgKGluZGljZSAkaW5kZXgpIgogICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgIH0gZWxzZSB7CiAgICAgICAgICAgICAgICAgICAgICAgIEVzY3JldmVyLUVy
>> "%TEC_B64%" echo(cm8gIkFycXVpdm8gbmFvIGVuY29udHJhZG86ICRmb250ZSIKICAgICAgICAgICAgICAgICAgICB9
>> "%TEC_B64%" echo(CiAgICAgICAgICAgICAgICB9CiAgICAgICAgICAgICAgICBQYXVzYXIKICAgICAgICAgICAgfQog
>> "%TEC_B64%" echo(ICAgICAgICAgICAiMTEiIHsKICAgICAgICAgICAgICAgIEVzY3JldmVyLUluZm8gIkFuYWxpc2Fu
>> "%TEC_B64%" echo(ZG8gQ0JTLmxvZyBlbSBidXNjYSBkZSBjb3JydXBjb2VzLi4uIgogICAgICAgICAgICAgICAgJGNi
>> "%TEC_B64%" echo(c0xvZyA9ICJDOlxXaW5kb3dzXExvZ3NcQ0JTXENCUy5sb2ciCiAgICAgICAgICAgICAgICBpZiAo
>> "%TEC_B64%" echo(VGVzdC1QYXRoICRjYnNMb2cpIHsKICAgICAgICAgICAgICAgICAgICAkY29ycnVwY29lcyA9IFNl
>> "%TEC_B64%" echo(bGVjdC1TdHJpbmcgLVBhdGggJGNic0xvZyAtUGF0dGVybiAiQ29ycnVwdGlvbiBmb3VuZHxjb3Jy
>> "%TEC_B64%" echo(dXB0fDB4ODAwZjA4MWZ8MHg4MDBmMDkwNnwweDgwMDczNzEyfDB4ODAwNzAwMDIiCiAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgaWYgKCRjb3JydXBjb2VzKSB7CiAgICAgICAgICAgICAgICAgICAgICAgIFdy
>> "%TEC_B64%" echo(aXRlLUhvc3QgIkNvcnJ1cGNvZXMgZGV0ZWN0YWRhcyBubyBDQlMubG9nOiIgLUZvcmVncm91bmRD
>> "%TEC_B64%" echo(b2xvciBSZWQKICAgICAgICAgICAgICAgICAgICAgICAgJGNvcnJ1cGNvZXMgfCBTZWxlY3QtT2Jq
>> "%TEC_B64%" echo(ZWN0IC1GaXJzdCAyMCB8IEZvckVhY2gtT2JqZWN0IHsgV3JpdGUtSG9zdCAiICAkKCRfLkxpbmVO
>> "%TEC_B64%" echo(dW1iZXIpOiAkKCRfLkxpbmUuVHJpbSgpKSIgLUZvcmVncm91bmRDb2xvciBXaGl0ZSB9CiAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgfSBlbHNlIHsKICAgICAgICAgICAgICAgICAgICAgICAgRXNjcmV2ZXIt
>> "%TEC_B64%" echo(U3VjZXNzbyAiTmVuaHVtYSBjb3JydXBjYW8gZGV0ZWN0YWRhIG5vIENCUy5sb2cuIgogICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgIH0KICAgICAgICAgICAgICAgIH0gZWxzZSB7CiAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgRXNjcmV2ZXItQXZpc28gIkNCUy5sb2cgbmFvIGVuY29udHJhZG8uIgogICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgfQogICAgICAgICAgICAgICAgUGF1c2FyCiAgICAgICAgICAgIH0KICAgICAgICAgICAgZGVm
>> "%TEC_B64%" echo(YXVsdCB7IEVzY3JldmVyLUF2aXNvICJPcGNhbyBpbnZhbGlkYS4iOyBQYXVzYXIgfQogICAgICAg
>> "%TEC_B64%" echo(IH0KICAgIH0gd2hpbGUgKCRvcGNhbyAtbmUgIjAiKQp9CgojID09PT09PT09PT09PT09PT09PT09
>> "%TEC_B64%" echo(PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PQojIE3Dk0RVTE8gNSAtIERJ
>> "%TEC_B64%" echo(QUdOw5NTVElDTyBFIENPUlJFw4fDg08gREUgV0lORE9XUyBVUERBVEUKIyA9PT09PT09PT09PT09
>> "%TEC_B64%" echo(PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT0KCmZ1bmN0aW9u
>> "%TEC_B64%" echo(IE1lbnUtV2luZG93c1VwZGF0ZSB7CiAgICBkbyB7CiAgICAgICAgTW9zdHJhci1DYWJlY2FsaG8K
>> "%TEC_B64%" echo(ICAgICAgICBXcml0ZS1Ib3N0ICI9PT0gNS4gRElBR07Dk1NUSUNPIEUgQ09SUkXDh8ODTyBERSBX
>> "%TEC_B64%" echo(SU5ET1dTIFVQREFURSA9PT0iIC1Gb3JlZ3JvdW5kQ29sb3IgWWVsbG93CiAgICAgICAgV3JpdGUt
>> "%TEC_B64%" echo(SG9zdCAiIgogICAgICAgIFdyaXRlLUhvc3QgIiAxLiBWZXJpZmljYXIgc2Vydmljb3MgZG8gV2lu
>> "%TEC_B64%" echo(ZG93cyBVcGRhdGUiCiAgICAgICAgV3JpdGUtSG9zdCAiIDIuIFJlaW5pY2lhciBzZXJ2aWNvcyBk
>> "%TEC_B64%" echo(byBXaW5kb3dzIFVwZGF0ZSIKICAgICAgICBXcml0ZS1Ib3N0ICIgMy4gR2VyYXIgV2luZG93c1Vw
>> "%TEC_B64%" echo(ZGF0ZS5sb2ciCiAgICAgICAgV3JpdGUtSG9zdCAiIDQuIE1vc3RyYXIgZXJyb3MgcmVjZW50ZXMg
>> "%TEC_B64%" echo(ZGUgYXR1YWxpemFjYW8iCiAgICAgICAgV3JpdGUtSG9zdCAiIDUuIFJlc2V0IGRvcyBjb21wb25l
>> "%TEC_B64%" echo(bnRlcyBkbyBXaW5kb3dzIFVwZGF0ZSIKICAgICAgICBXcml0ZS1Ib3N0ICIgNi4gTGltcGFyIGNh
>> "%TEC_B64%" echo(Y2hlIGRvIFdpbmRvd3MgVXBkYXRlIgogICAgICAgIFdyaXRlLUhvc3QgIiA3LiBWZXJpZmljYXIg
>> "%TEC_B64%" echo(cmVpbmljaWFsaXphY2FvIHBlbmRlbnRlIgogICAgICAgIFdyaXRlLUhvc3QgIiA4LiBBYnJpciBj
>> "%TEC_B64%" echo(b25maWd1cmFjb2VzIGRlIFdpbmRvd3MgVXBkYXRlIgogICAgICAgIFdyaXRlLUhvc3QgIiAwLiBW
>> "%TEC_B64%" echo(b2x0YXIgYW8gbWVudSBwcmluY2lwYWwiCiAgICAgICAgV3JpdGUtSG9zdCAiIgogICAgICAgICRv
>> "%TEC_B64%" echo(cGNhbyA9IFJlYWQtSG9zdCAiRXNjb2xoYSB1bWEgb3DDp8OjbyIKICAgICAgICBpZiAoJG51bGwg
>> "%TEC_B64%" echo(LWVxICRvcGNhbyAtYW5kIFtDb25zb2xlXTo6SXNJbnB1dFJlZGlyZWN0ZWQpIHsgYnJlYWsgfQoK
>> "%TEC_B64%" echo(ICAgICAgICBzd2l0Y2ggKCRvcGNhbykgewogICAgICAgICAgICAiMSIgewogICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgRXNjcmV2ZXItSW5mbyAiVmVyaWZpY2FuZG8gc2Vydmljb3MgZG8gV2luZG93cyBVcGRhdGUu
>> "%TEC_B64%" echo(Li4iCiAgICAgICAgICAgICAgICAkc3ZjcyA9IEAoInd1YXVzZXJ2IiwgImJpdHMiLCAiY3J5cHRz
>> "%TEC_B64%" echo(dmMiLCAibXNpc2VydmVyIiwgInVzb3N2YyIsICJXYWFTTWVkaWNTdmMiKQogICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgZm9yZWFjaCAoJHN2YyBpbiAkc3ZjcykgewogICAgICAgICAgICAgICAgICAgICRzID0gR2V0
>> "%TEC_B64%" echo(LVNlcnZpY2UgLU5hbWUgJHN2YyAtRXJyb3JBY3Rpb24gU2lsZW50bHlDb250aW51ZQogICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgIGlmICgkcykgewogICAgICAgICAgICAgICAgICAgICAgICAkY29yID0gaWYg
>> "%TEC_B64%" echo(KCRzLlN0YXR1cyAtZXEgIlJ1bm5pbmciKSB7ICJHcmVlbiIgfSBlbHNlIHsgIlJlZCIgfQogICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICBXcml0ZS1Ib3N0ICIgICRzdmMgOiAkKCRzLlN0YXR1cykiIC1G
>> "%TEC_B64%" echo(b3JlZ3JvdW5kQ29sb3IgJGNvcgogICAgICAgICAgICAgICAgICAgIH0KICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(IH0KICAgICAgICAgICAgICAgIEVzY3JldmVyLUxvZ1dVICJTdGF0dXMgZG9zIHNlcnZpY29zIFdp
>> "%TEC_B64%" echo(bmRvd3MgVXBkYXRlIHZlcmlmaWNhZG8uIgogICAgICAgICAgICAgICAgUGF1c2FyCiAgICAgICAg
>> "%TEC_B64%" echo(ICAgIH0KICAgICAgICAgICAgIjIiIHsKICAgICAgICAgICAgICAgIGlmICgoQ29uZmlybWFyLUFj
>> "%TEC_B64%" echo(YW8gIkRlc2VqYSByZWluaWNpYXIgdG9kb3Mgb3Mgc2Vydmljb3MgZG8gV2luZG93cyBVcGRhdGU/
>> "%TEC_B64%" echo(IikgLWFuZCAoLW5vdCAoVGVzdGFyLU1vZG9TaW11bGFjYW8gIlJlaW5pY2lhciBzZXJ2aWNvcyBk
>> "%TEC_B64%" echo(byBXaW5kb3dzIFVwZGF0ZSIpKSkgewogICAgICAgICAgICAgICAgICAgICRzdmNzID0gQCgid3Vh
>> "%TEC_B64%" echo(dXNlcnYiLCAiYml0cyIsICJjcnlwdHN2YyIsICJtc2lzZXJ2ZXIiLCAidXNvc3ZjIiwgIldhYVNN
>> "%TEC_B64%" echo(ZWRpY1N2YyIpCiAgICAgICAgICAgICAgICAgICAgZm9yZWFjaCAoJHN2YyBpbiAkc3Zjcykgewog
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICAgICAkcyA9IEdldC1TZXJ2aWNlIC1OYW1lICRzdmMgLUVycm9y
>> "%TEC_B64%" echo(QWN0aW9uIFNpbGVudGx5Q29udGludWUKICAgICAgICAgICAgICAgICAgICAgICAgaWYgKCRzIC1h
>> "%TEC_B64%" echo(bmQgJHMuU3RhdHVzIC1lcSAiUnVubmluZyIpIHsKICAgICAgICAgICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(IFJlc3RhcnQtU2VydmljZSAtTmFtZSAkc3ZjIC1Gb3JjZQogICAgICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgRXNjcmV2ZXItSW5mbyAiU2VydmljbyAkc3ZjIHJlaW5pY2lhZG8uIgogICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICB9IGVsc2VpZiAoJHMpIHsKICAgICAgICAgICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(IFN0YXJ0LVNlcnZpY2UgLU5hbWUgJHN2YwogICAgICAgICAgICAgICAgICAgICAgICAgICAgRXNj
>> "%TEC_B64%" echo(cmV2ZXItSW5mbyAiU2VydmljbyAkc3ZjIGluaWNpYWRvLiIKICAgICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgfQogICAgICAgICAgICAgICAgICAgIH0KICAgICAgICAgICAgICAgICAgICBFc2NyZXZlci1M
>> "%TEC_B64%" echo(b2dXVSAiU2Vydmljb3MgZG8gV2luZG93cyBVcGRhdGUgcmVpbmljaWFkb3MuIgogICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgIEVzY3JldmVyLVN1Y2Vzc28gIlNlcnZpY29zIGRvIFdpbmRvd3MgVXBkYXRlIHJl
>> "%TEC_B64%" echo(aW5pY2lhZG9zLiIKICAgICAgICAgICAgICAgIH0KICAgICAgICAgICAgICAgIFBhdXNhcgogICAg
>> "%TEC_B64%" echo(ICAgICAgICB9CiAgICAgICAgICAgICIzIiB7CiAgICAgICAgICAgICAgICBFc2NyZXZlci1JbmZv
>> "%TEC_B64%" echo(ICJHZXJhbmRvIFdpbmRvd3NVcGRhdGUubG9nLi4uIgogICAgICAgICAgICAgICAgJGNtZEV4aXN0
>> "%TEC_B64%" echo(ZSA9IEdldC1Db21tYW5kIEdldC1XaW5kb3dzVXBkYXRlTG9nIC1FcnJvckFjdGlvbiBTaWxlbnRs
>> "%TEC_B64%" echo(eUNvbnRpbnVlCiAgICAgICAgICAgICAgICBpZiAoJGNtZEV4aXN0ZSkgewogICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgIHRyeSB7CiAgICAgICAgICAgICAgICAgICAgICAgIEdldC1XaW5kb3dzVXBkYXRlTG9n
>> "%TEC_B64%" echo(IC1Mb2dQYXRoICIkU2NyaXB0OlJlcG9ydERpclxXaW5kb3dzVXBkYXRlLmxvZyIgLUVycm9yQWN0
>> "%TEC_B64%" echo(aW9uIFN0b3AKICAgICAgICAgICAgICAgICAgICAgICAgRXNjcmV2ZXItU3VjZXNzbyAiTG9nIGdl
>> "%TEC_B64%" echo(cmFkbyBlbSAkU2NyaXB0OlJlcG9ydERpclxXaW5kb3dzVXBkYXRlLmxvZyIKICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICB9IGNhdGNoIHsKICAgICAgICAgICAgICAgICAgICAgICAgRXNjcmV2ZXItRXJybyAi
>> "%TEC_B64%" echo(RmFsaGEgYW8gZ2VyYXIgV2luZG93c1VwZGF0ZS5sb2c6ICQoJF8uRXhjZXB0aW9uLk1lc3NhZ2Up
>> "%TEC_B64%" echo(IgogICAgICAgICAgICAgICAgICAgIH0KICAgICAgICAgICAgICAgIH0gZWxzZSB7CiAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgRXNjcmV2ZXItQXZpc28gIkNtZGxldCBHZXQtV2luZG93c1VwZGF0ZUxvZyBu
>> "%TEC_B64%" echo(YW8gZGlzcG9uaXZlbCBuZXN0ZSBzaXN0ZW1hLiIKICAgICAgICAgICAgICAgICAgICBFc2NyZXZl
>> "%TEC_B64%" echo(ci1JbmZvICJPIGxvZyBkZSBXaW5kb3dzIFVwZGF0ZSBwb2RlIHNlciBlbmNvbnRyYWRvIGVtIEM6
>> "%TEC_B64%" echo(XFdpbmRvd3NcTG9nc1xXaW5kb3dzVXBkYXRlXCIKICAgICAgICAgICAgICAgIH0KICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgIFBhdXNhcgogICAgICAgICAgICB9CiAgICAgICAgICAgICI0IiB7CiAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICBFc2NyZXZlci1JbmZvICJCdXNjYW5kbyBlcnJvcyByZWNlbnRlcyBkZSBXaW5kb3dzIFVw
>> "%TEC_B64%" echo(ZGF0ZSBubyBFdmVudCBWaWV3ZXIuLi4iCiAgICAgICAgICAgICAgICB0cnkgewogICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICRlcnJvcyA9IEdldC1XaW5FdmVudCAtRmlsdGVySGFzaHRhYmxlIEB7TG9nTmFt
>> "%TEC_B64%" echo(ZSA9ICJTeXN0ZW0iOyBQcm92aWRlck5hbWUgPSAiTWljcm9zb2Z0LVdpbmRvd3MtV2luZG93c1Vw
>> "%TEC_B64%" echo(ZGF0ZUNsaWVudCI7IExldmVsID0gMiB9IC1NYXhFdmVudHMgMjAgLUVycm9yQWN0aW9uIFNpbGVu
>> "%TEC_B64%" echo(dGx5Q29udGludWUKICAgICAgICAgICAgICAgICAgICBpZiAoJGVycm9zKSB7CiAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgIGZvcmVhY2ggKCRlIGluICRlcnJvcykgewogICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgV3JpdGUtSG9zdCAiJCgkZS5UaW1lQ3JlYXRlZCkgLSAkKCRlLklkKSAtICQoJGUu
>> "%TEC_B64%" echo(TWVzc2FnZS5TdWJzdHJpbmcoMCwgW01hdGhdOjpNaW4oMjAwLCAkZS5NZXNzYWdlLkxlbmd0aCkp
>> "%TEC_B64%" echo(KSIgLUZvcmVncm91bmRDb2xvciBXaGl0ZQogICAgICAgICAgICAgICAgICAgICAgICB9CiAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgfSBlbHNlIHsKICAgICAgICAgICAgICAgICAgICAgICAgRXNjcmV2ZXIt
>> "%TEC_B64%" echo(SW5mbyAiTmVuaHVtIGVycm8gcmVjZW50ZSBkZSBXaW5kb3dzIFVwZGF0ZSBlbmNvbnRyYWRvLiIK
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICB9CiAgICAgICAgICAgICAgICB9IGNhdGNoIHsKICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICBFc2NyZXZlci1BdmlzbyAiTmFvIGZvaSBwb3NzaXZlbCBjb25zdWx0YXIgZXZl
>> "%TEC_B64%" echo(bnRvczogJCgkXy5FeGNlcHRpb24uTWVzc2FnZSkiCiAgICAgICAgICAgICAgICB9CiAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICBQYXVzYXIKICAgICAgICAgICAgfQogICAgICAgICAgICAiNSIgewogICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgaWYgKChDb25maXJtYXItQWNhb0NyaXRpY2EgIkRlc2VqYSByZXNldGFyIG9zIGNvbXBv
>> "%TEC_B64%" echo(bmVudGVzIGRvIFdpbmRvd3MgVXBkYXRlPyBJc3NvIHZhaSBwYXJhciBzZXJ2aWNvcywgcmVub21l
>> "%TEC_B64%" echo(YXIgcGFzdGFzIFNvZnR3YXJlRGlzdHJpYnV0aW9uIGUgY2F0cm9vdDIsIHJlLXJlZ2lzdHJhciBE
>> "%TEC_B64%" echo(TExzIGUgcmVpbmljaWFyIHNlcnZpY29zLiIpIC1hbmQgKC1ub3QgKFRlc3Rhci1Nb2RvU2ltdWxh
>> "%TEC_B64%" echo(Y2FvICJSZXNldCBkb3MgY29tcG9uZW50ZXMgZG8gV2luZG93cyBVcGRhdGUiKSkpIHsKICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAkZGF0YVN0YW1wID0gR2V0LURhdGUgLUZvcm1hdCAieXl5eU1NZGQtSEht
>> "%TEC_B64%" echo(bXNzIgogICAgICAgICAgICAgICAgICAgIEVzY3JldmVyLUluZm8gIlBhcmFuZG8gc2Vydmljb3Mg
>> "%TEC_B64%" echo(ZG8gV2luZG93cyBVcGRhdGUuLi4iCiAgICAgICAgICAgICAgICAgICAgU3RvcC1TZXJ2aWNlIHd1
>> "%TEC_B64%" echo(YXVzZXJ2IC1Gb3JjZQogICAgICAgICAgICAgICAgICAgIFN0b3AtU2VydmljZSBiaXRzIC1Gb3Jj
>> "%TEC_B64%" echo(ZQogICAgICAgICAgICAgICAgICAgIFN0b3AtU2VydmljZSBjcnlwdHN2YyAtRm9yY2UKICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICBTdG9wLVNlcnZpY2UgbXNpc2VydmVyIC1Gb3JjZQogICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgIEVzY3JldmVyLUluZm8gIlJlbm9tZWFuZG8gcGFzdGFzLi4uIgogICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICRyZW5hbWVPayA9ICR0cnVlCiAgICAgICAgICAgICAgICAgICAgaWYgKFRlc3QtUGF0
>> "%TEC_B64%" echo(aCAiQzpcV2luZG93c1xTb2Z0d2FyZURpc3RyaWJ1dGlvbiIpIHsKICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgdHJ5IHsKICAgICAgICAgICAgICAgICAgICAgICAgICAgIFJlbmFtZS1JdGVtICJDOlxX
>> "%TEC_B64%" echo(aW5kb3dzXFNvZnR3YXJlRGlzdHJpYnV0aW9uIiAiQzpcV2luZG93c1xTb2Z0d2FyZURpc3RyaWJ1
>> "%TEC_B64%" echo(dGlvbi5vbGQtJGRhdGFTdGFtcCIgLUZvcmNlIC1FcnJvckFjdGlvbiBTdG9wCiAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICBFc2NyZXZlci1JbmZvICJTb2Z0d2FyZURpc3RyaWJ1dGlvbiByZW5v
>> "%TEC_B64%" echo(bWVhZGEgcGFyYSBTb2Z0d2FyZURpc3RyaWJ1dGlvbi5vbGQtJGRhdGFTdGFtcCIKICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgfSBjYXRjaCB7CiAgICAgICAgICAgICAgICAgICAgICAgICAgICBFc2Ny
>> "%TEC_B64%" echo(ZXZlci1FcnJvICJOYW8gZm9pIHBvc3NpdmVsIHJlbm9tZWFyIFNvZnR3YXJlRGlzdHJpYnV0aW9u
>> "%TEC_B64%" echo(OiAkKCRfLkV4Y2VwdGlvbi5NZXNzYWdlKSIKICAgICAgICAgICAgICAgICAgICAgICAgICAgICRy
>> "%TEC_B64%" echo(ZW5hbWVPayA9ICRmYWxzZQogICAgICAgICAgICAgICAgICAgICAgICB9CiAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgfQogICAgICAgICAgICAgICAgICAgIGlmIChUZXN0LVBhdGggIkM6XFdpbmRvd3NcU3lz
>> "%TEC_B64%" echo(dGVtMzJcY2F0cm9vdDIiKSB7CiAgICAgICAgICAgICAgICAgICAgICAgIHRyeSB7CiAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICBSZW5hbWUtSXRlbSAiQzpcV2luZG93c1xTeXN0ZW0zMlxjYXRy
>> "%TEC_B64%" echo(b290MiIgIkM6XFdpbmRvd3NcU3lzdGVtMzJcY2F0cm9vdDIub2xkLSRkYXRhU3RhbXAiIC1Gb3Jj
>> "%TEC_B64%" echo(ZSAtRXJyb3JBY3Rpb24gU3RvcAogICAgICAgICAgICAgICAgICAgICAgICAgICAgRXNjcmV2ZXIt
>> "%TEC_B64%" echo(SW5mbyAiY2F0cm9vdDIgcmVub21lYWRhIHBhcmEgY2F0cm9vdDIub2xkLSRkYXRhU3RhbXAiCiAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICAgIH0gY2F0Y2ggewogICAgICAgICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgRXNjcmV2ZXItRXJybyAiTmFvIGZvaSBwb3NzaXZlbCByZW5vbWVhciBjYXRyb290MjogJCgk
>> "%TEC_B64%" echo(Xy5FeGNlcHRpb24uTWVzc2FnZSkiCiAgICAgICAgICAgICAgICAgICAgICAgICAgICAkcmVuYW1l
>> "%TEC_B64%" echo(T2sgPSAkZmFsc2UKICAgICAgICAgICAgICAgICAgICAgICAgfQogICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(IH0KICAgICAgICAgICAgICAgICAgICBpZiAoJHJlbmFtZU9rKSB7CiAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgIEVzY3JldmVyLUluZm8gIlJlLXJlZ2lzdHJhbmRvIERMTHMgZG8gV2luZG93cyBVcGRh
>> "%TEC_B64%" echo(dGUuLi4iCiAgICAgICAgICAgICAgICAgICAgICAgICRkbGxzID0gQCgiYXRsLmRsbCIsInVybG1v
>> "%TEC_B64%" echo(bi5kbGwiLCJtc2h0bWwuZGxsIiwic2hkb2N2dy5kbGwiLCJicm93c2V1aS5kbGwiLCJqc2NyaXB0
>> "%TEC_B64%" echo(LmRsbCIsInZic2NyaXB0LmRsbCIsInNjcnJ1bi5kbGwiLCJtc3htbC5kbGwiLCJtc3htbDMuZGxs
>> "%TEC_B64%" echo(IiwibXN4bWw2LmRsbCIsImFjdHhwcnh5LmRsbCIsInNvZnRwdWIuZGxsIiwid2ludHJ1c3QuZGxs
>> "%TEC_B64%" echo(IiwiZHNzZW5oLmRsbCIsInJzYWVuaC5kbGwiLCJncGtjc3AuZGxsIiwic2NjYmFzZS5kbGwiLCJz
>> "%TEC_B64%" echo(bGJjc3AuZGxsIiwiY3J5cHRkbGcuZGxsIiwib2xlYXV0MzIuZGxsIiwib2xlMzIuZGxsIiwic2hl
>> "%TEC_B64%" echo(bGwzMi5kbGwiLCJpbml0cGtpLmRsbCIsInd1YXBpLmRsbCIsInd1YXVlbmcuZGxsIiwid3VhdWVu
>> "%TEC_B64%" echo(ZzEuZGxsIiwid3VjbHR1aS5kbGwiLCJ3dXBzLmRsbCIsInd1cHMyLmRsbCIsInd1d2ViLmRsbCIp
>> "%TEC_B64%" echo(CiAgICAgICAgICAgICAgICAgICAgICAgIGZvcmVhY2ggKCRkbGwgaW4gJGRsbHMpIHsKICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICAgIHRyeSB7CiAgICAgICAgICAgICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgcmVnc3ZyMzIgL3MgJGVudjpTeXN0ZW1Sb290XFN5c3RlbTMyXCRkbGwgMj4mMSB8IE91dC1O
>> "%TEC_B64%" echo(dWxsCiAgICAgICAgICAgICAgICAgICAgICAgICAgICB9IGNhdGNoIHsKICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICBFc2NyZXZlci1Mb2cgIltETExdIEZhbGhhIGFvIHJlZ2lzdHJhciAk
>> "%TEC_B64%" echo(ZGxsIDogJCgkXy5FeGNlcHRpb24uTWVzc2FnZSkiCiAgICAgICAgICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICB9CiAgICAgICAgICAgICAgICAgICAgICAgIH0KICAgICAgICAgICAgICAgICAgICAgICAgRXNj
>> "%TEC_B64%" echo(cmV2ZXItSW5mbyAiRExMcyByZS1yZWdpc3RyYWRhcy4iCiAgICAgICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(IEVzY3JldmVyLUluZm8gIlJlaW5pY2lhbmRvIHNlcnZpY29zLi4uIgogICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICBTdGFydC1TZXJ2aWNlIHd1YXVzZXJ2CiAgICAgICAgICAgICAgICAgICAgICAgIFN0
>> "%TEC_B64%" echo(YXJ0LVNlcnZpY2UgYml0cwogICAgICAgICAgICAgICAgICAgICAgICBTdGFydC1TZXJ2aWNlIGNy
>> "%TEC_B64%" echo(eXB0c3ZjCiAgICAgICAgICAgICAgICAgICAgICAgIFN0YXJ0LVNlcnZpY2UgbXNpc2VydmVyCiAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgfSBlbHNlIHsKICAgICAgICAgICAgICAgICAgICAgICAgRXNjcmV2
>> "%TEC_B64%" echo(ZXItQXZpc28gIlJlbm9tZWFjYW8gZGUgcGFzdGFzIGZhbGhvdS4gVGVudGFuZG8gcmVpbmljaWFy
>> "%TEC_B64%" echo(IG9zIHNlcnZpY29zLi4uIgogICAgICAgICAgICAgICAgICAgICAgICBTdGFydC1TZXJ2aWNlIHd1
>> "%TEC_B64%" echo(YXVzZXJ2IC1FcnJvckFjdGlvbiBTaWxlbnRseUNvbnRpbnVlCiAgICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgIFN0YXJ0LVNlcnZpY2UgYml0cyAtRXJyb3JBY3Rpb24gU2lsZW50bHlDb250aW51ZQogICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICBTdGFydC1TZXJ2aWNlIGNyeXB0c3ZjIC1FcnJvckFjdGlvbiBT
>> "%TEC_B64%" echo(aWxlbnRseUNvbnRpbnVlCiAgICAgICAgICAgICAgICAgICAgICAgIFN0YXJ0LVNlcnZpY2UgbXNp
>> "%TEC_B64%" echo(c2VydmVyIC1FcnJvckFjdGlvbiBTaWxlbnRseUNvbnRpbnVlCiAgICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(fQogICAgICAgICAgICAgICAgICAgIGlmICgkcmVuYW1lT2spIHsKICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgRXNjcmV2ZXItTG9nV1UgIlJlc2V0IGRvcyBjb21wb25lbnRlcyBkbyBXaW5kb3dzIFVw
>> "%TEC_B64%" echo(ZGF0ZSBjb25jbHVpZG8gKHBhc3RhIHJlbm9tZWFkYSwgRExMcyByZS1yZWdpc3RyYWRhcykiCiAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICAgIEVzY3JldmVyLVN1Y2Vzc28gIlJlc2V0IGRvcyBjb21wb25l
>> "%TEC_B64%" echo(bnRlcyBkbyBXaW5kb3dzIFVwZGF0ZSBjb25jbHVpZG8uIgogICAgICAgICAgICAgICAgICAgIH0g
>> "%TEC_B64%" echo(ZWxzZSB7CiAgICAgICAgICAgICAgICAgICAgICAgIEVzY3JldmVyLUxvZ1dVICJSZXNldCBkb3Mg
>> "%TEC_B64%" echo(Y29tcG9uZW50ZXMgZG8gV2luZG93cyBVcGRhdGUgRkFMSE9VIG5hIHJlbm9tZWFjYW8gZGUgcGFz
>> "%TEC_B64%" echo(dGFzIgogICAgICAgICAgICAgICAgICAgICAgICBFc2NyZXZlci1FcnJvICJSZXNldCBpbmNvbXBs
>> "%TEC_B64%" echo(ZXRvOiBhIHJlbm9tZWFjYW8gZGUgcGFzdGFzIGZhbGhvdSAob3Mgc2Vydmljb3MgZm9yYW0gcmVp
>> "%TEC_B64%" echo(bmljaWFkb3MgbmEgdGVudGF0aXZhIGRlIG5vcm1hbGl6YXIpLiIKICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICB9CiAgICAgICAgICAgICAgICB9CiAgICAgICAgICAgICAgICBQYXVzYXIKICAgICAgICAgICAg
>> "%TEC_B64%" echo(fQogICAgICAgICAgICAiNiIgewogICAgICAgICAgICAgICAgaWYgKChDb25maXJtYXItQWNhbyAi
>> "%TEC_B64%" echo(RGVzZWphIGxpbXBhciBvIGNhY2hlIGRvIFdpbmRvd3MgVXBkYXRlIChTb2Z0d2FyZURpc3RyaWJ1
>> "%TEC_B64%" echo(dGlvbik/IikgLWFuZCAoLW5vdCAoVGVzdGFyLU1vZG9TaW11bGFjYW8gIkxpbXBhciBjYWNoZSBk
>> "%TEC_B64%" echo(byBXaW5kb3dzIFVwZGF0ZSAoU29mdHdhcmVEaXN0cmlidXRpb24pIikpKSB7CiAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgdHJ5IHsKICAgICAgICAgICAgICAgICAgICAgICAgU3RvcC1TZXJ2aWNlIHd1YXVz
>> "%TEC_B64%" echo(ZXJ2IC1Gb3JjZSAtRXJyb3JBY3Rpb24gU2lsZW50bHlDb250aW51ZQogICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICBTdG9wLVNlcnZpY2UgYml0cyAtRm9yY2UgLUVycm9yQWN0aW9uIFNpbGVudGx5Q29u
>> "%TEC_B64%" echo(dGludWUKICAgICAgICAgICAgICAgICAgICAgICAgUmVtb3ZlLUl0ZW0gIkM6XFdpbmRvd3NcU29m
>> "%TEC_B64%" echo(dHdhcmVEaXN0cmlidXRpb25cKiIgLVJlY3Vyc2UgLUZvcmNlIC1FcnJvckFjdGlvbiBTaWxlbnRs
>> "%TEC_B64%" echo(eUNvbnRpbnVlCiAgICAgICAgICAgICAgICAgICAgICAgIEVzY3JldmVyLVN1Y2Vzc28gIkNhY2hl
>> "%TEC_B64%" echo(IGRvIFdpbmRvd3MgVXBkYXRlIGxpbXBvLiIKICAgICAgICAgICAgICAgICAgICB9IGNhdGNoIHsK
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICAgICAgRXNjcmV2ZXItRXJybyAiRXJybyBhbyBsaW1wYXIgY2Fj
>> "%TEC_B64%" echo(aGU6ICQoJF8uRXhjZXB0aW9uLk1lc3NhZ2UpIgogICAgICAgICAgICAgICAgICAgIH0gZmluYWxs
>> "%TEC_B64%" echo(eSB7CiAgICAgICAgICAgICAgICAgICAgICAgIFN0YXJ0LVNlcnZpY2Ugd3VhdXNlcnYgLUVycm9y
>> "%TEC_B64%" echo(QWN0aW9uIFNpbGVudGx5Q29udGludWUKICAgICAgICAgICAgICAgICAgICAgICAgU3RhcnQtU2Vy
>> "%TEC_B64%" echo(dmljZSBiaXRzIC1FcnJvckFjdGlvbiBTaWxlbnRseUNvbnRpbnVlCiAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgfQogICAgICAgICAgICAgICAgfQogICAgICAgICAgICAgICAgUGF1c2FyCiAgICAgICAgICAg
>> "%TEC_B64%" echo(IH0KICAgICAgICAgICAgIjciIHsKICAgICAgICAgICAgICAgIFRlc3Rhci1SZWJvb3RQZW5kZW50
>> "%TEC_B64%" echo(ZQogICAgICAgICAgICAgICAgUGF1c2FyCiAgICAgICAgICAgIH0KICAgICAgICAgICAgIjgiIHsK
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgIFN0YXJ0LVByb2Nlc3MgbXMtc2V0dGluZ3M6d2luZG93c3VwZGF0ZQog
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgRXNjcmV2ZXItSW5mbyAiUGFpbmVsIGRlIFdpbmRvd3MgVXBkYXRlIGFi
>> "%TEC_B64%" echo(ZXJ0by4iCiAgICAgICAgICAgICAgICBQYXVzYXIKICAgICAgICAgICAgfQogICAgICAgICAgICBk
>> "%TEC_B64%" echo(ZWZhdWx0IHsgRXNjcmV2ZXItQXZpc28gIk9wY2FvIGludmFsaWRhLiI7IFBhdXNhciB9CiAgICAg
>> "%TEC_B64%" echo(ICAgfQogICAgfSB3aGlsZSAoJG9wY2FvIC1uZSAiMCIpCn0KCiMgPT09PT09PT09PT09PT09PT09
>> "%TEC_B64%" echo(PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09CiMgTcOTRFVMTyA2IC0g
>> "%TEC_B64%" echo(TElNUEVaQSBETyBTSVNURU1BCiMgPT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09
>> "%TEC_B64%" echo(PT09PT09PT09PT09PT09PT09PT09PT09CgpmdW5jdGlvbiBNZW51LUxpbXBlemEgewogICAgZG8g
>> "%TEC_B64%" echo(ewogICAgICAgIE1vc3RyYXItQ2FiZWNhbGhvCiAgICAgICAgV3JpdGUtSG9zdCAiPT09IDYuIExJ
>> "%TEC_B64%" echo(TVBFWkEgRE8gU0lTVEVNQSA9PT0iIC1Gb3JlZ3JvdW5kQ29sb3IgWWVsbG93CiAgICAgICAgV3Jp
>> "%TEC_B64%" echo(dGUtSG9zdCAiIgogICAgICAgIFdyaXRlLUhvc3QgIiAxLiBNb3N0cmFyIGVzcGHDp28gZW0gZGlz
>> "%TEC_B64%" echo(Y28gYW50ZXMgZGEgbGltcGV6YSIKICAgICAgICBXcml0ZS1Ib3N0ICIgMi4gTGltcGFyIHRlbXBv
>> "%TEC_B64%" echo(cmFyaW9zIGRvIFdpbmRvd3MgKEM6XFdpbmRvd3NcVGVtcCkiCiAgICAgICAgV3JpdGUtSG9zdCAi
>> "%TEC_B64%" echo(IDMuIExpbXBhciB0ZW1wb3JhcmlvcyBkbyB1c3VhcmlvIgogICAgICAgIFdyaXRlLUhvc3QgIiA0
>> "%TEC_B64%" echo(LiBMaW1wYXIgbGl4ZWlyYSIKICAgICAgICBXcml0ZS1Ib3N0ICIgNS4gRXhlY3V0YXIgQ2xlYW5N
>> "%TEC_B64%" echo(Z3IgKExpYmVyYWRvciBkZSBlc3BhY28pIgogICAgICAgIFdyaXRlLUhvc3QgIiA2LiBBYnJpciBj
>> "%TEC_B64%" echo(b25maWd1cmFjb2VzIGRlIGFybWF6ZW5hbWVudG8iCiAgICAgICAgV3JpdGUtSG9zdCAiIDcuIExp
>> "%TEC_B64%" echo(bXBhciBjYWNoZSBETlMiCiAgICAgICAgV3JpdGUtSG9zdCAiIDguIExpbXBhciBXaW5TeFMgKERJ
>> "%TEC_B64%" echo(U00gU3RhcnRDb21wb25lbnRDbGVhbnVwKSIKICAgICAgICBXcml0ZS1Ib3N0ICIgOS4gTW9zdHJh
>> "%TEC_B64%" echo(ciBtYWlvcmVzIGRpcmV0b3Jpb3MiCiAgICAgICAgV3JpdGUtSG9zdCAiMTAuIExpbXBhciBjYWNo
>> "%TEC_B64%" echo(ZSBkZSBuYXZlZ2Fkb3JlcyAoQ2hyb21lLCBGaXJlZm94LCBFZGdlKSIKICAgICAgICBXcml0ZS1I
>> "%TEC_B64%" echo(b3N0ICIxMS4gTGltcGFyIEM6XFdpbmRvd3NcVGVtcCArIEM6XFByb2dyYW1EYXRhIgogICAgICAg
>> "%TEC_B64%" echo(IFdyaXRlLUhvc3QgIjEyLiBNb3N0cmFyIGVzcGFjbyByZWN1cGVyYWRvIChhbnRlcy9kZXBvaXMp
>> "%TEC_B64%" echo(IgogICAgICAgIFdyaXRlLUhvc3QgIjEzLiBNb3N0cmFyIG1haW9yZXMgcGFzdGFzIChDOlxXaW5k
>> "%TEC_B64%" echo(b3dzLCBDOlxQcm9ncmFtRGF0YSkiCiAgICAgICAgV3JpdGUtSG9zdCAiMTQuIExpbXBhciBsb2dz
>> "%TEC_B64%" echo(IHRlbXBvcmFyaW9zIGRvIHNpc3RlbWEiCiAgICAgICAgV3JpdGUtSG9zdCAiIDAuIFZvbHRhciBh
>> "%TEC_B64%" echo(byBtZW51IHByaW5jaXBhbCIKICAgICAgICBXcml0ZS1Ib3N0ICIiCiAgICAgICAgJG9wY2FvID0g
>> "%TEC_B64%" echo(UmVhZC1Ib3N0ICJFc2NvbGhhIHVtYSBvcMOnw6NvIgogICAgICAgIGlmICgkbnVsbCAtZXEgJG9w
>> "%TEC_B64%" echo(Y2FvIC1hbmQgW0NvbnNvbGVdOjpJc0lucHV0UmVkaXJlY3RlZCkgeyBicmVhayB9CgogICAgICAg
>> "%TEC_B64%" echo(IHN3aXRjaCAoJG9wY2FvKSB7CiAgICAgICAgICAgICIxIiB7CiAgICAgICAgICAgICAgICBFc2Ny
>> "%TEC_B64%" echo(ZXZlci1JbmZvICJFc3BhY28gZW0gZGlzY28gYW50ZXMgZGEgbGltcGV6YToiCiAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAkZGlzY29zID0gR2V0LVBTRHJpdmUgLVBTUHJvdmlkZXIgRmlsZVN5c3RlbQogICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgZm9yZWFjaCAoJGQgaW4gJGRpc2NvcykgewogICAgICAgICAgICAgICAgICAgICRs
>> "%TEC_B64%" echo(aXZyZUdCID0gW21hdGhdOjpSb3VuZCgkZC5GcmVlIC8gMUdCLCAyKQogICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICR0b3RhbEdCID0gW21hdGhdOjpSb3VuZCgoJGQuVXNlZCArICRkLkZyZWUpIC8gMUdCLCAy
>> "%TEC_B64%" echo(KQogICAgICAgICAgICAgICAgICAgIFdyaXRlLUhvc3QgIiAgJCgkZC5OYW1lKTogJGxpdnJlR0Ig
>> "%TEC_B64%" echo(R0IgbGl2cmVzIGRlICR0b3RhbEdCIEdCIiAtRm9yZWdyb3VuZENvbG9yIFdoaXRlCiAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICB9CiAgICAgICAgICAgICAgICBQYXVzYXIKICAgICAgICAgICAgfQogICAgICAgICAg
>> "%TEC_B64%" echo(ICAiMiIgewogICAgICAgICAgICAgICAgJGNhbWluaG8gPSAiQzpcV2luZG93c1xUZW1wIgogICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgaWYgKFRlc3QtUGF0aCAkY2FtaW5obykgewogICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICR0YW1hbmhvID0gKEdldC1DaGlsZEl0ZW0gJGNhbWluaG8gLVJlY3Vyc2UgLUZpbGUgLUVycm9y
>> "%TEC_B64%" echo(QWN0aW9uIFNpbGVudGx5Q29udGludWUgfCBNZWFzdXJlLU9iamVjdCAtUHJvcGVydHkgTGVuZ3Ro
>> "%TEC_B64%" echo(IC1TdW0pLlN1bQogICAgICAgICAgICAgICAgICAgICR0YW1hbmhvTUIgPSBbbWF0aF06OlJvdW5k
>> "%TEC_B64%" echo(KCR0YW1hbmhvIC8gMU1CLCAyKQogICAgICAgICAgICAgICAgICAgIFdyaXRlLUhvc3QgIlRhbWFu
>> "%TEC_B64%" echo(aG8gYXR1YWw6ICR0YW1hbmhvTUIgTUIiIC1Gb3JlZ3JvdW5kQ29sb3IgV2hpdGUKICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICBpZiAoQ29uZmlybWFyLUFjYW8gIkRlc2VqYSBsaW1wYXIgJGNhbWluaG8/Iikg
>> "%TEC_B64%" echo(ewogICAgICAgICAgICAgICAgICAgICAgICBSZW1vdmVyLUl0ZW1TZWd1cm8gLUNhbWluaG8gIiRj
>> "%TEC_B64%" echo(YW1pbmhvXCoiIC1EZXNjcmljYW8gIkxpbXBhciB0ZW1wb3JhcmlvcyBkbyBXaW5kb3dzIgogICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICBpZiAoLW5vdCAkU2NyaXB0OkRyeVJ1bikgeyBFc2NyZXZlci1T
>> "%TEC_B64%" echo(dWNlc3NvICJUZW1wb3JhcmlvcyBkbyBXaW5kb3dzIGxpbXBvcy4iIH0KICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICB9CiAgICAgICAgICAgICAgICB9IGVsc2UgewogICAgICAgICAgICAgICAgICAgIEVzY3Jl
>> "%TEC_B64%" echo(dmVyLUF2aXNvICJQYXN0YSAkY2FtaW5obyBuYW8gZW5jb250cmFkYS4iCiAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICB9CiAgICAgICAgICAgICAgICBQYXVzYXIKICAgICAgICAgICAgfQogICAgICAgICAgICAiMyIg
>> "%TEC_B64%" echo(ewogICAgICAgICAgICAgICAgJGNhbWluaG8gPSAkZW52OlRFTVAKICAgICAgICAgICAgICAgICR0
>> "%TEC_B64%" echo(YW1hbmhvID0gKEdldC1DaGlsZEl0ZW0gJGNhbWluaG8gLVJlY3Vyc2UgLUZpbGUgLUVycm9yQWN0
>> "%TEC_B64%" echo(aW9uIFNpbGVudGx5Q29udGludWUgfCBNZWFzdXJlLU9iamVjdCAtUHJvcGVydHkgTGVuZ3RoIC1T
>> "%TEC_B64%" echo(dW0pLlN1bQogICAgICAgICAgICAgICAgJHRhbWFuaG9NQiA9IFttYXRoXTo6Um91bmQoJHRhbWFu
>> "%TEC_B64%" echo(aG8gLyAxTUIsIDIpCiAgICAgICAgICAgICAgICBXcml0ZS1Ib3N0ICJUYW1hbmhvIGF0dWFsOiAk
>> "%TEC_B64%" echo(dGFtYW5ob01CIE1CIiAtRm9yZWdyb3VuZENvbG9yIFdoaXRlCiAgICAgICAgICAgICAgICBpZiAo
>> "%TEC_B64%" echo(Q29uZmlybWFyLUFjYW8gIkRlc2VqYSBsaW1wYXIgJGNhbWluaG8/IikgewogICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgIFJlbW92ZXItSXRlbVNlZ3VybyAtQ2FtaW5obyAiJGNhbWluaG9cKiIgLURlc2NyaWNh
>> "%TEC_B64%" echo(byAiTGltcGFyIHRlbXBvcmFyaW9zIGRvIHVzdWFyaW8iCiAgICAgICAgICAgICAgICAgICAgaWYg
>> "%TEC_B64%" echo(KC1ub3QgJFNjcmlwdDpEcnlSdW4pIHsgRXNjcmV2ZXItU3VjZXNzbyAiVGVtcG9yYXJpb3MgZG8g
>> "%TEC_B64%" echo(dXN1YXJpbyBsaW1wb3MuIiB9CiAgICAgICAgICAgICAgICB9CiAgICAgICAgICAgICAgICBQYXVz
>> "%TEC_B64%" echo(YXIKICAgICAgICAgICAgfQogICAgICAgICAgICAiNCIgewogICAgICAgICAgICAgICAgaWYgKENv
>> "%TEC_B64%" echo(bmZpcm1hci1BY2FvICJEZXNlamEgbGltcGFyIGEgbGl4ZWlyYT8iKSB7CiAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgaWYgKC1ub3QgKFRlc3Rhci1Nb2RvU2ltdWxhY2FvICJMaW1wYXIgTGl4ZWlyYSIpKSB7
>> "%TEC_B64%" echo(CiAgICAgICAgICAgICAgICAgICAgICAgIENsZWFyLVJlY3ljbGVCaW4gLUZvcmNlCiAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgIEVzY3JldmVyLVN1Y2Vzc28gIkxpeGVpcmEgbGltcGEuIgogICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgIH0KICAgICAgICAgICAgICAgIH0KICAgICAgICAgICAgICAgIFBhdXNhcgog
>> "%TEC_B64%" echo(ICAgICAgICAgICB9CiAgICAgICAgICAgICI1IiB7CiAgICAgICAgICAgICAgICBFc2NyZXZlci1J
>> "%TEC_B64%" echo(bmZvICJBYnJpbmRvIENsZWFuTWdyIChMaWJlcmFkb3IgZGUgZXNwYWNvIGVtIGRpc2NvKS4uLiIK
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgIGlmICgtbm90IChUZXN0YXItTW9kb1NpbXVsYWNhbyAiQWJyaXIgQ2xl
>> "%TEC_B64%" echo(YW5NZ3IiKSkgewogICAgICAgICAgICAgICAgICAgIFN0YXJ0LVByb2Nlc3MgY2xlYW5tZ3IuZXhl
>> "%TEC_B64%" echo(CiAgICAgICAgICAgICAgICAgICAgRXNjcmV2ZXItQXZpc28gIlNlbGVjaW9uZSBhcyBvcGNvZXMg
>> "%TEC_B64%" echo(ZGVzZWphZGFzIG5hIGphbmVsYSBkbyBDbGVhbk1nci4iCiAgICAgICAgICAgICAgICB9CiAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICBQYXVzYXIKICAgICAgICAgICAgfQogICAgICAgICAgICAiNiIgewogICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgaWYgKC1ub3QgKFRlc3Rhci1Nb2RvU2ltdWxhY2FvICJBYnJpciBjb25maWd1cmFj
>> "%TEC_B64%" echo(b2VzIGRlIGFybWF6ZW5hbWVudG8iKSkgewogICAgICAgICAgICAgICAgICAgIFN0YXJ0LVByb2Nl
>> "%TEC_B64%" echo(c3MgbXMtc2V0dGluZ3M6c3RvcmFnZXNlbnNlCiAgICAgICAgICAgICAgICAgICAgRXNjcmV2ZXIt
>> "%TEC_B64%" echo(SW5mbyAiQ29uZmlndXJhY29lcyBkZSBhcm1hemVuYW1lbnRvIGFiZXJ0YXMuIgogICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgfQogICAgICAgICAgICAgICAgUGF1c2FyCiAgICAgICAgICAgIH0KICAgICAgICAgICAg
>> "%TEC_B64%" echo(IjciIHsKICAgICAgICAgICAgICAgIGlmICgtbm90IChUZXN0YXItTW9kb1NpbXVsYWNhbyAiTGlt
>> "%TEC_B64%" echo(cGFyIGNhY2hlIEROUyIpKSB7CiAgICAgICAgICAgICAgICAgICAgQ2xlYXItRG5zQ2xpZW50Q2Fj
>> "%TEC_B64%" echo(aGUKICAgICAgICAgICAgICAgICAgICBFc2NyZXZlci1TdWNlc3NvICJDYWNoZSBETlMgbGltcG8u
>> "%TEC_B64%" echo(IgogICAgICAgICAgICAgICAgfQogICAgICAgICAgICAgICAgUGF1c2FyCiAgICAgICAgICAgIH0K
>> "%TEC_B64%" echo(ICAgICAgICAgICAgIjgiIHsKICAgICAgICAgICAgICAgIGlmIChDb25maXJtYXItQWNhbyAiRGVz
>> "%TEC_B64%" echo(ZWphIGxpbXBhciBvIFdpblN4UyBjb20gRElTTSBTdGFydENvbXBvbmVudENsZWFudXA/Iikgewog
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICRudWxsID0gRXhlY3V0YXItQ29tYW5kbyAtQ29tYW5kbyAiRElT
>> "%TEC_B64%" echo(TSAvT25saW5lIC9DbGVhbnVwLUltYWdlIC9TdGFydENvbXBvbmVudENsZWFudXAiIC1EZXNjcmlj
>> "%TEC_B64%" echo(YW8gIkxpbXBhciBXaW5TeFMgKFN0YXJ0Q29tcG9uZW50Q2xlYW51cCkiCiAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgaWYgKCRTY3JpcHQ6RHJ5UnVuIC1vciAkTEFTVEVYSVRDT0RFIC1lcSAwKSB7IEVzY3Jl
>> "%TEC_B64%" echo(dmVyLVN1Y2Vzc28gIldpblN4UyBsaW1wby4iIH0gZWxzZSB7IEVzY3JldmVyLUVycm8gIkZhbGhh
>> "%TEC_B64%" echo(IGFvIGxpbXBhciBvIFdpblN4UyAoY29kaWdvICRMQVNURVhJVENPREUpLiIgfQogICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgfQogICAgICAgICAgICAgICAgUGF1c2FyCiAgICAgICAgICAgIH0KICAgICAgICAgICAg
>> "%TEC_B64%" echo(IjkiIHsKICAgICAgICAgICAgICAgIFdyaXRlLUhvc3QgIk1haW9yZXMgZGlyZXRvcmlvcyBlbSBD
>> "%TEC_B64%" echo(OlwgKG5pdmVsIDEpOiIgLUZvcmVncm91bmRDb2xvciBZZWxsb3cKICAgICAgICAgICAgICAgIHRy
>> "%TEC_B64%" echo(eSB7CiAgICAgICAgICAgICAgICAgICAgR2V0LUNoaWxkSXRlbSAiQzpcIiAtRGlyZWN0b3J5IC1F
>> "%TEC_B64%" echo(cnJvckFjdGlvbiBTdG9wIHwgRm9yRWFjaC1PYmplY3QgewogICAgICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAkdGFtYW5obyA9IChHZXQtQ2hpbGRJdGVtICRfLkZ1bGxOYW1lIC1SZWN1cnNlIC1GaWxlIC1F
>> "%TEC_B64%" echo(cnJvckFjdGlvbiBTaWxlbnRseUNvbnRpbnVlIHwgTWVhc3VyZS1PYmplY3QgLVByb3BlcnR5IExl
>> "%TEC_B64%" echo(bmd0aCAtU3VtKS5TdW0KICAgICAgICAgICAgICAgICAgICAgICAgaWYgKCR0YW1hbmhvIC1ndCAw
>> "%TEC_B64%" echo(KSB7CiAgICAgICAgICAgICAgICAgICAgICAgICAgICAkdGFtYW5ob0dCID0gW21hdGhdOjpSb3Vu
>> "%TEC_B64%" echo(ZCgkdGFtYW5obyAvIDFHQiwgMikKICAgICAgICAgICAgICAgICAgICAgICAgICAgIFdyaXRlLUhv
>> "%TEC_B64%" echo(c3QgIiAgJCgkXy5OYW1lKSA6ICR0YW1hbmhvR0IgR0IiIC1Gb3JlZ3JvdW5kQ29sb3IgV2hpdGUK
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICAgICAgfQogICAgICAgICAgICAgICAgICAgIH0KICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgIH0gY2F0Y2ggewogICAgICAgICAgICAgICAgICAgIEVzY3JldmVyLUF2aXNvICJOYW8g
>> "%TEC_B64%" echo(Zm9pIHBvc3NpdmVsIGNhbGN1bGFyIHRhbWFuaG9zIGVtIEM6XCAoYWNlc3NvIG5lZ2FkbyBhIGFs
>> "%TEC_B64%" echo(Z3VtYXMgcGFzdGFzKS4iCiAgICAgICAgICAgICAgICB9CiAgICAgICAgICAgICAgICBQYXVzYXIK
>> "%TEC_B64%" echo(ICAgICAgICAgICAgfQogICAgICAgICAgICAiMTAiIHsKICAgICAgICAgICAgICAgIGlmIChDb25m
>> "%TEC_B64%" echo(aXJtYXItQWNhbyAiRGVzZWphIGxpbXBhciBvIGNhY2hlIGRvcyBuYXZlZ2Fkb3JlcyBDaHJvbWUs
>> "%TEC_B64%" echo(IEZpcmVmb3ggZSBFZGdlPyIpIHsKICAgICAgICAgICAgICAgICAgICBSZW1vdmVyLUl0ZW1TZWd1
>> "%TEC_B64%" echo(cm8gLUNhbWluaG8gIiRlbnY6TE9DQUxBUFBEQVRBXEdvb2dsZVxDaHJvbWVcVXNlciBEYXRhXERl
>> "%TEC_B64%" echo(ZmF1bHRcQ2FjaGVcKiIgLURlc2NyaWNhbyAiQ2FjaGUgZG8gQ2hyb21lIgogICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgIFJlbW92ZXItSXRlbVNlZ3VybyAtQ2FtaW5obyAiJGVudjpMT0NBTEFQUERBVEFcR29v
>> "%TEC_B64%" echo(Z2xlXENocm9tZVxVc2VyIERhdGFcRGVmYXVsdFxDb2RlIENhY2hlXCoiIC1EZXNjcmljYW8gIkNv
>> "%TEC_B64%" echo(ZGUgQ2FjaGUgZG8gQ2hyb21lIgogICAgICAgICAgICAgICAgICAgIFJlbW92ZXItSXRlbVNlZ3Vy
>> "%TEC_B64%" echo(byAtQ2FtaW5obyAiJGVudjpBUFBEQVRBXE1vemlsbGFcRmlyZWZveFxQcm9maWxlc1wqXGNhY2hl
>> "%TEC_B64%" echo(MlwqIiAtRGVzY3JpY2FvICJjYWNoZTIgZG8gRmlyZWZveCIKICAgICAgICAgICAgICAgICAgICBS
>> "%TEC_B64%" echo(ZW1vdmVyLUl0ZW1TZWd1cm8gLUNhbWluaG8gIiRlbnY6TE9DQUxBUFBEQVRBXE1pY3Jvc29mdFxF
>> "%TEC_B64%" echo(ZGdlXFVzZXIgRGF0YVxEZWZhdWx0XENhY2hlXCoiIC1EZXNjcmljYW8gIkNhY2hlIGRvIEVkZ2Ui
>> "%TEC_B64%" echo(CiAgICAgICAgICAgICAgICAgICAgaWYgKC1ub3QgJFNjcmlwdDpEcnlSdW4pIHsKICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgRXNjcmV2ZXItTG9nTGltcGV6YSAiQ2FjaGUgZGUgbmF2ZWdhZG9yZXMg
>> "%TEC_B64%" echo(bGltcG8iCiAgICAgICAgICAgICAgICAgICAgICAgIEVzY3JldmVyLVN1Y2Vzc28gIkNhY2hlIGRl
>> "%TEC_B64%" echo(IG5hdmVnYWRvcmVzIGxpbXBvLiIKICAgICAgICAgICAgICAgICAgICB9CiAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICB9CiAgICAgICAgICAgICAgICBQYXVzYXIKICAgICAgICAgICAgfQogICAgICAgICAgICAiMTEi
>> "%TEC_B64%" echo(IHsKICAgICAgICAgICAgICAgIGlmIChDb25maXJtYXItQWNhbyAiRGVzZWphIGV4ZWN1dGFyIGEg
>> "%TEC_B64%" echo(bGltcGV6YSBjb21wbGV0YSAoV2luZG93c1xUZW1wLCBXRVIgVGVtcCBlIFByZWZldGNoKT8iKSB7
>> "%TEC_B64%" echo(CiAgICAgICAgICAgICAgICAgICAgRXNjcmV2ZXItSW5mbyAiTGltcGFuZG8gQzpcV2luZG93c1xU
>> "%TEC_B64%" echo(ZW1wLi4uIgogICAgICAgICAgICAgICAgICAgICR0b3RhbEFudGVzID0gKEdldC1QU0RyaXZlIEMp
>> "%TEC_B64%" echo(LkZyZWUKICAgICAgICAgICAgICAgICAgICBSZW1vdmVyLUl0ZW1TZWd1cm8gLUNhbWluaG8gIkM6
>> "%TEC_B64%" echo(XFdpbmRvd3NcVGVtcFwqIiAtRGVzY3JpY2FvICJMaW1wYXIgQzpcV2luZG93c1xUZW1wIgogICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgIEVzY3JldmVyLUluZm8gIkxpbXBhbmRvIEM6XFByb2dyYW1EYXRhIHRl
>> "%TEC_B64%" echo(bXBvcmFyaW9zLi4uIgogICAgICAgICAgICAgICAgICAgIFJlbW92ZXItSXRlbVNlZ3VybyAtQ2Ft
>> "%TEC_B64%" echo(aW5obyAiQzpcUHJvZ3JhbURhdGFcTWljcm9zb2Z0XFdpbmRvd3NcV0VSXFRlbXBcKiIgLURlc2Ny
>> "%TEC_B64%" echo(aWNhbyAiTGltcGFyIFdFUiBUZW1wIgogICAgICAgICAgICAgICAgICAgIFJlbW92ZXItSXRlbVNl
>> "%TEC_B64%" echo(Z3VybyAtQ2FtaW5obyAiJGVudjpTeXN0ZW1Sb290XFByZWZldGNoXCoiIC1EZXNjcmljYW8gIkxp
>> "%TEC_B64%" echo(bXBhciBQcmVmZXRjaCIKICAgICAgICAgICAgICAgICAgICAkdG90YWxEZXBvaXMgPSAoR2V0LVBT
>> "%TEC_B64%" echo(RHJpdmUgQykuRnJlZQogICAgICAgICAgICAgICAgICAgICRyZWN1cGVyYWRvID0gW21hdGhdOjpS
>> "%TEC_B64%" echo(b3VuZCgoJHRvdGFsRGVwb2lzIC0gJHRvdGFsQW50ZXMpIC8gMU1CLCAyKQogICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgIGlmICgtbm90ICRTY3JpcHQ6RHJ5UnVuKSB7CiAgICAgICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(IEVzY3JldmVyLUxvZ0xpbXBlemEgIkxpbXBlemEgV2luZG93cyArIFByb2dyYW1EYXRhIGNvbmNs
>> "%TEC_B64%" echo(dWlkYTogJHJlY3VwZXJhZG8gTUIgcmVjdXBlcmFkb3MiCiAgICAgICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(IEVzY3JldmVyLVN1Y2Vzc28gIkxpbXBlemEgY29uY2x1aWRhLiAkcmVjdXBlcmFkbyBNQiByZWN1
>> "%TEC_B64%" echo(cGVyYWRvcy4iCiAgICAgICAgICAgICAgICAgICAgfQogICAgICAgICAgICAgICAgfQogICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgUGF1c2FyCiAgICAgICAgICAgIH0KICAgICAgICAgICAgIjEyIiB7CiAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICBpZiAoJFNjcmlwdDpTbmFwU2hvdERpc2NvIC1hbmQgJFNjcmlwdDpTbmFwU2hvdERp
>> "%TEC_B64%" echo(c2NvLkNvdW50IC1ndCAwKSB7CiAgICAgICAgICAgICAgICAgICAgV3JpdGUtSG9zdCAiQ29tcGFy
>> "%TEC_B64%" echo(YWNhbyBkZSBlc3BhY28gZW0gZGlzY28gKHNhbHZvIHZzIGF0dWFsKToiIC1Gb3JlZ3JvdW5kQ29s
>> "%TEC_B64%" echo(b3IgWWVsbG93CiAgICAgICAgICAgICAgICAgICAgV3JpdGUtSG9zdCAiIgogICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICRkaXNjb3MgPSBHZXQtUFNEcml2ZSAtUFNQcm92aWRlciBGaWxlU3lzdGVtCiAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgV3JpdGUtSG9zdCAoInswLC01fSB7MSwtMjB9IHsyLC0yMH0gezMsLTE1
>> "%TEC_B64%" echo(fSIgLWYgIlVuaWQiLCAiQW50ZXMgKEdCKSIsICJEZXBvaXMgKEdCKSIsICJEaWZlcmVuY2EgKE1C
>> "%TEC_B64%" echo(KSIpCiAgICAgICAgICAgICAgICAgICAgV3JpdGUtSG9zdCAoInswLC01fSB7MSwtMjB9IHsyLC0y
>> "%TEC_B64%" echo(MH0gezMsLTE1fSIgLWYgIi0tLS0iLCAiLS0tLS0tLS0tLS0iLCAiLS0tLS0tLS0tLS0iLCAiLS0t
>> "%TEC_B64%" echo(LS0tLS0tLS0tLSIpCiAgICAgICAgICAgICAgICAgICAgZm9yZWFjaCAoJGQgaW4gJGRpc2Nvcykg
>> "%TEC_B64%" echo(ewogICAgICAgICAgICAgICAgICAgICAgICAkc25hcCA9ICRTY3JpcHQ6U25hcFNob3REaXNjb1sk
>> "%TEC_B64%" echo(ZC5OYW1lXQogICAgICAgICAgICAgICAgICAgICAgICAkYXR1YWxHQiA9IFttYXRoXTo6Um91bmQo
>> "%TEC_B64%" echo(JGQuRnJlZSAvIDFHQiwgMikKICAgICAgICAgICAgICAgICAgICAgICAgaWYgKCRzbmFwIC1uZSAk
>> "%TEC_B64%" echo(bnVsbCkgewogICAgICAgICAgICAgICAgICAgICAgICAgICAgJGRpZiA9IFttYXRoXTo6Um91bmQo
>> "%TEC_B64%" echo(KCRkLkZyZWUgLSAkc25hcCkgLyAxTUIsIDIpCiAgICAgICAgICAgICAgICAgICAgICAgICAgICBX
>> "%TEC_B64%" echo(cml0ZS1Ib3N0ICgiezAsLTV9IHsxLC0yMH0gezIsLTIwfSB7MywtMTV9IiAtZiAiJCgkZC5OYW1l
>> "%TEC_B64%" echo(KToiLCAiJChbbWF0aF06OlJvdW5kKCRzbmFwLzFHQiwyKSkgR0IiLCAiJGF0dWFsR0IgR0IiLCAi
>> "%TEC_B64%" echo(JGRpZiBNQiIpCiAgICAgICAgICAgICAgICAgICAgICAgIH0gZWxzZSB7CiAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICBXcml0ZS1Ib3N0ICgiezAsLTV9IHsxLC0yMH0gezIsLTIwfSB7MywtMTV9
>> "%TEC_B64%" echo(IiAtZiAiJCgkZC5OYW1lKToiLCAiLSIsICIkYXR1YWxHQiBHQiIsICItIikKICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgfQogICAgICAgICAgICAgICAgICAgIH0KICAgICAgICAgICAgICAgICAgICBX
>> "%TEC_B64%" echo(cml0ZS1Ib3N0ICIiCiAgICAgICAgICAgICAgICAgICAgRXNjcmV2ZXItSW5mbyAiU25hcHNob3Qg
>> "%TEC_B64%" echo(c2Fsdm8gZW06ICQoJFNjcmlwdDpTbmFwU2hvdERpc2NvWydUaW1lc3RhbXAnXSkiCiAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICB9IGVsc2UgewogICAgICAgICAgICAgICAgICAgICRTY3JpcHQ6U25hcFNob3REaXNj
>> "%TEC_B64%" echo(byA9IEB7VGltZXN0YW1wID0gR2V0LURhdGUgLUZvcm1hdCAneXl5eS1NTS1kZCBISDptbTpzcyd9
>> "%TEC_B64%" echo(CiAgICAgICAgICAgICAgICAgICAgR2V0LVBTRHJpdmUgLVBTUHJvdmlkZXIgRmlsZVN5c3RlbSB8
>> "%TEC_B64%" echo(IEZvckVhY2gtT2JqZWN0IHsgJFNjcmlwdDpTbmFwU2hvdERpc2NvWyRfLk5hbWVdID0gJF8uRnJl
>> "%TEC_B64%" echo(ZSB9CiAgICAgICAgICAgICAgICAgICAgV3JpdGUtSG9zdCAiU25hcHNob3Qgc2Fsdm8hIEV4ZWN1
>> "%TEC_B64%" echo(dGUgYXMgbGltcGV6YXMgZSBkZXBvaXMgdXNlIGVzdGEgb3BjYW8gbm92YW1lbnRlIHBhcmEgY29t
>> "%TEC_B64%" echo(cGFyYXIuIiAtRm9yZWdyb3VuZENvbG9yIEdyZWVuCiAgICAgICAgICAgICAgICAgICAgV3JpdGUt
>> "%TEC_B64%" echo(SG9zdCAiVGltZXN0YW1wOiAkKCRTY3JpcHQ6U25hcFNob3REaXNjb1snVGltZXN0YW1wJ10pIiAt
>> "%TEC_B64%" echo(Rm9yZWdyb3VuZENvbG9yIFdoaXRlCiAgICAgICAgICAgICAgICB9CiAgICAgICAgICAgICAgICBQ
>> "%TEC_B64%" echo(YXVzYXIKICAgICAgICAgICAgfQogICAgICAgICAgICAiMTMiIHsKICAgICAgICAgICAgICAgIFdy
>> "%TEC_B64%" echo(aXRlLUhvc3QgIk1haW9yZXMgcGFzdGFzIGVtIEM6XFdpbmRvd3M6IiAtRm9yZWdyb3VuZENvbG9y
>> "%TEC_B64%" echo(IFllbGxvdwogICAgICAgICAgICAgICAgdHJ5IHsKICAgICAgICAgICAgICAgICAgICBHZXQtQ2hp
>> "%TEC_B64%" echo(bGRJdGVtICJDOlxXaW5kb3dzIiAtRGlyZWN0b3J5IC1FcnJvckFjdGlvbiBTdG9wIHwgRm9yRWFj
>> "%TEC_B64%" echo(aC1PYmplY3QgewogICAgICAgICAgICAgICAgICAgICAgICAkdGFtYW5obyA9IChHZXQtQ2hpbGRJ
>> "%TEC_B64%" echo(dGVtICRfLkZ1bGxOYW1lIC1SZWN1cnNlIC1GaWxlIC1FcnJvckFjdGlvbiBTaWxlbnRseUNvbnRp
>> "%TEC_B64%" echo(bnVlIHwgTWVhc3VyZS1PYmplY3QgLVByb3BlcnR5IExlbmd0aCAtU3VtKS5TdW0KICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgaWYgKCR0YW1hbmhvIC1ndCAxR0IpIHsKICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgIFdyaXRlLUhvc3QgIiAgJCgkXy5OYW1lKSA6ICQoW21hdGhdOjpSb3VuZCgkdGFt
>> "%TEC_B64%" echo(YW5oby8xR0IsMikpIEdCIiAtRm9yZWdyb3VuZENvbG9yIFdoaXRlCiAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgIH0KICAgICAgICAgICAgICAgICAgICB9CiAgICAgICAgICAgICAgICB9IGNhdGNoIHsK
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICBFc2NyZXZlci1BdmlzbyAiTmFvIGZvaSBwb3NzaXZlbCBsZXIg
>> "%TEC_B64%" echo(QzpcV2luZG93cy4iCiAgICAgICAgICAgICAgICB9CiAgICAgICAgICAgICAgICBXcml0ZS1Ib3N0
>> "%TEC_B64%" echo(ICIiCiAgICAgICAgICAgICAgICBXcml0ZS1Ib3N0ICJNYWlvcmVzIHBhc3RhcyBlbSBDOlxQcm9n
>> "%TEC_B64%" echo(cmFtRGF0YToiIC1Gb3JlZ3JvdW5kQ29sb3IgWWVsbG93CiAgICAgICAgICAgICAgICB0cnkgewog
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgIEdldC1DaGlsZEl0ZW0gIkM6XFByb2dyYW1EYXRhIiAtRGlyZWN0
>> "%TEC_B64%" echo(b3J5IC1FcnJvckFjdGlvbiBTdG9wIHwgRm9yRWFjaC1PYmplY3QgewogICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAkdGFtYW5obyA9IChHZXQtQ2hpbGRJdGVtICRfLkZ1bGxOYW1lIC1SZWN1cnNlIC1G
>> "%TEC_B64%" echo(aWxlIC1FcnJvckFjdGlvbiBTaWxlbnRseUNvbnRpbnVlIHwgTWVhc3VyZS1PYmplY3QgLVByb3Bl
>> "%TEC_B64%" echo(cnR5IExlbmd0aCAtU3VtKS5TdW0KICAgICAgICAgICAgICAgICAgICAgICAgaWYgKCR0YW1hbmhv
>> "%TEC_B64%" echo(IC1ndCAxMDBNQikgewogICAgICAgICAgICAgICAgICAgICAgICAgICAgV3JpdGUtSG9zdCAiICAk
>> "%TEC_B64%" echo(KCRfLk5hbWUpIDogJChbbWF0aF06OlJvdW5kKCR0YW1hbmhvLzFNQiwyKSkgTUIiIC1Gb3JlZ3Jv
>> "%TEC_B64%" echo(dW5kQ29sb3IgV2hpdGUKICAgICAgICAgICAgICAgICAgICAgICAgfQogICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgIH0KICAgICAgICAgICAgICAgIH0gY2F0Y2ggewogICAgICAgICAgICAgICAgICAgIEVzY3Jl
>> "%TEC_B64%" echo(dmVyLUF2aXNvICJOYW8gZm9pIHBvc3NpdmVsIGxlciBDOlxQcm9ncmFtRGF0YS4iCiAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICB9CiAgICAgICAgICAgICAgICBQYXVzYXIKICAgICAgICAgICAgfQogICAgICAgICAg
>> "%TEC_B64%" echo(ICAiMTQiIHsKICAgICAgICAgICAgICAgIGlmIChDb25maXJtYXItQWNhbyAiRGVzZWphIGxpbXBh
>> "%TEC_B64%" echo(ciBsb2dzIHRlbXBvcmFyaW9zIGRvIHNpc3RlbWE/IFBvZGVtIGluY2x1aXIgbG9ncyBkbyBXaW5k
>> "%TEC_B64%" echo(b3dzIFVwZGF0ZSwgQ0JTIGUgRElTTSBhbnRpZ29zLiIpIHsKICAgICAgICAgICAgICAgICAgICBF
>> "%TEC_B64%" echo(c2NyZXZlci1JbmZvICJMaW1wYW5kbyBsb2dzIHRlbXBvcmFyaW9zLi4uIgogICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICR0b3RhbExpbXBvID0gMAogICAgICAgICAgICAgICAgICAgICRwYXN0YXNMb2cgPSBA
>> "%TEC_B64%" echo(KAogICAgICAgICAgICAgICAgICAgICAgICAiJGVudjpTeXN0ZW1Sb290XExvZ3NcQ0JTXCoubG9n
>> "%TEC_B64%" echo(IiwKICAgICAgICAgICAgICAgICAgICAgICAgIiRlbnY6U3lzdGVtUm9vdFxMb2dzXERJU01cKi5s
>> "%TEC_B64%" echo(b2ciLAogICAgICAgICAgICAgICAgICAgICAgICAiJGVudjpTeXN0ZW1Sb290XExvZ3NcV2luZG93
>> "%TEC_B64%" echo(c1VwZGF0ZVwqLmxvZyIsCiAgICAgICAgICAgICAgICAgICAgICAgICIkZW52OlN5c3RlbVJvb3Rc
>> "%TEC_B64%" echo(VGVtcFwqLmxvZyIsCiAgICAgICAgICAgICAgICAgICAgICAgICIkZW52OlRFTVBcKi5sb2ciCiAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgKQogICAgICAgICAgICAgICAgICAgIGZvcmVhY2ggKCRwYXR0ZXJu
>> "%TEC_B64%" echo(IGluICRwYXN0YXNMb2cpIHsKICAgICAgICAgICAgICAgICAgICAgICAgJGZpbGVzID0gR2V0LUNo
>> "%TEC_B64%" echo(aWxkSXRlbSAtUGF0aCAkcGF0dGVybiAtRXJyb3JBY3Rpb24gU2lsZW50bHlDb250aW51ZQogICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICBmb3JlYWNoICgkZiBpbiAkZmlsZXMpIHsKICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgIGlmICgtbm90ICRTY3JpcHQ6RHJ5UnVuKSB7CiAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgJHRhbWFuaG9BcnF1aXZvID0gJGYuTGVuZ3RoCiAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICAgUmVtb3ZlLUl0ZW0gLVBhdGggJGYuRnVsbE5hbWUgLUZvcmNl
>> "%TEC_B64%" echo(IC1FcnJvckFjdGlvbiBTaWxlbnRseUNvbnRpbnVlCiAgICAgICAgICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgaWYgKC1ub3QgKFRlc3QtUGF0aCAkZi5GdWxsTmFtZSkpIHsgJHRvdGFsTGltcG8gKz0g
>> "%TEC_B64%" echo(JHRhbWFuaG9BcnF1aXZvIH0KICAgICAgICAgICAgICAgICAgICAgICAgICAgIH0KICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgfQogICAgICAgICAgICAgICAgICAgIH0KICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICBpZiAoJFNjcmlwdDpEcnlSdW4pIHsKICAgICAgICAgICAgICAgICAgICAgICAgRXNjcmV2ZXIt
>> "%TEC_B64%" echo(QXZpc28gIltEUlktUlVOXSBMb2dzIHRlbXBvcmFyaW9zIG5hbyByZW1vdmlkb3MgKG1vZG8gc2lt
>> "%TEC_B64%" echo(dWxhY2FvKS4iCiAgICAgICAgICAgICAgICAgICAgfSBlbHNlIHsKICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgJHRvdGFsTGltcG9NQiA9IFttYXRoXTo6Um91bmQoJHRvdGFsTGltcG8gLyAxTUIsIDIp
>> "%TEC_B64%" echo(CiAgICAgICAgICAgICAgICAgICAgICAgIEVzY3JldmVyLUxvZ0xpbXBlemEgIkxvZ3MgdGVtcG9y
>> "%TEC_B64%" echo(YXJpb3MgbGltcG9zOiAkdG90YWxMaW1wb01CIE1CIgogICAgICAgICAgICAgICAgICAgICAgICBF
>> "%TEC_B64%" echo(c2NyZXZlci1TdWNlc3NvICJMb2dzIHRlbXBvcmFyaW9zIGxpbXBvcy4gJHRvdGFsTGltcG9NQiBN
>> "%TEC_B64%" echo(QiBsaWJlcmFkb3MuIgogICAgICAgICAgICAgICAgICAgIH0KICAgICAgICAgICAgICAgIH0KICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgIFBhdXNhcgogICAgICAgICAgICB9CiAgICAgICAgICAgIGRlZmF1bHQgeyBF
>> "%TEC_B64%" echo(c2NyZXZlci1BdmlzbyAiT3BjYW8gaW52YWxpZGEuIjsgUGF1c2FyIH0KICAgICAgICB9CiAgICB9
>> "%TEC_B64%" echo(IHdoaWxlICgkb3BjYW8gLW5lICIwIikKfQoKIyA9PT09PT09PT09PT09PT09PT09PT09PT09PT09
>> "%TEC_B64%" echo(PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT0KIyBNw5NEVUxPIDcgLSBESUFHTsOTU1RJ
>> "%TEC_B64%" echo(Q08gREUgUkVERQojID09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09
>> "%TEC_B64%" echo(PT09PT09PT09PT09PT09PQoKZnVuY3Rpb24gTWVudS1SZWRlIHsKICAgIGRvIHsKICAgICAgICBN
>> "%TEC_B64%" echo(b3N0cmFyLUNhYmVjYWxobwogICAgICAgIFdyaXRlLUhvc3QgIj09PSA3LiBESUFHTsOTU1RJQ08g
>> "%TEC_B64%" echo(REUgUkVERSA9PT0iIC1Gb3JlZ3JvdW5kQ29sb3IgWWVsbG93CiAgICAgICAgV3JpdGUtSG9zdCAi
>> "%TEC_B64%" echo(IgogICAgICAgIFdyaXRlLUhvc3QgIiAxLiBFeGliaXIgY29uZmlndXJhY2FvIGRlIHJlZGUgKEdl
>> "%TEC_B64%" echo(dC1OZXRJUENvbmZpZ3VyYXRpb24pIgogICAgICAgIFdyaXRlLUhvc3QgIiAyLiBFeGliaXIgYWRh
>> "%TEC_B64%" echo(cHRhZG9yZXMgZGUgcmVkZSIKICAgICAgICBXcml0ZS1Ib3N0ICIgMy4gVGVzdGFyIGNvbmVjdGl2
>> "%TEC_B64%" echo(aWRhZGUgKDEuMS4xLjEgZSA4LjguOC44KSIKICAgICAgICBXcml0ZS1Ib3N0ICIgNC4gUmVzb2x2
>> "%TEC_B64%" echo(ZXIgRE5TIChtaWNyb3NvZnQuY29tKSIKICAgICAgICBXcml0ZS1Ib3N0ICIgNS4gVGVzdGFyIHBv
>> "%TEC_B64%" echo(cnRhIDQ0MyAobWljcm9zb2Z0LmNvbSkiCiAgICAgICAgV3JpdGUtSG9zdCAiIDYuIE1vc3RyYXIg
>> "%TEC_B64%" echo(cG9ydGFzIGVtIGVzY3V0YSIKICAgICAgICBXcml0ZS1Ib3N0ICIgNy4gTGltcGFyIGNhY2hlIERO
>> "%TEC_B64%" echo(UyIKICAgICAgICBXcml0ZS1Ib3N0ICIgOC4gUmVzZXQgV2luc29jayIKICAgICAgICBXcml0ZS1I
>> "%TEC_B64%" echo(b3N0ICIgOS4gUmVzZXQgVENQL0lQIgogICAgICAgIFdyaXRlLUhvc3QgIjEwLiBMaWJlcmFyIGUg
>> "%TEC_B64%" echo(cmVub3ZhciBJUCIKICAgICAgICBXcml0ZS1Ib3N0ICIxMS4gUmVsYXRvcmlvIGNvbXBsZXRvIGRl
>> "%TEC_B64%" echo(IHJlZGUiCiAgICAgICAgV3JpdGUtSG9zdCAiMTIuIGlwY29uZmlnIC9hbGwgKGNvbmZpZ3VyYWNh
>> "%TEC_B64%" echo(byBkZXRhbGhhZGEpIgogICAgICAgIFdyaXRlLUhvc3QgIjEzLiBHZXQtRG5zQ2xpZW50U2VydmVy
>> "%TEC_B64%" echo(QWRkcmVzcyAoRE5TIGNvbmZpZ3VyYWRvKSIKICAgICAgICBXcml0ZS1Ib3N0ICIxNC4gR2V0LU5l
>> "%TEC_B64%" echo(dFJvdXRlICh0YWJlbGEgZGUgcm90YXMpIgogICAgICAgIFdyaXRlLUhvc3QgIjE1LiBEaWFnbm9z
>> "%TEC_B64%" echo(dGljbyBhdXRvbWF0aWNvIGRlIHJlZGUgKHRlc3RhIHR1ZG8pIgogICAgICAgIFdyaXRlLUhvc3Qg
>> "%TEC_B64%" echo(IjE2LiBSZWluaWNpYXIgYWRhcHRhZG9yIGRlIHJlZGUgZXNwZWNpZmljbyIKICAgICAgICBXcml0
>> "%TEC_B64%" echo(ZS1Ib3N0ICIgMC4gVm9sdGFyIGFvIG1lbnUgcHJpbmNpcGFsIgogICAgICAgIFdyaXRlLUhvc3Qg
>> "%TEC_B64%" echo(IiIKICAgICAgICAkb3BjYW8gPSBSZWFkLUhvc3QgIkVzY29saGEgdW1hIG9ww6fDo28iCiAgICAg
>> "%TEC_B64%" echo(ICAgaWYgKCRudWxsIC1lcSAkb3BjYW8gLWFuZCBbQ29uc29sZV06OklzSW5wdXRSZWRpcmVjdGVk
>> "%TEC_B64%" echo(KSB7IGJyZWFrIH0KCiAgICAgICAgc3dpdGNoICgkb3BjYW8pIHsKICAgICAgICAgICAgIjEiIHsK
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgIEdldC1OZXRJUENvbmZpZ3VyYXRpb24gfCBGb3JtYXQtTGlzdAogICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgUGF1c2FyCiAgICAgICAgICAgIH0KICAgICAgICAgICAgIjIiIHsKICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgIEdldC1OZXRBZGFwdGVyIHwgRm9ybWF0LVRhYmxlIE5hbWUsIEludGVyZmFjZURl
>> "%TEC_B64%" echo(c2NyaXB0aW9uLCBTdGF0dXMsIExpbmtTcGVlZCAtQXV0b1NpemUKICAgICAgICAgICAgICAgIFBh
>> "%TEC_B64%" echo(dXNhcgogICAgICAgICAgICB9CiAgICAgICAgICAgICIzIiB7CiAgICAgICAgICAgICAgICBFc2Ny
>> "%TEC_B64%" echo(ZXZlci1JbmZvICJUZXN0YW5kbyAxLjEuMS4xLi4uIgogICAgICAgICAgICAgICAgVGVzdC1Db25u
>> "%TEC_B64%" echo(ZWN0aW9uIDEuMS4xLjEgLUNvdW50IDIgLVF1aWV0CiAgICAgICAgICAgICAgICBFc2NyZXZlci1J
>> "%TEC_B64%" echo(bmZvICJUZXN0YW5kbyA4LjguOC44Li4uIgogICAgICAgICAgICAgICAgVGVzdC1Db25uZWN0aW9u
>> "%TEC_B64%" echo(IDguOC44LjggLUNvdW50IDIgLVF1aWV0CiAgICAgICAgICAgICAgICBQYXVzYXIKICAgICAgICAg
>> "%TEC_B64%" echo(ICAgfQogICAgICAgICAgICAiNCIgewogICAgICAgICAgICAgICAgUmVzb2x2ZS1EbnNOYW1lIG1p
>> "%TEC_B64%" echo(Y3Jvc29mdC5jb20gfCBGb3JtYXQtVGFibGUgTmFtZSwgSVBBZGRyZXNzIC1BdXRvU2l6ZQogICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgUGF1c2FyCiAgICAgICAgICAgIH0KICAgICAgICAgICAgIjUiIHsKICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgIFRlc3QtTmV0Q29ubmVjdGlvbiBtaWNyb3NvZnQuY29tIC1Qb3J0IDQ0MwogICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgUGF1c2FyCiAgICAgICAgICAgIH0KICAgICAgICAgICAgIjYiIHsKICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgIEdldC1OZXRUQ1BDb25uZWN0aW9uIC1TdGF0ZSBMaXN0ZW4gfCBGb3JtYXQtVGFi
>> "%TEC_B64%" echo(bGUgTG9jYWxBZGRyZXNzLCBMb2NhbFBvcnQsIE93bmluZ1Byb2Nlc3MgLUF1dG9TaXplCiAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICBQYXVzYXIKICAgICAgICAgICAgfQogICAgICAgICAgICAiNyIgewogICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgaWYgKC1ub3QgKFRlc3Rhci1Nb2RvU2ltdWxhY2FvICJMaW1wYXIgY2FjaGUgRE5T
>> "%TEC_B64%" echo(IikpIHsKICAgICAgICAgICAgICAgICAgICBDbGVhci1EbnNDbGllbnRDYWNoZQogICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgIEVzY3JldmVyLVN1Y2Vzc28gIkNhY2hlIEROUyBsaW1wby4iCiAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICB9CiAgICAgICAgICAgICAgICBQYXVzYXIKICAgICAgICAgICAgfQogICAgICAgICAgICAi
>> "%TEC_B64%" echo(OCIgewogICAgICAgICAgICAgICAgaWYgKENvbmZpcm1hci1BY2FvQ3JpdGljYSAiRGVzZWphIHJl
>> "%TEC_B64%" echo(c2V0YXIgbyBXaW5zb2NrPyBJc3NvIHBvZGUgYWZldGFyIGNvbmZpZ3VyYWNvZXMgZGUgcmVkZS4g
>> "%TEC_B64%" echo(UmVpbmljaWFsaXphY2FvIHBvZGUgc2VyIG5lY2Vzc2FyaWEuIikgewogICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICRudWxsID0gRXhlY3V0YXItQ29tYW5kbyAtQ29tYW5kbyAibmV0c2ggd2luc29jayByZXNl
>> "%TEC_B64%" echo(dCIgLURlc2NyaWNhbyAiUmVzZXQgV2luc29jayIKICAgICAgICAgICAgICAgICAgICBpZiAoJFNj
>> "%TEC_B64%" echo(cmlwdDpEcnlSdW4gLW9yICRMQVNURVhJVENPREUgLWVxIDApIHsgRXNjcmV2ZXItU3VjZXNzbyAi
>> "%TEC_B64%" echo(V2luc29jayByZXNldGFkby4iIH0gZWxzZSB7IEVzY3JldmVyLUVycm8gIkZhbGhhIG5vIHJlc2V0
>> "%TEC_B64%" echo(IGRvIFdpbnNvY2sgKGNvZGlnbyAkTEFTVEVYSVRDT0RFKS4iIH0KICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICBUZXN0YXItUmVib290UGVuZGVudGUKICAgICAgICAgICAgICAgIH0KICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(IFBhdXNhcgogICAgICAgICAgICB9CiAgICAgICAgICAgICI5IiB7CiAgICAgICAgICAgICAgICBp
>> "%TEC_B64%" echo(ZiAoQ29uZmlybWFyLUFjYW9Dcml0aWNhICJEZXNlamEgcmVzZXRhciBvIFRDUC9JUD8gSXNzbyBw
>> "%TEC_B64%" echo(b2RlIGFmZXRhciBjb25maWd1cmFjb2VzIGRlIHJlZGUuIikgewogICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICRudWxsID0gRXhlY3V0YXItQ29tYW5kbyAtQ29tYW5kbyAibmV0c2ggaW50IGlwIHJlc2V0IiAt
>> "%TEC_B64%" echo(RGVzY3JpY2FvICJSZXNldCBUQ1AvSVAiCiAgICAgICAgICAgICAgICAgICAgaWYgKCRTY3JpcHQ6
>> "%TEC_B64%" echo(RHJ5UnVuIC1vciAkTEFTVEVYSVRDT0RFIC1lcSAwKSB7IEVzY3JldmVyLVN1Y2Vzc28gIlRDUC9J
>> "%TEC_B64%" echo(UCByZXNldGFkby4iIH0gZWxzZSB7IEVzY3JldmVyLUVycm8gIkZhbGhhIG5vIHJlc2V0IGRvIFRD
>> "%TEC_B64%" echo(UC9JUCAoY29kaWdvICRMQVNURVhJVENPREUpLiIgfQogICAgICAgICAgICAgICAgfQogICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgUGF1c2FyCiAgICAgICAgICAgIH0KICAgICAgICAgICAgIjEwIiB7CiAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICBpZiAoQ29uZmlybWFyLUFjYW8gIkRlc2VqYSBsaWJlcmFyIGUgcmVub3ZhciBvIElQ
>> "%TEC_B64%" echo(PyIpIHsKICAgICAgICAgICAgICAgICAgICAkbnVsbCA9IEV4ZWN1dGFyLUNvbWFuZG8gLUNvbWFu
>> "%TEC_B64%" echo(ZG8gImlwY29uZmlnIC9yZWxlYXNlIiAtRGVzY3JpY2FvICJMaWJlcmFyIElQIChpcGNvbmZpZyAv
>> "%TEC_B64%" echo(cmVsZWFzZSkiCiAgICAgICAgICAgICAgICAgICAgJG51bGwgPSBFeGVjdXRhci1Db21hbmRvIC1D
>> "%TEC_B64%" echo(b21hbmRvICJpcGNvbmZpZyAvcmVuZXciIC1EZXNjcmljYW8gIlJlbm92YXIgSVAgKGlwY29uZmln
>> "%TEC_B64%" echo(IC9yZW5ldykiCiAgICAgICAgICAgICAgICAgICAgaWYgKCRTY3JpcHQ6RHJ5UnVuIC1vciAkTEFT
>> "%TEC_B64%" echo(VEVYSVRDT0RFIC1lcSAwKSB7IEVzY3JldmVyLVN1Y2Vzc28gIklQIGxpYmVyYWRvIGUgcmVub3Zh
>> "%TEC_B64%" echo(ZG8uIiB9IGVsc2UgeyBFc2NyZXZlci1FcnJvICJGYWxoYSBhbyByZW5vdmFyIG8gSVAgKGNvZGln
>> "%TEC_B64%" echo(byAkTEFTVEVYSVRDT0RFKS4iIH0KICAgICAgICAgICAgICAgIH0KICAgICAgICAgICAgICAgIFBh
>> "%TEC_B64%" echo(dXNhcgogICAgICAgICAgICB9CiAgICAgICAgICAgICIxMSIgewogICAgICAgICAgICAgICAgRXNj
>> "%TEC_B64%" echo(cmV2ZXItSW5mbyAiR2VyYW5kbyByZWxhdG9yaW8gZGUgcmVkZS4uLiIKICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICRyZWxhdG9yaW8gPSBAIgo9PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09
>> "%TEC_B64%" echo(ClJFTEFUT1JJTyBERSBSRURFIC0gJChHZXQtRGF0ZSAtRm9ybWF0ICd5eXl5LU1NLWRkIEhIOm1t
>> "%TEC_B64%" echo(OnNzJykKPT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PQoiQAogICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgJHJlbGF0b3JpbyArPSAiYG5gbi0tLSBHZXQtTmV0SVBDb25maWd1cmF0aW9uIC0t
>> "%TEC_B64%" echo(LWBuIgogICAgICAgICAgICAgICAgJHJlbGF0b3JpbyArPSAoR2V0LU5ldElQQ29uZmlndXJhdGlv
>> "%TEC_B64%" echo(biB8IE91dC1TdHJpbmcpCiAgICAgICAgICAgICAgICAkcmVsYXRvcmlvICs9ICJgbi0tLSBHZXQt
>> "%TEC_B64%" echo(TmV0QWRhcHRlciAtLS1gbiIKICAgICAgICAgICAgICAgICRyZWxhdG9yaW8gKz0gKEdldC1OZXRB
>> "%TEC_B64%" echo(ZGFwdGVyIHwgRm9ybWF0LVRhYmxlIE5hbWUsIFN0YXR1cywgTGlua1NwZWVkIHwgT3V0LVN0cmlu
>> "%TEC_B64%" echo(ZykKICAgICAgICAgICAgICAgICRyZWxhdG9yaW8gKz0gImBuLS0tIFRlc3RlIGRlIGNvbmV4YW8g
>> "%TEC_B64%" echo(MS4xLjEuMSAtLS1gbiIKICAgICAgICAgICAgICAgICRyZWxhdG9yaW8gKz0gKFRlc3QtQ29ubmVj
>> "%TEC_B64%" echo(dGlvbiAxLjEuMS4xIC1Db3VudCAyIHwgT3V0LVN0cmluZykKICAgICAgICAgICAgICAgICRyZWxh
>> "%TEC_B64%" echo(dG9yaW8gKz0gImBuLS0tIFRlc3RlIGRlIGNvbmV4YW8gOC44LjguOCAtLS1gbiIKICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICRyZWxhdG9yaW8gKz0gKFRlc3QtQ29ubmVjdGlvbiA4LjguOC44IC1Db3VudCAyIHwg
>> "%TEC_B64%" echo(T3V0LVN0cmluZykKICAgICAgICAgICAgICAgICRyZWxhdG9yaW8gKz0gImBuLS0tIFBvcnRhcyBl
>> "%TEC_B64%" echo(bSBlc2N1dGEgLS0tYG4iCiAgICAgICAgICAgICAgICAkcmVsYXRvcmlvICs9IChHZXQtTmV0VENQ
>> "%TEC_B64%" echo(Q29ubmVjdGlvbiAtU3RhdGUgTGlzdGVuIHwgRm9ybWF0LVRhYmxlIExvY2FsQWRkcmVzcywgTG9j
>> "%TEC_B64%" echo(YWxQb3J0IHwgT3V0LVN0cmluZykKICAgICAgICAgICAgICAgICRhcnF1aXZvID0gIiRTY3JpcHQ6
>> "%TEC_B64%" echo(UmVwb3J0RGlyXHJlbGF0b3Jpby1yZWRlLSRTY3JpcHQ6Tm9tZUNvbXB1dGFkb3ItJChHZXQtRGF0
>> "%TEC_B64%" echo(ZSAtRm9ybWF0ICd5eXl5TU1kZC1ISG1tc3MnKS50eHQiCiAgICAgICAgICAgICAgICBpZiAoLW5v
>> "%TEC_B64%" echo(dCAoVGVzdGFyLU1vZG9TaW11bGFjYW8gIlNhbHZhciByZWxhdG9yaW8gZGUgcmVkZSIpKSB7CiAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgJHJlbGF0b3JpbyB8IE91dC1GaWxlICRhcnF1aXZvIC1FbmNvZGlu
>> "%TEC_B64%" echo(ZyBVVEY4CiAgICAgICAgICAgICAgICAgICAgRXNjcmV2ZXItU3VjZXNzbyAiUmVsYXRvcmlvIHNh
>> "%TEC_B64%" echo(bHZvIGVtICRhcnF1aXZvIgogICAgICAgICAgICAgICAgfQogICAgICAgICAgICAgICAgUGF1c2Fy
>> "%TEC_B64%" echo(CiAgICAgICAgICAgIH0KICAgICAgICAgICAgIjEyIiB7CiAgICAgICAgICAgICAgICBpcGNvbmZp
>> "%TEC_B64%" echo(ZyAvYWxsCiAgICAgICAgICAgICAgICBQYXVzYXIKICAgICAgICAgICAgfQogICAgICAgICAgICAi
>> "%TEC_B64%" echo(MTMiIHsKICAgICAgICAgICAgICAgIEdldC1EbnNDbGllbnRTZXJ2ZXJBZGRyZXNzIHwgRm9ybWF0
>> "%TEC_B64%" echo(LVRhYmxlIEludGVyZmFjZUFsaWFzLCBTZXJ2ZXJBZGRyZXNzZXMgLUF1dG9TaXplCiAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICBQYXVzYXIKICAgICAgICAgICAgfQogICAgICAgICAgICAiMTQiIHsKICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgIEdldC1OZXRSb3V0ZSB8IFdoZXJlLU9iamVjdCB7ICRfLkRlc3RpbmF0aW9uUHJlZml4
>> "%TEC_B64%" echo(IC1ub3RsaWtlICIqOjoqIiB9IHwgRm9ybWF0LVRhYmxlIERlc3RpbmF0aW9uUHJlZml4LCBOZXh0
>> "%TEC_B64%" echo(SG9wLCBSb3V0ZU1ldHJpYywgaWZJbmRleCAtQXV0b1NpemUKICAgICAgICAgICAgICAgIFBhdXNh
>> "%TEC_B64%" echo(cgogICAgICAgICAgICB9CiAgICAgICAgICAgICIxNSIgewogICAgICAgICAgICAgICAgRXNjcmV2
>> "%TEC_B64%" echo(ZXItSW5mbyAiRXhlY3V0YW5kbyBkaWFnbm9zdGljbyBhdXRvbWF0aWNvIGRlIHJlZGUuLi4iCiAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAkZmFsaGFzID0gQCgpCiAgICAgICAgICAgICAgICBXcml0ZS1Ib3N0ICJg
>> "%TEC_B64%" echo(bi0tLSBDb25maWd1cmFjYW8gSVAgLS0tIiAtRm9yZWdyb3VuZENvbG9yIEN5YW4KICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICRpcGNmZyA9IEdldC1OZXRJUENvbmZpZ3VyYXRpb24gfCBTZWxlY3QtT2JqZWN0IElu
>> "%TEC_B64%" echo(dGVyZmFjZUFsaWFzLCBJUHY0QWRkcmVzcywgSVB2NERlZmF1bHRHYXRld2F5CiAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICBpZiAoLW5vdCAkaXBjZmcuSVB2NEFkZHJlc3MpIHsgJGZhbGhhcyArPSAiU2VtIGVuZGVy
>> "%TEC_B64%" echo(ZWNvIElQIiB9CiAgICAgICAgICAgICAgICAkaXBjZmcgfCBGb3JtYXQtTGlzdAogICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgV3JpdGUtSG9zdCAiLS0tIEFkYXB0YWRvcmVzIGRlIHJlZGUgLS0tIiAtRm9yZWdyb3Vu
>> "%TEC_B64%" echo(ZENvbG9yIEN5YW4KICAgICAgICAgICAgICAgICRhZGFwdGVycyA9IEdldC1OZXRBZGFwdGVyIC1F
>> "%TEC_B64%" echo(cnJvckFjdGlvbiBTaWxlbnRseUNvbnRpbnVlCiAgICAgICAgICAgICAgICAkZGVzYXRpdmFkb3Mg
>> "%TEC_B64%" echo(PSAkYWRhcHRlcnMgfCBXaGVyZS1PYmplY3QgeyAkXy5TdGF0dXMgLW5lICJVcCIgfQogICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgaWYgKCRkZXNhdGl2YWRvcykgewogICAgICAgICAgICAgICAgICAgIFdyaXRlLUhv
>> "%TEC_B64%" echo(c3QgIiAgQWRhcHRhZG9yZXMgZGVzYXRpdmFkb3M6IiAtRm9yZWdyb3VuZENvbG9yIFJlZAogICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICRkZXNhdGl2YWRvcyB8IEZvckVhY2gtT2JqZWN0IHsgV3JpdGUtSG9z
>> "%TEC_B64%" echo(dCAiICAgICQoJF8uTmFtZSkgKCQoJF8uU3RhdHVzKSkiIC1Gb3JlZ3JvdW5kQ29sb3IgV2hpdGUg
>> "%TEC_B64%" echo(fQogICAgICAgICAgICAgICAgICAgICRmYWxoYXMgKz0gIkFkYXB0YWRvcihlcykgZGVzYXRpdmFk
>> "%TEC_B64%" echo(byhzKSIKICAgICAgICAgICAgICAgIH0gZWxzZSB7CiAgICAgICAgICAgICAgICAgICAgV3JpdGUt
>> "%TEC_B64%" echo(SG9zdCAiICBUb2RvcyBvcyBhZGFwdGFkb3JlcyBlc3RhbyBhdGl2b3MiIC1Gb3JlZ3JvdW5kQ29s
>> "%TEC_B64%" echo(b3IgR3JlZW4KICAgICAgICAgICAgICAgIH0KICAgICAgICAgICAgICAgIFdyaXRlLUhvc3QgIi0t
>> "%TEC_B64%" echo(LSBDb25maWd1cmFjYW8gRE5TIC0tLSIgLUZvcmVncm91bmRDb2xvciBDeWFuCiAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAkZG5zQWRkcnMgPSBHZXQtRG5zQ2xpZW50U2VydmVyQWRkcmVzcyAtQWRkcmVzc0ZhbWls
>> "%TEC_B64%" echo(eSBJUHY0IC1FcnJvckFjdGlvbiBTaWxlbnRseUNvbnRpbnVlCiAgICAgICAgICAgICAgICAkZG5z
>> "%TEC_B64%" echo(VmFsaWRvcyA9ICRmYWxzZQogICAgICAgICAgICAgICAgZm9yZWFjaCAoJGQgaW4gJGRuc0FkZHJz
>> "%TEC_B64%" echo(KSB7CiAgICAgICAgICAgICAgICAgICAgZm9yZWFjaCAoJHNydiBpbiAkZC5TZXJ2ZXJBZGRyZXNz
>> "%TEC_B64%" echo(ZXMpIHsKICAgICAgICAgICAgICAgICAgICAgICAgaWYgKCRzcnYgLW1hdGNoICdeXGQrXC5cZCtc
>> "%TEC_B64%" echo(LlxkK1wuXGQrJCcgLWFuZCAkc3J2IC1ub3RtYXRjaCAnXjBcLjBcLjBcLjAkJyAtYW5kICRzcnYg
>> "%TEC_B64%" echo(LW5vdG1hdGNoICdeMTI3XC4nKSB7CiAgICAgICAgICAgICAgICAgICAgICAgICAgICAkZG5zVmFs
>> "%TEC_B64%" echo(aWRvcyA9ICR0cnVlCiAgICAgICAgICAgICAgICAgICAgICAgICAgICBXcml0ZS1Ib3N0ICIgIERO
>> "%TEC_B64%" echo(UyAkKCRkLkludGVyZmFjZUFsaWFzKTogJHNydiIgLUZvcmVncm91bmRDb2xvciBXaGl0ZQogICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICB9CiAgICAgICAgICAgICAgICAgICAgfQogICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgfQogICAgICAgICAgICAgICAgaWYgKC1ub3QgJGRuc1ZhbGlkb3MpIHsKICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICBXcml0ZS1Ib3N0ICIgIEROUzogTmVuaHVtIHNlcnZpZG9yIEROUyB2YWxpZG8gY29u
>> "%TEC_B64%" echo(ZmlndXJhZG8iIC1Gb3JlZ3JvdW5kQ29sb3IgUmVkCiAgICAgICAgICAgICAgICAgICAgJGZhbGhh
>> "%TEC_B64%" echo(cyArPSAiRE5TIGludmFsaWRvIG91IG5hbyBjb25maWd1cmFkbyIKICAgICAgICAgICAgICAgIH0K
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgIFdyaXRlLUhvc3QgIi0tLSBUZXN0ZSBkZSBjb25lY3RpdmlkYWRlIC0t
>> "%TEC_B64%" echo(LSIgLUZvcmVncm91bmRDb2xvciBDeWFuCiAgICAgICAgICAgICAgICBpZiAoVGVzdC1Db25uZWN0
>> "%TEC_B64%" echo(aW9uIDEuMS4xLjEgLUNvdW50IDEgLVF1aWV0KSB7CiAgICAgICAgICAgICAgICAgICAgV3JpdGUt
>> "%TEC_B64%" echo(SG9zdCAiICAxLjEuMS4xOiBPSyIgLUZvcmVncm91bmRDb2xvciBHcmVlbgogICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgfSBlbHNlIHsKICAgICAgICAgICAgICAgICAgICBXcml0ZS1Ib3N0ICIgIDEuMS4xLjE6IEZB
>> "%TEC_B64%" echo(TEhBIiAtRm9yZWdyb3VuZENvbG9yIFJlZAogICAgICAgICAgICAgICAgICAgICRmYWxoYXMgKz0g
>> "%TEC_B64%" echo(IlNlbSBhY2Vzc28gYSBpbnRlcm5ldCAoMS4xLjEuMSkiCiAgICAgICAgICAgICAgICB9CiAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICBpZiAoVGVzdC1Db25uZWN0aW9uIDguOC44LjggLUNvdW50IDEgLVF1aWV0KSB7
>> "%TEC_B64%" echo(CiAgICAgICAgICAgICAgICAgICAgV3JpdGUtSG9zdCAiICA4LjguOC44OiBPSyIgLUZvcmVncm91
>> "%TEC_B64%" echo(bmRDb2xvciBHcmVlbgogICAgICAgICAgICAgICAgfSBlbHNlIHsKICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICBXcml0ZS1Ib3N0ICIgIDguOC44Ljg6IEZBTEhBIiAtRm9yZWdyb3VuZENvbG9yIFJlZAogICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICRmYWxoYXMgKz0gIlNlbSBhY2Vzc28gYSBpbnRlcm5ldCAoOC44Ljgu
>> "%TEC_B64%" echo(OCkiCiAgICAgICAgICAgICAgICB9CiAgICAgICAgICAgICAgICBXcml0ZS1Ib3N0ICItLS0gUmVz
>> "%TEC_B64%" echo(b2x1Y2FvIEROUyAtLS0iIC1Gb3JlZ3JvdW5kQ29sb3IgQ3lhbgogICAgICAgICAgICAgICAgdHJ5
>> "%TEC_B64%" echo(IHsKICAgICAgICAgICAgICAgICAgICAkZG5zVGVzdCA9IFJlc29sdmUtRG5zTmFtZSBtaWNyb3Nv
>> "%TEC_B64%" echo(ZnQuY29tIC1UeXBlIEEgLUVycm9yQWN0aW9uIFN0b3AKICAgICAgICAgICAgICAgICAgICBXcml0
>> "%TEC_B64%" echo(ZS1Ib3N0ICIgIG1pY3Jvc29mdC5jb206ICQoJGRuc1Rlc3QuSVBBZGRyZXNzKSIgLUZvcmVncm91
>> "%TEC_B64%" echo(bmRDb2xvciBHcmVlbgogICAgICAgICAgICAgICAgfSBjYXRjaCB7CiAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgV3JpdGUtSG9zdCAiICBtaWNyb3NvZnQuY29tOiBGQUxIQSBuYSByZXNvbHVjYW8gRE5TIiAt
>> "%TEC_B64%" echo(Rm9yZWdyb3VuZENvbG9yIFJlZAogICAgICAgICAgICAgICAgICAgICRmYWxoYXMgKz0gIkZhbGhh
>> "%TEC_B64%" echo(IG5hIHJlc29sdWNhbyBETlMiCiAgICAgICAgICAgICAgICB9CiAgICAgICAgICAgICAgICBXcml0
>> "%TEC_B64%" echo(ZS1Ib3N0ICItLS0gVGVzdGUgZGUgcG9ydGEgNDQzIC0tLSIgLUZvcmVncm91bmRDb2xvciBDeWFu
>> "%TEC_B64%" echo(CiAgICAgICAgICAgICAgICB0cnkgewogICAgICAgICAgICAgICAgICAgICRwb3J0NDQzID0gVGVz
>> "%TEC_B64%" echo(dC1OZXRDb25uZWN0aW9uIG1pY3Jvc29mdC5jb20gLVBvcnQgNDQzIC1JbmZvcm1hdGlvbkFjdGlv
>> "%TEC_B64%" echo(biBTaWxlbnRseUNvbnRpbnVlCiAgICAgICAgICAgICAgICAgICAgaWYgKCRwb3J0NDQzLlRjcFRl
>> "%TEC_B64%" echo(c3RTdWNjZWVkZWQpIHsKICAgICAgICAgICAgICAgICAgICAgICAgV3JpdGUtSG9zdCAiICBtaWNy
>> "%TEC_B64%" echo(b3NvZnQuY29tOjQ0MzogQUNFU1NJVkVMIiAtRm9yZWdyb3VuZENvbG9yIEdyZWVuCiAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgfSBlbHNlIHsKICAgICAgICAgICAgICAgICAgICAgICAgV3JpdGUtSG9zdCAi
>> "%TEC_B64%" echo(ICBtaWNyb3NvZnQuY29tOjQ0MzogQkxPUVVFQURPIG91IGluYWNlc3NpdmVsIiAtRm9yZWdyb3Vu
>> "%TEC_B64%" echo(ZENvbG9yIFJlZAogICAgICAgICAgICAgICAgICAgICAgICAkZmFsaGFzICs9ICJQb3J0YSA0NDMg
>> "%TEC_B64%" echo(YmxvcXVlYWRhIG91IGluYWNlc3NpdmVsIgogICAgICAgICAgICAgICAgICAgIH0KICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgIH0gY2F0Y2ggewogICAgICAgICAgICAgICAgICAgIFdyaXRlLUhvc3QgIiAgbWljcm9z
>> "%TEC_B64%" echo(b2Z0LmNvbTo0NDM6IEZBTEhBIGFvIHRlc3RhciIgLUZvcmVncm91bmRDb2xvciBZZWxsb3cKICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgIH0KICAgICAgICAgICAgICAgIFdyaXRlLUhvc3QgIi0tLSBTdGF0dXMgZ2F0
>> "%TEC_B64%" echo(ZXdheSBwYWRyYW8gLS0tIiAtRm9yZWdyb3VuZENvbG9yIEN5YW4KICAgICAgICAgICAgICAgICRn
>> "%TEC_B64%" echo(dyA9IEdldC1OZXRSb3V0ZSB8IFdoZXJlLU9iamVjdCB7ICRfLkRlc3RpbmF0aW9uUHJlZml4IC1l
>> "%TEC_B64%" echo(cSAiMC4wLjAuMC8wIiB9IHwgU2VsZWN0LU9iamVjdCAtRmlyc3QgMQogICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(aWYgKCRndykgewogICAgICAgICAgICAgICAgICAgIFdyaXRlLUhvc3QgIiAgR2F0ZXdheTogJCgk
>> "%TEC_B64%" echo(Z3cuTmV4dEhvcCkiIC1Gb3JlZ3JvdW5kQ29sb3IgV2hpdGUKICAgICAgICAgICAgICAgICAgICBp
>> "%TEC_B64%" echo(ZiAoVGVzdC1Db25uZWN0aW9uICRndy5OZXh0SG9wIC1Db3VudCAxIC1RdWlldCkgewogICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICBXcml0ZS1Ib3N0ICIgIEdhdGV3YXkgcmVzcG9uZGV1IGFvIHBpbmci
>> "%TEC_B64%" echo(IC1Gb3JlZ3JvdW5kQ29sb3IgR3JlZW4KICAgICAgICAgICAgICAgICAgICB9IGVsc2UgewogICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICBXcml0ZS1Ib3N0ICIgIEdhdGV3YXkgTkFPIHJlc3BvbmRldSBh
>> "%TEC_B64%" echo(byBwaW5nIiAtRm9yZWdyb3VuZENvbG9yIFllbGxvdwogICAgICAgICAgICAgICAgICAgIH0KICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgIH0gZWxzZSB7CiAgICAgICAgICAgICAgICAgICAgV3JpdGUtSG9zdCAiICBO
>> "%TEC_B64%" echo(ZW5odW0gZ2F0ZXdheSBwYWRyYW8gZW5jb250cmFkbyIgLUZvcmVncm91bmRDb2xvciBSZWQKICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAkZmFsaGFzICs9ICJTZW0gZ2F0ZXdheSBwYWRyYW8iCiAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICB9CiAgICAgICAgICAgICAgICBpZiAoJGZhbGhhcy5Db3VudCAtZ3QgMCkgewogICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgIFdyaXRlLUhvc3QgImBuUHJvYmxlbWFzIGRldGVjdGFkb3M6IiAtRm9y
>> "%TEC_B64%" echo(ZWdyb3VuZENvbG9yIFJlZAogICAgICAgICAgICAgICAgICAgICRmYWxoYXMgfCBGb3JFYWNoLU9i
>> "%TEC_B64%" echo(amVjdCB7IFdyaXRlLUhvc3QgIiAgLSAkXyIgLUZvcmVncm91bmRDb2xvciBXaGl0ZSB9CiAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICB9IGVsc2UgewogICAgICAgICAgICAgICAgICAgIFdyaXRlLUhvc3QgImBuTmVu
>> "%TEC_B64%" echo(aHVtIHByb2JsZW1hIGRlIHJlZGUgZGV0ZWN0YWRvLiIgLUZvcmVncm91bmRDb2xvciBHcmVlbgog
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgfQogICAgICAgICAgICAgICAgUGF1c2FyCiAgICAgICAgICAgIH0KICAg
>> "%TEC_B64%" echo(ICAgICAgICAgIjE2IiB7CiAgICAgICAgICAgICAgICBFc2NyZXZlci1JbmZvICJBZGFwdGFkb3Jl
>> "%TEC_B64%" echo(cyBkZSByZWRlIGRpc3Bvbml2ZWlzOiIKICAgICAgICAgICAgICAgICRhZGFwdGVycyA9IEdldC1O
>> "%TEC_B64%" echo(ZXRBZGFwdGVyIC1FcnJvckFjdGlvbiBTaWxlbnRseUNvbnRpbnVlIHwgV2hlcmUtT2JqZWN0IHsg
>> "%TEC_B64%" echo(JF8uU3RhdHVzIC1lcSAiVXAiIH0KICAgICAgICAgICAgICAgIGlmICgtbm90ICRhZGFwdGVycykg
>> "%TEC_B64%" echo(ewogICAgICAgICAgICAgICAgICAgIEVzY3JldmVyLUF2aXNvICJOZW5odW0gYWRhcHRhZG9yIGF0
>> "%TEC_B64%" echo(aXZvIGVuY29udHJhZG8uIgogICAgICAgICAgICAgICAgfSBlbHNlIHsKICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAkYWRhcHRlcnMgfCBGb3JFYWNoLU9iamVjdCB7IFdyaXRlLUhvc3QgIiAgJCgkXy5OYW1l
>> "%TEC_B64%" echo(KSAoJCgkXy5JbnRlcmZhY2VEZXNjcmlwdGlvbikpIiAtRm9yZWdyb3VuZENvbG9yIFdoaXRlIH0K
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICAkYWRhcHRlck5hbWUgPSBSZWFkLUhvc3QgIkRpZ2l0ZSBvIG5v
>> "%TEC_B64%" echo(bWUgZXhhdG8gZG8gYWRhcHRhZG9yIHBhcmEgcmVpbmljaWFyIgogICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(IGlmICgkYWRhcHRlck5hbWUpIHsKICAgICAgICAgICAgICAgICAgICAgICAgJHRhcmdldCA9IEdl
>> "%TEC_B64%" echo(dC1OZXRBZGFwdGVyIC1OYW1lICRhZGFwdGVyTmFtZSAtRXJyb3JBY3Rpb24gU2lsZW50bHlDb250
>> "%TEC_B64%" echo(aW51ZQogICAgICAgICAgICAgICAgICAgICAgICBpZiAoJHRhcmdldCkgewogICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgaWYgKENvbmZpcm1hci1BY2FvICJEZXNlamEgZGVzYWJpbGl0YXIgZSBy
>> "%TEC_B64%" echo(ZWFiaWxpdGFyIG8gYWRhcHRhZG9yICckYWRhcHRlck5hbWUnPyBBIHJlZGUgc2VyYSBpbnRlcnJv
>> "%TEC_B64%" echo(bXBpZGEgdGVtcG9yYXJpYW1lbnRlLiIpIHsKICAgICAgICAgICAgICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICBpZiAoLW5vdCAoVGVzdGFyLU1vZG9TaW11bGFjYW8gIlJlaW5pY2lhciBhZGFwdGFkb3IgJGFk
>> "%TEC_B64%" echo(YXB0ZXJOYW1lIikpIHsKICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgRGlzYWJs
>> "%TEC_B64%" echo(ZS1OZXRBZGFwdGVyIC1OYW1lICRhZGFwdGVyTmFtZSAtQ29uZmlybTokZmFsc2UgLUVycm9yQWN0
>> "%TEC_B64%" echo(aW9uIFN0b3AKICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgU3RhcnQtU2xlZXAg
>> "%TEC_B64%" echo(LVNlY29uZHMgMwogICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICBFbmFibGUtTmV0
>> "%TEC_B64%" echo(QWRhcHRlciAtTmFtZSAkYWRhcHRlck5hbWUgLUNvbmZpcm06JGZhbHNlIC1FcnJvckFjdGlvbiBT
>> "%TEC_B64%" echo(dG9wCiAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgIEVzY3JldmVyLVN1Y2Vzc28g
>> "%TEC_B64%" echo(IkFkYXB0YWRvciAnJGFkYXB0ZXJOYW1lJyByZWluaWNpYWRvLiIKICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICB9CiAgICAgICAgICAgICAgICAgICAgICAgICAgICB9CiAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgIH0gZWxzZSB7CiAgICAgICAgICAgICAgICAgICAgICAgICAgICBFc2NyZXZl
>> "%TEC_B64%" echo(ci1FcnJvICJBZGFwdGFkb3IgJyRhZGFwdGVyTmFtZScgbmFvIGVuY29udHJhZG8uIgogICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICB9CiAgICAgICAgICAgICAgICAgICAgfQogICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(fQogICAgICAgICAgICAgICAgUGF1c2FyCiAgICAgICAgICAgIH0KICAgICAgICAgICAgZGVmYXVs
>> "%TEC_B64%" echo(dCB7IEVzY3JldmVyLUF2aXNvICJPcGNhbyBpbnZhbGlkYS4iOyBQYXVzYXIgfQogICAgICAgIH0K
>> "%TEC_B64%" echo(ICAgIH0gd2hpbGUgKCRvcGNhbyAtbmUgIjAiKQp9CgojID09PT09PT09PT09PT09PT09PT09PT09
>> "%TEC_B64%" echo(PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PQojIE3Dk0RVTE8gOCAtIERJQUdO
>> "%TEC_B64%" echo(w5NTVElDTyBERSBESVNDTyBFIEFSTUFaRU5BTUVOVE8KIyA9PT09PT09PT09PT09PT09PT09PT09
>> "%TEC_B64%" echo(PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT0KCmZ1bmN0aW9uIE1lbnUtRGlz
>> "%TEC_B64%" echo(Y28gewogICAgZG8gewogICAgICAgIE1vc3RyYXItQ2FiZWNhbGhvCiAgICAgICAgV3JpdGUtSG9z
>> "%TEC_B64%" echo(dCAiPT09IDguIERJQUdOw5NTVElDTyBERSBESVNDTyBFIEFSTUFaRU5BTUVOVE8gPT09IiAtRm9y
>> "%TEC_B64%" echo(ZWdyb3VuZENvbG9yIFllbGxvdwogICAgICAgIFdyaXRlLUhvc3QgIiIKICAgICAgICBXcml0ZS1I
>> "%TEC_B64%" echo(b3N0ICIgMS4gRXhpYmlyIGRpc2NvcyBmaXNpY29zIGUgc2F1ZGUiCiAgICAgICAgV3JpdGUtSG9z
>> "%TEC_B64%" echo(dCAiIDIuIEV4aWJpciB2b2x1bWVzIGUgcGFydGnDp8O1ZXMiCiAgICAgICAgV3JpdGUtSG9zdCAi
>> "%TEC_B64%" echo(IDMuIEV4aWJpciBlc3Bhw6dvIGVtIGRpc2NvIgogICAgICAgIFdyaXRlLUhvc3QgIiA0LiBDSEtE
>> "%TEC_B64%" echo(U0sgc29tZW50ZSBsZWl0dXJhIgogICAgICAgIFdyaXRlLUhvc3QgIiA1LiBDSEtEU0sgY29tIGNv
>> "%TEC_B64%" echo(cnJlY2FvICgvZikiCiAgICAgICAgV3JpdGUtSG9zdCAiIDYuIENIS0RTSyBjb20gdmFycmVkdXJh
>> "%TEC_B64%" echo(IGRlIHNldG9yZXMgKC9yKSIKICAgICAgICBXcml0ZS1Ib3N0ICIgNy4gVmVyaWZpY2FyIGV2ZW50
>> "%TEC_B64%" echo(b3MgZGUgZGlzY28gbm8gRXZlbnQgVmlld2VyIgogICAgICAgIFdyaXRlLUhvc3QgIiA4LiBNb3N0
>> "%TEC_B64%" echo(cmFyIG1haW9yZXMgcGFzdGFzIgogICAgICAgIFdyaXRlLUhvc3QgIiA5LiBFeGliaXIgcGFydGlj
>> "%TEC_B64%" echo(b2VzIChHZXQtUGFydGl0aW9uKSIKICAgICAgICBXcml0ZS1Ib3N0ICIgMC4gVm9sdGFyIGFvIG1l
>> "%TEC_B64%" echo(bnUgcHJpbmNpcGFsIgogICAgICAgIFdyaXRlLUhvc3QgIiIKICAgICAgICAkb3BjYW8gPSBSZWFk
>> "%TEC_B64%" echo(LUhvc3QgIkVzY29saGEgdW1hIG9ww6fDo28iCiAgICAgICAgaWYgKCRudWxsIC1lcSAkb3BjYW8g
>> "%TEC_B64%" echo(LWFuZCBbQ29uc29sZV06OklzSW5wdXRSZWRpcmVjdGVkKSB7IGJyZWFrIH0KCiAgICAgICAgc3dp
>> "%TEC_B64%" echo(dGNoICgkb3BjYW8pIHsKICAgICAgICAgICAgIjEiIHsKICAgICAgICAgICAgICAgIHRyeSB7CiAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgR2V0LVBoeXNpY2FsRGlzayAtRXJyb3JBY3Rpb24gU3RvcCB8IEZv
>> "%TEC_B64%" echo(cm1hdC1UYWJsZSBGcmllbmRseU5hbWUsIEhlYWx0aFN0YXR1cywgT3BlcmF0aW9uYWxTdGF0dXMs
>> "%TEC_B64%" echo(IFNpemUgLUF1dG9TaXplCiAgICAgICAgICAgICAgICB9IGNhdGNoIHsKICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICBFc2NyZXZlci1BdmlzbyAiTmFvIGZvaSBwb3NzaXZlbCBvYnRlciBpbmZvcm1hY29lcyBk
>> "%TEC_B64%" echo(b3MgZGlzY29zIGZpc2ljb3MgKG1vZHVsbyBTdG9yYWdlIHBvZGUgbmFvIGVzdGFyIGRpc3Bvbml2
>> "%TEC_B64%" echo(ZWwpLiIKICAgICAgICAgICAgICAgICAgICBHZXQtRGlzayB8IEZvcm1hdC1UYWJsZSBOdW1iZXIs
>> "%TEC_B64%" echo(IEZyaWVuZGx5TmFtZSwgSGVhbHRoU3RhdHVzLCBPcGVyYXRpb25hbFN0YXR1cywgU2l6ZSAtQXV0
>> "%TEC_B64%" echo(b1NpemUKICAgICAgICAgICAgICAgIH0KICAgICAgICAgICAgICAgIFBhdXNhcgogICAgICAgICAg
>> "%TEC_B64%" echo(ICB9CiAgICAgICAgICAgICIyIiB7CiAgICAgICAgICAgICAgICB0cnkgewogICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgIEdldC1Wb2x1bWUgLUVycm9yQWN0aW9uIFN0b3AgfCBGb3JtYXQtVGFibGUgRHJpdmVM
>> "%TEC_B64%" echo(ZXR0ZXIsIEZpbGVTeXN0ZW0sIFNpemVSZW1haW5pbmcsIFNpemUgLUF1dG9TaXplCiAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICB9IGNhdGNoIHsKICAgICAgICAgICAgICAgICAgICBFc2NyZXZlci1BdmlzbyAiTmFv
>> "%TEC_B64%" echo(IGZvaSBwb3NzaXZlbCBvYnRlciB2b2x1bWVzIChtb2R1bG8gU3RvcmFnZSBwb2RlIG5hbyBlc3Rh
>> "%TEC_B64%" echo(ciBkaXNwb25pdmVsKS4iCiAgICAgICAgICAgICAgICAgICAgR2V0LVBTRHJpdmUgLVBTUHJvdmlk
>> "%TEC_B64%" echo(ZXIgRmlsZVN5c3RlbSB8IEZvcm1hdC1UYWJsZSBOYW1lLCBAe049IkxpdnJlKEdCKSI7RT17W21h
>> "%TEC_B64%" echo(dGhdOjpSb3VuZCgkXy5GcmVlLzFHQiwyKX19IC1BdXRvU2l6ZQogICAgICAgICAgICAgICAgfQog
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgUGF1c2FyCiAgICAgICAgICAgIH0KICAgICAgICAgICAgIjMiIHsKICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgIEdldC1QU0RyaXZlIC1QU1Byb3ZpZGVyIEZpbGVTeXN0ZW0gfCBGb3JtYXQt
>> "%TEC_B64%" echo(VGFibGUgTmFtZSwgQHtOPSJVc2FkbyhHQikiO0U9e1ttYXRoXTo6Um91bmQoJF8uVXNlZC8xR0Is
>> "%TEC_B64%" echo(Mil9fSwgQHtOPSJMaXZyZShHQikiO0U9e1ttYXRoXTo6Um91bmQoJF8uRnJlZS8xR0IsMil9fSwg
>> "%TEC_B64%" echo(QHtOPSJUb3RhbChHQikiO0U9e1ttYXRoXTo6Um91bmQoKCRfLlVzZWQrJF8uRnJlZSkvMUdCLDIp
>> "%TEC_B64%" echo(fX0gLUF1dG9TaXplCiAgICAgICAgICAgICAgICBQYXVzYXIKICAgICAgICAgICAgfQogICAgICAg
>> "%TEC_B64%" echo(ICAgICAiNCIgewogICAgICAgICAgICAgICAgaWYgKC1ub3QgKFRlc3QtUGF0aCAiQzpcIikpIHsK
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICBFc2NyZXZlci1FcnJvICJWb2x1bWUgQzogbmFvIGVuY29udHJh
>> "%TEC_B64%" echo(ZG8uIgogICAgICAgICAgICAgICAgfSBlbHNlIHsKICAgICAgICAgICAgICAgICAgICBjaGtkc2sg
>> "%TEC_B64%" echo(QzoKICAgICAgICAgICAgICAgIH0KICAgICAgICAgICAgICAgIFBhdXNhcgogICAgICAgICAgICB9
>> "%TEC_B64%" echo(CiAgICAgICAgICAgICI1IiB7CiAgICAgICAgICAgICAgICBpZiAoLW5vdCAoVGVzdC1QYXRoICJD
>> "%TEC_B64%" echo(OlwiKSkgewogICAgICAgICAgICAgICAgICAgIEVzY3JldmVyLUVycm8gIlZvbHVtZSBDOiBuYW8g
>> "%TEC_B64%" echo(ZW5jb250cmFkby4iCiAgICAgICAgICAgICAgICB9IGVsc2VpZiAoQ29uZmlybWFyLUFjYW9Dcml0
>> "%TEC_B64%" echo(aWNhICJEZXNlamEgZXhlY3V0YXIgQ0hLRFNLIEM6IC9mPyBJc3NvIHBvZGUgZXhpZ2lyIHJlaW5p
>> "%TEC_B64%" echo(Y2lhbGl6YWNhbyBlIHZlcmlmaWNhciBvIGRpc2NvIG5hIGluaWNpYWxpemFjYW8uIikgewogICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICRudWxsID0gRXhlY3V0YXItQ29tYW5kbyAtQ29tYW5kbyAiY2hrZHNr
>> "%TEC_B64%" echo(IEM6IC9mIiAtRGVzY3JpY2FvICJDSEtEU0sgQzogL2YiCiAgICAgICAgICAgICAgICAgICAgRXNj
>> "%TEC_B64%" echo(cmV2ZXItQXZpc28gIk8gQ0hLRFNLIHBvZGUgYWdlbmRhciBhIHZlcmlmaWNhY2FvIHBhcmEgYSBw
>> "%TEC_B64%" echo(cm94aW1hIHJlaW5pY2lhbGl6YWNhby4iCiAgICAgICAgICAgICAgICB9CiAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICBQYXVzYXIKICAgICAgICAgICAgfQogICAgICAgICAgICAiNiIgewogICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(aWYgKC1ub3QgKFRlc3QtUGF0aCAiQzpcIikpIHsKICAgICAgICAgICAgICAgICAgICBFc2NyZXZl
>> "%TEC_B64%" echo(ci1FcnJvICJWb2x1bWUgQzogbmFvIGVuY29udHJhZG8uIgogICAgICAgICAgICAgICAgfSBlbHNl
>> "%TEC_B64%" echo(aWYgKENvbmZpcm1hci1BY2FvQ3JpdGljYSAiRGVzZWphIGV4ZWN1dGFyIENIS0RTSyBDOiAvcj8g
>> "%TEC_B64%" echo(SXNzbyBpbmNsdWkgcmVjdXBlcmFjYW8gZGUgc2V0b3JlcyBkZWZlaXR1b3Nvcy4gUG9kZSBsZXZh
>> "%TEC_B64%" echo(ciBIT1JBUyBlIGV4aWdlIHJlaW5pY2lhbGl6YWNhby4gTkFPIGludGVycm9tcGEgbyBwcm9jZXNz
>> "%TEC_B64%" echo(by4iKSB7CiAgICAgICAgICAgICAgICAgICAgJG51bGwgPSBFeGVjdXRhci1Db21hbmRvIC1Db21h
>> "%TEC_B64%" echo(bmRvICJjaGtkc2sgQzogL3IiIC1EZXNjcmljYW8gIkNIS0RTSyBDOiAvciIKICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICBFc2NyZXZlci1BdmlzbyAiTyBDSEtEU0sgYWdlbmRhcmEgYSB2ZXJpZmljYWNhbyBw
>> "%TEC_B64%" echo(YXJhIGEgcHJveGltYSByZWluaWNpYWxpemFjYW8uIE5hbyBpbnRlcnJvbXBhLiIKICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgIH0KICAgICAgICAgICAgICAgIFBhdXNhcgogICAgICAgICAgICB9CiAgICAgICAgICAg
>> "%TEC_B64%" echo(ICI3IiB7CiAgICAgICAgICAgICAgICBFc2NyZXZlci1JbmZvICJCdXNjYW5kbyBldmVudG9zIGRl
>> "%TEC_B64%" echo(IGRpc2NvICh1bHRpbW9zIDEwIGVycm9zKS4uLiIKICAgICAgICAgICAgICAgIHRyeSB7CiAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgJGV2ZW50b3MgPSBHZXQtV2luRXZlbnQgLUZpbHRlckhhc2h0YWJsZSBA
>> "%TEC_B64%" echo(e0xvZ05hbWUgPSAiU3lzdGVtIjsgUHJvdmlkZXJOYW1lID0gIkRpc2siOyBMZXZlbCA9IDIgfSAt
>> "%TEC_B64%" echo(TWF4RXZlbnRzIDEwIC1FcnJvckFjdGlvbiBTaWxlbnRseUNvbnRpbnVlCiAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgaWYgKCRldmVudG9zKSB7CiAgICAgICAgICAgICAgICAgICAgICAgIGZvcmVhY2ggKCRl
>> "%TEC_B64%" echo(IGluICRldmVudG9zKSB7CiAgICAgICAgICAgICAgICAgICAgICAgICAgICAkbXNnRGlzY28gPSBp
>> "%TEC_B64%" echo(ZiAoJGUuTWVzc2FnZSkgeyAkZS5NZXNzYWdlLlN1YnN0cmluZygwLCBbTWF0aF06Ok1pbigyMDAs
>> "%TEC_B64%" echo(ICRlLk1lc3NhZ2UuTGVuZ3RoKSkgfSBlbHNlIHsgIihzZW0gbWVuc2FnZW0pIiB9CiAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICBXcml0ZS1Ib3N0ICIkKCRlLlRpbWVDcmVhdGVkKSAtICQoJGUu
>> "%TEC_B64%" echo(SWQpIC0gJG1zZ0Rpc2NvIiAtRm9yZWdyb3VuZENvbG9yIFdoaXRlCiAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgIH0KICAgICAgICAgICAgICAgICAgICB9IGVsc2UgewogICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICBFc2NyZXZlci1JbmZvICJOZW5odW0gZXJybyBkZSBkaXNjbyBlbmNvbnRyYWRvIG5vcyBs
>> "%TEC_B64%" echo(b2dzLiIKICAgICAgICAgICAgICAgICAgICB9CiAgICAgICAgICAgICAgICB9IGNhdGNoIHsKICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICBFc2NyZXZlci1BdmlzbyAiTmFvIGZvaSBwb3NzaXZlbCBjb25zdWx0
>> "%TEC_B64%" echo(YXIgZXZlbnRvcyBkZSBkaXNjby4iCiAgICAgICAgICAgICAgICB9CiAgICAgICAgICAgICAgICBQ
>> "%TEC_B64%" echo(YXVzYXIKICAgICAgICAgICAgfQogICAgICAgICAgICAiOCIgewogICAgICAgICAgICAgICAgV3Jp
>> "%TEC_B64%" echo(dGUtSG9zdCAiTWFpb3JlcyBwYXN0YXMgZW0gQzpcVXNlcnMgKG5pdmVsIDEpOiIgLUZvcmVncm91
>> "%TEC_B64%" echo(bmRDb2xvciBZZWxsb3cKICAgICAgICAgICAgICAgIHRyeSB7CiAgICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(R2V0LUNoaWxkSXRlbSAiQzpcVXNlcnMiIC1EaXJlY3RvcnkgLUVycm9yQWN0aW9uIFN0b3AgfCBG
>> "%TEC_B64%" echo(b3JFYWNoLU9iamVjdCB7CiAgICAgICAgICAgICAgICAgICAgICAgICR0YW1hbmhvID0gKEdldC1D
>> "%TEC_B64%" echo(aGlsZEl0ZW0gJF8uRnVsbE5hbWUgLVJlY3Vyc2UgLUZpbGUgLUVycm9yQWN0aW9uIFNpbGVudGx5
>> "%TEC_B64%" echo(Q29udGludWUgfCBNZWFzdXJlLU9iamVjdCAtUHJvcGVydHkgTGVuZ3RoIC1TdW0pLlN1bQogICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICBpZiAoJHRhbWFuaG8gLWd0IDApIHsKICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICR0YW1hbmhvR0IgPSBbbWF0aF06OlJvdW5kKCR0YW1hbmhvIC8gMUdCLCAy
>> "%TEC_B64%" echo(KQogICAgICAgICAgICAgICAgICAgICAgICAgICAgV3JpdGUtSG9zdCAiICAkKCRfLk5hbWUpIDog
>> "%TEC_B64%" echo(JHRhbWFuaG9HQiBHQiIgLUZvcmVncm91bmRDb2xvciBXaGl0ZQogICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICB9CiAgICAgICAgICAgICAgICAgICAgfQogICAgICAgICAgICAgICAgfSBjYXRjaCB7CiAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgRXNjcmV2ZXItQXZpc28gIk5hbyBmb2kgcG9zc2l2ZWwgY2FsY3Vs
>> "%TEC_B64%" echo(YXIgdGFtYW5ob3MgZW0gQzpcVXNlcnMgKGFjZXNzbyBuZWdhZG8gYSBhbGd1bWFzIHBhc3Rhcyku
>> "%TEC_B64%" echo(IgogICAgICAgICAgICAgICAgfQogICAgICAgICAgICAgICAgUGF1c2FyCiAgICAgICAgICAgIH0K
>> "%TEC_B64%" echo(ICAgICAgICAgICAgIjkiIHsKICAgICAgICAgICAgICAgIHRyeSB7CiAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgR2V0LVBhcnRpdGlvbiAtRXJyb3JBY3Rpb24gU3RvcCB8IEZvcm1hdC1UYWJsZSBEaXNrTnVt
>> "%TEC_B64%" echo(YmVyLCBEcml2ZUxldHRlciwgUGFydGl0aW9uTnVtYmVyLCBTaXplLCBPZmZzZXQsIFR5cGUgLUF1
>> "%TEC_B64%" echo(dG9TaXplCiAgICAgICAgICAgICAgICB9IGNhdGNoIHsKICAgICAgICAgICAgICAgICAgICBFc2Ny
>> "%TEC_B64%" echo(ZXZlci1BdmlzbyAiR2V0LVBhcnRpdGlvbiBuYW8gZGlzcG9uaXZlbC4gRXhpYmluZG8gaW5mb3Jt
>> "%TEC_B64%" echo(YWNvZXMgYWx0ZXJuYXRpdmFzLi4uIgogICAgICAgICAgICAgICAgICAgIEdldC1EaXNrIHwgRm9y
>> "%TEC_B64%" echo(bWF0LVRhYmxlIE51bWJlciwgRnJpZW5kbHlOYW1lLCBQYXJ0aXRpb25TdHlsZSwgT3BlcmF0aW9u
>> "%TEC_B64%" echo(YWxTdGF0dXMsIFNpemUgLUF1dG9TaXplCiAgICAgICAgICAgICAgICB9CiAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICBQYXVzYXIKICAgICAgICAgICAgfQogICAgICAgICAgICBkZWZhdWx0IHsgRXNjcmV2ZXItQXZp
>> "%TEC_B64%" echo(c28gIk9wY2FvIGludmFsaWRhLiI7IFBhdXNhciB9CiAgICAgICAgfQogICAgfSB3aGlsZSAoJG9w
>> "%TEC_B64%" echo(Y2FvIC1uZSAiMCIpCn0KCiMgPT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09
>> "%TEC_B64%" echo(PT09PT09PT09PT09PT09PT09PT09CiMgTcOTRFVMTyA5IC0gRElBR07Dk1NUSUNPIERFIE1FTcOT
>> "%TEC_B64%" echo(UklBLCBDUFUgRSBQUk9DRVNTT1MKIyA9PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09
>> "%TEC_B64%" echo(PT09PT09PT09PT09PT09PT09PT09PT09PT0KCmZ1bmN0aW9uIE1lbnUtTWVtb3JpYUNwdSB7CiAg
>> "%TEC_B64%" echo(ICBkbyB7CiAgICAgICAgTW9zdHJhci1DYWJlY2FsaG8KICAgICAgICBXcml0ZS1Ib3N0ICI9PT0g
>> "%TEC_B64%" echo(OS4gRElBR07Dk1NUSUNPIERFIE1FTcOTUklBLCBDUFUgRSBQUk9DRVNTT1MgPT09IiAtRm9yZWdy
>> "%TEC_B64%" echo(b3VuZENvbG9yIFllbGxvdwogICAgICAgIFdyaXRlLUhvc3QgIiIKICAgICAgICBXcml0ZS1Ib3N0
>> "%TEC_B64%" echo(ICIgMS4gTW9zdHJhciBpbmZvcm1hY29lcyBkbyBzaXN0ZW1hIChDUFUsIFJBTSwgdXB0aW1lKSIK
>> "%TEC_B64%" echo(ICAgICAgICBXcml0ZS1Ib3N0ICIgMi4gUHJvY2Vzc29zIG9yZGVuYWRvcyBwb3IgdXNvIGRlIENQ
>> "%TEC_B64%" echo(VSIKICAgICAgICBXcml0ZS1Ib3N0ICIgMy4gUHJvY2Vzc29zIG9yZGVuYWRvcyBwb3IgdXNvIGRl
>> "%TEC_B64%" echo(IG1lbW9yaWEiCiAgICAgICAgV3JpdGUtSG9zdCAiIDQuIEFicmlyIEdlcmVuY2lhZG9yIGRlIFRh
>> "%TEC_B64%" echo(cmVmYXMiCiAgICAgICAgV3JpdGUtSG9zdCAiIDUuIEFicmlyIERpYWdub3N0aWNvIGRlIE1lbW9y
>> "%TEC_B64%" echo(aWEgKG1kc2NoZWQpIgogICAgICAgIFdyaXRlLUhvc3QgIiA2LiBWZXJpZmljYXIgZXZlbnRvcyBk
>> "%TEC_B64%" echo(ZSB0cmF2YW1lbnRvL2Rlc2xpZ2FtZW50byIKICAgICAgICBXcml0ZS1Ib3N0ICIgMC4gVm9sdGFy
>> "%TEC_B64%" echo(IGFvIG1lbnUgcHJpbmNpcGFsIgogICAgICAgIFdyaXRlLUhvc3QgIiIKICAgICAgICAkb3BjYW8g
>> "%TEC_B64%" echo(PSBSZWFkLUhvc3QgIkVzY29saGEgdW1hIG9ww6fDo28iCiAgICAgICAgaWYgKCRudWxsIC1lcSAk
>> "%TEC_B64%" echo(b3BjYW8gLWFuZCBbQ29uc29sZV06OklzSW5wdXRSZWRpcmVjdGVkKSB7IGJyZWFrIH0KCiAgICAg
>> "%TEC_B64%" echo(ICAgc3dpdGNoICgkb3BjYW8pIHsKICAgICAgICAgICAgIjEiIHsKICAgICAgICAgICAgICAgICRj
>> "%TEC_B64%" echo(cHUgPSBHZXQtQ2ltSW5zdGFuY2UgLUNsYXNzTmFtZSBXaW4zMl9Qcm9jZXNzb3IgLUVycm9yQWN0
>> "%TEC_B64%" echo(aW9uIFN0b3AKICAgICAgICAgICAgICAgICRtZW0gPSBHZXQtQ2ltSW5zdGFuY2UgLUNsYXNzTmFt
>> "%TEC_B64%" echo(ZSBXaW4zMl9Db21wdXRlclN5c3RlbSAtRXJyb3JBY3Rpb24gU3RvcAogICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(JHVwdGltZSA9IChHZXQtRGF0ZSkgLSAoR2V0LUNpbUluc3RhbmNlIC1DbGFzc05hbWUgV2luMzJf
>> "%TEC_B64%" echo(T3BlcmF0aW5nU3lzdGVtKS5MYXN0Qm9vdFVwVGltZQogICAgICAgICAgICAgICAgJGNwdUxvYWRS
>> "%TEC_B64%" echo(YXcgPSAoR2V0LUNpbUluc3RhbmNlIC1DbGFzc05hbWUgV2luMzJfUHJvY2Vzc29yIC1FcnJvckFj
>> "%TEC_B64%" echo(dGlvbiBTaWxlbnRseUNvbnRpbnVlIHwgTWVhc3VyZS1PYmplY3QgLVByb3BlcnR5IExvYWRQZXJj
>> "%TEC_B64%" echo(ZW50YWdlIC1BdmVyYWdlKS5BdmVyYWdlCiAgICAgICAgICAgICAgICAkY3B1TG9hZCA9IGlmICgk
>> "%TEC_B64%" echo(Y3B1TG9hZFJhdykgeyAkY3B1TG9hZFJhdyB9IGVsc2UgeyAwIH0KICAgICAgICAgICAgICAgICRt
>> "%TEC_B64%" echo(ZW1Ub3RhbCA9ICRtZW0uVG90YWxQaHlzaWNhbE1lbW9yeQogICAgICAgICAgICAgICAgJG1lbUxp
>> "%TEC_B64%" echo(dnJlUmF3ID0gKEdldC1DaW1JbnN0YW5jZSAtQ2xhc3NOYW1lIFdpbjMyX09wZXJhdGluZ1N5c3Rl
>> "%TEC_B64%" echo(bSAtRXJyb3JBY3Rpb24gU2lsZW50bHlDb250aW51ZSkuRnJlZVBoeXNpY2FsTWVtb3J5CiAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAkbWVtTGl2cmUgPSBpZiAoJG1lbUxpdnJlUmF3KSB7ICRtZW1MaXZyZVJhdyB9
>> "%TEC_B64%" echo(IGVsc2UgeyAwIH0KICAgICAgICAgICAgICAgICRtZW1Vc2FkYUdCID0gaWYgKCRtZW1Ub3RhbCAt
>> "%TEC_B64%" echo(Z3QgMCkgeyBbbWF0aF06OlJvdW5kKCgkbWVtVG90YWwgLSAoJG1lbUxpdnJlICogMUtCKSkgLyAx
>> "%TEC_B64%" echo(R0IsIDIpIH0gZWxzZSB7IDAgfQogICAgICAgICAgICAgICAgJG1lbVRvdGFsR0IgPSBbbWF0aF06
>> "%TEC_B64%" echo(OlJvdW5kKCRtZW1Ub3RhbCAvIDFHQiwgMikKICAgICAgICAgICAgICAgICRtZW1QY3QgPSBpZiAo
>> "%TEC_B64%" echo(JG1lbVRvdGFsIC1ndCAwIC1hbmQgJG1lbUxpdnJlIC1nZSAwKSB7IFttYXRoXTo6Um91bmQoKCgk
>> "%TEC_B64%" echo(bWVtVG90YWwgLSAoJG1lbUxpdnJlICogMUtCKSkgLyAkbWVtVG90YWwpICogMTAwLCAxKSB9IGVs
>> "%TEC_B64%" echo(c2UgeyAwIH0KICAgICAgICAgICAgICAgIFdyaXRlLUhvc3QgIlByb2Nlc3NhZG9yICAgOiAkKCRj
>> "%TEC_B64%" echo(cHUuTmFtZSkiIC1Gb3JlZ3JvdW5kQ29sb3IgV2hpdGUKICAgICAgICAgICAgICAgIFdyaXRlLUhv
>> "%TEC_B64%" echo(c3QgIk51Y2xlb3MgICAgICAgOiAkKCRjcHUuTnVtYmVyT2ZDb3JlcykiIC1Gb3JlZ3JvdW5kQ29s
>> "%TEC_B64%" echo(b3IgV2hpdGUKICAgICAgICAgICAgICAgIFdyaXRlLUhvc3QgIkNQVSBlbSB1c28gICAgOiAkY3B1
>> "%TEC_B64%" echo(TG9hZCUiIC1Gb3JlZ3JvdW5kQ29sb3IgV2hpdGUKICAgICAgICAgICAgICAgIFdyaXRlLUhvc3Qg
>> "%TEC_B64%" echo(IlJBTSB0b3RhbCAgICAgOiAkbWVtVG90YWxHQiBHQiIgLUZvcmVncm91bmRDb2xvciBXaGl0ZQog
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgV3JpdGUtSG9zdCAiUkFNIGVtIHVzbyAgICA6ICRtZW1Vc2FkYUdCIEdC
>> "%TEC_B64%" echo(ICgkbWVtUGN0JSkiIC1Gb3JlZ3JvdW5kQ29sb3IgV2hpdGUKICAgICAgICAgICAgICAgIFdyaXRl
>> "%TEC_B64%" echo(LUhvc3QgIlVwdGltZSAgICAgICAgOiAkKCR1cHRpbWUuRGF5cykgZGlhcyAkKCR1cHRpbWUuSG91
>> "%TEC_B64%" echo(cnMpIGhvcmFzICQoJHVwdGltZS5NaW51dGVzKSBtaW51dG9zIiAtRm9yZWdyb3VuZENvbG9yIFdo
>> "%TEC_B64%" echo(aXRlCiAgICAgICAgICAgICAgICBQYXVzYXIKICAgICAgICAgICAgfQogICAgICAgICAgICAiMiIg
>> "%TEC_B64%" echo(ewogICAgICAgICAgICAgICAgR2V0LVByb2Nlc3MgfCBTb3J0LU9iamVjdCBDUFUgLURlc2NlbmRp
>> "%TEC_B64%" echo(bmcgfCBTZWxlY3QtT2JqZWN0IC1GaXJzdCAyMCB8IEZvcm1hdC1UYWJsZSBOYW1lLCBDUFUsIFdv
>> "%TEC_B64%" echo(cmtpbmdTZXQsIElkIC1BdXRvU2l6ZQogICAgICAgICAgICAgICAgUGF1c2FyCiAgICAgICAgICAg
>> "%TEC_B64%" echo(IH0KICAgICAgICAgICAgIjMiIHsKICAgICAgICAgICAgICAgIEdldC1Qcm9jZXNzIHwgU29ydC1P
>> "%TEC_B64%" echo(YmplY3QgV29ya2luZ1NldCAtRGVzY2VuZGluZyB8IFNlbGVjdC1PYmplY3QgLUZpcnN0IDIwIHwg
>> "%TEC_B64%" echo(Rm9ybWF0LVRhYmxlIE5hbWUsIFdvcmtpbmdTZXQsIENQVSwgSWQgLUF1dG9TaXplCiAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICBQYXVzYXIKICAgICAgICAgICAgfQogICAgICAgICAgICAiNCIgewogICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgU3RhcnQtUHJvY2VzcyB0YXNrbWdyCiAgICAgICAgICAgICAgICBQYXVzYXIKICAgICAg
>> "%TEC_B64%" echo(ICAgICAgfQogICAgICAgICAgICAiNSIgewogICAgICAgICAgICAgICAgRXNjcmV2ZXItQXZpc28g
>> "%TEC_B64%" echo(Ik8gRGlhZ25vc3RpY28gZGUgTWVtb3JpYSBkbyBXaW5kb3dzIHNlcmEgYWJlcnRvLiBPIGNvbXB1
>> "%TEC_B64%" echo(dGFkb3IgcmVpbmljaWFyYSBwYXJhIHJlYWxpemFyIG8gdGVzdGUuIgogICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(aWYgKENvbmZpcm1hci1BY2FvICJEZXNlamEgYWJyaXIgbyBEaWFnbm9zdGljbyBkZSBNZW1vcmlh
>> "%TEC_B64%" echo(PyIpIHsKICAgICAgICAgICAgICAgICAgICBTdGFydC1Qcm9jZXNzIG1kc2NoZWQuZXhlCiAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICB9CiAgICAgICAgICAgICAgICBQYXVzYXIKICAgICAgICAgICAgfQogICAgICAg
>> "%TEC_B64%" echo(ICAgICAiNiIgewogICAgICAgICAgICAgICAgRXNjcmV2ZXItSW5mbyAiQnVzY2FuZG8gZXZlbnRv
>> "%TEC_B64%" echo(cyBjcml0aWNvcyAodHJhdmFtZW50b3MvZGVzbGlnYW1lbnRvcykuLi4iCiAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICB0cnkgewogICAgICAgICAgICAgICAgICAgICRldmVudG9zID0gR2V0LVdpbkV2ZW50IC1GaWx0
>> "%TEC_B64%" echo(ZXJIYXNodGFibGUgQHtMb2dOYW1lID0gIlN5c3RlbSI7IExldmVsID0gMSB9IC1NYXhFdmVudHMg
>> "%TEC_B64%" echo(MTUgLUVycm9yQWN0aW9uIFNpbGVudGx5Q29udGludWUKICAgICAgICAgICAgICAgICAgICBpZiAo
>> "%TEC_B64%" echo(JGV2ZW50b3MpIHsKICAgICAgICAgICAgICAgICAgICAgICAgZm9yZWFjaCAoJGUgaW4gJGV2ZW50
>> "%TEC_B64%" echo(b3MpIHsKICAgICAgICAgICAgICAgICAgICAgICAgICAgIFdyaXRlLUhvc3QgIiQoJGUuVGltZUNy
>> "%TEC_B64%" echo(ZWF0ZWQpIC0gSUQgJCgkZS5JZCkgLSAkKCRlLlByb3ZpZGVyTmFtZSkiIC1Gb3JlZ3JvdW5kQ29s
>> "%TEC_B64%" echo(b3IgV2hpdGUKICAgICAgICAgICAgICAgICAgICAgICAgfQogICAgICAgICAgICAgICAgICAgIH0g
>> "%TEC_B64%" echo(ZWxzZSB7CiAgICAgICAgICAgICAgICAgICAgICAgIEVzY3JldmVyLUluZm8gIk5lbmh1bSBldmVu
>> "%TEC_B64%" echo(dG8gY3JpdGljbyByZWNlbnRlIGVuY29udHJhZG8uIgogICAgICAgICAgICAgICAgICAgIH0KICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgIH0gY2F0Y2ggewogICAgICAgICAgICAgICAgICAgIEVzY3JldmVyLUF2aXNv
>> "%TEC_B64%" echo(ICJOYW8gZm9pIHBvc3NpdmVsIGNvbnN1bHRhciBldmVudG9zIGNyaXRpY29zLiIKICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgIH0KICAgICAgICAgICAgICAgIFBhdXNhcgogICAgICAgICAgICB9CiAgICAgICAgICAg
>> "%TEC_B64%" echo(IGRlZmF1bHQgeyBFc2NyZXZlci1BdmlzbyAiT3BjYW8gaW52YWxpZGEuIjsgUGF1c2FyIH0KICAg
>> "%TEC_B64%" echo(ICAgICB9CiAgICB9IHdoaWxlICgkb3BjYW8gLW5lICIwIikKfQoKIyA9PT09PT09PT09PT09PT09
>> "%TEC_B64%" echo(PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT0KIyBNw5NEVUxPIDEw
>> "%TEC_B64%" echo(IC0gTE9HUyBFIEVWRU5UT1MgRE8gU0lTVEVNQQojID09PT09PT09PT09PT09PT09PT09PT09PT09
>> "%TEC_B64%" echo(PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PQoKZnVuY3Rpb24gTWVudS1Mb2dzRXZl
>> "%TEC_B64%" echo(bnRvcyB7CiAgICBkbyB7CiAgICAgICAgTW9zdHJhci1DYWJlY2FsaG8KICAgICAgICBXcml0ZS1I
>> "%TEC_B64%" echo(b3N0ICI9PT0gMTAuIExPR1MgRSBFVkVOVE9TIERPIFNJU1RFTUEgPT09IiAtRm9yZWdyb3VuZENv
>> "%TEC_B64%" echo(bG9yIFllbGxvdwogICAgICAgIFdyaXRlLUhvc3QgIiIKICAgICAgICBXcml0ZS1Ib3N0ICIgMS4g
>> "%TEC_B64%" echo(RXJyb3MgcmVjZW50ZXMgZG8gbG9nIFNpc3RlbWEiCiAgICAgICAgV3JpdGUtSG9zdCAiIDIuIEVy
>> "%TEC_B64%" echo(cm9zIHJlY2VudGVzIGRvIGxvZyBBcGxpY2F0aXZvIgogICAgICAgIFdyaXRlLUhvc3QgIiAzLiBF
>> "%TEC_B64%" echo(dmVudG9zIGNyaXRpY29zIHJlY2VudGVzIgogICAgICAgIFdyaXRlLUhvc3QgIiA0LiBFdmVudG9z
>> "%TEC_B64%" echo(IGRlIFdpbmRvd3MgVXBkYXRlIgogICAgICAgIFdyaXRlLUhvc3QgIiA1LiBFdmVudG9zIGRlIGRp
>> "%TEC_B64%" echo(c2NvIgogICAgICAgIFdyaXRlLUhvc3QgIiA2LiBFdmVudG9zIGRlIGRyaXZlciIKICAgICAgICBX
>> "%TEC_B64%" echo(cml0ZS1Ib3N0ICIgNy4gRXZlbnRvcyBkZSBpbmljaWFsaXphY2FvL2Rlc2xpZ2FtZW50byIKICAg
>> "%TEC_B64%" echo(ICAgICBXcml0ZS1Ib3N0ICIgOC4gRmlsdHJhciBwb3IgSUQgZGUgZXZlbnRvIgogICAgICAgIFdy
>> "%TEC_B64%" echo(aXRlLUhvc3QgIiA5LiBFeHBvcnRhciBldmVudG9zIHBhcmEgVFhUIgogICAgICAgIFdyaXRlLUhv
>> "%TEC_B64%" echo(c3QgIjEwLiBFeHBvcnRhciBldmVudG9zIHBhcmEgQ1NWIgogICAgICAgIFdyaXRlLUhvc3QgIjEx
>> "%TEC_B64%" echo(LiBBYnJpciBWaXN1YWxpemFkb3IgZGUgRXZlbnRvcyIKICAgICAgICBXcml0ZS1Ib3N0ICIxMi4g
>> "%TEC_B64%" echo(Q29sZXRhciBsb2dzIHByaW5jaXBhaXMgZW0gYXJxdWl2byBaSVAiCiAgICAgICAgV3JpdGUtSG9z
>> "%TEC_B64%" echo(dCAiIDAuIFZvbHRhciBhbyBtZW51IHByaW5jaXBhbCIKICAgICAgICBXcml0ZS1Ib3N0ICIiCiAg
>> "%TEC_B64%" echo(ICAgICAgJG9wY2FvID0gUmVhZC1Ib3N0ICJFc2NvbGhhIHVtYSBvcMOnw6NvIgogICAgICAgIGlm
>> "%TEC_B64%" echo(ICgkbnVsbCAtZXEgJG9wY2FvIC1hbmQgW0NvbnNvbGVdOjpJc0lucHV0UmVkaXJlY3RlZCkgeyBi
>> "%TEC_B64%" echo(cmVhayB9CgogICAgICAgIHN3aXRjaCAoJG9wY2FvKSB7CiAgICAgICAgICAgICIxIiB7CiAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICB0cnkgewogICAgICAgICAgICAgICAgICAgICRldmVudG9zID0gR2V0LVdpbkV2
>> "%TEC_B64%" echo(ZW50IC1GaWx0ZXJIYXNodGFibGUgQHtMb2dOYW1lID0gIlN5c3RlbSI7IExldmVsID0gMiB9IC1N
>> "%TEC_B64%" echo(YXhFdmVudHMgMjAgLUVycm9yQWN0aW9uIFNpbGVudGx5Q29udGludWUKICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICBpZiAoJGV2ZW50b3MpIHsKICAgICAgICAgICAgICAgICAgICAgICAgZm9yZWFjaCAoJGUg
>> "%TEC_B64%" echo(aW4gJGV2ZW50b3MpIHsKICAgICAgICAgICAgICAgICAgICAgICAgICAgIFdyaXRlLUhvc3QgIiQo
>> "%TEC_B64%" echo(JGUuVGltZUNyZWF0ZWQpIC0gSUQgJCgkZS5JZCkgLSAkKCRlLlByb3ZpZGVyTmFtZSkiIC1Gb3Jl
>> "%TEC_B64%" echo(Z3JvdW5kQ29sb3IgV2hpdGUKICAgICAgICAgICAgICAgICAgICAgICAgfQogICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgIH0gZWxzZSB7CiAgICAgICAgICAgICAgICAgICAgICAgIEVzY3JldmVyLUluZm8gIk5l
>> "%TEC_B64%" echo(bmh1bSBlcnJvIG5vIGxvZyBTaXN0ZW1hLiIKICAgICAgICAgICAgICAgICAgICB9CiAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICB9IGNhdGNoIHsgRXNjcmV2ZXItQXZpc28gIkVycm8gYW8gY29uc3VsdGFyIGV2ZW50
>> "%TEC_B64%" echo(b3MuIiB9CiAgICAgICAgICAgICAgICBQYXVzYXIKICAgICAgICAgICAgfQogICAgICAgICAgICAi
>> "%TEC_B64%" echo(MiIgewogICAgICAgICAgICAgICAgdHJ5IHsKICAgICAgICAgICAgICAgICAgICAkZXZlbnRvcyA9
>> "%TEC_B64%" echo(IEdldC1XaW5FdmVudCAtRmlsdGVySGFzaHRhYmxlIEB7TG9nTmFtZSA9ICJBcHBsaWNhdGlvbiI7
>> "%TEC_B64%" echo(IExldmVsID0gMiB9IC1NYXhFdmVudHMgMjAgLUVycm9yQWN0aW9uIFNpbGVudGx5Q29udGludWUK
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICBpZiAoJGV2ZW50b3MpIHsKICAgICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgZm9yZWFjaCAoJGUgaW4gJGV2ZW50b3MpIHsKICAgICAgICAgICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(IFdyaXRlLUhvc3QgIiQoJGUuVGltZUNyZWF0ZWQpIC0gSUQgJCgkZS5JZCkgLSAkKCRlLlByb3Zp
>> "%TEC_B64%" echo(ZGVyTmFtZSkiIC1Gb3JlZ3JvdW5kQ29sb3IgV2hpdGUKICAgICAgICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(fQogICAgICAgICAgICAgICAgICAgIH0gZWxzZSB7CiAgICAgICAgICAgICAgICAgICAgICAgIEVz
>> "%TEC_B64%" echo(Y3JldmVyLUluZm8gIk5lbmh1bSBlcnJvIG5vIGxvZyBBcGxpY2F0aXZvLiIKICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICB9CiAgICAgICAgICAgICAgICB9IGNhdGNoIHsgRXNjcmV2ZXItQXZpc28gIkVycm8g
>> "%TEC_B64%" echo(YW8gY29uc3VsdGFyIGV2ZW50b3MuIiB9CiAgICAgICAgICAgICAgICBQYXVzYXIKICAgICAgICAg
>> "%TEC_B64%" echo(ICAgfQogICAgICAgICAgICAiMyIgewogICAgICAgICAgICAgICAgdHJ5IHsKICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAkZXZlbnRvcyA9IEdldC1XaW5FdmVudCAtRmlsdGVySGFzaHRhYmxlIEB7TG9nTmFt
>> "%TEC_B64%" echo(ZSA9ICJTeXN0ZW0iOyBMZXZlbCA9IDEgfSAtTWF4RXZlbnRzIDIwIC1FcnJvckFjdGlvbiBTaWxl
>> "%TEC_B64%" echo(bnRseUNvbnRpbnVlCiAgICAgICAgICAgICAgICAgICAgaWYgKCRldmVudG9zKSB7CiAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgIGZvcmVhY2ggKCRlIGluICRldmVudG9zKSB7CiAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICBXcml0ZS1Ib3N0ICIkKCRlLlRpbWVDcmVhdGVkKSAtIElEICQoJGUuSWQp
>> "%TEC_B64%" echo(IC0gJCgkZS5Qcm92aWRlck5hbWUpIiAtRm9yZWdyb3VuZENvbG9yIFdoaXRlCiAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgIH0KICAgICAgICAgICAgICAgICAgICB9IGVsc2UgewogICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICBFc2NyZXZlci1JbmZvICJOZW5odW0gZXZlbnRvIGNyaXRpY28gbm8gbG9nIFNp
>> "%TEC_B64%" echo(c3RlbWEuIgogICAgICAgICAgICAgICAgICAgIH0KICAgICAgICAgICAgICAgIH0gY2F0Y2ggeyBF
>> "%TEC_B64%" echo(c2NyZXZlci1BdmlzbyAiRXJybyBhbyBjb25zdWx0YXIgZXZlbnRvcy4iIH0KICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgIFBhdXNhcgogICAgICAgICAgICB9CiAgICAgICAgICAgICI0IiB7CiAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICB0cnkgewogICAgICAgICAgICAgICAgICAgICRldmVudG9zID0gR2V0LVdpbkV2ZW50IC1GaWx0
>> "%TEC_B64%" echo(ZXJIYXNodGFibGUgQHtMb2dOYW1lID0gIlN5c3RlbSI7IFByb3ZpZGVyTmFtZSA9ICJNaWNyb3Nv
>> "%TEC_B64%" echo(ZnQtV2luZG93cy1XaW5kb3dzVXBkYXRlQ2xpZW50In0gLU1heEV2ZW50cyAxNSAtRXJyb3JBY3Rp
>> "%TEC_B64%" echo(b24gU2lsZW50bHlDb250aW51ZQogICAgICAgICAgICAgICAgICAgIGlmICgkZXZlbnRvcykgewog
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICAgICBmb3JlYWNoICgkZSBpbiAkZXZlbnRvcykgewogICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICAgV3JpdGUtSG9zdCAiJCgkZS5UaW1lQ3JlYXRlZCkgLSBOaXZl
>> "%TEC_B64%" echo(bCAkKCRlLkxldmVsRGlzcGxheU5hbWUpIC0gJCgkZS5JZCkiIC1Gb3JlZ3JvdW5kQ29sb3IgV2hp
>> "%TEC_B64%" echo(dGUKICAgICAgICAgICAgICAgICAgICAgICAgfQogICAgICAgICAgICAgICAgICAgIH0gZWxzZSB7
>> "%TEC_B64%" echo(CiAgICAgICAgICAgICAgICAgICAgICAgIEVzY3JldmVyLUluZm8gIk5lbmh1bSBldmVudG8gZGUg
>> "%TEC_B64%" echo(V2luZG93cyBVcGRhdGUgZW5jb250cmFkby4iCiAgICAgICAgICAgICAgICAgICAgfQogICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgfSBjYXRjaCB7IEVzY3JldmVyLUF2aXNvICJFcnJvIGFvIGNvbnN1bHRhciBldmVu
>> "%TEC_B64%" echo(dG9zLiIgfQogICAgICAgICAgICAgICAgUGF1c2FyCiAgICAgICAgICAgIH0KICAgICAgICAgICAg
>> "%TEC_B64%" echo(IjUiIHsKICAgICAgICAgICAgICAgIHRyeSB7CiAgICAgICAgICAgICAgICAgICAgJGV2ZW50b3Mg
>> "%TEC_B64%" echo(PSBHZXQtV2luRXZlbnQgLUZpbHRlckhhc2h0YWJsZSBAe0xvZ05hbWUgPSAiU3lzdGVtIjsgUHJv
>> "%TEC_B64%" echo(dmlkZXJOYW1lID0gIkRpc2sifSAtTWF4RXZlbnRzIDE1IC1FcnJvckFjdGlvbiBTaWxlbnRseUNv
>> "%TEC_B64%" echo(bnRpbnVlCiAgICAgICAgICAgICAgICAgICAgaWYgKCRldmVudG9zKSB7CiAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgIGZvcmVhY2ggKCRlIGluICRldmVudG9zKSB7CiAgICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICBXcml0ZS1Ib3N0ICIkKCRlLlRpbWVDcmVhdGVkKSAtIElEICQoJGUuSWQpIC0gJCgk
>> "%TEC_B64%" echo(ZS5MZXZlbERpc3BsYXlOYW1lKSIgLUZvcmVncm91bmRDb2xvciBXaGl0ZQogICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICB9CiAgICAgICAgICAgICAgICAgICAgfSBlbHNlIHsKICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgRXNjcmV2ZXItSW5mbyAiTmVuaHVtIGV2ZW50byBkZSBkaXNjbyBlbmNvbnRyYWRv
>> "%TEC_B64%" echo(LiIKICAgICAgICAgICAgICAgICAgICB9CiAgICAgICAgICAgICAgICB9IGNhdGNoIHsgRXNjcmV2
>> "%TEC_B64%" echo(ZXItQXZpc28gIkVycm8gYW8gY29uc3VsdGFyIGV2ZW50b3MuIiB9CiAgICAgICAgICAgICAgICBQ
>> "%TEC_B64%" echo(YXVzYXIKICAgICAgICAgICAgfQogICAgICAgICAgICAiNiIgewogICAgICAgICAgICAgICAgdHJ5
>> "%TEC_B64%" echo(IHsKICAgICAgICAgICAgICAgICAgICAkZXZlbnRvcyA9IEdldC1XaW5FdmVudCAtRmlsdGVySGFz
>> "%TEC_B64%" echo(aHRhYmxlIEB7TG9nTmFtZSA9ICJTeXN0ZW0iOyBQcm92aWRlck5hbWUgPSAiTWljcm9zb2Z0LVdp
>> "%TEC_B64%" echo(bmRvd3MtS2VybmVsLVBuUCJ9IC1NYXhFdmVudHMgMTUgLUVycm9yQWN0aW9uIFNpbGVudGx5Q29u
>> "%TEC_B64%" echo(dGludWUKICAgICAgICAgICAgICAgICAgICBpZiAoJGV2ZW50b3MpIHsKICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgZm9yZWFjaCAoJGUgaW4gJGV2ZW50b3MpIHsKICAgICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgIFdyaXRlLUhvc3QgIiQoJGUuVGltZUNyZWF0ZWQpIC0gSUQgJCgkZS5JZCkgLSAkKCRl
>> "%TEC_B64%" echo(LkxldmVsRGlzcGxheU5hbWUpIiAtRm9yZWdyb3VuZENvbG9yIFdoaXRlCiAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgIH0KICAgICAgICAgICAgICAgICAgICB9IGVsc2UgewogICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICBFc2NyZXZlci1JbmZvICJOZW5odW0gZXZlbnRvIGRlIGRyaXZlciBlbmNvbnRyYWRv
>> "%TEC_B64%" echo(LiIKICAgICAgICAgICAgICAgICAgICB9CiAgICAgICAgICAgICAgICB9IGNhdGNoIHsgRXNjcmV2
>> "%TEC_B64%" echo(ZXItQXZpc28gIkVycm8gYW8gY29uc3VsdGFyIGV2ZW50b3MuIiB9CiAgICAgICAgICAgICAgICBQ
>> "%TEC_B64%" echo(YXVzYXIKICAgICAgICAgICAgfQogICAgICAgICAgICAiNyIgewogICAgICAgICAgICAgICAgdHJ5
>> "%TEC_B64%" echo(IHsKICAgICAgICAgICAgICAgICAgICAkZXZlbnRvcyA9IEdldC1XaW5FdmVudCAtRmlsdGVySGFz
>> "%TEC_B64%" echo(aHRhYmxlIEB7TG9nTmFtZSA9ICJTeXN0ZW0iOyBJRCA9IDEyLDEzLDQxLDEwNzQsNjAwNSw2MDA2
>> "%TEC_B64%" echo(LDYwMDh9IC1NYXhFdmVudHMgMjAgLUVycm9yQWN0aW9uIFNpbGVudGx5Q29udGludWUKICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICBpZiAoJGV2ZW50b3MpIHsKICAgICAgICAgICAgICAgICAgICAgICAgZm9y
>> "%TEC_B64%" echo(ZWFjaCAoJGUgaW4gJGV2ZW50b3MpIHsKICAgICAgICAgICAgICAgICAgICAgICAgICAgIFdyaXRl
>> "%TEC_B64%" echo(LUhvc3QgIiQoJGUuVGltZUNyZWF0ZWQpIC0gSUQgJCgkZS5JZCkgLSAkKCRlLkxldmVsRGlzcGxh
>> "%TEC_B64%" echo(eU5hbWUpIiAtRm9yZWdyb3VuZENvbG9yIFdoaXRlCiAgICAgICAgICAgICAgICAgICAgICAgIH0K
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICB9IGVsc2UgewogICAgICAgICAgICAgICAgICAgICAgICBFc2Ny
>> "%TEC_B64%" echo(ZXZlci1JbmZvICJOZW5odW0gZXZlbnRvIGRlIGluaWNpYWxpemFjYW8vZGVzbGlnYW1lbnRvIGVu
>> "%TEC_B64%" echo(Y29udHJhZG8uIgogICAgICAgICAgICAgICAgICAgIH0KICAgICAgICAgICAgICAgIH0gY2F0Y2gg
>> "%TEC_B64%" echo(eyBFc2NyZXZlci1BdmlzbyAiRXJybyBhbyBjb25zdWx0YXIgZXZlbnRvcy4iIH0KICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgIFBhdXNhcgogICAgICAgICAgICB9CiAgICAgICAgICAgICI4IiB7CiAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAkaWRFdmVudG8gPSBSZWFkLUhvc3QgIkRpZ2l0ZSBvIElEIGRvIGV2ZW50byBwYXJhIGZp
>> "%TEC_B64%" echo(bHRyYXIgKGV4OiA0MSwgMTAwMSwgMTA3NCkiCiAgICAgICAgICAgICAgICBpZiAoJGlkRXZlbnRv
>> "%TEC_B64%" echo(KSB7CiAgICAgICAgICAgICAgICAgICAgdHJ5IHsKICAgICAgICAgICAgICAgICAgICAgICAgJGV2
>> "%TEC_B64%" echo(ZW50b3MgPSBHZXQtV2luRXZlbnQgLUZpbHRlckhhc2h0YWJsZSBAe0xvZ05hbWUgPSAiU3lzdGVt
>> "%TEC_B64%" echo(IjsgSUQgPSBbaW50XSRpZEV2ZW50byB9IC1NYXhFdmVudHMgMjAgLUVycm9yQWN0aW9uIFNpbGVu
>> "%TEC_B64%" echo(dGx5Q29udGludWUKICAgICAgICAgICAgICAgICAgICAgICAgaWYgKCRldmVudG9zKSB7CiAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICAgICBmb3JlYWNoICgkZSBpbiAkZXZlbnRvcykgewogICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICAgICAgIFdyaXRlLUhvc3QgIiQoJGUuVGltZUNyZWF0ZWQpIC0g
>> "%TEC_B64%" echo(JCgkZS5Qcm92aWRlck5hbWUpIiAtRm9yZWdyb3VuZENvbG9yIFdoaXRlCiAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgJG1zZ0V2dCA9IGlmICgkZS5NZXNzYWdlKSB7ICRlLk1lc3NhZ2Uu
>> "%TEC_B64%" echo(U3Vic3RyaW5nKDAsIFtNYXRoXTo6TWluKDMwMCwgJGUuTWVzc2FnZS5MZW5ndGgpKSB9IGVsc2Ug
>> "%TEC_B64%" echo(eyAiKHNlbSBtZW5zYWdlbSkiIH0KICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICBXcml0
>> "%TEC_B64%" echo(ZS1Ib3N0ICIgICRtc2dFdnRgbiIgLUZvcmVncm91bmRDb2xvciBHcmF5CiAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICB9CiAgICAgICAgICAgICAgICAgICAgICAgIH0gZWxzZSB7CiAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICBFc2NyZXZlci1JbmZvICJOZW5odW0gZXZlbnRvIGNvbSBJRCAk
>> "%TEC_B64%" echo(aWRFdmVudG8gZW5jb250cmFkby4iCiAgICAgICAgICAgICAgICAgICAgICAgIH0KICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICB9IGNhdGNoIHsgRXNjcmV2ZXItRXJybyAiRXJybyBhbyBmaWx0cmFyIGV2ZW50
>> "%TEC_B64%" echo(b3MuIiB9CiAgICAgICAgICAgICAgICB9CiAgICAgICAgICAgICAgICBQYXVzYXIKICAgICAgICAg
>> "%TEC_B64%" echo(ICAgfQogICAgICAgICAgICAiOSIgewogICAgICAgICAgICAgICAgJHRpcG8gPSBSZWFkLUhvc3Qg
>> "%TEC_B64%" echo(IlRpcG8gZGUgbG9nIChTeXN0ZW0sIEFwcGxpY2F0aW9uLCBTZWN1cml0eSkiCiAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAkYXJxdWl2byA9ICIkU2NyaXB0OkV4cG9ydERpclxldmVudG9zLSR0aXBvLSRTY3JpcHQ6
>> "%TEC_B64%" echo(Tm9tZUNvbXB1dGFkb3ItJChHZXQtRGF0ZSAtRm9ybWF0ICd5eXl5TU1kZC1ISG1tc3MnKS50eHQi
>> "%TEC_B64%" echo(CiAgICAgICAgICAgICAgICBpZiAoJHRpcG8pIHsKICAgICAgICAgICAgICAgICAgICB0cnkgewog
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICAgICBHZXQtV2luRXZlbnQgLUxvZ05hbWUgJHRpcG8gLU1heEV2
>> "%TEC_B64%" echo(ZW50cyAxMDAgLUVycm9yQWN0aW9uIFNpbGVudGx5Q29udGludWUgfCBGb3JtYXQtVGFibGUgVGlt
>> "%TEC_B64%" echo(ZUNyZWF0ZWQsIElkLCBMZXZlbERpc3BsYXlOYW1lLCBQcm92aWRlck5hbWUgfCBPdXQtRmlsZSAk
>> "%TEC_B64%" echo(YXJxdWl2byAtRW5jb2RpbmcgVVRGOAogICAgICAgICAgICAgICAgICAgICAgICBFc2NyZXZlci1T
>> "%TEC_B64%" echo(dWNlc3NvICJFdmVudG9zIGV4cG9ydGFkb3MgcGFyYSAkYXJxdWl2byIKICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICB9IGNhdGNoIHsgRXNjcmV2ZXItRXJybyAiRXJybyBhbyBleHBvcnRhciBldmVudG9zLiIg
>> "%TEC_B64%" echo(fQogICAgICAgICAgICAgICAgfQogICAgICAgICAgICAgICAgUGF1c2FyCiAgICAgICAgICAgIH0K
>> "%TEC_B64%" echo(ICAgICAgICAgICAgIjEwIiB7CiAgICAgICAgICAgICAgICAkdGlwbyA9IFJlYWQtSG9zdCAiVGlw
>> "%TEC_B64%" echo(byBkZSBsb2cgKFN5c3RlbSwgQXBwbGljYXRpb24sIFNlY3VyaXR5KSIKICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICRhcnF1aXZvID0gIiRTY3JpcHQ6RXhwb3J0RGlyXGV2ZW50b3MtJHRpcG8tJFNjcmlwdDpOb21l
>> "%TEC_B64%" echo(Q29tcHV0YWRvci0kKEdldC1EYXRlIC1Gb3JtYXQgJ3l5eXlNTWRkLUhIbW1zcycpLmNzdiIKICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgIGlmICgkdGlwbykgewogICAgICAgICAgICAgICAgICAgIHRyeSB7CiAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgIEdldC1XaW5FdmVudCAtTG9nTmFtZSAkdGlwbyAtTWF4RXZlbnRz
>> "%TEC_B64%" echo(IDIwMCAtRXJyb3JBY3Rpb24gU2lsZW50bHlDb250aW51ZSB8IFNlbGVjdC1PYmplY3QgVGltZUNy
>> "%TEC_B64%" echo(ZWF0ZWQsIElkLCBMZXZlbERpc3BsYXlOYW1lLCBQcm92aWRlck5hbWUsIE1lc3NhZ2UgfCBFeHBv
>> "%TEC_B64%" echo(cnQtQ3N2ICRhcnF1aXZvIC1Ob1R5cGVJbmZvcm1hdGlvbiAtRW5jb2RpbmcgVVRGOAogICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICBFc2NyZXZlci1TdWNlc3NvICJFdmVudG9zIGV4cG9ydGFkb3MgcGFy
>> "%TEC_B64%" echo(YSAkYXJxdWl2byIKICAgICAgICAgICAgICAgICAgICB9IGNhdGNoIHsgRXNjcmV2ZXItRXJybyAi
>> "%TEC_B64%" echo(RXJybyBhbyBleHBvcnRhciBldmVudG9zLiIgfQogICAgICAgICAgICAgICAgfQogICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgUGF1c2FyCiAgICAgICAgICAgIH0KICAgICAgICAgICAgIjExIiB7CiAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICBTdGFydC1Qcm9jZXNzIGV2ZW50dndyLm1zYwogICAgICAgICAgICAgICAgUGF1c2FyCiAg
>> "%TEC_B64%" echo(ICAgICAgICAgIH0KICAgICAgICAgICAgIjEyIiB7CiAgICAgICAgICAgICAgICBpZiAoQ29uZmly
>> "%TEC_B64%" echo(bWFyLUFjYW8gIkRlc2VqYSBjb2xldGFyIG9zIGxvZ3MgcHJpbmNpcGFpcyBlbSB1bSBhcnF1aXZv
>> "%TEC_B64%" echo(IFpJUD8iKSB7CiAgICAgICAgICAgICAgICAgICAgJGRhdGFaaXAgPSBHZXQtRGF0ZSAtRm9ybWF0
>> "%TEC_B64%" echo(ICJ5eXl5TU1kZC1ISG1tc3MiCiAgICAgICAgICAgICAgICAgICAgJHppcERpciA9ICIkU2NyaXB0
>> "%TEC_B64%" echo(OkV4cG9ydERpclxsb2dzLWNvbGV0YS0kZGF0YVppcCIKICAgICAgICAgICAgICAgICAgICAkemlw
>> "%TEC_B64%" echo(RmlsZSA9ICIkU2NyaXB0OkV4cG9ydERpclxsb2dzLXNpc3RlbWEtJFNjcmlwdDpOb21lQ29tcHV0
>> "%TEC_B64%" echo(YWRvci0kZGF0YVppcC56aXAiCiAgICAgICAgICAgICAgICAgICAgdHJ5IHsKICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgTmV3LUl0ZW0gLUl0ZW1UeXBlIERpcmVjdG9yeSAtUGF0aCAkemlwRGlyIC1G
>> "%TEC_B64%" echo(b3JjZSAtRXJyb3JBY3Rpb24gU3RvcCB8IE91dC1OdWxsCiAgICAgICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICRmb250ZXMgPSBAKAogICAgICAgICAgICAgICAgICAgICAgICAgICAgQHtPcmlnZW0gPSAiJFNj
>> "%TEC_B64%" echo(cmlwdDpMb2dEaXIiOyBOb21lID0gIlNjcmlwdExvZ3MifSwKICAgICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgIEB7T3JpZ2VtID0gIiRlbnY6U3lzdGVtUm9vdFxMb2dzXENCU1xDQlMubG9nIjsgTm9t
>> "%TEC_B64%" echo(ZSA9ICJDQlMubG9nIn0sCiAgICAgICAgICAgICAgICAgICAgICAgICAgICBAe09yaWdlbSA9ICIk
>> "%TEC_B64%" echo(ZW52OlN5c3RlbVJvb3RcTG9nc1xESVNNXGRpc20ubG9nIjsgTm9tZSA9ICJESVNNLmxvZyJ9LAog
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICAgICAgICAgQHtPcmlnZW0gPSAiJGVudjpTeXN0ZW1Sb290XExv
>> "%TEC_B64%" echo(Z3NcV2luZG93c1VwZGF0ZSI7IE5vbWUgPSAiV2luZG93c1VwZGF0ZSJ9LAogICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgQHtPcmlnZW0gPSAiJGVudjpTeXN0ZW1Sb290XFRlbXBcKi5sb2ciOyBO
>> "%TEC_B64%" echo(b21lID0gIlRlbXBMb2dzIn0KICAgICAgICAgICAgICAgICAgICAgICAgKQogICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICBmb3JlYWNoICgkZm9udGUgaW4gJGZvbnRlcykgewogICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgaWYgKFRlc3QtUGF0aCAkZm9udGUuT3JpZ2VtKSB7CiAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgQ29weS1JdGVtIC1QYXRoICRmb250ZS5PcmlnZW0gLURlc3RpbmF0
>> "%TEC_B64%" echo(aW9uICIkemlwRGlyXCQoJGZvbnRlLk5vbWUpIiAtUmVjdXJzZSAtRm9yY2UgLUVycm9yQWN0aW9u
>> "%TEC_B64%" echo(IFNpbGVudGx5Q29udGludWUKICAgICAgICAgICAgICAgICAgICAgICAgICAgIH0KICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgfQogICAgICAgICAgICAgICAgICAgICAgICBDb21wcmVzcy1BcmNoaXZl
>> "%TEC_B64%" echo(IC1QYXRoICIkemlwRGlyXCoiIC1EZXN0aW5hdGlvblBhdGggJHppcEZpbGUgLUZvcmNlIC1FcnJv
>> "%TEC_B64%" echo(ckFjdGlvbiBTdG9wCiAgICAgICAgICAgICAgICAgICAgICAgIFJlbW92ZS1JdGVtICR6aXBEaXIg
>> "%TEC_B64%" echo(LVJlY3Vyc2UgLUZvcmNlIC1FcnJvckFjdGlvbiBTaWxlbnRseUNvbnRpbnVlCiAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgIEVzY3JldmVyLVN1Y2Vzc28gIkxvZ3MgY29sZXRhZG9zIGVtOiAkemlwRmls
>> "%TEC_B64%" echo(ZSIKICAgICAgICAgICAgICAgICAgICB9IGNhdGNoIHsKICAgICAgICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(RXNjcmV2ZXItRXJybyAiRmFsaGEgYW8gY29sZXRhciBsb2dzOiAkKCRfLkV4Y2VwdGlvbi5NZXNz
>> "%TEC_B64%" echo(YWdlKSIKICAgICAgICAgICAgICAgICAgICB9CiAgICAgICAgICAgICAgICB9CiAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICBQYXVzYXIKICAgICAgICAgICAgfQogICAgICAgICAgICBkZWZhdWx0IHsgRXNjcmV2ZXIt
>> "%TEC_B64%" echo(QXZpc28gIk9wY2FvIGludmFsaWRhLiI7IFBhdXNhciB9CiAgICAgICAgfQogICAgfSB3aGlsZSAo
>> "%TEC_B64%" echo(JG9wY2FvIC1uZSAiMCIpCn0KCiMgPT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09
>> "%TEC_B64%" echo(PT09PT09PT09PT09PT09PT09PT09PT09CiMgTcOTRFVMTyAxMSAtIFNFUlZJw4dPUyBFIElOSUNJ
>> "%TEC_B64%" echo(QUxJWkHDh8ODTwojID09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09
>> "%TEC_B64%" echo(PT09PT09PT09PT09PT09PQoKZnVuY3Rpb24gTWVudS1TZXJ2aWNvcyB7CiAgICBkbyB7CiAgICAg
>> "%TEC_B64%" echo(ICAgTW9zdHJhci1DYWJlY2FsaG8KICAgICAgICBXcml0ZS1Ib3N0ICI9PT0gMTEuIFNFUlZJw4dP
>> "%TEC_B64%" echo(UyBFIElOSUNJQUxJWkHDh8ODTyA9PT0iIC1Gb3JlZ3JvdW5kQ29sb3IgWWVsbG93CiAgICAgICAg
>> "%TEC_B64%" echo(V3JpdGUtSG9zdCAiIgogICAgICAgIFdyaXRlLUhvc3QgIiAxLiBMaXN0YXIgc2Vydmljb3MgZW0g
>> "%TEC_B64%" echo(ZXhlY3VjYW8iCiAgICAgICAgV3JpdGUtSG9zdCAiIDIuIExpc3RhciBzZXJ2aWNvcyBwYXJhZG9z
>> "%TEC_B64%" echo(IgogICAgICAgIFdyaXRlLUhvc3QgIiAzLiBMaXN0YXIgc2Vydmljb3MgYXV0b21hdGljb3MgcGFy
>> "%TEC_B64%" echo(YWRvcyIKICAgICAgICBXcml0ZS1Ib3N0ICIgNC4gQ29uc3VsdGFyIHNlcnZpY28gZXNwZWNpZmlj
>> "%TEC_B64%" echo(byIKICAgICAgICBXcml0ZS1Ib3N0ICIgNS4gSW5pY2lhciBzZXJ2aWNvIgogICAgICAgIFdyaXRl
>> "%TEC_B64%" echo(LUhvc3QgIiA2LiBQYXJhciBzZXJ2aWNvIgogICAgICAgIFdyaXRlLUhvc3QgIiA3LiBSZWluaWNp
>> "%TEC_B64%" echo(YXIgc2VydmljbyIKICAgICAgICBXcml0ZS1Ib3N0ICIgOC4gQWJyaXIgc2VydmljZXMubXNjIgog
>> "%TEC_B64%" echo(ICAgICAgIFdyaXRlLUhvc3QgIiA5LiBBYnJpciBtc2NvbmZpZyIKICAgICAgICBXcml0ZS1Ib3N0
>> "%TEC_B64%" echo(ICIxMC4gTGlzdGFyIHByb2dyYW1hcyBkZSBpbmljaWFsaXphY2FvIgogICAgICAgIFdyaXRlLUhv
>> "%TEC_B64%" echo(c3QgIjExLiBBbHRlcmFyIHRpcG8gZGUgaW5pY2lhbGl6YWNhbyBkZSBzZXJ2aWNvIChBdXRvL01h
>> "%TEC_B64%" echo(bnVhbC9EaXNhYmxlZCkiCiAgICAgICAgV3JpdGUtSG9zdCAiMTIuIEFicmlyIEdlcmVuY2lhZG9y
>> "%TEC_B64%" echo(IGRlIFRhcmVmYXMgKHRhc2ttZ3IpIgogICAgICAgIFdyaXRlLUhvc3QgIiAwLiBWb2x0YXIgYW8g
>> "%TEC_B64%" echo(bWVudSBwcmluY2lwYWwiCiAgICAgICAgV3JpdGUtSG9zdCAiIgogICAgICAgICRvcGNhbyA9IFJl
>> "%TEC_B64%" echo(YWQtSG9zdCAiRXNjb2xoYSB1bWEgb3DDp8OjbyIKICAgICAgICBpZiAoJG51bGwgLWVxICRvcGNh
>> "%TEC_B64%" echo(byAtYW5kIFtDb25zb2xlXTo6SXNJbnB1dFJlZGlyZWN0ZWQpIHsgYnJlYWsgfQoKICAgICAgICBz
>> "%TEC_B64%" echo(d2l0Y2ggKCRvcGNhbykgewogICAgICAgICAgICAiMSIgewogICAgICAgICAgICAgICAgR2V0LVNl
>> "%TEC_B64%" echo(cnZpY2UgfCBXaGVyZS1PYmplY3QgeyAkXy5TdGF0dXMgLWVxICJSdW5uaW5nIiB9IHwgRm9ybWF0
>> "%TEC_B64%" echo(LVRhYmxlIE5hbWUsIERpc3BsYXlOYW1lLCBTdGF0dXMgLUF1dG9TaXplCiAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICBQYXVzYXIKICAgICAgICAgICAgfQogICAgICAgICAgICAiMiIgewogICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(R2V0LVNlcnZpY2UgfCBXaGVyZS1PYmplY3QgeyAkXy5TdGF0dXMgLWVxICJTdG9wcGVkIiB9IHwg
>> "%TEC_B64%" echo(Rm9ybWF0LVRhYmxlIE5hbWUsIERpc3BsYXlOYW1lLCBTdGF0dXMgLUF1dG9TaXplCiAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICBQYXVzYXIKICAgICAgICAgICAgfQogICAgICAgICAgICAiMyIgewogICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgR2V0LVNlcnZpY2UgfCBXaGVyZS1PYmplY3QgeyAkXy5TdGFydFR5cGUgLWVxICJBdXRv
>> "%TEC_B64%" echo(bWF0aWMiIC1hbmQgJF8uU3RhdHVzIC1lcSAiU3RvcHBlZCIgfSB8IEZvcm1hdC1UYWJsZSBOYW1l
>> "%TEC_B64%" echo(LCBEaXNwbGF5TmFtZSwgU3RhdHVzLCBTdGFydFR5cGUgLUF1dG9TaXplCiAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICBQYXVzYXIKICAgICAgICAgICAgfQogICAgICAgICAgICAiNCIgewogICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(JG5vbWUgPSBTYW5pdGl6YXItSW5wdXQgKFJlYWQtSG9zdCAiRGlnaXRlIG8gbm9tZSBkbyBzZXJ2
>> "%TEC_B64%" echo(aWNvIChleDogd3VhdXNlcnYpIikKICAgICAgICAgICAgICAgIGlmICgkbm9tZSkgewogICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICRzdmMgPSBHZXQtU2VydmljZSAtTmFtZSAkbm9tZSAtRXJyb3JBY3Rpb24g
>> "%TEC_B64%" echo(U2lsZW50bHlDb250aW51ZQogICAgICAgICAgICAgICAgICAgIGlmICgkc3ZjKSB7CiAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICRzdmMgfCBGb3JtYXQtTGlzdCBOYW1lLCBEaXNwbGF5TmFtZSwgU3Rh
>> "%TEC_B64%" echo(dHVzLCBTdGFydFR5cGUsIFNlcnZpY2VUeXBlCiAgICAgICAgICAgICAgICAgICAgfSBlbHNlIHsK
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICAgICAgRXNjcmV2ZXItRXJybyAiU2VydmljbyAnJG5vbWUnIG5h
>> "%TEC_B64%" echo(byBlbmNvbnRyYWRvLiIKICAgICAgICAgICAgICAgICAgICB9CiAgICAgICAgICAgICAgICB9CiAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICBQYXVzYXIKICAgICAgICAgICAgfQogICAgICAgICAgICAiNSIgewogICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgJG5vbWUgPSBTYW5pdGl6YXItSW5wdXQgKFJlYWQtSG9zdCAiRGlnaXRlIG8g
>> "%TEC_B64%" echo(bm9tZSBkbyBzZXJ2aWNvIHBhcmEgaW5pY2lhciIpCiAgICAgICAgICAgICAgICBpZiAoJG5vbWUg
>> "%TEC_B64%" echo(LWFuZCAoQ29uZmlybWFyLUFjYW8gIkRlc2VqYSBpbmljaWFyIG8gc2VydmljbyAnJG5vbWUnPyIp
>> "%TEC_B64%" echo(KSB7CiAgICAgICAgICAgICAgICAgICAgaWYgKC1ub3QgKFRlc3Rhci1Nb2RvU2ltdWxhY2FvICJJ
>> "%TEC_B64%" echo(bmljaWFyIHNlcnZpY28gJG5vbWUiKSkgewogICAgICAgICAgICAgICAgICAgICAgICBTdGFydC1T
>> "%TEC_B64%" echo(ZXJ2aWNlIC1OYW1lICRub21lIC1FcnJvckFjdGlvbiBTdG9wCiAgICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgIEVzY3JldmVyLVN1Y2Vzc28gIlNlcnZpY28gJG5vbWUgaW5pY2lhZG8uIgogICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgIH0KICAgICAgICAgICAgICAgIH0KICAgICAgICAgICAgICAgIFBhdXNhcgogICAg
>> "%TEC_B64%" echo(ICAgICAgICB9CiAgICAgICAgICAgICI2IiB7CiAgICAgICAgICAgICAgICAkbm9tZSA9IFNhbml0
>> "%TEC_B64%" echo(aXphci1JbnB1dCAoUmVhZC1Ib3N0ICJEaWdpdGUgbyBub21lIGRvIHNlcnZpY28gcGFyYSBwYXJh
>> "%TEC_B64%" echo(ciIpCiAgICAgICAgICAgICAgICBpZiAoJG5vbWUgLWFuZCAoQ29uZmlybWFyLUFjYW9Dcml0aWNh
>> "%TEC_B64%" echo(ICJEZXNlamEgcGFyYXIgbyBzZXJ2aWNvICckbm9tZSc/IikpIHsKICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICBpZiAoLW5vdCAoVGVzdGFyLU1vZG9TaW11bGFjYW8gIlBhcmFyIHNlcnZpY28gJG5vbWUiKSkg
>> "%TEC_B64%" echo(ewogICAgICAgICAgICAgICAgICAgICAgICBTdG9wLVNlcnZpY2UgLU5hbWUgJG5vbWUgLUZvcmNl
>> "%TEC_B64%" echo(IC1FcnJvckFjdGlvbiBTdG9wCiAgICAgICAgICAgICAgICAgICAgICAgIEVzY3JldmVyLVN1Y2Vz
>> "%TEC_B64%" echo(c28gIlNlcnZpY28gJG5vbWUgcGFyYWRvLiIKICAgICAgICAgICAgICAgICAgICB9CiAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICB9CiAgICAgICAgICAgICAgICBQYXVzYXIKICAgICAgICAgICAgfQogICAgICAgICAg
>> "%TEC_B64%" echo(ICAiNyIgewogICAgICAgICAgICAgICAgJG5vbWUgPSBTYW5pdGl6YXItSW5wdXQgKFJlYWQtSG9z
>> "%TEC_B64%" echo(dCAiRGlnaXRlIG8gbm9tZSBkbyBzZXJ2aWNvIHBhcmEgcmVpbmljaWFyIikKICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgIGlmICgkbm9tZSAtYW5kIChDb25maXJtYXItQWNhbyAiRGVzZWphIHJlaW5pY2lhciBvIHNl
>> "%TEC_B64%" echo(cnZpY28gJyRub21lJz8iKSkgewogICAgICAgICAgICAgICAgICAgIGlmICgtbm90IChUZXN0YXIt
>> "%TEC_B64%" echo(TW9kb1NpbXVsYWNhbyAiUmVpbmljaWFyIHNlcnZpY28gJG5vbWUiKSkgewogICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICBSZXN0YXJ0LVNlcnZpY2UgLU5hbWUgJG5vbWUgLUZvcmNlIC1FcnJvckFjdGlv
>> "%TEC_B64%" echo(biBTdG9wCiAgICAgICAgICAgICAgICAgICAgICAgIEVzY3JldmVyLVN1Y2Vzc28gIlNlcnZpY28g
>> "%TEC_B64%" echo(JG5vbWUgcmVpbmljaWFkby4iCiAgICAgICAgICAgICAgICAgICAgfQogICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(fQogICAgICAgICAgICAgICAgUGF1c2FyCiAgICAgICAgICAgIH0KICAgICAgICAgICAgIjgiIHsK
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgIFN0YXJ0LVByb2Nlc3Mgc2VydmljZXMubXNjCiAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICBQYXVzYXIKICAgICAgICAgICAgfQogICAgICAgICAgICAiOSIgewogICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(U3RhcnQtUHJvY2VzcyBtc2NvbmZpZwogICAgICAgICAgICAgICAgUGF1c2FyCiAgICAgICAgICAg
>> "%TEC_B64%" echo(IH0KICAgICAgICAgICAgIjEwIiB7CiAgICAgICAgICAgICAgICBFc2NyZXZlci1JbmZvICJQcm9n
>> "%TEC_B64%" echo(cmFtYXMgZGUgaW5pY2lhbGl6YWNhbzoiCiAgICAgICAgICAgICAgICBHZXQtQ2ltSW5zdGFuY2Ug
>> "%TEC_B64%" echo(LUNsYXNzTmFtZSBXaW4zMl9TdGFydHVwQ29tbWFuZCB8IEZvcm1hdC1UYWJsZSBOYW1lLCBDb21t
>> "%TEC_B64%" echo(YW5kLCBVc2VyLCBMb2NhdGlvbiAtQXV0b1NpemUKICAgICAgICAgICAgICAgIFBhdXNhcgogICAg
>> "%TEC_B64%" echo(ICAgICAgICB9CiAgICAgICAgICAgICIxMSIgewogICAgICAgICAgICAgICAgJG5vbWUgPSBTYW5p
>> "%TEC_B64%" echo(dGl6YXItSW5wdXQgKFJlYWQtSG9zdCAiRGlnaXRlIG8gbm9tZSBkbyBzZXJ2aWNvIHBhcmEgYWx0
>> "%TEC_B64%" echo(ZXJhciIpCiAgICAgICAgICAgICAgICBpZiAoJG5vbWUpIHsKICAgICAgICAgICAgICAgICAgICAk
>> "%TEC_B64%" echo(c3ZjID0gR2V0LVNlcnZpY2UgLU5hbWUgJG5vbWUgLUVycm9yQWN0aW9uIFNpbGVudGx5Q29udGlu
>> "%TEC_B64%" echo(dWUKICAgICAgICAgICAgICAgICAgICBpZiAoLW5vdCAkc3ZjKSB7CiAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgIEVzY3JldmVyLUVycm8gIlNlcnZpY28gJyRub21lJyBuYW8gZW5jb250cmFkby4iCiAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgfSBlbHNlIHsKICAgICAgICAgICAgICAgICAgICAgICAgV3JpdGUt
>> "%TEC_B64%" echo(SG9zdCAiVGlwbyBhdHVhbDogJCgkc3ZjLlN0YXJ0VHlwZSkiIC1Gb3JlZ3JvdW5kQ29sb3IgV2hp
>> "%TEC_B64%" echo(dGUKICAgICAgICAgICAgICAgICAgICAgICAgV3JpdGUtSG9zdCAiICBhKSBBdXRvbWF0aWMgKElu
>> "%TEC_B64%" echo(aWNpYWxpemFjYW8gYXV0b21hdGljYSkiCiAgICAgICAgICAgICAgICAgICAgICAgIFdyaXRlLUhv
>> "%TEC_B64%" echo(c3QgIiAgYikgQXV0b21hdGljRGVsYXllZFN0YXJ0IChBdXRvbWF0aWNhIGNvbSBhdHJhc28pIgog
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICAgICBXcml0ZS1Ib3N0ICIgIGMpIE1hbnVhbCIKICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgV3JpdGUtSG9zdCAiICBkKSBEaXNhYmxlZCAoRGVzYWJpbGl0YWRvKSIK
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICAgICAgJHRpcG8gPSBSZWFkLUhvc3QgIkVzY29saGEgKGEtZCki
>> "%TEC_B64%" echo(CiAgICAgICAgICAgICAgICAgICAgICAgICR0aXBvTWFwID0gQHsgImEiPSJBdXRvbWF0aWMiOyAi
>> "%TEC_B64%" echo(YiI9IkF1dG9tYXRpY0RlbGF5ZWRTdGFydCI7ICJjIj0iTWFudWFsIjsgImQiPSJEaXNhYmxlZCIg
>> "%TEC_B64%" echo(fQogICAgICAgICAgICAgICAgICAgICAgICBpZiAoJHRpcG9NYXAuQ29udGFpbnNLZXkoJHRpcG8p
>> "%TEC_B64%" echo(KSB7CiAgICAgICAgICAgICAgICAgICAgICAgICAgICBpZiAoQ29uZmlybWFyLUFjYW9Dcml0aWNh
>> "%TEC_B64%" echo(ICJEZXNlamEgYWx0ZXJhciAnJG5vbWUnIHBhcmEgJCgkdGlwb01hcFskdGlwb10pPyIpIHsKICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICAgICAgICAgICBpZiAoLW5vdCAoVGVzdGFyLU1vZG9TaW11bGFj
>> "%TEC_B64%" echo(YW8gIkFsdGVyYXIgaW5pY2lhbGl6YWNhbyBkZSAkbm9tZSIpKSB7CiAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgIFNldC1TZXJ2aWNlIC1OYW1lICRub21lIC1TdGFydHVwVHlwZSAk
>> "%TEC_B64%" echo(dGlwb01hcFskdGlwb10gLUVycm9yQWN0aW9uIFN0b3AKICAgICAgICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgRXNjcmV2ZXItU3VjZXNzbyAiVGlwbyBkZSBpbmljaWFsaXphY2FvIGRlICck
>> "%TEC_B64%" echo(bm9tZScgYWx0ZXJhZG8gcGFyYSAkKCR0aXBvTWFwWyR0aXBvXSkuIgogICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgIH0KICAgICAgICAgICAgICAgICAgICAgICAgICAgIH0KICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgfQogICAgICAgICAgICAgICAgICAgIH0KICAgICAgICAgICAgICAgIH0K
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgIFBhdXNhcgogICAgICAgICAgICB9CiAgICAgICAgICAgICIxMiIgewog
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgU3RhcnQtUHJvY2VzcyB0YXNrbWdyCiAgICAgICAgICAgICAgICBFc2Ny
>> "%TEC_B64%" echo(ZXZlci1JbmZvICJHZXJlbmNpYWRvciBkZSBUYXJlZmFzIGFiZXJ0by4iCiAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICBQYXVzYXIKICAgICAgICAgICAgfQogICAgICAgICAgICBkZWZhdWx0IHsgRXNjcmV2ZXItQXZp
>> "%TEC_B64%" echo(c28gIk9wY2FvIGludmFsaWRhLiI7IFBhdXNhciB9CiAgICAgICAgfQogICAgfSB3aGlsZSAoJG9w
>> "%TEC_B64%" echo(Y2FvIC1uZSAiMCIpCn0KCiMgPT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09
>> "%TEC_B64%" echo(PT09PT09PT09PT09PT09PT09PT09CiMgTcOTRFVMTyAxMiAtIFNFR1VSQU7Dh0EgQsOBU0lDQQoj
>> "%TEC_B64%" echo(ID09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09
>> "%TEC_B64%" echo(PT09PQoKZnVuY3Rpb24gTWVudS1TZWd1cmFuY2EgewogICAgZG8gewogICAgICAgIE1vc3RyYXIt
>> "%TEC_B64%" echo(Q2FiZWNhbGhvCiAgICAgICAgV3JpdGUtSG9zdCAiPT09IDEyLiBTRUdVUkFOw4dBIELDgVNJQ0Eg
>> "%TEC_B64%" echo(PT09IiAtRm9yZWdyb3VuZENvbG9yIFllbGxvdwogICAgICAgIFdyaXRlLUhvc3QgIiIKICAgICAg
>> "%TEC_B64%" echo(ICBXcml0ZS1Ib3N0ICIgMS4gVmVyaWZpY2FyIFdpbmRvd3MgRGVmZW5kZXIiCiAgICAgICAgV3Jp
>> "%TEC_B64%" echo(dGUtSG9zdCAiIDIuIEF0dWFsaXphciBhc3NpbmF0dXJhcyBkbyBEZWZlbmRlciIKICAgICAgICBX
>> "%TEC_B64%" echo(cml0ZS1Ib3N0ICIgMy4gVmVyaWZpY2FjYW8gcmFwaWRhIChRdWlja1NjYW4pIgogICAgICAgIFdy
>> "%TEC_B64%" echo(aXRlLUhvc3QgIiA0LiBWZXJpZmljYWNhbyBjb21wbGV0YSAoRnVsbFNjYW4pIgogICAgICAgIFdy
>> "%TEC_B64%" echo(aXRlLUhvc3QgIiA1LiBWZXJpZmljYXIgRmlyZXdhbGwiCiAgICAgICAgV3JpdGUtSG9zdCAiIDYu
>> "%TEC_B64%" echo(IExpc3RhciByZWdyYXMgYXRpdmFzIGRvIEZpcmV3YWxsIgogICAgICAgIFdyaXRlLUhvc3QgIiA3
>> "%TEC_B64%" echo(LiBNb3N0cmFyIHVzdWFyaW9zIGxvY2FpcyIKICAgICAgICBXcml0ZS1Ib3N0ICIgOC4gTW9zdHJh
>> "%TEC_B64%" echo(ciBhZG1pbmlzdHJhZG9yZXMgbG9jYWlzIgogICAgICAgIFdyaXRlLUhvc3QgIiA5LiBWZXJpZmlj
>> "%TEC_B64%" echo(YXIgVUFDIgogICAgICAgIFdyaXRlLUhvc3QgIjEwLiBWZXJpZmljYXIgQml0TG9ja2VyIgogICAg
>> "%TEC_B64%" echo(ICAgIFdyaXRlLUhvc3QgIjExLiBWZXJpZmljYXIgU2VjdXJlIEJvb3QiCiAgICAgICAgV3JpdGUt
>> "%TEC_B64%" echo(SG9zdCAiMTIuIE1vc3RyYXIgcG9ydGFzIGFiZXJ0YXMgKG5ldHN0YXQgKyBwcm9jZXNzbykiCiAg
>> "%TEC_B64%" echo(ICAgICAgV3JpdGUtSG9zdCAiIDAuIFZvbHRhciBhbyBtZW51IHByaW5jaXBhbCIKICAgICAgICBX
>> "%TEC_B64%" echo(cml0ZS1Ib3N0ICIiCiAgICAgICAgJG9wY2FvID0gUmVhZC1Ib3N0ICJFc2NvbGhhIHVtYSBvcMOn
>> "%TEC_B64%" echo(w6NvIgogICAgICAgIGlmICgkbnVsbCAtZXEgJG9wY2FvIC1hbmQgW0NvbnNvbGVdOjpJc0lucHV0
>> "%TEC_B64%" echo(UmVkaXJlY3RlZCkgeyBicmVhayB9CgogICAgICAgIHN3aXRjaCAoJG9wY2FvKSB7CiAgICAgICAg
>> "%TEC_B64%" echo(ICAgICIxIiB7CiAgICAgICAgICAgICAgICB0cnkgewogICAgICAgICAgICAgICAgICAgICRkZWZl
>> "%TEC_B64%" echo(bmRlciA9IEdldC1NcENvbXB1dGVyU3RhdHVzCiAgICAgICAgICAgICAgICAgICAgV3JpdGUtSG9z
>> "%TEC_B64%" echo(dCAiQW50aW1hbHdhcmUgICA6ICQoJGRlZmVuZGVyLkFudGlzcHl3YXJlRW5hYmxlZCkiIC1Gb3Jl
>> "%TEC_B64%" echo(Z3JvdW5kQ29sb3IgV2hpdGUKICAgICAgICAgICAgICAgICAgICBXcml0ZS1Ib3N0ICJQcm90ZWNh
>> "%TEC_B64%" echo(byBlbSB0ZW1wbyByZWFsOiAkKCRkZWZlbmRlci5SZWFsVGltZVByb3RlY3Rpb25FbmFibGVkKSIg
>> "%TEC_B64%" echo(LUZvcmVncm91bmRDb2xvciBXaGl0ZQogICAgICAgICAgICAgICAgICAgIFdyaXRlLUhvc3QgIk51
>> "%TEC_B64%" echo(dmVtICAgICAgICAgOiAkKCRkZWZlbmRlci5DbG91ZFNlcnZpY2VFbmFibGVkKSIgLUZvcmVncm91
>> "%TEC_B64%" echo(bmRDb2xvciBXaGl0ZQogICAgICAgICAgICAgICAgICAgIFdyaXRlLUhvc3QgIkF0dWFsaXphY2Fv
>> "%TEC_B64%" echo(ICAgOiAkKCRkZWZlbmRlci5BbnRpc3B5d2FyZVNpZ25hdHVyZUxhc3RVcGRhdGVkKSIgLUZvcmVn
>> "%TEC_B64%" echo(cm91bmRDb2xvciBXaGl0ZQogICAgICAgICAgICAgICAgfSBjYXRjaCB7CiAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgRXNjcmV2ZXItRXJybyAiTmFvIGZvaSBwb3NzaXZlbCB2ZXJpZmljYXIgbyBXaW5kb3dz
>> "%TEC_B64%" echo(IERlZmVuZGVyLiIKICAgICAgICAgICAgICAgIH0KICAgICAgICAgICAgICAgIFBhdXNhcgogICAg
>> "%TEC_B64%" echo(ICAgICAgICB9CiAgICAgICAgICAgICIyIiB7CiAgICAgICAgICAgICAgICBpZiAoQ29uZmlybWFy
>> "%TEC_B64%" echo(LUFjYW8gIkRlc2VqYSBhdHVhbGl6YXIgYXMgYXNzaW5hdHVyYXMgZG8gV2luZG93cyBEZWZlbmRl
>> "%TEC_B64%" echo(cj8iKSB7CiAgICAgICAgICAgICAgICAgICAgaWYgKC1ub3QgKFRlc3Rhci1Nb2RvU2ltdWxhY2Fv
>> "%TEC_B64%" echo(ICJBdHVhbGl6YXIgYXNzaW5hdHVyYXMgZG8gRGVmZW5kZXIiKSkgewogICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICBVcGRhdGUtTXBTaWduYXR1cmUKICAgICAgICAgICAgICAgICAgICAgICAgRXNjcmV2
>> "%TEC_B64%" echo(ZXItU3VjZXNzbyAiQXNzaW5hdHVyYXMgYXR1YWxpemFkYXMuIgogICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(IH0KICAgICAgICAgICAgICAgIH0KICAgICAgICAgICAgICAgIFBhdXNhcgogICAgICAgICAgICB9
>> "%TEC_B64%" echo(CiAgICAgICAgICAgICIzIiB7CiAgICAgICAgICAgICAgICBpZiAoQ29uZmlybWFyLUFjYW8gIkRl
>> "%TEC_B64%" echo(c2VqYSBleGVjdXRhciB1bWEgdmVyaWZpY2FjYW8gcmFwaWRhIGNvbSBXaW5kb3dzIERlZmVuZGVy
>> "%TEC_B64%" echo(PyIpIHsKICAgICAgICAgICAgICAgICAgICBpZiAoLW5vdCAoVGVzdGFyLU1vZG9TaW11bGFjYW8g
>> "%TEC_B64%" echo(IlF1aWNrU2NhbiBkbyBEZWZlbmRlciIpKSB7CiAgICAgICAgICAgICAgICAgICAgICAgIFN0YXJ0
>> "%TEC_B64%" echo(LU1wU2NhbiAtU2NhblR5cGUgUXVpY2tTY2FuCiAgICAgICAgICAgICAgICAgICAgICAgIEVzY3Jl
>> "%TEC_B64%" echo(dmVyLVN1Y2Vzc28gIlZlcmlmaWNhY2FvIHJhcGlkYSBjb25jbHVpZGEuIgogICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgIH0KICAgICAgICAgICAgICAgIH0KICAgICAgICAgICAgICAgIFBhdXNhcgogICAgICAg
>> "%TEC_B64%" echo(ICAgICB9CiAgICAgICAgICAgICI0IiB7CiAgICAgICAgICAgICAgICBFc2NyZXZlci1BdmlzbyAi
>> "%TEC_B64%" echo(QSB2ZXJpZmljYWNhbyBjb21wbGV0YSBwb2RlIGxldmFyIHZhcmlhcyBob3Jhcy4iCiAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICBpZiAoQ29uZmlybWFyLUFjYW8gIkRlc2VqYSBleGVjdXRhciB1bWEgdmVyaWZpY2Fj
>> "%TEC_B64%" echo(YW8gY29tcGxldGE/IikgewogICAgICAgICAgICAgICAgICAgIGlmICgtbm90IChUZXN0YXItTW9k
>> "%TEC_B64%" echo(b1NpbXVsYWNhbyAiRnVsbFNjYW4gZG8gRGVmZW5kZXIiKSkgewogICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICBTdGFydC1NcFNjYW4gLVNjYW5UeXBlIEZ1bGxTY2FuCiAgICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgIEVzY3JldmVyLVN1Y2Vzc28gIlZlcmlmaWNhY2FvIGNvbXBsZXRhIGNvbmNsdWlkYS4iCiAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgfQogICAgICAgICAgICAgICAgfQogICAgICAgICAgICAgICAgUGF1
>> "%TEC_B64%" echo(c2FyCiAgICAgICAgICAgIH0KICAgICAgICAgICAgIjUiIHsKICAgICAgICAgICAgICAgICRwZXJm
>> "%TEC_B64%" echo(aWwgPSBHZXQtTmV0RmlyZXdhbGxQcm9maWxlCiAgICAgICAgICAgICAgICBmb3JlYWNoICgkcCBp
>> "%TEC_B64%" echo(biAkcGVyZmlsKSB7CiAgICAgICAgICAgICAgICAgICAgV3JpdGUtSG9zdCAiJCgkcC5OYW1lKSA6
>> "%TEC_B64%" echo(ICQoJHAuRW5hYmxlZCkiIC1Gb3JlZ3JvdW5kQ29sb3IgV2hpdGUKICAgICAgICAgICAgICAgIH0K
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgIFBhdXNhcgogICAgICAgICAgICB9CiAgICAgICAgICAgICI2IiB7CiAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICBHZXQtTmV0RmlyZXdhbGxSdWxlIHwgV2hlcmUtT2JqZWN0IHsgJF8uRW5h
>> "%TEC_B64%" echo(YmxlZCAtZXEgIlRydWUiIH0gfCBGb3JtYXQtVGFibGUgRGlzcGxheU5hbWUsIERpcmVjdGlvbiwg
>> "%TEC_B64%" echo(QWN0aW9uIC1BdXRvU2l6ZQogICAgICAgICAgICAgICAgUGF1c2FyCiAgICAgICAgICAgIH0KICAg
>> "%TEC_B64%" echo(ICAgICAgICAgIjciIHsKICAgICAgICAgICAgICAgIEdldC1Mb2NhbFVzZXIgfCBGb3JtYXQtVGFi
>> "%TEC_B64%" echo(bGUgTmFtZSwgRW5hYmxlZCwgTGFzdExvZ29uIC1BdXRvU2l6ZQogICAgICAgICAgICAgICAgUGF1
>> "%TEC_B64%" echo(c2FyCiAgICAgICAgICAgIH0KICAgICAgICAgICAgIjgiIHsKICAgICAgICAgICAgICAgIHRyeSB7
>> "%TEC_B64%" echo(IEdldC1Mb2NhbEdyb3VwTWVtYmVyIC1Hcm91cCAiUy0xLTUtMzItNTQ0IiB8IEZvcm1hdC1UYWJs
>> "%TEC_B64%" echo(ZSBOYW1lLCBPYmplY3RDbGFzcywgUHJpbmNpcGFsU291cmNlIC1BdXRvU2l6ZSB9IGNhdGNoIHsg
>> "%TEC_B64%" echo(RXNjcmV2ZXItQXZpc28gIk5hbyBmb2kgcG9zc2l2ZWwgbGlzdGFyIGFkbWluaXN0cmFkb3JlcyBs
>> "%TEC_B64%" echo(b2NhaXM6ICQoJF8uRXhjZXB0aW9uLk1lc3NhZ2UpIiB9CiAgICAgICAgICAgICAgICBQYXVzYXIK
>> "%TEC_B64%" echo(ICAgICAgICAgICAgfQogICAgICAgICAgICAiOSIgewogICAgICAgICAgICAgICAgJHVhYyA9IEdl
>> "%TEC_B64%" echo(dC1JdGVtUHJvcGVydHkgLVBhdGggIkhLTE06XFNPRlRXQVJFXE1pY3Jvc29mdFxXaW5kb3dzXEN1
>> "%TEC_B64%" echo(cnJlbnRWZXJzaW9uXFBvbGljaWVzXFN5c3RlbSIgLU5hbWUgIkVuYWJsZUxVQSIgLUVycm9yQWN0
>> "%TEC_B64%" echo(aW9uIFNpbGVudGx5Q29udGludWUKICAgICAgICAgICAgICAgIGlmICgkdWFjIC1hbmQgJHVhYy5F
>> "%TEC_B64%" echo(bmFibGVMVUEgLWVxIDEpIHsKICAgICAgICAgICAgICAgICAgICBFc2NyZXZlci1JbmZvICJVQUMg
>> "%TEC_B64%" echo(ZXN0YSBhdGl2YWRvLiIKICAgICAgICAgICAgICAgIH0gZWxzZSB7CiAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgRXNjcmV2ZXItQXZpc28gIlVBQyBlc3RhIGRlc2F0aXZhZG8gb3UgbmFvIGZvaSBwb3NzaXZl
>> "%TEC_B64%" echo(bCB2ZXJpZmljYXIuIgogICAgICAgICAgICAgICAgfQogICAgICAgICAgICAgICAgUGF1c2FyCiAg
>> "%TEC_B64%" echo(ICAgICAgICAgIH0KICAgICAgICAgICAgIjEwIiB7CiAgICAgICAgICAgICAgICB0cnkgewogICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICRiaXRsb2NrZXIgPSBHZXQtQml0TG9ja2VyVm9sdW1lIC1FcnJvckFj
>> "%TEC_B64%" echo(dGlvbiBTaWxlbnRseUNvbnRpbnVlCiAgICAgICAgICAgICAgICAgICAgaWYgKCRiaXRsb2NrZXIp
>> "%TEC_B64%" echo(IHsKICAgICAgICAgICAgICAgICAgICAgICAgJGJpdGxvY2tlciB8IEZvcm1hdC1UYWJsZSBNb3Vu
>> "%TEC_B64%" echo(dFBvaW50LCBWb2x1bWVTdGF0dXMsIFByb3RlY3Rpb25TdGF0dXMgLUF1dG9TaXplCiAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgfSBlbHNlIHsKICAgICAgICAgICAgICAgICAgICAgICAgRXNjcmV2ZXItSW5m
>> "%TEC_B64%" echo(byAiQml0TG9ja2VyIG5hbyBjb25maWd1cmFkbyBvdSBuYW8gZGlzcG9uaXZlbC4iCiAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgfQogICAgICAgICAgICAgICAgfSBjYXRjaCB7CiAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgRXNjcmV2ZXItSW5mbyAiQml0TG9ja2VyIG5hbyBkaXNwb25pdmVsIG5lc3RhIGVkaWNhbyBk
>> "%TEC_B64%" echo(byBXaW5kb3dzLiIKICAgICAgICAgICAgICAgIH0KICAgICAgICAgICAgICAgIFBhdXNhcgogICAg
>> "%TEC_B64%" echo(ICAgICAgICB9CiAgICAgICAgICAgICIxMSIgewogICAgICAgICAgICAgICAgdHJ5IHsKICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAkc2VjdXJlYm9vdCA9IENvbmZpcm0tU2VjdXJlQm9vdFVFRkkgLUVycm9y
>> "%TEC_B64%" echo(QWN0aW9uIFNpbGVudGx5Q29udGludWUKICAgICAgICAgICAgICAgICAgICBpZiAoJHNlY3VyZWJv
>> "%TEC_B64%" echo(b3QpIHsKICAgICAgICAgICAgICAgICAgICAgICAgRXNjcmV2ZXItU3VjZXNzbyAiU2VjdXJlIEJv
>> "%TEC_B64%" echo(b3QgZXN0YSBhdGl2YWRvLiIKICAgICAgICAgICAgICAgICAgICB9IGVsc2UgewogICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICBFc2NyZXZlci1BdmlzbyAiU2VjdXJlIEJvb3QgZXN0YSBkZXNhdGl2YWRv
>> "%TEC_B64%" echo(IG91IG5hbyBkaXNwb25pdmVsLiIKICAgICAgICAgICAgICAgICAgICB9CiAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICB9IGNhdGNoIHsKICAgICAgICAgICAgICAgICAgICBFc2NyZXZlci1JbmZvICJOYW8gZm9pIHBv
>> "%TEC_B64%" echo(c3NpdmVsIHZlcmlmaWNhciBTZWN1cmUgQm9vdCAocG9kZSBzZXIgc2lzdGVtYSBsZWdhZG8pLiIK
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgIH0KICAgICAgICAgICAgICAgIFBhdXNhcgogICAgICAgICAgICB9CiAg
>> "%TEC_B64%" echo(ICAgICAgICAgICIxMiIgewogICAgICAgICAgICAgICAgRXNjcmV2ZXItSW5mbyAiUG9ydGFzIGFi
>> "%TEC_B64%" echo(ZXJ0YXMgKExJU1RFTikgZSBwcm9jZXNzb3MgYXNzb2NpYWRvcy4uLiIKICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(IHRyeSB7CiAgICAgICAgICAgICAgICAgICAgbmV0c3RhdCAtYW5vIHwgU2VsZWN0LVN0cmluZyAi
>> "%TEC_B64%" echo(TElTVEVOSU5HIiB8IEZvckVhY2gtT2JqZWN0IHsKICAgICAgICAgICAgICAgICAgICAgICAgJGxp
>> "%TEC_B64%" echo(bmhhID0gJF8gLXNwbGl0ICdccysnCiAgICAgICAgICAgICAgICAgICAgICAgIGlmICgkbGluaGEu
>> "%TEC_B64%" echo(Q291bnQgLWdlIDUpIHsKICAgICAgICAgICAgICAgICAgICAgICAgICAgICRwb3J0YSA9ICRsaW5o
>> "%TEC_B64%" echo(YVsxXSAtcmVwbGFjZSAnLio6KFxkKykkJywgJyQxJwogICAgICAgICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgJHByb2Nlc3NvSWQgPSAkbGluaGFbNF0KICAgICAgICAgICAgICAgICAgICAgICAgICAgICRw
>> "%TEC_B64%" echo(cm9jZXNzbyA9IChHZXQtUHJvY2VzcyAtSWQgJHByb2Nlc3NvSWQgLUVycm9yQWN0aW9uIFNpbGVu
>> "%TEC_B64%" echo(dGx5Q29udGludWUpLlByb2Nlc3NOYW1lCiAgICAgICAgICAgICAgICAgICAgICAgICAgICBXcml0
>> "%TEC_B64%" echo(ZS1Ib3N0ICIgICRwb3J0YSAoUElEICRwcm9jZXNzb0lkKSAtPiAkcHJvY2Vzc28iIC1Gb3JlZ3Jv
>> "%TEC_B64%" echo(dW5kQ29sb3IgV2hpdGUKICAgICAgICAgICAgICAgICAgICAgICAgfQogICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgIH0KICAgICAgICAgICAgICAgIH0gY2F0Y2ggewogICAgICAgICAgICAgICAgICAgIEVzY3Jl
>> "%TEC_B64%" echo(dmVyLUF2aXNvICJFcnJvIGFvIGV4ZWN1dGFyIG5ldHN0YXQuIgogICAgICAgICAgICAgICAgfQog
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgUGF1c2FyCiAgICAgICAgICAgIH0KICAgICAgICAgICAgZGVmYXVsdCB7
>> "%TEC_B64%" echo(IEVzY3JldmVyLUF2aXNvICJPcGNhbyBpbnZhbGlkYS4iOyBQYXVzYXIgfQogICAgICAgIH0KICAg
>> "%TEC_B64%" echo(IH0gd2hpbGUgKCRvcGNhbyAtbmUgIjAiKQp9CgojID09PT09PT09PT09PT09PT09PT09PT09PT09
>> "%TEC_B64%" echo(PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PQojIE3Dk0RVTE8gMTMgLSBCQUNLVVAg
>> "%TEC_B64%" echo(VMOJQ05JQ08gRSBFWFBPUlRBw4fDlUVTCiMgPT09PT09PT09PT09PT09PT09PT09PT09PT09PT09
>> "%TEC_B64%" echo(PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09CgpmdW5jdGlvbiBNZW51LUJhY2t1cEV4cG9y
>> "%TEC_B64%" echo(dCB7CiAgICBkbyB7CiAgICAgICAgTW9zdHJhci1DYWJlY2FsaG8KICAgICAgICBXcml0ZS1Ib3N0
>> "%TEC_B64%" echo(ICI9PT0gMTMuIEJBQ0tVUCBUw4lDTklDTyBFIEVYUE9SVEHDh8OVRVMgPT09IiAtRm9yZWdyb3Vu
>> "%TEC_B64%" echo(ZENvbG9yIFllbGxvdwogICAgICAgIFdyaXRlLUhvc3QgIiIKICAgICAgICBXcml0ZS1Ib3N0ICIg
>> "%TEC_B64%" echo(MS4gRXhwb3J0YXIgbGlzdGEgZGUgcHJvZ3JhbWFzIGluc3RhbGFkb3MiCiAgICAgICAgV3JpdGUt
>> "%TEC_B64%" echo(SG9zdCAiIDIuIEV4cG9ydGFyIGxpc3RhIFdpbmdldCIKICAgICAgICBXcml0ZS1Ib3N0ICIgMy4g
>> "%TEC_B64%" echo(RXhwb3J0YXIgbGlzdGEgQ2hvY29sYXRleSIKICAgICAgICBXcml0ZS1Ib3N0ICIgNC4gRXhwb3J0
>> "%TEC_B64%" echo(YXIgZHJpdmVycyIKICAgICAgICBXcml0ZS1Ib3N0ICIgNS4gRXhwb3J0YXIgY29uZmlndXJhY2Fv
>> "%TEC_B64%" echo(IGRlIHJlZGUiCiAgICAgICAgV3JpdGUtSG9zdCAiIDYuIEV4cG9ydGFyIHN5c3RlbWluZm8iCiAg
>> "%TEC_B64%" echo(ICAgICAgV3JpdGUtSG9zdCAiIDcuIEV4cG9ydGFyIG1zaW5mbzMyIgogICAgICAgIFdyaXRlLUhv
>> "%TEC_B64%" echo(c3QgIiA4LiBFeHBvcnRhciBsaXN0YSBkZSBzZXJ2aWNvcyIKICAgICAgICBXcml0ZS1Ib3N0ICIg
>> "%TEC_B64%" echo(OS4gRXhwb3J0YXIgZXZlbnRvcyBjcml0aWNvcyIKICAgICAgICBXcml0ZS1Ib3N0ICIxMC4gRXhw
>> "%TEC_B64%" echo(b3J0YXIgbG9ncyBESVNNLCBDQlMgZSBXaW5kb3dzIFVwZGF0ZSIKICAgICAgICBXcml0ZS1Ib3N0
>> "%TEC_B64%" echo(ICIxMS4gQ3JpYXIgWklQIGNvbSByZWxhdG9yaW9zIGRlIGRpYWdub3N0aWNvIgogICAgICAgIFdy
>> "%TEC_B64%" echo(aXRlLUhvc3QgIiAwLiBWb2x0YXIgYW8gbWVudSBwcmluY2lwYWwiCiAgICAgICAgV3JpdGUtSG9z
>> "%TEC_B64%" echo(dCAiIgogICAgICAgICRvcGNhbyA9IFJlYWQtSG9zdCAiRXNjb2xoYSB1bWEgb3DDp8OjbyIKICAg
>> "%TEC_B64%" echo(ICAgICBpZiAoJG51bGwgLWVxICRvcGNhbyAtYW5kIFtDb25zb2xlXTo6SXNJbnB1dFJlZGlyZWN0
>> "%TEC_B64%" echo(ZWQpIHsgYnJlYWsgfQoKICAgICAgICBzd2l0Y2ggKCRvcGNhbykgewogICAgICAgICAgICAiMSIg
>> "%TEC_B64%" echo(ewogICAgICAgICAgICAgICAgJGFycXVpdm8gPSAiJFNjcmlwdDpFeHBvcnREaXJccHJvZ3JhbWFz
>> "%TEC_B64%" echo(LWluc3RhbGFkb3MtJFNjcmlwdDpOb21lQ29tcHV0YWRvci50eHQiCiAgICAgICAgICAgICAgICAk
>> "%TEC_B64%" echo(cHJvZ3JhbWFzID0gQCgpCiAgICAgICAgICAgICAgICAkcHJvZ3JhbWFzICs9IEdldC1JdGVtUHJv
>> "%TEC_B64%" echo(cGVydHkgIkhLTE06XFNvZnR3YXJlXE1pY3Jvc29mdFxXaW5kb3dzXEN1cnJlbnRWZXJzaW9uXFVu
>> "%TEC_B64%" echo(aW5zdGFsbFwqIiB8IFNlbGVjdC1PYmplY3QgRGlzcGxheU5hbWUsIERpc3BsYXlWZXJzaW9uLCBQ
>> "%TEC_B64%" echo(dWJsaXNoZXIKICAgICAgICAgICAgICAgICRwcm9ncmFtYXMgKz0gR2V0LUl0ZW1Qcm9wZXJ0eSAi
>> "%TEC_B64%" echo(SEtMTTpcU29mdHdhcmVcV09XNjQzMk5vZGVcTWljcm9zb2Z0XFdpbmRvd3NcQ3VycmVudFZlcnNp
>> "%TEC_B64%" echo(b25cVW5pbnN0YWxsXCoiIDI+JG51bGwgfCBTZWxlY3QtT2JqZWN0IERpc3BsYXlOYW1lLCBEaXNw
>> "%TEC_B64%" echo(bGF5VmVyc2lvbiwgUHVibGlzaGVyCiAgICAgICAgICAgICAgICBpZiAoLW5vdCAoVGVzdGFyLU1v
>> "%TEC_B64%" echo(ZG9TaW11bGFjYW8gIkV4cG9ydGFyIGxpc3RhIGRlIHByb2dyYW1hcyBpbnN0YWxhZG9zIikpIHsK
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICAkcHJvZ3JhbWFzIHwgV2hlcmUtT2JqZWN0IHsgJF8uRGlzcGxh
>> "%TEC_B64%" echo(eU5hbWUgfSB8IFNvcnQtT2JqZWN0IERpc3BsYXlOYW1lIHwgRm9ybWF0LVRhYmxlIERpc3BsYXlO
>> "%TEC_B64%" echo(YW1lLCBEaXNwbGF5VmVyc2lvbiwgUHVibGlzaGVyIC1BdXRvU2l6ZSB8IE91dC1GaWxlICRhcnF1
>> "%TEC_B64%" echo(aXZvIC1FbmNvZGluZyBVVEY4CiAgICAgICAgICAgICAgICAgICAgRXNjcmV2ZXItU3VjZXNzbyAi
>> "%TEC_B64%" echo(TGlzdGEgZGUgcHJvZ3JhbWFzIGV4cG9ydGFkYSBwYXJhICRhcnF1aXZvIgogICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgfQogICAgICAgICAgICAgICAgUGF1c2FyCiAgICAgICAgICAgIH0KICAgICAgICAgICAgIjIi
>> "%TEC_B64%" echo(IHsKICAgICAgICAgICAgICAgIGlmIChUZXN0YXItQ29tYW5kbyAid2luZ2V0IikgewogICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICRhcnF1aXZvID0gIiRTY3JpcHQ6RXhwb3J0RGlyXHdpbmdldC1hcHBzLSRT
>> "%TEC_B64%" echo(Y3JpcHQ6Tm9tZUNvbXB1dGFkb3IuanNvbiIKICAgICAgICAgICAgICAgICAgICAkbnVsbCA9IEV4
>> "%TEC_B64%" echo(ZWN1dGFyLUNvbWFuZG8gLUNvbWFuZG8gIndpbmdldCBleHBvcnQgLW8gJGFycXVpdm8iIC1EZXNj
>> "%TEC_B64%" echo(cmljYW8gIkV4cG9ydGFyIGxpc3RhIFdpbmdldCIKICAgICAgICAgICAgICAgICAgICBpZiAoJFNj
>> "%TEC_B64%" echo(cmlwdDpEcnlSdW4gLW9yICRMQVNURVhJVENPREUgLWVxIDApIHsgRXNjcmV2ZXItU3VjZXNzbyAi
>> "%TEC_B64%" echo(TGlzdGEgV2luZ2V0IGV4cG9ydGFkYSBwYXJhICRhcnF1aXZvIiB9IGVsc2UgeyBFc2NyZXZlci1F
>> "%TEC_B64%" echo(cnJvICJGYWxoYSBhbyBleHBvcnRhciBsaXN0YSBXaW5nZXQgKGNvZGlnbyAkTEFTVEVYSVRDT0RF
>> "%TEC_B64%" echo(KS4iIH0KICAgICAgICAgICAgICAgIH0gZWxzZSB7CiAgICAgICAgICAgICAgICAgICAgRXNjcmV2
>> "%TEC_B64%" echo(ZXItRXJybyAiV2luZ2V0IG5hbyBlc3RhIGluc3RhbGFkby4iCiAgICAgICAgICAgICAgICB9CiAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICBQYXVzYXIKICAgICAgICAgICAgfQogICAgICAgICAgICAiMyIgewogICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgaWYgKFRlc3Rhci1Db21hbmRvICJjaG9jbyIpIHsKICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAkYXJxdWl2byA9ICIkU2NyaXB0OkV4cG9ydERpclxjaG9jb2xhdGV5LXBhY290ZXMtJFNj
>> "%TEC_B64%" echo(cmlwdDpOb21lQ29tcHV0YWRvci50eHQiCiAgICAgICAgICAgICAgICAgICAgaWYgKC1ub3QgKFRl
>> "%TEC_B64%" echo(c3Rhci1Nb2RvU2ltdWxhY2FvICJFeHBvcnRhciBsaXN0YSBDaG9jb2xhdGV5IikpIHsKICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgY2hvY28gbGlzdCAtLWxvY2FsLW9ubHkgfCBPdXQtRmlsZSAkYXJx
>> "%TEC_B64%" echo(dWl2byAtRW5jb2RpbmcgVVRGOAogICAgICAgICAgICAgICAgICAgICAgICBFc2NyZXZlci1TdWNl
>> "%TEC_B64%" echo(c3NvICJMaXN0YSBDaG9jb2xhdGV5IGV4cG9ydGFkYSBwYXJhICRhcnF1aXZvIgogICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgIH0KICAgICAgICAgICAgICAgIH0gZWxzZSB7CiAgICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(RXNjcmV2ZXItRXJybyAiQ2hvY29sYXRleSBuYW8gZXN0YSBpbnN0YWxhZG8uIgogICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgfQogICAgICAgICAgICAgICAgUGF1c2FyCiAgICAgICAgICAgIH0KICAgICAgICAgICAg
>> "%TEC_B64%" echo(IjQiIHsKICAgICAgICAgICAgICAgIGlmIChDb25maXJtYXItQWNhbyAiRGVzZWphIGV4cG9ydGFy
>> "%TEC_B64%" echo(IHRvZG9zIG9zIGRyaXZlcnM/IElzc28gcG9kZSBnZXJhciB1bWEgZ3JhbmRlIHF1YW50aWRhZGUg
>> "%TEC_B64%" echo(ZGUgZGFkb3MuIikgewogICAgICAgICAgICAgICAgICAgIGlmIChUZXN0YXItRXNwYWNvRGlzY28g
>> "%TEC_B64%" echo(LUNhbWluaG8gJFNjcmlwdDpCYWNrdXBEaXIgLU1pbmltb01CIDEwMDApIHsKICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgJHBhc3RhRHJpdmVycyA9ICIkU2NyaXB0OkJhY2t1cERpclxkcml2ZXJzLSRT
>> "%TEC_B64%" echo(Y3JpcHQ6Tm9tZUNvbXB1dGFkb3ItJChHZXQtRGF0ZSAtRm9ybWF0ICd5eXl5TU1kZC1ISG1tc3Mn
>> "%TEC_B64%" echo(KSIKICAgICAgICAgICAgICAgICAgICAgICAgaWYgKC1ub3QgKFRlc3Rhci1Nb2RvU2ltdWxhY2Fv
>> "%TEC_B64%" echo(ICJFeHBvcnRhciBkcml2ZXJzIGNvbSBwbnB1dGlsIikpIHsKICAgICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgIE5ldy1JdGVtIC1QYXRoICRwYXN0YURyaXZlcnMgLUl0ZW1UeXBlIERpcmVjdG9yeSAt
>> "%TEC_B64%" echo(Rm9yY2UgfCBPdXQtTnVsbAogICAgICAgICAgICAgICAgICAgICAgICAgICAgJG51bGwgPSBFeGVj
>> "%TEC_B64%" echo(dXRhci1Db21hbmRvIC1Db21hbmRvICJwbnB1dGlsIC9leHBvcnQtZHJpdmVyICogJHBhc3RhRHJp
>> "%TEC_B64%" echo(dmVycyIgLURlc2NyaWNhbyAiRXhwb3J0YXIgZHJpdmVycyAocG5wdXRpbCkiCiAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICBpZiAoJExBU1RFWElUQ09ERSAtZXEgMCkgeyBFc2NyZXZlci1TdWNl
>> "%TEC_B64%" echo(c3NvICJEcml2ZXJzIGV4cG9ydGFkb3MgcGFyYSAkcGFzdGFEcml2ZXJzIiB9IGVsc2UgeyBFc2Ny
>> "%TEC_B64%" echo(ZXZlci1FcnJvICJGYWxoYSBhbyBleHBvcnRhciBkcml2ZXJzIChjb2RpZ28gJExBU1RFWElUQ09E
>> "%TEC_B64%" echo(RSkuIiB9CiAgICAgICAgICAgICAgICAgICAgICAgIH0KICAgICAgICAgICAgICAgICAgICB9CiAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICB9CiAgICAgICAgICAgICAgICBQYXVzYXIKICAgICAgICAgICAgfQogICAg
>> "%TEC_B64%" echo(ICAgICAgICAiNSIgewogICAgICAgICAgICAgICAgJGFycXVpdm8gPSAiJFNjcmlwdDpFeHBvcnRE
>> "%TEC_B64%" echo(aXJcY29uZmlnLXJlZGUtJFNjcmlwdDpOb21lQ29tcHV0YWRvci50eHQiCiAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICBpZiAoLW5vdCAoVGVzdGFyLU1vZG9TaW11bGFjYW8gIkV4cG9ydGFyIGNvbmZpZ3VyYWNhbyBk
>> "%TEC_B64%" echo(ZSByZWRlIikpIHsKICAgICAgICAgICAgICAgICAgICBHZXQtTmV0SVBDb25maWd1cmF0aW9uIHwg
>> "%TEC_B64%" echo(T3V0LUZpbGUgJGFycXVpdm8gLUVuY29kaW5nIFVURjgKICAgICAgICAgICAgICAgICAgICBFc2Ny
>> "%TEC_B64%" echo(ZXZlci1TdWNlc3NvICJDb25maWd1cmFjYW8gZGUgcmVkZSBleHBvcnRhZGEgcGFyYSAkYXJxdWl2
>> "%TEC_B64%" echo(byIKICAgICAgICAgICAgICAgIH0KICAgICAgICAgICAgICAgIFBhdXNhcgogICAgICAgICAgICB9
>> "%TEC_B64%" echo(CiAgICAgICAgICAgICI2IiB7CiAgICAgICAgICAgICAgICAkYXJxdWl2byA9ICIkU2NyaXB0OkV4
>> "%TEC_B64%" echo(cG9ydERpclxzeXN0ZW1pbmZvLSRTY3JpcHQ6Tm9tZUNvbXB1dGFkb3IudHh0IgogICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgaWYgKC1ub3QgKFRlc3Rhci1Nb2RvU2ltdWxhY2FvICJFeHBvcnRhciBzeXN0ZW1pbmZv
>> "%TEC_B64%" echo(IikpIHsKICAgICAgICAgICAgICAgICAgICBzeXN0ZW1pbmZvIHwgT3V0LUZpbGUgJGFycXVpdm8g
>> "%TEC_B64%" echo(LUVuY29kaW5nIFVURjgKICAgICAgICAgICAgICAgICAgICBFc2NyZXZlci1TdWNlc3NvICJTeXN0
>> "%TEC_B64%" echo(ZW1pbmZvIGV4cG9ydGFkbyBwYXJhICRhcnF1aXZvIgogICAgICAgICAgICAgICAgfQogICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgUGF1c2FyCiAgICAgICAgICAgIH0KICAgICAgICAgICAgIjciIHsKICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICRhcnF1aXZvID0gIiRTY3JpcHQ6RXhwb3J0RGlyXG1zaW5mbzMyLSRTY3JpcHQ6Tm9t
>> "%TEC_B64%" echo(ZUNvbXB1dGFkb3IubmZvIgogICAgICAgICAgICAgICAgRXNjcmV2ZXItSW5mbyAiRXhwb3J0YW5k
>> "%TEC_B64%" echo(byBtc2luZm8zMiAocG9kZSBsZXZhciBhdGUgMTIwIHNlZ3VuZG9zKS4uLiIKICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgIGlmICgtbm90IChUZXN0YXItTW9kb1NpbXVsYWNhbyAiRXhwb3J0YXIgbXNpbmZvMzIiKSkg
>> "%TEC_B64%" echo(ewogICAgICAgICAgICAgICAgJHByb2MgPSBTdGFydC1Qcm9jZXNzIC1GaWxlUGF0aCBtc2luZm8z
>> "%TEC_B64%" echo(Mi5leGUgLUFyZ3VtZW50TGlzdCAiL25mbyBgIiRhcnF1aXZvYCIiIC1QYXNzVGhydSAtV2luZG93
>> "%TEC_B64%" echo(U3R5bGUgTWluaW1pemVkCiAgICAgICAgICAgICAgICAkdGVtcG9Fc3BlcmEgPSAwCiAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICB3aGlsZSAoLW5vdCAkcHJvYy5IYXNFeGl0ZWQgLWFuZCAkdGVtcG9Fc3BlcmEgLWx0
>> "%TEC_B64%" echo(IDEyMCkgewogICAgICAgICAgICAgICAgICAgIFN0YXJ0LVNsZWVwIC1TZWNvbmRzIDEKICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAkdGVtcG9Fc3BlcmErKwogICAgICAgICAgICAgICAgfQogICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgaWYgKC1ub3QgJHByb2MuSGFzRXhpdGVkKSB7CiAgICAgICAgICAgICAgICAgICAgJHBy
>> "%TEC_B64%" echo(b2MuQ2xvc2VNYWluV2luZG93KCkgfCBPdXQtTnVsbAogICAgICAgICAgICAgICAgICAgIFN0YXJ0
>> "%TEC_B64%" echo(LVNsZWVwIC1TZWNvbmRzIDIKICAgICAgICAgICAgICAgICAgICBpZiAoLW5vdCAkcHJvYy5IYXNF
>> "%TEC_B64%" echo(eGl0ZWQpIHsgJHByb2MuS2lsbCgpIH0KICAgICAgICAgICAgICAgICAgICBFc2NyZXZlci1Bdmlz
>> "%TEC_B64%" echo(byAiRXhwb3J0YWNhbyBtc2luZm8zMiBleGNlZGV1IG8gdGVtcG8gbGltaXRlICgxMjBzKSBlIGZv
>> "%TEC_B64%" echo(aSBlbmNlcnJhZGEuIgogICAgICAgICAgICAgICAgfSBlbHNlIHsKICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICBFc2NyZXZlci1TdWNlc3NvICJtc2luZm8zMiBleHBvcnRhZG8gcGFyYSAkYXJxdWl2byIKICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgIH0KICAgICAgICAgICAgICAgIH0KICAgICAgICAgICAgICAgIFBhdXNhcgog
>> "%TEC_B64%" echo(ICAgICAgICAgICB9CiAgICAgICAgICAgICI4IiB7CiAgICAgICAgICAgICAgICAkYXJxdWl2byA9
>> "%TEC_B64%" echo(ICIkU2NyaXB0OkV4cG9ydERpclxzZXJ2aWNvcy0kU2NyaXB0Ok5vbWVDb21wdXRhZG9yLmNzdiIK
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgIGlmICgtbm90IChUZXN0YXItTW9kb1NpbXVsYWNhbyAiRXhwb3J0YXIg
>> "%TEC_B64%" echo(bGlzdGEgZGUgc2Vydmljb3MiKSkgewogICAgICAgICAgICAgICAgICAgIEdldC1TZXJ2aWNlIHwg
>> "%TEC_B64%" echo(U2VsZWN0LU9iamVjdCBOYW1lLCBEaXNwbGF5TmFtZSwgU3RhdHVzLCBTdGFydFR5cGUgfCBFeHBv
>> "%TEC_B64%" echo(cnQtQ3N2ICRhcnF1aXZvIC1Ob1R5cGVJbmZvcm1hdGlvbiAtRW5jb2RpbmcgVVRGOAogICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgIEVzY3JldmVyLVN1Y2Vzc28gIkxpc3RhIGRlIHNlcnZpY29zIGV4cG9ydGFk
>> "%TEC_B64%" echo(YSBwYXJhICRhcnF1aXZvIgogICAgICAgICAgICAgICAgfQogICAgICAgICAgICAgICAgUGF1c2Fy
>> "%TEC_B64%" echo(CiAgICAgICAgICAgIH0KICAgICAgICAgICAgIjkiIHsKICAgICAgICAgICAgICAgICRhcnF1aXZv
>> "%TEC_B64%" echo(ID0gIiRTY3JpcHQ6RXhwb3J0RGlyXGV2ZW50b3MtY3JpdGljb3MtJFNjcmlwdDpOb21lQ29tcHV0
>> "%TEC_B64%" echo(YWRvci5jc3YiCiAgICAgICAgICAgICAgICBpZiAoLW5vdCAoVGVzdGFyLU1vZG9TaW11bGFjYW8g
>> "%TEC_B64%" echo(IkV4cG9ydGFyIGV2ZW50b3MgY3JpdGljb3MiKSkgewogICAgICAgICAgICAgICAgICAgIEdldC1X
>> "%TEC_B64%" echo(aW5FdmVudCAtRmlsdGVySGFzaHRhYmxlIEB7TG9nTmFtZSA9ICJTeXN0ZW0iOyBMZXZlbCA9IDEg
>> "%TEC_B64%" echo(fSAtTWF4RXZlbnRzIDEwMCAtRXJyb3JBY3Rpb24gU2lsZW50bHlDb250aW51ZSB8IFNlbGVjdC1P
>> "%TEC_B64%" echo(YmplY3QgVGltZUNyZWF0ZWQsIElkLCBQcm92aWRlck5hbWUsIE1lc3NhZ2UgfCBFeHBvcnQtQ3N2
>> "%TEC_B64%" echo(ICRhcnF1aXZvIC1Ob1R5cGVJbmZvcm1hdGlvbiAtRW5jb2RpbmcgVVRGOAogICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgIEVzY3JldmVyLVN1Y2Vzc28gIkV2ZW50b3MgY3JpdGljb3MgZXhwb3J0YWRvcyBwYXJh
>> "%TEC_B64%" echo(ICRhcnF1aXZvIgogICAgICAgICAgICAgICAgfQogICAgICAgICAgICAgICAgUGF1c2FyCiAgICAg
>> "%TEC_B64%" echo(ICAgICAgIH0KICAgICAgICAgICAgIjEwIiB7CiAgICAgICAgICAgICAgICAkcGFzdGFMb2dzID0g
>> "%TEC_B64%" echo(IiRTY3JpcHQ6QmFja3VwRGlyXGxvZ3Mtc2lzdGVtYS0kU2NyaXB0Ok5vbWVDb21wdXRhZG9yLSQo
>> "%TEC_B64%" echo(R2V0LURhdGUgLUZvcm1hdCAneXl5eU1NZGQtSEhtbXNzJykiCiAgICAgICAgICAgICAgICBpZiAo
>> "%TEC_B64%" echo(LW5vdCAoVGVzdGFyLU1vZG9TaW11bGFjYW8gIkV4cG9ydGFyIGxvZ3MgRElTTSwgQ0JTIGUgV2lu
>> "%TEC_B64%" echo(ZG93cyBVcGRhdGUiKSkgewogICAgICAgICAgICAgICAgTmV3LUl0ZW0gLVBhdGggJHBhc3RhTG9n
>> "%TEC_B64%" echo(cyAtSXRlbVR5cGUgRGlyZWN0b3J5IC1Gb3JjZSB8IE91dC1OdWxsCiAgICAgICAgICAgICAgICBp
>> "%TEC_B64%" echo(ZiAoVGVzdC1QYXRoICJDOlxXaW5kb3dzXExvZ3NcQ0JTXENCUy5sb2ciKSB7CiAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgQ29weS1JdGVtICJDOlxXaW5kb3dzXExvZ3NcQ0JTXENCUy5sb2ciICIkcGFzdGFM
>> "%TEC_B64%" echo(b2dzXENCUy5sb2ciCiAgICAgICAgICAgICAgICB9CiAgICAgICAgICAgICAgICBpZiAoVGVzdC1Q
>> "%TEC_B64%" echo(YXRoICJDOlxXaW5kb3dzXExvZ3NcRElTTVxkaXNtLmxvZyIpIHsKICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICBDb3B5LUl0ZW0gIkM6XFdpbmRvd3NcTG9nc1xESVNNXGRpc20ubG9nIiAiJHBhc3RhTG9nc1xk
>> "%TEC_B64%" echo(aXNtLmxvZyIKICAgICAgICAgICAgICAgIH0KICAgICAgICAgICAgICAgIGlmIChUZXN0LVBhdGgg
>> "%TEC_B64%" echo(IkM6XFdpbmRvd3NcTG9nc1xXaW5kb3dzVXBkYXRlIikgewogICAgICAgICAgICAgICAgICAgIENv
>> "%TEC_B64%" echo(cHktSXRlbSAiQzpcV2luZG93c1xMb2dzXFdpbmRvd3NVcGRhdGVcKi5ldGwiICIkcGFzdGFMb2dz
>> "%TEC_B64%" echo(XCIgLUVycm9yQWN0aW9uIFNpbGVudGx5Q29udGludWUKICAgICAgICAgICAgICAgIH0KICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgIGlmIChUZXN0LVBhdGggIiRTY3JpcHQ6V1VMb2dGaWxlIikgewogICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgIENvcHktSXRlbSAiJFNjcmlwdDpXVUxvZ0ZpbGUiICIkcGFzdGFMb2dzXCIKICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgIH0KICAgICAgICAgICAgICAgIEVzY3JldmVyLVN1Y2Vzc28gIkxvZ3MgY29w
>> "%TEC_B64%" echo(aWFkb3MgcGFyYSAkcGFzdGFMb2dzIgogICAgICAgICAgICAgICAgfQogICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(UGF1c2FyCiAgICAgICAgICAgIH0KICAgICAgICAgICAgIjExIiB7CiAgICAgICAgICAgICAgICBF
>> "%TEC_B64%" echo(c2NyZXZlci1JbmZvICJDcmlhbmRvIHBhY290ZSBaSVAgY29tIHJlbGF0b3Jpb3MsIGxvZ3MgZSBi
>> "%TEC_B64%" echo(YWNrdXBzLi4uIgogICAgICAgICAgICAgICAgaWYgKFRlc3Rhci1Fc3BhY29EaXNjbyAtQ2FtaW5o
>> "%TEC_B64%" echo(byAkU2NyaXB0OkJhY2t1cERpciAtTWluaW1vTUIgMjAwKSB7CiAgICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(JGFycXVpdm9aaXAgPSAiJFNjcmlwdDpCYWNrdXBEaXJcZGlhZ25vc3RpY28tJFNjcmlwdDpOb21l
>> "%TEC_B64%" echo(Q29tcHV0YWRvci0kKEdldC1EYXRlIC1Gb3JtYXQgJ3l5eXlNTWRkLUhIbW1zcycpLnppcCIKICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAkdGVtcFppcERpciA9ICIkZW52OlRFTVBcemlwLWRpYWctJCgoR2V0
>> "%TEC_B64%" echo(LURhdGUpLlRpY2tzKSIKICAgICAgICAgICAgICAgICAgICB0cnkgewogICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICBOZXctSXRlbSAtSXRlbVR5cGUgRGlyZWN0b3J5IC1QYXRoICR0ZW1wWmlwRGlyIC1G
>> "%TEC_B64%" echo(b3JjZSAtRXJyb3JBY3Rpb24gU3RvcCB8IE91dC1OdWxsCiAgICAgICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICRwYXN0YXNaaXAgPSBAKAogICAgICAgICAgICAgICAgICAgICAgICAgICAgQHtPcmlnZW0gPSAk
>> "%TEC_B64%" echo(U2NyaXB0OlJlcG9ydERpcjsgTm9tZSA9ICJSZWxhdG9yaW9zIn0sCiAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICBAe09yaWdlbSA9ICRTY3JpcHQ6TG9nRGlyOyBOb21lID0gIkxvZ3MifSwKICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICAgICAgIEB7T3JpZ2VtID0gJFNjcmlwdDpCYWNrdXBEaXI7IE5v
>> "%TEC_B64%" echo(bWUgPSAiQmFja3VwIn0sCiAgICAgICAgICAgICAgICAgICAgICAgICAgICBAe09yaWdlbSA9ICRT
>> "%TEC_B64%" echo(Y3JpcHQ6RXhwb3J0RGlyOyBOb21lID0gIkV4cG9ydGFkb3MifQogICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICApCiAgICAgICAgICAgICAgICAgICAgICAgIGZvcmVhY2ggKCRwIGluICRwYXN0YXNaaXAp
>> "%TEC_B64%" echo(IHsKICAgICAgICAgICAgICAgICAgICAgICAgICAgIGlmIChUZXN0LVBhdGggJHAuT3JpZ2VtKSB7
>> "%TEC_B64%" echo(CiAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgaWYgKCRwLk5vbWUgLWVxICJCYWNrdXAi
>> "%TEC_B64%" echo(KSB7CiAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICMgZXZpdGEgcmVjdXJzYW86
>> "%TEC_B64%" echo(IFpJUHMgZGUgZGlhZ25vc3RpY28gYW50ZXJpb3JlcyBuYW8gZW50cmFtIG5vIG5vdm8gcGFjb3Rl
>> "%TEC_B64%" echo(CiAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgIENvcHktSXRlbSAtUGF0aCAiJCgk
>> "%TEC_B64%" echo(cC5PcmlnZW0pXCoiIC1EZXN0aW5hdGlvbiAiJHRlbXBaaXBEaXJcJCgkcC5Ob21lKSIgLVJlY3Vy
>> "%TEC_B64%" echo(c2UgLUZvcmNlIC1FeGNsdWRlICIqLnppcCIgLUVycm9yQWN0aW9uIFNpbGVudGx5Q29udGludWUK
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICB9IGVsc2UgewogICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICBDb3B5LUl0ZW0gLVBhdGggIiQoJHAuT3JpZ2VtKVwqIiAtRGVz
>> "%TEC_B64%" echo(dGluYXRpb24gIiR0ZW1wWmlwRGlyXCQoJHAuTm9tZSkiIC1SZWN1cnNlIC1Gb3JjZSAtRXJyb3JB
>> "%TEC_B64%" echo(Y3Rpb24gU2lsZW50bHlDb250aW51ZQogICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgIH0K
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICAgICAgICAgIH0KICAgICAgICAgICAgICAgICAgICAgICAgfQog
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICAgICBpZiAoLW5vdCAoVGVzdGFyLU1vZG9TaW11bGFjYW8gIkNy
>> "%TEC_B64%" echo(aWFyIFpJUCBkZSBkaWFnbm9zdGljbyIpKSB7CiAgICAgICAgICAgICAgICAgICAgICAgICAgICBD
>> "%TEC_B64%" echo(b21wcmVzcy1BcmNoaXZlIC1QYXRoICIkdGVtcFppcERpclwqIiAtRGVzdGluYXRpb25QYXRoICRh
>> "%TEC_B64%" echo(cnF1aXZvWmlwIC1Gb3JjZQogICAgICAgICAgICAgICAgICAgICAgICAgICAgRXNjcmV2ZXItU3Vj
>> "%TEC_B64%" echo(ZXNzbyAiUGFjb3RlIFpJUCBjcmlhZG8gZW0gJGFycXVpdm9aaXAiCiAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgIH0KICAgICAgICAgICAgICAgICAgICB9IGNhdGNoIHsKICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgRXNjcmV2ZXItRXJybyAiRmFsaGEgYW8gY3JpYXIgWklQOiAkKCRfLkV4Y2VwdGlvbi5N
>> "%TEC_B64%" echo(ZXNzYWdlKSIKICAgICAgICAgICAgICAgICAgICB9IGZpbmFsbHkgewogICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICBSZW1vdmUtSXRlbSAkdGVtcFppcERpciAtUmVjdXJzZSAtRm9yY2UgLUVycm9yQWN0
>> "%TEC_B64%" echo(aW9uIFNpbGVudGx5Q29udGludWUKICAgICAgICAgICAgICAgICAgICB9CiAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICB9CiAgICAgICAgICAgICAgICBQYXVzYXIKICAgICAgICAgICAgfQogICAgICAgICAgICBkZWZh
>> "%TEC_B64%" echo(dWx0IHsgRXNjcmV2ZXItQXZpc28gIk9wY2FvIGludmFsaWRhLiI7IFBhdXNhciB9CiAgICAgICAg
>> "%TEC_B64%" echo(fQogICAgfSB3aGlsZSAoJG9wY2FvIC1uZSAiMCIpCn0KCiMgPT09PT09PT09PT09PT09PT09PT09
>> "%TEC_B64%" echo(PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09CiMgTcOTRFVMTyAxNCAtIFJF
>> "%TEC_B64%" echo(TEFUw5NSSU8gQ09NUExFVE8KIyA9PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09
>> "%TEC_B64%" echo(PT09PT09PT09PT09PT09PT09PT09PT0KCmZ1bmN0aW9uIE1lbnUtUmVsYXRvcmlvQ29tcGxldG8g
>> "%TEC_B64%" echo(ewogICAgTW9zdHJhci1DYWJlY2FsaG8KICAgIFdyaXRlLUhvc3QgIj09PSAxNC4gUkVMQVTDk1JJ
>> "%TEC_B64%" echo(TyBDT01QTEVUTyBETyBTSVNURU1BID09PSIgLUZvcmVncm91bmRDb2xvciBZZWxsb3cKICAgIFdy
>> "%TEC_B64%" echo(aXRlLUhvc3QgIiIKICAgIEVzY3JldmVyLUluZm8gIkdlcmFuZG8gcmVsYXRvcmlvIGNvbXBsZXRv
>> "%TEC_B64%" echo(Li4uIElzc28gcG9kZSBsZXZhciBhbGd1bnMgc2VndW5kb3MuIgoKICAgICRkYXRhUmVsYXRvcmlv
>> "%TEC_B64%" echo(ID0gR2V0LURhdGUgLUZvcm1hdCAieXl5eS1NTS1kZCBISDptbTpzcyIKICAgICRkYXRhQXJxdWl2
>> "%TEC_B64%" echo(byA9IEdldC1EYXRlIC1Gb3JtYXQgInl5eXlNTWRkLUhIbW1zcyIKICAgICRhcnF1aXZvUmVsYXRv
>> "%TEC_B64%" echo(cmlvID0gIiRTY3JpcHQ6UmVwb3J0RGlyXHJlbGF0b3Jpby1tYW51dGVuY2FvLSRTY3JpcHQ6Tm9t
>> "%TEC_B64%" echo(ZUNvbXB1dGFkb3ItJGRhdGFBcnF1aXZvLnR4dCIKCiAgICAkcmVsYXRvcmlvID0gQCIKCj09PT09
>> "%TEC_B64%" echo(PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT0KUkVMQVRPUklPIENPTVBMRVRPIERF
>> "%TEC_B64%" echo(IE1BTlVURU5DQU8KPT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PQpEYXRh
>> "%TEC_B64%" echo(IGUgaG9yYSAgICAgIDogJGRhdGFSZWxhdG9yaW8KTm9tZSBkbyBjb21wdXRhZG9yOiAkU2NyaXB0
>> "%TEC_B64%" echo(Ok5vbWVDb21wdXRhZG9yClVzdWFyaW8gYXR1YWwgICAgOiAkU2NyaXB0OlVzdWFyaW9Mb2dhZG8K
>> "%TEC_B64%" echo(V2luZG93cyAgICAgICAgICA6ICRTY3JpcHQ6V2luZG93c1ZlcnNhbwpCdWlsZCAgICAgICAgICAg
>> "%TEC_B64%" echo(IDogJFNjcmlwdDpXaW5kb3dzQnVpbGQKQXJxdWl0ZXR1cmEgICAgICA6ICRTY3JpcHQ6V2luZG93
>> "%TEC_B64%" echo(c0FycXVpdGV0dXJhIGJpdHMKCj09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09
>> "%TEC_B64%" echo(PT0KSEFSRFdBUkUKPT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PQoiQAog
>> "%TEC_B64%" echo(ICAgdHJ5IHsKICAgICAgICAkbW9kZWxvID0gR2V0LUNpbUluc3RhbmNlIC1DbGFzc05hbWUgV2lu
>> "%TEC_B64%" echo(MzJfQ29tcHV0ZXJTeXN0ZW0gLUVycm9yQWN0aW9uIFN0b3AKICAgICAgICAkcmVsYXRvcmlvICs9
>> "%TEC_B64%" echo(ICJgbkZhYnJpY2FudGUgOiAkKCRtb2RlbG8uTWFudWZhY3R1cmVyKSIKICAgICAgICAkcmVsYXRv
>> "%TEC_B64%" echo(cmlvICs9ICJgbk1vZGVsbyAgICA6ICQoJG1vZGVsby5Nb2RlbCkiCiAgICB9IGNhdGNoIHsKICAg
>> "%TEC_B64%" echo(ICAgICAkcmVsYXRvcmlvICs9ICJgbkZhYnJpY2FudGUgOiAobmFvIGRpc3Bvbml2ZWwpIgogICAg
>> "%TEC_B64%" echo(ICAgICRyZWxhdG9yaW8gKz0gImBuTW9kZWxvICAgIDogKG5hbyBkaXNwb25pdmVsKSIKICAgIH0K
>> "%TEC_B64%" echo(CiAgICB0cnkgewogICAgICAgICRiaW9zID0gR2V0LUNpbUluc3RhbmNlIC1DbGFzc05hbWUgV2lu
>> "%TEC_B64%" echo(MzJfQklPUyAtRXJyb3JBY3Rpb24gU3RvcAogICAgICAgICRyZWxhdG9yaW8gKz0gImBuU2VyaWFs
>> "%TEC_B64%" echo(L1NlcnZpY2UgVGFnOiAkKCRiaW9zLlNlcmlhbE51bWJlcikiCiAgICAgICAgJHJlbGF0b3JpbyAr
>> "%TEC_B64%" echo(PSAiYG5CSU9TL1VFRkkgOiAkKCRiaW9zLlNNQklPU0JJT1NWZXJzaW9uKSIKICAgIH0gY2F0Y2gg
>> "%TEC_B64%" echo(ewogICAgICAgICRyZWxhdG9yaW8gKz0gImBuU2VyaWFsL1NlcnZpY2UgVGFnOiAobmFvIGRpc3Bv
>> "%TEC_B64%" echo(bml2ZWwpIgogICAgICAgICRyZWxhdG9yaW8gKz0gImBuQklPUy9VRUZJIDogKG5hbyBkaXNwb25p
>> "%TEC_B64%" echo(dmVsKSIKICAgIH0KCiAgICB0cnkgewogICAgICAgICRwcm9jID0gR2V0LUNpbUluc3RhbmNlIC1D
>> "%TEC_B64%" echo(bGFzc05hbWUgV2luMzJfUHJvY2Vzc29yIC1FcnJvckFjdGlvbiBTdG9wCiAgICAgICAgJHJlbGF0
>> "%TEC_B64%" echo(b3JpbyArPSAiYG5Qcm9jZXNzYWRvcjogJCgkcHJvYy5OYW1lKSIKICAgICAgICAkcmVsYXRvcmlv
>> "%TEC_B64%" echo(ICs9ICJgbk51Y2xlb3MgICAgOiAkKCRwcm9jLk51bWJlck9mQ29yZXMpIgogICAgfSBjYXRjaCB7
>> "%TEC_B64%" echo(CiAgICAgICAgJHJlbGF0b3JpbyArPSAiYG5Qcm9jZXNzYWRvcjogKG5hbyBkaXNwb25pdmVsKSIK
>> "%TEC_B64%" echo(ICAgICAgICAkcmVsYXRvcmlvICs9ICJgbk51Y2xlb3MgICAgOiAobmFvIGRpc3Bvbml2ZWwpIgog
>> "%TEC_B64%" echo(ICAgfQoKICAgIHRyeSB7CiAgICAgICAgJG1lbSA9IEdldC1DaW1JbnN0YW5jZSAtQ2xhc3NOYW1l
>> "%TEC_B64%" echo(IFdpbjMyX0NvbXB1dGVyU3lzdGVtIC1FcnJvckFjdGlvbiBTdG9wCiAgICAgICAgJHJlbGF0b3Jp
>> "%TEC_B64%" echo(byArPSAiYG5SQU0gdG90YWwgIDogJChbbWF0aF06OlJvdW5kKCRtZW0uVG90YWxQaHlzaWNhbE1l
>> "%TEC_B64%" echo(bW9yeSAvIDFHQiwgMikpIEdCIgogICAgfSBjYXRjaCB7CiAgICAgICAgJHJlbGF0b3JpbyArPSAi
>> "%TEC_B64%" echo(YG5SQU0gdG90YWwgIDogKG5hbyBkaXNwb25pdmVsKSIKICAgIH0KCiAgICAkcmVsYXRvcmlvICs9
>> "%TEC_B64%" echo(ICJgbmBuPT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PSIKICAgICRyZWxh
>> "%TEC_B64%" echo(dG9yaW8gKz0gImBuRElTQ09TIEUgQVJNQVpFTkFNRU5UTyIKICAgICRyZWxhdG9yaW8gKz0gImBu
>> "%TEC_B64%" echo(PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PSIKICAgIHRyeSB7CiAgICAg
>> "%TEC_B64%" echo(ICAgJHJlbGF0b3JpbyArPSAiYG5gbkRpc2NvcyBmaXNpY29zOmBuIgogICAgICAgICRyZWxhdG9y
>> "%TEC_B64%" echo(aW8gKz0gKEdldC1QaHlzaWNhbERpc2sgLUVycm9yQWN0aW9uIFN0b3AgfCBGb3JtYXQtVGFibGUg
>> "%TEC_B64%" echo(RnJpZW5kbHlOYW1lLCBIZWFsdGhTdGF0dXMsIE9wZXJhdGlvbmFsU3RhdHVzLCBTaXplIHwgT3V0
>> "%TEC_B64%" echo(LVN0cmluZykKICAgIH0gY2F0Y2ggewogICAgICAgICRyZWxhdG9yaW8gKz0gImBuYG5EaXNjb3Mg
>> "%TEC_B64%" echo(ZmlzaWNvczogbW9kdWxvIFN0b3JhZ2UgbmFvIGRpc3Bvbml2ZWwuYG4iCiAgICAgICAgJHJlbGF0
>> "%TEC_B64%" echo(b3JpbyArPSAoR2V0LURpc2sgLUVycm9yQWN0aW9uIFNpbGVudGx5Q29udGludWUgfCBGb3JtYXQt
>> "%TEC_B64%" echo(VGFibGUgTnVtYmVyLCBGcmllbmRseU5hbWUsIEhlYWx0aFN0YXR1cywgT3BlcmF0aW9uYWxTdGF0
>> "%TEC_B64%" echo(dXMsIFNpemUgfCBPdXQtU3RyaW5nKQogICAgfQogICAgdHJ5IHsKICAgICAgICAkcmVsYXRvcmlv
>> "%TEC_B64%" echo(ICs9ICJgblZvbHVtZXM6YG4iCiAgICAgICAgJHJlbGF0b3JpbyArPSAoR2V0LVZvbHVtZSAtRXJy
>> "%TEC_B64%" echo(b3JBY3Rpb24gU3RvcCB8IEZvcm1hdC1UYWJsZSBEcml2ZUxldHRlciwgRmlsZVN5c3RlbSwgQHtO
>> "%TEC_B64%" echo(PSJMaXZyZShHQikiO0U9e1ttYXRoXTo6Um91bmQoJF8uU2l6ZVJlbWFpbmluZy8xR0IsMil9fSwg
>> "%TEC_B64%" echo(QHtOPSJUb3RhbChHQikiO0U9e1ttYXRoXTo6Um91bmQoJF8uU2l6ZS8xR0IsMil9fSB8IE91dC1T
>> "%TEC_B64%" echo(dHJpbmcpCiAgICB9IGNhdGNoIHsKICAgICAgICAkcmVsYXRvcmlvICs9ICJgblZvbHVtZXM6IG1v
>> "%TEC_B64%" echo(ZHVsbyBTdG9yYWdlIG5hbyBkaXNwb25pdmVsLmBuIgogICAgfQoKICAgICRyZWxhdG9yaW8gKz0g
>> "%TEC_B64%" echo(ImBuPT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PSIKICAgICRyZWxhdG9y
>> "%TEC_B64%" echo(aW8gKz0gImBuUkVERSIKICAgICRyZWxhdG9yaW8gKz0gImBuPT09PT09PT09PT09PT09PT09PT09
>> "%TEC_B64%" echo(PT09PT09PT09PT09PT09PT09PSIKICAgICRyZWxhdG9yaW8gKz0gImBuYG5Db25maWd1cmFjYW8g
>> "%TEC_B64%" echo(SVA6YG4iCiAgICAkcmVsYXRvcmlvICs9IChHZXQtTmV0SVBDb25maWd1cmF0aW9uIHwgT3V0LVN0
>> "%TEC_B64%" echo(cmluZykKICAgICRyZWxhdG9yaW8gKz0gImBuQWRhcHRhZG9yZXM6YG4iCiAgICAkcmVsYXRvcmlv
>> "%TEC_B64%" echo(ICs9IChHZXQtTmV0QWRhcHRlciB8IEZvcm1hdC1UYWJsZSBOYW1lLCBTdGF0dXMsIExpbmtTcGVl
>> "%TEC_B64%" echo(ZCB8IE91dC1TdHJpbmcpCiAgICAkcmVsYXRvcmlvICs9ICJgbkdhdGV3YXkgcGFkcmFvOmBuIgog
>> "%TEC_B64%" echo(ICAgJHJlbGF0b3JpbyArPSAoR2V0LU5ldFJvdXRlIC1EZXN0aW5hdGlvblByZWZpeCAiMC4wLjAu
>> "%TEC_B64%" echo(MC8wIiAtRXJyb3JBY3Rpb24gU2lsZW50bHlDb250aW51ZSB8IE91dC1TdHJpbmcpCiAgICAkcmVs
>> "%TEC_B64%" echo(YXRvcmlvICs9ICJgbkROUzpgbiIKICAgICRyZWxhdG9yaW8gKz0gKEdldC1EbnNDbGllbnRTZXJ2
>> "%TEC_B64%" echo(ZXJBZGRyZXNzIHwgT3V0LVN0cmluZykKCiAgICBpZiAoVGVzdC1Db25uZWN0aW9uIDguOC44Ljgg
>> "%TEC_B64%" echo(LUNvdW50IDEgLVF1aWV0KSB7CiAgICAgICAgJHJlbGF0b3JpbyArPSAiYG5JbnRlcm5ldDogT0sg
>> "%TEC_B64%" echo(KDguOC44LjggcmVzcG9uZGV1KSIKICAgIH0gZWxzZSB7CiAgICAgICAgJHJlbGF0b3JpbyArPSAi
>> "%TEC_B64%" echo(YG5JbnRlcm5ldDogU0VNIEFDRVNTTyBhIDguOC44LjgiCiAgICB9CgogICAgJHJlbGF0b3JpbyAr
>> "%TEC_B64%" echo(PSAiYG5gblBvcnRhcyBlbSBlc2N1dGE6YG4iCiAgICAkcmVsYXRvcmlvICs9IChHZXQtTmV0VENQ
>> "%TEC_B64%" echo(Q29ubmVjdGlvbiAtU3RhdGUgTGlzdGVuIHwgRm9ybWF0LVRhYmxlIExvY2FsQWRkcmVzcywgTG9j
>> "%TEC_B64%" echo(YWxQb3J0IHwgT3V0LVN0cmluZykKCiAgICAkcmVsYXRvcmlvICs9ICJgbj09PT09PT09PT09PT09
>> "%TEC_B64%" echo(PT09PT09PT09PT09PT09PT09PT09PT09PT0iCiAgICAkcmVsYXRvcmlvICs9ICJgblNFR1VSQU5D
>> "%TEC_B64%" echo(QSIKICAgICRyZWxhdG9yaW8gKz0gImBuPT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09
>> "%TEC_B64%" echo(PT09PT09PSIKICAgIHRyeSB7CiAgICAgICAgJGRlZiA9IEdldC1NcENvbXB1dGVyU3RhdHVzCiAg
>> "%TEC_B64%" echo(ICAgICAgJHJlbGF0b3JpbyArPSAiYG5EZWZlbmRlciBwcm90ZWNhbyBlbSB0ZW1wbyByZWFsOiAk
>> "%TEC_B64%" echo(KCRkZWYuUmVhbFRpbWVQcm90ZWN0aW9uRW5hYmxlZCkiCiAgICAgICAgJHJlbGF0b3JpbyArPSAi
>> "%TEC_B64%" echo(YG5EZWZlbmRlciBhdHVhbGl6YWNhbzogJCgkZGVmLkFudGlzcHl3YXJlU2lnbmF0dXJlTGFzdFVw
>> "%TEC_B64%" echo(ZGF0ZWQpIgogICAgfSBjYXRjaCB7ICRyZWxhdG9yaW8gKz0gImBuRGVmZW5kZXI6IE5hbyBmb2kg
>> "%TEC_B64%" echo(cG9zc2l2ZWwgdmVyaWZpY2FyIiB9CgogICAgJGZ3ID0gR2V0LU5ldEZpcmV3YWxsUHJvZmlsZQog
>> "%TEC_B64%" echo(ICAgZm9yZWFjaCAoJHAgaW4gJGZ3KSB7CiAgICAgICAgJHJlbGF0b3JpbyArPSAiYG5GaXJld2Fs
>> "%TEC_B64%" echo(bCAkKCRwLk5hbWUpOiAkKCRwLkVuYWJsZWQpIgogICAgfQoKICAgICRyZWxhdG9yaW8gKz0gImBu
>> "%TEC_B64%" echo(YG5Vc3VhcmlvcyBsb2NhaXM6YG4iCiAgICAkcmVsYXRvcmlvICs9IChHZXQtTG9jYWxVc2VyIHwg
>> "%TEC_B64%" echo(Rm9ybWF0LVRhYmxlIE5hbWUsIEVuYWJsZWQgfCBPdXQtU3RyaW5nKQoKICAgICRyZWxhdG9yaW8g
>> "%TEC_B64%" echo(Kz0gImBuPT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PSIKICAgICRyZWxh
>> "%TEC_B64%" echo(dG9yaW8gKz0gImBuU0VSVklDT1MgQ09NIEZBTEhBIgogICAgJHJlbGF0b3JpbyArPSAiYG49PT09
>> "%TEC_B64%" echo(PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09IgogICAgJHN2Y0ZhbGhhID0gR2V0
>> "%TEC_B64%" echo(LVNlcnZpY2UgfCBXaGVyZS1PYmplY3QgeyAkXy5TdGF0dXMgLWVxICJTdG9wcGVkIiAtYW5kICRf
>> "%TEC_B64%" echo(LlN0YXJ0VHlwZSAtZXEgIkF1dG9tYXRpYyIgfQogICAgaWYgKCRzdmNGYWxoYSkgewogICAgICAg
>> "%TEC_B64%" echo(IGZvcmVhY2ggKCRzIGluICRzdmNGYWxoYSkgewogICAgICAgICAgICAkcmVsYXRvcmlvICs9ICJg
>> "%TEC_B64%" echo(biQoJHMuTmFtZSkgLSAkKCRzLkRpc3BsYXlOYW1lKSIKICAgICAgICB9CiAgICB9IGVsc2Ugewog
>> "%TEC_B64%" echo(ICAgICAgICRyZWxhdG9yaW8gKz0gImBuTmVuaHVtIHNlcnZpY28gYXV0b21hdGljbyBwYXJhZG8g
>> "%TEC_B64%" echo(ZW5jb250cmFkby4iCiAgICB9CgogICAgJHJlbGF0b3JpbyArPSAiYG5gbj09PT09PT09PT09PT09
>> "%TEC_B64%" echo(PT09PT09PT09PT09PT09PT09PT09PT09PT0iCiAgICAkcmVsYXRvcmlvICs9ICJgbkVWRU5UT1Mg
>> "%TEC_B64%" echo(Q1JJVElDT1MgUkVDRU5URVMiCiAgICAkcmVsYXRvcmlvICs9ICJgbj09PT09PT09PT09PT09PT09
>> "%TEC_B64%" echo(PT09PT09PT09PT09PT09PT09PT09PT0iCiAgICB0cnkgewogICAgICAgICRjcml0aWNvcyA9IEdl
>> "%TEC_B64%" echo(dC1XaW5FdmVudCAtRmlsdGVySGFzaHRhYmxlIEB7TG9nTmFtZSA9ICJTeXN0ZW0iOyBMZXZlbCA9
>> "%TEC_B64%" echo(IDEgfSAtTWF4RXZlbnRzIDIwIC1FcnJvckFjdGlvbiBTaWxlbnRseUNvbnRpbnVlCiAgICAgICAg
>> "%TEC_B64%" echo(aWYgKCRjcml0aWNvcykgewogICAgICAgICAgICBmb3JlYWNoICgkZSBpbiAkY3JpdGljb3MpIHsK
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICRyZWxhdG9yaW8gKz0gImBuJCgkZS5UaW1lQ3JlYXRlZCkgLSBJRCAk
>> "%TEC_B64%" echo(KCRlLklkKSAtICQoJGUuUHJvdmlkZXJOYW1lKSIKICAgICAgICAgICAgfQogICAgICAgIH0gZWxz
>> "%TEC_B64%" echo(ZSB7CiAgICAgICAgICAgICRyZWxhdG9yaW8gKz0gImBuTmVuaHVtIGV2ZW50byBjcml0aWNvIGVu
>> "%TEC_B64%" echo(Y29udHJhZG8uIgogICAgICAgIH0KICAgIH0gY2F0Y2ggeyAkcmVsYXRvcmlvICs9ICJgbk5hbyBm
>> "%TEC_B64%" echo(b2kgcG9zc2l2ZWwgY29uc3VsdGFyIGV2ZW50b3MuIiB9CgogICAgJHJlbGF0b3JpbyArPSAiYG5g
>> "%TEC_B64%" echo(bj09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT0iCiAgICAkcmVsYXRvcmlv
>> "%TEC_B64%" echo(ICs9ICJgbkxPR1MgRElTTSBFIENCUyAodWx0aW1hcyAxMCBsaW5oYXMpIgogICAgJHJlbGF0b3Jp
>> "%TEC_B64%" echo(byArPSAiYG49PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09IgogICAgaWYg
>> "%TEC_B64%" echo(KFRlc3QtUGF0aCAiQzpcV2luZG93c1xMb2dzXERJU01cZGlzbS5sb2ciKSB7CiAgICAgICAgJHJl
>> "%TEC_B64%" echo(bGF0b3JpbyArPSAiYG5gblVsdGltYXMgbGluaGFzIERJU00ubG9nOmBuIgogICAgICAgIHRyeSB7
>> "%TEC_B64%" echo(ICRyZWxhdG9yaW8gKz0gKEdldC1Db250ZW50ICJDOlxXaW5kb3dzXExvZ3NcRElTTVxkaXNtLmxv
>> "%TEC_B64%" echo(ZyIgLVRhaWwgMTAgLUVycm9yQWN0aW9uIFN0b3AgfCBPdXQtU3RyaW5nKSB9IGNhdGNoIHsgJHJl
>> "%TEC_B64%" echo(bGF0b3JpbyArPSAiYG4gIChhcnF1aXZvIGVtIHVzbykiIH0KICAgIH0KICAgIGlmIChUZXN0LVBh
>> "%TEC_B64%" echo(dGggIkM6XFdpbmRvd3NcTG9nc1xDQlNcQ0JTLmxvZyIpIHsKICAgICAgICAkcmVsYXRvcmlvICs9
>> "%TEC_B64%" echo(ICJgblVsdGltYXMgbGluaGFzIENCUy5sb2c6YG4iCiAgICAgICAgdHJ5IHsgJHJlbGF0b3JpbyAr
>> "%TEC_B64%" echo(PSAoR2V0LUNvbnRlbnQgIkM6XFdpbmRvd3NcTG9nc1xDQlNcQ0JTLmxvZyIgLVRhaWwgMTAgLUVy
>> "%TEC_B64%" echo(cm9yQWN0aW9uIFN0b3AgfCBPdXQtU3RyaW5nKSB9IGNhdGNoIHsgJHJlbGF0b3JpbyArPSAiYG4g
>> "%TEC_B64%" echo(IChhcnF1aXZvIGVtIHVzbykiIH0KICAgIH0KCiAgICAkcmVsYXRvcmlvICs9ICJgbmBuPT09PT09
>> "%TEC_B64%" echo(PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PSIKICAgICRyZWxhdG9yaW8gKz0gImBu
>> "%TEC_B64%" echo(UEFSVElDT0VTIgogICAgJHJlbGF0b3JpbyArPSAiYG49PT09PT09PT09PT09PT09PT09PT09PT09
>> "%TEC_B64%" echo(PT09PT09PT09PT09PT09IgogICAgdHJ5IHsKICAgICAgICAkcmVsYXRvcmlvICs9IChHZXQtUGFy
>> "%TEC_B64%" echo(dGl0aW9uIC1FcnJvckFjdGlvbiBTdG9wIHwgRm9ybWF0LVRhYmxlIERpc2tOdW1iZXIsIERyaXZl
>> "%TEC_B64%" echo(TGV0dGVyLCBQYXJ0aXRpb25OdW1iZXIsIFNpemUsIE9mZnNldCwgVHlwZSAtQXV0b1NpemUgfCBP
>> "%TEC_B64%" echo(dXQtU3RyaW5nKQogICAgfSBjYXRjaCB7CiAgICAgICAgJHJlbGF0b3JpbyArPSAiYG5HZXQtUGFy
>> "%TEC_B64%" echo(dGl0aW9uIG5hbyBkaXNwb25pdmVsLmBuIgogICAgfQoKICAgICRyZWxhdG9yaW8gKz0gImBuYG49
>> "%TEC_B64%" echo(PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09IgogICAgJHJlbGF0b3JpbyAr
>> "%TEC_B64%" echo(PSAiYG5TVEFUVVMgV0lORE9XUyBVUERBVEUiCiAgICAkcmVsYXRvcmlvICs9ICJgbj09PT09PT09
>> "%TEC_B64%" echo(PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT0iCiAgICAkd3VTdmNzID0gQCgid3VhdXNl
>> "%TEC_B64%" echo(cnYiLCAiYml0cyIsICJjcnlwdHN2YyIsICJtc2lzZXJ2ZXIiLCAidXNvc3ZjIiwgIldhYVNNZWRp
>> "%TEC_B64%" echo(Y1N2YyIpCiAgICBmb3JlYWNoICgkcyBpbiAkd3VTdmNzKSB7CiAgICAgICAgJHN0ID0gR2V0LVNl
>> "%TEC_B64%" echo(cnZpY2UgLU5hbWUgJHMgLUVycm9yQWN0aW9uIFNpbGVudGx5Q29udGludWUKICAgICAgICBpZiAo
>> "%TEC_B64%" echo(JHN0KSB7CiAgICAgICAgICAgICRyZWxhdG9yaW8gKz0gImBuJHMgOiAkKCRzdC5TdGF0dXMpIgog
>> "%TEC_B64%" echo(ICAgICAgIH0gZWxzZSB7CiAgICAgICAgICAgICRyZWxhdG9yaW8gKz0gImBuJHMgOiBOYW8gZW5j
>> "%TEC_B64%" echo(b250cmFkbyIKICAgICAgICB9CiAgICB9CgogICAgJHJlbGF0b3JpbyArPSAiYG5gbkF0dWFsaXph
>> "%TEC_B64%" echo(Y29lcyBpbnN0YWxhZGFzIHJlY2VudGVtZW50ZSAodWx0aW1hcyAxNSk6IgogICAgdHJ5IHsKICAg
>> "%TEC_B64%" echo(ICAgICAkcmVjZW50VXBkYXRlcyA9IEdldC1Ib3RGaXggLUVycm9yQWN0aW9uIFN0b3AgfCBTb3J0
>> "%TEC_B64%" echo(LU9iamVjdCBJbnN0YWxsZWRPbiAtRGVzY2VuZGluZyB8IFNlbGVjdC1PYmplY3QgLUZpcnN0IDE1
>> "%TEC_B64%" echo(CiAgICAgICAgaWYgKCRyZWNlbnRVcGRhdGVzKSB7CiAgICAgICAgICAgIGZvcmVhY2ggKCR1IGlu
>> "%TEC_B64%" echo(ICRyZWNlbnRVcGRhdGVzKSB7CiAgICAgICAgICAgICAgICAkcmVsYXRvcmlvICs9ICJgbiQoJHUu
>> "%TEC_B64%" echo(SG90Rml4SUQpIC0gJCgkdS5EZXNjcmlwdGlvbikgZW0gJCgkdS5JbnN0YWxsZWRPbikiCiAgICAg
>> "%TEC_B64%" echo(ICAgICAgIH0KICAgICAgICB9IGVsc2UgewogICAgICAgICAgICAkcmVsYXRvcmlvICs9ICJgbk5l
>> "%TEC_B64%" echo(bmh1bSBob3RmaXggZW5jb250cmFkbyBubyBoaXN0b3JpY28uIgogICAgICAgIH0KICAgIH0gY2F0
>> "%TEC_B64%" echo(Y2ggewogICAgICAgICRyZWxhdG9yaW8gKz0gImBuTmFvIGZvaSBwb3NzaXZlbCBvYnRlciBoaXN0
>> "%TEC_B64%" echo(b3JpY28gZGUgYXR1YWxpemFjb2VzLiIKICAgIH0KCiAgICAkcmVsYXRvcmlvICs9ICJgbmBuPT09
>> "%TEC_B64%" echo(PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PSIKICAgICRyZWxhdG9yaW8gKz0g
>> "%TEC_B64%" echo(ImBuQVRVQUxJWkFDT0VTIERJU1BPTklWRUlTIChXaW5nZXQgZSBDaG9jb2xhdGV5KSIKICAgICRy
>> "%TEC_B64%" echo(ZWxhdG9yaW8gKz0gImBuPT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PSIK
>> "%TEC_B64%" echo(ICAgIGlmIChUZXN0YXItQ29tYW5kbyAid2luZ2V0IikgewogICAgICAgICRyZWxhdG9yaW8gKz0g
>> "%TEC_B64%" echo(ImBuQXR1YWxpemFjb2VzIFdpbmdldCBkaXNwb25pdmVpczoiCiAgICAgICAgJHVwZGF0ZXMgPSB3
>> "%TEC_B64%" echo(aW5nZXQgdXBncmFkZSAyPiRudWxsCiAgICAgICAgaWYgKCR1cGRhdGVzKSB7CiAgICAgICAgICAg
>> "%TEC_B64%" echo(ICRyZWxhdG9yaW8gKz0gImBuIiArICgkdXBkYXRlcyB8IE91dC1TdHJpbmcpCiAgICAgICAgfSBl
>> "%TEC_B64%" echo(bHNlIHsKICAgICAgICAgICAgJHJlbGF0b3JpbyArPSAiYG5OYW8gZm9pIHBvc3NpdmVsIHZlcmlm
>> "%TEC_B64%" echo(aWNhci4iCiAgICAgICAgfQogICAgfSBlbHNlIHsKICAgICAgICAkcmVsYXRvcmlvICs9ICJgbldp
>> "%TEC_B64%" echo(bmdldCBuYW8gaW5zdGFsYWRvLiIKICAgIH0KICAgIGlmIChUZXN0YXItQ29tYW5kbyAiY2hvY28i
>> "%TEC_B64%" echo(KSB7CiAgICAgICAgJHJlbGF0b3JpbyArPSAiYG5BdHVhbGl6YWNvZXMgQ2hvY29sYXRleSBkaXNw
>> "%TEC_B64%" echo(b25pdmVpczoiCiAgICAgICAgJGN1cGRhdGVzID0gY2hvY28gb3V0ZGF0ZWQgMj4kbnVsbAogICAg
>> "%TEC_B64%" echo(ICAgIGlmICgkY3VwZGF0ZXMpIHsKICAgICAgICAgICAgJHJlbGF0b3JpbyArPSAiYG4iICsgKCRj
>> "%TEC_B64%" echo(dXBkYXRlcyB8IE91dC1TdHJpbmcpCiAgICAgICAgfSBlbHNlIHsKICAgICAgICAgICAgJHJlbGF0
>> "%TEC_B64%" echo(b3JpbyArPSAiYG5OYW8gZm9pIHBvc3NpdmVsIHZlcmlmaWNhci4iCiAgICAgICAgfQogICAgfSBl
>> "%TEC_B64%" echo(bHNlIHsKICAgICAgICAkcmVsYXRvcmlvICs9ICJgbkNob2NvbGF0ZXkgbmFvIGluc3RhbGFkby4i
>> "%TEC_B64%" echo(CiAgICB9CgogICAgJHJlbGF0b3JpbyArPSAiYG5gbj09PT09PT09PT09PT09PT09PT09PT09PT09
>> "%TEC_B64%" echo(PT09PT09PT09PT09PT0iCiAgICAkcmVsYXRvcmlvICs9ICJgblJFU1VMVEFET1MgRElTTSBFIFNG
>> "%TEC_B64%" echo(QyAodWx0aW1hcyAyMCBsaW5oYXMpIgogICAgJHJlbGF0b3JpbyArPSAiYG49PT09PT09PT09PT09
>> "%TEC_B64%" echo(PT09PT09PT09PT09PT09PT09PT09PT09PT09IgogICAgaWYgKFRlc3QtUGF0aCAiQzpcV2luZG93
>> "%TEC_B64%" echo(c1xMb2dzXERJU01cZGlzbS5sb2ciKSB7CiAgICAgICAgJHJlbGF0b3JpbyArPSAiYG5ESVNNLmxv
>> "%TEC_B64%" echo(ZyAoY29ycnVwY29lcyBlbmNvbnRyYWRhcyk6IgogICAgICAgICRjb3JyID0gU2VsZWN0LVN0cmlu
>> "%TEC_B64%" echo(ZyAtUGF0aCAiQzpcV2luZG93c1xMb2dzXERJU01cZGlzbS5sb2ciIC1QYXR0ZXJuICJjb3JydXB0
>> "%TEC_B64%" echo(fGVycm9yfGZhaWwiIC1DYXNlU2Vuc2l0aXZlOiRmYWxzZSB8IFNlbGVjdC1PYmplY3QgLUZpcnN0
>> "%TEC_B64%" echo(IDUKICAgICAgICBpZiAoJGNvcnIpIHsKICAgICAgICAgICAgZm9yZWFjaCAoJGMgaW4gJGNvcnIp
>> "%TEC_B64%" echo(IHsgJHJlbGF0b3JpbyArPSAiYG4gICQoJGMuTGluZS5UcmltKCkpIiB9CiAgICAgICAgfSBlbHNl
>> "%TEC_B64%" echo(IHsKICAgICAgICAgICAgJHJlbGF0b3JpbyArPSAiYG4gIE5lbmh1bWEgY29ycnVwY2FvIGRldGVj
>> "%TEC_B64%" echo(dGFkYSBubyBESVNNLmxvZy4iCiAgICAgICAgfQogICAgfQogICAgaWYgKFRlc3QtUGF0aCAiQzpc
>> "%TEC_B64%" echo(V2luZG93c1xMb2dzXENCU1xDQlMubG9nIikgewogICAgICAgICRjb3JyMiA9IFNlbGVjdC1TdHJp
>> "%TEC_B64%" echo(bmcgLVBhdGggIkM6XFdpbmRvd3NcTG9nc1xDQlNcQ0JTLmxvZyIgLVBhdHRlcm4gIlxbU1JcXSBD
>> "%TEC_B64%" echo(YW5ub3QgcmVwYWlyfENvcnJ1cHRpb24gZm91bmQiIC1DYXNlU2Vuc2l0aXZlOiRmYWxzZSB8IFNl
>> "%TEC_B64%" echo(bGVjdC1PYmplY3QgLUZpcnN0IDUKICAgICAgICBpZiAoJGNvcnIyKSB7CiAgICAgICAgICAgICRy
>> "%TEC_B64%" echo(ZWxhdG9yaW8gKz0gImBuQ0JTLmxvZyAoYXJxdWl2b3MgY29ycm9tcGlkb3MpOiIKICAgICAgICAg
>> "%TEC_B64%" echo(ICAgZm9yZWFjaCAoJGMgaW4gJGNvcnIyKSB7ICRyZWxhdG9yaW8gKz0gImBuICAkKCRjLkxpbmUu
>> "%TEC_B64%" echo(VHJpbSgpKSIgfQogICAgICAgIH0gZWxzZSB7CiAgICAgICAgICAgICRyZWxhdG9yaW8gKz0gImBu
>> "%TEC_B64%" echo(Q0JTLmxvZzogU2VtIGNvcnJ1cGNvZXMgZGV0ZWN0YWRhcyBwZWxvIFNGQy4iCiAgICAgICAgfQog
>> "%TEC_B64%" echo(ICAgfQoKICAgICRyZWxhdG9yaW8gKz0gImBuYG49PT09PT09PT09PT09PT09PT09PT09PT09PT09
>> "%TEC_B64%" echo(PT09PT09PT09PT09IgogICAgJHJlbGF0b3JpbyArPSAiYG5SRUNPTUVOREFDT0VTIEdFUkFJUyIK
>> "%TEC_B64%" echo(ICAgICRyZWxhdG9yaW8gKz0gImBuPT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09
>> "%TEC_B64%" echo(PT09PSIKICAgICRyZWxhdG9yaW8gKz0gImBuLSBSZWNvbWVuZGEtc2UgZXhlY3V0YXIgYSBzZXF1
>> "%TEC_B64%" echo(ZW5jaWEgRElTTSArIFNGQyAoTWVudSA0LCBvcGNhbyA1KSIKICAgICRyZWxhdG9yaW8gKz0gImBu
>> "%TEC_B64%" echo(LSBSZWNvbWVuZGEtc2UgdmVyaWZpY2FyIGF0dWFsaXphY29lcyBwZW5kZW50ZXMgKE1lbnUgMSwg
>> "%TEC_B64%" echo(b3BjYW8gMSkiCiAgICAkcmVsYXRvcmlvICs9ICJgbi0gUmVjb21lbmRhLXNlIHZlcmlmaWNhciBh
>> "%TEC_B64%" echo(IHNhdWRlIGRvcyBkaXNjb3MgKE1lbnUgOCkiCiAgICAkcmVsYXRvcmlvICs9ICJgbi0gUmVjb21l
>> "%TEC_B64%" echo(bmRhLXNlIGV4ZWN1dGFyIGxpbXBlemEgZG8gc2lzdGVtYSAoTWVudSA2KSIKICAgICRyZWxhdG9y
>> "%TEC_B64%" echo(aW8gKz0gImBuLSBSZWNvbWVuZGEtc2UgY3JpYXIgcG9udG8gZGUgcmVzdGF1cmFjYW8gYW50ZXMg
>> "%TEC_B64%" echo(ZGUgYWx0ZXJhY29lcyBjcml0aWNhcyIKICAgICRyZWxhdG9yaW8gKz0gImBuLSBTZSBob3V2ZXIg
>> "%TEC_B64%" echo(c2Vydmljb3MgY29tIGZhbGhhLCB2ZXJpZmljYXIgZGVwZW5kZW5jaWFzIGUgbG9ncyIKICAgICRy
>> "%TEC_B64%" echo(ZWxhdG9yaW8gKz0gImBuLSBSZWluaWNpYWxpemFjb2VzIHBlbmRlbnRlcyBkZXZlbSBzZXIgcmVz
>> "%TEC_B64%" echo(b2x2aWRhcyBwYXJhIGdhcmFudGlyIGVzdGFiaWxpZGFkZSIKCiAgICAkcmVsYXRvcmlvIHwgT3V0
>> "%TEC_B64%" echo(LUZpbGUgJGFycXVpdm9SZWxhdG9yaW8gLUVuY29kaW5nIFVURjgKICAgIEVzY3JldmVyLVN1Y2Vz
>> "%TEC_B64%" echo(c28gIlJlbGF0b3JpbyBjb21wbGV0byBzYWx2byBlbToiCiAgICBXcml0ZS1Ib3N0ICIgICRhcnF1
>> "%TEC_B64%" echo(aXZvUmVsYXRvcmlvIiAtRm9yZWdyb3VuZENvbG9yIEN5YW4KICAgIFBhdXNhcgp9CgojIEFsaWFz
>> "%TEC_B64%" echo(IGNvbmZvcm1lIGVzcGVjaWZpY2FjYW8gZG8gcHJvbXB0CmZ1bmN0aW9uIEdlcmFyLVJlbGF0b3Jp
>> "%TEC_B64%" echo(b0NvbXBsZXRvIHsgTWVudS1SZWxhdG9yaW9Db21wbGV0byB9CgojID09PT09PT09PT09PT09PT09
>> "%TEC_B64%" echo(PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PQojIE3Dk0RVTE8gMTUg
>> "%TEC_B64%" echo(LSBGRVJSQU1FTlRBUyBFWFRSQVMKIyA9PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09
>> "%TEC_B64%" echo(PT09PT09PT09PT09PT09PT09PT09PT09PT0KCmZ1bmN0aW9uIE1lbnUtRmVycmFtZW50YXNFeHRy
>> "%TEC_B64%" echo(YXMgewogICAgZG8gewogICAgICAgIE1vc3RyYXItQ2FiZWNhbGhvCiAgICAgICAgV3JpdGUtSG9z
>> "%TEC_B64%" echo(dCAiPT09IDE1LiBGRVJSQU1FTlRBUyBFWFRSQVMgUEFSQSBUw4lDTklDTyA9PT0iIC1Gb3JlZ3Jv
>> "%TEC_B64%" echo(dW5kQ29sb3IgWWVsbG93CiAgICAgICAgV3JpdGUtSG9zdCAiIgogICAgICAgIFdyaXRlLUhvc3Qg
>> "%TEC_B64%" echo(IiAxLiBJbnN0YWxhciBwYWNvdGUgYmFzaWNvIHZpYSBXaW5nZXQiCiAgICAgICAgV3JpdGUtSG9z
>> "%TEC_B64%" echo(dCAiIDIuIEluc3RhbGFyIHBhY290ZSBjb21wbGV0byB2aWEgV2luZ2V0IgogICAgICAgIFdyaXRl
>> "%TEC_B64%" echo(LUhvc3QgIiAzLiBJbnN0YWxhciBwYWNvdGUgYmFzaWNvIHZpYSBDaG9jb2xhdGV5IgogICAgICAg
>> "%TEC_B64%" echo(IFdyaXRlLUhvc3QgIiA0LiBJbnN0YWxhciBwYWNvdGUgY29tcGxldG8gdmlhIENob2NvbGF0ZXki
>> "%TEC_B64%" echo(CiAgICAgICAgV3JpdGUtSG9zdCAiIDUuIEFicmlyIGZlcnJhbWVudGFzIG5hdGl2YXMiCiAgICAg
>> "%TEC_B64%" echo(ICAgV3JpdGUtSG9zdCAiIDYuIEluc3RhbGFyIFN5c2ludGVybmFscyIKICAgICAgICBXcml0ZS1I
>> "%TEC_B64%" echo(b3N0ICIgNy4gRXhlY3V0YXIgZmVycmFtZW50YXMgU3lzaW50ZXJuYWxzIgogICAgICAgIFdyaXRl
>> "%TEC_B64%" echo(LUhvc3QgIiA4LiBSZWxhdG9yaW8gZGUgYmF0ZXJpYSAocG93ZXJjZmcgL2JhdHRlcnlyZXBvcnQp
>> "%TEC_B64%" echo(IgogICAgICAgIFdyaXRlLUhvc3QgIiA5LiBTdGF0dXMgZGUgYXRpdmFjYW8gZG8gV2luZG93cyAo
>> "%TEC_B64%" echo(c2xtZ3IpIgogICAgICAgIFdyaXRlLUhvc3QgIjEwLiBHZXJlbmNpYXIgcGVyZmlzIFdpLUZpIgog
>> "%TEC_B64%" echo(ICAgICAgIFdyaXRlLUhvc3QgIjExLiBMaXN0YXIgdGFyZWZhcyBhZ2VuZGFkYXMiCiAgICAgICAg
>> "%TEC_B64%" echo(V3JpdGUtSG9zdCAiIDAuIFZvbHRhciBhbyBtZW51IHByaW5jaXBhbCIKICAgICAgICBXcml0ZS1I
>> "%TEC_B64%" echo(b3N0ICIiCiAgICAgICAgJG9wY2FvID0gUmVhZC1Ib3N0ICJFc2NvbGhhIHVtYSBvcMOnw6NvIgog
>> "%TEC_B64%" echo(ICAgICAgIGlmICgkbnVsbCAtZXEgJG9wY2FvIC1hbmQgW0NvbnNvbGVdOjpJc0lucHV0UmVkaXJl
>> "%TEC_B64%" echo(Y3RlZCkgeyBicmVhayB9CgogICAgICAgIHN3aXRjaCAoJG9wY2FvKSB7CiAgICAgICAgICAgICIx
>> "%TEC_B64%" echo(IiB7CiAgICAgICAgICAgICAgICAkYmFzaWNvcyA9IEAoIjd6aXAuN3ppcCIsICJHb29nbGUuQ2hy
>> "%TEC_B64%" echo(b21lIiwgIk1vemlsbGEuRmlyZWZveCIsICJOb3RlcGFkKysuTm90ZXBhZCsrIiwgIlZpZGVvTEFO
>> "%TEC_B64%" echo(LlZMQyIpCiAgICAgICAgICAgICAgICBpZiAoVGVzdGFyLUNvbWFuZG8gIndpbmdldCIpIHsKICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICBpZiAoQ29uZmlybWFyLUFjYW8gIkluc3RhbGFyIHBhY290ZSBiYXNp
>> "%TEC_B64%" echo(Y28gKDd6aXAsIENocm9tZSwgRmlyZWZveCwgTm90ZXBhZCsrLCBWTEMpPyIpIHsKICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgJG9rUCA9IDA7ICRmYWxoYVAgPSAwCiAgICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgIGZvcmVhY2ggKCRwIGluICRiYXNpY29zKSB7CiAgICAgICAgICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAkcmVzUCA9IEV4ZWN1dGFyLUF0dWFsaXphY2FvQ29tTG9nIC1Db21hbmRvICJ3aW5nZXQgaW5z
>> "%TEC_B64%" echo(dGFsbCAtLWlkICRwIC0tYWNjZXB0LXBhY2thZ2UtYWdyZWVtZW50cyAtLWFjY2VwdC1zb3VyY2Ut
>> "%TEC_B64%" echo(YWdyZWVtZW50cyAtLXNpbGVudCIgLUZlcnJhbWVudGEgIldpbmdldCAkcCIKICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgIGlmICgkcmVzUC5TdGF0dXMgLWVxICJTdWNlc3NvIiAtb3IgJHJlc1Au
>> "%TEC_B64%" echo(U3RhdHVzIC1lcSAiRHJ5UnVuIiAtb3IgJHJlc1AuUHJlY2lzYVJlYm9vdCkgeyAkb2tQKysgfSBl
>> "%TEC_B64%" echo(bHNlIHsgJGZhbGhhUCsrIH0KICAgICAgICAgICAgICAgICAgICAgICAgfQogICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICBpZiAoJGZhbGhhUCAtZXEgMCkgeyBFc2NyZXZlci1TdWNlc3NvICJQYWNvdGUg
>> "%TEC_B64%" echo(YmFzaWNvIGluc3RhbGFkbyAoJG9rUCBvaykuIiB9IGVsc2UgeyBFc2NyZXZlci1BdmlzbyAiUGFj
>> "%TEC_B64%" echo(b3RlIGJhc2ljbyBjb20gZmFsaGFzOiAkb2tQIG9rLCAkZmFsaGFQIGZhbGhhKHMpLiIgfQogICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgIH0KICAgICAgICAgICAgICAgIH0gZWxzZSB7IEVzY3JldmVyLUVycm8g
>> "%TEC_B64%" echo(IldpbmdldCBuYW8gZGlzcG9uaXZlbC4iIH0KICAgICAgICAgICAgICAgIFBhdXNhcgogICAgICAg
>> "%TEC_B64%" echo(ICAgICB9CiAgICAgICAgICAgICIyIiB7CiAgICAgICAgICAgICAgICBpZiAoVGVzdGFyLUNvbWFu
>> "%TEC_B64%" echo(ZG8gIndpbmdldCIpIHsKICAgICAgICAgICAgICAgICAgICBpZiAoQ29uZmlybWFyLUFjYW8gIklu
>> "%TEC_B64%" echo(c3RhbGFyIHBhY290ZSBjb21wbGV0byBkZSBmZXJyYW1lbnRhcyB0ZWNuaWNhcz8iKSB7CiAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICRwYWNvdGVzID0gQCgiN3ppcC43emlwIiwiR29vZ2xlLkNocm9t
>> "%TEC_B64%" echo(ZSIsIk1vemlsbGEuRmlyZWZveCIsIk5vdGVwYWQrKy5Ob3RlcGFkKysiLAogICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgIlZpZGVvTEFOLlZMQyIsIkFueURlc2tTb2Z0d2FyZUdtYkguQW55RGVz
>> "%TEC_B64%" echo(ayIsIlJ1c3REZXNrLlJ1c3REZXNrIiwKICAgICAgICAgICAgICAgICAgICAgICAgICAgICJNaWNy
>> "%TEC_B64%" echo(b3NvZnQuUG93ZXJUb3lzIiwiTWljcm9zb2Z0LlN5c2ludGVybmFscyIsIkNQVUlELkNQVS1aIiwK
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICAgICAgICAgICJUZWNoUG93ZXJVcC5HUFUtWiIsIkNyeXN0YWxE
>> "%TEC_B64%" echo(ZXdXb3JsZC5DcnlzdGFsRGlza0luZm8iLAogICAgICAgICAgICAgICAgICAgICAgICAgICAgIldp
>> "%TEC_B64%" echo(cmVzaGFya0ZvdW5kYXRpb24uV2lyZXNoYXJrIiwiUHVUVFkuUHVUVFkiLCJXaW5TQ1AuV2luU0NQ
>> "%TEC_B64%" echo(IiwKICAgICAgICAgICAgICAgICAgICAgICAgICAgICJHaXQuR2l0IiwiTWljcm9zb2Z0LlZpc3Vh
>> "%TEC_B64%" echo(bFN0dWRpb0NvZGUiKQogICAgICAgICAgICAgICAgICAgICAgICAkb2tQID0gMDsgJGZhbGhhUCA9
>> "%TEC_B64%" echo(IDAKICAgICAgICAgICAgICAgICAgICAgICAgZm9yZWFjaCAoJHAgaW4gJHBhY290ZXMpIHsKICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICAgICAgICRyZXNQID0gRXhlY3V0YXItQXR1YWxpemFjYW9Db21M
>> "%TEC_B64%" echo(b2cgLUNvbWFuZG8gIndpbmdldCBpbnN0YWxsIC0taWQgJHAgLS1hY2NlcHQtcGFja2FnZS1hZ3Jl
>> "%TEC_B64%" echo(ZW1lbnRzIC0tYWNjZXB0LXNvdXJjZS1hZ3JlZW1lbnRzIC0tc2lsZW50IiAtRmVycmFtZW50YSAi
>> "%TEC_B64%" echo(V2luZ2V0ICRwIgogICAgICAgICAgICAgICAgICAgICAgICAgICAgaWYgKCRyZXNQLlN0YXR1cyAt
>> "%TEC_B64%" echo(ZXEgIlN1Y2Vzc28iIC1vciAkcmVzUC5TdGF0dXMgLWVxICJEcnlSdW4iIC1vciAkcmVzUC5QcmVj
>> "%TEC_B64%" echo(aXNhUmVib290KSB7ICRva1ArKyB9IGVsc2UgeyAkZmFsaGFQKysgfQogICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICB9CiAgICAgICAgICAgICAgICAgICAgICAgIGlmICgkZmFsaGFQIC1lcSAwKSB7IEVz
>> "%TEC_B64%" echo(Y3JldmVyLVN1Y2Vzc28gIlBhY290ZSBjb21wbGV0byBpbnN0YWxhZG8gKCRva1Agb2spLiIgfSBl
>> "%TEC_B64%" echo(bHNlIHsgRXNjcmV2ZXItQXZpc28gIlBhY290ZSBjb21wbGV0byBjb20gZmFsaGFzOiAkb2tQIG9r
>> "%TEC_B64%" echo(LCAkZmFsaGFQIGZhbGhhKHMpLiIgfQogICAgICAgICAgICAgICAgICAgIH0KICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgIH0gZWxzZSB7IEVzY3JldmVyLUVycm8gIldpbmdldCBuYW8gZGlzcG9uaXZlbC4iIH0KICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgIFBhdXNhcgogICAgICAgICAgICB9CiAgICAgICAgICAgICIzIiB7CiAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAkYmFzaWNvcyA9IEAoIjd6aXAiLCAiZ29vZ2xlY2hyb21lIiwgImZpcmVmb3gi
>> "%TEC_B64%" echo(LCAibm90ZXBhZHBsdXNwbHVzIiwgInZsYyIpCiAgICAgICAgICAgICAgICBpZiAoVGVzdGFyLUNv
>> "%TEC_B64%" echo(bWFuZG8gImNob2NvIikgewogICAgICAgICAgICAgICAgICAgIGlmIChDb25maXJtYXItQWNhbyAi
>> "%TEC_B64%" echo(SW5zdGFsYXIgcGFjb3RlIGJhc2ljbyB2aWEgQ2hvY29sYXRleT8iKSB7CiAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICRva1AgPSAwOyAkZmFsaGFQID0gMAogICAgICAgICAgICAgICAgICAgICAgICBm
>> "%TEC_B64%" echo(b3JlYWNoICgkcCBpbiAkYmFzaWNvcykgewogICAgICAgICAgICAgICAgICAgICAgICAgICAgJHJl
>> "%TEC_B64%" echo(c1AgPSBFeGVjdXRhci1BdHVhbGl6YWNhb0NvbUxvZyAtQ29tYW5kbyAiY2hvY28gaW5zdGFsbCAk
>> "%TEC_B64%" echo(cCAteSIgLUZlcnJhbWVudGEgIkNob2NvbGF0ZXkgJHAiCiAgICAgICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICBpZiAoJHJlc1AuU3RhdHVzIC1lcSAiU3VjZXNzbyIgLW9yICRyZXNQLlN0YXR1cyAtZXEg
>> "%TEC_B64%" echo(IkRyeVJ1biIgLW9yICRyZXNQLlByZWNpc2FSZWJvb3QpIHsgJG9rUCsrIH0gZWxzZSB7ICRmYWxo
>> "%TEC_B64%" echo(YVArKyB9CiAgICAgICAgICAgICAgICAgICAgICAgIH0KICAgICAgICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(aWYgKCRmYWxoYVAgLWVxIDApIHsgRXNjcmV2ZXItU3VjZXNzbyAiUGFjb3RlIGJhc2ljbyBpbnN0
>> "%TEC_B64%" echo(YWxhZG8gKCRva1Agb2spLiIgfSBlbHNlIHsgRXNjcmV2ZXItQXZpc28gIlBhY290ZSBiYXNpY28g
>> "%TEC_B64%" echo(Y29tIGZhbGhhczogJG9rUCBvaywgJGZhbGhhUCBmYWxoYShzKS4iIH0KICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICB9CiAgICAgICAgICAgICAgICB9IGVsc2UgeyBFc2NyZXZlci1FcnJvICJDaG9jb2xhdGV5
>> "%TEC_B64%" echo(IG5hbyBkaXNwb25pdmVsLiIgfQogICAgICAgICAgICAgICAgUGF1c2FyCiAgICAgICAgICAgIH0K
>> "%TEC_B64%" echo(ICAgICAgICAgICAgIjQiIHsKICAgICAgICAgICAgICAgIGlmIChUZXN0YXItQ29tYW5kbyAiY2hv
>> "%TEC_B64%" echo(Y28iKSB7CiAgICAgICAgICAgICAgICAgICAgaWYgKENvbmZpcm1hci1BY2FvICJJbnN0YWxhciBw
>> "%TEC_B64%" echo(YWNvdGUgY29tcGxldG8gdmlhIENob2NvbGF0ZXk/IikgewogICAgICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAkcGFjb3RlcyA9IEAoIjd6aXAiLCJnb29nbGVjaHJvbWUiLCJmaXJlZm94Iiwibm90ZXBhZHBs
>> "%TEC_B64%" echo(dXNwbHVzIiwidmxjIiwKICAgICAgICAgICAgICAgICAgICAgICAgICAgICJhbnlkZXNrIiwicnVz
>> "%TEC_B64%" echo(dGRlc2siLCJwb3dlcnRveXMiLCJzeXNpbnRlcm5hbHMiLCJjcHUteiIsCiAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAiZ3B1LXoiLCJjcnlzdGFsZGlza2luZm8iLCJ3aXJlc2hhcmsiLCJwdXR0
>> "%TEC_B64%" echo(eSIsIndpbnNjcCIsCiAgICAgICAgICAgICAgICAgICAgICAgICAgICAiZ2l0IiwidnNjb2RlIikK
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICAgICAgJG9rUCA9IDA7ICRmYWxoYVAgPSAwCiAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgIGZvcmVhY2ggKCRwIGluICRwYWNvdGVzKSB7CiAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAkcmVzUCA9IEV4ZWN1dGFyLUF0dWFsaXphY2FvQ29tTG9nIC1Db21hbmRvICJj
>> "%TEC_B64%" echo(aG9jbyBpbnN0YWxsICRwIC15IiAtRmVycmFtZW50YSAiQ2hvY29sYXRleSAkcCIKICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgIGlmICgkcmVzUC5TdGF0dXMgLWVxICJTdWNlc3NvIiAtb3IgJHJl
>> "%TEC_B64%" echo(c1AuU3RhdHVzIC1lcSAiRHJ5UnVuIiAtb3IgJHJlc1AuUHJlY2lzYVJlYm9vdCkgeyAkb2tQKysg
>> "%TEC_B64%" echo(fSBlbHNlIHsgJGZhbGhhUCsrIH0KICAgICAgICAgICAgICAgICAgICAgICAgfQogICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICBpZiAoJGZhbGhhUCAtZXEgMCkgeyBFc2NyZXZlci1TdWNlc3NvICJQYWNv
>> "%TEC_B64%" echo(dGUgY29tcGxldG8gaW5zdGFsYWRvICgkb2tQIG9rKS4iIH0gZWxzZSB7IEVzY3JldmVyLUF2aXNv
>> "%TEC_B64%" echo(ICJQYWNvdGUgY29tcGxldG8gY29tIGZhbGhhczogJG9rUCBvaywgJGZhbGhhUCBmYWxoYShzKS4i
>> "%TEC_B64%" echo(IH0KICAgICAgICAgICAgICAgICAgICB9CiAgICAgICAgICAgICAgICB9IGVsc2UgeyBFc2NyZXZl
>> "%TEC_B64%" echo(ci1FcnJvICJDaG9jb2xhdGV5IG5hbyBkaXNwb25pdmVsLiIgfQogICAgICAgICAgICAgICAgUGF1
>> "%TEC_B64%" echo(c2FyCiAgICAgICAgICAgIH0KICAgICAgICAgICAgIjUiIHsKICAgICAgICAgICAgICAgIFdyaXRl
>> "%TEC_B64%" echo(LUhvc3QgIkZlcnJhbWVudGFzIG5hdGl2YXMgZG8gV2luZG93czoiIC1Gb3JlZ3JvdW5kQ29sb3Ig
>> "%TEC_B64%" echo(WWVsbG93CiAgICAgICAgICAgICAgICBXcml0ZS1Ib3N0ICIgIDEuIG1zaW5mbzMyIChJbmZvcm1h
>> "%TEC_B64%" echo(Y29lcyBkbyBzaXN0ZW1hKSIKICAgICAgICAgICAgICAgIFdyaXRlLUhvc3QgIiAgMi4gZHhkaWFn
>> "%TEC_B64%" echo(IChEaWFnbm9zdGljbyBEaXJlY3RYKSIKICAgICAgICAgICAgICAgIFdyaXRlLUhvc3QgIiAgMy4g
>> "%TEC_B64%" echo(ZXZlbnR2d3IubXNjIChWaXN1YWxpemFkb3IgZGUgZXZlbnRvcykiCiAgICAgICAgICAgICAgICBX
>> "%TEC_B64%" echo(cml0ZS1Ib3N0ICIgIDQuIGRldm1nbXQubXNjIChHZXJlbmNpYWRvciBkZSBkaXNwb3NpdGl2b3Mp
>> "%TEC_B64%" echo(IgogICAgICAgICAgICAgICAgV3JpdGUtSG9zdCAiICA1LiBkaXNrbWdtdC5tc2MgKEdlcmVuY2lh
>> "%TEC_B64%" echo(bWVudG8gZGUgZGlzY29zKSIKICAgICAgICAgICAgICAgIFdyaXRlLUhvc3QgIiAgNi4gY29tcG1n
>> "%TEC_B64%" echo(bXQubXNjIChHZXJlbmNpYW1lbnRvIGRvIGNvbXB1dGFkb3IpIgogICAgICAgICAgICAgICAgV3Jp
>> "%TEC_B64%" echo(dGUtSG9zdCAiICA3LiBzZXJ2aWNlcy5tc2MgKFNlcnZpY29zKSIKICAgICAgICAgICAgICAgIFdy
>> "%TEC_B64%" echo(aXRlLUhvc3QgIiAgOC4gdGFza21nciAoR2VyZW5jaWFkb3IgZGUgdGFyZWZhcykiCiAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICBXcml0ZS1Ib3N0ICIgIDkuIGNsZWFubWdyIChMaWJlcmFkb3IgZGUgZXNwYWNvKSIK
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgIFdyaXRlLUhvc3QgIiAxMC4gY29udHJvbCAoUGFpbmVsIGRlIGNvbnRy
>> "%TEC_B64%" echo(b2xlKSIKICAgICAgICAgICAgICAgIFdyaXRlLUhvc3QgIiAxMS4gbmNwYS5jcGwgKENvbmV4b2Vz
>> "%TEC_B64%" echo(IGRlIHJlZGUpIgogICAgICAgICAgICAgICAgV3JpdGUtSG9zdCAiIDEyLiBhcHB3aXouY3BsIChQ
>> "%TEC_B64%" echo(cm9ncmFtYXMgZSByZWN1cnNvcykiCiAgICAgICAgICAgICAgICBXcml0ZS1Ib3N0ICIiCiAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAkZmVyciA9IFJlYWQtSG9zdCAiRXNjb2xoYSB1bWEgZmVycmFtZW50YSAobnVt
>> "%TEC_B64%" echo(ZXJvIG91IDAgcGFyYSB2b2x0YXIpIgogICAgICAgICAgICAgICAgc3dpdGNoICgkZmVycikgewog
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICIwIiB7IEVzY3JldmVyLUluZm8gIlZvbHRhbmRvLi4uIiB9CiAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgIjEiIHsgU3RhcnQtUHJvY2VzcyBtc2luZm8zMiB9CiAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgIjIiIHsgU3RhcnQtUHJvY2VzcyBkeGRpYWcgfQogICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICIzIiB7IFN0YXJ0LVByb2Nlc3MgZXZlbnR2d3IubXNjIH0KICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAiNCIgeyBTdGFydC1Qcm9jZXNzIGRldm1nbXQubXNjIH0KICAgICAgICAgICAgICAgICAgICAi
>> "%TEC_B64%" echo(NSIgeyBTdGFydC1Qcm9jZXNzIGRpc2ttZ210Lm1zYyB9CiAgICAgICAgICAgICAgICAgICAgIjYi
>> "%TEC_B64%" echo(IHsgU3RhcnQtUHJvY2VzcyBjb21wbWdtdC5tc2MgfQogICAgICAgICAgICAgICAgICAgICI3IiB7
>> "%TEC_B64%" echo(IFN0YXJ0LVByb2Nlc3Mgc2VydmljZXMubXNjIH0KICAgICAgICAgICAgICAgICAgICAiOCIgeyBT
>> "%TEC_B64%" echo(dGFydC1Qcm9jZXNzIHRhc2ttZ3IgfQogICAgICAgICAgICAgICAgICAgICI5IiB7IFN0YXJ0LVBy
>> "%TEC_B64%" echo(b2Nlc3MgY2xlYW5tZ3IgfQogICAgICAgICAgICAgICAgICAgICIxMCIgeyBTdGFydC1Qcm9jZXNz
>> "%TEC_B64%" echo(IGNvbnRyb2wgfQogICAgICAgICAgICAgICAgICAgICIxMSIgeyBTdGFydC1Qcm9jZXNzIG5jcGEu
>> "%TEC_B64%" echo(Y3BsIH0KICAgICAgICAgICAgICAgICAgICAiMTIiIHsgU3RhcnQtUHJvY2VzcyBhcHB3aXouY3Bs
>> "%TEC_B64%" echo(IH0KICAgICAgICAgICAgICAgICAgICBkZWZhdWx0IHsgRXNjcmV2ZXItQXZpc28gIk9wY2FvIGlu
>> "%TEC_B64%" echo(dmFsaWRhLiIgfQogICAgICAgICAgICAgICAgfQogICAgICAgICAgICAgICAgUGF1c2FyCiAgICAg
>> "%TEC_B64%" echo(ICAgICAgIH0KICAgICAgICAgICAgIjYiIHsKICAgICAgICAgICAgICAgIGlmIChUZXN0YXItQ29t
>> "%TEC_B64%" echo(YW5kbyAid2luZ2V0IikgewogICAgICAgICAgICAgICAgICAgIGlmIChDb25maXJtYXItQWNhbyAi
>> "%TEC_B64%" echo(SW5zdGFsYXIgTWljcm9zb2Z0LlN5c2ludGVybmFscyB2aWEgV2luZ2V0PyIpIHsKICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgJG51bGwgPSBFeGVjdXRhci1Db21hbmRvIC1Db21hbmRvICJ3aW5nZXQg
>> "%TEC_B64%" echo(aW5zdGFsbCAtLWlkIE1pY3Jvc29mdC5TeXNpbnRlcm5hbHMgLS1hY2NlcHQtcGFja2FnZS1hZ3Jl
>> "%TEC_B64%" echo(ZW1lbnRzIC0tYWNjZXB0LXNvdXJjZS1hZ3JlZW1lbnRzIiAtRGVzY3JpY2FvICJJbnN0YWxhciBT
>> "%TEC_B64%" echo(eXNpbnRlcm5hbHMgdmlhIFdpbmdldCIKICAgICAgICAgICAgICAgICAgICAgICAgaWYgKCRTY3Jp
>> "%TEC_B64%" echo(cHQ6RHJ5UnVuIC1vciAkTEFTVEVYSVRDT0RFIC1lcSAwKSB7IEVzY3JldmVyLVN1Y2Vzc28gIlN5
>> "%TEC_B64%" echo(c2ludGVybmFscyBpbnN0YWxhZG8uIiB9IGVsc2UgeyBFc2NyZXZlci1FcnJvICJGYWxoYSBhbyBp
>> "%TEC_B64%" echo(bnN0YWxhciBTeXNpbnRlcm5hbHMgKGNvZGlnbyAkTEFTVEVYSVRDT0RFKS4iIH0KICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICB9CiAgICAgICAgICAgICAgICB9IGVsc2VpZiAoVGVzdGFyLUNvbWFuZG8gImNo
>> "%TEC_B64%" echo(b2NvIikgewogICAgICAgICAgICAgICAgICAgIGlmIChDb25maXJtYXItQWNhbyAiSW5zdGFsYXIg
>> "%TEC_B64%" echo(U3lzaW50ZXJuYWxzIHZpYSBDaG9jb2xhdGV5PyIpIHsKICAgICAgICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(JG51bGwgPSBFeGVjdXRhci1Db21hbmRvIC1Db21hbmRvICJjaG9jbyBpbnN0YWxsIHN5c2ludGVy
>> "%TEC_B64%" echo(bmFscyAteSIgLURlc2NyaWNhbyAiSW5zdGFsYXIgU3lzaW50ZXJuYWxzIHZpYSBDaG9jb2xhdGV5
>> "%TEC_B64%" echo(IgogICAgICAgICAgICAgICAgICAgICAgICBpZiAoJFNjcmlwdDpEcnlSdW4gLW9yICRMQVNURVhJ
>> "%TEC_B64%" echo(VENPREUgLWVxIDApIHsgRXNjcmV2ZXItU3VjZXNzbyAiU3lzaW50ZXJuYWxzIGluc3RhbGFkby4i
>> "%TEC_B64%" echo(IH0gZWxzZSB7IEVzY3JldmVyLUVycm8gIkZhbGhhIGFvIGluc3RhbGFyIFN5c2ludGVybmFscyAo
>> "%TEC_B64%" echo(Y29kaWdvICRMQVNURVhJVENPREUpLiIgfQogICAgICAgICAgICAgICAgICAgIH0KICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgIH0gZWxzZSB7CiAgICAgICAgICAgICAgICAgICAgRXNjcmV2ZXItRXJybyAiV2luZ2V0
>> "%TEC_B64%" echo(IGUgQ2hvY29sYXRleSBuYW8gZGlzcG9uaXZlaXMuIgogICAgICAgICAgICAgICAgfQogICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgUGF1c2FyCiAgICAgICAgICAgIH0KICAgICAgICAgICAgIjciIHsKICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgIFdyaXRlLUhvc3QgIkZlcnJhbWVudGFzIFN5c2ludGVybmFscyBjb211bnM6IiAtRm9y
>> "%TEC_B64%" echo(ZWdyb3VuZENvbG9yIFllbGxvdwogICAgICAgICAgICAgICAgV3JpdGUtSG9zdCAiICBBdXRvcnVu
>> "%TEC_B64%" echo(cywgUHJvY2VzcyBFeHBsb3JlciwgUHJvY2VzcyBNb25pdG9yLCBQc0V4ZWMsIFBzSW5mbyIKICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgIFdyaXRlLUhvc3QgIiIKICAgICAgICAgICAgICAgICRzeXNUb29sID0gUmVh
>> "%TEC_B64%" echo(ZC1Ib3N0ICJEaWdpdGUgbyBub21lIGRhIGZlcnJhbWVudGEgKGV4OiBwcm9jZXhwKSIKICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgIGlmICgkc3lzVG9vbCkgewogICAgICAgICAgICAgICAgICAgICRjYW1pbmhvID0g
>> "%TEC_B64%" echo(IiRlbnY6UHJvZ3JhbUZpbGVzXFN5c2ludGVybmFsc1wkc3lzVG9vbC5leGUiCiAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgaWYgKFRlc3QtUGF0aCAkY2FtaW5obykgewogICAgICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICBTdGFydC1Qcm9jZXNzICRjYW1pbmhvCiAgICAgICAgICAgICAgICAgICAgfSBlbHNlIHsKICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICAgRXNjcmV2ZXItQXZpc28gIkZlcnJhbWVudGEgJyRzeXNUb29s
>> "%TEC_B64%" echo(JyBuYW8gZW5jb250cmFkYS4gVmVyaWZpcXVlIHNlIG8gU3lzaW50ZXJuYWxzIGVzdGEgaW5zdGFs
>> "%TEC_B64%" echo(YWRvLiIKICAgICAgICAgICAgICAgICAgICB9CiAgICAgICAgICAgICAgICB9CiAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICBQYXVzYXIKICAgICAgICAgICAgfQogICAgICAgICAgICAiOCIgewogICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgRXNjcmV2ZXItSW5mbyAiR2VyYW5kbyByZWxhdG9yaW8gZGUgYmF0ZXJpYSAocG93ZXJjZmcp
>> "%TEC_B64%" echo(Li4uIgogICAgICAgICAgICAgICAgdHJ5IHsKICAgICAgICAgICAgICAgICAgICAkYmF0RmlsZSA9
>> "%TEC_B64%" echo(ICIkU2NyaXB0OlJlcG9ydERpclxiYXRlcmlhLSRTY3JpcHQ6Tm9tZUNvbXB1dGFkb3ItJChHZXQt
>> "%TEC_B64%" echo(RGF0ZSAtRm9ybWF0ICd5eXl5TU1kZC1ISG1tc3MnKS5odG1sIgogICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(IGlmICgtbm90IChUZXN0YXItTW9kb1NpbXVsYWNhbyAiR2VyYXIgcmVsYXRvcmlvIGRlIGJhdGVy
>> "%TEC_B64%" echo(aWEgKHBvd2VyY2ZnKSIpKSB7CiAgICAgICAgICAgICAgICAgICAgcG93ZXJjZmcgL2JhdHRlcnly
>> "%TEC_B64%" echo(ZXBvcnQgL291dHB1dCAiJGJhdEZpbGUiIDI+JG51bGwKICAgICAgICAgICAgICAgICAgICBpZiAo
>> "%TEC_B64%" echo(VGVzdC1QYXRoICRiYXRGaWxlKSB7CiAgICAgICAgICAgICAgICAgICAgICAgIEVzY3JldmVyLVN1
>> "%TEC_B64%" echo(Y2Vzc28gIlJlbGF0b3JpbyBkZSBiYXRlcmlhIHNhbHZvIGVtOiAkYmF0RmlsZSIKICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgaWYgKENvbmZpcm1hci1BY2FvICJEZXNlamEgYWJyaXIgbyByZWxhdG9y
>> "%TEC_B64%" echo(aW8gYWdvcmE/IikgewogICAgICAgICAgICAgICAgICAgICAgICAgICAgU3RhcnQtUHJvY2VzcyAk
>> "%TEC_B64%" echo(YmF0RmlsZQogICAgICAgICAgICAgICAgICAgICAgICB9CiAgICAgICAgICAgICAgICAgICAgfSBl
>> "%TEC_B64%" echo(bHNlIHsKICAgICAgICAgICAgICAgICAgICAgICAgRXNjcmV2ZXItQXZpc28gIlJlbGF0b3JpbyBk
>> "%TEC_B64%" echo(ZSBiYXRlcmlhIG5hbyBmb2kgZ2VyYWRvIChwb2RlIG5hbyBoYXZlciBiYXRlcmlhIG91IG8gY29t
>> "%TEC_B64%" echo(YW5kbyBmYWxob3UpLiIKICAgICAgICAgICAgICAgICAgICB9CiAgICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(fQogICAgICAgICAgICAgICAgfSBjYXRjaCB7CiAgICAgICAgICAgICAgICAgICAgRXNjcmV2ZXIt
>> "%TEC_B64%" echo(RXJybyAiRmFsaGEgYW8gZ2VyYXIgcmVsYXRvcmlvIGRlIGJhdGVyaWE6ICQoJF8uRXhjZXB0aW9u
>> "%TEC_B64%" echo(Lk1lc3NhZ2UpIgogICAgICAgICAgICAgICAgfQogICAgICAgICAgICAgICAgUGF1c2FyCiAgICAg
>> "%TEC_B64%" echo(ICAgICAgIH0KICAgICAgICAgICAgIjkiIHsKICAgICAgICAgICAgICAgIFdyaXRlLUhvc3QgIlN0
>> "%TEC_B64%" echo(YXR1cyBkZSBhdGl2YWNhbyBkbyBXaW5kb3dzOiIgLUZvcmVncm91bmRDb2xvciBZZWxsb3cKICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgIHRyeSB7CiAgICAgICAgICAgICAgICAgICAgJHNsbWdySW5mbyA9IGNzY3Jp
>> "%TEC_B64%" echo(cHQgLy9ub2xvZ28gIiRlbnY6U3lzdGVtUm9vdFxTeXN0ZW0zMlxzbG1nci52YnMiIC9kbGkgMj4k
>> "%TEC_B64%" echo(bnVsbAogICAgICAgICAgICAgICAgICAgIFdyaXRlLUhvc3QgIiRzbG1nckluZm8iIC1Gb3JlZ3Jv
>> "%TEC_B64%" echo(dW5kQ29sb3IgV2hpdGUKICAgICAgICAgICAgICAgICAgICBXcml0ZS1Ib3N0ICIiCiAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgJHNsbWdyWHByID0gY3NjcmlwdCAvL25vbG9nbyAiJGVudjpTeXN0ZW1Sb290
>> "%TEC_B64%" echo(XFN5c3RlbTMyXHNsbWdyLnZicyIgL3hwciAyPiRudWxsCiAgICAgICAgICAgICAgICAgICAgV3Jp
>> "%TEC_B64%" echo(dGUtSG9zdCAiJHNsbWdyWHByIiAtRm9yZWdyb3VuZENvbG9yIFdoaXRlCiAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICB9IGNhdGNoIHsKICAgICAgICAgICAgICAgICAgICBFc2NyZXZlci1BdmlzbyAiTmFvIGZvaSBw
>> "%TEC_B64%" echo(b3NzaXZlbCBvYnRlciBpbmZvcm1hY29lcyBkZSBhdGl2YWNhby4iCiAgICAgICAgICAgICAgICB9
>> "%TEC_B64%" echo(CiAgICAgICAgICAgICAgICBQYXVzYXIKICAgICAgICAgICAgfQogICAgICAgICAgICAiMTAiIHsK
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgIEVzY3JldmVyLUluZm8gIlBlcmZpcyBXaS1GaSBhcm1hemVuYWRvczoi
>> "%TEC_B64%" echo(CiAgICAgICAgICAgICAgICB0cnkgewogICAgICAgICAgICAgICAgICAgICR3bGFuID0gbmV0c2gg
>> "%TEC_B64%" echo(d2xhbiBzaG93IHByb2ZpbGVzIDI+JG51bGwKICAgICAgICAgICAgICAgICAgICBpZiAoJHdsYW4p
>> "%TEC_B64%" echo(IHsKICAgICAgICAgICAgICAgICAgICAgICAgV3JpdGUtSG9zdCAiJHdsYW4iIC1Gb3JlZ3JvdW5k
>> "%TEC_B64%" echo(Q29sb3IgV2hpdGUKICAgICAgICAgICAgICAgICAgICAgICAgV3JpdGUtSG9zdCAiIgogICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAkcGVyZmlsID0gU2FuaXRpemFyLUlucHV0IChSZWFkLUhvc3QgIkRp
>> "%TEC_B64%" echo(Z2l0ZSBvIG5vbWUgZG8gcGVyZmlsIHBhcmEgdmVyIGEgc2VuaGEgKG91IEVudGVyIHBhcmEgdm9s
>> "%TEC_B64%" echo(dGFyKSIpCiAgICAgICAgICAgICAgICAgICAgICAgIGlmICgkcGVyZmlsKSB7CiAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAkc2VuaGEgPSBuZXRzaCB3bGFuIHNob3cgcHJvZmlsZSBuYW1lPSIk
>> "%TEC_B64%" echo(cGVyZmlsIiBrZXk9Y2xlYXIgMj4kbnVsbAogICAgICAgICAgICAgICAgICAgICAgICAgICAgaWYg
>> "%TEC_B64%" echo(KCRzZW5oYSkgewogICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgIFdyaXRlLUhvc3QgIiRz
>> "%TEC_B64%" echo(ZW5oYSIgLUZvcmVncm91bmRDb2xvciBXaGl0ZQogICAgICAgICAgICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(fSBlbHNlIHsKICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICBFc2NyZXZlci1FcnJvICJQ
>> "%TEC_B64%" echo(ZXJmaWwgJyRwZXJmaWwnIG5hbyBlbmNvbnRyYWRvLiIKICAgICAgICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgIH0KICAgICAgICAgICAgICAgICAgICAgICAgfQogICAgICAgICAgICAgICAgICAgIH0gZWxz
>> "%TEC_B64%" echo(ZSB7CiAgICAgICAgICAgICAgICAgICAgICAgIEVzY3JldmVyLUluZm8gIk5lbmh1bSBwZXJmaWwg
>> "%TEC_B64%" echo(V2ktRmkgZW5jb250cmFkby4iCiAgICAgICAgICAgICAgICAgICAgfQogICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(fSBjYXRjaCB7CiAgICAgICAgICAgICAgICAgICAgRXNjcmV2ZXItRXJybyAiRmFsaGEgYW8gYWNl
>> "%TEC_B64%" echo(c3NhciBwZXJmaXMgV2ktRmkuIgogICAgICAgICAgICAgICAgfQogICAgICAgICAgICAgICAgUGF1
>> "%TEC_B64%" echo(c2FyCiAgICAgICAgICAgIH0KICAgICAgICAgICAgIjExIiB7CiAgICAgICAgICAgICAgICBFc2Ny
>> "%TEC_B64%" echo(ZXZlci1JbmZvICJUYXJlZmFzIGFnZW5kYWRhcyAoYXRpdmFzLCB1bHRpbWFzIDIwKToiCiAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICB0cnkgewogICAgICAgICAgICAgICAgICAgIEdldC1TY2hlZHVsZWRUYXNrIC1F
>> "%TEC_B64%" echo(cnJvckFjdGlvbiBTdG9wIHwgV2hlcmUtT2JqZWN0IHsgJF8uU3RhdGUgLW5lICJEaXNhYmxlZCIg
>> "%TEC_B64%" echo(fSB8IFNvcnQtT2JqZWN0IFRhc2tQYXRoIHwgU2VsZWN0LU9iamVjdCAtRmlyc3QgMjAgfCBGb3Jt
>> "%TEC_B64%" echo(YXQtVGFibGUgVGFza05hbWUsIFRhc2tQYXRoLCBTdGF0ZSAtQXV0b1NpemUKICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgIH0gY2F0Y2ggewogICAgICAgICAgICAgICAgICAgIEVzY3JldmVyLUF2aXNvICJOYW8gZm9p
>> "%TEC_B64%" echo(IHBvc3NpdmVsIGxpc3RhciB0YXJlZmFzIGFnZW5kYWRhcy4iCiAgICAgICAgICAgICAgICB9CiAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICBQYXVzYXIKICAgICAgICAgICAgfQogICAgICAgICAgICBkZWZhdWx0IHsg
>> "%TEC_B64%" echo(RXNjcmV2ZXItQXZpc28gIk9wY2FvIGludmFsaWRhLiI7IFBhdXNhciB9CiAgICAgICAgfQogICAg
>> "%TEC_B64%" echo(fSB3aGlsZSAoJG9wY2FvIC1uZSAiMCIpCn0KCiMgPT09PT09PT09PT09PT09PT09PT09PT09PT09
>> "%TEC_B64%" echo(PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09CiMgTcOTRFVMTyAxNiAtIFJFQ1VQRVJB
>> "%TEC_B64%" echo(w4fDg08gQVZBTsOHQURBCiMgPT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09
>> "%TEC_B64%" echo(PT09PT09PT09PT09PT09PT09PT09CgpmdW5jdGlvbiBNZW51LVJlY3VwZXJhY2FvIHsKICAgIGRv
>> "%TEC_B64%" echo(IHsKICAgICAgICBNb3N0cmFyLUNhYmVjYWxobwogICAgICAgIFdyaXRlLUhvc3QgIj09PSAxNi4g
>> "%TEC_B64%" echo(UkVDVVBFUkHDh8ODTyBBVkFOw4dBREEgRSBTT0xVw4fDg08gREUgUFJPQkxFTUFTID09PSIgLUZv
>> "%TEC_B64%" echo(cmVncm91bmRDb2xvciBZZWxsb3cKICAgICAgICBXcml0ZS1Ib3N0ICIiCiAgICAgICAgV3JpdGUt
>> "%TEC_B64%" echo(SG9zdCAiIDEuIENyaWFyIHBvbnRvIGRlIHJlc3RhdXJhY2FvIgogICAgICAgIFdyaXRlLUhvc3Qg
>> "%TEC_B64%" echo(IiAyLiBBYnJpciBSZXN0YXVyYWNhbyBkbyBTaXN0ZW1hIChyc3RydWkpIgogICAgICAgIFdyaXRl
>> "%TEC_B64%" echo(LUhvc3QgIiAzLiBWZXJpZmljYXIgaW50ZWdyaWRhZGUgZGUgYm9vdCAoYmNkZWRpdCkiCiAgICAg
>> "%TEC_B64%" echo(ICAgV3JpdGUtSG9zdCAiIDQuIFJlc2V0YXIgY2FjaGUgZGEgTWljcm9zb2Z0IFN0b3JlICh3c3Jl
>> "%TEC_B64%" echo(c2V0KSIKICAgICAgICBXcml0ZS1Ib3N0ICIgNS4gVmVyaWZpY2FyIGUgcmVpbmljaWFyIHNwb29s
>> "%TEC_B64%" echo(ZXIgZGUgaW1wcmVzc2FvIgogICAgICAgIFdyaXRlLUhvc3QgIiA2LiBMaW1wYXIgZmlsYSBkZSBp
>> "%TEC_B64%" echo(bXByZXNzYW8iCiAgICAgICAgV3JpdGUtSG9zdCAiIDcuIFZlcmlmaWNhciBkcml2ZXJzIHByb2Js
>> "%TEC_B64%" echo(ZW1hdGljb3MiCiAgICAgICAgV3JpdGUtSG9zdCAiIDguIFZlcmlmaWNhciBlcnJvcyBkZSB0ZWxh
>> "%TEC_B64%" echo(IGF6dWwgKG1pbmlkdW1wcykiCiAgICAgICAgV3JpdGUtSG9zdCAiIDkuIFZlcmlmaWNhciBpbnRl
>> "%TEC_B64%" echo(Z3JpZGFkZSBkbyBwZXJmaWwgZG8gdXN1YXJpbyIKICAgICAgICBXcml0ZS1Ib3N0ICIxMC4gUmVw
>> "%TEC_B64%" echo(YXJhciBhc3NvY2lhY29lcyBkZSBhcnF1aXZvcyIKICAgICAgICBXcml0ZS1Ib3N0ICIxMS4gUmUt
>> "%TEC_B64%" echo(cmVnaXN0cmFyIHRvZG9zIG9zIGFwbGljYXRpdm9zIGRhIE1pY3Jvc29mdCBTdG9yZSIKICAgICAg
>> "%TEC_B64%" echo(ICBXcml0ZS1Ib3N0ICIxMi4gQ3JpYXIgdXN1YXJpbyBkZSB0ZXN0ZSBwYXJhIGRpYWdub3N0aWNv
>> "%TEC_B64%" echo(IgogICAgICAgIFdyaXRlLUhvc3QgIjEzLiBMaXN0YXIgaW1wcmVzc29yYXMgaW5zdGFsYWRhcyIK
>> "%TEC_B64%" echo(ICAgICAgICBXcml0ZS1Ib3N0ICIxNC4gVmVyaWZpY2FyIHN0YXR1cyBkYSBSZXN0YXVyYWNhbyBk
>> "%TEC_B64%" echo(byBTaXN0ZW1hIgogICAgICAgIFdyaXRlLUhvc3QgIjE1LiBPcmllbnRhY2FvOiBtb2RvIGRlIHNl
>> "%TEC_B64%" echo(Z3VyYW5jYSAvIGluaWNpYWxpemFjYW8iCiAgICAgICAgV3JpdGUtSG9zdCAiIDAuIFZvbHRhciBh
>> "%TEC_B64%" echo(byBtZW51IHByaW5jaXBhbCIKICAgICAgICBXcml0ZS1Ib3N0ICIiCiAgICAgICAgJG9wY2FvID0g
>> "%TEC_B64%" echo(UmVhZC1Ib3N0ICJFc2NvbGhhIHVtYSBvcMOnw6NvIgogICAgICAgIGlmICgkbnVsbCAtZXEgJG9w
>> "%TEC_B64%" echo(Y2FvIC1hbmQgW0NvbnNvbGVdOjpJc0lucHV0UmVkaXJlY3RlZCkgeyBicmVhayB9CgogICAgICAg
>> "%TEC_B64%" echo(IHN3aXRjaCAoJG9wY2FvKSB7CiAgICAgICAgICAgICIxIiB7IENyaWFyLVBvbnRvUmVzdGF1cmFj
>> "%TEC_B64%" echo(YW87IFBhdXNhciB9CiAgICAgICAgICAgICIyIiB7CiAgICAgICAgICAgICAgICBpZiAoQ29uZmly
>> "%TEC_B64%" echo(bWFyLUFjYW8gIkRlc2VqYSBhYnJpciBhIFJlc3RhdXJhY2FvIGRvIFNpc3RlbWE/IikgewogICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgIFN0YXJ0LVByb2Nlc3MgcnN0cnVpLmV4ZQogICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(fQogICAgICAgICAgICAgICAgUGF1c2FyCiAgICAgICAgICAgIH0KICAgICAgICAgICAgIjMiIHsK
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgIEVzY3JldmVyLUluZm8gIkV4aWJpbmRvIGNvbmZpZ3VyYWNhbyBkZSBi
>> "%TEC_B64%" echo(b290Li4uIgogICAgICAgICAgICAgICAgYmNkZWRpdCAvZW51bQogICAgICAgICAgICAgICAgRXNj
>> "%TEC_B64%" echo(cmV2ZXItQXZpc28gIk5hbyBhbHRlcmUgbyBCQ0Qgc2VtIGNvbmhlY2ltZW50byB0ZWNuaWNvIGFw
>> "%TEC_B64%" echo(cm9mdW5kYWRvLiIKICAgICAgICAgICAgICAgIFBhdXNhcgogICAgICAgICAgICB9CiAgICAgICAg
>> "%TEC_B64%" echo(ICAgICI0IiB7CiAgICAgICAgICAgICAgICBpZiAoQ29uZmlybWFyLUFjYW8gIkRlc2VqYSByZXNl
>> "%TEC_B64%" echo(dGFyIG8gY2FjaGUgZGEgTWljcm9zb2Z0IFN0b3JlPyIpIHsKICAgICAgICAgICAgICAgICAgICAk
>> "%TEC_B64%" echo(bnVsbCA9IEV4ZWN1dGFyLUNvbWFuZG8gLUNvbWFuZG8gIndzcmVzZXQuZXhlIiAtRGVzY3JpY2Fv
>> "%TEC_B64%" echo(ICJSZXNldGFyIGNhY2hlIGRhIE1pY3Jvc29mdCBTdG9yZSAod3NyZXNldCkiCiAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgaWYgKCRTY3JpcHQ6RHJ5UnVuIC1vciAkTEFTVEVYSVRDT0RFIC1lcSAwKSB7IEVz
>> "%TEC_B64%" echo(Y3JldmVyLVN1Y2Vzc28gIkNhY2hlIGRhIE1pY3Jvc29mdCBTdG9yZSByZXNldGFkby4iIH0gZWxz
>> "%TEC_B64%" echo(ZSB7IEVzY3JldmVyLUVycm8gIkZhbGhhIG5vIHdzcmVzZXQgKGNvZGlnbyAkTEFTVEVYSVRDT0RF
>> "%TEC_B64%" echo(KS4iIH0KICAgICAgICAgICAgICAgIH0KICAgICAgICAgICAgICAgIFBhdXNhcgogICAgICAgICAg
>> "%TEC_B64%" echo(ICB9CiAgICAgICAgICAgICI1IiB7CiAgICAgICAgICAgICAgICAkc3Bvb2xlciA9IEdldC1TZXJ2
>> "%TEC_B64%" echo(aWNlIC1OYW1lIFNwb29sZXIgLUVycm9yQWN0aW9uIFNpbGVudGx5Q29udGludWUKICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgIGlmICgkc3Bvb2xlcikgewogICAgICAgICAgICAgICAgICAgIFdyaXRlLUhvc3QgIlN0
>> "%TEC_B64%" echo(YXR1cyBkbyBzcG9vbGVyOiAkKCRzcG9vbGVyLlN0YXR1cykiIC1Gb3JlZ3JvdW5kQ29sb3IgV2hp
>> "%TEC_B64%" echo(dGUKICAgICAgICAgICAgICAgICAgICBpZiAoJHNwb29sZXIuU3RhdHVzIC1uZSAiUnVubmluZyIp
>> "%TEC_B64%" echo(IHsKICAgICAgICAgICAgICAgICAgICAgICAgaWYgKENvbmZpcm1hci1BY2FvICJEZXNlamEgaW5p
>> "%TEC_B64%" echo(Y2lhciBvIHNwb29sZXIgZGUgaW1wcmVzc2FvPyIpIHsKICAgICAgICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgIGlmICgtbm90IChUZXN0YXItTW9kb1NpbXVsYWNhbyAiSW5pY2lhciBzcG9vbGVyIGRlIGlt
>> "%TEC_B64%" echo(cHJlc3NhbyIpKSB7CiAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgU3RhcnQtU2Vydmlj
>> "%TEC_B64%" echo(ZSBTcG9vbGVyIC1FcnJvckFjdGlvbiBTdG9wCiAgICAgICAgICAgICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgRXNjcmV2ZXItU3VjZXNzbyAiU3Bvb2xlciBpbmljaWFkby4iCiAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICB9CiAgICAgICAgICAgICAgICAgICAgICAgIH0KICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICB9IGVsc2UgewogICAgICAgICAgICAgICAgICAgICAgICBpZiAoQ29uZmlybWFyLUFjYW8gIkRl
>> "%TEC_B64%" echo(c2VqYSByZWluaWNpYXIgbyBzcG9vbGVyIGRlIGltcHJlc3Nhbz8iKSB7CiAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICBpZiAoLW5vdCAoVGVzdGFyLU1vZG9TaW11bGFjYW8gIlJlaW5pY2lhciBz
>> "%TEC_B64%" echo(cG9vbGVyIGRlIGltcHJlc3NhbyIpKSB7CiAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(UmVzdGFydC1TZXJ2aWNlIFNwb29sZXIgLUZvcmNlIC1FcnJvckFjdGlvbiBTdG9wCiAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICAgICAgRXNjcmV2ZXItU3VjZXNzbyAiU3Bvb2xlciByZWluaWNp
>> "%TEC_B64%" echo(YWRvLiIKICAgICAgICAgICAgICAgICAgICAgICAgICAgIH0KICAgICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgfQogICAgICAgICAgICAgICAgICAgIH0KICAgICAgICAgICAgICAgIH0gZWxzZSB7CiAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgRXNjcmV2ZXItRXJybyAiU2VydmljbyBkZSBzcG9vbGVyIG5hbyBlbmNv
>> "%TEC_B64%" echo(bnRyYWRvLiIKICAgICAgICAgICAgICAgIH0KICAgICAgICAgICAgICAgIFBhdXNhcgogICAgICAg
>> "%TEC_B64%" echo(ICAgICB9CiAgICAgICAgICAgICI2IiB7CiAgICAgICAgICAgICAgICBpZiAoQ29uZmlybWFyLUFj
>> "%TEC_B64%" echo(YW8gIkRlc2VqYSBsaW1wYXIgYSBmaWxhIGRlIGltcHJlc3Nhbz8iKSB7CiAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgaWYgKC1ub3QgKFRlc3Rhci1Nb2RvU2ltdWxhY2FvICJMaW1wYXIgZmlsYSBkZSBpbXBy
>> "%TEC_B64%" echo(ZXNzYW8iKSkgewogICAgICAgICAgICAgICAgICAgICAgICBTdG9wLVNlcnZpY2UgU3Bvb2xlciAt
>> "%TEC_B64%" echo(Rm9yY2UgLUVycm9yQWN0aW9uIFNpbGVudGx5Q29udGludWUKICAgICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgUmVtb3ZlLUl0ZW0gIiRlbnY6U3lzdGVtUm9vdFxTeXN0ZW0zMlxzcG9vbFxQUklOVEVSU1wq
>> "%TEC_B64%" echo(IiAtRm9yY2UgLUVycm9yQWN0aW9uIFNpbGVudGx5Q29udGludWUKICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgU3RhcnQtU2VydmljZSBTcG9vbGVyIC1FcnJvckFjdGlvbiBTaWxlbnRseUNvbnRpbnVl
>> "%TEC_B64%" echo(CiAgICAgICAgICAgICAgICAgICAgICAgIEVzY3JldmVyLVN1Y2Vzc28gIkZpbGEgZGUgaW1wcmVz
>> "%TEC_B64%" echo(c2FvIGxpbXBhLiIKICAgICAgICAgICAgICAgICAgICB9CiAgICAgICAgICAgICAgICB9CiAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICBQYXVzYXIKICAgICAgICAgICAgfQogICAgICAgICAgICAiNyIgewogICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgRXNjcmV2ZXItSW5mbyAiVmVyaWZpY2FuZG8gZHJpdmVycyBwcm9ibGVtYXRpY29z
>> "%TEC_B64%" echo(Li4uIgogICAgICAgICAgICAgICAgJHByb2JsZW1hcyA9IEdldC1DaW1JbnN0YW5jZSAtQ2xhc3NO
>> "%TEC_B64%" echo(YW1lIFdpbjMyX1BOUEVudGl0eSAtRXJyb3JBY3Rpb24gU3RvcCB8IFdoZXJlLU9iamVjdCB7ICRf
>> "%TEC_B64%" echo(LkNvbmZpZ01hbmFnZXJFcnJvckNvZGUgLW5lIDAgLWFuZCAkXy5Db25maWdNYW5hZ2VyRXJyb3JD
>> "%TEC_B64%" echo(b2RlIC1uZSAkbnVsbCB9CiAgICAgICAgICAgICAgICBpZiAoJHByb2JsZW1hcykgewogICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgIGZvcmVhY2ggKCRwIGluICRwcm9ibGVtYXMpIHsKICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgV3JpdGUtSG9zdCAiICAkKCRwLk5hbWUpIC0gRXJybzogJCgkcC5Db25maWdNYW5h
>> "%TEC_B64%" echo(Z2VyRXJyb3JDb2RlKSIgLUZvcmVncm91bmRDb2xvciBSZWQKICAgICAgICAgICAgICAgICAgICB9
>> "%TEC_B64%" echo(CiAgICAgICAgICAgICAgICB9IGVsc2UgewogICAgICAgICAgICAgICAgICAgIEVzY3JldmVyLUlu
>> "%TEC_B64%" echo(Zm8gIk5lbmh1bSBkcml2ZXIgcHJvYmxlbWF0aWNvIGVuY29udHJhZG8uIgogICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgfQogICAgICAgICAgICAgICAgUGF1c2FyCiAgICAgICAgICAgIH0KICAgICAgICAgICAgIjgi
>> "%TEC_B64%" echo(IHsKICAgICAgICAgICAgICAgICRtaW5pZHVtcCA9ICJDOlxXaW5kb3dzXE1pbmlkdW1wIgogICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgJG1lbW9yeURtcCA9ICJDOlxXaW5kb3dzXE1FTU9SWS5ETVAiCiAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICBpZiAoVGVzdC1QYXRoICRtaW5pZHVtcCkgewogICAgICAgICAgICAgICAgICAgICRh
>> "%TEC_B64%" echo(cnF1aXZvcyA9IEdldC1DaGlsZEl0ZW0gJG1pbmlkdW1wCiAgICAgICAgICAgICAgICAgICAgV3Jp
>> "%TEC_B64%" echo(dGUtSG9zdCAiTWluaWR1bXBzIGVuY29udHJhZG9zOiAkKCRhcnF1aXZvcy5Db3VudCkiIC1Gb3Jl
>> "%TEC_B64%" echo(Z3JvdW5kQ29sb3IgWWVsbG93CiAgICAgICAgICAgICAgICAgICAgZm9yZWFjaCAoJGEgaW4gJGFy
>> "%TEC_B64%" echo(cXVpdm9zKSB7CiAgICAgICAgICAgICAgICAgICAgICAgIFdyaXRlLUhvc3QgIiAgJCgkYS5OYW1l
>> "%TEC_B64%" echo(KSAtICQoJGEuTGVuZ3RoIC8gMUtCKSBLQiAtICQoJGEuTGFzdFdyaXRlVGltZSkiIC1Gb3JlZ3Jv
>> "%TEC_B64%" echo(dW5kQ29sb3IgV2hpdGUKICAgICAgICAgICAgICAgICAgICB9CiAgICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(RXNjcmV2ZXItQXZpc28gIlBhcmEgYW5hbGlzYXIgb3MgZHVtcHMsIHVzZSBXaW5EYmcgb3UgQmx1
>> "%TEC_B64%" echo(ZVNjcmVlblZpZXcuIgogICAgICAgICAgICAgICAgfSBlbHNlIHsKICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICBFc2NyZXZlci1JbmZvICJOZW5odW0gbWluaWR1bXAgZW5jb250cmFkbyBlbSAkbWluaWR1bXAi
>> "%TEC_B64%" echo(CiAgICAgICAgICAgICAgICB9CiAgICAgICAgICAgICAgICBpZiAoVGVzdC1QYXRoICRtZW1vcnlE
>> "%TEC_B64%" echo(bXApIHsKICAgICAgICAgICAgICAgICAgICBXcml0ZS1Ib3N0ICJNRU1PUlkuRE1QIGVuY29udHJh
>> "%TEC_B64%" echo(ZG8gZW0gQzpcV2luZG93cyIgLUZvcmVncm91bmRDb2xvciBZZWxsb3cKICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(IH0KICAgICAgICAgICAgICAgIFBhdXNhcgogICAgICAgICAgICB9CiAgICAgICAgICAgICI5IiB7
>> "%TEC_B64%" echo(CiAgICAgICAgICAgICAgICBFc2NyZXZlci1JbmZvICJWZXJpZmljYW5kbyBwZXJmaWwgZG8gdXN1
>> "%TEC_B64%" echo(YXJpby4uLiIKICAgICAgICAgICAgICAgICRwZXJmaWwgPSAiJGVudjpVU0VSUFJPRklMRSIKICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgIGlmIChUZXN0LVBhdGggJHBlcmZpbCkgewogICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICRwYXN0YXNQZXJmaWwgPSBHZXQtQ2hpbGRJdGVtICRwZXJmaWwgLURpcmVjdG9yeSAtRXJyb3JB
>> "%TEC_B64%" echo(Y3Rpb24gU2lsZW50bHlDb250aW51ZQogICAgICAgICAgICAgICAgICAgIFdyaXRlLUhvc3QgIlBh
>> "%TEC_B64%" echo(c3RhcyBubyBwZXJmaWwgZG8gdXN1YXJpbzoiIC1Gb3JlZ3JvdW5kQ29sb3IgV2hpdGUKICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICBmb3JlYWNoICgkcCBpbiAkcGFzdGFzUGVyZmlsKSB7CiAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgIFdyaXRlLUhvc3QgIiAgJCgkcC5OYW1lKSIgLUZvcmVncm91bmRDb2xvciBH
>> "%TEC_B64%" echo(cmF5CiAgICAgICAgICAgICAgICAgICAgfQogICAgICAgICAgICAgICAgICAgIEVzY3JldmVyLUlu
>> "%TEC_B64%" echo(Zm8gIlBlcmZpbCBkbyB1c3VhcmlvIGFjZXNzaXZlbCBlbSAkcGVyZmlsIgogICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgfSBlbHNlIHsKICAgICAgICAgICAgICAgICAgICBFc2NyZXZlci1FcnJvICJQZXJmaWwgZG8g
>> "%TEC_B64%" echo(dXN1YXJpbyBuYW8gZW5jb250cmFkbyBlbSAkcGVyZmlsIgogICAgICAgICAgICAgICAgfQogICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgUGF1c2FyCiAgICAgICAgICAgIH0KICAgICAgICAgICAgIjEwIiB7CiAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICBpZiAoQ29uZmlybWFyLUFjYW9Dcml0aWNhICJEZXNlamEgcmVwYXJhciBhcyBh
>> "%TEC_B64%" echo(c3NvY2lhY29lcyBkZSBhcnF1aXZvcz8gSXNzbyBwb2RlIHJlZGVmaW5pciBhc3N1bnRvcyAudHh0
>> "%TEC_B64%" echo(LCAuanBnLCAucGRmIGUgb3V0cm9zLiIpIHsKICAgICAgICAgICAgICAgICAgICBFc2NyZXZlci1J
>> "%TEC_B64%" echo(bmZvICJSZXBhcmFuZG8gYXNzb2NpYWNvZXMgZGUgYXJxdWl2b3MgcGFyYSBwYWRyb2VzIGRvIFdp
>> "%TEC_B64%" echo(bmRvd3MuLi4iCiAgICAgICAgICAgICAgICAgICAgdHJ5IHsKICAgICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgJG51bGwgPSBFeGVjdXRhci1Db21hbmRvIC1Db21hbmRvICJjbWQgL2MgYXNzb2MgLnR4dD10
>> "%TEC_B64%" echo(eHRmaWxlIiAtRGVzY3JpY2FvICJBc3NvY2lhciAudHh0IGEgdHh0ZmlsZSIKICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgJG51bGwgPSBFeGVjdXRhci1Db21hbmRvIC1Db21hbmRvICJjbWQgL2MgYXNz
>> "%TEC_B64%" echo(b2MgLmpwZz1qcGVnZmlsZSIgLURlc2NyaWNhbyAiQXNzb2NpYXIgLmpwZyBhIGpwZWdmaWxlIgog
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICAgICAkbnVsbCA9IEV4ZWN1dGFyLUNvbWFuZG8gLUNvbWFuZG8g
>> "%TEC_B64%" echo(ImNtZCAvYyBhc3NvYyAucG5nPXBuZ2ZpbGUiIC1EZXNjcmljYW8gIkFzc29jaWFyIC5wbmcgYSBw
>> "%TEC_B64%" echo(bmdmaWxlIgogICAgICAgICAgICAgICAgICAgICAgICAkbnVsbCA9IEV4ZWN1dGFyLUNvbWFuZG8g
>> "%TEC_B64%" echo(LUNvbWFuZG8gImNtZCAvYyBhc3NvYyAuemlwPUNvbXByZXNzZWRGb2xkZXIiIC1EZXNjcmljYW8g
>> "%TEC_B64%" echo(IkFzc29jaWFyIC56aXAgYSBDb21wcmVzc2VkRm9sZGVyIgogICAgICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAkb2ZmaWNlSW5zdGFsbGVkID0gVGVzdC1QYXRoICJIS0xNOlxTb2Z0d2FyZVxNaWNyb3NvZnRc
>> "%TEC_B64%" echo(T2ZmaWNlXCoiIC1FcnJvckFjdGlvbiBTaWxlbnRseUNvbnRpbnVlCiAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgIGlmICgkb2ZmaWNlSW5zdGFsbGVkKSB7CiAgICAgICAgICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAkbnVsbCA9IEV4ZWN1dGFyLUNvbWFuZG8gLUNvbWFuZG8gImNtZCAvYyBhc3NvYyAuZG9jeD1X
>> "%TEC_B64%" echo(b3JkLkRvY3VtZW50LjEyIiAtRGVzY3JpY2FvICJBc3NvY2lhciAuZG9jeCBhbyBXb3JkIgogICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICAgICAgJG51bGwgPSBFeGVjdXRhci1Db21hbmRvIC1Db21hbmRv
>> "%TEC_B64%" echo(ICJjbWQgL2MgYXNzb2MgLnhsc3g9RXhjZWwuU2hlZXQuMTIiIC1EZXNjcmljYW8gIkFzc29jaWFy
>> "%TEC_B64%" echo(IC54bHN4IGFvIEV4Y2VsIgogICAgICAgICAgICAgICAgICAgICAgICAgICAgJG51bGwgPSBFeGVj
>> "%TEC_B64%" echo(dXRhci1Db21hbmRvIC1Db21hbmRvICJjbWQgL2MgYXNzb2MgLnBwdHg9UG93ZXJQb2ludC5TaG93
>> "%TEC_B64%" echo(LjEyIiAtRGVzY3JpY2FvICJBc3NvY2lhciAucHB0eCBhbyBQb3dlclBvaW50IgogICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICB9CiAgICAgICAgICAgICAgICAgICAgICAgIEVzY3JldmVyLVN1Y2Vzc28g
>> "%TEC_B64%" echo(IkFzc29jaWFjb2VzIGRlIGFycXVpdm9zIHJlZGVmaW5pZGFzLiIKICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICB9IGNhdGNoIHsKICAgICAgICAgICAgICAgICAgICAgICAgRXNjcmV2ZXItRXJybyAiRmFsaGEg
>> "%TEC_B64%" echo(YW8gcmVkZWZpbmlyIGFzc29jaWFjb2VzOiAkKCRfLkV4Y2VwdGlvbi5NZXNzYWdlKSIKICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICB9CiAgICAgICAgICAgICAgICB9CiAgICAgICAgICAgICAgICBQYXVzYXIK
>> "%TEC_B64%" echo(ICAgICAgICAgICAgfQogICAgICAgICAgICAiMTEiIHsKICAgICAgICAgICAgICAgIGlmIChDb25m
>> "%TEC_B64%" echo(aXJtYXItQWNhb0NyaXRpY2EgIkRlc2VqYSByZS1yZWdpc3RyYXIgdG9kb3Mgb3MgYXBsaWNhdGl2
>> "%TEC_B64%" echo(b3MgZGEgTWljcm9zb2Z0IFN0b3JlPyBJc3NvIHBvZGUgY29ycmlnaXIgYXBwcyBxdWUgbmFvIGFi
>> "%TEC_B64%" echo(cmVtIG91IGFwcmVzZW50YW0gZXJyby4iKSB7CiAgICAgICAgICAgICAgICAgICAgRXNjcmV2ZXIt
>> "%TEC_B64%" echo(SW5mbyAiUmUtcmVnaXN0cmFuZG8gYXBsaWNhdGl2b3MgZGEgTWljcm9zb2Z0IFN0b3JlLi4uIgog
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgIHRyeSB7CiAgICAgICAgICAgICAgICAgICAgICAgIGlmICgtbm90
>> "%TEC_B64%" echo(IChUZXN0YXItTW9kb1NpbXVsYWNhbyAiUmUtcmVnaXN0cmFyIGFwbGljYXRpdm9zIGRhIE1pY3Jv
>> "%TEC_B64%" echo(c29mdCBTdG9yZSIpKSB7CiAgICAgICAgICAgICAgICAgICAgICAgICAgICAkZmFsaGFzU3RvcmUg
>> "%TEC_B64%" echo(PSAwOyAkdG90YWxTdG9yZSA9IDAKICAgICAgICAgICAgICAgICAgICAgICAgICAgIEdldC1BcHBY
>> "%TEC_B64%" echo(UGFja2FnZSAtQWxsVXNlcnMgfCBXaGVyZS1PYmplY3QgeyAkXy5JbnN0YWxsTG9jYXRpb24gLW5l
>> "%TEC_B64%" echo(ICRudWxsIH0gfCBGb3JFYWNoLU9iamVjdCB7CiAgICAgICAgICAgICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgJHRvdGFsU3RvcmUrKwogICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgIEFkZC1BcHB4
>> "%TEC_B64%" echo(UGFja2FnZSAtRGlzYWJsZURldmVsb3BtZW50TW9kZSAtUmVnaXN0ZXIgIiQoJF8uSW5zdGFsbExv
>> "%TEC_B64%" echo(Y2F0aW9uKVxBcHBYTWFuaWZlc3QueG1sIiAtRXJyb3JBY3Rpb24gU2lsZW50bHlDb250aW51ZQog
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgIGlmICgtbm90ICQ/KSB7ICRmYWxoYXNTdG9y
>> "%TEC_B64%" echo(ZSsrIH0KICAgICAgICAgICAgICAgICAgICAgICAgICAgIH0KICAgICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgIGlmICgkZmFsaGFzU3RvcmUgLWVxIDApIHsgRXNjcmV2ZXItU3VjZXNzbyAiQXBsaWNh
>> "%TEC_B64%" echo(dGl2b3MgZGEgU3RvcmUgcmUtcmVnaXN0cmFkb3MgKCR0b3RhbFN0b3JlIHBhY290ZXMpLiIgfSBl
>> "%TEC_B64%" echo(bHNlIHsgRXNjcmV2ZXItQXZpc28gIlJlLXJlZ2lzdHJvIGNvbmNsdWlkbyBjb20gZmFsaGFzOiAk
>> "%TEC_B64%" echo(ZmFsaGFzU3RvcmUgZGUgJHRvdGFsU3RvcmUgcGFjb3RlKHMpLiIgfQogICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICB9CiAgICAgICAgICAgICAgICAgICAgfSBjYXRjaCB7CiAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgIEVzY3JldmVyLUVycm8gIkZhbGhhIGFvIHJlLXJlZ2lzdHJhciBhcHBzOiAkKCRfLkV4
>> "%TEC_B64%" echo(Y2VwdGlvbi5NZXNzYWdlKSIKICAgICAgICAgICAgICAgICAgICB9CiAgICAgICAgICAgICAgICB9
>> "%TEC_B64%" echo(CiAgICAgICAgICAgICAgICBQYXVzYXIKICAgICAgICAgICAgfQogICAgICAgICAgICAiMTIiIHsK
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgIGlmIChDb25maXJtYXItQWNhbyAiRGVzZWphIGNyaWFyIHVtIHVzdWFy
>> "%TEC_B64%" echo(aW8gZGUgdGVzdGUgJ1Rlc3RlRGlhZycgcGFyYSBkaWFnbm9zdGljbz8iKSB7CiAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgdHJ5IHsKICAgICAgICAgICAgICAgICAgICAgICAgJHNlbmhhUGxhbmEgPSAtam9p
>> "%TEC_B64%" echo(biAoKDMzLi4xMjYpIHwgR2V0LVJhbmRvbSAtQ291bnQgMTYgfCBGb3JFYWNoLU9iamVjdCB7IFtj
>> "%TEC_B64%" echo(aGFyXSRfIH0pCiAgICAgICAgICAgICAgICAgICAgICAgICRzZW5oYSA9IENvbnZlcnRUby1TZWN1
>> "%TEC_B64%" echo(cmVTdHJpbmcgJHNlbmhhUGxhbmEgLUFzUGxhaW5UZXh0IC1Gb3JjZQogICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICBOZXctTG9jYWxVc2VyIC1OYW1lICJUZXN0ZURpYWciIC1QYXNzd29yZCAkc2VuaGEg
>> "%TEC_B64%" echo(LUZ1bGxOYW1lICJVc3VhcmlvIERpYWdub3N0aWNvIiAtRGVzY3JpcHRpb24gIkNvbnRhIGRlIHRl
>> "%TEC_B64%" echo(c3RlIGNyaWFkYSBwZWxvIHNjcmlwdCBkZSBtYW51dGVuY2FvIiAtRXJyb3JBY3Rpb24gU3RvcAog
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICAgICBFc2NyZXZlci1TdWNlc3NvICJVc3VhcmlvICdUZXN0ZURp
>> "%TEC_B64%" echo(YWcnIGNyaWFkby4iCiAgICAgICAgICAgICAgICAgICAgICAgIFdyaXRlLUhvc3QgIiAgU2VuaGEg
>> "%TEC_B64%" echo(Z2VyYWRhIChleGliaWRhIGFwZW5hcyBuZXN0YSB0ZWxhKTogJHNlbmhhUGxhbmEiIC1Gb3JlZ3Jv
>> "%TEC_B64%" echo(dW5kQ29sb3IgWWVsbG93CiAgICAgICAgICAgICAgICAgICAgICAgIEVzY3JldmVyLUF2aXNvICJB
>> "%TEC_B64%" echo(IHNlbmhhIE5BTyBmb2kgZ3JhdmFkYSBubyBsb2cuIEFsdGVyZS1hIGFwb3MgbyBkaWFnbm9zdGlj
>> "%TEC_B64%" echo(byBlIHJlbW92YSBvIHVzdWFyaW8gcXVhbmRvIG5hbyBmb3IgbWFpcyBuZWNlc3NhcmlvLiIKICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICAgV3JpdGUtSG9zdCAiICBSZW1vdmVyOiBSZW1vdmUtTG9jYWxV
>> "%TEC_B64%" echo(c2VyIC1OYW1lICdUZXN0ZURpYWcnIiAtRm9yZWdyb3VuZENvbG9yIEdyYXkKICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICB9IGNhdGNoIHsKICAgICAgICAgICAgICAgICAgICAgICAgRXNjcmV2ZXItRXJybyAi
>> "%TEC_B64%" echo(RmFsaGEgYW8gY3JpYXIgdXN1YXJpbyBkZSB0ZXN0ZTogJCgkXy5FeGNlcHRpb24uTWVzc2FnZSki
>> "%TEC_B64%" echo(CiAgICAgICAgICAgICAgICAgICAgfQogICAgICAgICAgICAgICAgfQogICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(UGF1c2FyCiAgICAgICAgICAgIH0KICAgICAgICAgICAgIjEzIiB7CiAgICAgICAgICAgICAgICAk
>> "%TEC_B64%" echo(aW1wcmVzc29yYXMgPSBHZXQtUHJpbnRlciAtRXJyb3JBY3Rpb24gU2lsZW50bHlDb250aW51ZQog
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgaWYgKCRpbXByZXNzb3JhcykgewogICAgICAgICAgICAgICAgICAgICRp
>> "%TEC_B64%" echo(bXByZXNzb3JhcyB8IEZvcm1hdC1UYWJsZSBOYW1lLCBEcml2ZXJOYW1lLCBQb3J0TmFtZSwgU2hh
>> "%TEC_B64%" echo(cmVkIC1BdXRvU2l6ZQogICAgICAgICAgICAgICAgfSBlbHNlIHsKICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICBFc2NyZXZlci1JbmZvICJOZW5odW1hIGltcHJlc3NvcmEgaW5zdGFsYWRhIGVuY29udHJhZGEu
>> "%TEC_B64%" echo(IgogICAgICAgICAgICAgICAgfQogICAgICAgICAgICAgICAgUGF1c2FyCiAgICAgICAgICAgIH0K
>> "%TEC_B64%" echo(ICAgICAgICAgICAgIjE0IiB7CiAgICAgICAgICAgICAgICBFc2NyZXZlci1JbmZvICJWZXJpZmlj
>> "%TEC_B64%" echo(YW5kbyBzdGF0dXMgZGEgUmVzdGF1cmFjYW8gZG8gU2lzdGVtYS4uLiIKICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICRycCA9IEdldC1JdGVtUHJvcGVydHkgLVBhdGggIkhLTE06XFNPRlRXQVJFXE1pY3Jvc29mdFxX
>> "%TEC_B64%" echo(aW5kb3dzIE5UXEN1cnJlbnRWZXJzaW9uXFN5c3RlbVJlc3RvcmUiIC1OYW1lICJEaXNhYmxlU1Ii
>> "%TEC_B64%" echo(IC1FcnJvckFjdGlvbiBTaWxlbnRseUNvbnRpbnVlCiAgICAgICAgICAgICAgICBpZiAoJHJwIC1h
>> "%TEC_B64%" echo(bmQgJHJwLkRpc2FibGVTUiAtZXEgMSkgewogICAgICAgICAgICAgICAgICAgIFdyaXRlLUhvc3Qg
>> "%TEC_B64%" echo(IlByb3RlY2FvIGRvIFNpc3RlbWE6IERFU0FUSVZBREEiIC1Gb3JlZ3JvdW5kQ29sb3IgUmVkCiAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgV3JpdGUtSG9zdCAiUGFyYSBhdGl2YXIsIHZhIGVtOiBTaXN0ZW1h
>> "%TEC_B64%" echo(ID4gUHJvdGVjYW8gZG8gU2lzdGVtYSA+IENvbmZpZ3VyYXIgPiBBdGl2YXIiIC1Gb3JlZ3JvdW5k
>> "%TEC_B64%" echo(Q29sb3IgWWVsbG93CiAgICAgICAgICAgICAgICB9IGVsc2UgewogICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICRyZXN0b3JlQ29uZmlnID0gR2V0LUNpbUluc3RhbmNlIC1DbGFzc05hbWUgV2luMzJfU3lzdGVt
>> "%TEC_B64%" echo(UmVzdG9yZSAtRXJyb3JBY3Rpb24gU2lsZW50bHlDb250aW51ZQogICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(IGlmICgkcmVzdG9yZUNvbmZpZykgewogICAgICAgICAgICAgICAgICAgICAgICBXcml0ZS1Ib3N0
>> "%TEC_B64%" echo(ICJQcm90ZWNhbyBkbyBTaXN0ZW1hOiBBVElWQURBIiAtRm9yZWdyb3VuZENvbG9yIEdyZWVuCiAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICAgICAgICAgICRyZXN0b3JlQ29uZmlnIHwgRm9ybWF0LVRhYmxlIERlc2Ny
>> "%TEC_B64%" echo(aXB0aW9uLCBDcmVhdGlvblRpbWUsIFNlcXVlbmNlTnVtYmVyIC1BdXRvU2l6ZQogICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgIH0gZWxzZSB7CiAgICAgICAgICAgICAgICAgICAgICAgIFdyaXRlLUhvc3QgIlBy
>> "%TEC_B64%" echo(b3RlY2FvIGRvIFNpc3RlbWE6IHNlbSBwb250b3MgZGUgcmVzdGF1cmFjYW8gKHJlY3Vyc28gcG9k
>> "%TEC_B64%" echo(ZSBlc3RhciBhdGl2YWRvIHNlbSBwb250b3MsIG91IGRlc2F0aXZhZG8gc2VtIG8gdmFsb3IgRGlz
>> "%TEC_B64%" echo(YWJsZVNSKSIgLUZvcmVncm91bmRDb2xvciBZZWxsb3cKICAgICAgICAgICAgICAgICAgICB9CiAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgICB9CiAgICAgICAgICAgICAgICBQYXVzYXIKICAgICAgICAgICAgfQogICAg
>> "%TEC_B64%" echo(ICAgICAgICAiMTUiIHsKICAgICAgICAgICAgICAgIFdyaXRlLUhvc3QgIiIKICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgIFdyaXRlLUhvc3QgIk9SSUVOVEFDQU86IE1PRE8gREUgU0VHVVJBTkNBIC8gSU5JQ0lBTEla
>> "%TEC_B64%" echo(QUNBTyIgLUZvcmVncm91bmRDb2xvciBZZWxsb3cKICAgICAgICAgICAgICAgIFdyaXRlLUhvc3Qg
>> "%TEC_B64%" echo(IiIKICAgICAgICAgICAgICAgIFdyaXRlLUhvc3QgIlBhcmEgYWNlc3NhciBvIE1vZG8gZGUgU2Vn
>> "%TEC_B64%" echo(dXJhbmNhIChTYWZlIE1vZGUpOiIgLUZvcmVncm91bmRDb2xvciBXaGl0ZQogICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgV3JpdGUtSG9zdCAiIgogICAgICAgICAgICAgICAgV3JpdGUtSG9zdCAiTWV0b2RvIDEgLSBD
>> "%TEC_B64%" echo(b25maWd1cmFjb2VzIGRvIFdpbmRvd3M6IiAtRm9yZWdyb3VuZENvbG9yIEN5YW4KICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgIFdyaXRlLUhvc3QgIiAgSW5pY2lhciA+IENvbmZpZ3VyYWNvZXMgPiBBdHVhbGl6YWNh
>> "%TEC_B64%" echo(byBlIFNlZ3VyYW5jYSA+IiAtRm9yZWdyb3VuZENvbG9yIEdyYXkKICAgICAgICAgICAgICAgIFdy
>> "%TEC_B64%" echo(aXRlLUhvc3QgIiAgUmVjdXBlcmFjYW8gPiBJbmljaWFsaXphY2FvIGF2YW5jYWRhID4gUmVpbmlj
>> "%TEC_B64%" echo(aWFyIGFnb3JhIiAtRm9yZWdyb3VuZENvbG9yIEdyYXkKICAgICAgICAgICAgICAgIFdyaXRlLUhv
>> "%TEC_B64%" echo(c3QgIiAgPiBTb2x1Y2FvIGRlIHByb2JsZW1hcyA+IE9wY29lcyBhdmFuY2FkYXMgPiIgLUZvcmVn
>> "%TEC_B64%" echo(cm91bmRDb2xvciBHcmF5CiAgICAgICAgICAgICAgICBXcml0ZS1Ib3N0ICIgIENvbmZpZ3VyYWNv
>> "%TEC_B64%" echo(ZXMgZGUgaW5pY2lhbGl6YWNhbyA+IFJlaW5pY2lhciA+IDQgb3UgNSIgLUZvcmVncm91bmRDb2xv
>> "%TEC_B64%" echo(ciBHcmF5CiAgICAgICAgICAgICAgICBXcml0ZS1Ib3N0ICIiCiAgICAgICAgICAgICAgICBXcml0
>> "%TEC_B64%" echo(ZS1Ib3N0ICJNZXRvZG8gMiAtIENvbWFuZG8gKHNlIG8gV2luZG93cyBpbmljaWFsaXphcik6IiAt
>> "%TEC_B64%" echo(Rm9yZWdyb3VuZENvbG9yIEN5YW4KICAgICAgICAgICAgICAgIFdyaXRlLUhvc3QgIiAgbXNjb25m
>> "%TEC_B64%" echo(aWcgPiBJbmljaWFsaXphY2FvIGRvIFNpc3RlbWEgPiBJbmljaWFsaXphY2FvIHNlZ3VyYSIgLUZv
>> "%TEC_B64%" echo(cmVncm91bmRDb2xvciBHcmF5CiAgICAgICAgICAgICAgICBXcml0ZS1Ib3N0ICIgIChkZXNtYXJj
>> "%TEC_B64%" echo(YXIgYXBvcyBvIGRpYWdub3N0aWNvKSIgLUZvcmVncm91bmRDb2xvciBHcmF5CiAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICBXcml0ZS1Ib3N0ICIiCiAgICAgICAgICAgICAgICBXcml0ZS1Ib3N0ICJNZXRvZG8gMyAt
>> "%TEC_B64%" echo(IER1cmFudGUgYSBpbmljaWFsaXphY2FvIChpbnRlcnJvbXBlciAzeCk6IiAtRm9yZWdyb3VuZENv
>> "%TEC_B64%" echo(bG9yIEN5YW4KICAgICAgICAgICAgICAgIFdyaXRlLUhvc3QgIiAgTGlndWUgbyBQQyBlIGRlc2xp
>> "%TEC_B64%" echo(Z3VlIGZvcmNhZGFtZW50ZSAzIHZlemVzIGFvIHZlciBvIGxvZ28iIC1Gb3JlZ3JvdW5kQ29sb3Ig
>> "%TEC_B64%" echo(R3JheQogICAgICAgICAgICAgICAgV3JpdGUtSG9zdCAiICBkbyBXaW5kb3dzIHBhcmEgYWNpb25h
>> "%TEC_B64%" echo(ciBhIHJlY3VwZXJhY2FvIGF1dG9tYXRpY2EuIiAtRm9yZWdyb3VuZENvbG9yIEdyYXkKICAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgIFdyaXRlLUhvc3QgIiIKICAgICAgICAgICAgICAgIFdyaXRlLUhvc3QgIk1ldG9k
>> "%TEC_B64%" echo(byA0IC0gVGVjbGEgZGUgaW5pY2lhbGl6YWNhbzoiIC1Gb3JlZ3JvdW5kQ29sb3IgQ3lhbgogICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAgV3JpdGUtSG9zdCAiICBQcmVzc2lvbmUgRjggKFdpbmRvd3MgNy9sZWdhZG8p
>> "%TEC_B64%" echo(IG91IFNoaWZ0ICsgUmVpbmljaWFyIiAtRm9yZWdyb3VuZENvbG9yIEdyYXkKICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgIFdyaXRlLUhvc3QgIiIKICAgICAgICAgICAgICAgIFdyaXRlLUhvc3QgIk9wY29lcyB1dGVp
>> "%TEC_B64%" echo(cyBubyBNb2RvIGRlIFNlZ3VyYW5jYToiIC1Gb3JlZ3JvdW5kQ29sb3IgV2hpdGUKICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgIFdyaXRlLUhvc3QgIiAgLSBFeGVjdXRhciBESVNNICsgU0ZDIHBhcmEgcmVwYXJvIGRv
>> "%TEC_B64%" echo(IHNpc3RlbWEiIC1Gb3JlZ3JvdW5kQ29sb3IgR3JheQogICAgICAgICAgICAgICAgV3JpdGUtSG9z
>> "%TEC_B64%" echo(dCAiICAtIFJlbW92ZXIgZHJpdmVycyBwcm9ibGVtYXRpY29zIiAtRm9yZWdyb3VuZENvbG9yIEdy
>> "%TEC_B64%" echo(YXkKICAgICAgICAgICAgICAgIFdyaXRlLUhvc3QgIiAgLSBEZXNpbnN0YWxhciBhdHVhbGl6YWNv
>> "%TEC_B64%" echo(ZXMgb3Ugc29mdHdhcmVzIGNvbmZsaXRhbnRlcyIgLUZvcmVncm91bmRDb2xvciBHcmF5CiAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICBXcml0ZS1Ib3N0ICIgIC0gRXhlY3V0YXIgQ0hLRFNLIHBhcmEgcmVwYXJvIGRl
>> "%TEC_B64%" echo(IGRpc2NvIiAtRm9yZWdyb3VuZENvbG9yIEdyYXkKICAgICAgICAgICAgICAgIFdyaXRlLUhvc3Qg
>> "%TEC_B64%" echo(IiIKICAgICAgICAgICAgICAgIFdyaXRlLUhvc3QgIkFWSVNPOiBOZW0gdG9kYXMgYXMgZnVuY29l
>> "%TEC_B64%" echo(cyBkbyBzY3JpcHQgZnVuY2lvbmFtIGVtIE1vZG8gZGUgU2VndXJhbmNhIiAtRm9yZWdyb3VuZENv
>> "%TEC_B64%" echo(bG9yIFllbGxvdwogICAgICAgICAgICAgICAgV3JpdGUtSG9zdCAiKHNlcnZpY29zIFdpbmdldCwg
>> "%TEC_B64%" echo(Q2hvY29sYXRleSwgV2luZG93cyBVcGRhdGUgcG9kZW0gZXN0YXIgaW5kaXNwb25pdmVpcykuIiAt
>> "%TEC_B64%" echo(Rm9yZWdyb3VuZENvbG9yIFllbGxvdwogICAgICAgICAgICAgICAgUGF1c2FyCiAgICAgICAgICAg
>> "%TEC_B64%" echo(IH0KICAgICAgICAgICAgZGVmYXVsdCB7IEVzY3JldmVyLUF2aXNvICJPcGNhbyBpbnZhbGlkYS4i
>> "%TEC_B64%" echo(OyBQYXVzYXIgfQogICAgICAgIH0KICAgIH0gd2hpbGUgKCRvcGNhbyAtbmUgIjAiKQp9CgojID09
>> "%TEC_B64%" echo(PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09
>> "%TEC_B64%" echo(PQojIE1FTlUgUFJJTkNJUEFMCiMgPT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09
>> "%TEC_B64%" echo(PT09PT09PT09PT09PT09PT09PT09PT09CgpmdW5jdGlvbiBNZW51LVByaW5jaXBhbCB7CiAgICBk
>> "%TEC_B64%" echo(byB7CiAgICAgICAgTW9zdHJhci1DYWJlY2FsaG8KICAgICAgICBXcml0ZS1Ib3N0ICIgMS4gQXR1
>> "%TEC_B64%" echo(YWxpemHDp8O1ZXMgZG8gV2luZG93cywgV2luZ2V0IGUgQ2hvY29sYXRleSIgLUZvcmVncm91bmRD
>> "%TEC_B64%" echo(b2xvciBDeWFuCiAgICAgICAgV3JpdGUtSG9zdCAiIDIuIEluc3RhbGHDp8OjbyBlIGdlcmVuY2lh
>> "%TEC_B64%" echo(bWVudG8gZGUgcGFjb3RlcyIgLUZvcmVncm91bmRDb2xvciBDeWFuCiAgICAgICAgV3JpdGUtSG9z
>> "%TEC_B64%" echo(dCAiIDMuIENvcnJlw6fDo28gZGUgcGFjb3RlcyBXaW5nZXQgZSBDaG9jb2xhdGV5IiAtRm9yZWdy
>> "%TEC_B64%" echo(b3VuZENvbG9yIEN5YW4KICAgICAgICBXcml0ZS1Ib3N0ICIgNC4gRElTTSwgU0ZDIGUgcmVwYXJh
>> "%TEC_B64%" echo(w6fDo28gZG8gc2lzdGVtYSIgLUZvcmVncm91bmRDb2xvciBDeWFuCiAgICAgICAgV3JpdGUtSG9z
>> "%TEC_B64%" echo(dCAiIDUuIERpYWduw7NzdGljbyBlIGNvcnJlw6fDo28gZGUgV2luZG93cyBVcGRhdGUiIC1Gb3Jl
>> "%TEC_B64%" echo(Z3JvdW5kQ29sb3IgQ3lhbgogICAgICAgIFdyaXRlLUhvc3QgIiA2LiBMaW1wZXphIGRvIHNpc3Rl
>> "%TEC_B64%" echo(bWEiIC1Gb3JlZ3JvdW5kQ29sb3IgQ3lhbgogICAgICAgIFdyaXRlLUhvc3QgIiA3LiBEaWFnbsOz
>> "%TEC_B64%" echo(c3RpY28gZGUgcmVkZSIgLUZvcmVncm91bmRDb2xvciBDeWFuCiAgICAgICAgV3JpdGUtSG9zdCAi
>> "%TEC_B64%" echo(IDguIERpYWduw7NzdGljbyBkZSBkaXNjbyBlIGFybWF6ZW5hbWVudG8iIC1Gb3JlZ3JvdW5kQ29s
>> "%TEC_B64%" echo(b3IgQ3lhbgogICAgICAgIFdyaXRlLUhvc3QgIiA5LiBEaWFnbsOzc3RpY28gZGUgbWVtw7NyaWEs
>> "%TEC_B64%" echo(IENQVSBlIHByb2Nlc3NvcyIgLUZvcmVncm91bmRDb2xvciBDeWFuCiAgICAgICAgV3JpdGUtSG9z
>> "%TEC_B64%" echo(dCAiMTAuIExvZ3MgZSBldmVudG9zIGRvIHNpc3RlbWEiIC1Gb3JlZ3JvdW5kQ29sb3IgQ3lhbgog
>> "%TEC_B64%" echo(ICAgICAgIFdyaXRlLUhvc3QgIjExLiBTZXJ2acOnb3MgZSBpbmljaWFsaXphw6fDo28iIC1Gb3Jl
>> "%TEC_B64%" echo(Z3JvdW5kQ29sb3IgQ3lhbgogICAgICAgIFdyaXRlLUhvc3QgIjEyLiBTZWd1cmFuw6dhIGLDoXNp
>> "%TEC_B64%" echo(Y2EiIC1Gb3JlZ3JvdW5kQ29sb3IgQ3lhbgogICAgICAgIFdyaXRlLUhvc3QgIjEzLiBCYWNrdXAg
>> "%TEC_B64%" echo(dMOpY25pY28gZSBleHBvcnRhw6fDtWVzIiAtRm9yZWdyb3VuZENvbG9yIEN5YW4KICAgICAgICBX
>> "%TEC_B64%" echo(cml0ZS1Ib3N0ICIxNC4gUmVsYXTDs3JpbyBjb21wbGV0byBkbyBzaXN0ZW1hIiAtRm9yZWdyb3Vu
>> "%TEC_B64%" echo(ZENvbG9yIEN5YW4KICAgICAgICBXcml0ZS1Ib3N0ICIxNS4gRmVycmFtZW50YXMgZXh0cmFzIHBh
>> "%TEC_B64%" echo(cmEgdMOpY25pY28iIC1Gb3JlZ3JvdW5kQ29sb3IgQ3lhbgogICAgICAgIFdyaXRlLUhvc3QgIjE2
>> "%TEC_B64%" echo(LiBSZWN1cGVyYcOnw6NvIGF2YW7Dp2FkYSBlIHNvbHXDp8OjbyBkZSBwcm9ibGVtYXMiIC1Gb3Jl
>> "%TEC_B64%" echo(Z3JvdW5kQ29sb3IgQ3lhbgogICAgICAgICRzdGF0dXNEcnkgPSBpZiAoJFNjcmlwdDpEcnlSdW4p
>> "%TEC_B64%" echo(IHsgIkFUSVZBRE8iIH0gZWxzZSB7ICJkZXNhdGl2YWRvIiB9CiAgICAgICAgV3JpdGUtSG9zdCAi
>> "%TEC_B64%" echo(RC4gTW9kbyBzaW11bGHDp8OjbyAoRFJZLVJVTikgWyRzdGF0dXNEcnldIiAtRm9yZWdyb3VuZENv
>> "%TEC_B64%" echo(bG9yIE1hZ2VudGEKICAgICAgICBXcml0ZS1Ib3N0ICIxNy4gU2FpciIgLUZvcmVncm91bmRDb2xv
>> "%TEC_B64%" echo(ciBSZWQKICAgICAgICBXcml0ZS1Ib3N0ICIiCiAgICAgICAgJG9wY2FvID0gUmVhZC1Ib3N0ICJF
>> "%TEC_B64%" echo(c2NvbGhhIHVtYSBvcMOnw6NvIgogICAgICAgIGlmICgkbnVsbCAtZXEgJG9wY2FvIC1hbmQgW0Nv
>> "%TEC_B64%" echo(bnNvbGVdOjpJc0lucHV0UmVkaXJlY3RlZCkgeyBicmVhayB9CgogICAgICAgIHN3aXRjaCAoJG9w
>> "%TEC_B64%" echo(Y2FvKSB7CiAgICAgICAgICAgICIxIiB7IE1lbnUtQXR1YWxpemFjb2VzIH0KICAgICAgICAgICAg
>> "%TEC_B64%" echo(IjIiIHsgTWVudS1HZXJlbmNpYXJQYWNvdGVzIH0KICAgICAgICAgICAgIjMiIHsgTWVudS1Db3Jy
>> "%TEC_B64%" echo(aWdpclBhY290ZXMgfQogICAgICAgICAgICAiNCIgeyBNZW51LURpc21TZmMgfQogICAgICAgICAg
>> "%TEC_B64%" echo(ICAiNSIgeyBNZW51LVdpbmRvd3NVcGRhdGUgfQogICAgICAgICAgICAiNiIgeyBNZW51LUxpbXBl
>> "%TEC_B64%" echo(emEgfQogICAgICAgICAgICAiNyIgeyBNZW51LVJlZGUgfQogICAgICAgICAgICAiOCIgeyBNZW51
>> "%TEC_B64%" echo(LURpc2NvIH0KICAgICAgICAgICAgIjkiIHsgTWVudS1NZW1vcmlhQ3B1IH0KICAgICAgICAgICAg
>> "%TEC_B64%" echo(IjEwIiB7IE1lbnUtTG9nc0V2ZW50b3MgfQogICAgICAgICAgICAiMTEiIHsgTWVudS1TZXJ2aWNv
>> "%TEC_B64%" echo(cyB9CiAgICAgICAgICAgICIxMiIgeyBNZW51LVNlZ3VyYW5jYSB9CiAgICAgICAgICAgICIxMyIg
>> "%TEC_B64%" echo(eyBNZW51LUJhY2t1cEV4cG9ydCB9CiAgICAgICAgICAgICIxNCIgeyBNZW51LVJlbGF0b3Jpb0Nv
>> "%TEC_B64%" echo(bXBsZXRvIH0KICAgICAgICAgICAgIjE1IiB7IE1lbnUtRmVycmFtZW50YXNFeHRyYXMgfQogICAg
>> "%TEC_B64%" echo(ICAgICAgICAiMTYiIHsgTWVudS1SZWN1cGVyYWNhbyB9CiAgICAgICAgICAgICJkIiB7CiAgICAg
>> "%TEC_B64%" echo(ICAgICAgICAgICAkU2NyaXB0OkRyeVJ1biA9IC1ub3QgJFNjcmlwdDpEcnlSdW4KICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgIGlmICgkU2NyaXB0OkRyeVJ1bikgewogICAgICAgICAgICAgICAgICAgIEVzY3JldmVy
>> "%TEC_B64%" echo(LUF2aXNvICJNb2RvIHNpbXVsYWNhbyBBVElWQURPLiBBY29lcyBjb20gd3JhcHBlcnMgc2VyYW8g
>> "%TEC_B64%" echo(c2ltdWxhZGFzOyBhbGd1bnMgY21kbGV0cyBkaXJldG9zIHBvZGVtIGV4ZWN1dGFyLiBDb25maXJh
>> "%TEC_B64%" echo(IGNhZGEgc2FpZGEuIgogICAgICAgICAgICAgICAgfSBlbHNlIHsKICAgICAgICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICBFc2NyZXZlci1TdWNlc3NvICJNb2RvIHNpbXVsYWNhbyBERVNBVElWQURPLiBDb21hbmRvcyBz
>> "%TEC_B64%" echo(ZXJhbyBleGVjdXRhZG9zIG5vcm1hbG1lbnRlLiIKICAgICAgICAgICAgICAgIH0KICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgIFBhdXNhcgogICAgICAgICAgICB9CiAgICAgICAgICAgICIxNyIgewogICAgICAgICAg
>> "%TEC_B64%" echo(ICAgICAgRXNjcmV2ZXItSW5mbyAiRW5jZXJyYW5kbyBzY3JpcHQuIExvZ3Mgc2Fsdm9zIGVtICRT
>> "%TEC_B64%" echo(Y3JpcHQ6TG9nRmlsZSIKICAgICAgICAgICAgICAgIFdyaXRlLUhvc3QgIiIKICAgICAgICAgICAg
>> "%TEC_B64%" echo(ICAgIFdyaXRlLUhvc3QgIk9icmlnYWRvIHBvciB1c2FyIG8gU2NyaXB0IGRlIE1hbnV0ZW7Dp8Oj
>> "%TEC_B64%" echo(byBXaW5kb3dzISIgLUZvcmVncm91bmRDb2xvciBHcmVlbgogICAgICAgICAgICAgICAgZXhpdCAw
>> "%TEC_B64%" echo(CiAgICAgICAgICAgIH0KICAgICAgICAgICAgZGVmYXVsdCB7CiAgICAgICAgICAgICAgICBFc2Ny
>> "%TEC_B64%" echo(ZXZlci1BdmlzbyAiT3BjYW8gaW52YWxpZGEuIEVzY29saGEgdW1hIG9wY2FvIGRlIDEgYSAxNiwg
>> "%TEC_B64%" echo(RCAoc2ltdWxhY2FvKSBvdSAxNyAoU2FpcikuIgogICAgICAgICAgICAgICAgUGF1c2FyCiAgICAg
>> "%TEC_B64%" echo(ICAgICAgIH0KICAgICAgICB9CiAgICB9IHdoaWxlICgkb3BjYW8gLW5lICIxNyIpCn0KCiMgPT09
>> "%TEC_B64%" echo(PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09
>> "%TEC_B64%" echo(CiMgSU7DjUNJTyBETyBTQ1JJUFQKIyA9PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09
>> "%TEC_B64%" echo(PT09PT09PT09PT09PT09PT09PT09PT09PT0KCiMgVmFsaWRhY29lcyBpbmljaWFpcwpUZXN0YXIt
>> "%TEC_B64%" echo(QWRtaW5pc3RyYWRvcgpUZXN0YXItV2luZG93cwpDcmlhci1QYXN0YXMKCkVzY3JldmVyLUxvZyAi
>> "%TEC_B64%" echo(PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PSIKRXNjcmV2ZXItTG9nICJT
>> "%TEC_B64%" echo(Y3JpcHQgZGUgbWFudXRlbmNhbyBXaW5kb3dzIHYkU2NyaXB0OlZlcnNhbyBpbmljaWFkbyIKRXNj
>> "%TEC_B64%" echo(cmV2ZXItTG9nICJVc3VhcmlvOiAkU2NyaXB0OlVzdWFyaW9Mb2dhZG8gfCBDb21wdXRhZG9yOiAk
>> "%TEC_B64%" echo(U2NyaXB0Ok5vbWVDb21wdXRhZG9yIgpFc2NyZXZlci1Mb2cgIldpbmRvd3M6ICRTY3JpcHQ6V2lu
>> "%TEC_B64%" echo(ZG93c1ZlcnNhbyAoQnVpbGQgJFNjcmlwdDpXaW5kb3dzQnVpbGQpICRTY3JpcHQ6V2luZG93c0Fy
>> "%TEC_B64%" echo(cXVpdGV0dXJhIGJpdHMiCkVzY3JldmVyLUxvZyAiPT09PT09PT09PT09PT09PT09PT09PT09PT09
>> "%TEC_B64%" echo(PT09PT09PT09PT09PSIKCiMgRXhpYmUgYXZpc28gaW5pY2lhbAppZiAoLW5vdCAkZW52OkNMRUFO
>> "%TEC_B64%" echo(VE9PTFNfVEVDX1NFTV9DTEVBUikgeyBDbGVhci1Ib3N0IH0KV3JpdGUtSG9zdCAiPT09PT09PT09
>> "%TEC_B64%" echo(PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09IiAtRm9y
>> "%TEC_B64%" echo(ZWdyb3VuZENvbG9yIEdyZWVuCldyaXRlLUhvc3QgIiAgU2NyaXB0IGRlIG1hbnV0ZW7Dp8OjbyBX
>> "%TEC_B64%" echo(aW5kb3dzIHBhcmEgdMOpY25pY28gZGUgaW5mb3Jtw6F0aWNhIiAtRm9yZWdyb3VuZENvbG9yIEdy
>> "%TEC_B64%" echo(ZWVuCldyaXRlLUhvc3QgIiAgVmVyc8OjbyAkU2NyaXB0OlZlcnNhbyIgLUZvcmVncm91bmRDb2xv
>> "%TEC_B64%" echo(ciBHcmVlbgpXcml0ZS1Ib3N0ICI9PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09
>> "%TEC_B64%" echo(PT09PT09PT09PT09PT09PT09PT09PT0iIC1Gb3JlZ3JvdW5kQ29sb3IgR3JlZW4KV3JpdGUtSG9z
>> "%TEC_B64%" echo(dCAiIgpXcml0ZS1Ib3N0ICIgIEJlbS12aW5kbyBhbyBzY3JpcHQgZGUgbWFudXRlbsOnw6NvISIg
>> "%TEC_B64%" echo(LUZvcmVncm91bmRDb2xvciBXaGl0ZQpXcml0ZS1Ib3N0ICIgIExvZ3Mgc2Vyw6NvIHNhbHZvcyBl
>> "%TEC_B64%" echo(bTogJFNjcmlwdDpMb2dEaXIiIC1Gb3JlZ3JvdW5kQ29sb3IgV2hpdGUKV3JpdGUtSG9zdCAiICBS
>> "%TEC_B64%" echo(ZWxhdMOzcmlvcyBlbTogJFNjcmlwdDpSZXBvcnREaXIiIC1Gb3JlZ3JvdW5kQ29sb3IgV2hpdGUK
>> "%TEC_B64%" echo(V3JpdGUtSG9zdCAiIgpXcml0ZS1Ib3N0ICIgIFJlY29tZW5kYS1zZSBjcmlhciB1bSBQT05UTyBE
>> "%TEC_B64%" echo(RSBSRVNUQVVSQcOHw4NPIiAtRm9yZWdyb3VuZENvbG9yIFllbGxvdwpXcml0ZS1Ib3N0ICIgIGFu
>> "%TEC_B64%" echo(dGVzIGRlIGV4ZWN1dGFyIGHDp8O1ZXMgY3LDrXRpY2FzLiIgLUZvcmVncm91bmRDb2xvciBZZWxs
>> "%TEC_B64%" echo(b3cKV3JpdGUtSG9zdCAiIgpXcml0ZS1Ib3N0ICIgIFByZXNzaW9uZSBFbnRlciBwYXJhIGNvbnRp
>> "%TEC_B64%" echo(bnVhci4uLiIgLUZvcmVncm91bmRDb2xvciBHcmF5Clt2b2lkXVtTeXN0ZW0uQ29uc29sZV06OlJl
>> "%TEC_B64%" echo(YWRMaW5lKCkKCiMgSW5pY2lhIG8gbWVudSBwcmluY2lwYWwKTWVudS1QcmluY2lwYWwK
powershell -NoProfile -ExecutionPolicy Bypass -Command "$b = [System.IO.File]::ReadAllText($env:TEC_B64); [System.IO.File]::WriteAllBytes($env:TEC_SCRIPT, [System.Convert]::FromBase64String($b))"
if errorlevel 1 goto TecDecodeFalha
call :TecValidarHash
if /i not "%TEC_HASH%"=="21173c3bdaeeafd370b46438e241af1500daa7a7bc36abeb45ff7ce6ea10561d" goto TecHashFalha
del /f /q "%TEC_B64%" >nul 2>&1
set "TEC_OK=1"
exit /b 0

:TecDecodeFalha
echo Falha ao decodificar o payload do modulo tecnico.
call :Log "Falha ao decodificar o payload do modulo tecnico"
set "TEC_OK=0"
exit /b 1

:TecHashFalha
echo Hash divergente: o modulo reconstruido nao e o esperado.
call :Log "Falha de validacao do hash do modulo tecnico"
set "TEC_OK=0"
exit /b 1

:TecValidarHash
set "TEC_HASH="
for /f "delims=" %%H in ('powershell -NoProfile -Command "(Get-FileHash -Algorithm SHA256 -LiteralPath $env:TEC_SCRIPT).Hash" 2^>nul') do set "TEC_HASH=%%H"
exit /b 0

:: ============================================================================
::  FIM DO SCRIPT
::  Para editar com seguranca: mantenha CRLF, nao use acentos, nao renomeie
::  labels chamados com "call/goto" sem atualizar os chamadores, e teste
::  cada rotina nova a partir do menu antes de publicar.
:: ============================================================================
