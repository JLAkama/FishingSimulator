# 🎣 Fishing Simulator (Roblox)

Jeu de pêche Roblox : pêche avec mini-jeu, poissons de 7 raretés, îles thématiques avec boss poissons, boutiques, niveaux, rebirth et boutique Robux.

Le projet est organisé pour **[Rojo](https://rojo.space)** : tout le code Luau est dans `src/`, la carte est générée par script, et les modèles 3D des poissons sont générés avec **Blender** (`blender/generate_fish.py`).

---

## ✨ Fonctionnalités

| Système | Détails |
|---|---|
| **Pêche** | Clic sur l'eau → bouchon → touche (`!`) → mini-jeu : garder l'hameçon 🪝 dans la **barre verte mobile** qui oscille de haut en bas jusqu'à remplir la jauge |
| **Cannes à pêche** | 10 cannes (Bambou → Infini) : *Puissance* (mini-jeu plus facile), *Chance*, *Portée*, vitesse de touche. Débloquées par **niveau** puis achetées en gold |
| **Raretés** | Commun, Peu commun, Rare, Épique, Légendaire, Mythique, Secret (+ Trophées de boss) |
| **Poissons** | 64 poissons (8 par zone) + 6 trophées de boss. Donnent de l'**XP** (à la prise) et du **gold** (à la vente) |
| **Zones** | Île Principale, Grand Océan, Île de la Jungle (niv. 5), Île Désertique (15), Île Gobelin / Pirate (30), Île Enneigée (50), Île Volcanique (75), Île des Abysses (100). Chaque zone augmente la difficulté de la pêche **et du boss** |
| **Boss poissons** | Un boss par île thématique (Silure Ancestral, Ver des Sables Géant, Requin Fantôme du Capitaine, Léviathan de Glace, Serpent de Magma, Kraken des Abysses), il nage au bout du ponton, frappe des zones (cercle rouge à esquiver). Vie / dégâts / récompenses × `BossMult` de la zone |
| **Armes** | 7 armes (couteau, harpon, sabre, trident, hache, lance, faux), corps à corps ou à distance |
| **Appâts** | 6 appâts consommés à chaque lancer, augmentent le taux de drop des poissons rares |
| **Vente** | PNJ vendeur sur l'île centrale (vente à l'unité ou « Tout vendre ») |
| **Rebirth** | Remet niveau / gold / cannes / appâts à zéro → +50 % gold, +10 % chance, +25 % dégâts par rebirth |
| **Boutique Robux** | Boosts Chance ×2, Gold ×2, XP ×2 (15 min / 1 h), sac de gold, passes permanents (Chance ×2, Gold ×2, Grand Sac) |
| **Autres** | Index des poissons, voyage entre îles, sauvegarde DataStore, leaderboard |

---

## 🗺️ Carte

Générée au lancement (`src/server/World/`), disposition fidèle à la *World Map* :

```
   Île Volcanique (NO)                    Île Enneigée (NE)
Île de la Jungle (O)    ÎLE PRINCIPALE    Île Désertique (E)
   Île des Abysses (SO)                   Île Gobelin / Pirate (SE)
```

- **Grand océan** de 7200 × 7200 studs : bouées qui balisent les routes, voiliers et barques au mouillage, serpents de mer, îlots rocheux avec palmiers
- **Île Principale** (rayon ~460 studs) : grande place pavée avec fontaine et statue du Premier Pêcheur, marché, 4 boutiques à colombages (enseignes, auvents rayés, fenêtres, cheminées, lanternes, décor par métier), Autel de Renaissance, village d'une quinzaine de maisons avec jardins, phare rouge et blanc sur un rocher au nord-est, 3 pontons de pêche, plages avec parasols
- **Le Port** (sud-ouest) : bassin creusé avec quais en pierre, 2 longues jetées, grand navire amarré, barques, navires au large, capitainerie (voyage), entrepôt, grue, marchandises, filets qui sèchent, lampadaires
- **Île de la Jungle** : falaise avec cascade et bassin, arbre géant, arche et temple en ruines moussus, arbres à lianes, fougères, lucioles
- **Île Désertique** : pyramide à sommet doré, obélisques, village fortifié en adobe, oasis avec palmiers, tentes, cactus, colonnes brisées
- **Île Gobelin / Pirate** : rocher-crâne aux yeux verts, épaves de navires pirates, camp gobelin avec tentes et feu de camp, cabanes, drapeaux ☠, coffres au trésor, canons
- **Île Enneigée** : montagne de glace, lac gelé avec bonshommes de neige, igloos, chalets, sapins enneigés, pics de glace, banquise autour de l'île
- **Île Volcanique** : immense volcan fumant avec cratère de lave, rivières de lave, bassins de lave, forge en ruines avec braseros, arbres morts
- **Île des Abysses** : temple englouti lumineux, portail violet, pics noirs, cristaux, coraux et champignons phosphorescents, bulles

Chaque île thématique a un ponton (tourné vers l'île principale), une arche d'entrée avec son nom et son niveau, et son boss qui nage au bout du ponton.
Le **StreamingEnabled** est activé (carte très grande) ; un écran de chargement s'affiche pendant la génération (~quelques dizaines de secondes).

> **Retoucher la carte à la main** : lance le jeu en Studio, copie `Workspace.Map` et sauvegarde le Terrain, colle-les dans la place. Tant que `Workspace.Map` a l'attribut `Generated = true`, le script ne régénère rien et lit les positions (boutiques, spawns, boss) depuis la carte existante.

---

## 🐟 Modèles des poissons (Blender)

Les modèles s'inspirent des planches de concepts. Chaque poisson a un **Style** dans `Config/Fish.lua`, que le script Blender transforme en décor 3D :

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
- Exporte `blender/export/fish/<FishId>.fbx`, `blender/export/bosses/<BossId>.fbx` et `blender/export/fish_library.blend` (tous les poissons en grille, pour les retoucher à la main)
- Options : `-- --only CandyFish SpaceFish` (quelques poissons), `-- --format obj`

### Importer dans Roblox

1. Studio → **Avatar → Import 3D** (ou *Asset Manager → Bulk Import*) → choisis un `.fbx`
2. Range le modèle dans `ReplicatedStorage/Assets/FishModels/<FishId>` (boss : `ReplicatedStorage/Assets/BossModels/<BossId>`). **Le nom du modèle doit être l'Id exact** (ex. `CandyFish`)
3. C'est tout : le jeu l'utilise automatiquement à la place du modèle de secours. Les pièces sont nommées `Role__RRGGBB__Material__n` : `FishModelFactory.Prepare` applique la bonne couleur et le bon matériau Roblox (Neon, Glass, Ice, Wood…) à chaque MeshPart, sans texture

> Tant qu'un modèle n'est pas importé, le jeu construit un **modèle de secours en Parts** avec le même style (cristaux, flammes, engrenages…). Le jeu est donc jouable tout de suite.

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
│   │   └── Monetization.lua     produits Robux et game passes
│   ├── Util/
│   │   ├── Format.lua           1.2K, 3.5M, minuteurs...
│   │   └── FishModelFactory.lua modèles de poissons (importés ou de secours)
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
│       ├── BossService          boss poissons
│       ├── LevelService         XP / niveaux
│       ├── ToolService          canne + arme dans le sac à dos
│       ├── MonetizationService  achats Robux
│       └── Notifier             notifications
└── client/                      → StarterPlayerScripts.Client
    ├── Main.client.lua
    ├── Controllers/             Data, Fishing, Combat, Effects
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
