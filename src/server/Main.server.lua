-- Point d'entrée serveur
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
require(Shared.Remotes).Get("Notify") -- crée les remotes

local Server = script.Parent
local Services = Server.Services
local MapBuilder = require(Server.World.MapBuilder)

-- Personne n'apparaît tant que la carte n'est pas prête
Players.CharacterAutoLoads = false

local DataService = require(Services.DataService)
local StatsService = require(Services.StatsService)
DataService.SnapshotExtras = StatsService.Extras

-- Les données se chargent pendant la génération de la carte
DataService.Init()
require(Services.MonetizationService).Init()

MapBuilder.Build()

local ORDER = { "ToolService", "FishingService", "ShopService", "ProgressService", "BossService", "BoatService", "ChestService" }
for _, name in ipairs(ORDER) do
	local ok, err = pcall(function()
		require(Services[name]).Init()
	end)
	if not ok then
		warn("[Main] Erreur à l'initialisation de " .. name .. " : " .. tostring(err))
	end
end

-- Apparition des joueurs
local function spawnPlayer(player)
	-- CharacterAutoLoads est désactivé : on gère nous-mêmes la réapparition après la mort
	player.CharacterAdded:Connect(function(character)
		local humanoid = character:WaitForChild("Humanoid")
		humanoid.Died:Connect(function()
			task.delay(Players.RespawnTime, function()
				if player.Parent and player.Character == character then
					player:LoadCharacter()
				end
			end)
		end)
	end)
	player:LoadCharacter()
end

Players.PlayerAdded:Connect(spawnPlayer)
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(spawnPlayer, player)
end

print("[Main] Fishing Simulator prêt !")
