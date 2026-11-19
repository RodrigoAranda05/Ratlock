// ===== CUBO: toda fase fica na superfície de um cubo de até 6 faces =====
//
// COMO FUNCIONA
// Cada face é uma pequena fase 2D de CUBO_W x CUBO_H tiles (22 x 12, o tamanho da tela). As faces ficam
// lado a lado na MESMA room (separadas por um vão vazio de CUBO_VAO tiles), então colisão, física, chave,
// porta, inimigos e tudo mais continuam funcionando como em qualquer fase, e o estado de cada face fica
// guardado sozinho (a chave largada numa face continua lá quando você volta).
// A câmera mostra uma face por vez, na tela inteira. Quando o meio do rato passa de uma borda da face, ele
// vai para a face do cubo que encosta naquela borda, sempre "reto": saiu pela direita, entra pela esquerda;
// saiu por cima, entra por baixo (mesma velocidade). Só existem as passagens em que isso é verdade no cubo
// real: a volta pelos lados (FRENTE, DIREITA, TRÁS, ESQUERDA) e o teto e o chão da FRENTE (SUPERIOR e
// INFERIOR). As outras bordas são parede. Assim toda face aparece em pé e voltar pelo mesmo buraco leva
// de volta para onde se veio. Na troca de face o cubo gira em 3D para o lado da saída.
// O rato sempre sai num BURACO da borda de entrada da face vizinha: os buracos das duas faces não precisam
// estar alinhados. Se essa borda tem mais de um buraco, vale o mais perto da mesma posição. Entrando por um
// buraco do lado fora da altura dele, o rato aparece pisando no fundo do buraco. Borda sem buraco = parede.
//
// COMO MONTAR UMA FASE
// 1) Room de (CUBO_VAO + 3*(CUBO_W+CUBO_VAO)) x (CUBO_VAO + 2*(CUBO_H+CUBO_VAO)) tiles = 74 x 30.
// 2) Um obj_cubo em qualquer lugar. A variável "faces" diz quais faces existem (padrão "FDTESI").
//    Nem toda fase precisa das 6 ("F" = fase de uma tela só): borda que leva a uma face que não existe é parede.
// 3) Cada face no seu encaixe (veja cubo_faces_base: coluna/linha de cada face).
//    Coluna 0: FRENTE e ESQUERDA, coluna 1: DIREITA e SUPERIOR, coluna 2: TRÁS e INFERIOR.
//    Deixe aberturas nas paredes da borda onde o rato deve passar, e um buraco na borda da face vizinha
//    que encosta nessa (em qualquer lugar dela: o rato vai até o buraco).
// 4) Um obj_player, um obj_chave e um obj_porta, como em qualquer fase (podem estar em faces diferentes).

#macro CUBO_W 22          // largura de cada face, em tiles
#macro CUBO_H 12          // altura de cada face, em tiles
#macro CUBO_VAO 2         // vão vazio entre as faces na room, em tiles
#macro CUBO_GIRO_T 2    // segundos do giro 3D entre as faces
#macro CUBO_PLANO_T 0.4   // segundos do giro no plano (face nova "de lado")

function cubo_ativo()
{
    return instance_exists(obj_cubo) && variable_global_exists("cubo") && is_struct(global.cubo);
}

// o jogo está parado por causa do cubo: girando entre as faces ou com o cubo inteiro aberto (Tab)
function cubo_girando()
{
    return cubo_ativo() && (global.cubo.giro_fase > 0 || global.cubo.insp);
}

// as 6 faces: letra, nome, cor, encaixe na room [coluna, linha] e orientação 3D
// (x para a direita, y para cima, z saindo da FRENTE em direção ao jogador)
function cubo_faces_base()
{
    return [
        {letra: "F", nome: "FRENTE",   cor: 0x4a7bd1, encaixe: [0, 0], n: [0, 0, 1],  r: [1, 0, 0],  u: [0, 1, 0]},
        {letra: "D", nome: "DIREITA",  cor: 0xd1574a, encaixe: [1, 0], n: [1, 0, 0],  r: [0, 0, -1], u: [0, 1, 0]},
        {letra: "T", nome: "TRÁS",     cor: 0x58b368, encaixe: [2, 0], n: [0, 0, -1], r: [-1, 0, 0], u: [0, 1, 0]},
        {letra: "E", nome: "ESQUERDA", cor: 0xd1a24a, encaixe: [0, 1], n: [-1, 0, 0], r: [0, 0, 1],  u: [0, 1, 0]},
        {letra: "S", nome: "SUPERIOR", cor: 0x9a6ad1, encaixe: [1, 1], n: [0, 1, 0],  r: [1, 0, 0],  u: [0, 0, -1]},
        {letra: "I", nome: "INFERIOR", cor: 0x4ab8c4, encaixe: [2, 1], n: [0, -1, 0], r: [1, 0, 0],  u: [0, 0, 1]}
    ];
}

// ---------- vetores 3D (arrays [x, y, z]) ----------
function v3_dot(_a, _b) { return _a[0] * _b[0] + _a[1] * _b[1] + _a[2] * _b[2]; }
function v3_esc(_a, _k) { return [_a[0] * _k, _a[1] * _k, _a[2] * _k]; }
function v3_soma(_a, _b) { return [_a[0] + _b[0], _a[1] + _b[1], _a[2] + _b[2]]; }
function v3_igual(_a, _b) { return abs(_a[0] - _b[0]) < 0.01 && abs(_a[1] - _b[1]) < 0.01 && abs(_a[2] - _b[2]) < 0.01; }

// bordas: 0 direita, 1 cima, 2 esquerda, 3 baixo. Direção de cada uma com "cima" positivo.
function cubo_dir_borda(_b) { return [[1, 0], [0, 1], [-1, 0], [0, -1]][_b]; }
function cubo_nome_borda(_b) { return ["direita", "cima", "esquerda", "baixo"][_b]; }

// monta global.cubo (chamado pelo obj_cubo). _letras: quais faces existem, ex. "FDTESI" ou "FDS"
function cubo_prepara(_letras)
{
    // retratos da fase anterior (ou da mesma fase, recomeçando): libera
    if (variable_global_exists("cubo") && is_struct(global.cubo) && variable_struct_exists(global.cubo, "retratos"))
    {
        for (var k = 0; k < 6; k++) if (surface_exists(global.cubo.retratos[k])) surface_free(global.cubo.retratos[k]);
    }
    var W = CUBO_W * TL, H = CUBO_H * TL;
    var faces = cubo_faces_base();
    var quantas = 0;
    for (var f = 0; f < 6; f++)
    {
        var fc = faces[f];
        fc.existe = (string_pos(fc.letra, string_upper(_letras)) > 0);
        if (fc.existe) quantas++;
        fc.ox = (CUBO_VAO + fc.encaixe[0] * (CUBO_W + CUBO_VAO)) * TL;
        fc.oy = (CUBO_VAO + fc.encaixe[1] * (CUBO_H + CUBO_VAO)) * TL;
    }
    // vizinhos (direita, cima, esquerda, baixo): a face do cubo que encosta naquela borda (só as que existem),
    // mas só quando a passagem é "reta": quem sai pela direita entra pela esquerda da outra face, quem sai por
    // cima entra por baixo. As bordas em que a face vizinha encosta "de lado" ou "de cabeça para baixo" são
    // parede. Sobram duas voltas fáceis de entender:
    //   andando para os lados: FRENTE -> DIREITA -> TRÁS -> ESQUERDA -> FRENTE
    //   subindo e descendo:    SUPERIOR <- FRENTE -> INFERIOR (só pelo teto e pelo chão da FRENTE)
    var viz = [];
    for (var f = 0; f < 6; f++)
    {
        var linha_viz = [-1, -1, -1, -1];
        for (var b = 0; b < 4; b++)
        {
            var be = cubo_dir_borda(b);
            var d = v3_soma(v3_esc(faces[f].r, be[0]), v3_esc(faces[f].u, be[1]));
            for (var g = 0; g < 6; g++)
            {
                if (!faces[f].existe || !faces[g].existe || !v3_igual(faces[g].n, d)) continue;
                // borda por onde se entra na face g: tem que ser a oposta à de saída
                var mx = -v3_dot(faces[f].n, faces[g].r), my = v3_dot(faces[f].n, faces[g].u);
                if (cubo_borda_entrada(mx, my) == (b + 2) % 4) linha_viz[b] = g;
            }
        }
        array_push(viz, linha_viz);
    }
    var atual = 0;
    while (atual < 5 && !faces[atual].existe) atual++;
    global.cubo = {
        W: W, H: H,
        faces: faces,
        quantas: quantas,
        viz: viz,
        atual: atual,             // face que a câmera mostra (a do rato)
        ultima_borda: 0,
        entrada: 0,               // por qual borda da face nova o rato entrou na última passagem
        giro_fase: 0,             // 0 parado, 1 giro 3D, 2 giro no plano
        giro_t: 0,                // 0 -> 1 dentro da fase do giro
        giro_b: 0,                // por qual borda o rato saiu da face antiga
        giro_k: 0,                // quartos de volta (anti-horário) da face nova em relação à antiga
        foto: -1,                 // retrato da face antiga para o giro
        mapa_t: 0,                // (antigo mapinha; sem uso)
        visitadas: [false, false, false, false, false, false],   // faces que o rato já viu
        retratos: [-1, -1, -1, -1, -1, -1],                      // imagem de cada face visitada (para o cubo inteiro)
        mini_de: [1, 0, 0, 0],    // minicubo: orientação no começo do giro
        mini_para: [1, 0, 0, 0],  // minicubo: orientação da face atual
        insp: false,              // cubo inteiro aberto (Tab)
        insp_face: 0,             // face que está de frente no cubo inteiro
        insp_de: [1, 0, 0, 0], insp_para: [1, 0, 0, 0], insp_anim: 1,   // virada entre as faces
        insp_t: 0,                // 0 -> 1 abrindo
        insp_arrasta: false, insp_mx: 0, insp_my: 0
    };
}

// em que face está o ponto (px da room)? -1 = no vão entre as faces
function cubo_face_em(_px, _py)
{
    var c = global.cubo;
    for (var f = 0; f < 6; f++)
    {
        var fc = c.faces[f];
        if (fc.existe && _px >= fc.ox && _px < fc.ox + c.W && _py >= fc.oy && _py < fc.oy + c.H) return f;
    }
    return -1;
}

// quem estava na face _f, no ponto (_lx,_ly) da borda _borda, com velocidade (_vx,_vy) (y da tela para baixo):
// onde aparece na face vizinha e com que velocidade. mx,my = direção de entrada (para dentro da face nova).
// Segue o cubo de verdade: entra pela borda da face nova que encosta na borda de saída (subindo pela
// DIREITA, entra pela borda direita da SUPERIOR, andando para a esquerda). A posição ao longo da aresta é
// proporcional (cada face vira o quadrado [-1,1]x[-1,1] de um cubo de lado 2) e a velocidade gira junto.
// A face nova sempre aparece em pé na tela (gravidade para baixo).
function cubo_converte(_f, _borda, _lx, _ly, _vx, _vy)
{
    var c = global.cubo;
    var A = c.faces[_f];
    var B = c.faces[c.viz[_f][_borda]];
    var be = cubo_dir_borda(_borda);
    var d = v3_soma(v3_esc(A.r, be[0]), v3_esc(A.u, be[1]));                      // direção 3D de saída
    var s = _lx / c.W * 2 - 1, t = 1 - _ly / c.H * 2;
    var P = v3_soma(v3_soma(A.n, v3_esc(A.r, s)), v3_esc(A.u, t));                 // ponto na aresta
    var V = v3_soma(v3_esc(A.r, _vx), v3_esc(A.u, -_vy));
    var vo = v3_dot(V, d);
    V = v3_soma(v3_soma(V, v3_esc(d, -vo)), v3_esc(A.n, -vo));                    // quem saía por "d" entra por "-n" de A
    return {
        lx: (v3_dot(P, B.r) + 1) / 2 * c.W,
        ly: (1 - v3_dot(P, B.u)) / 2 * c.H,
        vx: v3_dot(V, B.r),
        vy: -v3_dot(V, B.u),
        mx: -v3_dot(A.n, B.r),
        my: v3_dot(A.n, B.u)
    };
}

// por qual borda da face nova se entra, dada a direção de entrada (mx,my)
function cubo_borda_entrada(_mx, _my)
{
    if (_mx > 0.5) return 2;      // andando para a direita: entrou pela esquerda
    if (_mx < -0.5) return 0;
    if (_my > 0.5) return 1;      // descendo: entrou por cima
    return 3;
}

// buracos (trechos livres) na borda _b da face _f: o mais perto da posição _ao_longo (px ao longo da borda).
// Retorna [início, fim] em px locais ao longo da borda, ou undefined se a borda está toda fechada.
function cubo_buraco_perto(_f, _b, _ao_longo)
{
    var c = global.cubo;
    var F = c.faces[_f];
    var ci = floor(F.ox / TL), cj = floor(F.oy / TL);
    var vertical = (_b == 0 || _b == 2);
    var n = vertical ? CUBO_H : CUBO_W;
    var melhor = undefined, dist = 1000000;
    var ini = -1;
    for (var k = 1; k <= n - 1; k++)          // sem os cantos
    {
        var livre = false;
        if (k < n - 1)
        {
            var i = ci + (vertical ? ((_b == 0) ? CUBO_W - 1 : 0) : k);
            var j = cj + (vertical ? k : ((_b == 3) ? CUBO_H - 1 : 0));
            livre = !solido_rato(i, j);
        }
        if (livre && ini < 0) ini = k;
        if (!livre && ini >= 0)
        {
            var a0 = ini * TL, a1 = k * TL;
            var d = (_ao_longo < a0) ? a0 - _ao_longo : ((_ao_longo > a1) ? _ao_longo - a1 : 0);
            if (d < dist) { dist = d; melhor = [a0, a1]; }
            ini = -1;
        }
    }
    return melhor;
}

// se o meio de _o (com x, y, w, h, velh, velv) saiu da face _f, leva para a face vizinha.
// Retorna a face nova, -1 se não saiu, -2 se a borda está fechada (sem face ou parede do outro lado).
function cubo_atravessa(_o, _f)
{
    var c = global.cubo;
    var F = c.faces[_f];
    var W = c.W, H = c.H;
    var lx = _o.x + _o.w / 2 - F.ox;
    var ly = _o.y + _o.h / 2 - F.oy;
    // a borda que ele passou mais
    var borda = -1, passou = 0;
    if (lx > W && lx - W > passou) { borda = 0; passou = lx - W; }
    if (ly < 0 && -ly > passou) { borda = 1; passou = -ly; }
    if (lx < 0 && -lx > passou) { borda = 2; passou = -lx; }
    if (ly > H && ly - H > passou) { borda = 3; passou = ly - H; }
    if (borda < 0) return -1;
    c.ultima_borda = borda;

    var g = c.viz[_f][borda];
    if (g >= 0)
    {
        var ex = clamp([W, lx, 0, lx][borda], 0, W);
        var ey = clamp([ly, 0, ly, H][borda], 0, H);
        var dst = cubo_converte(_f, borda, ex, ey, _o.velh, _o.velv);
        // velocidade mínima para dentro: não fica preso na borda indo e voltando.
        // Entrando por BAIXO (subindo) o cubo dá um impulso, senão a gravidade devolveria o rato na hora.
        var minimo = (dst.my < -0.5) ? 260 : 60;
        var para_dentro = dst.vx * dst.mx + dst.vy * dst.my;
        if (para_dentro < minimo)
        {
            dst.vx += (minimo - para_dentro) * dst.mx;
            dst.vy += (minimo - para_dentro) * dst.my;
        }
        var G = c.faces[g];
        // sai no buraco da borda de entrada da face nova (o mais perto do ponto do cubo), mesmo que
        // os buracos das duas faces não estejam alinhados. Sem buraco nessa borda: ela é parede.
        var be_g = cubo_borda_entrada(dst.mx, dst.my);
        var ao_longo = (be_g == 0 || be_g == 2) ? dst.ly : dst.lx;
        var buraco = cubo_buraco_perto(g, be_g, ao_longo);
        if (buraco == undefined) g = -1;
    }
    if (g >= 0)
    {
        if (be_g == 0 || be_g == 2)
        {
            // borda do lado: dentro do buraco fica na mesma altura; fora dele, pisa no fundo do buraco
            if (dst.ly < buraco[0] || dst.ly > buraco[1]) dst.ly = buraco[1] - _o.h / 2;
            else dst.ly = clamp(dst.ly, buraco[0] + _o.h / 2, max(buraco[0] + _o.h / 2, buraco[1] - _o.h / 2));
        }
        else
        {
            if (buraco[1] - buraco[0] < _o.w) dst.lx = (buraco[0] + buraco[1]) / 2;
            else dst.lx = clamp(dst.lx, buraco[0] + _o.w / 2, buraco[1] - _o.w / 2);
        }
        var ant_x = _o.x, ant_y = _o.y, ant_h = _o.velh, ant_v = _o.velv;
        _o.x = G.ox + dst.lx + dst.mx * 2 - _o.w / 2;
        _o.y = G.oy + dst.ly + dst.my * 2 - _o.h / 2;
        // o corpo não pode ficar para fora da face nova ao longo da borda
        if (abs(dst.mx) < 0.5) _o.x = clamp(_o.x, G.ox, G.ox + W - _o.w);
        else _o.y = clamp(_o.y, G.oy, G.oy + H - _o.h);
        _o.velh = dst.vx;
        _o.velv = dst.vy;
        // entrou por baixo: o impulso não pode ser cortado como um pulo solto no meio
        if (dst.my < -0.5 && variable_instance_exists(_o, "tempo_impulso")) _o.tempo_impulso = 0.4;
        c.entrada = cubo_borda_entrada(dst.mx, dst.my);
        if (tile_sobreposto(_o, solido_rato) == undefined) return g;
        // encostou numa parede do outro lado: tenta escorregar um pouco ao longo da borda (até 8 px)
        var base_x = _o.x, base_y = _o.y;
        var tx = abs(dst.my), ty = abs(dst.mx);           // direção ao longo da borda
        for (var k = 1; k <= 8; k++)
        {
            for (var sinal = -1; sinal <= 1; sinal += 2)
            {
                _o.x = base_x + tx * k * sinal;
                _o.y = base_y + ty * k * sinal;
                if (tile_sobreposto(_o, solido_rato) == undefined) return g;
            }
        }
        // tem parede do outro lado: desfaz e a borda vira parede
        _o.x = ant_x; _o.y = ant_y; _o.velh = ant_h; _o.velv = ant_v;
    }
    switch (borda)
    {
        case 0: _o.x = min(_o.x, F.ox + W - _o.w); _o.velh = min(_o.velh, 0); break;
        case 1: _o.y = max(_o.y, F.oy); _o.velv = max(_o.velv, 0); break;
        case 2: _o.x = max(_o.x, F.ox); _o.velh = max(_o.velh, 0); break;
        case 3: _o.y = min(_o.y, F.oy + H - _o.h); _o.velv = min(_o.velv, 0); break;
    }
    return -2;
}

// começo da fase (Room Start, depois da grade montada): face do rato e da chave
function cubo_inicia()
{
    var c = global.cubo;
    var p = global.jogador;
    if (instance_exists(p))
    {
        var f = cubo_face_em(p.x + p.w / 2, p.y + p.h / 2);
        if (f >= 0) c.atual = f;
    }
    c.giro_fase = 0;
    c.mapa_t = (c.quantas > 1) ? 3 : 0;
    c.insp = false;
    c.visitadas[c.atual] = true;
    c.mini_para = cubo_q_face(c.atual);
    c.mini_de = c.mini_para;
    if (instance_exists(global.chave)) global.chave.cubo_face = c.atual;
}

// avança o giro entre as faces (o jogo fica parado enquanto isso; chamado pelo obj_game no End Step)
function cubo_passo_giro()
{
    var c = global.cubo;
    if (c.giro_fase == 1)
    {
        c.giro_t += DT / CUBO_GIRO_T;
        if (c.giro_t >= 1)
        {
            c.giro_t = 0;
            c.giro_fase = 0;              // a tela já girou junto: não tem segunda fase
        }
    }
    else if (c.giro_fase == 2)
    {
        c.giro_t += DT / CUBO_PLANO_T;
        if (c.giro_t >= 1) { c.giro_fase = 0; c.giro_t = 0; }
    }
}

// a cada quadro (obj_game.passo_fase, logo depois de o rato se mover)
function cubo_passo()
{
    var c = global.cubo;
    c.mapa_t = max(0, c.mapa_t - DT);
    var p = global.jogador;
    if (instance_exists(p) && !p.morto)
    {
        var g = cubo_atravessa(p, c.atual);
        if (g >= 0) cubo_troca_face(g, c.ultima_borda);
    }
    // a chave solta também atravessa as bordas (caindo, empurrada pelo vento...)
    var k = global.chave;
    if (instance_exists(k))
    {
        if (k.estado == "carried") k.cubo_face = c.atual;
        else if (k.estado == "home") { var fk = cubo_face_em(k.x + k.w / 2, k.y + k.h / 2); if (fk >= 0) k.cubo_face = fk; }
        else
        {
            if (!variable_instance_exists(k, "cubo_face") || k.cubo_face < 0) k.cubo_face = c.atual;
            var gk = cubo_atravessa(k, k.cubo_face);
            if (gk >= 0) k.cubo_face = gk;
        }
    }
}

// a câmera passa para a face _g; o cubo gira saindo pela borda _borda da face antiga
function cubo_troca_face(_g, _borda)
{
    var c = global.cubo;
    // retrato da face antiga (a application_surface ainda tem o último quadro dela)
    if (surface_exists(application_surface))
    {
        var sw = surface_get_width(application_surface), sh = surface_get_height(application_surface);
        if (!surface_exists(c.foto) || surface_get_width(c.foto) != sw || surface_get_height(c.foto) != sh)
        {
            if (surface_exists(c.foto)) surface_free(c.foto);
            c.foto = surface_create(sw, sh);
        }
        surface_copy(c.foto, 0, 0, application_surface);
        cubo_retrato(c.atual, c.foto);              // guarda como a face antiga estava (para o cubo inteiro)
    }
    c.mini_de = cubo_q_mini();
    c.mini_para = cubo_q_face(_g);
    c.visitadas[_g] = true;
    c.atual = _g;
    // o cubo gira para o lado em que o rato saiu (subiu: gira para cima), com a face nova em pé
    c.giro_b = _borda;
    // quantos quartos de volta a face nova está girada: a borda por onde se entrou tem que ficar
    // virada para a face antiga (o lado oposto ao da saída)
    // quantos quartos de volta (anti-horário) a face nova está girada: a borda por onde se entrou tem que ficar
    // virada para a face antiga. A tela gira junto com o cubo para desfazer isso.
    c.giro_k = ((((_borda + 2) - c.entrada) % 4) + 4) % 4;
    c.giro_fase = 1;
    c.giro_t = 0;
    c.mapa_t = 2.4;
    cubo_camera(max(1, window_get_width()), max(1, window_get_height()));
    var p = global.jogador;
    if (instance_exists(p))
    {
        p.escalando = 0;
        if (abs(p.velh) > 1) p.face = sign(p.velh);
    }
    toca_som("snd_solta", 0.35, 0.8);
}

// câmera na face atual: a face (22x12 tiles) ocupa a janela inteira
function cubo_camera(_ww, _wh)
{
    var c = global.cubo;
    var F = c.faces[c.atual];
    camera_set_view_size(view_camera[0], c.W, c.H);
    camera_set_view_pos(view_camera[0], F.ox, F.oy);
}

function cubo_suave(_t)
{
    _t = clamp(_t, 0, 1);
    return (_t < 0.5) ? 4 * _t * _t * _t : 1 - power(-2 * _t + 2, 3) / 2;
}

// ---------- giro 3D (Post Draw, em pixels da janela) ----------
// Uma caixa no meio da tela: a frente é a face antiga (retrato) e o lado da saída é a face nova (a
// application_surface, já com a câmera nela e o jogo parado). A caixa gira 90 graus em volta do eixo
// paralelo à aresta comum, com perspectiva, e recua um pouco no meio do giro para dar para ver o cubo.
// Coordenadas da caixa: "ce" ao longo da direção de saída, "cp" ao longo da aresta, "z" para o jogador.
function cubo_desenha_giro()
{
    var c = global.cubo;
    if (c.giro_fase == 0) return;
    var ww = window_get_width(), wh = window_get_height();
    if (ww <= 0 || wh <= 0) return;
    gpu_set_blendenable(true);
    gpu_set_texfilter(true);
    draw_set_alpha(1);
    draw_set_colour(make_colour_rgb(7, 9, 14));
    draw_rectangle(0, 0, ww, wh, false);
    draw_set_colour(c_white);

    if (c.giro_fase == 1 && surface_exists(c.foto))
    {
        var e = cubo_suave(c.giro_t);
        var th = e * pi / 2;
        var b = c.giro_b, k = c.giro_k;
        var dir = [[1, 0], [0, -1], [-1, 0], [0, 1]][b];     // saída em pixels da tela (y para baixo)
        var hor = (b == 0 || b == 2);
        var he = (hor ? ww : wh) / 2, hp = (hor ? wh : ww) / 2;
        // face nova girada k quartos: tamanho do retrato girado, encaixado no lado da caixa
        var rw = (k % 2 == 1) ? wh : ww, rh = (k % 2 == 1) ? ww : wh;
        var re = hor ? rw : rh, rp = hor ? rh : rw;
        var cs = min(1, 2 * hp / rp);
        var a = re * cs / 2;                                  // meia profundidade da caixa
        var sc = min(ww / rw, wh / rh);
        var dc = 2.6 * max(ww, wh);                           // distância da câmera
        // no fim a face nova ocupa a tela inteira (já desvirada pelo giro da tela)
        var S0 = (dc - a) / dc, S1 = (1 / cs) * (dc - he) / dc;
        var ang0 = (k == 3) ? 90 : -k * 90;              // giro da tela (graus, anti-horário) no fim
        var G = {
            ex: dir[0], ey: dir[1], px: hor ? 0 : 1, py: hor ? 1 : 0,
            co: cos(th), si: sin(th), dc: dc, cx: ww / 2, cy: wh / 2,
            S: lerp(S0, S1, e) * (1 - 0.24 * sin(pi * e)),
            he: he, hp: hp, a: a, ww: ww, wh: wh, cpc: rp * cs / 2, rw: rw, rh: rh, cs: cs, k: k,
            rc: dcos(ang0 * e), rs: dsin(ang0 * e)
        };
        var luz_a = 0.3 + 0.7 * G.co, luz_b = 0.3 + 0.7 * G.si;
        // a face mais funda primeiro
        if (a * G.co <= he * G.si)
        {
            cubo_lado_antigo(G, c.foto, luz_a);
            cubo_lado_novo(G, luz_b);
        }
        else
        {
            cubo_lado_novo(G, luz_b);
            cubo_lado_antigo(G, c.foto, luz_a);
        }
        // aresta comum: um fio de luz
        var p1 = cubo_projeta(G, he, -hp, a), p2 = cubo_projeta(G, he, hp, a);
        draw_set_alpha(0.55 * sin(pi * e));
        draw_set_colour(make_colour_rgb(255, 236, 170));
        draw_line_width(p1[0], p1[1], p2[0], p2[1], max(1, ww / 480));
        draw_set_alpha(1);
        draw_set_colour(c_white);
    }
    else
    {
        // a face nova chegou de lado: gira no plano até ficar em pé (encolhe para caber na janela)
        var k2 = c.giro_k;
        var ang0 = (k2 == 3) ? -90 : k2 * 90;
        var ang = (c.giro_fase == 2) ? ang0 * (1 - cubo_suave(c.giro_t)) : 0;
        var ra = degtorad(ang);
        var cr = cos(ra), sr = sin(ra);
        var s = min(ww / (abs(cr) * ww + abs(sr) * wh), wh / (abs(sr) * ww + abs(cr) * wh));
        var cantos = [[-1, -1], [1, -1], [1, 1], [-1, 1]];
        var uvs = [[0, 0], [1, 0], [1, 1], [0, 1]];
        var pts = [];
        for (var q = 0; q < 4; q++)
        {
            var dx = cantos[q][0] * ww / 2 * s, dy = cantos[q][1] * wh / 2 * s;
            array_push(pts, [ww / 2 + dx * cr + dy * sr, wh / 2 - dx * sr + dy * cr]);
        }
        draw_primitive_begin_texture(pr_trianglelist, surface_get_texture(application_surface));
        var ordem = [0, 1, 2, 0, 2, 3];
        for (var q = 0; q < 6; q++)
        {
            var o = ordem[q];
            draw_vertex_texture_colour(pts[o][0], pts[o][1], uvs[o][0], uvs[o][1], c_white, 1);
        }
        draw_primitive_end();
    }
    gpu_set_texfilter(false);
}

// ponto da caixa (ce, cp, z) girado e projetado na tela
function cubo_projeta(_G, _ce, _cp, _z)
{
    var ce2 = _ce * _G.co - _z * _G.si;
    var z2 = _ce * _G.si + _z * _G.co;
    var f = _G.dc / (_G.dc - z2) * _G.S;
    var X = (ce2 * _G.ex + _cp * _G.px) * f, Y = (ce2 * _G.ey + _cp * _G.py) * f;
    // a tela gira junto (desvira a face nova que encosta de lado)
    return [_G.cx + X * _G.rc + Y * _G.rs, _G.cy - X * _G.rs + Y * _G.rc];
}

// frente da caixa: o retrato da face antiga
function cubo_lado_antigo(_G, _foto, _luz)
{
    var pts = [];
    var NI = 16, NJ = 8;
    for (var i = 0; i <= NI; i++)
    {
        for (var j = 0; j <= NJ; j++)
        {
            var ce = lerp(-_G.he, _G.he, i / NI), cp = lerp(-_G.hp, _G.hp, j / NJ);
            var X = ce * _G.ex + cp * _G.px, Y = ce * _G.ey + cp * _G.py;
            var s = cubo_projeta(_G, ce, cp, _G.a);
            array_push(pts, [s[0], s[1], X / _G.ww + 0.5, Y / _G.wh + 0.5]);
        }
    }
    cubo_malha(pts, NI, NJ, surface_get_texture(_foto), _luz);
}

// lado da caixa: a face nova (girada k quartos, encaixada no lado; sobras escuras)
function cubo_lado_novo(_G, _luz)
{
    var NI = 16, NJ = 8;
    // fundo escuro do lado inteiro
    var pts = [];
    for (var i = 0; i <= 1; i++)
    {
        for (var j = 0; j <= 1; j++)
        {
            var s = cubo_projeta(_G, _G.he, lerp(-_G.hp, _G.hp, j), lerp(_G.a, -_G.a, i));
            array_push(pts, [s[0], s[1], 0, 0]);
        }
    }
    cubo_malha(pts, 1, 1, -1, _luz * 0.2);
    // a imagem da face nova
    pts = [];
    for (var i = 0; i <= NI; i++)
    {
        for (var j = 0; j <= NJ; j++)
        {
            var z = lerp(_G.a, -_G.a, i / NI), cp = lerp(-_G.cpc, _G.cpc, j / NJ);
            // onde o ponto fica na tela quando o giro terminar (antes da escala final)
            var X = -z * _G.ex + cp * _G.px, Y = -z * _G.ey + cp * _G.py;
            var u2 = X / (_G.rw * _G.cs) + 0.5, v2 = Y / (_G.rh * _G.cs) + 0.5;
            var u = u2, v = v2;
            if (_G.k == 1) { u = 1 - v2; v = u2; }
            else if (_G.k == 2) { u = 1 - u2; v = 1 - v2; }
            else if (_G.k == 3) { u = v2; v = 1 - u2; }
            var s = cubo_projeta(_G, _G.he, cp, z);
            array_push(pts, [s[0], s[1], u, v]);
        }
    }
    cubo_malha(pts, NI, NJ, surface_get_texture(application_surface), _luz);
}

// desenha uma malha (NI+1) x (NJ+1) de pontos [x, y, u, v] (linha por linha) em triângulos.
// Dividir em pedaços deixa a textura certa na perspectiva. _tex -1 = cor lisa.
function cubo_malha(_pts, _ni, _nj, _tex, _luz)
{
    var lv = clamp(_luz, 0, 1) * 255;
    var col = make_colour_rgb(lv, lv, lv);
    if (_tex == -1) draw_primitive_begin(pr_trianglelist);
    else draw_primitive_begin_texture(pr_trianglelist, _tex);
    var L = _nj + 1;
    for (var i = 0; i < _ni; i++)
    {
        for (var j = 0; j < _nj; j++)
        {
            var a0 = i * L + j, a1 = (i + 1) * L + j;
            var idx = [a0, a1, a1 + 1, a0, a1 + 1, a0 + 1];
            for (var t = 0; t < 6; t++)
            {
                var v = _pts[idx[t]];
                if (_tex == -1) draw_vertex_colour(v[0], v[1], col, 1);
                else draw_vertex_texture_colour(v[0], v[1], v[2], v[3], col, 1);
            }
        }
    }
    draw_primitive_end();
}

// ---------- quaternions [w, x, y, z] (orientação do minicubo e do cubo inteiro) ----------
function q_mult(_a, _b)
{
    return [
        _a[0] * _b[0] - _a[1] * _b[1] - _a[2] * _b[2] - _a[3] * _b[3],
        _a[0] * _b[1] + _a[1] * _b[0] + _a[2] * _b[3] - _a[3] * _b[2],
        _a[0] * _b[2] - _a[1] * _b[3] + _a[2] * _b[0] + _a[3] * _b[1],
        _a[0] * _b[3] + _a[1] * _b[2] - _a[2] * _b[1] + _a[3] * _b[0]
    ];
}

function q_norm(_qt)
{
    var m = sqrt(_qt[0] * _qt[0] + _qt[1] * _qt[1] + _qt[2] * _qt[2] + _qt[3] * _qt[3]);
    if (m <= 0) return [1, 0, 0, 0];
    return [_qt[0] / m, _qt[1] / m, _qt[2] / m, _qt[3] / m];
}

function q_eixo(_ex, _ey, _ez, _ang)
{
    var sa = sin(_ang / 2);
    return [cos(_ang / 2), _ex * sa, _ey * sa, _ez * sa];
}

function q_slerp(_a, _b, _t)
{
    var d = _a[0] * _b[0] + _a[1] * _b[1] + _a[2] * _b[2] + _a[3] * _b[3];
    var b = _b;
    if (d < 0) { d = -d; b = [-_b[0], -_b[1], -_b[2], -_b[3]]; }
    if (d > 0.9995) return q_norm([lerp(_a[0], b[0], _t), lerp(_a[1], b[1], _t), lerp(_a[2], b[2], _t), lerp(_a[3], b[3], _t)]);
    var th = arccos(clamp(d, -1, 1));
    var s0 = sin((1 - _t) * th) / sin(th), s1 = sin(_t * th) / sin(th);
    return [_a[0] * s0 + b[0] * s1, _a[1] * s0 + b[1] * s1, _a[2] * s0 + b[2] * s1, _a[3] * s0 + b[3] * s1];
}

// matriz de rotação (linhas) a partir do quaternion
function q_matriz(_qt)
{
    var qw = _qt[0], qx = _qt[1], qy = _qt[2], qz = _qt[3];
    return [
        [1 - 2 * (qy * qy + qz * qz), 2 * (qx * qy - qz * qw), 2 * (qx * qz + qy * qw)],
        [2 * (qx * qy + qz * qw), 1 - 2 * (qx * qx + qz * qz), 2 * (qy * qz - qx * qw)],
        [2 * (qx * qz - qy * qw), 2 * (qy * qz + qx * qw), 1 - 2 * (qx * qx + qy * qy)]
    ];
}

function q_de_matriz(_R)
{
    var tr = _R[0][0] + _R[1][1] + _R[2][2];
    var s;
    if (tr > 0)
    {
        s = sqrt(tr + 1) * 2;
        return q_norm([0.25 * s, (_R[2][1] - _R[1][2]) / s, (_R[0][2] - _R[2][0]) / s, (_R[1][0] - _R[0][1]) / s]);
    }
    if (_R[0][0] > _R[1][1] && _R[0][0] > _R[2][2])
    {
        s = sqrt(1 + _R[0][0] - _R[1][1] - _R[2][2]) * 2;
        return q_norm([(_R[2][1] - _R[1][2]) / s, 0.25 * s, (_R[0][1] + _R[1][0]) / s, (_R[0][2] + _R[2][0]) / s]);
    }
    if (_R[1][1] > _R[2][2])
    {
        s = sqrt(1 + _R[1][1] - _R[0][0] - _R[2][2]) * 2;
        return q_norm([(_R[0][2] - _R[2][0]) / s, (_R[0][1] + _R[1][0]) / s, 0.25 * s, (_R[1][2] + _R[2][1]) / s]);
    }
    s = sqrt(1 + _R[2][2] - _R[0][0] - _R[1][1]) * 2;
    return q_norm([(_R[1][0] - _R[0][1]) / s, (_R[0][2] + _R[2][0]) / s, (_R[1][2] + _R[2][1]) / s, 0.25 * s]);
}

function q_aplica(_R, _v)
{
    return [_R[0][0] * _v[0] + _R[0][1] * _v[1] + _R[0][2] * _v[2],
            _R[1][0] * _v[0] + _R[1][1] * _v[1] + _R[1][2] * _v[2],
            _R[2][0] * _v[0] + _R[2][1] * _v[1] + _R[2][2] * _v[2]];
}

// orientação que deixa a face _f de frente e em pé, inclinada para mostrar o topo e o lado direito.
// _inclina: 1 = bem inclinado (minicubo), 0 = totalmente de frente
#macro CUBO_INCLINA_TAB 1         // inclinação do cubo inteiro (Tab): igual à do minicubo
function cubo_q_face(_f, _inclina = 1)
{
    var F = global.cubo.faces[_f];
    var qf = q_de_matriz([F.r, F.u, F.n]);
    var inclina = q_mult(q_eixo(1, 0, 0, 0.42 * _inclina), q_eixo(0, 1, 0, -0.5 * _inclina));
    return q_norm(q_mult(inclina, qf));
}

// orientação do minicubo agora (gira junto com a troca de face)
function cubo_q_mini()
{
    var c = global.cubo;
    if (c.giro_fase == 1) return q_slerp(c.mini_de, c.mini_para, cubo_suave(c.giro_t));
    return c.mini_para;
}

// guarda uma imagem pequena da face _f (para mostrar no cubo inteiro)
function cubo_retrato(_f, _origem)
{
    var c = global.cubo;
    if (!surface_exists(_origem)) return;
    if (!surface_exists(c.retratos[_f])) c.retratos[_f] = surface_create(352, 192);
    surface_set_target(c.retratos[_f]);
    draw_clear_alpha(c_black, 1);
    gpu_set_texfilter(true);
    draw_surface_stretched(_origem, 0, 0, 352, 192);
    gpu_set_texfilter(false);
    surface_reset_target();
}

// ponto da superfície do cubo (face _f, coordenadas s,t em -1..1, um pouco para fora _fora) -> tela
function cubo_ponto_tela(_R, _f, _s, _t, _fora, _cx, _cy, _tam, _asp = 1)
{
    var F = global.cubo.faces[_f];
    var P = v3_soma(v3_soma(v3_esc(F.n, 1 + _fora), v3_esc(F.r, _s)), v3_esc(F.u, _t));
    var v = q_aplica(_R, P);
    var d = 5;
    var k = d / (d - v[2]) * _tam;
    return [_cx + v[0] * k * _asp, _cy - v[1] * k, v[2]];
}

// a face _f está virada para quem olha?
function cubo_face_visivel(_R, _f)
{
    var F = global.cubo.faces[_f];
    var nv = q_aplica(_R, F.n);
    return nv[0] * (0 - nv[0]) + nv[1] * (0 - nv[1]) + nv[2] * (5 - nv[2]) > 0;
}

// posição (s,t) de uma instância na face dela
function cubo_st_de(_o)
{
    var c = global.cubo;
    var f = cubo_face_em(_o.x + 8, _o.y + 8);
    if (f < 0) return undefined;
    var F = c.faces[f];
    return [f, (_o.x + 8 - F.ox) / c.W * 2 - 1, 1 - (_o.y + 8 - F.oy) / c.H * 2];
}

// desenha o cubo (minicubo ou cubo inteiro) no GUI. _textura: usa os retratos das faces visitadas.
// Luz suave vinda de cima (cada face mais clara em cima), bordas com chanfro claro/escuro, a face atual com
// contorno dourado que pulsa e faces não exploradas (ou que a fase não tem) em ardósia escura com "?".
function cubo_desenha_3d(_qt, _cx, _cy, _tam, _alfa, _textura, _asp = 1)
{
    var c = global.cubo;
    var R = q_matriz(_qt);
    var pulso = 0.5 + 0.5 * sin(current_time / 260);
    for (var f = 0; f < 6; f++)
    {
        var F = c.faces[f];
        if (!cubo_face_visivel(R, f)) continue;
        var nv = q_aplica(R, F.n);
        var luz = 0.5 + 0.5 * clamp(nv[2] * 0.8 + nv[1] * 0.35, 0, 1);       // de frente e virada para cima: mais clara
        var visitada = F.existe && c.visitadas[f];        // face que a fase não tem: igual a uma não explorada
        var com_foto = _textura && visitada && surface_exists(c.retratos[f]);
        var N = _textura ? 6 : 2;
        var pts = [];
        for (var i = 0; i <= N; i++)
        {
            for (var j = 0; j <= N; j++)
            {
                var sp = -1 + 2 * j / N, tp = 1 - 2 * i / N;
                var pt = cubo_ponto_tela(R, f, sp, tp, 0, _cx, _cy, _tam, _asp);
                array_push(pts, [pt[0], pt[1], (sp + 1) / 2, (1 - tp) / 2, tp]);
            }
        }
        // cor de cada vértice: base da face, mais clara em cima
        var base;
        if (com_foto) base = c_white;
        else if (visitada) base = cor_rgb(F.cor);
        else base = cor_rgb(0x1c2638);
        var L = N + 1;
        if (com_foto) draw_primitive_begin_texture(pr_trianglelist, surface_get_texture(c.retratos[f]));
        else draw_primitive_begin(pr_trianglelist);
        for (var i = 0; i < N; i++)
        {
            for (var j = 0; j < N; j++)
            {
                var a0 = i * L + j, a1 = (i + 1) * L + j;
                var idx = [a0, a1, a1 + 1, a0, a1 + 1, a0 + 1];
                for (var t = 0; t < 6; t++)
                {
                    var v = pts[idx[t]];
                    var lv = clamp(luz * (0.86 + 0.14 * (v[4] + 1) / 2), 0, 1);
                    var col = merge_colour(base, c_black, 1 - lv);
                    if (com_foto) draw_vertex_texture_colour(v[0], v[1], v[2], v[3], col, _alfa);
                    else draw_vertex_colour(v[0], v[1], col, _alfa);
                }
            }
        }
        draw_primitive_end();
        if (!visitada && _textura)
        {
            var m = cubo_ponto_tela(R, f, 0, 0, 0, _cx, _cy, _tam, _asp);
            var tq = clamp(nv[2], 0.3, 1);
            draw_sprite_ext(spr_brilho, 0, m[0], m[1], _tam / 60, _tam / 60, 0, cor_rgb(0x6a7fb0), 0.18 * _alfa * tq);
            draw_set_alpha(_alfa * tq);
            desenha_texto("?", m[0], m[1] + 1, 0x7f8db0, "center", max(8, _tam / 3.2));
            draw_set_alpha(1);
        }
        // bordas: linha escura e um fio claro por cima (chanfro)
        var cantos = [[-1, 1], [1, 1], [1, -1], [-1, -1]];
        var cp = [];
        for (var k = 0; k < 4; k++) array_push(cp, cubo_ponto_tela(R, f, cantos[k][0], cantos[k][1], 0.002, _cx, _cy, _tam, _asp));
        var grossa = max(0.8, _tam / 26);
        draw_set_alpha(_alfa);
        for (var k = 0; k < 4; k++)
        {
            var a = cp[k], b = cp[(k + 1) % 4];
            draw_set_colour(c_black);
            draw_line_width(a[0], a[1], b[0], b[1], grossa * 1.6);
            draw_set_colour(merge_colour(base, c_white, 0.55));
            draw_set_alpha(_alfa * (visitada ? 0.35 : 0.18));
            draw_line_width(a[0], a[1], b[0], b[1], max(0.5, grossa * 0.45));
            draw_set_alpha(_alfa);
        }
        // face atual: contorno dourado com brilho que pulsa
        if (f == c.atual)
        {
            for (var k2 = 0; k2 < 4; k2++)
            {
                var a2 = cp[k2], b2 = cp[(k2 + 1) % 4];
                draw_set_colour(cor_rgb(0xffd84a));
                draw_set_alpha(_alfa * (0.18 + 0.2 * pulso));
                draw_line_width(a2[0], a2[1], b2[0], b2[1], grossa * 4.5);
                draw_set_alpha(_alfa);
                draw_set_colour(cor_rgb(0xffe98a));
                draw_line_width(a2[0], a2[1], b2[0], b2[1], grossa * 1.4);
            }
        }
    }
    draw_set_colour(c_white);
    draw_set_alpha(1);
}

// sombra suave embaixo do cubo
function cubo_sombra(_cx, _cy, _w, _h, _a)
{
    draw_set_colour(c_black);
    for (var k = 0; k < 4; k++)
    {
        draw_set_alpha(_a * 0.25);
        var ww = _w * (1 - k * 0.18), hh = _h * (1 - k * 0.18);
        draw_ellipse(_cx - ww, _cy - hh, _cx + ww, _cy + hh, false);
    }
    draw_set_alpha(1);
    draw_set_colour(c_white);
}

// minicubo no canto de cima à direita: gira junto com as trocas de face e destaca a face atual
function cubo_desenha_minicubo()
{
    var c = global.cubo;
    if (c.quantas <= 1 || c.insp) return;
    var cx = VW - 26, cy = 25 + sin(current_time / 700) * 0.8;
    desenha_painel(VW - 50, 3, 47, 52, 0.55, 0x3b4a63);
    draw_sprite_ext(spr_brilho, 0, cx, cy, 0.9, 0.9, 0, cor_rgb(0x4a6aa8), 0.16);
    cubo_sombra(cx, 42, 12, 2.5, 0.8);
    cubo_desenha_3d(cubo_q_mini(), cx, cy, 11, 0.95, false);
    desenha_texto("TAB", cx, 49.5, 0x6f7d96, "center", 7);
}

// ---------- cubo inteiro (Tab): o jogo para e dá para olhar o cubo face por face ----------
// As setas viram o cubo para a face vizinha daquele lado, do mesmo jeito que ele gira na fase: cada face aparece
// sempre em pé, como o rato a vê. Faces não exploradas ficam escuras.
function cubo_abre_inspecao()
{
    var c = global.cubo;
    if (c.quantas <= 1 || c.giro_fase > 0) return;
    if (surface_exists(application_surface)) cubo_retrato(c.atual, application_surface);
    c.insp = true;
    c.insp_t = 0;
    c.insp_face = c.atual;
    c.insp_de = cubo_q_face(c.atual, CUBO_INCLINA_TAB);
    c.insp_para = c.insp_de;
    c.insp_anim = 1;
    c.insp_arrasta = false;
    toca_som("snd_menu_ok", 0.6);
}

// vira o cubo inteiro para a face vizinha pela borda _b (0 direita, 1 cima, 2 esquerda, 3 baixo)
function cubo_insp_vira(_b)
{
    var c = global.cubo;
    if (c.insp_anim < 1) return;
    var g = c.viz[c.insp_face][_b];
    if (g < 0) { toca_som("snd_pouso", 0.4, 0.7); return; }      // borda sem face: não vira
    c.insp_de = c.insp_para;
    c.insp_para = cubo_q_face(g, CUBO_INCLINA_TAB);
    c.insp_face = g;
    c.insp_anim = 0;
    toca_som("snd_solta", 0.3, 0.9);
}

function cubo_q_insp()
{
    var c = global.cubo;
    return q_slerp(c.insp_de, c.insp_para, cubo_suave(c.insp_anim));
}

// teclado/mouse do cubo inteiro (obj_ui, durante a fase). Retorna true se ele está aberto (e usou o teclado)
function cubo_le_inspecao()
{
    var c = global.cubo;
    if (!c.insp)
    {
        if (keyboard_check_pressed(vk_tab)) { cubo_abre_inspecao(); return c.insp; }
        return false;
    }
    c.insp_t = min(1, c.insp_t + DT / 0.25);
    c.insp_anim = min(1, c.insp_anim + DT / 0.45);
    if (keyboard_check_pressed(vk_tab) || keyboard_check_pressed(vk_escape))
    {
        c.insp = false;
        toca_som("snd_menu_volta", 0.6);
        return true;
    }
    if (keyboard_check_pressed(ord("R")) && c.insp_face != c.atual)          // volta para a face onde o rato está
    {
        c.insp_de = cubo_q_insp(); c.insp_para = cubo_q_face(c.atual, CUBO_INCLINA_TAB); c.insp_face = c.atual; c.insp_anim = 0;
        return true;
    }
    if (keyboard_check_pressed(vk_right) || keyboard_check_pressed(ord("D"))) cubo_insp_vira(0);
    else if (keyboard_check_pressed(vk_up) || keyboard_check_pressed(ord("W"))) cubo_insp_vira(1);
    else if (keyboard_check_pressed(vk_left) || keyboard_check_pressed(ord("A"))) cubo_insp_vira(2);
    else if (keyboard_check_pressed(vk_down) || keyboard_check_pressed(ord("S"))) cubo_insp_vira(3);
    // arrastar com o mouse: puxar para um lado vira o cubo como as setas
    var mx = mouse_layout_x(), my = mouse_layout_y();
    if (mouse_check_button_pressed(mb_left)) { c.insp_arrasta = true; c.insp_mx = mx; c.insp_my = my; }
    if (!mouse_check_button(mb_left)) c.insp_arrasta = false;
    if (c.insp_arrasta)
    {
        var dx = mx - c.insp_mx, dy = my - c.insp_my;
        if (max(abs(dx), abs(dy)) >= 24)
        {
            // arrastar para a esquerda traz a face da direita (como empurrar o cubo)
            if (abs(dx) > abs(dy)) cubo_insp_vira(dx < 0 ? 0 : 2);
            else cubo_insp_vira(dy > 0 ? 1 : 3);
            c.insp_arrasta = false;
        }
    }
    return true;
}

function cubo_desenha_inspecao()
{
    var c = global.cubo;
    if (!c.insp) return;
    var e = cubo_suave(c.insp_t);
    var agora = current_time / 1000;
    // fundo: véu escuro com degradê, brilho atrás do cubo e poeira flutuando
    desenha_rect_alfa(0, 0, VW, VH, 0x05080f, 0.82 * e);
    draw_set_alpha(0.55 * e);
    draw_rectangle_colour(0, 0, VW, VH, cor_rgb(0x15223d), cor_rgb(0x15223d), cor_rgb(0x05070c), cor_rgb(0x05070c), false);
    draw_set_alpha(1);
    var cx = lerp(VW - 26, VW / 2, e), cy = lerp(25, VH / 2 - 16, e) + sin(agora * 1.6) * 2 * e;
    draw_sprite_ext(spr_brilho, 0, cx, cy, 4.2 * e + 0.4, 3.4 * e + 0.4, 0, cor_rgb(0x3d5fa8), 0.22 * e);
    for (var k = 0; k < 26; k++)
    {
        var px = (k * 97.3 + agora * (6 + (k % 5) * 2)) % VW;
        var py = (k * 53.7 + sin(agora * 0.7 + k) * 8 + VH) % VH;
        desenha_rect_alfa(px, py, 1, 1, 0xaec4ff, (0.12 + 0.12 * ((k * 7) % 3)) * e);
    }
    var tam = lerp(11, 54, e);
    cubo_sombra(cx, cy + tam * 1.78, tam * 1.5, tam * 0.2, e);
    cubo_desenha_3d(cubo_q_insp(), cx, cy, tam, e, true);
    if (e < 1) return;

    desenha_titulo_faixa("O CUBO", "As faces que você já explorou");
    // setas para os lados que têm passagem (com o nome da face, se você já esteve lá)
    var dirs = [[1, 0], [0, -1], [-1, 0], [0, 1]];
    var dist = [124, 84, 124, 104];
    var pulso = 0.5 + 0.5 * sin(agora * 4);
    for (var b = 0; b < 4; b++)
    {
        var g = c.viz[c.insp_face][b];
        if (g < 0) continue;
        var dx = dirs[b][0], dy = dirs[b][1];
        var ax = cx + dx * (dist[b] + pulso * 3), ay = cy + dy * (dist[b] + pulso * 3);
        var qx = -dy, qy = dx;                                   // perpendicular
        draw_set_alpha(0.55 + 0.45 * pulso);
        draw_set_colour(cor_rgb(0xffd84a));
        draw_triangle(ax + dx * 7, ay + dy * 7, ax + qx * 6, ay + qy * 6, ax - qx * 6, ay - qy * 6, false);
        draw_set_alpha(1);
        draw_set_colour(c_white);
        var nome = c.visitadas[g] ? c.faces[g].nome : "?";
        if (b == 0 || b == 2) desenha_texto(nome, ax, ay + 13, 0x9fb0cc, "center", 7);
        else desenha_texto(nome, ax + 11, ay, 0x9fb0cc, "left", 7);
    }
    // nome da face que está de frente
    var nome_f = c.visitadas[c.insp_face] ? c.faces[c.insp_face].nome : "?";
    var aqui = (c.insp_face == c.atual);
    var txt = nome_f + (aqui ? "  ·  VOCÊ ESTÁ AQUI" : "");
    var lw = largura_texto(txt, 9) + 22;
    desenha_painel(VW / 2 - lw / 2, 238, lw, 15, 0.85, aqui ? 0xb8952a : 0x4a5a78);
    desenha_texto(txt, VW / 2, 246, aqui ? 0xffd84a : 0xdfe6f2, "center", 9);
    desenha_dicas(264, [["Setas", "virar"], ["R", "face atual"], ["Tab", "voltar"]]);
}

// ---------- mapinha do cubo (GUI, dentro de gui_comeca) ----------
// Aparece no canto depois de cada troca de face, no começo das fases com mais de uma face e na pausa,
// e some devagar. Mostra a planificação em cruz, a face atual, a chave e a porta.
function cubo_desenha_mapa()
{
    var c = global.cubo;
    if (c.quantas <= 1) return;
    var alfa = global.pausa ? 1 : clamp(c.mapa_t / 0.6, 0, 1);
    if (c.giro_fase > 0) alfa = 1;
    if (alfa <= 0) return;
    var cel = 13;
    var x0 = VW - cel * 4 - 10, y0 = 10;
    desenha_rect_alfa(x0 - 4, y0 - 4, cel * 4 + 8, cel * 3 + 8, 0x0b0e15, 0.6 * alfa);
    var pos = [[1, 1], [2, 1], [3, 1], [0, 1], [1, 0], [1, 2]];      // F D T E S I na planificação em cruz
    var face_chave = (instance_exists(global.chave) && variable_instance_exists(global.chave, "cubo_face")) ? global.chave.cubo_face : -1;
    var face_porta = instance_exists(obj_porta) ? cubo_face_em(obj_porta.x + 8, obj_porta.y + 8) : -1;
    for (var f = 0; f < 6; f++)
    {
        var fc = c.faces[f];
        if (!fc.existe) continue;
        var cx = x0 + pos[f][0] * cel, cy = y0 + pos[f][1] * cel;
        var e_atual = (f == c.atual);
        if (e_atual) desenha_rect_alfa(cx, cy, cel, cel, 0xffd84a, alfa);
        desenha_rect_alfa(cx + 1, cy + 1, cel - 2, cel - 2, fc.cor, (e_atual ? 1 : 0.45) * alfa);
        if (f == face_chave && !global.tem_chave) draw_sprite_ext(spr_chave, 0, cx + cel / 2, cy + cel / 2, 0.45, 0.45, 0, c_white, alfa);
        if (f == face_porta) desenha_rect_alfa(cx + cel - 5, cy + cel - 6, 3, 4, 0x8a4b2a, alfa);
    }
}
