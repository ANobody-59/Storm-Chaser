--!strict
-- storm_chat_pl.luau: POLISH chat content for the Storm Chaser mod's Snapmatic
-- LIVE stream (hurricane). Mirrors storm_chat.luau exactly (same pools, places,
-- names, prefix, suffix, nums, fill, name), so storm_chaser.luau can require it
-- in place of the English file. All text is original, written natively in Polish.
-- Messages may hold placeholders that fill() replaces:
--   {dist}    distance to the storm centre, e.g. "96 m"
--   {viewers} viewer count text, e.g. "48.3K"
--   {place}   a Leonida location (from places)
--   {user}    another chatter's name
-- ({zone} is not used here: the main script's zone phrases are English.)
-- Pools: calm, rain, core, eye, shot, dash, foot, debris, join, tip, ending.
-- tip holds notes added after a tip ("" = no note).
-- places keeps the Leonida proper nouns; generic spots are Polish nominative
-- ("lotnisko", "doki"). Lines never put {place} after a preposition that needs a
-- case ending (z, w, do, nad ...) and never make it the subject of a verb (some
-- places are plural): it stands after a colon ("okolica: {place}") or as a label.

local Chat = {}

Chat.pools = {
    calm = {
        "gdzie ta burza", "niebo wygląda podejrzanie", "pierwszy", "PIERWSZY xD", "dawaj szybciej", "ta ściana chmur z tyłu, sztos",
        "radar mówi, że już blisko", "to jest na żywo?", "jazda jazda jazda", "na razie tylko mżawka xD", "niebo ma kolor siniaka", "zielone niebo = złe wieści",
        "animacja radaru wygląda paskudnie", "u mnie ciśnienie leci na łeb na szyję", "to już zewnętrzne pasmo?", "chmury lecą za szybko", "cisza przed burzą vibe", "zatankuj jeszcze, mordo",
        "napij się wody, zanim się zacznie", "ptaki już zwiały, nie podoba mi się to", "dziwnie cicho", "wszyscy w sklepie wykupują wodę xD", "kto też dostał alert na telefon", "mewy lecą w głąb lądu, słabo",
        "powietrze jest takie ciężkie", "wiatr się powoli rozkręca", "te chmury są wysokie jak wieżowce", "pokaż horyzont", "kamera w lewo, coś błysnęło", "ten szelf chmurowy jest piękny",
        "która to kategoria?", "idzie na wybrzeże?", "będziesz gonił całą noc?", "jak daleko jeszcze", "przydałaby się mapka na streamie", "weź przekąski",
        "palmy zaczynają się bujać", "pusto na drogach, wszyscy siedzą w domu", "mam nadzieję, że opony dobre", "zachód słońca taki pomarańczowy teraz", "jakieś upiorne światło dzisiaj", "radarowi nerdzi, zbiórka",
        "tryb pościgu: WŁĄCZONY", "czekam na to cały dzień", "już się stresuję szczerze", "mój pies schował się pod łóżko", "rano zabiłem okna deskami", "plaża totalnie pusta",
        "morze wygląda na wkurzone", "kocham streamy z pościgów", "byłeś też na żywo przy ostatniej burzy?", "pierwszy raz łapię cię na żywo", "jaki plan, jak uderzy?", "trzymaj się głównych dróg",
        "masz powerbank?", "jakość streama dziś mega", "tam daleko pioruny między chmurami", "słychać ciche grzmoty w audio", "te chmury wyglądają, jakby się gotowały", "czy te chmury się kręcą??",
        "kolejka na stacji dziś szalona", "oglądam w pracy, nie mówcie szefowi xD", "popcorn gotowy", "czat taki spokojny teraz", "obudźcie mnie, jak się zacznie dziać", "czekanie jest najgorsze",
        "podjedź bliżej no", "niebo robi się fioletowe", "to kowadło na górze wygląda groźnie", "już czuć deszcz w powietrzu", "przed chwilą mrugnął mi prąd", "ESSA, zaczynamy",
        "burza dalej {dist} stąd?? gaz do dechy", "oglądam, okolica: {place}, tu jeszcze nic", "{place} — jest tu ktoś stamtąd?", "{user} też oglądasz?", "{viewers} osób czeka na chaos", "{place}: niebo wygląda dziko",
        "radar pokazuje kierunek: {place}", "jeszcze {dist}, a ja już się stresuję", "pozdro! okolica: {place}", "{user} mówił, że będzie spokojnie, a popatrz na to niebo xD", "już {viewers} widzów, szok", "{place}: ile jeszcze, zanim dojdzie?",
    },
    rain = {
        "leje coraz mocniej", "wycieraczki na maksa", "zaraz będziesz cały mokry XD", "palmy się wyginają", "bliżej!", "ulice już zalane",
        "dach mi przecieka, jak to oglądam xD", "posłuchajcie tego deszczu", "deszcz już pada bokiem", "ledwo widać drogę", "wszędzie kałuże", "ale dużo wody",
        "studzienki nie nadążają", "uważaj na aquaplaning", "obiektyw cały mokry", "przetrzyj kamerę", "deszcz brzmi w sumie tak relaksująco", "pasma są coraz grubsze",
        "widoczność zero", "światła włącz!", "to auto właśnie zrobiło falę hahaha", "u mnie też zaczęło padać", "chciałbym tam być", "albo nie, NIE chciałbym tam być xD",
        "porywy coraz mocniejsze", "kosze na śmieci turlają się po ulicy", "kurtka przeciwdeszczowa nic tu nie da", "woda po kostki", "sygnalizatory się bujają", "teraz się zaczyna konkretnie",
        "pasma deszczu wyglądają ostro", "liście palm latają", "drużyna mokrej kamery", "dobra, teraz to już czuć burzę", "słyszysz ten wiatr?", "szyba to wodospad",
        "woda na drodze rośnie", "NIE wjeżdżaj w to", "to już rzeka", "dźwięk na tym streamie to sztos", "deszcz o dach brzmi brutalnie", "omijaj zalane parkingi",
        "dalej w stronę rdzenia", "pasmo za pasmem", "szybko robi się ciemno", "chmury się kompletnie otworzyły", "słychać grzmoty w oddali", "latarnie migają",
        "wszędzie połamane gałęzie", "nikogo na drodze", "tylko ty i dwie ciężarówki xD", "ja bym teraz leżał pod kocem", "wszystko szare", "krople wielkości winogron",
        "ten deszcz to już coś osobistego", "trzymaj kamerę stabilnie", "trzęsąca się kamera to część klimatu", "leje falami", "{place}: tu też leje", "jeszcze {dist} do rdzenia, a już tak źle",
        "{place}: ulice zalane", "{user} miał rację, pasma deszczu doszły", "{viewers} osób patrzy, jak mokniesz xD", "update, {place}: deszcz już jest", "uważaj na siebie, pozdrawiam (okolica: {place})", "{user} widzisz tę wodę?",
        "brzmi jak myjnia samochodowa", "auta wszędzie zjeżdżają na pobocze", "każda ulica to kanał",
    },
    core = {
        "PIORUN", "ziom, ten grzmot", "jesteś totalnym wariatem", "TO jest content", "uważaj tam na siebie", "ten WIATR!!",
        "u mnie nie ma prądu", "klipuj to", "jak ten stream jeszcze działa", "grzmot aż mi słuchawki zadrżały", "kolejny błysk!!", "całe niebo świeci",
        "ile piorunów", "liczcie sekundy między błyskiem a hukiem", "ten był blisko", "teraz jesteś w samym środku", "wiatr wyje", "ciary",
        "dla tego to oglądam", "CO to było", "aż podskoczyłem na krześle xD", "kot uciekł od głośnika hahaha", "drzewa prawie leżą", "dachówki latają",
        "to trafo wybuchło?", "zielony błysk = trafo", "co 5 sekund uderzenie", "grzmi bez przerwy", "czuć to ciśnienie", "rdzeń to nie żarty",
        "porywy są brutalne", "złap się czegoś", "jesteś odważniejszy ode mnie", "kino.", "burzowy content najwyższej klasy", "deszcz już leci poziomo",
        "wszystko się trzęsie", "znak stop się kręci", "całe drzewo się przewróciło", "powinni ci płacić podwójnie", "telewizja by zabiła za to ujęcie", "najlepszy stream z pościgu ever",
        "nikt inny nie jest tak blisko", "pioruny pełzają po niebie", "PAJĄKOWATY PIORUN", "dobra, robi się strasznie", "van wytrzyma?", "nie gaś silnika!",
        "cała ulica bez światła", "ten huk poczułem w klatce", "okna mi drżą, a jestem kilometry dalej", "jak ty jeszcze stoisz", "czat, podgłośnijcie", "czat, ŚCISZCIE xD",
        "moje uszy", "mikrofon w kamerze przesterowany xD", "potrójne uderzenie!!", "piorun walnął w wodę", "morze szaleje", "fale przelewają się przez mur",
        "módlmy się za palmy", "palmy składają się na pół", "markizy pozrywane", "właśnie przeleciał znak", "wiatr cię spycha", "zaprzyj się nogami",
        "wszyscy wstrzymujemy oddech", "trzymaj się nisko", "to będzie viral", "udostępniajcie stream", "ŁOOOO", "o matko",
        "ja nie mogę XDDD", "jeszcze {dist} do oka, a już taka jazda", "{place}: też się błyska", "{viewers} osób ogląda to szaleństwo", "{user} widzisz te uderzenia??", "{place}: brak prądu",
        "rdzeń idzie dalej, kierunek: {place}", "{user} mówiłem, że będzie grubo", "grzmot zatrząsł mi całym domem, okolica: {place}", "{dist} do oka, jesteś szalony",
    },
    eye = {
        "JESTEŚ W OKU", "uciekaj stamtąd", "to jest historia", "moja mama też to ogląda", "totalne szaleństwo", "NIE MA OPCJI",
        "ten WIATR byku", "ten stream pójdzie wszędzie", "Weazel zapłaci za to grubą kasę", "ściana oka!!!", "naprawdę w tym jesteś", "nie mogę oddychać, jak to oglądam",
        "O MATKO JEDYNA", "jesteśmy świadkami historii", "najbardziej szalony chaser na świecie", "WSZYSTKO lata", "to dach??", "nikt jeszcze tego nie streamował",
        "energia kategorii 5", "brzmi jak silnik odrzutowca", "jak pociąg towarowy", "schowaj się gdzieś", "auto jeszcze stoi?", "za ścianę!",
        "cała ulica się rusza", "powietrze to sama woda", "zaraz cię zdmuchnie", "TRZYMAJ SIĘ NA NOGACH", "kamera tak się trzęsie", "screen tego momentu",
        "status legendy", "prosto do galerii sław", "to jest kompletnie pojechane", "krzyczę", "serio się trzęsę", "tętno mi wystrzeliło",
        "chmury kręcą się wokół ciebie", "widać, jak ściana oka rotuje", "ta rotacja jest nierealna", "tam musi wiać ze 250 km/h", "spójrz w górę!!", "widać niebo przez oko??",
        "odwróć się i zobacz TO", "twoje włosy żyją własnym życiem xD", "szacun, ale proszę, uciekaj", "niech ktoś zadzwoni do rodziny tego człowieka", "nie mogę oderwać wzroku", "jutro na pierwszych stronach",
        "telewizja ukradnie te nagrania", "jak ten telefon jeszcze nagrywa", "do vana!", "van się kołysze", "z dala od okien", "wszędzie szkło",
        "dachy się zdzierają", "śmieci lecą obok kamery", "SCHYL SIĘ", "ten hałas!!!", "to jest film", "żaden film tego nie odda",
        "szczyt burzy", "uszy mi się zatykają od samego patrzenia", "wszystko jest bokiem", "deszcz jak igły", "nie widać nawet na 10 metrów", "tam jest tylko biało",
        "totalny chaos", "dawaj, jesteśmy z tobą", "wierzymy w ciebie", "TO jest ten moment", "zaraz będzie 100k widzów", "klip klip klip",
        "brak słów", "zatkało mnie", "potrzebuję chwili", "{viewers} osób ogląda cię w ścianie oka", "tylko {dist} od środka, nierealne", "{place}... to będzie mocne uderzenie",
        "{user} oglądamy historię", "pozdro, okolica: {place}, błagam, uważaj", "{dist} od środka i dalej nagrywasz??", "{user} widzisz to?", "oko idzie dalej, kierunek: {place}", "{place}: wszyscy zostańcie w domach!",
    },
    shot = {
        "ZAKLIPOWANE", "TO UDERZENIE", "kozackie ujęcie", "prawie cię trafił", "oprawić w ramkę", "dobra, to było szalone",
        "powtórka powtórka powtórka", "IDEALNE UJĘCIE", "idealnie w kadrze", "money shot!!", "to jest miniaturka", "wydrukować i powiesić",
        "nie ma opcji, że to złapałeś", "prosto w kadrze", "filmowe", "to pójdzie w wiadomościach", "widziałem ten z okna", "jak ty to wyczułeś",
        "najlepszy piorun wieczoru", "wszystko rozświetlił", "czyste uderzenie", "SZTOS", "fotograf roku", "materiał na tapetę",
        "w zwolnionym tempie proszę", "ten timing!!", "zawodowiec", "JAZDAAA", "aż mnie oślepiło", "czat, widzieliście to",
        "trafił w słup?", "rozgałęził się na całe niebo", "farciarz", "skill, nie fart", "WOW", "ŁAAAŁ",
        "całe niebo różowe", "fioletowy piorun!!", "TO jest to ujęcie", "KOX",
    },
    dash = {
        "stream z kamerki samochodowej, jedziemy", "oczy na drogę", "ten van to bestia", "trzymaj kierownicę", "zaraz będzie aquaplaning", "van to czołg",
        "obie ręce na kierownicy", "kąt z kamerki jest mega", "powoli przez wodę", "uważaj na gałęzie", "wycieraczki mają nadgodziny", "ta kałuża to było jezioro",
        "trochę cię znosi", "ostrożnie na skrzyżowaniu", "światła nie działają", "światła padły = prawa ręka", "van buja się na porywach", "dmuchawa na szybę, paruje",
        "twoje światła ratują sytuację", "ładnie jedziesz", "gładko", "klimat pościgu", "ten van niejedno widział", "van potrzebuje imienia",
        "nazwij go Grzmot", "nazwij go Halina xD", "nazwij go Niebieski Potwór", "van ASMR", "silnik plus deszcz, cudo", "nie stawaj w wodzie",
        "jedź dalej!", "jak z paliwem?", "sprawdź lusterka", "tam z przodu leży kabel?", "objedź to drzewo", "jesteś jedyny na drodze",
        "zaraz cię policja zatrzyma xD", "wszyscy się ewakuowali, a ty WJEŻDŻASZ", "widok z kamerki to horror", "wiatr spycha vana", "kierownica musi wariować", "ten poryw przesunął całego vana",
        "opony dają radę", "driftujesz!!", "jedź w stronę rdzenia", "następna w lewo", "nawigacja mówi prosto", "trzymaj się z dala od mostu",
        "kierunek: {place}, gaz do dechy", "jeszcze {dist}, gaz do dechy", "następny przystanek: {place}", "{user} ten van to potwór", "{viewers} osób jedzie z tobą na fotelu pasażera", "{place}: drogi wyglądają na zalane",
    },
    foot = {
        "jesteś PIESZO??", "wracaj do vana", "na piechotę to szaleństwo", "szacun, że wyszedłeś", "trzymaj mocno telefon", "patrz pod nogi",
        "zaraz cię wiatr przewróci", "twoje kroki w wodzie xD", "na bank jesteś przemoczony", "pochyl się pod wiatr", "uważaj na linie wysokiego napięcia", "nie stój pod drzewami",
        "trzymaj się blisko vana", "znajdź jakąś ścianę", "idziesz W TO??", "kamera trzęsie się od wiatru", "czysta odwaga", "najodważniejszy chaser ever",
        "spacer w huraganie to choroba", "to jest poświęcenie", "ciuchy łopoczą jak szalone", "złap się barierki", "schyl się, jak coś leci", "oczy dookoła głowy!",
        "następnym razem kask", "ten deszcz musi szczypać", "masz buty pełne wody?", "ręce musisz mieć lodowate", "tak blisko akcji", "opłaciło się wyjść, patrz na to ujęcie",
        "trzymaj się chodnika", "zalana ulica na piechotę to ryzyko", "uważaj, studzienki są otwarte", "nie wchodź w tę wodę", "porywy przewracają znaki", "jesteś malutki przy tej burzy",
        "kamera z ręki jest taka immersyjna", "{dist} na piechotę?? mordo", "{user} on wysiadł!!",
    },
    debris = {
        "ODŁAMKI", "kosz właśnie poleciał", "to było krzesło??", "PACHOŁEK przeleciał", "wszędzie kartony", "worki ze śmieciami latają",
        "coś walnęło w ścianę", "uwaga!!", "schyl się!!!", "lodówka turystyczna przeleciała obok ciebie", "to wiadro xD", "kartonowe tornado",
        "wszystko w powietrzu", "ulica to tunel aerodynamiczny", "znak się kręci", "uważaj na latające krzesła", "linie lotnicze Krzesło Ogrodowe", "czyjś taras jest w chmurach",
        "cały kosz się przeturlał", "to było blisko twojej głowy", "głowa w dół", "wszędzie coś lata", "pole gruzu!!", "ten pachołek gdzieś się spieszy xD",
        "śmieci jadą na wakacje", "pada deszcz krzeseł", "lodówka leci na Keys", "auć", "coś dużego poleciało w lewo", "uważaj, za tobą!",
        "powietrze pełne złomu", "to niebezpieczne", "zostań za osłoną", "dmuchany basen leci XDDD",
    },
    join = {
        "dopiero wszedłem, co mnie ominęło", "kto to", "siema czat", "właśnie dołączyłem", "to prawdziwe?", "znalazłem to na feedzie",
        "przyszedłem z klipów", "kumpel mi to podesłał", "czekaj, to na żywo??", "pierwszy raz tutaj", "pozdro z kanapy", "elo wszystkim",
        "co tu się dzieje", "to huragan?", "hejka", "nowy tutaj", "od kiedy leci stream", "łoo",
        "algorytm mnie tu przyprowadził", "kto jest tym chaserem", "pozdro z pracy", "jestem", "przyszedłem dla piorunów", "słyszałem, że ktoś stoi w ścianie oka",
        "zdążyłem!", "spóźniony na imprezę", "jak się nazywa ta burza", "followuję", "halo halo", "pozdro, oglądam z okolicy: {place}",
        "{user} mnie tu wysłał", "{viewers} widzów?? wow", "{user} siema!", "{place}: tu na razie spokój", "właśnie się obudziłem i widzę to", "to ta burza z wiadomości?",
        "aaa, TEN stream", "wracam na kolejny pościg", "współlokator też ogląda", "puszczamy to na dużym telewizorze", "dobry wieczór, czacie", "pozdro z przerwy",
    },
    tip = {
        "na paliwo", "uważaj na siebie", "za to uderzenie", "legenda", "", "",
        "", "", "", "na nowe opony dla vana", "tak trzymaj", "pij wodę",
        "sztos stream", "na płyn do obiektywu", "na kawę", "pozdro, {place}", "bądź ostrożny", "na nowe wycieraczki",
        "zasłużyłeś", "dzięki za stream", "GG", "szacun", "na przekąski", "więcej piorunów pls",
        "fundusz ściany oka", "na naprawę vana", "na gorący prysznic potem", "na ręcznik", "na suche skarpetki", "{user} kazał",
        "jesteś szalony, masz", "mały napiwek, duży szacun", "od nocnej zmiany",
    },
    ending = {
        "słabnie", "burza traci siłę", "deszcz ustaje", "to było niesamowite", "GG burza", "ale jazda",
        "potrzebuję drzemki po tym", "najlepszy stream ever", "niebo się przejaśnia", "ostatnie porywy", "to już koniec?", "wiatr mocno zelżał",
        "patrzcie, chmury się rozchodzą", "tyle zniszczeń", "mam nadzieję, że wszyscy cali", "bezpiecznego powrotu", "kiedy następna burza", "ta sama pora przy następnej burzy?",
        "słońce wraca", "tęcza zaraz?", "czas sprzątania", "wrzuć highlighty", "Weazel niech płaci", "jestem zmęczony samym oglądaniem",
        "dzięki, że mogliśmy być z tobą", "daliśmy radę, czacie", "pościg 10/10", "czekam na VOD-a", "warto było nie spać", "to by było na tyle",
        "w uszach mi jeszcze dzwoni", "do następnej burzy", "{place}: mam nadzieję, że wszystko ok",
    },
}

Chat.places = {
        "Vice City", "Leonida Keys", "Grassrivers", "Port Gellhorn", "Ambrosia", "Mount Kalaga",
        "Vice Beach", "Little Cuba", "Southside", "Midtown", "Downtown", "South Beach",
        "lotnisko", "grobla", "droga przez bagna", "doki", "przystań jachtowa", "promenada",
        "most na Keys", "park przyczep", "autostrada", "Glades", "molo", "plaża",
        "slip dla łodzi", "kanał", "pasaż handlowy", "motel przy autostradzie", "stacja benzynowa", "stara latarnia morska",
        "namorzyny", "sady cytrusowe", "obóz wędkarski",
}

Chat.names = {
        "burzowy_bartek", "piorun_paweł", "grzmot_gosia", "deszczowa_dominika", "łowca_burz", "kałuża_kasia",
        "żabka_zuza", "błyskawica_basia", "wichura_wojtek", "mżawka_marta", "ulewa_ula", "huragan_heniek",
        "radarowy_radek", "synoptyk_staszek", "pogodynka_pola", "kocyk_karolina", "herbatka_hania", "popcorn_piotrek",
        "nocna_zmiana_nina", "kawka_kuba", "pierogowy_patryk", "bigos_bartosz", "mordeczka_mati", "essa_ewa",
        "kozak_kamil", "ziomal_zbyszek", "lurker_ola", "czatowy_czarek", "vicecity_wiktor", "palmowy_piotr",
        "aligator_adam", "flaming_franek", "bagienny_bolek", "latarnik_leszek", "kamerka_kacper", "wycieraczka_wanda",
        "chmurka_celina", "tęcza_tola", "grad_grzesiek", "ciśnienie_cezary", "izobara_iza", "front_chłodny",
        "niż_genowefa", "mewa_mira", "bałtyk_bartek", "molo_monika", "halny_henryk", "burzowiec97",
        "mokry_marcin", "przemoczony_przemek", "zmarznięty_zenek", "cichy_obserwator", "babcia_z_radarem", "dziadek_meteorolog",
        "kotek_pod_łóżkiem", "vanlife_wiki", "stacyjka_staś", "piorunochron_pl", "kropla_kamila", "gromowładny_g",
        "ciemna_chmura_cela", "wiatrak_wiesiek",
}

Chat.prefix = {
        "burza", "piorun", "grzmot", "deszcz", "grad", "huragan", "wicher", "wiatr", "mżawka", "ulewa",
        "chmura", "tęcza", "radar", "pogoda", "palma", "bagno", "aligator", "flaming", "vice", "leonida",
        "keys", "neon", "nocny", "kocyk", "herbatka", "kawka", "kałuża", "halny", "bałtyk", "mewa",
        "turbo", "mega", "mały", "duży", "dziadek", "babcia", "wujek", "ciocia", "mokry", "szalony",
}

Chat.suffix = {
        "łowca", "fan", "ziomek", "mordka", "byku", "kozak", "wariat", "nerd", "obserwator", "lurker",
        "kierowca", "pilot", "szef", "boss", "król", "kapitan", "ekipa", "mistrz", "gracz", "widz",
        "_live", "_tv", "_pl", "_og", "_wx", "_irl", "_jr",
}

Chat.nums = {
        "", "", "", "", "97", "99", "07", "22", "23", "24",
        "1", "2", "3", "7", "11", "13", "42", "77", "101", "404",
        "2k", "x2", "_pl", "_wawa", "_krk",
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
