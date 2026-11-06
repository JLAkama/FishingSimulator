--[[
	Système de pêche (autorité serveur)
	1. Le client lance sur l'eau -> RequestCast(position)
	   Le serveur vérifie la position, choisit le poisson (zone + chance), consomme l'appât
	   et renvoie le délai avant la touche + les paramètres du mini-jeu.
	2. Le client joue le mini-jeu (garder l'hameçon dans la barre verte).
	3. FinishCatch(token, réussi) : le serveur vérifie le timing et donne le poisson + XP.
]]
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared.Config
local Settings = require(Config.Settings)
local Rods = require(Config.Rods)
local Baits = require(Config.Baits)
local Zones = require(Config.Zones)
local Fish = require(Config.Fish)
local Rarities = require(Config.Rarities)
local Progression = require(Config.Progression)
local Remotes = require(Shared.Remotes)

local DataService = require(script.Parent.DataService)
local StatsService = require(script.Parent.StatsService)
local LevelService = require(script.Parent.LevelService)
local Notifier = require(script.Parent.Notifier)

local FishingService = {}

local sessions = {} -- [player] = session
local rng = Random.new()

local function fail(msg)
	return { ok = false, msg = msg }
end

local function rollFish(zoneId, luck)
	local available = Fish.AvailableRarities(zoneId)
	local rarityId = Rarities.Roll(luck, available, rng)
	local candidates = {}
	for _, fish in ipairs(Fish.ByZone[zoneId]) do
		if fish.Rarity == rarityId then
			table.insert(candidates, fish)
		end
	end
	local fish = candidates[rng:NextInteger(1, #candidates)]
	-- poids biaisé vers le bas (les gros poissons sont plus rares)
	local t = rng:NextNumber() ^ 2
	local weight = fish.MinWeight + (fish.MaxWeight - fish.MinWeight) * t
	return fish, math.floor(weight * 100) / 100
end

-- Ajoute un poisson à l'inventaire (utilisé aussi par les boss)
function FishingService.GiveFish(player, fishId, weight)
	local data = DataService.Get(player)
	local fish = Fish.Get(fishId)
	if not data or not fish then
		return false
	end
	if #data.Inventory >= StatsService.Capacity(player, data) then
		Notifier.Send(player, "Ton sac est plein ! Va vendre tes poissons.", "error")
		return false
	end
	table.insert(data.Inventory, { Id = fishId, W = weight })
	local isNew = (data.Index[fishId] or 0) == 0
	data.Index[fishId] = (data.Index[fishId] or 0) + 1
	data.Stats.Caught += 1
	DataService.MarkDirty(player)
	return true, isNew
end

local function onRequestCast(player, target)
	if typeof(target) ~= "Vector3" then
		return fail("Lancer invalide")
	end
	local data = DataService.Get(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not data or not root then
		return fail("Personnage introuvable")
	end
	if sessions[player] and os.clock() - sessions[player].Created < 120 then
		return fail("Tu es déjà en train de pêcher")
	end
	local tool = character:FindFirstChildOfClass("Tool")
	if not tool or tool:GetAttribute("ToolType") ~= "Rod" then
		return fail("Équipe ta canne à pêche")
	end

	local rod = Rods.Get(data.EquippedRod)
	local flat = Vector3.new(target.X - root.Position.X, 0, target.Z - root.Position.Z).Magnitude
	if flat > rod.CastRange + 15 then
		return fail("Trop loin !")
	end
	if math.abs(target.Y - Settings.SeaLevel) > 8 then
		return fail("Vise l'eau !")
	end
	if #data.Inventory >= StatsService.Capacity(player, data) then
		return fail("Ton sac est plein ! Va vendre tes poissons au vendeur.")
	end

	local zone = Zones.GetAt(target)
	if data.Level < zone.Level then
		return fail(zone.Name .. " : niveau " .. zone.Level .. " requis")
	end

	-- l'appât est consommé au lancer
	local luck = StatsService.Luck(player, data)
	local bait = Baits.Get(data.EquippedBait)
	if bait and (data.Baits[bait.Id] or 0) > 0 then
		data.Baits[bait.Id] -= 1
		if data.Baits[bait.Id] <= 0 then
			data.Baits[bait.Id] = nil
			data.EquippedBait = nil
			Notifier.Send(player, "Plus d'appât : " .. bait.Name, "info")
		end
		DataService.MarkDirty(player)
	end

	local fish, weight = rollFish(zone.Id, luck)
	local rarity = Rarities.Get(fish.Rarity)
	local params = Progression.Minigame(rod.Power, zone.Difficulty, rarity.Difficulty)
	local biteDelay = rng:NextNumber(1.5, 4.5) / rod.LureSpeed

	local session = {
		Token = HttpService:GenerateGUID(false),
		FishId = fish.Id,
		Weight = weight,
		Params = params,
		Created = os.clock(),
		BiteAt = os.clock() + biteDelay,
	}
	sessions[player] = session

	return {
		ok = true,
		Token = session.Token,
		BiteDelay = biteDelay,
		Params = params,
		Rarity = fish.Rarity, -- indice visuel (couleur) avant la prise
		Zone = zone.Id,
	}
end

local function onFinishCatch(player, token, success)
	local session = sessions[player]
	if not session or session.Token ~= token then
		return fail("Session invalide")
	end
	sessions[player] = nil
	if success ~= true then
		return { ok = true, Caught = false }
	end
	local now = os.clock()
	local minDuration = Progression.MinigameMinDuration(session.Params)
	if now < session.BiteAt + minDuration - 0.5 then
		return fail("Trop rapide...")
	end
	if now > session.BiteAt + 180 then
		return fail("Le poisson s'est échappé")
	end

	local fish = Fish.Get(session.FishId)
	local ok, isNew = FishingService.GiveFish(player, fish.Id, session.Weight)
	if not ok then
		return fail("Sac plein")
	end
	local data = DataService.Get(player)
	local xp = math.floor(fish.Xp * StatsService.XpMult(player, data))
	LevelService.AddXp(player, xp)

	local rarity = Rarities.Get(fish.Rarity)
	if rarity.Rank >= 5 then
		Notifier.All(player.DisplayName .. " a pêché " .. fish.Name .. " (" .. rarity.Name .. ") !", "rare")
	end

	return {
		ok = true,
		Caught = true,
		FishId = fish.Id,
		Weight = session.Weight,
		Xp = xp,
		IsNew = isNew,
	}
end

function FishingService.Init()
	Remotes.Get("RequestCast").OnServerInvoke = onRequestCast
	Remotes.Get("FinishCatch").OnServerInvoke = onFinishCatch
	Players.PlayerRemoving:Connect(function(player)
		sessions[player] = nil
	end)
end

return FishingService
