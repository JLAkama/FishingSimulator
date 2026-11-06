-- Appâts : consommés à chaque lancer, augmentent le taux de drop des poissons rares
local Baits = {}

Baits.Order = { "Worm", "Shrimp", "Squid", "Glow", "Magma", "Stellar" }

local function bait(name, level, packPrice, luck, color)
	return { Name = name, Level = level, Price = packPrice, PackSize = 10, Luck = luck, Color = color }
end

Baits.List = {
	Worm = bait("Ver de Terre", 1, 50, 1.1, Color3.fromRGB(200, 120, 110)),
	Shrimp = bait("Crevette", 5, 250, 1.2, Color3.fromRGB(255, 150, 110)),
	Squid = bait("Calamar", 15, 1200, 1.3, Color3.fromRGB(230, 200, 220)),
	Glow = bait("Appât Lumineux", 30, 5000, 1.45, Color3.fromRGB(150, 255, 150)),
	Magma = bait("Appât Magmatique", 50, 25000, 1.6, Color3.fromRGB(255, 90, 30)),
	Stellar = bait("Appât Stellaire", 80, 120000, 1.8, Color3.fromRGB(170, 140, 255)),
}

for id, b in pairs(Baits.List) do
	b.Id = id
end

function Baits.Get(id)
	return id and Baits.List[id]
end

return Baits
