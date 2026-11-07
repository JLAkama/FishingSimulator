-- Sauvegarde / chargement des données joueur (DataStore) + leaderstats
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Settings = require(Shared.Config.Settings)
local Remotes = require(Shared.Remotes)

local DataService = {}

local profiles = {} -- [player] = { Data = table, NoSave = bool }
local dirty = {}
local loadedEvent = Instance.new("BindableEvent")
DataService.PlayerLoaded = loadedEvent.Event

-- Fonction branchée par Main : ajoute des infos calculées au snapshot envoyé au client
DataService.SnapshotExtras = function(_player, _data)
	return {}
end

local store
pcall(function()
	store = DataStoreService:GetDataStore(Settings.DataStoreName)
end)

local function template()
	return {
		Gold = 0,
		Level = 1,
		Xp = 0,
		Rebirths = 0,
		Rods = { Bamboo = true },
		EquippedRod = "Bamboo",
		Baits = {}, -- [baitId] = quantité
		EquippedBait = nil,
		Weapons = { Knife = true },
		EquippedWeapon = "Knife",
		Boats = { Rowboat = true },
		EquippedBoat = "Rowboat",
		Chests = {}, -- [chestId] = os.time() où le coffre se remplit à nouveau
		TutorialDone = false,
		Inventory = {}, -- { { Id = fishId, W = poids } }
		Index = {}, -- [fishId] = nombre attrapés
		Boosts = { Luck = 0, Gold = 0, Xp = 0 }, -- os.time() d'expiration
		Stats = { Caught = 0, BossKills = 0, GoldEarned = 0 },
	}
end
DataService.Template = template

local function reconcile(data, tpl)
	for k, v in pairs(tpl) do
		if data[k] == nil then
			data[k] = type(v) == "table" and table.clone(v) or v
		elseif type(v) == "table" and type(data[k]) == "table" and next(v) ~= nil and #v == 0 then
			reconcile(data[k], v)
		end
	end
	return data
end

local function key(player)
	return "Player_" .. player.UserId
end

local function createLeaderstats(player, data)
	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	local gold = Instance.new("IntValue")
	gold.Name = "Gold"
	gold.Parent = ls
	local level = Instance.new("IntValue")
	level.Name = "Niveau"
	level.Parent = ls
	local reb = Instance.new("IntValue")
	reb.Name = "Rebirths"
	reb.Parent = ls
	ls.Parent = player
end

local function updateLeaderstats(player, data)
	local ls = player:FindFirstChild("leaderstats")
	if not ls then
		return
	end
	ls.Gold.Value = math.min(data.Gold, 2 ^ 53)
	ls.Niveau.Value = data.Level
	ls.Rebirths.Value = data.Rebirths
end

local function load(player)
	local data, ok, err
	local noSave = false
	if store then
		for _ = 1, 3 do
			ok, err = pcall(function()
				data = store:GetAsync(key(player))
			end)
			if ok then
				break
			end
			task.wait(1.5)
		end
	end
	if not store or not ok then
		if RunService:IsStudio() then
			warn("[DataService] DataStore indisponible (active 'Studio Access to API Services'). Données temporaires.", err)
			noSave = true
			data = nil
		else
			player:Kick("Impossible de charger tes données. Réessaie dans un instant !")
			return
		end
	end
	if not player.Parent then
		return
	end
	data = reconcile(type(data) == "table" and data or template(), template())
	profiles[player] = { Data = data, NoSave = noSave }
	createLeaderstats(player, data)
	updateLeaderstats(player, data)
	loadedEvent:Fire(player, data)
	DataService.MarkDirty(player)
end

local function save(player)
	local profile = profiles[player]
	if not profile or profile.NoSave or not store then
		return
	end
	for _ = 1, 3 do
		local ok, err = pcall(function()
			store:SetAsync(key(player), profile.Data, { player.UserId })
		end)
		if ok then
			return true
		end
		warn("[DataService] Échec sauvegarde", player.Name, err)
		task.wait(1)
	end
end
DataService.Save = save

function DataService.Get(player)
	local profile = profiles[player]
	return profile and profile.Data
end

-- Attend que les données du joueur soient chargées
function DataService.WaitFor(player, timeout)
	local t = 0
	while player.Parent and not profiles[player] and t < (timeout or 30) do
		t += task.wait(0.1)
	end
	return DataService.Get(player)
end

-- À appeler après chaque modification : envoie les données au client (groupé)
function DataService.MarkDirty(player)
	dirty[player] = true
end

function DataService.Snapshot(player)
	local data = DataService.Get(player)
	if not data then
		return nil
	end
	return { Data = data, Extras = DataService.SnapshotExtras(player, data), ServerTime = os.time() }
end

function DataService.Init()
	Remotes.Get("GetData").OnServerInvoke = function(player)
		DataService.WaitFor(player, 20)
		return DataService.Snapshot(player)
	end

	Players.PlayerAdded:Connect(load)
	for _, p in ipairs(Players:GetPlayers()) do
		task.spawn(load, p)
	end

	Players.PlayerRemoving:Connect(function(player)
		save(player)
		profiles[player] = nil
		dirty[player] = nil
	end)

	game:BindToClose(function()
		local pending = 0
		for player in pairs(profiles) do
			pending += 1
			task.spawn(function()
				save(player)
				pending -= 1
			end)
		end
		local t = 0
		while pending > 0 and t < 25 do
			t += task.wait(0.2)
		end
	end)

	-- Envoi groupé des données modifiées
	local dataUpdated = Remotes.Get("DataUpdated")
	task.spawn(function()
		while true do
			task.wait(0.2)
			for player in pairs(dirty) do
				dirty[player] = nil
				local data = DataService.Get(player)
				if data and player.Parent then
					updateLeaderstats(player, data)
					dataUpdated:FireClient(player, DataService.Snapshot(player))
				end
			end
		end
	end)

	-- Sauvegarde automatique
	task.spawn(function()
		while true do
			task.wait(Settings.AutosaveInterval)
			for player in pairs(profiles) do
				task.spawn(save, player)
			end
		end
	end)
end

return DataService
