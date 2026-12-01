// ===== línguas do jogo =====
// O texto do jogo é escrito em português no código. As traduções ficam nos Included Files
// "lingua_<código>.json" (gerados a partir de uma tabela única), no formato:
//   {"t": {"texto em português": "tradução"}, "u": {...: "TRADUÇÃO EM MAIÚSCULAS"}, "l": {...: "tradução em minúsculas"}}
// desenha_texto e largura_texto já passam todo texto por tr(): um texto inteiro que tiver tradução troca sozinho.
// Texto montado com pedaços (ex.: "Mortes: " + n) usa tr() no pedaço ou trf() com {0} {1}.
// Chinês, japonês, coreano e russo usam uma fonte própria (lingua_<código>.otf, só com as letras usadas).

function linguas_lista()
{
    // nome de cada língua escrito nela mesma (desenhado com a fonte lingua_nomes.otf, que tem todas as letras)
    return [
        {c: "pt", n: "Português (Brasil)"},
        {c: "en", n: "English"},
        {c: "es", n: "Español"},
        {c: "fr", n: "Français"},
        {c: "it", n: "Italiano"},
        {c: "de", n: "Deutsch"},
        {c: "zh", n: "简体中文"},
        {c: "ja", n: "日本語"},
        {c: "ko", n: "한국어"},
        {c: "ru", n: "Русский"}
    ];
}

// língua do sistema na primeira vez que o jogo abre (se não tiver tradução, fica inglês)
function lingua_do_sistema()
{
    var s = string_lower(os_get_language());
    var ls = linguas_lista();
    for (var k = 0; k < array_length(ls); k++) if (ls[k].c == s) return s;
    return "en";
}

function lingua_indice(_c)
{
    var ls = linguas_lista();
    for (var k = 0; k < array_length(ls); k++) if (ls[k].c == _c) return k;
    return 0;
}

// troca a língua do jogo: lê o arquivo de tradução e refaz a fonte
function lingua_aplica(_c)
{
    global.lingua = _c;
    global.tr_t = {};
    global.tr_u = {};
    global.tr_l = {};
    if (_c != "pt")
    {
        var arq = working_directory + "lingua_" + _c + ".json";
        if (file_exists(arq))
        {
            var b = buffer_load(arq);
            var txt = buffer_read(b, buffer_text);
            buffer_delete(b);
            try
            {
                var d = json_parse(txt);
                if (is_struct(d))
                {
                    if (variable_struct_exists(d, "t")) global.tr_t = d.t;
                    if (variable_struct_exists(d, "u")) global.tr_u = d.u;
                    if (variable_struct_exists(d, "l")) global.tr_l = d.l;
                }
            }
            catch (_e) { show_debug_message("lingua: erro lendo " + arq); }
        }
    }
    cria_fonte();
}

// tradução de um texto inteiro (sem tradução: o próprio texto)
function tr(_s)
{
    if (!is_string(_s) || _s == "" || !variable_global_exists("tr_t")) return _s;
    var r = global.tr_t[$ _s];
    return (r == undefined) ? _s : r;
}

// tradução em maiúsculas / minúsculas (string_upper do GameMaker não mexe em letras acentuadas nem em outros alfabetos)
function tr_mai(_s)
{
    if (!is_string(_s) || _s == "") return _s;
    if (variable_global_exists("tr_u"))
    {
        var r = global.tr_u[$ _s];
        if (r != undefined) return r;
    }
    return string_upper(tr(_s));
}
function tr_min(_s)
{
    if (!is_string(_s) || _s == "") return _s;
    if (variable_global_exists("tr_l"))
    {
        var r = global.tr_l[$ _s];
        if (r != undefined) return r;
    }
    return string_lower(tr(_s));
}

// tradução com valores: trf("Mortes: {0}", 3)
function trf(_s, _a = "", _b = "")
{
    var r = tr(_s);
    r = string_replace_all(r, "{0}", string(_a));
    r = string_replace_all(r, "{1}", string(_b));
    return r;
}

// maiúsculas de verdade: o string_upper do GameMaker só mexe em a-z, então acentos (é, ç, ñ, ü...) e o
// alfabeto russo são convertidos aqui. Guarda o resultado (o mesmo texto é desenhado todo quadro).
function maiusculas(_s)
{
    if (!is_string(_s) || _s == "") return _s;          // texto vazio não pode ser nome de campo de struct
    static cache = {};
    static n_cache = 0;
    var c = cache[$ _s];
    if (c != undefined) return c;
    var u = string_upper(_s);
    var r = "";
    var n = string_length(u);
    for (var i = 1; i <= n; i++)
    {
        var ch = string_char_at(u, i);
        var o = ord(ch);
        if (o >= 0xE0 && o <= 0xFE && o != 0xF7) ch = chr(o - 32);          // à..þ -> À..Þ
        else if (o == 0xFF) ch = chr(0x178);                                // ÿ
        else if (o == 0x153) ch = chr(0x152);                               // œ
        else if (o >= 0x430 && o <= 0x44F) ch = chr(o - 32);                // а..я -> А..Я
        else if (o >= 0x450 && o <= 0x45F) ch = chr(o - 80);                // ё...
        r += ch;
    }
    if (n_cache > 3000) { cache = {}; n_cache = 0; }                        // relógios mudam todo quadro: não deixa crescer sem fim
    cache[$ _s] = r;
    n_cache++;
    return r;
}
