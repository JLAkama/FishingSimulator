# 🎣 Fishing Simulator (Roblox)

Jeu de pêche Roblox : pêche avec mini-jeu, poissons de 7 raretés, îles thématiques avec boss poissons, boutiques, niveaux, rebirth et boutique Robux.

Le projet est organisé pour **[Rojo](https://rojo.space)** : tout le code Luau est dans `src/`, la carte est générée par script, et les modèles 3D des poissons sont générés avec **Blender** (`blender/generate_fish.py`).

---

## ✨ Fonctionnalités

| Système | Détails |
|---|---|
| **Pêche** | Clic sur l'eau → bouchon → touche (`!`) → mini-jeu : garder l'hameçon 🪝 dans la **barre verte mobile** qui oscille de haut en bas jusqu'à remplir la jauge |
| **Cannes à pêche** | 10 cannes en 5 designs low-poly (planche « Fishing Rod Progression ») : **Branche de bois** (Commun), **Steampunk** (Rare), **Glace** (Épique), **Magma volcanique** (Légendaire), **Céleste cosmique** (Mythique), avec lumières, particules et aperçu 3D dans la boutique. Stats : *Puissance* (mini-jeu plus facile), *Chance*, *Portée*, vitesse de touche. Débloquées par **niveau** puis achetées en gold |
| **Raretés** | Commun, Peu commun, Rare, Épique, Légendaire, Mythique, Secret (+ Trophées de boss) |
| **Poissons** | 64 poissons (8 par zone) + 6 trophées de boss. Donnent de l'**XP** (à la prise) et du **gold** (à la vente) |
| **Zones** | Île Principale, Grand Océan, Île de la Jungle (niv. 5), Île Désertique (15), Île Gobelin / Pirate (30), Île Enneigée (50), Île Volcanique (75), Île des Abysses (100). Chaque zone augmente la difficulté de la pêche **et du boss** |
| **Boss poissons** | Un boss par île thématique (Silure Ancestral, Ver des Sables Géant, Requin Fantôme du Capitaine, Léviathan de Glace, Serpent de Magma, Kraken des Abysses), il nage au bout du ponton, frappe des zones (cercle rouge à esquiver). Vie / dégâts / récompenses × `BossMult` de la zone |
| **Armes** | 7 armes en 5 designs low-poly (planche « Weapon Progression ») : **Épée en Arête** (Commun), **Lame Harpon** / **Harpon Doré** (Rare), **Dague de Givre** / **Dague du Blizzard** (Épique), **Épée de Minerai Volcanique** (Légendaire), **Trident Céleste** (Mythique), avec aperçu 3D en boutique |
| **Appâts** | 6 appâts consommés à chaque lancer, augmentent le taux de drop des poissons rares |
| **Vente** | PNJ vendeur sur l'île centrale (vente à l'unité ou « Tout vendre ») |
| **Rebirth** | Remet niveau / gold / cannes / appâts à zéro → +50 % gold, +10 % chance, +25 % dégâts par rebirth |
| **Boutique Robux** | Boosts Chance ×2, Gold ×2, XP ×2 (15 min / 1 h), sac de gold, passes permanents (Chance ×2, Gold ×2, Grand Sac) |
| **Bateaux** | 6 bateaux pilotables (Barque, Bateau de Pêche, Hors-bord, Voilier, Navire Pirate, Yacht de Luxe) achetés au **Chantier Naval** du port, appelés depuis les panneaux 🚤 des pontons ou **directement dans l'eau** (bouton « Appeler mon bateau » / touche **B** en nageant). Conduite ZQSD / WASD / flèches / joystick, places passagers, on peut pêcher depuis le bateau. Le bateau **tangue** sur les vagues et **s'incline** dans les virages ; rames, hélices, voiles, drapeaux, barre et radar sont animés, avec écume à la proue et sillage |
| **Course** | Maintenir **Shift** (PC), bouton **Courir** (mobile) ou **L3** (manette) : vitesse 16 → 30, barre d'endurance ⚡ qui se vide et se recharge, champ de vision élargi et poussière sous les pieds. Réglages dans `Settings.Sprint` |
| **Coffres au trésor** | 6 coffres par île (3 en bois, 2 dorés, 1 légendaire avec colonne de lumière), à ouvrir en maintenant E : or et XP selon l'île, couvercle qui s'ouvre et pluie de pièces, puis recharge par joueur (10 min / 20 min / 1 h, sauvegardée). Réglages dans `Config/Chests.lua` |
| **Tutoriel** | Tuto guidé à la première partie (équiper la canne, lancer, mini-jeu, vendre, s'équiper, explorer) avec flèche lumineuse vers les lieux ; rejouable avec la tuile **AIDE** |
| **Sons** | Plouf du bouchon, gros plouf + signal quand ça mord, moulinet pendant le mini-jeu (si configuré), éclaboussure + jingle quand on attrape un poisson (plus de notes pour les rares), plouf quand il s'échappe, coups de rame de la barque, sifflement et impact des coups d'épée, bruit de l'arme qu'on dégaine, moteur des bateaux (si configuré). Sons intégrés à Roblox par défaut, remplaçables par tes IDs dans `Config/Sounds.lua` |
| **Animations** | Poissons qui nagent (ondulation tête → queue) et attaquent (recul + morsure) : boss, poissons d'ambiance qui nagent et sautent hors de l'eau autour du joueur, poisson qui se débat quand on le pêche |
| **Autres** | Index des poissons, voyage entre îles, sauvegarde DataStore, leaderboard |

---

## 🗺️ Carte

Générée au lancement (`src/server/World/`), disposition fidèle à la *World Map* :

```
   Île Volcanique (NO)                    Île Enneigée (NE)
Île de la Jungle (O)    ÎLE PRINCIPALE    Île Désertique (E)
   Île des Abysses (SO)                   Île Gobelin / Pirate (SE)
```

- **Grand océan** de 7200 × 7200 studs, fermé par une **chaîne de montagnes** enneigées infranchissable (+ mur invisible) : bouées qui balisent les routes, voiliers et barques au mouillage, serpents de mer, îlots rocheux avec palmiers
- **Île Principale** (rayon ~460 studs) : grande place pavée avec fontaine et statue du Premier Pêcheur, marché, 4 boutiques à colombages (enseignes, auvents rayés, fenêtres, cheminées, lanternes, décor par métier), Autel de Renaissance, village d'une quinzaine de maisons avec jardins, phare rouge et blanc sur un rocher au nord-est, 3 pontons de pêche, plages avec parasols
- **Le Port** (sud-ouest) : bassin creusé avec quais en pierre, 2 longues jetées, grand navire amarré, barques, navires au large, capitainerie (voyage), entrepôt, grue, marchandises, filets qui sèchent, lampadaires
- **Île de la Jungle** : falaise avec cascade et bassin, arbre géant, arche et temple en ruines moussus, arbres à lianes, fougères, lucioles
- **Île Désertique** : pyramide à sommet doré, obélisques, village fortifié en adobe, oasis avec palmiers, tentes, cactus, colonnes brisées
- **Île Gobelin / Pirate** : rocher-crâne aux yeux verts, épaves de navires pirates, camp gobelin avec tentes et feu de camp, cabanes, drapeaux ☠, coffres au trésor, canons
- **Île Enneigée** : montagne de glace, lac gelé avec bonshommes de neige, igloos, chalets, sapins enneigés, pics de glace, banquise autour de l'île
- **Île Volcanique** : immense volcan fumant avec cratère de lave, rivières de lave, bassins de lave, forge en ruines avec braseros, arbres morts
- **Île des Abysses** : temple englouti lumineux, portail violet, pics noirs, cristaux, coraux et champignons phosphorescents, bulles

Chaque île thématique a un ponton (tourné vers l'île principale) avec un panneau 🚤 pour appeler son bateau, une arche d'entrée avec son nom et son niveau, et son boss qui nage au bout du ponton.

**Nature détaillée** : arbres avec racines, branches, brindilles et feuillage en plusieurs tons (lianes dans la jungle), palmiers courbés, sapins à étages, bambous, hibiscus, fougères, herbes hautes, fleurs, champignons, souches et troncs moussus, roseaux sur les plages, nénuphars sur les bassins, cactus, virevoltants et ossements dans le désert, tas de neige, cheminées de cendres, varech et anémones lumineuses dans les Abysses, papillons, lucioles et feuilles qui tombent (particules), herbe animée du Terrain.
Le **StreamingEnabled** est activé (carte très grande) ; un écran de chargement s'affiche pendant la génération (~quelques dizaines de secondes).

> **Retoucher la carte à la main** : lance le jeu en Studio, copie `Workspace.Map` et sauvegarde le Terrain, colle-les dans la place. Tant que `Workspace.Map` a l'attribut `Generated = true` **et** la bonne `MapVersion` (`MapBuilder.VERSION`), le script la réutilise. Une carte plus ancienne est effacée et régénérée automatiquement.

---

## 🐟 Modèles des poissons (Blender)

Style **low-poly Roblox à facettes** (planche « Reference 3D Roblox Low-Poly ») : corps en sections octogonales, plaque de tête, nageoires plates, décor selon le **Style** du poisson dans `Config/Fish.lua`. Colonnes : côté, face, dessus, pose de **nage**, pose d'**attaque**.

![Référence low-poly](docs/previews/fish_reference.png)
![Concepts 1](docs/previews/fish_concepts_1.png)
![Concepts 2](docs/previews/fish_concepts_2.png)

| Concept | Poisson en jeu | Zone | Rareté |
|---|---|---|---|
| Poisson Cristallin | Poisson Cristallin | Île des Abysses | Épique |
| Poisson Toxique (#19) | Poisson Toxique | Île de la Jungle | Légendaire |
| Poisson Steampunk (#17) | Poisson Steampunk | Île Centrale | Secret |
| Poisson de l'Espace (#11) | Poisson de l'Espace | Île des Abysses | Légendaire |
| Poisson Tempête | Poisson Tempête | Grand Océan | Légendaire |
| Poisson Candy (#12) | Poisson Candy | Île Centrale | Mythique |
| Poisson Volcanique (#4) | Poisson Volcanique | Île Volcanique | Rare |
| Poisson des Sables (#2) | Poisson des Sables | Île Désertique | Rare |
| Poisson de Neige | Poisson de Neige | Île Enneigée | Rare |
| Poisson de Feu | Poisson de Feu | Île Volcanique | Épique |
| Poisson de la Forêt (#5) | Poisson de la Forêt | Île de la Jungle | Épique |
| Poisson Électrique (#6) | Poisson Électrique | Île des Abysses | Rare |
| #1 Cristal de feu | Poisson Cristal de Feu | Île Volcanique | Légendaire |
| #3 Cristal de glace | Poisson Cristal de Glace | Île Enneigée | Légendaire |
| #7 Pirate | Poisson Pirate | Île Gobelin / Pirate | Rare |
| #8 Champignon | Poisson Champignon | Île de la Jungle | Rare |
| #9 Nuage ailé | Poisson Nuage | Île Enneigée | Épique |
| #10 Poulpe | Poulpe des Ombres | Grand Océan | Mythique |
| #13 Squelette | Poisson Squelette | Île Gobelin / Pirate | Épique |
| #14 Pierre runique | Poisson Runique | Île de la Jungle | Secret |
| #15 Corail | Poisson Corail | Île Centrale | Rare |
| #16 Lanterne abyssale | Lanterne Abyssale | Île des Abysses | Mythique |
| #18 Poisson doré | Poisson Doré | Île Centrale | Légendaire |
| #20 Bulle | Poisson Bulle | Île Centrale | Épique |

### Générer les modèles

```bash
"C:\Program Files\Blender Foundation\Blender 5.2\blender.exe" --background --python blender/generate_fish.py
```

- Lit la liste des poissons **directement dans `src/shared/Config/Fish.lua`** (une seule source de vérité)
- Chaque poisson = **un seul mesh** + une texture « palette » (`<FishId>.png`, une case de couleur par matière) + un **squelette** `Root → Body → Head / Tail1 → Tail2` + deux animations **`Swim`** (boucle) et **`Attack`**
- Exporte `blender/export/fish/<FishId>.fbx` (+ `.png`), `blender/export/bosses/<BossId>.fbx` et `blender/export/fish_library.blend`
- Options : `-- --only VolcanicFish SnowFish` (quelques poissons), `-- --no-rig` (mesh statique)
- Aperçu : `blender --background blender/export/fish_library.blend --python blender/render_preview.py -- sortie.png VolcanicFish SnowFish`

### Importer dans Roblox

1. Studio → **Avatar → Import 3D** → choisis un `.fbx` (garde le **rig** coché ; la texture est intégrée au FBX)
2. Range le modèle dans `ReplicatedStorage/Assets/FishModels/<FishId>` (boss : `ReplicatedStorage/Assets/BossModels/<BossId>`). **Le nom du modèle doit être l'Id exact** (ex. `VolcanicFish`)
3. C'est tout : le jeu l'utilise automatiquement. `FishAnimator` anime directement les **os** (nage + attaque) par code, sans avoir à uploader d'animation. Les animations `Swim` / `Attack` sont aussi dans le FBX si tu veux les importer dans l'Animation Editor.

> Tant qu'un modèle n'est pas importé, le jeu construit un **modèle de secours en Parts** du même style low-poly (segments tête / corps / queue), animé de la même façon. Le jeu est donc jouable tout de suite.

### Animations en jeu

- **Boss** : le serveur ne déplace qu'une hitbox invisible ; chaque client calcule la même trajectoire (`BossPath`) et affiche le modèle qui **nage** en continu et joue l'**attaque** à chaque frappe de zone
- **Poissons d'ambiance** (`AmbientFish`) : jusqu'à 70 poissons de la zone nagent sous la surface autour du joueur, souvent **en bancs** de 4 à 8, et **sautent** hors de l'eau
- **Prise** : le poisson pêché sort de l'eau en se débattant et mord dans le vide

---

## 🎮 Console et manette

Le jeu se joue à la manette (Xbox, PlayStation, manette sur PC) :

| Action | Manette |
|---|---|
| Changer d'outil (canne / arme) | **L1 / R1** |
| Lancer la ligne / attaquer | **R2** (vise le centre de l'écran, sinon l'eau devant le personnage) |
| Mini-jeu (faire monter l'hameçon) | maintenir **A** ou **R2** |
| Courir | **L3** |
| Parler aux PNJ / ouvrir un coffre / appeler le bateau au ponton | **X** |
| Appeler son bateau en nageant | **Y** |
| Conduire le bateau / descendre | joystick gauche / **A** |
| Sac • Cannes • Bateaux • Voyage | croix **↑ → ↓ ←** |
| Naviguer dans le menu de tuiles (dont ❓ AIDE pour relancer le tuto) | **View / Share**, puis croix + **A** |
| Tuto : suivant / passer | **A** / **Y** |
| Fermer une fenêtre | **B** |

Les fenêtres sélectionnent automatiquement leur premier bouton et les textes (tuto, mini-jeu, bateau) s'adaptent à la manette, au tactile ou au clavier. Un aide-mémoire des boutons s'affiche en bas à gauche à la manette.

> **Publier sur console** : dans Studio, *Game Settings* → coche l'appareil **Console** et remplis le **questionnaire de maturité** du contenu (Creator Dashboard), sinon le jeu n'apparaît pas sur Xbox / PlayStation.

---

## 🎨 Interface (icônes)

Style des planches *Icônes d'interface* et *Stats & monnaies* : badge de **niveau** doré + barre d'**XP** dégradée, pilule d'**or** avec bouton **+** (boutique), tuiles carrées à bordure colorée (**Sac, Poissons, Cannes, Bateaux, Boutique, Voyage, Rebirth**).

![Icônes](assets/ui/icons/_planche.png)

Les icônes sont découpées depuis `assets/ui/source/` dans `assets/ui/icons/` :

```bash
"C:\Program Files\Blender Foundation\Blender 5.2\blender.exe" --background --python assets/ui/slice_icons.py
```

Pour les afficher en jeu (une image Roblox doit être importée pour avoir un ID) :

1. Studio → **Asset Manager** → **Bulk Import** → sélectionne les PNG de `assets/ui/icons/`
2. Clic droit sur chaque image → **Copy Asset ID**
3. Colle les IDs dans `src/shared/Config/UIIcons.lua` (ex. `Backpack = "rbxassetid://123456"`)

Tant qu'un ID est vide, la tuile est dessinée en interface Roblox (même style, emoji à la place de l'image). Les icônes *Quêtes, Talents, Clan, Paramètres* et le badge *Gemmes* sont découpés mais pas encore utilisés (fonctionnalités à venir).

---

## 🚀 Installation

1. Installe [Aftman](https://github.com/LPGhatguy/aftman), puis dans le dossier du projet :
   ```bash
   aftman install
   ```
   (ou installe Rojo à la main : extension VS Code *Rojo* ou `rojo` 7.4)
2. Installe le **plugin Rojo** dans Roblox Studio
3. Lance le serveur Rojo :
   ```bash
   rojo serve
   ```
4. Dans Studio : ouvre une place vide → plugin Rojo → **Connect**
5. **Game Settings → Security → Enable Studio Access to API Services** (pour les sauvegardes DataStore)
6. **Play** ▶ : la carte se génère en quelques secondes, puis ton personnage apparaît sur l'île centrale

Pour construire un fichier de place : `rojo build -o FishingSimulator.rbxl`

### Boutique Robux

Crée tes *Developer Products* et *Game Passes* sur le Creator Dashboard, puis remplace les `Id = 0` dans `src/shared/Config/Monetization.lua`.
En Studio, les articles avec `Id = 0` sont **accordés gratuitement** pour tester (`Settings.StudioFreePurchases`).

---

## 📁 Structure

```
src/
├── shared/                      → ReplicatedStorage.Shared
│   ├── Config/
│   │   ├── Settings.lua         réglages globaux (niveau de la mer, sac, sauvegarde)
│   │   ├── Rarities.lua         raretés + tirage avec la chance
│   │   ├── Zones.lua            îles / zones (niveau requis, difficulté, thème, multiplicateur boss)
│   │   ├── Fish.lua             liste des poissons (+ trophées de boss)
│   │   ├── Rods.lua             cannes à pêche
│   │   ├── Baits.lua            appâts
│   │   ├── Weapons.lua          armes
│   │   ├── Bosses.lua           boss poissons
│   │   ├── Progression.lua      XP par niveau, rebirth, paramètres du mini-jeu
│   │   ├── Monetization.lua     produits Robux et game passes
│   │   ├── Boats.lua            bateaux pilotables
│   │   ├── UIIcons.lua          IDs des icônes d'interface
│   │   └── Sounds.lua           sons (IDs perso + sons intégrés)
│   ├── Util/
│   │   ├── Format.lua           1.2K, 3.5M, minuteurs...
│   │   ├── FishModelFactory.lua modèles de poissons (importés ou de secours)
│   │   ├── FishAnimator.lua     nage + attaque (os ou segments)
│   │   ├── RodFactory.lua       designs des cannes à pêche
│   │   ├── WeaponFactory.lua    designs des armes
│   │   └── BossPath.lua         trajectoire des boss (serveur + client)
│   └── Remotes.lua              RemoteEvents / RemoteFunctions
├── server/                      → ServerScriptService.Server
│   ├── Main.server.lua          démarrage
│   ├── World/                  génération de la carte (MapBuilder, Build, Nature, Structures, Landmarks)
│   └── Services/
│       ├── DataService          sauvegarde + leaderstats
│       ├── StatsService         chance, gold, xp, dégâts, capacité
│       ├── FishingService       pêche (autorité serveur, anti-triche)
│       ├── ShopService          cannes, appâts, armes, vente, PNJ
│       ├── ProgressService      rebirth + voyage
│       ├── BossService          boss poissons (hitbox + dégâts)
│       ├── BoatService          apparition et conduite des bateaux
│       ├── LevelService         XP / niveaux
│       ├── ToolService          canne + arme dans le sac à dos
│       ├── MonetizationService  achats Robux
│       └── Notifier             notifications
└── client/                      → StarterPlayerScripts.Client
    ├── Main.client.lua
    ├── Controllers/             Data, Fishing, Combat, Effects, BossRenderer, AmbientFish, BoatController
    └── UI/                      HUD, Panels (boutiques...), Minigame, Notifications
blender/
├── generate_fish.py             génération des modèles 3D
└── render_preview.py            rendu d'aperçu des modèles
```

---

## ⚖️ Équilibrage rapide

Tout se règle dans `src/shared/Config/` :

- **Chance** : `Rarities.LuckPower` (influence de la chance sur les raretés), poids `Weight` de chaque rareté
- **Difficulté du mini-jeu** : `Progression.Minigame` (taille / vitesse de la barre verte, vitesse de remplissage)
- **Courbe d'XP** : `Progression.XpForLevel`
- **Boss** : `BASE` dans `Bosses.lua` × `BossMult` de chaque zone dans `Zones.lua`
- **Économie** : `ValueBase` / `XpBase` des zones × `ValueMult` / `XpMult` des raretés, prix des cannes / armes / appâts

## 🛡️ Sécurité

Le serveur décide de tout : quel poisson est pêché (avant le mini-jeu), durée minimale du mini-jeu, portée du lancer, niveau requis par zone, portée / cooldown des armes, proximité du vendeur et de l'île des boutiques, prix. Le client ne fait qu'afficher.
