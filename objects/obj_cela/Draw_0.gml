// ===== desenha a cela numa surface e gira na tela =====
rato_d = undefined;
if (rot >= 1) ang = round(ang / 90) * 90;          // parado: ângulo exato, sem pixel torto
var SO = CT;                                 // anel de tijolos em volta da cela (px)
var TAM = CN * CT + SO * 2;
if (!surface_exists(superf)) superf = surface_create(TAM, TAM);
var cx = room_width / 2, cy = room_height / 2;

// fundo padrão do jogo (o miolo da cela é transparente e mostra ele)
draw_clear(c_black);
var cam = view_camera[0];
draw_sprite_stretched(spr_fundo_0, 0, camera_get_view_x(cam), camera_get_view_y(cam), camera_get_view_width(cam), camera_get_view_height(cam));

surface_set_target(superf);
draw_clear_alpha(c_black, 0);
// paredes: só a "casca" em volta do espaço livre aparece, então a sala tem o formato do mapa (não precisa ser quadrada).
// distância 1 do ar = bloco do tileset; distância 2 = tijolos com a borda de fora irregular; mais longe = fundo.
for (var yy = -1; yy <= CN; yy++)
{
    for (var xx = -1; xx <= CN; xx++)
    {
        if (!solido(xx, yy)) continue;
        var dd = dist_ar[yy + 1][xx + 1];
        if (dd > 2) continue;
        var q;
        if (dd == 2)
        {
            if (((xx * 73 + yy * 151 + 7) mod 11 + 11) mod 11 < 3) continue;
            q = 46 + abs(xx * 3 + yy * 5) mod 4;
        }
        else
        {
            q = bloco_pedra(livre(xx, yy - 1), livre(xx, yy + 1), livre(xx - 1, yy), livre(xx + 1, yy),
                livre(xx - 1, yy - 1), livre(xx + 1, yy - 1), livre(xx - 1, yy + 1), livre(xx + 1, yy + 1), xx, yy);
            if (q == 20 || q >= 46) q = 46 + abs(xx * 3 + yy * 5) mod 4;
        }
        draw_sprite(spr_pedra, q, SO + xx * CT, SO + yy * CT);
    }
}
// espinhos (a base é o lado preso na parede)
for (var i = 0; i < array_length(spk); i++)
{
    var e = spk[i];
    desenha_espinho(SO + e[0] * CT, SO + e[1] * CT, [0, 2, 1, 3][e[2]]);
}
// porta (fechada; aberta quando o rato tem a chave)
var db = d_pos[2];
var vp = gira_v(0, -6, db * 90);                           // porta padrão (24x28, origem 0,0), pé na borda do bloco
var vo = gira_v(-12, -14, db * 90);
draw_sprite_ext(spr_porta, s.key ? 1 : 0, SO + d_pos[0] * CT + 8 + round(vp[0] + vo[0]), SO + d_pos[1] * CT + 8 + round(vp[1] + vo[1]), 1, 1, db * 90, c_white, 1);
// engrenagens que invertem o giro (somem depois de usadas)
for (var i = 0; i < array_length(rev); i++)
{
    if ((s.used >> i) & 1) continue;
    var gx = SO + rev[i][0] * CT + 8, gy = SO + rev[i][1] * CT + 8;
    var nf = sprite_get_number(spr_engrenagem);
    var fr = ((floor(t * 10) * s.dir) mod nf + nf) mod nf;    // gira no sentido atual da cela
    draw_sprite(spr_engrenagem, fr, gx, gy);
}
// tapetes (abafam a bola: pousar aqui não tomba)
for (var i = 0; i < array_length(tap); i++)
{
    var c = tap[i], tx = SO + c[0] * CT + 8, ty = SO + c[1] * CT + 8;
    rect_local(tx, ty, c[2], -8, 4, 16, 4, cor_rgb(0x24121f));
    rect_local(tx, ty, c[2], -8, 5, 16, 3, cor_rgb(0xd8344f));
    rect_local(tx, ty, c[2], -8, 6, 16, 1, cor_rgb(0xffc531));
}
// molas
for (var i = 0; i < array_length(mol); i++)
{
    var c = mol[i], tx = SO + c[0] * CT + 8, ty = SO + c[1] * CT + 8;
    var a = t - mt;
    var hm = (ml != undefined && ml[0] == c[0] && ml[1] == c[1] && a < 0.5) ? 7 + 5 * exp(-a * 7) * cos(a * 30) : 7;
    for (var k = 0; k < 4; k++) rect_local(tx, ty, c[2], (k mod 2 == 0) ? -4 : 1, 8 - (k + 1) * hm / 4, 3, 2, cor_rgb(0x24121f));
    rect_local(tx, ty, c[2], -7, 6 - hm, 14, 3, cor_rgb(0x24121f));
    rect_local(tx, ty, c[2], -6, 7 - hm, 12, 1, cor_rgb(0x3fc48a));
}
// queijo, chave, inimigos e rato ficam "em pé" na tela (girados ao contrário da cela)
if (q_pos != undefined && !s.q) desenha_centro(spr_queijo, 0, SO + q_pos[0] * CT + 8, SO + q_pos[1] * CT + 8 + sin(t * 3) * 1, ang);
if (!s.key) desenha_centro(spr_chave, 0, SO + k_pos[0] * CT + 8, SO + k_pos[1] * CT + 8 + sin(t * 4) * 1.3, ang);
for (var i = 0; i < array_length(ini); i++)
{
    var e = ini[i];
    var ex = SO + e.x * CT, ey = SO + e.y * CT;
    if (e.c == "G")
    {
        var d = dn[s.g];
        var pe2 = gira_v(0, CH * CT, ang); var fx = round(ex + pe2[0]), fy = round(ey + pe2[1]);      // pé do esqueleto
        draw_sprite_ext(spr_esq_andar, 4 + floor(t * 8) mod 4, fx, fy, sign(e.v), 1, ang, c_white, 1);
    }
    else desenha_centro(spr_morcego, floor(t * 12) mod sprite_get_number(spr_morcego), ex, ey, ang, (e.v < 0) ? -1 : 1, 1);
}
// bola de ferro e corrente
if (estado_c != "die" || !morte.explodiu)
{
    var d = dn[s.g];
    var fo = (rot < 1) ? 1 - clamp(rot, 0, 1) : 0;
    var pc = gira_v(0, 0.28 * CT, ang);
    var rx = SO + (s.x + s.ox * fo) * CT + pc[0], ry = SO + (s.y + s.oy * fo) * CT + pc[1];
    var bx = SO + bola.x * CT, by = SO + bola.y * CT;
    var kk = (estado_c == "win") ? max(0, 1 - tm * 2.5) : 1;
    if (kk > 0.5) for (var i = 1; i < 5; i++)
    {
        var lx = round(rx + (bx - rx) * i / 5), ly = round(ry + (by - ry) * i / 5);
        draw_sprite_ext(spr_pixel, 0, lx - 1, ly - 1, 2, 2, 0, cor_rgb(0x5d5d5d), 1);
    }
    // sprite fixo (não deforma) e girado junto com a tela para o brilho ficar sempre em cima
    draw_sprite_ext(spr_bola_ferro, 0, round(bx), round(by), kk, kk, ang, c_white, 1);

    // o rato (pé no chão do lado de baixo)
    var spr = spr_rato_parado, idx = floor(t * 4) mod 8;
    if (s.air > 0.08 && rot >= 1)
    {
        if (s.vy < 0) { spr = spr_rato_pulo; idx = 3; }
        else { spr = spr_rato_queda; idx = min(7, floor((s.vy / C_QUEDA) * 8)); }
    }
    else if (mx != 0) { spr = spr_rato_andando; idx = floor(anim_t * 12) mod 8; }
    if (s.key) idx += 8;
    var sq = ((s.air > 0.08 && rot >= 1) ? 1.06 : 1) - ((rot < 0) ? 0.3 : sz * 0.15);
    var pe = gira_v(0, CH * CT, ang);                          // "para baixo" da tela, contínuo durante o tombo (não pula de lado)
    var px = round(SO + (s.x + s.ox * fo) * CT + pe[0]), py = round(SO + (s.y + s.oy * fo) * CT + pe[1]);
    var giro_m = 0, pisca = false;
    if (estado_c == "die")
    {
        spr = spr_rato_queda; idx = (s.key ? 8 : 0) + 4;
        giro_m = (tm > 0.07) ? face * (tm - 0.07) * 240 : 0;          // leve giro para trás
        pisca = (tm < 0.05) || (tm > 0.16 && tm < 0.2) || (tm > 0.29 && tm < 0.32);   // três piscadas brancas bem curtas
        px = round(SO + s.x * CT); py = round(SO + s.y * CT);
    }
    // o rato é desenhado depois, direto na tela (sem girar o sprite duas vezes, que deixava um olho maior)
    rato_d = {spr: spr, idx: idx, px: px, py: py, kk: kk, giro: giro_m + ((estado_c == "win") ? tm * 700 : 0), pisca: pisca};
}
draw_set_circle_precision(24);
// faíscas, brilhos e poeira: bolinhas redondas que encolhem e somem
for (var i = 0; i < array_length(bits); i++)
{
    var b = bits[i];
    var k = b.v / b.v0;
    var rr = max(1, b.t * min(1, k * 1.4));
    var al = (b.tipo == "poeira") ? min(1, k * 2) : min(1, k * 2.5);
    draw_set_alpha(al);
    draw_circle_colour(SO + b.x * CT, SO + b.y * CT, rr, cor_rgb(b.c), cor_rgb(b.c), false);
}
draw_set_alpha(1);
surface_reset_target();

// a cela na tela: girada pelo eixo, um pouco menor durante o tombo (cabe na tela) e tremendo no baque
var turn = abs(dsin(2 * ang));
var esc = (rot >= 1) ? 1 : 1 - 0.25 * turn;
var ty2 = cy + sin(sh * 22) * sh * 3;
var a_tela = -ang;
var vc = gira_v(TAM / 2 * esc, TAM / 2 * esc, a_tela);
draw_surface_ext(superf, round(cx - vc[0]), round(ty2 - vc[1]), esc, esc, a_tela, c_white, 1);
if (rato_d != undefined)
{
    var ox0 = round(cx - vc[0]), oy0 = round(ty2 - vc[1]);
    var rp = gira_v(rato_d.px * esc, rato_d.py * esc, a_tela);
    if (rato_d.pisca) gpu_set_fog(true, c_white, 0, 0);
    draw_sprite_ext(rato_d.spr, rato_d.idx, round(ox0 + rp[0]), round(oy0 + rp[1]), face * rato_d.kk * esc, rato_d.kk * esc, rato_d.giro, c_white, 1);
    if (rato_d.pisca) gpu_set_fog(false, c_white, 0, 0);
}

// ícone do sentido do giro (canto de cima à esquerda): horário ou anti-horário; dá um pulinho quando inverte
if (!variable_instance_exists(id, "icone_dir")) { icone_dir = s.dir; icone_pop = 0; }
if (icone_dir != s.dir) { icone_dir = s.dir; icone_pop = 1; }
icone_pop = max(0, icone_pop - DT * 3);
var ic_esc = 1 + icone_pop * 0.6;
draw_sprite_ext(spr_icone_giro, 0, camera_get_view_x(view_camera[0]) + 14, camera_get_view_y(view_camera[0]) + 14, s.dir * ic_esc, ic_esc, -icone_pop * 90 * s.dir, c_white, 1);
