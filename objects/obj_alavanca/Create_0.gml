// ===== obj_alavanca: a alavanca que apaga a luz da fase =====
// Só o rato puxa (E perto dela) e não tem volta: puxada, fica puxada. Quando todas as alavancas da fase
// estão puxadas (com duas, tem que puxar as duas), a luz apaga: as tochas apagam, a fase escurece e os
// esqueletos de espada desmontam no escuro. Só sobra a luz dos esqueletos de lampião e de tocha.
coluna = floor(x / TL);
linha = floor(y / TL);
puxada = false;
anim = 0;               // 0 a 1: o cabo girando (quadro 0 em pé, 1 no meio, 2 deitada)
depth = 14;
image_speed = 0;

// o rato puxou
puxa = function()
{
    if (puxada) return;
    puxada = true;
    global.tochas_apagadas++;                       // meta "sem puxar a alavanca"
    toca_som("snd_botao", 0.8, 0.8);
    poeira(x + 8, y + 12, 1, 3);
    // todas puxadas? apaga a luz da fase
    var todas = true;
    for (var k = 0; k < array_length(global.alavancas); k++)
    {
        if (instance_exists(global.alavancas[k]) && !global.alavancas[k].puxada) todas = false;
    }
    if (todas) apaga_luz();
}

atualiza = function()
{
    if (puxada) anim = min(1, anim + DT * 6);
}
