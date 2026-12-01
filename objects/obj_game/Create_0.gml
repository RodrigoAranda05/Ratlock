// ===== obj_game: controlador do jogo =====
// Persistente: nasce na rm_menu e vive por todas as rooms. Ele só cuida do que não pertence a nenhum
// objeto: montar a fase quando a room abre e ditar a ordem em que o mundo anda a cada quadro.
// A lógica de cada coisa fica no objeto dela (obj_ventoinha, obj_laser, obj_caixa, obj_chave...).
//   scr_macros   -> TL, GW, GH, DT...          scr_globais -> variáveis globais (inicia_globais)
//   scr_fases    -> dados das fases            scr_colisao -> grade e colisão   scr_save -> progresso
//
// TESTAR UMA ROOM NOVA: pode colocar um obj_game nela e rodar direto; se já existe um (vindo do menu),
// o de dentro da room se destrói sozinho.

if (instance_number(obj_game) > 1)
{
    instance_destroy();
    exit;
}

persistent = true;
depth = -10000;

#region janela

gpu_set_texfilter(false);           // pixel perfeito, sem suavizar
window_set_size(JANELA_W, JANELA_H);
window_center();
display_set_gui_maximise(1, 1, 0, 0);    // GUI = janela inteira, 1 unidade = 1 pixel (sem deslocamento)
// A tela do jogo (application_surface) é desenhada por NÓS no Post Draw (Draw_77), ocupando a janela
// inteira. Deixar o GameMaker desenhar sozinho esticava/deslocava a imagem.
application_surface_draw_enable(false);
global.tela_w = JANELA_W; global.tela_h = JANELA_H;     // tamanho da janela usado na última arrumação
randomize();

// Arruma câmera, surface e GUI para o tamanho ATUAL da janela (chamado no Room Start e sempre que a
// janela muda de tamanho, pelo Post Draw). A room inteira é desenhada direto no tamanho da janela, sem
// suavização (pixel art nítida). Com a janela num múltiplo de 352x192 (a fase 22x12) cada pixel do jogo
// vira um quadrado exato (pixel-perfect); menus e rooms de outro tamanho enchem a janela do mesmo jeito.
ajusta_tela = function()
{
    global.colunas = ceil(room_width / TL);
    global.linhas = ceil(room_height / TL);
    var ww = max(1, window_get_width());
    var wh = max(1, window_get_height());
    global.tela_w = ww; global.tela_h = wh;
    view_enabled = true;
    view_visible[0] = true;
    camera_set_view_pos(view_camera[0], 0, 0);
    camera_set_view_size(view_camera[0], room_width, room_height);
    // fase-cubo: a câmera mostra só a face atual (scr_cubo)
    if (cubo_ativo()) cubo_camera(ww, wh);
    // a fase enche a janela inteira, sem faixas. Nas janelas da lista (múltiplos de 352x192) a
    // ampliação é inteira e os pixels saem perfeitos; em tela cheia ela estica só um pouquinho.
    var pw = ww, ph = wh;
    view_xport[0] = 0;
    view_yport[0] = 0;
    view_wport[0] = pw;
    view_hport[0] = ph;
    global.porta_jogo = [view_xport[0], view_yport[0], pw, ph];
    surface_resize(application_surface, ww, wh);
    // GUI cobrindo a janela inteira a partir do canto (0,0). Com display_set_gui_size o GameMaker
    // encaixava a GUI na proporção da surface e ela ficava deslocada (faixa sem véu na esquerda).
    display_set_gui_maximise(1, 1, 0, 0);
}

#endregion


#region inicialização

inicia_globais();
carrega_fases();
carrega_save();
carrega_pecas();
carrega_custom();
instance_create_depth(0, 0, -10000, obj_ui);
instance_create_depth(0, 0, -10001, obj_criador);

#endregion


#region montar a fase

// Pintar pedra no Room Editor: crie uma layer de tiles chamada tl_pedra com o tileset ts_pedra e pinte com QUALQUER tile.
// Ao abrir a fase, cada tile pintado vira pedra na grade (colisão) e o jogo troca o desenho pelo bloco certo
// (teto, chão, parede, canto ou ligação), olhando os vizinhos, inclusive as pedras que são objetos. O tile 0 do tileset é o vazio.
junta_tiles_pedra = function()
{
    if (!layer_exists("tl_pedra")) return;
    var _mapa = layer_tilemap_get_id("tl_pedra");
    if (_mapa == -1) return;
    var _cols = min(tilemap_get_width(_mapa), GW);
    var _lins = min(tilemap_get_height(_mapa), GH);
    var _pintados = [];
    for (var j = 0; j < _lins; j++)
    {
        for (var i = 0; i < _cols; i++)
        {
            if (tile_get_index(tilemap_get(_mapa, i, j)) == 0) continue;
            if (global.grade[j][i] == ".") global.grade[j][i] = "S";
            array_push(_pintados, [i, j]);
        }
    }
    for (var k = 0; k < array_length(_pintados); k++)
    {
        var c = _pintados[k][0];
        var l = _pintados[k][1];
        var _q = quadro_pedra(c, l);
        if (_q >= 46) _q = 20;                              // tijolos (46-49) só existem no spr_pedra, não no tileset
        tilemap_set(_mapa, 1 + _q, c, l);                   // +1: o tile 0 é o vazio
    }
}

// Pedras-objeto (obj_pedra) viram tiles: o bloco de cada uma é escolhido UMA vez aqui e vai para um tilemap.
// Antes cada pedra se desenhava sozinha a cada quadro olhando os 8 vizinhos (milhares de pedras por fase-cubo),
// e isso derrubava o FPS. Desenhar um tilemap é quase de graça.
pedras_em_tiles = function()
{
    if (instance_number(obj_pedra) == 0) return;
    var _camada = layer_create(51, "tl_pedra_auto");       // logo atrás das outras células (depth 50)
    var _mapa = layer_tilemap_create(_camada, 0, 0, ts_pedra, GW, GH);
    with (obj_pedra)
    {
        if (object_index == obj_pedra && coluna >= 0 && coluna < GW && linha >= 0 && linha < GH)
        {
            quadro = quadro_pedra(coluna, linha);
            // os blocos do tileset (0-45) vão para o tilemap; os com tijolos (46-49) a pedra mesma desenha (já sabe o quadro)
            if (quadro < 46)
            {
                tilemap_set(_mapa, 1 + quadro, coluna, linha);                     // +1: o tile 0 é o vazio
                visible = false;                                                    // não roda mais o Draw
            }
        }
    }
}

// chamado no Room Start: com as instâncias da room criadas, monta a grade e as listas do jogo
monta_fase = function()
{
    // grade de colisão: cada célula devolve o símbolo do seu objeto
    global.grade = [];
    global.mapa_vento = [];
    for (var j = 0; j < GH; j++)
    {
        var fileira_grade = [];
        var fileira_vento = [];
        for (var i = 0; i < GW; i++)
        {
            array_push(fileira_grade, ".");
            array_push(fileira_vento, "");
        }
        array_push(global.grade, fileira_grade);
        array_push(global.mapa_vento, fileira_vento);
    }
    with (obj_celula)
    {
        if (coluna >= 0 && coluna < GW && linha >= 0 && linha < GH) global.grade[linha][coluna] = simbolo;
    }

    // pedras pintadas no Room Editor (layer de tiles "tl_pedra"): entram na grade e escolhem o bloco pelos vizinhos
    junta_tiles_pedra();
    pedras_em_tiles();

    // listas que os outros objetos consultam
    global.caixas = [];    with (obj_caixa) array_push(global.caixas, id);
    global.cabos = [];     with (obj_cabo) array_push(global.cabos, id);
    global.lampadas = [];  with (obj_lampada) array_push(global.lampadas, id);
    global.barris = [];    with (obj_barril) array_push(global.barris, id);
    global.dutos = [];     with (obj_duto) array_push(global.dutos, id);
    global.inimigos = [];  with (obj_inimigo) array_push(global.inimigos, id);
    global.queijos = [];   with (obj_queijo) array_push(global.queijos, id);
    global.chave = noone;  with (obj_chave) global.chave = id;
    global.morcegos = [];  with (obj_morcego) array_push(global.morcegos, id);

    // Tutorial-Celeste: se a fase tem uma dica de morcego configurada e ninguém
    // colocou um morcego no editor, cria um automaticamente a 6 tiles à frente
    // do rato, grudado no teto (ou flutuando a 3 tiles do chão, se não houver teto).
    var _dica_fase = "";
    if (variable_struct_exists(global.info_fase, "dica_morcego")) _dica_fase = global.info_fase.dica_morcego;
    if (_dica_fase != "" && array_length(global.morcegos) == 0 && instance_exists(global.jogador))
    {
        var _px = global.jogador.x + global.jogador.w * 0.5;
        var _py = global.jogador.y + global.jogador.h;
        var _dir = 1;                                            // procura primeiro para a direita
        var _ci = floor(_px / TL) + 6 * _dir;
        if (_ci < 2 || _ci > GW - 3) { _dir = -_dir; _ci = floor(_px / TL) + 6 * _dir; }
        _ci = clamp(_ci, 2, GW - 3);
        var _base_lin = floor(_py / TL);
        // procura um teto próximo (de -4 a +2 linhas): célula vazia com parede logo acima
        var _cj = -1;
        for (var _dj = -4; _dj <= 2; _dj++)
        {
            var _lj = _base_lin + _dj;
            if (_lj < 1 || _lj >= GH - 1) continue;
            if (tile_em(_ci, _lj) == "." && tile_em(_ci, _lj - 1) != ".")
            {
                _cj = _lj;
                break;
            }
        }
        if (_cj == -1) _cj = clamp(_base_lin - 3, 1, GH - 2);
        var _mcg = instance_create_layer(_ci * TL, _cj * TL, "Instances", obj_morcego);   // canto da célula, como na room
        array_push(global.morcegos, _mcg);
    }

    // cada peça que precisa da grade pronta se prepara sozinha
    global.plat_span = [];
    for (var j = 0; j < GH; j++)
    {
        var fileira_span = [];
        for (var i = 0; i < GW; i++) array_push(fileira_span, [0, TL]);
        array_push(global.plat_span, fileira_span);
    }
    with (obj_cano) liga();                 // emenda os canos vizinhos
    with (obj_plataforma) liga();           // ponta, meio ou solta
    // fios automáticos: de cada caixa de energia um fio sobe até o teto e outro desce até o chão (só desenho)
    with (obj_cabo)
    {
        for (var j = linha - 1; j >= 0 && tile_em(coluna, j) == "."; j--) instance_create_layer(coluna * TL, j * TL, "Instances", obj_fio);
        for (var j = linha + 1; j < GH && tile_em(coluna, j) == "."; j++) instance_create_layer(coluna * TL, j * TL, "Instances", obj_fio);
    }
    with (obj_ventoinha) prepara();         // marca a zona de vento
    vento_prepara_lista();                  // os fios de vento que aparecem (desenha_vento)
    agua_prepara();                         // lagos: superfícies com ondas (scr_agua)
    // fase que começa sem energia: todos os cabos estão desligados
    if (array_length(global.cabos) > 0)
    {
        var _todos_off = true;
        for (var q = 0; q < array_length(global.cabos); q++) if (!global.cabos[q].roido) _todos_off = false;
        if (_todos_off) global.luz_ligada = false;
    }
    // botão marcado como "comeca_ativo": só o primeiro (na ordem de criação) vale
    with (obj_botao)
    {
        if (comeca_ativo && global.cor_ativa < 0) { global.cor_ativa = cor; global.cor_pendente = cor; }
    }
    with (obj_duto) prepara();              // liga cada duto ao seu par
    with (obj_inimigo) prepara_patrulha();  // até onde o chão é reto

    instance_create_depth(0, 0, -10, obj_luz);
}

#endregion


#region o mundo anda (chamado no End Step, depois que o rato se moveu)

// ordem do quadro: dutos -> inimigos -> mundo -> contadores -> espinhos -> chave -> porta
// ---------- não desenhar o que está fora da tela ----------
// O GameMaker roda o Draw de toda instância visível, mesmo fora da câmera. Nas fases-cubo a room tem as 6 faces
// e só uma aparece: os objetos que só enfeitam ou ficam parados são escondidos quando estão longe da câmera.
// Só recalcula quando a câmera muda (troca de face, room nova).
corte_cam = [-1, -1, -1, -1];
corte_objs = [obj_detalhe, obj_tijolo, obj_espinho, obj_fio, obj_cabo, obj_portao, obj_plataforma, obj_duto, obj_queijo, obj_lampada];   // (a água tem o seu próprio corte)
atualiza_corte = function()
{
    var cam = view_camera[0];
    var cx = camera_get_view_x(cam), cy = camera_get_view_y(cam), cw = camera_get_view_width(cam), ch = camera_get_view_height(cam);
    if (cx == corte_cam[0] && cy == corte_cam[1] && cw == corte_cam[2] && ch == corte_cam[3]) return;
    corte_cam = [cx, cy, cw, ch];
    var m = 64;                                  // folga: peças maiores que um tile e o começo do giro do cubo
    var x0 = cx - m, y0 = cy - m, x1 = cx + cw + m, y1 = cy + ch + m;
    for (var k = 0; k < array_length(corte_objs); k++)
    {
        with (corte_objs[k]) visible = (x >= x0 && x <= x1 && y >= y0 && y <= y1);
    }
}

passo_fase = function()
{
    var p = global.jogador;
    if (p.morto) return;
    // pausa de impacto (hitstop): o mundo para por um instante
    if (global.congela > 0) { global.congela -= DT; return; }
    if (cubo_ativo()) cubo_passo();         // fase-cubo: o rato (e a chave) passam de uma face para outra
    p.verifica_dutos();
    with (obj_inimigo) atualiza();
    passo_mundo();
    global.tempo_fase += DT;
    global.tempo_total += DT;
    if (p.toca_espinho()) p.morre();
    if (instance_exists(global.chave)) global.chave.atualiza();
    with (obj_porta) atualiza();
}

// lasers, queijos, botões, cor ativa, caixas, câmeras e poças
passo_mundo = function()
{
    global.relogio_laser += DT;
    with (obj_laser) atualiza();
    with (obj_queijo) atualiza();
    with (obj_botao) atualiza();
    troca_cor_pendente();
    with (obj_caixa) atualiza();
    with (obj_camera) atualiza();

    // poças ficam eletrificadas enquanto houver cabo ligado
    global.energia = false;
    for (var q = 0; q < array_length(global.cabos); q++)
    {
        if (!global.cabos[q].roido) global.energia = true;
    }
    with (obj_poca) atualiza();
}

// um botão foi apertado: troca a cor ativa, mas só se ninguém estiver dentro do que vai fechar.
// cor_pendente -2 = o botão da cor ativa foi apertado de novo: os blocos dela somem (nenhuma cor ativa).
troca_cor_pendente = function()
{
    if (global.cor_pendente == -2)
    {
        global.cor_pendente = -1;
        if (global.cor_ativa < 0) return;
        global.cor_ativa = -1;
        toca_som("snd_botao");
        toca_som("snd_cor", 0.5, 0.8);
        return;
    }
    if (global.cor_pendente < 0 || global.cor_pendente == global.cor_ativa) return;
    var p = global.jogador;
    var ocupado = false;
    if (tile_sobreposto(p, ocupa_portao_pendente) != undefined) ocupado = true;
    for (var k = 0; k < array_length(global.caixas); k++)
    {
        if (tile_sobreposto(global.caixas[k], ocupa_portao_pendente) != undefined) ocupado = true;
    }
    if (!ocupado)
    {
        global.cor_ativa = global.cor_pendente;
        toca_som("snd_botao");
        toca_som("snd_cor", 0.5);
        var nomes = ["vermelhas", "azuis", "verdes", "amarelas"];
        mostra_aviso(trf("Blocos {0} ativos", tr(nomes[global.cor_ativa])), 2);
    }
}

#endregion
