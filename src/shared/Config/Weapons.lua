-- Armes pour combattre les boss
-- Range : portée (mesurée jusqu'à la surface du boss)
-- Ranged : arme à distance (effet de projectile)
local Weapons = {}

Weapons.Order = { "Knife", "Harpoon", "Cutlass", "Trident", "FrostAxe", "LavaSpear", "CelestialScythe" }

local function weapon(name, level, price, damage, cooldown, range, ranged, color)
	return {
		Name = name,
		Level = level,
		Price = price,
		Damage = damage,
		Cooldown = cooldown,
		Range = range,
		Ranged = ranged,
		Color = color,
	}
end

Weapons.List = {
	Knife = weapon("Couteau de Pêche", 1, 0, 10, 0.5, 16, false, Color3.fromRGB(190, 190, 200)),
	Harpoon = weapon("Harpon", 5, 1000, 30, 0.8, 45, true, Color3.fromRGB(140, 100, 60)),
	Cutlass = weapon("Sabre de Corsaire", 15, 8000, 95, 0.6, 18, false, Color3.fromRGB(220, 200, 120)),
	Trident = weapon("Trident", 30, 40000, 260, 0.7, 30, false, Color3.fromRGB(60, 200, 220)),
	FrostAxe = weapon("Hache Glaciaire", 45, 150000, 750, 0.9, 20, false, Color3.fromRGB(160, 220, 255)),
	LavaSpear = weapon("Lance de Lave", 65, 600000, 1900, 0.7, 40, true, Color3.fromRGB(255, 80, 20)),
	CelestialScythe = weapon("Faux Céleste", 95, 3000000, 5500, 0.8, 30, false, Color3.fromRGB(170, 120, 255)),
}

for id, w in pairs(Weapons.List) do
	w.Id = id
end

function Weapons.Get(id)
	return Weapons.List[id] or Weapons.List.Knife
end

return Weapons
