// ===== entrada: teclado e controles (Xbox e PlayStation) =====
// global.entrada diz o que a pessoa está usando agora: "teclado", "xbox" ou "ps". Muda sozinho para o último
// que foi mexido. As dicas embaixo das telas e a tela de controles usam isso para mostrar teclas ou botões.
//
// Botões do controle (o GameMaker chama pela posição, igual nos dois):
//   gp_face1 = A / ✕ (pular, confirmar)        gp_face2 = B / ○ (roer cabo, voltar)
//   gp_face3 = X / □ (agarrar o cano)          gp_face4 = Y / △ (soltar a chave, repetir)
//   gp_start = Menu / Options (pausa)          gp_select = View / Share-Create

#macro PAD_ZONA 0.35        // zona morta do analógico para andar
#macro PAD_ZONA_MENU 0.6    // no menu, o analógico precisa ir mais longe para mudar de opção

function entrada_inicia()
{
    global.entrada = "teclado";
    global.pad = -1;
    global.pad_tipo = "xbox";
    global.pad_menu = "";           // direção do menu neste quadro ("up", "down", "left", "right" ou "")
    global.pad_dir_ant = "";
    global.pad_rep = 0;
}

// chamado uma vez por quadro (obj_ui Step), antes de ler os menus
function pad_atualiza()
{
    if (!variable_global_exists("entrada")) entrada_inicia();
    global.pad = -1;
    for (var i = 0; i < gamepad_get_device_count(); i++)
    {
        if (gamepad_is_connected(i)) { global.pad = i; break; }
    }
    if (global.pad >= 0)
    {
        gamepad_set_axis_deadzone(global.pad, 0.15);
        var d = string_lower(gamepad_get_description(global.pad));
        var ps = (string_pos("sony", d) > 0 || string_pos("playstation", d) > 0 || string_pos("dualshock", d) > 0
            || string_pos("dualsense", d) > 0 || string_pos("wireless controller", d) > 0 || string_pos("ps4", d) > 0 || string_pos("ps5", d) > 0);
        global.pad_tipo = ps ? "ps" : "xbox";
        if (pad_mexeu()) global.entrada = global.pad_tipo;
    }
    else global.entrada = "teclado";
    if (keyboard_check_pressed(vk_anykey) || mouse_check_button_pressed(mb_any)) global.entrada = "teclado";

    // direção do menu: dispara ao apertar e repete segurando (0.35 s, depois a cada 0.12 s; segurando mais, acelera)
    var dir = "";
    if (global.pad >= 0)
    {
        var ax = gamepad_axis_value(global.pad, gp_axislh), ay = gamepad_axis_value(global.pad, gp_axislv);
        if (gamepad_button_check(global.pad, gp_padu) || ay < -PAD_ZONA_MENU) dir = "up";
        else if (gamepad_button_check(global.pad, gp_padd) || ay > PAD_ZONA_MENU) dir = "down";
        else if (gamepad_button_check(global.pad, gp_padl) || ax < -PAD_ZONA_MENU) dir = "left";
        else if (gamepad_button_check(global.pad, gp_padr) || ax > PAD_ZONA_MENU) dir = "right";
    }
    global.pad_menu = "";
    if (!variable_global_exists("pad_rep_n")) global.pad_rep_n = 0;
    if (dir != global.pad_dir_ant) { global.pad_menu = dir; global.pad_rep = 0.35; global.pad_rep_n = 0; }
    else if (dir != "")
    {
        global.pad_rep -= delta_time / 1000000;
        if (global.pad_rep <= 0) { global.pad_menu = dir; global.pad_rep_n++; global.pad_rep = (global.pad_rep_n > 5) ? 0.09 : 0.13; }
    }
    global.pad_dir_ant = dir;
}

// algum botão ou o analógico foi mexido neste quadro?
function pad_mexeu()
{
    if (global.pad < 0) return false;
    var bs = [gp_face1, gp_face2, gp_face3, gp_face4, gp_start, gp_select, gp_padu, gp_padd, gp_padl, gp_padr, gp_shoulderl, gp_shoulderr];
    for (var k = 0; k < array_length(bs); k++) if (gamepad_button_check_pressed(global.pad, bs[k])) return true;
    return (abs(gamepad_axis_value(global.pad, gp_axislh)) > 0.5 || abs(gamepad_axis_value(global.pad, gp_axislv)) > 0.5);
}

function pad_botao(_b) { return global.pad >= 0 && gamepad_button_check(global.pad, _b); }
function pad_apertou(_b) { return global.pad >= 0 && gamepad_button_check_pressed(global.pad, _b); }

// eixos do jogo: analógico esquerdo ou direcional (-1 a 1)
function pad_x()
{
    if (global.pad < 0) return 0;
    var v = gamepad_axis_value(global.pad, gp_axislh);
    if (gamepad_button_check(global.pad, gp_padl)) v = -1;
    if (gamepad_button_check(global.pad, gp_padr)) v = 1;
    return v;
}
function pad_y()
{
    if (global.pad < 0) return 0;
    var v = gamepad_axis_value(global.pad, gp_axislv);
    if (gamepad_button_check(global.pad, gp_padu)) v = -1;
    if (gamepad_button_check(global.pad, gp_padd)) v = 1;
    return v;
}

function usando_controle() { return variable_global_exists("entrada") && global.entrada != "teclado"; }

// ---------- desenho dos botões do controle ----------
// _b: "a" "b" "x" "y" (posições de baixo, direita, esquerda e cima), "start", "select", "dpad", "l" (analógico)
// Xbox: A verde, B vermelho, X azul, Y amarelo. PlayStation: ✕ azul, ○ vermelho, □ rosa, △ verde (desenhados).
// Devolve a largura usada.
function desenha_botao_pad(_x, _y, _b, _alfa = 1)
{
    var ps = (global.pad_tipo == "ps" || global.entrada == "ps");
    var r = 6;
    if (_b == "a" || _b == "b" || _b == "x" || _b == "y")
    {
        var cx = _x + r, cy = _y - 1;
        var cores_x = {a: 0x4ade80, b: 0xff5a5a, x: 0x58a6ff, y: 0xffd23f};
        var cores_p = {a: 0x7ab0ff, b: 0xff6b6b, x: 0xff8fd0, y: 0x5ee0b0};
        var cor = ps ? cores_p[$ _b] : cores_x[$ _b];
        // botão redondo com relevo: contorno preto, "parede" escura embaixo, tampa colorida com brilho
        draw_set_alpha(_alfa);
        draw_set_circle_precision(24);
        draw_set_colour(c_black); draw_circle(cx, cy + 1, r + 1, false); draw_circle(cx, cy, r + 1, false);
        draw_set_colour(merge_colour(cor_rgb(cor), c_black, 0.55)); draw_circle(cx, cy + 1, r, false);
        draw_set_colour(cor_rgb(cor)); draw_circle(cx, cy - 0.5, r - 0.5, false);
        draw_set_colour(merge_colour(cor_rgb(cor), c_white, 0.5)); draw_circle(cx - 2, cy - 3, 1.2, false);
        draw_set_alpha(1);
        if (!ps) desenha_texto(string_upper(_b), cx, cy, 0x10141e, "center", 8);
        else
        {
            draw_set_alpha(_alfa);
            draw_set_colour(cor_rgb(0x10141e));
            if (_b == "a") { draw_line_width(cx - 2.5, cy - 2.5, cx + 2.5, cy + 2.5, 1.3); draw_line_width(cx - 2.5, cy + 2.5, cx + 2.5, cy - 2.5, 1.3); }
            else if (_b == "b") draw_circle(cx, cy, 2.8, true);
            else if (_b == "x") draw_rectangle(cx - 2.5, cy - 2.5, cx + 2.5, cy + 2.5, true);
            else { draw_line_width(cx, cy - 3, cx - 3, cy + 2.2, 1); draw_line_width(cx - 3, cy + 2.2, cx + 3, cy + 2.2, 1); draw_line_width(cx + 3, cy + 2.2, cx, cy - 3, 1); }
            draw_set_alpha(1);
        }
        draw_set_colour(c_white);
        return r * 2;
    }
    if (_b == "dpad")
    {
        // cruz do direcional
        desenha_rect_alfa(_x + 3, _y - 7, 6, 14, 0x000000, _alfa);
        desenha_rect_alfa(_x - 1, _y - 3, 14, 6, 0x000000, _alfa);
        desenha_rect_alfa(_x + 4, _y - 6, 4, 12, 0x5d6066, _alfa);
        desenha_rect_alfa(_x, _y - 2, 12, 4, 0x5d6066, _alfa);
        desenha_rect_alfa(_x + 4, _y - 6, 4, 11, 0xc9cdd3, _alfa);
        desenha_rect_alfa(_x, _y - 2, 12, 3, 0xc9cdd3, _alfa);
        desenha_rect_alfa(_x + 5, _y - 1, 2, 2, 0x5d6066, _alfa);
        return 12;
    }
    if (_b == "l")
    {
        draw_set_alpha(_alfa);
        draw_set_colour(cor_rgb(0x10141e)); draw_circle(_x + r, _y, r, false);
        draw_set_colour(cor_rgb(0xc4cee0)); draw_circle(_x + r, _y, r, true); draw_circle(_x + r, _y, 3, true);
        draw_set_alpha(1); draw_set_colour(c_white);
        return r * 2;
    }
    // start / select / gatilhos: pílula com o nome
    var nome = nome_pilula_pad(_b);
    var w = largura_texto(nome, 7) + 8;
    // pílula com relevo (como os botões de ombro/start de verdade)
    desenha_rect_alfa(_x + 1, _y - 6, w - 2, 12, 0x000000, _alfa);
    desenha_rect_alfa(_x, _y - 5, w, 10, 0x000000, _alfa);
    desenha_rect_alfa(_x + 1, _y + 1, w - 2, 3, 0x1b1c20, _alfa);
    desenha_rect_alfa(_x + 1, _y - 5, w - 2, 6, 0x4a4d54, _alfa);
    desenha_rect_alfa(_x + 2, _y - 5, w - 4, 1, 0x7a7e86, _alfa);
    desenha_texto(nome, _x + w / 2, _y - 1.5, 0xf2f5fa, "center", 7);
    return w;
}

// largura de um botão (sem desenhar)
function largura_botao_pad(_b)
{
    var nome = nome_pilula_pad(_b);
    if (nome != "") return largura_texto(nome, 7) + 8;
    return 12;
}

// nome escrito na pílula (start, select, ombros e gatilhos); "" para os botões redondos
function nome_pilula_pad(_b)
{
    var ps = (global.pad_tipo == "ps" || global.entrada == "ps");
    switch (_b)
    {
        case "start": return ps ? "Options" : "Menu";
        case "select": return ps ? "Share" : "View";
        case "lb": return ps ? "L1" : "LB";
        case "rb": return ps ? "R1" : "RB";
        case "lt": return ps ? "L2" : "LT";
        case "rt": return ps ? "R2" : "RT";
    }
    return "";
}

// tecla das dicas (teclado) -> botão do controle; "" = não tem no controle (a dica some)
function tecla_para_pad(_t)
{
    if (string_char_at(_t, 1) == "@") return string_delete(_t, 1, 1);      // "@a", "@lb"...: já é o botão do controle
    switch (_t)
    {
        case "Setas": return "dpad";
        case "Enter": return "a";
        case "Esc": return "b";
        case "R": return "y";
        case "Tab": return "select";
    }
    return "";
}


// ---------- dicas escritas dentro da fase (balão do morcego) ----------
// Quebra "Aperte ESPAÇO para pular" em pedaços: texto comum e teclas. Cada pedaço: {k: "txt"|"tecla", s, pad}
// pad = botão do controle equivalente ("a", "x", "l"...). "A D" (ou "A    D") vira um pedaço só: andar.
function dica_segmentos(_t)
{
    var partes = string_split(_t, " ", true);
    var out = [];
    var txt = "";
    var n = array_length(partes);
    for (var k = 0; k < n; k++)
    {
        var w = partes[k];
        // tira pontuação do fim ("E," "ESPAÇO.")
        var pont = "";
        while (string_length(w) > 1 && string_pos(string_char_at(w, string_length(w)), ".,!?:;") > 0) { pont = string_char_at(w, string_length(w)) + pont; w = string_copy(w, 1, string_length(w) - 1); }
        var eh_ad = (w == "A" && k + 1 < n && partes[k + 1] == "D");
        var eh_tecla = !eh_ad && (w == string_upper(w)) && tecla_dica_pad(w) != "";
        if (eh_ad || eh_tecla)
        {
            if (txt != "") { array_push(out, {k: "txt", s: txt}); txt = ""; }
            if (eh_ad) { array_push(out, {k: "tecla", s: "A", pad: "l"}); array_push(out, {k: "tecla", s: "D", pad: ""}); k++; }
            else array_push(out, {k: "tecla", s: w, pad: tecla_dica_pad(w)});
            if (pont != "") txt = pont;
        }
        else txt += ((txt == "") ? "" : " ") + w + pont;
    }
    if (txt != "") array_push(out, {k: "txt", s: txt});
    return out;
}

// tecla escrita na dica -> botão do controle ("" = não é tecla)
function tecla_dica_pad(_w)
{
    switch (_w)
    {
        case "ESPAÇO": case "ESPACO": case "SPACE": case "ENTER":
        case "ESPACIO": case "ESPACE": case "SPAZIO": case "LEERTASTE": case "ПРОБЕЛ": return "a";
        case "E": return "x";
        case "Q": return "b";
        case "G": case "R": return "y";
        case "S": case "W": case "SETAS": return "dpad";
        case "TAB": return "select";
        case "ESC": return "start";
    }
    return "";
}

// tamanhos no mundo (pixels da room): o texto usa a fonte grande encolhida
#macro DICA_ESC ((global.fonte_pixel && global.fonte_tex == 1) ? 0.5 : 0.15 * global.fonte_k)      // tamanho do texto do balão
#macro DICA_LARG 120      // largura máxima de uma linha do balão (px da fase); passou disso, quebra a linha

// largura de um botão do controle desenhado no mundo
function largura_botao_mundo(_b)
{
    var nome = nome_pilula_pad(_b);
    draw_set_font(global.fonte);
    if (nome != "") return string_width(nome) * 0.12 * global.fonte_k + 5;
    return 8;
}

// botão do controle no mundo, centrado na altura _cy; devolve a largura
function desenha_botao_mundo(_x, _cy, _b, _alfa = 1)
{
    var ps = (global.pad_tipo == "ps");
    draw_set_alpha(_alfa);
    if (_b == "a" || _b == "b" || _b == "x" || _b == "y")
    {
        var cores_x = {a: 0x4ade80, b: 0xff5a5a, x: 0x58a6ff, y: 0xd9dee4};
        var cores_p = {a: 0x7ab0ff, b: 0xff6b6b, x: 0xff8fd0, y: 0x5ee0b0};
        var cor = cor_rgb(ps ? cores_p[$ _b] : cores_x[$ _b]);
        var cx = _x + 4;
        draw_set_colour(cor_rgb(0x05070c)); draw_circle(cx, _cy + 1, 3.8, false);      // sombra
        draw_set_colour(cor_rgb(0x1c2230)); draw_circle(cx, _cy, 3.8, false);
        draw_set_colour(cor); draw_circle(cx, _cy, 3.8, true);
        if (!ps)
        {
            draw_set_font(global.fonte);
            draw_set_halign(fa_center); draw_set_valign(fa_middle);
            draw_text_transformed(cx, _cy, string_upper(_b), 0.12 * global.fonte_k, 0.12 * global.fonte_k, 0);
            draw_set_halign(fa_left); draw_set_valign(fa_top);
        }
        else if (_b == "a") { draw_line(cx - 2, _cy - 2, cx + 2, _cy + 2); draw_line(cx - 2, _cy + 2, cx + 2, _cy - 2); }
        else if (_b == "b") draw_circle(cx, _cy, 2, true);
        else if (_b == "x") draw_rectangle(cx - 2, _cy - 2, cx + 2, _cy + 2, true);
        else { draw_line(cx, _cy - 2.5, cx - 2.5, _cy + 2); draw_line(cx - 2.5, _cy + 2, cx + 2.5, _cy + 2); draw_line(cx + 2.5, _cy + 2, cx, _cy - 2.5); }
        draw_set_alpha(1); draw_set_colour(c_white);
        return 8;
    }
    if (_b == "l")
    {
        // analógico com setinhas para os lados (andar)
        var cx = _x + 4, t = global.tempo_jogo;
        var ox = round(sin(t * 4) * 1.5);
        draw_set_colour(cor_rgb(0x1c2230)); draw_circle(cx, _cy, 3.8, false);
        draw_set_colour(cor_rgb(0xc4cee0)); draw_circle(cx, _cy, 3.8, true);
        draw_circle(cx + ox, _cy, 1.8, false);
        draw_set_alpha(1); draw_set_colour(c_white);
        return 8;
    }
    if (_b == "dpad")
    {
        var cx = _x + 4, cy = round(_cy);
        draw_set_colour(cor_rgb(0x1c2230)); draw_rectangle(cx - 1.5, cy - 3.5, cx + 1.5, cy + 3.5, false); draw_rectangle(cx - 3.5, cy - 1.5, cx + 3.5, cy + 1.5, false);
        draw_set_colour(cor_rgb(0xc4cee0)); draw_rectangle(cx - 1.5, cy - 3.5, cx + 1.5, cy + 3.5, true); draw_rectangle(cx - 3.5, cy - 1.5, cx + 3.5, cy + 1.5, true);
        draw_set_alpha(1); draw_set_colour(c_white);
        return 8;
    }
    // pílula: Menu/View/Options/Share, LB...
    var nome = nome_pilula_pad(_b);
    draw_set_font(global.fonte);
    var w = string_width(nome) * 0.12 * global.fonte_k + 5;
    draw_set_colour(cor_rgb(0x1c2230)); draw_roundrect_ext(_x, _cy - 3.5, _x + w, _cy + 3.5, 3, 3, false);
    draw_set_colour(cor_rgb(0xc4cee0)); draw_roundrect_ext(_x, _cy - 3.5, _x + w, _cy + 3.5, 3, 3, true);
    draw_set_halign(fa_center); draw_set_valign(fa_middle);
    draw_text_transformed(_x + w / 2, _cy, nome, 0.12 * global.fonte_k, 0.12 * global.fonte_k, 0);
    draw_set_halign(fa_left); draw_set_valign(fa_top);
    draw_set_alpha(1); draw_set_colour(c_white);
    return w;
}

// tecla do teclado no mundo (tampinha clara com sombra embaixo); devolve a largura
function largura_tecla_mundo(_s)
{
    draw_set_font(global.fonte);
    return max(8, round(string_width(_s) * 0.12 * global.fonte_k) + 5);
}
function desenha_tecla_mundo(_x, _cy, _s, _alfa = 1)
{
    var w = largura_tecla_mundo(_s);
    var y0 = round(_cy - 4);
    draw_set_alpha(_alfa);
    // igual às teclas das dicas dos menus: fundo escuro, contorno lilás e letra bege
    // tampinha em pixels (cantos cortados), nas cores dos menus
    draw_set_colour(cor_rgb(0x08060b)); draw_rectangle(_x + 1, y0 + 8, _x + w - 1, y0 + 8, false);      // sombra embaixo
    draw_set_colour(cor_rgb(0x171717)); draw_rectangle(_x + 1, y0, _x + w - 1, y0 + 7, false); draw_rectangle(_x, y0 + 1, _x + w, y0 + 6, false);
    draw_set_colour(cor_rgb(0x565656)); draw_rectangle(_x + 1, y0, _x + w - 1, y0, false); draw_rectangle(_x + 1, y0 + 7, _x + w - 1, y0 + 7, false);
    draw_rectangle(_x, y0 + 1, _x, y0 + 6, false); draw_rectangle(_x + w, y0 + 1, _x + w, y0 + 6, false);
    draw_set_colour(cor_rgb(COR_SEL));
    draw_set_font(global.fonte);
    draw_set_halign(fa_center); draw_set_valign(fa_middle);
    draw_text_transformed(_x + w / 2, y0 + 3.5, _s, 0.12 * global.fonte_k, 0.12 * global.fonte_k, 0);
    draw_set_halign(fa_left); draw_set_valign(fa_top);
    draw_set_alpha(1); draw_set_colour(c_white);
    return w;
}
