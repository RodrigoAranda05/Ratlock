// ===== obj_inimigo: pai dos esqueletos =====
// G = esqueleto de espada (também o caçador e o guarda noturno antigos), L = esqueleto de lampião,
// F = esqueleto de tocha. Numa fase escura (com tocha) o de espada desmonta quando fica no escuro e volta
// a vida quando a luz chega nele (tocha acesa perto ou um esqueleto com fogo passando). L e F levam a
// própria luz e vão acender as tochas que o rato apagou.
// A room coloca a instância no canto do tile (o inimigo fica com os pés na base dele). Os filhos escolhem o
// "tipo" e chamam ajusta_tipo(). Para ele patrulhar precisa haver chão sob os pés; o obj_game chama
// prepara_patrulha() quando abre a fase e atualiza() a cada quadro.
coluna = floor(x / TL);
linha = floor(y / TL);
tipo = "G";            // G espada, L lampião, F tocha (qualquer outro vira G)
w = 12;
h = 18;
leva_luz = false;      // L e F: iluminam em volta e acendem tochas
estado_esq = "vivo";   // vivo, desmontando, morto (ossos no chão), montando (voltando a vida)
t_esq = 0;             // tempo no estado atual
escuro_t = 0;          // há quanto tempo está no escuro (vivo)
fraco_t = 0;           // há quanto tempo está na luz fraca (beirada) sem conseguir chegar mais perto dela
luz_t = 0;             // há quanto tempo a luz está nos ossos (morto)
seguindo = false;      // a rota dele está escura: anda atrás de quem leva luz
revivendo = false;     // L/F parado ao lado de um esqueleto caído, esperando ele se levantar
ossos = noone;         // caído: o obj_ossos (caixa empurrável) com os restos dele
amigo_alvo = noone;    // L/F: o caído que está indo reviver
amigo_melhor_d = 99999;
amigo_preso_t = 0;
amigo_ignorado = noone;
ignora_amigo_t = 0;
velh = 0;
velv = 0;
face = -1;           // direção que olha: 1 direita, -1 esquerda
alerta = 0;             // 1 quando viu o rato
memoria = 0;            // quanto tempo ainda lembra
alarme = false;
trepando = 0;             // (não escala mais: fica 0)
acendendo = 0;            // progresso acendendo uma tocha
travado = 0;
patrulha_ini = 0;              // limites da patrulha
patrulha_fim = 0;
caca_ini = 0;                  // limites da perseguição (inclui degraus de 1 tile, que o inimigo pula)
caca_fim = 0;
chao = false;                  // está pisando no chão
indo_tocha = false;            // L/F indo acender uma tocha apagada
// rota padrão: o trecho de chão onde ele começou a fase. Ele anda até bater na parede (ou chegar na beirada)
// e volta. Se a perseguição o levar para outro lugar, ele volta para cá quando perde o rato de vista.
rota_fileira = -1;             // fileira do chão da rota (-1 = ainda não preparada)
rota_x = 0;                    // ponto de partida
voltando = false;              // fora da rota, caminhando de volta
tempo_preso = 0;               // há quanto tempo está tentando voltar sem sair do lugar
ultimo_x = 0;
// se não consegue chegar na tocha (fica pulando sem se aproximar), desiste dela por um tempo
tocha_ignorada = undefined;
ignora_tocha_t = 0;
tocha_melhor_d = 99999;
tocha_preso_t = 0;
// preso (ex.: entre duas caixas): tenta andar mas não sai do lugar → fica parado um tempo em vez de ir e voltar
prog_x0 = 0;
prog_t = 0;
parado_t = 0;
depth = -5;
image_speed = 0;

// tamanho, posição e sprite de acordo com o tipo
ajusta_tipo = function()
{
    w = 12; h = 18;
    if (tipo == "L") tipo = "F";            // o esqueleto de lampião saiu do jogo: vira o de tocha
    if (tipo != "F") tipo = "G";
    x = coluna * TL + (TL - w) / 2;
    y = (linha + 1) * TL - h;
    leva_luz = (tipo != "G");
    sprite_index = esq_sprites().parado[$ tipo];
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

// a tocha é alcançável? Tem de estar na altura do braço (do chão dele até um tile e meio acima) e o caminho
// pelo chão até ela tem de estar livre agora
alcanca_tocha = function(_t)
{
    return alcanca_ponto(_t.coluna, _t.y + 8);
}

// dá para chegar andando (e pulando degraus) até a coluna _col, com _py na altura do corpo?
alcanca_ponto = function(_col, _py)
{
    var ty = _py;
    if (ty < y - 24 || ty > y + h + 4) return false;
    var fileira = floor((y + h - 1) / TL);
    var meio_col = floor((x + w / 2) / TL);
    var col_t = _col;
    var dir = sign(col_t - meio_col);
    var c = meio_col, passos = 0;
    while ((col_t - c) * dir > 0 && passos < 40)
    {
        var n = passo_andavel(c, dir, fileira, true);
        if (n == 0) return false;
        c += n * dir;
        passos++;
    }
    return true;
}

// o esqueleto com luz mais perto no mesmo andar (para o de espada seguir quando a rota dele está escura)
guia_de_luz = function()
{
    var melhor = noone, md = 99999;
    var meu = andar_de(x, x + w, y + h);
    for (var k = 0; k < array_length(global.inimigos); k++)
    {
        var o = global.inimigos[k];
        if (o == id || !instance_exists(o) || !o.leva_luz || o.estado_esq != "vivo") continue;
        if (o.andar_de(o.x, o.x + o.w, o.y + o.h) != meu) continue;
        var d = abs((o.x + o.w / 2) - (x + w / 2));
        if (d < md) { md = d; melhor = o; }
    }
    return melhor;
}

// fica no escuro: desmonta (vira um monte de ossos)
desmonta = function()
{
    estado_esq = "desmontando"; t_esq = 0; luz_t = 0;
    alerta = 0; memoria = 0; velh = 0; velv = 0;
    efeito_desmonta(x + w / 2, y + h);
    // os restos viram uma caixa de ossos: cai, o rato empurra, aperta botão, vira ponte no espinho
    ossos = instance_create_depth(x, y, -1, obj_ossos);
    ossos.x = round(x + w / 2 - ossos.w / 2);
    ossos.y = y + h - ossos.h;
    ossos.x_inicial = ossos.x; ossos.y_inicial = ossos.y;
    ossos.dono = id;
    array_push(global.caixas, ossos);
}

// caído (ou desmontando / montando): não anda nem mata; os ossos voltam a vida quando ficam um tempo na luz
passo_caido = function()
{
    t_esq += DT;
    velh = 0;
    if (instance_exists(ossos))
    {
        // o corpo acompanha os ossos (que caem e são empurrados como caixa)
        x = ossos.x + ossos.w / 2 - w / 2;
        y = ossos.y + ossos.h - h;
        velv = 0;
    }
    else
    {
        velv = min(velv + 900 * DT, 400);
        var _dy = velv * DT;
        if (move_y_grade(self, _dy, solido_inimigo, true)) velv = 0;
        else if (velv >= 0 && pousa_na_caixa(_dy)) velv = 0;
    }
    if (estado_esq == "desmontando")
    {
        if (t_esq > 0.45) { estado_esq = "morto"; t_esq = 0; luz_t = 0; }
    }
    else if (estado_esq == "morto")
    {
        // só o esqueleto de lampião revive: ele de pé, perto dos ossos (a tocha só ilumina)
        var _lamp = false;
        for (var q = 0; q < array_length(global.inimigos); q++)
        {
            var o = global.inimigos[q];
            if (o != id && instance_exists(o) && o.tipo == "L" && o.estado_esq == "vivo" && point_distance(o.x + o.w / 2, o.y + o.h / 2, x + w / 2, y + h / 2) < 30) _lamp = true;
        }
        if (_lamp) luz_t += DT; else luz_t = 0;
        if (luz_t > 0.6)
        {
            estado_esq = "montando"; t_esq = 0;
            if (instance_exists(ossos)) ossos.remove();
            ossos = noone;
            // levanta no lugar dos ossos; se não cabe de pé ali (teto baixo), sobe até caber
            var _tent = 0;
            while (tile_sobreposto(self, solido_inimigo) != undefined && _tent < 16) { y -= 1; _tent++; }
            efeito_monta(x + w / 2, y + h);
        }
    }
    else if (estado_esq == "montando")
    {
        if (t_esq > 0.7) { estado_esq = "vivo"; t_esq = 0; escuro_t = 0; fraco_t = 0; alerta = 0; memoria = 0; parado_t = 0; }
    }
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
        if (o == id || !instance_exists(o) || o.estado_esq != "vivo") continue;     // caído é caixa de ossos, não fila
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
    // desmontado (ou desmontando / voltando a vida): só os ossos, sem andar nem matar
    if (estado_esq != "vivo") { passo_caido(); return; }
    desencalha();
    // esqueleto de espada numa fase escura: um instante no escuro e ele desmonta
    if (!leva_luz && global.fase_escura)
    {
        if (iluminado(x + w / 2, y + h / 2, 0.8)) escuro_t = 0; else escuro_t += DT;
        // luz fraca: tenta ir para o meio da luz (lá embaixo); se em 1,5 s não conseguiu, desmonta também
        // (assim nunca fica parado na penumbra trancando o caminho)
        if (iluminado(x + w / 2, y + h / 2, 0.7)) fraco_t = 0; else fraco_t += DT;
        if (escuro_t > 0.3 || fraco_t > 1.5) { fraco_t = 0; desmonta(); return; }
    }
    if (chao) atualiza_limites();
    if (chao && rota_fileira < 0) guarda_rota();       // nasceu no ar e acabou de cair: a rota é o chão onde caiu
    indo_tocha = false;
    seguindo = false;
    revivendo = false;
    voltando = false;           // o ramo da patrulha liga de novo se ele estiver fora da rota
    var p = global.jogador;
    var px = p.x + p.w / 2;
    var ex = x + w / 2;
    var dx = px - ex;
    var dy = p.y + p.h - y - h;

    var alcance = 90;
    var enxerga = false;
    // só vê o rato no MESMO andar: um andar acima ou abaixo fica fora da vista.
    // Na fase escura o rato no escuro não é visto (a não ser bem de perto)
    // mesmo andar de verdade: os pés quase na mesma altura (o rato num degrau ou caixa ao lado ainda conta)
    var mesmo_andar = (andar_de(p.x, p.x + p.w, p.y + p.h) == andar_de(x, x + w, y + h)) && abs((p.y + p.h) - (y + h)) <= TL + 2;
    var rato_visivel = (abs(dx) < 24 || iluminado(px, p.y + p.h / 2));
    enxerga = (rato_visivel && !p.escondido && mesmo_andar && abs(dx) < alcance && (sign(dx) == face) && tem_visao(ex, y + 6, px, p.y + p.h / 2));

    var velocidade = 0;
    trepando = 0;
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
            velocidade = 82;
            if (abs(dx) <= 6) velocidade = 0;
            else if ((face > 0 && x >= caca_fim + 8) || (face < 0 && x <= caca_ini - 8)) velocidade = 0;
            // fila: outro guarda logo à frente indo para o mesmo lugar → espera atrás dele (não sobe em cima)
            if (velocidade > 0 && fila_inimigos()[0]) velocidade = 0;
        }
        else
        {
            // lampião e tocha: vão acender a tocha apagada mais perto (que dê para alcançar)
            var tocha_alvo = undefined;
            if (leva_luz && global.fase_escura)
            {
                var melhor_dist = 99999;
                // (as tochas agora são enfeite e a luz não volta: ninguém vai acender nada)
                var alvos = [];
                for (var q = 0; q < array_length(alvos); q++)
                {
                    var tq = alvos[q];
                    if (!instance_exists(tq) || tq.acesa) continue;
                    if (ignora_tocha_t > 0 && tq == tocha_ignorada) continue;     // desistiu dessa por enquanto
                    var dq = abs(tq.x + 8 - ex);
                    if (dq < melhor_dist && alcanca_tocha(tq)) { melhor_dist = dq; tocha_alvo = tq; }
                }
            }
            if (tocha_alvo == undefined) { tocha_melhor_d = 99999; tocha_preso_t = 0; acendendo = 0; }
            // lampião e tocha: um amigo caído que dê para alcançar andando? vai até ele e espera ele se levantar
            var amigo = noone;
            if (tipo == "L" && global.fase_escura)
            {
                var md = 99999;
                for (var q = 0; q < array_length(global.inimigos); q++)
                {
                    var o = global.inimigos[q];
                    if (o == id || !instance_exists(o) || (o.estado_esq != "morto" && o.estado_esq != "montando")) continue;
                    if (ignora_amigo_t > 0 && o == amigo_ignorado) continue;       // desistiu desse por enquanto
                    var dq2 = abs(o.x + o.w / 2 - ex);
                    if (dq2 >= md) continue;
                    // perto (já na luz) ou dá para chegar até ele andando
                    if ((dq2 < 30 && abs((o.y + o.h) - (y + h)) < 20) || alcanca_ponto(floor((o.x + o.w / 2) / TL), o.y + o.h - 8)) { md = dq2; amigo = o; }
                }
            }
            if (amigo != amigo_alvo) { amigo_alvo = amigo; amigo_melhor_d = 99999; amigo_preso_t = 0; }
            if (amigo != noone)
            {
                revivendo = true; travado = 0; acendendo = 0;
                var da = amigo.x + amigo.w / 2 - ex;
                if (abs(da) > 14)
                {
                    face = (da > 0) ? 1 : -1;
                    velocidade = 56;
                    if ((face > 0 && x >= caca_fim) || (face < 0 && x <= caca_ini)) velocidade = 0;
                    // não está chegando mais perto (os ossos estão do outro lado de algo)? desiste por 6 s
                    if (abs(da) < amigo_melhor_d - 2) { amigo_melhor_d = abs(da); amigo_preso_t = 0; }
                    else amigo_preso_t += DT;
                    if (amigo_preso_t > 2.5) { amigo_ignorado = amigo; ignora_amigo_t = 6; amigo_preso_t = 0; amigo_melhor_d = 99999; velocidade = 0; }
                }
                else
                {
                    // parado com a luz em cima dos ossos (o amigo volta a vida em passo_caido)
                    velocidade = 0;
                    if (abs(da) > 1) face = (da > 0) ? 1 : -1;
                    if (amigo.estado_esq == "morto" && random(1) < 0.12) faiscas(amigo.x + amigo.w / 2, amigo.y + amigo.h - 3, 1);
                }
                ultimo_x = x;
            }
            else if (tocha_alvo != undefined)
            {
                indo_tocha = true;
                var d = tocha_alvo.x + 8 - ex;
                if (abs(d) < 10)
                {
                    // chegou: levanta o fogo até a tocha e acende
                    velocidade = 0;
                    acendendo += DT;
                    if (random(1) < 0.3) faiscas(tocha_alvo.x + 8, tocha_alvo.y + 4, 1);
                    if (acendendo > 0.6) { tocha_alvo.acende(); acendendo = 0; travado = 0; }
                }
                else
                {
                    acendendo = 0;
                    face = (d > 0) ? 1 : -1;
                    velocidade = 58;
                    // não está chegando mais perto (pulando sem sair do lugar)? desiste dessa tocha por 6 s
                    if (abs(d) < tocha_melhor_d - 2) { tocha_melhor_d = abs(d); tocha_preso_t = 0; }
                    else tocha_preso_t += DT;
                    if (tocha_preso_t > 2.5)
                    {
                        tocha_ignorada = tocha_alvo; ignora_tocha_t = 6;
                        tocha_melhor_d = 99999; tocha_preso_t = 0; velocidade = 0; indo_tocha = false;
                    }
                }
            }
            else
            {
                travado = 0;
                var _fil = floor((y + h - 1) / TL);
                // está na rota se o trecho de chão em que ele anda agora é o mesmo do ponto de partida
                // (vale mesmo se um portão abrir e o trecho crescer)
                var _na_rota = (rota_fileira < 0 || (_fil == rota_fileira && rota_x >= patrulha_ini - 2 && rota_x <= patrulha_fim + 2));
                if (_na_rota)
                {
                    // rota padrão: anda até a parede (ou a beirada) e volta
                    voltando = false; tempo_preso = 0;
                    velocidade = 42;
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
                    velocidade = 52;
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
    if (ignora_tocha_t > 0) ignora_tocha_t -= DT;
    if (ignora_amigo_t > 0) ignora_amigo_t -= DT;
    // não está saindo do lugar (indo e voltando entre duas caixas, pulando contra a parede...): para de andar.
    // De tempos em tempos tenta de novo (alguém pode ter empurrado a caixa)
    if (parado_t > 0 && (alerta != 0 || alarme || seguindo || revivendo)) parado_t = 0;    // perseguindo, seguindo a luz ou revivendo nunca fica parado de propósito
    if (parado_t > 0) { parado_t -= DT; velocidade = 0; prog_x0 = x; prog_t = 0; }
    else if (velocidade != 0 && trepando == 0 && !seguindo)
    {
        prog_t += DT;
        if (abs(x - prog_x0) > 12) { prog_x0 = x; prog_t = 0; }
        else if (prog_t > 1.5) { parado_t = 4; velocidade = 0; prog_t = 0; }
    }
    else { prog_x0 = x; prog_t = 0; }
    // espada numa fase escura nunca sai da luz: nem correndo atrás do rato. Na beirada da luz, patrulhando,
    // dá meia-volta (se atrás também é escuro, fica parado); nos outros casos só para
    if (!leva_luz && global.fase_escura && !iluminado(x + w / 2, y + h / 2, 0.7))
    {
        // na luz fraca (quase no escuro, sem morrer): anda para o meio da luz mais perto em vez de ficar parado
        var _lz = luz_mais_perto(x + w / 2, y + h / 2);
        if (_lz != undefined && abs(_lz[0] - (x + w / 2)) > 4)
        {
            face = (_lz[0] > x + w / 2) ? 1 : -1;
            velocidade = max(velocidade, 42);
            parado_t = 0;
        }
    }
    else if (!leva_luz && global.fase_escura && velocidade != 0)
    {
        var _cy = y + h / 2;
        var _frente = iluminado(x + w / 2 + face * (w / 2 + 4), _cy, 0.7);
        if (!_frente)
        {
            var _tras = iluminado(x + w / 2 - face * (w / 2 + 4), _cy, 0.7);
            if (alerta == 0 && !seguindo && !voltando && _tras) face = -face;
            else velocidade = 0;
        }
    }
    // perseguindo (indo à tocha, voltando, seguindo a luz): pula degraus de 1 tile, como uma caixa ou um bloco
    if (chao && velocidade != 0 && (alerta != 0 || indo_tocha || voltando || seguindo || revivendo) && degrau_a_frente()) { velv = -250; chao = false; }
    velh = face * velocidade;
    // um dentro do outro (vários indo para o mesmo lugar): vão se afastando para os lados
    var _fila = fila_inimigos();
    // só parado: dois andando que se cruzam passam um pelo outro normalmente
    if (_fila[1] != 0 && velocidade == 0 && !seguindo) { var _ff = face; move_x_grade(self, _fila[1] * 30 * DT, solido_inimigo); if (esta_na_caixa()) x -= _fila[1] * 30 * DT; face = _ff; }
    var bateu = move_x_grade(self, velh * DT, solido_inimigo);
    if (!bateu && esta_na_caixa())
    {
        // caixa na frente: quem está indo a algum lugar (perseguindo, indo à tocha, voltando) sobe nela como um
        // degrau, se couber em cima; senão bate e volta
        var _subiu = false;
        if (chao && (alerta != 0 || indo_tocha || voltando || seguindo || revivendo))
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
        if (indo_tocha || revivendo) travado = 1;
        else if (!voltando && !seguindo) face = -face;      // voltando para a rota não dá meia-volta (o tempo_preso decide)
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
    // contato: quem já te viu mata até no barril
    if ((!p.escondido || alerta != 0) && retangulos_batem(p, {x: x + 2, y: y + 2, w: w - 4, h: h - 3})) p.morre();
}
