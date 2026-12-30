// ===== obj_bloco_sombra: bloco que só existe no escuro =====
// É um bloco fixo (filho do obj_caixa: sólido para o rato, as caixas e os inimigos). Olha a luz do próprio
// lugar a cada quadro: no escuro aparece, com luz some. Quando some, fica só o contorno
// pontilhado. Só volta a aparecer quando não tem ninguém (rato, esqueleto, caixa) dentro do espaço dele.
event_inherited();
casa_x = xstart; casa_y = ystart;
w = TL; h = TL;
x = casa_x; y = casa_y;
x_inicial = x; y_inicial = y;
depth = 16;
de_luz = false;
ativo = true;
brilho = 0;              // 0 a 1: pisca quando aparece
move = function(_dx, _dy) { return true; }
poeira_arrasto = function(_d) { }

atualiza = function()
{
    var luz = iluminado(casa_x + 8, casa_y + 8, 1);
    var deve = de_luz ? luz : !luz;
    brilho = max(0, brilho - DT * 3);
    if (!deve && ativo)
    {
        ativo = false;
        x = -10000;                         // fora da sala: ninguém bate mais nele
        part(casa_x + 8, casa_y + 8, 0, -20, 0.4, 0, "a", de_luz ? 0xffeb57 : 0x5a3c8c);
    }
    else if (deve && !ativo)
    {
        // só volta se o espaço estiver livre (senão prendia quem está dentro)
        var r = {x: casa_x, y: casa_y, w: TL, h: TL};
        var livre = !(instance_exists(global.jogador) && retangulos_batem(r, global.jogador));
        for (var k = 0; k < array_length(global.inimigos); k++) if (instance_exists(global.inimigos[k]) && retangulos_batem(r, global.inimigos[k])) livre = false;
        for (var k = 0; k < array_length(global.caixas); k++) if (global.caixas[k] != id && instance_exists(global.caixas[k]) && retangulos_batem(r, global.caixas[k])) livre = false;
        if (livre) { ativo = true; x = casa_x; brilho = 1; }
    }
}
