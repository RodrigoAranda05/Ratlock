// ===== obj_tocha: tocha de parede =====
// Numa fase com tocha a fase fica escura e cada tocha acesa ilumina em volta (scr_desenho: atualiza_luzes).
// O rato apaga com E e ela NÃO acende mais: cada tocha apagada derruba os esqueletos de espada da área dela
// para sempre, mas deixa o escuro maior para o fantasma rondar.
// VARIÁVEL DA ROOM: apagada (0 começa acesa, 1 começa apagada)
coluna = floor(x / TL);
linha = floor(y / TL);
acesa = (apagada == 0);
depth = 15;             // na parede: atrás dos personagens e das caixas
image_speed = 0;
fase_fogo = irandom(3);  // cada tocha começa num quadro diferente do fogo

// o rato apagou
apaga = function()
{
    if (!acesa) return;
    acesa = false;
    global.tochas_apagadas++;
    efeito_fumaca(x + 8, y + 3);
    toca_som("snd_solta", 0.6, 0.7);
}

// um esqueleto com fogo acendeu
acende = function()
{
    if (acesa) return;
    acesa = true;
    faiscas(x + 8, y + 3, 10);
    toca_som("snd_cabo", 0.4, 1.3);
}
