// pedra com borda clara só nos lados expostos (o bloco do tileset depende de quais lados estão expostos).
// O quadro é calculado uma vez só: olhar os 8 vizinhos a cada quadro deixava o jogo lento.
if (quadro < 0) quadro = quadro_pedra(coluna, linha);
draw_sprite(spr_pedra, quadro, x, y);
