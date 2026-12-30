var v = dir_vetor(direcao);
for (var k = 0; k < array_length(flechas); k++) draw_sprite_ext(spr_flecha, 0, round(flechas[k].x), round(flechas[k].y), 1, 1, dir_angulo(direcao), c_white, 1);
draw_sprite_ext(spr_ejetor, 0, x + 8 - v[0] * recuo, y + 8 - v[1] * recuo, 1, 1, dir_angulo(direcao), c_white, 1);
