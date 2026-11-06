-- XP et montée de niveau
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = ReplicatedStorage:WaitForChild("Shared").Config
local Progression = require(Config.Progression)
local Rods = require(Config.Rods)
local Zones = require(Config.Zones)

local DataService = require(script.Parent.DataService)
local Notifier = require(script.Parent.Notifier)

local LevelService = {}

function LevelService.AddXp(player, amount)
	local data = DataService.Get(player)
	if not data then
		return
	end
	data.Xp += math.floor(amount)
	local leveled = false
	while data.Xp >= Progression.XpForLevel(data.Level) do
		data.Xp -= Progression.XpForLevel(data.Level)
		data.Level += 1
		leveled = true
		-- débloquages
		for _, id in ipairs(Rods.Order) do
			local rod = Rods.List[id]
			if rod.Level == data.Level then
				Notifier.Send(player, "Nouvelle canne débloquée : " .. rod.Name .. " !", "success")
			end
		end
		for _, id in ipairs(Zones.Order) do
			local zone = Zones.List[id]
			if zone.Level == data.Level and zone.Level > 1 then
				Notifier.Send(player, "Nouvelle zone débloquée : " .. zone.Name .. " !", "rare")
			end
		end
	end
	if leveled then
		Notifier.Send(player, "Niveau " .. data.Level .. " atteint !", "success")
	end
	DataService.MarkDirty(player)
end

return LevelService
