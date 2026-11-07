-- Point d'entrée client
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage:WaitForChild("Shared").Remotes)

local Client = script.Parent
local DataController = require(Client.Controllers.DataController)
local FishingController = require(Client.Controllers.FishingController)
local CombatController = require(Client.Controllers.CombatController)
local BossRenderer = require(Client.Controllers.BossRenderer)
local AmbientFish = require(Client.Controllers.AmbientFish)
local BoatController = require(Client.Controllers.BoatController)
local SprintController = require(Client.Controllers.SprintController)
local ChestController = require(Client.Controllers.ChestController)
local TutorialController = require(Client.Controllers.TutorialController)
local GamepadController = require(Client.Controllers.GamepadController)
local SoundPlayer = require(Client.Controllers.SoundPlayer)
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

-- Écran de chargement pendant la génération du monde
do
	local loading = Instance.new("ScreenGui")
	loading.Name = "Loading"
	loading.IgnoreGuiInset = true
	loading.DisplayOrder = 100
	loading.ResetOnSpawn = false
	local bg = Instance.new("Frame")
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = Color3.fromRGB(15, 60, 110)
	bg.Parent = loading
	local grad = Instance.new("UIGradient")
	grad.Color = ColorSequence.new(Color3.fromRGB(30, 140, 200), Color3.fromRGB(10, 40, 90))
	grad.Rotation = 90
	grad.Parent = bg
	local title = Instance.new("TextLabel")
	title.AnchorPoint = Vector2.new(0.5, 0.5)
	title.Position = UDim2.fromScale(0.5, 0.42)
	title.Size = UDim2.fromScale(0.7, 0.16)
	title.BackgroundTransparency = 1
	title.Font = Enum.Font.FredokaOne
	title.TextScaled = true
	title.Text = "FISHING SIMULATOR"
	title.TextColor3 = Color3.fromRGB(150, 255, 120)
	title.Parent = bg
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 4
	stroke.Color = Color3.fromRGB(20, 60, 30)
	stroke.Parent = title
	local sub = Instance.new("TextLabel")
	sub.AnchorPoint = Vector2.new(0.5, 0.5)
	sub.Position = UDim2.fromScale(0.5, 0.58)
	sub.Size = UDim2.fromScale(0.5, 0.05)
	sub.BackgroundTransparency = 1
	sub.Font = Enum.Font.GothamBold
	sub.TextScaled = true
	sub.TextColor3 = Color3.new(1, 1, 1)
	sub.Text = "Création des îles..."
	sub.Parent = bg
	loading.Parent = player:WaitForChild("PlayerGui")
	task.spawn(function()
		local dots = 0
		while not (ReplicatedStorage:GetAttribute("MapReady") and player.Character) do
			dots = dots % 3 + 1
			sub.Text = "Création des îles" .. string.rep(".", dots)
			task.wait(0.4)
		end
		task.wait(0.5)
		loading:Destroy()
	end)
end

DataController.Init()
Notifications.Init(screenGui)
Minigame.Init(screenGui)
Panels.Init(screenGui)
local function openPanel(name)
	if name == "Tutorial" then
		TutorialController.Start()
		return
	end
	if name == "SpawnBoat" then
		local ok, res = pcall(function()
			return Remotes.Get("SpawnBoat"):InvokeServer()
		end)
		if ok and res and res.msg then
			Notifications.Show(res.msg, res.ok and "success" or "error")
		end
		return
	end
	Panels.Open(name)
end
HUD.Init(screenGui, openPanel)
GamepadController.Init(screenGui, openPanel)
BoatController.Init(screenGui)
SprintController.Init(screenGui)
ChestController.Init()
TutorialController.Init(screenGui)
AmbientFish.Init()
task.spawn(BossRenderer.Init)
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
		tool.Equipped:Connect(function()
			SoundPlayer.Play("Equip", { parent = tool:FindFirstChild("Handle") })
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
