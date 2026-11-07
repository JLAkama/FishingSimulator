-- Icônes de l'interface (planches "Icônes d'interface" et "Stats & monnaies")
-- Les PNG découpés sont dans assets/ui/icons/. Pour les utiliser en jeu :
--   1. Studio > Asset Manager > Bulk Import > sélectionne les PNG de assets/ui/icons
--   2. Clic droit sur chaque image > Copy Asset ID
--   3. Colle l'ID ici, ex. Backpack = "rbxassetid://1234567890"
-- Tant qu'un ID est vide, l'interface affiche une version dessinée (emoji + même style).
return {
	-- menu
	Backpack = "", -- backpack.png
	FishIndex = "", -- fish_index.png
	Rods = "", -- rods.png
	Boats = "", -- boats.png
	Shop = "", -- shop.png
	Quests = "", -- quests.png (pas encore de quêtes en jeu)
	Talents = "", -- talents.png (pas encore de talents en jeu)
	Clan = "", -- clan.png (pas encore de clans en jeu)
	Settings = "", -- settings.png (pas encore de paramètres en jeu)
	Travel = "", -- (pas d'icône sur la planche)
	Rebirth = "", -- (pas d'icône sur la planche)

	-- stats
	XpBadge = "", -- xp_badge.png
	GoldBadge = "", -- gold_badge.png
	GemsBadge = "", -- gems_badge.png (pas encore de gemmes en jeu)
}
