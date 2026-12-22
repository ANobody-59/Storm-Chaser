--!strict
-- storm_chat_tornado_pt_br.luau: Brazilian Portuguese Snapmatic LIVE chat content
-- for TORNADO storms in the Storm Chaser mod. Mirrors storm_chat_tornado.luau
-- (pools, places, names, prefix, suffix, nums, fill, name, experimental_notice),
-- so storm_chaser.luau can swap it in when storm_type.tornado is true. All text
-- is original, written natively in Portuguese.
-- Placeholders filled by fill(): {dist} {viewers} {place} {user}. ({zone} is not
-- used here: the main script's zone phrases are English hurricane words.)
-- Pool mapping (by zone pay rate, same as the hurricane set):
--   calm = storm edge / waiting, rain = rain curtain / wall cloud,
--   core = inflow / touchdown, eye = in the funnel, plus shot, dash, foot,
--   debris, join, tip (notes after a tip, "" = no note), ending.
-- experimental_notice: a few lines chat can say now and then while the tornado
-- visuals are marked [EXPERIMENTAL].
-- places keeps the Leonida proper nouns; generic spots are in Portuguese with
-- their article, so lines only use {place} as a subject, a greeting or before a
-- colon (never right after em/de/por/a, which would need a contraction).

local Chat = {}

Chat.pools = {
    calm = {
        "já tem alerta de tornado?", "o céu tá com aquele tom verde", "aquilo é uma nuvem parede se formando??",
        "fica de olho na base dessa célula", "rotação no radar, lado oeste", "eco de gancho no app do radar",
        "as torres tão subindo muito rápido", "essa corrente ascendente tá EXPLODINDO", "olha as estrias na nuvem",
        "vibe de nave-mãe", "o vento de entrada tá forte demais", "é só scud, calma galera",
        "scud ou funil?? dá zoom", "a base tá baixando!", "o chat vendo tornado em toda nuvem de novo kkkk",
        "acabou de sair alerta pra minha região", "calmaria total, isso não é bom", "os passarinhos pararam de cantar",
        "não entra no núcleo de granizo pfv", "vai descer ou não?", "desce desce desce pfv", "caçar tempestade é 90% esperar",
        "{place} com sirene tocando agora", "{place} sob alerta agora", "{dist} ainda e já parece malvado",
        "{user} tá vendo essa base?", "{viewers} esperando tocar o chão",
    },
    rain = {
        "tá ficando envolto em chuva", "não dá mais pra ver a base", "a cortina de chuva tá contornando",
        "você tá no núcleo de granizo, sai daí", "GRANIZO", "granizo do tamanho de bolinha de ping pong",
        "esse granizo parece cascalho", "o para-brisa vai trincar", "envolto em chuva = não dá pra ver = perigo",
        "cadê o funil??", "perdemos o visual, reposiciona", "o RFD tá pegando pesado",
        "aquilo é um funil atrás da chuva?", "o raio iluminou ele!", "não entra na jaula do urso",
        "você tá na jaula do urso, mano", "tá sugando a chuva pra dentro", "a base da nuvem tá encostando nas árvores",
        "abriu uma fenda limpa", "fenda limpa = vai descer", "{place} levando granizo pesado",
        "{dist} e ainda não dá pra ver", "{user} tá envolto né?", "{place} tá na rota pelo radar",
    },
    core = {
        "ROTAÇÃO", "isso tá girando FORTE", "tá girando bem em cima de você", "o funil tá descendo!!",
        "FUNIL", "já tá na metade", "tocou o chão??", "redemoinho de poeira embaixo!", "TOCOU O CHÃO",
        "tá no chão!!", "TORNADO TORNADO TORNADO", "é tipo corda", "virou um cone", "tá alargando",
        "isso é uma CUNHA", "tornado satélite na esquerda!", "são dois??", "multivórtice??",
        "o vento tá te puxando pra ele", "você tá PERTO DEMAIS", "volta volta volta",
        "esse rugido parece trem de carga", "clarões de energia! tá acertando coisa", "isso é EF3 no mínimo",
        "nuvem de destroços na base", "{dist} do funil!!", "{place} procura abrigo JÁ",
        "{viewers} vendo um tornado ao vivo", "{place} tá na mira dele", "{user} eu falei que ia descer",
    },
    eye = {
        "ENTRA NO CARRO", "CORRE", "VAIVAIVAIVAI", "TÁ BEM AÍ", "VOCÊ TÁ DENTRO",
        "mano você tá DENTRO do tornado", "a câmera tá girando", "não sei mais o que é em cima", "ele tá voando??",
        "TE LEVANTOU", "o caçador saiu voando KKKKKK", "O FUNIL TE ENGOLIU", "você tá dentro da nuvem de destroços",
        "tá um breu aí dentro", "só dá pra ouvir o rugido", "minha caixa de som não aguenta",
        "os carros tão sendo arremessados", "aquele carro capotou", "DEITA NUMA VALETA", "você tá bem??",
        "fala alguma coisa pfv", "não não não não", "tô tapando os olhos", "não consigo assistir... mas tô assistindo",
        "isso vai pra um documentário", "comportamento totalmente insano", "chat, para de spammar, ele precisa de ajuda",
        "a lente virou só lama", "{dist}!!! {dist}!!!", "{viewers} vendo alguém ser levado por um tornado",
        "{user} ELE TÁ DENTRO", "{place} tá levando a pior agora", "{dist} do centro, SAI DAÍ",
    },
    shot = {
        "A FOTO DO MILHÃO", "a foto do ano", "o raio bem do lado do funil!!", "o raio iluminou o funil inteiro",
        "FOTO DE PÔSTER", "CLIPADO", "combo raio + tornado", "funil na contraluz, nossa", "isso é capa de revista",
        "arte.", "cinema.", "como você pegou isso?", "papel de parede garantido", "{viewers} viram ao vivo",
        "{user} clipou?",
    },
    dash = {
        "pé na tábua", "VAI PRO LESTE VAI PRO LESTE", "não dirige na direção dele", "a estrada tá livre?",
        "o vento tá empurrando o carro", "granizo no para-brisa", "fio caído na frente!",
        "árvore atravessada, dá meia volta", "não deixa te encurralar", "estrada de terra = lama = atolado",
        "motor SEMPRE ligado", "tá cruzando na sua frente!!", "FREIA FREIA",
        "comboio de caçadores atrás de você kkk", "{dist} e chegando perto, acelera", "{place} é a saída, vai por lá",
        "{place} tá com as estradas bloqueadas",
    },
    foot = {
        "por que você SAIU do carro?", "volta pro carro", "a pé com um tornado??", "o vento vai te derrubar",
        "sua jaqueta batendo igual doida", "o vento de entrada tá te puxando", "procura uma valeta, não uma árvore",
        "fica longe dos postes", "você parece minúsculo do lado disso", "corajoso ou doido? os dois",
        "você tá andando NA DIREÇÃO dele??", "a grama tá deitada no chão", "o vento gritando no seu microfone",
        "corre pro carro AGORA", "{dist} e A PÉ??", "{user} ele largou o carro",
        "{viewers} vendo alguém andar em direção a um tornado",
    },
    debris = {
        "DESTROÇOS NO AR", "voou uma CAMINHONETE", "aquilo é um carro no ar??", "um telhado no ar",
        "pedaço de cerca pra todo lado", "chapa de metal voando", "um trampolim passou voando kkkk",
        "contador de trampolim: 1", "passou uma caixa de correio", "aquilo é um galpão", "cadeira de jardim em órbita",
        "pedaço de casa no céu", "uma vaca?? não, é uma lona", "ABAIXA ABAIXA", "tá chovendo destroço",
        "os postes partiram", "{dist} e tem destroço te acertando", "{user} viu aquele carro?",
    },
    join = {
        "pera, tem um TORNADO?", "acabei de chegar, já tocou o chão?", "cliquei na hora que vi TORNADO",
        "isso é ao vivo ou replay?", "perdi a hora que tocou o chão?", "primeira vez aqui, caraca",
        "eles tão perto quanto?", "quem é esse caçador?", "cheguei bem na hora", "live de tornado? falou tudo",
        "novo aqui, por que o chat tá gritando?", "{place} na área, sem sirene por enquanto", "{user} me mandou",
        "{viewers} assistindo?? caramba", "vendo do porão kkkk",
    },
    tip = {
        "", "", "", "", "", "pro para-brisa", "pros estragos do granizo", "pelo toque no chão",
        "se cuida pfv", "vaquinha do capacete", "pro celular novo que você vai precisar", "de um nerd de tornado",
        "{place} agradece", "{user} me obrigou kkk", "taxa do tornado", "vaquinha da terapia depois dessa",
    },
    ending = {
        "tá virando corda", "olha ele se desfazendo", "tá saindo do chão", "o funil tá subindo", "dissipou",
        "cancelaram o alerta", "finalmente pararam as sirenes", "GG tornado", "sobreviveu kkkk",
        "dou EF3 daqui do sofá", "{place}, espero que tá todo mundo bem", "olhem os vizinhos de vocês",
        "preciso deitar", "pôr do sol atrás da tempestade, que lindo", "até a próxima supercélula",
    },
}

Chat.experimental_notice = {
        "a qualidade tá batata mas esse funil hein", "o funil tá meio low-poly kkkk, mas dá medo igual",
        "meu wifi renderizando esse tornado em 240p", "tornado versão beta hoje kkkk",
        "parece build antiga de tornado kkk",
}

Chat.places = {
        "Vice City", "Leonida Keys", "Grassrivers", "Port Gellhorn", "Ambrosia", "Mount Kalaga", "Little Cuba",
        "Southside", "Midtown", "Downtown", "o aeroporto", "a ponte da Causeway", "a estrada do pântano", "o parque de trailers",
        "a rodovia", "os Glades", "o centrinho comercial", "o motel da rodovia", "o posto de gasolina", "o manguezal",
        "as fazendas de laranja", "o acampamento de pesca",
}

Chat.names = {
        "funil_fernanda", "rotacao_rodrigo", "eco_de_gancho", "supercelula_sam", "nuvem_parede_wes", "jaula_do_urso",
        "granizo_gil", "sirene_sara", "porao_seguro", "abrigo_rafa", "spotter_sergio", "radioamador_hugo",
        "comboio_cacador", "parabrisa_trincado", "trampolim_voador", "vaca_voadora_fan", "poeira_paula", "vortice_vitor",
        "multivortice_mia", "satelite_tor", "ef5_eduardo", "tocou_o_chao", "corrente_ascendente", "fenda_limpa",
        "corda_e_tchau", "pantano_paulo", "jacare_na_valeta", "vicecity_local", "doppler_duda", "raio_do_rafa",
        "trovao_tiago", "mae_preocupada", "lurker_quieto", "edredom_feliz", "pipoca_pam", "insone_igor",
        "nerd_do_radar", "fazenda_de_laranja", "trailer_tina", "valeta_vini", "alerta_alex", "tornado_tchola",
}

Chat.prefix = {
        "funil", "corda", "tornado", "furacao", "vortice", "gancho", "rotacao", "rfd", "supercelula", "meso",
        "granizo", "sirene", "destroco", "radar", "doppler", "tempestade", "trovao", "jacare", "pantano", "vice",
        "leonida", "laranja", "porao", "abrigo", "spotter", "poeira", "redemoinho", "ciclone", "rajada", "nuvem",
        "ef5", "ef4", "lil", "super", "mega", "ze", "tio", "tia",
}

Chat.suffix = {
        "cacador", "cacadora", "spotter", "_fan", "nerd", "doido", "doida", "king", "queen", "_br",
        "bro", "mano", "crew", "gang", "boss", "pro", "_live", "_tv", "_irl", "_og",
        "_jr", "_vc", "_kkk", "_x2", "_99",
}

Chat.nums = {
        "", "", "", "", "99", "88", "07", "22", "24", "2k", "x2", "1", "3", "5", "7", "10", "13", "42",
        "77", "101", "404",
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
