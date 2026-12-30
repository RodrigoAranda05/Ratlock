// ===== a cela: entrada, física, tombo, morte e vitória =====
t += DT;
sh = max(0, sh - DT * 3);
for (var i = array_length(bits) - 1; i >= 0; i--)
{
    var b = bits[i];
    var gr = (b.tipo == "faisca") ? 14 : ((b.tipo == "brilho") ? 3 : -1.5);    // poeira sobe de leve
    b.vx += b.gx * gr * DT; b.vy += b.gy * gr * DT;
    var atr = (b.tipo == "poeira") ? 0.9 : 0.96;
    b.vx *= atr; b.vy *= atr;
    b.x += b.vx * DT; b.y += b.vy * DT;
    b.v -= DT;
    if (b.v <= 0) array_delete(bits, i, 1);
}
if (global.estado != "play" || global.pausa || transicao_saindo()) exit;
tm += DT;
if (estado_c != "win") global.tempo_fase += DT;
if (global.modo == "challenge" && !global.cheat) global.tempo_total += DT;
if (estado_c == "in" && tm > 0.4) estado_c = "play";
if (estado_c == "die")
{
    // 1) hitstop curto  2) knockback girando e piscando  3) explode em pedaços  4) recomeça
    if (tm > 0.07 && !morte.explodiu)
    {
        var dm = dn[s.g], rm = [dm[1], -dm[0]];
        morte.vy += C_GRAV * 0.8 * DT;
        var mx2 = rm[0] * morte.vx * DT + dm[0] * morte.vy * DT, my2 = rm[1] * morte.vx * DT + dm[1] * morte.vy * DT;
        if (!bate_caixa(s.x + mx2, s.y, [CH, CH, CH, CH])) s.x += mx2; else morte.vx = -morte.vx * 0.3;
        if (!bate_caixa(s.x, s.y + my2, [CH, CH, CH, CH])) s.y += my2; else morte.vy = 0;
    }
    if (tm > 0.38 && !morte.explodiu)
    {
        morte.explodiu = true;
        toca_som("snd_morte"); sh = 0.8; global.piscada = 0.12;
        estoura(8, [0x858585, 0x5d5d5d], s.x, s.y);
        estoura(4, [0x5d2c28, 0x858585], s.x, s.y);
    }
    if (tm > 0.95)
    {
        global.mortes_fase++; global.mortes++;
        if (!global.cheat) global.stats.mortes++;
        vai_para(-1, "play", true);         // recomeça na hora (sem transição)
    }
    exit;
}
if (estado_c == "win")
{
    if (tm > 0.75 && !variable_instance_exists(id, "concluiu")) { concluiu = true; fase_concluida(); }
    exit;
}
buf -= DT;
sz = max(0, sz - DT * 5);

// tombando: o peso segura um instante, a cela cai acelerando e bate
if (rot < 1)
{
    rot = min(1, rot + DT / 0.45);
    var u = max(0, rot);
    var e = (u < 0.72) ? power(u / 0.72, 2.1) : 1 - 0.045 * sin((u - 0.72) / 0.28 * pi);
    ang = ang_de + (s.alvo - ang_de) * e;
    if (u > 0.3 && gv != s.g) gv = s.g;
    if (u >= 0.72 && !baque) { baque = true; toca_som("snd_pouso", 1, 0.45); sh = 0.5; }
    exit;
}

// entrada (teclado e controle)
var dir = keyboard_check(vk_right) || keyboard_check(ord("D"));
var esq = keyboard_check(vk_left) || keyboard_check(ord("A"));
var pul = keyboard_check_pressed(vk_space) || keyboard_check_pressed(vk_up) || keyboard_check_pressed(ord("W")) || keyboard_check_pressed(ord("Z"));
if (global.pad >= 0)
{
    var px = pad_x();
    dir = dir || px > PAD_ZONA; esq = esq || px < -PAD_ZONA;
    pul = pul || pad_apertou(gp_face1);
}
if (pul) buf = 0.12;
mx = (dir ? 1 : 0) - (esq ? 1 : 0);
if (mx != 0) face = mx;
if (estado_c != "play") exit;
if (mx != 0 && s.air < 0.05) anim_t += DT; else anim_t = 0;

passo(mx, buf > 0);
// poeirinha dos passos: andando no chão, solta um fiapo a cada ~0,14 s, saindo de trás do pé
if (!variable_instance_exists(id, "passo_t")) passo_t = 0;
if (s.air < 0.05 && abs(s.vx) > 1.5 && s.ev == "")
{
    passo_t -= DT;
    if (passo_t <= 0) { passo_t = 0.14; estoura(1, [0xffffff, 0xe6e6e6], s.x, s.y, "poeira"); }
}
else passo_t = 0;
if (s.spin == 0) mexe_bola();

switch (s.ev)
{
    case "jump":
        buf = 0; global.pulos_fase = s.n;
        toca_som("snd_pulo", 0.8);
        estoura(5, [0xffffff, 0xe6e6e6], s.x, s.y, "poeira");
        break;
    case "land": toca_som("snd_pouso", 0.5); estoura(4, [0xffffff, 0xe6e6e6], s.x, s.y, "poeira"); break;
    case "soft": toca_som("snd_pouso", 0.4, 0.7); estoura(2, [0xffffff, 0xd8d8d8], s.x, s.y, "poeira"); sz = 0.6; break;
    case "mola": toca_som("snd_pulo", 1, 1.4); mt = t; ml = s.mola; estoura(3, [0xffffff, 0xe6e6e6], s.x, s.y, "poeira"); break;
    case "queijo": toca_som("snd_queijo"); global.queijos[0].pego = true; estoura(5, [0xffc825, 0xffeb57, 0xffffff], s.x, s.y, "brilho"); break;
    case "key": toca_som("snd_chave"); global.tem_chave = true; estoura(5, [0xffc825, 0xffa214, 0xffeb57], s.x, s.y, "brilho"); break;
    case "rev": toca_som("snd_cor"); estoura(4, [0xc8c8c8, 0xffffff], s.x, s.y, "brilho"); break;
    case "die":
        estado_c = "die"; tm = 0;
        toca_som("snd_pouso", 1, 0.6); sh = 0.35;
        morte = {vx: -face * 3, vy: -5, explodiu: false};
        break;
    case "win":
        estado_c = "win"; tm = 0; global.pulos_fase = s.n;
        toca_som("snd_porta");
        estoura(5, [0xffc825, 0xffeb57, 0xffffff], s.x, s.y, "brilho");
        break;
}
// pousou de um pulo: a bola bate e a cela tomba
if (s.spin != 0)
{
    buf = 0;
    ang_de = ang;
    s.alvo = ang + s.spin * 90;
    rot = -0.28;
    baque = false;
    var d = dn[gv];
    var opcoes = [-face * 0.5, face * 0.5, 0];
    for (var k = 0; k < 3; k++)
    {
        var bx = s.x + d[0] * 0.12 + d[1] * opcoes[k], by = s.y + d[1] * 0.12 - d[0] * opcoes[k];
        if (!bola_bate(bx, by)) { bola = {x: bx, y: by, vx: 0, vy: 0}; break; }
    }
    sz = 1;
    toca_som("snd_solta", 0.9, 0.6);
    sh = 1;
    estoura(4, [0xffffff, 0xe6e6e6, 0xd8d8d8], s.x, s.y, "poeira");
}
