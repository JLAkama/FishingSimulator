-- Réglages globaux du jeu
return {
	SeaLevel = 0, -- hauteur de la surface de l'eau (Y)
	LandTop = 8, -- hauteur du sol des îles
	MapSize = 7200, -- taille de l'océan (carré, en studs)
	BoundaryRadius = 3300, -- rayon de la chaîne de montagnes qui ferme la carte

	InventoryCapacity = 150, -- nombre max de poissons dans le sac
	SellRange = 40, -- distance max du vendeur pour vendre
	ShopIslandRadius = 520, -- il faut être sur l'île centrale pour acheter

	DataStoreName = "FishingSim_Data_v1",
	AutosaveInterval = 120,

	-- En Studio, les achats Robux dont l'ID vaut 0 sont accordés gratuitement (pour tester)
	StudioFreePurchases = true,

	TravelCooldown = 3,

	-- Course (Shift / bouton mobile / L3 manette)
	Sprint = {
		WalkSpeed = 16, -- vitesse normale
		RunSpeed = 30, -- vitesse en courant
		MaxStamina = 100,
		Drain = 18, -- endurance consommée par seconde de course
		Regen = 22, -- endurance récupérée par seconde
		RegenDelay = 1, -- délai avant la récupération (s)
		MinToStart = 15, -- endurance minimale pour (re)commencer à courir
		Fov = 70, -- champ de vision normal
		RunFov = 82, -- champ de vision en courant
	},
}
