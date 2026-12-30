// ===== variáveis globais =====
// Chamada uma vez pelo obj_game. Tudo que mais de um objeto precisa ler fica aqui.

function inicia_globais()
{
    global.gui_bx = 0; global.gui_by = 0; global.gui_bw = VW; global.gui_bh = VH;      // área da janela no layout (gui_comeca)
    global.debug = false;
    global.treme = 0;               // força da tremida de tela (treme)
    global.congela = 0;             // pausa de impacto em segundos

    // tamanho da fase atual em tiles (obj_game acerta isso a cada room) e fonte de alta resolução
    global.colunas = 30;
    global.linhas = 17;
    cria_fonte();
    inicia_audio();
    entrada_inicia();       // teclado / controle (scr_entrada)

    // tempo, avisos e telas
    global.tempo_jogo = 0;          // relógio de animação (nunca para)
    global.piscada = 0;             // flash branco da tela
    global.aviso_texto = "";
    global.aviso_tempo = 0;
    global.tempo_tela = 0;          // tempo desde que a tela atual abriu
    global.estado = "title";        // title, select, play, clear, win, lista_custom, editor
    global.modo = "normal";         // normal, challenge, teste (testando no editor) ou custom (fase do jogador)
    global.menu_cursor = 0;
    global.fase_cursor = 0;
    global.sel_rol = -99999;        // rolagem da escolha de fase (-99999: centraliza no escolhido)
    global.sel_rol_v = 0;
    global.cfg_cursor = 0;
    global.cfg_confirma = false;    // true = esperando o segundo Enter para apagar o progresso
    global.cfg_nome_edit = false;   // true = digitando o nome do jogador (CONFIGURAÇÕES)
    global.cfg_nome_antes = "";
    global.ext_cursor = 0;          // tela EXTRAS: 0 modo desafio, 1 criar fases
    global.des_cursor = 0;          // linha do menu do modo desafio
    global.cfg_cursor = 0;          // linha escolhida em CONFIGURAÇÕES
    global.pausa = false;              // true quando o menu de pausa está aberto
    global.pausa_cursor = 0;            // escolha do menu de pausa
    global.pausa_sair_confirma = false;
    global.volta_para_pausa = false; // sub-popup de confirmar saída dentro do pausa       // x da moldura dourada na seleção de mundo (desliza até o escolhido)
    global.sair_confirma = false;   // popup "sair do jogo?" aberto na tela inicial
    global.sair_op = 1;             // 0 = SIM, 1 = NÃO

    // criador de fases
    global.ed = undefined;          // fase que está no editor: {nome, grade, validada, slot}
    global.custom_salvas = [];      // fases do jogador (criadas ou importadas), todas já validadas
    global.custom_atual = undefined;    // fase criada que está rodando na rm_custom
    global.trapaceou = false;       // usou cheat durante o teste (então não vale como validação)

    global.tempo_gravar = 20;       // segundos até gravar as estatísticas de novo
    global.stats = {tempo: 0, mortes: 0, conclusoes: 0, fases_criadas: 0};

    // cheats
    global.cheat = false;
    global.invencivel = false;

    // contadores
    global.mortes = 0;              // mortes no modo desafio
    global.tempo_total = 0;
    global.mortes_fase = 0;
    global.tempo_fase = 0;
    global.tochas_apagadas = 0;     // alavancas que o rato puxou na fase (meta "sem puxar a alavanca")
    global.chaves_soltas = 0;
    global.estrelas_fase = [false, false, false];
    global.queijo_fase = -1;
    global.novo_recorde = false;

    // estado da fase que está rodando
    global.fase_atual = 0;          // índice em global.fases (-1 = sala de teste fora da lista)
    global.info_fase = undefined;   // struct com nome, tempo_par, dica... da fase atual
    global.fase_nova = true;        // true = zera os contadores da fase ao abrir a room
    global.cor_ativa = -1;          // cor dos blocos de cor sólidos (-1 nenhuma)
    global.cor_pendente = -1;
    global.luz_ligada = true;       // (as ventoinhas sempre funcionam: não tem mais energia)
    global.tem_chave = false;
    global.alarme = false;
    global.energia = false;         // (não tem mais eletricidade: poça nunca eletrifica)
    global.fase_escura = false;     // a luz da fase apagou (alavanca): escura, só ilumina em volta de quem leva fogo
    global.luzes = [];              // [x, y, raio] das luzes deste quadro (atualiza_luzes)
    global.clarao_osso = [];        // clarões dos esqueletos desmontando/voltando (desenha_escuro)
    global.agua_lider = noone;      // poça que desenha a água toda (scr_agua)
    global.agua_trechos = [];
    global.agua_fundo = [];

    // o que a fase em andamento tem (montado pelo obj_game.monta_fase no Room Start)
    global.grade = [];              // grade de colisão: um caractere por tile
    global.mapa_vento = [];
    global.vento_lista = [];        // tiles com vento para desenhar (vento_prepara_lista)
    global.trans = {fase: "off", t: 0, destino: -1, origem: -1, estado: undefined, tipo: "persiana"};     // transição de tela: off, sai (escurece), espera, entra (clareia)
    global.particulas = [];
    global.caixas = [];
    global.tochas = [];
    global.alavancas = [];
    global.fogueiras = [];
    global.pulos_fase = 0;          // pulos na tentativa atual da cela (meta de pulos)
    global.escuro_k = 0;            // 0 a 1: a fase escurecendo depois que a luz apagou
    global.barris = [];
    global.dutos = [];
    global.inimigos = [];
    global.queijos = [];
    global.chave = noone;
    global.jogador = noone;

    // entradas lidas pelo obj_player e usadas pelo controle do jogo
    global.teclas = {
        esq: false, dir: false, cima: false, baixo: false, agarra: false, roi: false,
        pulo_apertou: false, agarra_apertou: false, solta_apertou: false
    };
}
