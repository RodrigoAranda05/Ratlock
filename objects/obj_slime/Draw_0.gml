// gosma no bloco em que o slime está grudado (fixa), depois o slime respirando, achatado quando alguém quica
var cg = cor_rgb(0x1e6f50), cc = cor_rgb(0x33984b);
for (var k = 0; k < array_length(gosma); k++)
{
    var g = gosma[k];
    switch (lado)
    {
        case 0: draw_sprite_ext(spr_pixel, 0, x - 1 + g[0], y + h, 1, g[1], 0, (g[1] > 2) ? cg : cc, 0.9); break;            // escorre para baixo no bloco do chão
        case 1: draw_sprite_ext(spr_pixel, 0, x - 1 + g[0], y - g[1], 1, g[1], 0, (g[1] > 2) ? cg : cc, 0.9); break;        // no bloco de cima
        case 2: draw_sprite_ext(spr_pixel, 0, x - g[1], y - 1 + g[0], g[1], 1, 0, (g[1] > 2) ? cg : cc, 0.9); break;        // no bloco da esquerda
        case 3: draw_sprite_ext(spr_pixel, 0, x + w, y - 1 + g[0], g[1], 1, 0, (g[1] > 2) ? cg : cc, 0.9); break;           // no bloco da direita
    }
}
var sx = 1 + 0.25 * amassa;
var sy = 1 - 0.35 * amassa;
var q = floor(global.tempo_jogo * 8 + fase_anim) % 12;
// a base do sprite (origem 8,16) fica encostada no bloco
switch (lado)
{
    case 1: draw_sprite_ext(spr_slime, q, round(x + w / 2), round(y), sx, sy, 180, c_white, 1); break;
    case 2: draw_sprite_ext(spr_slime, q, round(x), round(y + h / 2), sx, sy, -90, c_white, 1); break;
    case 3: draw_sprite_ext(spr_slime, q, round(x + w), round(y + h / 2), sx, sy, 90, c_white, 1); break;
    default: desenha_sprite_agua(spr_slime, q, round(x + w / 2), round(y + h), sx, sy, 1, superficie_agua(x + w / 2, y + h - 3)); break;
}
