// ===== obj_slime: slime grudado num bloco que serve de cama elástica (o "cogumelo" dos jogos clássicos) =====
// Fica parado: não cai e não dá para empurrar (é um filho do obj_caixa só para ser sólido para o rato,
// as caixas e os inimigos). Pode ficar no chão, no teto ou numa parede; o lado de fora dele joga para longe:
//   chão: quem cai em cima quica para cima (o rato segurando o pulo vai mais alto; caixa, ossos e chave também)
//   teto: quem bate a cabeça é jogado para baixo
//   parede: quem encosta é jogado para o lado oposto (e um pouco para cima)
// O bloco em que ele está grudado fica sujo de gosma, e ele pinga de vez em quando.
// VARIÁVEL DA ROOM: lado (0 chão, 1 teto, 2 parede à esquerda dele, 3 parede à direita dele)
event_inherited();
var cx = xstart, cy = ystart;
switch (lado)
{
    case 1:  w = 14; h = 9;  x = cx + 1;      y = cy;           break;
    case 2:  w = 9;  h = 14; x = cx;          y = cy + 1;       break;
    case 3:  w = 9;  h = 14; x = cx + TL - w; y = cy + 1;       break;
    default: w = 14; h = 9;  x = cx + 1;      y = cy + TL - h;  lado = 0; break;
}
x_inicial = x; y_inicial = y;
depth = -2;
quica = true;              // o obj_caixa, a chave e o obj_player olham isto
amassa = 0;                // 0 a 1: achatado depois de alguém quicar (volta sozinho)
gota_t = random(1.5);
fase_anim = random(12);

// gosma no bloco em que está grudado: manchas fixas na face do bloco (sorteio fixo pela posição, para não
// mexer no random do jogo): [posição ao longo da face, quanto escorre para dentro do bloco]
gosma = [];
for (var i = -2; i < 18; i++)
{
    var hsh = (i * 73 + cx * 7 + cy * 13 + i * i * 5) mod 23;
    if (hsh < 6) continue;
    array_push(gosma, [i, 1 + (hsh mod 3) + ((hsh > 19) ? 2 : 0)]);
}

// não sai do lugar: nem empurrado nem caindo
move = function(_dx, _dy) { return true; }
poeira_arrasto = function(_d) { }
atualiza = function()
{
    amassa = max(0, amassa - DT * 4);
    gota_t -= DT;
    if (gota_t <= 0)
    {
        gota_t = 1.2 + random(1.8);
        // pinga para baixo de onde dá (no teto e nas paredes pinga da beirada de baixo)
        var gx = x + 2 + random(w - 4);
        var gy = y + h - 1;
        if (lado == 0) { gx = (random(1) < 0.5) ? x : x + w - 1; gy = y + h - 2; }
        part(gx, gy, 0, 10, 0.6, 300, "a", 0x33984b);
    }
}

// alguém quicou: achata, espirra gosma e faz barulho
pisado = function(_forca)
{
    amassa = 1;
    toca_som("snd_pouso", 0.5, 1.5);
    var bx = x + w / 2, by = y + h / 2, dx = 0, dy = -1;
    if (lado == 0) by = y + 1;
    if (lado == 1) { by = y + h - 1; dy = 1; }
    if (lado == 2) { bx = x + w - 1; dx = 1; dy = 0; }
    if (lado == 3) { bx = x + 1; dx = -1; dy = 0; }
    for (var i = 0; i < 6; i++)
    {
        var sx = (dx == 0) ? (random(1) - 0.5) * 90 : dx * (40 + random(70)) * _forca;
        var sy = (dy == 0) ? -(20 + random(50)) : dy * (40 + random(70)) * _forca;
        part(bx + (random(1) - 0.5) * ((dx == 0) ? w : 2), by + (random(1) - 0.5) * ((dy == 0) ? h : 2), sx, sy, 0.5 + random(0.3), 380, "a", (random(1) < 0.5) ? 0x5ac54f : 0x33984b);
    }
}
