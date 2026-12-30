// em pé (0), girando (1) e deitada (2)
draw_sprite(spr_alavanca, puxada ? ((anim < 0.5) ? 1 : 2) : 0, x, y);
