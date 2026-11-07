--[[
	Course avec endurance.
	  PC : maintenir Shift • Mobile : bouton "Courir" (appui = on/off) • Manette : L3 (appui = on/off)
	La vitesse est gérée côté client (le client contrôle son propre personnage).
	Pas de course pendant la pêche, assis (bateau) ou à l'arrêt.
]]
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ContextActionService = game:GetService("ContextActionService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Settings = require(ReplicatedStorage:WaitForChild("Shared").Config.Settings)
local UIKit = require(script.Parent.Parent.UI.UIKit)
local FishingController = require(script.Parent.FishingController)

local SprintController = {}

local CFG = Settings.Sprint
local player = Players.LocalPlayer

local wantRun = false -- intention du joueur (touche maintenue / bouton activé)
local running = false
local stamina = CFG.MaxStamina
local lastRun = 0
local exhausted = false
local ui = {}
local fovTween
local dust

local function setFov(target)
	local cam = workspace.CurrentCamera
	if not cam or math.abs(cam.FieldOfView - target) < 0.5 then
		return
	end
	if fovTween then
		fovTween:Cancel()
	end
	fovTween = TweenService:Create(cam, TweenInfo.new(0.35, Enum.EasingStyle.Quad), { FieldOfView = target })
	fovTween:Play()
end

local function buildUi(screenGui)
	ui.Frame = UIKit.new("Frame", {
		Name = "Stamina",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -96),
		Size = UDim2.fromOffset(240, 14),
		BackgroundColor3 = Color3.fromRGB(15, 20, 30),
		BackgroundTransparency = 0.25,
		Visible = false,
		Parent = screenGui,
	}, { UIKit.Corner(7), UIKit.Stroke(Color3.new(0, 0, 0), 1.5) })
	ui.Fill = UIKit.new("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(255, 210, 60),
		Parent = ui.Frame,
	}, { UIKit.Corner(7) })
	UIKit.new("TextLabel", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(0, -6, 0.5, 0),
		Size = UDim2.fromOffset(24, 24),
		BackgroundTransparency = 1,
		Text = "⚡",
		Parent = ui.Frame,
	})
end

local function attachDust(character)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	if not root then
		return
	end
	local att = Instance.new("Attachment")
	att.Name = "SprintDust"
	att.Position = Vector3.new(0, -2.8, 0.5)
	att.Parent = root
	dust = Instance.new("ParticleEmitter")
	dust.Texture = "rbxasset://textures/particles/smoke_main.dds"
	dust.Color = ColorSequence.new(Color3.fromRGB(220, 205, 170))
	dust.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 2) })
	dust.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 1) })
	dust.Lifetime = NumberRange.new(0.4, 0.7)
	dust.Speed = NumberRange.new(1, 3)
	dust.SpreadAngle = Vector2.new(40, 40)
	dust.Rate = 0
	dust.Parent = att
end

local function step(dt)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return
	end

	-- pendant la pêche, c'est FishingController qui bloque les déplacements
	if FishingController.IsBusy() then
		running = false
		setFov(CFG.Fov)
		if dust then
			dust.Rate = 0
		end
		return
	end

	local moving = humanoid.MoveDirection.Magnitude > 0.1
	local canRun = not humanoid.Sit and humanoid:GetState() ~= Enum.HumanoidStateType.Swimming
	if exhausted and stamina >= CFG.MinToStart then
		exhausted = false
	end
	running = wantRun and moving and canRun and not exhausted and stamina > 0

	if running then
		stamina = math.max(0, stamina - CFG.Drain * dt)
		lastRun = os.clock()
		if stamina <= 0 then
			exhausted = true
		end
	elseif os.clock() - lastRun > CFG.RegenDelay then
		stamina = math.min(CFG.MaxStamina, stamina + CFG.Regen * dt)
	end

	-- accélération progressive
	local target = running and CFG.RunSpeed or CFG.WalkSpeed
	humanoid.WalkSpeed += (target - humanoid.WalkSpeed) * math.min(1, dt * 8)
	setFov(running and CFG.RunFov or CFG.Fov)
	if dust then
		local grounded = humanoid.FloorMaterial ~= Enum.Material.Air and humanoid.FloorMaterial ~= Enum.Material.Water
		dust.Rate = (running and grounded) and 25 or 0
	end

	-- barre d'endurance (visible seulement si elle n'est pas pleine)
	if ui.Frame then
		local ratio = stamina / CFG.MaxStamina
		ui.Frame.Visible = ratio < 0.999 or running
		ui.Fill.Size = UDim2.fromScale(ratio, 1)
		ui.Fill.BackgroundColor3 = exhausted and Color3.fromRGB(220, 70, 70) or (ratio < 0.3 and Color3.fromRGB(255, 140, 50) or Color3.fromRGB(255, 210, 60))
	end
	if ui.Button then
		ui.Button.BackgroundColor3 = wantRun and Color3.fromRGB(255, 200, 60) or Color3.fromRGB(60, 160, 255)
	end
end

function SprintController.IsRunning()
	return running
end

function SprintController.Init(screenGui)
	buildUi(screenGui)

	-- Shift maintenu (PC)
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		if input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.RightShift then
			wantRun = true
		elseif input.KeyCode == Enum.KeyCode.ButtonL3 then
			wantRun = not wantRun
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.RightShift then
			wantRun = false
		end
	end)

	-- bouton tactile (mobile) : appui = courir / marcher
	ContextActionService:BindAction("Sprint", function(_, state)
		if state == Enum.UserInputState.Begin then
			wantRun = not wantRun
		end
		return Enum.ContextActionResult.Sink
	end, true)
	ContextActionService:SetTitle("Sprint", "Courir")
	ContextActionService:SetPosition("Sprint", UDim2.new(1, -170, 1, -150))
	ui.Button = ContextActionService:GetButton("Sprint")

	local function onCharacter(character)
		stamina = CFG.MaxStamina
		exhausted = false
		attachDust(character)
	end
	player.CharacterAdded:Connect(onCharacter)
	if player.Character then
		task.spawn(onCharacter, player.Character)
	end

	RunService.RenderStepped:Connect(step)
end

return SprintController
