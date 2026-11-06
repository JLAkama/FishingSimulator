-- Donne au joueur sa canne à pêche et son arme équipées (Tools construits en code)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = ReplicatedStorage:WaitForChild("Shared").Config
local Rods = require(Config.Rods)
local Weapons = require(Config.Weapons)

local DataService = require(script.Parent.DataService)

local ToolService = {}

local function makePart(name, size, color, material)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.CanCollide = false
	p.Massless = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	return p
end

local function weld(a, b)
	local w = Instance.new("WeldConstraint")
	w.Part0 = a
	w.Part1 = b
	w.Parent = a
end

-- Canne : tige le long de -Z, tenue par l'extrémité arrière, inclinée vers le haut
function ToolService.BuildRod(rodId)
	local cfg = Rods.Get(rodId)
	local length = 7
	local tool = Instance.new("Tool")
	tool.Name = cfg.Name
	tool.CanBeDropped = false
	tool.ToolTip = "Clique sur l'eau pour lancer"
	tool:SetAttribute("ToolType", "Rod")
	tool:SetAttribute("ItemId", cfg.Id)

	local handle = makePart("Handle", Vector3.new(0.22, 0.22, length), cfg.Color)
	handle.CFrame = CFrame.new()
	handle.Parent = tool

	local grip = makePart("Grip", Vector3.new(0.32, 0.32, 1.4), Color3.fromRGB(40, 40, 40), Enum.Material.Fabric)
	grip.CFrame = CFrame.new(0, 0, length / 2 - 0.7)
	grip.Parent = tool
	weld(handle, grip)

	local reel = makePart("Reel", Vector3.new(0.3, 0.6, 0.6), Color3.fromRGB(200, 200, 210), Enum.Material.Metal)
	reel.Shape = Enum.PartType.Cylinder
	reel.CFrame = CFrame.new(0.25, -0.25, length / 2 - 1.8)
	reel.Parent = tool
	weld(handle, reel)

	local tip = Instance.new("Attachment")
	tip.Name = "RodTip"
	tip.Position = Vector3.new(0, 0, -length / 2)
	tip.Parent = handle

	tool.Grip = CFrame.new(0, 0, length / 2 - 0.6) * CFrame.Angles(math.rad(-35), 0, 0)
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

	local handle = makePart("Handle", Vector3.new(0.35, 0.35, 1.2), Color3.fromRGB(70, 50, 35), Enum.Material.Wood)
	handle.CFrame = CFrame.new()
	handle.Parent = tool

	local bladeLength = cfg.Ranged and 4.5 or 3
	local blade = makePart("Blade", Vector3.new(0.15, 0.5, bladeLength), cfg.Color, Enum.Material.Metal)
	blade.CFrame = CFrame.new(0, 0, -0.6 - bladeLength / 2)
	blade.Parent = tool
	weld(handle, blade)

	local guard = makePart("Guard", Vector3.new(0.9, 0.2, 0.2), Color3.fromRGB(200, 170, 80), Enum.Material.Metal)
	guard.CFrame = CFrame.new(0, 0, -0.6)
	guard.Parent = tool
	weld(handle, guard)

	if cfg.Ranged or cfg.Id == "Trident" then
		for _, x in ipairs({ -0.35, 0, 0.35 }) do
			local prong = makePart("Prong", Vector3.new(0.12, 0.12, 0.8), cfg.Color, Enum.Material.Metal)
			prong.CFrame = CFrame.new(x, 0, -0.6 - bladeLength - 0.3)
			prong.Parent = tool
			weld(handle, prong)
		end
	end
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
