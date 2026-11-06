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
| **Zones** | Île Centrale, Grand Océan, Île Forêt (niv. 5), Île Désert (15), Île Neigeuse (30), Île Volcanique (50), Île des Flammes (75), Île Mystique (100). Chaque zone augmente la difficulté de la pêche **et du boss** |
| **Boss poissons** | Un boss par île thématique, il nage au bout du ponton, frappe des zones (cercle rouge à esquiver). Vie / dégâts / récompenses × `BossMult` de la zone |
| **Armes** | 7 armes (couteau, harpon, sabre, trident, hache, lance, faux), corps à corps ou à distance |
| **Appâts** | 6 appâts consommés à chaque lancer, augmentent le taux de drop des poissons rares |
| **Vente** | PNJ vendeur sur l'île centrale (vente à l'unité ou « Tout vendre ») |
| **Rebirth** | Remet niveau / gold / cannes / appâts à zéro → +50 % gold, +10 % chance, +25 % dégâts par rebirth |
| **Boutique Robux** | Boosts Chance ×2, Gold ×2, XP ×2 (15 min / 1 h), sac de gold, passes permanents (Chance ×2, Gold ×2, Grand Sac) |
| **Autres** | Index des poissons, voyage entre îles, sauvegarde DataStore, leaderboard |

---

## 🗺️ Carte

Générée au lancement par `src/server/World/MapBuilder.lua` :

- **Grand océan** de 2600 × 2600 studs (eau Terrain)
- **Île Centrale** (moyenne, au milieu) : place pavée, spawn, fontaine, 6 PNJ (Vendeur, Cannes, Appâts, Armurerie, Autel de Renaissance, Capitaine du Port) et 3 pontons de pêche
- **6 petites îles thématiques** en cercle autour : forêt (arbres, buissons), désert (cactus, ruines), neige (sapins enneigés, pics de glace), volcanique (volcan fumant, roches de lave), flammes (piliers de feu), mystique (cristaux lumineux). Chacune a un ponton tourné vers l'île centrale, au bout duquel nage le boss

> **Retoucher la carte à la main** : lance le jeu en Studio, copie `Workspace.Map` et sauvegarde le Terrain, colle-les dans la place. Tant que `Workspace.Map` a l'attribut `Generated = true`, le script ne régénère rien et lit les positions (boutiques, spawns, boss) depuis la carte existante.

---

## 🐟 Modèles des poissons (Blender)

Les modèles s'inspirent des planches de concepts. Chaque poisson a un **Style** dans `Config/Fish.lua`, que le script Blender transforme en décor 3D :

![Concepts 1](docs/previews/fish_concepts_1.png)
![Concepts 2](docs/previews/fish_concepts_2.png)

| Concept | Poisson en jeu | Zone | Rareté |
|---|---|---|---|
| Poisson Cristallin | Poisson Cristallin | Île Mystique | Épique |
| Poisson Toxique (#19) | Poisson Toxique | Île Forêt | Légendaire |
| Poisson Steampunk (#17) | Poisson Steampunk | Île Centrale | Secret |
| Poisson de l'Espace (#11) | Poisson de l'Espace | Île Mystique | Légendaire |
| Poisson Tempête | Poisson Tempête | Grand Océan | Légendaire |
| Poisson Candy (#12) | Poisson Candy | Île Centrale | Mythique |
| Poisson Volcanique (#4) | Poisson Volcanique | Île Volcanique | Rare |
| Poisson des Sables (#2) | Poisson des Sables | Île Désert | Rare |
| Poisson de Neige | Poisson de Neige | Île Neigeuse | Rare |
| Poisson de Feu | Poisson de Feu | Île des Flammes | Épique |
| Poisson de la Forêt (#5) | Poisson de la Forêt | Île Forêt | Épique |
| Poisson Électrique (#6) | Poisson Électrique | Île Mystique | Rare |
| #1 Cristal de feu | Poisson Cristal de Feu | Île Volcanique | Légendaire |
| #3 Cristal de glace | Poisson Cristal de Glace | Île Neigeuse | Légendaire |
| #7 Pirate | Poisson Pirate | Grand Océan | Rare |
| #8 Champignon | Poisson Champignon | Île Forêt | Rare |
| #9 Nuage ailé | Poisson Nuage | Île Neigeuse | Épique |
| #10 Poulpe | Poulpe des Ombres | Grand Océan | Mythique |
| #13 Squelette | Poisson Squelette | Grand Océan | Épique |
| #14 Pierre runique | Poisson Runique | Île Forêt | Secret |
| #15 Corail | Poisson Corail | Île Centrale | Rare |
| #16 Lanterne abyssale | Lanterne Abyssale | Grand Océan | Secret |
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
│   ├── World/MapBuilder.lua     génération de la carte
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
