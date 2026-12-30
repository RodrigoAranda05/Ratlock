// ===== dados das fases =====
// global.fases guarda os dados de cada fase (nome, tempo para a 2ª estrela...). A room de cada fase só
// tem as instâncias; o obj_game monta o resto ao abrir a room.
//
// COMO CRIAR UMA FASE NOVA: crie a room com o nome rm_fase_30 (depois rm_fase_31...), ponha nela um obj_player,
// um obj_chave e um obj_porta, e desenhe o cenário com os obj_cano / obj_pedra... alinhados à grade de 16 px.
// Ela entra sozinha na lista. Para dar nome e tempo, adicione uma linha em global.fases.

function carrega_fases()
{
    // UNCAGED: cada fase é uma cela 13x13 que tomba 90° quando o rato pousa de um pulo (obj_cela).
    // mapa: # parede, P rato, K chave, 0-3 porta (lado da base: 0 baixo, 1 direita, 2 cima, 3 esquerda),
    // ^ v < > espinhos (pontas para esse lado), R engrenagem que inverte o giro, G esqueleto (anda e cai),
    // M morcego horizontal, W morcego vertical, Q queijo, 4-7 tapete e a-d mola (base: baixo, dir., cima, esq.)
    // meta: pulos para a estrela de "poucos pulos"
    global.fases = [
        {nome: "Primeiro Tombo", meta: 2, tempo_par: 30, objetivo3: "pulos", tem_queijo: 0, dica: "",
         mapa: ["#############", "#.2....######", "#......######", "#......######", "#......######", "#...........#", "#...........#", "#...........#", "#...........#", "##..........#", "##.......K..#", "##P.........#", "#############"]},
        {nome: "Pilares", meta: 4, tempo_par: 40, objetivo3: "pulos", tem_queijo: 0, dica: "",
         mapa: ["#############", "#..###....#.#", "#.........#.#", "#......K....#", "#......#....#", "#....#.#....#", "#....#.#....#", "#...1#.#....#", "#....#......#", "#...........#", "#.#.........#", "#.#....###P.#", "#############"]},
        {nome: "Espinhos", meta: 3, tempo_par: 35, objetivo3: "pulos", tem_queijo: 0, dica: "",
         mapa: ["#############", "##....K.....#", "##..........#", "#......###..#", "#.........#.#", "#.#.......#.#", "#.#.......#.#", "#.#.......#.#", "#.#>.P......#", "#..###......#", "#..........##", "#...^^^^.0.##", "#############"]},
        {nome: "Fosso", meta: 5, tempo_par: 45, objetivo3: "pulos", tem_queijo: 0, dica: "",
         mapa: ["#############", "#.v#v....2..#", "#..#........#", "#...........#", "#....#......#", "#....#......#", "#K...#.#....#", "#......#....#", "#......#....#", "#...........#", "#####>...#..#", "#^^^^^.P.#..#", "#############"]},
        {nome: "Corredor de Pontas", meta: 6, tempo_par: 50, objetivo3: "pulos", tem_queijo: 0, dica: "",
         mapa: ["#############", "#..2...vv#vv#", "#......#....#", "#......#....#", "#..........<#", "####.......<#", "##.........##", "#........####", "#..........<#", "#....#.....<#", "#>.K.#......#", "#>.#..^^.P..#", "#############"]},
        {nome: "Guarda", meta: 2, tempo_par: 30, objetivo3: "pulos", tem_queijo: 0, dica: "O esqueleto anda de um lado para o outro e também cai quando a cela tomba.",
         mapa: ["#############", "#.2.........#", "#...........#", "#...........#", "#.....#.....#", "#.....#.....#", "#...........#", "#...........#", "#........##.#", "#...........#", "#.........K.#", "#.P.....G...#", "#############"]},
        {nome: "Engrenagem", meta: 4, tempo_par: 40, objetivo3: "pulos", tem_queijo: 0, dica: "",
         mapa: ["#############", "#......#.#.K#", "#......v.#>.#", "#.....#..v..#", "#.....#....R#", "#>....#.....#", "#>....#.....#", "#.....#.....#", "#.....#.....#", "#.....#.....#", "#..#........#", "#..#.#..0.P.#", "#############"]},
        {nome: "Morcego", meta: 2, tempo_par: 30, objetivo3: "pulos", tem_queijo: 0, dica: "O morcego voa em linha reta e não cai. A rota dele gira com a cela.",
         mapa: ["#############", "#.2.........#", "#...........#", "#.....M.....#", "#...........#", "#...##......#", "#........W..#", "#...........#", "#.......##..#", "#...........#", "#..........K#", "#.P.........#", "#############"]},
        {nome: "Labirinto", meta: 6, tempo_par: 50, objetivo3: "pulos", tem_queijo: 0, dica: "",
         mapa: ["#############", "#>v#vvv.....#", "#>.##.......#", "#>..#^......#", "#.#.##>.....#", "#.#..#>..K#.#", "#.#.......#.#", "#.#....#..#.#", "#.....<##.#.#", "#3......#...#", "#.......##..#", "#......P.#.^#", "#############"]},
        {nome: "Queijo", meta: 2, tempo_par: 30, objetivo3: "pulos", tem_queijo: 1, dica: "O queijo é opcional: dá para sair sem ele, mas pegar é mais difícil.",
         mapa: ["#############", "#...#.......#", "#...#....Q..#", "#...#.......#", "#...#K......#", "###........##", "##.........##", "##........###", "#.......#...#", "#.......#...#", "#.......#...#", "#.^^P.0.#>..#", "#############"]},
        {nome: "Contramão", meta: 5, tempo_par: 45, objetivo3: "pulos", tem_queijo: 0, dica: "",
         mapa: ["#############", "##...2.R..#.#", "##.......<#.#", "##.#.....<#<#", "#..##......<#", "#..#........#", "#..#.....#..#", "#>.......#..#", "#>K....<##.P#", "#.#.....<#.##", "#.#........##", "#^#^^^^....##", "#############"]},
        {nome: "Tapete", meta: 2, tempo_par: 30, objetivo3: "pulos", tem_queijo: 0, dica: "Pousar no tapete abafa a bola de ferro: a cela não tomba.",
         mapa: ["#############", "#vvvvvvvvvv<#", "#..........<#", "#..........<#", "#..........<#", "#..........<#", "#..........<#", "#..........<#", "#..........<#", "#3....K.4..<#", "#...4...#..<#", "#P..#444#44.#", "#############"]},
        {nome: "Escadaria", meta: 7, tempo_par: 55, objetivo3: "pulos", tem_queijo: 0, dica: "",
         mapa: ["#############", "#..........<#", "#..........<#", "#....^^<###.#", "#..^.########", "#<##........#", "#...........#", "#.....P.<##.#", "########>...#", "#K###.......#", "#...........#", "#...^^^^^.0.#", "#############"]},
        {nome: "Mola", meta: 3, tempo_par: 35, objetivo3: "pulos", tem_queijo: 0, dica: "A mola quica bem alto. A cela só tomba quando você pousar fora dela.",
         mapa: ["#############", "#vvvvvvvvvv.#", "#..........<#", "#..........<#", "#..........<#", "#..........<#", "#.....K....<#", "#..........<#", "#.....#....<#", "#.....#.....#", "#.....#.....#", "#.P.a.#...0.#", "#############"]},
        {nome: "Cela Final", meta: 8, tempo_par: 60, objetivo3: "pulos", tem_queijo: 0, dica: "",
         mapa: ["#############", "#..<#...vv..#", "#..<#.......#", "#.K<#>......#", "##.<#<#....<#", "#....<#.#####", "#.........v<#", "#####.#.....#", "#.2.v.#.#..##", "#.......#>.<#", "#.......#>R<#", "#.......#.P.#", "#############"]}
    ];

    global.fase_final = array_length(global.fases) - 1;      // a última fase fecha o jogo (mostra a tela final)

    // todas as fases abrem na mesma room (rm_cela); o obj_cela monta a cela a partir do mapa
    global.salas = [];
    for (var _n = 0; _n < array_length(global.fases); _n++) array_push(global.salas, rm_cela);
    global.info_fase = global.fases[0];
}

// dados de uma fase que ninguém cadastrou em global.fases
function fase_padrao(_sala)
{
    return {nome: string_replace(room_get_name(_sala), "rm_", ""), tempo_par: 120, objetivo3: "chave", tem_queijo: 0};
}
