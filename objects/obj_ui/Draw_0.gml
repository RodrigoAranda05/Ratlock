// ===== mundo: vento, partículas e flash (coordenadas da room) =====
if (room != rm_menu && instance_exists(obj_player))
{
    desenha_vento();
    if (global.config.particulas && array_length(global.particulas) > 0)
    {
        // primeiro todos os brilhos (um modo de mistura só), depois o resto
        gpu_set_blendmode(bm_add);
        for (var q = 0; q < array_length(global.particulas); q++) desenha_particula(global.particulas[q], 0);
        gpu_set_blendmode(bm_normal);
        for (var q = 0; q < array_length(global.particulas); q++) desenha_particula(global.particulas[q], 1);
        draw_set_alpha(1);
        draw_set_colour(c_white);
    }
    if (global.piscada > 0 && global.config.flash) desenha_rect_alfa(0, 0, room_width, room_height, 0xffffff, global.piscada * 0.5);
}
