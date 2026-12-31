@echo off
setlocal enabledelayedexpansion
mode con: cols=100 lines=30 >nul 2>&1

:: Go to script's directory
cd /d "%~dp0"

:: Check for ODT setup.exe
if not exist "setup.exe" (
    echo [ERROR] setup.exe is missing
    echo Please download the Office Deployment Tool and place setup.exe in the script directory
    pause & exit /b 1
)

:: Check for administrator privileges
fltmc >nul 2>&1
if errorlevel 1 (
    echo This script must be run with Administrator privileges
    pause & exit /b 1
)

:: Initialize
call :INIT
call :INIT_PROGRAMS
call :DESELECT_ALL

:: Main interface
:OFFICE_MENU
cls
echo.
echo                                                 \\^^!//
echo                                                 (o o)
echo              -------------------------------oOOo-(_)-oOOo-------------------------------
echo                                   Microsoft Office Installation Tool
echo              ---------------------------------------------------------------------------
echo.

:: Set Office version message
if "%OPTV%"=="365" set "VERSION_MSG=Office 365"
if "%OPTV%"=="2024" set "VERSION_MSG=Office 2024 (LTSC)"
if "%OPTV%"=="2021" set "VERSION_MSG=Office 2021"
if "%OPTV%"=="2019" set "VERSION_MSG=Office 2019"

:: Set installation mode message
if "%OPTM%"=="%ON%" set "MOD_MSG=Online Installation"
if "%OPTM%,%OFILES%"=="%OFF%,%OFF%" set "MOD_MSG=Download Offline Files"
if "%OPTM%,%OFILES%"=="%OFF%,%ON%" set "MOD_MSG=Offline Installation"

:: Set language message
set "LANG_MSG=%OPTL%"
if "%OPTL%"=="MatchOS" set "LANG_MSG=Match OS"

call :RENDER_COLUMNS

echo.
if "%OPTA%"=="UNINSTALL" (set "ACT_MSG=Uninstall") else (set "ACT_MSG=Install")
echo    [U] Action:       %ACT_MSG%
if "%OPTA%"=="INSTALL" echo    [V] Version:      %VERSION_MSG%
if "%OPTA%"=="INSTALL" echo    [L] Language:     %LANG_MSG%
if "%OPTA%"=="INSTALL" echo    [M] Mode:         %MOD_MSG%
echo    [C] Activate        
echo.
echo              ---------------------------------------------------------------------------
echo.
echo                      [A] Select All          [D] Deselect All          [0] Exit
echo.

set "choice=" & set /p "choice=--> Select an option and press [S] to Start: "

if "%choice%"=="" goto OFFICE_MENU
if "%choice%"=="0" exit /b
if /i "%choice%"=="V" (call :TOGGLE_VERSION & goto OFFICE_MENU)
if /i "%choice%"=="L" (call :TOGGLE_LANGUAGE & goto OFFICE_MENU)
if /i "%choice%"=="M" (call :TOGGLE_MODE & goto OFFICE_MENU)
if /i "%choice%"=="A" (call :SELECT_ALL & goto OFFICE_MENU)
if /i "%choice%"=="D" (call :DESELECT_ALL & goto OFFICE_MENU)
if /i "%choice%"=="S" goto CONTINUE
if /i "%choice%"=="U" (call :TOGGLE_ACTION & goto OFFICE_MENU)
if /i "%choice%"=="C" (cls & call :ACTIVATE & pause & goto OFFICE_MENU)

call :TOGGLE_ITEM
goto OFFICE_MENU

:CONTINUE
if "%OPTA%"=="UNINSTALL" goto UNINSTALL

:: Publisher is only offered for Office 2021 and 2019
set "NO_PUB=0"
if "%OPTV%"=="365" set "NO_PUB=1"
if "%OPTV%"=="2024" set "NO_PUB=1"
if "%NO_PUB%"=="1" if "%OPT6%"=="%ON%" (
    set "OPT6=%OFF%"
    echo. & echo Publisher is not available for this version and was deselected
    pause & goto OFFICE_MENU
)

:: Collect every selected program into a single quoted list
set "toInstall="
for /L %%i in (1,1,%MAX_PROGS%) do (
    if "!OPT%%i!"=="%ON%" (
        for %%V in (ITEM%%i) do set "toInstall=!toInstall! "!%%V!""
    )
)

if not defined toInstall (
    echo. & echo No programs selected
    pause & goto OFFICE_MENU
)

cls & echo Selected programs:
for %%P in (!toInstall!) do echo     - %%~P

echo.
echo    Installation Architecture: %ARCH_MSG%
echo    Installation Version: %OPTV%
echo    Language: %LANG_MSG%
echo    Installation Mode: %MOD_MSG%

echo. & call :CHOICE "Do you want to continue?" Y
if errorlevel 2 (
    echo. & echo The operation was cancelled
    pause & goto OFFICE_MENU
)

if "%OPTM%"=="%ON%" goto ONLINE_INSTALL
if "%OPTM%,%OFILES%"=="%OFF%,%OFF%" goto DOWNLOAD_FILES
if "%OPTM%,%OFILES%"=="%OFF%,%ON%" goto OFFLINE_INSTALL
exit /b

:DOWNLOAD_FILES
echo. & echo Downloading Microsoft Office files
call :CONFIG
if errorlevel 1 (pause & goto OFFICE_MENU)
"setup.exe" /download "%CONFIG_FILE%"
set "RC=!errorlevel!"
if not "!RC!"=="0" (
    echo. & echo [ERROR] Downloading Microsoft Office files failed - exit code: !RC!
    call :DEL_CONFIG
    pause & goto OFFICE_MENU
)
:: Mark offline files as available and return to the menu
set "OFILES=%ON%"
call :DEL_CONFIG
echo. & echo Download completed
pause & goto OFFICE_MENU

:OFFLINE_INSTALL
echo. & echo Installing Microsoft Office (using previously downloaded files)
call :CONFIG
if errorlevel 1 (pause & goto OFFICE_MENU)
"setup.exe" /configure "%CONFIG_FILE%"
set "RC=!errorlevel!"
if not "!RC!"=="0" (
    echo. & echo [ERROR] Installing Microsoft Office from downloaded files failed - exit code: !RC!
    call :DEL_CONFIG
    pause & goto OFFICE_MENU
)

echo. & call :CHOICE "Delete Microsoft Office installation files?" N
if errorlevel 2 goto END
rd /s /q "Office"
if exist "Office" (
    echo [ERROR] Could not delete Microsoft Office Installation Files: !CD!\Office
) else (
    set "OFILES=%OFF%"
    set "OPTM=%ON%"
)
goto END

:ONLINE_INSTALL
echo. & echo Downloading and Installing Microsoft Office
call :CONFIG
if errorlevel 1 (pause & goto OFFICE_MENU)
"setup.exe" /configure "%CONFIG_FILE%"
set "RC=!errorlevel!"
if not "!RC!"=="0" (
    echo. & echo [ERROR] Downloading and Installing Microsoft Office failed - exit code: !RC!
    call :DEL_CONFIG
    pause & goto OFFICE_MENU
)
goto END

:END
echo Disabling Microsoft Office Telemetry
reg add "HKLM\SOFTWARE\Microsoft\Office\Common\ClientTelemetry" /v "DisableTelemetry" /t REG_DWORD /d "00000001" /f >nul

echo. & call :ACTIVATE

call :DEL_CONFIG
echo. & echo The operation is done.
pause & call :DESELECT_ALL & goto OFFICE_MENU


:UNINSTALL
echo. & echo Scanning installed Microsoft Office products
call :DETECT_INSTALLED
if not defined INST_SUITE if not defined INST_VISIO if not defined INST_PROJECT if not defined INST_PROOF (
    echo. & echo [ERROR] No installed Microsoft Office Click-to-Run products were detected
    pause & goto OFFICE_MENU
)

:: Split the selection into "installed" (to remove) and "not installed" (skipped)
set "toRemove=" & set "notFound="
for /L %%i in (1,1,%MAX_PROGS%) do (
    if "!OPT%%i!"=="%ON%" (
        if "!INST%%i!"=="%ON%" (
            for %%V in (ITEM%%i) do set "toRemove=!toRemove! "!%%V!""
        ) else (
            for %%V in (ITEM%%i) do set "notFound=!notFound! "!%%V!""
            set "OPT%%i=%OFF%"
        )
    )
)

if not defined toRemove if not defined notFound (
    echo. & echo No programs selected
    pause & goto OFFICE_MENU
)

cls
if defined notFound (
    echo Not installed, will be skipped:
    for %%P in (!notFound!) do echo     - %%~P
    echo.
)
if not defined toRemove (
    echo None of the selected programs are installed
    pause & goto OFFICE_MENU
)

echo Programs that will be REMOVED:
for %%P in (!toRemove!) do echo     - %%~P

echo. & echo All other installed Office programs will be kept.
echo. & call :CHOICE "Do you want to continue?" N
if errorlevel 2 (
    echo. & echo The operation was cancelled
    pause & goto OFFICE_MENU
)

set "USE_VER=1"

:UNINSTALL_RUN
echo. & echo Removing selected Microsoft Office programs
call :UNINSTALL_CONFIG
if errorlevel 1 (pause & goto OFFICE_MENU)
"setup.exe" /configure "%CONFIG_FILE%"
set "RC=!errorlevel!"
if not "!RC!"=="0" (
    call :DEL_CONFIG
    echo. & echo [ERROR] Removing the selected Microsoft Office programs failed - exit code: !RC!
    if defined INST_VER if "!USE_VER!"=="1" (
        echo.
        echo The installed build %INST_VER% may no longer be available on Microsoft servers.
        echo Retrying without a fixed version may update Office to the latest build.
        call :CHOICE "Retry without a fixed version?" N
        if not errorlevel 2 (
            set "USE_VER=0"
            goto UNINSTALL_RUN
        )
    )
    pause & goto OFFICE_MENU
)

call :DEL_CONFIG
echo. & echo The operation is done.
pause & call :DESELECT_ALL & goto OFFICE_MENU

:INIT
:: Set configuration file path
set "CONFIG_FILE=%TEMP%\OfficeConfig.xml"

:: Delete the old configuration file if exists
call :DEL_CONFIG

:: Define basic variables
set "ON=(YES)"
set "OFF=(NO)"

:: Determine processor architecture automatically
if "%PROCESSOR_ARCHITECTURE%"=="AMD64" (
    set "CPU=64"
    set "ARCH_MSG=64-bit"
) else if "%PROCESSOR_ARCHITECTURE%"=="ARM64" (
    set "CPU=64"
    set "ARCH_MSG=64-bit (ARM64)"
) else (
    set "CPU=32"
    set "ARCH_MSG=32-bit"
)

:: Additional check for 64-bit OS running 32-bit cmd
if "%PROCESSOR_ARCHITEW6432%"=="AMD64" (
    set "CPU=64"
    set "ARCH_MSG=64-bit (Auto-detected from 64-bit OS)"
)

:: Check for offline files and set default mode dynamically
if exist "Office\Data\*.cab" (
    set "OFILES=%ON%"
    set "OPTM=%OFF%"
) else (
    set "OFILES=%OFF%"
    set "OPTM=%ON%"
)

:: Set default Office version
set "OPTV=365"

:: Language: ar-sa, en-us, fr-fr, MatchOS (uses the language of the installed Windows)
set "OPTL=en-us"

:: Action: INSTALL or UNINSTALL
set "OPTA=INSTALL"

goto :eof

:INIT_PROGRAMS
set "MAX_PROGS=12"

set "ITEM1=Word"
set "ITEM2=Excel"
set "ITEM3=PowerPoint"
set "ITEM4=Outlook"
set "ITEM5=OneNote"
set "ITEM6=Publisher"
set "ITEM7=Access"
set "ITEM8=Visio"
set "ITEM9=Project"
set "ITEM10=Proofing Tools"
set "ITEM11=Teams"
set "ITEM12=OneDrive"

:: ODT app IDs for the apps that belong to the main Office suite (used by ExcludeApp)
set "APP1=Word"
set "APP2=Excel"
set "APP3=PowerPoint"
set "APP4=Outlook"
set "APP5=OneNote"
set "APP6=Publisher"
set "APP7=Access"
set "APP11=Teams"
set "APP12=OneDrive"
goto :eof

:: Renders items in three columns, marking selected ones with *
:RENDER_COLUMNS
set /a "ROWS=(MAX_PROGS+2)/3"
for /L %%r in (1,1,%ROWS%) do (
    set "line="
    for %%x in (1 2 3) do (
        set /a "idx=%%r+ROWS*(%%x-1)"
        set "cell=                         "
        if !idx! leq !MAX_PROGS! (
            for %%V in (ITEM!idx!) do for %%W in (OPT!idx!) do (
                set "cell=  [!idx!] !%%V!"
                if "!%%W!"=="!ON!" set "cell=* [!idx!] !%%V!"
            )
        )
        set "cell=!cell!                          "
        set "cell=!cell:~0,25!"
        set "line=!line!!cell!"
    )
    echo                  !line!
)
goto :eof

:: Toggles one item; delayed expansion keeps unusual input from breaking the parser
:TOGGLE_ITEM
set "isNum=1" & for /f "delims=0123456789" %%C in ("%choice%") do set "isNum=0"
set "matched=0"
if "!isNum!"=="1" if defined OPT!choice! (
    for %%V in (OPT!choice!) do (
        if "!%%V!"=="%ON%" (set "%%V=%OFF%") else (set "%%V=%ON%")
    )
    set "matched=1"
)
if "!matched!"=="0" (
    echo. & echo Invalid or out-of-range input: !choice!
    pause
)
goto :eof

:TOGGLE_ACTION
if "%OPTA%"=="INSTALL" (set "OPTA=UNINSTALL") else (set "OPTA=INSTALL")
goto :eof

:TOGGLE_MODE
if "%OPTM%"=="%ON%" (set "OPTM=%OFF%") else (set "OPTM=%ON%")
goto :eof

:SELECT_ALL
for /L %%i in (1,1,%MAX_PROGS%) do set "OPT%%i=%ON%"
goto :eof

:DESELECT_ALL
for /L %%i in (1,1,%MAX_PROGS%) do set "OPT%%i=%OFF%"
goto :eof

:TOGGLE_VERSION
if "%OPTV%"=="365" (set "OPTV=2024") else if "%OPTV%"=="2024" (set "OPTV=2021") else if "%OPTV%"=="2021" (set "OPTV=2019") else (set "OPTV=365")
goto :eof

:TOGGLE_LANGUAGE
if "%OPTL%"=="ar-sa" (set "OPTL=en-us") else if "%OPTL%"=="en-us" (set "OPTL=fr-fr") else if "%OPTL%"=="fr-fr" (set "OPTL=MatchOS") else (set "OPTL=ar-sa")
goto :eof

:: Detect what is currently installed (Click-to-Run registry)
:DETECT_INSTALLED
set "INST_SUITE=" & set "INST_VISIO=" & set "INST_PROJECT=" & set "INST_PROOF="
set "INST_CPU=" & set "INST_LANG=" & set "INST_VER=" & set "INST_CHANNEL=" & set "EXCL="
for /L %%i in (1,1,%MAX_PROGS%) do set "INST%%i=%OFF%"

set "C2R=HKLM\SOFTWARE\Microsoft\Office\ClickToRun\Configuration"

set "PRODIDS="
for /f "tokens=2,*" %%A in ('reg query "%C2R%" /v ProductReleaseIds 2^>nul ^| find "ProductReleaseIds"') do set "PRODIDS=%%B"
if not defined PRODIDS goto :eof

for /f "tokens=2,*" %%A in ('reg query "%C2R%" /v Platform 2^>nul ^| find "Platform"') do (
    if /i "%%B"=="x86" (set "INST_CPU=32") else (set "INST_CPU=64")
)
for /f "tokens=2,*" %%A in ('reg query "%C2R%" /v ClientCulture 2^>nul ^| find "ClientCulture"') do set "INST_LANG=%%B"
for /f "tokens=2,*" %%A in ('reg query "%C2R%" /v VersionToReport 2^>nul ^| find "VersionToReport"') do set "INST_VER=%%B"

:: Split product IDs: suite / Visio / Project / Proofing Tools
set "PRODIDS=!PRODIDS:,= !"
for %%P in (!PRODIDS!) do (
    set "pid=%%P"
    set "kind=SUITE"
    if not "!pid:Visio=!"=="!pid!" set "kind=VISIO"
    if not "!pid:Project=!"=="!pid!" set "kind=PROJECT"
    if not "!pid:Proofing=!"=="!pid!" set "kind=PROOF"
    if not "!pid:LanguagePack=!"=="!pid!" set "kind=SKIP"
    if "!kind!"=="SUITE" set "INST_SUITE=%%P"
    if "!kind!"=="VISIO" set "INST_VISIO=%%P"
    if "!kind!"=="PROJECT" set "INST_PROJECT=%%P"
    if "!kind!"=="PROOF" set "INST_PROOF=%%P"
)

if defined INST_VISIO   set "INST8=%ON%"
if defined INST_PROJECT set "INST9=%ON%"
if defined INST_PROOF   set "INST10=%ON%"

if defined INST_SUITE (
    rem Perpetual VL channels apply to volume products only
    if not "!INST_SUITE:Volume=!"=="!INST_SUITE!" for %%Y in (2024 2021 2019) do (
        if not "!INST_SUITE:%%Y=!"=="!INST_SUITE!" set "INST_CHANNEL=PerpetualVL%%Y"
    )
    for /f "tokens=2,*" %%A in ('reg query "%C2R%" /v "!INST_SUITE!.ExcludedApps" 2^>nul ^| find "ExcludedApps"') do set "EXCL=%%B"
    for %%i in (1 2 3 4 5 6 7 11 12) do call :CHECK_EXCL %%i !APP%%i!
)
goto :eof

:CHECK_EXCL
:: %1 = item index, %2 = ODT app id
set "INST%~1=%ON%"
echo ,%EXCL%,| find /i ",%~2," >nul && set "INST%~1=%OFF%"
goto :eof

:COUNT_EXTRA
:: Counts extra suite apps (Lync / Groove) that are installed so they are not lost
echo ,%EXCL%,| find /i ",%~1," >nul || set /a KEEP_SUITE+=1
goto :eof

:: Build removal configuration
:UNINSTALL_CONFIG
echo Creating Removal Configuration File
call :DEL_CONFIG

set "LANG_ID=%INST_LANG%"
if not defined LANG_ID set "LANG_ID=%OPTL%"
set "CPU_ID=%INST_CPU%"
if not defined CPU_ID set "CPU_ID=%CPU%"
set "CH_ATTR="
if defined INST_CHANNEL set "CH_ATTR= Channel="%INST_CHANNEL%""
set "VER_ATTR="
if defined INST_VER if not "%USE_VER%"=="0" set "VER_ATTR= Version="%INST_VER%""

:: Count suite apps to remove / to keep
set /a SEL_SUITE=0, KEEP_SUITE=0
for %%i in (1 2 3 4 5 6 7 11 12) do (
    if "!INST%%i!"=="%ON%" (
        if "!OPT%%i!"=="%ON%" (set /a SEL_SUITE+=1) else (set /a KEEP_SUITE+=1)
    )
)
if defined INST_SUITE (
    call :COUNT_EXTRA lync
    call :COUNT_EXTRA groove
)

set "NEED_REMOVE=0"
if %SEL_SUITE% gtr 0 if %KEEP_SUITE% equ 0 set "NEED_REMOVE=1"
if "%OPT8%"=="%ON%" set "NEED_REMOVE=1"
if "%OPT9%"=="%ON%" set "NEED_REMOVE=1"
if "%OPT10%"=="%ON%" set "NEED_REMOVE=1"

echo ^<?xml version="1.0" encoding="utf-8"?^> > "%CONFIG_FILE%"
echo ^<Configuration^> >> "%CONFIG_FILE%"

:: Remove only selected apps of the suite, keep the others
if %SEL_SUITE% gtr 0 if %KEEP_SUITE% gtr 0 (
    echo    ^<Add OfficeClientEdition="%CPU_ID%"%CH_ATTR%%VER_ATTR%^> >> "%CONFIG_FILE%"
    echo      ^<Product ID="%INST_SUITE%"^> >> "%CONFIG_FILE%"
    echo        ^<Language ID="%LANG_ID%" /^> >> "%CONFIG_FILE%"
    for %%X in (!EXCL:,= !) do echo        ^<ExcludeApp ID="%%X" /^> >> "%CONFIG_FILE%"
    for %%i in (1 2 3 4 5 6 7 11 12) do (
        if "!INST%%i!"=="%ON%" if "!OPT%%i!"=="%ON%" (
            for %%V in (APP%%i) do echo        ^<ExcludeApp ID="!%%V!" /^> >> "%CONFIG_FILE%"
        )
    )
    echo      ^</Product^> >> "%CONFIG_FILE%"
    echo    ^</Add^> >> "%CONFIG_FILE%"
)

if "%NEED_REMOVE%"=="1" (
    echo    ^<Remove All="FALSE"^> >> "%CONFIG_FILE%"
    if %SEL_SUITE% gtr 0 if %KEEP_SUITE% equ 0 echo      ^<Product ID="%INST_SUITE%" /^> >> "%CONFIG_FILE%"
    if "%OPT8%"=="%ON%" echo      ^<Product ID="%INST_VISIO%" /^> >> "%CONFIG_FILE%"
    if "%OPT9%"=="%ON%" echo      ^<Product ID="%INST_PROJECT%" /^> >> "%CONFIG_FILE%"
    if "%OPT10%"=="%ON%" echo      ^<Product ID="%INST_PROOF%" /^> >> "%CONFIG_FILE%"
    echo    ^</Remove^> >> "%CONFIG_FILE%"
)

echo    ^<Display Level="Full" AcceptEULA="TRUE" /^> >> "%CONFIG_FILE%"
echo    ^<Property Name="ForceAppShutdown" Value="TRUE" /^> >> "%CONFIG_FILE%"
echo ^</Configuration^> >> "%CONFIG_FILE%"

if not exist "%CONFIG_FILE%" (
    echo. & echo [ERROR] Failed to create configuration file
    exit /b 1
)
exit /b 0

:: Build installation / download configuration
:CONFIG
call :DEL_CONFIG

:: Channel and product IDs for the selected version
if "%OPTV%"=="365" (
    set "CHANNEL=Current"
    set "SUITE_ID=O365ProPlusRetail"
    set "VISIO_ID=VisioProRetail"
    set "PROJECT_ID=ProjectProRetail"
) else (
    set "CHANNEL=PerpetualVL%OPTV%"
    set "SUITE_ID=ProPlus%OPTV%Volume"
    set "VISIO_ID=VisioPro%OPTV%Volume"
    set "PROJECT_ID=ProjectPro%OPTV%Volume"
)

set "NEEDMAIN=%OFF%"
for %%i in (1 2 3 4 5 6 7 11 12) do if "!OPT%%i!"=="%ON%" set "NEEDMAIN=%ON%"

echo ^<?xml version="1.0" encoding="utf-8"?^> > "%CONFIG_FILE%"
echo ^<Configuration^> >> "%CONFIG_FILE%"
echo    ^<Add OfficeClientEdition="%CPU%" Channel="%CHANNEL%" MigrateArch="TRUE"^> >> "%CONFIG_FILE%"

if "%NEEDMAIN%"=="%ON%" (
    echo      ^<Product ID="%SUITE_ID%"^> >> "%CONFIG_FILE%"
    echo        ^<Language ID="%OPTL%" /^> >> "%CONFIG_FILE%"
    echo        ^<ExcludeApp ID="Lync" /^> >> "%CONFIG_FILE%"
    echo        ^<ExcludeApp ID="Groove" /^> >> "%CONFIG_FILE%"
    echo        ^<ExcludeApp ID="Bing" /^> >> "%CONFIG_FILE%"
    for %%i in (1 2 3 4 5 6 7 11 12) do (
        if "!OPT%%i!"=="%OFF%" echo        ^<ExcludeApp ID="!APP%%i!" /^> >> "%CONFIG_FILE%"
    )
    echo      ^</Product^> >> "%CONFIG_FILE%"
)

if "%OPT8%"=="%ON%" call :ADD_PRODUCT %VISIO_ID%
if "%OPT9%"=="%ON%" call :ADD_PRODUCT %PROJECT_ID%
if "%OPT10%"=="%ON%" call :ADD_PRODUCT ProofingTools

echo    ^</Add^> >> "%CONFIG_FILE%"
echo    ^<Updates Enabled="FALSE" /^> >> "%CONFIG_FILE%"
echo    ^<Display Level="Full" AcceptEULA="TRUE" /^> >> "%CONFIG_FILE%"
echo    ^<Property Name="ForceAppShutdown" Value="TRUE" /^> >> "%CONFIG_FILE%"
echo    ^<AppSettings^> >> "%CONFIG_FILE%"
echo        ^<User Key="software\microsoft\office\16.0\common" Name="ui theme" Value="5" Type="REG_DWORD" App="office16" Id="L_OfficeTheme" /^> >> "%CONFIG_FILE%"
echo        ^<User Key="software\microsoft\office\16.0\common" Name="default ui theme" Value="5" Type="REG_DWORD" App="office16" Id="L_OfficeDefaultTheme" /^> >> "%CONFIG_FILE%"
echo    ^</AppSettings^> >> "%CONFIG_FILE%"
echo ^</Configuration^> >> "%CONFIG_FILE%"

if not exist "%CONFIG_FILE%" (
    echo. & echo [ERROR] Failed to create configuration file
    exit /b 1
)
exit /b 0

:ADD_PRODUCT
:: %1 = product ID
echo      ^<Product ID="%~1"^> >> "%CONFIG_FILE%"
echo        ^<Language ID="%OPTL%" /^> >> "%CONFIG_FILE%"
echo        ^<ExcludeApp ID="Bing" /^> >> "%CONFIG_FILE%"
echo      ^</Product^> >> "%CONFIG_FILE%"
goto :eof

:DEL_CONFIG
if exist "%CONFIG_FILE%" del /f /q "%CONFIG_FILE%" >nul 2>&1
goto :eof

:CHOICE
:: %1 = question, %2 = default answer (Y or N)
:: Returns errorlevel 1 for Yes, 2 for No
set "HINT=y/N"
if /i "%~2"=="Y" set "HINT=Y/n"

:: Pressing Enter keeps the default value
set "ANS=%~2"
set /p "ANS=%~1 [%HINT%]: "
if /i "!ANS!"=="Y" exit /b 1
if /i "!ANS!"=="N" exit /b 2

echo. & echo Please enter Y or N
goto CHOICE

:ACTIVATE
call :CHOICE "Do you want to activate Microsoft Office using (MAS)?" Y
if %errorlevel% equ 1 (
    echo. & echo The script will open in a new window. Follow the on-screen instructions
    powershell -NoP -EP Bypass -c "irm https://get.activated.win | iex"
)
goto :eof
