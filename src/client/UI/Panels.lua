-- Fenêtres : boutiques (cannes, appâts, armes), sac / vente, index, rebirth, voyage, boutique Robux
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared.Config
local Rods = require(Config.Rods)
local Baits = require(Config.Baits)
local Weapons = require(Config.Weapons)
local Boats = require(Config.Boats)
local Fish = require(Config.Fish)
local Zones = require(Config.Zones)
local Rarities = require(Config.Rarities)
local Progression = require(Config.Progression)
local Monetization = require(Config.Monetization)
local Format = require(Shared.Util.Format)
local RodFactory = require(Shared.Util.RodFactory)
local WeaponFactory = require(Shared.Util.WeaponFactory)
local Remotes = require(Shared.Remotes)

local UIKit = require(script.Parent.UIKit)
local Notifications = require(script.Parent.Notifications)
local DataController = require(script.Parent.Parent.Controllers.DataController)
local InputMode = require(script.Parent.Parent.Controllers.InputMode)
local GuiService = game:GetService("GuiService")

local Panels = {}

local C = UIKit.Colors
local window, titleLabel, content, closeButton
local current

local TITLES = {
	Rods = "🎣 Cannes à Pêche",
	Baits = "🪱 Appâts",
	Weapons = "⚔️ Armurerie",
	Boats = "🚤 Chantier Naval",
	Inventory = "🎒 Sac",
	Sell = "🐟 Vendeur de Poissons",
	Index = "📖 Index des Poissons",
	Rebirth = "🔁 Renaissance",
	Travel = "⛵ Voyage",
	Robux = "⭐ Boutique Robux",
}

---------------------------------------------------------------- helpers
local function call(remoteName, ...)
	local ok, res = pcall(function(...)
		return Remotes.Get(remoteName):InvokeServer(...)
	end, ...)
	if not ok then
		Notifications.Show("Erreur réseau", "error")
		return nil
	end
	if res and res.msg then
		Notifications.Show(res.msg, res.ok and "success" or "error")
	end
	return res
end

local function textRow(order, text, color, height)
	return UIKit.new("TextLabel", {
		Size = UDim2.new(1, 0, 0, height or 30),
		BackgroundTransparency = 1,
		Text = text,
		TextColor3 = color or C.Text,
		TextXAlignment = Enum.TextXAlignment.Left,
		RichText = true,
		LayoutOrder = order,
		Parent = content,
	}, { UIKit.TextStroke(1), UIKit.TextSize(22) })
end

-- opts = { Title, TitleColor, Sub, Buttons = { { Text, Color, Enabled, OnClick } } }
-- Aperçu 3D d'un modèle (ex. canne) dans un ViewportFrame
local function preview(frame, model, height)
	local vp = UIKit.new("ViewportFrame", {
		Position = UDim2.fromOffset(14, 5),
		Size = UDim2.fromOffset(150, height - 10),
		BackgroundColor3 = Color3.fromRGB(14, 22, 38),
		Ambient = Color3.fromRGB(170, 170, 185),
		LightColor = Color3.fromRGB(255, 255, 255),
		LightDirection = Vector3.new(-1, -1, -0.5),
		Parent = frame,
	}, { UIKit.Corner(6) })
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Anchored = true
		end
	end
	model:PivotTo(CFrame.Angles(0, math.rad(90), math.rad(18)))
	model.Parent = vp
	local cam = Instance.new("Camera")
	cam.FieldOfView = 30
	cam.CFrame = CFrame.lookAt(Vector3.new(0, 0.4, 10.5), Vector3.new(0, 0, 0))
	cam.Parent = vp
	vp.CurrentCamera = cam
	return 170
end

local function row(order, opts)
	local height = opts.Preview and 80 or 58
	local frame = UIKit.new("Frame", {
		Size = UDim2.new(1, 0, 0, height),
		BackgroundColor3 = C.Row,
		LayoutOrder = order,
		Parent = content,
	}, { UIKit.Corner(8) })
	if opts.Accent then
		UIKit.new("Frame", { Size = UDim2.new(0, 5, 1, -12), Position = UDim2.fromOffset(4, 6), BackgroundColor3 = opts.Accent, Parent = frame }, { UIKit.Corner(3) })
	end
	local left = 16
	if opts.Preview then
		local ok, model = pcall(opts.Preview)
		if ok and model then
			left = preview(frame, model, height)
		end
	end
	local textTop = opts.Preview and 14 or 6
	local buttons = opts.Buttons or {}
	local buttonsWidth = #buttons * 128
	UIKit.new("TextLabel", {
		Position = UDim2.fromOffset(left, textTop),
		Size = UDim2.new(1, -buttonsWidth - left - 8, 0, 24),
		BackgroundTransparency = 1,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = opts.Title,
		TextColor3 = opts.TitleColor or C.Text,
		Parent = frame,
	}, { UIKit.TextStroke(1), UIKit.TextSize(22) })
	UIKit.new("TextLabel", {
		Position = UDim2.fromOffset(left, textTop + 26),
		Size = UDim2.new(1, -buttonsWidth - left - 8, 0, 18),
		BackgroundTransparency = 1,
		TextXAlignment = Enum.TextXAlignment.Left,
		Font = Enum.Font.Gotham,
		Text = opts.Sub or "",
		TextColor3 = C.Sub,
		Parent = frame,
	}, { UIKit.TextSize(16) })
	for i, b in ipairs(buttons) do
		local enabled = b.Enabled ~= false
		UIKit.Button({
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -8 - (#buttons - i) * 128, 0.5, 0),
			Size = UDim2.fromOffset(120, 40),
			Text = b.Text,
			BackgroundColor3 = enabled and (b.Color or C.Accent) or C.Gray,
			Active = enabled,
			Selectable = enabled,
			MaxText = 18,
			Parent = frame,
		}, function()
			if enabled and b.OnClick then
				b.OnClick()
			end
		end)
	end
	return frame
end

local function priceButton(data, price, onClick)
	local canAfford = data.Gold >= price
	return {
		Text = price == 0 and "Gratuit" or ("💰 " .. Format.Number(price)),
		Color = canAfford and C.Green or C.Red,
		Enabled = true,
		OnClick = onClick,
	}
end

---------------------------------------------------------------- boutiques d'équipement
-- extra(item) peut renvoyer { TitleColor, Accent, Preview } pour personnaliser la ligne
local function equipmentShop(catalog, ownedKey, equipKey, buyRemote, equipRemote, describe, extra)
	local data = DataController.Data
	for i, id in ipairs(catalog.Order) do
		local item = catalog.List[id]
		local owned = data[ownedKey][id]
		local button
		if data[equipKey] == id then
			button = { Text = "Équipé ✔", Color = C.Gray, Enabled = false }
		elseif owned then
			button = { Text = "Équiper", Color = C.Accent, OnClick = function()
				call(equipRemote, id)
			end }
		elseif data.Level >= item.Level then
			button = priceButton(data, item.Price, function()
				call(buyRemote, id)
			end)
		else
			button = { Text = "🔒 Niv. " .. item.Level, Color = C.Gray, Enabled = false }
		end
		local x = extra and extra(item) or {}
		row(i, {
			Title = item.Name,
			TitleColor = x.TitleColor or item.Color:Lerp(Color3.new(1, 1, 1), 0.35),
			Accent = x.Accent or item.Color,
			Sub = describe(item),
			Preview = x.Preview,
			Buttons = { button },
		})
	end
end

local Builders = {}

Builders.Rods = function()
	equipmentShop(Rods, "Rods", "EquippedRod", "BuyRod", "EquipRod", function(rod)
		local tier = Rods.Tiers[rod.Tier]
		return string.format("%s • Puissance %s • Chance %s • Portée %d • Niv. %d", tier and tier.Name or "", Format.Mult(rod.Power), Format.Mult(rod.Luck), rod.CastRange, rod.Level)
	end, function(rod)
		local tier = Rods.Tiers[rod.Tier]
		return {
			TitleColor = tier and tier.Color,
			Accent = tier and tier.Color,
			Preview = function()
				return RodFactory.Build(rod.Id)
			end,
		}
	end)
end

Builders.Boats = function()
	row(0, {
		Title = "⚓ Appeler mon bateau",
		TitleColor = C.Gold,
		Accent = C.Accent,
		Sub = "Sur un ponton, près d'un panneau 🚤 • achat au Chantier Naval du port",
		Buttons = { { Text = "Appeler", Color = C.Accent, OnClick = function()
			local res = call("SpawnBoat")
			if res and res.ok then
				Panels.Close()
			end
		end } },
	})
	equipmentShop(Boats, "Boats", "EquippedBoat", "BuyBoat", "EquipBoat", function(b)
		return string.format("Vitesse %d • %d places • Niv. %d  (appel : panneau 🚤 sur les pontons)", b.Speed, b.Seats, b.Level)
	end)
end

Builders.Weapons = function()
	equipmentShop(Weapons, "Weapons", "EquippedWeapon", "BuyWeapon", "EquipWeapon", function(w)
		local tier = Rods.Tiers[w.Tier]
		return string.format("%s • Dégâts %s • %.1f coups/s • Portée %d%s • Niv. %d", tier and tier.Name or "", Format.Number(w.Damage), 1 / w.Cooldown, w.Range, w.Ranged and " (distance)" or "", w.Level)
	end, function(w)
		local tier = Rods.Tiers[w.Tier]
		return {
			TitleColor = tier and tier.Color,
			Accent = tier and tier.Color,
			Preview = function()
				return WeaponFactory.Build(w.Id)
			end,
		}
	end)
end

Builders.Baits = function()
	local data = DataController.Data
	local equipped = Baits.Get(data.EquippedBait)
	textRow(0, "Appât équipé : " .. (equipped and equipped.Name or "aucun") .. "  •  1 appât consommé par lancer", C.Sub)
	for i, id in ipairs(Baits.Order) do
		local bait = Baits.List[id]
		local count = data.Baits[id] or 0
		local buttons = {}
		if count > 0 then
			if data.EquippedBait == id then
				table.insert(buttons, { Text = "Retirer", Color = C.Gray, OnClick = function()
					call("EquipBait", nil)
				end })
			else
				table.insert(buttons, { Text = "Équiper", Color = C.Accent, OnClick = function()
					call("EquipBait", id)
				end })
			end
		end
		if data.Level >= bait.Level then
			table.insert(buttons, priceButton(data, bait.Price, function()
				call("BuyBait", id)
			end))
		else
			table.insert(buttons, { Text = "🔒 Niv. " .. bait.Level, Color = C.Gray, Enabled = false })
		end
		row(i, {
			Title = bait.Name .. (count > 0 and ("  (x" .. count .. ")") or ""),
			TitleColor = bait.Color,
			Accent = bait.Color,
			Sub = string.format("Chance %s • Paquet de %d", Format.Mult(bait.Luck), bait.PackSize),
			Buttons = buttons,
		})
	end
end

---------------------------------------------------------------- sac / vente
local function inventory(canSell)
	local data, extras = DataController.Data, DataController.Extras
	local goldMult = extras.GoldMult or 1
	local entries = {}
	local total = 0
	for index, entry in ipairs(data.Inventory) do
		local fish = Fish.Get(entry.Id)
		if fish then
			local value = math.floor(Fish.ValueOf(entry.Id, entry.W) * goldMult)
			total += value
			table.insert(entries, { Index = index, Entry = entry, Fish = fish, Value = value })
		end
	end
	table.sort(entries, function(a, b)
		return a.Value > b.Value
	end)

	local header = UIKit.new("Frame", { Size = UDim2.new(1, 0, 0, 50), BackgroundTransparency = 1, LayoutOrder = 0, Parent = content })
	UIKit.new("TextLabel", {
		Size = UDim2.new(1, -170, 1, 0),
		BackgroundTransparency = 1,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = string.format("%d / %d poissons  •  Valeur : 💰 %s", #data.Inventory, extras.Capacity or 0, Format.Number(total)),
		Parent = header,
	}, { UIKit.TextStroke(1), UIKit.TextSize(20) })
	if canSell then
		UIKit.Button({
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -4, 0.5, 0),
			Size = UDim2.fromOffset(160, 42),
			Text = "Tout vendre",
			BackgroundColor3 = C.Gold,
			Parent = header,
		}, function()
			local res = call("SellAll")
			if res and res.ok then
				Notifications.Show(string.format("%d poissons vendus : +%s gold", res.Count, Format.Number(res.Gold)), "success")
			end
		end)
	else
		textRow(1, "Va voir le Vendeur de Poissons sur l'île centrale pour vendre.", C.Sub, 24)
	end

	if #entries == 0 then
		textRow(2, "Ton sac est vide. Va pêcher !", C.Sub)
	end
	for i, e in ipairs(entries) do
		local rarity = Rarities.Get(e.Fish.Rarity)
		row(10 + i, {
			Title = e.Fish.Name,
			TitleColor = rarity.Color,
			Accent = rarity.Color,
			Sub = rarity.Name .. " • " .. Format.Weight(e.Entry.W) .. " • " .. Zones.Get(e.Fish.Zone).Name,
			Buttons = {
				canSell and {
					Text = "💰 " .. Format.Number(e.Value),
					Color = C.Green,
					OnClick = function()
						-- l'index peut avoir changé : on cherche l'entrée exacte
						local idx = table.find(DataController.Data.Inventory, e.Entry) or e.Index
						call("SellFish", idx)
					end,
				} or { Text = "💰 " .. Format.Number(e.Value), Color = C.Gray, Enabled = false },
			},
		})
	end
end

Builders.Inventory = function()
	inventory(false)
end
Builders.Sell = function()
	inventory(true)
end

---------------------------------------------------------------- index
Builders.Index = function()
	local data = DataController.Data
	local order = 0
	local found, totalCount = 0, 0
	for _, id in ipairs(Fish.Order) do
		totalCount += 1
		if (data.Index[id] or 0) > 0 then
			found += 1
		end
	end
	order += 1
	textRow(order, string.format("Découverts : %d / %d", found, totalCount), C.Gold)
	for _, zoneId in ipairs(Zones.Order) do
		local zone = Zones.Get(zoneId)
		order += 1
		textRow(order, "— " .. zone.Name .. " —", zone.Color, 34)
		for _, id in ipairs(Fish.Order) do
			local fish = Fish.Get(id)
			if fish.Zone == zoneId then
				local rarity = Rarities.Get(fish.Rarity)
				local count = data.Index[id] or 0
				order += 1
				row(order, {
					Title = count > 0 and fish.Name or "???",
					TitleColor = count > 0 and rarity.Color or C.Gray,
					Accent = rarity.Color,
					Sub = rarity.Name .. (count > 0 and (" • attrapé x" .. count .. " • 💰 " .. Format.Number(fish.Value)) or ""),
				})
			end
		end
	end
end

---------------------------------------------------------------- rebirth
Builders.Rebirth = function()
	local data = DataController.Data
	local r = data.Rebirths
	local level = Progression.RebirthLevel(r)
	local cost = Progression.RebirthCost(r)
	local R = Progression.Rebirth
	textRow(1, "Rebirths actuels : <b>" .. r .. "</b>", C.Purple, 34)
	textRow(2, string.format("Bonus actuels : Gold +%d%%  •  Chance +%d%%  •  Dégâts +%d%%", r * R.GoldBonus * 100, r * R.LuckBonus * 100, r * R.DamageBonus * 100), C.Sub)
	textRow(3, "Requis : Niveau " .. level .. "  et  💰 " .. Format.Number(cost), C.Gold)
	textRow(4, string.format("Prochain rebirth : Gold +%d%%, Chance +%d%%, Dégâts +%d%%", (r + 1) * R.GoldBonus * 100, (r + 1) * R.LuckBonus * 100, (r + 1) * R.DamageBonus * 100), C.Green)
	textRow(5, "⚠ Remet à zéro : niveau, gold, cannes et appâts. Tu gardes tes armes et ton index.", C.Red, 44)
	local ready = data.Level >= level and data.Gold >= cost
	local btn = UIKit.Button({
		Size = UDim2.new(1, 0, 0, 54),
		Text = ready and "Faire une Renaissance !" or "Conditions non remplies",
		BackgroundColor3 = ready and C.Purple or C.Gray,
		LayoutOrder = 6,
		Parent = content,
	})
	btn.Activated:Connect(function()
		if ready then
			local res = call("Rebirth")
			if res and res.ok then
				Panels.Close()
			end
		end
	end)
end

---------------------------------------------------------------- voyage
Builders.Travel = function()
	local data = DataController.Data
	for i, zoneId in ipairs(Zones.Order) do
		local zone = Zones.Get(zoneId)
		if zone.Center then
			local unlocked = data.Level >= zone.Level
			row(i, {
				Title = zone.Name,
				TitleColor = zone.Color,
				Accent = zone.Color,
				Sub = string.format("Niveau %d • Difficulté %s%s", zone.Level, Format.Mult(zone.Difficulty), zone.BossMult and (" • Boss x" .. zone.BossMult) or ""),
				Buttons = {
					unlocked and { Text = "Voyager", Color = C.Accent, OnClick = function()
						local res = call("Travel", zoneId)
						if res and res.ok then
							Panels.Close()
						end
					end } or { Text = "🔒 Niv. " .. zone.Level, Color = C.Gray, Enabled = false },
				},
			})
		end
	end
end

---------------------------------------------------------------- robux
Builders.Robux = function()
	local data, extras = DataController.Data, DataController.Extras
	local now = DataController.ServerTime()
	textRow(1, "Boosts (cumulables)", C.Gold, 32)
	for i, key in ipairs(Monetization.ProductOrder) do
		local p = Monetization.Products[key]
		local left = p.Boost and (data.Boosts[p.Boost] or 0) - now or 0
		row(1 + i, {
			Title = p.Name,
			TitleColor = C.Green,
			Accent = C.Green,
			Sub = left > 0 and ("Actif encore " .. Format.Time(left)) or "",
			Buttons = { { Text = " R$ " .. p.Price, Color = C.Green, OnClick = function()
				call("RequestPurchase", "Product", key)
			end } },
		})
	end
	textRow(50, "Game Passes (permanents)", C.Gold, 32)
	for i, key in ipairs(Monetization.PassOrder) do
		local p = Monetization.Passes[key]
		local owned = extras.Passes and extras.Passes[key]
		row(50 + i, {
			Title = p.Name,
			TitleColor = C.Purple,
			Accent = C.Purple,
			Buttons = { owned and { Text = "Possédé ✔", Color = C.Gray, Enabled = false } or { Text = " R$ " .. p.Price, Color = C.Purple, OnClick = function()
				call("RequestPurchase", "Pass", key)
			end } },
		})
	end
end

---------------------------------------------------------------- fenêtre
function Panels.Init(screenGui)
	window = UIKit.new("Frame", {
		Name = "Panel",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.52),
		Size = UDim2.new(0.6, 0, 0.7, 0),
		BackgroundColor3 = C.Panel,
		Visible = false,
		Parent = screenGui,
	}, {
		UIKit.Corner(14),
		UIKit.Stroke(Color3.new(0, 0, 0), 3),
	})
	UIKit.new("UISizeConstraint", { MinSize = Vector2.new(360, 300), MaxSize = Vector2.new(720, 560), Parent = window })

	titleLabel = UIKit.new("TextLabel", {
		Position = UDim2.fromOffset(16, 10),
		Size = UDim2.new(1, -80, 0, 40),
		BackgroundTransparency = 1,
		Font = Enum.Font.FredokaOne,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = "",
		Parent = window,
	}, { UIKit.TextStroke(2), UIKit.TextSize(32) })

	closeButton = UIKit.Button({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -10, 0, 10),
		Size = UDim2.fromOffset(40, 40),
		Text = "X",
		BackgroundColor3 = C.Red,
		Parent = window,
	}, function()
		Panels.Close()
	end)

	content = UIKit.new("ScrollingFrame", {
		Position = UDim2.fromOffset(12, 60),
		Size = UDim2.new(1, -24, 1, -72),
		BackgroundTransparency = 1,
		ScrollBarThickness = 8,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		Parent = window,
	}, { UIKit.List(6), UIKit.Padding(4) })

	DataController.Changed:Connect(function()
		if current then
			Panels.Refresh()
		end
	end)
end

---------------------------------------------------------------- manette (console)
-- boutons de la fenêtre, de haut en bas puis de gauche à droite
local function panelButtons()
	local list = {}
	for _, d in ipairs(content:GetDescendants()) do
		if d:IsA("GuiButton") and d.Visible and d.Selectable then
			table.insert(list, d)
		end
	end
	table.sort(list, function(a, b)
		if math.abs(a.AbsolutePosition.Y - b.AbsolutePosition.Y) > 4 then
			return a.AbsolutePosition.Y < b.AbsolutePosition.Y
		end
		return a.AbsolutePosition.X < b.AbsolutePosition.X
	end)
	return list
end

local function selectedIndex()
	local sel = GuiService.SelectedObject
	if not sel or not sel:IsDescendantOf(content) then
		return nil
	end
	return table.find(panelButtons(), sel)
end

-- sélectionne un bouton (après la mise en page) pour naviguer à la croix directionnelle
local function selectButton(index)
	task.defer(function()
		task.wait()
		if not window.Visible then
			return
		end
		local buttons = panelButtons()
		GuiService.SelectedObject = buttons[math.clamp(index or 1, 1, math.max(#buttons, 1))] or closeButton
	end)
end

function Panels.Refresh()
	if not current or not DataController.Data then
		return
	end
	local keep = selectedIndex()
	local scroll = content.CanvasPosition
	UIKit.Clear(content)
	Builders[current]()
	content.CanvasPosition = scroll
	if keep then
		selectButton(keep)
	end
end

function Panels.Open(name)
	if not Builders[name] then
		return
	end
	if current == name then
		Panels.Close()
		return
	end
	if not DataController.Data then
		Notifications.Show("Chargement des données...", "info")
		return
	end
	current = name
	titleLabel.Text = TITLES[name] or name
	content.CanvasPosition = Vector2.zero
	window.Visible = true
	Panels.Refresh()
	if InputMode.IsGamepad() then
		selectButton(1)
	end
end

function Panels.Close()
	current = nil
	window.Visible = false
	local sel = GuiService.SelectedObject
	if sel and sel:IsDescendantOf(window) then
		GuiService.SelectedObject = nil
	end
end

function Panels.IsOpen()
	return current ~= nil
end

return Panels
