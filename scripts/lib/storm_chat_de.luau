--!strict
-- storm_chat_de.luau: GERMAN chat content for the Storm Chaser mod's Snapmatic
-- LIVE stream (hurricane). Mirrors storm_chat.luau exactly (same pools, places,
-- names, prefix, suffix, nums, fill, name), so storm_chaser.luau can require it
-- in place of the English file. All text is original, written natively in German.
-- Messages may hold placeholders that fill() replaces:
--   {dist}    distance to the storm centre, e.g. "96 m"
--   {viewers} viewer count text, e.g. "48.3K"
--   {place}   a Leonida location (from places)
--   {user}    another chatter's name
-- ({zone} is not used here: the main script's zone phrases are English.)
-- Pools: calm, rain, core, eye, shot, dash, foot, debris, join, tip, ending.
-- tip holds notes added after a tip ("" = no note).
-- places keeps the Leonida proper nouns; generic spots are German nominative
-- with their article ("der Flughafen"). Lines only use {place} where no case or
-- verb agreement is needed (after a colon, "Standort", "Ziel", as a label), since
-- some places are plural (die Docks, die Mangroven).

local Chat = {}

Chat.pools = {
    calm = {
        "wo bleibt der Sturm", "Himmel sieht irgendwie sus aus", "Erster", "ERSTER!!", "gib Gas digga", "die Wolkenwand da hinten, krass",
        "Radar sagt, er ist nah", "ist das live?", "los los los", "bisher nur Nieselregen xD", "der Himmel hat die Farbe von 'nem blauen Fleck", "grüner Himmel = schlechtes Zeichen",
        "die Radarschleife sieht übel aus", "bei mir fällt der Luftdruck gerade ordentlich", "ist das schon das äußere Band?", "die Wolken ziehen viel zu schnell", "Ruhe vor dem Sturm Vibes", "du brauchst mehr Sprit",
        "trink was bevor's losgeht", "die Vögel sind alle weg, kein gutes Zeichen", "komisch still gerade", "alle im Supermarkt am Wasser hamstern lol", "wer hat auch die Warnung aufs Handy bekommen", "die Möwen fliegen landeinwärts... oh oh",
        "die Luft fühlt sich so schwer an", "Wind frischt langsam auf", "die Wolken türmen sich richtig hoch", "zeig mal den Horizont", "schwenk nach links, da hat's geblitzt", "die Böenwalze sieht mega aus",
        "welche Kategorie hat der eigentlich?", "zieht der Richtung Küste?", "jagst du den die ganze Nacht?", "wie weit ist der noch weg", "wir brauchen 'ne Karte im Stream", "Snacks nicht vergessen",
        "die Palmen fangen an zu wackeln", "kaum Verkehr, alle sind zuhause geblieben", "hoffe deine Reifen sind gut", "der Sonnenuntergang ist so orange gerade", "gruseliges Licht heute", "Radar-Nerds, versammelt euch",
        "Verfolgungsmodus: AN", "warte schon den ganzen Tag drauf", "bin jetzt schon nervös ngl", "mein Hund liegt unterm Bett", "hab heute früh die Fenster zugenagelt", "der Strand ist komplett leer",
        "das Meer sieht von hier richtig sauer aus", "ich liebe Chase-Streams einfach", "warst du beim letzten Sturm nicht auch live?", "zum ersten Mal live dabei hehe", "was ist der Plan wenn er da ist?", "bleib auf den Hauptstraßen",
        "hast du 'ne Powerbank dabei?", "Streamqualität heute top", "hinten Blitze von Wolke zu Wolke", "man hört leises Donnern im Audio", "die Wolken sehen aus als würden sie kochen", "dreht sich da was??",
        "die Schlange an der Tanke ist heute krank", "gucke auf der Arbeit, nicht meinem Chef sagen xD", "Popcorn ist ready", "Chat ist so chillig gerade", "weckt mich wenn's eskaliert", "das Warten ist das Schlimmste",
        "fahr doch mal näher ran", "der Himmel wird lila", "der Amboss oben sieht böse aus", "riecht schon nach Regen", "bei mir hat grad der Strom kurz geflackert", "LOS GEHT'S",
        "Sturm ist noch {dist} weg?? Tempo!", "meine Ecke: {place}, hier noch nix", "{place}: wer guckt noch von da?", "{user} guckst du auch?", "{viewers} Leute warten aufs Chaos", "Update {place}: Himmel sieht wild aus",
        "laut Radar nächstes Ziel: {place}", "noch {dist} und ich bin schon nervös", "Grüße! Standort: {place}", "{user} meinte es bleibt ruhig, guck dir mal den Himmel an xD", "{viewers} schon dabei, Wahnsinn", "{place}: wann ist er bei uns?",
    },
    rain = {
        "der Regen wird richtig heftig", "Scheibenwischer auf Anschlag", "du wirst klatschnass hahaha", "die Palmen biegen sich", "näher ran!", "die Straßen laufen schon voll",
        "mein Dach tropft beim Zugucken xD", "hör dir mal den Regen an", "Regen kommt schon seitwärts", "man sieht die Straße kaum noch", "überall Pfützen", "das ist echt viel Wasser",
        "die Gullys kommen nicht mehr hinterher", "Aquaplaning-Gefahr ist real", "deine Linse ist nass", "wisch mal die Kamera ab", "Regengeräusche sind so entspannend tho", "die Bänder werden dicker",
        "Sicht gleich null", "Licht an!", "das Auto hat grad 'ne Welle gemacht hahaha", "bei mir regnet's jetzt auch", "ich wär so gern dabei", "nee doch nicht, ich wär NICHT gern dabei xD",
        "die Böen werden stärker", "Mülltonnen rollen die Straße runter", "ein Regencape würde da null bringen", "das Wasser ist knöcheltief", "die Ampeln schaukeln", "jetzt geht's richtig los",
        "die Regenbänder sehen spicy aus", "die Palmwedel fliegen", "Team nasse Kamera", "okay jetzt fühlt es sich wie ein Sturm an", "hörst du den Wind?", "die Frontscheibe ist ein Wasserfall",
        "das Wasser auf der Straße steigt", "fahr da NICHT durch", "das ist jetzt ein Fluss", "der Sound in diesem Stream, wtf", "Regen aufs Dach klingt brutal", "halt dich von den überfluteten Parkplätzen fern",
        "weiter Richtung Kern", "Band nach Band nach Band", "wird schnell dunkel", "die Wolken haben komplett aufgemacht", "ich hör's grollen", "Straßenlaternen flackern",
        "überall liegen Äste", "niemand sonst unterwegs", "nur du und zwei LKWs da draußen lol", "ich würd jetzt mit Decke aufm Sofa liegen", "alles grau in grau", "Tropfen so groß wie Weintrauben",
        "der Regen nimmt das persönlich", "Kamera ruhig halten bitte", "Wackelkamera gehört zum Vibe", "Regen in Wellen, krass", "{place}: schüttet hier auch", "noch {dist} bis zum Kern und schon so heftig",
        "{place}: Straßen stehen unter Wasser", "{user} hat's gesagt, die Regenbänder sind da", "{viewers} Leute gucken dir beim Nasswerden zu xD", "Update {place}: der Regen ist jetzt da", "pass auf dich auf! guck live mit, Standort {place}", "{user} siehst du das Wasser?",
        "klingt als wärst du in 'ner Waschanlage", "Autos halten überall am Rand an", "jede Straße ist ein Kanal",
    },
    core = {
        "BLITZ", "alter, der Donner", "du bist komplett irre", "DAS ist Content", "pass auf dich auf da draußen", "der WIND!!",
        "bei mir ist der Strom weg", "clip das", "wie läuft der Stream überhaupt noch", "der Donner hat meine Kopfhörer vibrieren lassen", "noch ein Blitz!!", "der ganze Himmel leuchtet",
        "so viele Blitze", "zählt mal die Sekunden zwischen Blitz und Donner", "der war nah", "jetzt bist du mittendrin", "der Wind heult richtig", "Gänsehaut",
        "deswegen gucke ich", "WAS war das", "bin vom Stuhl gesprungen xD", "meine Katze ist vorm Lautsprecher geflüchtet hahaha", "die Bäume liegen fast waagerecht", "Dachziegel fliegen",
        "war das ein Trafo?", "grüner Blitz = Trafo", "alle 5 Sekunden ein Einschlag", "Donner ohne Pause", "man spürt den Druck richtig", "der Kern ist kein Spaß",
        "die Böen sind brutal", "halt dich irgendwo fest", "du bist mutiger als ich", "Kino.", "Sturm-Content auf höchstem Niveau", "der Regen kommt jetzt waagerecht",
        "alles wackelt", "das Stoppschild dreht sich", "ein ganzer Baum ist umgefallen", "die sollten dir doppelt zahlen", "die Nachrichtensender hätten gern diesen Winkel", "bester Chase-Stream ever",
        "so nah ist sonst keiner dran", "Blitze kriechen über den Himmel", "SPINNENBLITZ", "okay langsam wird's gruselig", "hält der Van das aus?", "Motor laufen lassen!",
        "der ganze Block ist dunkel", "den Knall hab ich in der Brust gespürt", "meine Fenster klirren und ich wohn kilometerweit weg", "wie stehst du überhaupt noch", "Chat, dreht den Ton auf", "Chat, dreht den Ton LEISER xD",
        "meine Ohren", "das Kameramikro übersteuert lol", "Dreifacheinschlag!!", "der Blitz ist ins Wasser", "das Meer dreht durch", "Wellen schlagen über die Mauer",
        "betet für die Palmen", "die Palmen klappen zusammen", "Markisen abgerissen", "ein Schild ist grad vorbeigeflogen", "der Wind schiebt dich weg", "Füße fest auf den Boden",
        "wir halten alle die Luft an", "bleib unten", "das geht viral", "teilt den Stream, Leute", "BOAH", "KEKW der Donner",
        "ach du Schande", "noch {dist} bis zum Auge und schon so krass", "{place}: blitzt hier auch ohne Ende", "{viewers} gucken diesem Wahnsinn zu", "{user} siehst du die Einschläge??", "{place}: Stromausfall",
        "der Kern zieht weiter, nächstes Ziel: {place}", "{user} ich hab dir gesagt es wird wild", "der Donner hat mein ganzes Haus erschüttert, Standort {place}", "{dist} zum Auge, du bist verrückt",
    },
    eye = {
        "DU BIST IM AUGE", "hau da ab", "das ist Geschichte", "meine Mama guckt auch zu", "absoluter Wahnsinn", "NIEMALS",
        "der WIND digga", "dieser Stream geht überall rum", "Weazel zahlt dafür richtig fett", "die Augenwand!!!", "du bist echt drin", "ich krieg keine Luft beim Zugucken",
        "ACH DU HEILIGE", "wir sind Zeugen von Geschichte", "verrücktester Chaser der Welt", "ALLES fliegt", "ist das ein Dach??", "sowas hat noch nie jemand gestreamt",
        "Kategorie-5-Energie", "klingt wie ein Düsentriebwerk", "wie ein Güterzug", "such dir Deckung", "steht dein Auto noch?", "hinter 'ne Mauer!",
        "die ganze Straße bewegt sich", "die Luft ist nur noch Wasser", "du wirst komplett weggeblasen", "BLEIB AUF DEN BEINEN", "die Kamera wackelt so heftig", "Screenshot von diesem Moment",
        "Legendenstatus", "ab in die Ruhmeshalle", "das ist völlig gestört", "ich schrei", "ich zitter echt", "mein Puls ist durch die Decke",
        "die Wolken drehen sich um dich", "man sieht die Augenwand rotieren", "die Rotation ist unwirklich", "das müssen 250 km/h sein", "guck nach oben!!", "sieht man da den Himmel durchs Auge??",
        "dreh dich um und guck dir DAS an", "deine Haare machen Sachen lol", "Respekt, aber bitte geh da weg", "ruft mal jemand die Familie an", "ich kann nicht weggucken", "morgen auf der Titelseite",
        "die Nachrichten klauen sich dieses Material", "wie nimmt das Handy noch auf", "rein in den Van", "der Van schaukelt", "weg von den Fenstern", "überall Glas",
        "die Dächer schälen sich ab", "Trümmer fliegen an der Kamera vorbei", "DUCKEN", "der Lärm!!!", "das ist ein Film", "kein Film kriegt das so hin",
        "Höhepunkt des Sturms", "die Ohren knacken schon vom Zugucken", "alles ist seitwärts", "der Regen fühlt sich an wie Nadeln", "man sieht keine 10 Meter weit", "nur noch weiß da draußen",
        "totales Chaos", "weiter, wir sind bei dir", "wir glauben an dich", "DAS ist der Moment", "gleich 100k Zuschauer", "clip it clip it clip it",
        "keine Worte", "sprachlos", "ich brauch kurz 'ne Minute", "{viewers} Leute gucken dir in der Augenwand zu", "nur {dist} vom Zentrum, unfassbar", "{place}... das wird übel",
        "{user} wir erleben Geschichte", "schaue zu, Standort {place}, bitte pass auf", "{dist} vom Zentrum und du filmst immer noch??", "{user} siehst du das", "das Auge zieht weiter, nächster Halt: {place}", "Warnung, {place}: drinnen bleiben!",
    },
    shot = {
        "GECLIPPT", "DIESER EINSCHLAG", "krasser Shot", "der hat dich fast getroffen", "rahm das ein", "okay das war verrückt",
        "Replay Replay Replay", "PERFEKTER SHOT", "perfekt im Bild", "Money Shot!!", "das ist das Thumbnail", "druck das aus und häng's an die Wand",
        "niemals hast du den erwischt", "genau mitten im Bild", "kinoreif", "das kommt in die Nachrichten", "den hab ich vom Fenster aus gesehen", "wie hast du das getimed",
        "bester Blitz des Abends", "der hat alles erleuchtet", "sauberer Einschlag", "SHEESH", "Fotograf des Jahres", "Hintergrundbild-Material",
        "bitte in Zeitlupe", "das Timing!!", "du bist ein Profi", "LET'S GOOO", "der Blitz hat mich geblendet", "Chat, habt ihr das gesehen",
        "hat der 'nen Mast getroffen?", "der hat sich überall verzweigt", "Glück gehabt digga", "Skill, kein Glück", "WOW", "WOOOOW",
        "der ganze Himmel war pink", "lila Blitz!!", "DAS ist der Shot", "Ehrenmann-Shot",
    },
    dash = {
        "Dashcam-Stream, los geht's", "Augen auf die Straße", "der Van ist einfach anders gebaut", "Lenkrad festhalten", "Aquaplaning incoming", "der Van ist ein Panzer",
        "beide Hände ans Lenkrad", "der Dashcam-Winkel ist so gut", "langsam durchs Wasser", "pass auf die Äste auf", "die Scheibenwischer machen Überstunden", "die Pfütze war ein See",
        "du schlingerst ein bisschen", "vorsicht an der Kreuzung", "die Ampel ist aus", "Ampel aus = rechts vor links", "der Van schaukelt in den Böen", "Gebläse an, die Scheibe beschlägt",
        "deine Scheinwerfer retten alles", "saubere Fahrt", "smooth", "Verfolgungsjagd-Vibes", "dieser Van hat schon einiges gesehen", "der Van braucht einen Namen",
        "nenn ihn Donnervogel", "nenn ihn Brummi", "nenn ihn Gertrud xD", "Van-ASMR", "Motorsound mit Regen, herrlich", "bloß nicht in der Flut stehen bleiben",
        "weiterfahren!", "Tankcheck?", "Spiegelcheck", "ist da vorne 'ne Leitung runter?", "fahr um den Baum rum", "du bist der einzige auf der Straße",
        "gleich hält dich die Polizei an lol", "alle anderen evakuiert und du fährst REIN", "Dashcam-POV ist der Horror", "der Wind drückt den Van weg", "die Lenkung muss sich irre anfühlen", "die Böe hat den ganzen Van verschoben",
        "die Reifen halten", "du driftest!!", "Richtung Kern fahren", "nächste links", "Navi sagt geradeaus", "bleib von der Brücke weg",
        "Ziel: {place}, gib Gas", "noch {dist}, Vollgas", "nächster Halt: {place}", "{user} der Van ist ein Biest", "{viewers} fahren auf dem Beifahrersitz mit", "{place}: Straßen sehen komplett überflutet aus",
    },
    foot = {
        "du bist ZU FUSS??", "zurück in den Van", "zu Fuß ist wild", "Respekt, dass du da rausgehst", "halt das Handy gut fest", "pass auf, wo du hintrittst",
        "der Wind haut dich gleich um", "deine Schritte im Wasser lol", "du bist safe klatschnass", "lehn dich in den Wind", "vorsicht, Stromleitungen", "stell dich nicht unter die Bäume",
        "bleib nah am Van", "such dir 'ne Wand zum Verstecken", "du läufst da REIN??", "die Kamera wackelt vom Wind", "purer Mut", "mutigster Chaser ever",
        "im Hurrikan spazieren gehen ist krank", "das ist Hingabe", "deine Klamotten flattern wie verrückt", "halt dich am Geländer fest", "ducken, falls was fliegt", "Augen auf!",
        "nächstes Mal mit Helm", "der Regen muss richtig brennen", "sind deine Schuhe voll Wasser?", "deine Hände müssen eiskalt sein", "so nah dran", "zu Fuß lohnt sich, guck dir den Shot an",
        "bleib auf dem Gehweg", "überflutete Straße zu Fuß ist riskant", "vorsicht, die Gullydeckel sind offen", "tritt nicht in das Wasser", "die Böen werfen Schilder um", "du bist winzig neben dem Sturm",
        "die Laufkamera ist so immersiv", "{dist} zu Fuß?? digga", "{user} der ist ausgestiegen!!",
    },
    debris = {
        "TRÜMMER", "die Tonne ist grad geflogen", "war das ein Stuhl??", "ein LEITKEGEL ist vorbeigeflogen", "überall Kartons", "Müllsäcke fliegen",
        "irgendwas hat die Wand getroffen", "Achtung!!", "ducken!!!", "die Kühlbox ist an dir vorbeigeflogen", "der Eimer lol", "Karton-Tornado",
        "alles ist in der Luft", "die Straße ist ein Windkanal", "das Schild dreht sich", "pass auf die fliegenden Stühle auf", "Gartenstuhl Airlines", "irgendwer's Terrasse ist im Himmel",
        "eine ganze Tonne ist vorbeigerollt", "das war knapp an deinem Kopf", "Kopf runter", "überall fliegt Zeug rum", "Trümmerfeld!!", "der Leitkegel hat noch Termine xD",
        "der Müll fährt in den Urlaub", "es regnet Gartenstühle", "die Kühlbox will in die Keys", "uff", "da ist was Großes nach links geflogen", "pass auf, hinter dir!",
        "die Luft ist voller Schrott", "das ist gefährlich", "bleib in Deckung", "ein Planschbecken fliegt hahaha",
    },
    join = {
        "bin grad da, was hab ich verpasst", "wer ist das", "hi Chat", "gerade reingekommen", "ist das echt?", "hab das im Feed gefunden",
        "komme von den Clips", "mein Kumpel hat mir das geschickt", "warte, das ist live??", "zum ersten Mal hier", "Grüße von der Couch", "Moin zusammen",
        "was geht hier ab", "ist das ein Hurrikan?", "Servus", "neu hier", "wie lange läuft der Stream schon", "boah",
        "der Algorithmus hat mich hergebracht", "wer ist der Chaser", "Grüße von der Arbeit", "bin dabei", "hier für die Blitze", "hab gehört, jemand steht in der Augenwand",
        "geschafft!", "zu spät zur Party", "wie heißt der Sturm", "gefolgt", "hallo hallo", "Moin! Standort: {place}",
        "{user} hat mich hergeschickt", "{viewers} Zuschauer?? wow", "{user} hey!", "{place}: hier ist's noch ruhig", "bin grad aufgewacht und seh das", "ist das der Sturm aus den Nachrichten?",
        "ach, DIESER Stream", "wieder da für die nächste Jagd", "mein Mitbewohner guckt auch mit", "läuft bei uns auf dem großen Fernseher", "Guten Abend, Chat", "Grüße aus der Pause",
    },
    tip = {
        "fürs Benzingeld", "pass auf dich auf", "für den Einschlag", "Legende", "", "",
        "", "", "", "neue Reifen für den Van", "weiter so", "trink was",
        "geiler Stream", "für Linsenreiniger", "Kaffeekasse", "Grüße, Standort {place}", "sei vorsichtig", "für neue Scheibenwischer",
        "hast du dir verdient", "danke für den Stream", "GG", "Ehre", "für Snacks", "mehr Blitze bitte",
        "Augenwand-Fonds", "für die Van-Reparatur", "für die heiße Dusche danach", "Handtuchgeld", "für trockene Socken", "{user} hat gesagt ich soll",
        "du bist verrückt, nimm das", "kleines Trinkgeld, großer Respekt", "von der Nachtschicht",
    },
    ending = {
        "lässt langsam nach", "der Sturm wird schwächer", "der Regen hört auf", "das war unglaublich", "GG Sturm", "was für ein Ritt",
        "ich brauch jetzt ein Nickerchen", "bester Stream ever", "der Himmel klart auf", "die letzten Böen", "ist es vorbei?", "der Wind hat stark nachgelassen",
        "guckt mal, wie die Wolken aufreißen", "so viel Schaden da draußen", "hoffe, allen geht's gut", "kommt gut nach Hause", "wann ist der nächste Sturm", "gleiche Zeit, nächster Sturm?",
        "die Sonne kommt wieder", "Regenbogen incoming?", "Zeit zum Aufräumen", "Highlights hochladen bitte", "Weazel muss jetzt zahlen", "bin vom Zugucken schon müde",
        "danke fürs Mitnehmen", "wir haben's geschafft, Chat", "10/10 Jagd", "freu mich aufs VOD", "dafür hat sich's gelohnt wach zu bleiben", "das war's",
        "meine Ohren klingeln noch", "bis zum nächsten Sturm", "{place}: hoffe, da ist alles ok",
    },
}

Chat.places = {
        "Vice City", "die Leonida Keys", "Grassrivers", "Port Gellhorn", "Ambrosia", "Mount Kalaga",
        "Vice Beach", "Little Cuba", "Southside", "Midtown", "Downtown", "South Beach",
        "der Flughafen", "der Damm", "die Sumpfstraße", "die Docks", "der Jachthafen", "die Strandpromenade",
        "die Keys-Brücke", "der Trailerpark", "der Highway", "die Glades", "der Pier", "der Strand",
        "die Bootsrampe", "der Kanal", "die Ladenzeile", "das Motel am Highway", "die Tankstelle", "der alte Leuchtturm",
        "die Mangroven", "die Zitrusplantagen", "das Angelcamp",
}

Chat.names = {
        "sturmjäger_tim", "regenrudi", "donnergott_93", "blitzlisa", "gewitterguido", "wolkenwanda",
        "orkanoli", "hagelhannes", "tiefdruck_tina", "isobaren_ingo", "wetterfrosch_wolle", "nieselnina",
        "pfützenpaul", "gummistiefel_gabi", "schietwetter_sven", "sturmfrei_steffi", "nordsee_nils", "küstenkind",
        "deichgraf_dieter", "matjes_mia", "kaltfront_kalle", "böenbernd", "luftdruck_lena", "radarratte",
        "couchkartoffel", "chipstüte_chris", "kakao_klaus", "wolldecke_wilma", "nachtschicht_nadine", "kaffee_karl",
        "palmen_paule", "vicecity_vinc", "keys_kerstin", "sumpfsepp", "alligator_ali", "flamingo_frieda",
        "bootsfahrer_bodo", "leuchtturm_lutz", "tankstelle_toni", "van_vibes_vic", "dashcam_dani", "scheibenwischer_sw",
        "regencape_rita", "sturmklingel", "gewitterziege", "blitzbirne", "donnerwetter99", "windhose_wim",
        "zyklon_zora", "omas_wetterbericht", "papa_pfütze", "lurker_lukas", "chatmod_mareike", "gönnjamin",
        "ehrenfrau_emma", "krassemaus", "digga_dennis", "wolkenkuckuck", "aprilwetter", "sturmtief_susi",
        "hurrikan_hans", "monsun_moritz",
}

Chat.prefix = {
        "sturm", "regen", "donner", "blitz", "wolken", "hagel", "orkan", "wind", "böen", "nebel",
        "niesel", "gewitter", "tief", "hoch", "radar", "wetter", "palmen", "küsten", "sumpf", "alligator",
        "flamingo", "keys", "vice", "leonida", "neon", "nacht", "couch", "tee", "kaffee", "pfützen",
        "deich", "nordsee", "matsch", "zyklon", "turbo", "mega", "klein", "groß", "opa", "oma",
        "papa", "mama", "onkel",
}

Chat.suffix = {
        "jäger", "fan", "kind", "held", "bube", "mädchen", "freund", "gucker", "lurker", "chef",
        "boss", "papa", "mama", "nerd", "frosch", "fuchs", "bär", "hase", "maus", "wolf",
        "fahrer", "pilot", "bande", "crew", "könig", "kapitän", "liebhaber", "_live", "_tv", "_de",
        "_ttv", "_og", "_wx", "_jr", "_irl",
}

Chat.nums = {
        "", "", "", "", "99", "07", "22", "23", "24", "1",
        "2", "3", "7", "11", "13", "42", "77", "101", "404", "030",
        "040", "089", "2k", "x2", "_de",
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
