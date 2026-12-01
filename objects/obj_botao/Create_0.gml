// ===== obj_botao: botão de chão =====
// VARIÁVEIS DA ROOM:
//   cor           0 vermelho, 1 azul, 2 verde, 3 amarelo
//   comeca_ativo  1 = a fase começa com os blocos desta cor já ativos (vale só o primeiro criado com 1)
// Não entra na grade de colisão.
// Funcionamento: pisou no botão (rato, caixa ou chave) -> ele afunda e ALTERNA os blocos da cor dele
// (ativos <-> desativados). Depois de "tempo_para_voltar" segundos ele sobe de novo (se não tiver nada em cima)
// e pode ser apertado outra vez para alternar de novo.
coluna = floor(x / TL);
linha = floor(y / TL);
pisado = false;         // tem rato, caixa ou chave em cima agora
com_caixa = false;      // tem uma caixa (ou a chave) em cima agora
pronto = true;          // levantado, pronto para ser apertado
tempo_volta = 0;        // quanto falta para ele subir
tempo_para_voltar = 1;  // segundos afundado depois de cada apertada
depth = 40;
image_speed = 0;
sprite_index = [spr_botao_0, spr_botao_1, spr_botao_2, spr_botao_3][cor];

atualiza = function()
{
    var p = global.jogador;
    var area = {x: coluna * TL + 2, y: linha * TL + 10, w: 12, h: 6};
    com_caixa = false;
    for (var k = 0; k < array_length(global.caixas); k++)
    {
        if (retangulos_batem(global.caixas[k], area)) com_caixa = true;
    }
    // a chave solta no chão também pesa, igual a uma caixa
    if (instance_exists(global.chave) && global.chave.estado == "free" && retangulos_batem(global.chave, area)) com_caixa = true;
    pisado = com_caixa || retangulos_batem(p, area);

    if (!pronto)
    {
        // afundado: passado o tempo, sobe de novo (mas só quando sai o peso de cima)
        tempo_volta -= DT;
        if (tempo_volta <= 0 && !pisado)
        {
            pronto = true;
            toca_som("snd_botao", 0.35, 1.35);
        }
        return;
    }
    if (!pisado) return;

    // apertou: alterna os blocos desta cor (-2 = pedido para desligar)
    pronto = false;
    tempo_volta = tempo_para_voltar;
    global.cor_pendente = (global.cor_ativa == cor) ? -2 : cor;
    efeito_botao(coluna * TL + 8, linha * TL + 13, [0xe5484d, 0x3b82f6, 0x22c55e, 0xeab308][cor]);
}
