--!strict
-- storm_chat_tornado_es.luau: Spanish (neutral Latin American) Snapmatic LIVE chat
-- content for TORNADO storms in the Storm Chaser mod. Mirrors
-- storm_chat_tornado.luau (pools, places, names, prefix, suffix, nums, fill, name,
-- experimental_notice), so storm_chaser.luau can swap it in when
-- storm_type.tornado is true. All text is original, written natively in Spanish.
-- Placeholders filled by fill(): {dist} {viewers} {place} {user}. ({zone} is not
-- used here: the main script's zone phrases are English hurricane words.)
-- Pool mapping (by zone pay rate, same as the hurricane set):
--   calm = storm edge / waiting, rain = rain curtain / wall cloud,
--   core = inflow / touchdown, eye = in the funnel, plus shot, dash, foot,
--   debris, join, tip (notes after a tip, "" = no note), ending.
-- experimental_notice: a few lines chat can say now and then while the tornado
-- visuals are marked [EXPERIMENTAL].
-- places keeps the Leonida proper nouns; generic spots are in Spanish with their
-- article, and lines only use {place} after desde/en/por/hacia or as a subject.

local Chat = {}

Chat.pools = {
    calm = {
        "¿ya hay alerta de tornado?", "el cielo tiene ese tono verde", "¿¿eso es una nube pared formándose??",
        "vigila la base de esa celda", "hay rotación en el radar, lado oeste", "eco de gancho en la app del radar",
        "esas torres están creciendo rapidísimo", "esa corriente ascendente está EXPLOTANDO", "mira las estrías de la nube",
        "vibes de nave nodriza", "el viento de entrada está fuertísimo", "es puro scud, tranquilos",
        "¿scud o embudo?? haz zoom", "¡la base está bajando!", "el chat ve tornados en cada nube otra vez jaja",
        "acaban de emitir alerta en mi zona", "todo quieto, eso no es buena señal", "los pájaros dejaron de cantar",
        "no te metas al núcleo de granizo porfa", "¿va a bajar o no?", "baja baja baja porfa", "cazar tormentas es 90% esperar",
        "sonaron las sirenas en {place}", "{place} bajo alerta ahorita", "¿qué tan lejos está {place}?",
        "a {dist} y ya se ve malvada", "{user} ¿ves esa base?", "{viewers} esperando que toque tierra",
    },
    rain = {
        "se está envolviendo en lluvia", "ya no se ve la base", "la cortina de lluvia está dando la vuelta",
        "estás en el núcleo de granizo, sal de ahí", "GRANIZO", "granizo tamaño pelota de ping pong",
        "ese granizo sonó como grava", "se va a estrellar el parabrisas", "envuelto en lluvia = no se ve = peligro",
        "¿¿a dónde se fue el embudo??", "perdimos el visual, reubícate", "el RFD está pegando durísimo",
        "¿eso es un embudo detrás de la lluvia?", "¡el relámpago lo iluminó!", "no te metas en la jaula del oso",
        "estás en la jaula del oso, compa", "se está tragando la lluvia", "la base de la nube toca los árboles",
        "se abrió un hueco despejado", "hueco despejado = está por bajar", "en {place} está granizando fuerte",
        "a {dist} y todavía no se ve", "{user} está envuelto ¿verdad?", "el radar lo manda hacia {place}",
    },
    core = {
        "ROTACIÓN", "eso está girando DURO", "está girando justo encima de ti", "¡el embudo está bajando!",
        "EMBUDO", "ya va a la mitad", "¿¿ya tocó el suelo??", "¡remolino de polvo abajo!", "TOCÓ TIERRA",
        "¡¡está en el suelo!!", "TORNADO TORNADO TORNADO", "es tipo cuerda", "ahora es un cono", "se está ensanchando",
        "eso es una CUÑA", "¡tornado satélite a la izquierda!", "¿¿son dos??", "¿¿multivórtice??",
        "el viento te está jalando hacia él", "estás DEMASIADO cerca", "atrás atrás atrás",
        "ese rugido suena como tren de carga", "¡destellos de luz! le está pegando a cosas", "eso es EF3 mínimo",
        "nube de escombros en la base", "¡a {dist} del embudo!", "{place} busquen refugio YA",
        "{viewers} viendo un tornado en vivo", "va directo hacia {place}", "{user} te dije que iba a bajar",
    },
    eye = {
        "SÚBETE AL CARRO", "CORRE", "VAMOSVAMOSVAMOS", "ESTÁ AHÍ MISMO", "ESTÁS ADENTRO",
        "bro estás DENTRO del tornado", "la cámara está dando vueltas", "ya no sé dónde es arriba", "¿¿está volando??",
        "TE LEVANTÓ", "el cazador salió volando JAJAJA", "EL EMBUDO TE COMIÓ", "estás dentro de la nube de escombros",
        "está oscurísimo ahí adentro", "solo se oye el rugido", "mis bocinas no aguantan esto",
        "los carros están saliendo volando", "ese carro se volteó", "¡ACUÉSTATE EN UNA ZANJA!", "¿¿estás bien??",
        "di algo porfa", "no no no no", "me estoy tapando los ojos", "no puedo ver esto... pero lo estoy viendo",
        "esto va para un documental", "conducta totalmente desquiciada", "chat dejen de spamear, necesita ayuda",
        "la lente es puro lodo", "¡¡{dist}!! ¡¡{dist}!!", "{viewers} viendo cómo un tornado se lleva a alguien",
        "{user} ESTÁ ADENTRO", "está justo sobre {place}", "a {dist} del centro, ¡SAL!",
    },
    shot = {
        "LA FOTO DEL MILLÓN", "la toma del año", "¡¡el rayo justo al lado del embudo!!",
        "el relámpago iluminó todo el embudo", "TOMA DE PÓSTER", "CLIPEADO", "combo rayo + tornado",
        "embudo a contraluz uff", "eso es portada de revista", "arte.", "cine.", "¿cómo agarraste eso?",
        "fondo de pantalla asegurado", "{viewers} lo vimos en vivo", "{user} ¿lo clipeaste?",
    },
    dash = {
        "písale", "VE AL ESTE VE AL ESTE", "no manejes hacia él", "¿el camino está libre?",
        "el viento está empujando el carro", "granizo en el parabrisas", "¡cables caídos adelante!",
        "árbol atravesado, date la vuelta", "no te dejes encerrar", "camino de tierra = lodo = atascado",
        "motor SIEMPRE prendido", "¡¡está cruzando enfrente de ti!!", "FRENA FRENA",
        "caravana de cazadores atrás de ti jaja", "a {dist} y acercándose, maneja", "ve hacia {place} para adelantarte",
        "las calles por {place} están bloqueadas",
    },
    foot = {
        "¿por qué te BAJASTE del carro?", "súbete al carro", "¿¿a pie con un tornado??", "el viento te va a tumbar",
        "tu chamarra aleteando como loca", "el viento de entrada te jala", "busca una zanja, no un árbol",
        "aléjate de los postes", "te ves chiquito al lado de eso", "¿valiente o loco? las dos",
        "¿¿caminas HACIA él??", "el pasto está pegado al suelo", "el viento grita en tu micrófono", "corre al carro YA",
        "¿¿a {dist} y A PIE??", "{user} se bajó del carro", "{viewers} viendo a alguien caminar hacia un tornado",
    },
    debris = {
        "ESCOMBROS EN EL AIRE", "voló una CAMIONETA", "¿¿eso es un carro en el aire??", "un techo en el aire",
        "paneles de cerca por todos lados", "láminas volando", "un trampolín pasó volando jaja", "trampolines contados: 1",
        "pasó un buzón", "eso es un cobertizo", "sillas de jardín en órbita", "pedazos de casa en el cielo",
        "¿una vaca?? no, es una lona", "AGÁCHATE AGÁCHATE", "está lloviendo escombros", "los postes se partieron",
        "a {dist} y te están pegando escombros", "{user} ¿viste ese carro?",
    },
    join = {
        "espera, ¿hay un TORNADO?", "acabo de llegar, ¿ya tocó tierra?", "le di clic en cuanto vi TORNADO",
        "¿esto es en vivo o repetición?", "¿me perdí cuando tocó tierra?", "primera vez aquí, madre mía",
        "¿qué tan cerca están?", "¿quién es este cazador?", "llegué justo a tiempo", "¿stream de tornado? no se diga más",
        "nuevo aquí, ¿por qué el chat está gritando?", "hola desde {place}, por ahora sin sirenas", "{user} me mandó",
        "¿{viewers} viendo?? wow", "viéndolo desde el sótano jaja",
    },
    tip = {
        "", "", "", "", "", "para el parabrisas", "para los daños del granizo", "por el toque de tierra",
        "cuídate porfa", "fondo para casco", "para el celular nuevo que vas a necesitar", "de un nerd de tornados",
        "desde {place}", "{user} me obligó jaja", "impuesto tornado", "fondo para terapia después de esto",
    },
    ending = {
        "se está haciendo cuerda", "mira cómo se deshace", "se está levantando del suelo", "el embudo está subiendo",
        "se disipó", "cancelaron la alerta", "por fin pararon las sirenas", "GG tornado", "sobreviviste jaja",
        "lo califico EF3 desde mi sillón", "ojalá todos en {place} estén bien", "chequen a sus vecinos",
        "necesito acostarme", "atardecer detrás de la tormenta, wow", "nos vemos en la próxima supercelda",
    },
}

Chat.experimental_notice = {
        "la calidad está en papa pero ese embudo uff", "el embudo se ve medio low-poly jaja, igual da miedo",
        "mi wifi está renderizando este tornado en 240p", "tornado versión beta hoy jajaja",
        "parece una build temprana de tornado jaja",
}

Chat.places = {
        "Vice City", "Leonida Keys", "Grassrivers", "Port Gellhorn", "Ambrosia", "Mount Kalaga", "Little Cuba",
        "Southside", "Midtown", "Downtown", "el aeropuerto", "el puente del causeway", "el camino del pantano", "el parque de tráileres",
        "la autopista", "los Glades", "la plaza comercial", "el motel de la autopista", "la gasolinera", "los manglares",
        "los campos de cítricos", "el campamento de pesca",
}

Chat.names = {
        "embudo_emi", "rotacion_rocio", "eco_gancho", "supercelda_sam", "nube_pared_wes", "jaula_del_oso",
        "granizo_gil", "sirena_sara", "sotano_seguro", "refugio_rafa", "spotter_santi", "radioaficionado_hugo",
        "caravana_cazadora", "parabrisas_roto", "trampolin_volador", "vaca_voladora_fan", "polvo_paola", "vortice_vic",
        "multivortice_mia", "satelite_tor", "ef5_eduardo", "toco_tierra_tere", "corriente_ascendente", "hueco_despejado",
        "cuerda_y_adios", "pantano_pepe", "caiman_en_la_zanja", "vicecity_local", "doppler_dani", "rayo_rulo",
        "trueno_tito", "mama_preocupada", "lurker_silencioso", "cobijita_cozy", "palomitas_pau", "insomne_ivan",
        "nerd_del_radar", "citricos_carlos", "remolque_tina", "zanja_zeta", "cuna_de_tornados", "alerta_alex",
}

Chat.prefix = {
        "embudo", "cuerda", "tornado", "torbellino", "vortice", "gancho", "rotacion", "rfd", "supercelda", "meso",
        "granizo", "sirena", "escombro", "radar", "doppler", "tormenta", "trueno", "caiman", "pantano", "vice",
        "leonida", "citrico", "sotano", "refugio", "spotter", "polvo", "remolino", "ciclon", "rafaga", "nube",
        "ef5", "ef4", "lil", "super", "mega", "don", "tio", "tia",
}

Chat.suffix = {
        "cazador", "cazadora", "spotter", "_fan", "nerd", "loco", "loca", "king", "queen", "_mx",
        "_lat", "bro", "sis", "crew", "gang", "boss", "pro", "_live", "_tv", "_irl",
        "_og", "_jr", "_vc", "_x2", "_99",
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
