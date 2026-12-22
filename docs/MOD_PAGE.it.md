# Storm Chaser: mod page text (Italian, it)

Copy everything under the line into the mod site's description. Before you
post, replace the two `VIRUSTOTAL-LINK` placeholders with the links from the
GitHub release notes for the version you're uploading.

---

**Idee e segnalazioni di bug:** https://github.com/ANobody-59/Storm-Chaser/issues (anche i commenti qui vengono letti)

# Storm Chaser

**THIS MOD IS 100% VIBECODED.** **(QUESTA MOD È FATTA AL 100% IN VIBE CODING.)** Ogni riga di codice e ogni asset creato per la mod è stato scritto da un'IA (Claude e i suoi subagenti), con regia e playtest di A Nobody.

Insegui uragani e tornado sperimentali per tutta Leonida, filmali col telefono, trasmetti a una chat dal vivo che reagisce a ciò che vedi e vendi i filmati in cambio di veri soldi di gioco.

**Caratteristiche**
- Tempeste dalla tempesta tropicale alla categoria 5, ognuna con cinque zone e meteo coerente
- Tornado EF2 ed EF4 [EXPERIMENTAL] (sperimentali)
- Riprese col telefono con overlay LIVE in stile Snapmatic, spettatori, mance e chat della tempesta
- Archivio filmati; i filmati si vendono per veri soldi di gioco
- Pannello Chaser HQ (F6): andare in diretta, vendere filmati, comprare veicoli da inseguimento, impostazioni
- Pagina Storm Chaser nel VISE Menu (F4 > Extensions & Custom Menus): tempeste, stream, veicolo e impostazioni
- Posa di ripresa per gli screenshot in modalità foto (nella pagina del VISE Menu)
- Sette veicoli da inseguimento, consegnati da un autista della zona (F8)
- Stazione radar nel furgone (F7)
- Vento, raffiche, cadute, fulmini e detriti volanti
- Sirene d'allarme vicino all'occhio e lungo la traiettoria prevista
- Pedoni e traffico nel panico vicino all'occhio
- Opzionale, NON TESTATO: la tua vera chat di Twitch nell'overlay, con filtro della chat e moderazione di Twitch mantenuta (non ancora provato con una diretta vera)

**Requisiti**
- GTA VI build 1.0.2.1
- VISE 0.9.1 con scripting Luau
- In `vise.ini`, imposta `frame_gen_compat = off` (disattiva la generazione di frame; serve agli overlay)

**Limiti noti**
- La generazione di frame deve essere disattivata (`frame_gen_compat = off`); è prevista un'interfaccia compatibile con il frame gen
- La fotocamera del telefono non funziona nei veicoli (il gioco la blocca); al suo posto riprende la dashcam del veicolo da inseguimento
- I tornado sono sperimentali: l'imbuto appare scuro e pulsa ancora un po'
- La chat di Twitch non è ancora stata testata con una diretta vera

**Installazione:** copia la cartella `scripts` nella tua cartella di VISE. Per la chat di Twitch, copia anche i due file in `plugins` nella cartella `plugins` di VISE e inserisci il nome del tuo canale in `storm_twitch.ini`.

**È sicura?**
- La mod è composta da script Luau in testo semplice, più immagini, suoni e font.
- L'unico file di programma è il plugin opzionale per Twitch, compilato da sorgente pubblico tramite GitHub Actions.
- VirusTotal, plugin Twitch: VIRUSTOTAL-LINK
- VirusTotal, download completo: VIRUSTOTAL-LINK
- Il plugin non ha la firma digitale del codice, quindi alcuni antivirus potrebbero segnalarlo. È opzionale; se preferisci, saltalo.

**Codice sorgente e documentazione:** https://github.com/ANobody-59/Storm-Chaser

**Bug e idee:** https://github.com/ANobody-59/Storm-Chaser/issues (per i bug, allega il `vise.log` dalla tua cartella di VISE)

**Crediti:** A Nobody (idea, regia e test). Codice di Claude (Anthropic) e dei suoi subagenti. Font Barlow di The Barlow Project Authors (SIL Open Font License). Basata su VISE.

Storm Chaser è una mod creata dai fan, non affiliata a Rockstar Games o Take-Two Interactive, né approvata da loro.
