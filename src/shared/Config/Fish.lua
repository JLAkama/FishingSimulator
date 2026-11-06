-- Liste des poissons
-- Valeur et XP calculées automatiquement : zone.ValueBase * rareté.ValueMult (idem XP)
-- Shape : forme du corps  (normal | long | round | flat | octopus | machine)
-- Style : décor du modèle (utilisé par blender/generate_fish.py et par le modèle de secours en jeu)
-- Concept : numéro de la planche "20 nouveaux poissons" (si le poisson vient des concepts)
local Zones = require(script.Parent.Zones)
local Rarities = require(script.Parent.Rarities)

local Fish = {}

local function c(r, g, b)
	return Color3.fromRGB(r, g, b)
end

-- { Id, Nom, Rareté, Couleur, Shape, Style, Concept }
local RAW = {
	Central = {
		{ "Sardine", "Sardine", "Common", c(170, 190, 210), "long", "basic" },
		{ "Mackerel", "Maquereau", "Common", c(80, 130, 150), "long", "basic" },
		{ "SeaBream", "Dorade", "Uncommon", c(200, 200, 160), "normal", "basic" },
		{ "CoralFish", "Poisson Corail", "Rare", c(255, 90, 170), "normal", "coral", 15 },
		{ "BubbleFish", "Poisson Bulle", "Epic", c(60, 230, 210), "round", "bubble", 20 },
		{ "GoldenFish", "Poisson Doré", "Legendary", c(255, 200, 40), "round", "gold", 18 },
		{ "CandyFish", "Poisson Candy", "Mythic", c(255, 110, 140), "normal", "candy", 12 },
		{ "SteampunkFish", "Poisson Steampunk", "Secret", c(170, 110, 60), "machine", "steampunk", 17 },
	},
	Ocean = {
		{ "Herring", "Hareng", "Common", c(160, 180, 200), "long", "basic" },
		{ "Tuna", "Thon", "Common", c(50, 80, 140), "normal", "basic" },
		{ "Swordfish", "Espadon", "Uncommon", c(70, 100, 160), "long", "basic" },
		{ "PirateFish", "Poisson Pirate", "Rare", c(120, 150, 150), "normal", "pirate", 7 },
		{ "SkeletonFish", "Poisson Squelette", "Epic", c(230, 230, 220), "normal", "skeleton", 13 },
		{ "StormFish", "Poisson Tempête", "Legendary", c(90, 100, 120), "long", "storm" },
		{ "ShadowOctopus", "Poulpe des Ombres", "Mythic", c(70, 40, 110), "octopus", "octopus", 10 },
		{ "AbyssalAngler", "Lanterne Abyssale", "Secret", c(90, 50, 170), "round", "angler", 16 },
	},
	Forest = {
		{ "Trout", "Truite", "Common", c(150, 170, 120), "normal", "basic" },
		{ "Carp", "Carpe", "Common", c(190, 150, 80), "normal", "basic" },
		{ "Pike", "Brochet", "Uncommon", c(110, 140, 80), "long", "basic" },
		{ "MushroomFish", "Poisson Champignon", "Rare", c(150, 90, 70), "normal", "mushroom", 8 },
		{ "ForestFish", "Poisson de la Forêt", "Epic", c(110, 90, 50), "long", "forest", 5 },
		{ "ToxicFish", "Poisson Toxique", "Legendary", c(130, 200, 60), "normal", "toxic", 19 },
		{ "SylvanSpirit", "Esprit Sylvestre", "Mythic", c(120, 255, 150), "normal", "forest" },
		{ "RuneFish", "Poisson Runique", "Secret", c(130, 125, 115), "round", "rune", 14 },
	},
	Desert = {
		{ "DuneFish", "Poisson des Dunes", "Common", c(220, 190, 130), "normal", "basic" },
		{ "WaterScorpion", "Scorpion d'Eau", "Common", c(180, 140, 80), "flat", "basic" },
		{ "CactusFish", "Poisson Cactus", "Uncommon", c(90, 160, 80), "long", "basic" },
		{ "SandFish", "Poisson des Sables", "Rare", c(215, 180, 120), "flat", "sand", 2 },
		{ "DuneMummy", "Momie des Dunes", "Epic", c(220, 210, 180), "long", "skeleton" },
		{ "GoldenPharaoh", "Pharaon Doré", "Legendary", c(255, 190, 50), "normal", "gold" },
		{ "LivingMirage", "Mirage Vivant", "Mythic", c(255, 230, 180), "normal", "crystal" },
		{ "DeepSphinx", "Sphinx des Profondeurs", "Secret", c(200, 160, 90), "round", "rune" },
	},
	Snow = {
		{ "FrozenCod", "Morue Gelée", "Common", c(170, 200, 220), "normal", "basic" },
		{ "IcicleFish", "Poisson Glaçon", "Common", c(200, 235, 255), "long", "basic" },
		{ "PolarSalmon", "Saumon Polaire", "Uncommon", c(250, 160, 140), "normal", "basic" },
		{ "SnowFish", "Poisson de Neige", "Rare", c(190, 230, 255), "long", "ice" },
		{ "CloudFish", "Poisson Nuage", "Epic", c(170, 215, 255), "round", "cloud", 9 },
		{ "IceCrystalFish", "Poisson Cristal de Glace", "Legendary", c(110, 200, 255), "normal", "crystal", 3 },
		{ "RoyalNarwhal", "Narval Royal", "Mythic", c(220, 240, 255), "long", "ice" },
		{ "BlizzardSoul", "Âme du Blizzard", "Secret", c(240, 250, 255), "long", "storm" },
	},
	Volcano = {
		{ "AshFish", "Poisson Cendre", "Common", c(90, 90, 90), "normal", "basic" },
		{ "BurningEel", "Anguille Brûlante", "Common", c(170, 70, 40), "long", "basic" },
		{ "MagmaFish", "Poisson Magma", "Uncommon", c(230, 90, 30), "normal", "basic" },
		{ "VolcanicFish", "Poisson Volcanique", "Rare", c(50, 40, 40), "normal", "lava", 4 },
		{ "SeaSalamander", "Salamandre Marine", "Epic", c(240, 120, 40), "long", "fire" },
		{ "FireCrystalFish", "Poisson Cristal de Feu", "Legendary", c(255, 80, 30), "normal", "crystal", 1 },
		{ "LavaDragon", "Dragon de Lave", "Mythic", c(200, 40, 20), "long", "lava" },
		{ "ObsidianTitan", "Titan d'Obsidienne", "Secret", c(30, 20, 40), "round", "lava" },
	},
	Flame = {
		{ "Spark", "Étincelle", "Common", c(255, 200, 80), "normal", "basic" },
		{ "EmberFish", "Poisson Braise", "Common", c(220, 80, 30), "normal", "basic" },
		{ "Flicker", "Flammèche", "Uncommon", c(255, 140, 40), "long", "fire" },
		{ "InfernalFish", "Poisson Infernal", "Rare", c(180, 30, 30), "normal", "toxic" },
		{ "FireFish", "Poisson de Feu", "Epic", c(255, 100, 20), "normal", "fire" },
		{ "FlameLord", "Seigneur des Flammes", "Legendary", c(255, 60, 0), "long", "fire" },
		{ "EternalFire", "Feu Éternel", "Mythic", c(255, 220, 120), "normal", "crystal" },
		{ "BlackSun", "Soleil Noir", "Secret", c(20, 10, 10), "round", "lava" },
	},
	Mystic = {
		{ "MoonFish", "Poisson Lunaire", "Common", c(210, 210, 240), "normal", "basic" },
		{ "AstralJelly", "Méduse Astrale", "Common", c(200, 150, 255), "round", "bubble" },
		{ "PrismFish", "Poisson Prisme", "Uncommon", c(180, 240, 255), "normal", "crystal" },
		{ "ElectricFish", "Poisson Électrique", "Rare", c(30, 40, 60), "long", "electric", 6 },
		{ "CrystalFish", "Poisson Cristallin", "Epic", c(200, 120, 255), "normal", "crystal" },
		{ "SpaceFish", "Poisson de l'Espace", "Legendary", c(40, 30, 110), "long", "space", 11 },
		{ "ShootingStar", "Étoile Filante", "Mythic", c(255, 240, 160), "long", "space" },
		{ "InfinityEye", "Œil de l'Infini", "Secret", c(120, 0, 200), "round", "space" },
	},
}

-- Poids (kg) min/max par rareté
local WEIGHTS = {
	Common = { 0.3, 2 },
	Uncommon = { 1, 4 },
	Rare = { 2, 8 },
	Epic = { 4, 15 },
	Legendary = { 8, 30 },
	Mythic = { 15, 60 },
	Secret = { 30, 120 },
	Boss = { 200, 500 },
}

Fish.List = {}
Fish.ByZone = {}
Fish.Order = {}

local function add(zoneId, entry)
	local id, name, rarityId, color, shape, style, concept = table.unpack(entry)
	local zone = Zones.Get(zoneId)
	local rarity = Rarities.Get(rarityId)
	local w = WEIGHTS[rarityId]
	local fish = {
		Id = id,
		Name = name,
		Zone = zoneId,
		Rarity = rarityId,
		Color = color,
		Shape = shape,
		Style = style,
		Concept = concept,
		Value = math.floor(zone.ValueBase * rarity.ValueMult),
		Xp = math.floor(zone.XpBase * rarity.XpMult),
		MinWeight = w[1],
		MaxWeight = w[2],
	}
	Fish.List[id] = fish
	Fish.ByZone[zoneId] = Fish.ByZone[zoneId] or {}
	table.insert(Fish.ByZone[zoneId], fish)
	table.insert(Fish.Order, id)
	return fish
end

for _, zoneId in ipairs(Zones.Order) do
	for _, entry in ipairs(RAW[zoneId] or {}) do
		add(zoneId, entry)
	end
end

-- Trophées de boss (définis dans Config/Bosses) : ne se pêchent pas, s'obtiennent en tuant le boss
local Bosses = require(script.Parent.Bosses)
for _, bossId in ipairs(Bosses.Order) do
	local boss = Bosses.List[bossId]
	local zone = Zones.Get(boss.Zone)
	local fish = add(boss.Zone, { boss.Trophy.Id, boss.Trophy.Name, "Boss", boss.Color, boss.Shape, boss.Style })
	fish.Value = math.floor(boss.BaseGold * zone.BossMult * 0.5)
	fish.Xp = math.floor(boss.BaseXp * zone.BossMult ^ 0.85 * 0.5)
	fish.IsBossTrophy = true
	local list = Fish.ByZone[boss.Zone]
	table.remove(list, table.find(list, fish))
end

function Fish.Get(id)
	return Fish.List[id]
end

-- Valeur de vente de base d'un poisson selon son poids
function Fish.ValueOf(id, weight)
	local fish = Fish.List[id]
	if not fish then
		return 0
	end
	local avg = (fish.MinWeight + fish.MaxWeight) / 2
	local mult = math.clamp((weight or avg) / avg, 0.6, 1.8)
	return math.floor(fish.Value * mult)
end

-- Raretés pêchables dans une zone
function Fish.AvailableRarities(zoneId)
	local set = {}
	for _, fish in ipairs(Fish.ByZone[zoneId] or {}) do
		set[fish.Rarity] = true
	end
	return set
end

return Fish
