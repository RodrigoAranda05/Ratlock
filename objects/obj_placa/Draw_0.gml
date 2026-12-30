// a placa (afunda quando tem peso) e, com o tempo correndo, uma barrinha que encolhe em cima dela
var px = coluna * TL, py = linha * TL;
var afunda = pisado ? 1 : 0;
var c = cor_rgb(cores[cor]);
draw_sprite_ext(spr_pixel, 0, px + 1, py + 14, 14, 2, 0, cor_rgb(0x424c6e), 1);
draw_sprite_ext(spr_pixel, 0, px + 2, py + 12 + afunda, 12, 2 - afunda, 0, c, 1);
draw_sprite_ext(spr_pixel, 0, px + 2, py + 12 + afunda, 12, 1, 0, merge_colour(c, c_white, 0.35), 1);
if (ligada && !pisado)
{
    var k = clamp(tempo / max(0.1, segundos), 0, 1);
    var pisca = (tempo < 2 && floor(tempo * 8) mod 2 == 0);
    draw_sprite_ext(spr_pixel, 0, px + 1, py + 7, 14, 3, 0, cor_rgb(0x1a1c2c), 0.8);
    draw_sprite_ext(spr_pixel, 0, px + 2, py + 8, round(12 * k), 1, 0, pisca ? c_white : c, 1);
}
