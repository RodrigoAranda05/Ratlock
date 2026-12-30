// ===== obj_player: o rato =====
// Mesmo estilo do seu código: variáveis em #region, pega_input(), checa_chao(), estados como funções
// (estado_parado / estado_movendo / estado_pulo) trocando a variável "estado".
// Diferença importante: aqui x,y é o canto superior esquerdo da caixa 12x19 e as velocidades são em
// pixels por SEGUNDO (os valores foram afinados na versão web, que roda com passo fixo de 1/60 s = DT).
// A colisão é feita contra a grade do mapa (tile_em / solido_rato), não contra uma obj_parede, porque os
// portões, pisos, ventoinhas e lasers mudam de estado durante a fase.

#region variaveis

w = 12;
h = 19;

velh = 0;               // velocidade horizontal (px/s)
velv = 0;               // velocidade vertical (px/s)
max_velh = 80;          // andar
tempo_quique_h = 0;     // jogado de lado por um slime de parede: por esse tempo o controle não freia o velh
grav = 900;             // gravidade (px/s²)
max_velv = 420;         // velocidade máxima de queda
pulo_forca = -255;      // força do pulo (com a chave na boca é -195)

face = 1;               // 1 = olhando pra direita, -1 = esquerda
chao = false;

// escalar o cano (vinha, no segundo plano): 0 = solto, 1 = agarrado
escalando = 0;
no_cipo = false;                // o corpo está na frente de um cano
col_cipo = 0;                   // coluna (tile) do cano
tecla_cima = false;             // W / seta pra cima (sobe no cano)

tempo_coyote = 0;             // tempo extra para pular depois de sair da borda
buffer_pulo = 0;        // lembra o botão de pulo apertado um pouco antes de tocar o chão

roendo = 0;             // tempo restante na pose de apagar a tocha

morto = false;
tempo_morte = 0;
morte_explodiu = false; morte_t_explosao = 0; morte_kb_vx = 0; morte_kb_vy = 0; morte_particulas = [];
morte_particulas = [];     // partículas da explosão no estilo celeste quando o rato morre
desce_plat = 0;         // tempo atravessando uma plataforma de mão única (descendo)
tempo_derrapa = 0;      // intervalo entre as nuvens de poeira ao virar
// game feel: rastro de poeira, passos, derrapada e "squash & stretch"
tempo_correndo = 0;     // há quanto tempo está correndo no chão (a derrapada só vem depois de uma corrida)
derrapando = false;     // freando no chão depois de correr (som + poeira)
tempo_rastro = 0;       // intervalo entre os grãozinhos de poeira atrás dos pés
ultimo_passo = -1;      // último quadro da animação de andar que tocou passo
tempo_impulso = 0;      // impulso (braçada na água): o corte do pulo não vale enquanto dura
esc_x = 1;              // esticar/achatar o desenho (volta sozinho para 1)
esc_y = 1;
tempo_baixo_plat = 0;   // há quanto tempo segura S em cima de uma plataforma
tempo_ar = 0;           // só desenho: tempo no ar (quadros do pulo)
tempo_queda = 0;        // só desenho: tempo caindo (quadros da queda)
escondido = false;      // dentro de um barril
tempo_anim = 0;
tempo_largou_cano = 0;            // tempo depois de soltar o cano
saiu_pelo_topo = false;           // saiu pelo topo do cano com W apertado (não reagarra até soltar o W)
tempo_duto = 0;           // tempo antes de poder usar outro duto
duto_atual = noone;
teleporte = undefined;  // struct {tempo, destino, meio} enquanto atravessa um duto
queda_max = 0;

// Variaveis de input
tecla_dir = false;
livre_x = x;                    // último lugar em que o rato estava livre (sem parede nem caixa em volta)
livre_y = y;
tecla_esq = false;
pulo_apertou = false;           // apertou agora (pressionado)
pulo_segurando = false;      // segurando o pulo (controla a altura)
tecla_baixo = false;
cima_teclado = false;
agarra_apertou = false;           // E: agarrar / soltar o cano, ou apagar a tocha
solta_apertou = false;           // G: soltar / lançar a chave

// Variaveis de estado
estado = noone;
// a room coloca o rato no canto de um tile da grade; ele nasce em pé no chão desse tile
x = floor(x / TL) * TL + (TL - w) / 2;
y = (floor(y / TL) + 1) * TL - h;
inicio_x = x;              // posição inicial da fase (onde a room colocou o rato)
inicio_y = y;
global.jogador = id;
depth = -20;
anim_nome = "parado";

#endregion


#region player funções

pega_input = function()
{
    tecla_dir = keyboard_check(ord("D")) or keyboard_check(vk_right);
    tecla_esq = keyboard_check(ord("A")) or keyboard_check(vk_left);
    pulo_apertou = keyboard_check_pressed(vk_space) or keyboard_check_pressed(ord("W")) or keyboard_check_pressed(vk_up);
    pulo_segurando = keyboard_check(vk_space) or keyboard_check(ord("W")) or keyboard_check(vk_up);
    tecla_cima = keyboard_check(ord("W")) or keyboard_check(vk_up);
    cima_teclado = tecla_cima;      // só o W/seta do teclado agarra o cano sozinho no ar (no controle, só o X/□ agarra)
    tecla_baixo = keyboard_check(ord("S")) or keyboard_check(vk_down);
    agarra_apertou = keyboard_check_pressed(ord("E"));
    solta_apertou = keyboard_check_pressed(ord("G"));
    // controle (Xbox / PlayStation): analógico esquerdo ou direcional anda; A/✕ pula; X/□ agarra o cano;
    // segurar B/○ rói o cabo; Y/△ solta a chave. Para cima no analógico sobe o cano (não pula).
    if (global.pad >= 0)
    {
        var _px = pad_x(), _py = pad_y();
        tecla_dir = tecla_dir || _px > PAD_ZONA;
        tecla_esq = tecla_esq || _px < -PAD_ZONA;
        tecla_cima = tecla_cima || _py < -0.5;
        tecla_baixo = tecla_baixo || _py > 0.5;
        pulo_apertou = pulo_apertou || pad_apertou(gp_face1);
        pulo_segurando = pulo_segurando || pad_botao(gp_face1);
        agarra_apertou = agarra_apertou || pad_apertou(gp_face3);
        solta_apertou = solta_apertou || pad_apertou(gp_face4);
    }

    // o resto do jogo (chave, menus) lê as mesmas entradas
    global.teclas.dir = tecla_dir; global.teclas.esq = tecla_esq; global.teclas.cima = pulo_segurando; global.teclas.baixo = tecla_baixo;
    global.teclas.agarra = false; global.teclas.roi = false;
    global.teclas.pulo_apertou = pulo_apertou; global.teclas.agarra_apertou = agarra_apertou; global.teclas.solta_apertou = solta_apertou;
}

// o corpo está na frente de um cano? (o cano é segundo plano: não bate, só dá para agarrar)
detecta_cipo = function()
{
    col_cipo = floor((x + w / 2) / TL);
    no_cipo = false;
    // só conta o cano que o corpo cobre de verdade: a cabeça encostando por 1-5 px na célula do cano de cima não agarra
    for (var j = floor((y + 6) / TL); j <= floor((y + h - 1) / TL); j++)
    {
        if (tile_escalavel(col_cipo, j)) no_cipo = true;
    }
}

// gruda no meio do cano
agarra_cipo = function()
{
    escalando = 1;
    velh = 0; velv = 0;
    move_x_grade(self, col_cipo * TL + (TL - w) / 2 - x, solido_rato);
}


// y da superfície da água (poça) em que o rato está, ou -1 se não está na água
na_agua = false;
tempo_chap = 0;
// respingo ao entrar na poça (e um menor ao sair)
checa_agua = function()
{
    var _ag = linha_agua();
    if (_ag != -1 && !na_agua) { espirra(x + w / 2, _ag, abs(velv) / 260); toca_som("snd_agua", 0.8); }
    else if (_ag == -1 && na_agua) espirra(x + w / 2, ultima_agua, 0.3);
    // andando na água: ondinhas, gotas e bolhas a cada passo
    tempo_chap -= DT;
    if (_ag != -1 && !morto && abs(velh) > 12 && chao && tempo_chap <= 0)
    {
        chapinha(x + w / 2 - face * 3, _ag);
        tempo_chap = 0.13;
    }
    if (_ag != -1) ultima_agua = _ag;
    na_agua = (_ag != -1);
}
ultima_agua = 0;

// nadando: a parte de cima do corpo está embaixo da superfície (lago de 2+ tiles).
// Numa poça rasa de 1 tile o rato em pé fica com a cabeça para fora e só anda nela, como antes.
nadando = false;
tempo_bracada = 0;
esta_nadando = function()
{
    var _cx = x + w / 2, _py = y + 6;
    var _s = superficie_agua(_cx, _py);
    return (_s != -1 && _py > _s);
}

linha_agua = function()
{
    var i = floor((x + w / 2) / TL);
    var j = floor((y + h - 1) / TL);
    if (tile_em(i, j) != "m") return -1;
    while (j > 0 && tile_em(i, j - 1) == "m") j--;
    return j * TL + 3;
}

// ---------- empurrar caixas / ficar em cima delas ----------
empurra_caixas = function()
{
    for (var q = 0; q < array_length(global.caixas); q++)
    {
        var b = global.caixas[q];
        // só empurra quem está de lado de verdade: com os pés na altura de cima da caixa (pulando ao lado dela)
        // não empurra; quem resolve é o caixas_apoio (sobe em cima ou para de lado)
        if (!retangulos_batem(self, b) || y + h <= b.y + 6) continue;
        var d = (x + w / 2 < b.x + b.w / 2) ? 1 : -1;
        // slime de parede: encostou no lado de fora dele, é jogado para longe (e um pouco para cima)
        if (variable_instance_exists(b, "quica") && ((b.lado == 2 && d < 0) || (b.lado == 3 && d > 0)))
        {
            x = (d > 0) ? b.x - w : b.x + b.w;
            velh = -d * 230;
            velv = min(velv, -200);
            tempo_quique_h = 0.3; tempo_impulso = 0.25; chao = false;
            esc_x = 1.18; esc_y = 0.82;
            face = -d;
            b.pisado(1);
            continue;
        }
        var quanto = (d > 0) ? x + w - b.x : b.x + b.w - x;
        if (b.move(d * quanto, 0))
        {
            x = (d > 0) ? b.x - w : b.x + b.w;
            velh = 0;
        }
        else { velh *= 0.6; b.poeira_arrasto(d); }
    }
}

caixas_apoio = function()
{
    for (var q = 0; q < array_length(global.caixas); q++)
    {
        var b = global.caixas[q];
        if (!retangulos_batem(self, b)) continue;
        // sai da caixa pelo lado em que entrou menos (antes, subindo do lado dela, o rato era jogado para
        // baixo da caixa, dentro do chão)
        var em_cima = y + h - b.y;              // quanto os pés entraram pelo topo
        var em_baixo = b.y + b.h - y;           // quanto a cabeça entrou por baixo
        var pela_esq = x + w - b.x;             // quanto entrou pela esquerda da caixa
        var pela_dir = b.x + b.w - x;
        var lado = min(pela_esq, pela_dir);
        // caixa baixa (ossos): empurrando não sobe nela; só sobe quem vem de cima (no quadro anterior estava acima)
        if (velv >= 0 && em_cima <= 10 && (em_cima <= min(10, b.h - 4) || livre_y + h <= b.y + 1))
        {
            // sobe na caixa só se couber em cima dela (caixa embaixo de um teto baixo: não sobe, fica do lado)
            var _y0b = y;
            y = b.y - h;
            if (tile_sobreposto(self, solido_rato) == undefined)
            {
                velv = 0; chao = true;
                if (variable_instance_exists(b, "quica") && b.lado == 0)
                {
                    // slime: quica (segurando o pulo vai mais alto); o corte do pulo não vale enquanto sobe
                    velv = pulo_segurando ? -SLIME_QUIQUE * 1.25 : -SLIME_QUIQUE;
                    chao = false; tempo_impulso = 0.35; tempo_coyote = 0; buffer_pulo = 0;
                    esc_x = 0.82; esc_y = 1.18;
                    b.pisado(1);
                }
            }
            else y = _y0b;
        }
        else if (velv < 0 && em_baixo <= 8 && em_baixo < lado)
        {
            // cabeçada na caixa por baixo: só se não der para sair pelo lado
            var _y0 = y;
            y = b.y + b.h;
            if (tile_sobreposto(self, solido_rato) != undefined) y = _y0;
            else
            {
                velv = 0;
                // slime de teto: joga para baixo
                if (variable_instance_exists(b, "quica") && b.lado == 1) { velv = 240; esc_x = 1.18; esc_y = 0.82; b.pisado(1); }
            }
        }
        if (retangulos_batem(self, b))
        {
            // ainda dentro: sai pelo lado em que o rato está (o meio dele em relação ao meio da caixa), nunca
            // atravessando a caixa para o outro lado
            var dx = (x + w / 2 < b.x + b.w / 2) ? -pela_esq : pela_dir;
            move_x_grade(self, dx, solido_rato);
            velh = 0;
        }
    }
}

// ---------- E perto de uma tocha acesa: apaga, e ela não acende mais (tem prioridade sobre o cano) ----------
tenta_apagar = function()
{
    if (!agarra_apertou) return false;
    for (var q = 0; q < array_length(global.tochas); q++)
    {
        var t = global.tochas[q];
        if (!instance_exists(t) || !t.acesa) continue;
        if (retangulos_batem(self, {x: t.x - 3, y: t.y - 4, w: 22, h: 24}))
        {
            t.apaga();
            roendo = 0.25; velh = 0;        // um instante na pose de morder (abafando o fogo)
            agarra_apertou = false;
            return true;
        }
    }
    return false;
}

// E agarra ou solta o cano (clicar uma vez só). Segurar W no ar na frente do cano também agarra.
alterna_agarrar = function()
{
    if (escalando != 0)
    {
        if (agarra_apertou) { escalando = 0; tempo_largou_cano = 0.2; }
        return;
    }
    if (global.tem_chave || !no_cipo || tempo_largou_cano > 0) return;
    if (!tecla_cima) saiu_pelo_topo = false;
    if (agarra_apertou || (cima_teclado && !chao && velv >= 0 && !saiu_pelo_topo)) agarra_cipo();
}

// ---------- morrer, espinhos e dutos (antes ficavam no obj_game) ----------
morre = function()
{
    if (morto || global.estado != "play" || teleporte != undefined) return;
    if (global.cheat && global.invencivel)
    {
        // invencível: só volta ao começo se cair no vazio
        if (y > GH * TL)
        {
            x = inicio_x;
            y = inicio_y;
            velh = 0; velv = 0;
        }
        return;
    }
    if (!global.cheat) global.stats.mortes++;
    morto = true; tempo_morte = 0; velv = 0; velh = 0; escalando = 0; roendo = 0;
    global.mortes++; global.mortes_fase++;
    // 1) leva o golpe: trava um instante (hitstop), é jogado para trás piscando branco e girando;
    // 2) depois explode em pedaços (explode_morte, chamado pelo estado_morto)
    morte_kb_vx = -face * 110;
    morte_kb_vy = -170;
    morte_explodiu = false;
    morte_particulas = [];
    toca_som("snd_pouso", 1, 0.6);
    treme(0.35);
}

// a explosão do fim da morte: flash, som e os pedaços voando
explode_morte = function()
{
    morte_explodiu = true;
    morte_t_explosao = tempo_morte;
    toca_som("snd_morte");
    treme(0.8);
    global.piscada = 0.35;
    var cx_e = x + w / 2, cy_e = y + h / 2;
    morte_particulas = [];
    for (var k = 0; k < 8; k++)
    {
        var a = (k / 8) * 2 * pi;
        array_push(morte_particulas, {
            x: cx_e, y: cy_e,
            vx: cos(a) * 180, vy: sin(a) * 180,
            vida: 0.55, vida_max: 0.55,
            tam: 3 + (k % 3), cor: (k % 2 == 0) ? 0x858585 : 0x5d5d5d       // cinza do corpo e sombra do rato (paleta do sprite)
        });
    }
    // alguns pedaços menores em direções aleatórias
    for (var k = 0; k < 6; k++)
    {
        var a2 = random(2 * pi);
        var v2 = 60 + random(80);
        array_push(morte_particulas, {
            x: cx_e, y: cy_e,
            vx: cos(a2) * v2, vy: sin(a2) * v2 - 40,
            vida: 0.55, vida_max: 0.55,
            tam: 1 + (k % 2), cor: (k % 3 == 0) ? 0x5d2c28 : 0x858585          // pedacinhos: cauda/nariz e corpo
        });
    }
}

// encostou num espinho?
toca_espinho = function()
{
    return espinho_toca(self);
}

// chegou perto de um duto? começa o teletransporte para o duto do par
verifica_dutos = function()
{
    var duto_perto = noone;
    for (var q = 0; q < array_length(global.dutos); q++)
    {
        var duto = global.dutos[q];
        if (point_distance(duto.x, duto.y, x + w / 2, y + h / 2) < 9) { duto_perto = duto; break; }
    }
    if (duto_perto == noone) duto_atual = noone;
    else if (duto_atual == noone && tempo_duto <= 0 && teleporte == undefined && duto_perto.destino != noone)
    {
        teleporte = {tempo: 0, destino: duto_perto.destino, meio: false};
        escalando = 0; velh = 0; velv = 0;
        efeito_duto(duto_perto.x, duto_perto.y);
        toca_som("snd_duto", 0.8);
    }
}


// ---------- estados especiais ----------
estado_morto = function()
{
    tempo_morte += DT;
    // voando para trás (depois do hitstop) até explodir
    if (!morte_explodiu)
    {
        if (tempo_morte > 0.07)
        {
            morte_kb_vy += 700 * DT;
            if (move_x_grade(self, morte_kb_vx * DT, solido_rato)) morte_kb_vx = -morte_kb_vx * 0.3;
            if (move_y_grade(self, morte_kb_vy * DT, solido_rato)) morte_kb_vy = 0;
        }
        if (tempo_morte > 0.38) explode_morte();
        return;
    }
    // atualiza as partículas da explosão (gravidade e atrito leve)
    for (var k = 0; k < array_length(morte_particulas); k++)
    {
        var p = morte_particulas[k];
        p.vx *= 0.94;
        p.vy = p.vy * 0.94 + 320 * DT;
        p.x += p.vx * DT;
        p.y += p.vy * DT;
        p.vida -= DT;
    }
    if (tempo_morte - morte_t_explosao > 0.7) { global.fase_nova = false; vai_para(-1); }
}

estado_teleporte = function()
{
    var q = teleporte;
    q.tempo += DT;
    if (q.tempo >= 0.25 && !q.meio)
    {
        q.meio = true;
        var _dc = q.destino.coluna, _dl = q.destino.linha;
        x = _dc * TL + (TL - w) / 2;
        // duto no teto (pedra ou bloco de cor em cima): o rato sai pendurado embaixo e cai; senão sai em pé no duto
        var _teto = solido_rato(_dc, _dl - 1) || cor_do_portao(tile_em(_dc, _dl - 1)) >= 0;
        y = (_teto && !solido_rato(_dc, _dl + 1)) ? _dl * TL : (_dl + 1) * TL - h;
        velh = 0; velv = 0;
        duto_atual = q.destino; tempo_duto = 0.5;
        efeito_duto(q.destino.x, q.destino.y);
    }
    if (q.tempo >= 0.5) teleporte = undefined;
}

estado_roendo = function()
{
    roendo -= DT;
}

// Escalando o cano: W sobe, S desce, A/D andam de lado, espaço pula para fora, E solta.
// Retorna true se o quadro foi consumido pela escalada; false se deve seguir pra física normal.
estado_escalando = function()
{
    var ax = tecla_dir - tecla_esq;
    var gnd = (tile_sobreposto({x: x, y: y + 1, w: w, h: h}, solido_rato) != undefined) || (desce_plat <= 0 && plat_sob(self));
    chao = gnd;
    if (!no_cipo) { escalando = 0; return false; }
    if (ax != 0) face = ax;
    if (keyboard_check_pressed(vk_space) || pad_apertou(gp_face1))
    {
        // pulo para fora do cano (espaço ou A/✕ no controle)
        velh = ax * 130; velv = -260; escalando = 0; tempo_largou_cano = 0.25;
        return false;
    }
    velh = 0; velv = 0;
    var d = 0;
    if (tecla_cima) d = -1;
    else if (tecla_baixo) d = 1;
    if (d > 0 && gnd) { escalando = 0; return false; }
    // topo do cano = nem a cabeça nem os pés estão mais na frente do cano (o rato passou da ponta de cima).
    // (Antes olhava só os pés: pendurado embaixo da ponta de baixo de um cano, ou num cano deitado,
    // ele achava que tinha chegado ao topo e soltava.)
    if (d < 0 && !tile_escalavel(col_cipo, floor((y + 2) / TL)) && !tile_escalavel(col_cipo, floor((y + h - 6) / TL)))
    {
        // chegou no topo do cano. Só dá o pulinho para subir na borda se couber o rato inteiro em cima;
        // com teto perto ele fica parado agarrado (antes pulava, batia a cabeça e soltava o cano sozinho)
        if (tile_sobreposto({x: x, y: y - h - 2, w: w, h: h + 2}, solido_rato) != undefined) return true;
        // com espaço: um pulinho para subir na borda
        velh = ax * 80; velv = -170; escalando = 0; tempo_largou_cano = 0.2;
        saiu_pelo_topo = true;          // segurando W, não agarra de novo sozinho até soltar a tecla
        return false;
    }
    // subir/descer e ir para os lados: saindo da frente do cano (pela ponta de baixo ou pelo lado), ele solta
    if (d != 0) move_y_grade(self, d * 70 * DT, solido_rato);
    // (zona morta: o analógico do controle um pouquinho de lado não tira o rato do cano)
    var _ax_forte = (tecla_dir - tecla_esq);
    if (usando_controle() && global.pad >= 0 && !gamepad_button_check(global.pad, gp_padl) && !gamepad_button_check(global.pad, gp_padr) && abs(gamepad_axis_value(global.pad, gp_axislh)) < 0.55) _ax_forte = 0;
    if (_ax_forte != 0) move_x_grade(self, _ax_forte * 50 * DT, solido_rato);
    if (!cano_no_corpo(floor((x + w / 2) / TL), y)) { escalando = 0; tempo_largou_cano = 0.2; return false; }
    return true;
}

// o corpo do rato (com o topo em _yy) fica na frente de um cano na coluna _col?
cano_no_corpo = function(_col, _yy)
{
    for (var j = floor((_yy + 6) / TL); j <= floor((_yy + h - 1) / TL); j++)
    {
        if (tile_escalavel(_col, j)) return true;
    }
    return false;
}

// ---------- física normal (andar, pular, vento, gravidade) ----------
aplica_velocidade = function()
{
    var ax = tecla_dir - tecla_esq;

    // escondido num barril: só com o S apertado, parado em cima do barril
    escondido = false;
    if (tecla_baixo && chao)
    {
        for (var q = 0; q < array_length(global.barris); q++)
        {
            var bq = global.barris[q];
            if (abs(bq.coluna * TL + 8 - x - w / 2) < 9 && abs((bq.linha + 1) * TL - y - h) < 3) escondido = true;
        }
    }

    // ---- game feel no chão: passos, rastro de poeira e derrapada ----
    var _pe_x = x + w / 2, _pe_y = y + h;
    if (chao && !escondido && abs(velh) > max_velh * 0.8) tempo_correndo += DT;
    else if (!derrapando) tempo_correndo = 0;
    // derrapada: vinha correndo e soltou a direção (ou virou para o outro lado)
    var _freando = (ax == 0 || ax == -sign(velh));
    if (!derrapando && chao && !escondido && _freando && abs(velh) > 55 && tempo_correndo > 0.18)
    {
        derrapando = true;
        tempo_derrapa = 0;
        toca_som("snd_derrapa", 0.45, 0.92 + random(0.16));
        poeira(_pe_x + sign(velh) * 3, _pe_y, sign(velh), 4);
    }
    if (derrapando)
    {
        tempo_derrapa -= DT;
        if (tempo_derrapa <= 0) { poeira(_pe_x + sign(velh) * 3, _pe_y, sign(velh), 1); tempo_derrapa = 0.04; }
        if (!chao || abs(velh) < 22 || (ax != 0 && ax == sign(velh))) { derrapando = false; tempo_correndo = 0; }
    }
    // rastro: grãozinhos de poeira saindo de trás dos pés enquanto corre
    if (chao && !escondido && !derrapando && abs(velh) > 50)
    {
        tempo_rastro -= DT;
        if (tempo_rastro <= 0) { poeira(_pe_x - sign(velh) * 4, _pe_y, -sign(velh), 1); tempo_rastro = 0.1; }
    }
    // passos no ritmo da animação de andar (quadros em que o pé encosta no chão)
    var _quadro = floor(tempo_anim * 12) % 8;
    if (chao && !escondido && abs(velh) > 20 && !derrapando && _quadro != ultimo_passo && (_quadro == 1 || _quadro == 5))
        toca_som("snd_passo", 0.3, 0.9 + random(0.2));
    ultimo_passo = _quadro;

    nadando = esta_nadando();
    var tv = escondido ? 0 : ax * max_velh * (nadando ? 0.65 : 1);
    // atrito: soltar a direção no chão escorrega um pouquinho (derrapada); virar ou acelerar responde rápido
    var _taxa = chao ? ((ax == 0) ? 11 : 20) : 10;
    if (tempo_quique_h > 0) { tempo_quique_h -= DT; velh *= (1 - DT * 1.5); }     // voando do slime de parede
    else velh += (tv - velh) * min(1, DT * _taxa);
    if (ax != 0 && !escondido) face = ax;

    // plataforma de mão única: só S + pulo desce atravessando (só segurar S não desce: dá para se esconder no barril)
    var so_plat = chao && desce_plat <= 0 && plat_sob(self) && tile_sobreposto({x: x, y: y + 1, w: w, h: h}, solido_rato) == undefined;
    tempo_baixo_plat = (so_plat && tecla_baixo) ? tempo_baixo_plat + DT : 0;
    if (so_plat && tecla_baixo && pulo_apertou)
    {
        desce_plat = 0.25; pulo_apertou = false; buffer_pulo = 0; tempo_coyote = 0; tempo_baixo_plat = 0;
        y += 1; chao = false;
    }

    // pulo com buffer e coyote time
    if (pulo_apertou) buffer_pulo = 0.12;
    buffer_pulo -= DT;
    tempo_coyote = chao ? 0.1 : tempo_coyote - DT;
    tempo_bracada -= DT;
    if (nadando)
    {
        // nadando: cada pulo é uma braçada para cima; perto da superfície a braçada pula para fora d'água
        if (buffer_pulo > 0 && tempo_bracada <= 0)
        {
            var _sup = superficie_agua(x + w / 2, y + 6);
            if (_sup != -1 && y + 6 - _sup < 12) velv = global.tem_chave ? -195 : pulo_forca;
            else velv = min(velv, -150);
            toca_som("snd_agua", 0.35, 1.2 + random(0.2));
            bolha_agua(x + w / 2, y + h - 2); bolha_agua(x + w / 2 - face * 3, y + h - 4);
            esc_x = 0.85; esc_y = 1.15;
            buffer_pulo = 0; tempo_coyote = 0; tempo_bracada = 0.2;
        }
        tempo_impulso = 0.3;     // a braçada não é cortada ao soltar o botão
    }
    else if (buffer_pulo > 0 && tempo_coyote > 0 && !escondido)
    {
        velv = global.tem_chave ? -195 : pulo_forca;
        toca_som("snd_pulo", 0.7, global.tem_chave ? 0.85 : 1);
        poeira(x + w / 2, y + h, 0, 4);   // com a chave na boca o pulo é mais fraco
        esc_x = 0.82; esc_y = 1.18;       // estica para cima ao pular
        derrapando = false;
        buffer_pulo = 0; tempo_coyote = 0;
    }
    // soltar o botão corta o pulo (altura variável)
    var corte = global.tem_chave ? -85 : -110;
    tempo_impulso -= DT;
    if (!pulo_segurando && velv < corte && tempo_impulso <= 0) velv = corte;

    // vento das ventoinhas (scr_colisao: as correntes que se cruzam no tile se somam)
    aplica_vento(self);

    if (nadando)
    {
        // dentro d'água: afunda devagar; segurando o pulo, sobe nadando; quem cai de cima é freado pela água
        var _alvo = pulo_segurando ? -70 : 45;
        if (velv > 75) velv += (75 - velv) * min(1, DT * 8);
        velv = (velv < _alvo) ? min(_alvo, velv + 300 * DT) : max(_alvo, velv - 300 * DT);
        if (random(1) < DT * 2) bolha_agua(x + w / 2 + face * 4, y + 3);   // bolhinhas de vez em quando
    }
    else velv = min(velv + grav * DT, max_velv);
}

movimento = function()
{
    var _estava_no_chao = chao;
    var _vel_antes = velv;
    var _x0 = x, _y0 = y;
    if (move_x_grade(self, velh * DT, solido_rato)) velh = 0;
    empurra_caixas();
    chao = false;
    if (move_y_grade(self, velv * DT, solido_rato, desce_plat <= 0))
    {
        if (velv > 0) chao = true;
        velv = 0;
    }
    caixas_apoio();
    // rede de segurança: se mesmo assim o rato ficou dentro de uma caixa ou de uma parede (caixa embaixo de teto
    // baixo, entre duas caixas...), ele volta para o último lugar livre em vez de ser jogado para outro lugar
    var _preso = (tile_sobreposto(self, solido_rato) != undefined);
    for (var q = 0; q < array_length(global.caixas) && !_preso; q++)
    {
        var bq = global.caixas[q];
        if (x < bq.x + bq.w - 0.5 && x + w > bq.x + 0.5 && y < bq.y + bq.h - 0.5 && y + h > bq.y + 0.5) _preso = true;
    }
    if (_preso)
    {
        x = livre_x; y = livre_y; velh = 0;
        if (velv < 0) velv = 0;
    }
    else { livre_x = x; livre_y = y; }
    if (chao && !_estava_no_chao && _vel_antes > 110) toca_som("snd_pouso", clamp(_vel_antes / 400, 0.3, 0.8));
    if (chao && !_estava_no_chao && _vel_antes > 110) poeira(x + w / 2, y + h, 0, 3 + min(5, floor(_vel_antes / 90)));   // pouso
    if (chao && !_estava_no_chao && _vel_antes > 110) { var _f = clamp(_vel_antes / 400, 0.3, 1); esc_x = 1 + 0.28 * _f; esc_y = 1 - 0.24 * _f; }   // achata ao cair
    if (chao) queda_max = 0;
    else queda_max = max(queda_max, velv);
    if (y > GH * TL + 30) morre();
}

// escolhe o estado de animação pelo que aconteceu no quadro
troca_estado = function()
{
    if (!chao) estado = estado_pulo;
    else if (abs(velh) > 20) estado = estado_movendo;
    else estado = estado_parado;
}

estado_parado = function()
{
    aplica_velocidade();
    movimento();
    anim_nome = "parado";
    troca_estado();
}

estado_movendo = function()
{
    aplica_velocidade();
    movimento();
    anim_nome = "movendo";
    troca_estado();
}

estado_pulo = function()
{
    aplica_velocidade();
    movimento();
    // subindo: velv negativa; caindo: positiva
    anim_nome = (velv < 0) ? "pulo" : "queda";
    troca_estado();
}

// decide o que o rato faz neste quadro
passo = function()
{
    if (global.estado != "play" || transicao_saindo()) return;     // menus e tela de sala concluída: o rato fica parado
    tempo_anim += DT;
    esc_x += (1 - esc_x) * min(1, DT * 14);      // squash & stretch volta ao normal
    esc_y += (1 - esc_y) * min(1, DT * 14);
    tempo_largou_cano -= DT;
    desce_plat -= DT;
    tempo_duto -= DT;
    if (morto) { estado_morto(); return; }
    if (teleporte != undefined) { estado_teleporte(); return; }
    if (roendo > 0) { estado_roendo(); return; }
    detecta_cipo();
    if (tenta_apagar()) return;
    alterna_agarrar();
    if (escalando != 0)
    {
        anim_nome = "escalando";
        if (estado_escalando()) return;
    }
    estado();
}

#endregion


#region debug

view_player = noone;

roda_debug = function()
{
    if (!global.debug) return;
    show_debug_overlay(global.debug);
    view_player = dbg_view("View player", 1, 40, 100, 300, 400);
    dbg_watch(ref_create(id, "velv"), "velv");
    dbg_slider(ref_create(id, "max_velh"), 0, 300, "Max velh", 1);
    dbg_slider(ref_create(id, "grav"), 0, 2000, "Grav", 10);
    dbg_slider(ref_create(id, "pulo_forca"), -600, 0, "Pulo", 1);
}

ativa_debug = function()
{
    if (!DEBUG_MODE) return;
    if (keyboard_check_pressed(vk_tab))
    {
        global.debug = !global.debug;
        if (global.debug) roda_debug();
        else
        {
            show_debug_overlay(0);
            if (dbg_view_exists(view_player)) dbg_view_delete(view_player);
        }
    }
}

#endregion

// Definindo o estado inicial do player
estado = estado_parado;
