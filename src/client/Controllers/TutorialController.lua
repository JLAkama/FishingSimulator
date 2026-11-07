--[[
	Petit tutoriel guidé pour les nouveaux joueurs.
	Chaque étape affiche un texte, peut pointer un lieu (faisceau + repère 📍) et
	passe toute seule quand l'action est faite (canne équipée, lancer, poisson attrapé, vente...).
	Lancé automatiquement à la première partie ; rejouable avec la tuile « AIDE ».
]]
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage:WaitForChild("Shared").Remotes)

local UIKit = require(script.Parent.Parent.UI.UIKit)
local DataController = require(script.Parent.DataController)
local FishingController = require(script.Parent.FishingController)
local InputMode = require(script.Parent.InputMode)
local GuiService = game:GetService("GuiService")

local TutorialController = {}

local player = Players.LocalPlayer
local C = UIKit.Colors

local ui = {}
local running = false
local index = 0
local baseline = {}
local waypoint = {}
local targetCache = {}

---------------------------------------------------------------- repères dans le monde
-- index des boutiques et pontons, tenu à jour au fil du streaming (pas de recherche à chaque image)
local docks = {}
local function track(d)
	if not d:IsA("BasePart") then
		return
	end
	local shopId = d:GetAttribute("ShopId")
	if shopId then
		targetCache[shopId] = d
	end
	if d:GetAttribute("BoatSpawn") then
		docks[d] = true
	end
end

local function findShop(shopId)
	local part = targetCache[shopId]
	return part and part.Parent and part.Position or nil
end

local function nearestDock()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return nil
	end
	local best, bestDist
	for part in pairs(docks) do
		if part.Parent then
			local dist = (part.Position - root.Position).Magnitude
			if not bestDist or dist < bestDist then
				best, bestDist = part.Position, dist
			end
		else
			docks[part] = nil
		end
	end
	return best
end

local function equippedRod()
	local character = player.Character
	local tool = character and character:FindFirstChildOfClass("Tool")
	return tool ~= nil and tool:GetAttribute("ToolType") == "Rod"
end

---------------------------------------------------------------- étapes
local STEPS = {
	{
		Title = "Bienvenue, pêcheur ! 🎣",
		Text = "Pêche des poissons, vends-les, achète du meilleur matériel et explore les îles. Ce petit tuto te montre les bases.",
		Manual = "C'est parti !",
	},
	{
		Title = "Équipe ta canne",
		Text = {
			Keyboard = "Appuie sur 1 (ou clique sur la canne dans ta barre d'outils, en bas) pour la prendre en main.",
			Gamepad = "Appuie sur L1 ou R1 pour prendre ta canne en main.",
			Touch = "Touche la canne dans ta barre d'outils, en bas, pour la prendre en main.",
		},
		Done = equippedRod,
	},
	{
		Title = "Lance ta ligne",
		Text = {
			Keyboard = "Approche-toi de l'eau (suis la flèche jusqu'à un ponton) puis clique sur l'eau pour lancer.",
			Gamepad = "Approche-toi de l'eau (suis la flèche jusqu'à un ponton), tourne la caméra vers l'eau et appuie sur R2 pour lancer.",
			Touch = "Approche-toi de l'eau (suis la flèche jusqu'à un ponton), tourne-toi vers l'eau et touche l'écran pour lancer.",
		},
		Target = nearestDock,
		Done = function()
			return FishingController.IsBusy()
		end,
	},
	{
		Title = "Ferre le poisson !",
		Text = {
			Keyboard = "Quand le ❗ apparaît, MAINTIENS le clic (ou Espace) pour faire monter l'hameçon 🪝. Garde-le dans la barre verte jusqu'à remplir la jauge. Relance si le poisson s'échappe !",
			Gamepad = "Quand le ❗ apparaît, MAINTIENS A (ou R2) pour faire monter l'hameçon 🪝. Garde-le dans la barre verte jusqu'à remplir la jauge. Relance si le poisson s'échappe !",
			Touch = "Quand le ❗ apparaît, GARDE le doigt appuyé pour faire monter l'hameçon 🪝. Garde-le dans la barre verte jusqu'à remplir la jauge. Relance si le poisson s'échappe !",
		},
		Done = function(data)
			return data.Stats.Caught > baseline.Caught
		end,
	},
	{
		Title = "Vends ta prise 💰",
		Text = {
			Keyboard = "Suis la flèche jusqu'au Vendeur de Poissons, parle-lui (E) et clique sur « Tout vendre ».",
			Gamepad = "Suis la flèche jusqu'au Vendeur de Poissons, parle-lui (X) et choisis « Tout vendre » avec A.",
			Touch = "Suis la flèche jusqu'au Vendeur de Poissons, parle-lui et touche « Tout vendre ».",
		},
		Target = function()
			return findShop("Sell")
		end,
		Done = function(data)
			return data.Gold > baseline.Gold
		end,
	},
	{
		Title = "Améliore ton matériel",
		Text = "Avec ton or, achète une meilleure canne 🎣 ou des appâts 🪱 dans les boutiques de la place. Une canne plus puissante rend le mini-jeu plus facile et une meilleure chance donne des poissons plus rares !",
		Target = function()
			return findShop("Rods")
		end,
		Manual = "Suivant",
	},
	{
		Title = "Explore le monde 🗺️",
		Text = "Monte de niveau pour débloquer les îles. Voyage avec le Capitaine du Port ou avec ton bateau 🚤 (touche B quand tu nages, Y à la manette), combats les boss ⚔️ et ouvre les coffres au trésor ✨. Bonne pêche !",
		Manual = "Terminer",
	},
}

---------------------------------------------------------------- interface
local function buildUi(screenGui)
	ui.Frame = UIKit.new("Frame", {
		Name = "Tutorial",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 62),
		Size = UDim2.fromOffset(500, 170),
		BackgroundColor3 = C.Bg,
		BackgroundTransparency = 0.08,
		Visible = false,
		Parent = screenGui,
	}, { UIKit.Corner(14), UIKit.Stroke(Color3.fromRGB(255, 200, 60), 3) })
	ui.Step = UIKit.new("TextLabel", {
		Position = UDim2.fromOffset(16, 8),
		Size = UDim2.new(0, 120, 0, 18),
		BackgroundTransparency = 1,
		TextXAlignment = Enum.TextXAlignment.Left,
		Font = Enum.Font.GothamBold,
		TextColor3 = C.Sub,
		Text = "",
		Parent = ui.Frame,
	}, { UIKit.TextSize(14) })
	ui.Title = UIKit.new("TextLabel", {
		Position = UDim2.fromOffset(16, 26),
		Size = UDim2.new(1, -32, 0, 30),
		BackgroundTransparency = 1,
		TextXAlignment = Enum.TextXAlignment.Left,
		Font = Enum.Font.FredokaOne,
		TextColor3 = C.Gold,
		Text = "",
		Parent = ui.Frame,
	}, { UIKit.TextStroke(1.5), UIKit.TextSize(26) })
	ui.Text = UIKit.new("TextLabel", {
		Position = UDim2.fromOffset(16, 60),
		Size = UDim2.new(1, -32, 0, 62),
		BackgroundTransparency = 1,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextWrapped = true,
		Font = Enum.Font.Gotham,
		TextScaled = false,
		TextSize = 17,
		Text = "",
		Parent = ui.Frame,
	})
	ui.Next = UIKit.Button({
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -12, 1, -10),
		Size = UDim2.fromOffset(150, 36),
		Text = "Suivant",
		BackgroundColor3 = C.Green,
		Parent = ui.Frame,
	}, function()
		TutorialController.Next()
	end)
	ui.Skip = UIKit.Button({
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 12, 1, -10),
		Size = UDim2.fromOffset(130, 30),
		Text = "Passer le tuto",
		BackgroundColor3 = C.Gray,
		MaxText = 15,
		Parent = ui.Frame,
	}, function()
		TutorialController.Finish()
	end)
	ui.Hint = UIKit.new("TextLabel", {
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -14, 1, -14),
		Size = UDim2.fromOffset(220, 22),
		BackgroundTransparency = 1,
		TextXAlignment = Enum.TextXAlignment.Right,
		Font = Enum.Font.GothamBold,
		TextColor3 = C.Sub,
		Text = "⏳ à toi de jouer…",
		Parent = ui.Frame,
	}, { UIKit.TextSize(15) })
end

---------------------------------------------------------------- repère (faisceau + 📍)
local function clearWaypoint()
	for _, inst in pairs(waypoint) do
		if typeof(inst) == "Instance" then
			inst:Destroy()
		end
	end
	waypoint = {}
end

local function updateWaypoint(target)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not target or not root then
		clearWaypoint()
		return
	end
	local dist = (target - root.Position).Magnitude
	if not waypoint.Part then
		local part = Instance.new("Part")
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.Transparency = 1
		part.Size = Vector3.new(1, 1, 1)
		part.Parent = workspace
		local a1 = Instance.new("Attachment")
		a1.Parent = part
		local gui = Instance.new("BillboardGui")
		gui.Size = UDim2.fromOffset(120, 70)
		gui.StudsOffset = Vector3.new(0, 6, 0)
		gui.AlwaysOnTop = true
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.FredokaOne
		label.TextScaled = true
		label.TextColor3 = Color3.fromRGB(255, 220, 80)
		label.TextStrokeTransparency = 0
		label.Parent = gui
		gui.Parent = part
		waypoint.Part, waypoint.A1, waypoint.Label = part, a1, label
	end
	if not waypoint.A0 or waypoint.A0.Parent ~= root then
		if waypoint.A0 then
			waypoint.A0:Destroy()
		end
		local a0 = Instance.new("Attachment")
		a0.Position = Vector3.new(0, -2, 0)
		a0.Parent = root
		waypoint.A0 = a0
		if waypoint.Beam then
			waypoint.Beam:Destroy()
		end
		local beam = Instance.new("Beam")
		beam.Attachment0 = a0
		beam.Attachment1 = waypoint.A1
		beam.Color = ColorSequence.new(Color3.fromRGB(255, 220, 80))
		beam.LightEmission = 1
		beam.Transparency = NumberSequence.new(0.35)
		beam.Width0 = 0.6
		beam.Width1 = 0.6
		beam.FaceCamera = true
		beam.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		beam.TextureMode = Enum.TextureMode.Static
		beam.TextureLength = 3
		beam.TextureSpeed = 2
		beam.Parent = waypoint.Part
		waypoint.Beam = beam
	end
	waypoint.Part.CFrame = CFrame.new(target)
	waypoint.Label.Text = "📍\n" .. math.floor(dist) .. " m"
	waypoint.Beam.Enabled = dist > 12
end

---------------------------------------------------------------- déroulement
-- Commandes manette du tuto : A = Suivant (étapes à bouton), Y = passer le tuto
local ContextActionService = game:GetService("ContextActionService")
local function updateBindings()
	ContextActionService:UnbindAction("TutoNext")
	ContextActionService:UnbindAction("TutoSkip")
	if not running then
		return
	end
	local step = STEPS[index]
	if step and step.Manual then
		ContextActionService:BindActionAtPriority("TutoNext", function(_, state)
			if state == Enum.UserInputState.Begin then
				TutorialController.Next()
			end
			return Enum.ContextActionResult.Sink
		end, false, 3000, Enum.KeyCode.ButtonA)
	end
	if index < #STEPS then
		ContextActionService:BindActionAtPriority("TutoSkip", function(_, state)
			if state == Enum.UserInputState.Begin then
				TutorialController.Finish()
			end
			return Enum.ContextActionResult.Sink
		end, false, 3000, Enum.KeyCode.ButtonY)
	end
	-- libellés avec la touche manette
	local gp = InputMode.IsGamepad()
	ui.Next.Text = (step and step.Manual or "Suivant") .. (gp and "  (A)" or "")
	ui.Skip.Text = gp and "Passer (Y)" or "Passer le tuto"
end

local function showStep()
	local step = STEPS[index]
	local data = DataController.Data
	baseline = {
		Caught = data and data.Stats.Caught or 0,
		Gold = data and data.Gold or 0,
	}
	ui.Step.Text = "TUTO • ÉTAPE " .. index .. "/" .. #STEPS
	ui.Title.Text = step.Title
	ui.Text.Text = type(step.Text) == "table" and InputMode.Text(step.Text) or step.Text
	ui.Next.Visible = step.Manual ~= nil
	ui.Next.Text = step.Manual or "Suivant"
	ui.Hint.Visible = step.Manual == nil
	ui.Skip.Visible = index < #STEPS
	ui.Frame.Visible = true
	-- manette : A et Y sont liés directement (pas besoin de sélectionner les boutons)
	if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(ui.Frame) then
		GuiService.SelectedObject = nil
	end
	updateBindings()
	-- petite apparition
	local scale = ui.Frame:FindFirstChildOfClass("UIScale") or Instance.new("UIScale", ui.Frame)
	scale.Scale = 0.85
	TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
end

function TutorialController.Start()
	running = true
	index = 1
	showStep()
end

function TutorialController.Next()
	if not running then
		return
	end
	if index >= #STEPS then
		TutorialController.Finish()
		return
	end
	index += 1
	clearWaypoint()
	showStep()
end

function TutorialController.Finish()
	running = false
	updateBindings()
	ui.Frame.Visible = false
	if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(ui.Frame) then
		GuiService.SelectedObject = nil
	end
	clearWaypoint()
	task.spawn(function()
		pcall(function()
			Remotes.Get("CompleteTutorial"):InvokeServer()
		end)
	end)
end

function TutorialController.IsRunning()
	return running
end

function TutorialController.Init(screenGui)
	buildUi(screenGui)
	InputMode.Changed:Connect(function()
		if running then
			updateBindings()
		end
	end)
	task.spawn(function()
		for _, d in ipairs(workspace:GetDescendants()) do
			track(d)
		end
	end)
	workspace.DescendantAdded:Connect(track)

	-- vérification des étapes automatiques + mise à jour du repère
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		if not running then
			return
		end
		acc += dt
		if acc < 0.15 then
			return
		end
		acc = 0
		local step = STEPS[index]
		local data = DataController.Data
		if step.Target then
			updateWaypoint(step.Target())
		else
			clearWaypoint()
		end
		if step.Done and data then
			local ok, done = pcall(step.Done, data)
			if ok and done then
				TutorialController.Next()
			end
		end
	end)

	-- première partie : on lance le tuto automatiquement
	task.spawn(function()
		while not DataController.Data or not ReplicatedStorage:GetAttribute("MapReady") or not player.Character do
			task.wait(0.5)
		end
		task.wait(2)
		local data = DataController.Data
		if not data.TutorialDone and data.Level <= 3 then
			TutorialController.Start()
		end
	end)
end

return TutorialController
