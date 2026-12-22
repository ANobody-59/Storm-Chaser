--!strict
-- storm_chat_tr.luau: TURKISH chat content for the Storm Chaser mod's Snapmatic
-- LIVE stream (hurricane). Mirrors storm_chat.luau exactly (same pools, places,
-- names, prefix, suffix, nums, fill, name), so storm_chaser.luau can require it
-- in place of the English file. All text is original, written natively in Turkish.
-- Placeholders are never followed by a case suffix (the filled values are English
-- place names or numbers), so lines read naturally whatever is filled in.
-- Messages may hold placeholders that fill() replaces:
--   {dist}    distance to the storm centre, e.g. "96 m"
--   {viewers} viewer count text, e.g. "48.3K"
--   {place}   a Leonida location (from places)
--   {user}    another chatter's name
-- ({zone} is not used here: the main script's zone phrases are English.)
-- Pools: calm, rain, core, eye, shot, dash, foot, debris, join, tip, ending.
-- tip holds notes added after a tip ("" = no note).
-- places keeps the Leonida proper nouns; generic spots are Turkish bare nouns
-- ("havalimanı", "rıhtım"). {place} is never followed by a case suffix: lines
-- use separate words after it (tarafında, bölgesinden, yönüne, için ...).

local Chat = {}

Chat.pools = {
    calm = {
        "fırtına nerde", "gökyüzü bi tuhaf", "ilk", "İLKKK", "bas gaza kanka", "arkadaki bulut duvarı efsane",
        "radar yakın diyor", "bu canlı mı?", "hadi hadi hadi", "şimdilik sadece çiseliyor xd", "gökyüzü morluk rengi olmuş", "yeşil gökyüzü = kötü haber",
        "radar animasyonu hiç iyi görünmüyor", "bizde basınç hızla düşüyor", "bu dış bant mı?", "bulutlar çok hızlı gidiyor", "fırtına öncesi sessizlik modu", "bence benzin al abi",
        "başlamadan su iç", "kuşlar çoktan kaçmış, hayra alamet değil", "garip bir sessizlik var", "herkes markette su stokluyor ahahah", "telefonuna uyarı gelen var mı", "martılar içeri doğru uçuyor, iyi değil",
        "hava çok ağır", "rüzgar yavaş yavaş artıyor", "bulutlar gökdelen gibi yığılmış", "ufku göster", "sola çevir, bi şey çaktı", "şu raf bulutuna bak, çok güzel",
        "kaçıncı kategori bu?", "kıyıya mı gidiyor?", "bütün gece kovalayacak mısın?", "daha ne kadar uzakta", "yayına harita eklesen keşke", "atıştırmalık almayı unutma",
        "palmiyeler sallanmaya başladı", "yollar boş, herkes evde", "umarım lastiklerin iyidir", "gün batımı şu an turuncu turuncu", "bugün ışık bi garip", "radar meraklıları toplanın",
        "kovalama modu: AÇIK", "bütün gün bunu bekledim", "şimdiden gerildim valla", "köpeğim yatağın altına saklandı", "sabah camları tahtayla kapattım", "sahil bomboş",
        "deniz buradan bile sinirli görünüyor", "kovalama yayınlarına bayılıyorum", "geçen fırtınada da canlıdaydın di mi?", "ilk defa canlı yakaladım", "vurunca plan ne?", "ana yollardan ayrılma",
        "yanında powerbank var mı?", "yayın kalitesi bugün jilet", "uzakta bulutlar arası şimşek", "seste hafif gök gürültüsü var", "bulutlar kaynıyor gibi", "bulutlar dönüyor mu??",
        "benzinlikte kuyruk delirmiş bugün", "işten izliyorum, patronuma söylemeyin xd", "çekirdekler hazır", "chat şu an çok sakin", "ortalık karışınca uyandırın", "beklemek en kötüsü",
        "biraz daha yaklaşsana", "gökyüzü mora dönüyor", "yukarıdaki örs bulutu tehlikeli duruyor", "havada yağmur kokusu var", "elektrik az önce bi gitti geldi", "BAŞLIYORUZ",
        "fırtına hâlâ {dist} uzakta mı?? hızlan", "{place} tarafından izliyorum, burada henüz bi şey yok", "{place} ekibi nerdesiniz", "{user} sen de mi izliyorsun?", "{viewers} kişi kaos bekliyor", "{place} üstündeki gökyüzü çılgın",
        "radara göre {place} yönüne gidiyor", "daha {dist} var ve ben şimdiden gerildim", "{place} bölgesinden selamlar!", "{user} sakin olacak demişti, şu gökyüzüne bak ahahah", "şimdiden {viewers} izleyici, inanılmaz", "{place} için ne kadar kaldı?",
    },
    rain = {
        "yağmur iyice bastırdı", "silecekler son hızda", "sırılsıklam olacaksın ajsjsj", "palmiyeler eğiliyor", "yaklaş!", "sokaklar şimdiden su altında",
        "izlerken benim çatı akıtıyor xd", "şu yağmurun sesine bak", "yağmur yandan geliyor", "yol neredeyse görünmüyor", "her yer su birikintisi", "bu ne kadar su ya",
        "rögarlar yetişemiyor", "kızaklama tehlikesi var, dikkat", "lens ıslanmış", "kamerayı sil", "yağmur sesi aslında çok rahatlatıcı", "bantlar kalınlaşıyor",
        "görüş sıfır", "farları aç!", "o araba dalga yaptı AHAHAHA", "bizde de yağmaya başladı", "keşke orada olsam", "yok yok, orada OLMAK istemem xd",
        "rüzgar sertleşiyor", "çöp kutuları sokakta yuvarlanıyor", "yağmurluk burada hiçbir işe yaramaz", "su bileğe kadar", "trafik ışıkları sallanıyor", "asıl şimdi başlıyor",
        "yağmur bantları sert görünüyor", "palmiye yaprakları uçuyor", "ıslak kamera takımı", "tamam, şimdi fırtına gibi hissettiriyor", "rüzgarı duyuyor musun?", "ön cam şelale olmuş",
        "yoldaki su yükseliyor", "oraya GİRME", "burası artık nehir", "bu yayının sesi ayrı efsane", "çatıya vuran yağmur çok sert", "su basmış otoparklardan uzak dur",
        "merkeze doğru devam", "bant üstüne bant", "hava çabuk kararıyor", "bulutlar resmen boşaldı", "uzaktan gürültü geliyor", "sokak lambaları yanıp sönüyor",
        "her yerde kırık dal", "yolda kimse yok", "bi sen bi de iki tır var dışarıda xd", "ben olsam battaniyenin altındaydım", "her yer gri", "üzüm tanesi kadar damlalar",
        "bu yağmur olayı kişisel algıladı", "kamerayı sabit tut", "titreyen kamera işin havası", "yağmur dalga dalga geliyor", "{place} tarafında da sağanak var", "merkeze {dist} var ve şimdiden bu kadar kötü",
        "{place} sokakları su altında", "{user} demişti, yağmur bantları geldi", "{viewers} kişi senin ıslanmanı izliyor xd", "yağmur az önce {place} bölgesine ulaştı", "dikkat et, {place} bölgesinden selamlar", "{user} şu suyu görüyor musun?",
        "oto yıkamadaymışsın gibi ses geliyor", "arabalar her yerde kenara çekiyor", "her sokak bir kanal olmuş",
    },
    core = {
        "ŞİMŞEK", "kanka o gök gürültüsü", "sen tamamen delisin", "İŞTE içerik bu", "orada kendine dikkat et", "o RÜZGAR!!",
        "bizde elektrik gitti", "bunu klipleyin", "bu yayın hâlâ nasıl açık", "gök gürültüsü kulaklığımı titretti", "bi şimşek daha!!", "bütün gökyüzü aydınlandı",
        "ne kadar çok şimşek var", "çakma ile gürleme arasını sayın", "bu yakındı", "şu an tam ortasındasın", "rüzgar uluyor", "tüylerim diken diken",
        "işte bunun için izliyorum", "o NEYDİ", "sandalyeden zıpladım xd", "kedim hoparlörden kaçtı AHAHAH", "ağaçlar yatay olmuş", "kiremitler uçuşuyor",
        "trafo mu patladı?", "yeşil ışık = trafo", "her 5 saniyede bir yıldırım", "gök gürültüsü hiç durmuyor", "basıncı hissedebiliyorsun", "merkez şaka değil",
        "rüzgar acımasız", "bir yere tutun", "benden cesursun", "sinema.", "en kaliteli fırtına içeriği", "yağmur artık yatay",
        "her şey sallanıyor", "dur levhası dönüyor", "koca bir ağaç devrildi", "sana iki kat ödemeleri lazım", "haber kanalları bu açıyı ister", "gördüğüm en iyi kovalama yayını",
        "kimse bu kadar yakın değil", "şimşekler gökyüzünde sürünüyor", "ÖRÜMCEK ŞİMŞEK", "tamam, artık korkutucu olmaya başladı", "araç dayanır mı?", "motoru kapatma!",
        "bütün sokak karanlık", "o patlamayı göğsümde hissettim", "kilometrelerce uzaktayım, camlarım titriyor", "sen hâlâ nasıl ayaktasın", "chat sesi açın", "chat sesi KISIN xd",
        "kulaklarım", "kameranın mikrofonu patlıyor xd", "üç tane birden düştü!!", "yıldırım suya düştü", "deniz çıldırdı", "dalgalar duvarın üstünden aşıyor",
        "palmiyeler için dua edelim", "palmiyeler ikiye katlandı", "tenteler koptu", "az önce bi tabela uçtu", "rüzgar seni itiyor", "ayaklarını sağlam bas",
        "hepimiz nefesimizi tuttuk", "eğil", "bu viral olur", "yayını paylaşın millet", "VAY BE", "yok artık",
        "ajsjsjsjs ölüyorum", "göze daha {dist} var ve şimdiden böyle", "{place} üstünde de şimşek çakıyor", "{viewers} kişi bu çılgınlığı izliyor", "{user} şu yıldırımları görüyor musun??", "{place} tarafında elektrikler gitti",
        "merkez {place} yönüne ilerliyor", "{user} sana çılgın olacak demiştim", "gök gürültüsü bütün evi salladı, {place} bölgesinden yazıyorum", "göze {dist} kaldı, sen delisin",
    },
    eye = {
        "GÖZÜN İÇİNDESİN", "çık oradan", "bu tarih", "annem de izliyor bunu", "tam bir çılgınlık", "OLAMAZ",
        "o RÜZGAR kanka", "bu yayın her yere yayılacak", "Weazel buna çok para öder", "göz duvarı!!!", "gerçekten içindesin", "izlerken nefes alamıyorum",
        "VAY ANASINI", "tarihe tanıklık ediyoruz", "dünyanın en çılgın kovalayıcısı", "HER ŞEY uçuyor", "o bir çatı mı??", "bunu daha önce kimse yayınlamadı",
        "kategori 5 enerjisi", "jet motoru gibi ses çıkarıyor", "yük treni gibi", "sığınacak yer bul", "araban hâlâ orada mı?", "duvarın arkasına geç!",
        "bütün sokak hareket ediyor", "hava resmen su", "uçup gideceksin", "AYAKTA KAL", "kamera çok fena sallanıyor", "bu anın ekran görüntüsünü alın",
        "efsane statüsü", "direkt şeref listesine", "bu tamamen kafayı yemişlik", "çığlık atıyorum", "cidden titriyorum", "nabzım tavan yaptı",
        "bulutlar etrafında dönüyor", "göz duvarının döndüğü görülüyor", "bu dönüş gerçek dışı", "orada 250 km/s rüzgar vardır", "yukarı bak!!", "gözün içinden gökyüzü görünüyor mu??",
        "arkanı dön ve ŞUNA bak", "saçların ayrı bi alemde xd", "saygı duyuyorum ama lütfen git", "biri bu adamın ailesini arasın", "gözümü alamıyorum", "yarın gazete manşeti",
        "haberler bu görüntüleri çalacak", "telefon hâlâ nasıl kaydediyor", "araca bin!", "araç sallanıyor", "camlardan uzak dur", "her yer cam kırığı",
        "çatılar soyuluyor", "kameranın önünden enkaz geçiyor", "EĞİL", "o ses!!!", "bu bir film", "hiçbir film bunu yapamaz",
        "fırtınanın zirvesi", "izlerken kulaklarım tıkandı", "her şey yan yatmış", "yağmur iğne gibi", "10 metre ötesi bile görünmüyor", "dışarısı bembeyaz",
        "tam bir kaos", "devam et, yanındayız", "sana inanıyoruz", "İŞTE o an", "100 bin izleyici geliyor", "klip klip klip",
        "söyleyecek söz yok", "dilim tutuldu", "bi dakikaya ihtiyacım var", "{viewers} kişi seni göz duvarında izliyor", "merkeze sadece {dist}, inanılmaz", "{place} fena etkilenecek",
        "{user} tarihe tanıklık ediyoruz", "{place} bölgesinden selamlar, lütfen dikkat et", "merkeze {dist} kaldı ve hâlâ çekiyor musun??", "{user} bunu görüyor musun", "göz {place} yönüne gidiyor", "{place} tarafındaki herkes evde kalsın",
    },
    shot = {
        "KLİPLENDİ", "O YILDIRIM", "efsane çekim", "neredeyse sana çarpıyordu", "bunu çerçeveletmek lazım", "tamam bu çılgıncaydı",
        "tekrar tekrar tekrar", "MÜKEMMEL ÇEKİM", "tam kadrajda", "işte para eden kare!!", "küçük resim bu olur", "bastırıp duvara as",
        "bunu nasıl yakaladın ya", "tam ortada", "sinematik", "bu haberlere çıkar", "bunu ben pencereden gördüm", "zamanlamayı nasıl tutturdun",
        "gecenin en iyi yıldırımı", "her yeri aydınlattı", "tertemiz düştü", "HELAL OLSUN", "yılın fotoğrafçısı", "duvar kağıdı malzemesi",
        "ağır çekim lütfen", "o zamanlama!!", "profesyonelsin", "HADİ BEEE", "flaş gözümü aldı", "chat bunu gördünüz mü",
        "direğe mi çarptı?", "her yere dallandı", "şanslısın kanka", "şans değil yetenek", "VAY", "VAAAAY",
        "bütün gökyüzü pembe oldu", "mor şimşek!!", "İŞTE o kare", "reis çekti",
    },
    dash = {
        "araç kamerası yayını, gidiyoruz", "gözün yolda olsun", "bu araç başka", "direksiyonu sıkı tut", "kızaklama geliyor", "bu araç tank gibi",
        "iki el direksiyonda", "araç kamerası açısı çok iyi", "sudan yavaş geç", "dallara dikkat", "silecekler mesaiye kaldı", "o su birikintisi göl çıktı",
        "biraz savruluyorsun", "kavşakta dikkat", "trafik ışıkları yanmıyor", "ışık yoksa yavaşla, sağdan gelene yol ver", "araç rüzgarda sallanıyor", "camlar buğulandı, klimayı aç",
        "farların hayat kurtarıyor", "güzel sürüyorsun", "pürüzsüz", "kovalamaca havası", "bu araç neler gördü kim bilir", "araca bir isim lazım",
        "adını Gürleyen koy", "adını Mavi Canavar koy", "adını Fadime koy xd", "araç ASMR", "yağmurla motor sesi ayrı güzel", "selde durma",
        "devam et!", "benzin ne durumda?", "aynalara bak", "ileride kopmuş kablo mu var?", "ağacın etrafından dolaş", "yolda bir tek sen varsın",
        "birazdan polis çevirir seni xd", "herkes tahliye oldu, sen İÇERİ sürdün", "araç kamerasından bakınca korku filmi", "rüzgar aracı itiyor", "direksiyon çıldırıyordur", "o rüzgar bütün aracı kaydırdı",
        "lastikler dayanıyor", "drift atıyorsun!!", "merkeze doğru sür", "sonraki soldan", "navigasyon düz git diyor", "köprüden uzak dur",
        "{place} yönüne sür", "daha {dist} var, bas gaza", "sıradaki durak: {place}", "{user} bu araç canavar", "{viewers} kişi ön koltukta seninle", "{place} tarafındaki yollar su altında gibi",
    },
    foot = {
        "YAYA mısın??", "araca geri dön", "yürüyerek gitmek çılgınlık", "dışarı çıktığın için saygı", "telefonu sıkı tut", "adımına dikkat et",
        "rüzgar seni devirecek", "sudaki ayak seslerin xd", "kesin sırılsıklamsın", "rüzgara doğru eğil", "elektrik tellerine dikkat", "ağaçların altında durma",
        "araca yakın kal", "saklanacak bir duvar bul", "içine mi yürüyorsun??", "kamera rüzgardan titriyor", "saf cesaret", "gelmiş geçmiş en cesur kovalayıcı",
        "kasırgada yürüyüş yapmak delilik", "bu ne azim", "kıyafetlerin deli gibi dalgalanıyor", "korkuluğa tutun", "bir şey uçarsa eğil", "gözün açık olsun!",
        "bir dahakine kask tak", "yağmur acıtıyordur", "ayakkabıların su dolmuştur", "ellerin buz gibidir", "aksiyona çok yakın", "yürümeye değdi, şu çekime bak",
        "kaldırımda kal", "su basmış sokakta yürümek riskli", "dikkat, rögar kapakları açık", "o suya basma", "rüzgar tabelaları deviriyor", "fırtınanın yanında minicik kalıyorsun",
        "yürüyüş kamerası çok sürükleyici", "{dist} yürüyerek mi?? abi", "{user} araçtan indi!!",
    },
    debris = {
        "ENKAZ", "çöp kutusu uçtu", "o sandalye miydi??", "bir TRAFİK KONİSİ uçtu", "her yerde karton", "çöp poşetleri uçuyor",
        "bir şey duvara çarptı", "dikkat!!", "eğil!!!", "soğutucu çanta yanından geçti", "o kova ahahah", "karton hortumu",
        "her şey havada", "sokak rüzgar tüneli olmuş", "tabela dönüyor", "uçan sandalyelere dikkat", "Bahçe Sandalyesi Hava Yolları", "birinin terası gökyüzünde",
        "koca bir çöp kutusu yuvarlandı", "kafana çok yakındı", "başını eğ", "her yerde bir şey uçuyor", "enkaz alanı!!", "o koninin acelesi var xd",
        "çöpler tatile gidiyor", "sandalye yağıyor", "soğutucu Keys tarafına gidiyor", "ay", "sola büyük bir şey uçtu", "dikkat, arkanda!",
        "hava hurda dolu", "bu tehlikeli", "siperde kal", "şişme havuz uçuyor ASDFGHJ",
    },
    join = {
        "yeni geldim, ne kaçırdım", "bu kim", "selam chat", "yeni katıldım", "bu gerçek mi?", "akışta gördüm",
        "kliplerden geldim", "arkadaşım attı", "dur bu canlı mı??", "ilk defa buradayım", "koltuktan selamlar", "herkese selam",
        "neler oluyor", "bu kasırga mı?", "naber millet", "yeniyim", "yayın ne zamandır açık", "vay",
        "algoritma beni buraya getirdi", "kovalayıcı kim", "işten selamlar", "geldim", "şimşekler için buradayım", "biri göz duvarındaymış dediler",
        "yetiştim!", "partiye geç kaldım", "fırtınanın adı ne", "takip ettim", "alo alo", "{place} bölgesinden selamlar",
        "{user} beni buraya yolladı", "{viewers} izleyici mi?? vay", "{user} selam!", "{place} tarafından izliyorum, burası sakin", "yeni uyandım, bunu görüyorum", "haberlerdeki fırtına bu mu?",
        "haa BU yayın", "yeni bir kovalama için yine buradayım", "ev arkadaşım da izliyor", "büyük ekranda açtık", "iyi akşamlar chat", "moladan selamlar",
    },
    tip = {
        "benzin parası", "kendine dikkat et", "o yıldırım için", "efsane", "", "",
        "", "", "", "araca yeni lastik", "devam et", "su iç",
        "harika yayın", "lens temizleyici için", "çay parası", "{place} bölgesinden", "dikkatli ol", "yeni silecekler için",
        "hak ettin", "yayın için teşekkürler", "GG", "saygılar", "atıştırmalık parası", "daha çok şimşek lütfen",
        "göz duvarı fonu", "araç tamiri için", "sonraki sıcak duş için", "havlu parası", "kuru çorap fonu", "{user} at dedi",
        "delisin, al bunu", "küçük bağış, büyük saygı", "gece vardiyasından",
    },
    ending = {
        "diniyor", "fırtına zayıflıyor", "yağmur kesiliyor", "inanılmazdı", "GG fırtına", "ne yolculuktu ama",
        "bundan sonra uyumam lazım", "en iyi yayın", "gökyüzü açılıyor", "son rüzgarlar", "bitti mi?", "rüzgar epey azaldı",
        "bulutlar dağılıyor, bakın", "dışarıda çok hasar var", "umarım herkes iyidir", "eve dikkatli dönün", "sıradaki fırtına ne zaman", "sonraki fırtınada aynı saatte?",
        "güneş geri geliyor", "gökkuşağı geliyor mu?", "temizlik zamanı", "öne çıkanları paylaş", "Weazel artık ödesin", "izlerken bile yoruldum",
        "bizi de götürdüğün için teşekkürler", "başardık chat", "10/10 kovalama", "tekrar yayınını bekliyorum", "uyanık kalmaya değdi", "bu kadardı",
        "kulaklarım hâlâ çınlıyor", "bir sonraki fırtınada görüşürüz", "umarım {place} tarafında herkes iyidir",
    },
}

Chat.places = {
        "Vice City", "Leonida Keys", "Grassrivers", "Port Gellhorn", "Ambrosia", "Mount Kalaga",
        "Vice Beach", "Little Cuba", "Southside", "Midtown", "Downtown", "South Beach",
        "havalimanı", "set yolu", "bataklık yolu", "rıhtım", "marina", "sahil yolu",
        "Keys köprüsü", "karavan parkı", "otoyol", "Glades", "iskele", "plaj",
        "tekne rampası", "kanal", "çarşı", "otoyol moteli", "benzinlik", "eski deniz feneri",
        "mangrovlar", "narenciye bahçeleri", "balıkçı kampı",
}

Chat.names = {
        "fırtına_avcısı34", "şimşek_selin", "gökgürültüsü_gökhan", "yağmur_yağız", "dolu_dilara", "kasırga_kaan",
        "rüzgar_gülü", "bulut_burak", "sağanak_sinan", "çisenti_çağla", "radar_rıza", "meteoroloji_meltem",
        "hava_durumu_hakan", "barometre_bora", "poyraz_44", "lodos_levent", "karayel_kerem", "imbat_ilayda",
        "çay_demleyen", "çekirdek_çitleyen", "battaniye_berk", "gece_vardiyası_gül", "simit_sever", "kumpir_kemal",
        "lahmacun_lale", "ayran_aslı", "kanka_kaan", "reis_rıdvan", "hocam_hande", "efsane_emre",
        "aga_alper", "olm_oğuz", "sessiz_izleyici", "lurker_lara", "vicecity_volkan", "palmiye_pınar",
        "timsah_tolga", "flamingo_feride", "bataklık_baran", "deniz_feneri_deniz", "benzinlik_burcu", "araç_kamerası",
        "silecek_sevgi", "yağmurluk_yasemin", "martı_mert", "sahil_sena", "boğaz_rüzgarı", "kar_tanesi_kübra",
        "gök_mavisi", "ıslak_ismail", "sırılsıklam_sude", "üşüyen_ümit", "babaanne_radar", "dede_meteorolog",
        "yatak_altı_kedi", "dalga_dilek", "fırtına_fatih", "kuzey_rüzgarı", "kıyı_kızı", "yıldırım_yusuf",
        "gece_kuşu_gizem", "tsunami_tuna",
}

Chat.prefix = {
        "fırtına", "şimşek", "yıldırım", "yağmur", "dolu", "kasırga", "rüzgar", "bulut", "sağanak", "poyraz",
        "lodos", "radar", "hava", "palmiye", "bataklık", "timsah", "flamingo", "vice", "leonida", "keys",
        "neon", "gece", "çay", "simit", "kumsal", "deniz", "martı", "dalga", "turbo", "mega",
        "minik", "koca", "dede", "nine", "amca", "teyze", "ıslak", "deli",
}

Chat.suffix = {
        "avcısı", "fan", "kanka", "reis", "hoca", "aga", "abi", "abla", "usta", "kral",
        "kraliçe", "izleyici", "takipçi", "şoför", "pilot", "kaptan", "sever", "tayfa", "ekip", "_live",
        "_tv", "_tr", "_og", "_wx", "_irl", "_jr",
}

Chat.nums = {
        "", "", "", "", "34", "06", "35", "16", "01", "07",
        "99", "22", "23", "24", "1", "2", "3", "7", "42", "77",
        "101", "404", "2k", "x2", "_tr",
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
