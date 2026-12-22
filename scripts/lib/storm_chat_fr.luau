--!strict
-- storm_chat_fr.luau: FRENCH chat content for the Storm Chaser mod's Snapmatic LIVE
-- stream (hurricane). Mirrors storm_chat.luau exactly (same pools, places, names,
-- prefix, suffix, nums, fill, name), so storm_chaser.luau can require either file.
-- All text is original French, written in a French Twitch chat register.
-- Messages may hold placeholders that fill() replaces:
--   {dist}    distance to the storm centre, e.g. "96 m"
--   {viewers} viewer count text, e.g. "48.3K"
--   {place}   a Leonida location (from places)
--   {user}    another chatter's name
-- ({zone} is not used here: the main script's zone phrases are English.)
-- Pools: calm, rain, core, eye, shot, dash, foot, debris, join, tip, ending.
-- tip holds notes added after a tip ("" = no note).
-- {place} is only used where no article contraction is needed (depuis, vers,
-- sur, ici ...), since some places carry an article (l'aéroport, le port).

local Chat = {}

Chat.pools = {
    calm = {
        "elle est où la tempête", "elle est où la tempête mdr", "le ciel est chelou là", "first", "premier ptdr", "roule plus vite",
        "accélère frérot", "ce mur de nuages wsh", "le radar dit que c'est tout près", "c'est en direct là ?", "go go go", "juste un petit crachin pour l'instant",
        "le ciel a la couleur d'un bleu sur le genou", "ciel vert = mauvaise nouvelle", "la boucle radar fait vraiment peur", "la pression chute de ouf chez moi", "c'est la bande externe ça ?", "les nuages avancent beaucoup trop vite",
        "ambiance calme avant la tempête", "tu vas avoir besoin d'essence", "hydratez-vous avant le chaos", "même les oiseaux se sont barrés", "c'est bizarrement calme là", "tout le monde au supermarché à acheter des packs d'eau mdr",
        "qui a reçu l'alerte sur son tel ?", "les mouettes rentrent dans les terres, pas bon signe", "l'air est lourd de ouf", "le vent se lève un peu", "ces nuages montent super haut", "montre-nous l'horizon stp",
        "tourne à gauche, j'ai vu un flash", "il est magnifique ce nuage en arcus", "elle est énorme sur le radar", "c'est quelle catégorie celle-là ?", "elle va vers la côte ?", "tu chasses toute la nuit ?",
        "elle est à combien de km ?", "faut un overlay avec la carte", "prends des chips", "les palmiers commencent à bouger", "zéro circulation, tout le monde est resté chez soi", "j'espère que t'as des bons pneus",
        "le coucher de soleil est trop orange", "lumière super bizarre aujourd'hui", "les fous du radar, rassemblement", "mode chasse activé", "j'attends ça depuis ce matin", "je mets un réveil pour quand ça approche",
        "j'avoue je stresse déjà", "mon chien s'est planqué sous le lit", "j'ai barricadé mes fenêtres ce matin", "la plage est vide", "l'océan a l'air vénère", "j'adore les streams de chasse",
        "t'étais déjà là à la dernière tempête non ?", "ça fait combien de temps que tu chasses ?", "première fois que je te chope en live", "c'est quoi le plan quand ça tape ?", "reste sur les grands axes", "t'as une batterie externe j'espère",
        "la qualité du stream est propre", "on entend un petit grondement dans ton micro", "on dirait que les nuages bouillonnent", "je regarde au taf chut", "pop-corn prêt", "le chat est trop calme",
        "réveillez-moi quand ça devient chaud", "l'attente c'est le pire", "rapproche-toi un peu là", "le ciel vire au violet", "ça sent déjà la pluie", "ATTENTION ÇA ARRIVE",
        "le courant vient de clignoter chez moi", "encore {dist} ?? appuie sur le champignon", "je regarde depuis {place}, rien pour l'instant", "{user} tu regardes aussi ?", "{viewers} personnes qui attendent le chaos", "le radar l'envoie direct vers {place}",
        "{dist} et je stresse déjà", "coucou depuis {place} !", "{user} avait dit que ce serait calme, regarde ce ciel", "{viewers} déjà là, dingue",
    },
    rain = {
        "il pleut des cordes", "essuie-glaces à fond", "t'es trempé mdr", "les palmiers se plient", "rapproche-toi", "les rues sont déjà inondées",
        "mon toit fuit rien qu'en regardant ça", "le bruit de cette pluie wsh", "pluie à l'horizontale déjà", "on voit plus la route", "des flaques partout", "ça fait beaucoup d'eau là",
        "les gouttières suivent plus", "attention à l'aquaplaning", "ton objectif est trempé", "essuie la caméra frérot", "le bruit de la pluie c'est trop ASMR", "les bandes deviennent plus épaisses",
        "visibilité zéro", "allume les phares !", "les égouts débordent", "la voiture vient de t'envoyer une vague mdr", "il pleut chez moi aussi maintenant", "j'aimerais trop être là-bas",
        "non en vrai j'aimerais PAS être là-bas", "les rafales deviennent sérieuses", "les poubelles roulent dans la rue ptdr", "un parapluie servirait à rien là", "l'eau arrive aux chevilles", "les feux rouges se balancent",
        "la pluie vient de redoubler", "là on est dans le bon contenu", "les bandes de pluie sont épicées", "les feuilles de palmier s'envolent", "team caméra mouillée", "ok là ça ressemble à une tempête",
        "t'entends ce vent ?", "le pare-brise c'est une cascade", "le niveau de l'eau monte sur la route", "passe pas dans cette flaque", "fais demi-tour, va pas te noyer", "c'est une rivière maintenant",
        "le sound design de ce stream", "la pluie sur le toit c'est fou", "reste loin des parkings inondés", "continue vers le cœur", "bande après bande", "il fait nuit d'un coup",
        "on entend le tonnerre qui gronde", "la pluie arrive par vagues", "les lampadaires clignotent", "plein de branches par terre", "y a personne d'autre sur la route", "toi et deux camions, c'est tout",
        "moi je serais sous un plaid là", "tout est gris", "fini le petit crachin", "des gouttes grosses comme des raisins", "cette pluie elle t'en veut perso mdr", "tiens bien la caméra",
        "la caméra qui tremble ça fait partie du vibe", "il pleut des cordes sur {place} aussi", "à {dist} du cœur et c'est déjà ça", "{place} : les rues sont inondées là", "{user} l'avait dit, les bandes de pluie sont là", "{viewers} viewers qui te regardent te faire rincer",
        "la pluie vient d'arriver sur {place}", "{user} tu vois toute cette eau ?", "plus que {dist}, lâche rien",
    },
    core = {
        "ÉCLAIR", "ce tonnerre frérot", "t'es complètement fou", "ça c'est du vrai contenu", "fais attention à toi", "LE VENT !!",
        "plus de courant chez moi", "clip ça", "comment le stream tient encore", "le tonnerre a fait vibrer mon casque", "encore un flash !!", "le ciel est tout illuminé",
        "tellement d'éclairs", "comptez les secondes entre l'éclair et le boum", "celui-là était proche", "t'es en plein dedans maintenant", "le vent hurle", "frissons",
        "c'est pour ça que je regarde", "C'ÉTAIT QUOI ÇA", "cet impact était énorme", "j'ai sauté de ma chaise ptdr", "mon chat a fui l'enceinte", "les arbres sont couchés",
        "les tuiles s'envolent des toits", "c'est un transfo qui vient de sauter ?", "flash vert = transformateur", "un impact toutes les 5 secondes", "le tonnerre s'arrête jamais", "on sent la pression d'ici",
        "le cœur c'est pas une blague", "ces rafales sont violentes", "accroche-toi à un truc", "t'es plus courageux que moi", "c'est du cinéma", "le sommet du contenu tempête",
        "chair de poule", "la pluie est horizontale maintenant", "tout tremble", "le panneau stop tourne sur lui-même", "un arbre entier vient de tomber", "ils devraient te payer double",
        "les chaînes d'info rêvent de cet angle", "meilleur stream de chasse que j'ai vu", "personne d'autre est aussi près", "des éclairs qui rampent dans le ciel", "ÉCLAIR EN TOILE D'ARAIGNÉE", "ok là ça devient flippant",
        "le van tient le coup ?", "laisse tourner le moteur", "tout le quartier vient de s'éteindre", "j'ai senti ce boum dans ma poitrine", "mes vitres tremblent et je suis à des km", "zone de guerre direct",
        "le bruit est irréel", "montez le son le chat", "BAISSEZ le son le chat mdr", "mes oreilles", "le micro sature ptdr", "triple impact là",
        "la foudre a frappé l'eau", "la mer devient folle", "les vagues passent par-dessus le muret", "les rafales sont dingues", "priez pour les palmiers", "les palmiers se plient en deux",
        "les auvents arrachés", "un panneau vient de passer", "le vent te pousse", "plante bien tes pieds", "on retient tous notre souffle", "reste bas",
        "cet arbre va jamais survivre", "ENCORE UN", "continue de filmer", "ça va faire le tour d'internet", "partagez le stream", "à {dist} de l'œil et c'est déjà la folie",
        "des éclairs sur {place} aussi", "{viewers} personnes devant cette dinguerie", "{user} tu vois ces impacts ??", "plus de courant sur {place}", "le cœur se dirige vers {place}", "{user} je t'avais dit que ça allait partir en vrille",
    },
    eye = {
        "T'ES DANS L'ŒIL", "sors de là", "c'est historique", "ma mère regarde ça", "folie totale", "NON MAIS NON",
        "LE VENT FRÉROT", "ce stream va tourner partout", "Weazel va payer cher pour ces images", "LE MUR DE L'ŒIL !!!", "t'es vraiment dedans", "j'arrive plus à respirer",
        "c'est n'importe quoi", "OSKOUR", "on assiste à l'histoire", "le chasseur le plus fou du monde", "TOUT s'envole", "c'est un toit ça ??",
        "personne a jamais streamé ça", "enregistre ça pour toujours", "énergie catégorie 5", "on dirait un moteur d'avion", "bruit de TGV", "faut que tu te mettes à l'abri",
        "ta voiture est toujours là ?", "mets-toi derrière un mur", "toute la rue bouge", "l'air c'est juste de l'eau", "tu te fais défoncer par le vent", "RESTE DEBOUT",
        "la caméra tremble de ouf", "screenez ce moment", "statut de légende", "chasse du panthéon", "c'est complètement barré", "JE HURLE",
        "je tremble de ouf", "mon cœur bat à 200", "les nuages tournent autour de toi", "on voit le mur de l'œil tourner", "la rotation est irréelle", "les vents doivent dépasser 250 km/h",
        "c'est le mur de l'œil juste là", "regarde en haut !!", "on voit le ciel à travers l'œil ??", "le mur de nuages est juste là", "retourne-toi et regarde ça", "tes cheveux partent dans tous les sens ptdr",
        "ok t'es vraiment fou", "respect mais stp pars", "quelqu'un appelle sa famille", "j'arrive pas à détourner les yeux", "à la une des journaux demain", "les infos vont utiliser ces images",
        "comment le tel filme encore", "monte dans le van", "le van tangue", "éloigne-toi des fenêtres", "du verre partout", "les toits s'arrachent",
        "des débris passent devant la caméra", "une chaise vient de s'envoler", "BAISSE-TOI !!", "LE BRUIT !!!", "on est dans un film", "aucun film peut faire ça",
        "le pic de la tempête", "la pression doit être super basse", "mes oreilles se bouchent rien qu'en regardant", "tout est de travers", "la pluie pique comme des aiguilles", "tu vois même pas à 10 mètres",
        "tout est blanc dehors", "chaos total", "lâche rien on est avec toi", "on croit en toi", "C'EST LE MOMENT", "100k viewers en approche",
        "clip clip clip", "ma maison tremble avec les enceintes", "j'ai pas de mots", "sans voix", "j'ai besoin d'une minute", "{viewers} personnes te regardent dans le mur de l'œil",
        "à {dist} du centre exact, irréel", "{place} va prendre cher", "{user} on assiste à l'histoire", "des bisous depuis {place}, fais attention stp", "à {dist} du centre et tu filmes encore ??", "{user} tu vois ça ??",
        "l'œil se dirige vers {place}", "tout le monde sur {place} restez chez vous",
    },
    shot = {
        "CLIPPÉ", "CET ÉCLAIR", "plan de malade", "il a failli te toucher", "encadre celle-là", "ok c'était fou",
        "replay replay replay", "PLAN PARFAIT", "cadrage parfait", "le money shot !!", "c'est la miniature ça", "imprime ça et accroche-le",
        "comment t'as chopé ça", "pile dans le cadre", "cinématique", "ça va passer aux infos", "je l'ai vu depuis ma fenêtre", "le timing de fou",
        "meilleur éclair de la soirée", "celui-là a tout illuminé", "photographe de l'année", "fond d'écran direct", "en slow-mo stp", "t'es un pro",
        "LET'S GOOO", "le flash m'a aveuglé", "le chat vous avez vu ça ??", "ça a touché un poteau ?", "c'était tellement proche", "WOW",
        "un éclair VIOLET", "masterclass", "{user} t'as clip ?", "{viewers} personnes ont vu ça en direct",
    },
    dash = {
        "stream dashcam let's go", "les yeux sur la route mdr", "tiens bien le volant", "aquaplaning en approche", "les deux mains sur le volant", "l'angle dashcam est trop bien",
        "attention aux branches", "les essuie-glaces font des heures sup", "tu fais des écarts là", "doucement au carrefour", "les feux sont morts, fais comme un stop", "le van tangue avec les rafales",
        "désembue !", "belle conduite", "propre", "ce van en a vu des choses", "faut donner un nom au van", "appelle-le Le Gros Bleu",
        "le Camion Alligator ptdr", "ASMR van", "le bruit du moteur avec la pluie", "reste en mouvement", "t'as encore de l'essence ?", "c'est un câble au sol devant ?",
        "contourne l'arbre", "les flics vont t'arrêter mdr", "tout le monde a évacué et toi tu RENTRES dedans", "le vent pousse le van", "la direction doit être horrible", "les pneus tiennent",
        "lève le pied un peu", "mode rallye activé", "frérot c'est pas Mario Kart", "freine freine freine", "fais gaffe aux voitures abandonnées", "le GPS a abandonné",
        "pas dans l'eau stagnante !!", "mets les warnings", "l'eau monte sur la chaussée", "conduite de chef", "le copilote c'est nous", "à droite à droite",
        "plus que {dist}, fonce", "{user} prend le rôle de navigateur", "{viewers} personnes dans le van avec toi",
    },
    foot = {
        "T'ES À PIED ??", "remonte dans le van", "respect de marcher là-dedans", "tiens bien ton tel", "le vent va te faire tomber", "le bruit de tes pas dans l'eau ptdr",
        "penche-toi dans le vent", "attention aux lignes électriques", "reste près du van", "trouve un mur pour te cacher", "la caméra tremble avec le vent", "du courage pur",
        "marcher dans un ouragan c'est fou", "ça c'est de l'engagement", "accroche-toi à la rambarde", "baisse-toi si un truc vole", "un casque la prochaine fois", "la pluie doit piquer",
        "tes mains doivent être gelées", "tellement proche de l'action", "le plan à pied paye, regarde ça", "reste sur le trottoir", "attention les plaques d'égout sont ouvertes", "marche pas dans cette eau",
        "t'es minuscule face à cette tempête", "la caméra en marchant c'est trop immersif", "on dirait un jeu de survie", "le vent te repousse en arrière", "cours pas !!", "à pied à {dist} du cœur ??",
        "{viewers} personnes te regardent marcher dans la tempête", "{user} il est à pied wsh",
    },
    debris = {
        "DÉBRIS", "cette poubelle vient de s'envoler", "un PLOT vient de passer", "des cartons partout mdr", "un truc a tapé le mur", "PTDR ÇA ARRIVE !!",
        "une glacière vient de passer à côté de toi", "le seau ptdr", "tout est en l'air", "la rue c'est une soufflerie", "attention aux chaises volantes", "Air Chaise de Jardin, bon vol",
        "une poubelle entière vient de rouler", "c'est passé près de ta tête", "ça vole dans tous les sens", "champ de débris !!", "ce plot a un rendez-vous important", "les poubelles partent en vacances",
        "il pleut des chaises", "la glacière part pour les Keys", "un gros truc est passé à gauche", "derrière toi derrière toi", "c'est dangereux là", "reste à couvert",
        "une tôle qui vole", "un panneau publicitaire arraché", "le caddie roule tout seul ptdr", "{user} t'as vu ce truc voler ?", "à {dist} et ça vole déjà partout",
    },
    join = {
        "j'arrive, j'ai raté quoi ?", "je viens d'arriver", "je viens des clips", "première fois ici", "il se passe quoi ?", "nouveau ici",
        "je viens de me connecter", "c'est qui le chasseur ?", "je rejoins la chasse", "réussi à arriver !", "elle s'appelle comment la tempête ?", "follow",
        "salut depuis {place}", "{viewers} viewers ?? wow", "je regarde depuis {place}, c'est calme ici", "c'est la tempête des infos ?", "encore là pour une nouvelle chasse", "content de pas l'avoir ratée",
        "j'atterris ici", "qui a laissé cette personne chasser des ouragans", "premier stream de tempête que je vois", "bonjour depuis l'autre bout du monde", "bonsoir le chat", "{user} m'a envoyé ici",
        "on m'a dit qu'il y avait du spectacle", "l'algo m'a amené ici", "coucou tout le monde",
    },
    tip = {
        "pour l'essence", "fais attention", "pour l'éclair", "légende", "", "",
        "", "", "des pneus neufs pour le van", "continue", "hydrate-toi", "super stream",
        "pour le nettoyant d'objectif", "pour le café", "depuis {place}", "sois prudent", "pour la dashcam", "des essuie-glaces neufs",
        "tu l'as mérité", "merci pour le stream", "pour le money shot", "GG", "{user} m'a dit de le faire", "big up depuis {place}",
        "pour la douche chaude après", "fonds chaussettes sèches",
    },
    ending = {
        "ça se calme", "la tempête faiblit", "la pluie s'arrête", "c'était incroyable", "GG la tempête", "quel trajet",
        "j'ai besoin d'une sieste après ça", "meilleur stream de tous les temps", "le ciel se dégage", "les dernières rafales", "c'est fini ?", "le vent est bien retombé",
        "les nuages se déchirent", "tellement de dégâts dehors", "j'espère que tout le monde va bien", "rentre bien", "on se voit à la prochaine tempête", "même heure à la prochaine tempête ?",
        "t'as survécu mdr", "le soleil revient", "arc-en-ciel incoming ?", "postez les meilleurs moments",
    },
}

-- Leonida places. Proper nouns are kept as in storm_chat.luau; generic spots
-- are French (same order and count as the English list).
Chat.places = {
        "Vice City", "les Leonida Keys", "Grassrivers", "Port Gellhorn", "Ambrosia", "Mount Kalaga",
        "Vice Beach", "Little Cuba", "Southside", "Midtown", "Downtown", "South Beach",
        "l'aéroport", "la chaussée", "la route du marais", "les docks", "le port de plaisance", "la promenade",
        "le pont des Keys", "le camping de mobil-homes", "l'autoroute", "les glades", "la jetée", "la plage",
        "la rampe à bateaux", "le canal", "la galerie marchande", "le motel de l'autoroute", "la station-service", "le vieux phare",
        "la mangrove", "les vergers d'agrumes", "le camp de pêche",
}

Chat.names = {
        "vicecity_du_93", "kevin_des_keys", "mamie_ginette", "tonton_orage", "la_meteo_de_seb", "jeanmi_radar",
        "croissant_tempete", "baguette_volante", "chasseur2nuages", "eclair_au_chocolat", "petit_crachin", "grosse_averse",
        "lucie_pluie", "pierrot_tonnerre", "cumulonimbus_fr", "anticyclone_du_sud", "isobare_isa", "barometre_bernard",
        "gaspard_la_rafale", "mistral_gagnant", "tramontane_tom", "la_mouette_rieuse", "flamant_rose_flo", "alligator_alex",
        "palmier_paul", "manu_mangrove", "camille_cyclone", "nono_nuage", "le_K_du_ciel", "xX_ouragan_Xx",
        "mdr_la_meteo", "ptdr_les_eclairs", "gg_la_pluie", "noob_des_nuages", "lag_tempete", "afk_au_sous_sol",
        "respawn_romain", "speedrun_sophie", "tryhard_theo", "le_boss_final", "papy_mougeot", "tata_josiane",
        "routier_rene", "chauffeur_dede", "etudiant_fauche", "pause_cafe_julie", "nuit_blanche_nico", "prof_de_svt",
        "bob_le_bricoleur_fr", "la_daronne_du_chat", "grand_frere_radar", "chloe_crachin", "mathis_meteo", "ines_isobare",
        "lea_la_foudre", "hugo_hurricane", "enzo_lecran", "jade_jetstream", "louis_les_bandes", "emma_et_les_vents",
}

Chat.prefix = {
        "orage", "eclair", "tonnerre", "pluie", "averse", "rafale", "tempete", "ouragan", "cyclone", "nuage",
        "radar", "meteo", "foudre", "brume", "grele", "vent", "mistral", "zephyr", "crachin", "bourrasque",
        "palmier", "mouette", "alligator", "flamant", "mangrove", "marais", "plage", "phare", "jetee", "vice",
        "leonida", "keys", "petit", "gros", "vieux", "papy", "mamie", "tonton", "tata", "frero",
        "le_vrai", "la_vraie", "jeune", "super", "mega", "chasseur", "kevin", "seb", "nico", "julie",
        "lucas", "manon", "theo", "clara", "yanis", "ines", "baguette", "croissant", "chocapic", "raclette",
}

Chat.suffix = {
        "_chasseur", "_du93", "_du13", "_du69", "_de_vice", "_fr", "_off", "_tv", "_live", "_gaming",
        "_le_boss", "_la_boss", "_mdr", "_ptdr", "_osef", "_tkt", "fou", "folle", "dingue", "_qui_stream",
        "_au_volant", "_sous_la_pluie", "_dans_le_vent", "_des_nuages", "_officiel", "_irl", "_jr", "_senior", "_le_retour", "_bzh",
        "_de_nuit", "_du_sud", "_qui_regarde", "_en_pyjama", "_au_taf",
}

Chat.nums = {
        "", "", "", "", "13", "31", "33", "59", "69", "75", "93", "94", "06", "974", "2000",
        "2007", "99", "42", "12", "77", "x2", "_v2", "3000", "1",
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
