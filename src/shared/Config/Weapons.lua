-- Armes pour combattre les boss (planche "Weapon Progression")
-- Range : portée (mesurée jusqu'à la surface du boss) ; Ranged : arme à distance (projectile)
-- Style : design 3D (Util/WeaponFactory) : fishbone | harpoon | frost | volcanic | trident
-- Palette : couleurs du design ; Tier : rang affiché dans la boutique (mêmes rangs que les cannes)
local Weapons = {}

-- les identifiants sont conservés pour ne pas casser les sauvegardes
Weapons.Order = { "Knife", "Harpoon", "Cutlass", "Trident", "FrostAxe", "LavaSpear", "CelestialScythe" }

local function c(r, g, b)
	return Color3.fromRGB(r, g, b)
end

local function weapon(name, level, price, damage, cooldown, range, ranged, tier, style, palette)
	return {
		Name = name,
		Level = level,
		Price = price,
		Damage = damage,
		Cooldown = cooldown,
		Range = range,
		Ranged = ranged,
		Tier = tier,
		Style = style,
		Palette = palette,
		Color = palette[1],
	}
end

Weapons.List = {
	-- Tier 1 : épée en arête de poisson
	Knife = weapon("Épée en Arête", 1, 0, 10, 0.5, 16, false, "Common", "fishbone",
		{ c(235, 230, 215), c(120, 80, 45), c(190, 165, 110) }),
	-- Tier 2 : lame harpon
	Harpoon = weapon("Lame Harpon", 5, 1000, 30, 0.8, 45, true, "Rare", "harpoon",
		{ c(185, 190, 200), c(110, 70, 40), c(220, 175, 70) }),
	Cutlass = weapon("Harpon Doré", 15, 8000, 95, 0.6, 22, false, "Rare", "harpoon",
		{ c(240, 200, 90), c(60, 40, 30), c(255, 235, 150) }),
	-- Tier 3 : dague de givre
	Trident = weapon("Dague de Givre", 30, 40000, 260, 0.55, 20, false, "Epic", "frost",
		{ c(150, 215, 255), c(80, 150, 230), c(120, 230, 255) }),
	FrostAxe = weapon("Dague du Blizzard", 45, 150000, 750, 0.55, 22, false, "Epic", "frost",
		{ c(210, 240, 255), c(40, 90, 200), c(180, 120, 255) }),
	-- Tier 4 : épée de minerai volcanique
	LavaSpear = weapon("Épée de Minerai Volcanique", 65, 600000, 1900, 0.7, 26, false, "Legendary", "volcanic",
		{ c(45, 38, 38), c(255, 100, 20), c(255, 140, 40) }),
	-- Tier 5 : trident céleste
	CelestialScythe = weapon("Trident Céleste", 95, 3000000, 5500, 0.8, 34, true, "Mythic", "trident",
		{ c(30, 22, 80), c(255, 200, 70), c(170, 110, 255) }),
}

for id, w in pairs(Weapons.List) do
	w.Id = id
end

function Weapons.Get(id)
	return Weapons.List[id] or Weapons.List.Knife
end

return Weapons
