--!strict
-- storm_chat_tornado_it.luau: ITALIAN Snapmatic LIVE chat content for TORNADO storms
-- in the Storm Chaser mod. Mirrors storm_chat_tornado.luau exactly (pools, places,
-- names, prefix, suffix, nums, experimental_notice, fill, name), so
-- storm_chaser.luau can swap it in when storm_type.tornado is true.
-- All text is original Italian, written in an Italian Twitch chat register.
-- Placeholders filled by fill(): {dist} {viewers} {place} {user}. ({zone} is not
-- used here: the main script's zone phrases are English hurricane words.)
-- Pool mapping (by zone pay rate, same as the hurricane set):
--   calm = storm edge / waiting, rain = rain curtain / wall cloud,
--   core = inflow / touchdown, eye = in the funnel, plus shot, dash, foot,
--   debris, join, tip (notes after a tip, "" = no note), ending.
-- experimental_notice: a few lines chat can say now and then while the tornado
-- visuals are marked [EXPERIMENTAL].
-- {place} is only used where no article contraction is needed (verso, per,
-- as the subject ...), since some places carry an article (l'aeroporto).

local Chat = {}

Chat.pools = {
    calm = {
        "c'è già l'allerta tornado?", "il cielo ha quel colore verde strano", "quella è una wall cloud che si forma??",
        "guardate la base della cella", "rotazione sul radar, lato ovest", "eco a uncino sull'app del radar",
        "le torri crescono velocissime", "quell'updraft sta ESPLODENDO", "guardate le striature, sembra un'astronave",
        "l'inflow tira forte, si sente", "è solo scud, calma ahahah", "scud o imbuto?? zooma",
        "si sta abbassando sotto la base!", "la chat che chiama tornado ogni nuvola ahahah", "calma piatta, non è un buon segno",
        "gli uccelli hanno smesso di cantare", "evita il nucleo di grandine per favore", "spostati a est della cella",
        "scende o no?", "dai scendi scendi", "la caccia è 90% attesa",
        "sono appena partite le sirene verso {place}", "{dist} e sembra già cattivo", "{user} vedi questa base?",
        "{viewers} persone in attesa del touchdown",
    },
    rain = {
        "si sta avvolgendo nella pioggia", "non si vede più la base", "arriva la tenda di pioggia",
        "sei nella grandine, esci da lì", "chicchi grandi come palline da ping pong", "il parabrezza si spacca",
        "dov'è finito l'imbuto??", "l'abbiamo perso, riposizionati", "il RFD sta strappando tutto",
        "ti arriva addosso il fronte di raffica", "alza i tergicristalli ahahah", "mi sa che lo vedo nel grigio",
        "il lampo ha mostrato l'imbuto", "non entrare nella gabbia dell'orso", "gabbia dell'orso = no grazie",
        "la base tocca quasi gli alberi", "occhio all'aquaplaning", "grandinata fortissima verso {place}",
        "{user} è avvolto nella pioggia vero?", "{place} sotto un diluvio", "non si vede niente raga",
    },
    core = {
        "ROTAZIONE", "gira proprio sopra di te", "l'imbuto sta scendendo!!",
        "è a metà strada", "tocca terra??", "circolazione al suolo!! è un tornado",
        "È A TERRA!!", "tornado tornado tornado", "tornado sottile a corda",
        "si sta allargando", "sta diventando un cuneo enorme", "un cuneo largo un chilometro oddio",
        "sono DUE??", "guardate i sottovortici", "l'inflow ti risucchia",
        "sei troppo vicino", "indietro indietro", "il fianco posteriore si chiude, MUOVITI",
        "senti questo boato", "sembra un motore di un jet", "brividi assurdi",
        "la nube di detriti alla base", "ho le mani sudate", "a {dist} dal tornado MAMMA MIA",
        "{viewers} persone guardano un tornado in diretta", "{user} è a terra, confermato",
    },
    eye = {
        "SALI IN MACCHINA", "CORRI", "È PROPRIO LÌ",
        "fra sei DENTRO il tornado", "non capisco più dov'è il sopra", "SEI DECOLLATO",
        "lo streamer è appena volato via AHAHAH", "L'IMBUTO TI HA MANGIATO", "è tutto nero là dentro",
        "il boato è assordante", "macchine che volano", "è salito un camion intero",
        "la strada non c'è più", "aggrappati a un palo o A QUALSIASI COSA", "buttati in un fosso",
        "stenditi a terra!!", "tutto ok??", "ti ha buttato a terra",
        "oh no oh no oh no", "mi copro gli occhi", "AIUTO",
        "la follia del secolo", "sei pazzo sei pazzo sei pazzo", "la live regge ancora??",
        "a {dist} dal centro del tornado, irreale", "{viewers} persone sotto shock", "{user} è dentro raga",
    },
    shot = {
        "MONEY SHOT OMG", "il fulmine proprio accanto all'imbuto!!", "SCATTO DA POSTER",
        "thumbnail dell'anno", "clippate SUBITO", "il fulmine ha illuminato tutto il tornado",
        "questa è una copertina di rivista", "inquadratura della struttura perfetta", "brividi con questo scatto",
        "arte.", "il miglior scatto di tornado che abbia visto", "corda + fulmine, combo perfetta",
        "sfondo assicurato", "{user} l'hai clippato?", "che figata assurda",
    },
    dash = {
        "tavoletta", "non guidarci dentro", "guida guida guida",
        "la macchina trema", "due mani sul volante", "il parabrezza si sta crepando",
        "cavi a terra davanti!", "inversione inversione", "non farti chiudere",
        "sterrato = fango = bloccato", "motore SEMPRE acceso", "accosta e filma",
        "guidi in parallelo, perfetto", "ingorgo di storm chaser ahahah", "{dist} e si avvicina, vai",
    },
    foot = {
        "perché sei SCESO dalla macchina", "a piedi con un tornado??", "la giacca sbatte come una bandiera",
        "l'inflow ti tira in avanti", "non stare allo scoperto", "stai lontano dai pali della luce",
        "coraggioso o pazzo, non so", "ti volano via le scarpe", "stai camminando VERSO il tornado??",
        "l'erba è tutta piegata", "accovacciati", "{dist} A PIEDI??",
        "{viewers} persone guardano uno che va a piedi verso un tornado", "il ritorno sarà lungo",
    },
    debris = {
        "DETRITI IN ARIA", "quella è una macchina in aria??", "MACCHINA MACCHINA MACCHINA",
        "un tetto in aria", "lamiere che volano", "conteggio trampolini: 1",
        "è appena passata una cassetta delle lettere", "sedie da giardino in orbita", "lana di vetro ovunque",
        "il cartello è stato strappato via", "il bidone va nello spazio", "GIÙ GIÙ",
        "ti ha quasi preso", "i vetri sono appena esplosi", "carta e foglie che cadono dal cielo",
        "{dist} e i detriti ti colpiscono", "{user} hai visto quella macchina?",
    },
    join = {
        "aspetta c'è un TORNADO?", "ho cliccato appena ho letto TORNADO", "ho visto la clip e sono corso qui",
        "ciao chat che succede", "prima volta qui, mamma mia", "è un tornado vero quello?",
        "chi è questo storm chaser?", "arrivato giusto in tempo", "da quanto è a terra?",
        "l'algoritmo mi conosce troppo bene", "{user} mi ha mandato qui", "{viewers} spettatori?? wow",
        "prima live di tornado della mia vita", "svegliato dalle sirene e trovo questo", "guardo dalla cantina ahahah",
    },
    tip = {
        "", "", "", "per i danni della grandine", "per la fuga dalla gabbia dell'orso",
        "per il touchdown", "live da EF5", "benzina, resta a est", "per il telefono nuovo che ti servirà", "comprati un rifugio antitornado ahah",
        "sei pazzo, tieni", "{user} mi ha costretto", "tassa tornado", "lunga vita ai tergicristalli", "un saluto verso {place}, occhio",
    },
    ending = {
        "si sta riducendo a corda", "guardate questo finale a corda", "si sta sollevando",
        "l'imbuto risale", "la rotazione si indebolisce", "le sirene finalmente hanno smesso",
        "GG tornado", "era un EF-follia", "spero stiano tutti bene verso {place}",
        "che caccia", "ho bisogno di sdraiarmi", "tramonto dietro la tempesta, wow",
        "alla prossima supercella",
    },
}

Chat.experimental_notice = {
        "qualità della live da patata ma quell'imbuto però", "l'imbuto sembra un po' low-poly ahahah, fa paura lo stesso",
        "il mio wifi mi fa vedere il tornado a 240p", "oggi il tornado è in versione beta ahah",
        "sembra un tornado di una early build", "tornado in accesso anticipato, si vede ahahah",
}

-- Leonida places. Proper nouns are kept as in storm_chat_tornado.luau; generic
-- spots are Italian (same order and count as the English list).
Chat.places = {
        "Vice City", "le Leonida Keys", "Grassrivers", "Port Gellhorn", "Ambrosia", "Mount Kalaga", "Little Cuba",
        "Southside", "Midtown", "Downtown", "l'aeroporto", "la strada rialzata", "la strada della palude", "il parcheggio delle roulotte",
        "l'autostrada", "le glades", "il centro commerciale", "il motel sull'autostrada", "il distributore", "le mangrovie",
        "gli agrumeti", "il campo di pesca",
}

Chat.names = {
        "tornado_tommaso", "imbuto_ivan", "uncino_radar", "wall_cloud_walter", "inflow_irene", "rfd_rocco",
        "fessura_chiara", "gabbia_dell_orso", "corda_e_cuneo", "touchdown_teresa", "scala_ef_elena", "palla_di_detriti",
        "supercella_salvo", "mesociclone_max", "updraft_ugo", "linea_secca_dario", "mammatus_marta", "pattuglia_scud",
        "non_e_un_imbuto", "mulinello_mirko", "multivortice_mia", "sirena_silvia", "cantina_cesare", "rifugio_antitornado",
        "chicco_di_grandine", "vento_di_coda", "cacciatore_della_domenica", "nonno_supercella", "zia_tornado", "gigi_tornado",
        "xX_EF5_Xx", "ahahah_rotazione", "boh_scud", "gg_la_corda", "noob_del_radar", "afk_in_cantina_it",
        "tryhard_tornado", "boss_della_zona", "camionista_renato", "studente_di_meteo", "notte_insonne_nina", "prof_di_geografia",
        "mamma_col_radar", "pizza_vortice", "cannolo_ciclone", "arancino_e_radar", "camilla_caccia", "luca_i_vortici",
        "martina_meso", "tommy_touchdown", "chiara_uncino", "yuri_inflow", "giada_e_la_grandine", "enea_odografo",
        "lucia_la_sirena", "nicola_nube_muro", "gabriele_grandine", "zoe_zona_verde", "alice_allerta", "noemi_couplet",
}

Chat.prefix = {
        "tornado", "corda", "cuneo", "imbuto", "vortice", "uncino", "inflow", "rfd", "supercella", "meso", "updraft",
        "grandine", "sirena", "detriti", "radar", "doppler", "temporale", "tuono", "alligatore", "palude", "vice", "leonida",
        "glades", "agrumi", "roulotte", "cantina", "rifugio", "vedetta", "caccia", "meteo", "ef5", "ef4", "polvere", "mulinello",
        "trottola", "ciclone", "raffica", "nuvola", "piccolo", "grande", "turbo", "mega", "vecchio", "nonno", "nonna",
}

Chat.suffix = {
        "_cacciatore", "_che_guarda", "_vedetta", "_segugio", "_pilota", "_nerd", "_fan", "_meteo", "_il_boss", "_kid", "_papa",
        "_mamma", "_tipa", "_tipo", "_fra", "_sis", "_team", "_crew", "_testa", "_malato_di_meteo", "_capo", "_scout", "_ranger", "_al_volante",
        "_lurker", "_live", "_tv", "_irl", "_og", "_it", "_vc", "_jr", "_x2", "_ahah", "_daje",
}

Chat.nums = {
        "", "", "", "", "06", "02", "081", "011", "10", "17", "99", "88", "07", "22", "24", "2k", "x2", "1", "3", "7", "42",
        "77", "404",
}

-- Replaces {key} placeholders with ctx[key]; unknown keys are left as they are.
function Chat.fill(msg: string, ctx: { [string]: string }): string
    local out = string.gsub(msg, "{(%w+)}", function(key: string): string?
        local v = ctx[key]
        if v ~= nil then
            return v
        end
        return nil
    end)
    return out
end

local function pick(list: { string }, rand: () -> number): string
    return list[math.floor(rand() * #list) + 1]
end

-- A chatter's name: about 40% handcrafted, the rest built from parts.
function Chat.name(rand: () -> number): string
    if rand() < 0.4 then
        return pick(Chat.names, rand)
    end
    local n = pick(Chat.prefix, rand) .. pick(Chat.suffix, rand)
    if rand() < 0.45 then
        n ..= pick(Chat.nums, rand)
    end
    return n
end

return Chat
