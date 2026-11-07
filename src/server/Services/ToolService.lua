-- Donne au joueur sa canne à pêche et son arme équipées (Tools construits en code)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = ReplicatedStorage:WaitForChild("Shared").Config
local Rods = require(Config.Rods)
local Weapons = require(Config.Weapons)
local RodFactory = require(ReplicatedStorage.Shared.Util.RodFactory)
local WeaponFactory = require(ReplicatedStorage.Shared.Util.WeaponFactory)

local DataService = require(script.Parent.DataService)

local ToolService = {}

-- Canne : tige le long de -Z, tenue par l'extrémité arrière, inclinée vers le haut
function ToolService.BuildRod(rodId)
	local cfg = Rods.Get(rodId)
	local length = RodFactory.Length
	local tool = Instance.new("Tool")
	tool.Name = cfg.Name
	tool.CanBeDropped = false
	tool.ToolTip = "Clique sur l'eau pour lancer"
	tool:SetAttribute("ToolType", "Rod")
	tool:SetAttribute("ItemId", cfg.Id)

	-- design low-poly (RodFactory) : on déplace toutes ses pièces dans le Tool
	local model = RodFactory.Build(cfg.Id)
	for _, child in ipairs(model:GetChildren()) do
		child.Parent = tool
	end
	model:Destroy()

	-- tenue par la poignée (près du talon), inclinée vers le haut
	tool.Grip = CFrame.new(0, 0, length / 2 - 0.9) * CFrame.Angles(math.rad(-35), 0, 0)
	return tool
end

function ToolService.BuildWeapon(weaponId)
	local cfg = Weapons.Get(weaponId)
	local tool = Instance.new("Tool")
	tool.Name = cfg.Name
	tool.CanBeDropped = false
	tool.ToolTip = "Clique pour attaquer le boss le plus proche"
	tool:SetAttribute("ToolType", "Weapon")
	tool:SetAttribute("ItemId", cfg.Id)

	-- design low-poly (WeaponFactory) : on déplace toutes ses pièces dans le Tool
	local model = WeaponFactory.Build(cfg.Id)
	for _, child in ipairs(model:GetChildren()) do
		child.Parent = tool
	end
	model:Destroy()
	-- lame vers l'avant, légèrement relevée
	tool.Grip = CFrame.Angles(math.rad(-15), 0, 0)
	return tool
end

local function removeTools(player, toolType)
	local containers = { player:FindFirstChild("Backpack"), player.Character }
	for _, container in ipairs(containers) do
		if container then
			for _, child in ipairs(container:GetChildren()) do
				if child:IsA("Tool") and child:GetAttribute("ToolType") == toolType then
					child:Destroy()
				end
			end
		end
	end
end

function ToolService.Refresh(player)
	local data = DataService.Get(player)
	local backpack = player:FindFirstChild("Backpack")
	if not data or not backpack then
		return
	end
	removeTools(player, "Rod")
	removeTools(player, "Weapon")
	ToolService.BuildRod(data.EquippedRod).Parent = backpack
	ToolService.BuildWeapon(data.EquippedWeapon).Parent = backpack
end

function ToolService.Init()
	local function setup(player)
		player.CharacterAdded:Connect(function()
			DataService.WaitFor(player)
			player:WaitForChild("Backpack")
			ToolService.Refresh(player)
		end)
		if player.Character then
			task.spawn(function()
				DataService.WaitFor(player)
				ToolService.Refresh(player)
			end)
		end
	end
	Players.PlayerAdded:Connect(setup)
	for _, p in ipairs(Players:GetPlayers()) do
		setup(p)
	end
end

return ToolService
