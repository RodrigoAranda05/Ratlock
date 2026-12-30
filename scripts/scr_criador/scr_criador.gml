// ===== criador de fases =====
// A fase criada é uma grade CRIADOR_COL x CRIADOR_LIN. Cada célula guarda -1 (vazia) ou um "código de peça":
//     código = índice da peça * 8 + variante        (variante = cor, direção, número do duto...)
// A fase tem uma tela só (22x12). fase.grades[0] é a grade dela; as posições 1..5 ficam -1 (o formato do save e
// dos códigos ainda tem lugar para 6 grades, da época do cubo: fases antigas com mais faces ficam só com a FRENTE).
// Para jogar, constroi_fase_custom() cria as instâncias na rm_custom (352x192).
// Para compartilhar, a grade vira um texto (codifica_fase) que o outro jogador cola no menu (decodifica_fase).
//
// REGRA: só dá para salvar ou compartilhar uma fase que o próprio criador já ZEROU no modo teste.
// O jogo marca global.ed.validada quando o teste termina sem cheats, e qualquer mudança na grade apaga a marca.
// O código leva uma soma de verificação; se alguém mexer no texto, o jogo recusa.

#region peças

function nova_peca(_k, _nome, _obj, _nvar, _unica, _esc, _oculta = false)
{
    return {k: _k, nome: _nome, obj: _obj, nvar: _nvar, unica: _unica, esc: _esc, oculta: _oculta};
}

// ATENÇÃO: a ordem desta lista faz parte do código de compartilhar. Só acrescente peças no FIM.
// esc = escala do ícone na paleta (peças altas ficam menores).
// oculta = peça removida do jogo: continua na lista só para não mudar o número das outras (não aparece na paleta nem entra na fase).
function carrega_pecas()
{
    global.pecas = [
        nova_peca("rato", "Rato (início)", obj_player, 1, true, 1),
        nova_peca("chave", "Chave", obj_chave, 1, true, 1),
        nova_peca("porta", "Porta (saída)", obj_porta, 1, true, 0.6),
        nova_peca("pedra", "Pedra", obj_pedra, 1, false, 1),
        nova_peca("pedra_falsa", "Parede falsa (removida)", obj_pedra, 1, false, 1, true),
        nova_peca("cano", "Cano (escalar)", obj_cano, 1, false, 1),
        nova_peca("espinho", "Espinho", obj_espinho, 4, false, 1),
        nova_peca("poca", "Poça", obj_poca, 1, false, 1),
        nova_peca("ventilacao", "Grade de ventilação (removida)", obj_portao, 1, false, 1, true),
        nova_peca("duto", "Duto", obj_duto, 2, false, 1),       // só um par: nº 1 e nº 2
        nova_peca("portao", "Bloco de cor (removido)", obj_portao, 4, false, 1, true),
        nova_peca("piso", "Piso de cor (virou bloco de cor)", obj_portao, 4, false, 1, true),
        nova_peca("botao", "Botão (removido)", obj_botao, 8, false, 1, true),
        nova_peca("ventoinha", "Ventoinha (removida)", obj_portao, 8, false, 1, true),
        nova_peca("laser", "Laser (removido)", obj_portao, 4, false, 1, true),
        nova_peca("caixa", "Caixa", obj_caixa, 1, false, 1),
        nova_peca("cabo", "Tocha", obj_tocha, 2, false, 1),           // era o cabo de energia
        nova_peca("lampada", "Lâmpada (removida)", obj_portao, 1, false, 1, true),
        nova_peca("barril", "Barril", obj_barril, 1, false, 1),
        nova_peca("camera", "Câmera (removida)", obj_portao, 1, false, 1, true),
        nova_peca("queijo", "Queijo (só um por fase)", obj_queijo, 1, true, 1),
        nova_peca("guarda", "Esqueleto com espada", obj_guarda, 1, false, 0.9),
        nova_peca("guarda_lanterna", "Esqueleto com lampião (removido)", obj_guarda_lanterna, 1, false, 0.9, true),
        nova_peca("eletricista", "Esqueleto com tocha", obj_eletricista, 1, false, 0.9),
        nova_peca("cao", "Cão farejador (removido)", obj_portao, 1, false, 1, true),
        nova_peca("sentinela", "Sentinela (removido)", obj_portao, 1, false, 1, true),
        nova_peca("plataforma", "Plataforma (sobe por baixo)", obj_plataforma, 1, false, 1),
        nova_peca("fio", "Fio de energia (removido)", obj_portao, 1, false, 1, true),
        nova_peca("slime", "Slime (quica)", obj_slime, 4, false, 1),
        nova_peca("braseiro", "Alavanca (removida)", obj_alavanca, 1, false, 1, true),      // a chave "braseiro" ficou pelo código de compartilhar
        nova_peca("placa", "Placa de pressão (removida)", obj_placa, 4, false, 1, true),
        nova_peca("serra", "Serra (removida)", obj_serra, 2, false, 1, true),
        nova_peca("flecha", "Ejetor de flecha (removido)", obj_ejetor_flecha, 4, false, 1, true),
        nova_peca("rolante", "Ejetor de pedra (removido)", obj_ejetor_pedra, 2, false, 1, true),
        nova_peca("fogo", "Jato de fogo (removido)", obj_fogo, 4, false, 1, true),
        nova_peca("fantasma", "Fantasma (ronda o escuro)", obj_fantasma, 1, false, 1),
        nova_peca("fogueira", "Fogueira (luz que nunca apaga)", obj_fogueira, 1, false, 1),
        nova_peca("bloco_luz", "Bloco de luz (só existe na luz)", obj_bloco_luz, 1, false, 1),
        nova_peca("bloco_sombra", "Bloco de sombra (só existe no escuro)", obj_bloco_sombra, 1, false, 1)
    ];
    // ordem da paleta (não muda o código de compartilhar): essenciais, terreno, objetos, luz, inimigos
    var ordem_p = ["rato", "chave", "porta", "queijo",
                   "pedra", "plataforma", "cano", "poca", "espinho",
                   "caixa", "barril", "duto", "slime",
                   "cabo", "fogueira", "bloco_luz", "bloco_sombra",
                   "guarda", "eletricista", "fantasma"];
    global.pecas_vis = [];                      // índices das peças que aparecem na paleta, na ordem da paleta
    for (var q = 0; q < array_length(ordem_p); q++)
    {
        var ip = indice_peca(ordem_p[q]);
        if (ip >= 0 && !global.pecas[ip].oculta) array_push(global.pecas_vis, ip);
    }
    for (var p = 0; p < array_length(global.pecas); p++)
    {
        if (!global.pecas[p].oculta && !array_contains(global.pecas_vis, p)) array_push(global.pecas_vis, p);
    }
    // detalhes do plano de fundo (aba DETALHES do criador): só enfeite, não mexem no jogo.
    // ATENÇÃO: a ordem também faz parte do código de compartilhar. Só acrescente no FIM.
    // liga: "cano" (topo/meio/base escolhidos pelos vizinhos de cima e de baixo), "corrente" (emenda na de baixo
    // e balança com o vento), "jaula" (balança; pendurada embaixo de correntes, balança junto com elas)
    // ou "teia" (vira para o canto de parede que estiver encostado).
    // Variantes: o detalhe da paleta tem vars (R troca); as variantes ficam ocultas e apontam para ele em base.
    global.detalhes = [
        // detalhes parecidos ficam num slot só (R troca entre eles)
        novo_det("Tijolos 1", spr_det_tijolos_1, "", false, -1, [0, 1, 2, 3], "Tijolos"), novo_det("Tijolos 2", spr_det_tijolos_2, "", true, 0),
        novo_det("Tijolos 3", spr_det_tijolos_3, "", true, 0), novo_det("Tijolos 4", spr_det_tijolos_4, "", true, 0),
        novo_det("Grade pequena", spr_det_grade_pequena, "", false, -1, [4, 10], "Grade"), novo_det("Bueiro 1", spr_det_bueiro_1, "", false, -1, [5, 6], "Bueiro"),
        novo_det("Bueiro 2", spr_det_bueiro_2, "", true, 5),
        // (os "canos" antigos na verdade são pilares: o cano de verdade é o 43, que se emenda igual ao cano das peças)
        novo_det("Pilar pequeno", spr_det_cano_pequeno, "cano", false, -1, [7, 9], "Pilar"),
        novo_det("Pilar grande", spr_det_cano_grande, "cano", true, 7),
        novo_det("Pilar grande", spr_det_cano_grande, "cano", true, 7),
        novo_det("Grade grande", spr_det_grade_grande, "", true, 4), novo_det("Vaso", spr_det_vaso, "", false, -1, [11, 18, 19, 20], "Vasos"),
        novo_det("Barril", spr_det_barril, "", true, 17),
        novo_det("Corrente 1", spr_det_corrente_1, "corrente", false, -1, [13, 14, 15, 16], "Corrente"), novo_det("Corrente 2", spr_det_corrente_2, "corrente", true, 13),
        novo_det("Corrente 3", spr_det_corrente_3, "corrente", true, 13), novo_det("Corrente 4", spr_det_corrente_4, "corrente", true, 13),
        novo_det("Caixa", spr_det_caixa, "", false, -1, [17, 12], "Caixas e barris"),
        novo_det("Pote", spr_det_pote, "", true, 11), novo_det("Jarro", spr_det_jarro, "", true, 11),
        novo_det("Cesto", spr_det_cesto, "", true, 11), novo_det("Escada", spr_det_escada, "", false, -1, [21, 22]),
        novo_det("Escada curta", spr_det_escada_curta, "", true, 21), novo_det("Teia de aranha", spr_det_teia, "teia"),
        novo_det("Jaula", spr_det_jaula, "jaula"),
        novo_det("Ossos", spr_det_ossos_1), novo_det("Ossos 2", spr_det_ossos_2, "", true, 25),     // ossos 2 saiu da paleta (fases antigas ainda mostram)
        // animados (desenha_detalhe)
        novo_det("Tocha", spr_det_tocha, "tocha", true), novo_det("Vela", spr_det_vela, "vela", true),     // removidos
        novo_det("Goteira (no teto)", spr_det_goteira, "goteira", false, -1, [], "", 3),
        novo_det("Vapor (cano rachado)", spr_det_vapor, "vapor", true),                 // removido
        novo_det("Luz de alarme", spr_det_alarme, "alarme", true, -1, [], "", 1),     // removido (det_removido)
        novo_det("Ventilador", spr_det_ventilador, "ventilador"),
        novo_det("Olhos no escuro", spr_det_olhos, "olhos", true, -1, [], "", 1),     // removido
        novo_det("Aranha (no teto ou na teia)", spr_det_aranha, "aranha", true),      // removido
        novo_det("Baratas (no chão)", spr_det_barata, "barata"),
        novo_det("Pano rasgado", spr_det_pano, "pano", true),                         // removido
        novo_det("Buraco de rato", spr_det_buraco, "buraco"),
        novo_det("Tijolos (no bloco liso)", spr_det_tijolo_liso, "tijolo"),
        // 39-40: bueiro soltando água (cai até o chão ou até a água do cenário e espirra; R troca o bueiro)
        novo_det("Bueiro com água", spr_det_bueiro_1, "cascata", false, -1, [39, 40]),
        novo_det("Bueiro com água", spr_det_bueiro_2, "cascata", true, 39),
        // 41: peixe nadando de um lado para o outro na água do cenário
        novo_det("Peixe (na água)", spr_det_peixe, "peixe", true),                     // removido
        // 42: plataforma de fundo (só enfeite, o jogador passa por ela)
        novo_det("Plataforma (fundo)", spr_det_plat_fundo),
        // 43: cano de fundo: emenda com os canos vizinhos (curvas, T e cruz) e sai da parede, igual ao cano das peças
        novo_det("Cano", spr_det_tubo, "tubo")
    ];
    // ordem da paleta: parede, pendurados, chão e efeitos (os números são os da lista acima)
    var ordem_d = [0, 38, 4, 5, 39, 43, 7, 32, 42,  // tijolos, tijolos no liso, grade, bueiro, bueiro com água, cano, pilar, ventilador, plataforma
                   13, 24, 23, 34,                  // corrente, jaula, teia, aranha
                   17, 11, 21, 25, 37, 35,          // caixas e barris, vasos, escada, ossos, buraco de rato, baratas
                   29];                             // goteira
    global.det_vis = [];                        // índices dos detalhes que aparecem na paleta, na ordem da paleta
    for (var q = 0; q < array_length(ordem_d); q++)
    {
        if (!global.detalhes[ordem_d[q]].oculto) array_push(global.det_vis, ordem_d[q]);
    }
    for (var d = 0; d < array_length(global.detalhes); d++)
    {
        if (!global.detalhes[d].oculto && !array_contains(global.det_vis, d)) array_push(global.det_vis, d);
    }
    global.cores_nomes = ["vermelho", "azul", "verde", "amarelo"];
    global.dir_nomes = ["direita", "cima", "esquerda", "baixo"];
}

// _icone: quadro que aparece na paleta
function novo_det(_nome, _spr, _liga = "", _oculto = false, _base = -1, _vars = [], _rotulo = "", _icone = 0)
{
    return {nome: _nome, spr: _spr, liga: _liga, oculto: _oculto, base: _base, vars: _vars, rotulo: (_rotulo == "") ? _nome : _rotulo, icone: _icone};
}

// detalhe da paleta a que o detalhe _d pertence (a variante aponta para o principal)
function base_det(_d)
{
    if (_d < 0) return -1;
    return (global.detalhes[_d].base >= 0) ? global.detalhes[_d].base : _d;
}

// próxima variante do detalhe _d (cano pequeno -> grande -> pequeno...)
function proxima_var_det(_d)
{
    var vs = global.detalhes[base_det(_d)].vars;
    if (array_length(vs) < 2) return _d;
    var k = array_get_index(vs, _d);
    return vs[(k + 1) % array_length(vs)];
}

// a pedra da célula (i, j) é um bloco liso (pedra em volta toda, sem nenhum lado de piso)? É onde os tijolos podem ir.
function bloco_liso_grade(_g, _i, _j)
{
    for (var dj = -1; dj <= 1; dj++)
    {
        for (var di = -1; di <= 1; di++)
        {
            if (!pedra_na_grade(_g, _i + di, _j + dj)) return false;
        }
    }
    return true;
}

// a célula (i, j) da grade de peças _g é pedra? (fora da grade conta como pedra)
function pedra_na_grade(_g, _i, _j)
{
    if (_i < 0 || _j < 0 || _i >= CRIADOR_COL || _j >= CRIADOR_LIN) return true;
    var c = _g[_j][_i];
    return (c >= 0 && global.pecas[floor(c / 8)].k == "pedra");
}

// quadro do detalhe na célula (i, j) da grade de detalhes _ds: canos e correntes emendam com o vizinho igual;
// a teia olha a grade de peças _g e encaixa no canto de parede (0 sup-esq., 1 sup-dir., 2 inf-esq., 3 inf-dir.)
function quadro_detalhe(_ds, _i, _j, _g = undefined)
{
    var t = global.detalhes[_ds[_j][_i]];
    if (t.liga == "") return 0;
    if (t.liga == "teia")
    {
        if (_g == undefined) return 0;
        var pc = pedra_na_grade(_g, _i, _j - 1), pb = pedra_na_grade(_g, _i, _j + 1);
        var pe = pedra_na_grade(_g, _i - 1, _j), pd = pedra_na_grade(_g, _i + 1, _j);
        if (pc && pe) return 0;
        if (pc && pd) return 1;
        if (pb && pe) return 2;
        if (pb && pd) return 3;
        if (pd) return 1;
        if (pb) return 2;
        return 0;
    }
    var cima = (_j > 0 && _ds[_j - 1][_i] >= 0 && global.detalhes[_ds[_j - 1][_i]].spr == t.spr);
    var baixo = (_j < CRIADOR_LIN - 1 && _ds[_j + 1][_i] >= 0 && global.detalhes[_ds[_j + 1][_i]].spr == t.spr);
    if (t.liga == "corrente")
    {
        // 1 = elos até embaixo (emenda na corrente ou na jaula de baixo); 0 = ponta
        var jaula = (_j < CRIADOR_LIN - 1 && _ds[_j + 1][_i] >= 0 && global.detalhes[_ds[_j + 1][_i]].liga == "jaula");
        return (baixo || jaula) ? 1 : 0;
    }
    if (t.liga == "tijolo")
    {
        // sorteado pela posição, de dois em dois tiles, para os tijolos cortados emendarem
        var v = sorteio_det(floor(_i / 2) * 13.7 + _j * 91.3);
        return ((v < 0.5) ? 0 : 2) + (_i mod 2);
    }
    if (t.liga == "tubo")
    {
        // cano: os vizinhos que também são cano dizem o desenho (o mesmo quadro_cano das peças); encostado na
        // pedra, a ponta solta faz a curva e entra na parede
        var vc = (_j > 0 && _ds[_j - 1][_i] >= 0 && global.detalhes[_ds[_j - 1][_i]].liga == "tubo");
        var vb = (_j < CRIADOR_LIN - 1 && _ds[_j + 1][_i] >= 0 && global.detalhes[_ds[_j + 1][_i]].liga == "tubo");
        var ve = (_i > 0 && _ds[_j][_i - 1] >= 0 && global.detalhes[_ds[_j][_i - 1]].liga == "tubo");
        var vd = (_i < CRIADOR_COL - 1 && _ds[_j][_i + 1] >= 0 && global.detalhes[_ds[_j][_i + 1]].liga == "tubo");
        if (_g == undefined) return quadro_cano(vc, vb, ve, vd);
        return quadro_cano(vc, vb, ve, vd, pedra_na_grade(_g, _i - 1, _j), pedra_na_grade(_g, _i + 1, _j), pedra_na_grade(_g, _i, _j - 1), pedra_na_grade(_g, _i, _j + 1));
    }
    if (t.liga != "cano") return 0;          // jaula e os animados: o quadro sai do desenha_detalhe
    if (cima && baixo) return 1;                         // cano: 0 topo, 1 meio, 2 base
    if (cima) return 2;
    return 0;
}

// linha onde a corrente (ou a jaula) da célula (i, j) está presa: sobe pela pilha de correntes iguais;
// a jaula sobe pelas correntes que estiverem em cima dela (balança junto com elas)
function ancora_corrente(_ds, _i, _j)
{
    var t = global.detalhes[_ds[_j][_i]];
    var a = _j;
    if (t.liga == "jaula")
    {
        while (a > 0 && _ds[a - 1][_i] >= 0 && global.detalhes[_ds[a - 1][_i]].liga == "corrente") a--;
        return a;
    }
    while (a > 0 && _ds[a - 1][_i] >= 0 && global.detalhes[_ds[a - 1][_i]].spr == t.spr) a--;
    return a;
}

// detalhes que saíram do jogo: continuam na lista (a ordem faz parte do código de compartilhar), mas não
// aparecem na paleta nem são desenhados nas fases antigas que ainda os têm
function det_removido(_d)
{
    var lg = global.detalhes[_d].liga;
    return (lg == "alarme" || lg == "olhos" || lg == "pano" || lg == "tocha" || lg == "vela" || lg == "vapor" || lg == "peixe" || lg == "aranha");
}

// a célula (i, j) da grade tem água?
function agua_na_grade(_g, _i, _j)
{
    if (_i < 0 || _i >= CRIADOR_COL || _j < 0 || _j >= CRIADOR_LIN) return false;
    var c = _g[_j][_i];
    return (c >= 0 && global.pecas[floor(c / 8)].k == "poca");
}

// número de 0 a 1 que parece sorteado, mas é sempre o mesmo para o mesmo _n
function sorteio_det(_n)
{
    var v = sin(_n * 12.9898 + 78.233) * 43758.5453;
    return v - floor(v);
}

// o que o desenho do detalhe da célula (i, j) precisa saber, em pixels (_ox, _oy = canto da face):
// ancora_y (onde corrente/jaula estão presas), fase (desencontra as animações), chao (onde a gota cai e até onde
// a aranha desce) e esq/dir (trecho de chão por onde a barata anda)
function info_detalhe(_ds, _g, _i, _j, _ox, _oy, _extra)
{
    var aj = ancora_corrente(_ds, _i, _j);
    var cj = _j + 1;
    var agua = false;       // o que tem embaixo é água (a cascata do bueiro cai na superfície)
    while (cj < CRIADOR_LIN && !pedra_na_grade(_g, _i, cj))
    {
        if (_g[cj][_i] >= 0)
        {
            var kp = global.pecas[floor(_g[cj][_i] / 8)].k;
            if (kp == "plataforma") break;
            if (kp == "poca") { agua = true; break; }
        }
        cj++;
    }
    var e = _i, d = _i;
    while (e > 0 && _i - e < 6 && !pedra_na_grade(_g, e - 1, _j) && pedra_na_grade(_g, e - 1, _j + 1)) e--;
    while (d < CRIADOR_COL - 1 && d - _i < 6 && !pedra_na_grade(_g, d + 1, _j) && pedra_na_grade(_g, d + 1, _j + 1)) d++;
    // trecho de água da linha (por onde o peixe nada)
    var na = agua_na_grade(_g, _i, _j), pe = _i, pd = _i;
    if (na)
    {
        while (agua_na_grade(_g, pe - 1, _j)) pe--;
        while (agua_na_grade(_g, pd + 1, _j)) pd++;
    }
    return {ancora_y: _oy + aj * TL, fase: _i * 0.9 + aj * 0.37 + _extra, chao: _oy + cj * TL + (agua ? 3 : 0), agua: agua, esq: _ox + e * TL, dir: _ox + (d + 1) * TL,
        na_agua: na, agua_esq: _ox + pe * TL, agua_dir: _ox + (pd + 1) * TL,
        // tem plataforma de fundo logo embaixo? (a jaula assenta nela)
        sobre_plat: (_j < CRIADOR_LIN - 1 && _ds[_j + 1][_i] >= 0 && global.detalhes[_ds[_j + 1][_i]].spr == spr_det_plat_fundo)};
}

// brilho de luz somado por cima (tocha, vela, alarme)
function desenha_luz(_x, _y, _esc, _cor, _al)
{
    gpu_set_blendmode(bm_add);
    draw_sprite_ext(spr_det_luz, 0, _x, _y, _esc, _esc, 0, _cor, _al);
    gpu_set_blendmode(bm_normal);
}

// desenha o detalhe _d (quadro _q) com o canto em (_x, _y); _inf vem de info_detalhe.
// Corrente, jaula e pano balançam com o vento; o resto dos animados se mexe pelo relógio do jogo.
function desenha_detalhe(_d, _q, _x, _y, _inf, _al = 1)
{
    var spr = global.detalhes[_d].spr;
    var lg = global.detalhes[_d].liga;
    var t = (room == rm_criador) ? 0 : global.tempo_jogo;      // no criador as animações ficam paradas
    var f = _inf.fase;
    var w = sprite_get_width(spr), h = sprite_get_height(spr);
    switch (lg)
    {
        case "corrente":
        case "jaula":
            // solta (sem corrente em cima): fica parada
            if (_inf.ancora_y >= _y) { draw_sprite_ext(spr, _q, _x, _y + (_inf.sobre_plat ? 1 : 0), 1, 1, 0, c_white, _al); return; }   // em cima da plataforma de fundo: desce 1 px e encosta nela
            // pêndulo: cada linha de pixels anda para o lado conforme a distância até onde está presa
            var ang = sin(t * 1.7 + f) * 0.045 + sin(t * 2.9 + f * 1.7) * 0.02;
            for (var r = 0; r < h; r++)
            {
                var dx = round(ang * (_y + r - _inf.ancora_y + 1));
                draw_sprite_part_ext(spr, _q, 0, r, w, 1, _x + dx, _y + r, 1, 1, c_white, _al);
            }
            return;
        case "pano":
            // ondula: a ponta de baixo mexe mais
            for (var r = 0; r < h; r++)
            {
                var dx = round(sin(t * 2.4 + r * 0.45 + f) * 1.6 * r / h);
                draw_sprite_part_ext(spr, 0, 0, r, w, 1, _x + dx, _y + r, 1, 1, c_white, _al);
            }
            return;
        case "tocha":
        case "vela":
            draw_sprite_ext(spr, floor(t * 9 + f * 3) % 4, _x, _y, 1, 1, 0, c_white, _al);
            var forte = 0.24 + 0.06 * sin(t * 13 + f) + 0.04 * sin(t * 7.3 + f * 2);
            if (lg == "tocha") desenha_luz(_x + 8, _y + 5, 1.1, make_colour_rgb(255, 150, 60), forte * _al);
            else desenha_luz(_x + 8, _y + 6, 0.6, make_colour_rgb(255, 170, 80), forte * 0.8 * _al);
            return;
        case "ventilador":
            draw_sprite_ext(spr, floor(t * 10 + f) % 3, _x, _y, 1, 1, 0, c_white, _al);   // 3 quadros
            return;
        case "cascata":
            desenha_cascata(spr, _x, _y, _inf, _al);
            return;
        case "alarme":
            // giroflex: a luz gira (esquerda, meio, direita, de costas) e o brilho vermelho acompanha
            var qa = floor(t * 6 + f) % 4;
            draw_sprite_ext(spr, qa, _x, _y, 1, 1, 0, c_white, _al);
            var forcas = [0.35, 0.6, 0.35, 0.08], desvios = [-3, 0, 3, 0];
            var ia = forcas[qa], oxa = desvios[qa];
            desenha_luz(_x + 8 + oxa, _y + 6, 1.4, make_colour_rgb(255, 40, 30), ia * 0.55 * _al);
            desenha_luz(_x + 8 + oxa * 3, _y + 8, 2.6, make_colour_rgb(255, 30, 20), ia * 0.16 * _al);
            return;
        case "goteira":
            // só a gota (sem buraco): cresce no teto, solta, cai até o chão e respinga
            if (room != rm_criador && !global.config.particulas) return;
            var ph = (t + f * 0.77) mod 2.6;
            if (room == rm_criador) ph = 1.4;                  // no editor: a gota pendurada, para ver onde está
            if (ph < 1.5) desenha_rect_alfa(_x + 7, _y + 1, (ph < 0.8) ? 1 : 2, 1 + floor(ph / 0.5), 0xaad2ff, _al * clamp(ph / 0.4, 0.3, 1));
            else
            {
                var tf = ph - 1.5, y0 = _y + 4, alt = max(1, _inf.chao - y0 - 2);
                var caiu = 240 * tf * tf;
                if (caiu < alt) desenha_rect_alfa(_x + 7, y0 + caiu, 1, 2, 0xaad2ff, _al);
                else
                {
                    var ts = tf - sqrt(alt / 240);
                    if (ts < 0.2)
                    {
                        var k = round(1 + ts * 14), sobe = round(sin(ts / 0.2 * pi) * 2);
                        desenha_rect_alfa(_x + 7 - k, _inf.chao - 2 - sobe, 1, 1, 0xaad2ff, _al);
                        desenha_rect_alfa(_x + 8 + k, _inf.chao - 2 - sobe, 1, 1, 0xaad2ff, _al);
                        desenha_rect_alfa(_x + 7, _inf.chao - 1, 2, 1, 0x5a96e6, _al * (1 - ts / 0.2));
                    }
                }
            }
            return;
        case "vapor":
            // só a fumacinha (sem o cano rachado), em rajadas
            if (room != rm_criador && !global.config.particulas) return;
            var rajada = (room == rm_criador) ? 1 : clamp(sin(t * 0.8 + f) * 2 + 1, 0, 1);
            for (var k = 0; k < 4; k++)
            {
                var pk = ((t + f + k * 0.4) mod 1.6) / 1.6;
                var tam = 1 + floor(pk * 3);
                var px = _x + 8 + round(sin(pk * 6 + k) * 1.5 + pk * 3) - floor(tam / 2);
                var py = _y + 9 - round(pk * 14) - tam;
                desenha_rect_alfa(px, py, tam, tam, 0xd3d3d3, (1 - pk) * 0.5 * rajada * _al);
            }
            return;
        case "olhos":
            // atrás da grade: de vez em quando aparecem dois olhos, piscam, olham para os lados e somem
            var po = (t + f * 3.1) mod 8;
            var qo = 0;
            if (po >= 2 && po < 5.5)
            {
                qo = 1;
                if ((po >= 2.9 && po < 3.05) || (po >= 4.6 && po < 4.75)) qo = 2;
                else if (po >= 3.4 && po < 4) qo = (sorteio_det(f) < 0.5) ? 3 : 4;
                else if (po >= 4 && po < 4.4) qo = (sorteio_det(f) < 0.5) ? 4 : 3;
            }
            draw_sprite_ext(spr, qo, _x, _y, 1, 1, 0, c_white, _al);
            return;
        case "buraco":
            draw_sprite_ext(spr, 0, _x, _y, 1, 1, 0, c_white, _al);
            return;
        case "aranha":
            // desce pelo fio, fica balançando um pouco e sobe de volta
            var pa = (t + f * 1.9) mod 9;
            var maxd = clamp(_inf.chao - _y - 6, 4, 48);
            var dd = 0, anda = false;
            if (pa >= 2 && pa < 4.5) { dd = maxd * (0.5 - 0.5 * cos((pa - 2) / 2.5 * pi)); anda = true; }
            else if (pa >= 4.5 && pa < 6) dd = maxd + round(sin((pa - 4.5) * 6) * 1);
            else if (pa >= 6 && pa < 8) { dd = maxd * (0.5 + 0.5 * cos((pa - 6) / 2 * pi)); anda = true; }
            dd = round(dd);
            // aranhinha bem no fundo (igual às baratas): corpo de 2 px da cor dos detalhes, num fio fininho
            var ax = _x + 7, ay = _y + 1 + dd;
            if (dd > 0) desenha_rect_alfa(_x + 8, _y, 1, dd + 1, 0x131313, 0.7 * _al);
            desenha_rect_alfa(ax, ay, 2, 2, 0x131313, _al);
            // perninhas: um pixel de cada lado, mexendo enquanto ela anda (às vezes parada também)
            var pe_ = anda ? floor(t * 8) % 2 : ((sorteio_det(floor(t * 2) + f) < 0.15) ? 1 : 0);
            desenha_rect_alfa(ax - 1, ay + pe_, 1, 1, 0x131313, _al);
            desenha_rect_alfa(ax + 2, ay + 1 - pe_, 1, 1, 0x131313, _al);
            return;
        case "barata":
            // baratinhas bem no fundo: 6 pontinhos de 2 px da cor dos detalhes, andando e parando pelo chão
            for (var nb = 0; nb < 6; nb++)
            {
                // sempre em cima do chão: se a célula não tem chão logo embaixo, elas andam no chão de baixo, só na largura da célula
                var no_chao = (_inf.chao == _y + TL);
                var bx0 = no_chao ? _inf.esq + 1 : _x + 1, bx1 = no_chao ? _inf.dir - 3 : _x + 13;
                var pb = pos_no_trecho(bx0, bx1, 9 + (nb % 3) * 3 + nb, 1.6 + nb * 0.35, t, f * 2.3 + nb * 4.1);
                var by = _inf.chao - 1;
                desenha_rect_alfa(round(pb[0]), by, 2, 1, 0x131313, _al);
                // andando, as perninhas piscam um pixel na frente
                if (pb[2] && floor(t * 10 + nb) % 2 == 0) desenha_rect_alfa(round(pb[0]) + ((pb[1] > 0) ? 2 : -1), by, 1, 1, 0x131313, _al);
            }
            return;
        case "peixe":
            // nada de um lado para o outro no trecho de água da linha (fora da água, só aparece no editor)
            if (!_inf.na_agua && room != rm_criador) return;
            var e0 = _inf.na_agua ? _inf.agua_esq : _x, e1 = _inf.na_agua ? _inf.agua_dir - 16 : _x;
            anda_no_trecho(spr, _x, _y + round(sin(t * 1.8 + f) * 1.2), e0, e1, 16, 3.8, t, f, _al, 7, 3);
            return;
    }
    draw_sprite_ext(spr, _q, _x, _y, 1, 1, 0, c_white, _al);
}

// bicho que anda por um trecho (_x0.._x1 = x do sprite): vai até um ponto sorteado, para e escolhe outro.
// Nunca some; o sprite olha para a direita e vira quando anda para a esquerda.
// _anim: quadros por segundo andando; _anim_parado: quadros por segundo parado (0 = fica no quadro 0)
function anda_no_trecho(_spr, _x, _y, _x0, _x1, _vel, _seg, _t, _f, _al, _anim, _anim_parado)
{
    if (_x1 < _x0) _x1 = _x0;
    var tt = _t + _f * 1.3;
    var k = floor(tt / _seg), ts = tt - k * _seg;
    var pa = _x0 + (_x1 - _x0) * sorteio_det(k + _f * 7.1);
    var pb = _x0 + (_x1 - _x0) * sorteio_det(k + 1 + _f * 7.1);
    var dist = abs(pb - pa), dur = min(_seg - 0.4, dist / _vel);
    var anda = (dist > 1 && ts < dur);
    var bx = round(anda ? lerp(pa, pb, ts / dur) : pb);
    var vai = (pb >= pa) ? 1 : -1;
    var q = anda ? floor(_t * _anim) % 2 : ((_anim_parado > 0) ? floor(_t * _anim_parado) % 2 : 0);
    draw_sprite_ext(_spr, q, (vai > 0) ? bx : bx + 16, _y, vai, 1, 0, c_white, _al);
}

// posição de um bichinho que anda num trecho (vai até um ponto sorteado, para, escolhe outro): [x, sentido, andando]
function pos_no_trecho(_x0, _x1, _vel, _seg, _t, _f)
{
    if (_x1 < _x0) _x1 = _x0;
    var tt = _t + _f * 1.3;
    var k = floor(tt / _seg), ts = tt - k * _seg;
    var pa = _x0 + (_x1 - _x0) * sorteio_det(k + _f * 7.1);
    var pb = _x0 + (_x1 - _x0) * sorteio_det(k + 1 + _f * 7.1);
    var dist = abs(pb - pa), dur = min(_seg - 0.4, dist / _vel);
    var anda = (dist > 1 && ts < dur);
    return [anda ? lerp(pa, pb, ts / dur) : pb, (pb >= pa) ? 1 : -1, anda];
}

function indice_peca(_k)
{
    for (var i = 0; i < array_length(global.pecas); i++)
    {
        if (global.pecas[i].k == _k) return i;
    }
    return -1;
}

// ventoinha: variantes 0-2 sopram (direita, cima, esquerda); 3-6 puxam (direita, cima, esquerda, baixo);
// 7 sopra para baixo (ficou por último para não mudar o número das variantes das fases já salvas)
function variante_ventoinha(_v)
{
    if (_v < 3) return [_v, 0];
    if (_v == 7) return [3, 0];
    return [_v - 3, 1];
}

// variáveis da instância (as mesmas Variable Definitions que se mudam na room) para cada variante
function props_peca(_i, _v)
{
    switch (global.pecas[_i].k)
    {
        case "duto": return {numero: _v + 1};
        case "espinho": return {direcao: _v};
        case "cabo": return {apagada: _v};
        case "slime": return {lado: _v};
        case "placa": return {cor: _v, segundos: 5};
        case "serra": return {eixo: _v};
        case "flecha": return {direcao: _v, atraso: 0};
        case "rolante": return {direcao: _v * 2, atraso: 0};
        case "fogo": return {direcao: _v, atraso: 0};
        case "portao": return {cor: _v};
        case "botao": return {cor: _v % 4, comeca_ativo: (_v >= 4) ? 1 : 0};
        case "ventoinha":
            var vt = variante_ventoinha(_v);
            return {direcao: vt[0], puxa: vt[1]};
        case "laser": return {direcao: _v, fase_pulso: -1};
    }
    return {};
}

function nome_variante(_i, _v)
{
    switch (global.pecas[_i].k)
    {
        case "espinho": return ["no chão (aponta p/ cima)", "no teto (aponta p/ baixo)", "na parede da direita (aponta p/ esquerda)", "na parede da esquerda (aponta p/ direita)"][_v];
        case "cabo": return (_v == 1) ? "começa apagada" : "acesa";
        case "slime": return ["no chão", "no teto", "na parede da esquerda", "na parede da direita"][_v];
        case "placa": return tr(global.cores_nomes[_v]);
        case "serra": return ["vai e volta na horizontal", "vai e volta na vertical"][_v];
        case "flecha": case "fogo": return ["para a direita", "para baixo", "para a esquerda", "para cima"][_v];
        case "rolante": return ["para a direita", "para a esquerda"][_v];
        case "duto": return trf("nº {0} (liga com o nº {1})", _v + 1, 2 - _v);
        case "portao": return tr(global.cores_nomes[_v]);
        case "botao": return tr(global.cores_nomes[_v % 4]) + ((_v >= 4) ? tr(", começa ativo") : "");
        case "ventoinha":
            var vt = variante_ventoinha(_v);
            return trf(vt[1] ? "puxa {0}" : "sopra {0}", tr(global.dir_nomes[vt[0]]));
        case "laser": return trf("para {0}", tr(global.dir_nomes[_v]));
    }
    return "";
}

// sprite e quadro que o editor mostra. Os spr_ed_* têm a origem deslocada: ficam certos com a peça no canto da célula.
function sprite_peca(_i, _v)
{
    switch (global.pecas[_i].k)
    {
        case "rato": return spr_ed_rato;
        case "chave": return spr_ed_chave;
        case "porta": return spr_ed_porta;
        case "pedra": return spr_pedra;
        case "cano": return spr_cano;
        case "plataforma": return spr_plataforma;
        case "espinho": return spr_espinho;
        case "poca": return spr_poca;
        case "duto": return spr_duto;
        case "portao": return [spr_portao_0, spr_portao_1, spr_portao_2, spr_portao_3][_v];
        case "botao": return [spr_botao_0, spr_botao_1, spr_botao_2, spr_botao_3][_v % 4];
        case "caixa": return spr_caixa;
        case "slime": return spr_slime;
        case "serra": return spr_serra;
        case "fantasma": return spr_fantasma;
        case "fogueira": return spr_fogueira;
        case "bloco_luz": case "bloco_sombra": return spr_pixel;
        case "placa": case "flecha": case "rolante": case "fogo": return spr_ejetor;
        case "braseiro": return spr_alavanca;
        case "cabo": return spr_tocha;
        case "barril": return spr_ed_barril;
        case "queijo": return spr_ed_queijo;
        case "guarda": return spr_esq_parado_g;
        case "guarda_lanterna": return spr_esq_parado_l;
        case "eletricista": return spr_esq_parado_f;
    }
    return spr_pixel;
}

function quadro_peca(_i, _v)
{
    switch (global.pecas[_i].k)
    {
        case "cabo": return (_v == 1) ? 4 : 0;   // 0-3 acesa (fogo), 4 apagada
        case "ventoinha":
            var vtq = variante_ventoinha(_v);
            return ((vtq[0] == 2 || vtq[0] == 3) ? 4 : 0);        // parada no criador
        case "botao": return (_v >= 4) ? 1 : 0;
        case "pedra": return 4;
        case "plataforma": return 8;
    }
    return 0;
}

// desenha a peça como o jogo desenha, com o canto da célula em (_x, _y)
function desenha_peca(_i, _v, _x, _y, _esc, _alfa)
{
    if (global.pecas[_i].k == "espinho") { desenha_espinho(_x, _y, _v, _esc, _alfa); return; }
    if (global.pecas[_i].k == "poca")
    {
        // água como no jogo (um tile com superfície)
        desenha_rect_alfa(_x, _y + 3 * _esc, TL * _esc, (TL - 3) * _esc, AGUA_COR, AGUA_ALFA * _alfa);
        desenha_rect_alfa(_x, _y + 3 * _esc, TL * _esc, max(1, _esc), 0xbfe4ff, 0.9 * _alfa);
        return;
    }
    var kp = global.pecas[_i].k;
    // esqueletos: a origem do sprite é o pé (centro embaixo); a tocha tem origem 2 px abaixo do topo
    if (kp == "guarda" || kp == "guarda_lanterna" || kp == "eletricista")
    {
        draw_sprite_ext(sprite_peca(_i, _v), 0, _x + 8 * _esc, _y + TL * _esc, _esc, _esc, 0, c_white, _alfa);
        return;
    }
    if (kp == "bloco_luz" || kp == "bloco_sombra")
    {
        var _cb = (kp == "bloco_luz") ? [0xc8a04a, 0xffeb57] : [0x363636, 0x8a6ad0];
        draw_sprite_ext(spr_pixel, 0, _x, _y, TL * _esc, TL * _esc, 0, cor_rgb(_cb[0]), _alfa);
        draw_sprite_ext(spr_pixel, 0, _x + 5 * _esc, _y + 5 * _esc, 6 * _esc, 6 * _esc, 0, cor_rgb(_cb[1]), _alfa);
        return;
    }
    if (kp == "fantasma") { draw_sprite_ext(spr_fantasma, 0, _x + 8 * _esc, _y + 8 * _esc, _esc, _esc, 0, c_white, _alfa * 0.8); return; }
    if (kp == "serra") { draw_sprite_ext(spr_serra, 0, _x + 8 * _esc, _y + 8 * _esc, _esc, _esc, 0, c_white, _alfa); return; }
    if (kp == "flecha" || kp == "rolante" || kp == "fogo")
    {
        var _q = (kp == "flecha") ? 0 : ((kp == "rolante") ? 1 : 2);
        var _d = (kp == "rolante") ? _v * 2 : _v;
        draw_sprite_ext(spr_ejetor, _q, _x + 8 * _esc, _y + 8 * _esc, _esc, _esc, dir_angulo(_d), c_white, _alfa);
        return;
    }
    if (kp == "placa")
    {
        var _c = cor_rgb([0xe5484d, 0x3b82f6, 0x22c55e, 0xeab308][_v]);
        draw_sprite_ext(spr_pixel, 0, _x + 1 * _esc, _y + 14 * _esc, 14 * _esc, 2 * _esc, 0, cor_rgb(0x424c6e), _alfa);
        draw_sprite_ext(spr_pixel, 0, _x + 2 * _esc, _y + 12 * _esc, 12 * _esc, 2 * _esc, 0, _c, _alfa);
        draw_sprite_ext(spr_pixel, 0, _x + 2 * _esc, _y + 8 * _esc, 12 * _esc, 1 * _esc, 0, _c, _alfa * 0.6);
        return;
    }
    if (kp == "slime")
    {
        // a base do slime encosta no bloco do lado escolhido (0 chão, 1 teto, 2 parede esq., 3 parede dir.)
        var _sx = [8, 8, 0, TL][_v], _sy = [TL, 0, 8, 8][_v], _ang = [0, 180, -90, 90][_v];
        draw_sprite_ext(spr_slime, 0, _x + _sx * _esc, _y + _sy * _esc, _esc, _esc, _ang, c_white, _alfa);
        return;
    }
    if (kp == "cabo") { draw_sprite_ext(spr_tocha, (_v == 1) ? 4 : 0, _x, _y + 2 * _esc, _esc, _esc, 0, c_white, _alfa); return; }
    draw_sprite_ext(sprite_peca(_i, _v), quadro_peca(_i, _v), _x, _y, _esc, _esc, 0, c_white, _alfa);
}

// a célula do editor tem a peça _k? (para emendar canos e plataformas)
function editor_tem(_i, _j, _k)
{
    if (_i < 0 || _j < 0 || _i >= CRIADOR_COL || _j >= CRIADOR_LIN) return false;
    var c = global.ed.grade[_j][_i];
    if (c < 0) return false;
    return global.pecas[floor(c / 8)].k == _k;
}

// o editor emenda o visual da pedra pelos vizinhos (fora da grade conta como pedra)
function editor_pedra(_i, _j)
{
    if (_i < 0 || _j < 0 || _i >= CRIADOR_COL || _j >= CRIADOR_LIN) return true;
    var c = global.ed.grade[_j][_i];
    if (c < 0) return false;
    var k = global.pecas[floor(c / 8)].k;
    return k == "pedra";
}

#endregion


#region grade

function grade_vazia()
{
    var g = [];
    for (var j = 0; j < CRIADOR_LIN; j++)
    {
        var fileira = [];
        for (var i = 0; i < CRIADOR_COL; i++) array_push(fileira, -1);
        array_push(g, fileira);
    }
    return g;
}

// fase nova: já vem com pedra em volta (dá para apagar)
function grade_nova()
{
    var g = grade_vazia();
    var pedra = indice_peca("pedra") * 8;
    for (var j = 0; j < CRIADOR_LIN; j++)
    {
        for (var i = 0; i < CRIADOR_COL; i++)
        {
            if (i == 0 || j == 0 || i == CRIADOR_COL - 1 || j == CRIADOR_LIN - 1) g[j][i] = pedra;
        }
    }
    return g;
}

function copia_grade(_g)
{
    var c = [];
    for (var j = 0; j < CRIADOR_LIN; j++)
    {
        var fileira = [];
        for (var i = 0; i < CRIADOR_COL; i++) array_push(fileira, _g[j][i]);
        array_push(c, fileira);
    }
    return c;
}

// ----- grades da fase (uma tela só) -----
// as 6 posições do formato antigo; só a primeira (a tela da fase) existe
function grades_da_fase(_f)
{
    if (variable_struct_exists(_f, "grades") && is_array(_f.grades)) return [_f.grades[0], -1, -1, -1, -1, -1];
    return [_f.grade, -1, -1, -1, -1, -1];
}

function copia_grades(_gs)
{
    var c = [];
    for (var k = 0; k < 6; k++) array_push(c, is_array(_gs[k]) ? copia_grade(_gs[k]) : -1);
    return c;
}

// aceita uma grade só ou as 6 posições do formato antigo (só a primeira conta)
function como_grades(_g)
{
    if (array_length(_g) == 6) return [_g[0], -1, -1, -1, -1, -1];
    return [_g, -1, -1, -1, -1, -1];
}

// ----- detalhes do plano de fundo -----
// fase.decos[0..5]: uma grade por face com -1 (nada) ou o índice do detalhe em global.detalhes,
// guardado na célula do canto de cima à esquerda (detalhes de 2 tiles ocupam as células à direita/embaixo).
// Fases antigas não têm decos: ganham grades vazias.
function decos_da_fase(_f)
{
    var gs = grades_da_fase(_f);
    var ds = (variable_struct_exists(_f, "decos") && is_array(_f.decos)) ? _f.decos : [-1, -1, -1, -1, -1, -1];
    var r = [];
    for (var k = 0; k < 6; k++)
    {
        if (!is_array(gs[k])) array_push(r, -1);
        else array_push(r, is_array(ds[k]) ? ds[k] : grade_vazia());
    }
    return r;
}

// tamanho do detalhe em células [largura, altura]
function tamanho_detalhe(_d)
{
    var spr = global.detalhes[_d].spr;
    return [ceil(sprite_get_width(spr) / TL), ceil(sprite_get_height(spr) / TL)];
}

function tem_decos(_ds)
{
    for (var k = 0; k < 6; k++)
    {
        if (!is_array(_ds[k])) continue;
        for (var j = 0; j < CRIADOR_LIN; j++) for (var i = 0; i < CRIADOR_COL; i++) if (_ds[k][j][i] >= 0) return true;
    }
    return false;
}

function conta_pecas(_g)
{
    var gs = como_grades(_g);
    var n = [];
    for (var k = 0; k < array_length(global.pecas); k++) array_push(n, 0);
    for (var f = 0; f < 6; f++)
    {
        var g = gs[f];
        if (!is_array(g)) continue;
        for (var j = 0; j < CRIADOR_LIN; j++)
        {
            for (var i = 0; i < CRIADOR_COL; i++)
            {
                if (g[j][i] >= 0) n[floor(g[j][i] / 8)]++;
            }
        }
    }
    return n;
}

// "" se a fase tem o mínimo para ser jogada; senão o que está faltando
function problemas_fase(_g)
{
    var n = conta_pecas(_g);
    if (n[indice_peca("rato")] == 0) return "Falta o RATO (início)";
    if (n[indice_peca("chave")] == 0) return "Falta a CHAVE";
    if (n[indice_peca("porta")] == 0) return "Falta a PORTA";
    // os dutos andam em par (nº 1 e nº 2) e na MESMA face: um sozinho não leva a lugar nenhum
    var gs = como_grades(_g);
    var d1 = -1, d2 = -1, ip = indice_peca("duto");
    for (var f = 0; f < 6; f++)
    {
        var g = gs[f];
        if (!is_array(g)) continue;
        for (var j = 0; j < CRIADOR_LIN; j++)
        {
            for (var i = 0; i < CRIADOR_COL; i++)
            {
                if (g[j][i] == ip * 8) d1 = f;
                if (g[j][i] == ip * 8 + 1) d2 = f;
            }
        }
    }
    if (d1 >= 0 && d2 < 0) return "Falta o duto nº 2 (par do nº 1)";
    if (d2 >= 0 && d1 < 0) return "Falta o duto nº 1 (par do nº 2)";
    if (d1 >= 0 && d1 != d2) return "Os dois dutos têm que ficar na mesma face";
    return "";
}

#endregion


#region código de compartilhar

function b64_char(_n)
{
    return string_char_at(ALFA_B64, _n + 1);
}

function b64_valor(_c)
{
    if (_c == "") return -1;
    return string_pos(_c, ALFA_B64) - 1;
}

// só letras maiúsculas, números e espaço, até 16 caracteres
function limpa_nome(_s)
{
    _s = string_upper(_s);
    var r = "";
    for (var k = 1; k <= string_length(_s); k++)
    {
        var c = string_char_at(_s, k);
        if (string_pos(c, NOME_CHARS) > 0 && string_length(r) < 16) r += c;
    }
    return r;
}

// soma de verificação de 4 caracteres
function soma_codigo(_s, _n = 4)
{
    var h = 7919;
    for (var k = 1; k <= string_length(_s); k++) h = (h * 131 + ord(string_char_at(_s, k)) + k) % 16777213;
    h = (h * 977 + 40503) % 16777213;
    var r = "";
    for (var k = 0; k < _n; k++)
    {
        r += b64_char(h % 64);
        h = floor(h / 64);
    }
    return r;
}

// ---- formato "R4": o código inteiro é uma fila de bits (6 bits viram 1 caractere), bem menor que os antigos RL2/RL3 ----
// bits: tamanho do nome (5) + nome (6 cada) + n peças diferentes (8) + n códigos de peça (9 cada) + trechos até cobrir as 220 células.
// Cada trecho = símbolo (0 vazio, 1..n peça da lista, n+1 "igual à célula de cima") + quantas células seguidas (código gama: curto para números pequenos).
function bits_de(_v, _n)
{
    var r = "";
    for (var k = _n - 1; k >= 0; k--) r += (floor(_v / power(2, k)) % 2 == 1) ? "1" : "0";
    return r;
}

// leitor de bits: {s: texto de 0 e 1, p: posição}; devolve -1 se faltar bit
function le_bits(_r, _n)
{
    if (_r.p + _n - 1 > string_length(_r.s)) return -1;
    var v = 0;
    for (var k = 0; k < _n; k++)
    {
        v = v * 2 + ((string_char_at(_r.s, _r.p) == "1") ? 1 : 0);
        _r.p++;
    }
    return v;
}

function bits_gama(_v)
{
    var nb = 0;
    while (power(2, nb + 1) <= _v) nb++;
    var z = "";
    for (var k = 0; k < nb; k++) z += "0";
    return z + bits_de(_v, nb + 1);
}

function le_gama(_r)
{
    var z = 0;
    var b = le_bits(_r, 1);
    while (b == 0 && z < 9) { z++; b = le_bits(_r, 1); }
    if (b != 1) return -1;
    var resto = (z > 0) ? le_bits(_r, z) : 0;
    if (resto < 0) return -1;
    return power(2, z) + resto;
}

function bits_largura(_n)
{
    var w = 1;
    while (power(2, w) < _n) w++;
    return w;
}

// bits de uma grade (lista de peças usadas + trechos repetidos)
function bits_grade(_g)
{
    var total = CRIADOR_COL * CRIADOR_LIN;
    var plano = [];
    var lista = [];
    for (var q = 0; q < total; q++)
    {
        var c = _g[floor(q / CRIADOR_COL)][q % CRIADOR_COL];
        array_push(plano, c);
        if (c >= 0 && array_get_index(lista, c) < 0) array_push(lista, c);
    }
    var n = array_length(lista);
    var bits = bits_de(n, 8);
    for (var k = 0; k < n; k++) bits += bits_de(lista[k], 9);
    var w = bits_largura(n + 2);
    var q = 0;
    while (q < total)
    {
        var mesmo = 1;
        while (q + mesmo < total && plano[q + mesmo] == plano[q]) mesmo++;
        var cima = 0;
        if (q >= CRIADOR_COL)
        {
            while (q + cima < total && plano[q + cima] == plano[q + cima - CRIADOR_COL]) cima++;
        }
        if (cima > mesmo) { bits += bits_de(n + 1, w) + bits_gama(cima); q += cima; }
        else
        {
            bits += bits_de((plano[q] < 0) ? 0 : array_get_index(lista, plano[q]) + 1, w) + bits_gama(mesmo);
            q += mesmo;
        }
    }
    return bits;
}

// lê uma grade (o contrário de bits_grade); undefined se o código estiver errado.
// _cru: grade de detalhes (os valores são índices de global.detalhes, não códigos de peça)
function le_grade(_r, _cru = false)
{
    var n = le_bits(_r, 8);
    if (n < 0) return undefined;
    var lista = [];
    for (var k = 0; k < n; k++)
    {
        var c = le_bits(_r, 9);
        if (c < 0) return undefined;
        array_push(lista, c);
    }
    var w = bits_largura(n + 2);
    var g = grade_vazia();
    var total = CRIADOR_COL * CRIADOR_LIN;
    var plano = array_create(total, -1);
    var pos = 0;
    while (pos < total)
    {
        var sim = le_bits(_r, w);
        var rep = le_gama(_r);
        if (sim < 0 || rep < 0 || sim > n + 1 || pos + rep > total) return undefined;
        for (var k = 0; k < rep; k++)
        {
            if (sim == n + 1)
            {
                if (pos < CRIADOR_COL) return undefined;
                plano[pos] = plano[pos - CRIADOR_COL];
            }
            else plano[pos] = (sim == 0) ? -1 : lista[sim - 1];
            pos++;
        }
    }
    for (var q = 0; q < total; q++)
    {
        if (plano[q] < 0) continue;
        if (_cru)
        {
            if (plano[q] >= array_length(global.detalhes)) return undefined;
            g[floor(q / CRIADOR_COL)][q % CRIADOR_COL] = plano[q];
        }
        else if (!poe_peca_codigo(g, q, plano[q])) return undefined;
    }
    return g;
}

// "R4" = fase de uma face só (FRENTE); "R5" = fase-cubo: depois do nome vêm 6 bits com as faces que
// existem e a grade de cada uma, na ordem F D T E S I. "R6" = igual ao R5 e, no fim, a grade de detalhes
// de cada face (só usado quando a fase tem detalhes, assim os códigos das fases sem detalhes não mudam).
function codifica_fase(_f)
{
    var gs = grades_da_fase(_f);
    var ds = decos_da_fase(_f);
    var com_decos = tem_decos(ds);
    var uma = !com_decos;
    for (var k = 1; k < 6; k++) if (is_array(gs[k])) uma = false;
    var nome = limpa_nome(_f.nome);
    var bits = bits_de(string_length(nome), 5);
    for (var k = 1; k <= string_length(nome); k++) bits += bits_de(string_pos(string_char_at(nome, k), NOME_CHARS) - 1, 6);
    if (uma) bits += bits_grade(gs[0]);
    else
    {
        var mascara = 0;
        for (var k = 0; k < 6; k++) if (is_array(gs[k])) mascara += power(2, k);
        bits += bits_de(mascara, 6);
        for (var k = 0; k < 6; k++) if (is_array(gs[k])) bits += bits_grade(gs[k]);
        if (com_decos) for (var k = 0; k < 6; k++) if (is_array(gs[k])) bits += bits_grade(ds[k]);
    }
    while (string_length(bits) % 6 != 0) bits += "0";
    var s = uma ? "R4" : (com_decos ? "R6" : "R5");
    for (var k = 0; k < string_length(bits); k += 6)
    {
        var grupo = {s: string_copy(bits, k + 1, 6), p: 1};
        s += b64_char(le_bits(grupo, 6));
    }
    return s + soma_codigo(s, 3);
}

// lê um código "R4" (uma face) ou "R5" (várias faces), texto já limpo; devolve a fase ou undefined
function decodifica_r4(_t)
{
    var total_ch = string_length(_t);
    if (total_ch < 8) return undefined;
    var corpo = string_copy(_t, 1, total_ch - 3);
    if (soma_codigo(corpo, 3) != string_copy(_t, total_ch - 2, 3)) return undefined;
    var cubo = (string_copy(_t, 1, 2) == "R5" || string_copy(_t, 1, 2) == "R6");
    var com_decos = (string_copy(_t, 1, 2) == "R6");
    var bits = "";
    for (var k = 3; k <= string_length(corpo); k++) bits += bits_de(b64_valor(string_char_at(corpo, k)), 6);
    var r = {s: bits, p: 1};
    var tam = le_bits(r, 5);
    if (tam < 0 || tam > 16) return undefined;
    var nome = "";
    for (var k = 0; k < tam; k++)
    {
        var v = le_bits(r, 6);
        if (v < 0 || v >= string_length(NOME_CHARS)) return undefined;
        nome += string_char_at(NOME_CHARS, v + 1);
    }
    var gs = [-1, -1, -1, -1, -1, -1];
    if (!cubo)
    {
        gs[0] = le_grade(r);
        if (gs[0] == undefined) return undefined;
    }
    else
    {
        var mascara = le_bits(r, 6);
        if (mascara < 0 || (mascara & 1) == 0) return undefined;       // a FRENTE sempre existe
        for (var k = 0; k < 6; k++)
        {
            if ((mascara & power(2, k)) == 0) continue;
            gs[k] = le_grade(r);
            if (gs[k] == undefined) return undefined;
        }
    }
    var ds = [-1, -1, -1, -1, -1, -1];
    for (var k = 0; k < 6; k++)
    {
        if (!is_array(gs[k])) continue;
        if (com_decos)
        {
            ds[k] = le_grade(r, true);
            if (ds[k] == undefined) return undefined;
        }
        else ds[k] = grade_vazia();
    }
    // fases antigas de cubo: fica só a FRENTE (a tela da fase)
    for (var k = 1; k < 6; k++) { gs[k] = -1; ds[k] = -1; }
    if (problemas_fase(gs) != "") return undefined;
    return {nome: nome, grade: gs[0], grades: gs, decos: ds, validada: true, slot: -1};
}

// formato antigo "RL3": "RL3" + tamanho do nome + nome + n + n códigos de peça (2 caracteres) + trechos (peça, repetições) + soma. Só lê (não escreve mais).
// põe a peça de código _c na célula _pos da grade _g (mesmas regras para o formato novo e o antigo); false = código inválido
function poe_peca_codigo(_g, _pos, _c)
{
    var idx = floor(_c / 8);
    if (idx >= array_length(global.pecas) || _c % 8 >= global.pecas[idx].nvar) return false;
    if (global.pecas[idx].k == "piso")
    {
        // códigos antigos: o piso virou bloco de cor (mesma regra: sólido quando o botão da cor está ativo), mesma cor
        _c = (_c % 8 < 2) ? indice_peca("portao") * 8 + (_c % 8) : -1;
        idx = (_c < 0) ? idx : floor(_c / 8);
    }
    if (_c >= 0 && !global.pecas[idx].oculta) _g[floor(_pos / CRIADOR_COL)][_pos % CRIADOR_COL] = _c;   // peça removida some da fase
    return true;
}

// devolve a fase (já marcada como validada) ou undefined se o texto estiver errado/alterado. Aceita "RL3" e o antigo "RL2".
function decodifica_fase(_texto)
{
    var t = "";
    for (var k = 1; k <= string_length(_texto); k++)
    {
        var ch = string_char_at(_texto, k);
        if (b64_valor(ch) >= 0) t += ch;          // ignora espaços e quebras de linha
    }
    var total = string_length(t);
    if (string_copy(t, 1, 2) == "R4" || string_copy(t, 1, 2) == "R5" || string_copy(t, 1, 2) == "R6") return decodifica_r4(t);
    var versao = string_copy(t, 1, 3);
    if (total < 12 || (versao != "RL2" && versao != "RL3")) return undefined;
    var corpo = string_copy(t, 1, total - 4);
    if (soma_codigo(corpo) != string_copy(t, total - 3, 4)) return undefined;

    var p = 4;
    var tam = b64_valor(string_char_at(t, p));
    p++;
    if (tam < 0 || tam > 16) return undefined;
    var nome = "";
    for (var k = 0; k < tam; k++)
    {
        var v = b64_valor(string_char_at(t, p));
        p++;
        if (v < 0 || v >= string_length(NOME_CHARS)) return undefined;
        nome += string_char_at(NOME_CHARS, v + 1);
    }

    var g = grade_vazia();
    var pos = 0;
    var fim = string_length(corpo);
    if (versao == "RL2")
    {
        while (p + 3 <= fim)
        {
            var vazias = b64_valor(string_char_at(t, p)) * 64 + b64_valor(string_char_at(t, p + 1));
            var c = b64_valor(string_char_at(t, p + 2)) * 64 + b64_valor(string_char_at(t, p + 3));
            p += 4;
            pos += vazias;
            if (pos >= CRIADOR_COL * CRIADOR_LIN) return undefined;
            if (!poe_peca_codigo(g, pos, c)) return undefined;
            pos++;
        }
        if (p != fim + 1) return undefined;
    }
    else
    {
        var n = b64_valor(string_char_at(t, p));
        p++;
        var lista = [];
        for (var k = 0; k < n; k++)
        {
            if (p + 1 > fim) return undefined;
            array_push(lista, b64_valor(string_char_at(t, p)) * 64 + b64_valor(string_char_at(t, p + 1)));
            p += 2;
        }
        while (p + 1 <= fim)
        {
            var qual = b64_valor(string_char_at(t, p));
            var rep = b64_valor(string_char_at(t, p + 1)) + 1;
            p += 2;
            if (qual < 0 || qual > n || pos + rep > CRIADOR_COL * CRIADOR_LIN) return undefined;
            for (var r = 0; r < rep; r++)
            {
                if (qual > 0 && !poe_peca_codigo(g, pos, lista[qual - 1])) return undefined;
                pos++;
            }
        }
        if (p != fim + 1) return undefined;
    }
    if (problemas_fase(g) != "") return undefined;
    return {nome: nome, grade: g, grades: [g, -1, -1, -1, -1, -1], validada: true, slot: -1};
}

#endregion


#region fases salvas (ratlock.ini)

function carrega_custom()
{
    global.custom_salvas = [];
    ini_open("ratlock.ini");
    var n = ini_read_real("custom", "n", 0);
    for (var i = 0; i < n; i++)
    {
        var f = decodifica_fase(ini_read_string("custom", "c" + string(i), ""));
        if (f != undefined)
        {
            f.slot = array_length(global.custom_salvas);
            array_push(global.custom_salvas, f);
        }
    }
    ini_close();
}

function grava_custom()
{
    ini_open("ratlock.ini");
    ini_write_real("custom", "n", array_length(global.custom_salvas));
    for (var i = 0; i < array_length(global.custom_salvas); i++)
    {
        ini_write_string("custom", "c" + string(i), codifica_fase(global.custom_salvas[i]));
    }
    ini_close();
}

#endregion


#region jogar a fase criada

// cria as instâncias da fase em rm_custom (chamado no Room Start, antes de monta_fase).
// A rm_custom tem o tamanho de uma tela (352x192): a grade vai direto para ela.
function constroi_fase_custom()
{
    var f = global.custom_atual;
    var gs = grades_da_fase(f);
    var ds = decos_da_fase(f);
    var queijos = 0;
    for (var k = 0; k < 1; k++)
    {
        var g = gs[k];
        if (!is_array(g)) continue;
        var ox = 0, oy = 0;
        for (var j = 0; j < CRIADOR_LIN; j++)
        {
            for (var i = 0; i < CRIADOR_COL; i++)
            {
                var c = g[j][i];
                if (c < 0) continue;
                var idx = floor(c / 8);
                instance_create_layer(ox + i * TL, oy + j * TL, "Instances", global.pecas[idx].obj, props_peca(idx, c % 8));
                if (global.pecas[idx].k == "queijo") queijos++;
            }
        }
        // detalhes do plano de fundo: só enfeite (obj_detalhe não entra na grade de colisão)
        for (var j = 0; j < CRIADOR_LIN; j++)
        {
            for (var i = 0; i < CRIADOR_COL; i++)
            {
                var d = ds[k][j][i];
                if (d < 0) continue;
                if (global.detalhes[d].liga == "tijolo" && !bloco_liso_grade(g, i, j)) continue;     // a pedra embaixo deixou de ser lisa
                if (det_removido(d)) continue;
                instance_create_layer(ox + i * TL, oy + j * TL, "Instances", obj_detalhe, {
                    sprite_index: global.detalhes[d].spr, image_index: quadro_detalhe(ds[k], i, j, g),
                    det: d, inf: info_detalhe(ds[k], g, i, j, ox, oy, k * 1.3)
                });
            }
        }
    }
    return {nome: f.nome, tempo_par: 0, objetivo3: "chave", tem_queijo: queijos};
}

#endregion


// bueiro soltando água: a coluna d'água sai da grade, cai até o chão (ou até a superfície da água) e espuma.
// Na fase de verdade ela também mexe a superfície do lago onde cai, solta bolhas e respinga no chão.
function desenha_cascata(_spr, _x, _y, _inf, _al)
{
    var t = (room == rm_criador) ? 0 : global.tempo_jogo;
    var jogando = (room != rm_criador && global.estado == "play");
    draw_sprite_ext(_spr, 0, _x, _y, 1, 1, 0, c_white, _al);
    var x0 = _x + 4, larg = 8;
    var meio = x0 + larg / 2;
    var y0 = _y + 9;
    // caindo na água: vai até a superfície de verdade (que sobe e desce com as ondas) e entra 2 px nela,
    // para emendar com a água (a água é desenhada por cima, translúcida)
    var y1 = _inf.chao;
    if (_inf.agua && jogando) y1 = agua_altura(meio, _inf.chao) + 2;
    y1 = max(y0 + 2, y1);
    var alt = y1 - y0;
    // coluna: azul translúcido com borda clara à esquerda e escura à direita
    desenha_rect_alfa(x0, y0, larg, alt, 0x3d74e0, 0.8 * _al);
    desenha_rect_alfa(x0, y0, 1, alt, 0x9fd0ff, 0.8 * _al);
    desenha_rect_alfa(x0 + larg - 1, y0, 1, alt, 0x2449a8, 0.8 * _al);
    // fios claros descendo (dão a impressão de correnteza)
    for (var k = 0; k < 4; k++)
    {
        var cx = x0 + 1 + (k * 5 + 2) % (larg - 2);
        var comp = 6 + (k * 7) % 9;
        var desce = t * (110 + k * 17) + k * 37;
        var yy = y0 + (desce - floor(desce / (alt + comp)) * (alt + comp)) - comp;
        var ya = max(y0, yy), yb = min(y1, yy + comp);
        if (yb > ya) desenha_rect_alfa(cx, ya, 1, yb - ya, 0xdff2ff, 0.55 * _al);
    }
    // saída na grade: um pouco de espuma onde a água sai
    desenha_rect_alfa(x0 - 1, y0, larg + 2, 2, 0xdff2ff, 0.5 * _al);
    // espuma no pé da queda, em pixel: pontinhos brancos borbulhando numa faixa baixa e larga
    var ys = y1 - 2;
    for (var k = 0; k < 12; k++)
    {
        var ex = x0 - 4 + k * 1.4 + sin(t * 7 + k * 2.3) * 1.2;
        var pulo = floor(abs(sin(t * 9 + k * 1.7)) * 3);
        var branco = ((k + floor(t * 10)) % 3 != 0);
        desenha_rect_alfa(floor(ex), ys - pulo, 2, 1, branco ? 0xffffff : 0xbfe4ff, 0.85 * _al);
    }
    desenha_rect_alfa(x0 - 3, ys + 1, larg + 6, 1, 0xdff2ff, 0.6 * _al);
    // efeitos de verdade só jogando (no criador é só o desenho)
    if (!jogando) return;
    if (_inf.agua)
    {
        // mexe a superfície para cima e para baixo sem parar (sem afundar o lago)
        agua_perturba(meio + (random(1) - 0.5) * 8, _inf.chao, (random(2) - 1) * 900 * DT);
        if (random(1) < DT * 6) bolha_agua(meio + (random(1) - 0.5) * 8, y1 + 6 + random(8));
        if (random(1) < DT * 10)
            array_push(global.particulas, {x: meio + (random(1) - 0.5) * 8, y: y1 - 2, vx: (random(1) - 0.5) * 70, vy: -(30 + random(50)),
                l: 0.4, l0: 0.5, g: 320, t: 1, k: "a", c: (random(1) < 0.5) ? 0xdff2ff : 0x7ec0ff});
    }
    else if (random(1) < DT * 14)
    {
        array_push(global.particulas, {x: meio + (random(1) - 0.5) * 6, y: y1 - 1, vx: (random(1) - 0.5) * 90, vy: -(40 + random(60)),
            l: 0.45, l0: 0.5, g: 360, t: 1, k: "a", c: (random(1) < 0.5) ? 0xdff2ff : 0x7ec0ff});
    }
}
