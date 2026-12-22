--!strict
-- storm_chat_es.luau: Spanish (neutral Latin American) chat content for the Storm
-- Chaser mod's Snapmatic LIVE stream (hurricanes). Mirrors storm_chat.luau: same
-- module shape (pools, places, names, prefix, suffix, nums, fill, name), so
-- storm_chaser.luau can require either file interchangeably. All text is original,
-- written natively in Spanish (not a line-by-line translation).
-- Placeholders that fill() replaces:
--   {dist}    distance to the storm centre, e.g. "96 m"
--   {viewers} viewer count text, e.g. "48.3K"
--   {place}   a Leonida location (from places)
--   {user}    another chatter's name
-- ({zone} is not used here: the main script's zone phrases are in English.)
-- Pools: calm, rain, core, eye, shot, dash, foot, debris, join, tip, ending.
-- tip holds notes added after a tip ("" = no note).
-- places keeps the Leonida proper nouns as they are; generic spots are in Spanish
-- with their article, and lines only use {place} after desde/en/por/hacia or as
-- a subject, so the article always reads right.

local Chat = {}

Chat.pools = {
    calm = {
        "¿dónde está la tormenta?", "el cielo se ve raro raro", "primero", "primer comentario jaja", "maneja más rápido", "esa pared de nubes uff",
        "el radar dice que ya está cerca", "¿esto es en vivo?", "vamos vamos vamos", "apenas una llovizna por ahora", "el cielo tiene color de moretón", "cielo verde = malas noticias",
        "el loop del radar se ve feo", "aquí la presión está bajando rapidísimo", "¿esa es la banda exterior?", "las nubes van rapidísimo", "la calma antes de la tormenta", "vas a necesitar más gasolina",
        "hidrátense antes del caos", "hasta los pájaros ya se fueron", "está demasiado tranquilo, no me gusta", "todos en el súper comprando agua jajaja", "¿a quién más le llegó la alerta al cel?", "las gaviotas se van tierra adentro, mala señal",
        "el aire se siente pesado", "ya empezó a soplar un poquito", "muéstranos el horizonte", "gira a la izquierda, vi un destello", "esa nube de plataforma está hermosa", "en el radar se ve enorme",
        "¿de qué categoría es?", "¿va directo a la costa?", "¿la vas a perseguir toda la noche?", "¿qué tan lejos está?", "traigan botanas", "las palmeras ya se empiezan a mover",
        "casi no hay tráfico, todos se quedaron en casa", "ojalá tus llantas estén bien", "dicen que toca tierra pronto", "esa luz naranja da miedito", "nerds del radar, reúnanse", "modo cacería activado",
        "llevo todo el día esperando esto", "ya estoy nervioso y ni ha llegado", "mi perro está escondido debajo de la cama", "tapié las ventanas esta mañana", "la playa está vacía", "el mar se ve enojado desde aquí",
        "amo los streams de cazatormentas", "¿tienes batería extra?", "la calidad del stream está nítida", "se oyen truenos lejanos en tu audio", "esas nubes parece que están hirviendo", "¿las nubes están rotando o soy yo?",
        "la fila en la gasolinera está imposible", "lo veo desde el trabajo, no le digan a mi jefe xd", "ya traje palomitas", "despiértenme cuando se ponga intenso", "esperar es lo peor", "el cielo se está poniendo morado",
        "ya huele a lluvia", "se me fue la luz un segundo", "¿sigue abierto el puente?", "ESTÁ TODO MUY CALLADO", "khé, qué rápido se nubló", "ok el cielo está de película de terror",
        "dale dale dale", "¿por qué el cielo está amarillo? o_O", "¿la tormenta está a {dist}?? acelera", "viendo desde {place}, aquí nada todavía", "¿alguien más por {place}?", "{user} ¿tú también lo estás viendo?",
        "{viewers} esperando el caos jaja", "el cielo en {place} está rarísimo", "el radar la manda hacia {place}", "{dist} y ya me sudan las manos", "¡saludos desde {place}!", "{user} dijo que iba a estar tranquilo, mira ese cielo",
        "¿cuánto falta para que pegue en {place}?", "{viewers} viendo ya, qué locura",
    },
    rain = {
        "está lloviendo durísimo", "limpiaparabrisas al máximo", "te estás empapando", "las palmeras se doblan", "acércate más", "las calles ya se están inundando",
        "se me gotea el techo nomás de verte", "qué sonido tan rico de lluvia", "ya llueve de lado", "casi no se ve la carretera", "charcos por todos lados", "eso es MUCHA agua",
        "las alcantarillas no dan abasto", "cuidado con el aquaplaning", "tu lente está empapado", "limpia la cámara porfa", "la lluvia relaja jaja", "las bandas están más gruesas",
        "visibilidad cero", "¡prende las luces!", "ese carro aventó una ola", "ya está lloviendo en mi casa también", "quisiera estar ahí... no, mentira, NO quisiera", "las ráfagas se están poniendo fuertes",
        "los botes de basura rodando por la calle", "el agua ya llega al tobillo", "los semáforos columpiándose jaja", "la lluvia se puso más intensa", "esto ya se siente como tormenta", "¿oyes ese viento?",
        "el parabrisas es una cascada", "no te metas ahí, está muy hondo", "date la vuelta, no te ahogues", "eso ya es un río", "el diseño de sonido de este stream 10/10", "sigue hacia el núcleo",
        "banda tras banda", "se está oscureciendo rapidísimo", "se abrió el cielo", "la lluvia viene en oleadas", "las luces de la calle parpadeando", "muchas ramas caídas",
        "nadie más en la calle, solo tú", "tú y como dos camiones jaja", "yo estaría en mi casa con cobija rn", "gotas del tamaño de uvas", "el viento cambia a cada rato", "esta lluvia es personal",
        "sostén la cámara firme", "la cámara temblando es parte del vibe", "sigue grabando", "LLUEVE A CÁNTAROS", "parece autolavado jaja", "las gotas rebotan en el pavimento",
        "la chamarra ya no sirve de nada", "en {place} también está diluviando", "a {dist} del núcleo y ya está así de feo", "las calles en {place} se inundan rn", "{user} lo dijo, ya llegaron las bandas", "{viewers} viéndote mojarte jajaja",
        "la lluvia ya llegó hasta {place}", "cuídate mucho, saludos desde {place}", "{user} ¿ves toda esa agua?", "faltan {dist}, dale", "lluvia de lado en {place} ahorita",
    },
    core = {
        "RELÁMPAGO", "ese trueno uff", "estás loco jaja", "este es el contenido de verdad", "cuídate allá afuera", "EL VIENTO",
        "se fue la luz en mi casa", "clipéalo", "¿cómo sigue vivo el stream?", "ese trueno me hizo vibrar los audífonos", "OTRO RAYO", "el cielo está iluminado",
        "cuántos rayos, Dios mío", "cuenta los segundos entre el flash y el trueno", "ese cayó cerquísima", "ya estás en lo más feo", "el viento está aullando", "escalofríos",
        "por esto veo estos streams", "¿¿QUÉ FUE ESO??", "me brinqué de la silla jajaja", "mi gato salió corriendo de la bocina", "los árboles están de lado", "se están volando las tejas",
        "¿eso fue un transformador?", "flash verde = transformador", "un rayo cada 5 segundos", "truenos sin parar", "se siente la presión hasta acá", "el núcleo no es broma",
        "esas ráfagas están brutales", "agárrate de algo", "eres más valiente que yo", "esto es cine", "lo máximo en contenido de tormentas", "piel de gallina",
        "la lluvia ya es horizontal", "todo está temblando", "la señal de alto girando jaja", "se cayó un árbol completo", "escombros por todos lados", "deberían pagarte doble por esto",
        "las noticias quisieran tener este ángulo", "el mejor stream de cazatormentas que he visto", "nadie está tan cerca como tú", "¡¡rayos de araña!!", "ok esto ya da miedo", "¿la camioneta aguanta?",
        "no apagues el motor", "se apagó toda la cuadra", "ese trueno lo sentí en el pecho", "me vibran las ventanas y estoy lejísimos", "parece zona de guerra", "el ruido es irreal",
        "suban el volumen chat", "BAJEN el volumen chat jajaja", "mis oídos x_x", "el micro está saturando jaja", "fue un rayo triple", "cayó un rayo en el agua",
        "el mar está como loco", "las olas pasan sobre el muro", "recemos por las palmeras", "las palmeras se doblan a la mitad", "un letrero pasó volando", "el viento te está empujando",
        "afirma los pies", "todos aguantando la respiración", "agáchate", "no dejes de grabar", "esto se va a hacer viral", "compartan el stream, chat",
        "a {dist} del ojo y ya está así de loco", "también hay rayos sobre {place}", "{viewers} viendo esta locura", "{user} ¿viste esos rayos??", "se fue la luz en {place}", "el núcleo va directo hacia {place}",
        "{user} te dije que se iba a poner feo", "el trueno sacudió mi casa aquí en {place}", "a {dist} del ojo, estás loquísimo",
    },
    eye = {
        "ESTÁS EN EL OJO", "sal de ahí ya", "esto es historia", "mi mamá está viendo esto", "locura absoluta", "NO PUEDE SER",
        "EL VIENTOOO", "este stream va a estar en todos lados", "Weazel te va a pagar una fortuna por esto", "LA PARED DEL OJO", "estás literalmente adentro", "no puedo ni respirar viendo esto",
        "esto es una locura", "DIOS MÍO", "estamos presenciando historia", "eres el cazador más loco del mundo", "TODO está volando", "¿eso es un techo?",
        "nadie había transmitido algo así", "energía de categoría 5 jaja", "suena como turbina de avión", "suena como tren de carga", "busca refugio YA", "¿tu camioneta sigue ahí?",
        "ponte detrás de un muro", "toda la calle se está moviendo", "el aire es pura agua", "te están dando con todo", "NO TE CAIGAS", "la cámara tiembla demasiado",
        "screenshot a este momento", "nivel leyenda", "persecución del salón de la fama", "esto es demasiado", "estoy gritando jajaja", "estoy temblando, literal",
        "mis pulsaciones por las nubes", "las nubes giran alrededor tuyo", "se ve la pared del ojo rotando", "la rotación es irreal", "los vientos deben ir a más de 250 km/h", "¡MIRA ARRIBA!",
        "¿¿se ve el cielo por el ojo??", "date la vuelta y mira eso", "tu pelo está loquísimo jaja", "respeto, pero por favor vete", "alguien llame a su familia", "no puedo dejar de mirar",
        "portada de mañana", "las noticias van a usar este video", "¿cómo sigue grabando el cel?", "métete a la camioneta", "la camioneta se mece", "aléjate de las ventanas",
        "vidrios por todos lados", "los techos se están desprendiendo", "¡AGÁCHATE!", "esto es una película", "ninguna película se compara", "se me tapan los oídos solo de verlo",
        "todo está de lado", "la lluvia parece agujas", "no se ve ni a 10 metros", "todo blanco allá afuera", "caos total", "sigue, estamos contigo",
        "creemos en ti", "ESTE es el momento", "clip clip clip", "sin palabras", "necesito un minuto", "ayudaaa jajaja",
        "{viewers} viéndote en la pared del ojo", "a {dist} del centro, irreal", "{place} va a sufrir con esto", "{user} estamos viendo historia", "cuídate porfa, saludos desde {place}", "¿¿a {dist} del centro y sigues grabando??",
        "{viewers} viendo, esto se va a viralizar", "{user} ¿estás viendo esto?", "el ojo va directo hacia {place}", "todos en {place} quédense en casa",
    },
    shot = {
        "CLIPEADO", "ESE RAYO", "tomaza", "casi te pega", "enmárquenla", "ok eso estuvo brutal",
        "repítelo repítelo", "TOMA PERFECTA", "encuadre perfecto", "¡¡la foto del millón!!", "esa es la miniatura", "imprímela y cuélgala",
        "no puede ser que la agarraste", "justo en el cuadro", "cinematográfico", "eso sale en las noticias", "lo vi desde mi ventana", "¿cómo le atinaste al tiempo?",
        "el mejor rayo de la noche", "iluminó todo", "rayo limpio", "UFFF", "fotógrafo del año", "material de fondo de pantalla",
        "en cámara lenta porfa", "¡¡ese timing!!", "eres un pro", "VAMOOOS", "me cegó el flash", "chat, ¿vieron eso?",
        "se ramificó por todo el cielo", "suerte no, talento", "WOOOW", "el cielo se puso rosa", "¡¡rayo morado!!", "esa es LA toma",
        "{viewers} lo vimos en vivo", "{user} ¿lo clipeaste?",
    },
    dash = {
        "stream de dashcam, vamos", "ojos en el camino", "esa camioneta es otra cosa", "agarra bien el volante", "la camioneta es un tanque", "las dos manos en el volante",
        "el ángulo de la dashcam está buenísimo", "despacio por el agua", "cuidado con las ramas", "limpiaparabrisas haciendo horas extra", "ese charco era un lago", "te estás yendo de lado",
        "cuidado en ese cruce", "el semáforo no sirve", "trátalo como alto de cuatro", "la camioneta se mece con las ráfagas", "¡desempañador!", "tus faros salvan vidas",
        "bien manejado", "suavecito", "vibes de persecución", "esta camioneta ya vio cosas", "la camioneta necesita nombre", "ponle Trueno",
        "ponle La Bestia Azul", "ponle Doña Lupe", "ponle El Caimán", "ASMR de camioneta", "el motor con la lluvia suena bonito", "no te pares en la inundación",
        "sigue moviéndote", "¿cómo vas de gasolina?", "revisa los espejos", "¿eso es un cable caído?", "rodea ese árbol", "eres el único manejando",
        "la policía te va a parar jaja", "todos evacuaron y tú te metiste", "el POV de dashcam da terror", "el viento empuja la camioneta", "esa ráfaga movió toda la camioneta", "las llantas aguantan",
        "estás derrapando", "vuelta a la izquierda en la siguiente", "el GPS dice derecho", "no te subas al puente", "maneja hacia {place}", "faltan {dist}, písale",
        "la camioneta va entrando por {place}", "{user} la camioneta es una bestia", "{viewers} de copilotos", "las calles por {place} se ven inundadas",
    },
    foot = {
        "¿¿ESTÁS A PIE??", "regresa a la camioneta", "a pie es una locura", "respeto por salir caminando", "agarra bien el cel", "cuidado dónde pisas",
        "el viento te va a tumbar", "tus pasos en el agua jaja", "seguro estás empapadísimo", "inclínate contra el viento", "cuidado con los cables de luz", "no te pongas cerca de los árboles",
        "quédate cerca de la camioneta", "busca un muro para cubrirte", "¿¿vas caminando HACIA ella??", "puro valor", "el cazatormentas más valiente", "caminar en un huracán es de locos",
        "eso es compromiso", "tu ropa aleteando jaja", "agárrate del barandal", "si algo vuela, agáchate", "usa casco la próxima", "la lluvia debe doler",
        "¿traes los zapatos llenos de agua?", "debes tener las manos congeladas", "con los pies en la tierra, literal", "valió la pena ir a pie, mira esa toma", "quédate en la banqueta", "las coladeras están abiertas, cuidado",
        "no pises esa agua", "te ves chiquitito junto a esa tormenta", "la cámara caminando se siente muy inmersiva", "¿¿a {dist} y a pie?? estás loco", "{user} se bajó de la camioneta jaja",
    },
    debris = {
        "ESCOMBROS", "ese bote de basura salió volando", "¿eso era una silla?", "voló un CONO", "cajas por todos lados", "bolsas de basura volando jajaja",
        "algo le pegó a la pared", "¡ahí viene algo!", "¡¡agáchate!!", "esa hielera pasó junto a ti", "la cubeta jajaja", "tornado de cartón",
        "todo está en el aire", "la calle es un túnel de viento", "ese letrero está girando", "cuidado con las sillas voladoras", "aerolínea silla de jardín", "el patio de alguien está en el cielo",
        "un contenedor entero pasó rodando", "eso pasó cerca de tu cabeza", "agacha la cabeza", "cosas volando por todas partes", "ese cono tiene prisa jaja", "la basura se va de vacaciones",
        "está lloviendo sillas", "la hielera se va pa' los cayos", "algo grande voló a la izquierda", "cuidado atrás de ti", "el aire está lleno de chatarra", "quédate cubierto",
        "una llanta pasó rodando", "{user} ¿viste esa lámina?",
    },
    join = {
        "acabo de llegar, ¿qué me perdí?", "¿quién es este?", "hola chat", "recién llegando", "¿esto es real?", "lo encontré en el feed",
        "vengo de los clips", "un amigo me pasó el link", "espera, ¿¿esto es en vivo??", "primera vez por aquí", "hola desde el sillón", "buenas a todos",
        "¿qué está pasando?", "¿eso es un huracán?", "nuevo por aquí", "¿cuánto lleva el directo?", "el algoritmo me trajo", "¿quién es el cazatormentas?",
        "hola desde el trabajo", "vine por los rayos", "dicen que alguien está en el ojo del huracán", "¡llegué!", "llegué tarde a la fiesta", "¿cómo se llama la tormenta?",
        "ya seguí el canal", "hola desde {place}", "conectado desde {place}", "{user} me mandó para acá", "¿{viewers} viendo?? wow", "{user} holaaa",
        "viendo desde {place}, aquí está tranquilo", "me acabo de despertar y veo esto", "¿es la tormenta de las noticias?", "ya volví para otra cacería", "lo estoy viendo en la tele grande", "¿llegué muy tarde?",
        "buenas noches chat",
    },
    tip = {
        "para la gasolina", "cuídate", "por ese rayo", "leyenda", "", "",
        "", "", "", "llantas nuevas pa' la camioneta", "sigue así", "hidrátate",
        "streamazo", "para el limpiador del lente", "pa'l cafecito", "desde {place} con cariño", "con cuidado porfa", "limpiaparabrisas nuevos",
        "te lo ganaste", "gracias por transmitir", "salón de la fama", "por la foto del millón", "maneja con cuidado", "respeto",
        "GG", "de un colega cazatormentas", "pa' las botanas", "más rayos porfa", "fondo para la pared del ojo", "cómprate un casco",
        "pa' la reparación de la camioneta", "{user} me dijo que donara", "estás demente jaja", "fondo para calcetines secos", "pa' la ducha caliente después", "pa' la próxima tormenta",
        "con cariño desde el turno de noche",
    },
    ending = {
        "ya se está calmando", "la tormenta se debilita", "ya está bajando la lluvia", "eso fue increíble", "GG tormenta", "qué viaje",
        "necesito una siesta después de esto", "el mejor stream", "se está despejando", "las últimas ráfagas", "¿ya se acabó?", "mira cómo se abren las nubes",
        "cuánto daño allá afuera", "ojalá todos estén bien", "con cuidado de regreso a casa", "¿cuándo es la próxima tormenta?", "¿misma hora la próxima tormenta?", "sobreviviste jaja",
        "ya sale el sol", "¿arcoíris?", "hora de limpiar", "suban los highlights", "más vale que Weazel pague", "gracias por el stream",
        "lo logramos, chat", "10/10", "no puedo esperar el VOD", "valió la pena desvelarme", "nos vemos en la próxima tormenta",
    },
}

Chat.places = {
        "Vice City", "Leonida Keys", "Grassrivers", "Port Gellhorn", "Ambrosia", "Mount Kalaga",
        "Vice Beach", "Little Cuba", "Southside", "Midtown", "Downtown", "South Beach",
        "el aeropuerto", "el puente del causeway", "el camino del pantano", "los muelles", "la marina", "el malecón",
        "el puente de los cayos", "el parque de tráileres", "la autopista", "los Glades", "el embarcadero", "la playa",
        "la rampa de lanchas", "el canal", "la plaza comercial", "el motel de la autopista", "la gasolinera", "el faro viejo",
        "los manglares", "los campos de cítricos", "el campamento de pesca",
}

Chat.names = {
        "tormenta_vale", "rayito_88", "el_pana_del_radar", "chamo_clima", "lluvia_y_cafecito", "chubasco_kid",
        "relampago_rulo", "trueno_tito", "huracanada", "cazanubes_lat", "la_vecina_del_5", "tia_meteorologa",
        "el_compa_del_viento", "brisa_marina_bri", "palmera_loca", "caiman_en_la_alberca", "lagarto_lalo", "manglar_manu",
        "cayos_carla", "vicecity_local", "pantano_pepe", "flamenco_flor", "pelicano_paco", "manati_mati",
        "garza_gaby", "isobara_ines", "barometro_beto", "doppler_dani", "nimbo_nico", "cumulo_cami",
        "yunque_yeyo", "ojo_del_huracan", "pared_del_ojo", "presion_baja", "cono_del_caos", "modelos_espagueti",
        "rafaga_rafa", "aguacero_ana", "llovizna_lu", "charco_charly", "chanclas_al_agua", "botanas_bere",
        "palomitas_pau", "cobijita_cozy", "insomne_ivan", "turno_noche_nacho", "camionero_chuy", "taxista_tono",
        "abuelita_mari", "don_beto_clima", "estudiante_estresada", "tesis_pendiente", "gamer_gabo", "lag_lalo",
        "noob_nubarron", "pro_player_pato", "mama_preocupada", "papa_orgulloso", "lurker_silencioso", "solo_vengo_a_ver",
        "mod_quizas", "capslock_carlos", "typo_tomas", "cafecito_cris", "pastelito_pau", "croqueta_king",
        "mango_mango", "guayaba_gaby", "iguana_iggy", "iman_de_mosquitos", "sin_aire_acond", "ventilador_al_max",
}

Chat.prefix = {
        "vice", "caiman", "leonida", "cayos", "pantano", "tormenta", "palmera", "neon", "huracan", "marea",
        "ola", "manglar", "trueno", "rayo", "lluvia", "nube", "viento", "rafaga", "ciclon", "radar",
        "doppler", "pelicano", "flamenco", "manati", "garza", "coco", "mango", "salado", "humedo", "brisa",
        "llovizna", "aguacero", "playa", "muelle", "arrecife", "coral", "surf", "lancha", "camion", "diesel",
        "clima", "pronostico", "barometro", "isobara", "yunque", "ojo", "banda", "chubasco", "el", "la",
        "lil", "super", "mega", "don", "dona", "tio", "tia", "papi", "mami", "compa",
        "pana", "chamo", "cuate",
}

Chat.suffix = {
        "cazador", "cazadora", "_fan", "_mx", "_lat", "loco", "loca", "king", "queen", "lover",
        "_tv", "_live", "_irl", "_oficial", "_real", "_og", "_jr", "_xd", "_jaja", "vibes",
        "gamer", "player", "viewer", "nerd", "friki", "master", "pro", "boss", "kid", "bro",
        "sis", "compa", "pana", "crew", "gang", "team", "_vc", "_fl", "rider", "surfer",
        "pescador", "chofer", "_ok", "_uwu",
}

Chat.nums = {
        "", "", "", "", "99", "88", "07", "22", "23", "24",
        "2k", "x2", "123", "1", "2", "3", "5", "7", "10", "13",
        "21", "42", "77", "101", "404", "777",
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
