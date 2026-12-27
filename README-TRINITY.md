# Trinity — firmware Neo6502 de référence (bmarty)

**Firmware de référence unique depuis le 2026-09-19** (le fork `bmarty/main` est archivé). Backlog : `docs/BACKLOG.md`.
Sprites en mode 0 (couches, OU exclusif, redessin de 6,2, en-tête de la RAM graphique) : `docs/SPRITES-MODE0.md` (T-117).
**Mode 2** (320×240×16, deux pages, T-90) : **définitif** depuis le 2026-10-07 (décision bmarty) ; il était « d'essai » depuis la 0.16.58.

Branche `trinity` (bmarty, 2026-09-18) : le firmware **amont** (`v1.0.0-14-gdc70908`, Paul Robson, MIT)
plus : la reconnaissance d'un modem série USB (Pico W « picowifiusb », CDC-ACM) sur un port USB-A de la carte —
F-90 (groupe 14, `cdc.cpp`, `cdcserial.cpp`, TinyUSB `cdc_host`) et F-93 (routage des fonctions UART 10,13-10,18
vers le modem, 10,19, AUTO par défaut) ; TinyUSB 0.21 ; le menu `boot/` ; le mode vidéo 1 Hercules ; et, depuis
la **0.4.0**, **NeoDOS comme environnement résident à la place de NeoBASIC** (T-15).

## Construction (0.4.0)

`make -C firmware build STORAGE=USB` (SDK 1.5.1, TinyUSB 0.21, PicoDVI amont). L'image de NeoDOS est lue dans
`$(NEODOSDIR)build/neodos.bin` (défaut `../Neo6502Msdos/`, `make NEODOSDIR=/chemin/`) et convertie en
`firmware/common/include/data/neodos_binary.h` (`kernel/scripts/hconvert.py … neodos B800` — `C000` jusqu'à la 0.6.1, NeoDOS 0.14.0 a descendu sa base, ADR-004 de Neo6502Msdos) ; même chose pour
l'émulateur `neo` (`make -C emulator elinux`). Le dépôt Neo6502Basic n'est plus nécessaire au firmware ni à `neo` ;
`BASICDIR` ne sert qu'aux cibles `examples/` et `release/` de l'amont.

Bannière : `Trinity Firmware: v0.0.1` (tag `trinity-v0.0.1` ; entre deux tags : `v0.0.1-N-gXXXXXXX`).
**Ordre à respecter pour une livraison** : commit, **puis tag**, **puis** `make -C firmware build`, **puis** copie de
l'UF2 dans `~/neo-carte/`. La bannière est tirée de `git describe` **au moment de la compilation** : compiler avant de
taguer produit une image qui affiche la version précédente (c'est arrivé aux 0.10.12 et 0.11.3). Et comme T-48 montre
que le comportement carte dépend du placement du code, recompiler après coup donne un **binaire différent** : ce n'est
pas un détail cosmétique. Compilation : comme l'amont
(`make -C firmware build STORAGE=USB`, SDK 1.5.1, TinyUSB 0.16.0, PicoDVI amont non modifié).

## Budget mémoire (T-13)

`make -C firmware size` (appelé par `build`) affiche `.text/.rodata/.data/.bss` et **échoue si `.data` + `.bss` + vecteurs
dépasse `RAM_LIMIT`** (230 000 o par défaut) sur les 262 144 o de SRAM principale (les piles de core 0 sont dans les
2 × 4 Ko de scratch ; `core1_stack` 2 Ko est dans `.bss`). Ce qui reste est le tas (`malloc`, FatFs, TinyUSB).

| Version (USB) | .text | .rodata | .data | .bss | RAM occupée | Libres (tas) | UF2 |
|---|---|---|---|---|---|---|---|
| Morpheus amont `dc70908` | — | — | — | 207 596 (Berkeley) | — | — | 370 176 |
| Trinity 0.3.0 | 126 112 | 60 788 | 17 920 | 212 488 | 230 600 | 31 544 | 413 696 |
| Trinity 0.3.1 | 117 696 | 57 440 | 13 828 | 211 000 | **225 020** | **37 124** | 379 904 |
| Trinity 0.4.0 | 117 448 | 48 312 | 13 828 | 211 000 | 225 020 | 37 124 | 360 960 |

Règle : une nouvelle fonctionnalité prend sa mémoire dans `graphicsMemory` (76 800) / `gfxObjectMemory` (32 768) /
`cpuMemory` (65 536), jamais dans un nouveau tableau `static` (`docs/BACKLOG.md`, T-13).

## Versions

- **0.16.121** (2026-12-27, tag `trinity-v0.16.121`, tests `neo` ; **émulateur seulement**, aucune image publiée ni flashée) — **T-171 : `neo` joue les notes à la bonne vitesse** : le gestionnaire de son avance à 50 Hz comme sur la carte, et non plus à chaque trame (60 Hz, 1,2 fois trop vite). Test `tests/api/sndtick`.
- **0.16.120** (2026-12-19, tag `trinity-v0.16.120`, tests PC et `neo` ; **émulateurs seulement**, aucune image publiée ni flashée) — **T-170 : `MixTextPixel` ne lit plus hors de son masque** pour les lignes 200 à 239 du mode 4 (`neo` et Phosphoneo pouvaient y dessiner un contenu indéterminé). Test `make test-mixed-bornes`.
- **0.16.119** (2026-12-02, tag `trinity-v0.16.119`, image `~/neo-carte/trinity-0.16.119-USB.{uf2,elf}` ; tests PC et `neo` seulement, **non essayée sur carte ni sur un clavier allemand**, non publiée sur Prophet) — **T-169 : clavier allemand** : `de.locale` définit enfin ä ö ü ß Ä Ö Ü, ° § ´ (leurs lignes étaient en commentaire dans la table amont), AltGr+`<` = `|`, AltGr ² ³ µ. **T-134 point 2 : locale mémorisée** : `1,6` l'écrit dans le secteur de réglages (offset 40, seulement si elle change), elle est réappliquée au démarrage sans message. RAM 236 292 o (limite 236 300). Tests : `delocale` (22 touches HID avec Maj/AltGr, crochet `hid:` étendu à `MM/SC`) et `localesave` ; `make test-api` complet. Table « de » jamais relue sur un vrai clavier : à faire essayer.
  **Comportement voulu (décision bmarty, 2026-12-02)** : tout appel `1,6 Set Locale` (NeoDOS `LOCALE`, NeoBASIC `LOCALE`, un programme) change aussi la locale mémorisée, comme `1,24` pour le fuseau ; une locale inconnue (erreur 1) ne change rien. Point 3 de T-134 (choix au démarrage) abandonné.
- **0.16.118** (2026-11-27, tests PC et `neo` ; essayé sur carte : 7 reprises sur 7 par pannes provoquées, **mais reprise ratée sur la première panne spontanée**, voir T-168) — **T-168 : une clé USB qui ne répond plus est redétectée** : après un délai dépassé ou un transfert raté, son port du hub est réinitialisé et elle est énumérée à nouveau, comme après un branchement ; le volume reste monté (répertoire courant, fichiers ouverts) si la même clé revient à la même adresse en moins de 3 s, sinon elle est démontée. L'accès en cours échoue toujours. Remplace la réinitialisation Mass Storage de la 0.16.117, en échec sur carte. Nouveau correctif `firmware/patches/tinyusb-hub-replug.diff` (à appliquer par `apply-tinyusb.sh`). RAM +8 octets (236 292, limite 236 300). `make test-hub` ajouté, `make test-recovery` réécrit.
- **0.16.117** (2026-11-26, tests PC et `neo` ; essayé sur carte le 2026-11-26 : **la réinitialisation échoue**, lecteur toujours bloqué, voir T-168) — **T-168 : réinitialisation de la clé USB après un délai dépassé ou un transfert raté** (but : lecteur non bloqué, **non atteint sur carte**) : la commande est abandonnée et la clé doit être réinitialisée (norme Mass Storage Bulk-Only) ; l'accès en cours échoue, les suivants repartent. Nouveau correctif `firmware/patches/tinyusb-msc-recovery.diff`. RAM +20 octets (236 284, limite 236 300). `make test-recovery` ajouté.
- **0.16.116** (2026-11-25, tests PC et `neo` ; essayé sur carte par erreur provoquée : « Error 49 » au lieu du gel, clé inutilisable ensuite jusqu'au redémarrage, T-168) — **T-167 : une erreur de séquence USB ne fige plus la machine** : le `panic("Data Seq Error")` de TinyUSB (vu deux fois sur carte en 0.16.115) est remplacé par un transfert en échec, et la classe MSC rend en échec toute commande dont un transfert a raté (elle pouvait l'annoncer réussie). Nouveau correctif `firmware/patches/tinyusb-data-seq.diff`, à appliquer à la TinyUSB dédiée par `apply-tinyusb.sh`. RAM +4 octets (236 264, limite 236 300). `make test-msc` ajouté ; `test-fonctions`, `test-noms` et `test-grappes` réparés (liste de référence et `ffsystem.c`).
- **0.16.113** (2026-11-23, mesuré sur carte) — **zoom des sprites plus rapide** : la division entière par l'échelle à chaque pixel (`_SPRPixFull`) est remplacée par un décalage (×2, ×4) ou une multiplication par l'inverse (×3). Six sprites 24 × 32 en ×2 : 181 → 117 cs en OU exclusif, 157 → 106 cs en octet entier (budget 200 cs). Aucun changement d'interface ; `sprzoom`, `sprfg`, `sprmany`, `sprbyte` identiques ; RAM statique inchangée (234 204 o).
- **0.16.115** (2026-11-24, testé dans `neo` et sur carte ; aspect de l'écran à confirmer) — **mode 4 mixte** (T-165, demande de la session Ozmoo) : graphisme du mode 0 (320 × 240 × 256) et grille de texte 80 × 25 en cellules 8 × 8, chaque cellule montrant son texte **ou** le graphisme (5,44, 4 segments par rangée au plus ; 5,45 défilement d'un rectangle ; 5,13 à 5,15 et 5,32 en mode 4 ; grille en page `$91` de 12,2 / 12,3 et dans la banque RAM `$80`) ; 41,2 avec couleur de base (bit 4, P8). RAM statique 236 260 o (+2 056). Test `mixed` identique dans `neo` et sur carte.
- **0.16.114** (2026-11-24, essayé dans `neo` et sur carte avec les fichiers d'essai) — **groupe 41, images Infocom v6** (T-164, demande de la session Ozmoo) : 41,1 donne la taille d'une image d'un fichier `.EG1` / `.MG1` ouvert, 41,2 la décode (LZW lu par morceaux dans le fichier, table de 7 676 o prise dans le tas pendant l'appel) et la dessine en mode 2 avec moitié de largeur, transparence, palette MG1 ou couleurs EGA ; découpe à l'écran. RAM statique inchangée (234 204 o). Test `infopic` identique au décodeur de référence, et sur carte identique à `neo` (320 × 200 en 14 cs, tas libre 16 232 o) ; vrais fichiers `ZORK0.EG1` et `JOURNEY.MG1` essayés dans `neo` (hors dépôt).
- **0.16.112** (2026-11-23, `sprzoom`, `sprmany`, `sprfg` et `perfspr` essayés sur carte) — **T-160 : zoom entier des sprites** (bits 2-3 de l'octet de retournement de 6,2 : ×1 à ×4) et **T-161 : 6,12 Sprite Rectangle Collision, 6,13 Sprite Move Many** (plan de mise à niveau des sprites, demande Spellbinder). Tests `tests/api/sprzoom.asm` (24 lignes) et `sprmany.asm` (13 lignes), chacun avec contre-essai ; `test-api`, `test-toolbox`, `test-fonctions` (302), `test-coeur1` OK ; RAM statique 234 204 o (+68, limite 234 400). Zoom entier seulement, tracé pixel par pixel ; sur carte, `perfspr` 138 → 158 cs au pire (budget 200) ; zoom ×2 de 6 sprites 24 × 32 : 181 cs en OU exclusif (budget 200) ; 6,13 : gain d'environ 2 cs pour 100 trames (`perfmany`).
- **0.16.111** (2026-11-23, compilée, `sprfg` essayé sur carte) — **T-159 : 6,11 Sprite Foreground** (plan de mise à niveau des sprites, demande Spellbinder) : en mode octet entier (6,6 = 2), un octet de fond ≥ seuil n'est pas écrasé par un pixel de sprite, donc un décor peut passer devant un sprite. Test `tests/api/sprfg.asm` (+ contre-essai) ; RAM statique 234 136 o (+16, limite 234 400), `test-coeur1` OK. `sprfg` joué sur la carte (RP3Sonde, 2026-11-23) : lignes A à H identiques à l'attendu ; autres suites non rejouées sur carte ; coût non mesuré.
- **0.16.110** (2026-11-20, compilée, non essayée sur carte) — **T-155 : RAM statique −1 016 octets** (235 136 → 234 120, tas libre 28 024 o, `RAM_LIMIT` 234 400) : réservation à l'usage dans le tas de `paramData` (commandes `*` du MOS, 256 o, erreur 1 si le tas manque), `sBuffer` (liaison série, 256 o, message « no memory ») et du tampon de nom long de FatFs (`FF_USE_LFN` 3, 512 o, alloué à chaque appel FatFs). **Non essayé** : aucun test ne couvre les commandes `*` ni la liaison série ; FatFs n'est pas dans l'émulateur ; à essayer sur carte (noms longs, listage d'un dossier, `*` commandes), tas faible compris.
- **0.16.109** (2026-11-20, compilée, non essayée sur carte) — **T-154 : RAM statique −944 octets** (236 080 → 235 136, tas libre 27 008 o, `RAM_LIMIT` 235 400) : les groupes 7 (manettes), 8 (son), 11 (souris) et 12 (blitter) rejoignent `DSPRare` en flash (`DSPHandler` 4 596 → 3 648 o). Restent en RAM les groupes 1, 2, 4, 5, 6 (appelés en boucle). **Non mesuré** : vitesse de ces appels sur carte, en particulier 8,x et 12,x ; placement du code changé (T-48) : à essayer sur carte.
- **0.16.108** (2026-11-20, compilée, non essayée sur carte) — **T-153 : RAM statique −2 480 octets** (238 560 → 236 080, tas libre 26 064 o, `RAM_LIMIT` 236 300) : les groupes rares 3 (fichiers), 9 (tortue), 10 (UExt), 13 (éditeur) et 14 (CDC) sont dispatchés par `DSPRare`, en flash, et plus par la copie en RAM de `DSPHandler` (7 080 → 4 596 o). Comportement inchangé attendu. **Non mesuré** : le coût en vitesse de ces appels (`cmdMaxUs`, T-50) ; **le placement du code change (T-48) : à essayer sur carte avant tout usage**.
- **0.16.107** (2026-11-19, non essayée sur carte) — **T-152 : RAM statique −1 640 octets** (240 200 → 238 560, tas libre 23 584 o, `RAM_LIMIT` 238 800) : `__atexit0` retiré, tampon de ligne de `TMPDrawTileMap` sur le tas par appel, `currentPalette` réduite à 256 o de bits bas (`RNDGetPalette`). Comportement inchangé attendu ; tuiles empaquetées et palette à rejouer sur carte.
- **0.16.106** (2026-11-19, compilée, UF2 dans `~/neo-carte/trinity-0.16.106-USB.uf2`, non flashée ni essayée sur carte ; **RAM 240200 sur 240200 : plus aucune marge, le prochain ajout en RAM doit libérer de la place**) — **T-149 : lecture de la locale clavier** (suite de D-07 de NeoWin). **1,28 Get Locale** (P0,P1 = les deux lettres majuscules, 0,0 si aucune) ; **1,6 rend l'erreur 1 si la locale est inconnue**. Test `locale` ; fonctions.txt 299.
- **0.16.105** (2026-11-19, **compilée, UF2 dans `~/neo-carte/trinity-0.16.105-USB.uf2`, non flashée ni essayée sur carte** ; RAM 240196 sur 240200) — **T-148 : raccourcis clavier dans les menus** (demande NeoWin D-07). Dans le texte d'un article, une tabulation (9) sépare le libellé du raccourci, dessiné aligné à droite ; **35,11 Menu Shortcut** (P0 code de touche, P1 modificateurs) rend 2, le menu et l'article pour un « Ctrl+X » (lettre ou chiffre) d'un article actif ; descripteurs inchangés ; test `menushort` ; fonctions.txt 298. **T-147** : test `renomdos`, le renommage 3,12 d'un dossier à l'autre marche dans `neo` (pas essayé sur carte). Tickets ouverts : T-149 (lire la locale), T-150 (préférences en flash), T-151 (vitesse de souris).
- **0.16.104** (2026-11-16, **essayée sur carte le 2026-11-16** : flashée par RP3Sonde, démarrage NeoDOS normal, `sprbyte` joué sur la carte, journal relu par SWD identique à `sprbyte.expected`) — **T-146 : sprites « octet entier avec sauvegarde » pour un fond 8 bits** (demande NeoWoW D-01). 6,6 = 2 : le firmware sauvegarde les octets sous chaque sprite dans une zone de la page `$90` fixée par le programme (nouvelle fonction **6,9**), écrit les pixels non nuls sur l'octet entier (couleur 0-255 par la table de 6,7, 1-15 pour les images classiques) et les remet à l'effacement ; plus petit numéro devant, groupe de sprites qui se touchent restauré puis redessiné ; **6,10** « fond redessiné » refait les sauvegardes après une copie du programme ; erreur 3 sans place dans la zone. En mode 2, groupe 5 et effacement d'écran n'épargnent plus les 4 bits hauts ; 6,1 remet le fond. Test `tests/api/sprbyte` + contre-essai ; `sprmode1` A teste désormais le mode 3 refusé ; `fonctions.txt` 297 fonctions. `RAM_LIMIT` 239 640 → 240 200 (RAM 240 196, tas libre 21 948 o). Doc : `docs/SPRITES-MODE0.md` § 7. **Non mesuré** : coût sur la carte.
- **0.16.103** (2026-11-13, **compilée, NON essayée sur carte** : bmarty n'a pas de module WiFi UEXT ; à valider par l'utilisateur du module Olimex) — **T-145 : le port de debug (UEXT, `uart0`, GPIO 28/29) est muet et sourd au démarrage**. Retour Olimex (forum, sujet « Prophet server for the Neo6502 », Ralf, Trinity 0.16.69) : avec le module UART MOD-WIFI-ESP8266 branché, flot de messages d'erreur et fichiers parasites (« ER », « ROR »). Cause lue dans le code : le port de debug émettait la télémétrie et l'écho console à 115 200 bauds sur l'UEXT, le module AT répondait `ERROR`, et `DBGPoll` poussait tout octet reçu dans la file clavier (boucle module → clavier → NeoDOS → module). Le port ne parle et n'écoute plus qu'après avoir reçu `!!DBG` (les quatre derniers octets `!DBG`) ; `firmware/scripts/neoterm.py` envoie ce réveil lui-même, sous picocom il faut le taper. Les outils par sonde (SWD) ne sont pas concernés. `RAM_LIMIT` 239 600 → 239 640 (RAM 239 616, tas libre 22 528 o). `test-coeur1` OK. **Non éprouvé** : le module Olimex lui-même, le client réseau de bocianu (115 200 8N1, AT) avec ce build. Le module n'est toujours pas géré comme modem par Trinity : seul le CDC USB l'est.
- **0.16.102** (2026-11-10, **essayé sur carte par RP3Sonde : mesures avant/après, octets vérifiés**) — **T-144 : lecture des grappes contiguës en un seul transfert USB** (proposition de Neo6502AigleDorEngine). `f_read` de FatFs bornait chaque lecture directe à la fin de la grappe : une transaction USB (≈ 6 ms) par grappe de 4 Ko. Il continue maintenant dans le même `disk_read` tant que la grappe suivante est contiguë, jusqu'à 128 secteurs (`FF_TRINITY_RUN`, `ffconf.h`). Sur la carte, un 3,27 de 64 000 o passe de 167 à 83 ms (position alignée) et de 190 à 100 ms (non alignée) ; une suite d'appels d'une grappe chacun ne gagne rien (167 ms). Octets d'une lecture de 64 000 o identiques à ceux de 16 lectures de 4 000 o (`grcheck`, avec contre-essai). Test PC `make test-grappes` (FAT16 et FAT32, contigu et fragmenté) et contre-essai `make test-grappes-ancien` ; outils carte `perfread`, `grcheck`. Suites API 50, toolbox 17, `test-noms`, `test-coeur1` OK, RAM statique inchangée. **Non éprouvé** : `neotests.py` sur carte, autres clés, hub, fichiers fragmentés sur la carte.
- **0.16.101** (2026-11-10, **essayé sur carte par RP3Sonde : `blitstr` identique à neo, durées mesurées par `PERFSTR`**) — **T-143 : copie étirée du blitter** (demande Neo6502Tyrann D-01, textures de murs en perspective). Bit d'action `$80` de 12,3, combinable avec copie, masque, plein, traduction et traduction masquée : la source (hauteur × largeur en valeurs) est dessinée au plus proche voisin sur la hauteur (octet 9) × largeur (10-11) de la zone **cible**, ignorées jusqu'ici ; agrandir et réduire ; sources 0-2, cibles 0, 3, 4, 5, 6, pas négatif admis ; erreur 1 pour une taille nulle, une action de base inconnue ou une ligne hors de sa zone. Mesuré sur carte (100 appels) : texture 64 × 64 de `$90` vers 179 × 143 en mode 0 = 1,5-1,6 ms (copie), 1,9-2,0 ms (masque), 1,8-1,9 ms (traduction), 2,2-2,3 ms (traduction masquée) ; 53 × 43 = 0,1-0,2 ms (deux passes, la seconde sur l'UF2 du tag, `~/neo-carte/trinity-0.16.101-USB.uf2`, sha256 `1a0a677d45747d67…`). Un ancien firmware ne dessine rien et rend 0 (cible 0, 3, 4) ou rend 1 (cible 5, 6) : lire la version par 1,11. Test `blitstr` (API, +1, contre-essai en échec sur le `neo` de la 0.16.100) ; outil carte `perfstr`. Suites API 50, toolbox 17, fonctions 295, `test-coeur1` OK ; RAM statique inchangée (239 564 o). **Non essayé** : cibles 3-6 et sources en banque sur la carte, rendu vu à l'œil.
- **0.16.100** (2026-11-10, **essayé sur carte par RP3Sonde : avant/après identiques à neo, `CREATE2 02` / `ROPEN3 02` avant, `00` après, et plus de fuite d'un lancement au suivant**) — **T-142 : le groupe 40 et les ressources ne laissent plus un canal de fichier ouvert.** `DBReset` et `RSReset` oubliaient le numéro de canal sans fermer le fichier : un programme qui se terminait sans 40,3 Close (ou 38,2) laissait son canal ouvert, et sur la carte (FatFs) le Create / Open suivant sur ce canal rendait l'erreur 2 (constat de la session Neo6502Chess avec la 0.16.98). Les deux fonctions ferment maintenant le canal ouvert, `DBClose` et `RSClose` passent par elles. Test `chreset` (toolbox, +1) : base et ressources ouvertes, 32,19, puis 3,5 sur les deux canaux (erreur `$15` au lieu de `00`) et Create / 38,1 sans fermeture. Suites toolbox 17 et API 49 OK, RAM inchangée (239 564 o). **Non éprouvé** : hub USB, plusieurs clés avec une base ouverte.
- **0.16.99** (2026-11-10, **essayé sur carte par RP3Sonde avec deux clés au démarrage : `currentVolume` = 0 relevé par SWD et invite `A:\>` après `VER`**) — **T-141 : la deuxième clé ne devient plus le lecteur courant.** `usb_storage.cpp` testait `f_getcwd(s, 2)` pour savoir s'il n'y avait « pas encore de lecteur courant » ; avec 2 caractères FatFs (`ff.c`, `FF_VOLUMES` 4, ID numériques) échoue toujours (il faut « 0:/ » + NUL = 4), donc chaque clé montée devenait le lecteur courant et la dernière gagnait (invite `B:\>` au démarrage à 2 clés). Tampon de 4. RAM inchangée (239 564 o). **Non essayé** : une seule clé, branchement à chaud d'une clé, retrait puis rebranchement du lecteur 0.
- **0.16.98** (2026-11-10, **essayé sur carte par RP3Sonde : journal de `rambank` identique à celui de neo, sauf la banque 0 en flash déjà écrite sur la carte**) — **T-124 : banque RAM `$80`** (demande bmarty « ok go SRAM », qui revient sur la décision du 2026-10-08) : 8 Ko de SRAM (`.bss`) servis par 1,18 Select Bank, 1,22 Write Bank (simple copie : ni flash, ni écran noir, ni usure) et 1,26 Bank Checksum ; lit `$FF` tant qu'elle n'est pas écrite, perdue à la coupure du courant, conservée d'un programme à l'autre (vérifié sur carte : `RAM0 00 41 5A` au second lancement) ; pas une page blitter ; `BANK_COUNT` reste 32 (la banque 32 reste refusée). Test API `rambank` (+1), suites API et toolbox OK. **Coût : `RAM_LIMIT` 237 060 → 239 600** (RAM 239 564, tas libre 22 580 o, marge ≈ 7,2 Ko sur le pic 15 380 o de T-79). `DIAG_UP_CHUNK` 8 192 → 4 096 (dépôt de fichier par la sonde) : avec 8 192 le `malloc` échouait et le firmware paniquait (relevé par SWD). **Modem picowifi essayé le 2026-11-10 : `CLOCKSYNC.NEO` → `SYNC 00` l'invite revient (le blocage constaté venait d'un vieux binaire de test, pas du firmware) ; essai de charge 9/9 programmes, libre réel min 10 832 o ; tas libre réel 10 872 o avec 1 comme avec 2 clés (alerte précédente retirée, voir T-124). Non éprouvé** : hub USB, plusieurs clés, charge longue avec la banque (tas libre d'un seul tenant mesuré par SWD le 2026-11-10 : 10 872 o sur 22 576, stable après des accès fichiers et banque ; pic en charge non mesuré).
- **0.16.97** (2026-11-09, **essayé sur carte par RP3Sonde : le journal de `db.asm` est identique à celui de neo, vitesse non mesurée**) — **Groupe toolbox 40 Database (T-138).** Base à enregistrements de longueur fixe sur le stockage (format ND1), jamais en mémoire : 40,1 Create, 40,2 Open, 40,3 Close, 40,4 Info, 40,5 Read (enregistrement déposé directement dans une page mémoire, comme 3,27), 40,6 Update, 40,7 Append, 40,8 Delete (logique), 40,9 Search (séquentiel sur un champ). Nouvelle `FISWriteFileHandleBuffer` (carte et émulateur). Test `tests/toolbox/db.asm`. RAM 231 372. Le groupe 39 étant déjà pris par AGI (T-107), la base est le **40**. Index trié et lecture par clé : lots suivants.
- **0.16.96** (2026-11-08, **essai sur carte sans effet sur les manettes**) — **Correctif TinyUSB #4173 (T-137).** Un point libéré gardait son numéro de slot d'interruption et pouvait capter les paquets du périphérique suivant sur ce slot (`hcd_rp2040.c`, patch `firmware/patches/tinyusb-int-ep-stale-num.diff`). Les manettes DS4 restent muettes : elles répondent NAK en permanence (mesuré par SWD). RAM inchangée (231 368).
- **0.16.95** (2026-11-07, **à valider sur carte**) — **Manettes USB : débranchement et rebranchement (T-136).** `GamepadController::remove` n'était appelé nulle part : une manette débranchée restait comptée par 7,2, et son rebranchement, qui reprend la même adresse USB, était refusé (`insert` sur une clé existante) avec le message trompeur `No driver found for 054C09CC` alors que le pilote existe. `tuh_hid_umount_cb` retire désormais la manette et `add` remplace l'entrée. Cause observée sur le clone de PS4 de bmarty ; **non essayé sur carte**. RAM inchangée (231 368).
- **0.16.94** (2026-10-29, **à valider sur carte**) — **NeoDOS 0.34.0 embarqué : commande `LOCALE xx` (T-134, point 1).**
  Aucun changement du firmware lui-même : seule l'image de NeoDOS (`neodos_binary.h`, issue de
  `~/Neo6502Msdos/build/neodos.bin`) change. `LOCALE de` choisit le clavier allemand (idem `fr us gb it sw fi ch fm`) par
  `1,6` ; sans argument ou avec autre chose que deux lettres : message d'usage ; code inconnu : `ERRORLEVEL` 1 (NeoDOS `87ca7ea`, 11 092 octets). Non mémorisé (points 2 et 3 de T-134 non
  lancés). Test `timezone` corrigé : il jugeait la zone de Paris sur l'horloge du PC (échec depuis la fin de l'heure d'été, 2026-10-25) ; `make test-api` 47/47. Validé seulement dans Phosphoneo (test `57_locale` de NeoDOS) ; clavier réel, `ä ö ü ß` non vérifiés.

- **0.16.93** (2026-10-13) — **34,9 Set Window Title ne dessine plus par-dessus les fenêtres de devant (T-133, D-06 de
  NeoWin, option b choisie par bmarty).** Le cadre (bordure et barre de titre) d'une fenêtre recouverte était redessiné en
  entier, par-dessus les fenêtres placées devant elle (vu par NeoWin dans Phosphoneo). `WMSetTitle` calcule maintenant ses
  parties visibles — le rectangle du cadre moins les cadres des fenêtres visibles au-dessus, au plus 32 morceaux — et
  dessine le cadre une fois par morceau, avec ce morceau pour découpage ; au-delà de 32 morceaux rien n'est dessiné (le
  nouveau titre apparaît quand la fenêtre passe devant). Test toolbox `wmtitle` (Alpha derrière Beta, nouveau titre
  d'Alpha : la zone de Beta inchangée, la partie visible de la barre d'Alpha changée) ; contre-essai : l'ancien code
  abîme Beta. `make test-toolbox` 15/15, `test-api` 47/47.

- **0.16.92** (2026-10-13) — **Dessin rapide des modes compacts (T-132, pistes P2 et P3 de l'étude).** Modes 1 et 2 : les
  lignes horizontales et verticales des rectangles (pleins et vides) écrivent un octet à la fois (deux pixels en mode 2,
  jusqu'à huit en mode 1, demi-octets et bits des bords à part) au lieu d'un `GFXPlotPixel` par pixel (lecture + écriture
  par un aiguillage) ; les lignes purement horizontales et verticales du traceur (`GFXFastLine` : rangées des ellipses
  pleines…) prennent le même chemin, dans tous les modes ; les glyphes de la console (modes 1 et 2) sont écrits dans la
  ligne directement, l'adresse calculée une fois par rangée. **Mêmes pixels** : test API `fastdraw` (15 formes, XOR
  compris, et du texte en couleur, dans les modes 0, 1 et 2 ; sommes de Fletcher de la mémoire vidéo égales à celles de
  la 0.16.91 ; deux mutations détectées). Gain estimé par l'étude (×50 à ×100 sur les remplissages, moins sur le texte) ;
  **mesure carte à faire** avec l'outil `PERFDRAW.NEO` (`tests/api/outils/perfdraw.asm`, 0.16.91 contre 0.16.92).

- **0.16.91** (2026-10-12) — **Dessin au bord de l'écran (T-132, défauts relevés par l'étude, reproduits par un test).**
  (1) 5,7 Draw Image à l'échelle 1 posait ses pixels sans contrôle (`GFXPlotPixel`) : une image qui dépasse à droite
  rebouclait sur la ligne suivante, et une image au-dessus ou au-dessous de l'écran écrivait hors de la mémoire vidéo (sur
  la carte, `gfxObjectMemory` la précède) ; elle passe par `GFXPlotPixelChecked`, comme aux autres échelles par le
  rectangle. (2) `GFXFastLine` rejetait toute ligne dont une extrémité sortait de l'écran (5,2 de (-10,50) à (100,50) ne
  traçait rien, les rangées d'une ellipse pleine qui déborde disparaissaient) : la ligne est maintenant **découpée** au
  bord (Cohen-Sutherland, intersections entières) et sa partie visible tracée. **Changement visible** pour les programmes :
  ces lignes et ellipses apparaissent désormais, coupées au bord. Le point d'arrivée d'une ligne reste non tracé, comme
  toujours, sauf s'il a été ramené au bord par le découpage. Test API `clipimg` (image à droite, image au-dessus, ligne
  coupée à gauche et à droite) ; contre-essai : la 0.16.90 échoue. La corruption au-dessus de l'écran n'est pas visible
  dans `neo` (autre rangement des tableaux), seulement déduite pour la carte. **Carte (flash SWD, 2026-10-12)** :
  `neotests` 30/31 (`fdate` : horloge) ; ont aussi tourné sur cette version : `AUTOEXEC.BAT` de NeoDOS (PATH \BIN,
  accueil), et la validation NeoBASIC US-15 (`vmode3.bas`, `tortue3.bas` : « stable, couleurs ok », « carré jaune ok » ;
  un « E » parasite en tête de trois lignes de `vmode3.bas`, écrit par le programme, signalé à NeoBASIC).

- **0.16.90** (2026-10-12) — **RAM −2 352 octets et profondeur des piles (T-132, pistes M1 et « piles » de l'étude
  `docs/ETUDE-PERF-MEMOIRE-2026-10-12.md`).** `dispatch.cpp` compilé en `-mlong-calls` : `DSPHandler`, en RAM, appelait
  les fonctions de l'API en flash par 206 relais de 16 octets ajoutés en RAM par l'éditeur de liens ; il charge
  maintenant l'adresse. RAM 233 720 → **231 368** (marge sous `RAM_LIMIT` 3 340 → 5 692), relais en RAM 239 → 32 ;
  `CPUExecute` (boucle du bus) a les mêmes instructions (seules les adresses du pool de littéraux changent).
  Piles : aucune n'a de garde ; au démarrage, avant le cœur 1, `stacks.cpp` remplit d'un motif la pile du cœur 0 et sa
  marge (scratch_y entier) et celle du cœur 1 (scratch_x après les encodeurs) ; 5,42 sélecteurs 10 et 11 rendent la
  plus grande profondeur atteinte depuis la mise sous tension (octets ; 2 048 réservés chacune). NeoDOS **0.33.0**
  (mode 3 : `MODE`, `EDIT` à la taille de 5,10). **Carte (flash SWD, 2026-10-12)** : `neotests` 30/31 (`fdate` : horloge
  non remise après coupure secteur, T-93) ; piles après les 31 tests : **cœur 0 1 212 octets, cœur 1 300** (sur 2 048) ;
  recette NeoDOS d'`EDIT` en mode 3 réussie (mise en page 80 × 25, défilements, ligne > 80 colonnes, retour d'un
  programme en mode 3, vitesse égale au mode 0, bmarty : « vitesse acceptable »).

- **0.16.89** (2026-10-12) — **Mode 3 : écriture directe dans la grille (T-131, interface de NeoBBS D-01).** 5,13 Text
  Write (chaîne à longueur à (x, y) avec un attribut papier << 4 | encre, entrées 0-15 de la palette ; chaque octet est un
  glyphe CP437, codes $00-$1F et $80-$FF compris, sans transcription ; coupée en fin de rangée), 5,14 Text Scroll
  (rangées haut-bas, nombre signé : positif vers le haut, rangées libérées remplies d'espaces dans un attribut), 5,15
  Text Clear (rectangle d'espaces dans un attribut). Erreur hors du mode 3 ou hors 80 × 25. Elles ne passent pas par la
  console (sa mémoire est inchangée). La grille gagne un tableau d'attributs (2 000 octets à $80:1388), référence des
  plans de couleur : 5,32 recolore aussi ce qu'elles ont écrit. Test API `text3` (écriture coupée, codes bruts,
  rectangle, défilements +2 et −1, refus, recoloration, refus hors du mode 3) ; contre-essai sur le `neo` de la 0.16.88
  (fonctions inconnues, grille inchangée) ; liste des fonctions : 286 (+5,13-5,15). La tortue (groupe 9) est aussi
  refusée en mode 3 (signalé par NeoBASIC : elle n'écrivait rien, faute de pixels, mais ne levait pas d'erreur).
  `make test-api` 45/45, `test-fonctions` (286), `test-coeur1` OK ; RAM 233 720 (+256).

- **0.16.88** (2026-10-12) — **Mode 3 : texte couleur 80 × 25 (T-131, demande D-01 de NeoBBS).** 5,9 P0=3 : 80 × 25 cellules
  8 × 8, 640 × 200 affichés en lignes doublées dans 640x480p60 (le texte 80 colonnes de la carte CGA), une encre et un
  papier par cellule en RGB222 (niveaux 00/55/AA/FF, les couleurs CGA/ANSI exactes), glyphes CP437 (police 8 × 8 de la
  console Linux Uni2-VGA8, domaine public, 7 glyphes dessinés ; `firmware/common/scripts/cp437font8.py`). La console
  marche comme dans les autres modes : ses 16 couleurs sont les entrées 0-15 de la palette (5,32 recolore l'écran), ses
  caractères Latin-1 $A0-$FF sont montrés par le même glyphe CP437 ou la lettre sans accent ; curseur = cellule aux
  couleurs inversées. Pas de pixels : 5,10 rend 0 bit par pixel, le dessin (5,2-5,8, 5,33, 5,36, 5,39, 5,43) et les
  sprites (6,2, 6,7) lèvent l'erreur, le pointeur de souris n'est pas dessiné ; page 0 seulement ; 2,5 et 2,21 sans
  effet. La grille (codes CP437 puis 3 plans de couleur) est en tête de la mémoire vidéo, `$80:0000` (graphicsMemory
  alignée sur 4) ; `text80.cpp` est commun à la carte et à `neo`. Carte : encodeur `tmds_encode_font_2bpp` de PicoDVI
  (BSD-3) dans scratch_x, sa table de 2 Ko et sa police recopiées après la grille. **Mesuré sur carte** (essai
  `c1086931` puis cette version) : 7 400 cycles par ligne sur 16 000, aucune ligne en retard (NeoDOS en `MODE 3`, deux
  `DIR`), « stable sans trait, lisible, curseur visible » (bmarty). L'essai en 8 × 16 lignes natives (écran rouge,
  7 934 cycles sur 8 000) a été écarté. Test API `mode3` (grille, couleurs, refus, palette, retour au mode 0), identique
  dans `neo` et sur carte ; contre-essai : la 0.16.87 refuse le mode 3. `test-coeur1` a arrêté une première version
  (accesseurs de la grille en flash appelés par le cœur 1). RAM 233 464 (+324). À venir (0.16.89) : les fonctions
  NeoBBS (chaîne à (x, y) en CP437 brut, défilement d'une zone, effacement d'un rectangle). Phosphoneo : à adapter
  (rendu 640 × 200, `RNDModeSupported` suit `GFX_MODE_COUNT`).

- **0.16.87** (2026-10-12) — **Chargement des `.neo` par blocs (T-132, piste P1 de l'étude
  `docs/ETUDE-PERF-MEMOIRE-2026-10-12.md`).** 3,2 Load File d'un exécutable `.neo` lisait chaque octet de données
  par un `f_read` (≈ 34 µs l'octet sur carte, mesure de la 0.16.41) ; les données de chaque bloc sont maintenant lues
  en une fois, directement dans la RAM du 6502 ou dans la mémoire des objets (`FISReadFileHandleBuffer`), avec les
  mêmes bornes que T-59 (ce qui tient est écrit, puis erreur si le bloc déborde). L'en-tête et le commentaire de
  chaque bloc restent lus octet par octet ; le chargeur de l'émulateur (`.neo` de la ligne de commande) est inchangé.
  Seule différence : un fichier plus court que ce qu'annonce son bloc laisse la fin du bloc intacte (l'ancienne
  boucle y répétait un octet périmé). Gain attendu ≈ ×20 sur le lancement d'un programme (estimation, **à mesurer sur
  carte**). Test API `neoload` (3 blocs dont un vers $FFFF et un commentaire de 40 caractères, sommes 16 bits ;
  référence produite par le `neo` de la 0.16.86, contre-essai : un octet de moins détecté), fichier
  `tests/api/neoload.bin` fabriqué par `tests/tools/mkneoload.py`. NeoDOS 0.32.1. `make test-api` 43/43, toolbox 14/14,
  `test-boot` 8/8, `test-snd`, `test-fonctions` (283), `test-noms`, `test-coeur1` OK. **Non essayé sur carte.**

- **0.16.86** (2026-10-12) — **Noms de fichiers en Latin-1 (T-130, demande D-03 de NeoWin).** Sur la clé, les noms
  longs sont en Unicode (`FF_LFN_UNICODE 2`, UTF-8 dans FatFs) et les noms 8.3 en CP850 ; la couche FIS convertit les
  noms Latin-1 du 6502 (écran, locale `fr`) en UTF-8 et inversement (`filenames.cpp`, carte et `neo`). « md Été » écrit
  le nom long « Été » qu'un PC lit tel quel (avant : « ╔tΘ », octets lus en CP437), et « cd été » trouve « Été » (la
  casse des lettres accentuées est ignorée sur la clé, pas dans `neo` dont l'hôte la distingue). Nom 8.3 sans accent
  (« ETE », table CP850 de FatFs). Un caractère hors Latin-1 se lit `?` : les noms déjà écrits en CP437 se lisent
  « ?t? » et ne s'ouvrent plus par leur nom (à renommer depuis un PC). Décision bmarty (« go utf8 »). Flash +1 248
  octets (ELF taguée), RAM statique inchangée. Tests : `make test-noms` (conversion, et le FatFs du firmware sur une image FAT de
  `mkfs.fat`, octets du disque compris ; contre-essai `make test-noms-ancien` : l'ancienne configuration échoue à
  « cd été », diagnostic de NeoWin vérifié), test API `noms` (dans `neo`, noms UTF-8 sur le PC contrôlés par
  `noms.fichiers` ; échec sur le `neo` de la 0.16.85). Phosphoneo doit appeler les deux fonctions dans son hôte. NeoDOS
  0.32.1. `make test-api` 42/42, toolbox 14/14, `test-boot` 8/8, `test-snd`, `test-fonctions` (283), `test-coeur1`
  OK. **Non essayé sur carte.**

- **0.16.85** (2026-10-12) — **BUG-31 de Neo6502AGI : 39,7 Add Cel To Plane garde les lignes de contrôle du plan.**
  Sur un point dont la priorité en place est 0-3, seule la couleur de l'ajout est écrite ; la ligne de contrôle reste
  (`_AGIPutPlane`, `agipic.cpp`). Observé par Neo6502AGI sur l'interpréteur d'origine sous DOSBox : Police Quest PC,
  couloir (pièce 6), `add.to.pic` sur une ligne 0 — l'original déplace ego, la ligne est toujours là ; même effet
  pièce 25. Ce que l'original fait d'autre à ces points n'est pas connu (seule la conservation est observée). Décision
  bmarty. Test `agiplan` : A5, A6, A7 rendent la ligne de contrôle (01, 03, 03) au lieu de la priorité de l'ajout
  (contre-essai : échec sur le `neo` de la 0.16.84). NeoDOS 0.32.1. `make test-api` 41/41, toolbox 14/14, `test-boot`
  8/8, `test-snd`, `test-fonctions` (283) OK. **Non essayé sur carte.**

- **0.16.84** (2026-10-11) — **BUG-26 de Neo6502AGI : sous une ligne de contrôle jusqu'au bas du plan, la priorité vaut 4
  (et non plus 15).** `AGICEL_PRIO_BAS` = 4 dans `agicel.h` (39,5 Draw Cel et 39,7 Add Cel To Plane) : quand toute la
  colonne sous un point n'est faite que de lignes de contrôle (0-3), le point est posé. Observé par Neo6502AGI sur
  l'interpréteur d'origine sous DOSBox (Police Quest PC, carte routière, pièce 10 : 20 `add.to.pic` affichés), absents
  avec 15 ; la valeur 15 était une hypothèse. Décision bmarty. Tests `agicel` (C7) et `agiplan` (A6) passés en priorité 4
  (contre-essai : échec sur le `neo` de la 0.16.83). NeoDOS 0.32.1. `make test-api` 41/41, toolbox 14/14, `test-boot`
  8/8, `test-snd`, `test-fonctions` (283) OK. **Non essayé sur carte.**

- **0.16.83** (2026-10-11) — **T-126 et T-127 : vecteurs publics `KTaskSelf` et `KTaskStop` (demandes D-01 et D-02
  de NeoWin, `~/Neo6502Windows`).** `KTaskSelf` (`$FFBE`) rend dans A le numéro de la tâche courante, X et Y préservés.
  `KTaskStop` (`$FFBB`) arrête le tick (1,12 à 0 Hz, ce qui relâche IRQB) et l'ordonnanceur (`rtActive` = 0), I=1 au
  retour : l'appelant continue seul sur sa pile, les autres tâches sont abandonnées, une IRQ ou un BRK refait un reset
  comme avant `KTaskInit` ; l'interruption de trame (F-10) n'est pas arrêtée. NeoWin n'a plus à lire `$FF11` ni à
  écrire `$FF10` (données internes, inchangées). Plus de place sous `$FF00` (13 octets, `$FEF3-$FEFF`) : les deux
  routines sont en page `$FF`, après `KBoot` (`$FF98-$FFB0`) ; la table de sauts descend à `$FFBB`, les vecteurs
  existants (`$FFC1-$FFF7`) ne bougent pas ; `$FFB1-$FFBA` reste libre (10 octets). Trois garde-fous d'assemblage
  (`.cerror`) : code principal sur le port `$FF00`, données de l'ordonnanceur sur `KBoot`, code de la page `$FF` sur la
  table (`KVectorTable`, écrit par `vectors.py`) ; chacun échoue dès qu'on le dépasse d'un octet. Test `rtos_stop`
  (contre-essai : un `KTaskStop` réduit à `sei`/`rts` donne `ACT=80 HZ=0064`). NeoDOS 0.32.1. `make test-api` 41/41,
  toolbox 14/14, `test-boot` 8/8, `test-snd`, `test-fonctions` (283) OK. **Non essayé sur carte.**

- **0.16.82** (2026-10-08) — **T-109 et T-122 : cels de vues AGI et `add.to.pic` (groupe 39, demandes de Neo6502AGI ;
  fusion de la branche `essai/agi-cels` décidée par bmarty sans les mesures sur carte prévues par FW-2).** 39,5 Draw Cel
  dessine à l'écran un cel RLE de la RAM 6502, masqué par la priorité du plan AGI (« >= », lignes de contrôle 0-3 :
  premier point plus bas, 15 au bas du plan), miroir en paramètre ; 39,6 Restore Rect recopie le plan à l'écran ;
  39,7 Add Cel To Plane écrit un cel dans le plan (couleur et priorité 4 à 15, erreur 1 pour 0-3) ; 39,8 Fill Plane
  Priority fixe la priorité d'un rectangle du plan (0 à 15, couleurs gardées). Octet 2 de l'en-tête au **format PC**
  (bit 7 miroir, bits 6-4 boucle, quartet faible = couleur transparente ; décision bmarty, vue Police Quest PC).
  `agicel.cpp` repris de Neo6502AGI (EUPL-1.2). Tests `agicel` et `agiplan` (contre-essais : ancienne lecture de la
  transparence, refus 0-3, priorité non écrite, couleur perdue par 39,8). RAM 233 140 (inchangée), NeoDOS 0.32.1.
  `make test-api` 40/40, toolbox 14/14, `test-boot`, `test-snd`, `test-coeur1`, `test-fonctions` (283) OK. Essayé
  par Neo6502AGI dans `neo` sur Police Quest (Apple II converti et PC) et King's Quest IIgs. **Non essayé sur carte** :
  durées d'un gros cel et d'un cel sur des lignes de contrôle non mesurées ; sommes du plan à vérifier (Police Quest :
  K AF EA titre, K 59 C9 commissariat).

- **Après 0.16.81** (2026-10-08, tests seulement, firmware inchangé) — **T-120 : cause trouvée.** Le blocage de
  `sndfile` venait du serveur audio du PC (PipeWire) qui, CPU saturé, cessait d'appeler le rappel son de SDL : 2/8 sous
  charge, 8/8 avec le pilote factice `dummy`. `run_neo.sh` et `run_boot.sh` lancent désormais `neo` avec
  `SDL_AUDIODRIVER=dummy` (`NEO_TEST_AUDIO=pipewire` pour le vrai) ; sous charge 20/20, contre-essai PipeWire 0/4.
  `make test-api` 38/38, toolbox 14/14, `test-boot` 8/8, `test-snd`, `test-fonctions` OK.

- **0.16.81** (2026-10-07) — **T-121 : 6,1 Sprite Reset remet aussi 6,6 et 6,8 (décision bmarty).** Sur la carte,
  NeoDOS enchaîne les programmes sans remise à zéro : un programme héritait du mode de dessin opaque (6,6 = 1) et de la
  page des images (6,8) du précédent, que 6,1 gardait (`drawMode` = 1 relevé par SWD, tests `sprimg`, `sprmode0`,
  `sprmode1` en échec sur la carte). 6,1 remet désormais 6,6 à 0 (OU exclusif) et 6,8 à `$90`, comme 1,0 et le
  démarrage. Documentation de 6,1, 6,6, 6,8 et `docs/SPRITES-MODE0.md`. Test `sprreset` (contre-essai : sur le `neo` de
  la 0.16.80, l'image vient encore de la banque et le mode reste opaque). Les trois tests de sprites gardent un
  préambule 6,1, 6,6, 6,8 pour tourner aussi sur une 0.16.80 (passe carte 0.16.80 : 29/30, `fdate` sans heure après une
  coupure du secteur). RAM 233 140 (inchangée). `make test-api` 38/38, toolbox 14/14, `test-boot`, `test-snd`,
  `test-coeur1`, `test-fonctions` OK ; une passe de `test-api` s'est arrêtée sur `sndfile` (T-120), passé ensuite 6 fois
  sur 6. **Carte** (flashée par SWD le 2026-10-07, redémarrage normal) : `neotests.py` 30/31, `sprreset` OK ; seul
  `fdate` échouait (pas d'heure après une coupure du secteur) : après `DATE`/`TIME` tapés par SWD et un nouveau dépôt
  des fichiers, **31/31** (2026-10-08).

- **0.16.80** (2026-10-07) — **T-116 : les images des sprites dans les banques en flash (demandes Neo6502AigleDor
  et Neo6502Bagman).** La RAM graphique ne peut pas grandir : il reste environ 4 Ko sous `RAM_LIMIT`, pour 32 Ko
  demandés. Les données en lecture seule vont donc dans les 32 banques de 8 Ko en flash (T-17, écrites une fois par
  1,22). Nouvelle fonction **6,8 Sprite Image Page** : les appels 6,7 suivants prennent leur image en `$90` (défaut)
  ou dans la banque n (`$A0+n`) ; la table de couleurs reste dans la RAM graphique. Gardée par 6,1, remise à `$90` par
  1,0. La flash n'est lue que par le cœur 0 pendant l'appel d'API qui dessine le sprite : jamais par le cœur 1 ni
  depuis DSPSync (règles T-44 et DSPSync). Déjà possible avant cette version : 12,3 (blitter) et 5,43 (tilemap 8 × 8)
  lisent les banques ; non couverts : 5,8 (tuiles 16 × 16) et 8,17 (le son est lu dans une interruption, et 1,22 coupe
  la lecture de la flash pendant l'écriture). RAM 233 124 → 233 140 (+16 ; symboles +25 : `DSPHandler` +8, veneer
  +16, `imagePage` +1 ; 9 octets de remplissage en moins, non attribués). Test `sprbank` (7 cas : banque, table en RAM
  graphique, fin exacte de banque, débordement, pages refusées, retour à `$90` ; contre-essai : sur le `neo` de la
  0.16.79 le sprite montre l’image de la RAM graphique). `make test-api` 37/37, toolbox 14/14, `test-boot` 8/8,
  `test-snd`, `test-coeur1`, `test-fonctions` OK. Non essayé sur carte.

- **0.16.79** (2026-10-07) — **T-118 : tilemap de tuiles 8 × 8 avec un attribut par case (demande Neo6502Bagman,
  ADR 0010).** Nouvelle fonction **5,43 Draw Tilemap 8x8**. Ses paramètres donnent l'adresse d'un descripteur de
  26 octets en RAM 6502 ; rien n'est gardé d'un appel à l'autre. Carte, tuiles et palette sont chacune dans une page au
  choix (RAM 6502, `$90`, banques). Une case occupe 2 octets : tuile 0-1023, banque de palette 0-15, retournements x et
  y. Tuiles de 1, 2, 4 ou 8 bits par pixel. Palette facultative de 16 banques (sinon couleur = banque × 2^bpp + index).
  Sortie sur l'octet entier ou sur le quartet bas (couche des sprites du mode 0 gardée), index 0 transparent au
  choix, défilement signé, fenêtre découpée à l'écran ; ce qui sort de la carte reste tel quel. Dessin pixel par pixel
  pendant l'appel d'API, jamais sur le cœur 1 ; **durée non mesurée sur carte**. `BLTGetAreaEnd` rendu public (fin
  de zone d'une page). **Défaut trouvé et corrigé avant livraison** : en insérant 5,43, j'avais effacé l'en-tête de
  5,42 (Get Bus Timing), qui avait disparu du firmware sans qu'aucun test ne le voie ; vu en comparant la RAM
  symbole par symbole. Nouveau garde-fou **`make test-fonctions`** (`tests/tools/api_fonctions.py`) : les 278
  fonctions des dispatchs générés sont comparées à `tests/api/fonctions.txt` (référence tirée de la 0.16.78, plus
  5,43) ; contre-essai : signale « 5,42 a DISPARU » sur le dispatch fautif. RAM 233 076 → 233 124 (+48 :
  `DSPHandler` +20, veneer de `TM8Draw` +16 ; 12 octets non attribués, aucun autre symbole en RAM ne change). Test API
  `tile8` (palette, quartet bas, 0 transparent, retournements, défilements x et y, 6 refus ; contre-essai : rien de
  dessiné sur le `neo` de la 0.16.78). `make test-api` 36/36, toolbox 14/14, `test-boot` 8/8, `test-snd`,
  `test-coeur1` et `test-fonctions` OK. Non essayé sur carte.

- **0.16.78** (2026-10-07) — **T-119 (seconde partie) : un fichier lu en flux sans tampon en RAM 6502 (demande
  Neo6502Bagman).** Le paramètre 7 de **8,17** prend une troisième valeur : **2** = deux moitiés dans la RAM graphique,
  jouées et rendues exactement comme celles de 8,11 (8,13, 8,14, retards comptés). Le programme recharge chaque moitié
  rendue par **3,28** directement en page `$90`, puis la déclare pleine. Les données ne passent pas par la RAM 6502, et
  le 6502 continue de tourner pendant les transferts USB (T-82). Le firmware ne lit pas le fichier lui-même : FatFs est
  en flash, et rien de ce qu'appelle la boucle du bus ne doit l'être (règle DSPSync) ; la lecture a donc lieu pendant
  un appel d'API. Le paramètre 7 vaut 0 (une fois), 1 (boucle) ou 2 ; au-delà, erreur (en 0.16.77, seul son bit 0
  comptait). RAM 233 092 → 233 076 (−16 : `DSPHandler` −4 ; aucun autre symbole en RAM ne change, les 12 autres octets
  ne sont pas attribués). `test-snd` : 9 cas de plus (contre-essais détectés : seconde moitié non marquée pleine au
  départ, taille du tampon contrôlée sur une seule moitié). Nouveau test API `sndfile` : 1 024 octets de `readpaged.bin`
  joués en flux (2 moitiés de 128 au départ, puis 6 recharges dans l'ordre 0, 1, 0, 1…) ; contre-essai : bloqué sur le
  `neo` de la 0.16.77. `make test-api` 35/35, toolbox 14/14, `test-boot` 8/8, `test-coeur1` OK. Non essayé sur
  carte, rien d’entendu.

- **0.16.77** (2026-10-07) — **T-119 (première partie) : flux PCM depuis la RAM graphique (demande Neo6502Bagman).**
  Nouvelle fonction **8,17 Stream Start Graphics** : un échantillon 8 bits non signé pris dans la RAM graphique
  (adresse, longueur, cadence, volume 0-100), joué une fois ou en boucle (bit 0 du paramètre 7), mélangé aux quatre
  canaux comme le flux de 8,11. Le 6502 n'a rien à faire : 8,13 rend `$80` pendant la lecture, puis 0 à la fin d'une
  lecture unique ; 8,14 est refusé ; 8,12 et 8,1 l'arrêtent ; 8,17 remplace un flux 8,11 en cours, et inversement. La
  boucle interpole du dernier échantillon vers le premier. La lecture depuis un fichier, seconde moitié de T-119, reste
  à faire. RAM 232 944 → 233 092 (+148 : `DSPHandler` +76 pour l'entrée 8,17, interruption `SNDGetNextSample` +52,
  structure `stream` +4, veneer +16 ; comparé symbole par symbole au binaire de la 0.16.76). `test-snd` : 17 cas de plus
  (contre-essais : boucle sans interpolation, boucle qui s'arrête, lecture dans la RAM du 6502, tous détectés). Test API
  `sndgfx` (8 lignes ; contre-essai : échoue sur le `neo` de la 0.16.76). `make test-api` 34/34, toolbox 14/14,
  `test-boot` 8/8, `test-coeur1` OK. Non essayé sur carte, rien d’entendu.

- **0.16.76** (2026-10-07) — **T-113 : images de sprites libres et palette par sprite (demandes Neo6502AigleDor et
  Neo6502Bagman).** Nouvelle fonction **6,7 Sprite Set Image** : image prise à une adresse de la RAM graphique, largeur
  et hauteur de 1 à 255, 1, 2, 4 ou 8 bits par pixel, table de couleurs de 2^bpp octets par sprite (`$FFFF` = aucune).
  0 est transparent ; la couche des sprites garde les 4 bits bas de la couleur. Un sprite placé garde son ancre ; 6,2
  avec un numéro d'image revient aux images classiques, qui gardent le tracé rapide de l'amont. Marche en OU exclusif
  et en mode opaque (0.16.74). Les nouveaux champs prennent le bourrage de `SPRITE_INTERNAL` (`static_assert` : 24
  octets) : le tableau des sprites reste à 3 072 octets. RAM 232 912 → 232 944 (+32 : entrée 6,7 de `DSPHandler`, qui
  est en RAM, et son veneer vers la flash, `saHide` +4). `docs/SPRITES-MODE0.md` § 6. Test `sprimg` (11 cas ; contre-essai : échoue sur le `neo` de
  la 0.16.75). `make test-api` 33/33, toolbox 14/14, `test-boot` 8/8, `test-snd` OK. Non essayé sur carte.

- **0.16.75** (2026-10-07) — **T-115 : copie traduite du blitter (demande Neo6502AigleDor).** 12,3 action **3**
  (translate) écrit `table[v]` pour chaque valeur source v, action **4** (translatemasked) fait de même mais saute
  les valeurs égales au transparent de la source. Table de 256 octets aux paramètres 5-6 (adresse) et 7 (page : 0,
  $90 ou banque), refusée (erreur 1) si elle n'est pas lisible en entier. Sources octet, quartet, bit ; cibles octet,
  quartet haut, quartet bas, empaquetées (5/6) ; cible au format 1 ou 2 : erreur 1. Usage visé : fond traduit en
  16 couleurs vers la VRAM au format 4, sous les sprites, au lieu d'une traduction ligne par ligne en 6502
  (~4 300 cycles par ligne de 240 octets chez Neo6502AigleDor). Sur un firmware sans T-115, les actions 3 et 4 ne
  font rien et ne rendent pas d'erreur (sauf vers une cible empaquetée). Test `blittrad` (9 cas ; contre-essai :
  échoue sur le `neo` de la 0.16.74). `make test-api` 32/32, toolbox 14/14, `test-boot` 8/8, `test-snd` OK.
  Non essayé sur carte, durée non mesurée.

- **0.16.74** (2026-10-07) — **T-111 : sprites opaques avec priorité (demande Neo6502AigleDor, appuyée par
  Neo6502Bagman).** Nouvelle fonction **6,6 Sprite Draw Mode** : 0 = OU exclusif (amont, défaut), 1 = opaque. En mode
  opaque, la couleur 0 d'une image est transparente, le sprite de plus petit numéro est devant, et dessin comme
  effacement passent par la zone du sprite (4 bits hauts remis à 0, puis les sprites qui la touchent redessinés de
  l'arrière vers l'avant) : plus de mélange aux chevauchements, plus de « négatif » après une copie 12,2. Le mode est
  gardé par 6,1, remis à 0 par 1,0 et au démarrage ; sans effet dans les modes empaquetés. Documentation de 6,2
  complétée (bit « forcer » de la 0.16.73) dans `group6_sprites.inc`. `docs/SPRITES-MODE0.md` § 2 bis. Test `sprmode1`
  (10 cas ; contre-essai : C et G échouent sur le `neo` de la 0.16.73). `make test-api` 31/31, toolbox 14/14,
  `test-boot` 8/8, `test-snd` OK. Non essayé sur carte, coût non mesuré.
- 0.16.73 : `test-coeur1` et `test-snd` passés aussi après la compilation (non notés dans son entrée, écrite avant).

- **0.16.73** (2026-10-07) — **T-114 : forcer le redessin d'un sprite (demande Neo6502AigleDor).** Dans 6,2, le bit 6
  de l'octet d'ancre (`$40`) force l'effacement et le redessin même si rien n'a changé ; le reste de l'octet est l'ancre
  (`$C0` = forcer sans changer l'ancre). Forcer relit l'adresse de l'image (image réécrite en place) et rend visible un
  sprite masqué par 6,3 à sa dernière position. Avant : `$40` et plus donnaient l'erreur 1 (ancre > 9), donc aucun
  programme existant n'est changé. Documentation `docs/SPRITES-MODE0.md` § 3, qui corrige aussi un point de la
  version précédente : le firmware compare la position reçue au coin haut gauche, donc seule l'ancre 7 peut être
  « inchangée » ; avec une autre ancre, tout appel avec une position redessine. Test `sprmode0` étendu à 11 cas
  (contre-essai : H, I et J échouent avec l'erreur 1 sur le `neo` de la 0.16.72). `make test-api` 30/30, toolbox
  14/14, `test-boot` 8/8. Aucune RAM ajoutée. NeoDOS 0.32.1. Non essayé sur carte.

- **0.16.72** (2026-10-03) — **T-108 : la pile de remplissage AGI quitte la RAM statique.** Le décodeur (repris de
  Neo6502AGI `35badbd`, `agipic_decoder_pile`, `AGIPIC_PILE` = 0) reçoit sa pile de l'appelant : 39,1 lui donne
  2 × 2 048 points dans `gfxObjectMemory` juste après le plan (octets 26 880 à 30 975, `static_assert`), mémoire
  déjà réservée au groupe 39 pendant son usage. RAM 233 932 → **232 908** (−1 024 o, règle T-13 de nouveau
  respectée). Profondeur maximale observée par Neo6502AGI : 62 sur 20 000 flux aléatoires, 15 sur les images
  réelles. `make test-api` 29/29 (contre-essai : pile d'un point → `agipic` échoue), toolbox 14/14, `test-boot` 8/8,
  `test-snd` OK, `test-coeur1` OK. Non mesuré sur carte (seul l'emplacement de la pile change).

- **0.16.71** (2026-10-02) — **T-107 : groupe 39, images Sierra AGI.** 39,1 Draw Picture (décode une ressource
  PICTURE AGI v2 de la RAM 6502 dans un plan 160×168 de `gfxObjectMemory`, priorité et couleur par pixel), 39,2 Show
  Picture (copie à l'écran, pixels doublés, modes 320 de large en 8 ou 4 bpp), 39,3 Picture Duration (µs, carte),
  39,4 Read Picture Point. Décodeur fourni par Neo6502AGI, **réécrit en salle blanche** ; ces fichiers
  (`agipic.cpp`, `agipic_decodeur.cpp`, `agipic.h`, `agipic_decodeur.h`, `agipic_tables.h`) sont sous **EUPL 1.2**
  (décision bmarty, le reste du firmware reste sous MIT ; provenance dans l'en-tête d'`agipic.cpp`, bilan des
  licences : `docs/LICENCES-2026-10-02.md`). Code et tables en flash, dispatch par `DSPToolbox`. RAM 232 904 →
  **233 932** (+1 028 o : pile de remplissage statique, écart à la règle T-13 suivi en T-108). Mesuré sur carte par
  Neo6502AGI (même code, `32517a3`) : décodage 1,8 à 25,2 ms depuis la flash, rendu identique au pixel près.
  `make test-api` 29/29 (nouveau test `agipic`), toolbox 14/14, `test-boot` 8/8, `test-snd` OK, `test-coeur1` OK.
  Tests : `run_neo.sh` utilise `gnutimeout -k` (le `timeout` uutils ne tuait pas un `neo` bloqué).

- **0.16.70** (2026-10-02) — **T-104 : 4 Ko de RAM regagnés (FatFs en mode « tiny »).** `FF_FS_TINY` = 1 : les huit
  descripteurs de fichier n'ont plus chacun leur tampon de secteur de 512 o, ils partagent la fenêtre de leur volume.
  RAM 237 000 → **232 904** (marge sous `RAM_LIMIT` 60 → 4 156 o ; `fileHandles` 4 416 → 320 o). Mesuré sur carte
  avant livraison (branche, même carte, même clé, 2026-10-02) : lecture séquentielle 898 Ko/s contre 893 ; copie de
  256 Ko (deux fichiers en alternance) 6,4 / 8,2 s contre 6,4 / 6,8 s, avec le même nombre de lectures disque (440) ;
  tests API sur carte 18/20, mêmes deux écarts d'état. `make test-api` 28/28, toolbox 14/14, `test-boot` 8/8,
  `test-snd` OK, `test-coeur1` OK.

- **0.16.69** (2026-10-01) — **T-105 : plus de `printf` de débogage sur la carte.** La sortie standard est désactivée
  dans le firmware, mais 12,2 (`BLTSimpleCopy`), le chargeur de programmes (`fileinterface.cpp`, une dizaine par
  chargement), `mos.cpp` et l'éditeur de ligne (`EPRINTF`, 12 traces) mettaient quand même chaque message en forme, sur
  le cœur 0, 6502 arrêté. Macro `TRACEF` (`common.h`) : rien sur la carte, `printf` dans `neo` (les traces de débogage
  restent dans l'émulateur). Binaire : 0 appel à `printf` (24 avant) ; RAM −32 o (marge 28 → 60), flash −1 288 o ;
  `CPUExecute` identique. Gain en temps non mesuré (à relever avec `COPIE.NEO`, 5,42 P1). `make test-api` 28/28,
  toolbox 14/14, `test-boot` 8/8, `test-snd` OK, `test-coeur1` OK.

- **0.16.68** (2026-10-01) — **T-90 : 12,3 écrit dans les pages 16 couleurs du mode 2 (besoin n° 1 de Neo6502POP).**
  Deux formats de cible : **5** (deux pixels par octet, pixel de gauche dans le quartet haut, premier pixel dans le
  quartet haut du premier octet : x pair) et **6** (premier pixel dans le quartet bas : x impair, sans décalage à faire
  par le programme). Toutes les sources (octets, quartets, bits) et toutes les actions (copy, copymasked, solidmasked)
  sont acceptées ; chaque valeur garde ses 4 bits bas, un quartet non écrit est conservé ; contrôle des bornes en
  octets réellement touchés (T-61 / T-97). Test `tests/api/blitpack` (11 cas en RAM + bout en bout en mode 2 relu par
  5,33) : échoue sur l'ancien blitter, passe sur le nouveau. Formats 0-4 inchangés. RAM inchangée. `make test-api` 28/28,
  toolbox 14/14, `test-boot` 8/8, `test-snd` OK, `test-coeur1` OK. Non vérifié sur carte.

- **0.16.67** (2026-10-01) — **T-102 : la ligne noire des bordures du mode 1 n'est plus lue en flash.**
  `monoZero` (`static const`, donc en flash) était lue par `tmds_encode_1bpp` sur le cœur 1 pour chaque ligne de
  bordure du mode 1 (130 par image) : même défaut que T-101, en données. Trouvé par `tools/core1_flash.py` de la
  session reload-emulator. Sans RAM de plus (28 octets de marge) : en mode 1 le dernier tampon de ligne couleur est
  inutilisé, `DVIStart` le remet à zéro et il sert de ligne noire. `core1_flash.py` : 0 fonction et 0 table en flash
  sur tout le chemin du cœur 1. `CPUExecute` identique, RAM inchangée. `make test-api` 27/27, toolbox 14/14,
  `test-boot` 8/8, `test-snd` OK. À vérifier sur carte : bordures noires en mode 1, `RENDU.NEO` en mode 1.

- **0.16.66** (2026-10-01) — **T-101 : plus de traits au démarrage — l'encodeur TMDS n'appelle plus la flash.**
  `tmds_encode_data_channel_16bpp` (PicoDVI, en RAM, cœur 1) appelait `interp_save` et `interp_restore` du SDK, qui
  sont en flash : six appels par ligne. Pendant le démarrage, le cœur 0 exécute du code froid en flash et le cœur 1
  l'attendait : lignes en retard, traits. Nouveau patch PicoDVI `firmware/patches/picodvi-interp-ram.sh` (copies inline,
  appelé par `apply-picodvi.sh`, contrôlé par CMake). Mesuré sur carte, même carte, secteur coupé, sans clavier :
  **74 et 74** épisodes de lignes en retard au démarrage en 0.16.65, **0 et 0** avec le correctif ; bmarty ne voit plus
  de traits. Chemin du cœur 1 pendant l'affichage sans aucun appel en flash (objdump). RAM inchangée.
  `make test-api` 27/27, toolbox 14/14, `test-boot` 8/8, `test-snd` OK.

- **0.16.65** (2026-09-30) — **T-100 : arracher la clé pendant une lecture ne tue plus le cœur 0 (à valider sur carte).**
  Mesuré sur carte en 0.16.64 : une lecture en cours quand la clé disparaît finit en échec (délai de réception),
  TinyUSB marque le point IDLE mais laisse le tampon d'EPx armé ; le transfert suivant trouvait le bit AVAILABLE et
  appelait `panic` (« buf_ctrl already available ») : cœur 0 mort, 6502 figé, secteur à couper. Correctif local de
  TinyUSB 0.21.0 (`firmware/patches/tinyusb-epx-stale-avail.diff`, appliqué par `apply-tinyusb.sh` à une copie dédiée,
  `~/neo-deps/tinyusb-0.21-trinity`) : EPx est désarmé avant chaque nouveau transfert quand il n'en porte aucun
  (`hcd_edpt_xfer`, `epx_switch_ep`). CMake refuse désormais une TinyUSB sans ce correctif. `CPUExecute` identique à
  la 0.16.64 (désassemblage comparé), RAM inchangée. `make test-api` 27/27, toolbox 14/14, `test-boot` 8/8, `test-snd` OK.

- **0.16.64** (2026-09-30) — **T-90 : le seuil des lignes en retard (5,42 P0=4) dépend du mode.**
  PicoDVI n'appelle le rappel de ligne qu'une ligne DVI sur deux en modes 0 et 2 (lignes doublées) : l'écart nominal
  y est de 63 µs, pas 32 comme en mode 1. Le seuil fixe de 64 µs comptait en retard des lignes à l'heure (le « 1 ligne
  en retard » mesuré par Neo6502POP en mode 2). Il vaut maintenant deux écarts nominaux du mode, calculés au
  démarrage de l'affichage (64 en mode 1, inchangé ; 126 en modes 0 et 2). Documentation de 5,42 et de `RENDU.NEO`
  corrigée. Rappel de ligne toujours sans appel en flash. `make test-api` 27/27, toolbox 14/14, `test-boot` 8/8,
  `test-snd` OK. À valider sur carte avec `RENDU.NEO` (zéros du mode 0 encore inexpliqués).

- **0.16.63** (2026-09-30) — **NeoDOS 0.32.1 embarqué ; T-93 : l'affichage n'appelle plus de code en flash.**
  NeoDOS 0.32.1 remet les pages de dessin et d'affichage à 0 au retour d'un programme : un jeu qui quittait le mode 2
  avec les pages séparées (BattleNeo) laissait le texte de NeoDOS sur la page cachée, écran noir. T-93 : en mode 1,
  le rappel de ligne du cœur 1 copie la ligne sans `memcpy` (en flash) et lève l'IRQ de trame par une fonction en RAM.
  Boucle du bus inchangée (désassemblage identique à la 0.16.62). `make test-api` 27/27, toolbox 14/14,
  `test-boot` 8/8, `test-snd` OK.

- **0.16.62** (2026-09-30) — **T-98 : les tests API tournent sur la carte, déposés sur la clé par la sonde SWD.**
  `make tests-carte` construit 21 tests pour NeoDOS ; `firmware/scripts/neotests.py deposer` les copie sur la clé
  sans la débrancher (nouvelles commandes `diagUpCmd` du firmware, exécutées par le cœur 0 depuis `DBGPoll`, tampon
  pris sur le tas pendant le transfert seulement) et `neotests.py --cd` les joue et compare leur journal. Boucle du
  bus inchangée (désassemblage identique à la 0.16.61). NeoDOS 0.32.0. `make test-api` 27/27, toolbox 14/14,
  `test-boot` 8/8, `test-snd` OK.

- **0.16.61** (2026-09-29) — **T-97 : 12,3 accepte les images 1 et 4 bits proches de la fin d'une zone.** Le contrôle
  de débordement (T-61) comptait des pixels comme des octets et refusait une image 1 bit placée en fin de banque
  (signalé par Neo6502POP) ; il vérifie maintenant les octets réellement lus et écrits. Nouveau test
  `tests/api/blitbank`. NeoDOS 0.32.0. `make test-api` 27/27, toolbox 14/14, `test-boot` 8/8, `test-snd` OK.

- **0.16.60** (2026-09-29) — **T-36 : 1,0 est un reset logiciel, 1,27 applique le choix de démarrage ; T-96 : un
  `auto.txt` ne détruit plus le noyau.** 1,0 remet les états de l'API à zéro (console, mode 0, palette, sprites, polices,
  toolbox, son, interruptions) sans relancer l'USB ni l'affichage, et garde la RAM du 6502. Le choix de `boot/` passe
  par la nouvelle fonction 1,27, appelée par le noyau au démarrage ; 1,3 charge toujours NeoDOS. Le noyau place cette
  séquence en `$FF80` (il n'avait plus que 5 octets avant la page `$FF00`). T-96 : avec un `boot/auto.txt`, la lecture
  de ce fichier effaçait 26 octets du noyau en `$FE00` (fin de `KTaskInit`, début de `KTaskCreate`) : le multitâche
  ne pouvait pas marcher ; il est lu dans un tampon du firmware. Tests : `softreset`, `boot/auto_rtos`. NeoDOS 0.32.0.
  `make test-api` 26/26, toolbox 14/14, `test-boot` 8/8, `test-snd` OK.

- **Outillage, après la 0.16.59** (2026-09-29, pas de nouvelle version du firmware) — **T-37 : tests de démarrage.**
  `make test-boot` rejoue 7 démarrages dans `neo` (clé vide, sans clé, `boot/` sans image, menu, `auto.txt` invalide,
  image corrompue, image valide) et vérifie les messages de la console dans l'ordre. `neo` ne plante plus quand son
  stockage ne peut pas être créé, et annonce alors « USB Storage (no key) » comme la carte.

- **0.16.59** (2026-09-29) — **T-95 : les notes sont justes.** Le synthétiseur comptait des demi-ondes en nombre
  entier d'échantillons, plus un : un la 440 sortait à 428,5 Hz et 3 000 Hz à 2 573 Hz. Un accumulateur de phase rend
  la fréquence exacte en moyenne (contrôle ajouté à `test-snd`). Contient T-94 (tests fiables). NeoDOS 0.32.0. RAM :
  236 932 o. `make test-api` 25/25, `make test-toolbox` 14/14 d'une traite, `test-snd` OK.

- **Outillage, après la 0.16.58** (2026-09-29, pas de nouvelle version du firmware) — **T-94 : les tests instables
  étaient pollués par la souris et le clavier du PC.** `neo` les lisait même pendant un test ; `run_neo.sh` positionne
  maintenant `NEO_NO_HOST_INPUT`, qui les fait ignorer. `events` et `evtimer` : 20 réussites sur 20 (9/12 et 10/12
  avant) ; `make test-toolbox` passe d'une traite.

- **0.16.58** (2026-09-29) — **T-90 (étude) : mode 2 d'essai, 320×240 en 16 couleurs, deux pages.** Même cadencement
  et même encodeur que le mode 0 ; 4 bits par pixel, pixel gauche dans le quartet haut ; bascule de page à la trame
  (5,11 / 5,12). Conversion de ligne réécrite huit pixels à la fois. Console, primitives, tilemaps, images, sprites
  (XOR) et QuickDraw vérifiés dans `neo` (`tests/api/mode2`, `mode2all`) ; **12,4 refusé** dans les modes compacts
  (il écrivait au mauvais endroit) ; 12,2/12,3 copient des octets bruts. 5,42 donne aussi les durées d'affichage du
  cœur 1 ; outil `RENDU.NEO` pour les mesurer sur carte. **Mode d'essai : peut changer ou disparaître.** T-93 ouvert
  (le rappel de ligne appelle `memcpy` et `wdc65C02cpu_set_irq` en flash). RAM : 236 964 o. NeoDOS 0.32.0. `make
  test-api` 25/25, toolbox 14/14 un par un (`evtimer` : instabilité connue), `test-snd` OK.

- **0.16.57** (2026-09-29) — **T-92 : tilemaps superposables.** Une tilemap de type $81 (bit 7 de son octet d'en-tête)
  laisse l'écran intact là où ses pixels valent 0, et au-delà de la carte : deux couches se superposent (parallaxe,
  demande Neo6502Wonderboy). Les tilemaps de type 1 ne changent pas. Documentation de 5,8 (en-tête, largeur de fenêtre
  |x2-x1|) et de 5,9 (ancien mode 2) corrigées. Nouveau test `tests/api/tilezero`. NeoDOS 0.32.0 épinglé (lu dans
  l'UF2). `make test-api` 23/23, toolbox 14/14, `test-snd` OK.

- **0.16.56** (2026-09-29, demande bmarty) — **NeoDOS 0.32.0 embarqué** : `DIR` affiche la date et l'heure des
  fichiers (3,29, T-91). Relu de 0.28 à 0.32 : rien d'autre ne touche le firmware ; `HELP`, `CHOICE`, `HEAD`, `TAIL`,
  `WC` et `CONCAT` sont des commandes externes (`BIN\*.NEO`, à avoir sur la clé). Image reconstruite depuis le tag
  `v0.32.0` (`6860375`, md5 `6c2c4bac…`), version lue dans l'UF2. Aucun changement du firmware lui-même.
  `make test-api` 22/22, toolbox 14/14 un par un (`events` : instabilité connue), `test-snd` OK.

- **0.16.55** (2026-09-29) — **T-91 : 3,29 Last Entry Date Time.** Rend la date et l'heure FAT de la dernière
  entrée lue par 3,16 File Stat ou 3,18 Read Directory (qui n'avait plus de place pour elles), pour que `DIR` de
  NeoDOS les affiche ; dans les émulateurs, date de modification du fichier hôte en heure locale. Documentation de
  5,11 corrigée (elle citait l'ancien mode 2). Nouveau test `tests/api/fdate`. NeoDOS 0.27.0 épinglé. RAM : 236 852 o.
  `make test-api` 22/22, toolbox 14/14, `test-snd` OK.

- **0.16.54** (2026-09-28) — **T-89 : un menu ouvert au clavier reste affiché.** Retour carte : dans NeoLegacy, le
  cadre et les options grisées n'apparaissaient pas. En changeant de menu au clavier, le programme redessinait ses
  fenêtres (mises à jour) par-dessus le menu ouvert ; le firmware redessine maintenant le menu après chaque 34,11
  End Update. Nouveau test `tests/toolbox/menuupd` (échoue sans le correctif). NeoDOS 0.27.0 épinglé (lu dans
  l'UF2). `make test-api` 21/21, toolbox 14/14, `test-snd` OK.

- **0.16.53** (2026-09-28) — **T-89 : les menus de la toolbox au clavier.** Nouvelle fonction 35,10 Menu Key, à qui
  le programme passe ses touches : F10 ouvre la barre, les flèches changent de menu et d'option (options grisées et
  séparateurs sautés), Entrée choisit, Échap ou F10 referme. La souris reste inchangée. Nouveau test
  `tests/toolbox/menukey`. NeoDOS 0.27.0 épinglé (lu dans l'UF2). `make test-api` 21/21, toolbox 13/13 un par un
  (`events` : instabilité connue en série), `test-snd` OK.

- **0.16.52** (2026-09-28, demande bmarty) — **NeoDOS 0.27.0 embarqué** : `COPY a+b[+c…] destination` concatène
  des fichiers (commande externe `BIN\CONCAT.NEO`, qui doit se trouver sur la clé). Image reconstruite depuis le tag
  `v0.27.0` (`68fb068`, md5 `94b9687b…`) avec `make … NEODOSDIR=` : le dépôt NeoDOS contenait une 0.27.1 non
  publiée, que le build aurait prise d'office. Version lue dans l'UF2. Aucun changement du firmware lui-même ;
  contient T-34 (0.16.51). `make test-api` 21/21, toolbox 12/12, `test-snd` OK.

- **0.16.51** (2026-09-28) — **T-34 : une clé qui ne répond plus ne fige plus la machine.** L'attente d'un transfert
  USB était sans limite ; elle s'arrête maintenant si la clé est retirée, ou au bout de 2 s, avec une erreur disque
  (2 s et non les 500 ms de l'ADR-0001 : le pire temps d'une écriture n'est pas encore mesuré). Corrigé au passage :
  un transfert que TinyUSB refusait de lancer donnait une attente infinie, et une lecture refusée par la clé était
  rapportée réussie. `!f` affiche la plus longue attente (`pire_us`) et les attentes coupées (`delais`). **NeoDOS
  0.26.0 épinglé** (la 0.27.0 est parue dans `~/Neo6502Msdos` mais n'est pas embarquée sans décision ; image
  reconstruite depuis le tag, md5 `f5a961c8…`, version lue dans l'UF2). RAM : 236 800 o. `make test-api` 21/21,
  toolbox 12/12, `test-snd` OK.

- **0.16.50** (2026-09-28) — **NeoDOS 0.26.0 embarqué (T-88)** : NeoDOS appelle 32,19 Toolbox Reset au retour de
  chaque programme, si bien qu'un programme n'hérite plus des menus ni des fenêtres du précédent (tag `v0.26.0`,
  `c9f060d`, `neodos.bin` md5 `f5a961c8…`, version lue dans l'UF2). Aucun changement du firmware lui-même.
  `make test-api` 21/21, toolbox 12/12, `test-snd` OK.

- **0.16.49** (2026-09-28) — **T-88 : 32,19 Toolbox Reset.** La toolbox (fenêtres, menus, contrôles, dialogues,
  événements) gardait son état d'un programme à l'autre : après `legdiag`, NeoLegacy héritait d'un menu orphelin
  dont le descripteur pointait sur ses propres données (écran relu par SWD). La nouvelle fonction remet tout à l'état
  du démarrage, sans rien dessiner ; NeoDOS devra l'appeler au retour de chaque programme (demandé). Test
  `tests/toolbox/tbreset`. NeoDOS embarqué : **0.25.0** (lu dans l'UF2). `make test-api` 21/21, toolbox 12/12 un par
  un (`events` : instabilité connue en série), `test-snd` OK.

- **0.16.48** (2026-09-28) — **T-85 : les lettres accentuées de la console du mode 1 à la taille des lettres MDA.**
  Les codes $A0-$FF ont maintenant des glyphes 8 × 14 dans le style du générateur MDA d'IBM : 54 repris du MDA,
  34 composés comme le MDA compose les siens (À Ã Õ Ý ã õ ý…), 7 sans modèle restés en 8 lignes (¤ ¦ © ® ³ ¹ ¾).
  « Français » ne s'affiche plus « Franç ais ». Un caractère $C0-$FF redéfini par 2,5 garde son dessin. Nouveau
  test `tests/api/latin14`. RAM : 236 736 o (+8). `make test-api` 21/21, toolbox 11/11, `test-snd` OK. Contient la
  lecture de fond de la 0.16.47, pas encore essayée sur carte.
  **Correction (2026-09-28)** : la 0.16.47 et la 0.16.48 embarquent **NeoDOS 0.25.0** (tag `v0.25.0`, `f6bb480`,
  `neodos.bin` md5 `e192aed2…`, vérifié dans les UF2), publiée le 2026-09-27 à 23:15 et prise sans le voir par le
  build, qui relit `../Neo6502Msdos/build/neodos.bin` à chaque compilation. 0.25.0 : un Tab répété ne relit plus
  le disque (B16, piste (c) de T-31). Désormais, chaque livraison vérifie la version de NeoDOS dans l'UF2.

- **0.16.47** (2026-09-27) — **T-82 : 3,28 File Read Background, le 6502 tourne pendant la lecture** (ADR-0002).
  Comme 3,27, plus l'adresse de 3 octets d'état dans la RAM du 6502 ; l'appel revient aussitôt, le 6502 sonde son
  octet (`$01` en cours, `$80|erreur` à la fin, puis le nombre d'octets lus). Sur la carte, le firmware sert le bus
  du 6502 pendant l'attente des transferts USB (plus de 90 % d'une lecture, mesuré) ; un appel d'API fait pendant
  la lecture attend sa fin. Les lectures existantes ne changent pas. Le corps de la boucle du bus est partagé par
  une macro (`bus_serve.h`) dont l'introduction laissait le binaire identique octet pour octet. Outil `BG.NEO` pour
  mesurer le temps rendu. RAM : 236 728 o, `RAM_LIMIT` 237 060. `make test-api` 20/20, toolbox 11/11, `test-snd` OK.
  **Non encore essayé sur carte.**

- **0.16.46** (2026-09-27) — **T-86 : les touches multimédia règlent le son.** Muet (`0xE2`) coupe et rétablit,
  Volume − (`0xEA`) et Volume + (`0xE9`) changent un volume général de 0 à 16 par pas de 2 (codes relevés sur la carte
  par SWD) ; il s'applique aux 4 canaux et au flux. Nouvelles fonctions 8,15 Get / 8,16 Set Master Volume ; les
  touches restent lisibles par 2,22. RAM : 236 340 o (+128). `make test-api` 19/19, `test-snd` OK, toolbox 11/11
  un par un (`events` a échoué une fois en série, puis 3 fois OK : instabilité connue).

- **0.16.45** (2026-09-27, demande bmarty « prends la 0.24.1 neodos ») — **NeoDOS 0.24.1 embarqué** (tag `v0.24.1`,
  `7fa7ea7`, `neodos.bin` recompilé à l'identique, md5 `4f9b72fb…`) : la redirection d'un programme lancé depuis un
  `.BAT` est refermée à son retour, et NeoDOS préserve sa page zéro (`bptr`, `blen`, `redir`, `caps`) pendant
  l'exécution d'un programme (défauts trouvés par Neo6502Zap). Vérifié dans les UF2 : de la 0.16.40 à la 0.16.44,
  tous embarquaient encore la 0.24.0. Aucun changement du firmware lui-même ; contient le flux interpolé de la
  0.16.44, jamais flashé. Constat : les échecs de construction de `neo` « au premier essai » venaient de
  `cp: ../bin/neo: Fichier texte occupé` (une autre session exécutait `bin/neo`) ; installation faite par
  renommage. `make test-api` 18/18, toolbox 11/11, `test-snd` OK.

- **0.16.44** (2026-09-27) — **T-79 : le flux est interpolé.** Retour carte : « son pur non, mais pas de
  grésillements », sans aucun retard. Mesuré sur PC : tenir chaque échantillon 1 ou 2 fois pour passer de 22 050 à
  30 882 Hz créait deux raies à -34 dB vers 9 kHz. L'interpolation linéaire entre voisins les ramène à -43,5 dB,
  le niveau propre au 8 bits. RAM : 236 212 o (+80). `make test-snd` (contrôle d'interpolation ajouté),
  `make test-api` 18/18, toolbox 11/11.

- **0.16.43** (2026-09-27) — **T-79 : son en flux (PCM) mélangé au synthétiseur.** Fonctions 8,11 Stream Start,
  8,12 Stream Stop, 8,13 Stream Status, 8,14 Stream Filled : le 6502 remplit deux moitiés d'un tampon dans sa RAM
  (8 bits non signés, $80 = silence), le firmware les joue à la cadence déclarée (11 025, 22 050 Hz…) quel que soit
  l'horloge de la carte, et rend chaque moitié jouée ; une moitié non remplie à temps n'est pas rejouée. Le flux
  compte comme un canal de plus. Toute l'interruption PWM est maintenant en RAM (table de bruit comprise) ;
  `RAM_LIMIT` passe à 236 548 après mesure du tas sur carte (pic 15 380 o, inchangé en modes 1/0, `sdbench` et
  NeoDune2000). RAM : 236 132 o. Outil `PCM.NEO` pour l'oreille. `make test-snd` étendu, nouveau test
  `tests/api/stream`.

- **0.16.42** (2026-09-27) — **T-83 : 35,9 Set Menu Bar Bounds.** La barre de menus de la toolbox peut être bornée
  à une zone de l'écran (gauche, droite ; droite 0 = pleine largeur, le défaut) : titres, zones de clic et menus
  déroulants restent dedans. Demande NeoLegacy, dont l'écran Mac 512 × 342 est centré (104-616 en mode 1).
  Nouveau test `tests/toolbox/menubar`. RAM : 234 472 o (+4). `make test-api` 17/17, `test-snd` OK, les 11 tests de
  la toolbox passent un par un ; `events` a encore échoué une fois en passe complète (instabilité connue, 0.16.40).

- **0.16.41** (2026-09-27) — **T-82, première étape : mesurer où part le temps d'une lecture.** Le rapport `!f` du
  port de debug ajoute `appels` et `fichier_us` (temps passé dans 3,6, 3,8 et 3,27) et `disk_read` et `attente_us`
  (temps passé à attendre le transfert USB, la seule part qu'une lecture en tâche de fond pourrait rendre au 6502) ;
  `!z` les remet à zéro. La documentation de 3,27 ne promet plus l'écriture dans les pages de banques $A0-$BF, que le
  code refuse depuis T-17. RAM : 234 468 o (+144, le rapport vit en RAM ; 32 o sous `RAM_LIMIT`). `make test-api`
  17/17, `make test-toolbox` 10/10, `test-snd` OK.

- **0.16.40** (2026-09-27) — **T-81 : 1,26 Bank Checksum.** Le firmware calcule la somme de Fletcher 16 bits d'une
  banque de flash (s1 = Σ octets, s2 = Σ des s1, mod 65 536, dans P0-P3), sans la copier dans la RAM du 6502 : c'est
  la somme que NeoDune2000 et Wolf3D calculaient en 6502, environ 50 ms par banque sur la carte. Erreur si la banque
  dépasse 31. Nouveau test `tests/api/bankcsum`. `make test-api` 17/17, `test-snd` OK ; `make test-toolbox` : `events`
  a échoué sur des événements souris parasites (position qui change pendant le test), **aussi sans la modification**
  (1 échec sur 4 passes) — sans doute la souris du bureau vue par la fenêtre SDL, non établi. Durée sur carte à mesurer.
  RAM : 234 324 o (+64 depuis la 0.16.39, 176 o sous `RAM_LIMIT`).

- **0.16.39** (2026-09-27) — **T-80 : le synthétiseur joue des carrés.** Depuis le passage à 4 canaux de l'amont
  (`3651bc1`), un canal ne contribuait qu'à l'échantillon de sa bascule : un train d'impulsions à 2,8 % de la puissance
  d'un carré. Chaque canal garde maintenant son niveau entre deux bascules ; les sons sont plus forts et changent de
  timbre. Nouveau test PC `make test-snd`. `make test-toolbox` 10/10, `make test-api` et `test-snd` OK ; **tests
  instables** : `evtimer` et `latin1` ont chacun échoué une fois sur plusieurs passes complètes, **aussi sans le
  correctif** (`latin1` : 1 échec sur 3 passes sur la 0.16.38), et réussissent seuls à chaque fois — même famille que
  `locks` en 0.16.38, cause non établie. À valider carte à l'oreille.

- **0.16.38** (2026-09-26) — **le balayage des broches UEXT est retiré (T-75, T-78).** Il avait répondu à sa
  question sur la carte (broche 3 du UEXT = GPIO 28, le port de debug fonctionne), et la 0.16.37 faisait pire que
  rien : elle pilotait aussi la **GPIO 26, qui est RESB du 6502** (`wdc65C02cpu.h`), si bien que chaque passage
  redémarrait le 6502 — un bip et une bannière NeoDOS de plus à chaque fois, pendant les 30 premières secondes
  (constat bmarty : « cela ne le fait que pendant ton test »). La liste des « broches UEXT » (22-27) avait été
  prise dans `ports.cpp` sans la confronter aux lignes du 6502. Le port de debug est actif dès le démarrage ;
  `DBGScanTick` disparaît de `DSPSync`. RAM : 234 244 o (164 o rendus). `make test-api` 16/16,
  `make test-toolbox` 10/10. **Test instable constaté** : `locks` a échoué une fois (`KEYS 61 4E 41 …`, un `N`
  intercalé, `LOCK 03`) puis réussi quatre fois de suite sans changement — l'émulateur injecte les touches à des
  cycles donnés ; cause non établie, à surveiller. À valider carte : une seule bannière, un seul bip.

- **0.16.37** (2026-09-26) — **T-75 : le balayage des broches UEXT peut enfin répondre.** Celui de la 0.16.5 ne le
  pouvait pas : il passait chaque broche en `GPIO_FUNC_UART` et écrivait sur `uart0`, or la fonction UART d'une
  broche est **fixe** sur le RP2040 (`io_bank0.h`) — 28 = UART0 TX, 29 = UART0 RX, 24 = UART1 TX, 25 = UART1 RX,
  22/26 = UART1 CTS, 23/27 = UART1 RTS. Sur les huit candidates, **seule la 28 pouvait émettre**, et elle était
  déjà muette en T-74. Le balayage pilote désormais chaque broche lui-même en **UART logicielle** (SIO, 115 200 8N1),
  ce que toute GPIO sait faire : fronts calculés en temps absolu sur le timer à 1 MHz (625/72 µs par bit, sans
  division : écart ≤ 0,8 µs, soit 0,09 bit, sans cumul), interruptions masquées le temps d'un caractère (86 µs),
  pad à 2 mA pendant l'émission. La configuration de chaque broche est **sauvée puis restaurée** (la 0.16.5
  laissait 22-27 en entrées SIO). **`DBGScanTick` passe en RAM** : `DSPSync` l'appelait ~95 fois par seconde
  depuis la flash depuis la 0.16.5 (règle T-46) ; l'annonce reste en flash, faute de place (+308 octets
  au-dessus de `RAM_LIMIT` une fois en ligne, mesuré) — elle ne s'exécute que 32 fois, pendant les 30 s du
  balayage. RAM : 234 408 o (limite 234 500). `make test-api` 16/16, `make test-toolbox` 10/10 (ce code n'est pas
  dans `neo`, ils ne le couvrent pas) ; décodage des 256 octets vérifié par simulation des fronts. **Relevé carte :
  broche 3 = GPIO 28 ; mais le 6502 redémarrait à chaque passage (GPIO 26 = RESB), retiré en 0.16.38.**

- **0.16.36** (2026-09-26) — **T-68b : Échap sans `boot/` le dit enfin.** Le relevé carte et sonde SWD de la 0.16.35
  a montré que la capture d'Échap était bonne (`USB settled (3000 ms, 4 dev) KEY ESC`, `escapeSeen` posé dès 2,39 s)
  mais que la clé n'avait **pas de répertoire `boot/`** (`bootCount = 0`) : `BOOTSelect` sortait sans rien afficher,
  et Échap semblait mort. Désormais, **si Échap a été pressé**, les deux sorties sans menu s'annoncent —
  `Boot : pas de boot/ -> NeoDOS` ou `Boot : boot/ vide -> NeoDOS` — et consomment cet Échap comme le chemin
  `auto.txt`, pour que le 6502 ne le voie pas. Sans Échap, rien ne change à l'écran. `make test-api` 16/16,
  `make test-toolbox` OK (le message n'est pas couvert : `neo` n'injecte de touches qu'après le boot). **Validé carte le 2026-09-26** : Échap pendant les
  logos, clé sans `boot/` → `Boot : pas de boot/ -> NeoDOS` s'affiche.

- **0.16.35** (2026-09-25) — **T-77 : la cause première est trouvée et supprimée — les spinlocks étaient partagés.**
  Les files de picodvi utilisaient `next_striped_spin_lock_num()`, qui distribue les verrous 16 à 23 **en
  round-robin avec tous les autres utilisateurs du SDK** : lus sur la carte, picodvi tenait les numéros 18 et 19.
  Pendant une rafale disque, core 0 (FatFs, TinyUSB) prenait l'un d'eux, core 1 l'attendait **interruptions
  masquées**, l'interruption de ligne arrivait **une ligne en retard**, et les canaux DMA prenaient un tour
  d'avance. Avec des verrous dédiés (`spin_lock_claim_unused`, numéros 24 et 25), le `DIR` à froid donne
  **`avance = 0`**, `gap = 33 µs` (le nominal) et `late` à **+1** au lieu de +16. Le défaut ne se produit plus.
  **Validé carte, deux essais** dont un depuis une coupure d'alimentation : **aucune coupure, image parfaite**.
  T-71 et T-77 sont donc résolus **à la racine**, et non contournés. Le filet de reprise (0.16.13) et
  l'égalisation des lanes (0.16.31) restent en place comme ceintures : ils ne se déclenchent plus.

- **0.16.33** (2026-09-25) — **T-77 : la latence est mesurée, et il n'y a pas de blocage long.** Le filtre de
  0.16.30 se fiait à `lineCounter`, que `DVIStart` force à 2 : il excluait le mauvais appel et remesurait le
  blanking (toujours 1462 µs). En filtrant sur la **durée**, le chiffre tombe : **34 µs au repos, 63 µs au pire
  pendant le `DIR`** — moins de deux lignes, et aucune au-delà. L'interruption n'est retardée que **d'une ligne**,
  et cela suffit à faire prendre un tour d'avance aux canaux DMA. L'hypothèse d'une section critique longue est
  écartée, et cela explique pourquoi baisser l'horloge à 250 MHz n'avait rien changé : ce n'est pas un problème de
  débit.

- **0.16.31** (2026-09-25) — **T-77 : toutes les lanes ont le même nombre de blocs.** Le blanking des lanes 1 et 2
  est découpé en trois blocs comme celui de la lane de synchro, au lieu d'un seul. Fondement venu de l'écran :
  après un `DIR`, seul le **bleu** glissait, rouge et vert restant alignés — et le bleu est la lane de synchro, la
  seule à porter quatre blocs, donc la seule qu'un débordement d'un rang ne déplaçait pas de la même quantité. À
  nombre de blocs égal, un débordement décale les trois lanes **de la même phase**. Cela ne supprime pas le
  débordement, cela rend sa conséquence inoffensive. Coût 512 octets, marge `RAM_LIMIT` à 428.
  **Validé carte, deux essais** dont un depuis une coupure d'alimentation : `avance = 9` à l'identique (le
  débordement est intact, c'était le critère) et **texte net, plus de dédoublement**. L'écran ne décroche plus
  pendant le `DIR` à froid. La cause première reste ouverte : elle est comprise, pas supprimée.
  **Confirmé sous charge** (quatre `DIR` enchaînés) : `avance = 15`, `phase = 5`, `deph = 0` — soit 15 = 5 × 3,
  les trois lanes débordant ensemble à chaque épisode — et photo à l'appui, texte net sans aucune frange.
  Une mire de cinq repères montre que le rendu vertical est linéaire et complet ; la ligne 0 manquante est
  l'overscan du moniteur (le repère à y = 3 est visible).

- **0.16.28** (2026-09-25) — **T-77 : retour au 720x480p60, et le constat qui compte.** Le 720x540p50 échoue deux
  fois : l'écran perd le signal, et surtout `avance` reste à 10 — **vingt mégahertz de moins ne réduisent pas le
  débordement des canaux**. La piste « diminuer la demande » est donc fermée côté horloge. **Trois timings 720 ont
  été essayés, un seul fonctionne** : 480p60 affiche, 400p70 donne du blanc, 540p50 ne donne pas de signal — sans
  que la polarité, l'horloge, la tension ni le contenu n'expliquent l'écart. Quelque chose est calibré pour le
  720x480p60 en particulier, et c'est là qu'il faudra chercher plutôt que dans un énième timing.

- **0.16.27** (2026-09-25) — **T-77 : le mode 1 passe au 720x540p50 — 250 MHz au lieu de 270.** Timing repris de
  `ikjordan/PicoDVI`, vérifié avant emploi : c'est un CVT retouché (la formule donne 24,50 MHz et 880 de total
  horizontal, eux élargissent à 896 pour tomber sur 25,00 MHz pile). La formule a été réimplémentée et confirmée au
  chiffre près, ce qui explique au passage la polarité verticale positive : elle vient de la norme. **L'intérêt
  n'est pas la résolution mais l'horloge** : vingt mégahertz de moins sur le cœur qui encode, à largeur utile
  identique (350 lignes centrées dans 540). Le défaut vient d'une interruption qui arrive trop tard sous charge :
  diminuer la demande est la seule direction que les mesures n'ont pas fermée. **Critère : `avance` doit baisser.**

- **0.16.26** (2026-09-25) — **T-77 : le timing VGA est mis en réserve, l'état de référence redevient 0.16.23.**
  La tension n'a rien changé (« la même chose ») : le 720x400@70 est bien **identifié** par le moniteur — un
  acquis, le 720x480p60 ne l'a jamais été — mais l'image sort fausse alors que la mémoire vidéo et les tampons
  envoyés à l'encodeur contiennent du noir. Piste non instruite : c'est le seul mode jamais utilisé par Trinity
  avec une **polarité de synchro verticale positive**, et le détournement mono (lanes partagées, canal noir
  prérempli) n'a jamais tourné dans ce cas. À reprendre en relisant un tampon TMDS sur la carte.

- **0.16.26** (2026-09-25) — **T-77 : la polarité verticale du timing VGA passe en négative, pour trancher.**
  Test décisif sur carte : forcer les trois lanes sur le canal noir prérempli donne un **noir uni et stable** en
  720x480, et **ne change rien** en 720x400 — toujours blanc et bandes. Le contenu n'y est donc pour rien, le
  défaut est dans le **blanking ou la synchro**. Or la polarité verticale positive, que la norme VGA impose pour ce
  mode, est la seule différence structurelle avec tous les timings que Trinity a fait tourner. On la bascule non
  pour être conforme mais pour savoir.

- **0.16.25** (2026-09-25) — **T-77 : la tension suit l'horloge.** Sur carte, le timing VGA de 0.16.24 fait enfin
  **détecter un mode au moniteur (« 70 »)** — une première en mode 1 — mais l'image sort corrompue : bandes
  instables en haut et en bas, centre blanc. Vérifié au SWD avant de supposer : la mémoire vidéo est correcte et
  les tampons envoyés à l'encodeur contiennent bien du noir. Ce n'est donc ni le firmware ni l'encodage, c'est le
  signal. À 283,2 MHz sous 1,20 V, des symboles TMDS corrompus donnent exactement ce tableau : au-delà de 270 MHz,
  `DVIStart` monte donc à **1,25 V**, le mode 0 gardant 1,20 V.

- **0.16.24** (2026-09-25) — **T-77 : le mode 1 passe au timing VGA 720x400 @ 70 Hz.** Il utilisait jusqu'ici le
  720x480p60, qui est un timing **CEA/EDTV de téléviseur** — celui sur lequel le moniteur de la carte n'a jamais
  affiché son indicateur. Le nouveau est le **mode texte VGA d'IBM** : 720 pixels de large exactement, conçu pour
  le 720x350 du MDA/Hercules, accepté par tous les moniteurs PC. 900 × 449, pixel 28,32 MHz, `clk_sys` 283,2 MHz —
  atteint exactement par la PLL (VCO 1416, fbdiv 118, postdiv 5), vérifié avant d'écrire une ligne. Les 350 lignes
  sont centrées dans 400. **Cela ne corrige pas le débordement DMA** : cela vise l'autre moitié du problème, le
  moniteur qui ne se raccroche pas. Risque assumé : 13 MHz de plus, à tension inchangée.

- **0.16.23** (2026-09-25) — **T-77 : l'attente de 0.16.22 est retirée, elle ne changeait rien.** Sur carte, le
  `DIR` à froid produit le même épisode au chiffre près et le même noir bref suivi d'un retour. Neuvième piste
  réfutée — et retirée comme annoncé avant l'essai, pour ne pas garder une attente « au cas où ».

- **0.16.22** (2026-09-25) — **T-77 : attente de stabilisation après le changement d'horloge.** Trouvée en lisant
  `pico-pacPlus`, qui pilote PicoDVI sur le même silicium et attend **100 ms après `set_sys_clock_khz`** là où
  Trinity enchaînait aussitôt sur le recalcul des diviseurs et l'initialisation du DVI. Seul le mode 1 change
  l'horloge (252 → 270 MHz), et c'est le seul mode qui casse. Coût : un dixième de seconde sur un changement de
  mode qui démonte déjà l'affichage. Si la carte ne se comporte pas autrement, ce `sleep` ressort.

- **0.16.21** (2026-09-25) — **T-77 : les lignes par trame sont comptées, et la phase verticale est innocentée.**
  Nominal du 720x480p60 : 525 lignes. Relevé sur carte : `525/525` en permanence, et les deux seules trames fautives
  (524 lignes) datent du **changement de mode**, pas du `DIR`. Pendant l'épisode, aucune trame ne perd ni ne gagne
  de ligne. Huitième hypothèse réfutée. **Fait nouveau** : l'écran a noirci puis est revenu **seul, avec
  `reprises = 0`** — donc sans que core 0 redémarre le mode. Il existe au moins deux régimes du défaut, un
  transitoire et un bloquant, que les relevés précédents mélangeaient. Reste debout : l'**ordre des phases dans la
  ligne**, la lane de synchro jouant ses quatre blocs dans le désordre pendant le débordement.

- **0.16.20** (2026-09-25) — **T-77 : la garde active, payée par l'anneau de trace.** L'anneau du port de debug
  passe de 2048 à 512 octets — ce port n'a jamais parlé (T-75) et la carte se pilote par la sonde — ce qui libère
  1536 octets. Chaque lane porte désormais, juste derrière ses blocs, **une copie complète d'elle-même** : mêmes
  phases, mêmes durées. Un canal qui déborde rejoue **une ligne entière légale** au lieu de voler celle de la lane
  voisine. C'est 0.16.18 corrigé de son erreur : il ne suffit pas que le bloc soit de la bonne lane, il doit avoir
  la **bonne longueur**, sinon le signal lui-même cesse d'être valide. Le bloc actif d'une garde affiche les
  symboles vides équilibrés, jamais un tampon d'image qui pourrait avoir été rendu. `dvi0` : 712 → 1224 octets,
  marge `RAM_LIMIT` : **1180 octets** contre 204. **Jugé sur l'écran avant tout autre indicateur.**
  **RÉFUTÉ sur carte** : `avance = 6`, aucune reprise, aucun TXOVER, les trois FIFO pleines, les trames à 60/s
  — et **pas d'image, pas de signal**. Les compteurs disent oui pendant que l'écran est muet, comme en 0.16.18.
  La garde rejoue une ligne de bonne durée mais quelque chose casse encore la synchronisation verticale.
  **État de référence : 0.16.19**, où l'image revient seule.

- **0.16.19** (2026-09-25) — **T-77 : annulation de 0.16.18, qui était aggravant.** Tous les compteurs disaient oui
  — `fdebug` propre, les trois FIFO alimentées, les trames à 60/s, aucune reprise nécessaire — et **l'écran n'avait
  plus de signal**. En retombant sur la même lane d'une autre liste, le canal prenait un bloc de **longueur
  différente** (blanking au lieu d'actif) : la ligne n'avait plus la bonne durée et le signal DVI cessait d'être
  valide. Pire, le firmware ne s'apercevait de rien, donc la reprise de core 0 ne se déclenchait plus : un défaut
  dont la machine guérissait seule depuis 0.16.13 devenait un écran définitivement muet. Retour au rangement par
  liste. **Leçon** : un correctif jugé sur ses compteurs et non sur l'écran est un correctif non jugé.
  **Validé carte** : l'image revient bien à l'écran, la machine est au comportement de 0.16.13.

- **0.16.18** (2026-09-25) — **T-77 : le correctif — les blocs DMA sont rangés par lane, plus par liste.** La cause
  racine mesurée la veille : pendant une rafale disque, les canaux de contrôle parcourent la liste tout seuls, et
  comme les blocs étaient rangés **par liste**, une lane qui dépassait les siens tombait sur ceux de la **lane
  voisine** — mauvais `TREQ`, mauvaise FIFO, deux canaux sur `TXF2`, aucun sur `TXF1`, TXOVER et écran mort.
  Rangés **par lane**, le même débordement tombe sur la même lane d'une autre liste : au pire une ligne au contenu
  faux. Une cinquième liste, jamais affichée, sert de garde pour le débordement venu de la dernière. Aucune
  signature de picodvi n'a changé. `dvi0` passe de 712 à 900 octets, marge `RAM_LIMIT` : 236 octets.
  **Le correctif n'empêche pas les canaux d'avancer** : `ctrl_avance` doit continuer à compter. C'est le critère —
  l'anomalie persiste, ses conséquences disparaissent.

- **0.16.17** (2026-09-25) — **T-77 : la mesure de 0.16.16 était mal calibrée, recalibrée ici.** Elle comptait
  ~96 000 cas par seconde dès le mode 0, sans aucune panne : j'attendais le pointeur un bloc plus loin, alors que le
  canal de contrôle est chaîné **une fois par bloc de sa propre lane** à chaque ligne — quatre fois pour la lane de
  synchronisation, deux pour les autres. L'attendu devient donc `bloc + 16 × nombre de blocs de la lane`, et le cas
  normal doit lire **zéro**. Seul indice exploitable de 0.16.16 : `ctrl_max` a sauté de 80 à 112 **au moment même du
  `DIR`**, soit un canal parti deux blocs plus loin que son régime habituel.
  **Résultat, deux essais : la cause racine est établie.** Zéro partout en régime normal, puis exactement quatre
  événements au `DIR` à froid, avec 3 à 4 blocs d'écart. Pendant que la rafale disque retarde l'interruption,
  les canaux de données chaînent vers leurs canaux de contrôle, qui parcourent la liste tout seuls ; les trois
  lanes n'ayant pas le même nombre de blocs (4, 2, 2), elles se décalent inégalement et chacune atterrit sur le
  bloc d'une autre — deux sur `TXF2`, aucune sur `TXF1`, d'où le TXOVER et l'écran noir.

- **0.16.16** (2026-09-25) — **T-77 : où en est le pointeur de lecture des canaux de contrôle ?** Seul relevé qui
  sépare les deux lectures restantes : un canal qui a tourné une seule fois laisse son `read_addr` à (bloc donné)
  + 16 octets, ses quatre mots consommés ; au-delà, il a refait un tour **tout seul** entre deux interruptions, et
  c'est le décalage que la boîte noire avait attrapé. `ctrl_avance` les compte, `ctrl_max` retient le pire écart en
  octets (16 = un bloc entier) et `ctrl_retard` couvre le cas inverse. Le code de mesure vit dans une fonction non
  inlinée : écrit dans la boucle, il était recopié sur les cinq sites d'appel et dépassait `RAM_LIMIT` de 356 octets.
  Toujours aucune correction : si `ctrl_avance` reste à zéro pendant un écran noir, ce sera la sixième réfutation.

- **0.16.15** (2026-09-25) — **T-77 : la mesure qui met l'hypothèse à l'épreuve.** La boîte noire de 0.16.14 a
  montré les trois canaux de contrôle chargeant chacun le bloc d'une autre lane — un décalage d'un rang, sans la
  moindre ligne en retard. Reste une seule explication possible : la reconfiguration de chaque ligne tombe sur un
  canal **qui transfère encore**, chaîné par son canal de données pendant que l'interruption était retardée par le
  disque. `_dvi_load_dma_op` lit donc le bit `BUSY` avant de reprogrammer et compte les cas (`ctrl_occupe`). Rien
  n'est corrigé : si ce compteur reste à zéro pendant un écran noir, l'hypothèse est morte et je le dirai.
  La boîte noire est retirée, son relevé est archivé et ses 160 octets rendus à `RAM_LIMIT`.
  **Mesuré sur carte, deux essais : l'hypothèse est morte.** `ctrl_occupe` reste à zéro, y compris à l'instant
  du déclenchement. La reconfiguration ne tombe jamais sur un canal occupé. Reste la piste inverse : le canal a
  **déjà fini** parce qu'il a été déclenché une fois de trop par son canal de données pendant que
  l'interruption était retardée — il aurait avancé d'un bloc tout seul.

- **0.16.14** (2026-09-25) — **T-77 : une boîte noire sur le pipeline d'affichage.** Tout ce qu'on savait de
  l'anomalie avait été lu après coup. Celle-ci copie l'état des six canaux DMA et de la machine à états vidéo **à
  l'instant où le garde-fou se déclenche**, avant toute réparation et pour le seul premier épisode, afin de répondre
  à la question restée ouverte : d'où sort le compte rechargé de 320, et les canaux de contrôle lisaient-ils alors
  hors des listes ? Pur instrument : le comportement de 0.16.13 ne change pas.

- **0.16.13** (2026-09-25) — **T-71 lot 6 : core 0 redémarre le mode quand les trames s'arrêtent.** La 0.16.12 est
  retirée : relancer les canaux depuis l'interruption les fait bien repartir (le compteur passe de 1 à ~65 000 par
  seconde) mais sauter la fin du gestionnaire saute aussi le callback qui compte les trames, et la machine s'installe
  à relancer sans fin. Une réparation faite depuis l'interruption ne reconstruit pas un état cohérent. Core 0, lui,
  est vivant pendant toute la panne — il continue de consommer le clavier — et il existe une réparation qui marche
  depuis le premier jour : `MODE 0` puis `MODE 1`. `RNDDisplayWatchdog` surveille donc le compteur de trames depuis
  `DSPSync` (en RAM, une comparaison par tick) et refait le cycle complet de mode après ~250 ms de gel (`reprises`).
  La borne du lot 4 reste. **Le lot 2 est clos** : les quatre tampons étant jugés coupables, la bascule et les deux
  tampons en trop disparaissent, et la marge RAM remonte de 52 à **552 octets**.
  **Validé sur carte** : deux `DIR` à froid consécutifs en mode 1, l'anomalie se produit toujours (`secours`
  monte) mais `reprises` vaut 1, les trames repartent à 60/s, les trois lanes sont réalimentées et **l'image
  revient sans intervention**. Le défaut est contourné, pas corrigé : la cause première devient **T-77**.

- **0.16.12** (2026-09-25) — **T-71 lot 5 : les canaux DVI sont relancés depuis l'interruption.** Sur carte, la
  0.16.11 a montré que borner l'attente ne suffit pas : le garde-fou se déclenche **une fois**, au `DIR` à froid, et
  les trames restent figées — parce que les canaux arrêtés ne chaînent plus, donc l'interruption ne revient jamais et
  l'encodeur attend indéfiniment des tampons que personne ne lui rend. La dernière interruption qui s'exécute est
  donc le seul endroit où agir : elle redémarre maintenant les trois canaux de contrôle comme le fait `dvi_start`,
  abandonne la ligne en cours et compte la relance (`dma_relances`). Une ligne perdue contre un cœur mort.
  **Marge RAM : 52 octets.** Les quatre tampons de ligne du mode 1 ayant été jugés coupables (0.16.10), leurs
  588 octets sont la réserve à puiser au prochain ajout.

- **0.16.11** (2026-09-25) — **T-71 lot 4 : la boucle d'attente de picodvi est bornée.** L'interruption de ligne
  attendait **sans limite** que les trois canaux DMA des lanes aient rechargé leur compte (`dvi.c:186`). Mesuré la
  veille sur carte : après l'anomalie, deux canaux sont arrêtés et rechargent 320 là où le mode 1 exige 360, donc
  l'attente ne se termine jamais et core 1 meurt dedans. Elle a maintenant un garde-fou de 128 tours — loin au-dessus
  des « quelques cycles » attendus par l'amont, loin en dessous d'une ligne — et chaque échappée est comptée
  (`dvi_tcr_timeouts`, lu sous `dma_secours` dans `!v`). La cause reste inconnue : on ne sait pas d'où vient ce 320.
  Ce correctif supprime le **gel**, il ne prétend pas rendre l'image ; la carte dira si elle revient d'elle-même.

- **0.16.10** (2026-09-25) — **T-71 : instrumentation, deux lots dans une seule version.** *Lot 1* : le callback de
  ligne ne publie plus par `queue_add_blocking_u32`. Il tourne en interruption sur core 1, et la file qu'il remplit
  (8 places) n'a qu'un consommateur, l'encodeur, **sur ce même core**, que l'interruption préempte : au bout de huit
  lignes de retard, l'attente ne peut plus être levée par personne. C'est la forme du gel de 0.16.6. Il jette
  maintenant la ligne et la compte (`rejets`), ce qui rend le gel impossible et rend l'hypothèse falsifiable.
  *Lot 2* : les **quatre** tampons de ligne du mode 1 sont désormais toujours alloués, et deux ou quatre sont
  utilisés **au choix, à l'exécution** (`!2` / `!4` sur le port de debug). 0.16.6 avait été jugée contre 0.16.9 alors
  que ses 392 octets supplémentaires déplaçaient toute la carte mémoire — or T-48 a prouvé que le placement seul fait
  apparaître ou disparaître la panne sur cette carte. Les deux bras sont maintenant le **même binaire**.
  Coût : 588 octets de RAM, **316 octets de marge seulement** sous la limite — version d'expérimentation.
  `!v` affiche `rejets` et `tampons`, la télémétrie gagne une colonne `R=`. Rien n'est corrigé : c'est une mesure.
  **Relevé carte du jour** : `rejets` reste à 0 partout, donc le lot 1 est réfuté ; les quatre tampons cassent le
  mode 1 **dès l'entrée dans le mode**, sans disque, donc l'annulation de 0.16.6 est confirmée à binaire constant.
  Le `DIR` à froid vide les trois FIFO du PIO (`flevel` = 0) avec TXSTALL sur les trois machines à états et un
  **TXOVER sur SM2**, pendant que la mémoire vidéo contient un catalogue parfait : le défaut est entre l'encodeur
  et le PIO. Nouvel outil : `firmware/scripts/neopilot.sh` tape au clavier du Neo par la sonde et relève le
  pipeline d'affichage — n'attacher que core 0, attacher core 1 fait tomber l'encodeur à 15 trames/s.
  **Lot 3, mécanisme tenu** : en panne, deux des trois canaux DMA des lanes TMDS sont **arrêtés** et portent la
  configuration d'une **autre lane** (rotation d'un rang), plus personne n'alimente `TXF1`, et leur compte
  rechargé vaut **320** au lieu de **360**. Or l'interruption de picodvi attend 360 sur les trois canaux dans une
  **boucle non bornée** (`dvi.c:186`) : elle ne rend jamais la main, et c'est là que core 1 gèle. Les listes en
  mémoire sont intactes — le défaut est dans le chargement des registres, pas dans les données.

- **0.16.9** (2026-09-25) — **retour à deux tampons de ligne : les quatre aggravaient (T-71)**. Mesuré au SWD
  pendant un `DIR` à froid en mode 1, sur le seul écran de la carte, qui affichait alors son indicateur 60 Hz (il n'y
  a **qu'un écran d'affichage** : la mention d'un « second écran » était une erreur de relevé, corrigée le
  2026-09-25) : **le compteur de trames se fige net** — onze secondes à la même
  valeur, core 1 ne l'incrémente plus — puis **la carte redémarre d'elle-même**. Avec deux tampons, le même `DIR`
  laissait le firmware vivant, 60 trames par seconde et la mémoire vidéo pleine ; seule l'image était perdue.
  Transformer un écran noir en blocage complet n'est pas un progrès.
  Ce relevé **invalide aussi l'explication précédente** : sur un écran qui accepte le signal, le firmware se bloque
  quand même. Ce n'est donc pas le moniteur qui décroche. Piste à instruire : le callback de ligne publie par
  `queue_add_blocking_u32`, qui **bloque en interruption sur core 1** quand la file est pleine.
  **Leçon de méthode, notée au backlog** : quatre explications successives ont été démenties par la mesure suivante
  — famine mémoire, mémoire vidéo effacée, décrochage du moniteur, contenu corrompu. Ne plus rien expliquer avant
  d'avoir comparé deux firmwares dans des conditions identiques, ce qui n'a jamais été fait proprement ici.
  `make test-api` 16/16, `make test-toolbox` 10/10 ; RAM 28 548 o libres.

- **0.16.8** (2026-09-25) — **retour en arrière : la priorité du bus à core 1 est annulée (T-71)**. Sur carte, la
  0.16.7 était pire que le mal : **l'écran noircissait dès `MODE 1`**, sans le moindre accès disque, et même les
  lectures SWD échouaient. La priorité s'applique à tout ce qui partage le bus — en mode 1 core 1 tourne à plein et
  monopolise la SRAM, si bien que core 0 ne peut plus écrire la mémoire vidéo, ni le port de debug lire la sienne.
  Comme T-56 en son temps, l'essai instruit : les deux cœurs se disputent bien la même bande passante, mais **aucun
  ne peut être privilégié**. Il faut diminuer la demande, pas arbitrer entre elles.
  Restent les quatre tampons de ligne de la 0.16.6, seule amélioration réelle (`late` 59 → 70 au lieu de 59 → 73),
  insuffisante à elle seule.
  **Piste ouverte par une observation de bmarty** : « en mode 0 mon moniteur affiche 60 ; en mode 1 l'indicateur
  n'apparaît plus ». Le moniteur ne **reconnaît pas** le signal du mode 1, ce qui suggère plus qu'un décrochage
  passager — le **timing lui-même** serait marginal. Le mode 1 est le seul mode natif, 720×480p60 avec le RP2040
  poussé à 270 MHz, sans marge : les lignes en retard n'achèveraient qu'un signal déjà limite. La suite est donc à
  chercher du côté des marges de synchronisation, pas de la bande passante.
  `make test-api` 16/16, `make test-toolbox` 10/10 ; RAM 28 172 o libres.

- **0.16.7** (2026-09-25) — **priorité du bus mémoire à core 1 (T-71)**. Les quatre tampons de la 0.16.6 n'ont pas
  suffi : mesuré sur carte, `late` monte encore de 59 à 70 pendant un `DIR` à froid — trois épisodes de moins
  seulement — et **l'écran noircit toujours**. Il faut donc réduire le nombre de lignes en retard, pas leur ménager
  plus de place.
  `bus_ctrl_hw->priority = BUSCTRL_BUS_PRIORITY_PROC1_BITS` est la conclusion de T-56 qui n'avait **jamais été
  essayée**. Donner la priorité au DMA avait empiré les traits rouges, ce qui désignait core 1 comme la partie
  affamée : il fallait donc la donner à **core 1 lui-même**. L'encodeur doit livrer une ligne toutes les 31 µs
  pendant que core 0 martèle la SRAM pour FatFs et TinyUSB, et l'arbitre du RP2040 les sert à tour de rôle tant
  qu'on ne lui dit rien. Un registre, aucun coût mémoire.
  **À surveiller sur carte** : ralentir core 0 ne doit pas affamer en retour la boucle du bus 6502 — `txstall` et
  `rxstall` doivent rester à zéro. Critère : `late` doit cesser de monter pendant le `DIR`.
  `make test-api` 16/16, `make test-toolbox` 10/10 ; RAM 28 172 o libres.

- **0.16.6** (2026-09-25, **T-71 mesuré et compris**) — **quatre tampons de ligne en mode 1, et l'outil SWD qui a
  permis de trancher (T-71, T-76)**. Deux jours d'hypothèses sur l'écran noir du premier `DIR` en Hercules ont été
  réglés par une mesure : une sonde SWD (un Pico flashé en `debugprobe`) lit la mémoire du RP2040 **pendant que la
  carte tourne**, sans rien demander au firmware — ce que le port UART ne pouvait pas faire, puisqu'il suppose un
  firmware en état de parler.
  Le relevé pendant l'écran noir est sans appel : le compteur de trames garde ses **60 par seconde sans une seule
  interruption**, la mémoire vidéo **contient le catalogue** (1/16 points non nuls avant le `DIR`, 11/16 après), et
  `lateTotal` monte de 52 à 66 pour 22 secteurs lus. Donc ni firmware figé, ni encodeur arrêté, ni écran effacé :
  **c'est le moniteur qui décroche**. Une quinzaine de lignes livrées en retard suffisent à lui faire perdre le
  verrouillage sur le seul timing **natif** de Trinity (720×480p60, 270 MHz, sans marge) — et il ne le retrouve pas
  seul, ce qui explique enfin pourquoi seul un changement de mode ramène l'image, et pourquoi le second `DIR` passe
  (la FAT est en cache, il ne reste presque plus d'E/S).
  Correction : `monoLine[4]` indexé par `lineCounter & 3` au lieu de deux tampons alternés — avec deux, le callback
  revient sur celui que l'encodeur est en train de lire dès qu'il décroche ; quatre lui donnent trois lignes
  d'avance, comme le mode 0 depuis T-53. Coût 392 o. **À valider sur carte, et le critère est mesurable** : `late`
  ne doit plus monter pendant un `DIR` à froid.
  **Une erreur de méthode à retenir** : j'ai d'abord mesuré « mémoire vidéo entièrement à zéro » et conclu à un
  effacement. C'était faux — la mesure avait été prise après que mes propres points d'arrêt aient figé les deux
  cœurs et cassé l'affichage. On ne diagnostique pas une panne d'affichage avec un outil qui arrête l'encodeur.
  `make test-api` 16/16, `make test-toolbox` 10/10 ; RAM 28 172 o libres.

- **0.16.5** (2026-09-25, firmware de diagnostic) — **balayage des broches UEXT (T-75)**. Après deux défauts réels
  corrigés (0.16.3 et 0.16.4) et toutes les permutations de câblage, le port restait muet sans qu'on puisse
  départager « le fil n'est pas sur la bonne broche » de « il reste un défaut » — et sans multimètre pour interroger
  la carte. La question est donc renversée : **c'est le firmware qui dit où il parle**. Pendant les 30 premières
  secondes, il déplace la fonction UART TX d'une broche UEXT à la suivante, une par seconde, en annonçant
  `UEXT GPIO=nn`. Le fil ne bouge pas ; l'annonce qui arrive nomme la broche.
  Candidates : 28 et 29 (l'UART), puis 22 à 27 (I2C et SPI du firmware — les piloter une seconde est sans danger,
  rien n'étant branché). L'écriture va droit au matériel avec `uart_tx_wait_blocking`, car le message doit avoir
  quitté le registre à décalage avant que la broche ne change sous lui ; cette attente bloquante est la raison pour
  laquelle le balayage ne tourne **que** pendant ces 30 s. Quatre passes, puis retour au port normal sur 28/29.
  `make test-api` 16/16, `make test-toolbox` 10/10 ; RAM 28 548 o libres.

- **0.16.4** (2026-09-25) — **le port de debug n'est plus éteint en P3 (T-74)**. Le port restait muet pour une
  seconde raison, la vraie : `GPIOMapping[]` associe les broches UEXT du 6502 aux GPIO du RP2040, et ses entrées 3 et
  4 sont **28 et 29**, c'est-à-dire l'UART. `IOInitialise()` tourne en **P3**, après `DBGInitialise()` en P0, et remet
  chaque broche de cette table en entrée — or `gpio_init()` réinitialise la fonction du GPIO en SIO et **détruit la
  fonction UART**. Le port était donc coupé à chaque démarrage, et aucun câblage n'y aurait rien changé. La table
  prévoyait le cas (`IOPINDisabled`, « probably in use by SPI, Serial, I2C ») : `DBGOwnsGPIO()` réserve les deux
  broches et `IOInitialise` les saute.
  La trouvaille vient d'un **test de bouclage** de l'adaptateur : `NEOTEST-12345` renvoyé intact prouvait que le
  matériel, le pilote et le débit étaient bons, ce qui obligeait à chercher dans le firmware plutôt que dans le
  câble, le brochage ou le schéma de la carte. Sans lui, la recherche partait pour des heures au mauvais endroit.
  Conséquence : les broches 3 et 4 de l'UEXT ne sont plus offertes au 6502 tant que le port de debug est actif.
  `make test-api` 16/16, `make test-toolbox` 10/10 ; RAM 28 584 o libres.

- **0.16.3** (2026-09-25) — **le port de debug recalcule son débit après un changement de mode (T-74)**. Le port
  restait muet, et la cause était dans le firmware, pas dans le câble : `DVIStart` appelle `set_sys_clock_khz` (252
  ou 270 MHz selon le mode vidéo), `clk_peri` suit, et le diviseur UART calculé en P0 cesse d'être juste dès que le
  premier mode démarre. `serial.cpp` connaît ce piège et le règle par `SERClockChanged` — mais **seulement pour un
  port que le 6502 a ouvert** (`currentBaudRate != 0`), ce qui n'est jamais le cas du port de debug, qui
  s'initialise de lui-même. D'où `DBGClockChanged()`, accroché à `HWClockChanged()` aux côtés de `SERClockChanged()`
  et `SNDClockChanged()`.
  `make test-api` 16/16, `make test-toolbox` 10/10 ; RAM 28 584 o libres.

- **0.16.2** (2026-09-25, demande bmarty) — **rapports `!u` usb et `!f` stockage (T-74)**. `!u` donne la barrière
  d'énumération, le nombre d'événements vus et la présence du clavier ; `!f` donne, pour chaque lecteur FatFs,
  l'adresse USB qui le sert, l'état occupé et les secteurs déplacés — **un lecteur resté occupé longtemps après un
  transfert est la signature même de T-31**, le clavier muet pendant les accès disque.
  Le point de conception vaut d'être noté : ces rapports partent de `DSPSync`, donc ils ne lisent **que ce que le
  firmware garde déjà en RAM**. Interroger TinyUSB ou FatFs aurait été plus riche, mais tout TinyUSB vit en flash
  (`hcd_rp2040_irq` à `0x1001b38c`) et appeler du code flash depuis `DSPSync` est exactement la faute qui tuait tous
  les programmes en 0.10.x. D'où trois accesseurs placés en RAM plutôt qu'un appel commode.
  Jeu complet : `!s` famines, `!v` vidéo, `!k` clavier, `!u` usb, `!f` stockage, `!m` mémoire, `!p` placement,
  `!a` tout, `!z` remise à zéro, `!!` un vrai `!`.
  `make test-api` 16/16, `make test-toolbox` 10/10 ; RAM 28 584 o libres, 940 o de marge.

- **0.16.1** (2026-09-25, question bmarty : « y a-t-il d'autres commandes intéressantes pour le debug ? ») — **trois
  rapports de plus, un par ticket ouvert (T-74)**. **`!v`** donne le mode, les dimensions, les lignes en retard et
  surtout le **compteur de trames** : core 1 l'incrémente au début de chaque trame, donc s'il monte pendant l'écran
  noir de T-71 le signal vit et l'image est seulement fausse — s'il gèle, l'encodeur s'est arrêté. C'est le
  discriminant que ni l'écran ni la télémétrie seule ne donnaient. **`!k`** dit si le clavier est monté, si Échap a
  été vu et si la file contient quelque chose : la question de T-68, posée hors de l'écran. **`!p`** affiche les
  adresses de `DSPSync`, `DBGFlush` et `DBGInitialise` — `2xxxxxxx` en RAM, `10xxxxxx` en flash — ce qui vérifie que
  le port de debug **n'a pas lui-même enfreint la règle T-46** qu'il sert à surveiller, et donne un repère pour la
  sensibilité au placement de T-48. **`!a`** enchaîne les cinq.
  Coût : ~340 o de code en RAM, d'où **`RAM_LIMIT` porté de 233 500 à 234 500** ; 28,9 Ko de tas restants.
  `make test-api` 16/16, `make test-toolbox` 10/10 ; RAM 28 872 o libres.

- **0.16.0** (2026-09-25, demandes bmarty : une voie de debug, puis « un terminal permettant d'exécuter des
  commandes », puis « vérifier l'état des famines ou l'état de la RAM ») — **terminal de debug sur UART0 (T-73,
  T-74)**. Plusieurs défauts résistent parce qu'ils ne s'observent que sur carte et que le seul canal de mesure est
  **l'écran** — précisément ce qui tombe en panne dans T-71.
  **Pas par l'USB-C**, contrairement à l'idée de départ : le RP2040 n'a **qu'un seul contrôleur USB**, déjà en mode
  hôte pour le clavier, le hub et la clé, et le connecteur de programmation *est* ce contrôleur. Hôte et CDC device
  s'excluent, et basculer coûterait les périphériques dont on veut observer l'activité. UART0 (GPIO 28/29, **UEXT
  broches 3 et 4**, 3,3 V) est libre de tout cela. Côté PC : un CP2104 à 115 200 bauds.
  Le terminal marche dans les deux sens. Les caractères reçus entrent dans la **file clavier** — le Neo se pilote
  depuis le PC comme depuis son propre clavier, **écran noir compris** ; le texte de la console revient par l'écho
  `2,20`, qui existait déjà et dont seule la destination change. Une ligne par seconde donne `L=` lignes DVI en
  retard, `S=` secteurs lus, `M=` mode. Commandes préfixées par `!` : **`!s`** famines, **`!m`** mémoire, **`!z`**
  remise à zéro, **`!!`** un vrai `!`.
  **La règle T-46 s'applique ici plus qu'ailleurs** : `DSPSync` est en RAM, donc tout ce que le port y expose est
  `__not_in_flash_func` et n'utilise **pas** `snprintf` (qui vit en flash) — les nombres sortent en hexadécimal par
  une conversion maison. Une trace qui calerait le bus fausserait la mesure qu'elle sert à prendre, et c'est
  exactement la faute que 0.10.3 avait commise.
  Coût : anneau de 2 Ko (un `DIR` produit ~1,5 Ko d'un coup, le port n'en sort que ~3 Ko/s), d'où **`RAM_LIMIT`
  porté de 231 600 à 233 500** ; marge vérifiée, 29,2 Ko de tas restants.
  `make test-api` 16/16, `make test-toolbox` 10/10 ; RAM 29 208 o libres.

- **0.15.1** (2026-09-24, retour carte bmarty : « toujours pas ») — **mesure : le firmware dit s'il a vu Échap
  (T-68b)**. La correction T-68 n'a pas suffi sur carte, et deviner a assez duré. La ligne `USB settled` porte
  maintenant deux témoins, relevés **avant** que le menu ne décide : **`KEY`** si le clavier a produit au moins un
  caractère pendant la phase silencieuse — donc s'il était énuméré et si la frappe est arrivée — et **`ESC`** si le
  drapeau que lit `BOOTSelect` est posé. Les trois issues se lisent directement : `ESC` sans menu accuse
  `BOOTSelect` ; `KEY` sans `ESC` accuse le mappage de la touche ; **aucun des deux** dit que le clavier n'était pas
  encore énuméré quand la touche a été pressée — et dans ce cas aucun drapeau ne rattrapera jamais une frappe que le
  matériel n'a pas vue, il faudra afficher l'invite **pendant** les logos.
  `make test-api` 16/16, `make test-toolbox` 10/10 ; RAM 32 100 o libres.

- **0.15.0** (2026-09-24, constat carte bmarty : « je n'ai pas vmode sous dos ») — **NeoDOS 0.24.0 embarqué, avec la
  commande `MODE` (T-69)**. Aucune des 35 commandes de NeoDOS ne touchait au mode vidéo : le **mode 1 de Trinity
  n'était joignable que depuis NeoBASIC**, par `VMODE`. Or on démarre sous NeoDOS — le mode Hercules était donc, en
  pratique, hors d'atteinte. `MODE` affiche le mode courant et ses dimensions (`5,10 Get Mode`), `MODE n` en change
  (`5,9 Set Mode`) ; un numéro que le firmware refuse donne `Invalid video mode` et `ERRORLEVEL 1`.
  Côté firmware, seule l'image résidente change : `neodos_binary.h` régénérée depuis `~/Neo6502Msdos/build/neodos.bin`
  (`make -C firmware kernel`). **À retenir** : `EXIT` recharge l'image **embarquée dans le firmware**, pas le binaire
  local — c'est ce qui faisait échouer le test `09_exit` de NeoDOS depuis sa 0.23.0, sa référence étant restée à
  `0.22.0`. Régénérer l'image fait donc partie de toute livraison de NeoDOS.
  `make test-api` 16/16, `make test-toolbox` 10/10, NeoDOS 49/49, Phosphoneo 34/34 ; RAM 32 100 o libres.

- **0.14.1** (2026-09-24, retour carte bmarty : « le Esc au démarrage n'agit plus ») — **régression de la 0.13.0
  corrigée (T-68)**. En donnant aux logos un plancher de 3 s (`USB_FLOOR`, T-66) pendant lequel la console est muette,
  la 0.13.0 a repoussé de 3 à 4 s le message `Boot : auto … (Esc = menu, 3 s)` — **et avec lui la fenêtre où Échap
  était scruté**. Or on appuie pendant les logos, ce que l'ancienne séquence permettait puisque le message venait
  aussitôt : la frappe arrivait désormais **trop tôt** et était ignorée. Le gestionnaire clavier **retient**
  maintenant l'appui (`escapeSeen`, au même endroit que le drapeau `$80` du port de contrôle, remis à zéro par le
  reset clavier de P1), et `BOOTSelect` le consulte **avant** ses deux attentes. Échap compte donc dès que le clavier
  est énuméré, logos compris ; l'appui consommé par le menu est retiré du port de contrôle pour que le 6502 ne le
  voie pas une seconde fois.
  À savoir : ce chemin **n'est pas testable automatiquement** — `BOOTSelect` tourne dans `DSPReset`, avant le premier
  cycle 6502, donc ni `tests/api` ni le `--type-keys` de Phosphoneo (programmé en cycles) ne peuvent l'atteindre ;
  vérifié en essayant sept instants de frappe, aucun n'ouvre le menu, y compris avant la régression. **Validation sur
  carte uniquement.**
  `make test-api` 16/16, `make test-toolbox` 10/10, Phosphoneo 34/34 ; RAM 32 100 o libres.

- **0.14.0** (2026-09-24, demande bmarty : « tu peux faire un dump spécifique au Hercules, pas MDA ? ») — **la police
  du mode 1 est celle du vrai générateur de caractères MDA (T-67)**. Réponse à la question posée : **il n'existe pas
  de police Hercules distincte**. En mode texte, la carte Hercules reprend tel quel le générateur de caractères
  **MDA** d'IBM — sa nouveauté est le mode graphique, pas les glyphes. La police précédente venait de
  `Lat15-VGA14.psf` (console Linux) : la bonne hauteur, mais un dessin **VGA**, plus épais et plus large, pas celui
  d'un MDA. Elle est remplacée par le relevé du générateur MDA publié dans l'**Ultimate Oldschool PC Font Pack v2.2**
  de VileR (int10h.org), fichier `Bm437_IBM_MDA.otb`, sous **CC BY-SA 4.0** (source et licence versionnées dans
  `firmware/scripts/assets/`, attribution portée en tête du header généré).
  Le MDA dessine dans une cellule **9 × 14** dont la neuvième colonne reste vide, sauf pour les semi-graphiques
  `$C0-$DF` où elle réplique la huitième afin que les traits se joignent. Trinity n'exportant que `$20-$7F`,
  **aucun glyphe n'est tronqué** par notre cellule de 8 colonnes, et l'espacement d'origine est conservé puisque notre
  cellule 9 × 14 a elle aussi sa neuvième colonne vide. 87 des 96 glyphes changent ; le coût mémoire est **nul**
  (la table est en flash). Génération : `firmware/scripts/mda14.py` (rendu FreeType à la taille native de la fonte
  bitmap) ; `vga14.py` est conservé pour qui préfère la variante VGA.
  `make test-api` 16/16, `make test-toolbox` 10/10, Phosphoneo 34/34 ; RAM 32 100 o libres.

- **0.13.0** (2026-09-24, idée bmarty : « bloquer le DVI après les logos, attendre 3 secondes, puis afficher tout le
  reste ») — **les logos restent visibles au démarrage (T-66)**. Ils étaient balayés par les messages d'énumération :
  la console écrit dans la même mémoire, et passé la ligne 29 l'écran **défile** — plus il y avait de périphériques,
  plus vite ils disparaissaient. Les phases sont réorganisées : **P0** dessine les logos puis fait taire la console
  (`CONSetQuiet`) ; **P1** découvre l'USB **en silence**, avec un **plancher de 3 s** (`USB_FLOOR`) ; **P2** rétablit
  la console et affiche tout d'un coup — bannière, bilan de la barrière, stockage, fuseau, menu `boot/`.
  L'idée a un mérite que mes propres propositions n'avaient pas : **l'attente ne coûte rien**. La barrière de calme
  de T-32 patientait déjà à cet endroit, et l'énumération se déroule pendant que les logos sont à l'écran.
  `make test-api` 16/16, `make test-toolbox` 10/10 ; RAM 32 100 o libres.
  **Validé carte le 2026-09-24** : les logos tiennent leurs trois secondes, et **plus aucun trait rouge au
  démarrage** — ce qui achève T-58.

- **0.12.5** (2026-09-24, **les traits rouges sont réglés**) — **conversion de palette par mots de 32 bits (T-58)**.
  Après trois essais infructueux — cinq tampons TMDS, priorité du DMA (qui a **empiré** les choses), quatre tampons de
  ligne — la mesure avait fini par dire l'essentiel : core 1 ne manque pas de cycles ni d'avance, il manque de **bande
  passante mémoire**. Or le callback de ligne, exécuté **en interruption sur le cœur même de l'encodeur**, faisait pour
  chaque ligne de 320 pixels **320 lectures d'octets, 320 lectures de table et 320 écritures de 16 bits**. En traitant
  quatre pixels par mot de 32 bits, on tombe à **80 lectures et 160 écritures** : moitié moins de transactions sur le
  bus, précisément la ressource qui manquait. L'alignement est garanti à la déclaration des tampons, donc rien à
  vérifier à l'exécution.
  **Carte : plus aucun trait rouge.** Le résidu qui subsistait au démarrage a disparu avec la 0.13.0 (T-66), qui
  sépare l'énumération silencieuse de la phase d'affichage du texte.
  Coût : environ 120 octets de code en RAM, d'où **`RAM_LIMIT` porté de 230 000 à 231 000** (marge vérifiée : 31 Ko de
  tas restants, dont 11,5 Ko de tampons TMDS ; la pile de core 0 vit dans le scratch, hors `.bss`).
  `make test-api` 16/16, `make test-toolbox` 10/10 ; RAM 32 108 o libres.

- **0.12.4** (2026-09-24) — **le clavier de bmarty a un pavé numérique intégré, et il lui fallait le rapport HID (T-65)**.
  « Le Num Lock ne fonctionne pas », « la touche **l** devrait afficher le chiffre **3** » : cette seconde phrase est la
  signature d'un pavé **intégré**, celui des claviers compacts où `j k l` donnent `1 2 3`. Le relevé du clavier sur le
  PC le confirme — un **1A2C:0B2A**, deux interfaces HID. Or ce basculement est fait **par le clavier lui-même**, et il
  ne le fait que si l'hôte lui envoie le **rapport de sortie HID** annonçant Num Lock : exactement celui qui allume les
  diodes. En retirant T-40 en 0.10.12, parce qu'elle détruisait la pile USB, j'avais donc aussi privé ce clavier du
  seul moyen d'apprendre l'état du verrou. Refait comme le backlog le prévoyait : la demande est **enregistrée** par
  `KBDLockLEDUpdate` et **émise par `KBDSync`, entre deux `tuh_task()`** — jamais depuis un callback, ce qui était la
  faute de T-40.
  **T-64** : le pavé donne désormais **toujours** ses chiffres (décision bmarty, revient sur T-41). Num Lock garde son
  état et sa lecture par `2,23`, mais ne change plus ce que produisent les touches.
  **T-58** : passer de 3 à 5 tampons TMDS a été essayé sur carte et n'a **rien changé** — l'encodeur ne manque pas
  d'avance mais de débit. Revenu au défaut, l'essai est consigné.
  `make test-api` 16/16, `make test-toolbox` 10/10 ; RAM 32 172 o libres.
  **Validé carte le 2026-09-24** : le pavé intégré bascule (`j k l` donnent `1 2 3`) **et le jeu tourne** — l'émission
  du rapport hors callback ne reproduit donc pas le désastre de T-40, qui tuait tout programme en quelques secondes.
  Sur T-48, cela ne prouve rien à soi seul : c'est un binaire de plus qui tombe du bon côté, et seuls des essais
  répétés diront si la relecture (0.12.0 à 0.12.3) a supprimé la cause.

- **0.12.3** (2026-09-24, fin de la relecture) — dernier défaut trouvé dans les tables API :
  `3,23 Get Current Working Directory` écrivait à une adresse **et** sur une longueur toutes deux données par le
  programme, sans vérifier leur somme ; près du haut de la mémoire, l'écriture la dépassait. Relus **sans défaut** :
  les sept tables de la toolbox, les groupes 4, 6, 7, 8, 9, 11 et 13, ainsi que `QDSetPattern`, les chaînes de
  QuickDraw et les blocs du modem CDC, qui bornent tous correctement.
  **Bilan de la relecture (0.12.0 à 0.12.3) : 19 défauts corrigés** sur environ 15 000 lignes — dont une faute
  matérielle atteignable en une commande (`2,10` sur la ligne 0), un gel complet de la machine (lecture série sans
  octet disponible) et une écriture sans aucune limite (blitter `12,3`). Tous du même profil : ce qu'ils écrasent
  dépend de la disposition des variables, donc du binaire — la signature de T-48.
  `make test-api` 16/16, `make test-toolbox` 10/10 ; RAM 32 240 o libres.

- **0.12.2** (2026-09-24, relecture lot 3) — **le blitter complexe pouvait écrire sans aucune limite (T-61)**.
  `12,3` ne vérifiait que la **première** adresse de chaque zone : `width` étant sur 16 bits, une seule ligne pouvait
  copier 64 Ko, et `height` (jusqu'à 255) fois `stride` (jusqu'à 65535) faisait avancer le pointeur de près de
  **16 Mo**. Tous ces champs sont lus dans une structure que le programme 6502 écrit lui-même — c'était donc une
  écriture illimitée dans ce qui suit la zone. `BLTSimpleCopy`, dans le même fichier, vérifie pourtant début **et**
  fin. Désormais chaque ligne est rejetée si elle ne tient pas entièrement dans sa zone. C'est vraisemblablement le
  défaut le plus grave de toute la relecture, et le blitter est très sollicité — NeoLegacy s'en sert pour tous ses
  décors. Également : `mos.cpp` débordait de sept octets son tampon de paramètres sur une commande de 255 caractères.
  `make test-api` 16/16, `make test-toolbox` 10/10 ; RAM 32 272 o libres.

- **0.12.1** (2026-09-24, relecture lot 2) — **huit défauts de plus**, du même profil que la 0.12.0 : graphismes,
  console, éditeur, lien série et tables API.
  **Images** : `GFXDrawImage` ne testait pas le `-1` que `GFXFindImage` peut renvoyer et lisait **avant** la mémoire
  graphique ; et cette adresse est calculée à partir de compteurs lus **dans le fichier de graphismes**, donc fournis
  par le programme — au maximum elle atteignait 97 Ko pour une zone de 32 Ko.
  **Tuiles** : avec 255 tuiles, l'adresse de base vaut déjà 32 768 pour 32 768 octets ; et la tilemap, lue dans la RAM
  6502 avec des dimensions tirées d'elle-même, sortait des 64 Ko si le programme la plaçait haut.
  **`CONInsertLine`** était doublement cassée, à la différence de sa symétrique `CONDeleteLine` : la boucle faisait
  varier `y1` mais copiait toujours `y-1` vers `y`, si bien que **rien ne se décalait** ; et `CONCopy` prenant des
  `uint16_t`, insérer à la **ligne 0** donnait `y-1` = 65535, soit une lecture plusieurs mégaoctets plus loin — une
  adresse invalide sur RP2040, donc une **faute matérielle**. Atteignable par `2,10`.
  **Éditeur** : ligne lue et réécrite à une adresse donnée par le 6502, jusqu'à 255 octets au-delà de la mémoire.
  **Lien série** : quatre débordements — `sBuffer[256]` écrit jusqu'à l'indice 256, `fileName[32]` rempli avec une
  longueur pouvant aller à 255, une adresse 16 bits pointant hors d'une zone graphique de 32 Ko, et un transfert sans
  borne de fin. Tout cela alimenté par ce qui arrive sur la ligne série.
  **Groupe 10** : les six transferts par blocs (I2C, SPI, UART) recevaient adresse **et** longueur sur 16 bits sans
  jamais vérifier leur somme.
  `make test-api` 16/16, `make test-toolbox` 10/10 ; RAM 32 272 o libres.

- **0.12.0** (2026-09-23, relecture du code demandée par bmarty) — **huit écritures ou lectures hors limites**,
  toutes déclenchables depuis un programme 6502 et toutes du profil de T-48 : ce qu'elles écrasent dépend de la
  disposition des variables, donc du binaire.
  **Chargement de fichier** (`FIOReadFile`) : `cpuMemory[loadAddress+i]` sans borne — `loadAddress` et `loadSize`
  faisant 16 bits chacun, l'écriture allait jusqu'à **64 Ko au-delà** de la mémoire 6502 ; idem vers la RAM graphique.
  **Bloc de commentaire** du même fichier : garde **inversée**, le pointeur ne commençait à avancer qu'après le 32ᵉ
  caractère et ne s'arrêtait plus — un commentaire `.NEO` de plus de 64 caractères écrivait sans limite.
  **`maths.cpp`** : `sprintf` d'un `%f`, une quarantaine de caractères, à une adresse 6502 quelconque.
  **Lecture de ligne console** : jusqu'à `addr+256` sans vérification.
  **`fileimplementation.cpp`** : lecture vers `gfxObjectMemory` non bornée (32 Ko de débordement), et
  `uint16_t(0x10000-address)` qui **vaut 0 à l'adresse 0** — un transfert à l'adresse 0 ne copiait rien, en silence.
  **`sndmanager.cpp`** : `>` au lieu de `>=`, `channel[4]` lu hors tableau par `8,3`.
  **`serial.cpp`** : `SERReadByte` attendait **indéfiniment** ; un programme lisant le port série sans octet
  disponible **figeait toute la machine**, boucle du bus comprise — alors que l'historique du fichier affirme qu'un
  délai avait été ajouté en 2024. Borné à 100 ms (T-34).
  **Émulateurs** : `neo` et Phosphoneo avaient les mêmes lectures de fichier sans aucune borne. Un modèle de
  référence qui se corrompt masque sur PC ce qui casse sur carte — corrigés tous les deux.
  `make test-api` 16/16, `make test-toolbox` 10/10 ; RAM 32 372 o libres.

- **0.11.6** (2026-09-23) — **la priorité DMA est annulée, et `5,40` mesure enfin quelque chose (T-57)**. Sur carte, la
  0.11.5 a rendu les traits **bien pires** : donner au DMA la priorité sur les cœurs prend de la bande passante à
  **core 1, l'encodeur**. L'essai n'est pas perdu — il désigne l'affamé. Surtout, il a fallu constater que
  `late_scanline_ctr` de PicoDVI est un **état**, pas un cumul : `dvi.c` l'incrémente quand une ligne manque et le
  **décrémente dès que le pipeline rattrape**. Le lire depuis `DSPSync`, 95 fois par seconde, le retrouvait presque
  toujours à zéro — d'où un « `DVI` = 0 » qui a blanchi l'affichage toute la journée **à tort**, et fait écarter la
  piste des lignes en retard. Désormais le **callback de ligne** (core 1, toutes les 31 µs) échantillonne et cumule
  dans `lateTotal`, que `5,40` renvoie. La leçon vaut pour la suite : vérifier ce que compte un compteur avant de
  conclure de son zéro. RAM 32 372 o libres.

- **0.11.5** (2026-09-23) — **traits rouges : le DMA passe devant les cœurs (T-56)**. L'outil `VRAMCHK` a tranché : la
  **mémoire vidéo reste saine** pendant que les traits défilent. Le défaut est donc **après la mémoire**, dans le chemin
  vers l'écran — et sans rapport avec la panne des programmes, qui reste ouverte (T-48). Les trois canaux TMDS sont
  servis par **trois canaux DMA séparés**, dont PicoDVI ne demande jamais la priorité, alors que son propre commentaire
  avertit : « we really don't want the FIFOs to bottom out ». Pendant la lecture d'un secteur sur la clé, core 0 copie
  à pleine vitesse et prive ces canaux d'accès mémoire : une lane se vide et peint un trait — le rouge étant le
  troisième. Une ligne dans `DVIStart` suffit :
  `bus_ctrl_hw->priority = BUSCTRL_BUS_PRIORITY_DMA_R_BITS | BUSCTRL_BUS_PRIORITY_DMA_W_BITS`, ce que la fiche
  technique recommande pour du DMA temps réel, sans coût mémoire. Cela explique aussi que le mode 1 soit épargné : il
  n'a qu'un encodage par ligne et ses lanes éteintes lisent un canal noir constant, insensible à une famine.
  RAM inchangée (32 408 o libres).

- **0.11.4** (2026-09-23) — **débordement des tableaux MSC (T-54)** : une case au-delà, à chaque accès disque. En
  suivant les traits rouges jusqu'à leur source, on arrive à `usb_storage.cpp`, qui indexait `msc_fatfs_volumes[]` et
  `msc_volume_busy[]` — tous deux de taille `CFG_TUH_DEVICE_MAX`, soit **5** avec le hub — **par l'adresse USB
  elle-même**. Or TinyUSB distribue les adresses **1 à 5** : l'adresse 0 est celle de l'énumération. Une clé qui
  obtient la dernière adresse écrit donc **hors des tableaux** : un octet parasite pour le drapeau d'occupation, et
  **une structure `FATFS` entière** — des centaines d'octets — par-dessus ce que l'éditeur de liens a placé juste
  après. À chaque lecture de secteur. Avec un hub, un clavier, une souris, le modem et la clé, cette adresse est
  atteinte en pratique.
  Ce que le débordement écrase **dépend du binaire**, ce qui explique enfin pourquoi la carte semblait se comporter au
  hasard (**T-48**) ; et quand il tombe dans `graphicsMemory`, on voit des octets parasites — la couleur 1 de la
  palette par défaut étant `255,0,77`, ils s'affichent en **rouge** (**T-38**). Cohérent avec toutes les mesures de la
  journée : `UN`, `OV` et `DVI` obstinément à 0, car il n'y a aucune anomalie de bus ni d'affichage — seulement de la
  mémoire écrasée. Correction : emplacement = adresse − 1, et toutes les indexations bornées (`mscSlot`).
  RAM inchangée (32 408 o libres). `make test-api` 16/16, `make test-toolbox` 10/10.

- **0.11.3** (2026-09-23, reproducteur bmarty : **Tab dans NeoDOS déclenche les traits rouges à coup sûr**) —
  **quatre tampons de ligne au lieu de deux (T-53)**. Tab, c'est la complétion : elle parcourt le répertoire, soit la
  rafale FatFs la plus dense que le clavier sache produire. Avec ce reproducteur et les mesures (`5,40` obstinément à
  0, traits **en mode 0 seulement**), le mécanisme se laisse enfin nommer : en mode 0, l'encodeur lit **trois fois** le
  même tampon de ligne — un passage par canal TMDS, **le rouge en dernier** — pendant que le callback de ligne, qui
  tourne en interruption **sur le même cœur**, n'avait que **deux** tampons à alterner. Quand core 0 sature la mémoire
  pour FatFs, l'encodeur décroche, le callback revient sur le tampon qu'il est en train de lire, et seule la troisième
  passe voit les données neuves : bleu et vert justes, rouge faux. `late_scanline_ctr` reste à 0, car le tampon TMDS
  est bien publié à l'heure — c'est sa **source** qui a changé sous lui. Le mode 1 ne fait qu'un encodage par ligne,
  d'où l'absence de traits. Désormais **4 tampons**, dimensionnés pour le plus large mode **couleur** (320 pixels,
  mode 0) au lieu du plus large mode tout court (720, monochrome, qui passe par `monoLine`) : quatre tampons coûtent
  ainsi **moins** que les deux anciens. RAM 32 408 o libres (−208 o de tampons, marge sous `RAM_LIMIT` portée de 80 à
  264 o). `make test-api` 16/16, `make test-toolbox` 10/10.

- **0.11.2** (2026-09-23) — **`RXUNDER` et `TXOVER` comptés (T-52)**, et avec eux une hypothèse forte pour T-48. La
  mesure carte a montré que, l'écran perdu, **Ctrl+Alt+AltGr redémarre encore la carte** : le firmware tourne, ce n'est
  donc pas lui qui se bloque. En relisant `processor_pio.cpp` : la boucle du bus appelle `pio_sm_get(pio1,0)` pour
  l'adresse et pour la donnée d'une écriture, or cette fonction du SDK est `return pio->rxf[sm];` — elle **ne vérifie
  pas que la file contient quelque chose**. Un firmware qui arrive avant la machine PIO lit un mot périmé, puis écrit
  `cpuMemory[adresse fantôme] = donnée fantôme` : **le programme 6502 est corrompu pendant que le firmware continue**,
  exactement le tableau observé. Et comme tout dépend de la vitesse relative des deux, un binaire dont le code chaud
  tombe mieux en cache lit plus souvent dans le vide — **le mécanisme par lequel la panne devient sensible au
  placement**. `5,41` prend désormais un index : 0 TXSTALL, 1 RXSTALL (tous deux normaux pendant une commande API),
  **2 RXUNDER** et **3 TXOVER** (fautifs). `BUS.NEO` affiche `UN` et `OV` en tête de ligne.
  ⚠️ **Mesuré le jour même : `UN` reste à 0**, au repos comme à la frappe. L'hypothèse est donc **infirmée** — la boucle
  ne lit jamais de file vide et le commentaire du code dit vrai. Les compteurs restent, ils écartent définitivement
  cette famille de causes. `make test-api` 16/16.

- **0.11.1** (2026-09-23, premières mesures carte avec `BUS`) — **durée passée loin du bus (T-50)** et **outils
  utilisables (T-51)**. La mesure au repos a montré que TX **et** RX montent, ce qui était prévisible : servir une
  commande API cale forcément le PIO, puisque le 6502 boucle sur le port de contrôle pendant que le firmware
  travaille. Compter les calages ne suffit donc pas — c'est leur **durée** qui sépare le sain du pathologique.
  **`5,42 Get Bus Timing`** rend la plus longue `DSPSync` (P0 = 0 : clavier, tâche USB, clignotement) et la plus
  longue commande API (P0 = 1), en microsecondes, chronométrées dans la boucle du bus par le timer matériel ; `BUS.NEO`
  les affiche (`SY` et `CM`). **Enseignement immédiat : `DVI` reste à 0** — l'encodeur n'est jamais en retard, core 1
  va bien. Cela écarte T-38 pour cette panne et confirme que les glitches de la barre de menus ne sont pas des lignes
  en retard. **T-51** : `LATE` et `BUS` sortaient sur n'importe quelle touche, alors qu'il faut pouvoir taper pendant
  la mesure — seul Échap sort désormais. `make test-api` 16/16 ; RAM 32 224 o libres (marge de 80 o sous `RAM_LIMIT`,
  le prix de l'instrumentation).

- **0.11.0** (2026-09-23, demande bmarty : instrumenter la carte sans sonde, tout doit passer par l'écran) —
  **compteurs de décrochage du bus 6502 (T-49)**, prérequis de T-48. La machine PIO génère l'horloge PHI2 du 6502
  (side-set GPIO 21) : quand le firmware est en retard, elle cale et l'horloge s'arrête — le processeur est **étiré**,
  jamais nourri d'un octet faux. C'est la bonne nouvelle du programme PIO, et ça oriente T-48 : la panne ne vient pas
  d'un octet corrompu sur le bus. Ces calages, le matériel les enregistre gratuitement dans `PIO_FDEBUG`, dont les bits
  sont collants jusqu'à réécriture : `TXSTALL` quand la donnée d'une lecture n'était pas prête, `RXSTALL` quand la file
  d'adresses n'a pas été vidée à temps. `HWBusProbe()` — **en RAM**, la leçon de T-46 — les échantillonne depuis
  `DSPSync` (~95 Hz) et compte les fenêtres contenant au moins un calage ; la boucle du bus, elle, ne paie rien.
  **`5,41 Get Bus Stalls`** rend les deux compteurs au 6502 (P0-3 TX, P4-7 RX, `$FF` en P0 pour remettre à zéro) et
  l'outil **`BUS.NEO`** les affiche à l'écran avec `5,40` (lignes DVI en retard), pour voir laquelle des deux famines
  se produit. Coût : 8 octets de RAM. Test `tests/api/busstall.asm` (0 sous `neo`, qui n'a pas de PIO).
  `make test-api` 16/16, `make test-toolbox` 10/10 ; RAM 32 376 o libres.

- **0.10.12** (2026-09-23) — ⚠️ **la bissection de cette nuit n'a PAS trouvé la cause : elle a mesuré un effet de
  placement du code, et c'est désormais prouvé.** `trinity-0.10.12-USB.uf2` et `trinity-0.10.12b-banniere-USB.uf2` sont
  compilées du **même code source** et ne diffèrent que par la chaîne de version affichée au démarrage : la première
  échoue systématiquement, la seconde fait tourner `legdiag` et le jeu (carte, 2026-09-23). Voir T-48. `bisect-I` et 0.10.12 sont fonctionnellement identiques (même taille d'UF2, même RAM, seules
  quelques instructions déplacées) et pourtant la première fait tourner `legdiag` et le jeu de façon stable, la seconde
  non. Les deux corrections ci-dessous restent justes en elles-mêmes — elles suppriment de vraies fautes — mais **rien
  ne prouve qu'elles corrigent la panne**, et les verdicts « OK / KO » des neuf flashs sont à relire comme des tirages
  dépendant du binaire, pas comme des causes. La vraie piste devient un défaut marginal en temps (boucle du bus du
  6502, IRQ USB sur core 0, cache XIP), que le moindre déplacement de code fait basculer. Ce qui a quand même été
  corrigé — depuis la 0.10.3, **tout programme mourait peu après son lancement sur la carte** (`legdiag` de NeoLegacy, le jeu lui-même), sans
  que `neo` ni Phosphoneo n'en montrent rien. Neuf flashs ont isolé **deux causes indépendantes** :
  **(1) T-46 — le sondage du curseur dans `DSPSync`.** 0.10.3 y avait ajouté `RNDCursorUpdate()`, qui vit en flash et
  s'exécute en entier ~95 fois par seconde, alors que `DSPSync` est `TIMECRITICAL` — placée en RAM — et appelée depuis la
  boucle qui sert le bus du 6502. Les deux autres fonctions qu'elle appelle respectaient la règle : `KBDSync` est
  `__time_critical_func`, `CONBlinkSync` sort immédiatement sauf deux fois par seconde. Le sondage disparaît : l'état du
  curseur est désormais **publié là où il change** (`MSESetPosition`, `MSEOffsetPosition`, `MSESetVisible`,
  `MSEInitialise`, `CURSetCurrent`, `GFXSetMode`). Le bénéfice visé par 0.10.3 est conservé — avec T-44, le callback de
  ligne ne touche ni code ni données en flash.
  **(2) T-40 retirée — les LED des touches de verrouillage.** Les allumer suppose d'envoyer un rapport de sortie HID,
  c'est-à-dire un transfert de contrôle ; émis depuis `tuh_hid_mount_cb` et depuis le callback de rapport — donc depuis
  `tuh_task` — il détruisait la pile USB hôte. C'est le terrain de T-31 : sur RP2040, TinyUSB partage l'endpoint EPX
  entre les transferts bulk du MSC et les interrupt du HID. L'état des verrous et `2,23 Get Lock Keys` **restent**
  (T-41 en dépend pour lire les touches) ; seules les diodes s'en vont, à refaire avec une demande mise en file et
  émise depuis la boucle principale, hors de tout callback.
  `make test-api` 15/15, `make test-toolbox` 10/10 ; RAM 32 544 o libres ; `~/neo-carte/trinity-0.10.12-USB.uf2`
  (**ne fonctionne pas sur carte** ; `~/neo-carte/bisect-I-sans-led-USB.uf2`, de contenu équivalent, fonctionne).

- **0.10.10** (2026-09-23, retour carte bmarty : « late plante à nouveau ») — **outil `LATE` réellement reconstruit**.
  La 0.10.5 avait retiré de `late.asm` son journal de débogage en RAM **et, par mégarde, la routine `cr`** qu'il utilise
  encore ligne 38 : l'assemblage échouait, `LATE.NEO` n'a donc jamais été régénéré et la clé a gardé la version qui se
  plante. `cr` est rétablie, et les outils carte ont désormais une cible de construction, **`make outils`**
  (`tests/api/outils/*.asm` → `~/neo-carte/cle-usb/*.NEO` via `mkneo.py` de Neo6502Msdos), pour qu'un binaire périmé ne
  puisse plus se faire passer pour une correction. `LATE.NEO` 198 o, `TZPARIS.NEO` inchangé. Firmware inchangé.

- **0.10.9** (2026-09-22, piste pour la régression de NeoLegacy sur carte) — **l'image du curseur ne sort plus de la flash
  dans le callback DVI (T-44)**. 0.10.3 a sorti du callback de ligne les *appels de fonction* en flash, mais **pas les
  données** : `CURGetCurrent` renvoie un pointeur dans `cursor_data`, tableau `const` donc en flash, et le callback y
  lisait un octet par pixel de curseur — jusqu'à 256 accès XIP par trame, sur le cœur dont la ligne doit être encodée à
  l'heure, pendant que core 0 martèle la flash. C'est la contention que T-38 traque. Elle ne se voyait pas tant que le
  curseur restait caché (il l'est au reset depuis 0.9.3) ; **NeoLegacy 0.29.1 est le premier programme à l'afficher**
  (`11,2`). `RNDCursorUpdate` copie désormais l'image en RAM (256 o, seulement quand le curseur change) et le callback ne
  lit plus que de la RAM. Mesurable sur carte : à curseur visible, `5,40 Get Late Scanlines` (outil `LATE.NEO`) doit
  donner moins de lignes en retard qu'en 0.10.8. **C'est une hypothèse sur la panne de NeoLegacy, pas une preuve** :
  seule la carte tranchera. RAM 32 508 o libres (−256 o) ; `~/neo-carte/trinity-0.10.9-cursor-ram-USB.uf2`.

- **0.10.8** (2026-09-22, revue du code des 0.10.x en cherchant la régression de NeoLegacy) — **état du curseur publié
  d'un bloc (T-43)**. `RNDCursorUpdate` (0.10.3) écrivait ses sept champs un par un dans des variables `volatile` que
  core 1 recopiait au début de trame : core 1 pouvait lire un **mélange de deux états** — une position neuve avec une
  largeur ancienne, ou `enabled` alors que le pointeur d'image n'était pas encore écrit — là où l'ancien code (0.10.2 et
  avant) calculait tout d'un bloc dans le callback. Deux emplacements désormais (`cursorSlot[2]`) : core 0 remplit celui
  que core 1 ne lit pas, puis publie l'index par une écriture d'un octet, atomique sur le M0+ et précédée d'un `__dmb()`.
  Le curseur n'est plus jamais dessiné depuis une image nulle. Même réserve que 0.10.7 : fichier compilé pour la carte
  seulement, aucun test automatique, à valider carte.
  `~/neo-carte/trinity-0.10.8-cursor-slot-USB.uf2`, RAM 32 760 o libres.

- **0.10.7** (2026-09-22, trouvé en cherchant la régression de NeoLegacy sur carte) — **curseur souris aux bords de l'écran
  (T-42)**. `RNDCursorUpdate`, introduite en 0.10.3 pour sortir le calcul du curseur du callback de ligne, faisait ses
  soustractions en **non signé** : `x -= xHit` (le point chaud) passe à ~65530 dès que le pointeur approche le bord gauche
  ou haut, et `w = xGSize - x` donnait 1 726 au lieu d'une largeur tronquée. Les gardes du callback rejetaient ces valeurs,
  donc le curseur **disparaissait** au lieu d'être découpé (aucune corruption mémoire : les tampons de ligne ont assez de
  marge). Le calcul est désormais signé et découpe les quatre bords : `skipX`/`skipY` disent combien de colonnes et de
  lignes de l'image du curseur sauter, `w`/`h` ce qui reste, et le curseur est désactivé s'il sort complètement — modes 0
  et 1. Ce fichier n'est compilé que pour la carte (ni `neo` ni Phosphoneo ne l'ont), donc **aucun test automatique ne le
  couvre** : vérifié par compilation, à valider carte.
  `make test-api` 15/15, `make test-toolbox` 10/10 (inchangés : aucun ne voit ce fichier).
  `~/neo-carte/trinity-0.10.7-cursor-clip-USB.uf2` (435 712 o), RAM 32 764 o libres.

- **0.10.6** (2026-09-22, retour carte bmarty : « num lock ou caps lock ne rendent pas leur service ») — **les touches de
  verrouillage agissent enfin (T-41)**. La 0.10.5 n'allumait que les diodes : l'amont ne consulte jamais les verrous
  (`KBDMapToASCII` ne regarde que Shift) et remappait le pavé numérique sur les chiffres **sans condition**, en laissant
  `/ * - + Entrée .` sans correspondance — touches mortes. Désormais :
  **Caps Lock** inverse la casse des **lettres seulement** (`a-z` ↔ `A-Z`, appliqué après la table de locale : les chiffres,
  les symboles et les caractères accentués du clavier FR ne changent pas — décision bmarty) ;
  **Num Lock** commande le pavé : allumé, les chiffres et `.` comme avant ; éteint, la navigation imprimée sur les touches
  (KP1 Fin, KP2 ↓, KP3 PgSuiv, KP4 ←, KP5 rien, KP6 →, KP7 Origine, KP8 ↑, KP9 PgPréc, KP0 Inser, KP. Suppr) ;
  `/ * - +` du pavé donnent leur caractère quels que soient Shift et la locale, et son Entrée vaut celle du clavier.
  **Le firmware démarre Num Lock éteint** (décision bmarty) ; Scroll Lock reste un simple état avec sa diode.
  L'état des verrous a quitté `usbdriver.cpp` pour `keyboard.cpp` (commun au firmware et à `neo`, donc testable) ; le pilote
  USB ne transmet plus que les scancodes bruts et porte l'état aux diodes (`KBDLockLEDUpdate`). Le mappage choisi à l'appui
  est rejoué au relâchement, pour qu'une bascule de Num Lock touche enfoncée ne colle pas une touche.
  `2,23 Get Lock Keys` est inchangée mais sa documentation dit maintenant ce que les verrous commandent.
  Côté `neo` : nouveau crochet de test **`hid:C:LISTE`** (scancodes HID bruts, pour les touches sans ASCII) et les touches
  de verrouillage et du pavé ajoutées à la table SDL→HID (`emulator/scripts/mapper.py`). Test `tests/api/locks.asm`
  (`KEYS 61 41 17 35 2B 2F 0D 61 / LOCK 01`). `make test-api` 15/15, `make test-toolbox` 10/10.
  RAM 32 816 o libres (`padDown` : 16 o) ; UF2 435 200 o, `~/neo-carte/trinity-0.10.6-locks-USB.uf2`.

- **0.10.5** (2026-09-22, retours carte bmarty : `LATE` planté après 20 s, Num/Caps Lock n'allument rien) — **LED des touches
  de verrouillage (T-40)** : le firmware amont ne renvoyait jamais le rapport de sortie HID, donc les diodes Num/Caps/Scroll
  Lock restaient éteintes ; l'état est tenu par le firmware (basculé à chaque appui), envoyé au clavier
  (`tuh_hid_set_report`) et lisible par **`2,23 Get Lock Keys`** (bit 0 Num, 1 Caps, 2 Scroll ; à ce stade la lecture des
  caractères n'en dépendait pas — c'est la 0.10.6 qui l'a corrigé). **Outil `LATE` corrigé** : sa temporisation écrasait le registre X (boucle à vide) et son journal de
  débogage en RAM — utile seulement sous `neo` — finissait par écraser la mémoire ; il attend maintenant le timer `1,1`
  et n'écrit plus rien. `~/neo-carte/trinity-0.10.5-leds-USB.uf2`. (La note disait « `cle-usb/LATE.NEO` régénéré » : c'était faux —
  l'assemblage était cassé et le binaire est resté périmé jusqu'à la 0.10.10.)

- **0.10.4** (2026-09-22, demande bmarty : « prendre en charge le driver pour 1A2C 0B2A », message `No driver found` au
  démarrage) — **touches multimédia du clavier USB (T-39)**. Relevé sur le PC : ce clavier (China Resource Semico) expose
  deux interfaces HID — **0** boot keyboard (déjà gérée) et **1** sans protocole boot, portant une collection *Consumer
  Control* (page d'usage `$0C`, report ID 1, usage 16 bits) et une *System Control* (report ID 2 : sleep, power, wake).
  Faute de protocole, elle tombait dans le gestionnaire de manettes, qui n'avait que « No driver found » à en dire.
  Le clavier la revendique désormais d'après son descripteur (`KBDMediaClaim`), consomme ses rapports, et la dernière
  touche est lisible par **`2,22 Get Media Key`** (P0-1 = usage Consumer — `$00E9` volume +, `$00EA` volume −, `$00E2`
  sourdine, `$00CD` lecture/pause… —, P2 = bits système ; effacés à la lecture). Message `USB media keys found`.
  `~/neo-carte/trinity-0.10.4-media-USB.uf2`.

- **0.10.3** (2026-09-22, les traits rouges de 0.10.2 ont « un peu diminué, pas assez ») — deux mesures : (1) le callback
  de ligne DVI (core 1) n'appelle plus **aucun code en flash** : les informations du curseur souris (`MSEGetCursorDrawInformation`,
  `CURGetCurrent`, en flash) sont préparées par core 0 dans `DSPSync` et publiées en RAM (`RNDCursorUpdate`, T-32c) — un accès
  XIP depuis core 1 s'allonge fortement quand core 0 martèle la flash (USB, FatFs, console), d'où des lignes non prêtes ;
  (2) **`5,40 Get Late Scanlines`** expose le compteur de lignes en retard de PicoDVI, pour mesurer au lieu d'estimer
  (outil `LATE.NEO` / `late.neo6502`, boucle d'affichage, Échap pour sortir). `~/neo-carte/trinity-0.10.3-scanline-USB.uf2`.

- **0.10.2** (2026-09-22, retour carte bmarty : traits rouges nombreux à la frappe et à l'affichage) — le **lockout
  multicore du SDK** (0.9.10, pour les écritures flash) installait sur core 1 un gestionnaire d'IRQ (FIFO inter-cœurs)
  **situé en flash** : chaque interruption volait des cycles à l'encodeur TMDS, d'où des lignes non prêtes à temps (traits
  rouges). Remplacé par un **parking coopératif** : core 1 se gare lui-même dans sa boucle (code en RAM), IRQ DMA coupée,
  le temps de l'écriture (`RNDFlashPause`/`RNDFlashResume`) — plus aucune IRQ supplémentaire sur core 1, le DVI n'est pas
  démonté (image figée puis reprise, sans re-verrouillage du moniteur). `~/neo-carte/trinity-0.10.2-core1-USB.uf2`.

- **0.10.1** (2026-09-22, retour carte bmarty sur 0.10.0 : `USB settled (500 ms)` puis `USB Key found` et `Volume 0:`
  **après** NeoDOS, Échap inopérant, clavier muet ~20 s) — la barrière attendait « 300 ms sans événement », condition déjà
  vraie **avant** le début de l'énumération : elle sortait à son plancher. Elle attend maintenant un **premier événement**
  (ou le plafond, ramené à 4 s), puis le calme ; message `USB settled (N ms, D dev)`.

- **0.10.0** (2026-09-22, **à valider sur carte** : `~/neo-carte/trinity-0.10.0-boot-USB.uf2`) — **boot déterministe, étape (a)
  de l'ADR-0001** (T-32) : `DSPReset` est découpé en phases — **P0** matériel et état du firmware (aucune E/S externe),
  **P1** découverte USB jusqu'à la **barrière de calme** (`usbsettle.cpp` : chaque `mount`/`umount` HID, MSC et CDC horodate
  un événement ; P1 se termine après 300 ms sans événement, avec un plancher de 500 ms et un plafond de 5 s, message
  `USB settled (N ms)`), **P2** politique (fuseau, catalogue `boot/`, menu), **P3** UEXT puis boucle bus. L'attente de 2 s
  sur la première clé (`STOSynchronise`, heuristique de l'amont) est supprimée : le démarrage ne dépend plus du nombre de
  périphériques ni de leur ordre d'énumération — ce qui rend structurels les correctifs ponctuels T-24 (volume), T-28
  (clavier avant Échap) et le gel de 0.9.5-0.9.7. `make test-api` 14/14, `make test-toolbox` 10/10. RAM 32 840 o libres.

- **0.9.11** (2026-09-22, **validée sur carte** : `TZPARIS.NEO` règle le fuseau et synchronise l'heure, écran conservé, clavier et Échap immédiats ; retour carte bmarty : après `TZPARIS` sur 0.9.10, écran conservé mais **clavier muet pendant ~10 s**,
  périphériques toujours détectés) — pendant l'écriture flash les interruptions sont coupées sur les deux cores : l'hôte USB
  perd les siennes et TinyUSB ne se resynchronise qu'après une dizaine de secondes. `HWUSBRecover()` (T-30) pompe
  `tuh_task` pendant 300 ms juste après l'écriture (et `KBDSync()` juste avant) : la reprise est immédiate.
  `~/neo-carte/trinity-0.9.11-USB.uf2`.

- **0.9.10** (2026-09-22, retour carte bmarty : après `TZPARIS` (écriture du secteur de réglages) l'écran reste noir) — les
  écritures flash (`1,22 Write Bank`, `1,24`) ne démontent plus le DVI (`RNDSuspend`/`RNDResume` : pour un même mode, le
  moniteur ne re-verrouillait pas) : **lockout multicore du SDK** (`multicore_lockout_victim_init` sur core 1 au démarrage,
  `multicore_lockout_start/end_blocking` autour de l'effacement/programmation, IRQ coupées sur les deux cores ≈ 50-150 ms) —
  l'image se fige quelques trames, l'horloge DVI continue. `RNDSuspend`/`RNDResume` restent disponibles mais inutilisés.
  `~/neo-carte/trinity-0.9.10-USB.uf2`.

- **0.9.9** (2026-09-22, demande bmarty : « No mouse cursor overlay in monochrome ») — **curseur souris en mode 1 Hercules**
  (T-29) : superposition du curseur 16×16 sur la ligne 1 bpp dans le callback DVI (couleur 0 = pixel éteint, autre couleur =
  allumé, `$FF` transparent), même contrat qu'en mode 0 (`11,2` pour l'afficher). `neo` le faisait déjà.
  `~/neo-carte/trinity-0.9.9-USB.uf2`.

- **0.9.8** (2026-09-22, bissection carte : la variante sans synchro automatique démarre avec la clé, 0.9.7 non) — **plus de
  synchro automatique de l'heure** : `1,20` ne consulte jamais le modem ; seul `1,23 Sync Clock From Modem` le fait, à la
  demande du programme (remarque bmarty : « tant que l'on ne lit pas la date, pourquoi l'initialiser ? »). La cause du gel
  (échange AT depuis la sonde `1,20` de NeoDOS au démarrage, clé présente) reste **ouverte** : à reproduire hors démarrage
  avec `cle-usb/clocksync.neo6502` (`1,23` puis `1,20` puis `14,4`). Proposition NeoDOS : `DATE`/`TIME` appellent `1,23`
  quand la source est 0. `~/neo-carte/trinity-0.9.8-USB.uf2`.

- **0.9.7** (2026-09-22, retour carte bmarty : 0.9.6 bloquée sur `USB Storage` clé insérée, OK sans clé) — la sonde `1,20` de
  NeoDOS au démarrage lançait l'échange AT pendant l'énumération USB ; le montage de la clé (imbriqué dans l'attente de
  l'échange, qui sert l'hôte USB) figeait la carte. La synchro automatique n'est plus tentée dans les **10 premières
  secondes** après le reset ; `1,23` explicite inchangé. `~/neo-carte/trinity-0.9.7-USB.uf2`.

- **0.9.6** (2026-09-22, remarque bmarty : « ne pas jeter les messages ») — **tampon de report CDC** (`cdcserial.cpp`,
  256 o, périphérique 0) : ce que le firmware lit du modem pour ses propres échanges (synchro de l'horloge) et qui n'est
  pas sa réponse (`ready`, `WIFI GOT IP`, `+IPD…`) est rendu au programme : les lectures du groupe 14 et du routage UART
  servent d'abord ce tampon, puis le FIFO (`CDCRead`, `CDCReadAvailable`). L'échange AT lit le FIFO en direct (sinon il
  relirait son propre report). La synchro ne part toujours que sur une **lecture** de la date (`1,20`) ou `1,23`, jamais
  d'elle-même ; ce qu'on voit au démarrage est la sonde `1,20` de NeoDOS. Test `clocksync` : le modem factice émet
  `WIFI GOT IP` avant sa réponse, relu intact par `14,4`. `make test-api` 14/14. `~/neo-carte/trinity-0.9.6-pushback-USB.uf2`.

- **0.9.5** (2026-09-21, retour carte bmarty : « la date est toujours en 1970 ») — synchro modem rendue robuste : (1) la
  tentative automatique exigeait une liaison CDC inactive, or le Pico W émet des messages non sollicités au démarrage qui
  restent dans le FIFO → condition retirée tant que l'horloge n'est pas réglée (l'entrée en attente est jetée) ; (2) le SNTP
  du modem est **désactivé d'usine** : si `AT+CIPSNTPCFG?` répond `0`, le firmware l'active lui-même
  (`AT+CIPSNTPCFG=1,0,"pool.ntp.org"`, sauvé par le modem) et l'heure vient à la tentative suivante (≤ 30 s après la
  connexion Wi-Fi). `CLKModemCommand` factorise l'échange AT. Modem factice de test complété (`+CIPSNTPCFG:1,0,…`).
  `~/neo-carte/trinity-0.9.5-sntp-fix-USB.uf2`.

- **0.9.4** (2026-09-21, retour carte bmarty : « le 3 s Esc ne fonctionne pas ») — le clavier USB n'est pas encore énuméré
  quand la fenêtre s'ouvre (le hub monte la clé, le modem, puis le clavier). Le menu attend maintenant qu'un **clavier soit
  monté** (message `USB keyboard found`, `KBDIsPresent`, jusqu'à 8 s) puis ouvre les 3 s pour Échap (T-28).
  `~/neo-carte/trinity-0.9.4-esc-kbd-USB.uf2`.

- **0.9.3** (2026-09-21) — curseur souris : l'automatisme de 0.9.1 (T-27) est **retiré** sur décision bmarty : le curseur reste
  caché au reset et n'apparaît que par `11,2` (c'est au programme de le montrer). `~/neo-carte/trinity-0.9.3-USB.uf2`.

- **0.9.2** (2026-09-21) — menu de démarrage : **3 s** (au lieu de 1 s) pour appuyer sur Échap quand `boot/auto.txt` lance une
  entrée (demande bmarty : le clavier USB s'énumère pendant ce délai derrière le hub) ; message `(Esc = menu, 3 s)`.
  `~/neo-carte/trinity-0.9.2-esc-USB.uf2`.

- **0.9.1** (2026-09-21, **à valider sur carte** : `~/neo-carte/trinity-0.9.1-timezone-USB.uf2`) — **Fuseaux horaires (T-26)**,
  demande bmarty (« Europe/Paris, Europe/Belgrade… pas nécessairement la France ») : l'horloge garde l'**UTC** ; `1,20`,
  `1,21` et les horodatages FAT sont en heure locale du fuseau choisi. **`1,24 Set Time Zone`** : nom de style IANA parmi
  ~120 zones en flash (`timezone.cpp` : Europe, Afrique, Amériques, Asie, Océanie) ou décalage fixe (`UTC+2`, `UTC-3:30`,
  `+0530`) ; règles d'heure d'été Union européenne, Amérique du Nord, Australie, Nouvelle-Zélande (état 2026, sans
  historique) ; **`1,25 Get Time Zone`** (nom, décalage courant en minutes, été en cours). Réglage **persistant sur la carte**
  (pas sur la clé, remarque bmarty) : nouveau **secteur de réglages en flash** (`settings.cpp`, 4 Ko à `0x1BF000` sous les
  banques, enregistrement `NST1`, écrit par `1,24` seulement au changement, DVI suspendu ≈ 100 ms ; `neo` :
  `storage/settings.flash`), appliqué au démarrage (`Time zone Europe/Paris`). `1,23` lit aussi `AT+CIPSNTPCFG?` et retranche
  le `tz` du modem : l'heure devient UTC quel que soit le réglage du Pico W. **Curseur souris automatique (T-27)** : le curseur
  apparaît au premier mouvement de la souris tant qu'un programme n'a pas appelé `11,2` (reset = automatisme). Tests
  `timezone.asm` (Paris été, sync modem 12:34:56 UTC → 14:34:56, réglage local relu, Montréal en décembre −300, zone
  inconnue, `UTC-3:30`), `clocksync` (correctif : initialisation de l'horloge avant écriture). `make test-api` 14/14,
  `make test-toolbox` 10/10. RAM 33 372 o libres (table des zones en flash, enregistrement 256 o) ; UF2 429 568 o.

- **0.9.0** (2026-09-21, **à valider sur carte** : `~/neo-carte/trinity-0.9.0-sntp-USB.uf2`) — **Heure par le modem (T-25)**,
  demande bmarty (`DATE` = 1970 sans RTC). `1,23 Sync Clock From Modem` : `AT+CIPSNTPTIME?` sur la CDC (1 s max, hôte
  USB servi), réponse `+CIPSNTPTIME:Www Mmm dd hh:mm:ss yyyy` analysée (`CLKParseModemTime`), 1970 = pas encore d'heure
  (erreur 2), pas de modem (erreur 1) ; entrée en attente sur la liaison jetée. **Automatique** : `1,20` avec horloge non
  réglée et modem présent interroge le modem (au plus toutes les 30 s, seulement liaison inactive) — NeoDOS appelle `1,20`
  au démarrage, l'heure suit dès que le modem a son SNTP. Source `1,20` P7 = 3. **Fuseau** : réglé dans le modem
  (`AT+CIPSNTPCFG=1,tz,"serveur"`, heures entières, sauvé dans sa flash, pas de règle été/hiver) ; le firmware reçoit
  l'heure locale, cohérent avec les horodatages FAT. Test `tests/api/clocksync.asm` + modem factice sur pty
  (`tests/tools/fake_sntp_modem.py`, `NOM.modem` dans `run_neo.sh`) ; `neo` modélisant un PCF8563, la source y vaut 2.
  `make test-api` 13/13. RAM 34 304 o libres ; UF2 415 744 o.

- **0.8.3** (2026-09-21, **validé sur carte** le soir même : `Volume 0: (A:)`, invite `A:\>`, clavier, NeoBASIC lancé ; `DATE` = 1970 sans RTC, normal. **0.8.2 sur carte : gel** — invite `A:\>` affichée puis clavier mort, Échap au boot inopérant) —
  **correctif du correctif** : le diskio USB posait le drapeau « occupé » sur l'index lecteur (`pdrv`, désormais 0) et la fin
  de transfert TinyUSB l'effaçait sur l'index adresse USB (`dev_addr`) ; égaux jusqu'en 0.8.1, différents depuis le montage
  de la première clé en `0:` → le premier accès disque attendait sans fin dans `tuh_task` (le clavier était lu, jamais
  servi au 6502). Drapeau indexé par `dev_addr` partout (`usb_storage.cpp`). UF2 `~/neo-carte/trinity-0.8.3-diskio-fix-USB.uf2`.

- **0.8.2** (2026-09-21, **carte : 0.8.1 flashée le jour même**, retour bmarty en NeoDOS : invite `!:\>`, `A:` refusé, `B:` →
  `b:1:\>`) — **volumes sur carte corrigés (T-24)** : (1) l'amont montait une clé USB à son **adresse USB** (`1:` derrière
  le hub) → pas de volume 0, `A:` inexistant ; désormais la n-ième clé montée est le lecteur logique `n-1` (`0:` = `A:`,
  table lecteur ↔ adresse dans `usb_storage.cpp`, diskio traduit), message `Volume 0: (A:)` au montage ; (2) `3,26` échouait
  avant le premier montage (`f_getcwd`) et renvoyait une variable **non initialisée** (`'A' + $E0` = `!`) → volume courant
  suivi par le firmware (`FISNoteCurrentVolume`, `FISSelectVolume`), `v = 0` par défaut dans le dispatch ; (3) `3,23`
  renvoyait `1:/…` brut sur carte alors que les émulateurs donnent `/…` relatif au volume → préfixe `n:` retiré.
  **Volume par canal son (T-22, F-12 du fork)** : `8,9 Set Channel Volume` (0-100, rampe en 1/100 s, sans redémarrer
  l'onde), `8,10 Get Channel Volume` ; test `sndvol.asm` du fork (regex sur la valeur de rampe). `make test-api` 12/12.
  RAM 34 340 o libres ; UF2 413 696 o (`~/neo-carte/trinity-0.8.2-volumes-fix-USB.uf2`).

- **0.8.1** (2026-09-21, **à valider sur carte** : `~/neo-carte/trinity-0.8.1-rtos-USB.uf2`) — **Noyau RTOS 6502 (T-14 b, F-61 du
  fork)** : `kernel/rtos.asm` + `rtos_data.asm` (TCB en `$FF10-$FF6D`) compilés dans le noyau (`$FC00-$FEFB`, 5 octets de
  marge avant `$FF00`) : 4 tâches (pile `$0100` en 4 × 64 o, page zéro privée `$E0-$EF`), tourniquet sur le tick 1,12,
  `KTaskInit/Create/Yield/Sleep/Exit/Lock/Unlock/Ticks`, `KSemWait/Signal` (vecteurs `$FFC1-$FFDC`, `neo6502.inc`
  régénéré), `WAI` + lecture de `$FFFF` quand rien n'est prêt ; `$FFFE` → `KIrqHandler` (reset si l'ordonnanceur est
  inactif, comme l'amont). L'API `$FF00` n'est pas réentrante : `KTaskLock`/`KTaskUnlock` autour des appels ; NeoBASIC
  incompatible (page zéro, pile) ; NeoDOS en `$B800` n'est pas concerné. Tests `tests/api/rtos.asm` et `rtos_idle.asm`
  (démos Phosphoneo du fork, coupées par `cycles:`) : sortie **identique à la référence golden du fork**
  (`AAAAAT=0032 ABAAAAT=0064 ABAAAAT=0096 AB…`). **Titres de fenêtre sans limite (T-21)** : demande d'un autre projet
  (`WM_TITLE_MAX` 31) — le Window Manager lit le titre **en place** dans la RAM 6502 (pointeur + longueur, comme les
  menus) au lieu de le copier : jusqu'à 255 caractères, −248 o de RAM ; le programme garde la chaîne intacte tant que
  la fenêtre existe (`34,1`, `34,9`, documenté). `make test-api` 11/11, `make test-toolbox` 10/10. RAM 34 492 o libres ;
  UF2 412 160 o.

- **0.8.0** (2026-09-21, **à valider sur carte avec prudence** : `~/neo-carte/trinity-0.8.0-irq-USB.uf2`) — **Tick d'interruption
  et IRQ de trame (T-14 a, F-60/F-10 du fork)** : `1,12 Set Interrupt Tick` (1-1000 Hz, timer matériel du RP2040 sur
  core 0), `1,13`, `1,16 Set Frame Interrupt` (IRQB au début de chaque trame, posée par le callback de ligne DVI sur core 1),
  `1,17`. IRQB (GPIO 25) est tenue basse jusqu'à la lecture du vecteur `$FFFF` par le 65C02, vue par la boucle bus
  (`processor_pio.cpp` : test sur l'adresse à chaque lecture, **marge de nop réduite de 14 à 11** comme dans le fork — jamais
  mesuré sur carte) ; pas d'acquittement, pas de réentrée, ticks fusionnés sous `SEI`. Reset : tick et IRQ de trame
  arrêtés. `neo` : IRQ par cycles et par trame, relâchée sur `$FFFF`, opcode **`WAI`** (`$CB`) — corrigé par rapport au
  fork : l'IRQ prise pendant un `WAI` reprend à l'instruction suivante, pas sur le `WAI`. Tests `tests/api/` : `frameirq.asm`
  du fork (identique : 60 trames comptées, arrêt vérifié) et `irqtick.asm` nouveau (100 Hz ≈ 100 ticks/s, `WAI`, arrêt,
  2000 Hz refusé ; attendu en regex). `make test-api` 9/9, `make test-toolbox` 10/10. RAM 34 284 o libres ; UF2 410 624 o.
  **Carte** : première IRQ jamais délivrée au 65C02 par ce firmware ; à vérifier d'abord que le mode 1 Hercules et le modem
  CDC fonctionnent encore (timing de la boucle bus), puis `frameirq.neo6502` et `irqtick.neo6502`.

- **0.7.1** (2026-09-21, **à valider sur carte** : `~/neo-carte/trinity-0.7.1-latin1-USB.uf2`) — **Latin-1, locale FR, police
  console, écho de débogage (T-20, F-17/F-95/F-92 du fork)**. Console : caractères `$A0-$BF` = symboles Latin-1 en flash
  (`latin1font.h` généré par `scripts/latin1.py` depuis `font_5x7.h`), `$C0-$FF` = police utilisateur initialisée aux lettres
  accentuées au reset (`2,5` les remplace), `CONGlyph` unique pour la console, Draw Text et QuickDraw ; `fr.locale` = AZERTY
  PC en Latin-1 (l'ancienne disposition Apple devient `fm.locale`), codes 160-255 admis par `keymaps.py`. **`2,21` Set
  Console Font** : glyphes `$20-$7F` lus en place dans la RAM 6502 (8 lignes, et 14 lignes pour les cellules 9×14 du mode 1),
  rétablis par 5,9 et au reset. **`2,20` Console Debug Echo** : le texte console part aussi sur l'UART de débogage
  (stderr dans `neo`). `neo` : tampon d'arguments 512 o, sortie `cycles:` une seule fois. Tests `tests/api/` :
  `latin1.asm` (frappe AZERTY injectée `keys:2790\`#;` → `é è ç à ² 3 m`), `confont.asm`, `confont14.asm` du fork :
  sorties identiques ; `events` : attendu en regex (position souris hôte). `make test-api` 7/7, `make test-toolbox` 10/10.
  RAM 34 556 o libres ; UF2 409 600 o.

- **0.7.0** (2026-09-21, **à valider sur carte** : `~/neo-carte/trinity-0.7.0-banks-xip-USB.uf2`) — **Banques mémoire en
  flash (XIP), T-17** (décision bmarty : « je veux le XIP pour les banques »). Reprise de F-23 du fork avec le stockage en
  flash au lieu de la SRAM : **32 banques de 8 Ko** dans les 256 Ko du haut des 2 Mo (`0x1C0000`), lues en place ;
  `1,18 Select Bank` = copie flash → fenêtre 6502 (page alignée, sous `$FF00`), **sans write-back** (la fenêtre est une
  copie) ; `1,19 Get Bank Info` ; **`1,22 Write Bank`** (nouveau) : programme une banque depuis une fenêtre — sur carte,
  DVI suspendu (`RNDSuspend` : core 1 garé en RAM, DMA/PIO coupés, écran noir ≈ 150 ms), IRQ coupées, `flash_range_erase`
  + `flash_range_program` (`hardware_flash`), vérification, `RNDResume` ; une banque écrite survit aux resets et aux
  reflashages du firmware. Pages blitter `$A0`-`$BF` = banques **en lecture seule** (`12,2` banque → VRAM ; cible banque
  et `3,27` vers une banque refusés). `neo` : flash simulée dans `storage/banks.flash` (256 Ko, persistant). Test
  `tests/api/banks.asm` (`make test-api` 4/4). RAM : −708 o (routines flash résidentes en RAM du SDK), **34 636 o libres** ;
  UF2 406 528 o (le firmware occupe 0x63400, loin de la zone des banques). **Sur carte, à valider avec prudence** :
  première écriture flash sous DVI du projet (le fork l'avait écartée sans carte).

- **0.7.0, même livraison** (2026-09-21 ; préparé comme 0.6.2 mais entraîné dans le commit 0.7.0 par la session banques) — **NeoDOS 0.14.0 embarqué, chargé en `$B800`** (T-15 suite ; demande
  bmarty : NeoDOS a descendu sa base de `$C000` à `$B800` pour retrouver 2,5 Ko de marge, ADR-004 de Neo6502Msdos, et
  externalisé `ATTRIB`). `hconvert.py … neodos B800` dans les trois Makefiles (firmware, common, emulator) : `NEODOS_LOAD = 0xb800`, `NEODOS_SIZE =
  0x27f1` (10 225 o) ; `MEMInitialiseMemory` et `1,3` pointent `jmp (0)` sur `$B800`. Programmes 6502 : `$0800-$B7FF`.
  Sans cette reprise, `EXIT` de NeoDOS 0.14.0 relançait l'ancienne image 0.12.0 en `$C000` à côté de la nouvelle.
  Vérifié dans `neo` : bannière `NeoDOS version 0.14.0`, `MEM` = 45 056 / 17 408, `EXIT` relance la 0.14.0.

- **0.6.1** (2026-09-21, émulateur seulement) — **`neo` : crochets de test** (T-19, repris du fork sans sa partie IRQ) :
  arguments `cycles:N` (sortie + `memory.dump`), `shot:C:FICHIER` (capture PPM), `text:C:FICHIER` (texte console),
  `keys:C:TEXTE` (frappe automatique, `\n` = Entrée), `mouse:C:X,Y,B` (souris et boutons). `tests/toolbox/run_neo.sh`
  lit `NOM.args` ; `events.asm` (groupe 33, souris + « ab ») est automatisé : sortie identique au fork.
  `make test-toolbox` 10/10, `make test-api` 3/3.

- **0.6.0** (2026-09-20, **à valider sur carte** : `~/neo-carte/trinity-0.6.0-volumes-clock-USB.uf2`) — **Reprises du fork
  demandées par NeoDOS (T-18, mémo T-10)** : **volumes** (F-102 : `3,24` Volume Info, `3,25` Select Volume, `3,26` Get Current
  Volume, préfixe `n:` dans tous les chemins du groupe 3 ; carte : lecteurs logiques FatFs, clés USB montées à leur adresse
  USB — `FF_VOLUMES` = 4 déjà dans `firmware/lib/fatfs` ; `neo` : `storage`, `storage1`..`3`), **`3,27` File Read Paged**
  (F-16 : lecture directe en RAM 6502 / VRAM / RAM graphique ; le Resource Manager l'utilise désormais), **date et heure**
  (F-14 : `1,20` Get / `1,21` Set Date Time, `clock.cpp` — PCF8563 à `$51` sur l'I2C UEXT si présent, sinon horloge
  logicielle sur le timer 100 Hz ; `neo` modélise le PCF8563 sur l'heure de l'hôte). **Horodatage FAT** : Trinity
  compile sa propre FatFs → `FF_FS_NORTC = 0` et `get_fattime()` calculé depuis l'horloge du firmware
  (`firmware/sources/hardware/clock.cpp`) : les fichiers écrits par NeoDOS/NeoBASIC sur la clé sont datés (le fork ne
  l'avait que sur SD via la RTC du RP2040, inutile ici). Diffs du fork appliqués en fusion 3 voies depuis l'amont
  `dc70908` (conflits : `FISReadFileHandleBuffer` déjà présent) ; `neo` : répertoire courant par volume initialisé
  paresseusement. Tests `tests/api/` (`make test-api`) : `readpaged.asm` et `datetime.asm` du fork (sorties identiques,
  seconde en regex), `volumes.asm` nouveau (3,24-26, ouverture `1:vol1.txt`). RAM 35 344 o libres ; UF2 406 528 o.
  Reste à faire pour NeoDOS : dates dans `3,18`/`3,16` (demande 3 du mémo).

- **0.5.6** (2026-09-20, **à valider sur carte** : `~/neo-carte/trinity-0.5.6-hercules-USB.uf2`) — **Toolbox en mode 1
  Hercules** (T-12, dernier point) : tout pixel de QuickDraw passe par `_QDPut` — en 1 bpp le gris de la toolbox
  (couleur 9 : barres de titre inactives, items et contrôles désactivés) devient un **damier**, les autres couleurs leur
  bit 0 (15 = allumé, 0 = éteint : cadres blancs, barres blanches à texte noir, comme en mode 0) ; `32,14 CopyBits`
  a un chemin pixel par pixel hors mode 0 (sources BYTE/PAIR/BITS, actions copy/masked/solid) au lieu de l'erreur 2.
  Police 6×8 système conservée (lisible en 720×350). Test `tests/toolbox/hercules.asm` (5,9 → 1, PaintRect, gris,
  CopyBits BITS, fenêtre « Herc », retour en mode 0 ; pixels lus par `5,33`) : OK dans `neo`, capture conforme.
  `make test-toolbox` 9/9. RAM inchangée (35 620 o libres) ; UF2 401 408 o. **T-12 est complète côté `neo`** ;
  toute la 0.5.x reste à valider sur carte.

- **0.5.5** (2026-09-20, **à valider sur carte** : `~/neo-carte/trinity-0.5.5-resources-USB.uf2`) — **Toolbox : groupe 38
  Resource Manager** (T-12), repris du fork : fichier de ressources NR1 sur le stockage (`tools/toolbox/mkres.py`,
  `mkfont.py` repris de l'archive), ouvert sur un canal (`38,1`), table lue à la demande (`38,3` Count, `38,4` Find
  type/id, `38,5`/`38,6` Info, `38,7` Load dans une page du blitter `$00`/`$90`, `38,8` Use Font = Load + `32,15`), rien de
  mis en cache côté RP2040. Adaptations : pas de `3,27` (lecture paginée locale `_RSReadPaged`), nom de fichier par tampon
  fixe (T-13), `FISReadFileHandleBuffer` (F-16 du fork) ajouté aux deux hôtes (`fileimplementation.cpp`, `hardware.cpp`
  de `neo`) ; `RSReset` au reset. Test `res.asm` + `test.res` (police `dejavu9.nf1` chargée en `$90:0000` et
  sélectionnée) : sortie identique au fork. **La toolbox du fork est intégralement reprise (32-38), mode 0.**
  RAM inchangée (35 620 o libres) ; UF2 400 384 o.

- **0.5.4** (2026-09-20, **à valider sur carte** : `~/neo-carte/trinity-0.5.4-dialogs-USB.uf2`) — **Toolbox : groupe 37
  Dialog Manager** (T-12), repris du fork sans modification (`toolbox_dialogs.cpp`, `dialogs.h`, `group37_dialogs.inc`) :
  dialogues modaux construits depuis un descripteur en RAM 6502 (fenêtre + items : boutons, cases, radios, champs,
  textes ; bouton par défaut avec anneau, Entrée/Échap), `37,2` Alert (message + Yes/No centrés), `37,3` Dialog Event
  (consomme les événements du groupe 33 destinés au dialogue) ; `DLReset` au reset. Aucune dépendance à la locale
  constatée dans le code (la note de T-12 visait les textes accentués des tests golden Phosphoneo). Test `dlg.asm` du
  fork : sortie identique ; capture : alerte « Save? » avec « Yes » par défaut. 35620 o de RAM libres ; UF2 397824 o.

- **0.5.3** (2026-09-20, **à valider sur carte** : `~/neo-carte/trinity-0.5.3-controls-USB.uf2`) — **Toolbox : groupe 36
  Control Manager** (T-12), repris du fork sans modification (`toolbox_controls.cpp`, `controls.h`, `group36_controls.inc`) :
  24 contrôles liés à une fenêtre — bouton, case à cocher, bouton radio, ascenseur, champ de texte (texte dans la RAM
  6502) — `36,1` New … `36,10` Key ; `CTWindowDisposed` rebranché dans le Window Manager (les contrôles partent avec
  leur fenêtre) ; `CTReset` au reset. Test `ctl.asm` du fork : sortie identique. RAM +480 o (`controls[24]`),
  35 776 o libres ; UF2 390 656 o.

- **0.5.2** (2026-09-20, **à valider sur carte** : `~/neo-carte/trinity-0.5.2-menus-USB.uf2`) — **Toolbox : groupe 35 Menu
  Manager** (T-12), repris du fork sans modification (`toolbox_menus.cpp`, `menus.h`, `group35_menus.inc`) : barre de menus
  (12 lignes, 6 menus), menus déroulants suivis par `35,3` Menu Select / `35,4` Track / `35,5` Track End, descripteurs
  lus en place dans la RAM 6502 (titre, items : drapeaux désactivé/coché/séparateur), `35,6`/`35,8` drapeaux d'item,
  `35,7` Dispose ; les fenêtres recouvertes par un menu reçoivent un update (`WMInvalidate`). `MNReset` au reset. Test
  `menu.asm` du fork : sortie identique. RAM +56 o (36 256 o libres) ; UF2 384 000 o.

- **0.5.1** (2026-09-20, **à valider sur carte** : `~/neo-carte/trinity-0.5.1-events-USB.uf2`) — **Toolbox : groupe 33 Event
  Manager** (T-12), repris du fork (`toolbox_events.cpp`, `events.h`, `group33_events.inc`) : file unique de 32 événements
  (clavier down/up/auto, souris down/up/move/molette, 4 timers, update/activate des fenêtres), `33,1` Init (masque),
  `33,2` Get Next Event, `33,3` Available, `33,4` Flush, `33,5` Set Timer, `33,6` Status. Crochets dans `keyboard.cpp`
  (`EVTPostKey` ; touches de fonction traitées à l'appui seulement, comme le fork) et `mouse.cpp` (`EVTPostMouseMove`,
  `EVTPostWheel`, `EVTPostMouseButtons`) ; `EVTReset` au reset ; le Window Manager poste réellement ses événements
  (crochet no-op retiré). Tests : `wm.asm` avec `EVENTS = 1` → sortie **identique au fork, lignes `EV` comprises** ;
  `evtimer.asm` identique ; `manuel/events.asm` (souris + « ab ») pour la carte, `neo` de Trinity n'injectant pas d'entrées.
  RAM : +384 o (file de 32 × 8 o + timers), 36 312 o libres ; UF2 379 392 o.

- **0.5.0** (2026-09-20, **à valider sur carte** : `~/neo-carte/trinity-0.5.0-toolbox-USB.uf2`) — **Toolbox, première livraison
  (T-12) : groupe 32 QuickDraw et groupe 34 Window Manager**, repris du fork (`archive/bmarty-main-2026-09-19`,
  `toolbox_quickdraw.cpp`, `toolbox_windows.cpp`, `config/toolbox/group32_quickdraw.inc`, `group34_windows.inc`, ADR-01),
  mode 0 d'abord (décision bmarty). Adaptations : pas de pages de banques (`$A0+`) ni de sources blitter 2 bits / doublées
  (`12,3` amont : `BLTGetRealAddress`, `BLTLoadArea`, `BLTCopyArea` exposés par `blitter.cpp`) ; `CONGlyph` (police 6×8
  système, `$C0-$FF` UDG) dans `console.cpp` ; les groupes ≥ 32 sont dispatchés par `DSPToolbox()` en flash
  (`dispatch_toolbox.h`, `makedispatch.py` R22 du fork) pour ne pas grossir `DSPHandler` copié en RAM ; `QDInitGraf` et
  `WMReset` au reset. **Pas encore repris** : Event Manager (33) — les événements update/activate des fenêtres sont
  ignorés (crochets no-op dans `toolbox_windows.cpp`), le programme redessine après chaque appel — et Control Manager (36).
  Tests : `tests/toolbox/quickdraw.asm`, `quickdraw2.asm`, `wm.asm` (du fork, journal console recopié en RAM `$2000`,
  fin `jmp $FFFF` sous `neo`), `make test-toolbox` → sorties **identiques à celles du fork** (hors lignes `EV`).
  RAM : +428 o (`windows[8]`, ordre Z), 36 696 o libres ; UF2 375 808 o (+14 336 o de flash).

- **0.4.1** (2026-09-20, **validé sur carte** le soir même : bannière `v0.4.0 dirty` = ce code avant le tag ; `boot/neobasic.bin`
  lancé par `auto.txt`, `vmode 1` → curseur visible, `list` lisible, numéros de ligne soulignés comme l'encre rouge du mode 0,
  `vmode 0` → retour ; UF2 reconstruit avec la bannière `v0.4.1-1-g10724fe` : `~/neo-carte/trinity-0.4.1-mda-USB.uf2`)
  — **NeoBASIC en mode 1 (T-16)**. La 0.4.0 (NeoDOS résident, menu `boot/`) est validée par la même séance.
  Exploration du « problème BASIC / MDA » dans `neo` (captures d'écran de la fenêtre SDL) : (1) `cls` remplissait la
  mémoire console avec l'encre 7 codée en dur → en mode 1 (F-52 : 7 = allumé + souligné + gras) chaque défilement
  repeignait les cellules vides **soulignées sur toute la ligne** ; (2) le codage F-52 des attributs sur les bits de
  l'encre rendait les encres de NeoBASIC (`02colours.inc`) : 7 blanc → gras souligné, 6 cyan (mots-clés de `list`) →
  gras souligné, 2 vert (prompt) et 3 jaune → soulignés, **11 orange (constantes de `list`, encre conservée ensuite) →
  clignotant** (le `1` de `vmode 1` et le texte suivant disparaissaient une demi-seconde sur deux). Décision bmarty :
  **codage fidèle à l'IBM MDA** — l'octet d'attribut est `papier << 4 | encre` : encre 0 = éteint, 1 = souligné, 2-7 =
  normal, 8-15 = gras ; papier 1-7 = inverse, papier 8-15 = clignotant (`CONMDADecode`, `console.cpp`). Avec NeoBASIC :
  texte et mots-clés normaux, constantes en gras, numéros de ligne soulignés, rien ne clignote ; le curseur inverse
  toujours la cellule en 1 bpp (avant : XOR avec l'encre, invisible pour une encre paire). L'encre par défaut de la console
  est 7 dans tous les modes. Vérifié dans `neo` (`print`, défilement, `cls`, `cursor`, `input`, `list`, attributs, 1 → 0).
  **Écran noir sur carte expliqué** : bmarty observait après `vmode 1` depuis NeoBASIC (0.3.0) un écran noir, signal
  présent, sans activité, alors que `mda.neo6502` fonctionnait ; protocole carte : `vmode 0` tapé à l'aveugle ramène l'image
  (BASIC vivant), idem en 0.3.0, rien ne change en attendant. Reproduit dans `neo` avec la console 0.3.0 : `vmode 1` au prompt
  → **0 pixel allumé**. Cause : après `vmode`, NeoBASIC n'imprime rien (pas de « Ready ») et n'affiche que le curseur,
  que la console dessinait par XOR avec l'encre courante — l'encre du prompt est le vert (2), bit 0 nul, donc **aucun pixel
  inversé en 1 bpp** : écran vide, curseur invisible, jusqu'à ce qu'on tape quelque chose. `mda.neo6502` n'a pas de curseur.
  Corrigé par le curseur toujours inversé (ci-dessus) ; vérifié dans `neo` (curseur visible en haut à gauche).

- **0.4.0** (2026-09-20, **à valider sur carte** : `~/neo-carte/trinity-0.4.0-neodos-USB.uf2`) — **NeoDOS remplace
  NeoBASIC comme environnement résident (T-15)**, décision bmarty du jour. Le firmware embarque `neodos_binary.h`
  (NeoDOS 0.12.0, dépôt Neo6502Msdos, image brute `$C000-$E854`, 10 325 o) au lieu de `basic_binary.h` ;
  `MEMInitialiseMemory` et `1,3` (« Load BASIC ») chargent NeoDOS depuis la flash et pointent `jmp (0)` sur `$C000` ;
  le premier `1,3` du noyau applique toujours le choix du menu `boot/` (entrée par défaut affichée : `1 NeoDOS`).
  La copie racine `neobasic.bin` de la 0.2.0 est retirée : **NeoBASIC se lance par `boot/neobasic.bin`** (= `bin/basic.bin`
  du dépôt Neo6502Basic, image `$800`) et `boot/auto.txt` ; `boot/neodos.neo` devient inutile. Vérifié dans `neo` :
  sans `boot/`, NeoDOS exécute `AUTOEXEC.BAT` (`ECHO … > RESULT.TXT`, `VER` = NeoDOS 0.12.0) ; avec `boot/neobasic.bin`
  + `auto.txt`, NeoBASIC démarre. UF2 360 960 o (−18 944 o par rapport à 0.3.1), RAM inchangée (225 020 o).
  Conséquence pour NeoDOS : `EXIT` (1,3 + `jmp (0)`) relance NeoDOS ; le stub de survie `$0100` n'est plus nécessaire
  sur Trinity (T-11 réduit).

- **0.3.1** (2026-09-20, **à valider sur carte** : modes 0 et 1, lignes noires des bordures verticales, chargement de fichiers)
  — **budget mémoire (T-13)** : −5 580 o de RAM, −33,8 Ko d'UF2, sans changement fonctionnel. (1) `std::string` de l'API
  fichiers tirait `functexcept.o` de libstdc++ (précompilé **avec** exceptions) → `__cxa_throw`, pool d'urgence des
  exceptions (constructeur statique + `malloc` au démarrage) et dérouleur libgcc, que le script de lien du SDK place en
  RAM (3,8 Ko) ; le SDK compile déjà en `-fno-exceptions`, ce n'était donc pas une option de compilation mais un effet
  de lien. Remède : `firmware/sources/hardware/cxxthrow.cpp` (les `std::__throw_*` → `panic`, `new (nothrow)` → `malloc`)
  et `firmware/include/cxx_no_extern_string.h` forcé par `-include` (instancie `std::string` dans nos objets, sans
  exceptions, au lieu de `string-inst.o`) : libstdc++ ne fournit plus que `new_handler.o` et `hashtable_c++0x.o`, plus
  aucun constructeur statique. (2) `blackChannel[360]` (1 440 o) supprimé : les lignes noires sont remplies par le mot
  constant `TMDS_BLACK_WORD` (stores seuls, pas de lecture — ni RAM ni flash — dans le callback de ligne de core 1).
  (3) `make -C firmware size` + `RAM_LIMIT` (ci-dessus). Le code commun (`firmware/common`) est inchangé : `neo` et
  Phosphoneo ne sont pas concernés. Correction : les « 41 Ko libres » notés le matin omettaient `.data` ; le vrai chiffre
  en 0.3.0 était 31,5 Ko.

- **0.3.0** (2026-09-20, **validé sur carte** : `mda.neo6502` en Hercules, bascules 0 → 1 et 1 → 0 à chaud depuis le BASIC) — **mode vidéo 1
  Hercules** 720×350 × 1 bpp, console 80×25 en cellules 9×14 (police MDA 8×14), attributs MDA (bits de l'encre :
  1 allumé, 2 souligné, 4 gras, 8 clignotant ; papier bit 0 = inverse — **codage remplacé en 0.4.1**, T-16), 2 pages écran, sprites/tilemaps/images en
  1 bpp (XOR) — F-51/52/53/55 du fork, **sans le mode 2** (320×256, retiré sur décision bmarty). `5,9 Set Graphics
  Mode` 0/1, `5,10 Get Graphics Mode`, encre = entrée 1 de la palette (blanc ; ambre/vert via `5,32`). Quatre
  corrections trouvées sur carte (le fork n'avait jamais tourné) : (1) division dans l'IRQ DMA du correctif PicoDVI →
  masque ; (2) encodage 1 bpp une seule fois par ligne, voies TMDS partagées (décalages par voie, extension du
  correctif PicoDVI) au lieu de trois copies (lignes en retard) ; (3) core 1 garé coopérativement, jamais réinitialisé
  ; (4) chaînage DMA coupé avant l'abandon des six canaux (un canal abandonné était relancé par son partenaire :
  signal sans image). Connu : les codes couleur 2/3/6 des messages de démarrage donnent « souligné » en mode 1
  (par conception, ils ne s'affichent qu'en mode 0).

- **0.2.1** (2026-09-19, **à valider sur carte**) — **lecture UART par blocs (10,13) via le modem USB corrigée** :
  `UARTRReadBlock` attendait les octets dans une boucle sans jamais servir l'hôte USB (`tuh_task`, appelé
  seulement par `KBDSync` entre deux appels API) : seuls les octets déjà dans le FIFO CDC (≤ 1 Ko) étaient
  lus, le reste n'arrivait jamais → timeout 5 s, erreur. Vu sur carte avec ProphetGui : `/cat` (30 octets,
  lu octet par octet) passait, `/list` (≈ 1 Ko lu en bloc) donnait « liste indisponible ». Invisible dans les
  émulateurs (pty lu directement). Correctif : `KBDSync()` dans la boucle d'attente, comme `serialmanager.cpp`.

- **0.2.1** (2026-09-19, **validé sur carte** : ProphetGui affiche le catalogue de 3617.fr) — lecture par blocs CDC : l'hôte USB est servi pendant l'attente (`cdcserial.cpp`, R16).
- **0.2.0** (2026-09-19, **validé sur carte** : `boot/auto.txt` → netinfo.neo démarre seul et obtient l'IP) — BASIC découplé et menu de démarrage.
  **BASIC découplé** (projet Neo6502Basic) : si `neobasic.bin` (= `bin/basic.bin` d'un build de `basic/`) est à la
  racine du stockage, il est chargé en `$800` au démarrage et par `1,3` à la place de la copie embarquée
  (message `NeoBASIC from storage (neobasic.bin)`) ; sinon le BASIC embarqué sert. Une nouvelle version du BASIC
  se teste donc en copiant un fichier sur la clé, sans reflasher.
  **Menu de démarrage** : si la clé a un répertoire `boot/`, ses fichiers `.neo` (programmes, exécutés à leur
  adresse d'exécution) et `.bin` (images pour `$800`, comme BASIC) sont listés au démarrage avec NeoBASIC :
  `Boot : 1 NeoBASIC  2 telemon.neo  3 …` ; une touche 1-9 choisit, Entrée ou 3 s = NeoBASIC (ou `neobasic.bin`).
  Le choix est appliqué au premier `1,3` du kernel (`jmp (0)`) ; les `1,3` suivants reviennent au BASIC.
  **Démarrage automatique** : `boot/auto.txt` contient le nom d'un fichier de `boot/` → `Boot : auto nom (Esc = menu)`,
  lancé après 1 s sauf Échap (→ menu). Un `.neo` sans adresse d'exécution ou illisible est signalé et NeoBASIC
  démarre. Complémentaire de l'`autoexec` de NeoBASIC (programme BASIC lancé par NeoBASIC lui-même).

- **0.1.0** (2026-09-19) — **TinyUSB 0.21.0** au lieu de 0.16.0 (amont) : le pilote hôte RP2040 de 0.16 lisait
  **un secteur en 2,5 s** derrière le hub 4 ports (transferts bulk sur les « interrupt endpoints », latches
  partagés — tinyusb #3533/#1261) ; avec la refonte HCD de 0.21 (EPX, double tampon) : **1 ms**. Mesuré sur
  carte (clé 8 Go FAT32, clavier, modem). Conséquences : FatFs (R0.15) copié dans `firmware/lib/fatfs`
  (TinyUSB 0.21 ne le livre plus), `tinyusb_board` retiré (BSP pour SDK 2.x, inutilisé). Messages console
  `MSC SCSI inquiry failed` / `MSC filesystem mount failed, FatFs error NN` quand une clé n'est pas montée.
  Constats carte du 2026-09-18 : alimenter la carte par un bloc secteur (le port USB-C d'un PC ne suffit
  pas : clavier/hub décrochent) ; une clé 60 Go USB 3 n'énumère pas, une 8 Go USB 2 oui.
- **0.0.1** (2026-09-18) — amont `dc70908` + modem USB CDC (F-90/F-93), message `USB serial modem found`.

## Écarté
Le mode 2 (320×256 × 16 couleurs) du fork : retiré de Trinity (décision bmarty 2026-09-19).
