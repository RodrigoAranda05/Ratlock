// ===== obj_tijolo: tijolos de fundo em cima de um bloco liso de pedra (o miolo, sem nenhum lado de piso) =====
// Ponha à mão na room, em cima da pedra. Só enfeite: não entra na grade nem muda o jogo.
// O desenho (um dos 4 quadros) é sorteado pela posição, de dois em dois tiles, para os tijolos cortados emendarem.
depth = 49;             // na frente das pedras (50)
image_speed = 0;
var _col = floor(x / 16), _lin = floor(y / 16);
var _v = sin(floor(_col / 2) * 13.7 + _lin * 91.3) * 43758.5453;
_v -= floor(_v);
image_index = ((_v < 0.5) ? 0 : 2) + (_col mod 2);
