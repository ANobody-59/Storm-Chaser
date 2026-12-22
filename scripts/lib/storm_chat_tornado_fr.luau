--!strict
-- storm_chat_tornado_fr.luau: FRENCH Snapmatic LIVE chat content for TORNADO storms
-- in the Storm Chaser mod. Mirrors storm_chat_tornado.luau exactly (pools, places,
-- names, prefix, suffix, nums, experimental_notice, fill, name), so
-- storm_chaser.luau can swap it in when storm_type.tornado is true.
-- All text is original French, written in a French Twitch chat register.
-- Placeholders filled by fill(): {dist} {viewers} {place} {user}. ({zone} is not
-- used here: the main script's zone phrases are English hurricane words.)
-- Pool mapping (by zone pay rate, same as the hurricane set):
--   calm = storm edge / waiting, rain = rain curtain / wall cloud,
--   core = inflow / touchdown, eye = in the funnel, plus shot, dash, foot,
--   debris, join, tip (notes after a tip, "" = no note), ending.
-- experimental_notice: a few lines chat can say now and then while the tornado
-- visuals are marked [EXPERIMENTAL].
-- {place} is only used where no article contraction is needed (depuis, vers,
-- sur ...), since some places carry an article (l'aéroport, la mangrove).

local Chat = {}

Chat.pools = {
    calm = {
        "y a une alerte tornade ou pas ?", "le ciel a cette teinte verte chelou", "c'est un wall cloud qui se forme là ??",
        "regardez la base de la cellule", "rotation sur le radar, côté ouest", "écho en crochet sur l'appli radar",
        "les tours montent super vite", "cet updraft EXPLOSE", "regardez les stries, on dirait un vaisseau",
        "l'inflow souffle fort, on le sent", "c'est juste du scud, calmez-vous mdr", "scud ou entonnoir ?? zoome",
        "ça descend sous la base !", "le chat appelle chaque nuage une tornade encore ptdr", "le calme plat, c'est pas bon signe",
        "les oiseaux chantent plus", "évite le cœur de grêle stp", "va à l'est de la cellule",
        "elle va toucher le sol ?", "allez descends descends", "la chasse c'est 90% d'attente",
        "les sirènes viennent de sonner sur {place}", "{dist} et elle a déjà l'air méchante", "{user} tu vois cette base ?",
        "{viewers} personnes qui attendent le touchdown",
    },
    rain = {
        "elle s'enroule dans la pluie", "on voit plus la base", "le rideau de pluie arrive",
        "t'es dans la grêle, sors de là", "grêlons taille balle de ping-pong", "le pare-brise va craquer",
        "elle est passée où l'entonnoir ??", "on l'a perdue de vue, repositionne-toi", "le RFD arrache tout",
        "le front de rafales te tape dessus", "monte les essuie-glaces mdr", "je crois que je la vois dans la purée",
        "l'éclair a montré l'entonnoir", "va pas dans la cage à ours", "cage à ours = non merci",
        "la base touche presque les arbres", "attention aquaplaning", "ça tape fort en grêle sur {place}",
        "{user} elle est enroulée non ?", "la pluie sur {place} c'est n'importe quoi", "on y voit que dalle",
    },
    core = {
        "ROTATION", "ça tourne juste au-dessus de toi", "l'entonnoir descend !!",
        "il est à mi-hauteur", "elle touche le sol ??", "circulation au sol !! c'est une tornade",
        "ELLE EST AU SOL !!", "tornade tornade tornade", "une tornade toute fine en corde",
        "elle s'élargit", "elle devient un coin énorme", "un coin d'un km de large oh non",
        "y en a DEUX ??", "regardez les sous-vortex", "l'inflow t'aspire",
        "t'es trop près", "recule recule", "le flanc arrière s'enroule, BOUGE",
        "écoute ce grondement", "on dirait un réacteur d'avion", "frissons de ouf",
        "le nuage de débris à la base", "j'ai les mains moites", "{dist} de la tornade WSH",
        "{viewers} personnes qui regardent une tornade en direct", "{user} elle est au sol, confirmé",
    },
    eye = {
        "MONTE DANS LA VOITURE", "COURS", "ELLE EST JUSTE LÀ",
        "frérot t'es DANS la tornade", "je sais plus où est le haut", "T'AS DÉCOLLÉ",
        "le chasseur vient de s'envoler PTDR", "L'ENTONNOIR T'A AVALÉ", "il fait tout noir là-dedans",
        "le grondement est assourdissant", "des voitures qui volent", "un camion entier est monté",
        "la route a disparu", "accroche-toi à un piquet ou N'IMPORTE QUOI", "va dans un fossé",
        "couche-toi à plat !!", "ça va ??", "t'as été plaqué au sol",
        "oh non oh non oh non", "je me cache les yeux", "OSKOUR",
        "c'est la dinguerie du siècle", "t'es fou t'es fou t'es fou", "le stream tient encore ??",
        "à {dist} du centre de la tornade, irréel", "{viewers} personnes en PLS", "{user} il est dedans là",
    },
    shot = {
        "MONEY SHOT OMG", "l'éclair juste à côté de l'entonnoir !!", "PLAN POSTER",
        "miniature de l'année direct", "clip ça MAINTENANT", "l'éclair a montré toute la tornade",
        "c'est une couverture de magazine", "plan de structure parfait", "frissons avec ce plan",
        "de l'art.", "meilleur plan de tornade que j'ai vu", "la corde + l'éclair, combo parfait",
        "fond d'écran sécurisé", "{user} t'as clip ?", "masterclass",
    },
    dash = {
        "écrase l'accélérateur", "roule pas dedans", "roule roule roule",
        "la voiture tremble", "les deux mains sur le volant", "le pare-brise se fissure",
        "câbles au sol devant !", "demi-tour demi-tour", "te fais pas coincer",
        "chemin de terre = boue = bloqué", "moteur ALLUMÉ, toujours", "gare-toi et filme",
        "tu roules en parallèle, propre", "bouchon de chasseurs ptdr", "{dist} et ça se rapproche, roule",
    },
    foot = {
        "pourquoi t'es SORTI de la voiture", "à pied avec une tornade ??", "ta veste claque dans tous les sens",
        "l'inflow te tire vers l'avant", "reste pas à découvert", "éloigne-toi des poteaux électriques",
        "courageux ou fou, j'hésite", "tes chaussures vont s'envoler", "tu marches VERS elle ??",
        "l'herbe est couchée", "accroupis-toi", "{dist} à PIED ??",
        "{viewers} personnes regardent quelqu'un marcher vers une tornade", "ça va être long pour revenir",
    },
    debris = {
        "DÉBRIS DANS L'AIR", "c'est une voiture en l'air ??", "VOITURE VOITURE VOITURE",
        "un toit en l'air", "de la tôle qui vole", "compteur de trampolines : 1",
        "une boîte aux lettres vient de passer", "des chaises de jardin en orbite", "de la laine de verre partout",
        "le panneau s'est fait arracher", "la poubelle part dans l'espace", "BAISSE-TOI BAISSE-TOI",
        "ça a failli te toucher", "les vitres viennent d'exploser", "des papiers et des feuilles qui tombent du ciel",
        "{dist} et les débris te tapent dessus", "{user} t'as vu cette voiture ?",
    },
    join = {
        "attends y a une TORNADE ?", "j'ai cliqué dès que j'ai vu TORNADE", "j'ai vu le clip et j'ai couru",
        "salut le chat, il se passe quoi", "première fois ici, la vache", "c'est une vraie tornade ça ?",
        "c'est qui ce chasseur ?", "arrivé pile à temps", "elle est au sol depuis combien de temps ?",
        "l'algo me connaît trop bien", "{user} m'a envoyé ici", "{viewers} viewers ?? oh là là",
        "premier stream de tornade de ma vie", "réveillé par les sirènes et je tombe sur ça", "je regarde depuis ma cave mdr",
    },
    tip = {
        "", "", "", "pour les dégâts de grêle", "pour l'évasion de la cage à ours",
        "pour le touchdown", "stream EF5", "pour l'essence, reste à l'est", "pour le nouveau tel qu'il va te falloir", "achète un abri anti-tornade mdr",
        "t'es fou, tiens", "{user} m'a forcé", "taxe tornade", "bénis soient les essuie-glaces", "depuis {place}, fais gaffe",
    },
    ending = {
        "elle se transforme en corde", "regardez cette fin en corde", "elle se soulève",
        "l'entonnoir remonte", "la rotation faiblit", "les sirènes se sont enfin arrêtées",
        "GG la tornade", "c'était EF-dingue", "j'espère que tout le monde va bien vers {place}",
        "quelle chasse", "j'ai besoin de m'allonger", "coucher de soleil derrière l'orage, wow",
        "à la prochaine supercellule",
    },
}

Chat.experimental_notice = {
        "la qualité du stream c'est une patate mais cet entonnoir wsh", "l'entonnoir fait un peu low-poly mdr, flippant quand même",
        "ma wifi affiche cette tornade en 240p", "la tornade est en version bêta aujourd'hui ptdr",
        "on dirait une tornade d'une early build", "tornade en accès anticipé, ça se voit mdr",
}

-- Leonida places. Proper nouns are kept as in storm_chat_tornado.luau; generic
-- spots are French (same order and count as the English list).
Chat.places = {
        "Vice City", "les Leonida Keys", "Grassrivers", "Port Gellhorn", "Ambrosia", "Mount Kalaga", "Little Cuba",
        "Southside", "Midtown", "Downtown", "l'aéroport", "la chaussée", "la route du marais", "le camping de mobil-homes",
        "l'autoroute", "les glades", "la galerie marchande", "le motel de l'autoroute", "la station-service", "la mangrove",
        "les vergers d'agrumes", "le camp de pêche",
}

Chat.names = {
        "tornade_titouan", "entonnoir_eric", "crochet_radar", "wall_cloud_wendy", "inflow_ines_fr", "rfd_raphael",
        "fente_claire_cleo", "cage_a_ours_bob", "corde_et_coin", "touchdown_thomas", "echelle_ef_eva", "boule_de_debris",
        "supercellule_sam", "mesocyclone_marc", "updraft_ursule", "ligne_seche_dede", "mammatus_maelle", "scud_patrouille",
        "pas_un_entonnoir", "tourbillon_tibo", "multi_vortex_mila", "sirene_sylvie", "sous_sol_simon", "abri_anti_tornade",
        "grelon_golfe", "vent_arriere_val", "chasseur_du_dimanche", "papy_supercellule", "tata_tornade", "kevin_la_tornade",
        "xX_EF5_Xx", "mdr_la_rotation", "ptdr_le_scud", "gg_la_corde", "noob_du_radar", "afk_dans_la_cave",
        "tryhard_tornade", "le_boss_du_coin", "routier_raymond", "etudiant_en_meteo", "nuit_blanche_nathan", "prof_de_geo",
        "la_daronne_du_radar", "baguette_tourbillon", "croissant_cyclone", "raclette_et_radar", "camille_chasse", "lucas_les_vortex",
        "manon_meso", "theo_touchdown", "clara_crochet", "yanis_inflow", "jade_et_la_grele", "hugo_hodographe",
        "louise_la_sirene", "nina_nuage_mur", "gabin_grele", "zoe_zone_verte", "alice_alerte", "noah_le_couplet",
}

Chat.prefix = {
        "tornade", "corde", "coin", "entonnoir", "vortex", "crochet", "inflow", "rfd", "supercellule", "meso", "updraft",
        "grele", "sirene", "debris", "radar", "doppler", "orage", "tonnerre", "alligator", "marais", "vice", "leonida",
        "glades", "agrume", "camping", "cave", "abri", "chasseur", "chasse", "meteo", "ef5", "ef4", "poussiere", "tourbillon",
        "toupie", "cyclone", "rafale", "nuage", "ptit", "gros", "turbo", "mega", "vieux", "papy", "mamie",
}

Chat.suffix = {
        "_chasseur", "_qui_regarde", "_guetteur", "_traqueur", "_pilote", "_geek", "_fan", "_meteo", "_le_boss", "_kid", "_daron",
        "_daronne", "_meuf", "_mec", "_frero", "_soeur", "_team", "_crew", "_tete", "_accro", "_chef", "_eclaireur", "_ranger", "_au_volant",
        "_en_lurk", "_live", "_tv", "_irl", "_og", "_fr", "_vc", "_jr", "_x2", "_mdr", "_ptdr",
}

Chat.nums = {
        "", "", "", "", "13", "31", "69", "75", "93", "94", "06", "974", "99", "88", "07", "22", "2k", "x2", "1", "3", "7", "42",
        "404",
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
