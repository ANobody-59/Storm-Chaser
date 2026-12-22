--!strict
-- storm_chat_it.luau: ITALIAN chat content for the Storm Chaser mod's Snapmatic LIVE
-- stream (hurricane). Mirrors storm_chat.luau exactly (same pools, places, names,
-- prefix, suffix, nums, fill, name), so storm_chaser.luau can require either file.
-- All text is original Italian, written in an Italian Twitch chat register.
-- Messages may hold placeholders that fill() replaces:
--   {dist}    distance to the storm centre, e.g. "96 m"
--   {viewers} viewer count text, e.g. "48.3K"
--   {place}   a Leonida location (from places)
--   {user}    another chatter's name
-- ({zone} is not used here: the main script's zone phrases are English.)
-- Pools: calm, rain, core, eye, shot, dash, foot, debris, join, tip, ending.
-- tip holds notes added after a tip ("" = no note).
-- {place} is only used where no article contraction is needed (verso, per,
-- as the subject ...), since some places carry an article (l'aeroporto, il porto).

local Chat = {}

Chat.pools = {
    calm = {
        "dov'è la tempesta", "raga dov'è sta tempesta ahahah", "il cielo è strano", "primo", "primo ahah", "guida più veloce",
        "accelera fra", "quel muro di nuvole però", "il radar dice che è vicina", "ma è in diretta?", "vai vai vai", "per ora solo due gocce",
        "il cielo sembra un livido", "cielo verde = brutte notizie", "il loop del radar fa paura", "qui da me la pressione sta crollando", "quella è la banda esterna?", "le nuvole corrono troppo",
        "vibe da quiete prima della tempesta", "ti servirà altra benzina", "idratatevi prima del caos", "pure gli uccelli se ne sono andati", "c'è un silenzio strano", "tutti al supermercato a comprare acqua ahahah",
        "chi ha ricevuto l'allerta sul telefono?", "i gabbiani vanno verso l'interno, brutto segno", "l'aria è pesantissima", "il vento si sta alzando", "quelle nuvole sono altissime", "facci vedere l'orizzonte",
        "gira a sinistra, ho visto un lampo", "quella shelf cloud è stupenda", "sul radar è enorme", "che categoria è?", "va verso la costa?", "la insegui tutta la notte?",
        "quanto è lontana?", "serve una mappa in overlay", "porta gli snack", "le palme iniziano a muoversi", "strade vuote, sono tutti a casa", "spero che le gomme siano buone",
        "guida piano finché non arriva", "il tramonto è arancione fortissimo", "luce inquietante oggi", "nerd del radar, adunata", "modalità caccia attivata", "aspetto questo momento da stamattina",
        "metto la sveglia per quando si avvicina", "lowkey sono già in ansia", "il mio cane si è nascosto sotto il letto", "stamattina ho sbarrato le finestre", "la spiaggia è deserta", "il mare da qui sembra arrabbiatissimo",
        "adoro le live di caccia", "c'eri anche all'ultima tempesta vero?", "da quanto tempo fai lo storm chaser?", "prima volta che ti becco in live", "qual è il piano quando arriva?", "resta sulle strade principali",
        "hai una powerbank vero?", "qualità della live top", "si sente un tuono lontano nel microfono", "sembra che le nuvole bollano", "guardo dal lavoro, non ditelo al capo", "popcorn pronti",
        "la chat è tranquillissima", "svegliatemi quando si fa seria", "l'attesa è la parte peggiore", "avvicinati dai", "il cielo diventa viola", "si sente già odore di pioggia",
        "STA ARRIVANDO", "mi è appena saltata la luce un secondo", "ancora {dist}?? accelera", "guardo verso {place}, per ora niente", "{user} guardi anche tu?", "{viewers} persone in attesa del caos",
        "il radar la manda dritta verso {place}", "{dist} e sono già in ansia", "{place} presente!", "{user} diceva che sarebbe stata calma, guarda che cielo", "già {viewers} spettatori, follia",
    },
    rain = {
        "piove a dirotto", "tergicristalli al massimo", "sei fradicio ahahah", "le palme si piegano", "avvicinati", "le strade sono già allagate",
        "mi piove in casa solo a guardarti", "il rumore di questa pioggia", "pioggia orizzontale già", "non si vede più la strada", "pozzanghere ovunque", "quanta acqua raga",
        "i tombini non ce la fanno", "occhio all'aquaplaning", "l'obiettivo è tutto bagnato", "pulisci la camera fra", "il rumore della pioggia è rilassante però", "le bande si fanno più spesse",
        "visibilità zero", "accendi i fari!", "gli scarichi stanno traboccando", "quella macchina ti ha tirato un'onda ahahah", "ora piove anche da me", "vorrei essere lì onestamente",
        "no anzi NON vorrei essere lì", "le raffiche si fanno forti", "i bidoni rotolano per strada", "l'acqua arriva alle caviglie", "i semafori dondolano", "la pioggia è appena raddoppiata",
        "questa è la roba buona", "le bande di pioggia sono belle cattive", "volano le foglie delle palme", "team camera bagnata", "ok ora sembra una tempesta vera", "senti questo vento?",
        "il parabrezza è una cascata", "l'acqua sulla strada sta salendo", "non passare di lì", "torna indietro, non affogare", "ormai è un fiume", "il sound design di questa live",
        "la pioggia sul tetto è assurda", "stai lontano dai parcheggi allagati", "continua verso il nucleo", "banda dopo banda", "si fa buio in fretta", "si sentono i tuoni che brontolano",
        "la pioggia arriva a ondate", "i lampioni sfarfallano", "rami a terra ovunque", "in strada non c'è nessuno", "tu e due camion, basta", "io starei sotto il plaid ora",
        "tutto grigio", "gocce grandi come acini d'uva", "questa pioggia ce l'ha con te ahahah", "tieni ferma la camera", "la camera che trema fa parte della vibe", "piove forte anche verso {place}",
        "a {dist} dal nucleo ed è già così", "{place} è già sott'acqua", "{user} l'aveva detto, sono arrivate le bande", "{viewers} persone ti guardano inzupparti", "manca {dist}, non mollare", "{user} vedi quanta acqua?",
    },
    core = {
        "FULMINE", "quel tuono fra", "sei matto", "questo è il vero contenuto", "stai attento", "IL VENTO!!",
        "mi è saltata la corrente", "clippate", "come fa la live a reggere ancora", "il tuono mi ha fatto vibrare le cuffie", "un altro lampo!!", "il cielo è tutto illuminato",
        "quanti fulmini", "contate i secondi tra lampo e tuono", "quello era vicino", "ora sei proprio dentro", "il vento ulula", "brividi",
        "è per questo che guardo", "MA COS'ERA", "quel fulmine era enorme", "sono saltato dalla sedia ahahah", "il mio gatto è scappato dalla cassa", "gli alberi sono piegati di lato",
        "volano le tegole dai tetti", "è saltato un trasformatore?", "lampo verde = trasformatore", "un fulmine ogni 5 secondi", "tuoni senza sosta", "si sente la pressione da qui",
        "il nucleo non scherza", "raffiche brutali", "tieniti a qualcosa", "sei più coraggioso di me", "questo è cinema", "il massimo del contenuto tempesta",
        "pelle d'oca", "ora la pioggia è orizzontale", "trema tutto", "il cartello dello stop gira", "è appena caduto un albero intero", "dovrebbero pagarti il doppio",
        "i telegiornali sognano questa inquadratura", "la miglior live di caccia che abbia mai visto", "nessuno è così vicino", "fulmini che strisciano nel cielo", "FULMINE A RAGNATELA", "ok ora fa paura",
        "il furgone regge?", "lascia il motore acceso", "si è spento tutto l'isolato", "quel boato l'ho sentito nel petto", "mi tremano le finestre e sono a chilometri", "zona di guerra proprio",
        "il rumore è irreale", "alzate il volume chat", "ABBASSATE il volume chat ahahah", "le mie orecchie", "il microfono sta clippando ahah", "triplo fulmine",
        "il fulmine ha colpito l'acqua", "il mare sta impazzendo", "le onde scavalcano il muretto", "raffiche pazzesche", "pregate per le palme", "le palme si piegano in due",
        "tende da sole strappate via", "è appena volato un cartello", "il vento ti sta spingendo", "pianta bene i piedi", "stiamo tutti trattenendo il fiato", "stai basso",
        "un altro!!", "continua a filmare", "questa diventa virale", "condividete la live", "a {dist} dall'occhio ed è già una follia", "fulmini anche verso {place}",
        "{viewers} persone a guardare questa follia", "{user} vedi questi fulmini??", "il nucleo va verso {place}", "{user} te l'avevo detto che si sarebbe scatenata",
    },
    eye = {
        "SEI NELL'OCCHIO", "esci da lì", "questa è storia", "mia madre sta guardando", "follia pura", "NO VABBÈ",
        "IL VENTO FRA", "questa live finirà ovunque", "Weazel pagherà oro per queste immagini", "IL MURO DELL'OCCHIO!!!", "ci sei dentro davvero", "non respiro a guardarti",
        "è pazzesco", "AIUTO", "stiamo assistendo alla storia", "il cacciatore più pazzo del mondo", "vola TUTTO", "quello è un tetto??",
        "nessuno ha mai fatto una live così", "registra tutto per sempre", "energia da categoria 5", "sembra un motore di un jet", "rumore da treno merci", "devi trovare un riparo",
        "la macchina c'è ancora?", "mettiti dietro un muro", "si muove tutta la strada", "l'aria è solo acqua", "ti sta massacrando il vento", "RESTA IN PIEDI",
        "la camera trema da matti", "screenshottate questo momento", "status da leggenda", "caccia da hall of fame", "è fuori di testa", "STO URLANDO",
        "sto letteralmente tremando", "battito a mille", "le nuvole ti girano intorno", "si vede il muro dell'occhio che ruota", "la rotazione è irreale", "il vento sarà sopra i 250 all'ora",
        "quello lì è il muro dell'occhio", "guarda su!!", "si vede il cielo attraverso l'occhio??", "il muro di nuvole è proprio lì", "girati e guarda", "i tuoi capelli sono impazziti ahahah",
        "ok sei pazzo davvero", "rispetto ma per favore vattene", "qualcuno chiami la sua famiglia", "non riesco a smettere di guardare", "prima pagina domani", "i tg useranno queste immagini",
        "come fa il telefono a registrare ancora", "sali sul furgone", "il furgone dondola", "stai lontano dalle finestre", "vetri ovunque", "si stanno scoperchiando i tetti",
        "detriti che passano davanti alla camera", "è appena volata una sedia", "abbassati!!", "IL RUMORE!!!", "sembra un film", "nessun film può fare questo",
        "il picco della tempesta", "la pressione dev'essere bassissima", "mi si tappano le orecchie solo a guardare", "è tutto di traverso", "la pioggia sembra aghi", "non vedi neanche a 10 metri",
        "tutto bianco là fuori", "caos totale", "vai avanti siamo con te", "crediamo in te", "È IL MOMENTO", "arrivano i 100k spettatori",
        "clip clip clip", "non ho parole", "senza parole", "mi serve un minuto", "{viewers} persone ti guardano nel muro dell'occhio", "a {dist} dal centro esatto, irreale",
        "{place}, preparatevi al peggio", "{user} stiamo assistendo alla storia", "a {dist} dal centro e filmi ancora??", "l'occhio va verso {place}",
    },
    shot = {
        "CLIPPATA", "QUEL FULMINE", "inquadratura folle", "ti ha quasi preso", "da incorniciare", "ok questo era assurdo",
        "replay replay replay", "SCATTO PERFETTO", "inquadrato alla perfezione", "money shot!!", "questa è la thumbnail", "stampala e appendila",
        "come hai fatto a beccarlo", "dritto nell'inquadratura", "cinematografico", "finirà al telegiornale", "l'ho visto dalla mia finestra", "il tempismo!!",
        "il miglior fulmine della serata", "ha illuminato tutto", "fotografo dell'anno", "materiale da sfondo", "rallentatore per favore", "sei un pro",
        "DAJEEE", "il lampo mi ha accecato", "chat l'avete visto??", "ha colpito un palo?", "era vicinissimo", "WOW",
        "fulmine VIOLA", "che figata", "{user} l'hai clippato?", "{viewers} persone l'hanno visto in diretta",
    },
    dash = {
        "live da dashcam andiamo", "occhi sulla strada ahah", "tieni il volante", "aquaplaning in arrivo", "due mani sul volante", "l'inquadratura dashcam è bellissima",
        "attento ai rami", "i tergicristalli fanno gli straordinari", "stai sbandando un po'", "piano all'incrocio", "semafori spenti, fai come uno stop", "il furgone ondeggia con le raffiche",
        "accendi lo sbrinatore!", "bella guida", "pulito", "questo furgone ne ha viste tante", "bisogna dare un nome al furgone", "chiamalo Il Bestione Blu",
        "l'Alligatore Mobile ahahah", "ASMR furgone", "il rumore del motore con la pioggia", "continua a muoverti", "benzina ok?", "quello davanti è un cavo a terra?",
        "gira intorno all'albero", "la polizia ti ferma ahahah", "tutti evacuati e tu ci entri DENTRO", "il vento spinge il furgone", "lo sterzo sarà impazzito", "le gomme reggono",
        "alza un po' il piede", "modalità rally attivata", "fra non è Mario Kart", "frena frena frena", "occhio alle auto abbandonate", "il navigatore si è arreso",
        "non nell'acqua ferma!!", "metti le quattro frecce", "l'acqua sale sulla carreggiata", "guida da campione", "il copilota siamo noi", "destra destra",
        "manca {dist}, vai", "{user} fa da navigatore", "{viewers} persone in furgone con te",
    },
    foot = {
        "SEI A PIEDI??", "torna nel furgone", "rispetto per camminare lì fuori", "tieni stretto il telefono", "il vento ti butta giù", "i passi nell'acqua ahahah",
        "piegati contro il vento", "attento ai cavi della luce", "resta vicino al furgone", "trova un muro per ripararti", "la camera trema per il vento", "coraggio puro",
        "camminare in un uragano è da pazzi", "questo è impegno", "reggiti alla ringhiera", "abbassati se vola qualcosa", "la prossima volta un casco", "la pioggia deve pungere",
        "avrai le mani congelate", "vicinissimo all'azione", "a piedi ripaga, guarda che inquadratura", "resta sul marciapiede", "attento ai tombini aperti", "non mettere i piedi in quell'acqua",
        "sei minuscolo rispetto alla tempesta", "la camera mentre cammini è super immersiva", "sembra un survival game", "il vento ti spinge indietro", "non correre!!", "a piedi a {dist} dal nucleo??",
        "{viewers} persone ti guardano camminare nella tempesta", "{user} raga è a piedi",
    },
    debris = {
        "DETRITI", "quel bidone è appena volato", "è appena passato un CONO", "scatoloni ovunque ahahah", "qualcosa ha colpito il muro", "AHAHAH ARRIVA!!",
        "ti è passata accanto una borsa frigo", "il secchio ahahah", "è tutto in aria", "la strada è una galleria del vento", "occhio alle sedie volanti", "Sedia da Giardino Airlines, buon volo",
        "è appena rotolato un bidone intero", "ti è passato vicino alla testa", "vola roba dappertutto", "campo di detriti!!", "quel cono ha un appuntamento importante", "la spazzatura va in vacanza",
        "piovono sedie", "la borsa frigo va alle Keys", "è volato qualcosa di grosso a sinistra", "dietro di te dietro di te", "è pericoloso", "resta al riparo",
        "vola una lamiera", "un cartellone strappato via", "il carrello della spesa va da solo ahahah", "{user} hai visto quella roba volare?", "a {dist} e vola già tutto",
    },
    join = {
        "appena arrivato, cosa mi sono perso?", "appena entrato", "arrivo dalle clip", "prima volta qui", "che succede?", "nuovo qui",
        "mi sono appena collegato", "chi è lo streamer?", "mi unisco alla caccia", "ce l'ho fatta!", "come si chiama la tempesta?", "follow messo",
        "{place} presente, ciao!", "{viewers} spettatori?? wow", "io guardo verso {place}, qui è calmo", "è la tempesta del telegiornale?", "di nuovo qui per un'altra caccia", "meno male che non me la sono persa",
        "atterrato qui", "chi ha permesso a questa persona di inseguire uragani", "prima live di tempeste che vedo", "buongiorno dall'altra parte del mondo", "buonasera chat", "{user} mi ha mandato qui",
        "mi hanno detto che c'era spettacolo", "l'algoritmo mi ha portato qui", "ciao a tutti",
    },
    tip = {
        "per la benzina", "stai attento", "per il fulmine", "leggenda", "", "",
        "", "", "gomme nuove per il furgone", "continua così", "idratati", "live fantastica",
        "per pulire l'obiettivo", "per il caffè", "un saluto verso {place}", "fai attenzione", "per la dashcam", "tergicristalli nuovi",
        "te lo sei meritato", "grazie per la live", "per il money shot", "GG", "{user} mi ha detto di farlo", "il miglior cacciatore di Leonida",
        "per la doccia calda dopo", "fondo calzini asciutti",
    },
    ending = {
        "si sta calmando", "la tempesta si indebolisce", "smette di piovere", "è stato incredibile", "GG tempesta", "che viaggio",
        "dopo questa mi serve un pisolino", "la miglior live di sempre", "il cielo si apre", "le ultime raffiche", "è finita?", "il vento è calato parecchio",
        "le nuvole si stanno rompendo", "quanti danni là fuori", "spero stiano tutti bene", "torna a casa sano e salvo", "ci vediamo alla prossima tempesta", "stessa ora alla prossima tempesta?",
        "sei sopravvissuto ahahah", "torna il sole", "arcobaleno in arrivo?", "postate gli highlights",
    },
}

-- Leonida places. Proper nouns are kept as in storm_chat.luau; generic spots
-- are Italian (same order and count as the English list).
Chat.places = {
        "Vice City", "le Leonida Keys", "Grassrivers", "Port Gellhorn", "Ambrosia", "Mount Kalaga",
        "Vice Beach", "Little Cuba", "Southside", "Midtown", "Downtown", "South Beach",
        "l'aeroporto", "la strada rialzata", "la strada della palude", "il molo merci", "il porto turistico", "il lungomare",
        "il ponte delle Keys", "il parcheggio delle roulotte", "l'autostrada", "le glades", "il pontile", "la spiaggia",
        "lo scivolo per le barche", "il canale", "il centro commerciale", "il motel sull'autostrada", "il distributore", "il vecchio faro",
        "le mangrovie", "gli agrumeti", "il campo di pesca",
}

Chat.names = {
        "nonna_pina", "zio_temporale", "gigi_il_radar", "marco_meteo", "giulia_grandine", "fulmine_fabio",
        "tuono_tommaso", "pioggia_paola", "ciclone_carlo", "uragano_ugo", "nuvola_nadia", "raffica_riccardo",
        "temporalone_88", "cumulonembo_it", "anticiclone_anna", "isobara_ilaria", "barometro_bruno", "lampo_luca",
        "scirocco_sara", "maestrale_matteo", "tramontana_teo", "libeccio_lele", "gabbiano_giovanni", "fenicottero_fede",
        "alligatore_ale", "palma_paolo", "mangrovia_marta", "pizza_e_tempesta", "carbonara_ciclonica", "espresso_e_fulmini",
        "xX_tempesta_Xx", "gg_pioggia", "noob_delle_nuvole", "lag_uragano", "afk_in_cantina", "respawn_roberto",
        "speedrun_simona", "tryhard_tony", "boss_finale", "nonno_aldo", "zia_carmela", "camionista_franco",
        "autista_gino", "studente_squattrinato", "pausa_caffe_elena", "notte_insonne_nico", "prof_di_scienze", "daje_tempesta",
        "mammamia_che_vento", "aiuto_un_fulmine", "chiara_e_le_nuvole", "davide_doppler", "sofia_scrosci", "lorenzo_lampi",
        "francesca_fulmini", "andrea_acquazzone", "federico_fronte", "beatrice_bufera", "alessio_allerta", "ginevra_grecale",
}

Chat.prefix = {
        "temporale", "fulmine", "tuono", "pioggia", "acquazzone", "raffica", "tempesta", "uragano", "ciclone", "nuvola",
        "radar", "meteo", "lampo", "nebbia", "grandine", "vento", "scirocco", "maestrale", "bufera", "burrasca",
        "palma", "gabbiano", "alligatore", "fenicottero", "mangrovia", "palude", "spiaggia", "faro", "pontile", "vice",
        "leonida", "keys", "piccolo", "grande", "vecchio", "nonno", "nonna", "zio", "zia", "fra",
        "il_vero", "la_vera", "giovane", "super", "mega", "cacciatore", "marco", "giulia", "luca", "sara",
        "matteo", "chiara", "ale", "fede", "gigi", "pino", "pizza", "lasagna", "cannolo", "arancino",
}

Chat.suffix = {
        "_cacciatore", "_di_roma", "_di_napoli", "_di_milano", "_di_vice", "_it", "_official", "_tv", "_live", "_gaming",
        "_il_boss", "_la_boss", "_ahah", "_lol", "_boh", "_daje", "matto", "matta", "pazzo", "_in_live",
        "_al_volante", "_sotto_la_pioggia", "_nel_vento", "_delle_nuvole", "_ufficiale", "_irl", "_jr", "_senior", "_il_ritorno", "_dal_sud",
        "_di_notte", "_del_nord", "_che_guarda", "_in_pigiama", "_al_lavoro",
}

Chat.nums = {
        "", "", "", "", "06", "02", "081", "011", "10", "17", "88", "99", "2000",
        "2007", "42", "12", "77", "x2", "_v2", "3000", "1", "7", "23", "90",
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

-- A chatter's name: about 40% handcrafted, the rest built from parts
-- (prefix .. suffix .. number), many thousands of combinations.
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
