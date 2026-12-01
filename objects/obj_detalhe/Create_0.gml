// ===== obj_detalhe: enfeite do plano de fundo (spr_det_*) =====
// Só desenha: não entra na grade de colisão nem interfere no jogo. O criador de fases cria com
// {sprite_index, image_index, det (índice em global.detalhes), inf (info_detalhe)}; a animação fica no Draw.
depth = 95;             // atrás das peças, das pedras e do véu de cor da face (obj_cubo, 90)
image_speed = 0;
if (!variable_instance_exists(id, "det")) det = -1;
// tijolos de fundo ficam na frente das pedras (eles vão em cima do bloco liso)
if (det >= 0 && global.detalhes[det].liga == "tijolo") depth = 49;
if (!variable_instance_exists(id, "inf")) inf = {ancora_y: y, fase: x * 0.07, chao: y + 64, esq: x, dir: x + 16};
