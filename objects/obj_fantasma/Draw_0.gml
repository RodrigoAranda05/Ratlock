// flutuando (sobe e desce), com um brilho frio em volta
if (alfa < 0.01) exit;
var by = cy + sin(bob) * 2;
gpu_set_blendmode(bm_add);
draw_sprite_ext(spr_brilho, 0, cx, by, 0.7, 0.7, 0, cor_rgb(0x7f90bd), alfa * 0.35);
gpu_set_blendmode(bm_normal);
draw_sprite_ext(spr_fantasma, floor(bob * 1.3) mod 2, round(cx), round(by), face, 1, 0, c_white, alfa);
