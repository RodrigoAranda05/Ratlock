// ===== obj_fogo: bico que solta um jato de fogo curto, ligando e desligando =====
// Bloco fixo (filho do obj_caixa). Ciclo: apagado, avisa (faísca no bico), jato de fogo. O jato vai até
// 2 blocos (menos se bater antes numa parede ou caixa). Mata o rato e desmonta o esqueleto que encostar.
// VARIÁVEIS DA ROOM: direcao (0 direita, 1 baixo, 2 esquerda, 3 cima), atraso (segundos de defasagem)
event_inherited();
x = xstart; y = ystart; w = TL; h = TL;
x_inicial = x; y_inicial = y;
depth = 12;
t_ciclo = -atraso;
desligado = 1.6;
aviso = 0.5;
aceso = 1.4;
alcance = 0;             // até onde o fogo vai agora (px)
move = function(_dx, _dy) { return true; }
poeira_arrasto = function(_d) { }

// o retângulo do jato com comprimento _c
jato = function(_c)
{
    var v = dir_vetor(direcao);
    if (v[0] > 0) return {x: x + TL, y: y + 4, w: _c, h: 8};
    if (v[0] < 0) return {x: x - _c, y: y + 4, w: _c, h: 8};
    if (v[1] > 0) return {x: x + 4, y: y + TL, w: 8, h: _c};
    return {x: x + 4, y: y - _c, w: 8, h: _c};
}

atualiza = function()
{
    var total = desligado + aviso + aceso;
    t_ciclo += DT;
    if (t_ciclo >= total) t_ciclo -= total;
    var fase = (t_ciclo < 0) ? 0 : t_ciclo;
    var v = dir_vetor(direcao);
    var bx = x + 8 + v[0] * 8, by = y + 8 + v[1] * 8;
    if (fase >= desligado && fase < desligado + aviso)
    {
        alcance = 0;
        if (random(1) < DT * 20) part(bx, by, v[0] * 30 + (random(1) - 0.5) * 20, v[1] * 30 - 10, 0.3, 0, "a", 0xffa214);
        return;
    }
    if (fase < desligado) { alcance = 0; return; }
    // aceso: cresce rápido até 2 blocos ou até bater
    if (alcance == 0) toca_som("snd_solta", 0.6, 0.5);
    var quer = min(2 * TL, alcance + DT * 200);
    var c = 0;
    while (c < quer && !armadilha_bate(jato(c + 1), id)) c++;
    alcance = c;
    if (alcance > 0) armadilha_acerta(jato(alcance));
    if (random(1) < DT * 30) part(bx + v[0] * random(alcance), by + v[1] * random(alcance), v[0] * 20 + (random(1) - 0.5) * 15, v[1] * 20 - 25, 0.35, -40, "a", (random(1) < 0.5) ? 0xffc825 : 0xff5000);
}
