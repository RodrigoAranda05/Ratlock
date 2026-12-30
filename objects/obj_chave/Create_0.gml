// ===== obj_chave: a chave da porta =====
casa_x = x + 8;         // lugar de origem (centro do tile)
casa_y = y + 8;
x = casa_x - 3;
y = y + 5;
w = 6;
h = 6;
velh = 0;
velv = 0;
estado = "home";        // home = no lugar, carried = na boca, free = solta no chão
na_agua = false;        // dentro da poça (respinga só ao entrar)
tempo_livre = 0;        // há quanto tempo está solta (volta sozinha depois de 12 s)
espera_pega = 0;        // depois de soltar, demora um pouco para poder pegar de novo
depth = -3;              // na frente das caixas

// o rato larga ou lança a chave (G; com S apertado ela cai quase parada)
solta = function()
{
    var p = global.jogador;
    global.chaves_soltas++;
    estado = "free";
    global.tem_chave = false;
    x = p.x + p.w / 2 + p.face * 5 - 3;
    y = p.y + 1;
    // encostado na parede, a chave nasceria dentro dela e ficaria presa no ar: traz para perto do rato
    var tenta = 0;
    while (tile_sobreposto(self, solido_rato) != undefined && tenta < 12) { x -= p.face; tenta++; }
    if (tile_sobreposto(self, solido_rato) != undefined) { x = p.x + p.w / 2 - 3; y = p.y + p.h - h - 1; }
    velh = global.teclas.baixo ? p.face * 15 : p.face * 62;
    velv = global.teclas.baixo ? 0 : -190;
    tempo_livre = 0;
    espera_pega = 0.5;
}

// a chave solta encostou num espinho? (mesma caixa de espinho que mata o rato)
toca_espinho = function()
{
    return espinho_toca(self);
}

// volta ao lugar de origem
volta = function(_destruida = false, _msg = "")
{
    estado = "home";
    x = casa_x - 3;
    y = casa_y - 3;
    velh = 0;
    velv = 0;
    tempo_livre = 0;
    faiscas(casa_x, casa_y, 14);
    toca_som("snd_solta");
    if (_msg == "") _msg = _destruida ? "A chave foi destruída pelo espinho e voltou ao lugar de origem" : "A chave voltou ao lugar de origem";
    mostra_aviso(_msg, 2.5);
}

// vento da ventoinha no meio da chave ("" se não tem; sem energia a ventoinha para)
vento_aqui = function()
{
    return vento_em(self);
}

// chamado pelo obj_game a cada quadro
atualiza = function()
{
    var p = global.jogador;
    espera_pega -= DT;
    if (global.teclas.solta_apertou && global.tem_chave) solta();
    // a chave parada no lugar dela, mas dentro do vento, é levada pela corrente
    if (estado == "home" && vento_aqui() != "") { estado = "free"; velh = 0; velv = 0; tempo_livre = 0; }
    if (estado == "free")
    {
        // vento das ventoinhas: empurra a chave igual empurra o rato (e soma as correntes num cruzamento)
        aplica_vento(self);
        velv = min(velv + 900 * DT, 400);
        // presa dentro de um bloco (não devia acontecer): volta para o lugar dela em vez de ficar parada no ar
        if (tile_sobreposto(self, solido_rato) != undefined) { volta(); return; }
        if (move_x_grade(self, velh * DT, solido_rato)) velh = 0;
        if (move_y_grade(self, velv * DT, solido_rato, true)) { if (velv > 0) velh = 0; velv = 0; }
        // em cima de um botão ela fica parada fazendo peso: o relógio de 12 s não corre
        var _no_botao = false;
        with (obj_botao) { if (com_caixa && !_no_botao) _no_botao = retangulos_batem(other, {x: coluna * TL + 2, y: linha * TL + 10, w: 12, h: 6}); }
        if (!_no_botao) tempo_livre += DT;
        var _ag = superficie_agua(x + 3, y + 5);
        if (_ag != -1 && !na_agua) { espirra(x + 3, _ag, velv / 300); toca_som("snd_agua", 0.7, 1.3); }
        na_agua = (_ag != -1);
        if (toca_espinho()) { faiscas(x + 3, y + 3, 18); volta(true); return; }
        if (tempo_livre > 12 || y > GH * TL) volta();
    }
    // a chave nunca fica dentro de uma caixa (caixa empurrada ou caída em cima dela, ou a chave caindo
    // na caixa): sobe e fica em cima da caixa, onde o rato alcança
    if (estado != "carried")
    {
        for (var q = 0; q < array_length(global.caixas); q++)
        {
            var cx = global.caixas[q];
            if (!instance_exists(cx) || !retangulos_batem(self, cx)) continue;
            // slime de parede ou de teto: a chave é jogada para fora dele (não fica em cima, presa no ar)
            if (variable_instance_exists(cx, "quica") && cx.lado != 0)
            {
                if (estado == "home") estado = "free";
                if (cx.lado == 1) { y = cx.y + cx.h; velv = max(velv, 150); }
                else
                {
                    var _lado = (cx.lado == 2) ? 1 : -1;            // 2: parede à esquerda, joga para a direita
                    x = (_lado > 0) ? cx.x + cx.w : cx.x - w;
                    velh = _lado * 90;
                    velv = min(velv, -140);
                }
                cx.pisado(0.5);
                continue;
            }
            y = cx.y - h;
            if (estado == "home") estado = "free";
            // slime do chão: a chave quica (perde força a cada quique, como a caixa)
            if (variable_instance_exists(cx, "quica") && cx.lado == 0 && velv > 60)
            {
                velv = -max(150, min(SLIME_QUIQUE * 0.85, velv * 0.8));
                cx.pisado(0.5);
                continue;
            }
            if (velv > 0) velv = 0;
            velh = 0;
            // em cima de uma caixa ela espera (não volta sozinha para dentro dela); em cima dos ossos de um
            // esqueleto ou de um slime o relógio de 12 s continua correndo
            if (!variable_instance_exists(cx, "dono") && !variable_instance_exists(cx, "quica")) tempo_livre = 0;
        }
    }
    if (estado != "carried" && espera_pega <= 0 && p.escalando == 0 && point_distance(x + 3, y + 3, p.x + p.w / 2, p.y + p.h / 2) < 12)
    {
        estado = "carried";
        global.tem_chave = true;
        tempo_livre = 0;
        toca_som("snd_chave");
        efeito_chave(x + 3, y + 3);
        // o caçador dispara quando alguém pega a chave
        with (obj_inimigo)
        {
        }
    }
}
