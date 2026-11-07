-- Rebirth et voyage entre les îles
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared.Config
local Progression = require(Config.Progression)
local Settings = require(Config.Settings)
local Zones = require(Config.Zones)
local Remotes = require(Shared.Remotes)

local DataService = require(script.Parent.DataService)
local ToolService = require(script.Parent.ToolService)
local Notifier = require(script.Parent.Notifier)
local MapBuilder = require(script.Parent.Parent.World.MapBuilder)

local ProgressService = {}

local lastTravel = {}

local function onRebirth(player)
	local data = DataService.Get(player)
	if not data then
		return { ok = false, msg = "Données introuvables" }
	end
	local level = Progression.RebirthLevel(data.Rebirths)
	local cost = Progression.RebirthCost(data.Rebirths)
	if data.Level < level then
		return { ok = false, msg = "Niveau " .. level .. " requis" }
	end
	if data.Gold < cost then
		return { ok = false, msg = "Pas assez de gold" }
	end
	-- Réinitialisation : niveau, gold, cannes et appâts. On garde armes, index et stats.
	data.Rebirths += 1
	data.Level = 1
	data.Xp = 0
	data.Gold = 0
	data.Rods = { Bamboo = true }
	data.EquippedRod = "Bamboo"
	data.Baits = {}
	data.EquippedBait = nil
	DataService.MarkDirty(player)
	ToolService.Refresh(player)
	Notifier.All(player.DisplayName .. " a fait sa Renaissance n°" .. data.Rebirths .. " !", "rare")

	local spawn = MapBuilder.Points.Spawns.Central
	local character = player.Character
	if spawn and character then
		pcall(function()
			player:RequestStreamAroundAsync(spawn, 10)
		end)
		character:PivotTo(CFrame.new(spawn + Vector3.new(0, 4, 0)))
	end
	return { ok = true }
end

local function onTravel(player, zoneId)
	local data = DataService.Get(player)
	local zone = Zones.Get(zoneId)
	local spawn = MapBuilder.Points.Spawns[zoneId]
	if not data or not zone or not spawn then
		return { ok = false, msg = "Destination inconnue" }
	end
	if data.Level < zone.Level then
		return { ok = false, msg = "Niveau " .. zone.Level .. " requis" }
	end
	if lastTravel[player] and os.clock() - lastTravel[player] < Settings.TravelCooldown then
		return { ok = false, msg = "Attends un peu..." }
	end
	local character = player.Character
	if not character or not character:FindFirstChild("HumanoidRootPart") then
		return { ok = false, msg = "Personnage introuvable" }
	end
	lastTravel[player] = os.clock()
	-- la carte est très grande : on charge la zone d'arrivée avant de téléporter
	pcall(function()
		player:RequestStreamAroundAsync(spawn, 10)
	end)
	character:PivotTo(CFrame.new(spawn + Vector3.new(0, 4, 0)))
	return { ok = true, msg = "Bienvenue sur " .. zone.Name .. " !" }
end

function ProgressService.Init()
	Remotes.Get("Rebirth").OnServerInvoke = onRebirth
	Remotes.Get("Travel").OnServerInvoke = onTravel
	-- tutoriel terminé (ou passé) : on ne le relance plus automatiquement
	Remotes.Get("CompleteTutorial").OnServerInvoke = function(player)
		local data = DataService.Get(player)
		if data then
			data.TutorialDone = true
			DataService.MarkDirty(player)
		end
		return true
	end
	game:GetService("Players").PlayerRemoving:Connect(function(p)
		lastTravel[p] = nil
	end)
end

return ProgressService
