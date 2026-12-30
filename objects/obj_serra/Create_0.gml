// ===== obj_serra: serra circular que vai e volta =====
// Anda reto até bater numa parede ou caixa e volta. Mata o rato e desmonta o esqueleto que encostar.
// VARIÁVEL DA ROOM: eixo (0 vai e volta na horizontal, 1 na vertical)
cx = x + 8;              // centro da serra
cy = y + 8;
sentido = 1;
vel = 55;
giro = 0;
depth = 10;
trilho = undefined;     // por onde ela passa (desenha a fenda): calculado no 1º quadro, com a fase já montada

atualiza = function()
{
    var dx = (eixo == 1) ? 0 : 1, dy = (eixo == 1) ? 1 : 0;
    if (trilho == undefined)
    {
        var a = 0, b = 0;
        while (a < 40 * TL && !armadilha_bate({x: cx - 6 - dx * (a + 1), y: cy - 6 - dy * (a + 1), w: 12, h: 12})) a++;
        while (b < 40 * TL && !armadilha_bate({x: cx - 6 + dx * (b + 1), y: cy - 6 + dy * (b + 1), w: 12, h: 12})) b++;
        trilho = [cx - dx * a, cy - dy * a, cx + dx * b, cy + dy * b];
    }
    var passo = vel * DT * sentido;
    var nx = cx + dx * passo, ny = cy + dy * passo;
    if (armadilha_bate({x: nx - 6, y: ny - 6, w: 12, h: 12})) { sentido = -sentido; faiscas(cx + dx * sentido * -7, cy + dy * sentido * -7, 3); }
    else { cx = nx; cy = ny; }
    giro += DT * 14;
    armadilha_acerta({x: cx - 6, y: cy - 6, w: 12, h: 12});
}
