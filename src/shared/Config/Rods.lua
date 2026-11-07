-- Cannes à pêche
-- Power     : facilite le mini-jeu (barre verte plus grande, remplissage plus rapide)
-- Luck      : multiplie la chance d'avoir des poissons rares
-- CastRange : distance max du lancer
-- LureSpeed : réduit le temps avant la touche
-- Style     : design 3D (voir Util/RodFactory) : branch | steampunk | ice | magma | cosmic
-- Palette   : couleurs du design (principale, secondaire, lumière)
-- Tier      : rang affiché dans la boutique
local Rods = {}

Rods.Order = {
	"Bamboo", "Reinforced", "Fiber", "Steel", "Polar",
	"Coral", "Magma", "Phoenix", "Celestial", "Infinity",
}

Rods.Tiers = {
	Common = { Name = "Commun", Color = Color3.fromRGB(205, 205, 205) },
	Rare = { Name = "Rare", Color = Color3.fromRGB(70, 150, 255) },
	Epic = { Name = "Épique", Color = Color3.fromRGB(175, 85, 255) },
	Legendary = { Name = "Légendaire", Color = Color3.fromRGB(255, 190, 40) },
	Mythic = { Name = "Mythique", Color = Color3.fromRGB(255, 60, 95) },
}

local function c(r, g, b)
	return Color3.fromRGB(r, g, b)
end

local function rod(name, level, price, power, luck, range, lure, tier, style, palette)
	return {
		Name = name,
		Level = level,
		Price = price,
		Power = power,
		Luck = luck,
		CastRange = range,
		LureSpeed = lure,
		Tier = tier,
		Style = style,
		Palette = palette,
		Color = palette[1],
	}
end

Rods.List = {
	-- Tier 1 : branche de bois
	Bamboo = rod("Branche de Bois", 1, 0, 1.0, 1.0, 60, 1.0, "Common", "branch",
		{ c(125, 85, 50), c(190, 165, 110), c(90, 170, 60) }),
	Reinforced = rod("Branche Robuste", 3, 300, 1.2, 1.1, 65, 1.05, "Common", "branch",
		{ c(95, 62, 38), c(170, 140, 90), c(70, 150, 50), reinforced = true }),
	-- Tier 2 : métal steampunk
	Fiber = rod("Canne en Fibre", 8, 1500, 1.45, 1.2, 70, 1.1, "Rare", "steampunk",
		{ c(170, 175, 185), c(60, 110, 190), c(220, 220, 230) }),
	Steel = rod("Canne Steampunk", 15, 6000, 1.75, 1.3, 75, 1.15, "Rare", "steampunk",
		{ c(205, 160, 70), c(175, 100, 55), c(240, 230, 200) }),
	-- Tier 3 : glace
	Polar = rod("Canne de Glace", 25, 20000, 2.1, 1.45, 80, 1.2, "Epic", "ice",
		{ c(150, 215, 255), c(70, 140, 220), c(120, 230, 255) }),
	Coral = rod("Canne de Corail", 35, 60000, 2.5, 1.6, 85, 1.25, "Epic", "ice",
		{ c(255, 140, 180), c(200, 70, 130), c(80, 240, 220) }),
	-- Tier 4 : magma volcanique
	Magma = rod("Canne Magmatique", 50, 200000, 3.0, 1.8, 90, 1.3, "Legendary", "magma",
		{ c(45, 38, 38), c(255, 100, 20), c(255, 140, 40) }),
	Phoenix = rod("Canne Phénix", 70, 750000, 3.6, 2.0, 95, 1.4, "Legendary", "magma",
		{ c(120, 40, 20), c(255, 190, 40), c(255, 170, 50), phoenix = true }),
	-- Tier 5 : céleste cosmique
	Celestial = rod("Canne Céleste", 90, 2500000, 4.3, 2.25, 100, 1.5, "Mythic", "cosmic",
		{ c(30, 22, 80), c(255, 200, 70), c(170, 110, 255) }),
	Infinity = rod("Canne de l'Infini", 120, 10000000, 5.2, 2.5, 110, 1.65, "Mythic", "cosmic",
		{ c(15, 40, 60), c(120, 255, 240), c(20, 255, 220), infinity = true }),
}

for id, r in pairs(Rods.List) do
	r.Id = id
end

function Rods.Get(id)
	return Rods.List[id] or Rods.List.Bamboo
end

return Rods
