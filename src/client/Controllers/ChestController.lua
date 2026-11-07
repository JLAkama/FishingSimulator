-- Coffres au trésor côté client : étiquette (nom + état / minuteur), couvercle ouvert
-- pendant la recharge, animation d'ouverture avec pluie de pièces

local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Chests = require(Shared.Config.Chests)
local Format = require(Shared.Util.Format)
local Remotes = require(Shared.Remotes)

local DataController = require(script.Parent.DataController)

local ChestController = {}

local chests = {} -- [chestId] = { Base, Lid parts, Closed CFrames, Gui, Open }

local LID_ANGLE = math.rad(105)

local function lidParts(model)
	local list = {}
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") and (d.Name == "Lid" or d:GetAttribute("FollowLid")) then
			table.insert(list, d)
		end
	end
	return list
end

local function register(base)
	local id = base:GetAttribute("ChestId")
	if not id or (chests[id] and chests[id].Base == base) then
		return
	end
	local model = base.Parent
	local lid = model:FindFirstChild("Lid")
	if not lid then
		return
	end
	local tier = Chests.Tiers[base:GetAttribute("ChestTier")] or Chests.Tiers.Common
	-- charnière : arête arrière-basse du couvercle
	local hinge = lid.CFrame * CFrame.new(0, -lid.Size.Y / 2, lid.Size.Z / 2)
	local parts = lidParts(model)
	local closed = {}
	for i, p in ipairs(parts) do
		closed[i] = hinge:ToObjectSpace(p.CFrame)
	end

	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(200, 50)
	gui.StudsOffset = Vector3.new(0, 5, 0)
	gui.MaxDistance = 90
	gui.AlwaysOnTop = false
	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, 0, 0.55, 0)
	title.BackgroundTransparency = 1
	title.Font = Enum.Font.FredokaOne
	title.TextScaled = true
	title.TextColor3 = tier.Color
	title.TextStrokeTransparency = 0.3
	title.Text = tier.Name
	title.Parent = gui
	local state = Instance.new("TextLabel")
	state.Name = "State"
	state.Position = UDim2.fromScale(0, 0.55)
	state.Size = UDim2.new(1, 0, 0.45, 0)
	state.BackgroundTransparency = 1
	state.Font = Enum.Font.GothamBold
	state.TextScaled = true
	state.TextColor3 = Color3.new(1, 1, 1)
	state.TextStrokeTransparency = 0.3
	state.Parent = gui
	gui.Parent = base

	chests[id] = { Base = base, Model = model, Parts = parts, Hinge = hinge, Closed = closed, Gui = gui, State = state, Open = false }
end

local function setLid(chest, angle)
	local pivot = chest.Hinge * CFrame.Angles(angle, 0, 0)
	for i, p in ipairs(chest.Parts) do
		if p.Parent then
			p.CFrame = pivot * chest.Closed[i]
		end
	end
end

local function animateLid(chest, open)
	if chest.Open == open then
		return
	end
	chest.Open = open
	local value = Instance.new("NumberValue")
	value.Value = open and 0 or LID_ANGLE
	value.Changed:Connect(function(v)
		setLid(chest, v)
	end)
	local tween = TweenService:Create(value, TweenInfo.new(open and 0.5 or 0.8, open and Enum.EasingStyle.Back or Enum.EasingStyle.Quad), { Value = open and LID_ANGLE or 0 })
	tween.Completed:Connect(function()
		value:Destroy()
	end)
	tween:Play()
	-- lumière / étincelles seulement quand le coffre est plein
	for _, d in ipairs(chest.Model:GetDescendants()) do
		if d.Name == "ChestLight" then
			d.Enabled = not open
		elseif d.Name == "ChestSparkle" then
			d.Enabled = not open
		end
	end
end

local function refresh()
	local data = DataController.Data
	if not data then
		return
	end
	local now = DataController.ServerTime()
	for id, chest in pairs(chests) do
		if not chest.Base.Parent then
			chests[id] = nil
		else
			local readyAt = data.Chests and data.Chests[id] or 0
			local waiting = readyAt > now
			chest.State.Text = waiting and ("⏳ " .. Format.Time(readyAt - now)) or "✨ À ouvrir !"
			chest.State.TextColor3 = waiting and Color3.fromRGB(200, 200, 210) or Color3.fromRGB(255, 230, 120)
			local prompt = chest.Base:FindFirstChildOfClass("ProximityPrompt")
			if prompt then
				prompt.Enabled = not waiting
			end
			animateLid(chest, waiting)
		end
	end
end

-- Pluie de pièces + texte "+X gold"
local function celebrate(chest, gold)
	local pos = chest.Base.Position + Vector3.new(0, 2, 0)
	local anchor = Instance.new("Part")
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.Transparency = 1
	anchor.Size = Vector3.new(1, 1, 1)
	anchor.CFrame = CFrame.new(pos)
	anchor.Parent = workspace
	local coins = Instance.new("ParticleEmitter")
	coins.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	coins.Color = ColorSequence.new(Color3.fromRGB(255, 210, 60))
	coins.LightEmission = 0.8
	coins.Size = NumberSequence.new(0.6)
	coins.Lifetime = NumberRange.new(0.8, 1.3)
	coins.Speed = NumberRange.new(12, 20)
	coins.SpreadAngle = Vector2.new(35, 35)
	coins.Acceleration = Vector3.new(0, -40, 0)
	coins.EmissionDirection = Enum.NormalId.Top
	coins.Rate = 0
	coins.Parent = anchor
	coins:Emit(45)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(220, 50)
	gui.AlwaysOnTop = true
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = Color3.fromRGB(255, 215, 70)
	label.TextStrokeTransparency = 0
	label.Text = "+" .. Format.Number(gold) .. " 💰"
	label.Parent = gui
	gui.Parent = anchor
	TweenService:Create(anchor, TweenInfo.new(1.5), { CFrame = CFrame.new(pos + Vector3.new(0, 7, 0)) }):Play()
	TweenService:Create(label, TweenInfo.new(1.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	task.delay(1.6, function()
		anchor:Destroy()
	end)
end

function ChestController.Init()
	local function consider(d)
		if d:IsA("BasePart") and d:GetAttribute("ChestId") then
			task.defer(register, d)
		end
	end
	for _, d in ipairs(workspace:GetDescendants()) do
		consider(d)
	end
	workspace.DescendantAdded:Connect(consider)

	Remotes.Get("ChestOpened").OnClientEvent:Connect(function(id, gold)
		local chest = chests[id]
		if chest then
			animateLid(chest, true)
			celebrate(chest, gold)
		end
	end)

	task.spawn(function()
		while true do
			refresh()
			task.wait(0.5)
		end
	end)
end

return ChestController
