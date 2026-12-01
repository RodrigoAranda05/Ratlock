// ===== água das fases =====
// A água (tiles "m", obj_poca) é desenhada de uma vez por uma instância só (o "líder", a primeira poça).
// A superfície de cada lago é uma fileira de molinhas (uma a cada 2 px): o rato caindo, a caixa, a chave,
// a cascata do bueiro e o vento das ventoinhas empurram as molas e a onda corre pelo lago.

#macro AGUA_COL 2                // largura de cada coluna da superfície, em px
#macro AGUA_COR 0x2f63d6         // azul do corpo d'água
#macro AGUA_ALFA 0.62

// monta os lagos a partir da grade (chamado pelo obj_game quando a fase está pronta)
function agua_prepara()
{
    global.agua_trechos = [];       // superfícies: fileiras de tiles de água com ar em cima
    global.agua_fundo = [];         // tiles de água embaixo de outra água (corpo)
    global.agua_lider = noone;
    if (!instance_exists(obj_poca)) return;
    for (var j = 0; j < GH; j++)
    {
        var i = 0;
        while (i < GW)
        {
            if (tile_em(i, j) != "m") { i++; continue; }
            if (j > 0 && tile_em(i, j - 1) == "m") { array_push(global.agua_fundo, [i, j]); i++; continue; }
            // começa um trecho de superfície
            var i0 = i;
            while (i < GW && tile_em(i, j) == "m" && !(j > 0 && tile_em(i, j - 1) == "m")) i++;
            var n = (i - i0) * TL / AGUA_COL;
            // vento em cima de cada tile do trecho (o mapa de vento não muda: calcula uma vez só)
            var ventos = [];
            for (var ti = i0; ti < i; ti++)
            {
                var w = agua_vento(ti, j - 1), w2 = agua_vento(ti, j);
                array_push(ventos, [w[0] + w2[0], w[1] + w2[1]]);
            }
            array_push(global.agua_trechos, {
                lin: j, i0: i0, i1: i - 1, x0: i0 * TL, x1: i * TL, y: j * TL + 3, n: n,
                h: array_create(n, 0), v: array_create(n, 0), vento: ventos
            });
        }
    }
    // uma poça desenha tudo; as outras ficam invisíveis
    with (obj_poca) visible = false;
    global.agua_lider = instance_find(obj_poca, 0);
    global.agua_lider.visible = true;
    global.agua_lider.depth = -25;
}

// empurra a superfície perto do ponto (px, py); _forca > 0 afunda (algo caindo), < 0 levanta
function agua_perturba(_px, _py, _forca)
{
    if (!variable_global_exists("agua_trechos")) return;
    for (var k = 0; k < array_length(global.agua_trechos); k++)
    {
        var tr = global.agua_trechos[k];
        if (_px < tr.x0 || _px >= tr.x1 || abs(_py - tr.y) > 12) continue;
        var c = floor((_px - tr.x0) / AGUA_COL);
        for (var d = -3; d <= 3; d++)
        {
            var cc = c + d;
            if (cc < 0 || cc >= tr.n) continue;
            tr.v[cc] += _forca * (1 - abs(d) / 4);
        }
        return;
    }
}

// altura (y) da superfície da água agora, na coluna x, perto de _py (ou _py se não tiver lago ali)
function agua_altura(_px, _py)
{
    if (!variable_global_exists("agua_trechos")) return _py;
    var t = global.tempo_jogo;
    for (var k = 0; k < array_length(global.agua_trechos); k++)
    {
        var tr = global.agua_trechos[k];
        if (_px < tr.x0 || _px >= tr.x1 || abs(_py - tr.y) > 12) continue;
        var c = clamp(floor((_px - tr.x0) / AGUA_COL), 0, tr.n - 1);
        var xx = tr.x0 + c * AGUA_COL;
        return round(tr.y + tr.h[c] + sin(t * 2.3 + xx * 0.19) * 0.6 + sin(t * 3.7 - xx * 0.11) * 0.4);
    }
    return _py;
}

// força do vento sobre o tile (i, j): [x, y] somando todas as correntes que passam ali
function agua_vento(_i, _j)
{
    var r = [0, 0];
    if (_j < 0 || _j >= GH || _i < 0 || _i >= GW) return r;
    var s = global.mapa_vento[_j][_i];
    for (var q = 1; q <= string_length(s); q++)
    {
        var ch = string_char_at(s, q);
        var d = dir_ventoinha(ch);
        if (d == undefined) continue;
        var sinal = (ch == string_upper(ch)) ? 1 : -1;       // maiúscula sopra, minúscula puxa
        r[0] += d[0] * sinal; r[1] += d[1] * sinal;
    }
    return r;
}

// molas da superfície (o líder chama todo quadro)
function agua_atualiza()
{
    if (!variable_global_exists("agua_trechos")) return;
    if (global.estado != "play") return;
    var dt = min(DT, 1 / 30);
    var t = global.tempo_jogo;
    for (var k = 0; k < array_length(global.agua_trechos); k++)
    {
        var tr = global.agua_trechos[k];
        var n = tr.n;     // (escreve direto em tr.h / tr.v: assim vale com ou sem "copy on write" de arrays)
        // vento em cima da água: ondas que correm para o lado do vento (e espirros quando forte)
        for (var ti = tr.i0; ti <= tr.i1; ti++)
        {
            if (!global.luz_ligada) break;               // sem energia as ventoinhas param
            var wv = tr.vento[ti - tr.i0];
            var wx = wv[0], wy = wv[1];
            if (wx == 0 && wy == 0) continue;
            var c0 = (ti - tr.i0) * TL / AGUA_COL;
            for (var c = c0; c < c0 + TL / AGUA_COL; c++)
            {
                var xx = tr.x0 + c * AGUA_COL;
                if (wx != 0) tr.v[c] += sin(t * 9 - sign(wx) * xx * 0.32) * 55 * dt;     // ondas andando com o vento
                if (wy > 0) tr.v[c] += (random(2) - 1) * 260 * dt;                         // vento de cima batendo na água
                if (wy < 0) tr.v[c] -= 20 * dt;
            }
            // borrifo: gotinhas voando no sentido do vento
            if (random(1) < dt * ((wy > 0) ? 10 : 3))
            {
                var bx = ti * TL + random(TL);
                array_push(global.particulas, {x: bx, y: tr.y - 1, vx: wx * (40 + random(50)) + (random(1) - 0.5) * 20, vy: -(20 + random(40)) - wy * 10,
                    l: 0.4, l0: 0.5, g: 260, t: 1, k: "a", c: (random(1) < 0.5) ? 0xdff2ff : 0x7ec0ff});
            }
        }
        // mola de cada coluna + espalha para as vizinhas (é isso que faz a onda andar)
        for (var c = 0; c < n; c++)
        {
            tr.v[c] += (-90 * tr.h[c] - 5 * tr.v[c]) * dt;
            tr.h[c] += tr.v[c] * dt;
        }
        repeat (3)
        {
            for (var c = 1; c < n; c++)
            {
                var dif = (tr.h[c] - tr.h[c - 1]) * 0.22;
                tr.v[c - 1] += dif * 60 * dt; tr.v[c] -= dif * 60 * dt;
            }
        }
        for (var c = 0; c < n; c++) tr.h[c] = clamp(tr.h[c], -6, 8);
    }
    // bolhas subindo de vez em quando, só na parte que aparece na tela
    var cam = view_camera[0];
    var vx = camera_get_view_x(cam), vy = camera_get_view_y(cam), vw = camera_get_view_width(cam), vh = camera_get_view_height(cam);
    for (var q = 0; q < array_length(global.agua_fundo); q++)
    {
        var f = global.agua_fundo[q];
        var fx = f[0] * TL, fy = f[1] * TL;
        if (fx < vx - TL || fx > vx + vw || fy < vy - TL || fy > vy + vh) continue;
        if (random(1) < dt * 0.12) bolha_agua(fx + 2 + random(TL - 4), fy + TL - 2);
    }
}

// desenha toda a água que aparece na tela
function agua_desenha()
{
    if (!variable_global_exists("agua_trechos")) return;
    var cam = view_camera[0];
    var vx = camera_get_view_x(cam), vy = camera_get_view_y(cam), vw = camera_get_view_width(cam), vh = camera_get_view_height(cam);
    var t = global.tempo_jogo;
    var eletrica = global.energia && sin(t * 14) > 0.1;
    var cor_corpo = cor_rgb(AGUA_COR);
    // corpo embaixo da superfície (tiles inteiros), um pouco mais fundo = um pouco mais escuro
    draw_set_colour(cor_corpo);
    for (var q = 0; q < array_length(global.agua_fundo); q++)
    {
        var f = global.agua_fundo[q];
        var fx = f[0] * TL, fy = f[1] * TL;
        if (fx < vx - TL || fx > vx + vw || fy < vy - TL || fy > vy + vh) continue;
        draw_set_alpha(AGUA_ALFA + 0.06);
        draw_rectangle(fx, fy, fx + TL - 1, fy + TL - 1, false);
    }
    // raios de luz bem fracos descendo (faixas que andam devagar)
    draw_set_alpha(0.05);
    draw_set_colour(c_white);
    for (var q = 0; q < array_length(global.agua_fundo); q++)
    {
        var f = global.agua_fundo[q];
        var fx = f[0] * TL, fy = f[1] * TL;
        if (fx < vx - TL || fx > vx + vw || fy < vy - TL || fy > vy + vh) continue;
        var faixa = (floor(fx / 8) + floor(t * 0.6)) % 5;
        if (faixa == 0) draw_rectangle(fx + 3, fy, fx + 5, fy + TL - 1, false);
        if (faixa == 2) draw_rectangle(fx + 10, fy, fx + 11, fy + TL - 1, false);
    }
    // superfícies: cada coluna da altura da sua mola, com uma linha clara em cima
    for (var k = 0; k < array_length(global.agua_trechos); k++)
    {
        var tr = global.agua_trechos[k];
        if (tr.x1 < vx - 4 || tr.x0 > vx + vw + 4 || tr.y > vy + vh + 4 || tr.y + TL < vy - 8) continue;
        var base_fim = (tr.lin + 1) * TL;
        for (var c = 0; c < tr.n; c++)
        {
            var xx = tr.x0 + c * AGUA_COL;
            var marola = sin(t * 2.3 + xx * 0.19) * 0.6 + sin(t * 3.7 - xx * 0.11) * 0.4;   // balanço parado
            var topo = round(tr.y + tr.h[c] + marola);
            draw_set_colour(cor_corpo);
            draw_set_alpha(AGUA_ALFA);
            draw_rectangle(xx, topo, xx + AGUA_COL - 1, base_fim - 1, false);
            // brilho logo embaixo da superfície
            draw_set_colour(cor_rgb(0x7ec0ff));
            draw_set_alpha(0.22);
            draw_rectangle(xx, topo + 1, xx + AGUA_COL - 1, topo + 2, false);
            // linha da superfície (clara; amarela piscando quando eletrificada) e espuma nas cristas
            draw_set_alpha(0.9);
            draw_set_colour(cor_rgb(eletrica ? 0xfff27a : 0xbfe4ff));
            draw_rectangle(xx, topo, xx + AGUA_COL - 1, topo, false);
            if (tr.h[c] < -1.5) { draw_set_colour(c_white); draw_rectangle(xx, topo - 1, xx + AGUA_COL - 1, topo - 1, false); }
        }
        // água eletrificada: faísca de vez em quando na superfície
        if (global.energia && random(1) < 0.08)
        {
            var fx2 = tr.x0 + random(tr.x1 - tr.x0);
            array_push(global.particulas, {x: fx2, y: tr.y, vx: (random(1) - 0.5) * 60, vy: -random(60), l: 0.25, l0: 0.25, g: 200, t: 1, k: "f", c: 0xfff27a});
        }
    }
    draw_set_alpha(1);
    draw_set_colour(c_white);
}
