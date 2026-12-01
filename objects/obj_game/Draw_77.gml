// ===== Post Draw: desenha a tela do jogo na janela inteira =====
// A application_surface já tem o tamanho da janela (veja ajusta_tela): a cópia é 1:1, sem suavização.
var _ww = window_get_width();
var _wh = window_get_height();
if (_ww <= 0 || _wh <= 0) exit;
if (_ww != global.tela_w || _wh != global.tela_h) ajusta_tela();      // janela mudou: arruma para o próximo quadro

draw_clear(c_black);
gpu_set_texfilter(false);
gpu_set_blendenable(false);
// tremida de tela: desloca a imagem em pixels inteiros do jogo (some sozinha)
var _tx = 0, _ty = 0;
if (global.treme > 0)
{
    global.treme = max(0, global.treme - delta_time / 1000000 * 3);
    var _k = max(1, floor(view_wport[0] / max(1, camera_get_view_width(view_camera[0]))));
    var _n = ceil(global.treme * 2);
    _tx = irandom_range(-_n, _n) * _k; _ty = irandom_range(-_n, _n) * _k;
}
draw_surface_stretched(application_surface, _tx, _ty, _ww, _wh);       // mesmo tamanho: 1:1 (durante um redimensionamento, estica)
gpu_set_blendenable(true);
// faixas pretas em volta da área do jogo (a ampliação é inteira, então pode sobrar janela)
if (variable_global_exists("porta_jogo"))
{
    var _p = global.porta_jogo;
    draw_set_colour(c_black);
    if (_p[0] > 0) { draw_rectangle(0, 0, _p[0] - 1, _wh, false); draw_rectangle(_p[0] + _p[2], 0, _ww, _wh, false); }
    if (_p[1] > 0) { draw_rectangle(0, 0, _ww, _p[1] - 1, false); draw_rectangle(0, _p[1] + _p[3], _ww, _wh, false); }
    draw_set_colour(c_white);
}
if (cubo_ativo()) cubo_desenha_giro();                              // fase-cubo: giro entre as faces
