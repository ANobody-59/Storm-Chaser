--!strict
-- storm_chat_tornado_de.luau: GERMAN Snapmatic LIVE chat content for TORNADO
-- storms in the Storm Chaser mod. Mirrors storm_chat_tornado.luau exactly (pools,
-- experimental_notice, places, names, prefix, suffix, nums, fill, name), so
-- storm_chaser.luau can swap it in when storm_type.tornado is true. All text is
-- original, written natively in German.
-- Placeholders filled by fill(): {dist} {viewers} {place} {user}. ({zone} is not
-- used here: the main script's zone phrases are English hurricane words.)
-- Pool mapping (by zone pay rate, same as the hurricane set):
--   calm = storm edge / waiting, rain = rain curtain / wall cloud,
--   core = inflow / touchdown, eye = in the funnel, plus shot, dash, foot,
--   debris, join, tip (notes after a tip, "" = no note), ending.
-- experimental_notice: a few lines chat can say now and then while the tornado
-- visuals are marked [EXPERIMENTAL].
-- places keeps the Leonida proper nouns; generic spots are German nominative
-- with their article ("der Flughafen"). Lines only use {place} where no case or
-- verb agreement is needed (after a colon, "Standort", "Ziel", as a label), since
-- some places are plural (die Docks, die Mangroven).

local Chat = {}

Chat.pools = {
    calm = {
        "gibt's schon 'ne Tornadowarnung?", "der Himmel hat diesen Grünstich", "bildet sich da 'ne Wall Cloud??",
        "beobachte mal die Basis von der Zelle", "Rotation auf dem Radar, Westseite", "Hakenecho in der Radar-App",
        "die Türme schießen hoch", "der Aufwind EXPLODIERT", "sieht aus wie ein Mutterschiff",
        "der Inflow zieht richtig, spürst du den Wind?", "ist doch nur Scud, chillt", "Scud oder Trichter?? zoom mal rein",
        "da senkt sich was unter der Basis!", "Chat hält wieder jede Wolke für 'nen Tornado xD", "Warnung für meinen Landkreis ist raus",
        "Radar zeigt ein Couplet", "die Luft fühlt sich komisch warm an", "totale Windstille, das ist nicht gut",
        "der Hagelkern liegt nördlich, bleib südlich", "bitte nicht durch den Kern fahren", "du stehst gerade gut",
        "fahr östlich davon", "{place}: Sirenen gehen gerade los", "{user} siehst du die Rotation?",
        "noch {dist} bis zur Zelle", "{viewers} Leute starren auf eine Wolke lol",
    },
    rain = {
        "der wird gerade in Regen eingehüllt", "man sieht die Basis nicht mehr", "HAGEL", "Hagel in Tischtennisball-Größe",
        "klingt wie Kies aufm Dach", "die Scheibe reißt gleich", "eingehüllt im Regen = unsichtbar = schlecht",
        "wo ist der Trichter hin??", "laut Radar steckt er genau in dem Regen", "Sicht verloren, neu positionieren",
        "der RFD knallt gerade durch", "die Böenfront trifft dich jetzt", "ist das ein Trichter hinter dem Regen?",
        "der Blitz hat ihn kurz angeleuchtet!!", "bleib raus aus dem Bärenkäfig", "du bist im Bärenkäfig digga",
        "da öffnet sich ein Clear Slot", "Clear Slot = gleich kommt er runter", "die Gräben laufen voll",
        "das ist der gruselige Teil", "{place}: richtig Hagel gerade", "{dist} und man sieht ihn immer noch nicht",
        "{user} der ist eingehüllt, oder?",
    },
    core = {
        "ROTATION", "das dreht sich HEFTIG", "die Wall Cloud dreht sich", "TRICHTER", "der ist halb unten",
        "ist der am Boden??", "Staubwirbel darunter!", "TOUCHDOWN", "ER IST UNTEN ER IST UNTEN", "Tornado Tornado Tornado",
        "dünner Seil-Tornado", "jetzt ist es ein Kegel", "der wird breiter", "das ist ein KEIL", "da sind zwei??",
        "Multi-Vortex??", "der Inflow zieht dich rein", "du bist VIEL zu nah", "zurück zurück", "hört ihr das Brüllen",
        "wie ein Güterzug, echt jetzt", "Stromblitze!! der trifft was", "mindestens EF3", "Trümmerwolke an der Basis",
        "er überquert die Straße", "kommt der auf uns zu??", "{dist} vom Trichter!!", "{place}: sofort in den Schutzraum",
        "{viewers} sehen live einen Touchdown", "{user} hab doch gesagt, der kommt runter",
    },
    eye = {
        "REIN INS AUTO", "LAUF", "LOS LOS LOS", "ER IST GENAU DA", "DU BIST DRIN", "digga du bist IM Tornado",
        "die Kamera dreht sich", "ich weiß nicht mehr, wo oben ist", "DU FLIEGST", "der Chaser ist abgehoben xD",
        "der Trichter hat dich gefressen", "du bist in der Trümmerwolke", "drinnen ist es stockdunkel",
        "das Brüllen ist ohrenbetäubend", "Autos werden rumgeschleudert", "die Straße ist weg",
        "halt dich an IRGENDWAS fest", "in den Graben!!", "flach hinlegen!!", "alles ok??", "sag was, bitte",
        "oh nein oh nein oh nein", "ich kann nicht hingucken", "ich kann nicht hingucken, aber ich gucke",
        "das kommt in eine Doku", "völlig gestört und ich liebe es", "Chat, hört auf zu spammen",
        "{dist}!!! {dist}!!!", "{user} DER IST DRIN", "{place}: genau im Pfad, oh nein", "die Linse ist nur noch Matsch",
    },
    shot = {
        "MONEY SHOT", "der Shot des Jahres", "der Blitz direkt neben dem Trichter!!", "der Blitz hat den ganzen Trichter beleuchtet",
        "POSTER-SHOT", "Thumbnail des Jahres", "GECLIPPT", "Blitz + Tornado Combo", "Trichter im Gegenlicht omg",
        "das ist ein Magazin-Cover", "Gänsehaut überall", "Kunst.", "Kino.", "Wallpaper gesichert",
        "{viewers} haben das live gesehen", "{user} hast du das geclippt",
    },
    dash = {
        "Vollgas", "nach Osten NACH OSTEN", "fahr da nicht rein", "ist die Straße frei?", "der Wind schiebt das Auto",
        "Hagel auf der Scheibe", "Leitungen auf der Straße!", "Baum quer, umdrehen", "wenden wenden", "Sackgasse vorne",
        "lass dich nicht einkesseln", "Feldweg = Matsch = stecken geblieben", "Motor immer AN lassen", "er kreuzt vor dir!!",
        "Stau aus Chasern lol", "{dist} und kommt näher, fahr", "Ziel: {place}, so bleibst du vor ihm",
    },
    foot = {
        "warum bist du AUSGESTIEGEN", "zurück ins Auto", "zu Fuß bei 'nem Tornado??", "deine Jacke flattert wie verrückt",
        "der Inflow zieht dich nach vorne", "such dir 'nen Graben, keinen Baum", "mutig oder verrückt?", "beides. mutig UND verrückt",
        "du läufst DRAUF ZU??", "das Gras liegt flach", "Sandstrahl ins Gesicht gerade", "der Wind schreit ins Mikro",
        "lauf zum Auto, JETZT", "duck dich", "{dist} zu FUSS??", "{user} der ist ausgestiegen",
    },
    debris = {
        "TRÜMMER IN DER LUFT", "ein LKW ist geflogen", "ist das ein Auto in der Luft??", "Dach in der Luft", "Zaunteile überall",
        "Blech fliegt rum", "ein Trampolin ist vorbeigeflogen lol", "Trampolin-Zähler: 1", "ein Briefkasten flog vorbei",
        "das ist ein Schuppen", "Bretter fliegen vorbei", "Dämmwolle überall", "Stoppschild gefaltet", "die Mülltonne ist im All",
        "eine Kuh?? nee, ist 'ne Plane", "das hat dich fast getroffen", "es regnet Trümmer", "Strommasten umgeknickt",
        "{user} hast du das Auto gesehen", "ein Polizeiauto ist geflogen lol",
    },
    join = {
        "warte, es gibt 'nen TORNADO?", "bin grad da, ist er am Boden?", "sofort geklickt, als ich TORNADO gelesen hab",
        "Benachrichtigung: Tornado live", "ist das live oder 'ne Wiederholung", "hab ich den Touchdown verpasst",
        "zum ersten Mal hier, krass", "ist das ein echter Tornado", "wie nah sind die dran", "Tornado-Stream? sag nix mehr",
        "neu hier, warum schreit der Chat", "Grüße! Standort {place}, Sirenen gerade aus", "{user} hat mich geschickt",
        "{viewers} Zuschauer?? whoa", "gucke aus dem Keller lol", "welche EF-Stufe?",
    },
    tip = {
        "", "", "", "", "für die Windschutzscheibe", "für den Hagelschaden", "Reifenkasse", "pass bitte auf",
        "für den Touchdown", "Helm-Fonds", "hol dir 'nen Schutzraum lol", "von einem Tornado-Nerd", "für die Leute hier, Standort {place}",
        "{user} hat mich gezwungen", "Tornado-Steuer", "Therapie-Fonds nach dem hier",
    },
    ending = {
        "er seilt sich aus", "guckt euch dieses Rope-Out an", "er hebt ab", "der Trichter geht wieder hoch", "hat sich aufgelöst",
        "Warnung aufgehoben", "Sirenen endlich aus", "GG Tornado", "überlebt lol", "von der Couch aus geschätzt: EF3",
        "{place}: hoffe, alle sind ok", "schaut nach euren Nachbarn", "Regenbogen nach dem Tornado",
        "gleiche Zeit, nächste Superzelle?", "bis zur nächsten Jagd",
    },
}

Chat.experimental_notice = {
        "Stream in Kartoffelqualität, aber dieser Trichter tho", "der Trichter sieht bisschen Low-Poly aus lol, trotzdem gruselig",
        "mein WLAN rendert den Tornado in 240p", "sieht aus wie die Beta-Version von 'nem Tornado xD",
        "ist der Tornado noch im Early Access oder was",
}

Chat.places = {
        "Vice City", "die Leonida Keys", "Grassrivers", "Port Gellhorn", "Ambrosia", "Mount Kalaga",
        "Little Cuba", "Southside", "Midtown", "Downtown", "der Flughafen", "der Damm",
        "die Sumpfstraße", "der Trailerpark", "der Highway", "die Glades", "die Ladenzeile", "das Motel am Highway",
        "die Tankstelle", "die Mangroven", "die Zitrusplantagen", "das Angelcamp",
}

Chat.names = {
        "keil_kevin", "rüssel_rita", "hakenecho_hans", "wallcloud_walter", "inflow_ines", "trichter_tom",
        "touchdown_tanja", "superzelle_susi", "aufwind_anton", "hagelbeule_hugo", "sirenen_sabine", "keller_klaus",
        "schutzraum_sophie", "spotter_stefan", "funkamateur_frank", "windhose_wanda", "trampolin_tracker", "fliegende_kuh",
        "scud_polizei", "kein_trichter_karl", "staubteufel_dani", "mesozyklon_max", "rotation_rolf", "radar_rieke",
        "doppler_dirk", "couch_chaser_de", "nachteule_nora", "wolldecke_wilma", "popcorn_paula", "sorgenmama",
        "lurker_lea", "konvoi_konrad", "kernstanzer_kai", "scheibenwischer_willi", "grassrivers_gerd", "gellhorn_gisela",
        "kalaga_kid", "vicecity_vera", "sumpfsepp", "zitrusfarm_carl", "blitzlisa", "donnerwetter99",
        "wedge_werner", "seilende_sandra", "drehung_dennis", "clear_slot_clara", "bärenkäfig_ben", "ef_skala_emil",
        "trümmerball_tim", "dryline_dora", "deckel_bricht_bernd", "mammatus_maja", "biberschwanz_bea", "subvortex_sven",
        "tornadoallee_ali", "warnbox_wiebke", "hagelkern_hannes", "böenfront_britta", "radarfan_rene", "gewitterguste",
}

Chat.prefix = {
        "keil", "rüssel", "trichter", "wirbel", "windhosen", "haken", "inflow", "superzellen", "aufwind", "hagel",
        "sirenen", "trümmer", "radar", "doppler", "sturm", "donner", "sumpf", "vice", "leonida", "keller",
        "schutzraum", "spotter", "staub", "dreh", "zyklon", "wolken", "turbo", "mega", "klein", "groß",
        "opa", "oma",
}

Chat.suffix = {
        "jäger", "gucker", "spotter", "fan", "nerd", "fahrer", "kind", "papa", "mama", "held",
        "bande", "crew", "chef", "boss", "lurker", "_live", "_tv", "_de", "_og", "_wx",
        "_jr", "_irl",
}

Chat.nums = {
        "", "", "", "", "99", "07", "22", "24", "2k", "x2", "1", "3", "5", "7", "11", "13", "42",
        "77", "101", "404", "030", "089",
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
