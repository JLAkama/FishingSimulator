--[[
	Sons du jeu.
	Id       : ton propre son (Creator Store / Toolbox > Audio, ex. "rbxassetid://1234567890").
	           S'il est vide, on utilise Fallback : un son intégré à Roblox (rbxasset://sounds/...).
	Volume, Speed : volume et vitesse de lecture (la vitesse change aussi la hauteur du son).

	Idées de recherche dans la Creator Store (onglet Audio) :
	  Cast   : "fishing cast whoosh"     Bite  : "water bloop" / "bobber plop"
	  Catch  : "fish splash" + "reward"  Reel  : "fishing reel"
	  Row    : "oar paddle water"        Engine: "boat motor loop"
]]
return {
	-- bouchon qui touche l'eau
	Cast = { Id = "", Fallback = "rbxasset://sounds/impact_water.mp3", Volume = 0.35, Speed = 2.1 },
	-- un poisson mord (le ❗ apparaît)
	Bite = { Id = "", Fallback = "rbxasset://sounds/impact_water.mp3", Volume = 0.9, Speed = 1.35 },
	-- petit signal d'alerte au moment de la touche
	BiteAlert = { Id = "", Fallback = "rbxasset://sounds/electronicpingshort.wav", Volume = 0.45, Speed = 1.8 },
	-- moulinet pendant le mini-jeu (boucle, uniquement si un Id est renseigné)
	Reel = { Id = "", Fallback = "", Volume = 0.4, Speed = 1, Looped = true },
	-- le poisson sort de l'eau
	Catch = { Id = "", Fallback = "rbxasset://sounds/impact_water.mp3", Volume = 1, Speed = 0.9 },
	-- jingle de victoire (notes jouées à des hauteurs croissantes ; plus le poisson est rare, plus il y en a)
	CatchJingle = { Id = "", Fallback = "rbxasset://sounds/electronicpingshort.wav", Volume = 0.5, Speed = 1 },
	-- le poisson s'échappe
	Escape = { Id = "", Fallback = "rbxasset://sounds/impact_water.mp3", Volume = 0.45, Speed = 0.7 },
	-- coup de rame (barque)
	Row = { Id = "", Fallback = "rbxasset://sounds/action_swim.mp3", Volume = 0.7, Speed = 1 },
	-- coup d'épée / d'arme (sifflement de la lame)
	Swing = { Id = "", Fallback = "rbxasset://sounds/swordslash.wav", Volume = 0.6, Speed = 1 },
	-- l'arme touche le boss
	Hit = { Id = "", Fallback = "rbxasset://sounds/swordlunge.wav", Volume = 0.8, Speed = 0.75 },
	-- éclaboussure quand on frappe un boss dans l'eau
	HitSplash = { Id = "", Fallback = "rbxasset://sounds/impact_water.mp3", Volume = 0.5, Speed = 1.5 },
	-- sortir l'arme
	Equip = { Id = "", Fallback = "rbxasset://sounds/unsheath.wav", Volume = 0.5, Speed = 1 },
	-- moteur des bateaux motorisés (boucle, uniquement si un Id est renseigné)
	Engine = { Id = "", Fallback = "", Volume = 0.5, Speed = 1, Looped = true },
}
