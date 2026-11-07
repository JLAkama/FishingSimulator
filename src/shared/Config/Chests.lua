-- Coffres au trésor posés sur les îles
-- Or gagné = zone.ValueBase * GoldMult (± 15 %) * multiplicateur d'or du joueur
-- XP gagnée = zone.XpBase * XpMult ; Cooldown en secondes (par joueur et par coffre)
local Chests = {}

Chests.TierOrder = { "Common", "Rare", "Legendary" }

Chests.Tiers = {
	Common = { Name = "Coffre en bois", GoldMult = 25, XpMult = 3, Cooldown = 10 * 60, Color = Color3.fromRGB(205, 205, 205) },
	Rare = { Name = "Coffre doré", GoldMult = 80, XpMult = 8, Cooldown = 20 * 60, Color = Color3.fromRGB(255, 200, 60) },
	Legendary = { Name = "Coffre légendaire", GoldMult = 300, XpMult = 25, Cooldown = 60 * 60, Color = Color3.fromRGB(190, 110, 255) },
}

-- nombre de coffres par île
Chests.PerIsland = { Common = 3, Rare = 2, Legendary = 1 }

Chests.OpenDistance = 14

return Chests
