-- Point d'entrée client
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage:WaitForChild("Shared").Remotes)

local Client = script.Parent
local DataController = require(Client.Controllers.DataController)
local FishingController = require(Client.Controllers.FishingController)
local CombatController = require(Client.Controllers.CombatController)
local Notifications = require(Client.UI.Notifications)
local HUD = require(Client.UI.HUD)
local Panels = require(Client.UI.Panels)
local Minigame = require(Client.UI.Minigame)

local player = Players.LocalPlayer

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "FishingUI"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = player:WaitForChild("PlayerGui")

DataController.Init()
Notifications.Init(screenGui)
Minigame.Init(screenGui)
Panels.Init(screenGui)
HUD.Init(screenGui, Panels.Open)
FishingController.Init(screenGui)
CombatController.Init()

Remotes.Get("Notify").OnClientEvent:Connect(Notifications.Show)
Remotes.Get("OpenShop").OnClientEvent:Connect(function(shopId)
	-- Le PNJ vendeur ouvre le sac en mode vente
	Panels.Open(shopId)
end)

-- Branche les outils (canne / arme) dès qu'ils apparaissent
local hooked = setmetatable({}, { __mode = "k" })

local function hookTool(tool)
	if not tool:IsA("Tool") or hooked[tool] then
		return
	end
	hooked[tool] = true
	local toolType = tool:GetAttribute("ToolType")
	if toolType == "Rod" then
		tool.Activated:Connect(function()
			FishingController.OnActivated(tool)
		end)
		tool.Unequipped:Connect(FishingController.Cancel)
	elseif toolType == "Weapon" then
		tool.Activated:Connect(function()
			CombatController.OnActivated(tool)
		end)
	end
end

local function watch(container)
	for _, child in ipairs(container:GetChildren()) do
		hookTool(child)
	end
	container.ChildAdded:Connect(hookTool)
end

local function onCharacter(character)
	watch(character)
	watch(player:WaitForChild("Backpack"))
end

player.CharacterAdded:Connect(onCharacter)
if player.Character then
	onCharacter(player.Character)
end
