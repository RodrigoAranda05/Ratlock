// o jato de fogo: bolhas de chama ao longo do jato, largas e brancas perto do bico, finas e vermelhas na
// ponta, cada uma tremendo e subindo um pouco; brasas soltas e um brilho quente por cima
var v = dir_vetor(direcao);
var bx = x + 8 + v[0] * 8, by = y + 8 + v[1] * 8;
var t = global.tempo_jogo;
// aviso: o bico esquenta (brilho piscando)
var fase = (t_ciclo < 0) ? 0 : t_ciclo;
if (fase >= desligado && fase < desligado + aviso)
{
    gpu_set_blendmode(bm_add);
    draw_sprite_ext(spr_brilho, 0, bx, by, 0.35, 0.35, 0, cor_rgb(0xff5000), 0.4 + 0.3 * sin(t * 40));
    gpu_set_blendmode(bm_normal);
}
if (alcance > 0)
{
    var px = -v[1], py = v[0];                       // perpendicular ao jato
    var n = max(2, floor(alcance / 2));
    var cores = [0xffffff, 0xffeb57, 0xffa214, 0xff5000, 0xb8281e];
    // de trás para frente: as camadas de fora (vermelhas) primeiro, o miolo claro por cima
    for (var camada = 0; camada < 3; camada++)
    {
        for (var i = n; i >= 0; i--)
        {
            var k = i / n;                                  // 0 no bico, 1 na ponta
            var d = k * alcance;
            var larg = (5.5 - 3.5 * k) * (1 - camada * 0.3) + sin(t * 30 + i * 1.7) * 0.8;
            var tremor = sin(t * 23 + i * 2.3) * (1 + 2 * k);
            var sobe = -k * k * 3;                          // a ponta sobe um pouco (fogo é leve)
            var fx = bx + v[0] * d + px * tremor;
            var fy = by + v[1] * d + py * tremor + ((v[0] != 0) ? sobe : 0);
            var ci = clamp(round(k * 3) + (2 - camada), 0, 4);
            var r = max(1, round(larg));
            draw_sprite_ext(spr_pixel, 0, round(fx - r / 2), round(fy - r / 2), r, r, 0, cor_rgb(cores[ci]), (camada == 0) ? 0.85 : 1);
        }
    }
    // brasas soltando da ponta
    if (random(1) < 0.5) part(bx + v[0] * alcance, by + v[1] * alcance, v[0] * 40 + (random(1) - 0.5) * 30, v[1] * 40 - 20 - random(30), 0.4, -60, "a", (random(1) < 0.5) ? 0xffa214 : 0xff5000);
    gpu_set_blendmode(bm_add);
    var mx = bx + v[0] * alcance / 2, my = by + v[1] * alcance / 2;
    draw_sprite_ext(spr_brilho, 0, mx, my, 0.6 + alcance / 40, 0.6 + alcance / 40, 0, cor_rgb(0xff8a3a), 0.35 + 0.05 * sin(t * 17));
    draw_sprite_ext(spr_brilho, 0, bx, by, 0.4, 0.4, 0, cor_rgb(0xffeb57), 0.4);
    gpu_set_blendmode(bm_normal);
}
draw_sprite_ext(spr_ejetor, 2, x + 8, y + 8, 1, 1, dir_angulo(direcao), c_white, 1);
