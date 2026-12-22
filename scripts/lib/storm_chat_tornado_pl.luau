--!strict
-- storm_chat_tornado_pl.luau: POLISH Snapmatic LIVE chat content for TORNADO
-- storms in the Storm Chaser mod. Mirrors storm_chat_tornado.luau exactly (pools,
-- experimental_notice, places, names, prefix, suffix, nums, fill, name), so
-- storm_chaser.luau can swap it in when storm_type.tornado is true. All text is
-- original, written natively in Polish.
-- Placeholders filled by fill(): {dist} {viewers} {place} {user}. ({zone} is not
-- used here: the main script's zone phrases are English hurricane words.)
-- Pool mapping (by zone pay rate, same as the hurricane set):
--   calm = storm edge / waiting, rain = rain curtain / wall cloud,
--   core = inflow / touchdown, eye = in the funnel, plus shot, dash, foot,
--   debris, join, tip (notes after a tip, "" = no note), ending.
-- experimental_notice: a few lines chat can say now and then while the tornado
-- visuals are marked [EXPERIMENTAL].
-- places keeps the Leonida proper nouns; generic spots are Polish nominative
-- ("lotnisko", "doki"). Lines never put {place} after a preposition that needs a
-- case ending (z, w, do, nad ...) and never make it the subject of a verb (some
-- places are plural): it stands after a colon ("okolica: {place}") or as a label.

local Chat = {}

Chat.pools = {
    calm = {
        "jest już ostrzeżenie przed tornadem?", "niebo ma ten zielony odcień", "czy tam się formuje chmura ściana??",
        "patrz na podstawę tej komórki", "rotacja na radarze, zachodnia strona", "echo hakowe w apce radarowej",
        "wieże rosną w oczach", "prąd wstępujący WYBUCHA", "wygląda jak statek-matka",
        "napływ ciągnie, czujesz ten wiatr?", "to tylko scud, wyluzujcie", "scud czy lej?? przybliż",
        "coś się obniża pod podstawą!", "czat znowu widzi tornado w każdej chmurze xD", "jest już ostrzeżenie dla mojego powiatu",
        "couplet na radarze", "powietrze jest dziwnie ciepłe", "totalna cisza, to niedobrze",
        "rdzeń z gradem na północy, zostań na południu", "proszę, nie przebijaj się przez rdzeń", "na razie stoisz dobrze",
        "jedź na wschód od niego", "{place}: syreny właśnie ruszyły", "{user} widzisz tę rotację?",
        "jeszcze {dist} do komórki", "{viewers} osób gapi się na chmurę xD",
    },
    rain = {
        "owija się deszczem", "już nie widać podstawy", "GRAD", "grad wielkości piłeczek pingpongowych",
        "brzmi jak żwir na dachu", "zaraz pęknie szyba", "owinięty deszczem = niewidoczny = źle",
        "gdzie zniknął lej??", "radar mówi, że siedzi w tym deszczu", "straciliśmy go z oczu, zmień pozycję",
        "RFD właśnie uderzył", "front szkwałowy cię trafia", "to lej za tym deszczem?",
        "błysk na chwilę go podświetlił!!", "nie wjeżdżaj do klatki niedźwiedzia", "jesteś w klatce niedźwiedzia, mordo",
        "otwiera się clear slot", "clear slot = zaraz zejdzie", "rowy się zalewają",
        "to jest ta straszna część", "{place}: grad wali jak szalony", "{dist} i dalej go nie widać",
        "{user} owinięty deszczem, nie?",
    },
    core = {
        "ROTACJA", "kręci się MOCNO", "chmura ściana się obraca", "LEJ", "jest w połowie drogi",
        "dotknął ziemi??", "wir pyłu pod spodem!", "TOUCHDOWN", "JEST NA ZIEMI JEST NA ZIEMI", "tornado tornado tornado",
        "cienkie tornado jak lina", "teraz to stożek", "robi się szerszy", "to KLIN", "są dwa??",
        "wielowirowe??", "napływ cię wciąga", "jesteś DUŻO za blisko", "cofaj cofaj", "słyszycie ten ryk",
        "serio jak pociąg towarowy", "błyski na liniach!! w coś trafia", "minimum EF3", "chmura gruzu u podstawy",
        "przechodzi przez drogę", "idzie na nas??", "{dist} od leja!!", "{place}, natychmiast do schronu",
        "{viewers} osób widzi touchdown na żywo", "{user} mówiłem, że zejdzie",
    },
    eye = {
        "DO AUTA", "UCIEKAJ", "JAZDA JAZDA JAZDA", "JEST TUŻ OBOK", "JESTEŚ W ŚRODKU", "mordo, jesteś W tornadzie",
        "kamera się kręci", "nie wiem, gdzie jest góra", "LECISZ", "chaser odleciał xD",
        "lej cię połknął", "jesteś w chmurze gruzu", "w środku ciemno jak w nocy",
        "ten ryk ogłusza", "auta latają", "drogi już nie ma",
        "złap się CZEGOKOLWIEK", "do rowu!!", "kładź się płasko!!", "żyjesz??", "powiedz coś, proszę",
        "o nie o nie o nie", "nie mogę patrzeć", "nie mogę patrzeć, ale patrzę",
        "to trafi do dokumentu", "kompletne szaleństwo i to kocham", "czat, przestańcie spamować",
        "{dist}!!! {dist}!!!", "{user} ON JEST W ŚRODKU", "{place}: idzie prosto tam, o nie", "obiektyw to samo błoto",
    },
    shot = {
        "MONEY SHOT", "ujęcie roku", "piorun tuż obok leja!!", "piorun podświetlił cały lej",
        "UJĘCIE NA PLAKAT", "miniaturka roku", "ZAKLIPOWANE", "combo piorun + tornado", "lej pod światło omg",
        "okładka magazynu", "ciary wszędzie", "sztuka.", "kino.", "tapeta zapisana",
        "{viewers} osób widziało to na żywo", "{user} zaklipowałeś to?",
    },
    dash = {
        "gaz do dechy", "na wschód NA WSCHÓD", "nie wjeżdżaj w to", "droga czysta?", "wiatr spycha auto",
        "grad na szybie", "kable na drodze!", "drzewo w poprzek, zawracaj", "zawracaj zawracaj", "ślepa uliczka z przodu",
        "nie daj się zamknąć", "polna droga = błoto = utknięcie", "silnik ZAWSZE włączony", "przechodzi przed tobą!!",
        "korek z chaserów xD", "{dist} i się zbliża, jedź", "kierunek: {place}, żeby być przed nim",
    },
    foot = {
        "czemu WYSIADŁEŚ", "wracaj do auta", "na piechotę przy tornadzie??", "kurtka łopocze jak szalona",
        "napływ ciągnie cię do przodu", "szukaj rowu, nie drzewa", "odważny czy szalony?", "jedno i drugie. odważny I szalony",
        "idziesz W JEGO STRONĘ??", "trawa leży płasko", "piaskowanie twarzy na żywo", "wiatr krzyczy w mikrofon",
        "biegnij do auta TERAZ", "kucnij", "{dist} PIESZO??", "{user} on wysiadł z auta",
    },
    debris = {
        "GRUZ W POWIETRZU", "CIĘŻARÓWKA poleciała", "to auto w powietrzu??", "dach w powietrzu", "kawałki płotu wszędzie",
        "blacha lata", "trampolina przeleciała xD", "licznik trampolin: 1", "skrzynka na listy poleciała",
        "to szopa", "deski lecą", "wata izolacyjna wszędzie", "znak stop złożony na pół", "kosz poleciał w kosmos",
        "krowa?? nie, to plandeka", "prawie cię trafiło", "pada gruz", "słupy połamane",
        "{user} widziałeś to auto", "radiowóz poleciał xD",
    },
    join = {
        "czekaj, jest TORNADO?", "dopiero wszedłem, jest na ziemi?", "kliknąłem od razu, jak zobaczyłem TORNADO",
        "powiadomienie: tornado na żywo", "to na żywo czy powtórka", "przegapiłem touchdown?",
        "pierwszy raz tu, o matko", "to prawdziwe tornado?", "jak blisko oni są", "stream z tornadem? wchodzę",
        "nowy tu, czemu czat krzyczy", "pozdro, okolica: {place}, syreny na razie cicho", "{user} mnie wysłał",
        "{viewers} widzów?? łoo", "oglądam z piwnicy xD", "jaka skala EF?",
    },
    tip = {
        "", "", "", "", "na szybę", "na naprawę po gradzie", "na opony", "uważaj proszę",
        "za touchdown", "na kask", "kup sobie schron xD", "od innego nerda od tornad", "{place}, trzymajcie się",
        "{user} mnie zmusił", "podatek od tornada", "na terapię po tym",
    },
    ending = {
        "zwija się w linę", "patrzcie na ten rope out", "unosi się", "lej wraca do chmury", "rozpadło się",
        "ostrzeżenie odwołane", "syreny w końcu ucichły", "GG tornado", "przeżyłeś xD", "z kanapy daję EF3",
        "{place}: mam nadzieję, że wszyscy cali", "sprawdźcie, co u sąsiadów", "tęcza po tornadzie",
        "ta sama pora przy następnej superkomórce?", "do następnego pościgu",
    },
}

Chat.experimental_notice = {
        "stream w jakości ziemniaka, ale ten lej tho", "lej trochę low-poly xD, ale i tak straszny",
        "moje wifi renderuje to tornado w 240p", "wygląda jak wersja beta tornada xD",
        "to tornado jest jeszcze we wczesnym dostępie czy co",
}

Chat.places = {
        "Vice City", "Leonida Keys", "Grassrivers", "Port Gellhorn", "Ambrosia", "Mount Kalaga",
        "Little Cuba", "Southside", "Midtown", "Downtown", "lotnisko", "grobla",
        "droga przez bagna", "park przyczep", "autostrada", "Glades", "pasaż handlowy", "motel przy autostradzie",
        "stacja benzynowa", "namorzyny", "sady cytrusowe", "obóz wędkarski",
}

Chat.names = {
        "klin_karol", "lina_lena", "echo_hakowe", "chmura_ściana_szymon", "napływ_natalia", "lej_leszek",
        "touchdown_tadek", "superkomórka_sara", "prąd_wstępujący", "grad_w_szybie", "syrena_sylwia", "piwnica_piotrek",
        "schron_szymek", "spotter_sebek", "krótkofalowiec_kazik", "trąba_powietrzna", "licznik_trampolin", "latająca_krowa",
        "patrol_scud", "to_nie_lej_ludwik", "wir_pyłu_wera", "mezocyklon_maks", "rotacja_roman", "radar_renata",
        "doppler_daniel", "kanapowy_chaser", "nocna_sowa_nadia", "kocyk_karolina", "popcorn_paulina", "zmartwiona_mama",
        "lurker_lucek", "konwój_konrad", "wycieraczka_wiesia", "grassrivers_grażyna", "gellhorn_gienek", "kalaga_kuba",
        "vicecity_viola", "bagienny_bolek", "cytrusowy_cezary", "łowca_burz", "halny_henryk", "burzowiec97",
        "wedge_wojtek", "clear_slot_kasia", "klatka_niedźwiedzia", "skala_ef_ewa", "kula_gruzu", "linia_sucha_dorota",
        "mammatus_marta", "ogon_bobra_basia", "subwir_staszek", "aleja_tornad", "grad_jak_jajka", "front_szkwałowy",
        "radarowa_ania", "burzowa_babcia", "łowczyni_lejów", "dziadek_meteo", "rotacja_ryszard", "zasięg_zero",
}

Chat.prefix = {
        "klin", "lina", "lej", "trąba", "wir", "hak", "napływ", "superkomórka", "grad", "syrena",
        "gruz", "radar", "doppler", "burza", "grzmot", "bagno", "vice", "leonida", "piwnica", "schron",
        "spotter", "pył", "rotacja", "cyklon", "chmura", "turbo", "mega", "mały", "duży", "dziadek",
        "babcia",
}

Chat.suffix = {
        "łowca", "obserwator", "spotter", "fan", "nerd", "kierowca", "ziomek", "mordka", "byku", "wariat",
        "ekipa", "szef", "boss", "lurker", "_live", "_tv", "_pl", "_og", "_wx", "_jr",
        "_irl",
}

Chat.nums = {
        "", "", "", "", "97", "99", "07", "22", "24", "2k", "x2", "1", "3", "5", "7", "11", "13", "42",
        "77", "101", "404", "_pl",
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
