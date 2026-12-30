// quem leva fogo (lampião / tocha) tem um brilho quente em volta, tremendo
if (leva_luz && estado_esq == "vivo")
{
    gpu_set_blendmode(bm_add);
    var _fx = x + w / 2 + face * 5, _fy = y + h / 2 + 1;
    draw_sprite_ext(spr_brilho, 0, _fx, _fy, 0.55, 0.55, 0, cor_rgb(0xff8a3a), 0.22 + 0.04 * sin(global.tempo_jogo * 13 + xstart * 0.1));
    draw_sprite_ext(spr_brilho, 0, _fx, _fy, 0.2, 0.2, 0, cor_rgb(0xffc825), 0.35);
    gpu_set_blendmode(bm_normal);
}
// esqueleto: de pé (andando / parado), desmontando, caído (escombro) ou voltando a vida
var sp = esq_sprites();
var tp = (tipo == "L" || tipo == "F") ? tipo : "G";
var bx = round(x + w / 2);                // pé do esqueleto
var by = round(y + h);
var spr_parado = sp.parado[$ tp];
var spr_morto = sp.morto[$ tp];

if (estado_esq == "vivo")
{
    if (velh != 0)
    {
        var base = (tp == "L") ? 8 : ((tp == "F") ? 12 : 4);
        draw_sprite_ext(sp.andar, base + floor(global.tempo_jogo * 8) % 4, bx, by, face, 1, 0, c_white, 1);
    }
    else
    {
        var nq = sprite_get_number(spr_parado);
        draw_sprite_ext(spr_parado, floor(global.tempo_jogo * 6) % nq, bx, by, face, 1, 0, c_white, 1);
    }
    if (alerta != 0) draw_sprite(spr_alerta, 0, x + 5, y - 14);
}
else if (estado_esq == "desmontando" || estado_esq == "morto")
{
    // caído: quem desenha os restos é o obj_ossos (a caixa de ossos que o rato empurra)
    if (!instance_exists(ossos)) draw_sprite_ext(spr_morto, 0, bx, by, face, 1, 0, c_white, 1);
}
else
{
    // montando: os ossos tremem e depois o esqueleto se levanta
    if (t_esq < 0.3)
    {
        var tremor2 = (floor(t_esq * 40) % 2 == 0) ? 1 : -1;
        draw_sprite_ext(spr_morto, 0, bx + tremor2, by, face, 1, 0, c_white, 1);
    }
    else
    {
        var k = clamp((t_esq - 0.3) / 0.4, 0, 1);
        k = 1 - (1 - k) * (1 - k);
        draw_sprite_ext(spr_parado, 0, bx, by, face, 0.4 + 0.6 * k, 0, c_white, 1);
    }
}
