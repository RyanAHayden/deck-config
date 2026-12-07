@echo off
rem PartyDeck: runs Plutonium (same args as plutonium-bootstrapper-win32.exe: MODE GAMEDIR ...) with
rem partydeck-autojoin.sh beside it on the Linux side, which joins this instance to whichever one starts a match.
set "g=%~2"
set "g=%g:\=/%"
set "g=%g:~2%"
for %%I in ("%~dp0.") do set "n=%%~nxI"
del "%~dp0partydeck_exit" 2>nul
start.exe /unix /bin/bash "%g%/%n%/partydeck-autojoin.sh" %1 "%g%"
start "" /wait "%~dp0plutonium-bootstrapper-win32.exe" %*
echo.>"%~dp0partydeck_exit"
