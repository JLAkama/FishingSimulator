--[[
	Interface permanente, style des planches "Icônes d'interface" et "Stats & monnaies" :
	  - en haut à gauche : badge de NIVEAU + barre d'XP, pilule d'OR avec bouton « + », rebirths
	  - à gauche : tuiles carrées (bordure colorée, fond bleu dégradé, icône, libellé)
	  - en haut au centre : zone actuelle ; à droite : boosts actifs
	Les icônes viennent de Config/UIIcons (IDs d'images Roblox) ; sinon un emoji les remplace.
]]
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Zones = require(Shared.Config.Zones)
local Icons = require(Shared.Config.UIIcons)
local Format = require(Shared.Util.Format)

local UIKit = require(script.Parent.UIKit)
local DataController = require(script.Parent.Parent.Controllers.DataController)

local HUD = {}
HUD.Tiles = {} -- boutons du menu (pour la navigation à la manette)

local player = Players.LocalPlayer
local C = UIKit.Colors
local refs = {}

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

local function gradient(parent, top, bottom, rotation)
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(top, bottom)
	g.Rotation = rotation or 90
	g.Parent = parent
	return g
end

-- Icône : image Roblox si l'ID est renseigné, sinon emoji
local function icon(parent, iconId, emoji, size, round)
	if iconId and iconId ~= "" then
		local img = UIKit.new("ImageLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = size or UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Image = iconId,
			ScaleType = Enum.ScaleType.Fit,
			ZIndex = 3,
			Parent = parent,
		})
		if round then
			UIKit.new("UICorner", { CornerRadius = round, Parent = img })
		end
		return img
	end
	return UIKit.new("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = size or UDim2.fromScale(0.8, 0.8),
		BackgroundTransparency = 1,
		Text = emoji,
		ZIndex = 3,
		Parent = parent,
	})
end

---------------------------------------------------------------- stats
-- Badge rond (style "XP" / pièce d'or) dessiné en UI
local function badge(parent, pos, size, colors, iconId, emoji)
	local b = UIKit.new("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = pos,
		Size = UDim2.fromOffset(size, size),
		BackgroundColor3 = Color3.new(1, 1, 1),
		ZIndex = 2,
		Parent = parent,
	}, { UIKit.Corner(size) })
	gradient(b, colors[1], colors[2])
	UIKit.new("UIStroke", { Color = colors[3], Thickness = 3, Parent = b })
	if iconId and iconId ~= "" then
		b.BackgroundTransparency = 1
		b:FindFirstChildOfClass("UIStroke"):Destroy()
		icon(b, iconId, emoji, UDim2.fromScale(1.15, 1.15))
	else
		local t = icon(b, nil, emoji, UDim2.fromScale(0.75, 0.75))
		t.Font = Enum.Font.FredokaOne
		t.TextColor3 = rgb(255, 215, 70)
		UIKit.new("UIStroke", { Color = rgb(90, 50, 10), Thickness = 2, Parent = t })
	end
	return b
end

-- Pilule (barre arrondie) avec dégradé
local function pill(parent, order, width, height, colors)
	local holder = UIKit.new("Frame", {
		Size = UDim2.fromOffset(width, height + 14),
		BackgroundTransparency = 1,
		LayoutOrder = order,
		Parent = parent,
	})
	local bar = UIKit.new("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, height * 0.75, 0.5, 0),
		Size = UDim2.new(1, -height * 0.75, 0, height),
		BackgroundColor3 = Color3.new(1, 1, 1),
		Parent = holder,
	}, { UIKit.Corner(height) })
	gradient(bar, colors[1], colors[2])
	UIKit.new("UIStroke", { Color = colors[3], Thickness = 3, Parent = bar })
	return holder, bar
end

local function buildStats(screenGui, openPanel)
	local stats = UIKit.new("Frame", {
		Name = "Stats",
		Position = UDim2.fromOffset(12, 10),
		Size = UDim2.fromOffset(300, 190),
		BackgroundTransparency = 1,
		Parent = screenGui,
	}, { UIKit.List(2) })

	-- NIVEAU + XP
	local xpHolder, xpBar = pill(stats, 1, 290, 34, { rgb(40, 50, 110), rgb(25, 30, 75), rgb(15, 20, 45) })
	refs.XpFill = UIKit.new("Frame", {
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = Color3.new(1, 1, 1),
		Parent = xpBar,
	}, { UIKit.Corner(34) })
	gradient(refs.XpFill, rgb(120, 200, 255), rgb(150, 90, 255), 0)
	refs.XpText = UIKit.new("TextLabel", {
		Position = UDim2.fromOffset(34, 0),
		Size = UDim2.new(1, -44, 1, 0),
		BackgroundTransparency = 1,
		Font = Enum.Font.FredokaOne,
		Text = "",
		ZIndex = 2,
		Parent = xpBar,
	}, { UIKit.TextStroke(2), UIKit.TextSize(22) })
	local lvl = badge(xpHolder, UDim2.new(0, -2, 0.5, 0), 50, { rgb(255, 225, 90), rgb(225, 140, 20), rgb(120, 60, 10) }, nil, "")
	refs.LevelSmall = UIKit.new("TextLabel", {
		Position = UDim2.fromScale(0, 0.1),
		Size = UDim2.fromScale(1, 0.3),
		BackgroundTransparency = 1,
		Font = Enum.Font.FredokaOne,
		Text = "LVL",
		TextColor3 = rgb(255, 250, 220),
		ZIndex = 4,
		Parent = lvl,
	}, { UIKit.TextStroke(1.5) })
	refs.Level = UIKit.new("TextLabel", {
		Position = UDim2.fromScale(0, 0.36),
		Size = UDim2.fromScale(1, 0.5),
		BackgroundTransparency = 1,
		Font = Enum.Font.FredokaOne,
		Text = "1",
		TextColor3 = Color3.new(1, 1, 1),
		ZIndex = 4,
		Parent = lvl,
	}, { UIKit.TextStroke(2) })
	-- ailes décoratives du badge de niveau
	for _, sx in ipairs({ -1, 1 }) do
		UIKit.new("TextLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, sx * 30, 0.45, 0),
			Size = UDim2.fromOffset(22, 22),
			BackgroundTransparency = 1,
			Text = "✦",
			TextColor3 = rgb(255, 230, 120),
			ZIndex = 1,
			Parent = lvl,
		})
	end

	-- OR
	local goldHolder, goldBar = pill(stats, 2, 260, 36, { rgb(200, 140, 40), rgb(130, 75, 20), rgb(80, 45, 10) })
	badge(goldHolder, UDim2.new(0, -2, 0.5, 0), 50, { rgb(255, 215, 80), rgb(215, 140, 20), rgb(110, 60, 10) }, Icons.GoldBadge, "💰")
	refs.Gold = UIKit.new("TextLabel", {
		Position = UDim2.fromOffset(34, 0),
		Size = UDim2.new(1, -80, 1, 0),
		BackgroundTransparency = 1,
		Font = Enum.Font.FredokaOne,
		Text = "0",
		TextColor3 = rgb(255, 245, 210),
		ZIndex = 2,
		Parent = goldBar,
	}, { UIKit.TextStroke(2), UIKit.TextSize(26) })
	local plus = UIKit.new("TextButton", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -3, 0.5, 0),
		Size = UDim2.fromOffset(30, 30),
		BackgroundColor3 = Color3.new(1, 1, 1),
		Font = Enum.Font.FredokaOne,
		Text = "+",
		TextColor3 = Color3.new(1, 1, 1),
		ZIndex = 3,
		Parent = goldBar,
	}, { UIKit.Corner(15), UIKit.TextStroke(2) })
	gradient(plus, rgb(120, 230, 90), rgb(40, 150, 40))
	UIKit.new("UIStroke", { Color = rgb(20, 70, 20), Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = plus })
	plus.Activated:Connect(function()
		openPanel("Robux")
	end)

	-- REBIRTHS
	local _, rebBar = pill(stats, 3, 200, 28, { rgb(170, 90, 255), rgb(100, 40, 180), rgb(50, 20, 90) })
	refs.Rebirth = UIKit.new("TextLabel", {
		Position = UDim2.fromOffset(14, 0),
		Size = UDim2.new(1, -24, 1, 0),
		BackgroundTransparency = 1,
		Font = Enum.Font.FredokaOne,
		Text = "",
		ZIndex = 2,
		Parent = rebBar,
	}, { UIKit.TextStroke(2), UIKit.TextSize(20) })
end

---------------------------------------------------------------- menu (tuiles)
local TILES = {
	{ "SAC", "Inventory", Icons.Backpack, "🎒", rgb(255, 200, 40) },
	{ "POISSONS", "Index", Icons.FishIndex, "📖", rgb(40, 210, 230) },
	{ "CANNES", "Rods", Icons.Rods, "🎣", rgb(255, 140, 30) },
	{ "BATEAUX", "Boats", Icons.Boats, "🚤", rgb(120, 150, 190) },
	{ "BOUTIQUE", "Robux", Icons.Shop, "🏪", rgb(70, 200, 80) },
	{ "VOYAGE", "Travel", Icons.Travel, "🧭", rgb(250, 230, 120) },
	{ "REBIRTH", "Rebirth", Icons.Rebirth, "🔁", rgb(170, 90, 255) },
	{ "AIDE", "Tutorial", "", "❓", rgb(120, 200, 255) },
}

local function tile(parent, order, def, openPanel)
	local label, panel, iconId, emoji, border = table.unpack(def)
	local cell = UIKit.new("Frame", {
		Size = UDim2.fromOffset(78, 96),
		BackgroundTransparency = 1,
		LayoutOrder = order,
		Parent = parent,
	})
	local button = UIKit.new("TextButton", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 2),
		Size = UDim2.fromOffset(70, 70),
		BackgroundColor3 = Color3.new(1, 1, 1),
		Text = "",
		AutoButtonColor = false,
		Parent = cell,
	}, { UIKit.Corner(14) })
	table.insert(HUD.Tiles, button)
	local hasImage = iconId and iconId ~= ""
	if hasImage then
		-- l'image contient déjà sa bordure et son fond
		button.BackgroundTransparency = 1
		icon(button, iconId, emoji, UDim2.fromScale(1.08, 1.08), UDim.new(0, 14))
	else
		gradient(button, rgb(70, 175, 255), rgb(25, 85, 200))
		UIKit.new("UIStroke", { Color = border, Thickness = 4, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = button })
		-- reflet en haut
		UIKit.new("Frame", {
			Position = UDim2.fromOffset(6, 4),
			Size = UDim2.new(1, -12, 0, 14),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.82,
			Parent = button,
		}, { UIKit.Corner(8) })
		icon(button, nil, emoji, UDim2.fromScale(0.72, 0.72))
	end
	UIKit.new("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, 0),
		Size = UDim2.new(1, 6, 0, 20),
		BackgroundTransparency = 1,
		Font = Enum.Font.FredokaOne,
		Text = label,
		Parent = cell,
	}, { UIKit.TextStroke(2), UIKit.TextSize(17) })

	local scale = Instance.new("UIScale")
	scale.Parent = button
	button.MouseEnter:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.12, Enum.EasingStyle.Back), { Scale = 1.08 }):Play()
	end)
	button.MouseLeave:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.12), { Scale = 1 }):Play()
	end)
	button.Activated:Connect(function()
		scale.Scale = 0.92
		TweenService:Create(scale, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		openPanel(panel)
	end)
end

local function buildMenu(screenGui, openPanel)
	local menu = UIKit.new("Frame", {
		Name = "Menu",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 10, 0.58, 0),
		Size = UDim2.fromOffset(170, 400),
		BackgroundTransparency = 1,
		Parent = screenGui,
	})
	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.fromOffset(78, 96)
	grid.CellPadding = UDim2.fromOffset(6, 4)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = menu
	for i, def in ipairs(TILES) do
		tile(menu, i, def, openPanel)
	end
end

---------------------------------------------------------------- init
function HUD.Init(screenGui, openPanel)
	buildStats(screenGui, openPanel)
	buildMenu(screenGui, openPanel)

	-- Zone actuelle (haut centre)
	refs.Zone = UIKit.new("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 14),
		Size = UDim2.fromOffset(380, 40),
		BackgroundTransparency = 1,
		Font = Enum.Font.FredokaOne,
		Text = "",
		Parent = screenGui,
	}, { UIKit.TextStroke(2.5), UIKit.TextSize(34) })

	-- Boosts actifs (haut droite)
	refs.Boosts = UIKit.new("TextLabel", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 60),
		Size = UDim2.fromOffset(240, 90),
		BackgroundTransparency = 1,
		TextXAlignment = Enum.TextXAlignment.Right,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextScaled = false,
		TextSize = 18,
		RichText = true,
		Font = Enum.Font.FredokaOne,
		Text = "",
		Parent = screenGui,
	}, { UIKit.TextStroke(1.5) })

	DataController.Changed:Connect(HUD.Refresh)
	task.spawn(function()
		while true do
			HUD.UpdateZone()
			HUD.UpdateBoosts()
			task.wait(0.5)
		end
	end)
end

local lastGold
function HUD.Refresh()
	local data, extras = DataController.Data, DataController.Extras
	if not data then
		return
	end
	-- petit rebond quand l'or change
	if lastGold and data.Gold ~= lastGold then
		local s = refs.Gold:FindFirstChildOfClass("UIScale") or Instance.new("UIScale", refs.Gold)
		s.Scale = 1.25
		TweenService:Create(s, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end
	lastGold = data.Gold
	refs.Gold.Text = Format.Number(data.Gold)
	refs.Rebirth.Text = "🔁 Rebirth " .. data.Rebirths
	refs.Level.Text = tostring(data.Level)
	local needed = extras.XpNeeded or 1
	TweenService:Create(refs.XpFill, TweenInfo.new(0.25), { Size = UDim2.fromScale(math.clamp(data.Xp / needed, 0.04, 1), 1) }):Play()
	refs.XpText.Text = Format.Number(data.Xp) .. " / " .. Format.Number(needed)
end

function HUD.UpdateZone()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local zone = Zones.GetAt(root.Position)
	local data = DataController.Data
	local locked = data and data.Level < zone.Level
	refs.Zone.Text = zone.Name .. (locked and ("  🔒 Niv. " .. zone.Level) or "")
	refs.Zone.TextColor3 = locked and C.Red or zone.Color
end

function HUD.UpdateBoosts()
	local data, extras = DataController.Data, DataController.Extras
	if not data then
		return
	end
	local now = DataController.ServerTime()
	local lines = {}
	local names = { Luck = "🍀 Chance x2", Gold = "💰 Gold x2", Xp = "✨ XP x2" }
	for _, kind in ipairs({ "Luck", "Gold", "Xp" }) do
		local left = (data.Boosts[kind] or 0) - now
		if left > 0 then
			table.insert(lines, names[kind] .. "  " .. Format.Time(left))
		end
	end
	table.insert(lines, string.format('<font color="#9fe8a0">Chance totale %s</font>', Format.Mult(extras.Luck or 1)))
	refs.Boosts.Text = table.concat(lines, "\n")
end

return HUD
