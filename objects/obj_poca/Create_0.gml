event_inherited();
simbolo = "m";          // água: conduz a eletricidade enquanto houver cabo ligado; empilhada vira lago (o rato nada)
depth = -25;            // na frente do rato: a água translúcida cobre quem está mergulhado

// o obj_game chama a cada quadro: o rato dentro da água eletrificada morre
atualiza = function()
{
    if (!global.energia) return;
    var p = global.jogador;
    var tocando_x = (coluna >= floor(p.x / TL) && coluna <= floor((p.x + p.w - 0.01) / TL));
    var tocando_y = (linha >= floor(p.y / TL) && linha <= floor((p.y + p.h - 1) / TL));
    // no tile da superfície só conta com os pés dentro d'água; embaixo dela, qualquer parte do corpo
    var _limite = (tile_em(coluna, linha - 1) == "m") ? 0 : 11;
    if (tocando_x && tocando_y && p.y + p.h > linha * TL + _limite)
    {
        faiscas(p.x + p.w / 2, p.y + p.h - 3, 20);
        p.morre();
    }
}
