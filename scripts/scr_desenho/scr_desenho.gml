// ===== desenho e efeitos =====
// Tudo é sprite: spr_pixel esticado vira retângulo, spr_brilho esticado vira luz.
// Cores vêm como 0xRRGGBB e são convertidas para o formato do GameMaker (BGR).

function cor_rgb(_h)
{
    return make_colour_rgb((_h >> 16) & 255, (_h >> 8) & 255, _h & 255);
}

function formata_tempo(_t)
{
    var m = floor(_t / 60);
    var s = floor(_t % 60);
    var d = floor((_t * 10) % 10);
    return string(m) + ":" + ((s < 10) ? "0" : "") + string(s) + "." + string(d);
}


// retângulo que cobre a tela inteira do layout (fundo, véu) vai até a borda da janela,
// cobrindo também as faixas pretas dos lados (letterbox)
function desenha_rect(_x, _y, _w, _h, _c)
{
    if (_x <= 0 && _y <= 0 && _x + _w >= VW && _y + _h >= VH) { _x = global.gui_bx; _y = global.gui_by; _w = global.gui_bw; _h = global.gui_bh; }
    draw_sprite_ext(spr_pixel, 0, _x, _y, _w, _h, 0, cor_rgb(_c), draw_get_alpha());
}

function desenha_rect_alfa(_x, _y, _w, _h, _c, _a)
{
    if (_x <= 0 && _y <= 0 && _x + _w >= VW && _y + _h >= VH) { _x = global.gui_bx; _y = global.gui_by; _w = global.gui_bw; _h = global.gui_bh; }
    draw_sprite_ext(spr_pixel, 0, _x, _y, _w, _h, 0, cor_rgb(_c), _a);
}

// Fonte de sistema desenhada em alta resolução (o texto é nítido mesmo com a GUI ampliada).
// global.fonte_escala compensa a diferença de tamanho entre ela e a fonte padrão do GameMaker.
function cria_fonte()
{
    draw_set_font(-1);
    var altura_padrao = string_height("Ag");
    if (variable_global_exists("fonte") && global.fonte != -1 && font_exists(global.fonte)) font_delete(global.fonte);
    global.fonte = -1;
    global.fonte_largura = 1;
    global.fonte_pixel = false;
    global.fonte_tex = 2;        // pixels da textura por pixel da fonte de pixel
    global.fonte_k = 1;          // compensa o tamanho da textura da fonte nos textos com escala fixa
    // chinês, japonês, coreano e russo: fonte Noto Sans CJK só com as letras das traduções (lingua_xx.otf)
    var lg = variable_global_exists("lingua") ? global.lingua : "pt";
    // (o russo também: a fonte pixel do jogo não tem o alfabeto cirílico)
    if (lg == "zh" || lg == "ja" || lg == "ko" || lg == "ru")
    {
        var arq = working_directory + "lingua_" + lg + ".otf";
        if (file_exists(arq)) global.fonte = font_add(arq, 28, false, false, 32, 65535);
    }
    // as outras: a fonte pixel fina do jogo (datafiles/fonte_menu.png: tiras de 6x12, letras de 5x7 com acentos)
    if (global.fonte == -1 && file_exists(working_directory + "fonte_menu.png"))
    {
        if (!variable_global_exists("spr_fonte_menu")) global.spr_fonte_menu = sprite_add(working_directory + "fonte_menu.png", 177, false, false, 0, 0);
        if (global.spr_fonte_menu != -1)
        {
            // mesma ordem dos quadros da imagem (gerada junto com ela)
            global.fonte = font_add_sprite_ext(global.spr_fonte_menu, " !\"#$%&'()*+,-./0123456789:;<=>?@ABCDEFGHIJKLMNOPQRSTUVWXYZ[\\]^_`abcdefghijklmnopqrstuvwxyz{|}~¡©ª«°·º»¿ÀÁÂÃÄÅÆÇÈÉÊËÌÍÎÏÑÒÓÔÕÖ×ØÙÚÛÜÝßàáâãäåæçèéêëìíîïñòóôõöøùúûüýÿŒœŪūŸ–—…™←↑→↓★", false, 0);
            global.fonte_pixel = (global.fonte != -1);
            global.fonte_tex = 1;
            global.fonte_largura = 0.735;      // letra com a mesma altura que a fonte antiga
        }
    }
    // sem a fonte do jogo: a Arial do sistema
    if (global.fonte == -1) global.fonte = font_add("Arial", 28, true, false, 32, 255);
    // fonte com os nomes de todas as línguas (só para a opção "língua" das configurações)
    if (!variable_global_exists("fonte_idi"))
    {
        global.fonte_idi = -1;
        if (file_exists(working_directory + "lingua_nomes.otf")) global.fonte_idi = font_add(working_directory + "lingua_nomes.otf", 28, false, false, 32, 65535);
        global.fonte_idi_esc = 1;
        if (global.fonte_idi != -1) { draw_set_font(global.fonte_idi); global.fonte_idi_esc = altura_padrao / max(1, string_height("Ag")); draw_set_font(-1); }
    }
    if (global.fonte == -1) { global.fonte_escala = 1; return; }
    draw_set_font(global.fonte);
    global.fonte_escala = altura_padrao / max(1, string_height("Ag"));
    // textos com escala fixa (balões e botões do controle) foram ajustados para uma fonte de 37 pixels de altura
    if (global.fonte_pixel) global.fonte_k = 37.3 / max(1, string_height("Ag"));
    draw_set_font(-1);
}

// desenha (ou mede, com _so_mede) um texto com a fonte dos nomes das línguas
function texto_fonte_idiomas(_s, _x, _y, _c, _al, _z, _so_mede = false)
{
    if (global.fonte_idi == -1) { if (_so_mede) return largura_texto(_s, _z); desenha_texto(_s, _x, _y, _c, _al, _z); return 0; }
    var f0 = global.fonte, e0 = global.fonte_escala, l0 = global.fonte_largura, p0 = global.fonte_pixel;
    global.fonte = global.fonte_idi; global.fonte_escala = global.fonte_idi_esc; global.fonte_largura = 1; global.fonte_pixel = false;
    var w = 0;
    if (_so_mede) w = largura_texto(_s, _z);
    else desenha_texto(_s, _x, _y, _c, _al, _z);
    global.fonte = f0; global.fonte_escala = e0; global.fonte_largura = l0; global.fonte_pixel = p0;
    return w;
}

function escala_texto(_z)
{
    var sc = (_z / 13) * global.fonte_escala * global.fonte_largura;
    // fonte de pixel (BoldPixels): cada pixel da fonte tem que virar um número inteiro de pixels da tela,
    // senão uns ficam mais largos que outros e a letra fica torta. (carregada em 32: 1 pixel da fonte = 2 da textura)
    if (global.fonte_pixel) sc = escala_pixel_fonte(sc, false);
    return sc;
}

// arredonda a escala da fonte de pixel para dar pixels inteiros na tela (_para_baixo: nunca aumenta)
function escala_pixel_fonte(_sc, _para_baixo)
{
    var gs = gui_escala();
    var d = global.fonte_tex * _sc * gs;                    // pixels da tela por pixel da fonte
    d = max(1, _para_baixo ? floor(d) : round(d));
    return d / (global.fonte_tex * gs);
}

function largura_texto(_s, _z)
{
    if (!is_string(_s)) _s = string(_s);
    if (_s == "") return 0;
    _s = maiusculas(tr(_s));
    draw_set_font(global.fonte);
    var w = string_width(_s) * escala_texto(_z);
    draw_set_font(-1);
    return w;
}

// desenhar texto: só na GUI (obj_ui Draw GUI), onde a matriz já amplia o layout 480x272
function desenha_texto(_s, _x, _y, _c, _al, _z, _maxw = 0)
{
    if (!is_string(_s)) _s = string(_s);
    if (_s == "") return;       // nada para desenhar
    _s = maiusculas(tr(_s));    // texto inteiro com tradução troca sozinho (scr_lingua); o jogo todo é em maiúsculas
    var sc = escala_texto(_z);
    draw_set_font(global.fonte);
    if (_maxw > 0)
    {
        var lw = string_width(_s) * sc;
        if (lw > _maxw)
        {
            sc *= _maxw / lw;                  // texto maior que o botão: encolhe para caber
            if (global.fonte_pixel) sc = escala_pixel_fonte(sc, true);
        }
    }
    // fonte de pixel: posição presa na grade de pixels da tela (letra sem meio pixel borrado)
    var px_f = 0;
    if (global.fonte_pixel)
    {
        var gs = gui_escala();
        _x = round(_x * gs) / gs;
        _y = round(_y * gs) / gs;
        px_f = global.fonte_tex * sc;          // um pixel da fonte, em unidades do layout
    }
    if (px_f > 0)
    {
        // fonte de pixel: alinhamento feito aqui, sempre num número inteiro de pixels da fonte
        // (o fa_center/fa_middle do GameMaker podia cair em meio pixel e deixar a letra torta)
        var tw = string_width(_s), th = string_height(_s);
        var ft = global.fonte_tex;
        if (_al == "center") _x -= floor(tw / (2 * ft)) * ft * sc;
        else if (_al == "right") _x -= tw * sc;
        _y -= floor(th / (2 * ft)) * ft * sc;
        draw_set_halign(fa_left);
        draw_set_valign(fa_top);
    }
    else
    {
        if (_al == "center") draw_set_halign(fa_center);
        else if (_al == "right") draw_set_halign(fa_right);
        else draw_set_halign(fa_left);
        draw_set_valign(fa_middle);
    }
    // o jogo desliga o filtro de textura (pixel perfeito), mas a fonte vetorial precisa dele para não serrilhar
    // (a de pixel, BoldPixels, fica sem filtro para os pixels saírem nítidos)
    gpu_set_texfilter(!global.fonte_pixel);
    var claro = (((_c >> 16) & 255) + ((_c >> 8) & 255) + (_c & 255)) > 330;
    if (claro)
    {
        draw_set_colour(c_black);
        var al0 = draw_get_alpha();
        draw_set_alpha(al0 * 0.6);
        if (px_f > 0) draw_text_transformed(_x, _y + px_f, _s, sc, sc, 0);      // pixel: sombra de 1 pixel da fonte embaixo
        else draw_text_transformed(_x + 0.5, _y + 0.7, _s, sc, sc, 0);
        draw_set_alpha(al0);
    }
    draw_set_colour(cor_rgb(_c));
    draw_text_transformed(_x, _y, _s, sc, sc, 0);
    draw_set_colour(c_white);
    gpu_set_texfilter(false);
    draw_set_font(-1);
}

function desenha_estrela(_x, _y, _on)
{
    var es = escala_px(1.5);
    draw_sprite_ext(spr_estrela, _on ? 1 : 0, _x, _y, es, es, 0, c_white, draw_get_alpha());
}

// contador de FPS no canto de cima à direita (CONFIGURAÇÕES > Mostrar FPS).
// Mostra os quadros por segundo de verdade e, entre parênteses, quantos o computador aguentaria (fps_real).
function desenha_fps()
{
    if (!variable_global_exists("fps_t")) { global.fps_t = 0; global.fps_txt = ""; global.fps_cor = 0x4ade80; }
    global.fps_t -= delta_time / 1000000;
    if (global.fps_t <= 0)
    {
        global.fps_t = 0.5;
        global.fps_txt = "FPS " + string(fps) + "  (" + string(round(fps_real)) + ")";
        global.fps_cor = (fps >= game_get_speed(gamespeed_fps) - 2) ? 0x4ade80 : ((fps >= 40) ? 0xd9dee4 : 0xff6b5e);
    }
    var w = largura_texto(global.fps_txt, 8) + 8;
    desenha_rect_alfa(VW - w - 2, 2, w, 11, 0x05080e, 0.7);
    desenha_texto(global.fps_txt, VW - 6, 8, global.fps_cor, "right", 8);
}

// ícones brancos 16x16 do editor (spr_icone_editor, origem no meio), pintados com _cor (0xRRGGBB)
enum ICO { testar, salvar, copiar, nome, limpar, voltar, nova, rascunho, colar, fase, pecas, detalhes, borracha }
function desenha_icone_editor(_q, _x, _y, _cor = 0xffffff, _alfa = 1, _esc = 1)
{
    draw_sprite_ext(spr_icone_editor, _q, round(_x), round(_y), _esc, _esc, 0, cor_rgb(_cor), _alfa);
}

// ícone do queijo nos menus e no HUD: o mesmo queijo da fase (apagado quando ainda não foi pego)
function desenha_icone_queijo(_x, _y, _on, _alfa = 1)
{
    draw_sprite_ext(spr_queijo, 0, round(_x), round(_y), 1, 1, 0, _on ? c_white : make_colour_rgb(58, 64, 88), _alfa);
}

function desenha_brilho(_x, _y, _r, _a)
{
    draw_sprite_ext(spr_brilho, 0, _x, _y, _r / 32, _r / 32, 0, c_white, _a);
}

function mostra_aviso(_s, _t)
{
    global.aviso_texto = _s;
    global.aviso_tempo = _t;
}

// painel arredondado semitransparente do HUD (layout 480x272)
function desenha_painel(_x, _y, _w, _h, _alfa = 0.82, _borda = 0x565656)
{
    // painel em pixels com os cantos cortados (sem borda redonda suavizada), nas cores dos menus
    _x = round(_x); _y = round(_y); _w = round(_w); _h = round(_h);
    desenha_rect_alfa(_x + 1, _y, _w - 2, 1, 0x0c0c0c, _alfa);
    desenha_rect_alfa(_x, _y + 1, _w, _h - 2, 0x0c0c0c, _alfa);
    desenha_rect_alfa(_x + 1, _y + _h - 1, _w - 2, 1, 0x0c0c0c, _alfa);
    var ab = min(1, _alfa + 0.1);
    desenha_rect_alfa(_x + 1, _y, _w - 2, 1, _borda, ab);
    desenha_rect_alfa(_x + 1, _y + _h - 1, _w - 2, 1, _borda, ab);
    desenha_rect_alfa(_x, _y + 1, 1, _h - 2, _borda, ab);
    desenha_rect_alfa(_x + _w - 1, _y + 1, 1, _h - 2, _borda, ab);
}


// rodapé com as teclas: [["Enter", "jogar"], ["Esc", "voltar"]]
// dicas no pé da tela: [[tecla, o que faz], ...]. Jogando no controle, a tecla vira o botão dele
// (Enter -> A/✕, Esc -> B/○, Setas -> direcional, R -> Y/△, Tab -> View/Share); dica só de teclado some.
function desenha_dicas(_y, _itens)
{
    var pad = usando_controle();
    // barra de baixo das telas: fica no canto direito e sem o óbvio (setas para escolher, Enter para confirmar)
    // (o editor usa y 268, embaixo da grade: lá a lista fica inteira e centralizada)
    var no_canto = (_y >= 240 && _y < 265);
    var lista = [];
    for (var k = 0; k < array_length(_itens); k++)
    {
        if (no_canto)
        {
            var tk = _itens[k][0], ac = _itens[k][1];
            if (tk == "Setas" || tk == "@dpad" || ac == "escolher" || ac == "confirmar" || ac == "escolher e ajustar") continue;
        }
        var b = pad ? tecla_para_pad(_itens[k][0]) : "";
        if (pad && b == "") continue;
        array_push(lista, [_itens[k][0], _itens[k][1], b]);
    }
    var n = array_length(lista);
    // rótulo vazio = botão colado no próximo (ex.: LB RB peça); se não couber na tela, aperta o espaço
    var larg = 0, nesp = 0;
    for (var k = 0; k < n; k++)
    {
        var wt = (lista[k][2] != "") ? largura_botao_pad(lista[k][2]) : largura_texto(lista[k][0], 8) + 10;
        if (lista[k][1] == "") larg += wt + 2;
        else { larg += wt + 4 + largura_texto(lista[k][1], 8); nesp++; }
    }
    var esp = (larg + nesp * 12 > VW - 8) ? 6 : 12;
    larg += nesp * esp;
    var xx = (VW - larg + esp) / 2;
    if (no_canto) { xx = max(4, VW - 10 - (larg - esp)); _y = VH - 10; }
    for (var k = 0; k < n; k++)
    {
        var wt;
        if (lista[k][2] != "") wt = desenha_botao_pad(xx, _y, lista[k][2]);
        else
        {
            wt = largura_texto(lista[k][0], 8) + 10;
            desenha_tecla_teclado(xx, _y, wt, lista[k][0]);
        }
        if (lista[k][1] == "") { xx += wt + 2; continue; }
        xx += wt + 4;
        desenha_texto(lista[k][1], xx, _y + 0.5, COR_NSEL, "left", 8);
        xx += largura_texto(lista[k][1], 8) + esp;
    }
}

// título de seção com fio dourado embaixo
function desenha_titulo_secao(_texto, _y, _tam = 18)
{
    var w = largura_texto(_texto, _tam);
    desenha_texto(_texto, VW / 2, _y, COR_SEL, "center", _tam);
    desenha_rect_alfa(VW / 2 - w / 2 - 6, _y + _tam * 0.75, w + 12, 1, COR_SEL, 0.35);
}

// partícula redonda: faísca = risco com brilho aditivo; poeira = bolinha que cresce e some
// _passo 0: só os brilhos aditivos (quem chama já ligou bm_add uma vez para todas); 1: o resto, normal.
// (antes cada faísca trocava o modo de mistura e desenhava uma linha: cada uma quebrava o lote de desenho)
function desenha_particula(_f, _passo = 1)
{
    var vida = clamp(_f.l / _f.l0, 0, 1);
    if (_passo == 0)
    {
        if (_f.k == "f")
        {
            var ef = (0.07 + 0.09 * vida);
            draw_sprite_ext(spr_brilho, 0, _f.x, _f.y, ef, ef, 0, cor_rgb(_f.c), min(1, vida * 2) * 0.9);
        }
        else if (_f.k == "g")
        {
            var eg = _f.t * (0.6 + 0.4 * (1 - vida));
            draw_sprite_ext(spr_brilho, 0, _f.x, _f.y, eg, eg, 0, cor_rgb(_f.c), vida * 0.8);
        }
        return;
    }
    if (_f.k == "f")
    {
        // risco da faísca: um pixel esticado e girado (sprite, entra no mesmo lote)
        var lx = -_f.vx * 0.03, ly = -_f.vy * 0.03;
        var comp = max(1, point_distance(0, 0, lx, ly));
        draw_sprite_ext(spr_pixel, 0, _f.x, _f.y, comp, 1, point_direction(0, 0, lx, ly), cor_rgb(_f.c), min(1, vida * 2));
    }
    else if (_f.k == "a")
    {
        // gota: 1x2 subindo/caindo, vira ponto no fim
        var px = floor(_f.x), py = floor(_f.y);
        desenha_rect(px, py, 1, (vida > 0.3) ? 2 : 1, _f.c);
    }
    else if (_f.k == "b")
    {
        // bolha: anel de 3x3 que balança um pouco e estoura (vira ponto) no fim
        var bx = floor(_f.x + sin(_f.l * 18)), by = floor(_f.y);
        if (vida > 0.2)
        {
            desenha_rect(bx + 1, by, 1, 1, _f.c); desenha_rect(bx, by + 1, 1, 1, _f.c);
            desenha_rect(bx + 2, by + 1, 1, 1, _f.c); desenha_rect(bx + 1, by + 2, 1, 1, _f.c);
        }
        else desenha_rect(bx + 1, by + 1, 1, 1, 0xffffff);
    }
    else if (_f.k == "o")
    {
        // ondinha: dois traços que se afastam do centro e piscam ao sumir
        var meio = floor(_f.x), py = floor(_f.y);
        var ab = floor((1 - vida) * 13) + 2;
        if (vida > 0.25 || floor(_f.l * 30) % 2 == 0)
        {
            desenha_rect(meio - ab - 2, py, 3, 1, _f.c);
            desenha_rect(meio + ab, py, 3, 1, _f.c);
        }
    }
    else if (_f.k == "s")
    {
        // brilho em estrela de 4 pontas (pixel art) que pisca e encolhe
        var px = floor(_f.x), py = floor(_f.y);
        var tam = (vida > 0.5) ? 1 : 0;
        if (vida > 0.15 || floor(_f.l * 40) % 2 == 0)
        {
            desenha_rect(px, py, 1, 1, 0xffffff);
            if (tam > 0)
            {
                desenha_rect(px - tam, py, tam, 1, _f.c); desenha_rect(px + 1, py, tam, 1, _f.c);
                desenha_rect(px, py - tam, 1, tam, _f.c); desenha_rect(px, py + 1, 1, tam, _f.c);
            }
        }
    }
    else if (_f.k == "r")
    {
        // anel que abre e some (t = raio final)
        var e = 1 - power(vida, 2.2);
        draw_set_alpha(vida * 0.9);
        draw_set_colour(cor_rgb(_f.c));
        draw_circle(_f.x, _f.y, 1 + e * _f.t, true);
    }
    else if (_f.k == "q")
    {
        // confete quadrado: 2x2 que vira 1x1 e pisca no fim
        var px = floor(_f.x), py = floor(_f.y);
        if (vida > 0.2 || floor(_f.l * 30) % 2 == 0)
        {
            var lado = (vida > 0.45) ? 2 : 1;
            desenha_rect(px, py, lado, lado, (floor(_f.l * 20) % 3 == 0) ? mix_cor(_f.c, 0.5) : _f.c);
        }
    }
    else if (_f.k == "g") { }       // clarão redondo aditivo: só no passo 0
    else
    {
        // poeira em pixel art: cruzinha clara, depois quadradinho, depois um ponto escuro (sem círculos nem transparência)
        var px = floor(_f.x), py = floor(_f.y);
        if (vida > 0.62)
        {
            desenha_rect(px, py - 1, 1, 3, _f.c);
            desenha_rect(px - 1, py, 3, 1, _f.c);
        }
        else if (vida > 0.3) desenha_rect(px, py, 2, 2, _f.c);
        else desenha_rect(px, py, 1, 1, 0x7a8494);
    }
    draw_set_alpha(1);
    draw_set_colour(c_white);
}

// espinho virado para uma das 4 direções (0 cima, 1 baixo, 2 esquerda, 3 direita); o sprite original aponta para cima
function desenha_espinho(_x, _y, _dir, _esc = 1, _alfa = 1)
{
    var s = 16 * _esc;
    switch (_dir)
    {
        case 1: draw_sprite_ext(spr_espinho, 0, _x + s, _y + s, _esc, _esc, 180, c_white, _alfa); break;
        case 2: draw_sprite_ext(spr_espinho, 0, _x, _y + s, _esc, _esc, 90, c_white, _alfa); break;
        case 3: draw_sprite_ext(spr_espinho, 0, _x + s, _y, _esc, _esc, 270, c_white, _alfa); break;
        default: draw_sprite_ext(spr_espinho, 0, _x, _y, _esc, _esc, 0, c_white, _alfa); break;
    }
}

function faiscas(_x, _y, _n)
{
    for (var i = 0; i < _n; i++)
    {
        array_push(global.particulas, {
            x: _x, y: _y,
            vx: (random(1) - 0.5) * 90,
            vy: -random(1) * 80,
            l: 0.5, l0: 0.5, g: 300, t: 2, k: "f",
            c: (random(1) < 0.5) ? 0xd9dee4 : 0xffffff
        });
    }
}

// ---------- efeitos de partículas dos eventos ----------
// partícula com atrito (fr: quanto da velocidade sobra por segundo, 0 a 1)
function part(_x, _y, _vx, _vy, _l, _g, _k, _c, _t = 1, _fr = 1)
{
    array_push(global.particulas, {x: _x, y: _y, vx: _vx, vy: _vy, l: _l, l0: _l, g: _g, t: _t, k: _k, c: _c, fr: _fr});
}

// estouro em círculo de brilhos (com atrito: abrem rápido e param no ar)
function estouro_brilhos(_x, _y, _n, _vel, _cores)
{
    for (var i = 0; i < _n; i++)
    {
        var a = (i / _n) * 360 + random(20);
        var v = _vel * (0.6 + random(0.6));
        part(_x, _y, lengthdir_x(v, a), lengthdir_y(v, a), 0.45 + random(0.35), 20, "s", _cores[irandom(array_length(_cores) - 1)], 1, 0.02);
    }
}

// queijo: um anel dourado e poucos brilhos que abrem e param no ar
function efeito_queijo(_x, _y)
{
    part(_x, _y, 0, 0, 0.3, 0, "r", 0xd9dee4, 12);
    estouro_brilhos(_x, _y, 6, 70, [0xd9dee4, 0xdce0e7]);
}

// botão: alguns quadradinhos da cor do botão pulando para cima
function efeito_botao(_x, _y, _cor)
{
    for (var i = 0; i < 5; i++)
    {
        var a = 90 + random_range(-55, 55);
        var v = random_range(40, 80);
        part(_x + random_range(-4, 4), _y, lengthdir_x(v, a), lengthdir_y(v, a), 0.35 + random(0.15), 240, "q", _cor, 1, 0.2);
    }
}

// chave: anelzinho claro
function efeito_chave(_x, _y)
{
    part(_x, _y, 0, 0, 0.25, 0, "r", 0xdce0e7, 9);
    estouro_brilhos(_x, _y, 4, 50, [0xd9dee4]);
}

// duto: um pouco de poeira (entrada e saída)
function efeito_duto(_x, _y)
{
    for (var i = 0; i < 5; i++)
    {
        var a = random(360), v = random_range(20, 45);
        part(_x, _y, lengthdir_x(v, a), lengthdir_y(v, a), 0.3 + random(0.15), 0, "p", choose(0xc9d0da, 0x8f99a8), 2, 0.05);
    }
}

// poeira no chão (pulo, pouso, virar, arrastar caixa). _dir: -1/1 sopra para esse lado, 0 abre para os dois lados
function poeira(_x, _y, _dir, _n)
{
    for (var i = 0; i < _n; i++)
    {
        var lado = (_dir != 0) ? _dir : ((random(1) < 0.5) ? -1 : 1);
        array_push(global.particulas, {
            x: _x + (random(1) - 0.5) * 6, y: _y - 1 - random(1) * 2,
            vx: lado * (18 + random(1) * 30),
            vy: -(1 + random(1) * 7),
            l: 0.3 + random(1) * 0.22, l0: 0.5, g: 40, t: 2 + random(1) * 1.5, k: "p",
            c: (random(1) < 0.5) ? 0xc9d0da : 0x8f99a8
        });
    }
}

// ---------- GUI em alta resolução ----------
// O layout é VW x VH (480x272) e a matriz o estica para a janela INTEIRA (a GUI tem o tamanho real da
// janela, veja obj_game.ajusta_tela). Assim menus, editor e pausa enchem a tela sem borda preta.
// Sem suavização: os sprites ficam nítidos (pixel art). Chame gui_comeca() no Draw GUI e gui_termina() no fim.
function gui_largura() { var _w = display_get_gui_width(); return (_w > 0) ? _w : JANELA_W; }
function gui_altura() { var _h = display_get_gui_height(); return (_h > 0) ? _h : JANELA_H; }

// Layout 480x272 ampliado por igual nos dois eixos (sem esticar), centralizado na janela.
// O que sobra vira faixa preta (letterbox). gui_escala = pixels da tela por unidade do layout.
function gui_escala() { return max(0.01, min(gui_largura() / VW, gui_altura() / VH)); }
function gui_ox() { return floor((gui_largura() - VW * gui_escala()) / 2); }
function gui_oy() { return floor((gui_altura() - VH * gui_escala()) / 2); }

function gui_comeca()
{
    var g = gui_escala(), ox = gui_ox(), oy = gui_oy();
    // área da janela inteira em unidades do layout (para fundos e véus cobrirem as faixas)
    global.gui_bx = -ox / g; global.gui_by = -oy / g;
    global.gui_bw = gui_largura() / g; global.gui_bh = gui_altura() / g;
    matrix_set(matrix_world, matrix_build(ox, oy, 0, 0, 0, 0, g, g, 1));
    gpu_set_texfilter(false);
}

function gui_termina()
{
    matrix_set(matrix_world, matrix_build_identity());
    gpu_set_texfilter(false);
    draw_set_alpha(1);
    draw_set_colour(c_white);
}

// posição do mouse no layout VW x VH (como o desenho do GUI enxerga)
function mouse_layout_x()
{
    return (device_mouse_x_to_gui(0) - gui_ox()) / gui_escala();
}

function mouse_layout_y()
{
    return (device_mouse_y_to_gui(0) - gui_oy()) / gui_escala();
}

function desenha_moldura(_x, _y, _w, _h)
{
    desenha_rect(_x - 2, _y - 2, _w + 4, 2, COR_SEL);
    desenha_rect(_x - 2, _y + _h, _w + 4, 2, COR_SEL);
    desenha_rect(_x - 2, _y, 2, _h, COR_SEL);
    desenha_rect(_x + _w, _y, 2, _h, COR_SEL);
}

// duração em horas:minutos:segundos (ex.: 1:05:09)
function formata_duracao(_t)
{
    var h = floor(_t / 3600);
    var m = floor((_t % 3600) / 60);
    var s = floor(_t % 60);
    return string(h) + ":" + ((m < 10) ? "0" : "") + string(m) + ":" + ((s < 10) ? "0" : "") + string(s);
}


#region mapa estilo "overworld"

// fundo ilustrado de uma tela: _quadro do spr_fundo_tela (0 estatísticas, 1 configurações, 2 vitória)
function desenha_fundo_tela(_quadro, _a = 1)
{
    // o mesmo fundo de todas as telas de menu: o calabouço (parado onde a escolha de fases deixou)
    // mesmo fundo da tela inicial (coroa de prata + poeira), um pouco escurecido para o texto ler bem
    desenha_fundo_coroa();
    desenha_rect_alfa(0, 0, VW, VH, 0x08080a, 0.45);
}


// clareia/escurece uma cor 0xRRGGBB (k de -1 a 1)
function mix_cor(_c, _k)
{
    var r = (_c >> 16) & 255, g = (_c >> 8) & 255, b = _c & 255;
    if (_k >= 0) { r += (255 - r) * _k; g += (255 - g) * _k; b += (255 - b) * _k; }
    else { r *= 1 + _k; g *= 1 + _k; b *= 1 + _k; }
    return (floor(r) << 16) | (floor(g) << 8) | floor(b);
}


// popup de confirmação para fechar o jogo (Esc na tela inicial)
function desenha_popup_sair()
{
    // entrada animada: o véu escurece e a caixa sobe com um quique (reinicia quando o popup volta a abrir)
    static ultimo = -1000;
    static inicio = 0;
    if (current_time - ultimo > 150) inicio = current_time;
    ultimo = current_time;
    var k = clamp((current_time - inicio) / 240, 0, 1);
    var e = 1 + 2.7 * power(k - 1, 3) + 1.7 * power(k - 1, 2);     // ease out back
    // véu escuro em cima do menu
    desenha_rect_alfa(0, 0, VW, VH, 0x03060e, 0.72 * min(1, k * 2));
    // caixa escura e plana com borda dourada (mesmo clima do menu principal)
    var bx = 110, by = round(74 + (1 - e) * 18), bw = 260, bh = 112;
    desenha_rect_alfa(bx + 3, by + 4, bw, bh, 0x000000, 0.35);         // sombra
    desenha_rect_alfa(bx, by, bw, bh, 0x0c0c0c, 0.96);
    desenha_rect(bx, by, bw, 1, 0x565656);
    desenha_rect(bx, by + bh - 1, bw, 1, 0x565656);
    desenha_rect(bx, by, 1, bh, 0x565656);
    desenha_rect(bx + bw - 1, by, 1, bh, 0x565656);
    desenha_rect_alfa(bx + 1, by + 1, bw - 2, 1, 0xffffff, 0.22);
    // título e subtítulo
    desenha_texto("SAIR DO JOGO?", VW / 2, by + 24, COR_SEL, "center", 15, bw - 20);
    desenha_rect_alfa(bx + 60, by + 38, bw - 120, 1, COR_SEL, 0.35);
    desenha_texto("Você volta para o desktop.", VW / 2, by + 52, COR_NSEL, "center", 9, bw - 20);
    // SIM / NÃO no estilo da home: losango dourado + sublinhado na escolha
    var opcoes = ["SIM", "NÃO"];
    var xs = [bx + 80, bx + 160];
    var ty = by + 80;
    for (var k = 0; k < 2; k++)
    {
        var sel = (global.sair_op == k);
        var tx = xs[k];
        var wop = largura_texto(opcoes[k], 12);
        if (sel)
        {
            // barrinhas [ ] deslizando entre SIM e NÃO
            var an = desenha_barrinhas("sair", tx + wop / 2, ty + 6, wop / 2 + 12, 6);
            desenha_texto(opcoes[k], tx, ty + 6 - sel_pulo(an), COR_SEL, "left", 12);
        }
        else desenha_texto(opcoes[k], tx, ty + 6, COR_NSEL, "left", 12);
    }
}


#endregion

#region água: respingos

// y da superfície da poça que contém o ponto, ou -1 se o ponto está fora da água
function superficie_agua(_px, _py)
{
    var i = floor(_px / TL), j = floor(_py / TL);
    if (tile_em(i, j) != "m") return -1;
    while (j > 0 && tile_em(i, j - 1) == "m") j--;
    return j * TL + 3;
}

// respingo em pixel art: gotas que sobem e caem + duas ondinhas abrindo na superfície (_forca de 0 a 1)
function espirra(_x, _y, _forca)
{
    var f = clamp(_forca, 0.25, 1);
    var n = 7 + floor(f * 12);
    for (var i = 0; i < n; i++)
    {
        array_push(global.particulas, {
            x: _x + (random(1) - 0.5) * 8, y: _y,
            vx: (random(1) - 0.5) * 80 * (0.5 + f),
            vy: -(50 + random(1) * 110) * (0.5 + f * 0.8),
            l: 0.5 + random(1) * 0.3, l0: 0.7, g: 380, t: 1, k: "a",
            c: (random(1) < 0.5) ? 0xdff2ff : 0x7ec0ff
        });
    }
    array_push(global.particulas, {x: _x, y: _y + 1, vx: 0, vy: 0, l: 0.55, l0: 0.55, g: 0, t: 1, k: "o", c: 0xdff2ff});
    array_push(global.particulas, {x: _x, y: _y + 1, vx: 0, vy: 0, l: 0.4, l0: 0.4, g: 0, t: 1, k: "o", c: 0x7ec0ff});
    agua_perturba(_x, _y, 40 + 90 * f);        // afunda a superfície: a onda corre pelo lago
}

// pé/caixa se mexendo na água: ondinha na superfície, gotinhas e uma bolha que sobe
function chapinha(_x, _y)
{
    agua_perturba(_x, _y, 14);
    array_push(global.particulas, {x: _x, y: _y + 1, vx: 0, vy: 0, l: 0.35, l0: 0.35, g: 0, t: 1, k: "o", c: 0xdff2ff});
    if (random(1) < 0.7)
    {
        array_push(global.particulas, {
            x: _x + (random(1) - 0.5) * 6, y: _y, vx: (random(1) - 0.5) * 40, vy: -(25 + random(1) * 40),
            l: 0.35, l0: 0.5, g: 300, t: 1, k: "a", c: (random(1) < 0.5) ? 0xdff2ff : 0x7ec0ff
        });
    }
    if (random(1) < 0.45)
    {
        array_push(global.particulas, {
            x: _x + (random(1) - 0.5) * 8, y: _y + 5, vx: 0, vy: -(12 + random(1) * 10),
            l: 0.6 + random(1) * 0.4, l0: 1.0, g: 0, t: 1, k: "b", c: 0xbfe4ff
        });
    }
}

// bolha subindo dentro d'água (some ao chegar na superfície)
function bolha_agua(_x, _y)
{
    var _s = superficie_agua(_x, _y);
    if (_s == -1 || _y <= _s + 1) return;
    var _vy = 14 + random(1) * 12;
    var _l = min(1.2, (_y - _s - 1) / _vy);
    array_push(global.particulas, {
        x: _x + (random(1) - 0.5) * 4, y: _y, vx: 0, vy: -_vy,
        l: _l, l0: max(_l, 0.3), g: 0, t: 1, k: "b", c: 0xbfe4ff
    });
}

#endregion


#region seletor de fases estilo "cartões" (Super Meat Boy)


#endregion

// desenha o sprite com o filtro azul só na parte que está dentro da água (_agua_y = superfície, -1 = fora da água)
function desenha_sprite_agua(_spr, _idx, _x, _y, _xs, _ys, _al, _agua_y)
{
    var sxo = sprite_get_xoffset(_spr), syo = sprite_get_yoffset(_spr), sw = sprite_get_width(_spr), sh = sprite_get_height(_spr);
    var corte = (_agua_y < 0) ? sh : clamp((_agua_y - _y) / _ys + syo, 0, sh);
    var dx = _x - sxo * _xs, dy = _y - syo * _ys;
    if (corte >= sh) { draw_sprite_ext(_spr, _idx, _x, _y, _xs, _ys, 0, c_white, _al); return; }
    if (corte > 0) draw_sprite_part_ext(_spr, _idx, 0, 0, sw, corte, dx, dy, _xs, _ys, c_white, _al);
    draw_sprite_part_ext(_spr, _idx, 0, corte, sw, sh - corte, dx, dy + corte * _ys, _xs, _ys, 0xffb870, _al * 0.85);
}


#region visual "central de corridas": botões hexagonais, faixas diagonais e painéis translúcidos


// cartão de menu (linhas de configurações e estatísticas): hexágono escuro de vidro; escolhido = brilho e colchetes dourados
function desenha_cartao(_x, _y, _w, _h, _sel = false, _trava = false)
{
    // (estilo novo: painel escuro com borda lilás, igual ao resto dos menus)
    desenha_painel_menu(_x, _y, _w, _h);
}


#endregion

#region mapa de mundos "medalhões"


#endregion

#region morcegos e menu da home


#endregion

// fundo das telas secundárias: a cela com um véu escuro por cima, para leitura e consistência visual
function desenha_fundo_menu_tela(_alfa = 0.68)
{
    // aberto pela pausa (configurações/controles no meio da fase): a fase continua aparecendo atrás, escurecida
    if (variable_global_exists("volta_para_pausa") && global.volta_para_pausa && room != rm_menu)
    {
        desenha_rect_alfa(0, 0, VW, VH, 0x08060b, 0.88);
        return;
    }
    // mesmo fundo da tela inicial (coroa de prata + poeira), um pouco escurecido para o texto ler bem
    desenha_fundo_coroa();
    desenha_rect_alfa(0, 0, VW, VH, 0x08080a, 0.45);
}


// item das telas em lista: t = texto, v = valor depois de ":" (opcional), cv = cor do valor,
// bloq = bloqueado (apagado), est = [3 estrelas] (opcional), est_txt = contagem com uma estrela (opcional), queijo = -1 sem / 0 não / 1 sim
function item_lista(_t, _v = "", _cv = 0xe3e8ef, _bloq = false)
{
    return {t: _t, v: _v, cv: _cv, bloq: _bloq, est: undefined, est_txt: "", queijo: -1, ic: -1};
}

// cabeçalho das telas de menu: título dourado entre dois losangos, linha fininha e uma linha de subtítulo
function desenha_cabecalho(_titulo, _sub = "")
{
    // só o título e o fio dourado (sem losangos nem subtítulo; _sub fica por compatibilidade)
    desenha_texto(_titulo, VW / 2, 32, COR_SEL, "center", 17, VW - 70);
    desenha_rect_alfa(VW / 2 - 100, 46, 200, 1, COR_SEL, 0.35);
}

// Telas em lista centralizada (pausa, configurações, mundos, fases, estatísticas, ranking, fases criadas):
// todas no mesmo estilo, nas cores do UNCAGED. A opção escolhida só muda a cor do texto (dourado).
// _cursor -1 = lista só para ler (nenhuma escolhida). Item com ic >= 0 ganha o ícone do editor à esquerda.
function desenha_lista_centro(_titulo, _sub, _itens, _cursor, _y0, _passo)
{
    desenha_cabecalho(_titulo, _sub);
    desenha_itens_centro(_itens, _cursor, _y0, _passo);
}

// só os itens da lista (sem o título), para telas que juntam mais de um bloco
function desenha_itens_centro(_itens, _cursor, _y0, _passo, _z = 12)
{
    // barrinhas [ ] na escolhida (mesmo estilo da tela inicial)
    var an = undefined;
    if (_cursor >= 0 && _cursor < array_length(_itens))
    {
        var wsel = itens_centro_largura(_itens[_cursor], _z);
        an = desenha_barrinhas("lista_" + string(global.estado) + "_" + string(_y0), VW / 2, _y0 + _cursor * _passo, max(wsel / 2 + 18, 40), min(7, floor(_passo / 2) - 1));
    }
    for (var k = 0; k < array_length(_itens); k++)
    {
        var it = _itens[k];
        var sel = (k == _cursor);
        var yy = _y0 + k * _passo - ((sel && !is_undefined(an)) ? sel_pulo(an) : 0);
        var z = _z;
        var cor = it.bloq ? 0x484848 : (sel ? COR_SEL : ((_cursor < 0) ? 0xa8a8a8 : COR_NSEL));
        var txt = tr(it.t) + ((it.v != "") ? ":  " : "");
        var wi = (variable_struct_exists(it, "ic") && it.ic >= 0) ? 16 : 0;
        var fi = variable_struct_exists(it, "fi");          // valor com a fonte dos nomes das línguas
        var w1 = largura_texto(txt, z);
        var w2 = (it.v != "") ? (fi ? texto_fonte_idiomas(it.v, 0, 0, 0, "left", z, true) : largura_texto(it.v, z)) : 0;
        var we = is_array(it.est) ? 54 : 0;
        var ws = (it.est_txt != "") ? 14 + largura_texto(it.est_txt, 9) : 0;
        var wq = (it.queijo >= 0) ? 14 : 0;
        var total = wi + w1 + w2 + we + ws + wq;
        var x0 = round(VW / 2 - total / 2);
        if (wi > 0) desenha_icone_editor(it.ic, x0 + 6, yy, cor);
        desenha_texto(txt, x0 + wi, yy, cor, "left", z);
        var xx = x0 + wi + w1;
        if (w2 > 0)
        {
            if (fi) texto_fonte_idiomas(it.v, xx, yy, it.bloq ? 0x4a5468 : it.cv, "left", z);
            else desenha_texto(it.v, xx, yy, it.bloq ? 0x4a5468 : it.cv, "left", z);
            xx += w2;
        }
        if (we > 0)
        {
            var es = escala_px(1.5);
            for (var q = 0; q < 3; q++) draw_sprite_ext(spr_estrela, (it.est[q] == 1) ? 1 : 0, xx + 12 + q * 17, yy, es, es, 0, c_white, 1);
            xx += we;
        }
        if (ws > 0)
        {
            draw_sprite_ext(spr_estrela, 1, xx + 8, yy, escala_px(1.5), escala_px(1.5), 0, c_white, 1);
            desenha_texto(it.est_txt, xx + 15, yy, 0xc4cee0, "left", 9);
            xx += ws;
        }
        if (wq > 0) desenha_icone_queijo(xx + 9, yy, it.queijo == 1);
    }
}

// largura de um item de lista (para as barrinhas da escolhida)
function itens_centro_largura(_it, _z)
{
    var txt = tr(_it.t) + ((_it.v != "") ? ":  " : "");
    var w = largura_texto(txt, _z);
    if (variable_struct_exists(_it, "ic") && _it.ic >= 0) w += 16;
    if (_it.v != "") w += variable_struct_exists(_it, "fi") ? texto_fonte_idiomas(_it.v, 0, 0, 0, "left", _z, true) : largura_texto(_it.v, _z);
    if (is_array(_it.est)) w += 54;
    if (_it.est_txt != "") w += 14 + largura_texto(_it.est_txt, 9);
    if (_it.queijo >= 0) w += 14;
    return w;
}

// menu de pausa durante a fase: véu escuro + opções estilo home + sub-popup de SAIR
function desenha_pause_menu()
{
    // No modo teste/custom o menu de pausa não aparece: Esc volta direto ao editor (ou à lista)
    if (global.modo == "teste" || global.modo == "custom")
    {
        global.pausa = false;
        global.pausa_sair_confirma = false;
        sai_custom();
        return;
    }
    // lista centralizada (mesmo estilo de configurações, mundos e fases) por cima da fase escurecida
    desenha_rect_alfa(0, 0, VW, VH, 0x08060b, 0.88);
    var nome = variable_struct_exists(global.info_fase, "nome") ? global.info_fase.nome : "";
    var titulo = (global.fase_atual >= 0) ? string(global.fase_atual + 1) + " - " + tr_min(nome) : tr_min(nome);
    var itens = [item_lista("continuar"), item_lista("renascer"), item_lista("opções"), item_lista("menu principal"), item_lista("sair do jogo")];
    desenha_lista_centro(titulo, "pausa", itens, global.pausa_cursor, 104, 22);
    desenha_dicas(256, [["Setas", "escolher"], ["Enter", "confirmar"], ["Esc", "voltar ao jogo"]]);
    // sub-popup de confirmação de saída
    if (global.pausa_sair_confirma) desenha_popup_sair();
}

#region tela de vitória (estilo Alien Escape)


// "estouro" com leve passada do ponto (0 -> 1, passando de 1 um pouco)
function ease_estouro(_p)
{
    _p = clamp(_p, 0, 1);
    var c1 = 1.9, c3 = c1 + 1;
    return 1 + c3 * power(_p - 1, 3) + c1 * power(_p - 1, 2);
}

function formata_seg(_t)
{
    return string_replace_all(string_format(_t, 1, 2), " ", "") + "s";
}

// tela de fase concluída no modo normal: fundo preto, painel com 3 estrelas que estouram uma a uma,
// título em pixel art, uma linha por estrela (valor - meta) e os atalhos nos cantos de baixo.
function desenha_tela_vitoria()
{
    // fase concluída no estilo do jogo: véu escuro, painel azul-escuro com borda dourada, título dourado,
    // as três metas (estrela de cada uma) e o queijo; nas fases do jogador, tempo, mortes e se ficou validada
    var L = global.info_fase;
    var t = global.tempo_tela;
    var cx = VW / 2;
    if (!variable_global_exists("vit_som")) global.vit_som = [false, false, false];
    var jogador = (global.modo == "teste" || global.modo == "custom");

    desenha_rect_alfa(0, 0, VW, VH, 0x08080a, 0.8 * min(1, t / 0.2));

    // painel sobe um pouco ao aparecer
    var e = 1 - power(1 - min(1, t / 0.3), 3);
    var pw = 300, ph = jogador ? 112 : ((global.queijo_fase >= 0) ? 136 : 118);
    var px = round(cx - pw / 2);
    var py = round(40 + (1 - e) * 12);
    draw_set_alpha(e);
    // estilo simples (como o Alien Escape): sem painel, só o título, as estrelas e as metas soltas no véu
    desenha_texto("FASE CONCLUÍDA", cx, py + 22, COR_SEL, "center", 20, pw);
    draw_set_alpha(1);
    if (e < 0.05) return;

    var x_rot = px + 64, x_val = px + pw - 48;
    if (jogador)
    {
        var a2 = clamp((t - 0.25) / 0.2, 0, 1);
        draw_set_alpha(a2);
        vitoria_linha(x_rot, x_val, py + 64, "Tempo", formata_seg(global.tempo_fase), COR_SEL, -1);
        vitoria_linha(x_rot, x_val, py + 82, "mortes", string(global.mortes_fase), COR_SEL, -1);
        var st_txt = "Fase do jogador", st_cor = COR_NSEL;
        if (global.modo == "teste")
        {
            var valida = (global.ed != undefined && global.ed.validada);
            if (valida) { st_txt = "FASE VALIDADA!"; st_cor = 0x9ed99a; }
            else if (global.queijo_fase == 0) { st_txt = "Fase NÃO validada (faltou o queijo)"; st_cor = 0xd98c8c; }
            else { st_txt = "Fase NÃO validada (cheats usados)"; st_cor = 0xd98c8c; }
        }
        desenha_texto(st_txt, cx, py + 96, st_cor, "center", 10, pw - 24);
        draw_set_alpha(1);
        if (t > 0.5) desenha_dicas(256, [["R", "repetir"], ["Enter", (global.modo == "teste") ? "voltar ao editor" : "voltar à lista"]]);
        return;
    }

    // metas: estrela pequena acesa/apagada, o que pedia e o que você fez (creme se conseguiu, rosado se não)
    var est = global.estrelas_fase;
    var metas = metas_da_fase(L);
    var feitos = [string(global.mortes_fase), formata_seg(global.tempo_fase), ""];
    if (L.objetivo3 == "pulos") feitos[2] = string(global.pulos_fase);
    else if (L.objetivo3 == "cabo") feitos[2] = string(global.tochas_apagadas);
    else if (L.objetivo3 == "chave") feitos[2] = string(global.chaves_soltas);
    else feitos[2] = formata_seg(global.tempo_fase);
    for (var k = 0; k < 3; k++)
    {
        var a = clamp((t - 0.25 - k * 0.08) / 0.2, 0, 1);
        if (a <= 0) continue;
        draw_set_alpha(a);
        vitoria_linha(x_rot, x_val, py + 104 + k * 16, metas[k], feitos[k], est[k] ? COR_SEL : 0x5d6066, est[k] ? 1 : 0);
        draw_set_alpha(1);
    }
    if (global.queijo_fase >= 0)
    {
        var aq = clamp((t - 0.5) / 0.2, 0, 1);
        draw_set_alpha(aq);
        desenha_icone_queijo(x_rot - 14, py + 158, global.queijo_fase == 1);
        desenha_texto((global.queijo_fase == 1) ? "Queijo coletado!" : "Queijo não coletado", x_rot, py + 158, (global.queijo_fase == 1) ? COR_SEL : 0x5d5d5d, "left", 10);
        draw_set_alpha(1);
    }

    // estrelas grandes em cima do painel: estouram uma a uma; as conquistadas tocam um "plim" cada vez mais agudo
    var sx = [cx - 40, cx, cx + 40];
    var sy = [py + 66, py + 60, py + 66];
    var se = [1.2, 1.45, 1.2];
    var sa = [12, 0, -12];
    for (var k = 0; k < 3; k++)
    {
        var t0 = 0.35 + k * 0.22;
        if (t < t0) continue;
        var ganhou = est[k];
        if (ganhou && !global.vit_som[k])
        {
            global.vit_som[k] = true;
            toca_som("snd_estrela", 0.8, 1 + 0.12 * k);
        }
        var esc = se[k] * (ganhou ? ease_estouro((t - t0) / 0.3) : min(1, (t - t0) / 0.15));
        draw_sprite_ext(spr_estrela_grande, ganhou ? 0 : 1, sx[k], sy[k], esc, esc, sa[k], c_white, 1);
    }

    if (global.cheat) desenha_texto("Cheats ligados: progresso não é salvo", cx, py + ph + 10, COR_GRUPO, "center", 8);
    if (t > 0.5)
    {
        var fim = (global.fase_atual + 1 >= array_length(global.fases) || global.fase_atual == global.fase_final);
        desenha_dicas(256, [["R", "repetir"], ["Enter", fim ? "continuar" : "próxima"], ["Esc", "salas"]]);
    }
}

// linha da tela de vitória: estrela pequena (_est 1 acesa, 0 apagada, -1 sem estrela), o texto e o valor à direita
function vitoria_linha(_x_rot, _x_val, _y, _rot, _val, _cor_val, _est)
{
    if (_est >= 0) draw_sprite_ext(spr_estrela, _est, _x_rot - 14, _y, escala_px(1.5), escala_px(1.5), 0, c_white, draw_get_alpha());
    desenha_texto(_rot, _x_rot, _y, COR_NSEL, "left", 10, _x_val - _x_rot - 50);
    desenha_texto(_val, _x_val, _y, _cor_val, "right", 10);
}

// o que cada estrela pede (mesmo texto da tela antiga)
function metas_da_fase(_L)
{
    var t3;
    if (_L.objetivo3 == "pulos") t3 = trf("Em até {0} pulos", _L.meta);
    else if (_L.objetivo3 == "cabo") t3 = "Sem apagar tochas";
    else if (_L.objetivo3 == "chave") t3 = "Sem soltar a chave";
    else t3 = trf("Em até {0}s", round(_L.tempo_par * 0.65));
    return ["Sem morrer", trf("Em até {0}s", _L.tempo_par), t3];
}


#endregion


// ---------- linhas de configurações: nome à esquerda, valor à direita, em grupos ----------
#macro CFG_X0 128
#macro CFG_X1 352
// título de grupo: dourado pequeno com um fio até o fim da coluna
function cfg_grupo(_t, _y)
{
    desenha_texto(_t, CFG_X0, _y, COR_GRUPO, "left", 8);
    var w = largura_texto(_t, 8);
    desenha_rect_alfa(CFG_X0 + w + 6, _y, CFG_X1 - CFG_X0 - w - 6, 1, COR_GRUPO, 0.3);
}
// _tipo: "lista" (valor com ‹ › quando escolhido), "vol" (barrinha de 10), "botao" (sem valor), "fonte" (valor com a fonte das línguas)
function cfg_linha(_y, _rot, _val, _sel, _tipo = "lista", _cor_val = 0xe3e8ef, _apagado = false)
{
    var cor = _apagado ? 0x484848 : (_sel ? COR_SEL : COR_NSEL);
    var pulo = 0;
    if (_sel)
    {
        // barrinhas [ ] em volta da linha inteira, deslizando de uma linha para outra
        var an = desenha_barrinhas("cfg", (CFG_X0 + CFG_X1) / 2, _y, (CFG_X1 - CFG_X0) / 2 + 9, 6);
        pulo = sel_pulo(an);
    }
    _y -= pulo;
    desenha_texto(_rot, CFG_X0 + 3, _y, cor, "left", 10);
    if (_tipo == "botao") return;
    var xr = CFG_X1;
    if (_sel && _tipo != "vol") { cfg_seta(xr - 2, _y, 1); xr -= 9; }
    if (_tipo == "vol")
    {
        // 10 blocos (0 a 100%)
        var cheios = round(_val * 10);
        for (var k = 0; k < 10; k++)
        {
            var bx = CFG_X1 - 10 * 7 + k * 7;
            desenha_rect(bx, _y - 3, 5, 6, (k < cheios) ? (_sel ? COR_SEL : COR_NSEL) : 0x282828);
        }
        desenha_texto(string(round(_val * 100)) + "%", CFG_X1 - 10 * 7 - 6, _y, _sel ? COR_SEL : COR_NSEL, "right", 9);
        return;
    }
    var w = (_tipo == "fonte") ? texto_fonte_idiomas(_val, 0, 0, 0, "left", 10, true) : largura_texto(_val, 10);
    if (_tipo == "fonte") texto_fonte_idiomas(_val, xr, _y, _apagado ? 0x4a5468 : _cor_val, "right", 10);
    else desenha_texto(_val, xr, _y, _apagado ? 0x4a5468 : _cor_val, "right", 10);
    if (_sel) cfg_seta(xr - w - 6, _y, -1);
}

// setinha dourada (triângulo) para os lados: _dir -1 esquerda, 1 direita
function cfg_seta(_x, _y, _dir)
{
    draw_set_colour(cor_rgb(COR_SEL));
    draw_triangle(_x + 2.5 * _dir, _y, _x - 2 * _dir, _y - 3, _x - 2 * _dir, _y + 3, false);
    draw_set_colour(c_white);
}


// ---------- créditos ----------
// Tela fixa: tudo aparece de uma vez, sem rolar. Em cima o logo e quem fez o jogo; embaixo as seções
// em uma grade de 3 colunas; no fim o agradecimento.
// Edite aqui: cada seção é [título (dourado), [linhas]]. Linha que começa com "~" sai menor e cinza.
function creditos_lista()
{
    return [
        ["programação", ["Rodrigo Ribeiro Aranda"]],
        ["arte e animação", ["Rodrigo Ribeiro Aranda"]],
        ["música e sons", ["Rodrigo Ribeiro Aranda"]]
    ];
}

function desenha_creditos()
{
    desenha_fundo_menu_tela(0.88);
    desenha_rect_alfa(0, 0, VW, VH, 0x000000, 0.35);         // escurece o calabouço para ler melhor
    var t = current_time / 1000;
    // logo do jogo
    desenha_logo_jogo(VW / 2, 6 + sin(t * 1.5), 58, 1);
    // quem fez: "um jogo de" e o nome do estúdio
    var yy = 72;
    desenha_texto("um jogo de", VW / 2, yy, COR_GRUPO, "center", 9);
    yy += 9;
    // (sem a logo da desenvolvedora: só o nome)
    desenha_texto(DEV_NOME, VW / 2, yy + 5, COR_SEL, "center", 12);
    // linha divisória
    var yl = yy + 22;
    desenha_rect_alfa(VW / 2 - 90, yl, 180, 1, COR_SEL, 0.25);
    // seções em 3 colunas
    var lista = creditos_lista();
    var colw = 150, x0 = VW / 2 - colw;
    var ylin = yl + 24;
    var maior = 0;
    for (var k = 0; k < array_length(lista); k++)
    {
        var col = k mod 3;
        if (col == 0 && k > 0) { ylin += maior + 10; maior = 0; }
        var cx = x0 + col * colw;
        var sec = lista[k];
        desenha_texto(sec[0], cx, ylin, COR_GRUPO, "center", 9);
        var ly = ylin + 13;
        for (var j = 0; j < array_length(sec[1]); j++)
        {
            var txt = sec[1][j];
            if (string_char_at(txt, 1) == "~") { desenha_texto(string_delete(txt, 1, 1), cx, ly - 1, COR_NSEL, "center", 7, colw - 8); ly += 9; }
            else { desenha_texto(txt, cx, ly, COR_SEL, "center", 11, colw - 8); ly += 12; }
        }
        maior = max(maior, ly - ylin);
    }
    ylin += maior;
    // "Obrigado por jogar!" no meio do espaço que sobra até o rodapé
    desenha_texto("Obrigado por jogar!", VW / 2, round((ylin + VH - 22) / 2), COR_GRUPO, "center", 12);
    desenha_texto("V" + JOGO_VERSAO, 8, VH - 10, 0x5d5d5d, "left", 8);
    desenha_dicas(256, [["Esc", "voltar"]]);
}

// ===== escolha de fase em cartões (estilo Alien Escape) =====
// Todas as fases numa fileira só (sem mundos). O cartão escolhido fica azul e levantado; a fileira rola suave
// para o escolhido ficar sempre inteiro na tela. Em cima à esquerda, o nome da fase escolhida.

// cartão em que a escolha abre: a primeira fase liberada ainda sem estrela (ou a última liberada)
function fase_inicial_escolha()
{
    var n = array_length(global.fases);
    var ult = min(fases_liberadas(), n - 1);
    for (var i = 0; i <= ult; i++)
    {
        var a = global.save.estrelas[i];
        if (a[0] + a[1] + a[2] == 0) return i;
    }
    return max(0, ult);
}

function desenha_escolha_fases()
{
    var n = array_length(global.fases);
    var cur = clamp(global.fase_cursor, 0, n - 1);
    var lib = fases_liberadas();
    var cw = 62, ch = 88, passo = 76, cy = 90, margem = 30;
    // rolagem: alvo que deixa o cartão escolhido inteiro na tela; o desenho chega nele devagar
    if (!variable_global_exists("sel_rol")) global.sel_rol = -99999;
    var total = margem * 2 + (n - 1) * passo + cw;
    var rol_max = max(0, total - VW);
    var xc = margem + cur * passo;
    if (global.sel_rol < -9000)
    {
        global.sel_rol = clamp(xc - (VW - cw) / 2, 0, rol_max);
        global.sel_rol_v = global.sel_rol;
    }
    if (xc - global.sel_rol < margem) global.sel_rol = xc - margem;
    if (xc + cw - global.sel_rol > VW - margem) global.sel_rol = xc + cw - (VW - margem);
    global.sel_rol = clamp(global.sel_rol, 0, rol_max);
    var dtm = min(0.05, delta_time / 1000000);
    global.sel_rol_v = lerp(global.sel_rol_v, global.sel_rol, 1 - power(0.0005, dtm));
    var rol = round(global.sel_rol_v);
    // fundo do calabouço andando com a fileira (paralaxe); as outras telas ficam com ele parado aqui
    global.fundo_rol = global.sel_rol_v;
    desenha_fundo_coroa();                                       // mesmo fundo da tela inicial
    desenha_rect_alfa(0, 0, VW, VH, 0x08080a, 0.45);
    var t = current_time / 1000;
    for (var i = 0; i < n; i++)
    {
        var xx = margem + i * passo - rol;
        if (xx > VW + 4 || xx + cw < -4) continue;
        var lock = (i > lib);
        var sel = (i == cur);
        var yy = cy;
        // cartão escuro e translúcido com borda fininha (estilo do menu); o escolhido fica um pouco mais claro
        desenha_cartao_menu(xx, yy, cw, ch, sel, lock);
        // número grande
        desenha_texto(string(i + 1), xx + cw / 2, yy + ch / 2 - 6, lock ? 0x3d3d3d : (sel ? COR_SEL : COR_NSEL), "center", 30);
        if (lock)
        {
            // cadeado
            var lx = xx + cw / 2 - 5, ly = yy + ch - 22;
            desenha_rect(lx + 2, ly - 5, 6, 2, 0x3d3d3d); desenha_rect(lx + 2, ly - 5, 2, 6, 0x3d3d3d); desenha_rect(lx + 6, ly - 5, 2, 6, 0x3d3d3d);
            desenha_rect(lx, ly, 10, 8, 0x3d3d3d); desenha_rect(lx + 4, ly + 2, 2, 3, 0x0c0c0c);
        }
        else
        {
            // estrelas embaixo e o queijo no canto (se a fase tem)
            var est = global.save.estrelas[i];
            var es = escala_px(1.5);
            for (var q = 0; q < 3; q++) draw_sprite_ext(spr_estrela, (est[q] == 1) ? 1 : 0, xx + cw / 2 - 17 + q * 17, yy + ch - 15, es, es, 0, c_white, 1);
            if (global.fases[i].tem_queijo > 0) desenha_icone_queijo(xx + cw - 10, yy + 10, global.save.queijo[i]);
        }
    }
    // cantos em L em volta do cartão escolhido, deslizando de um para outro
    desenha_cantos("fases", margem + cur * passo - rol + cw / 2, cy + ch / 2, cw / 2 + 5, ch / 2 + 5);
    // nome da fase escolhida em cima, à esquerda (sem mundos)
    var lockc = (cur > lib);
    desenha_texto(string(cur + 1) + " - " + (lockc ? "???" : tr_min(global.fases[cur].nome)), margem, 22, COR_SEL, "left", 16);
    desenha_dicas(256, [["Setas", "escolher"], ["Enter", "jogar"], ["Esc", "voltar"]]);
}

// ===== fundos novos =====
// número "aleatório" fixo (0..1) para a semente _k: o cenário é sempre igual, sem guardar nada
function sorteio_fixo(_k)
{
    var v = sin(_k * 12.9898 + 4.1414) * 43758.5453;
    return v - floor(v);
}

// tela inicial: o desenho da coroa (datafiles/menu_coroa.png, 320x180) ampliado para a tela toda,
// com a coroa embaixo, e uma poeirinha subindo devagar
function desenha_fundo_coroa()
{
    if (!variable_global_exists("spr_menu_coroa"))
        global.spr_menu_coroa = file_exists(working_directory + "menu_coroa.png") ? sprite_add(working_directory + "menu_coroa.png", 1, false, false, 0, 0) : -1;
    if (global.spr_menu_coroa == -1) { desenha_fundo_masmorra(0); return; }
    desenha_rect(0, 0, VW, VH, 0x08060b);
    // ampliação inteira em pixels da TELA (cada pixel do desenho vira um quadrado exato), coroa embaixo
    var sw = sprite_get_width(global.spr_menu_coroa), sh = sprite_get_height(global.spr_menu_coroa);
    var ww = gui_largura(), wh = gui_altura(), g = gui_escala();
    var k = max(1, floor(min(ww / sw, wh / sh)));
    var xs = floor((ww - sw * k) / 2), ys = wh - sh * k;
    draw_sprite_ext(global.spr_menu_coroa, 0, (xs - gui_ox()) / g, (ys - gui_oy()) / g, k / g, k / g, 0, c_white, 1);
    fundo_poeira(0, 0xa1a5aa, 70);
}

// poeira subindo devagar (sem estado: a posição vem do tempo); _rol desloca junto com o cenário
function fundo_poeira(_rol, _cor, _n)
{
    if (!global.config.particulas) return;
    var t = current_time / 1000;
    for (var k = 0; k < _n; k++)
    {
        var a = sorteio_fixo(k * 3 + 1), b = sorteio_fixo(k * 3 + 2), c = sorteio_fixo(k * 3 + 3);
        var vy = 3 + c * 7;
        var py = VH - ((t * vy + b * (VH + 20)) mod (VH + 20)) + 10;
        var px = ((a * (VW + 40) - _rol * (0.3 + c * 0.4) + sin(t * 0.7 + k) * 6) mod (VW + 40));
        if (px < 0) px += VW + 40;
        px -= 20;
        var al = (0.15 + 0.35 * c) * min(1, (VH - py) / 40 + 0.2);
        var tam = (c > 0.85) ? 2 : 1;          // algumas um pouco maiores
        desenha_rect_alfa(floor(px), floor(py), tam, tam, _cor, al);
    }
}

// Fundo das telas de menu (estilo Alien Escape): parede escura com poucos tijolos arredondados,
// janelas da prisão e tochas, tudo com paralaxe (_rol = quanto a fileira de fases rolou).
function desenha_fundo_masmorra(_rol)
{
    // parede lisa na cor da paleta dos menus (sem o oval de luz)
    desenha_rect(0, 0, VW, VH, 0x0b0b0b);
    // uma camada só de tijolos, poucos, andando com a fileira de fases (paralaxe)
    fundo_tijolos(_rol * 0.3, 36, 18, 9, 0.22, 3);
    // janelas da prisão e tochas na parede, andando junto com os tijolos
    fundo_decor(_rol * 0.3);
}

// janelas com grade (luz fria da lua) e tochas acesas, repetindo a cada 240 pixels
function fundo_decor(_o)
{
    var vao = 240;
    var t = current_time / 1000;
    var tochas = [];
    for (var i = floor((_o - vao) / vao); (i * vao - _o) < VW + vao; i++)
    {
        var bx = round(i * vao - _o);
        // janela: moldura de pedra com os cantos de cima cortados, fundo azulado e grades
        var jx = bx + 50, jy = 30 + floor(sorteio_fixo(i * 3 + 1) * 14);
        var jw = 26, jh = 34;
        desenha_rect(jx - 3, jy - 1, jw + 6, jh + 4, 0x0c0c0c);
        desenha_rect(jx - 2, jy - 3, jw + 4, 2, 0x0c0c0c);
        desenha_rect(jx, jy, jw, jh, 0x10132a);
        desenha_rect(jx + 2, jy - 1, jw - 4, 1, 0x10132a);
        desenha_rect_alfa(jx, jy, jw, jh, 0x2a3a66, 0.22 + 0.04 * sin(t * 0.8 + i));
        for (var g = 0; g < 4; g++) desenha_rect(jx + 2 + g * 7, jy - 1, 2, jh + 1, 0x202020);
        desenha_rect(jx, jy + 11, jw, 2, 0x202020);
        desenha_rect(jx - 3, jy + jh + 3, jw + 6, 2, 0x202020);        // parapeito
        // tocha na parede, mais para baixo
        var tx = bx + 170, ty = 118 + floor(sorteio_fixo(i * 3 + 2) * 10);
        desenha_rect(tx - 4, ty + 8, 8, 3, 0x202020);
        desenha_rect(tx - 1, ty + 2, 3, 9, 0x4a3328);
        var fl = sin(t * 11 + i * 3) * 0.5 + sin(t * 17 + i) * 0.5;
        var hf = 7 + round(fl * 1.5);
        desenha_rect(tx - 3, ty + 5 - hf, 7, hf - 1, 0xd8572a);
        desenha_rect(tx - 2, ty + 3 - hf, 5, hf - 1, 0xff9a3c);
        desenha_rect(tx - 1, ty + 6 - hf, 3, hf - 4, 0xd8dde4);
        array_push(tochas, [tx + 0.5, ty - 2, fl]);
    }
    // brilho das tochas (num modo de mistura só)
    gpu_set_blendmode(bm_add);
    var ct = cor_rgb(0xff8a3a);
    for (var k = 0; k < array_length(tochas); k++)
    {
        var tc = tochas[k];
        draw_sprite_ext(spr_brilho, 0, tc[0], tc[1], 2.4, 2.4, 0, ct, 0.08 + 0.02 * tc[2]);
        draw_sprite_ext(spr_brilho, 0, tc[0], tc[1], 0.8, 0.8, 0, ct, 0.26 + 0.05 * tc[2]);
    }
    gpu_set_blendmode(bm_normal);
}


// uma camada de tijolos arredondados: _o = deslocamento (paralaxe), tamanho _w x _h, vão _g,
// _dens = quantos aparecem (0 a 1), _sem = semente do sorteio.
function fundo_tijolos(_o, _w, _h, _g, _dens, _sem)
{
    var pw = _w + _g, ph = _h + _g;
    for (var r = -1; r * ph < VH; r++)
    {
        var desl = (r mod 2 == 0) ? 0 : pw / 2;
        var ty = r * ph + 2;
        for (var i = floor((_o - desl) / pw) - 1; (i * pw + desl - _o) < VW; i++)
        {
            if (sorteio_fixo(i * 7.13 + r * 131.7 + _sem) > _dens) continue;
            var tx = round(i * pw + desl - _o);
            var c = 0x131313;
            // tijolo com os cantos arredondados
            desenha_rect(tx + 2, ty, _w - 4, 1, c);
            desenha_rect(tx + 1, ty + 1, _w - 2, 1, c);
            desenha_rect(tx, ty + 2, _w, _h - 4, c);
            desenha_rect(tx + 1, ty + _h - 2, _w - 2, 1, c);
            desenha_rect(tx + 2, ty + _h - 1, _w - 4, 1, c);
        }
    }
}

// ===== tela EXTRAS =====
// Dois cartões lado a lado (no estilo dos cartões das fases): MODO DESAFIO e CRIAR FASES.
// O escolhido fica azul e levantado. Embaixo de cada um, uma frase explicando.
function desenha_extras()
{
    desenha_fundo_menu_tela(0.84);
    desenha_cabecalho("extras");
    var cw = 150, ch = 128, vao = 24;
    var x0 = round(VW / 2 - cw - vao / 2), y0 = 70;
    var t = current_time / 1000;
    var opcoes = [
        ["MODO DESAFIO", "todas as fases seguidas", "contra o relógio"],
        ["CRIAR FASES", "monte suas próprias fases", "e jogue nelas"]
    ];
    for (var k = 0; k < 2; k++)
    {
        var sel = (k == global.ext_cursor);
        var xx = x0 + k * (cw + vao), yy = y0;
        desenha_cartao_menu(xx, yy, cw, ch, sel, false);
        var cx = xx + cw / 2;
        // ícone
        var iy = yy + 44;
        var c1 = sel ? COR_SEL : COR_NSEL, c2 = sel ? 0x252525 : 0x171717;
        if (k == 0)
        {
            // cronômetro: o ponteiro gira
            cx = round(cx);
            desenha_circulo_px(cx, iy, 17, c1);
            desenha_circulo_px(cx, iy, 14, c2);
            desenha_rect(cx - 3, iy - 23, 6, 4, c1);
            desenha_rect(cx - 1, iy - 20, 2, 3, c1);
            for (var m = 0; m < 4; m++) desenha_rect(cx - 1 + lengthdir_x(11, m * 90), iy - 1 + lengthdir_y(11, m * 90), 2, 2, c1);
            // ponteiro em passos de 30 graus, desenhado em pixels (sem linha suavizada)
            var ang = sel ? -floor(t * 2) * 30 : 60;
            for (var q = 2; q <= 10; q++) desenha_rect(round(cx + lengthdir_x(q, ang + 90)) - 1, round(iy + lengthdir_y(q, ang + 90)) - 1, 2, 2, COR_GRUPO);
            desenha_rect(cx - 1, iy - 1, 3, 3, COR_GRUPO);
        }
        else
        {
            // grade de blocos: um bloco novo vai aparecendo no canto
            var tb = 9;
            for (var gy = 0; gy < 3; gy++) for (var gx = 0; gx < 4; gx++)
            {
                var bx = cx - 2 * tb - 3 + gx * (tb + 2), by = iy - 15 + gy * (tb + 2);
                var cheio = (gy == 2) || (gy == 1 && gx != 1) || (gy == 0 && gx == 3);
                if (gy == 0 && gx == 0) cheio = sel ? ((t mod 1.2) < 0.8) : false;
                if (cheio) { desenha_rect(bx, by, tb, tb, c1); desenha_rect(bx, by + tb - 2, tb, 2, c2); }
                else desenha_rect_alfa(bx, by, tb, tb, c1, 0.15);
            }
        }
        desenha_texto(opcoes[k][0], cx, yy + 82, sel ? COR_SEL : COR_NSEL, "center", 13, cw - 10);
        desenha_texto(opcoes[k][1], cx, yy + 100, sel ? 0xb7b7b7 : 0x6e6e6e, "center", 8, cw - 10);
        desenha_texto(opcoes[k][2], cx, yy + 110, sel ? 0xb7b7b7 : 0x6e6e6e, "center", 8, cw - 10);
    }
    desenha_cantos("extras", x0 + global.ext_cursor * (cw + vao) + cw / 2, y0 + ch / 2, cw / 2 + 5, ch / 2 + 5);
    // recorde do desafio embaixo
    var melhor = (global.save.desafio_tempo >= 0) ? formata_tempo(global.save.desafio_tempo) : "-";
    desenha_texto(tr("Seu melhor") + ": " + melhor, x0 + cw / 2, y0 + ch + 16, COR_NSEL, "center", 8);
    desenha_dicas(256, [["Setas", "escolher"], ["Enter", "confirmar"], ["Esc", "voltar"]]);
}

// aviso rápido nos menus (mostra_aviso): uma faixa escura embaixo, que some no fim
function desenha_aviso_menu()
{
    if (!variable_global_exists("aviso_tempo") || global.aviso_tempo <= 0 || global.aviso_texto == "") return;
    var a = clamp(global.aviso_tempo / 0.3, 0, 1);
    var w = largura_texto(global.aviso_texto, 9) + 20;
    var yy = VH - 40;
    draw_set_alpha(a);
    desenha_painel_menu(round(VW / 2 - w / 2), yy - 9, w, 18, 0.92 * a);
    desenha_texto(global.aviso_texto, VW / 2, yy, COR_SEL, "center", 9);
    draw_set_alpha(1);
}

// ===== estilo das opções (igual à tela inicial) =====
// escolhida: bege claro entre barrinhas [ ]; as outras: lilás apagado
#macro COR_SEL 0xf2f5fa
#macro COR_NSEL 0x898989
#macro COR_GRUPO 0xa1a5aa

// mistura duas cores 0xRRGGBB (k = 0 dá _a, 1 dá _b)
function mistura_hex(_a, _b, _k)
{
    var r = lerp((_a >> 16) & 255, (_b >> 16) & 255, _k);
    var g = lerp((_a >> 8) & 255, (_b >> 8) & 255, _k);
    var b = lerp(_a & 255, _b & 255, _k);
    return (round(r) << 16) | (round(g) << 8) | round(b);
}

// "ease out back": passa um pouquinho do ponto e volta (dá o quique)
function ease_volta(_t)
{
    var c = 1.2;
    var u = _t - 1;
    return 1 + (c + 1) * u * u * u + c * u * u;
}

// guarda a animação das barrinhas de cada tela (_id). Quando o alvo muda, desliza do ponto atual até ele.
// Se a tela ficou um tempo sem ser desenhada, começa direto no lugar (não vem voando de outra tela),
// só fechando na palavra.
function sel_anima(_id, _x, _y, _m)
{
    if (!variable_global_exists("sel_anim")) global.sel_anim = {};
    var agora = current_time;
    var a = global.sel_anim[$ _id];
    if (is_undefined(a) || agora - a.visto > 150)
    {
        a = { x: _x, y: _y, m: _m, x0: _x, y0: _y, m0: _m, tx: _x, ty: _y, t: 0, visto: agora };      // t 0: entra abrindo e fechando
        global.sel_anim[$ _id] = a;
    }
    if (_x != a.tx || _y != a.ty)
    {
        a.x0 = a.x; a.y0 = a.y; a.m0 = a.m;
        a.tx = _x; a.ty = _y; a.t = 0;
    }
    a.t = min(1, a.t + (agora - a.visto) / 200);
    a.visto = agora;
    var e = ease_volta(a.t);
    a.x = lerp(a.x0, a.tx, e);
    a.y = lerp(a.y0, a.ty, e);
    // largura: abre um pouco enquanto desliza e fecha com um quique na palavra
    a.m = lerp(a.m0, _m, min(1, a.t * 2)) + (1 - e) * 8;
    return a;
}

// tamanho de um pixel da fonte (em unidades do layout): as barrinhas usam a mesma grossura das letras
function unidade_fonte(_z = 12)
{
    if (!global.fonte_pixel) return 1;
    return global.fonte_tex * escala_texto(_z);
}

// barrinhas [ ] em volta da opção escolhida: finas como as letras, limpas, como na arte do menu.
// _cx,_cy = centro; _meia = meia largura. Deslizam até a nova opção, chegam um pouco abertas e fecham.
// Devolve a animação (a.t vai de 0 a 1 quando ela chega) para o texto acompanhar.
function desenha_barrinhas(_id, _cx, _cy, _meia, _bh = 6)
{
    var a = sel_anima(_id, _cx, _cy, _meia);
    var u = unidade_fonte(12);
    var gs = gui_escala();
    var px = 1 / gs;                                          // 1 pixel da tela, em unidades do layout
    var t = current_time / 1000;
    // "respira" de pixel em pixel (sem meio-termo, como pixel art)
    var resp = (sin(t * 3) > 0.35) ? u : 0;
    var m = round((a.m + resp) / u) * u;
    var xx = round(a.x / px) * px, yy = round(a.y / px) * px;
    var h = 11 * u, y1 = round((yy - h / 2) / px) * px;
    var tk = 3 * u;                                           // tamanho dos dentinhos
    var flash = 1 - clamp(a.t * 3, 0, 1);
    var cor = mistura_hex(COR_SEL, 0xffffff, flash * 0.8);
    var xl = round((xx - m) / px) * px, xr = round((xx + m) / px) * px - u;
    desenha_rect(xl, y1, u, h, cor);
    desenha_rect(xl, y1, tk, u, cor);
    desenha_rect(xl, y1 + h - u, tk, u, cor);
    desenha_rect(xr, y1, u, h, cor);
    desenha_rect(xr - tk + u, y1, tk, u, cor);
    desenha_rect(xr - tk + u, y1 + h - u, tk, u, cor);
    return a;
}

// cantos em L em volta de um cartão escolhido (fases, extras): mesmo estilo e animação das barrinhas
function desenha_cantos(_id, _cx, _cy, _meia_w, _meia_h)
{
    var a = sel_anima(_id, _cx, _cy, _meia_w);
    var u = unidade_fonte(12);
    var t = current_time / 1000;
    var resp = (sin(t * 3) > 0.35) ? u : 0;
    var m = round((a.m + resp) / u) * u, mh = round((_meia_h + resp + (a.m - _meia_w)) / u) * u;
    var xx = round(a.x), yy = round(a.y);
    var tk = 5 * u;
    var flash = 1 - clamp(a.t * 3, 0, 1);
    var cor = mistura_hex(COR_SEL, 0xffffff, flash * 0.8);
    var xl = xx - m, xr = xx + m - u, yt = yy - mh, yb = yy + mh - u;
    desenha_rect(xl, yt, tk, u, cor); desenha_rect(xl, yt, u, tk, cor);
    desenha_rect(xr - tk + u, yt, tk, u, cor); desenha_rect(xr, yt, u, tk, cor);
    desenha_rect(xl, yb, tk, u, cor); desenha_rect(xl, yb - tk + u, u, tk, cor);
    desenha_rect(xr - tk + u, yb, tk, u, cor); desenha_rect(xr, yb - tk + u, u, tk, cor);
    return a;
}

// pulinho do texto escolhido quando as barrinhas chegam (0 a 2 pixels para cima)
function sel_pulo(_a)
{
    return round(sin(clamp(_a.t * 1.3, 0, 1) * pi) * 2);
}

// cartão das telas de escolha (fases, extras): escuro e translúcido, borda fininha lilás;
// o escolhido fica um pouco mais claro (os cantos dourados vêm de desenha_cantos)
function desenha_cartao_menu(_x, _y, _w, _h, _sel, _lock)
{
    // placa de pedra/ferro no estilo da coroa: contorno preto, cantos cortados, chanfro claro em cima/esquerda e escuro embaixo/direita
    _x = round(_x); _y = round(_y);
    desenha_rect_alfa(_x + 2, _y + 3, _w, _h, 0x000000, 0.4);
    var fundo = _lock ? 0x0f0f11 : (_sel ? 0x2a2b30 : 0x1b1c20);
    var luz = _lock ? 0x232327 : (_sel ? 0xb4bac4 : 0x50535a);
    var som = _lock ? 0x070708 : (_sel ? 0x5a5e66 : 0x0c0c0e);
    desenha_rect(_x + 1, _y, _w - 2, _h, 0x000000);
    desenha_rect(_x, _y + 1, _w, _h - 2, 0x000000);
    desenha_rect(_x + 1, _y + 1, _w - 2, _h - 2, fundo);
    desenha_rect(_x + 2, _y + 1, _w - 4, 1, luz);
    desenha_rect(_x + 1, _y + 2, 1, _h - 4, luz);
    desenha_rect(_x + 2, _y + _h - 2, _w - 4, 1, som);
    desenha_rect(_x + _w - 2, _y + 2, 1, _h - 4, som);
    // rebites nos cantos
    var rv = _lock ? 0x2a2a2e : (_sel ? 0xdfe3ea : 0x6b6f77);
    desenha_rect(_x + 4, _y + 4, 2, 2, rv); desenha_rect(_x + _w - 6, _y + 4, 2, 2, rv);
    desenha_rect(_x + 4, _y + _h - 6, 2, 2, rv); desenha_rect(_x + _w - 6, _y + _h - 6, 2, 2, rv);
}

// cursor do mouse do jogo (só no editor de fases): setinha de pixel bege; em cima de algo clicável
// (botões, abas, paleta) vira uma mãozinha apontando. Contorno escuro.
function desenha_cursor_mouse()
{
    // só no editor de fases, jogando com mouse (no controle ele some)
    if (room != rm_criador || usando_controle() || !window_has_focus()) return;
    var mx = device_mouse_x_to_gui(0), my = device_mouse_y_to_gui(0);
    var p = max(1, round(gui_escala() * 0.5));                 // tamanho de um pixel do cursor, em pixels da tela
    // mãozinha quando o mouse está em cima de algo clicável do editor
    var aponta = false;
    if (global.estado == "editor" && variable_instance_exists(id, "botao_sob_mouse"))
        aponta = (botao_sob_mouse() >= 0 || aba_sob_mouse() >= 0 || slot_sob_mouse() >= 0);
    var forma, dx = 0;
    if (aponta)
    {
        forma = [
            "....11.......",
            "...1221......",
            "...1221......",
            "...1221......",
            "...1221111...",
            "...122122111.",
            "...1221221221",
            ".111222222221",
            "1221222222221",
            "1222222222221",
            ".122222222221",
            "..12222222221",
            "..1222222221.",
            "...12222221..",
            "...11111111.."
        ];
        dx = -4;                                               // a ponta do dedo é o ponto do clique
    }
    else
    {
        forma = [
            "1",
            "11",
            "121",
            "1221",
            "12221",
            "122221",
            "1222221",
            "12222221",
            "122222221",
            "1222211111",
            "12121",
            "121.121",
            "11..121",
            "1....121",
            ".....11"
        ];
    }
    var c1 = cor_rgb(0x111111), c2 = cor_rgb(COR_SEL);
    var x0 = floor(mx) + dx * p, y0 = floor(my);
    for (var r = 0; r < array_length(forma); r++)
    {
        var lin = forma[r];
        for (var q = 1; q <= string_length(lin); q++)
        {
            var ch = string_char_at(lin, q);
            if (ch == ".") continue;
            draw_set_colour((ch == "1") ? c1 : c2);
            draw_rectangle(x0 + (q - 1) * p, y0 + r * p, x0 + q * p - 1, y0 + (r + 1) * p - 1, false);
        }
    }
    draw_set_colour(c_white);
}

// tamanho de sprite de pixel que dá pixels inteiros na tela (perto de _desejado)
function escala_px(_desejado)
{
    var gs = gui_escala();
    return max(1, round(_desejado * gs)) / gs;
}

// painel dos menus (vitória, avisos, popups): escuro, borda fininha lilás e uma sombra
function desenha_painel_menu(_x, _y, _w, _h, _a = 1)
{
    // mesma placa de ferro dos cartões das fases (contorno preto, chanfro, rebites), em qualquer painel de menu
    var al = draw_get_alpha();
    draw_set_alpha(al * _a);
    desenha_cartao_menu(_x, _y, _w, _h, false, false);
    draw_set_alpha(al);
}

// círculo cheio em pixels (linha por linha), sem borda suavizada
function desenha_circulo_px(_cx, _cy, _r, _c)
{
    for (var dy = -_r; dy <= _r; dy++)
    {
        var meio = floor(sqrt(_r * _r - dy * dy) + 0.5);
        desenha_rect(_cx - meio, _cy + dy, meio * 2, 1, _c);
    }
}

// tremida de tela (0 a 1). Desliga junto com "flashes de tela" nas opções (acessibilidade).
function treme(_forca)
{
    if (!global.config.flash) return;
    global.treme = max(global.treme, _forca);
}

// logo UNCAGED em pixel art (datafiles/logo_uncaged.png), ampliado em tamanho INTEIRO na tela
// (cada pixel do desenho vira um quadrado exato). _cx = centro, _y = topo, _alt = altura desejada no layout.
function desenha_logo_jogo(_cx, _y, _alt, _a)
{
    if (!variable_global_exists("spr_logo_px"))
        global.spr_logo_px = file_exists(working_directory + "logo_uncaged.png") ? sprite_add(working_directory + "logo_uncaged.png", 1, false, false, 0, 0) : -1;
    var spr = global.spr_logo_px;
    if (spr == -1) return;
    var g = gui_escala(), ox = gui_ox(), oy = gui_oy();
    var sw = sprite_get_width(spr), sh = sprite_get_height(spr);
    var k = max(1, round(_alt * g / sh));                       // pixels da tela por pixel do logo
    var xs = round(ox + _cx * g - sw * k / 2), ys = round(oy + _y * g);
    gpu_set_texfilter(false);
    draw_sprite_ext(spr, 0, (xs - ox) / g, (ys - oy) / g, k / g, k / g, 0, c_white, _a);
}

// ===== esqueletos e tochas =====
#macro SLIME_QUIQUE 330           // velocidade do quique em cima do slime (segurando o pulo: x1,25)
#macro TOCHA_RAIO 72
#macro FOGUEIRA_RAIO 96            // raio da luz de uma tocha de parede acesa
#macro LANTERNA_RAIO 64         // raio da luz do esqueleto com lampião ou tocha

// sprites dos esqueletos (G espada, L lampião, F tocha) e da tocha de parede.
// spr_esq_andar: 16 quadros (0-3 sem item, 4-7 espada, 8-11 lampião, 12-15 tocha); parado: 8 quadros; morto: os ossos no chão
function esq_sprites()
{
    if (variable_global_exists("spr_esq")) return global.spr_esq;
    global.spr_esq = {
        andar: spr_esq_andar,
        parado: {G: spr_esq_parado_g, L: spr_esq_parado_l, F: spr_esq_parado_f},
        morto: {G: spr_esq_morto_g, L: spr_esq_morto_l, F: spr_esq_morto_f},
        tocha: spr_tocha            // quadros 0-3 acesa (fogo), 4 apagada
    };
    return global.spr_esq;
}

// a última alavanca da fase foi puxada: a luz apaga. As tochas (que são só enfeite) apagam uma a uma
// e a fase escurece aos poucos; dali em diante só ilumina quem carrega fogo (lampião e tocha)
function apaga_luz()
{
    if (global.fase_escura) return;
    global.fase_escura = true;
    global.escuro_k = 0;
    for (var k = 0; k < array_length(global.tochas); k++)
    {
        var t = global.tochas[k];
        if (!instance_exists(t) || !t.acesa) continue;
        t.acesa = false;
        efeito_fumaca(t.x + 8, t.y + 3);
    }
    toca_som("snd_solta", 0.8, 0.6);
    atualiza_luzes();
}

// luzes da fase neste quadro: [x, y, raio] das tochas acesas, das fogueiras e dos esqueletos de tocha de pé
function atualiza_luzes()
{
    global.luzes = [];
    for (var k = 0; k < array_length(global.tochas); k++)
    {
        var t = global.tochas[k];
        if (instance_exists(t) && t.acesa) array_push(global.luzes, [t.x + 8, t.y + 4, TOCHA_RAIO]);
    }
    for (var k = 0; k < array_length(global.fogueiras); k++)
    {
        var f = global.fogueiras[k];
        if (instance_exists(f)) array_push(global.luzes, [f.x + 8, f.y + 8, FOGUEIRA_RAIO]);
    }
    for (var k = 0; k < array_length(global.inimigos); k++)
    {
        var e = global.inimigos[k];
        if (instance_exists(e) && e.leva_luz && e.estado_esq == "vivo") array_push(global.luzes, [e.x + e.w / 2, e.y + e.h / 2 - 2, LANTERNA_RAIO]);
    }
}

// a luz [x, y, raio] que alcança (_x,_y) com o centro mais perto (undefined se nenhuma alcança)
function luz_mais_perto(_x, _y)
{
    var melhor = undefined, md = 99999;
    for (var k = 0; k < array_length(global.luzes); k++)
    {
        var l = global.luzes[k];
        var d = point_distance(_x, _y, l[0], l[1]);
        if (d < l[2] && d < md) { md = d; melhor = l; }
    }
    return melhor;
}

// o ponto (_x,_y) está na luz? Fase sem tocha nenhuma é clara (como antes). _folga < 1 = só a parte forte da luz
function iluminado(_x, _y, _folga = 0.85)
{
    if (!global.fase_escura) return true;
    for (var k = 0; k < array_length(global.luzes); k++)
    {
        var l = global.luzes[k];
        if (point_distance(_x, _y, l[0], l[1]) < l[2] * _folga) return true;
    }
    return false;
}

// esqueleto desmontando: ossos voando para os lados e poeira; um clarão frio rápido (aparece até no escuro)
function efeito_desmonta(_x, _y)
{
    for (var i = 0; i < 12; i++)
        part(_x + random_range(-5, 5), _y - random(14), random_range(-70, 70), -random_range(40, 140), 0.5 + random(0.35), 480, "q", choose(0xe0e5ec, 0xc8ccd2, 0x909398), 1, 0);
    poeira(_x, _y, 0, 6);
    array_push(global.clarao_osso, {x: _x, y: _y - 6, t: 0.45, t0: 0.45});
    toca_som("snd_pouso", 0.7, 0.6);
}

// esqueleto voltando a vida: ossinhos pulando do monte e um anel claro
function efeito_monta(_x, _y)
{
    for (var i = 0; i < 8; i++)
        part(_x + random_range(-8, 8), _y - 1, random_range(-15, 15), -random_range(60, 110), 0.35 + random(0.2), 300, "q", choose(0xe0e5ec, 0xc8ccd2), 1, 0);
    part(_x, _y - 8, 0, 0, 0.35, 0, "r", 0xcfe4ff, 12);
    array_push(global.clarao_osso, {x: _x, y: _y - 8, t: 0.5, t0: 0.5});
    toca_som("snd_chave", 0.5, 0.6);
}

// fumacinha subindo quando a tocha apaga
function efeito_fumaca(_x, _y)
{
    for (var i = 0; i < 7; i++)
        part(_x + random_range(-2, 2), _y, random_range(-8, 8), -random_range(15, 35), 0.6 + random(0.4), -10, "p", choose(0x8f99a8, 0x5e6470), 2, 0.05);
}

// o escuro da fase: um véu preto com buracos de luz em degraus (pixel art) nas tochas, nos esqueletos com luz
// e um pouquinho em volta do rato; depois o brilho quente do fogo e os clarões dos esqueletos
function desenha_escuro()
{
    if (!global.fase_escura) return;
    var rw = room_width, rh = room_height;
    if (!variable_global_exists("surf_escuro") || !surface_exists(global.surf_escuro)) global.surf_escuro = surface_create(rw, rh);
    else if (surface_get_width(global.surf_escuro) != rw || surface_get_height(global.surf_escuro) != rh) surface_resize(global.surf_escuro, rw, rh);
    var t = current_time / 1000;
    surface_set_target(global.surf_escuro);
    draw_clear_alpha(c_black, 0);
    global.escuro_k = min(1, global.escuro_k + DT * 1.5);          // a luz apagando: escurece em ~0,7 s
    draw_set_alpha(0.84 * global.escuro_k);
    draw_set_colour(make_colour_rgb(5, 4, 10));
    draw_rectangle(0, 0, rw, rh, false);
    // furos de luz: spr_luz é um círculo em faixas (pixel art) com 1 px de pontilhado entre elas.
    // bm_subtract tira o escuro na proporção do alfa do sprite
    gpu_set_blendmode(bm_subtract);
    for (var k = 0; k < array_length(global.luzes); k++)
    {
        var l = global.luzes[k];
        var esc = l[2] / 64 * (1 + 0.025 * sin(t * 9 + k * 2.1) + 0.015 * sin(t * 23 + k));      // o fogo treme
        draw_sprite_ext(spr_luz, 0, round(l[0]), round(l[1]), esc, esc, 0, c_white, 1);
    }
    // o rato enxerga um pouquinho em volta (não conta como luz para os esqueletos)
    if (instance_exists(global.jogador))
    {
        var p = global.jogador;
        draw_sprite_ext(spr_luz, 0, round(p.x + p.w / 2), round(p.y + p.h / 2), 22 / 64, 22 / 64, 0, c_white, 0.4);
    }
    gpu_set_blendmode(bm_normal);
    draw_set_alpha(1); draw_set_colour(c_white);
    surface_reset_target();
    draw_surface(global.surf_escuro, 0, 0);
    // luz quente do fogo por cima: tinge de laranja a área iluminada e um brilho pequeno na chama
    gpu_set_blendmode(bm_add);
    var cq = cor_rgb(0xff8a3a);
    for (var k = 0; k < array_length(global.luzes); k++)
    {
        var l = global.luzes[k];
        var esc2 = l[2] / 64;
        draw_sprite_ext(spr_luz, 0, round(l[0]), round(l[1]), esc2, esc2, 0, cq, 0.07 + 0.015 * sin(t * 7 + k));
        draw_sprite_ext(spr_brilho, 0, l[0], l[1], 0.4, 0.4, 0, cq, 0.30 + 0.08 * sin(t * 11 + k));
    }
    var cf = cor_rgb(0xbfd8ff);
    for (var k = array_length(global.clarao_osso) - 1; k >= 0; k--)
    {
        var c = global.clarao_osso[k];
        c.t -= delta_time / 1000000;
        if (c.t <= 0) { array_delete(global.clarao_osso, k, 1); continue; }
        draw_sprite_ext(spr_brilho, 0, c.x, c.y, 0.9, 0.9, 0, cf, 0.5 * c.t / c.t0);
    }
    gpu_set_blendmode(bm_normal);
}


// tecla de teclado em pixel art: contorno preto com cantos cortados, tampa clara e a "parede" escura embaixo (dá relevo)
function desenha_tecla_teclado(_x, _cy, _w, _txt)
{
    var x0 = round(_x), y0 = round(_cy - 7), h = 14;
    desenha_rect(x0 + 1, y0, _w - 2, h, 0x000000);
    desenha_rect(x0, y0 + 1, _w, h - 2, 0x000000);
    desenha_rect(x0 + 1, y0 + h - 5, _w - 2, 4, 0x5d6066);            // lateral de baixo
    desenha_rect(x0 + 1, y0 + 1, _w - 2, h - 5, 0xc9cdd3);            // tampa
    desenha_rect(x0 + 2, y0 + 1, _w - 4, 1, 0xf2f5fa);                // brilho em cima
    desenha_texto(_txt, x0 + _w / 2, y0 + 5, 0x1b1c20, "center", 8);
}
