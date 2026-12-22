# Storm Chaser: mod page text (Spanish, es)

Copy everything under the line into the mod site's description. Before you
post, replace the two `VIRUSTOTAL-LINK` placeholders with the links from the
GitHub release notes for the version you're uploading.

---

**Ideas y reportes de bugs:** https://github.com/ANobody-59/Storm-Chaser/issues (los comentarios de aquí también se leen)

# Storm Chaser

**THIS MOD IS 100% VIBECODED.** **(ESTE MOD ESTÁ 100 % HECHO CON VIBECODING.)** Cada línea de código y cada recurso creado para él fue escrito por IA (Claude y sus subagentes), con dirección y pruebas de juego de A Nobody.

Persigue huracanes y tornados experimentales por todo Leonida, grábalos con tu celular, transmite a un chat en vivo que reacciona a lo que estás viendo y vende las grabaciones por dinero de verdad dentro del juego.

**Características**
- Tormentas desde tormenta tropical hasta categoría 5, cada una con cinco zonas y clima acorde
- Tornados EF2 y EF4 [EXPERIMENTAL]
- Grabación con el celular con un overlay LIVE estilo Snapmatic, espectadores, propinas y chat de la tormenta
- Biblioteca de grabaciones; las grabaciones se venden por dinero de verdad del juego
- Panel Chaser HQ (F6): transmitir en vivo, vender grabaciones, comprar vehículos de persecución, ajustes
- Página Storm Chaser en el VISE Menu (F4 > Extensions & Custom Menus): tormentas, stream, vehículo y ajustes
- Pose de grabación para capturas en el modo foto (en la página del VISE Menu)
- Siete vehículos de persecución, entregados por un conductor que viene de cerca (F8)
- Estación de radar en la van (F7)
- Viento, ráfagas, derribos, rayos y escombros volando
- Sirenas de tormenta cerca del ojo y a lo largo de la trayectoria pronosticada
- Peatones y tráfico entran en pánico cerca del ojo
- Opcional, SIN PROBAR: tu chat real de Twitch en el overlay, con filtro de chat y la moderación de Twitch incluida (todavía no se probó con una transmisión en vivo)

**Requisitos**
- GTA VI build 1.0.2.1
- VISE 0.9.1 con scripting Luau
- En `vise.ini`, pon `frame_gen_compat = off` (desactiva la generación de fotogramas; los overlays lo necesitan)

**Limitaciones conocidas**
- La generación de fotogramas debe estar desactivada (`frame_gen_compat = off`); está planeada una interfaz compatible con frame gen
- La cámara del celular no funciona dentro de vehículos (el juego lo bloquea); en su lugar graba la dashcam del vehículo de persecución
- Los tornados son experimentales: el embudo se ve oscuro y todavía pulsa un poco
- El chat de Twitch todavía no se ha probado con una transmisión en vivo

**Instalación:** copia la carpeta `scripts` en tu carpeta de VISE. Para el chat de Twitch, copia también los dos archivos de `plugins` en la carpeta `plugins` de VISE y escribe el nombre de tu canal en `storm_twitch.ini`.

**¿Es seguro?**
- El mod son scripts Luau en texto plano, más imágenes, sonidos y fuentes.
- El único archivo de programa es el plugin opcional de Twitch, compilado desde código público con GitHub Actions.
- VirusTotal, plugin de Twitch: VIRUSTOTAL-LINK
- VirusTotal, descarga completa: VIRUSTOTAL-LINK
- El plugin no tiene firma de código, así que algunos antivirus podrían marcarlo. Es opcional; si prefieres, no lo instales.

**Código fuente y documentación:** https://github.com/ANobody-59/Storm-Chaser

**Bugs e ideas:** https://github.com/ANobody-59/Storm-Chaser/issues (si es un bug, adjunta el `vise.log` de tu carpeta de VISE)

**Créditos:** A Nobody (idea, dirección y pruebas). Código de Claude (Anthropic) y sus subagentes. Fuentes Barlow de The Barlow Project Authors (SIL Open Font License). Hecho sobre VISE.

Storm Chaser es un mod hecho por fans, sin afiliación con Rockstar Games ni Take-Two Interactive, ni respaldado por ellas.
