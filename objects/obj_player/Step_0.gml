if (global.pausa || cubo_girando()) exit;      // cubo girando entre as faces: tudo parado
// A ordem é a mesma do seu código: input -> movimento/estado -> debug
pega_input();
passo();
checa_agua();
ativa_debug();
