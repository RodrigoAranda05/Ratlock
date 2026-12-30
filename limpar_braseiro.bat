@echo off
rem Apaga as pastas do braseiro (trocado pela alavanca). Feche o GameMaker antes.
cd /d "%~dp0"
if exist "objects\obj_braseiro" rmdir /s /q "objects\obj_braseiro"
if exist "sprites\spr_braseiro" rmdir /s /q "sprites\spr_braseiro"
echo Pronto!
pause
