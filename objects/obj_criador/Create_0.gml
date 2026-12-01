// ===== obj_criador: telas do criador de fases (lista de fases do jogador e editor) =====
// Persistente, criado pelo obj_game. Só reage quando global.estado é "lista_custom" ou "editor".
// A fase em edição fica em global.ed = {nome, grade, grades, face, validada, slot}: grades tem a grade de cada
// face do cubo (-1 = face que não existe) e grade é a da face que está sendo editada (ed.face). As funções de
// peças, código e montagem da fase estão em scr_criador. O mouse desenha a fase; o teclado cuida do resto.

if (instance_number(obj_criador) > 1) { instance_destroy(); exit; }
persistent = true;
depth = -10001;

#region estado

sel = 3;                    // peça escolhida na paleta (índice em global.pecas; -1 = borracha)
var_sel = 0;                // variante da peça (cor, direção...)
aba = 0;                    // aba da paleta: 0 = peças, 1 = detalhes do plano de fundo (Tab troca)
det_sel = 0;                // detalhe escolhido (índice em global.detalhes; -1 = borracha de detalhes)
det_pag = 0;                // página da paleta de detalhes (cabem 28 por página; o último slot troca de página)
#macro DET_POR_PAG 28
pad_espera_soltar = false;  // controle: esperando soltar o botão que abriu o editor
pad_pinta = 0;              // controle: 0 nada, 1 pondo (A segurado), 2 apagando (X segurado)
editor_t = 0;               // tempo desde que a tela do criador abriu
estado_visto = "";         // último global.estado que este objeto viu (evita usar a mesma tecla em duas telas)
nomeando = false;           // digitando o nome da fase
nome_antes = "";            // nome de antes, para o cancelar voltar a ele
// controle no editor: cursor numa célula da grade (o lugar do mouse) e menu de ações no Start
cur_i = 11;
cur_j = 6;
pad_menu_aberto = false;
pad_menu_cursor = 0;
salva_depois_do_nome = false;
msg = "";                   // aviso temporário
msg_tempo = 0;
confirma = "";              // ação que espera a segunda tecla ("apagar", "limpar")
confirma_tempo = 0;
lista_cursor = 0;
lista_rolagem = 0;
#macro LISTA_VIS 8         // quantas linhas a lista de fases criadas mostra de uma vez
// animações do editor (valores de 0 a 1 que vão atrás do alvo)
anim_slot = array_create(40, 0);        // mouse em cima do slot da paleta
anim_ativo = array_create(40, 0);       // slot da peça escolhida (fica levantado)
pulso_slot = array_create(40, 0);       // aperto ao clicar (de 1 a 0)
anim_botao = array_create(8, 0);
pulso_botao = array_create(8, 0);
plops = [];                             // "puf" quando uma peça é posta ou apagada numa célula
mx = 0;                     // mouse no layout 480x272
my = 0;

// layout (unidades do layout 480x272)
// (o desenho fixo dessas áreas está no spr_fundo_criador, que é o fundo da rm_criador: dá para ver na room)
grade_x = 64;            // grade 22x12 de 16 px (352x192) no meio; colunas de 64 px dos lados
grade_y = 71;
paleta_x = 11;      // a paleta fica em cima, em 2 fileiras de 15 casas
paleta_y = 19;
// mapinha das faces do cubo (planificação em cruz), embaixo dos botões da esquerda
faces_x = 2;
faces_y = 186;
faces_cel = 15;
faces_pos = [[1, 1], [2, 1], [3, 1], [0, 1], [1, 0], [1, 2]];     // F D T E S I
botoes = [
    {texto: "Testar a fase", tecla: "T", acao: "testar", icone: ICO.testar},
    {texto: "Salvar", tecla: "S", acao: "salvar", icone: ICO.salvar},
    {texto: "Copiar o código", tecla: "C", acao: "copiar", icone: ICO.copiar},
    {texto: "Nome da fase", tecla: "N", acao: "nome", icone: ICO.nome},
    {texto: "Limpar a face", tecla: "X", acao: "limpar", icone: ICO.limpar},
    {texto: "Voltar", tecla: "Esc", acao: "voltar", icone: ICO.voltar}
];
// abas da paleta, na coluna da direita embaixo dos botões
abas = ["PEÇAS", "DETALHES"];
aba_x = 434;
aba_y = function(_n) { return 180 + _n * 32; }

#endregion


#region utilidades

avisa = function(_s)
{
    msg = _s;
    msg_tempo = 3.5;
}

// espera uma segunda tecla igual para confirmar uma ação perigosa
pede_confirmacao = function(_acao, _texto)
{
    if (confirma == _acao && confirma_tempo > 0) { confirma = ""; return true; }
    confirma = _acao;
    confirma_tempo = 2.5;
    avisa(_texto);
    return false;
}

novo_rascunho = function()
{
    var g = grade_nova();
    global.ed = {nome: "", grade: g, grades: [g, -1, -1, -1, -1, -1], decos: [grade_vazia(), -1, -1, -1, -1, -1], face: 0, validada: false, slot: -1};
    sel = indice_peca("pedra");
    var_sel = 0;
}

// abre uma fase (salva ou importada) no editor, com todas as faces
edita_fase = function(_f, _slot)
{
    var gs = copia_grades(grades_da_fase(_f));
    global.ed = {nome: _f.nome, grade: gs[0], grades: gs, decos: copia_grades(decos_da_fase(_f)), face: 0, validada: true, slot: _slot};
    sel = indice_peca("pedra");
    var_sel = 0;
}

// rascunhos antigos (de antes das faces) ganham as faces
garante_faces = function()
{
    var ed = global.ed;
    if (!variable_struct_exists(ed, "grades")) { ed.grades = [ed.grade, -1, -1, -1, -1, -1]; ed.face = 0; }
    ed.grades[ed.face] = ed.grade;
    ed.decos = decos_da_fase(ed);          // rascunhos antigos ganham as grades de detalhes
}

// passa a editar a face _n; uma face que ainda não existe é criada (com pedra em volta)
troca_face = function(_n)
{
    garante_faces();
    var ed = global.ed;
    if (!is_array(ed.grades[_n]))
    {
        ed.grades[_n] = grade_nova();
        ed.decos[_n] = grade_vazia();
        ed.validada = false;
        avisa(trf("Face {0} criada", tr(cubo_faces_base()[_n].nome)));
    }
    ed.face = _n;
    ed.grade = ed.grades[_n];
    toca_som("snd_botao", 0.35, 1.1);
}

// tira a face _n da fase (a FRENTE não sai)
apaga_face = function(_n)
{
    garante_faces();
    var ed = global.ed;
    if (_n == 0) { avisa("A FRENTE não pode ser apagada"); return; }
    if (!is_array(ed.grades[_n])) return;
    if (!pede_confirmacao("face" + string(_n), trf("Botão direito de novo para apagar a face {0}", tr(cubo_faces_base()[_n].nome)))) return;
    ed.grades[_n] = -1;
    ed.decos[_n] = -1;
    ed.validada = false;
    if (ed.face == _n) { ed.face = 0; ed.grade = ed.grades[0]; }
    avisa("Face apagada");
}

face_sob_mouse = function()
{
    if (usando_controle()) return -1;
    for (var f = 0; f < 6; f++)
    {
        var fx = faces_x + faces_pos[f][0] * faces_cel, fy = faces_y + faces_pos[f][1] * faces_cel;
        if (mx >= fx && mx < fx + faces_cel && my >= fy && my < fy + faces_cel) return f;
    }
    return -1;
}

// slot da paleta: 0 = borracha, 1.. = peças (ou detalhes, na aba DETALHES)
slot_x = function(_s) { return paleta_x + (_s % 15) * 31; }
slot_y = function(_s) { return paleta_y + floor(_s / 15) * 26; }
det_paginas = function() { return ceil(array_length(global.det_vis) / DET_POR_PAG); }
// quantos detalhes a página atual mostra
det_na_pag = function() { return min(DET_POR_PAG, array_length(global.det_vis) - det_pag * DET_POR_PAG); }
// na aba DETALHES com mais de uma página, o slot depois do último detalhe é a seta "mais"
n_slots = function()
{
    if (aba == 0) return array_length(global.pecas_vis);
    return det_na_pag() + ((det_paginas() > 1) ? 1 : 0);
}
// o que o slot escolhe: -1 borracha, -3 seta de página; na aba PEÇAS o índice da peça, na aba DETALHES o do detalhe
slot_valor = function(_s)
{
    if (_s == 0) return -1;
    if (aba == 0) return global.pecas_vis[_s - 1];
    if (_s > det_na_pag()) return -3;
    return global.det_vis[det_pag * DET_POR_PAG + _s - 1];
}
escolhido = function() { return (aba == 0) ? sel : base_det(det_sel); }

// Q/E e roda na aba DETALHES: anda pela paleta (as variantes ficam no mesmo slot)
troca_det = function(_passo)
{
    var k = (det_sel < 0) ? -1 : array_get_index(global.det_vis, base_det(det_sel));
    k = clamp(k + _passo, -1, array_length(global.det_vis) - 1);
    det_sel = (k < 0) ? -1 : global.det_vis[k];
    if (k >= 0) det_pag = floor(k / DET_POR_PAG);        // a página acompanha o detalhe escolhido
}

aba_sob_mouse = function()
{
    if (usando_controle()) return -1;
    for (var n = 0; n < 2; n++) if (mx >= aba_x && mx < aba_x + BOTAO_LADO && my >= aba_y(n) && my < aba_y(n) + BOTAO_LADO) return n;
    return -1;
}

troca_aba = function(_n)
{
    if (aba == _n) return;
    aba = _n;
    toca_som("snd_botao", 0.35, 1.2);
    avisa((aba == 0) ? "Aba PEÇAS: o que muda o jogo" : "Aba DETALHES: só enfeite do plano de fundo");
}

slot_sob_mouse = function()
{
    if (usando_controle()) return -2;
    for (var s = 0; s <= n_slots(); s++)
    {
        if (mx >= slot_x(s) && mx < slot_x(s) + 24 && my >= slot_y(s) && my < slot_y(s) + 24) return s;
    }
    return -2;
}

celula_sob_mouse = function()
{
    if (usando_controle()) return [cur_i, cur_j];         // no controle, a célula é a do cursor
    var i = floor((mx - grade_x) / TL);
    var j = floor((my - grade_y) / TL);
    if (i < 0 || j < 0 || i >= CRIADOR_COL || j >= CRIADOR_LIN) return undefined;
    return [i, j];
}

// botões quadrados, só com ícone, nas duas laterais da grade: 3 à esquerda e 3 à direita (o nome aparece ao passar o mouse)
#macro BOTAO_LADO 28
botao_x = function(_n) { return (_n < 3) ? 18 : 434; }
botao_y = function(_n) { return grade_y + 4 + (_n % 3) * 32; }

botao_sob_mouse = function()
{
    if (usando_controle()) return -1;
    for (var n = 0; n < array_length(botoes); n++)
    {
        if (mx >= botao_x(n) && mx < botao_x(n) + BOTAO_LADO && my >= botao_y(n) && my < botao_y(n) + BOTAO_LADO) return n;
    }
    return -1;
}

#endregion


#region editor: ações

escolhe_peca = function(_i)
{
    // anda pelas peças visíveis da paleta (pula as removidas); nas pontas fica parado (antes travava no fim da lista)
    var n = array_length(global.pecas);
    var passo = (_i < sel) ? -1 : 1;
    var alvo = clamp(_i, -1, n - 1);
    for (var tent = 0; tent < n && alvo >= 0 && alvo < n && global.pecas[alvo].oculta; tent++) alvo += passo;
    if (alvo >= n || (alvo >= 0 && global.pecas[alvo].oculta)) alvo = sel;      // passou do fim: continua na última
    sel = max(alvo, -1);
    var_sel = duto_proximo();
}

// Q/E e roda na aba PEÇAS: anda pela paleta na ordem em que ela aparece
passo_peca = function(_p)
{
    var k = (sel < 0) ? -1 : array_get_index(global.pecas_vis, sel);
    k = clamp(k + _p, -1, array_length(global.pecas_vis) - 1);
    sel = (k < 0) ? -1 : global.pecas_vis[k];
    var_sel = duto_proximo();
}

// duto: o número sai sozinho. O primeiro posto é o 1, o segundo é o 2; com os dois na fase, o novo
// substitui o que foi posto há mais tempo. (Para as outras peças devolve 0.)
duto_ultimo = 1;
duto_proximo = function(_ii = -1, _jj = -1)
{
    if (sel < 0 || global.pecas[sel].k != "duto") return 0;
    var tem = [false, false];
    var ed = global.ed;
    for (var f = 0; f < 6; f++)
    {
        var g = ed.grades[f];
        if (!is_array(g)) continue;
        for (var j = 0; j < CRIADOR_LIN; j++)
            for (var i = 0; i < CRIADOR_COL; i++)
            {
                if (f == ed.face && i == _ii && j == _jj) continue;
                var c = g[j][i];
                if (c >= 0 && floor(c / 8) == sel) tem[c % 8] = true;
            }
    }
    if (!tem[0]) return 0;
    if (!tem[1]) return 1;
    return 1 - duto_ultimo;
}

gira_variante = function()
{
    if (sel < 0 || global.pecas[sel].k == "duto") return;      // duto: o número é automático
    var_sel = (var_sel + 1) % global.pecas[sel].nvar;
}

// põe (ou apaga) uma peça numa célula. Qualquer mudança tira a validação da fase.
aplica_celula = function(_i, _j, _apaga)
{
    var ed = global.ed;
    var eh_duto = (!_apaga && sel >= 0 && global.pecas[sel].k == "duto");
    if (eh_duto)
    {
        var atual = ed.grade[_j][_i];
        if (atual >= 0 && floor(atual / 8) == sel) return;          // já tem duto aqui: não troca o número
        var_sel = duto_proximo(_i, _j);
    }
    var novo = (_apaga || sel < 0) ? -1 : sel * 8 + var_sel;
    if (ed.grade[_j][_i] == novo) return;
    garante_faces();
    if (novo >= 0 && (global.pecas[sel].unica || global.pecas[sel].k == "duto"))
    {
        // rato, chave, porta e queijo só existem uma vez (em todas as faces): o anterior sai do lugar.
        // Dutos: só um par, cada número (1 e 2) existe uma vez.
        var duto = (global.pecas[sel].k == "duto");
        for (var f = 0; f < 6; f++)
        {
            var g = ed.grades[f];
            if (!is_array(g)) continue;
            for (var j = 0; j < CRIADOR_LIN; j++)
            {
                for (var i = 0; i < CRIADOR_COL; i++)
                {
                    if (duto ? (g[j][i] == novo) : (g[j][i] >= 0 && floor(g[j][i] / 8) == sel)) g[j][i] = -1;
                }
            }
        }
    }
    array_push(plops, {i: _i, j: _j, t: 0, c: (novo < 0) ? 0xff6b5e : COR_SEL});
    if (novo >= 0) toca_som("snd_botao", 0.35, 1.4);
    ed.grade[_j][_i] = novo;
    ed.validada = false;
    if (eh_duto) duto_ultimo = var_sel;
    var_sel = (sel >= 0 && global.pecas[sel].k == "duto") ? duto_proximo() : var_sel;    // duto: o fantasma já mostra o próximo número
}

// detalhe que cobre a célula (i, j) da face atual: [i, j] do canto dele, ou undefined
deco_em = function(_i, _j)
{
    var ds = global.ed.decos[global.ed.face];
    for (var jj = _j; jj >= max(0, _j - 1); jj--)
    {
        for (var ii = _i; ii >= max(0, _i - 1); ii--)
        {
            var d = ds[jj][ii];
            if (d < 0) continue;
            var t = tamanho_detalhe(d);
            if (_i < ii + t[0] && _j < jj + t[1]) return [ii, jj];
        }
    }
    return undefined;
}

// canto onde o detalhe escolhido fica com o mouse na célula (i, j): os de 2 tiles não saem da grade
canto_deco = function(_i, _j)
{
    var t = tamanho_detalhe(det_sel);
    return [min(_i, CRIADOR_COL - t[0]), min(_j, CRIADOR_LIN - t[1])];
}

// põe ou apaga um detalhe. Detalhe é só enfeite: não tira a validação da fase.
aplica_deco = function(_i, _j, _apaga)
{
    garante_faces();
    var ds = global.ed.decos[global.ed.face];
    if (_apaga || det_sel < 0)
    {
        var q = deco_em(_i, _j);
        if (q == undefined) return;
        ds[q[1]][q[0]] = -1;
        array_push(plops, {i: q[0], j: q[1], t: 0, c: 0xff6b5e});
        return;
    }
    var c = canto_deco(_i, _j);
    if (global.detalhes[det_sel].liga == "tijolo" && !bloco_liso_grade(global.ed.grade, c[0], c[1]))
    {
        if (!mouse_check_button(mb_left) || mouse_check_button_pressed(mb_left)) avisa("Os tijolos só vão no bloco liso de pedra (sem nenhum lado de piso)");
        return;
    }
    if (global.detalhes[det_sel].liga == "peixe" && !agua_na_grade(global.ed.grade, c[0], c[1]))
    {
        if (!mouse_check_button(mb_left) || mouse_check_button_pressed(mb_left)) avisa("O peixe só vai dentro da água");
        return;
    }
    if (ds[c[1]][c[0]] == det_sel) return;
    ds[c[1]][c[0]] = det_sel;
    array_push(plops, {i: c[0], j: c[1], t: 0, c: 0x7cc4ff});
    toca_som("snd_botao", 0.3, 1.6);
}

testar = function()
{
    garante_faces();
    var ed = global.ed;
    var problema = problemas_fase(ed.grades);
    if (problema != "") { avisa(problema); return; }
    var gs = copia_grades(ed.grades);
    inicia_custom({nome: ed.nome, grade: gs[0], grades: gs, decos: copia_grades(ed.decos)}, "teste");
}

salvar = function()
{
    garante_faces();
    var ed = global.ed;
    var problema = problemas_fase(ed.grades);
    if (problema != "") { avisa(problema); return; }
    if (!ed.validada) { avisa("Passe da fase no TESTAR para poder salvar"); return; }
    if (ed.nome == "")
    {
        nomeando = true;
        salva_depois_do_nome = true;
        nome_antes = "";
        keyboard_string = "";
        return;
    }
    var gs = copia_grades(ed.grades);
    var copia = {nome: ed.nome, grade: gs[0], grades: gs, decos: copia_grades(ed.decos), validada: true, slot: ed.slot};
    if (ed.slot >= 0) global.custom_salvas[ed.slot] = copia;
    else
    {
        copia.slot = array_length(global.custom_salvas);
        array_push(global.custom_salvas, copia);
        ed.slot = copia.slot;
        global.stats.fases_criadas++;
        grava_save();
    }
    grava_custom();
    avisa("Fase salva! C copia o código para compartilhar");
}

copiar_codigo = function(_f)
{
    if (!_f.validada) { avisa("Passe da fase no TESTAR para poder compartilhar"); return; }
    clipboard_set_text(codifica_fase(_f));
    avisa("Código copiado! Mande para um amigo");
}

limpar = function()
{
    if (aba == 1)
    {
        // na aba DETALHES o X tira só os detalhes da face
        if (!pede_confirmacao("limpar_det", usando_controle() ? "Escolha LIMPAR de novo para tirar os detalhes desta face" : "Aperte X de novo para tirar os detalhes desta face")) return;
        garante_faces();
        global.ed.decos[global.ed.face] = grade_vazia();
        return;
    }
    if (!pede_confirmacao("limpar", usando_controle() ? "Escolha LIMPAR de novo para limpar esta face" : "Aperte X de novo para limpar esta face")) return;
    garante_faces();
    global.ed.grade = grade_nova();
    global.ed.grades[global.ed.face] = global.ed.grade;
    global.ed.validada = false;
}

executa_acao = function(_a)
{
    if (_a == "testar") testar();
    else if (_a == "salvar") salvar();
    else if (_a == "nome") { nomeando = true; salva_depois_do_nome = false; nome_antes = global.ed.nome; keyboard_string = global.ed.nome; }
    else if (_a == "copiar") copiar_codigo(global.ed);
    else if (_a == "limpar") limpar();
    else if (_a == "voltar") global.estado = "lista_custom";
}

#endregion


#region lista de fases do jogador

monta_itens = function()
{
    var it = [{t: "novo"}];
    if (global.ed != undefined && global.ed.slot < 0) array_push(it, {t: "rasc"});
    array_push(it, {t: "imp"});
    for (var i = 0; i < array_length(global.custom_salvas); i++) array_push(it, {t: "fase", i: i});
    return it;
}

importa_clipboard = function()
{
    if (!clipboard_has_text()) { avisa("Copie o código de uma fase primeiro"); return; }
    var f = decodifica_fase(clipboard_get_text());
    if (f == undefined) { avisa("Código inválido ou alterado"); return; }
    var novo = codifica_fase(f);
    for (var i = 0; i < array_length(global.custom_salvas); i++)
    {
        if (codifica_fase(global.custom_salvas[i]) == novo) { avisa("Essa fase já está na sua lista"); return; }
    }
    f.slot = array_length(global.custom_salvas);
    array_push(global.custom_salvas, f);
    grava_custom();
    lista_cursor = array_length(monta_itens()) - 1;
    avisa(trf("Fase importada: {0}", (f.nome == "") ? tr("SEM NOME") : f.nome));
}

apaga_fase = function(_i)
{
    array_delete(global.custom_salvas, _i, 1);
    for (var k = 0; k < array_length(global.custom_salvas); k++) global.custom_salvas[k].slot = k;
    if (global.ed != undefined && global.ed.slot == _i) global.ed.slot = -1;
    else if (global.ed != undefined && global.ed.slot > _i) global.ed.slot--;
    grava_custom();
    lista_cursor = min(lista_cursor, array_length(monta_itens()) - 1);
    avisa("Fase apagada");
}

#endregion


#region desenho

desenha_lista = function()
{
    // mesmo estilo das outras telas em lista (configurações, mundos, fases): título dourado e a lista no meio
    desenha_fundo_tela(1);                       // cobre o desenho do editor, que é o fundo desta room
    desenha_fundo_menu_tela(0.84);
    var it = monta_itens();
    var visiveis = LISTA_VIS;
    var itens = [];
    for (var n = lista_rolagem; n < min(array_length(it), lista_rolagem + visiveis); n++)
    {
        var a = it[n];
        var li;
        if (a.t == "novo") { li = item_lista("nova fase", "", 0, false); }
        else if (a.t == "rasc") { li = item_lista("continuar o rascunho", (global.ed.nome != "") ? global.ed.nome : "", COR_SEL); }
        else if (a.t == "imp") { li = item_lista("colar código de uma fase", "Ctrl+V", COR_NSEL); }
        else
        {
            var f = global.custom_salvas[a.i];
            li = item_lista(string(a.i + 1) + ". " + ((f.nome == "") ? tr("sem nome") : f.nome));
           
        }
        array_push(itens, li);
    }
    desenha_lista_centro("fases criadas", "monte, teste e compartilhe com um código", itens, lista_cursor - lista_rolagem, 80, 20);
    if (lista_rolagem > 0) desenha_seta_rolagem_c(VW / 2, 68, -1);
    if (lista_rolagem + visiveis < array_length(it)) desenha_seta_rolagem_c(VW / 2, 80 + visiveis * 20 - 6, 1);
    if (msg_tempo > 0) desenha_texto(msg, VW / 2, 242, 0xfff0d8, "center", 11);
    var sel_item = (lista_cursor < array_length(it)) ? it[lista_cursor] : undefined;
    if (sel_item != undefined && sel_item.t == "fase" && usando_controle()) desenha_dicas(262, [["Enter", "jogar"], ["@x", "editar"], ["@y", "apagar"], ["Esc", "voltar"]]);
    else if (sel_item != undefined && sel_item.t == "fase") desenha_dicas(262, [["Enter", "jogar"], ["E", "editar"], ["C", "copiar código"], ["Del", "apagar"], ["Esc", "voltar"]]);
    else desenha_dicas(262, [["Enter", "escolher"], ["Ctrl+V", "colar código"], ["Esc", "voltar"]]);
}

// mapinha das faces: clique abre (ou cria) a face, botão direito apaga; embaixo, para onde leva cada borda
desenha_faces = function()
{
    garante_faces();
    var ed = global.ed;
    var base = cubo_faces_base();
    var sob = face_sob_mouse();
    desenha_texto(tr("FACE:") + " " + tr(base[ed.face].nome), 32, faces_y - 8, COR_SEL, "center", 8, 60);
    for (var f = 0; f < 6; f++)
    {
        var fx = faces_x + faces_pos[f][0] * faces_cel, fy = faces_y + faces_pos[f][1] * faces_cel;
        var existe = is_array(ed.grades[f]);
        var atual = (f == ed.face);
        desenha_rect(fx, fy, faces_cel - 1, faces_cel - 1, atual ? COR_SEL : ((f == sob) ? 0x6a5f80 : 0x0e0a13));
        desenha_rect(fx + 1, fy + 1, faces_cel - 3, faces_cel - 3, existe ? base[f].cor : 0x1a1420);
        var letra = string_char_at(FACES_LETRAS, f + 1);
        desenha_texto(existe ? letra : "+", fx + faces_cel / 2 - 1, fy + faces_cel / 2, existe ? 0xffffff : 0x5b6578, "center", 8);
    }
    // bordas da face atual: para qual face levam e por onde se entra nela
    var nomes_b = ["dir", "cima", "esq", "baixo"];
    var lados = ["direita", "cima", "esquerda", "baixo"];
    for (var b = 0; b < 4; b++)
    {
        var v = criador_vizinho(ed.face, b);
        var existe = (v[0] >= 0 && is_array(ed.grades[v[0]]));
        var txt = tr(nomes_b[b]) + ": " + (existe ? tr(base[v[0]].nome) + " (" + tr(lados[v[1]]) + ")" : tr("parede"));
        desenha_texto(txt, 3, faces_y + 3 * faces_cel + 6 + b * 7, existe ? 0xb9b2cc : 0x5b6578, "left", 6, 58);
    }
}

desenha_seta_rolagem_c = function(_x, _y, _dir)
{
    for (var k = 0; k < 4; k++)
    {
        var larg = 1 + k * 2;
        var yy = (_dir < 0) ? _y + k : _y + 3 - k;
        desenha_rect(_x - floor(larg / 2), yy, larg, 1, COR_SEL);
    }
}

// fundo do editor desenhado aqui (cobre o spr_fundo_criador antigo, que tinha outro tamanho de grade e de botões)
desenha_fundo_editor = function()
{
    desenha_rect(0, 0, VW, VH, 0x0a0d14);
    // barra de cima
    desenha_rect(0, 0, VW, 15, 0x0f141e);
    desenha_rect_alfa(0, 15, VW, 1, COR_SEL, 0.35);
    // painel da paleta
    var pw = 14 * 31 + 24 + 8;
    desenha_rect(slot_x(0) - 4, paleta_y - 3, pw, 26 + 24 + 4, 0x0f141e);
    desenha_rect_alfa(slot_x(0) - 4, paleta_y - 3, pw, 1, 0xffffff, 0.06);
    // colunas dos lados
    desenha_rect(0, grade_y, grade_x - 2, CRIADOR_LIN * TL, 0x0f141e);
    desenha_rect(grade_x + CRIADOR_COL * TL + 2, grade_y, VW - (grade_x + CRIADOR_COL * TL + 2), CRIADOR_LIN * TL, 0x0f141e);
    // grade: fundo, linhas a cada tile e moldura
    var gw = CRIADOR_COL * TL, gh = CRIADOR_LIN * TL;
    desenha_rect(grade_x, grade_y, gw, gh, 0x121824);
    for (var i = 1; i < CRIADOR_COL; i++) desenha_rect_alfa(grade_x + i * TL, grade_y, 1, gh, 0x2a3550, 0.55);
    for (var j = 1; j < CRIADOR_LIN; j++) desenha_rect_alfa(grade_x, grade_y + j * TL, gw, 1, 0x2a3550, 0.55);
    desenha_rect(grade_x - 1, grade_y - 1, gw + 2, 1, 0x34405c);
    desenha_rect(grade_x - 1, grade_y + gh, gw + 2, 1, 0x34405c);
    desenha_rect(grade_x - 1, grade_y - 1, 1, gh + 2, 0x34405c);
    desenha_rect(grade_x + gw, grade_y - 1, 1, gh + 2, 0x34405c);
    // separador entre os botões e o resto, nas duas colunas
    desenha_rect_alfa(6, botao_y(2) + BOTAO_LADO + 6, grade_x - 14, 1, COR_SEL, 0.25);
    desenha_rect_alfa(grade_x + gw + 8, botao_y(2) + BOTAO_LADO + 4, VW - grade_x - gw - 14, 1, COR_SEL, 0.25);
}

// ---------- cache do desenho da grade ----------
// O desenho de cada célula (qual bloco da pedra, curva do cano, ponta da plataforma, quadro e informações dos
// detalhes) depende dos vizinhos. Antes era recalculado para TODAS as células a cada quadro; agora só quando a
// grade muda (a "assinatura" abaixo muda quando qualquer célula, a face ou a aba mudam).
cache_ass = -1;
cache_peca = [];
cache_det = [];
editor_assinatura = function()
{
    var ed = global.ed;
    var dsf = ed.decos[ed.face];
    var h = ed.face * 7919 + aba * 131 + grade_x * 3 + grade_y;
    for (var j = 0; j < CRIADOR_LIN; j++)
    {
        var lg = ed.grade[j], ld = dsf[j];
        for (var i = 0; i < CRIADOR_COL; i++)
        {
            h = (h * 31 + lg[i] + 7) % 1000000007;
            h = (h * 31 + ld[i] + 7) % 1000000007;
        }
    }
    return h;
}
editor_prepara_cache = function()
{
    var ed = global.ed;
    var dsf = ed.decos[ed.face];
    cache_peca = [];
    cache_det = [];
    for (var j = 0; j < CRIADOR_LIN; j++)
    {
        var lp = [], ld = [];
        for (var i = 0; i < CRIADOR_COL; i++)
        {
            var c = ed.grade[j][i];
            var q = -1;
            if (c >= 0)
            {
                var k = global.pecas[floor(c / 8)].k;
                if (k == "pedra")
                    q = bloco_pedra(!editor_pedra(i, j - 1), !editor_pedra(i, j + 1), !editor_pedra(i - 1, j), !editor_pedra(i + 1, j),
                        !editor_pedra(i - 1, j - 1), !editor_pedra(i + 1, j - 1), !editor_pedra(i - 1, j + 1), !editor_pedra(i + 1, j + 1), i, j);
                else if (k == "cano")
                    q = quadro_cano(editor_tem(i, j - 1, "cano"), editor_tem(i, j + 1, "cano"), editor_tem(i - 1, j, "cano"), editor_tem(i + 1, j, "cano"),
                        editor_pedra(i - 1, j), editor_pedra(i + 1, j), editor_pedra(i, j - 1), editor_pedra(i, j + 1));
                else if (k == "plataforma")
                {
                    var pe = editor_tem(i - 1, j, "plataforma"), pd = editor_tem(i + 1, j, "plataforma");
                    var we = editor_tem(i - 1, j, "pedra"), wd = editor_tem(i + 1, j, "pedra");
                    q = [quadro_plataforma(pe, pd, we, wd), plataforma_espelha(pe, pd, we, wd)];
                }
            }
            array_push(lp, q);
            var d = dsf[j][i];
            var dd = undefined;
            if (d >= 0) dd = [quadro_detalhe(dsf, i, j, ed.grade), info_detalhe(dsf, ed.grade, i, j, grade_x, grade_y, ed.face * 1.3), bloco_liso_grade(ed.grade, i, j)];
            array_push(ld, dd);
        }
        array_push(cache_peca, lp);
        array_push(cache_det, ld);
    }
}

desenha_editor = function()
{
    var ed = global.ed;
    desenha_fundo_editor();

    // barra de cima: nome, peça escolhida (ou aviso) e situação
    desenha_texto((ed.nome == "") ? "SEM NOME" : ed.nome, 6, 8, COR_SEL, "left", 9, 110);
    var meio = "";
    var meio_cor = 0xa9b4c4;
    if (msg_tempo > 0) { meio = msg; meio_cor = 0xfff0d8; }
    else if (aba == 1) meio = (det_sel < 0) ? "Borracha de detalhes" : tr("Detalhe:") + " " + tr(global.detalhes[det_sel].nome) + ((array_length(global.detalhes[base_det(det_sel)].vars) > 1) ? "  " + tr("(R muda)") : "") + "  ·  " + tr("só enfeite");
    else if (sel < 0) meio = "Borracha";
    else
    {
        meio = tr(global.pecas[sel].nome);
        var nv = nome_variante(sel, var_sel);
        if (nv != "") meio += "  ·  " + tr(nv) + "  " + tr("(R muda)");
    }
    desenha_texto(meio, VW / 2, 8, meio_cor, "center", 9, 240);
    desenha_texto(ed.validada ? "VALIDADA" : "NÃO VALIDADA", VW - 6, 8, ed.validada ? 0x4ade80 : 0xff6b5e, "right", 9, 110);

    // detalhes do plano de fundo, atrás das peças
    garante_faces();
    var dsf = ed.decos[ed.face];
    var _ass = editor_assinatura();
    if (_ass != cache_ass) { cache_ass = _ass; editor_prepara_cache(); }
    for (var j = 0; j < CRIADOR_LIN; j++)
    {
        for (var i = 0; i < CRIADOR_COL; i++)
        {
            if (dsf[j][i] < 0 || global.detalhes[dsf[j][i]].liga == "tijolo" || det_removido(dsf[j][i])) continue;     // tijolos vão por cima das pedras
            var cd = cache_det[j][i];
            desenha_detalhe(dsf[j][i], cd[0], grade_x + i * TL, grade_y + j * TL, cd[1]);
        }
    }
    // grade (na aba DETALHES as peças ficam apagadas para os detalhes aparecerem)
    var al_p = (aba == 1) ? 0.35 : 1;
    for (var j = 0; j < CRIADOR_LIN; j++)
    {
        for (var i = 0; i < CRIADOR_COL; i++)
        {
            var c = ed.grade[j][i];
            if (c < 0) continue;
            var k = global.pecas[floor(c / 8)].k;
            // pedra, cano e plataforma: o quadro (que depende dos vizinhos) vem do cache
            if (k == "pedra") draw_sprite_ext(spr_pedra, cache_peca[j][i], grade_x + i * TL, grade_y + j * TL, 1, 1, 0, c_white, al_p);
            else if (k == "cano") draw_sprite_ext(spr_cano, cache_peca[j][i], grade_x + i * TL, grade_y + j * TL, 1, 1, 0, c_white, al_p);
            else if (k == "plataforma")
            {
                var qp = cache_peca[j][i];
                var esp = qp[1];
                draw_sprite_ext(spr_plataforma, qp[0], grade_x + i * TL + (esp ? TL : 0), grade_y + j * TL, esp ? -1 : 1, 1, 0, c_white, al_p);
            }
            else if (k == "cabo")
            {
                // os fios aparecem sozinhos: sobem até o teto e descem até o chão
                for (var jj = j - 1; jj >= 0 && ed.grade[jj][i] < 0; jj--) draw_sprite_ext(spr_fio, 0, grade_x + i * TL, grade_y + jj * TL, 1, 1, 0, c_white, al_p);
                for (var jj = j + 1; jj < CRIADOR_LIN && ed.grade[jj][i] < 0; jj++) draw_sprite_ext(spr_fio, 0, grade_x + i * TL, grade_y + jj * TL, 1, 1, 0, c_white, al_p);
                draw_sprite_ext(spr_cabo, 2 + ((c % 8 == 1) ? 7 : 0), grade_x + i * TL, grade_y + j * TL, 1, 1, 0, c_white, al_p);
            }
            else if (k == "poca")
            {
                // água emendada: superfície (linha clara) só onde não tem água em cima; embaixo é corpo cheio
                var wx = grade_x + i * TL, wy = grade_y + j * TL;
                if (editor_tem(i, j - 1, "poca")) desenha_rect_alfa(wx, wy, TL, TL, AGUA_COR, AGUA_ALFA * al_p + 0.06);
                else
                {
                    desenha_rect_alfa(wx, wy + 3, TL, TL - 3, AGUA_COR, AGUA_ALFA * al_p);
                    desenha_rect_alfa(wx, wy + 4, TL, 2, 0x7ec0ff, 0.22 * al_p);
                    desenha_rect_alfa(wx, wy + 3, TL, 1, 0xbfe4ff, 0.9 * al_p);
                }
            }
            else desenha_peca(floor(c / 8), c % 8, grade_x + i * TL, grade_y + j * TL, 1, al_p);
        }
    }
    // tijolos de fundo: por cima da pedra lisa (só aparecem se a pedra embaixo ainda for lisa)
    for (var j = 0; j < CRIADOR_LIN; j++)
    {
        for (var i = 0; i < CRIADOR_COL; i++)
        {
            if (dsf[j][i] < 0 || global.detalhes[dsf[j][i]].liga != "tijolo") continue;
            var ct = cache_det[j][i];
            if (!ct[2]) continue;                // a pedra embaixo deixou de ser lisa
            draw_sprite(global.detalhes[dsf[j][i]].spr, ct[0], grade_x + i * TL, grade_y + j * TL);
        }
    }
    var t = global.tempo_jogo;
    // célula sob o mouse: peça fantasma flutuando e cantoneiras que pulsam
    var cel = celula_sob_mouse();
    if (cel != undefined && !nomeando)
    {
        var cx = grade_x + cel[0] * TL;
        var cy = grade_y + cel[1] * TL;
        if (aba == 1)
        {
            // detalhe: mostra o tamanho todo (2 tiles) ou o detalhe que a borracha vai tirar
            var dq = (det_sel < 0) ? deco_em(cel[0], cel[1]) : canto_deco(cel[0], cel[1]);
            if (dq != undefined)
            {
                var dd = (det_sel < 0) ? dsf[dq[1]][dq[0]] : det_sel;
                var tt = tamanho_detalhe(dd);
                desenha_rect_alfa(grade_x + dq[0] * TL, grade_y + dq[1] * TL, tt[0] * TL, tt[1] * TL, (det_sel < 0) ? 0xff6b5e : 0x7cc4ff, 0.18 + 0.08 * sin(t * 8));
                if (det_sel >= 0) draw_sprite_ext(global.detalhes[det_sel].spr, global.detalhes[det_sel].icone, grade_x + dq[0] * TL, grade_y + dq[1] * TL, 1, 1, 0, c_white, 0.75);
            }
        }
        else
        {
            var cor_m = (sel < 0) ? 0xff6b5e : COR_SEL;
            desenha_rect_alfa(cx, cy, TL, TL, cor_m, 0.16 + 0.08 * sin(t * 8));
            if (sel >= 0) desenha_peca(sel, var_sel, cx, cy, 1, 0.6);
        }
        var press = mouse_check_button(mb_left) || mouse_check_button(mb_right) || pad_botao(gp_face1) || pad_botao(gp_face3);
        var of = press ? -1 : round(0.5 + 0.5 * sin(t * 8));
        var cl = 4;
        for (var q = 0; q < 4; q++)
        {
            var qx = (q % 2 == 0) ? cx - of : cx + TL + of - 1;
            var qy = (q < 2) ? cy - of : cy + TL + of - 1;
            var dx = (q % 2 == 0) ? 1 : -1, dy = (q < 2) ? 1 : -1;
            desenha_rect(qx, qy, 1, cl * dy, 0xffffff);
            desenha_rect(qx, qy, cl * dx, 1, 0xffffff);
            if (dx < 0) desenha_rect(qx - cl + 1, qy, cl, 1, 0xffffff);
            if (dy < 0) desenha_rect(qx, qy - cl + 1, 1, cl, 0xffffff);
        }
    }
    // "puf" das peças postas
    var novos = [];
    for (var q = 0; q < array_length(plops); q++)
    {
        var pp = plops[q];
        pp.t += DT * 3.2;
        if (pp.t >= 1) continue;
        array_push(novos, pp);
        var tam = TL + pp.t * 14;
        var px0 = grade_x + pp.i * TL + TL / 2 - tam / 2, py0 = grade_y + pp.j * TL + TL / 2 - tam / 2;
        var al = 1 - pp.t;
        desenha_rect_alfa(px0, py0, tam, 1, pp.c, al); desenha_rect_alfa(px0, py0 + tam - 1, tam, 1, pp.c, al);
        desenha_rect_alfa(px0, py0, 1, tam, pp.c, al); desenha_rect_alfa(px0 + tam - 1, py0, 1, tam, pp.c, al);
    }
    plops = novos;

    // paleta: o slot sob o mouse sobe um pouco, o da peça escolhida fica levantado e brilha, o clicado "aperta"
    var sob = slot_sob_mouse();
    var ordem = [];
    var esc_atual = escolhido();
    for (var s = 0; s <= n_slots(); s++) { if (slot_valor(s) != esc_atual) array_push(ordem, s); }
    for (var s = 0; s <= n_slots(); s++) { if (slot_valor(s) == esc_atual) array_push(ordem, s); }
    for (var o = 0; o < array_length(ordem); o++)
    {
        var s = ordem[o];
        var ps = slot_valor(s);
        anim_slot[s] = lerp(anim_slot[s], (s == sob) ? 1 : 0, 0.3);
        anim_ativo[s] = lerp(anim_ativo[s], (ps == esc_atual) ? 1 : 0, 0.25);
        pulso_slot[s] = max(0, pulso_slot[s] - DT * 7);
        var px = slot_x(s), py = slot_y(s);
        var lift = round(anim_slot[s] * 1 + anim_ativo[s] * 2 - pulso_slot[s] * 2);     // sobe pouco: não encosta na barra de cima
        var fundo = merge_color(0x1a1420, 0x2f4268, max(anim_slot[s] * 0.7, anim_ativo[s]));
        // quantos itens o slot guarda (R ou clicar de novo troca entre eles) e qual está escolhido
        var nv = 1, iv = -1;
        if (s > 0 && ps >= 0)
        {
            if (aba == 1)
            {
                var vs = global.detalhes[ps].vars;
                nv = max(1, array_length(vs));
                if (ps == base_det(det_sel)) iv = max(0, array_get_index(vs, det_sel));
            }
            else if (global.pecas[ps].k != "duto")             // duto: número automático, não tem o que trocar
            {
                nv = global.pecas[ps].nvar;
                if (ps == sel) iv = var_sel;
            }
        }
        if (lift > 0) desenha_rect_alfa(px + 1, py + 4, 24, 22, 0x000000, 0.4);

        desenha_rect(px, py - lift, 24, 24, 0x0e0a13);
        desenha_rect(px + 1, py - lift + 1, 22, 22, fundo);
        desenha_rect(px + 1, py - lift + 1, 22, 1, merge_color(fundo, 0xffffff, 0.2));
        desenha_rect(px + 1, py - lift + 22, 22, 1, merge_color(fundo, 0x000000, 0.35));
        if (s == 0) desenha_icone_editor(ICO.borracha, px + 12, py - lift + 12, 0xff6b5e);
        else if (ps == -3) desenha_texto(string(det_pag + 1) + "/" + string(det_paginas()) + " »", px + 12, py - lift + 13, 0x7cc4ff, "center", 8);
        else if (aba == 1)
        {
            // detalhe: cabe inteiro no slot (os de 2 tiles ficam pela metade)
            var dmos = (ps == base_det(det_sel)) ? det_sel : ps;                            // mostra a variante escolhida
            var dspr = global.detalhes[dmos].spr;
            var dw = sprite_get_width(dspr), dh = sprite_get_height(dspr);
            var de = 16 / max(dw, dh, 16);
            draw_sprite_ext(dspr, global.detalhes[dmos].icone, px + 12 - dw * de / 2, py - lift + 12 - dh * de / 2, de, de, 0, c_white, 1);
        }
        else
        {
            var e = global.pecas[ps].esc;
            desenha_peca(ps, (ps == sel) ? var_sel : 0, px + 12 - 8 * e, py - lift + 22 - 16 * e, e, 1);
        }
        // mais de um item no mesmo slot (R ou clicar de novo troca): quadradinhos em cima, o escolhido em dourado
        if (nv > 1)
        {
            var dl = (nv <= 5) ? 2 : 1;                      // até 5: quadradinhos de 2 px; mais que isso, de 1 px
            var dtot = nv * (dl + 1) - 1;
            var dx0 = px + 12 - floor(dtot / 2), dy0 = py - lift + 2;
            desenha_rect_alfa(dx0 - 1, dy0 - 1, dtot + 2, 4, 0x05080e, 0.7);
            for (var q = 0; q < nv; q++) desenha_rect(dx0 + q * (dl + 1), dy0, dl, 2, (q == iv) ? COR_SEL : COR_NSEL);
        }
        if (ps == esc_atual)
        {
            var br = (floor(t * 4) % 2 == 0) ? COR_SEL : 0xfff0d8;
            desenha_rect(px - 1, py - lift - 1, 26, 1, br); desenha_rect(px - 1, py - lift + 24, 26, 1, br);
            desenha_rect(px - 1, py - lift - 1, 1, 26, br); desenha_rect(px + 24, py - lift - 1, 1, 26, br);
            desenha_rect_alfa(px - 3, py - lift - 3, 30, 30, COR_SEL, 0.10 + 0.06 * sin(t * 5));
        }
    }
    // dica com o nome da peça sob o mouse
    if (sob >= 0 && !nomeando)
    {
        var nome_s = (sob == 0) ? "Borracha" : ((aba == 1) ? ((slot_valor(sob) == -3) ? trf("Mais detalhes (página {0} de {1})", det_pag + 1, det_paginas()) : global.detalhes[slot_valor(sob)].rotulo) : global.pecas[global.pecas_vis[sob - 1]].nome);
        var lw = largura_texto(nome_s, 9) + 10;
        var tx = clamp(mx + 8, 2, VW - lw - 2), ty = my + 12;
        desenha_rect(tx - 1, ty - 1, lw + 2, 15, 0x05080e);
        desenha_rect(tx, ty, lw, 13, 0x1d2940);
        desenha_texto(nome_s, tx + 5, ty + 7, COR_SEL, "left", 9);
    }

    // botões quadrados só com ícone: o sob o mouse sobe um pouco e acende; o clicado pisca
    var L = BOTAO_LADO;
    var bsob = botao_sob_mouse();
    for (var n = 0; n < array_length(botoes); n++)
    {
        var by = botao_y(n), bx = botao_x(n);
        anim_botao[n] = lerp(anim_botao[n], (n == bsob) ? 1 : 0, 0.3);
        pulso_botao[n] = max(0, pulso_botao[n] - DT * 6);
        var bh = anim_botao[n];
        var byy = by - round(bh * 2);
        desenha_rect_alfa(bx + 1, by + 3, L, L, 0x000000, 0.35);
        desenha_rect(bx, byy, L, L, (n == bsob) ? COR_SEL : 0x0e0a13);
        desenha_rect(bx + 1, byy + 1, L - 2, L - 2, merge_color(0x1a1420, 0x2f4268, bh));
        desenha_rect(bx + 1, byy + 1, L - 2, 1, merge_color(0x1a1420, 0xffffff, 0.2));
        if (pulso_botao[n] > 0) desenha_rect_alfa(bx, byy, L, L, 0xffffff, pulso_botao[n] * 0.5);
        var bcor = (n == bsob) ? COR_SEL : COR_SEL;
        if (botoes[n].acao == "salvar" || botoes[n].acao == "copiar") bcor = ed.validada ? 0x4ade80 : 0x5b6578;
        desenha_icone_editor(botoes[n].icone, bx + L / 2, byy + L / 2, bcor);
    }

    desenha_faces();

    // abas da paleta (Tab troca): também só ícone
    var asob = aba_sob_mouse();
    for (var n = 0; n < 2; n++)
    {
        var ax = aba_x, ay = aba_y(n);
        var at = (n == aba);
        desenha_rect(ax, ay, L, L, at ? COR_SEL : ((n == asob) ? 0x6a5f80 : 0x0e0a13));
        desenha_rect(ax + 1, ay + 1, L - 2, L - 2, at ? 0x2f4268 : merge_color(0x1a1420, 0x2f4268, (n == asob) ? 0.6 : 0));
        desenha_icone_editor((n == 0) ? ICO.pecas : ICO.detalhes, ax + L / 2, ay + L / 2, at ? COR_SEL : 0xb9b2cc);
    }

    // dica (tooltip) com o nome do botão ou da aba sob o mouse
    var dica = "";
    if (bsob >= 0) dica = tr(botoes[bsob].texto) + "  (" + botoes[bsob].tecla + ")";
    else if (asob >= 0) dica = tr((asob == 0) ? "Peças" : "Detalhes (só enfeite)") + "  (Tab)";
    if (dica != "" && !nomeando)
    {
        var dw = largura_texto(dica, 9) + 10;
        var dx = clamp(mx + 8, 2, VW - dw - 2), dy = my + 12;
        desenha_rect(dx - 1, dy - 1, dw + 2, 15, 0x05080e);
        desenha_rect(dx, dy, dw, 13, 0x1d2940);
        desenha_texto(dica, dx + 5, dy + 7, COR_SEL, "left", 9);
    }

    if (usando_controle())
    {
        if (aba == 1) desenha_dicas(268, [["@a", "pôr"], ["@x", "tirar"], ["@lb", ""], ["@rb", "detalhe"], ["@y", "variante"], ["@lt", ""], ["@rt", "face"], ["@select", "peças"], ["@start", "ações"], ["@b", "sair"]]);
        else desenha_dicas(268, [["@a", "pôr"], ["@x", "apagar"], ["@lb", ""], ["@rb", "peça"], ["@y", "variante"], ["@lt", ""], ["@rt", "face"], ["@select", "detalhes"], ["@start", "ações"], ["@b", "sair"]]);
    }
    else if (aba == 1) desenha_texto("DETALHES (só enfeite)  ·  Clique: pôr  ·  Botão direito: tirar  ·  Roda ou Q/E: trocar  ·  X: tirar todos da face  ·  Tab: peças", VW / 2, 268, 0x7cc4ff, "center", 7, VW - 8);
    else desenha_texto("Clique: pôr  ·  Botão direito: apagar  ·  Roda ou Q/E: trocar peça  ·  R: cor/direção  ·  1-6: face  ·  Tab: detalhes  ·  Esc: voltar", VW / 2, 268, 0x5e5870, "center", 7, VW - 8);

    // digitando o nome
    if (nomeando)
    {
        desenha_rect_alfa(0, 0, VW, VH, 0x05080e, 0.8);
        desenha_rect(110, 100, 260, 56, 0x1a1420);
        desenha_moldura(110, 100, 260, 56);
        desenha_texto("NOME DA FASE", VW / 2, 114, COR_SEL, "center", 11);
        desenha_texto(ed.nome + ((floor(global.tempo_jogo * 2) % 2 == 0) ? "_" : " "), VW / 2, 134, COR_SEL, "center", 14);
        if (usando_controle()) desenha_dicas(150, [["@dpad", "letra"], ["@a", "confirmar"], ["@b", "cancelar"]]);
        else desenha_texto("Enter: confirmar  ·  Esc: cancelar", VW / 2, 150, 0x5e5870, "center", 8);
    }

    // menu de ações do controle (Start)
    if (pad_menu_aberto && !nomeando)
    {
        desenha_rect_alfa(0, 0, VW, VH, 0x05080e, 0.7);
        var n_ac = array_length(botoes);
        var mw = 150, mh = 34 + n_ac * 20, mxx = (VW - mw) / 2, myy = (VH - mh) / 2 - 6;
        desenha_rect(mxx, myy, mw, mh, 0x1a1420);
        desenha_moldura(mxx, myy, mw, mh);
        desenha_texto("AÇÕES", VW / 2, myy + 13, COR_SEL, "center", 11);
        for (var n = 0; n < n_ac; n++)
        {
            var iy = myy + 30 + n * 20;
            var at = (n == pad_menu_cursor);
            if (at) desenha_rect_alfa(mxx + 8, iy - 1, mw - 16, 18, COR_SEL, 0.14);
            var icor = at ? COR_SEL : COR_SEL;
            if ((botoes[n].acao == "salvar" || botoes[n].acao == "copiar") && !ed.validada) icor = at ? 0xb8a24a : 0x5b6578;
            desenha_icone_editor(botoes[n].icone, mxx + 24, iy + 8, icor);
            desenha_texto(tr_mai(botoes[n].texto), mxx + 38, iy + 8.5, icor, "left", 9);
        }
        desenha_dicas(myy + mh + 12, [["@dpad", "escolher"], ["@a", "ok"], ["@b", "fechar"]]);
    }
}

#endregion
