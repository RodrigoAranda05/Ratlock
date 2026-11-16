event_inherited();
// VARIÁVEIS DA ROOM (clique na instância na room e mude lá):
//   direcao: para onde a corrente se estende  (0 direita, 1 cima, 2 esquerda, 3 baixo)
//   puxa:    0 sopra (empurra para longe), 1 puxa (suga para a ventoinha).
//            direcao 3 (baixo) com puxa 0 = ventoinha no teto soprando para baixo.
// Dá para pôr quantas ventoinhas quiser, cada uma com a sua direção. Onde duas correntes se cruzam,
// as duas valem (as forças somam).
simbolo = puxa ? ["r", "u", "y", "n"][direcao] : ["R", "U", "Y", "N"][direcao];
var _vertical = (direcao == 1 || direcao == 3);
if (puxa) sprite_index = _vertical ? spr_vent_suga_v : spr_vent_suga_h;
else sprite_index = _vertical ? spr_vent_sopra_v : spr_vent_sopra_h;
// soprando para baixo: o mesmo desenho de cabeça para baixo (a origem do sprite é o canto de cima)
if (simbolo == "N") { image_yscale = -1; y += TL; }
defasagem_anim = coluna + linha;

// marca no mapa de vento os tiles que a corrente alcança (vai até a primeira parede)
// chamado pelo obj_game quando a grade da fase já está pronta
prepara = function()
{
    var sentido = dir_ventoinha(simbolo);
    // a corrente vai até bater na primeira parede (preenche o corredor ou o poço inteiro)
    for (var n = 1; n < GW + GH; n++)
    {
        var tile_col = coluna + sentido[0] * n;
        var tile_lin = linha + sentido[1] * n;
        if (tile_col < 0 || tile_col >= GW || tile_lin < 0 || tile_lin >= GH) break;
        if (solido_rato(tile_col, tile_lin)) break;
        // a corrente tem 1 tile de largura: só a linha (ou coluna) da própria ventoinha.
        // Se outra corrente já passa por aqui, as duas ficam (cruzamento).
        if (string_pos(simbolo, global.mapa_vento[tile_lin][tile_col]) == 0) global.mapa_vento[tile_lin][tile_col] += simbolo;
    }
}
