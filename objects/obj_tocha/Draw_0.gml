// acesa: quadros 0-3 (o fogo dança) com um brilho quente pequeno em volta da chama; apagada: quadro 4
if (acesa)
{
    gpu_set_blendmode(bm_add);
    draw_sprite_ext(spr_brilho, 0, x + 8, y + 3, 0.6, 0.6, 0, cor_rgb(0xff8a3a), 0.22 + 0.05 * sin(global.tempo_jogo * 11 + fase_fogo * 2));
    draw_sprite_ext(spr_brilho, 0, x + 8, y + 3, 0.22, 0.22, 0, cor_rgb(0xffc825), 0.35);
    gpu_set_blendmode(bm_normal);
}
draw_sprite(spr_tocha, acesa ? floor(global.tempo_jogo * 9 + fase_fogo) % 4 : 4, x, y);
