// aceso: quadros 0-3 (o fogo dança); apagado: quadro 4 (só a brasa escura)
draw_sprite(spr_braseiro, acesa ? floor(global.tempo_jogo * 9 + fase_fogo) % 4 : 4, x, y);
