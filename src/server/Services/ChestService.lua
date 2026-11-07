-- Coffres au trésor : ouverture (ProximityPrompt), récompense en or + XP, recharge par joueur

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared.Config
local Chests = require(Config.Chests)
local Zones = require(Config.Zones)
local Format = require(Shared.Util.Format)
local Remotes = require(Shared.Remotes)

local DataService = require(script.Parent.DataService)
local StatsService = require(script.Parent.StatsService)
local LevelService = require(script.Parent.LevelService)
local Notifier = require(script.Parent.Notifier)
local MapBuilder = require(script.Parent.Parent.World.MapBuilder)

local ChestService = {}

local rng = Random.new()

local function open(player, chest)
	local data = DataService.Get(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not data or not root then
		return
	end
	if (root.Position - chest.Position).Magnitude > Chests.OpenDistance + 4 then
		return
	end
	local zone = Zones.Get(chest.Zone) or Zones.Get("Central")
	if data.Level < zone.Level then
		Notifier.Send(player, "Niveau " .. zone.Level .. " requis pour ouvrir ce coffre", "error")
		return
	end
	local now = os.time()
	local readyAt = data.Chests[chest.Id] or 0
	if readyAt > now then
		Notifier.Send(player, "Ce coffre est vide... il se remplit dans " .. Format.Time(readyAt - now), "error")
		return
	end
	local tier = Chests.Tiers[chest.Tier] or Chests.Tiers.Common
	local gold = math.floor(zone.ValueBase * tier.GoldMult * rng:NextNumber(0.85, 1.15) * StatsService.GoldMult(player, data))
	local xp = math.floor(zone.XpBase * tier.XpMult * StatsService.XpMult(player, data))
	data.Gold += gold
	data.Stats.GoldEarned += gold
	data.Chests[chest.Id] = now + tier.Cooldown
	DataService.MarkDirty(player)
	LevelService.AddXp(player, xp)
	Notifier.Send(player, string.format("%s : +%s gold, +%s XP !", tier.Name, Format.Number(gold), Format.Number(xp)), chest.Tier == "Legendary" and "rare" or "success")
	Remotes.Get("ChestOpened"):FireClient(player, chest.Id, gold)
end

function ChestService.Init()
	for _, chest in ipairs(MapBuilder.Points.Chests) do
		if chest.Prompt then
			chest.Prompt.Triggered:Connect(function(player)
				open(player, chest)
			end)
		end
	end
end

return ChestService
