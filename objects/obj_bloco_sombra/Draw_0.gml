// aceso (no escuro): pedra roxa escura com um brilho frio no meio; com luz: só o contorno pontilhado
var c1 = cor_rgb(0x8a6ad0), c2 = cor_rgb(0x3c2a64), c3 = cor_rgb(0x1e1432);
if (ativo)
{
    draw_sprite_ext(spr_pixel, 0, casa_x, casa_y, TL, TL, 0, c2, 1);
    draw_sprite_ext(spr_pixel, 0, casa_x, casa_y, TL, 1, 0, c1, 1);
    draw_sprite_ext(spr_pixel, 0, casa_x, casa_y, 1, TL, 0, c1, 1);
    draw_sprite_ext(spr_pixel, 0, casa_x, casa_y + TL - 1, TL, 1, 0, c3, 1);
    draw_sprite_ext(spr_pixel, 0, casa_x + TL - 1, casa_y, 1, TL, 0, c3, 1);
    draw_sprite_ext(spr_pixel, 0, casa_x + 5, casa_y + 5, 6, 6, 0, c1, 0.5 + 0.2 * sin(global.tempo_jogo * 3 + casa_y));
    if (brilho > 0) { gpu_set_blendmode(bm_add); draw_sprite_ext(spr_brilho, 0, casa_x + 8, casa_y + 8, 0.5, 0.5, 0, c1, brilho * 0.6); gpu_set_blendmode(bm_normal); }
}
else
{
    for (var i = 0; i < TL; i += 3)
    {
        draw_sprite_ext(spr_pixel, 0, casa_x + i, casa_y, 1, 1, 0, c1, 0.5);
        draw_sprite_ext(spr_pixel, 0, casa_x + i, casa_y + TL - 1, 1, 1, 0, c1, 0.5);
        draw_sprite_ext(spr_pixel, 0, casa_x, casa_y + i, 1, 1, 0, c1, 0.5);
        draw_sprite_ext(spr_pixel, 0, casa_x + TL - 1, casa_y + i, 1, 1, 0, c1, 0.5);
    }
}
