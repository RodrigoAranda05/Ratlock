// ===== obj_placa: placa de pressão (botão com tempo) =====
// Pisou (rato, caixa, ossos ou chave): liga os blocos da cor dela. Enquanto tem peso em cima o tempo fica
// cheio; saiu o peso, o tempo começa a correr (tique-taque cada vez mais rápido e uma barrinha encolhendo)
// e, quando acaba, os blocos dessa cor desligam.
// VARIÁVEIS DA ROOM: cor (0 vermelho, 1 azul, 2 verde, 3 amarelo), segundos (quanto dura depois de soltar)
coluna = floor(x / TL);
linha = floor(y / TL);
pisado = false;
ligada = false;          // a placa ligou a cor e o tempo ainda não acabou
tempo = 0;               // quanto falta (segundos)
tique = 0;
depth = 40;
cores = [0xe5484d, 0x3b82f6, 0x22c55e, 0xeab308];

atualiza = function()
{
    var area = {x: coluna * TL + 1, y: linha * TL + 11, w: 14, h: 5};
    var p = global.jogador;
    pisado = instance_exists(p) && retangulos_batem(p, area);
    for (var k = 0; k < array_length(global.caixas); k++)
    {
        if (!variable_instance_exists(global.caixas[k], "quica") && retangulos_batem(global.caixas[k], area)) pisado = true;
    }
    if (instance_exists(global.chave) && global.chave.estado == "free" && retangulos_batem(global.chave, area)) pisado = true;

    if (pisado)
    {
        if (!ligada)
        {
            ligada = true;
            if (global.cor_ativa != cor) global.cor_pendente = cor;
            toca_som("snd_botao", 0.6, 0.8);
            efeito_botao(coluna * TL + 8, linha * TL + 14, cores[cor]);
        }
        tempo = segundos;
        tique = 0;
        return;
    }
    if (!ligada) return;
    // sem peso: o tempo corre, com um tique por segundo (4 por segundo nos últimos 2 s)
    tempo -= DT;
    tique -= DT;
    if (tique <= 0)
    {
        tique = (tempo < 2) ? 0.25 : 1;
        toca_som("snd_menu_move", 0.5, (tempo < 2) ? 1.35 : 1);
    }
    if (tempo <= 0)
    {
        ligada = false;
        if (global.cor_ativa == cor) global.cor_pendente = -2;
        toca_som("snd_botao", 0.6, 0.6);
    }
}
