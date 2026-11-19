// cada face com um véu bem leve da sua cor (ajuda a perceber que se está em outro lado do cubo)
var c = global.cubo;
if (c.quantas <= 1) exit;
for (var f = 0; f < 6; f++)
{
    var fc = c.faces[f];
    if (!fc.existe) continue;
    desenha_rect_alfa(fc.ox, fc.oy, c.W, c.H, fc.cor, 0.10);
}
