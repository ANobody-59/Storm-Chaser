--!strict
-- storm_chat_tornado_tr.luau: TURKISH Snapmatic LIVE chat content for TORNADO
-- storms in the Storm Chaser mod. Mirrors storm_chat_tornado.luau exactly (pools,
-- experimental_notice, places, names, prefix, suffix, nums, fill, name), so
-- storm_chaser.luau can swap it in when storm_type.tornado is true. All text is
-- original, written natively in Turkish.
-- Placeholders filled by fill(): {dist} {viewers} {place} {user}. ({zone} is not
-- used here: the main script's zone phrases are English hurricane words.)
-- Pool mapping (by zone pay rate, same as the hurricane set):
--   calm = storm edge / waiting, rain = rain curtain / wall cloud,
--   core = inflow / touchdown, eye = in the funnel, plus shot, dash, foot,
--   debris, join, tip (notes after a tip, "" = no note), ending.
-- experimental_notice: a few lines chat can say now and then while the tornado
-- visuals are marked [EXPERIMENTAL].
-- places keeps the Leonida proper nouns; generic spots are Turkish bare nouns
-- ("havalimanı", "otoyol"). {place} is never followed by a case suffix: lines
-- use separate words after it (tarafında, bölgesinden, yönüne, için ...).

local Chat = {}

Chat.pools = {
    calm = {
        "hortum uyarısı çıktı mı?", "gökyüzü yeşilimsi olmuş, hiç hayra alamet değil", "şu duvar bulutu mu oluşuyor??",
        "hücrenin tabanına bakın", "radarda batı tarafta dönüş var", "radar uygulamasında kanca yankısı var",
        "kuleler çok hızlı yükseliyor", "yukarı akım PATLIYOR resmen", "şu çizgilere bak, uzay gemisi gibi",
        "içeri akış çok sert, rüzgarı hissediyor musun", "o sadece alçak bulut parçası, sakin olun xd", "alçak bulut mu huni mi?? yakınlaştır",
        "tabanın altında bir şey alçalıyor!", "chat yine her buluta hortum diyor ahahah", "ölüm sessizliği var, hiç iyi değil",
        "kuşlar sustu", "dolu çekirdeğine girme lütfen", "hücrenin doğusuna geç",
        "inecek mi?", "hadi in hadi in", "kovalamanın %90'ı beklemek", "hava garip derecede sıcak",
        "{place} tarafında sirenler çalmaya başladı", "daha {dist} var ama şimdiden çok sinsi görünüyor", "{user} şu tabanı görüyor musun?",
        "{viewers} kişi yere inmesini bekliyor", "{place} bölgesinden izliyorum, gökyüzü kapkara",
    },
    rain = {
        "yağmurun içine saklanıyor", "taban artık görünmüyor", "yağmur perdesi dolanıyor", "DOLU",
        "dolu taneleri pinpon topu kadar", "çatıya çakıl taşı yağıyor gibi", "ön cam çatlayacak",
        "yağmura sarılı = görünmüyor = kötü", "huni nereye gitti??", "radar tam o yağmurun içinde diyor",
        "gözden kaybettik, yer değiştir", "arka kanat rüzgarı her şeyi söküyor", "silecekleri son hıza al xd",
        "yağmurun arkasındaki huni mi o?", "şimşek bi an arkadan aydınlattı!!", "ayı kafesine girme",
        "kanka sen ayı kafesinin içindesin", "açık bir boşluk oluşuyor", "o boşluk açıldıysa inmek üzere",
        "hendekler doldu taştı", "{place} tarafında dolu fena vuruyor", "{dist} var ve hâlâ görünmüyor",
        "{user} yağmura sarıldı değil mi?",
    },
    core = {
        "DÖNÜŞ", "ÇOK SERT dönüyor", "duvar bulutu dönüyor", "huni iniyor!!", "HUNİ", "yarıya kadar indi",
        "yere değdi mi??", "altında toz girdabı var!", "yerde dönüş!! bu bir hortum", "YERE İNDİ",
        "İNDİ İNDİ İNDİ", "hortum hortum hortum", "ip gibi incecik hortum", "şimdi koni oldu",
        "genişliyor", "KAMA oldu bu", "bir tane daha var solda!", "iki tane mi var??",
        "çoklu girdap mı bu??", "içeri akış seni çekiyor", "ÇOK yakınsın", "geri geri geri",
        "arka kanat dolanıyor, HAREKET ET", "şu uğultuyu duyuyor musun", "aynı yük treni sesi",
        "elektrik hattı patlamaları!! bir yerlere çarpıyor", "en az EF3 bu", "tabanında enkaz bulutu",
        "yolu geçiyor", "bize mi geliyor??", "huniye {dist} kaldı!!", "{place} tarafındakiler hemen sığınağa",
        "{viewers} kişi canlı canlı yere inişi izliyor", "{user} sana ineceğini söylemiştim",
    },
    eye = {
        "ARACA BİN", "KOŞ", "GİT GİT GİT", "TAM ORADA", "İÇİNDESİN", "kanka hortumun İÇİNDESİN",
        "kamera dönüyor", "hangi taraf yukarı anlamıyorum", "HAVALANDIN", "kovalayıcı uçtu AHAHAHA",
        "HUNİ SENİ YUTTU", "enkaz bulutunun içindesin", "içerisi zifiri karanlık", "uğultu kulakları sağır ediyor",
        "arabalar uçuyor", "koca bir kamyon havalandı", "yol yok oldu", "bir şeye tutun HERHANGİ bir şeye",
        "hendeğe gir!!", "yere yat!!", "iyi misin??", "bir şey söyle lütfen", "olamaz olamaz olamaz",
        "gözlerimi kapattım", "izleyemiyorum ama izliyorum", "bu belgesele girer",
        "tamamen delilik ve bayılıyorum", "chat spamı kesin, adamın yardıma ihtiyacı var", "ajsjsjsj nefesim kesildi",
        "{dist}!!! {dist}!!!", "{user} İÇİNDE", "{place} tarafı şu an yerle bir oluyor", "lens tamamen çamur",
    },
    shot = {
        "PARA EDEN KARE", "yılın çekimi", "huninin hemen yanına yıldırım düştü!!", "yıldırım bütün huniyi aydınlattı",
        "POSTERLİK KARE", "yılın küçük resmi", "KLİPLENDİ", "yıldırım + hortum kombosu", "arkadan aydınlanan huni ya",
        "dergi kapağı bu", "tüylerim diken diken", "sanat.", "sinema.", "duvar kağıdı kaydedildi",
        "{viewers} kişi bunu canlı gördü", "{user} klipledin mi?",
    },
    dash = {
        "bas gaza", "doğuya DOĞUYA", "içine sürme", "yol açık mı?", "rüzgar aracı itiyor", "ön camda dolu",
        "yolda kopmuş kablolar var!", "yolda ağaç var, geri dön", "u dönüşü yap u dönüşü", "ileride çıkmaz sokak",
        "sıkışıp kalma", "toprak yol = çamur = saplanırsın", "motor HER ZAMAN çalışsın", "önünden geçiyor!!",
        "kovalayıcı trafiği AHAHAH", "{dist} ve yaklaşıyor, sür", "{place} yönüne sür, önünde kal",
    },
    foot = {
        "neden araçtan İNDİN", "araca geri dön", "hortumun yanında yaya mısın??", "montun deli gibi çırpınıyor",
        "içeri akış seni öne çekiyor", "ağaç değil hendek bul", "cesur mu deli mi karar veremedim",
        "ikisi de. cesur VE deli", "ona DOĞRU mu yürüyorsun??", "çimenler yere yatmış",
        "yüzüne kum püskürtülüyor şu an", "rüzgar mikrofonda çığlık atıyor", "ŞİMDİ araca koş", "çömel",
        "{dist} YAYA mı??", "{user} araçtan indi",
    },
    debris = {
        "HAVADA ENKAZ", "bir KAMYON uçtu", "havadaki araba mı??", "çatı havada", "her yerde çit parçaları",
        "teneke uçuşuyor", "trambolin uçup gitti xd", "trambolin sayacı: 1", "posta kutusu geçti",
        "o bir kulübe", "tahtalar uçuyor", "her yerde yalıtım yünü", "dur levhası ikiye katlandı",
        "çöp kutusu uzaya gitti", "inek mi?? yok branda", "neredeyse sana çarpıyordu", "gökten enkaz yağıyor",
        "direkler kırıldı", "{user} o arabayı gördün mü", "polis arabası uçtu xd",
    },
    join = {
        "dur HORTUM mu var?", "yeni geldim, yerde mi?", "HORTUM yazısını görünce direkt tıkladım",
        "bildirim geldi: canlı hortum", "canlı mı tekrar mı", "yere inişi kaçırdım mı?",
        "ilk defa buradayım, vay anasını", "gerçek hortum mu bu?", "ne kadar yakınlar", "hortum yayını mı? geldim",
        "yeniyim, chat neden bağırıyor", "{place} bölgesinden selamlar, sirenler şimdilik sustu", "{user} beni yolladı",
        "{viewers} izleyici mi?? vay", "bodrumdan izliyorum xd", "EF kaç?",
    },
    tip = {
        "", "", "", "", "ön cam için", "dolu hasarı için", "yeni lastik fonu", "lütfen dikkatli ol",
        "yere iniş için", "kask parası", "kendine bir sığınak al xd", "başka bir hortum meraklısından",
        "{place} için", "{user} at dedi", "hortum vergisi", "bundan sonra terapi parası",
    },
    ending = {
        "ipe dönüşüyor", "şu ip gibi incelmesine bakın", "yerden kalkıyor", "huni buluta geri çekiliyor",
        "dağıldı", "uyarı iptal edildi", "sirenler sonunda sustu", "GG hortum", "hayatta kaldın xd",
        "koltuktan EF3 veriyorum", "umarım {place} tarafında herkes iyidir", "komşularınızı kontrol edin",
        "hortumdan sonra gökkuşağı", "sonraki süper hücrede aynı saatte?", "bir sonraki kovalamada görüşürüz",
    },
}

Chat.experimental_notice = {
        "yayın kalitesi patates ama şu huni yine de", "huni biraz low-poly duruyor xd, yine de korkutucu",
        "wifim bu hortumu 240p'de render ediyor", "hortumun beta sürümü gibi duruyor ahahah",
        "bu hortum erken erişimde mi ne",
}

-- Leonida places. Proper nouns are kept as in storm_chat_tornado.luau; generic
-- spots are Turkish (same order and count as the English list).
Chat.places = {
        "Vice City", "Leonida Keys", "Grassrivers", "Port Gellhorn", "Ambrosia", "Mount Kalaga", "Little Cuba",
        "Southside", "Midtown", "Downtown", "havalimanı", "set yolu", "bataklık yolu", "karavan parkı",
        "otoyol", "Glades", "çarşı", "otoyol moteli", "benzinlik", "mangrovlar",
        "narenciye bahçeleri", "balıkçı kampı",
}

Chat.names = {
        "kama_kaan", "ip_hortum_ipek", "kanca_yankısı", "duvar_bulutu_doğan", "içeri_akış_irem", "huni_hüseyin",
        "yere_iniş_tuba", "süper_hücre_serkan", "yukarı_akım_umut", "dolu_göçüğü", "siren_sibel", "bodrum_bülent",
        "sığınak_sevda", "gözcü_gökay", "amatör_telsizci", "hortum_hande", "trambolin_takipçisi", "uçan_inek",
        "bulut_polisi", "huni_değil_necati", "toz_girdabı_deniz", "mezosiklon_mert", "dönüş_doruk", "radar_reyhan",
        "doppler_doğa", "koltuk_avcısı", "gece_kuşu_nil", "battaniye_buse", "patlamış_mısır", "endişeli_anne",
        "lurker_levent", "konvoy_kemal", "silecek_selim", "grassrivers_gül", "gellhorn_gökhan", "kalaga_kerem",
        "vicecity_vildan", "bataklık_bekir", "narenciye_nazlı", "fırtına_avcısı_35", "efsane_ef5", "ayı_kafesi_ali",
        "açık_boşluk_aylin", "enkaz_topu_eren", "kuru_hat_derya", "mammatus_melis", "kunduz_kuyruğu", "alt_girdap_sarp",
        "hortum_koridoru", "uyarı_kutusu_ufuk", "dolu_çekirdeği", "hamle_cephesi", "radarcı_dede", "çaycı_hortumcu",
        "simitçi_spotter", "kanka_kovalayıcı", "reis_radar", "hocam_hortum", "olm_iniyor", "yok_artık_yusuf",
}

Chat.prefix = {
        "kama", "ip", "huni", "hortum", "girdap", "kanca", "akış", "süperhücre", "mezo", "dolu", "siren",
        "enkaz", "radar", "doppler", "fırtına", "gökgürültüsü", "timsah", "bataklık", "vice", "leonida",
        "glades", "narenciye", "karavan", "bodrum", "sığınak", "gözcü", "kovalama", "toz", "dönüş", "siklon",
        "bulut", "turbo", "mega", "minik", "koca", "dede", "nine",
}

Chat.suffix = {
        "avcısı", "gözcü", "takipçi", "fan", "kanka", "reis", "hoca", "aga", "abi", "abla",
        "usta", "kral", "kraliçe", "şoför", "pilot", "kaptan", "sever", "tayfa", "ekip", "_live",
        "_tv", "_tr", "_og", "_wx", "_irl", "_jr",
}

Chat.nums = {
        "", "", "", "", "34", "06", "35", "16", "01", "07", "99", "88", "22", "24", "2k", "x2", "1", "3", "7",
        "42", "77", "404",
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
