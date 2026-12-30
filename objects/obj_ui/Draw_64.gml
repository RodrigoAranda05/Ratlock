// ===== GUI: HUD e menus em alta resolução =====
// O layout é 480x272 (VW x VH); a matriz amplia para a janela e o texto sai com a resolução da janela.
gui_comeca();
if (global.carregando) { desenha_carregamento(); gui_termina(); exit; }      // abrindo o jogo
if (room != rm_menu && instance_exists(obj_player)) desenha_hud();
else if (instance_exists(obj_cela)) with (obj_cela) desenha_hud_cela();
desenha_menus();
if (global.pausa) desenha_pause_menu();
if (global.config.fps) desenha_fps();            // CONFIGURAÇÕES > Mostrar FPS
gui_termina();
if (room != rm_criador) desenha_transicao();      // no editor ela é desenhada pelo obj_criador (por cima dos ícones)
