@echo off
REM Apaga os arquivos do CUBO, que saiu do jogo (feche o GameMaker antes).
REM Eles continuam no git (commit "Ajustes de bug e visuais"), se um dia quiser de volta.
cd /d "%~dp0"
if exist "scripts\scr_cubo" rmdir /s /q "scripts\scr_cubo"
if exist "objects\obj_cubo" rmdir /s /q "objects\obj_cubo"
if exist "rooms\rm_molde" rmdir /s /q "rooms\rm_molde"
echo Pronto! Pode abrir o projeto de novo.
pause
(goto) 2>nul & del "%~f0"
