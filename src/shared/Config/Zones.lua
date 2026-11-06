-- Zones de pêche / îles (disposition inspirée de la "World Map")
--   Nord = -Z, Est = +X
--   Île Volcanique (NO)      Île Enneigée (NE)
--   Île de la Jungle (O)  Île Principale  Île Désertique (E)
--   Île des Abysses (SO)     Île Gobelin / Pirate (SE)
-- Level        : niveau requis pour pêcher dans la zone et y voyager
-- Difficulty   : difficulté du mini-jeu de pêche
-- BossMult     : multiplicateur de difficulté du boss (vie, dégâts, récompenses)
-- ValueBase / XpBase : gold / XP de base d'un poisson commun de la zone
local Zones = {}

local RING = 1800 -- distance des îles thématiques par rapport au centre

-- angle en degrés : 0 = Est, 90 = Sud, 180 = Ouest, 270 = Nord
local function ring(angleDeg)
	local a = math.rad(angleDeg)
	return Vector3.new(math.cos(a) * RING, 0, math.sin(a) * RING)
end

Zones.Order = { "Central", "Ocean", "Jungle", "Desert", "Pirate", "Snow", "Volcano", "Abyss" }

Zones.List = {
	Central = {
		Name = "Île Principale",
		Level = 1,
		Difficulty = 1.0,
		ValueBase = 5,
		XpBase = 8,
		Center = Vector3.new(0, 0, 0),
		IslandRadius = 460,
		FishRadius = 780,
		Color = Color3.fromRGB(110, 210, 120),
		Theme = {
			Ground = Enum.Material.Grass,
			Hill = Enum.Material.Grass,
			Beach = Enum.Material.Sand,
			Cliff = Enum.Material.Rock,
		},
	},
	Ocean = {
		Name = "Grand Océan",
		Level = 1,
		Difficulty = 1.25,
		ValueBase = 9,
		XpBase = 11,
		Color = Color3.fromRGB(60, 140, 230),
		-- pas d'île : zone par défaut en pleine mer
	},
	Jungle = {
		Name = "Île de la Jungle",
		Level = 5,
		Difficulty = 1.5,
		BossMult = 1,
		ValueBase = 15,
		XpBase = 16,
		Center = ring(180),
		IslandRadius = 300,
		FishRadius = 560,
		Color = Color3.fromRGB(60, 190, 70),
		Theme = {
			Ground = Enum.Material.LeafyGrass,
			Hill = Enum.Material.Grass,
			Beach = Enum.Material.Ground,
			Cliff = Enum.Material.Slate,
		},
	},
	Desert = {
		Name = "Île Désertique",
		Level = 15,
		Difficulty = 2.2,
		BossMult = 5,
		ValueBase = 35,
		XpBase = 32,
		Center = ring(0),
		IslandRadius = 300,
		FishRadius = 560,
		Color = Color3.fromRGB(235, 200, 110),
		Theme = {
			Ground = Enum.Material.Sand,
			Hill = Enum.Material.Sand,
			Beach = Enum.Material.Sand,
			Cliff = Enum.Material.Sandstone,
		},
	},
	Pirate = {
		Name = "Île Gobelin / Pirate",
		Level = 30,
		Difficulty = 3.2,
		BossMult = 20,
		ValueBase = 80,
		XpBase = 65,
		Center = ring(60),
		IslandRadius = 290,
		FishRadius = 560,
		Color = Color3.fromRGB(170, 140, 90),
		Theme = {
			Ground = Enum.Material.Grass,
			Hill = Enum.Material.Ground,
			Beach = Enum.Material.Sand,
			Cliff = Enum.Material.Rock,
		},
	},
	Snow = {
		Name = "Île Enneigée",
		Level = 50,
		Difficulty = 4.5,
		BossMult = 80,
		ValueBase = 180,
		XpBase = 130,
		Center = ring(300),
		IslandRadius = 300,
		FishRadius = 560,
		Color = Color3.fromRGB(200, 235, 255),
		Theme = {
			Ground = Enum.Material.Snow,
			Hill = Enum.Material.Snow,
			Beach = Enum.Material.Ice,
			Cliff = Enum.Material.Glacier,
		},
	},
	Volcano = {
		Name = "Île Volcanique",
		Level = 75,
		Difficulty = 6.0,
		BossMult = 300,
		ValueBase = 400,
		XpBase = 260,
		Center = ring(240),
		IslandRadius = 310,
		FishRadius = 560,
		Color = Color3.fromRGB(255, 110, 40),
		Theme = {
			Ground = Enum.Material.Basalt,
			Hill = Enum.Material.Rock,
			Beach = Enum.Material.Slate,
			Cliff = Enum.Material.Basalt,
		},
	},
	Abyss = {
		Name = "Île des Abysses",
		Level = 100,
		Difficulty = 8.0,
		BossMult = 1200,
		ValueBase = 900,
		XpBase = 520,
		Center = ring(120),
		IslandRadius = 290,
		FishRadius = 560,
		Color = Color3.fromRGB(80, 220, 230),
		Theme = {
			Ground = Enum.Material.Slate,
			Hill = Enum.Material.Basalt,
			Beach = Enum.Material.Basalt,
			Cliff = Enum.Material.Slate,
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
	for _, zone in pairs(Zones.List) do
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
