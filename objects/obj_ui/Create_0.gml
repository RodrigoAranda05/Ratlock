// ===== obj_ui: menus, HUD e efeitos de tela =====
// Persistente, criado pelo obj_game. Lê o teclado dos menus, desenha o HUD, as partículas, as zonas de vento
// e as telas (título, mundos, seleção de fase, sala concluída, fim). O estado vem de global.estado.

if (instance_number(obj_ui) > 1) { instance_destroy(); exit; }
persistent = true;
window_set_cursor(cr_none);         // o jogo desenha a própria setinha (desenha_cursor_mouse)
depth = -10000;

#region menus e cheats

// As listas rolam: só aparecem LINHAS_FASE linhas de fases e LINHAS_MUNDO linhas de mundos por vez,
// e a rolagem acompanha o cursor. Funciona com qualquer quantidade de fases/mundos.


titulo = function(_s, _y, _c, _z)
{
    desenha_texto(_s, VW / 2, _y, _c, "center", _z);
}

objetivos = function(_L)
{
    var t3 = "";
    if (_L.objetivo3 == "cabo") t3 = "Sem roer cabos";
    else if (_L.objetivo3 == "chave") t3 = "Sem soltar a chave";
    else t3 = trf("Em até {0}s", round(_L.tempo_par * 0.65));
    return ["Sem morrer", trf("Em até {0}s", _L.tempo_par), t3];
}

// opções da tela inicial: EXTRAS só aparece depois de zerar o jogo (ou com os cheats ligados)
menu_itens = function()
{
    if (todas_fases_completas() || global.cheat) return ["JOGAR", "EXTRAS", "OPÇÕES", "CRÉDITOS", "SAIR"];
    return ["JOGAR", "OPÇÕES", "CRÉDITOS", "SAIR"];
}

// "foto" de todos os cursores dos menus: se mudou depois da tecla, toca o som de mover
cursores_menu = function()
{
    return string(global.sair_op) + "|" + string(global.sair_confirma) + "|" + string(global.menu_cursor) + "|" + string(global.fase_cursor) + "|"
        + string(global.cfg_cursor) + "|" + string(global.des_cursor) + "|" + string(global.ext_cursor);
}

// toca os sons do menu em volta da lógica de tecla_menu_base
tecla_menu = function(_k)
{
    var tela = global.estado;
    var antes = cursores_menu();
    var bloq = (tela == "select" && global.fase_cursor > fases_liberadas());
    tecla_menu_base(_k);
    if (tela != "title" && tela != "select" && tela != "stats" && tela != "config" && tela != "desafio" && tela != "rank" && tela != "controles" && tela != "extras") return;
    if (_k == "ok") { if (bloq) toca_som("snd_pouso", 0.6, 0.7); else toca_som("snd_menu_ok"); }
    else if (_k == "esc") toca_som("snd_menu_volta");
    else if (_k != "r" && antes != cursores_menu()) toca_som("snd_menu_move");
}

tecla_menu_base = function(_k)
{
    var tela = global.estado;
    // --- pausa durante a fase ---
    if (tela == "play" && global.pausa)
    {
        if (_k == "r") { global.pausa = false; global.fase_nova = true; vai_para(-1, "play"); return; }
        if (global.pausa_sair_confirma)
        {
            if (_k == "left" || _k == "right" || _k == "up" || _k == "down") global.sair_op = 1 - global.sair_op;
            else if (_k == "ok") { if (global.sair_op == 0) { grava_save(); game_end(); } else global.pausa_sair_confirma = false; }
            else if (_k == "esc") global.pausa_sair_confirma = false;
            return;
        }
        if (_k == "up") global.pausa_cursor = (global.pausa_cursor + 4) % 5;
        else if (_k == "down") global.pausa_cursor = (global.pausa_cursor + 1) % 5;
        else if (_k == "esc") global.pausa = false;
        else if (_k == "ok")
        {
            if (global.pausa_cursor == 0) global.pausa = false;
            else if (global.pausa_cursor == 1) { global.pausa = false; global.fase_nova = true; vai_para(-1, "play"); }
            else if (global.pausa_cursor == 2) { global.cfg_cursor = 0; global.pausa = false; global.estado = "config"; global.volta_para_pausa = true; }
            else if (global.pausa_cursor == 3) { global.pausa = false; grava_save(); vai_para(rm_menu, "title"); }
            else { global.pausa_sair_confirma = true; global.sair_op = 1; }
        }
        return;
    }
    if (tela == "play")
    {
        if (_k == "r") { global.fase_nova = true; vai_para(-1, "play"); }
        else if (_k == "esc")
        {
            // testando uma fase criada: Esc volta direto para o editor (sem passar pelo menu de pausa)
            if (global.modo == "teste") { sai_custom(); return; }
            // jogando uma fase custom: Esc volta direto para a lista de fases
            if (global.modo == "custom") { sai_custom(); return; }
            global.pausa = true;
            global.pausa_cursor = 0;
            global.pausa_sair_confirma = false;
        }
        return;
    }
    if (tela == "title" && global.sair_confirma)
    {
        if (_k == "left" || _k == "right" || _k == "up" || _k == "down") global.sair_op = 1 - global.sair_op;
        else if (_k == "ok") { if (global.sair_op == 0) { grava_save(); game_end(); } else global.sair_confirma = false; }
        else if (_k == "esc") global.sair_confirma = false;
        return;
    }
    if (tela == "title")
    {
        if (_k == "esc") { global.sair_confirma = true; global.sair_op = 1; }
        var nit = array_length(menu_itens());
        if (_k == "up") global.menu_cursor = (global.menu_cursor + nit - 1) % nit;
        else if (_k == "down") global.menu_cursor = (global.menu_cursor + 1) % nit;
        else if (_k == "ok")
        {
            var op = menu_itens()[clamp(global.menu_cursor, 0, nit - 1)];
            // JOGAR: direto na escolha de fase (não tem mais a tela de mundos), na primeira fase ainda sem estrela
            if (op == "JOGAR") { global.fase_cursor = fase_inicial_escolha(); global.sel_rol = -99999; global.estado = "select"; }
            // EXTRAS: tela com o modo desafio e o criador de fases
            // (só aparece no menu depois de zerar o jogo, ou com os cheats ligados)
            else if (op == "EXTRAS") { global.ext_cursor = 0; global.estado = "extras"; }
            // (a tela de estatísticas saiu do menu)
            else if (op == "OPÇÕES") { global.cfg_cursor = 0; global.estado = "config"; }
            else if (op == "CRÉDITOS") { global.estado = "creditos"; }
            else { global.sair_confirma = true; global.sair_op = 1; }
        }
    }
    else if (tela == "creditos")
    {
        if (_k == "esc" || _k == "ok") global.estado = "title";
        return;
    }
    else if (tela == "extras")
    {
        if (_k == "left" || _k == "right" || _k == "up" || _k == "down") global.ext_cursor = 1 - global.ext_cursor;
        else if (_k == "esc") { global.menu_cursor = 1; global.estado = "title"; }      // (EXTRAS é o 2º do menu)
        else if (_k == "ok")
        {
            if (global.ext_cursor == 0) { global.des_cursor = 0; global.estado = "desafio"; }
            else { global.modo = "normal"; vai_para(rm_criador, "lista_custom", true); }
        }
        return;
    }
    else if (tela == "config")
    {
        var c = global.cfg_cursor;
        if (_k == "up" || _k == "down")
        {
            global.cfg_cursor = (c + ((_k == "up") ? 11 : 1)) % 12;
            global.cfg_confirma = false;
        }
        else if ((_k == "left" || _k == "right") && c < 2)
        {
            var d = (_k == "left") ? -0.1 : 0.1;
            if (c == 0) global.config.musica = clamp(round((global.config.musica + d) * 10) / 10, 0, 1);
            else
            {
                global.config.sons = clamp(round((global.config.sons + d) * 10) / 10, 0, 1);
                toca_som("snd_estrela", 0.8);       // amostra do volume novo
            }
            grava_config();
        }
        else if ((_k == "left" || _k == "right" || _k == "ok") && c == 2)
        {
            global.config.tela = !global.config.tela;
            window_set_fullscreen(global.config.tela);
            if (!global.config.tela) aplica_resolucao();
            grava_config();
        }
        else if ((_k == "left" || _k == "right" || _k == "ok") && c == 3)
        {
            var nr = array_length(global.resolucoes);
            global.config.res = (global.config.res + ((_k == "left") ? nr - 1 : 1)) % nr;
            aplica_resolucao();
            grava_config();
        }
        else if ((_k == "left" || _k == "right" || _k == "ok") && c == 4)
        {
            global.config.flash = !global.config.flash;
            grava_config();
        }
        else if ((_k == "left" || _k == "right" || _k == "ok") && c == 5)
        {
            global.config.particulas = !global.config.particulas;
            grava_config();
        }
        else if ((_k == "left" || _k == "right" || _k == "ok") && c == 6)
        {
            global.config.fps = !global.config.fps;
            grava_config();
        }
        else if ((_k == "left" || _k == "right" || _k == "ok") && c == 7)
        {
            // língua: troca na hora (refaz a fonte) e guarda
            var ls = linguas_lista();
            var nl = array_length(ls);
            var li = (lingua_indice(global.lingua) + ((_k == "left") ? nl - 1 : 1)) % nl;
            global.config.lingua = ls[li].c;
            lingua_aplica(global.config.lingua);
            grava_config();
        }
        else if (_k == "ok" && c == 8)
        {
            // nome do jogador: começa a digitar (o le_teclado cuida das teclas enquanto isso)
            global.cfg_nome_edit = true;
            global.cfg_nome_antes = global.config.nome;
            keyboard_string = global.config.nome;
        }
        else if (_k == "ok" && c == 9) { global.estado = "controles"; }
        else if (_k == "ok" && c == 10)
        {
            if (global.cfg_confirma) { apaga_progresso(); global.cfg_confirma = false; mostra_aviso("Progresso apagado", 2.5); }
            else global.cfg_confirma = true;
        }
        else if ((_k == "ok" && c == 11) || _k == "esc") { grava_config(); global.cfg_confirma = false; if (global.volta_para_pausa) { global.volta_para_pausa = false; global.estado = "play"; global.pausa = true; } else global.estado = "title"; }
    }
    else if (tela == "desafio")
    {
        if (_k == "up") global.des_cursor = (global.des_cursor + 2) % 3;
        else if (_k == "down") global.des_cursor = (global.des_cursor + 1) % 3;
        else if (_k == "esc") { global.ext_cursor = 0; global.estado = "extras"; }
        else if (_k == "ok")
        {
            if (global.des_cursor == 0) inicia_fase(0, "challenge");
            else if (global.des_cursor == 1)
            {
                // (sem trava: a tela EXTRAS já só aparece depois de zerar)
                global.rank_pos = -1; global.estado = "rank";
            }
            else { global.ext_cursor = 0; global.estado = "extras"; }
        }
    }
    else if (tela == "rank")
    {
        if (_k == "ok" || _k == "esc") global.estado = "desafio";
    }
    else if (tela == "stats")
    {
        if (_k == "ok" || _k == "esc") global.estado = "title";
    }
    else if (tela == "controles")
    {
        if (_k == "ok" || _k == "esc") global.estado = "config";
    }
    else if (tela == "select")
    {
        // escolha de fase em cartões (estilo Alien Escape): todas as fases numa fileira só
        var nl = array_length(global.fases);
        if (_k == "left" || _k == "up") global.fase_cursor = max(0, global.fase_cursor - 1);
        else if (_k == "right" || _k == "down") global.fase_cursor = min(nl - 1, global.fase_cursor + 1);
        else if (_k == "ok")
        {
            if (global.fase_cursor <= fases_liberadas()) inicia_fase(global.fase_cursor, "normal");
        }
        else if (_k == "esc") global.estado = "title";
    }

    else if (tela == "clear")
    {
        if (global.tempo_tela > 0.5)
        {
            if (_k == "ok") proxima_fase();
            else if (_k == "r") { global.fase_nova = true; vai_para(-1, "play"); }
            else if (_k == "esc")
            {
                if (global.modo == "teste" || global.modo == "custom") { sai_custom(); return; }
                global.fase_cursor = max(0, global.fase_atual);
                global.sel_rol = -99999;
                vai_para(rm_menu, "select");
            }
        }
    }
    else if (tela == "win")
    {
        if (global.tempo_tela > 0.8 && (_k == "ok" || _k == "esc")) global.estado = "title";
    }
}

cheat_alterna = function()
{
    global.cheat = !global.cheat;
    global.trapaceou = true;            // se o teste de uma fase criada passar por aqui, ela não valida
    if (!global.cheat) global.invencivel = false;
    mostra_aviso(global.cheat ? "Cheats ligados (progresso não é salvo)" : "Cheats desligados", 2.5);
}

cheat_faz = function(_a)
{
    if (!global.cheat) return;
    var p = global.jogador;
    if (_a == "inv")
    {
        global.invencivel = !global.invencivel;
        mostra_aviso(global.invencivel ? "Invencível ligado" : "Invencível desligado", 2);
        return;
    }
    if (_a == "key")
    {
        if (global.estado == "play" && !global.tem_chave && instance_exists(global.chave) && !p.morto)
        {
            global.chave.estado = "carried";
            global.tem_chave = true;
            global.chave.tempo_livre = 0;
            mostra_aviso("Chave na boca (cheat)", 2);
        }
        return;
    }
    if (_a == "win")
    {
        if (global.estado == "play" && !p.morto) fase_concluida();
        return;
    }
    var jogando = (global.estado == "play" || global.estado == "clear");
    var base = 0;
    if (jogando) base = global.fase_atual;
    else if (global.estado == "select") base = global.fase_cursor;
    var d = (_a == "next") ? 1 : -1;
    var alvo = base;
    if (jogando) alvo = max(0, min(array_length(global.fases) - 1, base + d));
    inicia_fase(alvo, "normal");
}

tec_rep_dir = "";        // seta segurada nos menus (repetição)
tec_rep_t = 0;
tec_rep_n = 0;
le_teclado = function()
{
    if (global.estado == "lista_custom" || global.estado == "editor") return;     // o obj_criador cuida dessas telas
    // digitando o nome do jogador (CONFIGURAÇÕES): as letras vão para o nome; Enter confirma, Esc desfaz
    if (global.estado == "config" && global.cfg_nome_edit)
    {
        if (string_length(keyboard_string) > 16) keyboard_string = string_copy(keyboard_string, 1, 16);
        global.config.nome = keyboard_string;
        if (keyboard_check_pressed(vk_enter) || pad_apertou(gp_face1))
        {
            global.config.nome = nome_jogador();
            global.cfg_nome_edit = false;
            grava_config();
            toca_som("snd_menu_ok");
        }
        else if (keyboard_check_pressed(vk_escape) || pad_apertou(gp_face2))
        {
            global.config.nome = global.cfg_nome_antes;
            global.cfg_nome_edit = false;
            toca_som("snd_menu_volta");
        }
        return;
    }
    // fase-cubo: Tab abre o cubo inteiro; aberto, ele usa o teclado todo
    if (global.estado == "play" && !global.pausa && room != rm_menu && cubo_ativo() && instance_exists(obj_player) && !transicao_saindo())
    {
        if (cubo_le_inspecao()) return;
    }
    if (keyboard_check_pressed(vk_f1)) cheat_alterna();
    if (global.cheat)
    {
        if (keyboard_check_pressed(ord("N"))) { cheat_faz("next"); return; }
        if (keyboard_check_pressed(ord("B"))) { cheat_faz("prev"); return; }
        if (keyboard_check_pressed(ord("I"))) { cheat_faz("inv"); return; }
        if (keyboard_check_pressed(ord("Y"))) { cheat_faz("key"); return; }
        if (keyboard_check_pressed(ord("U"))) { cheat_faz("win"); return; }
    }
    // segurando a seta (ou WASD): repete depois de 0.32 s e vai acelerando (escolha de fase, listas, volume...)
    var _kd = "";
    if (keyboard_check(vk_left) || keyboard_check(ord("A"))) _kd = "left";
    else if (keyboard_check(vk_right) || keyboard_check(ord("D"))) _kd = "right";
    else if (keyboard_check(vk_up) || keyboard_check(ord("W"))) _kd = "up";
    else if (keyboard_check(vk_down) || keyboard_check(ord("S"))) _kd = "down";
    if (_kd != "" && _kd == tec_rep_dir)
    {
        tec_rep_t -= delta_time / 1000000;
        if (tec_rep_t <= 0) { tecla_menu(_kd); tec_rep_n++; tec_rep_t = (tec_rep_n > 5) ? 0.09 : 0.13; }
    }
    else { tec_rep_dir = _kd; tec_rep_t = 0.32; tec_rep_n = 0; }
    if (keyboard_check_pressed(vk_up) || keyboard_check_pressed(ord("W"))) tecla_menu("up");
    if (keyboard_check_pressed(vk_down) || keyboard_check_pressed(ord("S"))) tecla_menu("down");
    if (keyboard_check_pressed(vk_left) || keyboard_check_pressed(ord("A"))) tecla_menu("left");
    if (keyboard_check_pressed(vk_right) || keyboard_check_pressed(ord("D"))) tecla_menu("right");
    if (keyboard_check_pressed(vk_enter) || keyboard_check_pressed(vk_space) || keyboard_check_pressed(ord("E"))) tecla_menu("ok");
    if (keyboard_check_pressed(vk_escape)) tecla_menu("esc");
    if (keyboard_check_pressed(ord("R"))) tecla_menu("r");
    // controle: no jogo só o Start/Options pausa; nos menus, direcional/analógico, A/✕ confirma, B/○ volta, Y/△ repete
    if (global.pad >= 0)
    {
        var _jogando = (global.estado == "play" && !global.pausa && room != rm_menu);
        if (!_jogando)
        {
            if (global.pad_menu != "") tecla_menu(global.pad_menu);
            if (pad_apertou(gp_face1)) tecla_menu("ok");
            if (pad_apertou(gp_face2)) tecla_menu("esc");
            if (pad_apertou(gp_face4)) tecla_menu("r");
        }
        if (pad_apertou(gp_start)) tecla_menu("esc");
    }
}

prev_ult = -1;
prev_ini = 0;

desenha_menus = function()
{
    var tela = global.estado;
    var agora = global.tempo_jogo;
    if (tela == "title")
    {
        var tt = agora;
        // tela inicial no estilo do Moonleap: céu estrelado no meio da moldura de silhuetas,
        // logo no centro e as opções embaixo, centralizadas (a escolhida em dourado)
        desenha_fundo_coroa();
        // (na passagem da abertura para o menu quem desenha o logo é a abertura, subindo do meio da tela)
        if (!global.carregando) desenha_logo_jogo(VW / 2, 6 + sin(tt * 1.5) * 1.5, 84, 1);
        var cur = global.menu_cursor;
        var itens = menu_itens();
        if (cur >= array_length(itens)) { cur = 0; global.menu_cursor = 0; }
        // opções: a escolhida fica clara, entre barrinhas [ ] que deslizam até ela com um quique;
        // as outras ficam num lilás apagado (o mesmo estilo de todas as telas de menu)
        var passo_m = 13, y0_m = 100;
        var an = desenha_barrinhas("title", VW / 2, y0_m + cur * passo_m, max(largura_texto(itens[cur], 12) / 2 + 22, 44));
        for (var k = 0; k < array_length(itens); k++)
        {
            var sel = (k == cur);
            var yk = y0_m + k * passo_m - (sel ? sel_pulo(an) : 0);
            desenha_texto(itens[k], VW / 2, yk, sel ? mistura_hex(COR_NSEL, COR_SEL, clamp(an.t * 2, 0, 1)) : COR_NSEL, "center", 12);
        }
        desenha_dicas(260, [["Esc", "sair"]]);
        // versão do jogo no canto de baixo à esquerda (as dicas ficam à direita)
        desenha_texto("V" + JOGO_VERSAO, 8, VH - 10, 0x5e5870, "left", 8);
        if (global.sair_confirma) desenha_popup_sair();
    }
    else if (tela == "stats")
    {
        desenha_stats();
    }
    else if (tela == "creditos")
    {
        desenha_creditos();
    }
    else if (tela == "config")
    {
        desenha_fundo_menu_tela(0.84);
        var cf = global.config;
        var rr = global.resolucoes[cf.res];
        var liga = function(_b) { return _b ? "ligado" : "desligado"; };
        var cor_on = function(_b) { return _b ? 0x4ade80 : 0x5e5870; };
        var nome_txt = global.cfg_nome_edit ? cf.nome + ((floor(current_time / 400) % 2 == 0) ? "_" : " ") : nome_jogador();
        var c = global.cfg_cursor;
        desenha_cabecalho("opções");
        // três grupos (som, tela, jogo) e embaixo as ações; a ordem é a mesma do cursor (0 a 11)
        cfg_grupo("som", 54);
        cfg_linha(66, "música", cf.musica, c == 0, "vol");
        cfg_linha(79, "efeitos sonoros", cf.sons, c == 1, "vol");
        cfg_grupo("tela", 95);
        cfg_linha(107, "tela cheia", liga(cf.tela), c == 2, "lista", cor_on(cf.tela));
        cfg_linha(120, "resolução da janela", string(rr[0]) + " x " + string(rr[1]), c == 3, "lista", 0xb9b2cc, cf.tela);
        cfg_linha(133, "flashes de tela", liga(cf.flash), c == 4, "lista", cor_on(cf.flash));
        cfg_linha(146, "partículas", liga(cf.particulas), c == 5, "lista", cor_on(cf.particulas));
        cfg_linha(159, "mostrar fps", liga(cf.fps), c == 6, "lista", cor_on(cf.fps));
        cfg_grupo("jogo", 175);
        cfg_linha(187, "língua", linguas_lista()[lingua_indice(global.lingua)].n, c == 7, "fonte");
        cfg_linha(200, "nome do jogador", nome_txt, c == 8, "lista", global.cfg_nome_edit ? COR_SEL : 0xb9b2cc);
        cfg_linha(213, "controles", "", c == 9, "botao");
        desenha_rect_alfa(CFG_X0, 223, CFG_X1 - CFG_X0, 1, 0xffffff, 0.08);
        cfg_linha(233, global.cfg_confirma ? "apagar mesmo? (enter)" : "apagar progresso", "", c == 10, "botao");
        cfg_linha(246, "voltar", "", c == 11, "botao");
        if (global.cfg_nome_edit) desenha_dicas(256, [["Digite", "o nome"], ["Enter", "confirmar"], ["Esc", "cancelar"]]);
        else desenha_dicas(256, [["Setas", "escolher e ajustar"], ["Enter", "alternar"], ["Esc", "voltar"]]);
    }
    else if (tela == "controles")
    {
        // tabela: o que faz à esquerda, a tecla (ou o botão do controle em uso) à direita, em grupos
        desenha_fundo_menu_tela(0.86);
        var pad = usando_controle();
        var sub = pad ? ((global.entrada == "ps") ? "controle PlayStation" : "controle Xbox") : "teclado";
        desenha_cabecalho("controles", tr(sub) + "  ·  " + tr("muda sozinho para o que você estiver usando"));
        // k: tecla   p: botão do controle   t: texto
        var linhas = [
            ["#movimento"],
            ["andar", ["k:A", "k:D", "t:ou", "k:Setas"], ["p:l", "t:ou", "p:dpad"]],
            ["pular", ["k:Espaço", "t:ou", "k:W"], ["p:a"]],
            ["subir e descer o cano", ["k:W", "k:S"], ["p:l", "t:cima / baixo"]],
            ["descer da plataforma", ["k:S", "t:+", "k:Espaço"], ["t:baixo", "t:+", "p:a"]],
            ["#ações"],
            ["agarrar o cano", ["k:E"], ["p:x"]],
            ["roer o cabo (segure)", ["k:Q"], ["p:b"]],
            ["soltar a chave", ["k:G"], ["p:y"]],
            ["#jogo"],
            ["ver o cubo inteiro", ["k:Tab"], ["p:select"]],
            ["pausa", ["k:Esc"], ["p:start"]],
            ["reiniciar a fase", ["k:R"], ["t:pela pausa"]]
        ];
        var yy = 72;
        for (var k = 0; k < array_length(linhas); k++)
        {
            var lin_c = linhas[k];
            if (string_char_at(lin_c[0], 1) == "#")
            {
                // título do grupo: dourado, com uma linha fininha até o fim da tabela
                var nome_g = string_delete(lin_c[0], 1, 1);
                desenha_texto(nome_g, 96, yy + 2, COR_GRUPO, "left", 9);
                desenha_rect_alfa(100 + largura_texto(nome_g, 9), yy + 2, 384 - 100 - largura_texto(nome_g, 9), 1, COR_GRUPO, 0.3);
                yy += 13;
                continue;
            }
            desenha_texto(lin_c[0], 232, yy, COR_NSEL, "right", 10);
            var toks = pad ? lin_c[2] : lin_c[1];
            var xx = 248;
            for (var q = 0; q < array_length(toks); q++)
            {
                var tipo = string_char_at(toks[q], 1), val = string_delete(toks[q], 1, 2);
                if (tipo == "k")
                {
                    var wk = largura_texto(val, 8) + 10;
                    desenha_painel(xx, yy - 6, wk, 12, 0.9, 0x5a4f6e);
                    desenha_texto(val, xx + wk / 2, yy + 0.5, COR_SEL, "center", 8);
                    xx += wk + 4;
                }
                else if (tipo == "p") xx += desenha_botao_pad(xx, yy, val) + 4;
                else
                {
                    desenha_texto(val, xx, yy + 0.5, 0x5e5870, "left", 8);
                    xx += largura_texto(val, 8) + 5;
                }
            }
            yy += 14;
        }
        desenha_dicas(256, [["Enter", "voltar"], ["Esc", "voltar"]]);
    }
    else if (tela == "extras")
    {
        desenha_extras();
    }
    else if (tela == "desafio")
    {
        desenha_fundo_menu_tela(0.84);
        desenha_cabecalho("modo desafio");
        // como funciona e o seu recorde (só leitura), depois as opções
        desenha_texto("Zere todas as fases em sequência", VW / 2, 64, COR_NSEL, "center", 9);
        desenha_texto("O tempo não para e cada morte conta.", VW / 2, 76, COR_NSEL, "center", 9);
        var melhor = (global.save.desafio_tempo >= 0) ? formata_tempo(global.save.desafio_tempo) + "  (" + string(global.save.desafio_mortes) + " " + tr("mortes") + ")" : "ainda sem recorde";
        var info = [
            item_lista("Seu melhor", melhor, COR_SEL),
            item_lista("ranking", string(array_length(global.rank)) + " / " + string(RANK_MAX), COR_SEL)
        ];
        desenha_itens_centro(info, -1, 98, 15, 10);
        desenha_rect_alfa(VW / 2 - 80, 123, 160, 1, COR_SEL, 0.2);
        var acoes = [item_lista("iniciar desafio"), item_lista("ranking"), item_lista("voltar")];
        desenha_itens_centro(acoes, global.des_cursor, 142, 22);
        desenha_dicas(256, [["Setas", "escolher"], ["Enter", "confirmar"], ["Esc", "voltar"]]);
    }
    else if (tela == "rank")
    {
        // uma linha por jogador (a melhor corrida dele): posição, nome, tempo e mortes
        desenha_fundo_menu_tela(0.84);
        var itens = [];
        for (var k = 0; k < RANK_MAX; k++)
        {
            if (k < array_length(global.rank))
            {
                var r = global.rank[k];
                var it = item_lista(string(k + 1) + ". " + r.nome, formata_tempo(r.tempo) + "  ·  " + string(r.mortes) + " " + tr("mortes"), (k == 0) ? 0xffd84a : 0xf3efe6);
                array_push(itens, it);
            }
            else array_push(itens, item_lista(string(k + 1) + ". ---", "", 0, true));
        }
        var meu = global.rank_pos;
        if (meu < 0) for (var k = 0; k < array_length(global.rank); k++) if (global.rank[k].nome == nome_jogador()) meu = k;
        desenha_lista_centro("ranking", "modo desafio  ·  uma corrida por jogador (fica a melhor)", itens, meu, 74, 17);
        desenha_dicas(256, [["Enter", "voltar"], ["Esc", "voltar"]]);
    }
    else if (tela == "select") desenha_escolha_fases();

    // fase concluída no modo normal: tela no estilo Alien Escape (scr_desenho.desenha_tela_vitoria)
    // (fases do jogador no teste e jogadas da lista usam a mesma tela, sem estrelas)
    else if (tela == "clear" && (global.modo == "normal" || global.modo == "teste" || global.modo == "custom")) desenha_tela_vitoria();
    else if (tela == "clear")
    {
        var L = global.info_fase;
        desenha_rect_alfa(0, 0, VW, VH, 0x08060b, 0.72);
        desenha_cartao(70, 26, 340, 232, false, false);
        desenha_titulo_secao("SALA CONCLUÍDA!", 50, 24);
        titulo(L.nome, 80, COR_NSEL, 11);
        if (global.modo == "teste" || global.modo == "custom")
        {
            if (global.modo == "teste")
            {
                var valida = (global.ed != undefined && global.ed.validada);
                var sem_queijo = (global.queijo_fase == 0);
                titulo(valida ? "FASE VALIDADA!" : (sem_queijo ? "Fase NÃO validada (faltou o queijo)" : "Fase NÃO validada (cheats usados)"), 124, valida ? 0x9ed99a : 0xd98c8c, 16);
                titulo(valida ? "Agora você pode salvar e compartilhar esta fase." : (sem_queijo ? "Pegue o queijo e chegue à porta para validar." : "Zere a fase sem cheats para poder salvar."), 148, COR_NSEL, 11);
            }
            else titulo("Fase do jogador", 130, COR_NSEL, 14);
            titulo(trf("Tempo: {0}s  ·  Mortes na sala: {1}", string_format(global.tempo_fase, 1, 1), global.mortes_fase), 190, COR_NSEL, 10);
            if (global.tempo_tela > 0.5) desenha_dicas(242, [["Enter", (global.modo == "teste") ? "voltar ao editor" : "voltar à lista"], ["R", "repetir"]]);
        }
        else if (global.modo == "normal")
        {
            var metas = objetivos(L);
            for (var k = 0; k < 3; k++)
            {
                desenha_painel(128, 107 + k * 26, 224, 22, global.estrelas_fase[k] ? 0.85 : 0.5, global.estrelas_fase[k] ? 0x6a5f80 : 0x2a2433);
                desenha_estrela(142, 118 + k * 26, global.estrelas_fase[k]);
                desenha_texto(metas[k], 160, 118 + k * 26, global.estrelas_fase[k] ? COR_SEL : 0x5e5870, "left", 11);
            }
            if (global.queijo_fase >= 0)
            {
                desenha_painel(128, 183, 224, 22, (global.queijo_fase == 1) ? 0.85 : 0.5, (global.queijo_fase == 1) ? 0x6a5f80 : 0x2a2433);
                desenha_icone_queijo(142, 194, global.queijo_fase == 1);
                desenha_texto((global.queijo_fase == 1) ? "Queijo coletado!" : "Queijo não coletado", 160, 194, (global.queijo_fase == 1) ? COR_SEL : 0x5e5870, "left", 11);
            }
            titulo(trf("Tempo: {0}s  ·  Mortes na sala: {1}", string_format(global.tempo_fase, 1, 1), global.mortes_fase), 216, COR_NSEL, 10);
            if (global.cheat) titulo("Cheats ligados: progresso não é salvo", 229, COR_SEL, 9);
            if (global.tempo_tela > 0.5)
            {
                var fim = (global.fase_atual + 1 >= array_length(global.fases) || global.fase_atual == global.fase_final);
                desenha_dicas(242, [["Enter", fim ? "continuar" : "próxima"], ["R", "repetir"], ["Esc", "salas"]]);
            }
        }
        else titulo(trf("Total: {0}  ·  Mortes: {1}", formata_tempo(global.tempo_total), global.mortes), 130, COR_SEL, 14);
    }
    else if (tela == "win")
    {
        desenha_fundo_tela(2);
        desenha_cartao(60, 28, 360, 216, false, false);
        desenha_titulo_secao("VOCÊ ESCAPOU!", 62, 28);
        if (global.modo == "challenge")
        {
            titulo(trf("Tempo total: {0}", formata_tempo(global.tempo_total)), 112, COR_SEL, 16);
            titulo(trf("Mortes: {0}", global.mortes), 138, COR_SEL, 14);
            if (global.rank_pos >= 0) titulo(trf("Ranking: #{0}", global.rank_pos + 1), 192, COR_SEL, 12);
            if (global.novo_recorde) titulo("NOVO RECORDE!", 166, 0x9ed99a, 12);
            else titulo(tr("Recorde:") + " " + ((global.save.desafio_tempo >= 0) ? formata_tempo(global.save.desafio_tempo) + " (" + string(global.save.desafio_mortes) + " " + tr("mortes") + ")" : "-"), 166, COR_NSEL, 12);
        }
        else
        {
            titulo(trf("Estrelas: {0}/{1}", total_estrelas(), array_length(global.fases) * 3), 112, COR_SEL, 16);
            titulo(trf("Queijos: {0}/{1}", total_queijos(), total_queijos_max()), 138, COR_SEL, 14);
            titulo("Tente pegar todas as estrelas e queijos", 166, COR_NSEL, 11);
        }
        if (global.tempo_tela > 0.8) desenha_dicas(226, [["Enter", "voltar ao menu"]]);
    }
    desenha_aviso_menu();       // aviso rápido (ex.: "Zere o jogo para liberar")
}


// tela de estatísticas: progresso do jogo e números gerais
desenha_stats = function()
{
    desenha_fundo_menu_tela(0.84);
    var nfases = array_length(global.fases);
    var melhor = (global.save.desafio_tempo >= 0) ? formata_tempo(global.save.desafio_tempo) + "  (" + string(global.save.desafio_mortes) + " " + tr("mortes") + ")" : "-";
    var itens = [
        item_lista("fases concluídas", string(total_feitas()) + " / " + string(nfases)),
        item_lista("estrelas", string(total_estrelas()) + " / " + string(nfases * 3), COR_SEL),
        item_lista("queijos", string(total_queijos()) + " / " + string(total_queijos_max()), 0xf5a623),
        item_lista("fases com 3 estrelas", string(total_perfeitas()) + " / " + string(nfases)),
        item_lista("tempo jogado", formata_duracao(global.stats.tempo)),
        item_lista("mortes", string(global.stats.mortes)),
        item_lista("vezes que passou de fase", string(global.stats.conclusoes)),
        item_lista("fases criadas por você", string(global.stats.fases_criadas)),
        item_lista("melhor modo desafio", melhor, COR_SEL)
    ];
    desenha_lista_centro("estatísticas", "seu progresso na prisão", itens, -1, 76, 18);
    desenha_dicas(256, [["Enter", "voltar"], ["Esc", "voltar"]]);
}

desenha_hud = function()
{
    // relógio só no modo desafio (tempo total da corrida), discreto no canto de cima à esquerda
    if (global.estado == "play" && !global.pausa && global.modo == "challenge")
    {
        var txt = formata_tempo(global.tempo_total);
        var w = largura_texto(txt, 10) + 12;
        desenha_rect_alfa(6, 6, w, 14, 0x0e0a13, 0.7);
        desenha_rect_alfa(6, 6, w, 1, 0x5a4f6e, 0.9);
        desenha_texto(txt, 12, 13, COR_SEL, "left", 10);
    }
    // a linha de cheats fica como ferramenta de debug interna
    if (global.cheat)
    {
        desenha_texto("CHEATS" + (global.invencivel ? " · INVENCIVEL" : "") + "   N/B: fase · I: invencivel · Y: chave · U: concluir", 6, VH - 7, 0xffd84a, "left", 8);
    }
    // silencia qualquer aviso que ainda esteja em contagem
    if (global.aviso_tempo > 0) global.aviso_tempo = 0;
}


// zonas de vento (setas animadas): o sprite aponta pra direita e gira conforme a ventoinha
desenha_vento = function()
{
    // corrente de ar: fios finos de vento correndo no sentido da corrente (como no Celeste), com a ponta
    // clara e o rabo apagando. Os fios andam em "trilhas" contínuas pela coluna/linha, então passam de um
    // tile para o outro sem cortar. Soprando: azul-claro; puxando (para a ventoinha): alaranjado.
    // OTIMIZADO: a lista de tiles com vento é montada uma vez (vento_prepara_lista, ao abrir a fase) e cada
    // fio é desenhado em 3 pedaços de 3 px (antes era pixel por pixel, com o mapa inteiro relido todo quadro).
    if (!global.luz_ligada || !variable_global_exists("vento_lista")) return;        // sem energia a ventoinha para
    var L = global.vento_lista;
    var n = array_length(L);
    if (n == 0) return;
    var t = global.tempo_jogo;
    var _cam = view_camera[0];
    var vx0 = camera_get_view_x(_cam) - TL, vy0 = camera_get_view_y(_cam) - TL;
    var vx1 = vx0 + camera_get_view_width(_cam) + TL, vy1 = vy0 + camera_get_view_height(_cam) + TL;
    var periodo = 40, vel = 95, comp = 9;
    for (var e = 0; e < n; e++)
    {
        var v = L[e];
        var tx = v.i * TL, ty = v.j * TL;
        if (tx < vx0 || tx > vx1 || ty < vy0 || ty > vy1) continue;
        var sinal = v.sinal, a0 = v.a0, horiz = v.horiz, cor = v.cor;
        for (var tr = 0; tr < 3; tr++)
        {
            var sorte = v.sorte[tr], off = v.off[tr];
            var cab = sinal * (t * vel * (0.85 + sorte * 0.3)) + sorte * periodo;
            var base_cab = cab - floor((cab - a0) / periodo) * periodo;      // primeira cabeça >= a0
            for (var cab2 = base_cab - periodo; cab2 < a0 + TL + comp; cab2 += periodo)
            {
                // 3 pedaços: a ponta (mais clara) e o rabo apagando, contra o sentido do vento
                for (var sg = 0; sg < 3; sg++)
                {
                    var p0 = cab2 - sinal * sg * 3;
                    var lo = (sinal > 0) ? p0 - 2 : p0, hi = (sinal > 0) ? p0 : p0 + 2;
                    lo = max(lo, a0); hi = min(hi, a0 + TL - 1);
                    if (lo > hi) continue;
                    var ond = round(sin(p0 * 0.18 + t * 5 + tr) * 0.8);
                    var al = 0.55 * (1 - sg / 3);
                    if (horiz) draw_sprite_ext(spr_pixel, 0, lo, ty + off + ond, hi - lo + 1, 1, 0, cor, al);
                    else draw_sprite_ext(spr_pixel, 0, tx + off + ond, lo, 1, hi - lo + 1, 0, cor, al);
                }
            }
        }
    }
}

// transição de tela em persianas: fecha (0.45 s), troca de room, abre (0.5 s)
atualiza_transicao = function()
{
    var tr = global.trans;
    if (tr.fase == "sai")
    {
        tr.t = min(1, tr.t + DT / 0.45);
        if (tr.t >= 1)
        {
            tr.fase = "espera";
            tr.origem = room;
            if (tr.estado != undefined) global.estado = tr.estado;
            if (tr.destino == -1) room_restart(); else room_goto(tr.destino);
        }
    }
    else if (tr.fase == "espera")
    {
        // garantia: se a room mudou e o Room Start não clareou, clareia aqui
        if (room != tr.origem) { tr.fase = "entra"; tr.t = 1; }
    }
    else if (tr.fase == "entra")
    {
        tr.t = max(0, tr.t - DT / 0.5);
        if (tr.t <= 0) tr.fase = "off";
    }
}

// partículas: faíscas que os outros objetos criam com faiscas()
atualiza_particulas = function()
{
    // CONFIGURAÇÕES > partículas desligadas: nada fica guardado
    if (!global.config.particulas) { global.particulas = []; return; }
    var vivas = [];
    for (var q = 0; q < array_length(global.particulas); q++)
    {
        var fagulha = global.particulas[q];
        fagulha.l -= DT;
        var _fr = fagulha[$ "fr"];
        if (_fr != undefined && _fr < 1) { var _k = power(_fr, DT); fagulha.vx *= _k; fagulha.vy *= _k; }   // atrito do ar
        fagulha.vy += fagulha.g * DT;
        fagulha.x += fagulha.vx * DT;
        fagulha.y += fagulha.vy * DT;
        if (fagulha.l > 0) array_push(vivas, fagulha);
    }
    // muitas de uma vez (explosão de faíscas, água eletrificada...): guarda só as 400 mais novas
    var nv = array_length(vivas);
    if (nv > 400) array_delete(vivas, 0, nv - 400);
    global.particulas = vivas;
}

#endregion

#region tela de abertura (abrindo o jogo)
// Logo da desenvolvedora e depois o nome do jogo, cada um aparecendo e sumindo devagar. Enquanto isso, sem
// mostrar nada, o jogo carrega as texturas e prepara as letras da fonte da língua escolhida (assim nada trava
// na primeira vez que cada tela aparece). A abertura não pode ser pulada.
// LOGO DA DESENVOLVEDORA: "logo_dev.png" nos Included Files (datafiles). Sem ela, aparece só o nome (DEV_NOME).
#macro DEV_NOME "AMAX STUDIOS"
// VERSÃO DO JOGO: aparece no canto da tela inicial e no fim dos créditos. Mude aqui a cada atualização.
#macro JOGO_VERSAO "1.0.0"
global.carregando = true;
carga_passo = 0;
carga_lista = [];
carga_i = 0;
carga_t = 0;
carga_surf = -1;
carga_logo_dev = -1;
if (file_exists(working_directory + "logo_dev.png")) carga_logo_dev = sprite_add(working_directory + "logo_dev.png", 1, false, false, 0, 0);
global.spr_logo_dev = carga_logo_dev;   // fica carregada: os créditos também mostram a logo

// um pedaço do carregamento por quadro; devolve true quando acabou tudo
carrega_um_pedaco = function()
{
    switch (carga_passo)
    {
        case 0: texture_prefetch("Default"); carga_passo = 1; break;
        case 1:
            // textos que a fonte vai desenhar: as traduções (ou o alfabeto, em português)
            carga_lista = [];
            var nomes = variable_global_exists("tr_t") ? variable_struct_get_names(global.tr_t) : [];
            for (var k = 0; k < array_length(nomes); k++) array_push(carga_lista, maiusculas(global.tr_t[$ nomes[k]]));
            var alfabeto = "";
            for (var c = 32; c < 256; c++) if (c < 127 || c >= 160) alfabeto += chr(c);
            array_push(carga_lista, alfabeto);
            carga_i = 0;
            carga_passo = 2;
            break;
        case 2:
            // desenha os textos numa superfície escondida: a fonte guarda as letras e não precisa gerar na hora
            if (!surface_exists(carga_surf)) carga_surf = surface_create(256, 64);
            surface_set_target(carga_surf);
            draw_set_font(global.fonte);
            var fim = min(array_length(carga_lista), carga_i + 40);
            for (; carga_i < fim; carga_i++) draw_text(0, 0, carga_lista[carga_i]);
            draw_set_font(-1);
            surface_reset_target();
            if (carga_i >= array_length(carga_lista)) { carga_passo = 3; if (surface_exists(carga_surf)) surface_free(carga_surf); }
            break;
    }
    return carga_passo >= 3;
}

// transparência de um logo que aparece em _t0 e some em _t1 (0,4 s para entrar e para sair)
alfa_logo = function(_t, _t0, _t1)
{
    if (_t < _t0 || _t > _t1) return 0;
    return clamp(min((_t - _t0) / 0.4, (_t1 - _t) / 0.4), 0, 1);
}

desenha_carregamento = function()
{
    var pronto = carrega_um_pedaco();
    carga_t += delta_time / 1000000;
    // (a abertura não pode ser pulada)
    // o nome do jogo fica no meio até tudo terminar de carregar; depois sobe para o lugar dele na tela inicial
    // enquanto o fundo preto some e o menu aparece por trás (sem cortar para preto)
    if (!pronto && carga_t > 3.4) carga_t = 3.4;
    var revela = pronto ? clamp((carga_t - 3.4) / 0.9, 0, 1) : 0;
    if (revela >= 1) { global.carregando = false; desenha_menus(); return; }      // (já sem a abertura: o menu desenha o logo)
    var er = revela * revela * revela * (revela * (revela * 6 - 15) + 10);        // bem suave no começo e no fim
    if (revela > 0)
    {
        desenha_menus();                                 // a tela inicial já está ali atrás
        desenha_rect_alfa(0, 0, VW, VH, 0x08060b, 1 - er);
        // o logo só sobe (mesmo tamanho na abertura e no menu: trocar de tamanho dava pulos)
        var y_meio = VH / 2 - 42 + sin(carga_t * 2) * 1.2;
        var y_menu = 6 + sin(global.tempo_jogo * 1.5) * 1.5;
        desenha_logo_jogo(VW / 2, lerp(y_meio, y_menu, er), 84, 1);
        return;
    }

    desenha_rect(0, 0, VW, VH, 0x08060b);
    // 1) desenvolvedora
    var a1 = alfa_logo(carga_t, 0.2, 2.0);
    if (a1 > 0)
    {
        draw_set_alpha(a1);
        if (carga_logo_dev != -1)
        {
            var sw = sprite_get_width(carga_logo_dev), sh = sprite_get_height(carga_logo_dev);
            var esc = min(200 / sw, 104 / sh);
            gpu_set_texfilter(true);
            // só a logo (sem o nome embaixo)
            draw_sprite_ext(carga_logo_dev, 0, VW / 2 - sw * esc / 2, VH / 2 - sh * esc / 2, esc, esc, 0, c_white, a1);
            gpu_set_texfilter(false);
        }
        else desenha_texto(DEV_NOME, VW / 2, VH / 2, 0xf3efe6, "center", 18);
        draw_set_alpha(1);
    }
    // 2) nome do jogo
    var a2 = clamp((carga_t - 2.2) / 0.4, 0, 1);         // entra e fica (quem tira é a passagem para o menu)
    if (a2 > 0)
    {
        desenha_logo_jogo(VW / 2, VH / 2 - 42 + sin(carga_t * 2) * 1.2, 84, a2);
    }
}
#endregion
