-- Niveaux, Rebirth et mini-jeu
local Progression = {}

---------------------------------------------------------------- Niveaux
function Progression.XpForLevel(level)
	return math.floor(25 * level ^ 1.45)
end

---------------------------------------------------------------- Rebirth
Progression.Rebirth = {
	GoldBonus = 0.5, -- +50% de gold par rebirth
	LuckBonus = 0.1, -- +10% de chance par rebirth
	DamageBonus = 0.25, -- +25% de dégâts aux boss par rebirth
}

function Progression.RebirthLevel(rebirths)
	return 40 + rebirths * 10
end

function Progression.RebirthCost(rebirths)
	return math.floor(50000 * 2.5 ^ rebirths)
end

---------------------------------------------------------------- Mini-jeu de pêche
-- Calcule les paramètres du mini-jeu selon la canne, la zone et la rareté
function Progression.Minigame(rodPower, zoneDifficulty, rarityDifficulty)
	local d = math.max(zoneDifficulty * rarityDifficulty / rodPower, 0.35)
	return {
		BarSize = math.clamp(0.32 / d ^ 0.35, 0.09, 0.45), -- taille de la barre verte (fraction)
		BarSpeed = math.clamp(0.25 * d ^ 0.5, 0.15, 1.1), -- vitesse de la barre verte
		Gain = math.clamp(0.3 / d ^ 0.25, 0.12, 0.5), -- remplissage / seconde quand l'hameçon est dedans
		Loss = math.clamp(0.18 * d ^ 0.3, 0.1, 0.45), -- perte / seconde quand il est dehors
		Start = 0.3, -- progression de départ
	}
end

-- Durée minimale théorique d'un mini-jeu (anti-triche côté serveur)
function Progression.MinigameMinDuration(params)
	return (1 - params.Start) / params.Gain * 0.8
end

return Progression
