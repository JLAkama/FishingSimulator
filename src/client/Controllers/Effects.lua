-- Effets visuels côté client : bouchon + fil, prise du poisson, attaques de boss, dégâts
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Settings = require(Shared.Config.Settings)
local Fish = require(Shared.Config.Fish)
local Rarities = require(Shared.Config.Rarities)
local Format = require(Shared.Util.Format)
local Factory = require(Shared.Util.FishModelFactory)
local FishAnimator = require(Shared.Util.FishAnimator)
local BossPath = require(Shared.Util.BossPath)
local SoundPlayer = require(script.Parent.SoundPlayer)

local Effects = {}

local player = Players.LocalPlayer
local effectsFolder

local function getFolder()
	if not effectsFolder or not effectsFolder.Parent then
		effectsFolder = Instance.new("Folder")
		effectsFolder.Name = "ClientEffects"
		effectsFolder.Parent = workspace
	end
	return effectsFolder
end

local function newPart(props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in pairs(props) do
		p[k] = v
	end
	p.Parent = props.Parent or getFolder()
	return p
end

local function splash(position, size, color)
	local ring = newPart({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.2, 1, 1),
		CFrame = CFrame.new(position) * CFrame.Angles(0, 0, math.rad(90)),
		Color = color or Color3.fromRGB(220, 240, 255),
		Material = Enum.Material.Neon,
		Transparency = 0.3,
	})
	TweenService:Create(ring, TweenInfo.new(0.6), { Size = Vector3.new(0.2, size, size), Transparency = 1 }):Play()
	Debris:AddItem(ring, 0.7)
end

---------------------------------------------------------------- pêche
-- Lance le bouchon depuis le bout de la canne jusqu'à target. Renvoie { Bobber, Cleanup }
function Effects.CastBobber(tool, target)
	local handle = tool:FindFirstChild("Handle")
	local tip = handle and handle:FindFirstChild("RodTip")
	local startPos = tip and tip.WorldPosition or target

	local bobber = newPart({
		Name = "Bobber",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(0.8, 0.8, 0.8),
		Color = Color3.fromRGB(230, 40, 40),
		Material = Enum.Material.SmoothPlastic,
		CFrame = CFrame.new(startPos),
	})
	local attach = Instance.new("Attachment")
	attach.Parent = bobber

	local beam
	if tip then
		beam = Instance.new("Beam")
		beam.Attachment0 = tip
		beam.Attachment1 = attach
		beam.Width0 = 0.05
		beam.Width1 = 0.05
		beam.Color = ColorSequence.new(Color3.fromRGB(240, 240, 240))
		beam.FaceCamera = true
		beam.Segments = 12
		beam.CurveSize0 = -2
		beam.Parent = bobber
	end

	local water = Vector3.new(target.X, Settings.SeaLevel + 0.2, target.Z)
	local state = { Alive = true, BobAmp = 0.15, Bobber = bobber }

	task.spawn(function()
		local duration = 0.55
		local t = 0
		while t < duration and state.Alive do
			t += RunService.RenderStepped:Wait()
			local a = math.min(t / duration, 1)
			local pos = startPos:Lerp(water, a) + Vector3.new(0, math.sin(a * math.pi) * 8, 0)
			bobber.CFrame = CFrame.new(pos)
		end
		if not state.Alive then
			return
		end
		splash(water, 4)
		SoundPlayer.Play("Cast", { position = water })
		local clock = 0
		while state.Alive do
			clock += RunService.RenderStepped:Wait()
			bobber.CFrame = CFrame.new(water + Vector3.new(0, math.sin(clock * 3) * state.BobAmp, 0))
		end
	end)

	function state.Bite(color)
		state.BobAmp = 0.5
		splash(water, 6, color)
		local gui = Instance.new("BillboardGui")
		gui.Size = UDim2.fromOffset(60, 60)
		gui.StudsOffset = Vector3.new(0, 3, 0)
		gui.AlwaysOnTop = true
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.Text = "!"
		label.Font = Enum.Font.FredokaOne
		label.TextScaled = true
		label.TextColor3 = color or Color3.new(1, 1, 0)
		label.TextStrokeTransparency = 0
		label.Parent = gui
		gui.Parent = bobber
	end

	function state.Cleanup()
		state.Alive = false
		bobber:Destroy()
	end

	return state
end

-- Le poisson sort de l'eau et vole vers le joueur
function Effects.ShowCatch(fromPos, fishId, weight)
	local fish = Fish.Get(fishId)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not fish or not root then
		return
	end
	local scale = math.clamp(0.6 + weight / (fish.MaxWeight * 1.5), 0.6, 1.6)
	local model = Factory.GetFishModel(fish, scale)
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			d.CanQuery = false
		end
	end
	local startPos = Vector3.new(fromPos.X, Settings.SeaLevel, fromPos.Z)
	model:PivotTo(CFrame.new(startPos))
	model.Parent = getFolder()
	splash(startPos, 8, Rarities.Get(fish.Rarity).Color)
	-- le poisson se débat : nage très rapide + morsure en sortant de l'eau
	local anim = FishAnimator.new(model, { speed = 3.2, amp = 1.4 })
	anim:Attack(0.5)

	task.spawn(function()
		local duration = 0.9
		local t = 0
		local prev = startPos
		while t < duration and model.Parent do
			local dt = RunService.RenderStepped:Wait()
			t += dt
			local a = math.min(t / duration, 1)
			local targetPos = root.Position + Vector3.new(0, 5, 0) + root.CFrame.LookVector * 3
			local pos = startPos:Lerp(targetPos, a) + Vector3.new(0, math.sin(a * math.pi) * 10, 0)
			local look = (pos - prev).Magnitude > 0.01 and CFrame.lookAt(pos, pos + (pos - prev)) or CFrame.new(pos)
			anim:Step(dt, look * CFrame.Angles(0, 0, math.sin(a * 20) * 0.4))
			prev = pos
		end
		local hold = 1.4
		t = 0
		local nextBite = 0.4
		while t < hold and root.Parent and model.Parent do
			local dt = RunService.RenderStepped:Wait()
			t += dt
			if t > nextBite then
				anim:Attack(0.45)
				nextBite += 0.6
			end
			local pos = root.Position + Vector3.new(0, 5 + math.sin(t * 6) * 0.2, 0) + root.CFrame.LookVector * 3
			anim:Step(dt, CFrame.new(pos) * root.CFrame.Rotation * CFrame.Angles(0, math.pi / 2, math.sin(t * 9) * 0.35))
		end
		model:Destroy()
	end)
end

-- Carte "Tu as pêché ..." au centre de l'écran
function Effects.CatchCard(screenGui, result)
	local fish = Fish.Get(result.FishId)
	if not fish then
		return
	end
	local rarity = Rarities.Get(fish.Rarity)
	local card = Instance.new("Frame")
	card.AnchorPoint = Vector2.new(0.5, 1)
	card.Position = UDim2.new(0.5, 0, 1, -110)
	card.Size = UDim2.fromOffset(380, 96)
	card.BackgroundColor3 = Color3.fromRGB(18, 26, 42)
	card.BackgroundTransparency = 0.1
	Instance.new("UICorner", card).CornerRadius = UDim.new(0, 12)
	local stroke = Instance.new("UIStroke")
	stroke.Color = rarity.Color
	stroke.Thickness = 3
	stroke.Parent = card

	local function line(text, y, h, color, font)
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Position = UDim2.fromOffset(10, y)
		l.Size = UDim2.new(1, -20, 0, h)
		l.Font = font or Enum.Font.GothamBold
		l.TextScaled = true
		l.TextColor3 = color
		l.TextStrokeTransparency = 0.4
		l.Text = text
		l.Parent = card
	end
	line((result.IsNew and "✨ NOUVEAU ! " or "") .. fish.Name, 6, 34, rarity.Color, Enum.Font.FredokaOne)
	line(rarity.Name .. "  •  " .. Format.Weight(result.Weight), 42, 22, Color3.new(1, 1, 1))
	line("+" .. Format.Number(result.Xp) .. " XP   •   valeur 💰 " .. Format.Number(Fish.ValueOf(fish.Id, result.Weight)), 66, 22, Color3.fromRGB(160, 230, 160))
	card.Parent = screenGui

	card.Size = UDim2.fromOffset(300, 76)
	TweenService:Create(card, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(380, 96) }):Play()
	task.delay(2.6, function()
		card:Destroy()
	end)
end

---------------------------------------------------------------- boss
function Effects.BossSlam(center, radius, delayTime, color)
	local warn = newPart({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.3, radius * 2, radius * 2),
		CFrame = CFrame.new(center + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(255, 40, 40),
		Material = Enum.Material.Neon,
		Transparency = 0.7,
	})
	local inner = newPart({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.35, 0.5, 0.5),
		CFrame = warn.CFrame,
		Color = Color3.fromRGB(255, 80, 60),
		Material = Enum.Material.Neon,
		Transparency = 0.4,
	})
	TweenService:Create(inner, TweenInfo.new(delayTime, Enum.EasingStyle.Linear), { Size = Vector3.new(0.35, radius * 2, radius * 2) }):Play()
	task.delay(delayTime, function()
		warn:Destroy()
		inner:Destroy()
		splash(center + Vector3.new(0, 0.5, 0), radius * 2.6, color)
		local blast = newPart({
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(2, 2, 2),
			CFrame = CFrame.new(center),
			Color = color or Color3.fromRGB(255, 120, 60),
			Material = Enum.Material.Neon,
			Transparency = 0.3,
		})
		TweenService:Create(blast, TweenInfo.new(0.4), { Size = Vector3.new(radius * 2, radius * 2, radius * 2), Transparency = 1 }):Play()
		Debris:AddItem(blast, 0.5)
	end)
end

function Effects.DamageNumber(model, amount)
	if not model or not model.Parent then
		return
	end
	local pos = BossPath.CFrameAt(model).Position + Vector3.new(math.random(-4, 4), 10, math.random(-4, 4))
	local anchor = newPart({ Size = Vector3.new(0.1, 0.1, 0.1), Transparency = 1, CFrame = CFrame.new(pos) })
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(120, 40)
	gui.AlwaysOnTop = true
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = Color3.fromRGB(255, 230, 80)
	label.TextStrokeTransparency = 0
	label.Text = "-" .. Format.Number(amount)
	label.Parent = gui
	gui.Parent = anchor
	TweenService:Create(anchor, TweenInfo.new(0.8), { CFrame = CFrame.new(pos + Vector3.new(0, 5, 0)) }):Play()
	TweenService:Create(label, TweenInfo.new(0.8), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	Debris:AddItem(anchor, 0.9)
end

-- Projectile visuel pour les armes à distance
function Effects.Projectile(fromPos, toPos, color)
	local dist = (toPos - fromPos).Magnitude
	local p = newPart({
		Size = Vector3.new(0.3, 0.3, 3),
		CFrame = CFrame.lookAt(fromPos, toPos),
		Color = color or Color3.new(1, 1, 1),
		Material = Enum.Material.Neon,
	})
	local tween = TweenService:Create(p, TweenInfo.new(math.clamp(dist / 120, 0.08, 0.4)), { CFrame = CFrame.lookAt(toPos, toPos + (toPos - fromPos)) })
	tween:Play()
	Debris:AddItem(p, 0.45)
end

Effects.Splash = splash

return Effects
