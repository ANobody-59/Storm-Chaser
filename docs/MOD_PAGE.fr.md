# Storm Chaser: mod page text (French, fr)

Copy everything under the line into the mod site's description. Before you
post, replace the two `VIRUSTOTAL-LINK` placeholders with the links from the
GitHub release notes for the version you're uploading.

---

**Idées et signalements de bugs :** https://github.com/ANobody-59/Storm-Chaser/issues (les commentaires ici sont lus aussi)

# Storm Chaser

**THIS MOD IS 100% VIBECODED.** **(CE MOD EST 100 % VIBECODÉ.)** Chaque ligne de code et chaque asset créé pour ce mod ont été écrits par une IA (Claude et ses sous-agents), sous la direction de A Nobody, qui l'a aussi testé en jeu.

Traquez ouragans et tornades expérimentales à travers Leonida, filmez-les avec votre téléphone, streamez pour un chat en direct qui réagit à ce que vous voyez, et vendez vos vidéos contre du vrai argent en jeu.

**Fonctionnalités**
- Des tempêtes, de la tempête tropicale à la catégorie 5, chacune avec cinq zones et une météo assortie
- Tornades EF2 et EF4 [EXPERIMENTAL] (expérimental)
- Tournage au téléphone avec un overlay LIVE façon Snapmatic, spectateurs, dons et chat de la tempête
- Vidéothèque ; vos vidéos se vendent contre du vrai argent en jeu
- Panneau Chaser HQ (F6) : passer en live, vendre vos vidéos, acheter des véhicules de chasse, paramètres
- Page Storm Chaser dans le VISE Menu (F4 > Extensions & Custom Menus) : tempêtes, stream, véhicule et paramètres
- Pose de tournage pour les captures en mode photo (dans la page du VISE Menu)
- Sept véhicules de chasse, livrés par un chauffeur du coin (F8)
- Station radar dans le van (F7)
- Vent, rafales, chutes, éclairs et débris volants
- Sirènes d'alerte près de l'œil et le long de la trajectoire prévue
- Les passants et la circulation paniquent près de l'œil
- Optionnel, NON TESTÉ : votre vrai chat Twitch dans l'overlay, avec un filtre de chat et la modération Twitch conservée (pas encore essayé sur un vrai live)

**Configuration requise**
- GTA VI build 1.0.2.1
- VISE 0.9.1 avec le scripting Luau
- Dans `vise.ini`, mettez `frame_gen_compat = off` (désactive la génération d'images ; les overlays en ont besoin)

**Limites connues**
- La génération d'images doit être désactivée (`frame_gen_compat = off`) ; une interface compatible avec la frame gen est prévue
- La caméra du téléphone ne marche pas en véhicule (le jeu la bloque) ; c'est la dashcam du véhicule de chasse qui filme à la place
- Les tornades sont expérimentales : l'entonnoir paraît sombre et pulse encore un peu
- Le chat Twitch n'a pas encore été testé sur un vrai live

**Installation :** copiez le dossier `scripts` dans votre dossier VISE. Pour le chat Twitch, copiez aussi les deux fichiers de `plugins` dans le dossier `plugins` de VISE et indiquez le nom de votre chaîne dans `storm_twitch.ini`.

**Est-ce que c'est sûr ?**
- Le mod se compose de scripts Luau en texte brut, plus des images, des sons et des polices.
- Le seul fichier exécutable est le plugin Twitch optionnel, compilé à partir de sources publiques par GitHub Actions.
- VirusTotal, plugin Twitch : VIRUSTOTAL-LINK
- VirusTotal, téléchargement complet : VIRUSTOTAL-LINK
- Le plugin n'a pas de signature de code, donc certains antivirus peuvent le signaler. Il est optionnel ; passez-vous-en si vous préférez.

**Code source et docs :** https://github.com/ANobody-59/Storm-Chaser

**Bugs et idées :** https://github.com/ANobody-59/Storm-Chaser/issues (pour un bug, joignez le `vise.log` de votre dossier VISE)

**Crédits :** A Nobody (idée, direction et tests). Code par Claude (Anthropic) et ses sous-agents. Polices Barlow par The Barlow Project Authors (SIL Open Font License). Basé sur VISE.

Storm Chaser est un mod créé par des fans, sans lien avec Rockstar Games ou Take-Two Interactive et non approuvé par eux.
