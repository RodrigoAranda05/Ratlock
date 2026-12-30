// ===== obj_braseiro: o fogo que alimenta as tochas da fase =====
// Com braseiro na fase, as tochas acendem e apagam junto com ele: se todos os braseiros estão apagados,
// todas as tochas apagam (com dois, tem que apagar os dois). O rato apaga com E; só o esqueleto de lampião
// ou de tocha acende de novo (vai até ele). Ele também ilumina em volta, como uma tocha.
coluna = floor(x / TL);
linha = floor(y / TL);
acesa = true;
depth = 14;
image_speed = 0;
fase_fogo = irandom(3);

// o rato apagou
apaga = function()
{
    if (!acesa) return;
    acesa = false;
    global.tochas_apagadas++;
    efeito_fumaca(x + 8, y + 6);
    efeito_fumaca(x + 5, y + 7);
    toca_som("snd_solta", 0.7, 0.6);
    atualiza_tochas();
}

// um esqueleto com fogo acendeu
acende = function()
{
    if (acesa) return;
    acesa = true;
    faiscas(x + 8, y + 6, 14);
    toca_som("snd_cabo", 0.5, 1.1);
    atualiza_tochas();
}
