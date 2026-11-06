-- Zones de pêche / îles
-- Level        : niveau requis pour pêcher dans la zone et y voyager
-- Difficulty   : difficulté du mini-jeu de pêche
-- BossMult     : multiplicateur de difficulté du boss (vie, dégâts, récompenses)
-- ValueBase / XpBase : gold / XP de base d'un poisson commun de la zone
local Zones = {}

local RING = 760 -- distance des îles thématiques par rapport au centre

local function ring(angleDeg)
	local a = math.rad(angleDeg)
	return Vector3.new(math.cos(a) * RING, 0, math.sin(a) * RING)
end

Zones.Order = { "Central", "Ocean", "Forest", "Desert", "Snow", "Volcano", "Flame", "Mystic" }

Zones.List = {
	Central = {
		Name = "Île Centrale",
		Level = 1,
		Difficulty = 1.0,
		ValueBase = 5,
		XpBase = 8,
		Center = Vector3.new(0, 0, 0),
		IslandRadius = 200,
		FishRadius = 330,
		Color = Color3.fromRGB(110, 210, 120),
		Theme = {
			Ground = Enum.Material.Grass,
			Hill = Enum.Material.Grass,
			Beach = Enum.Material.Sand,
			Props = { palm = 18, tree = 10, rock = 8 },
		},
	},
	Ocean = {
		Name = "Grand Océan",
		Level = 1,
		Difficulty = 1.25,
		ValueBase = 9,
		XpBase = 11,
		Color = Color3.fromRGB(60, 140, 230),
		-- pas d'île : c'est la zone par défaut en pleine mer
	},
	Forest = {
		Name = "Île Forêt",
		Level = 5,
		Difficulty = 1.5,
		BossMult = 1,
		ValueBase = 15,
		XpBase = 16,
		Center = ring(0),
		IslandRadius = 95,
		FishRadius = 260,
		Color = Color3.fromRGB(40, 160, 60),
		Theme = {
			Ground = Enum.Material.LeafyGrass,
			Hill = Enum.Material.Grass,
			Beach = Enum.Material.Ground,
			Props = { tree = 30, bush = 14, rock = 6 },
		},
	},
	Desert = {
		Name = "Île Désert",
		Level = 15,
		Difficulty = 2.2,
		BossMult = 5,
		ValueBase = 35,
		XpBase = 32,
		Center = ring(60),
		IslandRadius = 95,
		FishRadius = 260,
		Color = Color3.fromRGB(230, 200, 110),
		Theme = {
			Ground = Enum.Material.Sand,
			Hill = Enum.Material.Sandstone,
			Beach = Enum.Material.Sand,
			Props = { cactus = 18, rock = 10, ruin = 4 },
		},
	},
	Snow = {
		Name = "Île Neigeuse",
		Level = 30,
		Difficulty = 3.2,
		BossMult = 20,
		ValueBase = 80,
		XpBase = 65,
		Center = ring(120),
		IslandRadius = 95,
		FishRadius = 260,
		Color = Color3.fromRGB(200, 235, 255),
		Theme = {
			Ground = Enum.Material.Snow,
			Hill = Enum.Material.Glacier,
			Beach = Enum.Material.Ice,
			Props = { pine = 24, iceSpike = 10, rock = 6 },
		},
	},
	Volcano = {
		Name = "Île Volcanique",
		Level = 50,
		Difficulty = 4.5,
		BossMult = 80,
		ValueBase = 180,
		XpBase = 130,
		Center = ring(180),
		IslandRadius = 100,
		FishRadius = 260,
		Volcano = true,
		Color = Color3.fromRGB(150, 60, 40),
		Theme = {
			Ground = Enum.Material.Basalt,
			Hill = Enum.Material.Rock,
			Beach = Enum.Material.Slate,
			Props = { lavaRock = 16, deadTree = 10 },
		},
	},
	Flame = {
		Name = "Île des Flammes",
		Level = 75,
		Difficulty = 6.0,
		BossMult = 300,
		ValueBase = 400,
		XpBase = 260,
		Center = ring(240),
		IslandRadius = 95,
		FishRadius = 260,
		Color = Color3.fromRGB(255, 110, 30),
		Theme = {
			Ground = Enum.Material.CrackedLava,
			Hill = Enum.Material.Basalt,
			Beach = Enum.Material.Basalt,
			Props = { firePillar = 14, lavaRock = 10 },
		},
	},
	Mystic = {
		Name = "Île Mystique",
		Level = 100,
		Difficulty = 8.0,
		BossMult = 1200,
		ValueBase = 900,
		XpBase = 520,
		Center = ring(300),
		IslandRadius = 95,
		FishRadius = 260,
		Color = Color3.fromRGB(170, 110, 255),
		Theme = {
			Ground = Enum.Material.Salt,
			Hill = Enum.Material.Limestone,
			Beach = Enum.Material.Pavement,
			Props = { crystal = 26, mysticTree = 10 },
		},
	},
}

for id, zone in pairs(Zones.List) do
	zone.Id = id
end

function Zones.Get(id)
	return Zones.List[id]
end

-- Renvoie la zone correspondant à une position (Ocean par défaut)
function Zones.GetAt(position)
	local best, bestDist = nil, math.huge
	for id, zone in pairs(Zones.List) do
		if zone.Center then
			local d = Vector3.new(position.X - zone.Center.X, 0, position.Z - zone.Center.Z).Magnitude
			if d <= zone.FishRadius and d < bestDist then
				best, bestDist = zone, d
			end
		end
	end
	return best or Zones.List.Ocean
end

return Zones
