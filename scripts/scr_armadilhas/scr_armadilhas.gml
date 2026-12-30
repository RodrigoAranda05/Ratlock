// ===== armadilhas: placa de pressão, serra, ejetor de flecha, bico de fogo e ejetor de pedra =====
// Funções que as armadilhas dividem. Cada armadilha é um objeto; o obj_game chama atualiza() de todas.

// direção (0 direita, 1 baixo, 2 esquerda, 3 cima) -> [dx, dy] e ângulo para desenhar (sprite virado p/ direita)
function dir_vetor(_d) { return [[1, 0], [0, 1], [-1, 0], [0, -1]][_d mod 4]; }
function dir_angulo(_d) { return [0, 270, 180, 90][_d mod 4]; }

// o retângulo bate em parede ou em alguma caixa (menos _ignora)?
function armadilha_bate(_r, _ignora = noone)
{
    if (tile_sobreposto(_r, solido_rato) != undefined) return true;
    for (var k = 0; k < array_length(global.caixas); k++)
    {
        var b = global.caixas[k];
        if (b != _ignora && instance_exists(b) && retangulos_batem(_r, b)) return true;
    }
    return false;
}

// o retângulo machuca quem está nele: o rato morre e a chave solta é destruída (os esqueletos não sentem nada).
// Devolve true se acertou alguém (a flecha e a pedra param nele)
function armadilha_acerta(_r)
{
    var acertou = false;
    var p = global.jogador;
    // a chave solta que entra na armadilha é destruída e volta para o lugar dela
    var ch = global.chave;
    if (instance_exists(ch) && ch.estado == "free" && retangulos_batem(_r, ch)) { faiscas(ch.x + 3, ch.y + 3, 18); ch.volta(true, "A chave foi destruída pela armadilha e voltou ao lugar de origem"); acertou = true; }
    if (instance_exists(p) && !p.morto && retangulos_batem(_r, p)) { p.morre(); acertou = true; }
    return acertou;
}

// pedacinhos de pedra (a pedra quebrando, a flecha batendo)
function quebra_pedra(_x, _y, _n)
{
    for (var i = 0; i < _n; i++)
    {
        part(_x, _y, (random(1) - 0.5) * 160, -(40 + random(120)), 0.5 + random(0.4), 500, "a", (random(1) < 0.5) ? 0x6573a2 : 0x92a1b9);
    }
}
