--!strict
-- storm_chat_pt_br.luau: Brazilian Portuguese chat content for the Storm Chaser
-- mod's Snapmatic LIVE stream (hurricanes). Mirrors storm_chat.luau: same module
-- shape (pools, places, names, prefix, suffix, nums, fill, name), so
-- storm_chaser.luau can require either file interchangeably. All text is original,
-- written natively in Portuguese (not a line-by-line translation).
-- Placeholders that fill() replaces:
--   {dist}    distance to the storm centre, e.g. "96 m"
--   {viewers} viewer count text, e.g. "48.3K"
--   {place}   a Leonida location (from places)
--   {user}    another chatter's name
-- ({zone} is not used here: the main script's zone phrases are in English.)
-- Pools: calm, rain, core, eye, shot, dash, foot, debris, join, tip, ending.
-- tip holds notes added after a tip ("" = no note).
-- places keeps the Leonida proper nouns as they are; generic spots are in
-- Portuguese with their article. Portuguese contracts articles with em/de/por/a
-- (no, do, pelo, ao), so lines only use {place} as a subject, a greeting or
-- before a colon, never right after a preposition.

local Chat = {}

Chat.pools = {
    calm = {
        "cadê a tempestade?", "o céu tá estranho hein", "primeiro", "primeirooo kkkk", "acelera esse carro aí", "olha essa parede de nuvem",
        "o radar diz que tá perto", "isso é ao vivo?", "bora bora bora", "por enquanto só um chuvisco", "o céu tá cor de hematoma", "céu verde = problema",
        "o loop do radar tá feio demais", "aqui a pressão tá caindo rápido", "isso aí é a banda externa?", "as nuvens tão andando rápido demais", "a calmaria antes da tempestade", "vai precisar de mais gasolina",
        "bebam água antes do caos", "até os passarinhos já vazaram", "tá quieto demais, não gosto disso", "geral no mercado comprando água kkkk", "quem mais recebeu o alerta no celular?", "as gaivotas tão indo pro interior, mau sinal",
        "o ar tá pesado", "o vento tá começando a apertar", "mostra o horizonte aí", "vira pra esquerda, vi um clarão", "que nuvem prateleira linda", "no radar ela tá gigante",
        "é de qual categoria?", "tá indo direto pra costa?", "vai caçar ela a noite toda?", "tá longe ainda?", "trouxe pipoca", "os coqueiros já tão balançando",
        "trânsito vazio, geral ficou em casa", "espero que seus pneus estejam bons", "dizem que vai tocar terra logo", "essa luz laranja tá sinistra", "nerds do radar, uni-vos", "modo caçador ativado",
        "esperei o dia todo por isso", "já tô nervoso e nem chegou", "meu cachorro tá escondido debaixo da cama", "preguei tábua na janela hoje cedo", "a praia tá vazia", "o mar tá bravo daqui",
        "amo live de caçador de tempestade", "tem bateria reserva aí?", "a qualidade da live tá top", "dá pra ouvir trovão longe no seu áudio", "essas nuvens parecem que tão fervendo", "as nuvens tão girando ou é impressão minha?",
        "a fila do posto tá absurda", "tô vendo do trampo, não conta pro meu chefe kkkk", "me acorda quando ficar insano", "esperar é a pior parte", "o céu tá ficando roxo", "já tá com cheiro de chuva",
        "a luz piscou aqui agora", "VAI COMEÇAR", "oxe, que céu é esse", "slk que nuvem", "vish, tá escurecendo", "tô com um pressentimento ruim",
        "a tempestade tá a {dist}?? acelera", "alô {place}! aqui ainda nada", "{user} tá vendo isso também?", "{viewers} esperando o caos kkk", "{place} tá com um céu muito estranho agora", "{place} tá na rota dela pelo radar",
        "{dist} ainda e já tô suando frio", "salve {place}!", "{user} disse que ia ser tranquilo, olha esse céu", "{place} tá na mira, quanto tempo falta?", "{viewers} assistindo já, que loucura",
    },
    rain = {
        "a chuva tá caindo pesado", "limpador no máximo", "você tá ficando encharcado", "os coqueiros tão envergando", "chega mais perto", "as ruas já tão alagando",
        "minha casa tá pingando só de assistir", "que som gostoso de chuva", "já tá chovendo de lado", "mal dá pra ver a pista", "poça pra todo lado", "isso é MUITA água",
        "os bueiros não tão dando conta", "cuidado com aquaplanagem", "a lente tá toda molhada", "limpa a câmera pfv", "chuva relaxa né kkkk", "as bandas tão ficando mais grossas",
        "visibilidade zero", "liga o farol!", "aquele carro levantou uma onda", "começou a chover aqui em casa também", "queria tá aí... mentira, NÃO queria", "as rajadas tão ficando fortes",
        "lixeira rolando pela rua", "a água já tá no tornozelo", "os semáforos balançando kkkk", "a chuva engrossou", "agora sim parece tempestade", "escuta esse vento",
        "o para-brisa virou cachoeira", "não passa por aí não, tá fundo", "dá meia volta, não arrisca", "isso virou rio", "o som dessa live é outro nível", "segue pro núcleo",
        "banda atrás de banda", "tá escurecendo rápido", "o céu abriu", "a chuva vem em ondas", "os postes piscando", "um monte de galho caído",
        "ninguém na rua, só você", "você e uns dois caminhões kkk", "eu taria em casa de cobertor agora", "gota do tamanho de uva", "o vento muda toda hora", "essa chuva é pessoal",
        "segura firme a câmera", "câmera tremida faz parte da vibe", "continua gravando", "CAINDO O MUNDO", "parece lava-jato kkkk", "as gotas tão quicando no asfalto",
        "a capa de chuva já não serve pra nada", "{place} também tá debaixo d'água", "{dist} do núcleo e já tá feio assim", "{place} alagando agora", "{user} avisou, as bandas chegaram", "{viewers} vendo você se molhar kkkkk",
        "{place} já pegou chuva também", "se cuida aí! abraço, {place} na área", "{user} tá vendo essa água toda?", "faltam {dist}, bora", "{place} com chuva de lado agora",
    },
    core = {
        "RAIO", "esse trovão mano", "cê é doido kkkk", "esse é o conteúdo de verdade", "se cuida aí fora", "O VENTO",
        "acabou a luz aqui em casa", "clipa isso", "como a live ainda tá no ar?", "esse trovão fez meu fone vibrar", "OUTRO RAIO", "o céu tá todo iluminado",
        "quanto raio, meu Deus", "conta os segundos entre o clarão e o estrondo", "esse caiu pertinho", "agora você tá no meio do caos", "o vento tá uivando", "arrepiei",
        "é por isso que eu assisto", "QUE ISSO??", "pulei da cadeira kkkkk", "meu gato fugiu da caixa de som", "as árvores tão de lado", "as telhas tão voando",
        "isso foi um transformador?", "clarão verde = transformador", "um raio a cada 5 segundos", "trovão sem parar", "dá pra sentir a pressão daqui", "o núcleo não é brincadeira",
        "essas rajadas tão brutais", "segura em alguma coisa", "você é mais corajoso que eu", "isso é cinema", "o auge do conteúdo de tempestade", "tô todo arrepiado",
        "a chuva tá na horizontal", "tudo tremendo", "a placa de pare girando kkk", "caiu uma árvore inteira", "destroço pra todo lado", "deviam te pagar em dobro",
        "os jornais queriam esse ângulo", "melhor live de caçador que já vi", "ninguém tá tão perto quanto você", "raio aranha!!", "ok agora tá dando medo", "a van tá aguentando?",
        "não desliga o motor", "apagou o quarteirão inteiro", "senti esse estrondo no peito", "minhas janelas tremendo e eu tô longe pra caramba", "parece zona de guerra", "o barulho é surreal",
        "aumenta o volume, chat", "ABAIXA o volume, chat kkkk", "meus ouvidos x_x", "o microfone tá estourando kkk", "foi raio triplo", "caiu raio na água",
        "o mar tá enlouquecido", "as ondas passando por cima do muro", "orem pelos coqueiros", "os coqueiros dobrando no meio", "uma placa passou voando", "o vento tá te empurrando",
        "firma o pé", "geral prendendo a respiração", "fica abaixado", "isso vai viralizar", "compartilha a live, galera", "aqui em casa tremeu tudo com esse trovão",
        "{dist} do olho e já tá essa loucura", "{place} também tá com raio pra todo lado", "{viewers} vendo essa loucura", "{user} viu esses raios??", "{place} tá sem luz agora", "{place} é o próximo alvo do núcleo",
        "{user} eu te falei que ia ficar feio", "{dist} do olho, cê é maluco",
    },
    eye = {
        "VOCÊ TÁ NO OLHO", "sai daí agora", "isso é história", "minha mãe tá assistindo isso", "loucura absoluta", "NÃO ACREDITO",
        "O VENTOOO", "essa live vai rodar o mundo", "a Weazel vai pagar uma fortuna por isso", "A PAREDE DO OLHO", "você tá literalmente dentro", "não consigo nem respirar vendo isso",
        "isso é insano", "MEU DEUS", "estamos vendo história", "o caçador mais doido do mundo", "TUDO voando", "aquilo é um telhado?",
        "ninguém nunca transmitiu isso", "energia de categoria 5", "parece turbina de avião", "barulho de trem de carga", "procura abrigo JÁ", "sua van ainda tá aí?",
        "se esconde atrás de um muro", "a rua inteira tá se mexendo", "o ar é só água", "você tá levando uma surra do vento", "NÃO CAI", "a câmera tá tremendo demais",
        "print nesse momento", "nível lenda", "caçada pro hall da fama", "isso é surreal demais", "tô gritando kkkkkk", "tô tremendo, literalmente",
        "meu coração tá a mil", "as nuvens girando em volta de você", "dá pra ver a parede do olho girando", "essa rotação é irreal", "o vento deve tá passando de 250 km/h", "OLHA PRA CIMA",
        "dá pra ver o céu pelo olho??", "vira e olha aquilo", "seu cabelo tá maluco kkk", "respeito, mas por favor sai daí", "alguém liga pra família dele", "não consigo parar de olhar",
        "capa do jornal amanhã", "o jornal vai usar essas imagens", "como o celular ainda tá gravando?", "entra na van", "a van tá balançando", "fica longe das janelas",
        "vidro pra todo lado", "os telhados tão sendo arrancados", "ABAIXA!", "isso é filme", "nenhum filme chega perto", "meu ouvido tampou só de ver",
        "tudo de lado", "a chuva parece agulha", "não dá pra ver nem 10 metros", "tudo branco lá fora", "caos total", "segue firme, tamo junto",
        "a gente acredita em você", "É AGORA", "clipa clipa clipa", "sem palavras", "preciso de um minuto", "socorro kkkkk",
        "{viewers} te vendo na parede do olho", "{dist} do centro, irreal", "{place} vai sofrer com isso", "{user} tamo vendo história", "se cuida pfv, {place} tá torcendo por você", "{dist} do centro e ainda filmando??",
        "{viewers} vendo, isso vai viralizar", "{user} tá vendo isso?", "{place} é o próximo, o olho tá indo pra lá", "{place}: todo mundo pra dentro de casa!",
    },
    shot = {
        "CLIPADO", "ESSE RAIO", "que foto absurda", "quase te acertou", "emoldura essa", "ok isso foi brabo",
        "replay replay replay", "TOMADA PERFEITA", "enquadramento perfeito", "a foto do milhão!!", "essa é a thumbnail", "imprime e pendura na parede",
        "não acredito que você pegou isso", "bem no quadro", "cinematográfico", "isso vai passar no jornal", "eu vi esse da minha janela", "como você acertou o timing?",
        "melhor raio da noite", "iluminou tudo", "raio limpo", "QUE ISSO MLK", "fotógrafo do ano", "papel de parede garantido",
        "câmera lenta pfv", "o timing!!", "você é profissional", "BORAAAA", "o clarão me cegou", "chat, vocês viram isso?",
        "se ramificou pelo céu todo", "não é sorte, é talento", "UAAAU", "o céu ficou rosa", "raio roxo!!", "ESSA é a foto",
        "brabíssimo", "{viewers} viram ao vivo", "{user} clipou?",
    },
    dash = {
        "live de dashcam, bora", "olho na pista", "essa van é diferenciada", "segura firme o volante", "a van é um tanque", "as duas mãos no volante",
        "o ângulo da dashcam tá lindo", "devagar na água", "cuidado com os galhos", "limpador fazendo hora extra", "aquela poça era um lago", "você tá saindo de lado",
        "cuidado nesse cruzamento", "o semáforo apagou", "trata como cruzamento sem sinal", "a van balançando nas rajadas", "liga o desembaçador!", "seus faróis salvando vidas",
        "boa direção", "suave", "vibe de perseguição", "essa van já viu coisa", "a van precisa de um nome", "chama ela de Trovão",
        "chama de Azulão", "chama de Dona Cida", "chama de Jacaré", "ASMR de van", "o som do motor com a chuva", "não para no alagamento",
        "continua andando", "como tá a gasolina?", "olha o retrovisor", "aquilo é fio caído?", "desvia daquela árvore", "você é o único dirigindo",
        "a polícia vai te parar kkk", "todo mundo evacuou e você ENTROU", "POV da dashcam dá medo", "o vento tá empurrando a van", "essa rajada mexeu a van inteira", "os pneus tão segurando",
        "você tá derrapando", "vira à esquerda na próxima", "o GPS mandou seguir reto", "fica longe da ponte", "pé na tábua, faltam {dist}", "{place} é pra lá, vai",
        "{user} a van é uma fera", "{viewers} de copiloto", "{place} tá com as ruas alagadas",
    },
    foot = {
        "VOCÊ TÁ A PÉ??", "volta pra van", "a pé é loucura", "respeito por sair andando", "segura firme o celular", "olha onde pisa",
        "o vento vai te derrubar", "seus passos na água kkk", "com certeza tá encharcado", "inclina contra o vento", "cuidado com os fios", "não fica perto das árvores",
        "fica perto da van", "procura um muro pra se proteger", "você tá andando NA DIREÇÃO dela??", "coragem pura", "o caçador mais corajoso", "andar num furacão é coisa de doido",
        "isso que é compromisso", "sua roupa batendo igual bandeira kkkk", "segura no corrimão", "se algo voar, abaixa", "usa capacete da próxima", "essa chuva deve doer",
        "o tênis tá cheio d'água?", "suas mãos devem tá congelando", "pé no chão, literalmente", "valeu a pena ir a pé, olha essa imagem", "fica na calçada", "cuidado que os bueiros tão abertos",
        "não pisa nessa água", "você parece minúsculo perto dessa tempestade", "câmera andando é muito imersiva", "{dist} e A PÉ?? tá doido", "{user} ele desceu da van kkkk",
    },
    debris = {
        "DESTROÇOS", "aquela lixeira saiu voando", "aquilo era uma cadeira?", "voou um CONE", "caixa pra todo lado", "saco de lixo voando kkkk",
        "alguma coisa bateu na parede", "lá vem coisa!", "abaixa!!", "aquele isopor passou do seu lado", "o balde kkkkk", "tornado de papelão",
        "tudo no ar", "a rua virou túnel de vento", "aquela placa tá girando", "cuidado com as cadeiras voadoras", "companhia aérea cadeira de plástico", "a varanda de alguém tá no céu",
        "uma caçamba inteira passou rolando", "passou perto da sua cabeça", "abaixa a cabeça", "coisa voando pra todo lado", "esse cone tem compromisso kkk", "o lixo tá saindo de férias",
        "tá chovendo cadeira", "o isopor tá indo pras Keys", "algo grande voou pra esquerda", "cuidado atrás de você", "o ar tá cheio de tralha", "fica protegido",
        "um pneu passou rolando", "{user} viu aquela telha?",
    },
    join = {
        "acabei de chegar, o que eu perdi?", "quem é esse?", "oi chat", "acabei de entrar", "isso é real?", "achei no feed",
        "vim pelos clipes", "um amigo me mandou o link", "pera, isso é ao vivo??", "primeira vez aqui", "salve do sofá", "boa noite, galera",
        "o que tá rolando?", "isso é um furacão?", "novo por aqui", "a live tá rolando faz quanto tempo?", "o algoritmo me trouxe", "quem é o caçador?",
        "salve do trampo", "vim pelos raios", "disseram que tem alguém no olho do furacão", "cheguei!", "cheguei atrasado na festa", "qual o nome da tempestade?",
        "segui o canal", "{place} na área!", "salve galera, {place} presente", "{user} me mandou aqui", "{viewers} assistindo?? caraca", "{user} salve!",
        "acordei e me deparo com isso", "é a tempestade do jornal?", "voltei pra mais uma caçada", "vendo na TV grande", "cheguei tarde?", "pai tá on",
    },
    tip = {
        "pra gasolina", "se cuida", "por esse raio", "lenda", "", "",
        "", "", "", "pneu novo pra van", "continua assim", "bebe água",
        "livezona", "pro limpador da lente", "pro cafezinho", "{place} manda um abraço", "cuidado pfv", "limpador novo",
        "você mereceu", "valeu pela live", "hall da fama", "pela foto do milhão", "dirige com cuidado", "respeito",
        "GG", "de um colega caçador", "pros salgadinhos", "mais raio pfv", "vaquinha da parede do olho", "compra um capacete",
        "pro conserto da van", "{user} mandou eu doar", "cê é doido kkk", "vaquinha da meia seca", "pro banho quente depois", "pra próxima tempestade",
        "do pessoal do turno da noite",
    },
    ending = {
        "tá acalmando", "a tempestade tá enfraquecendo", "a chuva tá diminuindo", "isso foi incrível", "GG tempestade", "que viagem",
        "preciso de um cochilo depois dessa", "melhor live", "o céu tá abrindo", "as últimas rajadas", "acabou?", "olha as nuvens se abrindo",
        "quanto estrago lá fora", "espero que todo mundo esteja bem", "volta pra casa com cuidado", "quando é a próxima tempestade?", "mesmo horário na próxima?", "sobreviveu kkkk",
        "o sol tá voltando", "arco-íris vindo?", "hora da faxina", "posta os melhores momentos", "a Weazel que pague bem", "obrigado pela live",
        "conseguimos, chat", "nota 10", "ansioso pelo VOD", "valeu a pena ficar acordado", "até a próxima tempestade",
    },
}

Chat.places = {
        "Vice City", "Leonida Keys", "Grassrivers", "Port Gellhorn", "Ambrosia", "Mount Kalaga",
        "Vice Beach", "Little Cuba", "Southside", "Midtown", "Downtown", "South Beach",
        "o aeroporto", "a ponte da Causeway", "a estrada do pântano", "as docas", "a marina", "o calçadão",
        "a ponte das Keys", "o parque de trailers", "a rodovia", "os Glades", "o píer", "a praia",
        "a rampa de barcos", "o canal", "o centrinho comercial", "o motel da rodovia", "o posto de gasolina", "o farol velho",
        "o manguezal", "as fazendas de laranja", "o acampamento de pesca",
}

Chat.names = {
        "tempestade_tati", "raio_do_rafa", "trovao_tiago", "cacador_de_nuvem", "chuvisco_ju", "ventania_vini",
        "jacare_na_piscina", "jacarezinho", "pantano_paulo", "coqueiro_doido", "flamingo_fefe", "pelicano_pedrinho",
        "peixe_boi_bia", "garca_gabi", "isobara_isa", "barometro_beto", "doppler_duda", "nimbus_nanda",
        "cumulus_caio", "bigorna_bruno", "olho_do_furacao", "parede_do_olho", "pressao_baixa", "cone_do_caos",
        "modelo_espaguete", "rajada_renan", "aguaceiro_ana", "poca_da_lu", "chinelo_na_agua", "pipoca_pam",
        "edredom_feliz", "insone_igor", "plantao_noturno", "caminhoneiro_ze", "taxista_toninho", "vovo_cleide",
        "tio_do_churrasco", "estudante_cansada", "tcc_atrasado", "gamer_gabs", "lag_do_leo", "noob_da_nuvem",
        "pro_player_pedro", "mae_preocupada", "pai_coruja", "lurker_quieto", "so_assistindo", "mod_talvez",
        "capslock_carlinhos", "erro_de_digitacao", "cafezinho_cris", "pao_de_queijo_pq", "acai_da_ana", "coxinha_lover",
        "brigadeiro_bia", "manga_madura", "iguana_iggy", "ima_de_mosquito", "sem_ar_condicionado", "ventilador_no_tres",
        "kkkk_master", "vish_maria", "oxe_oliveira", "bora_bill", "tmj_tamires", "salve_samuel",
}

Chat.prefix = {
        "vice", "jacare", "leonida", "keys", "pantano", "tempestade", "coqueiro", "neon", "furacao", "mare",
        "onda", "mangue", "trovao", "raio", "chuva", "nuvem", "vento", "rajada", "ciclone", "radar",
        "doppler", "pelicano", "flamingo", "peixeboi", "garca", "coco", "manga", "acai", "umido", "brisa",
        "chuvisco", "temporal", "praia", "pier", "recife", "coral", "surf", "lancha", "caminhao", "diesel",
        "clima", "previsao", "barometro", "bigorna", "olho", "banda", "ze", "tio", "tia", "vovo",
        "mano", "mina", "lil", "mega", "super", "pai", "mae",
}

Chat.suffix = {
        "cacador", "cacadora", "_fan", "_br", "doido", "doida", "king", "queen", "lover", "_tv",
        "_live", "_irl", "_oficial", "_real", "_og", "_jr", "_kkk", "vibes", "gamer", "player",
        "viewer", "nerd", "pro", "boss", "kid", "bro", "mano", "crew", "gang", "team",
        "_vc", "_fl", "rider", "surfista", "pescador", "motorista", "_tmj", "_zika", "_brabo", "_ofc",
}

Chat.nums = {
        "", "", "", "", "99", "88", "07", "22", "23", "24",
        "2k", "x2", "123", "1", "2", "3", "5", "7", "10", "13",
        "21", "42", "77", "100", "101", "404", "777",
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
