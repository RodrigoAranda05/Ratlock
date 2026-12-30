// ===== obj_ejetor_flecha: bloco que atira uma flecha de tempos em tempos =====
// É um bloco fixo (filho do obj_caixa, como o slime: sólido e não sai do lugar). A flecha voa reto até bater
// em parede ou caixa; mata o rato e desmonta o esqueleto que acertar.
// VARIÁVEIS DA ROOM: direcao (0 direita, 1 baixo, 2 esquerda, 3 cima), atraso (segundos antes do 1º tiro)
event_inherited();
x = xstart; y = ystart; w = TL; h = TL;
x_inicial = x; y_inicial = y;
depth = 12;
intervalo = 2;
espera = 0.6 + atraso;
flechas = [];            // {x, y} do meio de cada flecha
recuo = 0;               // o bloco "tranca" quando atira
move = function(_dx, _dy) { return true; }
poeira_arrasto = function(_d) { }

atualiza = function()
{
    var v = dir_vetor(direcao);
    recuo = max(0, recuo - DT * 5);
    espera -= DT;
    if (espera <= 0)
    {
        espera = intervalo;
        array_push(flechas, {x: x + 8 + v[0] * 9, y: y + 8 + v[1] * 9});
        recuo = 1;
        toca_som("snd_solta", 0.5, 1.6);
    }
    for (var k = array_length(flechas) - 1; k >= 0; k--)
    {
        var f = flechas[k];
        f.x += v[0] * 170 * DT;
        f.y += v[1] * 170 * DT;
        var r = (v[0] != 0) ? {x: f.x - 4, y: f.y - 1, w: 8, h: 3} : {x: f.x - 1, y: f.y - 4, w: 3, h: 8};
        if (armadilha_acerta(r)) { array_delete(flechas, k, 1); continue; }
        if (armadilha_bate(r, id) || f.x < -16 || f.y < -16 || f.x > room_width + 16 || f.y > room_height + 16)
        {
            faiscas(f.x, f.y, 3);
            array_delete(flechas, k, 1);
        }
    }
}
