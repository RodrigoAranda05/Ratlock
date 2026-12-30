// o fogo dançando com um brilho quente em volta
gpu_set_blendmode(bm_add);
draw_sprite_ext(spr_brilho, 0, x + 8, y + 8, 0.9, 0.9, 0, cor_rgb(0xff8a3a), 0.28 + 0.06 * sin(global.tempo_jogo * 9 + fase_fogo));
draw_sprite_ext(spr_brilho, 0, x + 8, y + 9, 0.35, 0.35, 0, cor_rgb(0xffc825), 0.4);
gpu_set_blendmode(bm_normal);
draw_sprite(spr_fogueira, floor(global.tempo_jogo * 8 + fase_fogo) mod 4, x, y);
if (random(1) < 0.08) part(x + 4 + random(8), y + 4, (random(1) - 0.5) * 20, -30 - random(30), 0.6, -30, "a", (random(1) < 0.5) ? 0xffa214 : 0xff5000);
