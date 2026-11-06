-- Réglages globaux du jeu
return {
	SeaLevel = 0, -- hauteur de la surface de l'eau (Y)
	LandTop = 8, -- hauteur du sol des îles
	MapSize = 7200, -- taille de l'océan (carré, en studs)

	InventoryCapacity = 150, -- nombre max de poissons dans le sac
	SellRange = 40, -- distance max du vendeur pour vendre
	ShopIslandRadius = 520, -- il faut être sur l'île centrale pour acheter

	DataStoreName = "FishingSim_Data_v1",
	AutosaveInterval = 120,

	-- En Studio, les achats Robux dont l'ID vaut 0 sont accordés gratuitement (pour tester)
	StudioFreePurchases = true,

	TravelCooldown = 3,
}
