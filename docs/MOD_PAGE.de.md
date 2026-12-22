# Storm Chaser: mod page text (German, de)

Copy everything under the line into the mod site's description. Before you
post, replace the two `VIRUSTOTAL-LINK` placeholders with the links from the
GitHub release notes for the version you're uploading.

---

**Ideen und Bugreports:** https://github.com/ANobody-59/Storm-Chaser/issues (Kommentare hier werden auch gelesen)

# Storm Chaser

**THIS MOD IS 100% VIBECODED.** **(DIESE MOD IST ZU 100 % VIBECODED.)** Jede Codezeile und jedes Asset dafür wurde von KI geschrieben (Claude und seine Subagenten). Regie und Playtests: A Nobody.

Jage Hurrikane und experimentelle Tornados quer durch Leonida, filme sie mit dem Handy, streame an einen Live-Chat, der auf das reagiert, was du siehst, und verkaufe das Material für echtes Ingame-Geld.

**Features**
- Stürme vom Tropensturm bis Kategorie 5, jeweils mit fünf Zonen und passendem Wetter
- EF2- und EF4-Tornados [EXPERIMENTAL] (experimentell)
- Filmen mit dem Handy, mit LIVE-Overlay im Snapmatic-Stil, Zuschauern, Tips und Sturm-Chat
- Aufnahmen-Bibliothek; Aufnahmen lassen sich für echtes Ingame-Geld verkaufen
- Panel Chaser HQ (F6): live gehen, Aufnahmen verkaufen, Chase-Fahrzeuge kaufen, Einstellungen
- Seite „Storm Chaser“ im VISE Menu (F4 > Extensions & Custom Menus): Stürme, Stream, Fahrzeug und Einstellungen
- Filmpose für Screenshots im Fotomodus (auf der Seite im VISE Menu)
- Sieben Chase-Fahrzeuge, geliefert von einem Fahrer aus der Nähe (F8)
- Radarstation im Van (F7)
- Wind, Böen, Knockdowns, Blitze und herumfliegende Trümmer
- Sturmsirenen nahe dem Auge und entlang der vorhergesagten Zugbahn
- Panik bei Passanten und im Verkehr nahe dem Auge
- Optional, UNGETESTET: dein echter Twitch-Chat im Overlay, mit Chatfilter und übernommener Twitch-Moderation (noch nicht mit einem echten Livestream ausprobiert)

**Voraussetzungen**
- GTA VI Build 1.0.2.1
- VISE 0.9.1 mit Luau-Scripting
- In `vise.ini` `frame_gen_compat = off` setzen (schaltet die Frame Generation aus; die Overlays brauchen das)

**Bekannte Einschränkungen**
- Frame Generation muss aus sein (`frame_gen_compat = off`); eine Frame-Gen-taugliche Oberfläche ist geplant
- Die Handykamera funktioniert nicht in Fahrzeugen (das Spiel blockiert sie); stattdessen filmt die Dashcam des Chase-Fahrzeugs
- Tornados sind experimentell: Der Trichter wirkt dunkel und pulsiert noch etwas
- Der Twitch-Chat wurde noch nicht mit einem echten Livestream getestet

**Installation:** Kopiere den Ordner `scripts` in deinen VISE-Ordner. Für den Twitch-Chat kopiere außerdem die zwei Dateien aus `plugins` in den `plugins`-Ordner von VISE und trage deinen Kanalnamen in `storm_twitch.ini` ein.

**Ist das sicher?**
- Die Mod besteht aus Luau-Skripten im Klartext plus Bildern, Sounds und Schriftarten.
- Die einzige Programmdatei ist das optionale Twitch-Plugin, per GitHub Actions aus öffentlichem Quellcode gebaut.
- VirusTotal, Twitch-Plugin: VIRUSTOTAL-LINK
- VirusTotal, kompletter Download: VIRUSTOTAL-LINK
- Das Plugin ist nicht code-signiert, daher schlagen manche Virenscanner eventuell an. Es ist optional; lass es einfach weg, wenn dir das lieber ist.

**Quellcode und Doku:** https://github.com/ANobody-59/Storm-Chaser

**Bugs und Ideen:** https://github.com/ANobody-59/Storm-Chaser/issues (bei Bugs bitte die `vise.log` aus deinem VISE-Ordner anhängen)

**Credits:** A Nobody (Idee, Regie und Tests). Code von Claude (Anthropic) und seinen Subagenten. Barlow-Schriften von The Barlow Project Authors (SIL Open Font License). Basiert auf VISE.

Storm Chaser ist eine Fan-Mod; sie steht in keiner Verbindung zu Rockstar Games oder Take-Two Interactive und wird von ihnen weder unterstützt noch gebilligt.
