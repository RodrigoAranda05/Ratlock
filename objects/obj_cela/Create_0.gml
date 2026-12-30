// ===== obj_cela: a cela que tomba (núcleo do UNCAGED) =====
// Migalha, o rato, está preso a uma bola de ferro. A cela 13x13 gira presa por um eixo no meio: toda vez
// que ele POUSA de um pulo, a bola bate no chão e a cela tomba 90°. A física roda nas coordenadas da cela
// (em blocos): g diz qual lado da cela está embaixo agora. O desenho vai numa surface 208x208 que é
// girada na tela; os personagens são desenhados "em pé" (girados ao contrário da cela).
// Peças do mapa: veja carrega_fases (scr_fases).

#macro CN 13                 // tamanho da cela em blocos
#macro CT 16                 // pixels por bloco
#macro CH 0.35               // meia largura da caixa do rato (em blocos)
#macro C_GRAV 30
#macro C_PULO 10.8
#macro C_CORRE 4.4
#macro C_QUEDA 14
#macro C_MOLA 17.5
#macro C_GATO 2
#macro C_MORC 3

dn = [[0, 1], [1, 0], [0, -1], [-1, 0]];      // "para baixo" em cada g
info = global.fases[global.fase_atual];

// ---------- lê o mapa ----------
grade = [];             // grade[y][x] = caractere
spk = []; rev = []; tap = []; mol = []; ini = [];
q_pos = undefined; p_pos = [1, 1]; k_pos = [1, 1]; d_pos = [1, 1, 0];
var _m = info.mapa;
for (var yy = 0; yy < CN; yy++)
{
    var linha_m = _m[yy];
    grade[yy] = [];
    for (var xx = 0; xx < CN; xx++)
    {
        var c = string_char_at(linha_m, xx + 1);
        grade[yy][xx] = c;
        if (c == "P") p_pos = [xx, yy];
        else if (c == "K") k_pos = [xx, yy];
        else if (c == "0" || c == "1" || c == "2" || c == "3") d_pos = [xx, yy, real(c)];
        else if (c == "^") array_push(spk, [xx, yy, 0]);
        else if (c == ">") array_push(spk, [xx, yy, 3]);
        else if (c == "v") array_push(spk, [xx, yy, 2]);
        else if (c == "<") array_push(spk, [xx, yy, 1]);
        else if (c == "R") array_push(rev, [xx, yy]);
        else if (c == "4" || c == "5" || c == "6" || c == "7") array_push(tap, [xx, yy, real(c) - 4]);
        else if (c == "a" || c == "b" || c == "c" || c == "d") array_push(mol, [xx, yy, ord(c) - ord("a")]);
        else if (c == "Q") q_pos = [xx, yy];
        else if (c == "G" || c == "M" || c == "W") array_push(ini, {c: c, x: xx + 0.5, y: yy + ((c == "G") ? 1 - CH - 0.001 : 0.5), v: -1, vy: 0});
    }
}
global.queijos = (q_pos != undefined) ? [{pego: false}] : [];
global.pulos_fase = 0;

// ---------- estado do rato ----------
s = {x: p_pos[0] + 0.5, y: p_pos[1] + 1 - CH - 0.001, vx: 0, vy: 0, g: 0, dir: 1, key: false, used: 0, air: 0, n: 0, pulo: false, spin: 0, q: false, ev: "", mola: undefined, alvo: 0, ox: 0, oy: 0};
face = 1;
mx = 0;
buf = 0;                 // pulo guardado (apertou um pouco antes de pousar)
estado_c = "in";
morte = {vx: 0, vy: 0, explodiu: false};   // golpe da morte: trava, é jogado para trás girando e piscando, depois explode         // in, play, die, win
tm = 0;                  // tempo no estado
t = 0;
ang = 0; ang_de = 0;     // ângulo da cela na tela (graus, sentido horário como no protótipo)
rot = 1;                 // 0..1 animação do tombo; < 1 = tombando (o jogo espera)
baque = false;
gv = 0;                  // lado de baixo que a paleta/desenho usa (troca no meio do tombo)
sh = 0;                  // tremor
sz = 0;                  // achatado do rato
mt = -9; ml = undefined; // última mola usada (anima)
bits = [];               // partículas [x, y, vx, vy, vida, cor]
anim_t = 0;
bola = {x: s.x - 0.6, y: s.y + 0.1, vx: 0, vy: 0};
superf = -1;

// ---------- grade ----------
solido = function(_x, _y)
{
    if (_y < 0 || _y >= CN || _x < 0 || _x >= CN) return true;
    return grade[_y][_x] == "#";
}
bate = function(_x, _y)
{
    return solido(floor(_x - CH), floor(_y - CH)) || solido(floor(_x + CH), floor(_y - CH))
        || solido(floor(_x - CH), floor(_y + CH)) || solido(floor(_x + CH), floor(_y + CH));
}
// caixa de colisão: o rato é mais alto (C_ALTO a mais para "cima"), então não passa por vão de 1 bloco
#macro C_ALTO 0      // altura extra do rato na colisão: 0 = quadrado (girar nunca prende). A regra dos 2 blocos fica no desenho das fases
extensoes = function(_e)
{
    var e0 = CH, e1 = CH, f0 = CH, f1 = CH;                 // esq., dir., cima, baixo
    if (_e == s)
    {
        var d = dn[s.g];
        if (d[0] > 0) e0 += C_ALTO; if (d[0] < 0) e1 += C_ALTO;
        if (d[1] > 0) f0 += C_ALTO; if (d[1] < 0) f1 += C_ALTO;
    }
    return [e0, e1, f0, f1];
}
bate_caixa = function(_x, _y, _k)
{
    var x0 = floor(_x - _k[0]), x1 = floor(_x + _k[1]), y0 = floor(_y - _k[2]), y1 = floor(_y + _k[3]);
    for (var j = y0; j <= y1; j++) for (var i = x0; i <= x1; i++) if (solido(i, j)) return true;
    return false;
}
// anda num eixo; encosta na parede se bater (devolve true se bateu)
anda = function(_e, _ax, _ay, _d)
{
    var k = extensoes(_e);
    var nx = _e.x + _ax * _d, ny = _e.y + _ay * _d;
    if (!bate_caixa(nx, ny, k)) { _e.x = nx; _e.y = ny; return false; }
    var E = 0.0001, sg = sign((_ax + _ay) * _d);
    if (_ax != 0) _e.x = (sg > 0) ? floor(nx + k[1]) - k[1] - E : floor(nx - k[0]) + 1 + k[0] + E;
    else _e.y = (sg > 0) ? floor(ny + k[3]) - k[3] - E : floor(ny - k[2]) + 1 + k[2] + E;
    return true;
}
// entrar na porta: retângulo do tamanho do sprite da porta (24x28 px = 1,5 x 1,75 bloco), em pé sobre a base.
// (os 3x3 livres em volta continuam valendo só para montar as fases)
na_porta = function()
{
    var dd = dn[d_pos[2]];
    var cx = d_pos[0] + 0.5 - dd[0] * 0.375, cy = d_pos[1] + 0.5 - dd[1] * 0.375;   // centro do desenho da porta
    var hx = (dd[0] != 0) ? 0.875 : 0.75, hy = (dd[1] != 0) ? 0.875 : 0.75;            // metade da largura/altura
    return abs(s.x - cx) < hx * 0.6 && abs(s.y - cy) < hy * 0.6;     // o centro do rato tem que estar bem dentro da porta
}
perto = function(_c, _r) { return abs(s.x - _c[0] - 0.5) < _r + CH && abs(s.y - _c[1] - 0.5) < _r + CH; }
// o rato está pisando neste item (tapete/mola) com a base dele virada para baixo?
pisa = function(_lista, _w)
{
    var d = dn[s.g];
    for (var i = 0; i < array_length(_lista); i++)
    {
        var c = _lista[i];
        var ox = s.x - c[0] - 0.5, oy = s.y - c[1] - 0.5;
        if (c[2] == s.g && abs(ox * d[1] - oy * d[0]) < _w && abs(ox * d[0] + oy * d[1]) < 0.3) return c;
    }
    return undefined;
}

// ---------- inimigos: esqueleto (anda e cai) e morcegos (voam reto, não caem) ----------
mexe_inimigos = function()
{
    var d = dn[s.g], r = [d[1], -d[0]];
    for (var i = 0; i < array_length(ini); i++)
    {
        var e = ini[i];
        if (e.c == "G")
        {
            e.vy = min(C_QUEDA, e.vy + C_GRAV * DT);
            if (anda(e, d[0], d[1], e.vy * DT))
            {
                e.vy = 0;
                var a = 0.4 * e.v, bx = e.x + r[0] * a + d[0] * 0.6, by = e.y + r[1] * a + d[1] * 0.6;     // tem chão à frente?
                if (!solido(floor(bx), floor(by)) || anda(e, r[0], r[1], e.v * C_GATO * DT)) e.v = -e.v;
            }
        }
        else if (anda(e, (e.c == "M") ? 1 : 0, (e.c == "W") ? 1 : 0, e.v * C_MORC * DT)) e.v = -e.v;
        if (abs(e.x - s.x) < 0.52 && abs(e.y - s.y) < 0.52 && !global.invencivel) return true;
    }
    return false;
}

// ---------- um passo da física (igual ao protótipo) ----------
passo = function(_mx, _pula)
{
    s.ev = ""; s.spin = 0;
    var gira = false;
    if (_pula && s.air < 0.08) { s.vy = -C_PULO; s.air = 1; s.n++; s.pulo = true; s.ev = "jump"; }    // o giro só vem ao pousar
    var d = dn[s.g], r = [d[1], -d[0]];
    s.vx += clamp(_mx * C_CORRE - s.vx, -1, 1);
    s.vy = min(C_QUEDA, s.vy + C_GRAV * DT);
    if (s.vx != 0 && anda(s, r[0], r[1], s.vx * DT)) s.vx = 0;
    if (anda(s, d[0], d[1], s.vy * DT))
    {
        if (s.vy > 0) { if (s.air > 0.1) s.ev = "land"; s.air = 0; gira = s.pulo; }
        s.vy = 0;
        if (s.air == 0)
        {
            if (pisa(tap, 0.6) != undefined) { if (gira) s.ev = "soft"; gira = false; s.pulo = false; }    // tapete: pousou, não gira
            else
            {
                s.mola = pisa(mol, 0.5);
                if (s.mola != undefined) { s.vy = -C_MOLA; s.air = 1; s.pulo = true; gira = false; s.ev = "mola"; }     // mola: quica alto
            }
        }
    }
    else s.air += DT;
    // espinhos
    for (var i = 0; i < array_length(spk); i++)
    {
        var e = spk[i], q = dn[e[2]];
        var cx = e[0] + 0.5 + q[0] * 0.27, cy = e[1] + 0.5 + q[1] * 0.27;
        // na largura do espinho vale o bloco quase inteiro (pisou um pouquinho = morre); na altura, só a parte das pontas
        var hw = (q[0] != 0) ? 0.2 + CH - 0.05 : 0.5 + CH - 0.12, hh = (q[1] != 0) ? 0.2 + CH - 0.05 : 0.5 + CH - 0.12;
        if (abs(s.x - cx) < hw && abs(s.y - cy) < hh && !global.invencivel) { s.ev = "die"; return; }
    }
    if (mexe_inimigos()) { s.ev = "die"; return; }
    if (q_pos != undefined && !s.q && perto(q_pos, 0.25)) { s.q = true; s.ev = "queijo"; }
    for (var i = 0; i < array_length(rev); i++)
    {
        if (!((s.used >> i) & 1) && perto(rev[i], 0.2)) { s.used |= (1 << i); s.dir = -s.dir; s.ev = "rev"; }
    }
    if (!s.key && perto(k_pos, 0.25)) { s.key = true; s.ev = "key"; }
    if (s.key && na_porta()) { s.ev = "win"; return; }
    if (gira)
    {
        s.spin = s.dir; s.g = (s.g + s.dir + 4) mod 4; s.pulo = false; s.vx = 0; s.vy = 0; s.air = 1;
        var dg = dn[s.g], kk = extensoes(s), x_antes = s.x, y_antes = s.y;
        for (var i = 0; i < 12 && bate_caixa(s.x, s.y, kk); i++) { s.x += dg[0] * 0.05; s.y += dg[1] * 0.05; }
        s.ox = x_antes - s.x; s.oy = y_antes - s.y;        // o desenho escorrega até a posição nova durante o tombo (sem "teleporte")
    }
}

// ---------- bola de ferro: enfeite preso ao rato por uma corrente ----------
bola_bate = function(_x, _y)
{
    var BR = 0.22;
    return solido(floor(_x - BR), floor(_y - BR)) || solido(floor(_x + BR), floor(_y - BR))
        || solido(floor(_x - BR), floor(_y + BR)) || solido(floor(_x + BR), floor(_y + BR));
}
mexe_bola = function()
{
    var d = dn[s.g], ox = bola.x, oy = bola.y;
    bola.vx = bola.vx * 0.98 + d[0] * C_GRAV * DT;
    bola.vy = bola.vy * 0.98 + d[1] * C_GRAV * DT;
    var nx = bola.x + bola.vx * DT, ny = bola.y + bola.vy * DT;
    var q = point_distance(nx, ny, s.x, s.y);
    if (q > 0.75) { nx = s.x + (nx - s.x) * 0.75 / q; ny = s.y + (ny - s.y) * 0.75 / q; }
    if (!bola_bate(nx, bola.y)) bola.x = nx;
    if (!bola_bate(bola.x, ny)) bola.y = ny;
    for (var i = 0; i < 20 && (bola_bate(bola.x, bola.y) || point_distance(bola.x, bola.y, s.x, s.y) > 0.95); i++)
    {
        bola.x += (s.x - bola.x) * 0.12; bola.y += (s.y - bola.y) * 0.12;
    }
    bola.vx = (bola.x - ox) / DT; bola.vy = (bola.y - oy) / DT;
    if (s.air < 0.05) { if (d[0] != 0) bola.vy *= 0.8; else bola.vx *= 0.8; }
}

// partículas (em blocos, no espaço da cela). _tipo: "faisca" (cai), "brilho" (estrelinha em +), "poeira" (sai rente ao chão e sobe devagar)
estoura = function(_n, _cores, _x, _y, _tipo = "faisca")
{
    var d = dn[s.g];                          // "para baixo" agora
    repeat (_n)
    {
        var p = {x: _x, y: _y, vx: 0, vy: 0, c: _cores[irandom(array_length(_cores) - 1)], tipo: _tipo, gx: d[0], gy: d[1]};
        if (_tipo == "poeira")
        {
            var lado = choose(-1, 1), v = 0.6 + random(1.2);
            p.x += d[0] * 0.28 - d[1] * lado * 0.3; p.y += d[1] * 0.28 + d[0] * lado * 0.3;     // na altura do pé, dos lados (não some atrás do rato)
            p.vx = -d[1] * lado * v - d[0] * (0.2 + random(0.5));
            p.vy = d[0] * lado * v - d[1] * (0.2 + random(0.5));
            p.v0 = 0.35 + random(0.25); p.t = (_tipo == "brilho") ? choose(1.2, 1.5) : choose(2, 2.5, 3);
        }
        else
        {
            var a = random(2 * pi), v = (_tipo == "brilho") ? 1.5 + random(2) : 2 + random(3);
            p.vx = cos(a) * v; p.vy = sin(a) * v - d[1] * 2; p.vx -= d[0] * 2;
            p.v0 = (_tipo == "brilho") ? 0.35 + random(0.25) : 0.3 + random(0.3);
            p.t = (_tipo == "brilho") ? choose(1.2, 1.5) : choose(2, 2.5, 3);
        }
        p.v = p.v0;
        array_push(bits, p);
    }
}

// ---------- HUD (chamado pelo obj_ui, dentro da GUI 480x272) ----------
desenha_hud_cela = function()
{
    // sem textos na tela durante a fase (pedido do jogador)
}

// ---------- desenho: helpers ----------
// gira o vetor (vx, vy) pelo ângulo _a (graus, anti-horário na tela, como o draw_sprite_ext)
gira_v = function(_vx, _vy, _a)
{
    return [_vx * dcos(_a) + _vy * dsin(_a), -_vx * dsin(_a) + _vy * dcos(_a)];
}
// desenha o sprite com o CENTRO dele em (cx, cy), girado _a graus
desenha_centro = function(_spr, _img, _cx, _cy, _a, _xs = 1, _ys = 1, _cor = c_white, _al = 1)
{
    var ox = (sprite_get_width(_spr) / 2 - sprite_get_xoffset(_spr)) * _xs;
    var oy = (sprite_get_height(_spr) / 2 - sprite_get_yoffset(_spr)) * _ys;
    var v = gira_v(ox, oy, _a);
    draw_sprite_ext(_spr, _img, _cx - v[0], _cy - v[1], _xs, _ys, _a, _cor, _al);
}
// retângulo no "espaço do bloco": base virada para o lado b (0 baixo, 1 dir., 2 cima, 3 esq.);
// (lx, ly) é o canto do retângulo em relação ao centro do bloco, com a base para baixo
rect_local = function(_cx, _cy, _b, _lx, _ly, _w, _h, _cor, _al = 1)
{
    var v = gira_v(_lx, _ly, _b * 90);
    draw_sprite_ext(spr_pixel, 0, _cx + v[0], _cy + v[1], _w, _h, _b * 90, _cor, _al);
}
livre = function(_x, _y) { return !solido(_x, _y); }
// distância (em blocos, contando diagonal) de cada parede até o espaço livre mais perto; índice [y + 1][x + 1], de -1 a CN
dist_ar = [];
for (var yy = -1; yy <= CN; yy++)
{
    var lin = [];
    for (var xx = -1; xx <= CN; xx++)
    {
        var dm = 99;
        for (var j = -3; j <= 3; j++) for (var i = -3; i <= 3; i++) if (!solido(xx + i, yy + j)) dm = min(dm, max(abs(i), abs(j)));
        array_push(lin, solido(xx, yy) ? dm : 0);
    }
    array_push(dist_ar, lin);
}
