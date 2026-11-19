// ===== obj_cubo: transforma a room numa fase-cubo (veja scr_cubo) =====
// VARIÁVEL DA ROOM: "faces" = letras das faces que existem nesta fase (F frente, D direita, T trás,
// E esquerda, S superior, I inferior). Padrão "FDTESI". Uma borda que leva a uma face ausente vira parede.
cubo_prepara(faces);
depth = 90;      // atrás das pedras e objetos, na frente do fundo
