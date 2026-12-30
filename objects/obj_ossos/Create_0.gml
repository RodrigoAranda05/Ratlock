// ===== obj_ossos: os ossos de um esqueleto que desmontou no escuro =====
// É uma caixa (filho do obj_caixa): cai com a gravidade, o rato empurra, aperta botão e serve de ponte
// por cima do espinho. Criado pelo obj_inimigo em desmonta(); quando a luz fica um tempo em cima, o
// esqueleto (dono) volta a vida no lugar dos ossos e este objeto some.
event_inherited();
w = 14;
h = 10;
dono = noone;           // o esqueleto (obj_inimigo) destes ossos
depth = -1;

// os ossos não param em cima de inimigo vivo (iam ficar flutuando): só parede, plataforma e outras caixas
bloqueada = function()
{
    if (tile_sobreposto(self, solido_rato) != undefined) return true;
    for (var k = 0; k < array_length(global.caixas); k++)
    {
        if (bate(global.caixas[k])) return true;
    }
    return false;
}

// tira da lista de caixas e some (o esqueleto levantou)
remove = function()
{
    for (var k = array_length(global.caixas) - 1; k >= 0; k--)
    {
        if (global.caixas[k] == id) array_delete(global.caixas, k, 1);
    }
    instance_destroy();
}
