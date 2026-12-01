// morcego (origem no centro do quadro 32x32)
// posição sempre em pixel inteiro: meio pixel deixa o desenho torto (um olho maior que o outro)
var _x = round(x);
var _y = round(y + balao_pulo);
var _xs = (estado == "voando" && sentido < 0) ? -1 : 1;
draw_sprite_ext(spr_morcego, floor(anim) % 14, _x, _y, _xs, 1, 0, c_white, 1);

// ---- balão da dica ----
// abre com um pulinho quando a fase começa e fecha encolhendo quando ele sai voando.
// As teclas viram tampinhas de teclado; jogando no controle, viram os botões do controle.
if (!variable_instance_exists(id, "balao_k")) { balao_k = 0; balao_vel = 0; }
var alvo_k = (estado != "voando") ? 1 : 0;
// mola: passa um pouco do tamanho e volta (efeito de "pop")
var _dt = min(DT, 1 / 30);
balao_vel += ((alvo_k - balao_k) * 260 - balao_vel * 16) * _dt;
balao_k = clamp(balao_k + balao_vel * _dt, 0, 1.25);
if (alvo_k == 0) balao_k = max(0, balao_k - _dt * 6);
if (balao_k <= 0.02) exit;

var pad = usando_controle();
draw_set_font(global.fonte);

// as linhas do balão só são montadas de novo quando muda o texto, a língua ou teclado/controle
var _chave = dica_texto + "#" + string(pad) + global.pad_tipo + global.lingua;
if (!variable_instance_exists(id, "balao_chave") || balao_chave != _chave)
{
    // ---- texto: "AÇÃO|COMO FAZER" (estilo corvo do Celeste); sem "|" é uma frase só ----
    var txt = tr(dica_texto);
    var partes = string_split(txt, "|");
    var secoes = [];                                       // [segmentos, cor do texto]
    if (array_length(partes) >= 2)
    {
        array_push(secoes, [dica_segmentos(partes[0]), COR_SEL]);
        array_push(secoes, [dica_segmentos(partes[1]), 0xb9b2cc]);
    }
    else array_push(secoes, [dica_segmentos(txt), COR_SEL]);

    // ---- cada seção vira linhas (quebra em DICA_LARG); palavras e teclas com a largura de cada uma ----
    var esp = string_width(" ") * DICA_ESC;
    var linhas = [], larg_l = [], cor_l = [];
    for (var se = 0; se < array_length(secoes); se++)
    {
        var segs = secoes[se][0];
        var pecas = [];
        for (var k = 0; k < array_length(segs); k++)
        {
            var sg = segs[k];
            if (sg.k == "txt")
            {
                var pals = string_split(maiusculas(sg.s), " ", true);
                for (var q = 0; q < array_length(pals); q++)
                {
                    var pw = pals[q];
                    // chinês/japonês/coreano não têm espaço: cada caractere pode quebrar a linha
                    if (ord(string_char_at(pw, 1)) >= 0x2E80)
                    {
                        for (var c = 1; c <= string_length(pw); c++)
                        {
                            var ch = string_char_at(pw, c);
                            array_push(pecas, {k: "txt", s: ch, w: string_width(ch) * DICA_ESC, sp: (c == 1)});
                        }
                    }
                    else array_push(pecas, {k: "txt", s: pw, w: string_width(pw) * DICA_ESC, sp: true});
                }
            }
            else if (pad) { if (sg.pad != "") array_push(pecas, {k: "pad", s: sg.pad, w: largura_botao_mundo(sg.pad), sp: true}); }
            else array_push(pecas, {k: "tecla", s: sg.s, w: largura_tecla_mundo(sg.s), sp: true});
        }
        if (array_length(pecas) == 0) continue;
        array_push(linhas, []); array_push(larg_l, 0); array_push(cor_l, secoes[se][1]);
        for (var k = 0; k < array_length(pecas); k++)
        {
            var pc = pecas[k];
            var li = array_length(linhas) - 1;
            var vazio = (array_length(linhas[li]) == 0);
            var add = pc.w + ((vazio || !pc.sp) ? 0 : esp);
            if (!vazio && larg_l[li] + add > DICA_LARG)
            {
                array_push(linhas, []); array_push(larg_l, 0); array_push(cor_l, secoes[se][1]);
                li++; add = pc.w;
            }
            pc.x = larg_l[li] + add - pc.w;
            array_push(linhas[li], pc);
            larg_l[li] += add;
        }
    }
    balao_chave = _chave;
    balao_linhas = linhas; balao_larg_l = larg_l; balao_cor_l = cor_l;
}
var linhas = balao_linhas, larg_l = balao_larg_l, cor_l = balao_cor_l;
var nl = array_length(linhas);
if (nl == 0) exit;
var larg = 0;
for (var k = 0; k < nl; k++) larg = max(larg, larg_l[k]);

// ---- caixa no estilo dos menus: fundo escuro, borda lilás, ação em bege claro e o resto em lilás claro ----
var pad_x = 7, pad_y = 4, alt_l = 10;
var caixa_w = ceil(larg) + pad_x * 2;
var caixa_h = nl * alt_l + pad_y * 2;
var e = balao_k;
var base_y = _y - 14 + round(sin(global.tempo_jogo * 2.2));       // embaixo da caixa (o biquinho desce daqui)
// não deixa a caixa sair da tela pelos lados
var cam = view_camera[0];
var vx0 = camera_get_view_x(cam) + 2, vx1 = camera_get_view_x(cam) + camera_get_view_width(cam) - 2;
var cx = clamp(_x, vx0 + caixa_w / 2, vx1 - caixa_w / 2);
var hw = caixa_w / 2 * e, h = caixa_h * e;
var x0 = round(cx - hw), x1 = round(cx + hw), y1 = base_y, y0 = round(base_y - h);
var bx = round(clamp(_x, x0 + 6, x1 - 6));
var bico = round(5 * e);

draw_set_alpha(0.9);
draw_set_colour(cor_rgb(0x0e0a13));
draw_rectangle(x0, y0, x1, y1, false);
draw_triangle(bx - bico, y1, bx + bico, y1, bx, y1 + bico, false);
draw_set_alpha(1);
draw_set_colour(cor_rgb(0x6a5f80));
// borda de 1 px (deixa aberto onde sai o biquinho)
draw_rectangle(x0, y0, x1, y0, false);
draw_rectangle(x0, y0, x0, y1, false);
draw_rectangle(x1, y0, x1, y1, false);
draw_rectangle(x0, y1, bx - bico, y1, false);
draw_rectangle(bx + bico, y1, x1, y1, false);
draw_line(bx - bico, y1, bx, y1 + bico);
draw_line(bx + bico, y1, bx, y1 + bico);

// ---- conteúdo: só depois que a caixa abriu quase toda ----
if (e > 0.85)
{
    var a = clamp((e - 0.85) / 0.15, 0, 1);
    gpu_set_texfilter(!global.fonte_pixel);   // fonte vetorial: com filtro fica lisa; a de pixel, sem filtro
    for (var li = 0; li < nl; li++)
    {
        var ly = y0 + pad_y + li * alt_l + alt_l / 2;
        var lx = round(cx - larg_l[li] / 2);
        for (var k = 0; k < array_length(linhas[li]); k++)
        {
            var pc = linhas[li][k];
            var px = lx + pc.x;
            if (pc.k == "txt")
            {
                draw_set_alpha(a);
                draw_set_colour(cor_rgb(cor_l[li]));
                draw_set_halign(fa_left);
                draw_set_valign(fa_middle);
                draw_text_transformed(px, ly, pc.s, DICA_ESC, DICA_ESC, 0);
                draw_set_valign(fa_top);
                draw_set_alpha(1);
            }
            else if (pc.k == "pad") desenha_botao_mundo(px, ly, pc.s, a);
            else desenha_tecla_mundo(px, ly, pc.s, a);
        }
    }
    gpu_set_texfilter(false);
}
draw_set_font(-1);
draw_set_halign(fa_left);
draw_set_valign(fa_top);
draw_set_colour(c_white);
draw_set_alpha(1);
