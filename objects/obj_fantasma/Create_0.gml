// ===== obj_fantasma: o fantasma que ronda o escuro =====
// Só existe onde está escuro. Flutua de um lado para o outro (atravessando paredes) perto de onde foi
// colocado, sem perseguir o rato: um obstáculo de timing. Quando chega na beirada da luz ele dá meia-volta,
// e se a luz chegar em cima dele ele some (não mata). Cada tocha apagada aumenta a área que ele pode rondar.
// Encostou no rato (visível), o rato morre.
casa_x = x + 8;
cx = casa_x;
cy = y + 8;
w = 10;
h = 12;
alfa = 0;
face = (random(1) < 0.5) ? 1 : -1;
bob = random(10);
vel = 26;
alcance = 6 * TL;        // até onde ronda, para cada lado da casa
depth = -20;             // por cima do escuro (obj_luz), para ser visto

atualiza = function()
{
    var no_escuro = global.fase_escura && !iluminado(cx, cy, 1);
    alfa += ((no_escuro ? 0.85 : 0) - alfa) * min(1, DT * 4);
    if (!no_escuro) return;                  // na luz não existe: fica parado esperando o escuro voltar
    bob += DT * 3;
    // anda; na beirada da luz, no fim da ronda ou na borda da sala, vira
    var nx = cx + face * vel * DT;
    if (iluminado(nx + face * 8, cy, 1) || abs(nx - casa_x) > alcance || nx < 8 || nx > room_width - 8) face = -face;
    else cx = nx;
    var p = global.jogador;
    if (alfa > 0.55 && instance_exists(p) && retangulos_batem({x: cx - w / 2, y: cy + sin(bob) * 2 - h / 2, w: w, h: h}, p)) p.morre();
    if (random(1) < DT * 4) part(cx + (random(1) - 0.5) * 10, cy + 6, 0, 8, 0.6, -10, "a", 0x7f90bd);
}
