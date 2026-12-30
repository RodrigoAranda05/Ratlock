// os ossos do tipo do esqueleto (o pé do sprite fica no meio de baixo da caixa de colisão)
if (!instance_exists(dono)) exit;
var sp = esq_sprites();
var tp = (dono.tipo == "L" || dono.tipo == "F") ? dono.tipo : "G";
var bx = round(x + w / 2);
var by = round(y + h);
if (dono.estado_esq == "desmontando" && dono.t_esq < 0.12)
{
    // treme de pé antes de cair aos pedaços
    var tremor = (floor(dono.t_esq * 60) % 2 == 0) ? 1 : -1;
    draw_sprite_ext(sp.parado[$ tp], 0, bx + tremor, by, dono.face, 1, 0, c_white, 1);
}
else draw_sprite_ext(sp.morto[$ tp], 0, bx, by, dono.face, 1, 0, c_white, 1);
