// ===== obj_ejetor_pedra: bloco que solta uma bola de pedra que sai rolando =====
// Bloco fixo (filho do obj_caixa). Solta uma pedra por vez: ela rola (cai nos buracos) até bater numa parede
// ou caixa e quebra em pedaços; aí o ejetor solta outra. Mata o rato e desmonta o esqueleto no caminho.
// VARIÁVEIS DA ROOM: direcao (0 direita, 2 esquerda), atraso (segundos antes da 1ª pedra)
event_inherited();
x = xstart; y = ystart; w = TL; h = TL;
x_inicial = x; y_inicial = y;
depth = 12;
if (direcao != 2) direcao = 0;
espera = 1 + atraso;
pedra = undefined;       // {x, y (centro), vy, giro}
recuo = 0;
move = function(_dx, _dy) { return true; }
poeira_arrasto = function(_d) { }

atualiza = function()
{
    var s = (direcao == 2) ? -1 : 1;
    recuo = max(0, recuo - DT * 4);
    if (pedra == undefined)
    {
        espera -= DT;
        if (espera <= 0)
        {
            pedra = {x: x + 8 + s * 14, y: y + 10, vy: 0, giro: 0};
            if (armadilha_bate({x: pedra.x - 5, y: pedra.y - 5, w: 10, h: 10}, id)) { pedra = undefined; espera = 1; return; }
            recuo = 1;
            toca_som("snd_porta", 0.5, 0.7);
        }
        return;
    }
    // cai com a gravidade e rola para frente
    pedra.vy = min(pedra.vy + 900 * DT, 400);
    var ny = pedra.y + pedra.vy * DT;
    if (armadilha_bate({x: pedra.x - 5, y: ny - 5, w: 10, h: 10}, id)) pedra.vy = 0;
    else pedra.y = ny;
    var nx = pedra.x + s * 80 * DT;
    pedra.giro -= s * 80 * DT / 6 * 57.3;
    var r = {x: nx - 5, y: pedra.y - 5, w: 10, h: 10};
    armadilha_acerta(r);
    if (armadilha_bate(r, id) || pedra.y > room_height + 16)
    {
        // bateu: quebra
        quebra_pedra(pedra.x + s * 5, pedra.y, 14);
        efeito_fumaca(pedra.x + s * 4, pedra.y);
        toca_som("snd_pouso", 0.8, 0.6);
        pedra = undefined;
        espera = 1.5;
        return;
    }
    pedra.x = nx;
    if (pedra.vy == 0 && random(1) < DT * 12) poeira(pedra.x - s * 4, pedra.y + 5, -s, 1);
}
