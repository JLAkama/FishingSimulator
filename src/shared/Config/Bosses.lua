-- Boss poissons : un par île thématique
-- Les stats réelles sont multipliées par zone.BossMult (voir Bosses.Stats)
local Zones = require(script.Parent.Zones)

local Bosses = {}

Bosses.Order = { "ForestBoss", "DesertBoss", "SnowBoss", "VolcanoBoss", "FlameBoss", "MysticBoss" }

-- Valeurs de base (multipliées par la zone)
local BASE = {
	Health = 3000,
	Damage = 12,
	Gold = 2500,
	Xp = 600,
}

Bosses.List = {
	ForestBoss = {
		Name = "Silure Ancestral",
		Zone = "Forest",
		Color = Color3.fromRGB(90, 110, 50),
		Shape = "long",
		Style = "forest",
		Scale = 7,
		Trophy = { Id = "Trophy_Forest", Name = "Moustache du Silure Ancestral" },
	},
	DesertBoss = {
		Name = "Ver des Sables Géant",
		Zone = "Desert",
		Color = Color3.fromRGB(210, 170, 110),
		Shape = "long",
		Style = "sand",
		Scale = 8,
		Trophy = { Id = "Trophy_Desert", Name = "Écaille du Ver des Sables" },
	},
	SnowBoss = {
		Name = "Léviathan de Glace",
		Zone = "Snow",
		Color = Color3.fromRGB(150, 210, 255),
		Shape = "long",
		Style = "ice",
		Scale = 9,
		Trophy = { Id = "Trophy_Snow", Name = "Cœur Gelé du Léviathan" },
	},
	VolcanoBoss = {
		Name = "Serpent de Magma",
		Zone = "Volcano",
		Color = Color3.fromRGB(60, 30, 25),
		Shape = "long",
		Style = "lava",
		Scale = 10,
		Trophy = { Id = "Trophy_Volcano", Name = "Croc de Magma" },
	},
	FlameBoss = {
		Name = "Phénix des Abysses",
		Zone = "Flame",
		Color = Color3.fromRGB(255, 90, 20),
		Shape = "normal",
		Style = "fire",
		Scale = 10,
		Trophy = { Id = "Trophy_Flame", Name = "Plume du Phénix" },
	},
	MysticBoss = {
		Name = "Kraken Cosmique",
		Zone = "Mystic",
		Color = Color3.fromRGB(60, 30, 140),
		Shape = "octopus",
		Style = "space",
		Scale = 11,
		Trophy = { Id = "Trophy_Mystic", Name = "Œil du Kraken Cosmique" },
	},
}

for id, boss in pairs(Bosses.List) do
	boss.Id = id
	boss.BaseGold = BASE.Gold
	boss.BaseXp = BASE.Xp
	boss.RespawnTime = 90 -- secondes
	boss.SlamInterval = 6 -- secondes entre deux attaques
	boss.SlamRadius = 14
	boss.TrophyChance = 0.3
end

-- Stats finales selon la zone (la zone augmente la difficulté du boss)
function Bosses.Stats(bossId)
	local boss = Bosses.List[bossId]
	local mult = Zones.Get(boss.Zone).BossMult or 1
	return {
		MaxHealth = math.floor(BASE.Health * mult),
		Damage = math.floor(BASE.Damage * mult ^ 0.35),
		Gold = math.floor(BASE.Gold * mult),
		Xp = math.floor(BASE.Xp * mult ^ 0.85),
	}
end

function Bosses.Get(id)
	return Bosses.List[id]
end

return Bosses
