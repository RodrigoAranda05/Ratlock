// ===== Room Start: prepara a fase que acabou de abrir =====
// Qualquer room que tenha um obj_player é jogável. As rooms só têm instâncias (paredes, guardas, caixas...);
// aqui montamos a grade de colisão e as listas a partir delas.

ajusta_tela();
corte_cam = [-1, -1, -1, -1];     // room nova: o corte do que fica fora da tela é refeito no fim do passo
if (global.trans.fase == "espera") { global.trans.fase = "entra"; global.trans.t = 1; }      // room nova aberta (menu, criador ou fase): clareia

// fase do criador: cria as instâncias a partir da grade antes de montar o resto
var _custom_info = undefined;
if (room == rm_custom && global.custom_atual != undefined) _custom_info = constroi_fase_custom();

// sem rato (menu): nada para montar
if (room == rm_menu || room == rm_criador || !instance_exists(obj_player))
{
    global.jogador = noone;
    exit;
}

// dados da fase: da lista (rm_fase_01...) ou padrão, para uma room de teste que não está na lista
global.fase_atual = array_get_index(global.salas, room);
global.info_fase = (global.fase_atual >= 0) ? global.fases[global.fase_atual] : fase_padrao(room);
if (_custom_info != undefined) global.info_fase = _custom_info;
if (global.estado == "title" || global.estado == "worlds" || global.estado == "select") global.estado = "play";

if (global.fase_nova)
{
    global.mortes_fase = 0; global.tempo_fase = 0; global.cabos_roidos = 0; global.chaves_soltas = 0;
    global.fase_nova = false;
}
global.cor_ativa = -1; global.cor_pendente = -1; global.alarme = false; global.luz_ligada = true; global.tem_chave = false;
global.particulas = []; global.relogio_laser = 0; global.energia = true;

monta_fase();

// fase-cubo: começa na face onde está o rato e centraliza a câmera nela
if (cubo_ativo()) { cubo_inicia(); ajusta_tela(); }
