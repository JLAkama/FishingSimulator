-- Boutique Robux
-- ⚠ Remplace les Id = 0 par les vrais IDs créés sur le Creator Dashboard
-- (Monetization > Developer Products / Passes). En Studio, Id = 0 => achat gratuit pour tester.
local Monetization = {}

Monetization.BoostMultiplier = 2

-- Produits (achetables plusieurs fois)
Monetization.ProductOrder = { "Luck15", "Luck60", "Gold15", "Gold60", "Xp15", "GoldPack" }
Monetization.Products = {
	Luck15 = { Id = 0, Name = "Chance x2 (15 min)", Price = 25, Boost = "Luck", Duration = 15 * 60 },
	Luck60 = { Id = 0, Name = "Chance x2 (1 h)", Price = 79, Boost = "Luck", Duration = 60 * 60 },
	Gold15 = { Id = 0, Name = "Gold x2 (15 min)", Price = 25, Boost = "Gold", Duration = 15 * 60 },
	Gold60 = { Id = 0, Name = "Gold x2 (1 h)", Price = 79, Boost = "Gold", Duration = 60 * 60 },
	Xp15 = { Id = 0, Name = "XP x2 (15 min)", Price = 25, Boost = "Xp", Duration = 15 * 60 },
	GoldPack = { Id = 0, Name = "Sac de Gold (x500 ton niveau)", Price = 49, GoldPerLevel = 500 },
}

-- Game Passes (achat unique, permanent)
Monetization.PassOrder = { "LuckPass", "GoldPass", "BigBag" }
Monetization.Passes = {
	LuckPass = { Id = 0, Name = "Chance x2 permanente", Price = 299, LuckMult = 2 },
	GoldPass = { Id = 0, Name = "Gold x2 permanent", Price = 299, GoldMult = 2 },
	BigBag = { Id = 0, Name = "Grand Sac (+150 places)", Price = 149, ExtraCapacity = 150 },
}

return Monetization
