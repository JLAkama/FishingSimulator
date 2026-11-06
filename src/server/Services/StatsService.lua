-- Calcul des multiplicateurs d'un joueur (chance, gold, xp, dégâts, capacité du sac)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared.Config
local Rods = require(Config.Rods)
local Baits = require(Config.Baits)
local Progression = require(Config.Progression)
local Settings = require(Config.Settings)
local Monetization = require(Config.Monetization)
local Weapons = require(Config.Weapons)

local MonetizationService = require(script.Parent.MonetizationService)

local Stats = {}

local function boostActive(data, kind)
	return (data.Boosts[kind] or 0) > os.time()
end

function Stats.Luck(player, data)
	local luck = Rods.Get(data.EquippedRod).Luck
	local bait = Baits.Get(data.EquippedBait)
	if bait and (data.Baits[bait.Id] or 0) > 0 then
		luck *= bait.Luck
	end
	luck *= 1 + Progression.Rebirth.LuckBonus * data.Rebirths
	if boostActive(data, "Luck") then
		luck *= Monetization.BoostMultiplier
	end
	if MonetizationService.HasPass(player, "LuckPass") then
		luck *= Monetization.Passes.LuckPass.LuckMult
	end
	return luck
end

function Stats.GoldMult(player, data)
	local mult = 1 + Progression.Rebirth.GoldBonus * data.Rebirths
	if boostActive(data, "Gold") then
		mult *= Monetization.BoostMultiplier
	end
	if MonetizationService.HasPass(player, "GoldPass") then
		mult *= Monetization.Passes.GoldPass.GoldMult
	end
	return mult
end

function Stats.XpMult(_player, data)
	return boostActive(data, "Xp") and Monetization.BoostMultiplier or 1
end

function Stats.Damage(_player, data)
	return Weapons.Get(data.EquippedWeapon).Damage * (1 + Progression.Rebirth.DamageBonus * data.Rebirths)
end

function Stats.Capacity(player, _data)
	local cap = Settings.InventoryCapacity
	if MonetizationService.HasPass(player, "BigBag") then
		cap += Monetization.Passes.BigBag.ExtraCapacity
	end
	return cap
end

-- Infos ajoutées au snapshot envoyé au client
function Stats.Extras(player, data)
	local passes = {}
	for id in pairs(Monetization.Passes) do
		passes[id] = MonetizationService.HasPass(player, id)
	end
	return {
		Luck = Stats.Luck(player, data),
		GoldMult = Stats.GoldMult(player, data),
		XpMult = Stats.XpMult(player, data),
		Damage = Stats.Damage(player, data),
		Capacity = Stats.Capacity(player, data),
		XpNeeded = Progression.XpForLevel(data.Level),
		Passes = passes,
	}
end

return Stats
