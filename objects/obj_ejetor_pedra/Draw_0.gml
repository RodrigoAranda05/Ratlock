var s = (direcao == 2) ? -1 : 1;
if (pedra != undefined) draw_sprite_ext(spr_bola_pedra, 0, round(pedra.x), round(pedra.y), 1, 1, pedra.giro, c_white, 1);
draw_sprite_ext(spr_ejetor, 1, x + 8 - s * recuo, y + 8, 1, 1, dir_angulo(direcao), c_white, 1);
