--[[
	Mini-jeu de pêche :
	une barre verte oscille de haut en bas, le joueur doit garder l'hameçon à l'intérieur
	(maintenir clic / Espace / doigt = l'hameçon monte, relâcher = il descend).
	Dans la barre la jauge se remplit, dehors elle se vide. Jauge pleine = poisson attrapé.
]]
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Rarities = require(ReplicatedStorage:WaitForChild("Shared").Config.Rarities)
local UIKit = require(script.Parent.UIKit)
local InputMode = require(script.Parent.Parent.Controllers.InputMode)

local Minigame = {}

local C = UIKit.Colors
local screenGui
local touches = 0

function Minigame.Init(gui)
	screenGui = gui
	UserInputService.TouchStarted:Connect(function()
		touches += 1
	end)
	UserInputService.TouchEnded:Connect(function()
		touches = math.max(0, touches - 1)
	end)
end

local function isHolding()
	return UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
		or UserInputService:IsKeyDown(Enum.KeyCode.Space)
		or UserInputService:IsGamepadButtonDown(Enum.UserInputType.Gamepad1, Enum.KeyCode.ButtonA)
		or UserInputService:IsGamepadButtonDown(Enum.UserInputType.Gamepad1, Enum.KeyCode.ButtonR2)
		or touches > 0
end

-- params : BarSize, BarSpeed, Gain, Loss, Start (voir Config/Progression)
-- shouldCancel : fonction -> true pour annuler
-- Renvoie true si le poisson est attrapé
function Minigame.Run(params, rarityId, shouldCancel)
	local rarity = Rarities.Get(rarityId) or Rarities.Get("Common")

	local root = UIKit.new("Frame", {
		Name = "Minigame",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -60, 0.5, 0),
		Size = UDim2.fromOffset(150, 420),
		BackgroundColor3 = C.Bg,
		BackgroundTransparency = 0.1,
		Active = false,
		Parent = screenGui,
	}, { UIKit.Corner(14), UIKit.Stroke(rarity.Color, 3) })

	UIKit.new("TextLabel", {
		Position = UDim2.fromOffset(6, 6),
		Size = UDim2.new(1, -12, 0, 26),
		BackgroundTransparency = 1,
		Text = "❗ " .. rarity.Name,
		TextColor3 = rarity.Color,
		Parent = root,
	}, { UIKit.TextStroke(1.5) })

	-- piste de la barre verte
	local track = UIKit.new("Frame", {
		Position = UDim2.fromOffset(22, 40),
		Size = UDim2.new(0, 60, 1, -90),
		BackgroundColor3 = Color3.fromRGB(20, 60, 110),
		Parent = root,
	}, { UIKit.Corner(10) })

	local bar = UIKit.new("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Size = UDim2.fromScale(1, params.BarSize),
		BackgroundColor3 = C.Green,
		BackgroundTransparency = 0.15,
		Parent = track,
	}, { UIKit.Corner(10), UIKit.Stroke(Color3.fromRGB(180, 255, 180), 2) })

	local hook = UIKit.new("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(44, 44),
		BackgroundTransparency = 1,
		Text = "🪝",
		ZIndex = 3,
		Parent = track,
	})
	hook.Position = UDim2.fromScale(0.5, 0.5)

	-- jauge de progression
	local gauge = UIKit.new("Frame", {
		Position = UDim2.new(0, 98, 0, 40),
		Size = UDim2.new(0, 26, 1, -90),
		BackgroundColor3 = Color3.fromRGB(30, 30, 40),
		Parent = root,
	}, { UIKit.Corner(8) })
	local fill = UIKit.new("Frame", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.fromScale(1, params.Start),
		BackgroundColor3 = C.Gold,
		Parent = gauge,
	}, { UIKit.Corner(8) })

	UIKit.new("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -8),
		Size = UDim2.new(1, -12, 0, 36),
		BackgroundTransparency = 1,
		Font = Enum.Font.Gotham,
		Text = InputMode.Text({ Keyboard = "Maintiens clic / Espace pour monter", Gamepad = "Maintiens A ou R2 pour monter", Touch = "Garde le doigt appuyé pour monter" }),
		TextColor3 = C.Sub,
		Parent = root,
	}, { UIKit.TextSize(14) })

	-- état
	local rng = Random.new()
	local progress = params.Start
	local hookPos, hookVel = 0.3, 0
	local half = params.BarSize / 2
	local barPos = 0.5
	local target = 0.5
	local retarget = 0
	local t = 0
	local result = nil

	local conn
	conn = RunService.RenderStepped:Connect(function(dt)
		dt = math.min(dt, 1 / 20)
		t += dt
		if shouldCancel and shouldCancel() then
			result = false
			return
		end

		-- hameçon (0 = bas, 1 = haut)
		if isHolding() then
			hookVel += 3.2 * dt
		else
			hookVel -= 2.6 * dt
		end
		hookVel = math.clamp(hookVel, -1.3, 1.3)
		hookPos += hookVel * dt
		if hookPos <= 0 then
			hookPos, hookVel = 0, math.max(hookVel, 0) * 0.3
		elseif hookPos >= 1 then
			hookPos, hookVel = 1, math.min(hookVel, 0) * 0.3
		end

		-- barre verte : se déplace vers des cibles aléatoires + oscillation
		retarget -= dt
		if retarget <= 0 then
			target = rng:NextNumber(half, 1 - half)
			retarget = rng:NextNumber(0.6, 1.8) / math.max(params.BarSpeed * 2, 0.5)
		end
		local speed = params.BarSpeed * (0.7 + 0.3 * math.sin(t * 4))
		local diff = target - barPos
		barPos += math.clamp(diff, -speed * dt, speed * dt)
		barPos += math.sin(t * 6) * 0.04 * params.BarSpeed * dt * 6
		barPos = math.clamp(barPos, half, 1 - half)

		local inside = math.abs(hookPos - barPos) <= half
		progress += (inside and params.Gain or -params.Loss) * dt
		progress = math.clamp(progress, 0, 1)

		bar.Position = UDim2.fromScale(0, 1 - barPos)
		bar.BackgroundColor3 = inside and Color3.fromRGB(110, 240, 140) or C.Green
		hook.Position = UDim2.fromScale(0.5, 1 - hookPos)
		fill.Size = UDim2.fromScale(1, progress)
		fill.BackgroundColor3 = progress > 0.66 and C.Green or (progress > 0.33 and C.Gold or C.Red)

		if progress >= 1 then
			result = true
		elseif progress <= 0 then
			result = false
		end
	end)

	while result == nil do
		task.wait()
	end
	conn:Disconnect()
	root:Destroy()
	return result
end

return Minigame
