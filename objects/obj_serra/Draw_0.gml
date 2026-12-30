// a fenda do trilho e a serra girando
var cf = cor_rgb(0x1a1c2c);
if (trilho == undefined) exit;
if (eixo == 1) draw_sprite_ext(spr_pixel, 0, trilho[0] - 1, trilho[1], 2, trilho[3] - trilho[1] + 1, 0, cf, 0.9);
else draw_sprite_ext(spr_pixel, 0, trilho[0], trilho[1] - 1, trilho[2] - trilho[0] + 1, 2, 0, cf, 0.9);
draw_sprite(spr_serra, floor(giro) mod 4, round(cx), round(cy));
