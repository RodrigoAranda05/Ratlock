@echo off
rem Apaga as pastas da ventoinha (feche o GameMaker antes)
cd /d "%~dp0"
if exist "objects\obj_ventoinha" rmdir /s /q "objects\obj_ventoinha"
if exist "objects\obj_vent_sopra_cima" rmdir /s /q "objects\obj_vent_sopra_cima"
if exist "objects\obj_vent_sopra_dir" rmdir /s /q "objects\obj_vent_sopra_dir"
if exist "objects\obj_vent_sopra_esq" rmdir /s /q "objects\obj_vent_sopra_esq"
if exist "objects\obj_vent_suga_baixo" rmdir /s /q "objects\obj_vent_suga_baixo"
if exist "objects\obj_vent_suga_cima" rmdir /s /q "objects\obj_vent_suga_cima"
if exist "objects\obj_vent_suga_dir" rmdir /s /q "objects\obj_vent_suga_dir"
if exist "objects\obj_vent_suga_esq" rmdir /s /q "objects\obj_vent_suga_esq"
if exist "objects\obj_ventilacao" rmdir /s /q "objects\obj_ventilacao"
if exist "sprites\spr_vent_sopra_h" rmdir /s /q "sprites\spr_vent_sopra_h"
if exist "sprites\spr_vent_sopra_v" rmdir /s /q "sprites\spr_vent_sopra_v"
if exist "sprites\spr_vent_suga_h" rmdir /s /q "sprites\spr_vent_suga_h"
if exist "sprites\spr_vent_suga_v" rmdir /s /q "sprites\spr_vent_suga_v"
rem frames antigos da tocha (com fundo cinza)
if exist "sprites\spr_tocha\597d1f83-b363-40a9-bdcb-0019740d01a3.png" del /q "sprites\spr_tocha\597d1f83-b363-40a9-bdcb-0019740d01a3.png"
if exist "sprites\spr_tocha\d5bfa9bc-81f3-4b33-9038-4cb733fb7f9b.png" del /q "sprites\spr_tocha\d5bfa9bc-81f3-4b33-9038-4cb733fb7f9b.png"
if exist "sprites\spr_tocha\layers\597d1f83-b363-40a9-bdcb-0019740d01a3" rmdir /s /q "sprites\spr_tocha\layers\597d1f83-b363-40a9-bdcb-0019740d01a3"
if exist "sprites\spr_tocha\layers\d5bfa9bc-81f3-4b33-9038-4cb733fb7f9b" rmdir /s /q "sprites\spr_tocha\layers\d5bfa9bc-81f3-4b33-9038-4cb733fb7f9b"
echo Pronto!
pause
