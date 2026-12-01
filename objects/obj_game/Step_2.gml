// ===== End Step: o mundo anda depois que o rato se moveu (o obj_player roda no Step) =====
global.tempo_jogo += DT;
global.piscada = max(0, global.piscada - DT);
global.aviso_tempo -= DT;

if (global.estado == "play" && !global.pausa && cubo_girando())
{
    cubo_passo_giro();          // fase-cubo: o cubo está girando, o mundo espera
}
else if (global.estado == "play" && !global.pausa && instance_exists(global.jogador) && !transicao_saindo())
{
    passo_fase();
    if (!global.cheat) global.stats.tempo += DT;
    global.tempo_gravar -= DT;
    // guarda tempo e mortes de vez em quando (gravar no disco dá um soluço: a cada 60 s; fim de fase e saída já gravam)
    if (global.tempo_gravar <= 0) { global.tempo_gravar = 60; grava_save(); }
}
else if (global.estado == "clear")
{
    global.tempo_tela += DT;
    if (global.modo == "challenge" && global.tempo_tela > 1.3) proxima_fase();
}
else global.tempo_tela += DT;

// esconde o que está longe da câmera (só refaz quando a câmera muda)
if (room != rm_menu && room != rm_criador) atualiza_corte();
else corte_cam = [-1, -1, -1, -1];
