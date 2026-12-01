// ===== criador: teclado e mouse das telas "lista_custom" e "editor" =====
msg_tempo -= DT;
confirma_tempo -= DT;
if (global.estado != "lista_custom" && global.estado != "editor") { estado_visto = global.estado; exit; }

// a tela acabou de abrir neste quadro (o obj_ui ou outro objeto mudou o estado): a tecla que abriu já foi usada
if (estado_visto != global.estado) { estado_visto = global.estado; pad_espera_soltar = true; editor_t = 0; exit; }

mx = mouse_layout_x();
my = mouse_layout_y();
var _na_lista = (global.estado == "lista_custom");     // na lista o controle usa as teclas de menu; o editor tem o seu próprio esquema (embaixo)
var tecla_cima = keyboard_check_pressed(vk_up) || keyboard_check_pressed(ord("W")) || (_na_lista && global.pad_menu == "up");
var tecla_baixo = keyboard_check_pressed(vk_down) || keyboard_check_pressed(ord("S")) || (_na_lista && global.pad_menu == "down");
var tecla_ok = keyboard_check_pressed(vk_enter) || keyboard_check_pressed(vk_space) || (_na_lista && pad_apertou(gp_face1));
var tecla_esc = keyboard_check_pressed(vk_escape) || (_na_lista && pad_apertou(gp_face2));

if (global.estado == "lista_custom")
{
    var itens = monta_itens();
    var total = array_length(itens);
    lista_cursor = clamp(lista_cursor, 0, total - 1);
    if (tecla_cima || mouse_wheel_up()) lista_cursor = max(0, lista_cursor - 1);
    if (tecla_baixo || mouse_wheel_down()) lista_cursor = min(total - 1, lista_cursor + 1);
    // a lista mostra LISTA_VIS itens: a janela anda junto com o cursor (antes o 9º item ficava fora da tela)
    if (lista_cursor < lista_rolagem) lista_rolagem = lista_cursor;
    if (lista_cursor >= lista_rolagem + LISTA_VIS) lista_rolagem = lista_cursor - LISTA_VIS + 1;
    lista_rolagem = clamp(lista_rolagem, 0, max(0, total - LISTA_VIS));
    var item = itens[lista_cursor];

    if (keyboard_check(vk_control) && keyboard_check_pressed(ord("V"))) importa_clipboard();
    else if (tecla_esc) { global.ext_cursor = 1; vai_para(rm_menu, "extras", true); }
    else if (tecla_ok)
    {
        if (item.t == "novo") { novo_rascunho(); global.estado = "editor"; }
        else if (item.t == "rasc") global.estado = "editor";
        else if (item.t == "imp") importa_clipboard();
        else inicia_custom(global.custom_salvas[item.i], "custom");
    }
    else if (item.t == "fase")
    {
        var f = global.custom_salvas[item.i];
        if (keyboard_check_pressed(ord("E")))
        {
            edita_fase(f, item.i);
            global.estado = "editor";
        }
        else if (pad_apertou(gp_face3))           // controle: X / quadrado edita
        {
            edita_fase(f, item.i);
            global.estado = "editor";
        }
        else if (keyboard_check_pressed(ord("C"))) copiar_codigo(f);
        else if (keyboard_check_pressed(vk_delete))
        {
            if (pede_confirmacao("apagar", "Aperte Del de novo para apagar esta fase")) apaga_fase(item.i);
        }
        else if (pad_apertou(gp_face4))           // controle: Y / triângulo apaga (duas vezes)
        {
            if (pede_confirmacao("apagar", trf("Aperte {0} de novo para apagar esta fase", (global.pad_tipo == "ps") ? tr("triângulo") : "Y"))) apaga_fase(item.i);
        }
    }
    exit;
}

// ----- editor -----
var ed = global.ed;

if (nomeando)
{
    ed.nome = limpa_nome(keyboard_string);
    if (usando_controle())
    {
        // controle: cima/baixo trocam a última letra, direita põe outra letra, esquerda apaga
        var nm = ed.nome;
        var nc = string_length(NOME_CHARS);
        if (global.pad_menu == "up" || global.pad_menu == "down")
        {
            if (nm == "") nm = "A";
            else
            {
                var _kl = string_pos(string_char_at(nm, string_length(nm)), NOME_CHARS) - 1;
                _kl = (_kl + ((global.pad_menu == "up") ? 1 : nc - 1)) % nc;
                nm = string_copy(nm, 1, string_length(nm) - 1) + string_char_at(NOME_CHARS, _kl + 1);
            }
        }
        else if (global.pad_menu == "right" && string_length(nm) < 16) nm += (nm == "") ? "A" : string_char_at(nm, string_length(nm));
        else if (global.pad_menu == "left" && nm != "") nm = string_copy(nm, 1, string_length(nm) - 1);
        ed.nome = limpa_nome(nm);
    }
    keyboard_string = ed.nome;
    // digitando o nome: o espaço é letra (vai para o nome); só Enter (ou A no controle) confirma
    if (keyboard_check_pressed(vk_enter) || pad_apertou(gp_face1))
    {
        nomeando = false;
        ed.nome = string_trim(ed.nome);
        if (salva_depois_do_nome) salvar();
    }
    else if (tecla_esc || pad_apertou(gp_face2)) { nomeando = false; ed.nome = nome_antes; }
    exit;
}

// ----- controle no editor -----
// direcional/analógico: cursor na grade · A: pôr (segurando pinta) · X: apagar · LB/RB: peça · Y: variante
// LT/RT: face do cubo · Select: aba peças/detalhes · Start: menu de ações · B: voltar para a lista
if (!usando_controle()) pad_menu_aberto = false;
if (pad_menu_aberto)
{
    var n_ac = array_length(botoes);
    if (global.pad_menu == "up") pad_menu_cursor = (pad_menu_cursor + n_ac - 1) % n_ac;
    if (global.pad_menu == "down") pad_menu_cursor = (pad_menu_cursor + 1) % n_ac;
    if (pad_apertou(gp_face2) || pad_apertou(gp_start)) pad_menu_aberto = false;
    else if (pad_apertou(gp_face1))
    {
        pad_menu_aberto = false;
        pulso_botao[pad_menu_cursor] = 1;
        toca_som("snd_botao", 0.35, 1.1);
        executa_acao(botoes[pad_menu_cursor].acao);
    }
    exit;
}
if (global.pad >= 0)
{
    if (global.pad_menu == "left") cur_i = max(0, cur_i - 1);
    if (global.pad_menu == "right") cur_i = min(CRIADOR_COL - 1, cur_i + 1);
    if (global.pad_menu == "up") cur_j = max(0, cur_j - 1);
    if (global.pad_menu == "down") cur_j = min(CRIADOR_LIN - 1, cur_j + 1);
    if (pad_apertou(gp_start)) { pad_menu_aberto = true; toca_som("snd_botao", 0.35, 1.2); exit; }
    if (pad_apertou(gp_face2)) { global.estado = "lista_custom"; exit; }
    if (pad_apertou(gp_select)) troca_aba(1 - aba);
    if (pad_apertou(gp_face4)) { if (aba == 0) gira_variante(); else if (det_sel >= 0) det_sel = proxima_var_det(det_sel); }
    var _tp = pad_apertou(gp_shoulderl) ? -1 : (pad_apertou(gp_shoulderr) ? 1 : 0);
    if (_tp != 0) { if (aba == 0) passo_peca(_tp); else troca_det(_tp); toca_som("snd_botao", 0.25, 1.3); }
    if (pad_apertou(gp_shoulderlb)) troca_face((ed.face + 5) % 6);
    if (pad_apertou(gp_shoulderrb)) troca_face((ed.face + 1) % 6);
    // Pintar com o controle só vale para um aperto feito DENTRO do editor: A/✕ (pôr) ou X/□ (apagar) apertado
    // aqui começa a pintar e segue enquanto estiver segurando. Botão que já vinha apertado de outra tela
    // (nova fase, editar, voltar do teste) não faz nada; e nos primeiros 0,3 s depois de abrir o editor, nada pinta.
    editor_t += DT;
    if (pad_espera_soltar) { pad_pinta = 0; pad_espera_soltar = false; }
    if (editor_t > 0.3)
    {
        if (pad_apertou(gp_face1)) pad_pinta = 1;
        else if (pad_apertou(gp_face3)) pad_pinta = 2;
    }
    if ((pad_pinta == 1 && !pad_botao(gp_face1)) || (pad_pinta == 2 && !pad_botao(gp_face3))) pad_pinta = 0;
    if (usando_controle() && pad_pinta != 0)
    {
        var _apaga = (pad_pinta == 2);
        if (aba == 1)
        {
            var _um1 = true;
            if (det_sel >= 0) { var _tm = tamanho_detalhe(det_sel); _um1 = (_tm[0] * _tm[1] == 1); }
            // detalhe de 2 tiles: um por aperto
            if (_apaga || _um1 || pad_apertou(gp_face1)) aplica_deco(cur_i, cur_j, _apaga);
        }
        else aplica_celula(cur_i, cur_j, _apaga);
    }
}

if (tecla_esc) { global.estado = "lista_custom"; exit; }
if (keyboard_check_pressed(ord("T"))) testar();
else if (keyboard_check_pressed(ord("S"))) salvar();
else if (keyboard_check_pressed(ord("N"))) executa_acao("nome");
else if (keyboard_check_pressed(ord("C"))) copiar_codigo(ed);
else if (keyboard_check_pressed(ord("X"))) limpar();
if (keyboard_check_pressed(vk_tab)) troca_aba(1 - aba);                                          // Tab: peças / detalhes
if (keyboard_check_pressed(ord("R"))) { if (aba == 0) gira_variante(); else if (det_sel >= 0) det_sel = proxima_var_det(det_sel); }
for (var nf = 0; nf < 6; nf++) if (keyboard_check_pressed(ord(string(nf + 1)))) troca_face(nf);     // 1-6: face do cubo
var _troca = (keyboard_check_pressed(ord("Q")) || mouse_wheel_up()) ? -1 : ((keyboard_check_pressed(ord("E")) || mouse_wheel_down()) ? 1 : 0);
if (_troca != 0)
{
    if (aba == 0) passo_peca(_troca);
    else troca_det(_troca);
}

// mouse: paleta, botões e grade
if (mouse_check_button_pressed(mb_left))
{
    var s = slot_sob_mouse();
    var b = botao_sob_mouse();
    if (s >= 0)
    {
        var ps = slot_valor(s);
        pulso_slot[s] = 1;
        if (aba == 1 && ps == -3) det_pag = (det_pag + 1) % det_paginas();                                  // seta: próxima página
        else if (aba == 1) det_sel = (ps >= 0 && ps == base_det(det_sel)) ? proxima_var_det(det_sel) : ps;   // clicar de novo troca a variante
        else if (ps == sel) gira_variante();       // clicar de novo na peça escolhida troca a variante
        else escolhe_peca(ps);
    }
    else if (aba_sob_mouse() >= 0) troca_aba(aba_sob_mouse());
    else if (b >= 0) { pulso_botao[b] = 1; executa_acao(botoes[b].acao); }
    else if (face_sob_mouse() >= 0) troca_face(face_sob_mouse());
}
if (mouse_check_button_pressed(mb_right) && face_sob_mouse() >= 0) apaga_face(face_sob_mouse());
var cel = celula_sob_mouse();
if (cel != undefined)
{
    if (aba == 1)
    {
        // detalhes: os de 1 tile dá para arrastar pintando; os de 2 tiles vão um por clique
        var _um = true;
        if (det_sel >= 0) { var _tam = tamanho_detalhe(det_sel); _um = (_tam[0] * _tam[1] == 1); }
        if (_um ? mouse_check_button(mb_left) : mouse_check_button_pressed(mb_left)) aplica_deco(cel[0], cel[1], false);
        else if (mouse_check_button(mb_right)) aplica_deco(cel[0], cel[1], true);
    }
    else if (mouse_check_button(mb_left)) aplica_celula(cel[0], cel[1], false);
    else if (mouse_check_button(mb_right)) aplica_celula(cel[0], cel[1], true);
}
