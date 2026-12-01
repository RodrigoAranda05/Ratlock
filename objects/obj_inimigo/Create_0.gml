// ===== obj_inimigo: pai de guardas, cão, caçador =====
// A room coloca a instância no canto do tile (o inimigo fica com os pés na base dele). Os filhos escolhem o
// "tipo" e chamam ajusta_tipo(). Para ele patrulhar precisa haver chão sob os pés; o obj_game chama
// prepara_patrulha() quando abre a fase e atualiza() a cada quadro.
coluna = floor(x / TL);
linha = floor(y / TL);
tipo = "G";            // G guarda, L lanterna, N noturno, F eletricista, C cão, H caçador
w = 12;
h = 22;
velh = 0;
velv = 0;
face = -1;           // direção que olha: 1 direita, -1 esquerda
alerta = 0;             // 1 quando viu o rato
memoria = 0;            // quanto tempo ainda lembra
alarme = false;
cego = false;      // sem ver (luz apagada)
no_escuro = false;       // eletricista no escuro
trepando = 0;             // 1 escalando um cano
reparo = 0;         // progresso do reparo do cabo
travado = 0;
patrulha_ini = 0;              // limites da patrulha
patrulha_fim = 0;
caca_ini = 0;                  // limites da perseguição (inclui degraus de 1 tile, que o inimigo pula)
caca_fim = 0;
chao = false;                  // está pisando no chão
indo_cabo = false;             // o eletricista está indo religar um cabo
// rota padrão: o trecho de chão onde ele começou a fase. Ele anda até bater na parede (ou chegar na beirada)
// e volta. Se a perseguição o levar para outro lugar, ele volta para cá quando perde o rato de vista.
rota_fileira = -1;             // fileira do chão da rota (-1 = ainda não preparada)
rota_x = 0;                    // ponto de partida
voltando = false;              // fora da rota, caminhando de volta
tempo_preso = 0;               // há quanto tempo está tentando voltar sem sair do lugar
ultimo_x = 0;
// eletricista: se não consegue chegar no cabo (fica pulando sem se aproximar), desiste dele por um tempo
cabo_ignorado = undefined;
ignora_cabo_t = 0;
cabo_melhor_d = 99999;
cabo_preso_t = 0;
// preso (ex.: entre duas caixas): tenta andar mas não sai do lugar → fica parado um tempo em vez de ir e voltar
prog_x0 = 0;
prog_t = 0;
parado_t = 0;
depth = -5;
image_speed = 0;

// tamanho, posição e sprite de acordo com o tipo
ajusta_tipo = function()
{
    w = 12; h = 22;
    if (tipo == "C") { w = 16; h = 10; }
    x = coluna * TL + (TL - w) / 2;
    y = (linha + 1) * TL - h;
    switch (tipo)
    {
        case "L": sprite_index = spr_guarda_l; break;
        case "F": sprite_index = spr_guarda_f; break;
        case "C": sprite_index = spr_cao; break;
        default:  // G e qualquer tipo antigo (N removido) caem como guarda normal
            sprite_index = spr_guarda_g;
            if (tipo != "G") tipo = "G";
            break;
    }
}

// área de patrulha (até onde o chão é reto); chamado depois que a grade existe
prepara_patrulha = function()
{
    // colocado dentro do chão (no tile do piso em vez do tile de cima)? sobe até achar um tile livre
    var fileira = floor((y + h - 1) / TL);
    var meio_col = floor((x + w / 2) / TL);
    while (fileira > 0 && solido_inimigo(meio_col, fileira))
    {
        y -= TL;
        fileira--;
    }
    atualiza_limites();
    // colocado no ar: cai primeiro; a rota só é guardada quando ele pisa no chão (no atualiza)
    if (!chao_inimigo(meio_col, fileira + 1)) { rota_fileira = -1; rota_x = x; ultimo_x = x; return; }
    guarda_rota();
}

// a rota passa a ser o trecho de chão onde ele está agora
guarda_rota = function()
{
    rota_fileira = floor((y + h - 1) / TL);
    rota_x = x;
    voltando = false;
    tempo_preso = 0;
    ultimo_x = x;
}

// em que "andar" está quem ocupa de _x0 a _x1 com os pés em _pe_y: a fileira logo acima do chão que está
// embaixo dele (pulando ou em cima de uma caixa, conta o chão de baixo). Dois personagens só estão no mesmo
// andar se essa fileira for igual.
andar_de = function(_x0, _x1, _pe_y)
{
    var c0 = floor(_x0 / TL), c1 = floor((_x1 - 0.01) / TL);
    for (var j = max(0, floor((_pe_y - 1) / TL)); j < GH; j++)
    {
        if (chao_inimigo(c0, j + 1) || chao_inimigo(c1, j + 1)) return j;
    }
    return GH;
}

// próximo passo de quem anda pela fileira _fileira: retorna quantas colunas avança (0 = não dá para passar).
// _degraus = true: um degrau de 1 tile (pedra ou grade) também conta, porque o inimigo pula na perseguição.
// espinho nesse tile? (o inimigo não anda para cima dele)
perigo_inimigo = function(_c, _j)
{
    var t = tile_em(_c, _j);
    return (t == "^" || t == "V" || t == "<" || t == ">");
}

// dá para pisar no tile (_c,_j)? Bloco sólido ou plataforma de mão única (=)
chao_inimigo = function(_c, _j)
{
    return solido_inimigo(_c, _j) || tile_em(_c, _j) == "=";
}

passo_andavel = function(_col, _dir, _fileira, _degraus)
{
    var c = _col + _dir;
    if (perigo_inimigo(c, _fileira) || perigo_inimigo(c, _fileira - 1)) return 0;
    if (_degraus && (perigo_inimigo(c + _dir, _fileira) || perigo_inimigo(c + _dir, _fileira - 1))) return 0;
    if (!solido_inimigo(c, _fileira)) return chao_inimigo(c, _fileira + 1) ? 1 : 0;        // chão (bloco ou plataforma) ou buraco
    if (!_degraus) return 0;
    if (solido_inimigo(c, _fileira - 1) || solido_inimigo(c, _fileira - 2)) return 0;       // alto demais
    if (solido_inimigo(c + _dir, _fileira) || !chao_inimigo(c + _dir, _fileira + 1)) return 0;  // sem lugar para cair
    return 2;
}

// quanto o chão é reto para cada lado. É recalculado a cada quadro: portões abertos e pisos de cor mudam o caminho.
atualiza_limites = function()
{
    var fileira = floor((y + h - 1) / TL);
    var meio_col = floor((x + w / 2) / TL);
    for (var passada = 0; passada < 2; passada++)
    {
        var degraus = (passada == 1);
        var esq_col = meio_col;
        var dir_col = meio_col;
        var n = passo_andavel(esq_col, -1, fileira, degraus);
        while (n > 0) { esq_col -= n; n = passo_andavel(esq_col, -1, fileira, degraus); }
        n = passo_andavel(dir_col, 1, fileira, degraus);
        while (n > 0) { dir_col += n; n = passo_andavel(dir_col, 1, fileira, degraus); }
        if (!degraus) { patrulha_ini = esq_col * TL; patrulha_fim = (dir_col + 1) * TL - w; }
        else { caca_ini = esq_col * TL; caca_fim = (dir_col + 1) * TL - w; }
    }
}

// tem um degrau de 1 tile (pedra, grade ou caixa) logo à frente e espaço para pular por cima?
degrau_a_frente = function()
{
    var fileira = floor((y + h - 1) / TL);
    var fx = (face > 0) ? x + w + 10 : x - 10;
    var col = floor(fx / TL);
    if (solido_inimigo(col, fileira) && !solido_inimigo(col, fileira - 1) && !solido_inimigo(col, fileira - 2)) return true;
    // (caixa não precisa de pulo: ao encostar nela ele sobe como num degrau, no atualiza)
    return false;
}

// o cabo é alcançável? O cano tem de ir do chão dele até logo abaixo do cabo, e o caminho até o pé do cano tem de estar livre agora.
alcanca_cabo = function(_cb)
{
    var fileira = floor((y + h - 1) / TL);
    var col_cabo = floor(_cb.x / TL);
    var linha_cabo = floor(_cb.y / TL);
    for (var r = linha_cabo + 1; r <= fileira; r++)
    {
        if (!tile_escalavel(col_cabo, r)) return false;
    }
    var meio_col = floor((x + w / 2) / TL);
    var dir = sign(col_cabo - meio_col);
    if (dir == 0) return true;
    var alvo = col_cabo - dir;
    var c = meio_col;
    var passos = 0;
    while ((alvo - c) * dir > 0 && passos < 40)
    {
        var n = passo_andavel(c, dir, fileira, true);
        if (n == 0) return false;
        c += n * dir;
        passos++;
    }
    return true;
}

// o guarda noturno (lanterna) está perto o bastante para "emprestar" visão no escuro?
perto_de_lanterna = function()
{
    for (var k = 0; k < array_length(global.inimigos); k++)
    {
        var outro = global.inimigos[k];
    }
    return false;
}

// está dentro de uma caixa? (inimigos não atravessam caixas; em cima dela pode ficar)
esta_na_caixa = function()
{
    for (var k = 0; k < array_length(global.caixas); k++)
    {
        var b = global.caixas[k];
        if (y + h <= b.y + 1) continue;          // em cima da caixa
        if (retangulos_batem(self, b)) return true;
    }
    return false;
}

// caindo em cima de uma caixa: fica de pé nela (assim o pulo por cima da caixa funciona)
pousa_na_caixa = function(_dy)
{
    for (var k = 0; k < array_length(global.caixas); k++)
    {
        var b = global.caixas[k];
        if (x + w > b.x + 1 && x < b.x + b.w - 1 && y + h > b.y && y + h - _dy - 2 <= b.y)
        {
            y = b.y - h;
            return true;
        }
    }
    return false;
}

// outros inimigos no mesmo chão encostados neste: [o da frente atrapalha?, para onde se afastar se estão um dentro do outro]
fila_inimigos = function()
{
    var na_frente = false, afasta = 0;
    var ex = x + w / 2;
    for (var k = 0; k < array_length(global.inimigos); k++)
    {
        var o = global.inimigos[k];
        if (o == id || !instance_exists(o)) continue;
        if (abs((o.y + o.h) - (y + h)) > 6) continue;               // outro andar (ou pulando bem alto)
        var oex = o.x + o.w / 2;
        var dist = ex - oex;
        if (abs(dist) < (w + o.w) / 2 - 2)
        {
            // um dentro do outro: cada um vai para um lado (o empate é decidido pelo número da instância)
            afasta = (dist != 0) ? sign(dist) : ((real(id) > real(o)) ? 1 : -1);
        }
        else
        {
            var vao = (face > 0) ? o.x - (x + w) : x - (o.x + o.w);
            if (vao >= -2 && vao < 3) na_frente = true;
        }
    }
    return [na_frente, afasta];
}

// comportamento a cada quadro (chamado pelo obj_game, depois do rato)
// preso dentro de uma caixa (não deveria acontecer): sai para o lado livre mais perto
desencalha = function()
{
    for (var k = 0; k < array_length(global.caixas); k++)
    {
        var b = global.caixas[k];
        if (!retangulos_batem(self, b)) continue;
        var esq = b.x - w;
        var dir = b.x + b.w;
        var ficou = x;
        x = (x + w / 2 < b.x + b.w / 2) ? esq : dir;
        if (tile_sobreposto(self, solido_inimigo) != undefined) x = (x == esq) ? dir : esq;
        if (tile_sobreposto(self, solido_inimigo) != undefined) x = ficou;
    }
}

atualiza = function()
{
    desencalha();
    if (chao) atualiza_limites();
    if (chao && rota_fileira < 0) guarda_rota();       // nasceu no ar e acabou de cair: a rota é o chão onde caiu
    indo_cabo = false;
    voltando = false;           // o ramo da patrulha liga de novo se ele estiver fora da rota
    var p = global.jogador;
    var px = p.x + p.w / 2;
    var ex = x + w / 2;
    var dx = px - ex;
    var dy = p.y + p.h - y - h;

    cego = false;       // L tem lanterna na cabeça, nunca fica cego; G usa no_escuro abaixo
    no_escuro = ((tipo == "F" || tipo == "G") && !global.luz_ligada && !perto_de_lanterna());
    if (no_escuro) { alerta = 0; memoria = 0; }

    var alcance = 90;
    var enxerga = false;
    // só vê (ou fareja) o rato no MESMO andar: um andar acima ou abaixo fica fora da vista
    var mesmo_andar = (andar_de(p.x, p.x + p.w, p.y + p.h) == andar_de(x, x + w, y + h));
    // fase-cubo: só enxerga quem está na mesma face
    if (mesmo_andar && cubo_ativo()) mesmo_andar = (cubo_face_em(ex, y + h / 2) == cubo_face_em(px, p.y + p.h / 2));
    if (tipo == "C")
    {
        // o cão fareja até no barril
        enxerga = (mesmo_andar && abs(dx) < 120);
    }
    else
    {
        enxerga = (!no_escuro && !p.escondido && mesmo_andar && abs(dx) < alcance && (sign(dx) == face) && tem_visao(ex, y + 6, px, p.y + p.h / 2));
    }

    var velocidade = 0;
    trepando = 0;
    if (!cego)
    {
        if (enxerga) { alerta = 1; memoria = 1.2; parado_t = 0; }       // viu o rato: sai de onde estava parado (preso) e vai atrás
        else if (alerta != 0)
        {
            memoria -= DT;
            if (memoria <= 0) alerta = 0;
        }
        if (alarme) alerta = 1;
        if (alerta != 0)
        {
            // faixa morta: com o rato bem em cima/embaixo (dx perto de 0) não vira de lado a cada quadro
            if (abs(dx) > 6) face = (dx > 0) ? 1 : -1;
            velocidade = (tipo == "C") ? 128 : 82;
            if (abs(dx) <= 6) velocidade = 0;
            else if ((face > 0 && x >= caca_fim + 8) || (face < 0 && x <= caca_ini - 8)) velocidade = 0;
            // fila: outro guarda logo à frente indo para o mesmo lugar → espera atrás dele (não sobe em cima)
            if (velocidade > 0 && fila_inimigos()[0]) velocidade = 0;
        }
        else
        {
            // eletricista: vai religar o cabo roído mais próximo
            var cabo_alvo = undefined;
            if (tipo == "F")
            {
                var melhor_dist = 99999;
                for (var q = 0; q < array_length(global.cabos); q++)
                {
                    var cb = global.cabos[q];
                    if (ignora_cabo_t > 0 && cb == cabo_ignorado) continue;     // desistiu desse por enquanto
                    if (cb.roido && abs(cb.x - ex) < melhor_dist && alcanca_cabo(cb)) { melhor_dist = abs(cb.x - ex); cabo_alvo = cb; }
                }
            }
            if (cabo_alvo == undefined) { cabo_melhor_d = 99999; cabo_preso_t = 0; }
            if (cabo_alvo != undefined)
            {
                indo_cabo = true;
                var d = cabo_alvo.x - ex;
                var cy = y + h / 2;
                var dist_y_cabo = cabo_alvo.y - cy;
                if (abs(d) < 14 && abs(dist_y_cabo) < 24)
                {
                    velocidade = 0;
                    if (dist_y_cabo < -4 && tile_escalavel(floor(cabo_alvo.x / TL), floor(cy / TL))) trepando = 1;
                    reparo += DT;
                    if (random(1) < 0.3) faiscas(cabo_alvo.x, cabo_alvo.y, 1);
                    if (reparo > 2.2)
                    {
                        cabo_alvo.roido = false; global.luz_ligada = true; reparo = 0; travado = 0;
                        faiscas(cabo_alvo.x, cabo_alvo.y, 20);
                        mostra_aviso("O eletricista religou a luz!", 3);
                    }
                }
                else if (abs(d) < 14 && dist_y_cabo <= -24 && tile_escalavel(floor(cabo_alvo.x / TL), floor(cy / TL)))
                {
                    velocidade = 0; trepando = 1; reparo = 0;
                    y -= 55 * DT;
                }
                else
                {
                    reparo = 0;
                    face = (d > 0) ? 1 : -1;
                    velocidade = 62;
                    // não está chegando mais perto (pulando sem sair do lugar)? desiste desse cabo por 6 s
                    if (abs(d) < cabo_melhor_d - 2) { cabo_melhor_d = abs(d); cabo_preso_t = 0; }
                    else cabo_preso_t += DT;
                    if (cabo_preso_t > 2.5)
                    {
                        cabo_ignorado = cabo_alvo; ignora_cabo_t = 6;
                        cabo_melhor_d = 99999; cabo_preso_t = 0; velocidade = 0; indo_cabo = false;
                    }
                }
            }
            else
            {
                reparo = 0; travado = 0;
                var _fil = floor((y + h - 1) / TL);
                // está na rota se o trecho de chão em que ele anda agora é o mesmo do ponto de partida
                // (vale mesmo se um portão abrir e o trecho crescer)
                var _na_rota = (rota_fileira < 0 || (_fil == rota_fileira && rota_x >= patrulha_ini - 2 && rota_x <= patrulha_fim + 2));
                if (_na_rota)
                {
                    // rota padrão: anda até a parede (ou a beirada) e volta
                    voltando = false; tempo_preso = 0;
                    velocidade = (tipo == "C") ? 55 : 42;
                    if (rota_fileira < 0 || !chao) velocidade = 0;     // ainda caindo: não anda no ar
                    else if (patrulha_fim - patrulha_ini < 1) velocidade = 0;   // sem chão para andar: fica parado
                    if (velocidade > 0 && x <= patrulha_ini) face = 1;
                    if (velocidade > 0 && x >= patrulha_fim) face = -1;
                }
                else
                {
                    // fora da rota (a perseguição o levou para longe): volta para o ponto de partida
                    voltando = true;
                    face = (rota_x > x) ? 1 : -1;
                    velocidade = (tipo == "C") ? 70 : 52;
                    if (abs(rota_x - x) < 2) { guarda_rota(); velocidade = 0; }     // chegou ao ponto (em outro andar): a rota passa a ser aqui
                    if ((face > 0 && x >= caca_fim) || (face < 0 && x <= caca_ini)) velocidade = 0;
                    if (abs(x - ultimo_x) < 0.3) tempo_preso += DT; else tempo_preso = 0;
                    // não tem como voltar (caiu num andar de baixo, portão fechado...): a rota passa a ser aqui
                    if (tempo_preso > 1.5) guarda_rota();
                }
                ultimo_x = x;
            }
        }
    }
    if (ignora_cabo_t > 0) ignora_cabo_t -= DT;
    // não está saindo do lugar (indo e voltando entre duas caixas, pulando contra a parede...): para de andar.
    // De tempos em tempos tenta de novo (alguém pode ter empurrado a caixa)
    if (parado_t > 0 && (alerta != 0 || alarme)) parado_t = 0;         // perseguindo nunca fica parado de propósito
    if (parado_t > 0) { parado_t -= DT; velocidade = 0; prog_x0 = x; prog_t = 0; }
    else if (velocidade != 0 && trepando == 0)
    {
        prog_t += DT;
        if (abs(x - prog_x0) > 12) { prog_x0 = x; prog_t = 0; }
        else if (prog_t > 1.5) { parado_t = 4; velocidade = 0; prog_t = 0; }
    }
    else { prog_x0 = x; prog_t = 0; }
    // perseguindo (ou indo ao cabo): pula degraus de 1 tile, como uma caixa ou um bloco
    if (chao && velocidade != 0 && (alerta != 0 || indo_cabo || voltando) && degrau_a_frente()) { velv = -250; chao = false; }
    velh = face * velocidade;
    // um dentro do outro (vários indo para o mesmo lugar): vão se afastando para os lados
    var _fila = fila_inimigos();
    // só parado: dois andando que se cruzam passam um pelo outro normalmente
    if (_fila[1] != 0 && velocidade == 0) { var _ff = face; move_x_grade(self, _fila[1] * 30 * DT, solido_inimigo); if (esta_na_caixa()) x -= _fila[1] * 30 * DT; face = _ff; }
    var bateu = move_x_grade(self, velh * DT, solido_inimigo);
    if (!bateu && esta_na_caixa())
    {
        // caixa na frente: quem está indo a algum lugar (perseguindo, indo ao cabo, voltando) sobe nela como um
        // degrau, se couber em cima; senão bate e volta
        var _subiu = false;
        if (chao && (alerta != 0 || indo_cabo || voltando))
        {
            for (var k = 0; k < array_length(global.caixas); k++)
            {
                var b = global.caixas[k];
                if (!retangulos_batem(self, b) || (y + h) - b.y > TL + 2) continue;
                var _y0 = y;
                y = b.y - h;
                if (tile_sobreposto(self, solido_inimigo) == undefined && !esta_na_caixa()) { _subiu = true; velv = 0; }
                else y = _y0;
                break;
            }
        }
        if (!_subiu) { x -= velh * DT; bateu = true; }
    }
    if (bateu && alerta == 0)
    {
        var tem_cabo_roido = false;
        for (var q = 0; q < array_length(global.cabos); q++)
        {
            if (global.cabos[q].roido) tem_cabo_roido = true;
        }
        if (indo_cabo) travado = 1;
        else if (!voltando) face = -face;      // voltando para a rota não dá meia-volta (o tempo_preso decide)
    }
    chao = false;
    if (trepando != 0) velv = 0;
    else
    {
        velv = min(velv + 900 * DT, 400);
        // true: as plataformas de mão única (=) seguram o inimigo por cima, como seguram o rato
        var _dy = velv * DT;
        if (move_y_grade(self, _dy, solido_inimigo, true)) { chao = (velv > 0); velv = 0; }
        else if (velv >= 0 && pousa_na_caixa(_dy)) { chao = true; velv = 0; }    // de pé em cima de uma caixa
    }
    // contato: quem já te viu mata até no barril; o cão sempre mata
    if (!cego && !no_escuro && (!p.escondido || tipo == "C" || alerta != 0) && retangulos_batem(p, {x: x + 2, y: y + 2, w: w - 4, h: h - 3})) p.morre();
}
