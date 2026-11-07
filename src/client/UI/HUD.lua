-- Affichage permanent : gold, niveau / XP, zone actuelle, boosts, boutons de menus
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Zones = require(Shared.Config.Zones)
local Format = require(Shared.Util.Format)

local UIKit = require(script.Parent.UIKit)
local DataController = require(script.Parent.Parent.Controllers.DataController)

local HUD = {}

local player = Players.LocalPlayer
local C = UIKit.Colors
local refs = {}

local function statLine(parent, order, icon, color)
	local row = UIKit.new("Frame", {
		Size = UDim2.new(1, 0, 0, 34),
		BackgroundColor3 = C.Bg,
		BackgroundTransparency = 0.2,
		LayoutOrder = order,
		Parent = parent,
	}, { UIKit.Corner(8) })
	UIKit.new("TextLabel", {
		Size = UDim2.new(0, 30, 1, -6),
		Position = UDim2.fromOffset(6, 3),
		BackgroundTransparency = 1,
		Text = icon,
		Parent = row,
	})
	return UIKit.new("TextLabel", {
		Size = UDim2.new(1, -46, 1, -8),
		Position = UDim2.fromOffset(40, 4),
		BackgroundTransparency = 1,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = color,
		Text = "...",
		Parent = row,
	}, { UIKit.TextStroke(1), UIKit.TextSize(22) })
end

function HUD.Init(screenGui, openPanel)
	-- Stats (haut gauche)
	local stats = UIKit.new("Frame", {
		Name = "Stats",
		Position = UDim2.fromOffset(12, 12),
		Size = UDim2.fromOffset(230, 150),
		BackgroundTransparency = 1,
		Parent = screenGui,
	}, { UIKit.List(5) })
	refs.Gold = statLine(stats, 1, "💰", C.Gold)
	refs.Rebirth = statLine(stats, 3, "🔁", C.Purple)

	local levelRow = UIKit.new("Frame", {
		Size = UDim2.new(1, 0, 0, 40),
		BackgroundColor3 = C.Bg,
		BackgroundTransparency = 0.2,
		LayoutOrder = 2,
		Parent = stats,
	}, { UIKit.Corner(8) })
	refs.Level = UIKit.new("TextLabel", {
		Size = UDim2.new(1, -12, 0, 18),
		Position = UDim2.fromOffset(6, 2),
		BackgroundTransparency = 1,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = "Niveau 1",
		Parent = levelRow,
	}, { UIKit.TextStroke(1) })
	local xpBar = UIKit.new("Frame", {
		Size = UDim2.new(1, -12, 0, 14),
		Position = UDim2.fromOffset(6, 22),
		BackgroundColor3 = Color3.fromRGB(10, 14, 24),
		Parent = levelRow,
	}, { UIKit.Corner(6) })
	refs.XpFill = UIKit.new("Frame", {
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = C.Green,
		Parent = xpBar,
	}, { UIKit.Corner(6) })
	refs.XpText = UIKit.new("TextLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ZIndex = 2,
		Text = "",
		Parent = xpBar,
	}, { UIKit.TextStroke(1) })

	-- Zone actuelle (haut centre)
	refs.Zone = UIKit.new("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 14),
		Size = UDim2.fromOffset(340, 40),
		BackgroundTransparency = 1,
		Font = Enum.Font.FredokaOne,
		Text = "",
		Parent = screenGui,
	}, { UIKit.TextStroke(2), UIKit.TextSize(32) })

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
		Text = "",
		Parent = screenGui,
	}, { UIKit.TextStroke(1) })

	-- Boutons de menus (gauche)
	local menu = UIKit.new("Frame", {
		Name = "Menu",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 12, 0.55, 0),
		Size = UDim2.fromOffset(130, 390),
		BackgroundTransparency = 1,
		Parent = screenGui,
	}, { UIKit.List(8) })
	local buttons = {
		{ "🎒 Sac", "Inventory", C.Accent },
		{ "📖 Index", "Index", Color3.fromRGB(80, 180, 160) },
		{ "⛵ Voyage", "Travel", Color3.fromRGB(230, 170, 50) },
		{ "🔁 Rebirth", "Rebirth", C.Purple },
		{ "🚤 Bateau", "SpawnBoat", Color3.fromRGB(40, 110, 190) },
		{ "⭐ Boutique R$", "Robux", Color3.fromRGB(60, 200, 90) },
	}
	for i, b in ipairs(buttons) do
		UIKit.Button({
			Text = b[1],
			Size = UDim2.new(1, 0, 0, 48),
			BackgroundColor3 = b[3],
			LayoutOrder = i,
			Parent = menu,
		}, function()
			openPanel(b[2])
		end)
	end

	DataController.Changed:Connect(HUD.Refresh)

	-- zone + timers
	task.spawn(function()
		while true do
			HUD.UpdateZone()
			HUD.UpdateBoosts()
			task.wait(0.5)
		end
	end)
end

function HUD.Refresh()
	local data, extras = DataController.Data, DataController.Extras
	if not data then
		return
	end
	refs.Gold.Text = Format.Number(data.Gold)
	refs.Rebirth.Text = "Rebirth " .. data.Rebirths
	refs.Level.Text = "Niveau " .. data.Level
	local needed = extras.XpNeeded or 1
	refs.XpFill.Size = UDim2.fromScale(math.clamp(data.Xp / needed, 0, 1), 1)
	refs.XpText.Text = Format.Number(data.Xp) .. " / " .. Format.Number(needed) .. " XP"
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
