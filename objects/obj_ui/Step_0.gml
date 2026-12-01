pad_atualiza();          // controle (Xbox / PlayStation): qual está em uso e a direção do menu
if (global.carregando) exit;     // tela de carregamento: o jogo espera (o Draw GUI faz o trabalho)
le_teclado();
atualiza_musica();
