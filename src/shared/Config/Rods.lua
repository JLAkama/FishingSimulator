-- Cannes à pêche
-- Power     : facilite le mini-jeu (barre verte plus grande, remplissage plus rapide)
-- Luck      : multiplie la chance d'avoir des poissons rares
-- CastRange : distance max du lancer
-- LureSpeed : réduit le temps avant la touche
local Rods = {}

Rods.Order = {
	"Bamboo", "Reinforced", "Fiber", "Steel", "Polar",
	"Coral", "Magma", "Phoenix", "Celestial", "Infinity",
}

local function rod(name, level, price, power, luck, range, lure, color)
	return {
		Name = name,
		Level = level,
		Price = price,
		Power = power,
		Luck = luck,
		CastRange = range,
		LureSpeed = lure,
		Color = color,
	}
end

Rods.List = {
	Bamboo = rod("Canne en Bambou", 1, 0, 1.0, 1.0, 60, 1.0, Color3.fromRGB(200, 180, 110)),
	Reinforced = rod("Canne en Bois Renforcé", 3, 300, 1.2, 1.1, 65, 1.05, Color3.fromRGB(130, 90, 50)),
	Fiber = rod("Canne en Fibre", 8, 1500, 1.45, 1.2, 70, 1.1, Color3.fromRGB(60, 160, 220)),
	Steel = rod("Canne en Acier", 15, 6000, 1.75, 1.3, 75, 1.15, Color3.fromRGB(170, 175, 185)),
	Polar = rod("Canne Polaire", 25, 20000, 2.1, 1.45, 80, 1.2, Color3.fromRGB(180, 230, 255)),
	Coral = rod("Canne de Corail", 35, 60000, 2.5, 1.6, 85, 1.25, Color3.fromRGB(255, 110, 150)),
	Magma = rod("Canne Magmatique", 50, 200000, 3.0, 1.8, 90, 1.3, Color3.fromRGB(240, 80, 20)),
	Phoenix = rod("Canne Phénix", 70, 750000, 3.6, 2.0, 95, 1.4, Color3.fromRGB(255, 170, 30)),
	Celestial = rod("Canne Céleste", 90, 2500000, 4.3, 2.25, 100, 1.5, Color3.fromRGB(170, 120, 255)),
	Infinity = rod("Canne de l'Infini", 120, 10000000, 5.2, 2.5, 110, 1.65, Color3.fromRGB(20, 255, 220)),
}

for id, r in pairs(Rods.List) do
	r.Id = id
end

function Rods.Get(id)
	return Rods.List[id] or Rods.List.Bamboo
end

return Rods
