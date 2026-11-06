-- Raretés des poissons
-- Weight      : poids de base du tirage (plus c'est haut, plus c'est fréquent)
-- Difficulty  : multiplie la difficulté du mini-jeu
-- ValueMult / XpMult : multiplicateurs de gold / XP
local Rarities = {}

Rarities.Order = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic", "Secret" }

Rarities.List = {
	Common = { Name = "Commun", Color = Color3.fromRGB(205, 205, 205), Weight = 600, Rank = 1, Difficulty = 1.0, ValueMult = 1, XpMult = 1 },
	Uncommon = { Name = "Peu commun", Color = Color3.fromRGB(95, 215, 95), Weight = 250, Rank = 2, Difficulty = 1.2, ValueMult = 2.5, XpMult = 2 },
	Rare = { Name = "Rare", Color = Color3.fromRGB(70, 150, 255), Weight = 100, Rank = 3, Difficulty = 1.5, ValueMult = 6, XpMult = 4 },
	Epic = { Name = "Épique", Color = Color3.fromRGB(175, 85, 255), Weight = 35, Rank = 4, Difficulty = 1.9, ValueMult = 15, XpMult = 9 },
	Legendary = { Name = "Légendaire", Color = Color3.fromRGB(255, 190, 40), Weight = 10, Rank = 5, Difficulty = 2.4, ValueMult = 40, XpMult = 20 },
	Mythic = { Name = "Mythique", Color = Color3.fromRGB(255, 60, 95), Weight = 2.5, Rank = 6, Difficulty = 3.0, ValueMult = 120, XpMult = 50 },
	Secret = { Name = "Secret", Color = Color3.fromRGB(0, 255, 230), Weight = 0.25, Rank = 7, Difficulty = 3.8, ValueMult = 500, XpMult = 150 },
	Boss = { Name = "Trophée de Boss", Color = Color3.fromRGB(255, 110, 0), Weight = 0, Rank = 8, Difficulty = 1, ValueMult = 1, XpMult = 1 },
}

-- Influence de la chance : poids = base * luck^(LuckPower * (rang - 1))
Rarities.LuckPower = 0.25

function Rarities.Get(id)
	return Rarities.List[id]
end

-- Tire une rareté parmi celles disponibles (set { [rarityId] = true })
function Rarities.Roll(luck, available, rng)
	rng = rng or Random.new()
	luck = math.max(luck or 1, 1)
	local total = 0
	local weights = {}
	for _, id in ipairs(Rarities.Order) do
		if available[id] then
			local r = Rarities.List[id]
			local w = r.Weight * luck ^ (Rarities.LuckPower * (r.Rank - 1))
			weights[id] = w
			total += w
		end
	end
	local roll = rng:NextNumber() * total
	for _, id in ipairs(Rarities.Order) do
		local w = weights[id]
		if w then
			roll -= w
			if roll <= 0 then
				return id
			end
		end
	end
	return "Common"
end

-- Probabilités (en %) pour l'affichage
function Rarities.Chances(luck, available)
	luck = math.max(luck or 1, 1)
	local total, result = 0, {}
	for _, id in ipairs(Rarities.Order) do
		if available[id] then
			local r = Rarities.List[id]
			result[id] = r.Weight * luck ^ (Rarities.LuckPower * (r.Rank - 1))
			total += result[id]
		end
	end
	for id, w in pairs(result) do
		result[id] = w / total * 100
	end
	return result
end

return Rarities
