--[[
	Génération de la carte : grand océan, île centrale (boutiques, vendeur), îles thématiques.

	La carte est générée au démarrage du serveur. Pour la "figer" et la retoucher à la main :
	lance le jeu en Studio, copie Workspace.Map (+ le Terrain via l'éditeur de terrain ou
	en sauvegardant la place pendant le test), puis colle-la dans la place hors test.
	Si Workspace.Map existe avec l'attribut Generated = true, la génération est ignorée
	et les points (boutiques, spawns, boss) sont lus depuis la carte existante.
]]
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = ReplicatedStorage:WaitForChild("Shared").Config
local Settings = require(Config.Settings)
local Zones = require(Config.Zones)

local MapBuilder = {}

MapBuilder.Points = {
	Shops = {}, -- [shopId] = { Position = Vector3, Prompt = ProximityPrompt }
	Spawns = {}, -- [zoneId] = Vector3
	BossAnchors = {}, -- [zoneId] = Vector3 (centre du cercle de nage du boss)
}

local Terrain = workspace.Terrain
local SEA = Settings.SeaLevel
local TOP = Settings.LandTop
local DOCK_LENGTH = 40

local rng = Random.new(2024)
local map

---------------------------------------------------------------- utilitaires
local function part(parent, props)
	local p = Instance.new(props.Class or "Part")
	props.Class = nil
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in pairs(props) do
		p[k] = v
	end
	p.Parent = parent
	return p
end

local function folder(name, parent)
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Include
rayParams.FilterDescendantsInstances = { Terrain }
rayParams.IgnoreWater = true

local function groundY(x, z)
	local result = workspace:Raycast(Vector3.new(x, 300, z), Vector3.new(0, -400, 0), rayParams)
	return result and result.Position.Y or TOP
end

local function label(parent, text, color, offset, maxDistance)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(260, 50)
	gui.StudsOffset = offset or Vector3.new(0, 4, 0)
	gui.MaxDistance = maxDistance or 120
	gui.AlwaysOnTop = false
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.TextColor3 = color or Color3.new(1, 1, 1)
	t.TextStrokeTransparency = 0.2
	t.Text = text
	t.Parent = gui
	gui.Parent = parent
	return gui
end

-- position aléatoire sur une île (en évitant le centre si minDist)
local function randomPoint(center, minDist, maxDist)
	local a = rng:NextNumber(0, math.pi * 2)
	local d = math.sqrt(rng:NextNumber((minDist / maxDist) ^ 2, 1)) * maxDist
	return center.X + math.cos(a) * d, center.Z + math.sin(a) * d
end

---------------------------------------------------------------- décors
local Props = {}

function Props.tree(parent, x, z, opts)
	opts = opts or {}
	local y = groundY(x, z)
	local h = rng:NextNumber(10, 16)
	local m = Instance.new("Model")
	m.Name = "Tree"
	part(m, { Name = "Trunk", Size = Vector3.new(1.6, h, 1.6), CFrame = CFrame.new(x, y + h / 2, z), Color = opts.trunk or Color3.fromRGB(110, 75, 45), Material = Enum.Material.Wood })
	for i = 1, 3 do
		local s = rng:NextNumber(7, 10)
		part(m, { Name = "Leaves", Shape = Enum.PartType.Ball, Size = Vector3.new(s, s, s), CFrame = CFrame.new(x + rng:NextNumber(-2, 2), y + h + rng:NextNumber(-1, 2), z + rng:NextNumber(-2, 2)), Color = opts.leaves or Color3.fromRGB(60, 150 + i * 10, 60), Material = opts.leafMaterial or Enum.Material.Grass })
	end
	m.Parent = parent
end

function Props.mysticTree(parent, x, z)
	Props.tree(parent, x, z, { trunk = Color3.fromRGB(60, 40, 90), leaves = Color3.fromRGB(190, 120, 255), leafMaterial = Enum.Material.Neon })
end

function Props.palm(parent, x, z)
	local y = groundY(x, z)
	local m = Instance.new("Model")
	m.Name = "Palm"
	local h = rng:NextNumber(12, 18)
	local lean = CFrame.Angles(math.rad(rng:NextNumber(-10, 10)), 0, math.rad(rng:NextNumber(-10, 10)))
	local base = CFrame.new(x, y, z) * lean
	part(m, { Name = "Trunk", Size = Vector3.new(1.4, h, 1.4), CFrame = base * CFrame.new(0, h / 2, 0), Color = Color3.fromRGB(150, 110, 70), Material = Enum.Material.Wood })
	local top = base * CFrame.new(0, h, 0)
	for i = 0, 5 do
		part(m, { Name = "Leaf", Size = Vector3.new(1.5, 0.3, 9), CFrame = top * CFrame.Angles(0, math.rad(i * 60), 0) * CFrame.Angles(math.rad(20), 0, 0) * CFrame.new(0, 0, -4), Color = Color3.fromRGB(70, 170, 70), Material = Enum.Material.Grass })
	end
	part(m, { Name = "Coconut", Shape = Enum.PartType.Ball, Size = Vector3.new(1.4, 1.4, 1.4), CFrame = top * CFrame.new(0.6, -0.8, 0), Color = Color3.fromRGB(100, 70, 40) })
	m.Parent = parent
end

function Props.pine(parent, x, z)
	local y = groundY(x, z)
	local m = Instance.new("Model")
	m.Name = "Pine"
	part(m, { Name = "Trunk", Size = Vector3.new(1.4, 6, 1.4), CFrame = CFrame.new(x, y + 3, z), Color = Color3.fromRGB(90, 60, 40), Material = Enum.Material.Wood })
	for i = 0, 3 do
		local s = 9 - i * 2
		part(m, { Name = "Leaves", Size = Vector3.new(s, 3.5, s), CFrame = CFrame.new(x, y + 6 + i * 3, z) * CFrame.Angles(0, math.rad(i * 25), 0), Color = Color3.fromRGB(40, 100, 60), Material = Enum.Material.Grass })
		part(m, { Name = "Snow", Size = Vector3.new(s * 0.8, 0.6, s * 0.8), CFrame = CFrame.new(x, y + 7.9 + i * 3, z) * CFrame.Angles(0, math.rad(i * 25), 0), Color = Color3.fromRGB(245, 250, 255), Material = Enum.Material.Snow })
	end
	m.Parent = parent
end

function Props.bush(parent, x, z)
	local y = groundY(x, z)
	local s = rng:NextNumber(4, 6)
	part(parent, { Name = "Bush", Shape = Enum.PartType.Ball, Size = Vector3.new(s, s, s), CFrame = CFrame.new(x, y + s * 0.3, z), Color = Color3.fromRGB(50, 130, 50), Material = Enum.Material.Grass })
end

function Props.rock(parent, x, z, color, material)
	local y = groundY(x, z)
	local s = rng:NextNumber(3, 7)
	part(parent, { Name = "Rock", Size = Vector3.new(s, s * 0.7, s * 1.2), CFrame = CFrame.new(x, y + s * 0.25, z) * CFrame.Angles(rng:NextNumber(-0.4, 0.4), rng:NextNumber(0, 6), rng:NextNumber(-0.4, 0.4)), Color = color or Color3.fromRGB(120, 120, 125), Material = material or Enum.Material.Slate })
end

function Props.lavaRock(parent, x, z)
	Props.rock(parent, x, z, Color3.fromRGB(40, 35, 35), Enum.Material.Basalt)
	local y = groundY(x, z)
	part(parent, { Name = "LavaGlow", Size = Vector3.new(3, 0.4, 3), CFrame = CFrame.new(x + 3, y + 0.1, z), Color = Color3.fromRGB(255, 100, 20), Material = Enum.Material.Neon, CanCollide = false })
end

function Props.deadTree(parent, x, z)
	local y = groundY(x, z)
	local m = Instance.new("Model")
	m.Name = "DeadTree"
	part(m, { Name = "Trunk", Size = Vector3.new(1.2, 10, 1.2), CFrame = CFrame.new(x, y + 5, z), Color = Color3.fromRGB(45, 35, 30), Material = Enum.Material.Wood })
	for i = 1, 3 do
		part(m, { Name = "Branch", Size = Vector3.new(0.6, 5, 0.6), CFrame = CFrame.new(x, y + 6 + i, z) * CFrame.Angles(0, rng:NextNumber(0, 6), math.rad(50)) * CFrame.new(0, 2.5, 0), Color = Color3.fromRGB(45, 35, 30), Material = Enum.Material.Wood })
	end
	m.Parent = parent
end

function Props.cactus(parent, x, z)
	local y = groundY(x, z)
	local m = Instance.new("Model")
	m.Name = "Cactus"
	local h = rng:NextNumber(6, 10)
	local green = Color3.fromRGB(70, 140, 60)
	part(m, { Name = "Body", Size = Vector3.new(1.8, h, 1.8), CFrame = CFrame.new(x, y + h / 2, z), Color = green, Material = Enum.Material.Grass })
	part(m, { Name = "ArmL", Size = Vector3.new(2.5, 1.2, 1.2), CFrame = CFrame.new(x - 1.6, y + h * 0.55, z), Color = green, Material = Enum.Material.Grass })
	part(m, { Name = "ArmL2", Size = Vector3.new(1.2, 3, 1.2), CFrame = CFrame.new(x - 2.4, y + h * 0.55 + 1.5, z), Color = green, Material = Enum.Material.Grass })
	m.Parent = parent
end

function Props.ruin(parent, x, z)
	local y = groundY(x, z)
	for i = 1, 3 do
		local h = rng:NextNumber(4, 12)
		part(parent, { Name = "Pillar", Size = Vector3.new(2.5, h, 2.5), CFrame = CFrame.new(x + i * 5, y + h / 2 - 0.5, z), Color = Color3.fromRGB(215, 190, 140), Material = Enum.Material.Sandstone })
	end
end

function Props.iceSpike(parent, x, z)
	local y = groundY(x, z)
	local h = rng:NextNumber(6, 14)
	part(parent, { Name = "IceSpike", Size = Vector3.new(2.5, h, 2.5), CFrame = CFrame.new(x, y + h / 2 - 1, z) * CFrame.Angles(rng:NextNumber(-0.3, 0.3), rng:NextNumber(0, 6), rng:NextNumber(-0.3, 0.3)), Color = Color3.fromRGB(170, 220, 255), Material = Enum.Material.Ice, Transparency = 0.2 })
end

function Props.crystal(parent, x, z)
	local y = groundY(x, z)
	local colors = { Color3.fromRGB(190, 110, 255), Color3.fromRGB(110, 200, 255), Color3.fromRGB(255, 120, 220) }
	local color = colors[rng:NextInteger(1, #colors)]
	for i = 1, rng:NextInteger(2, 4) do
		local h = rng:NextNumber(4, 11)
		local p = part(parent, { Name = "Crystal", Size = Vector3.new(1.8, h, 1.8), CFrame = CFrame.new(x + rng:NextNumber(-2, 2), y + h / 2 - 1, z + rng:NextNumber(-2, 2)) * CFrame.Angles(rng:NextNumber(-0.4, 0.4), rng:NextNumber(0, 6), rng:NextNumber(-0.4, 0.4)), Color = color, Material = Enum.Material.Neon })
		if i == 1 then
			local light = Instance.new("PointLight")
			light.Color = color
			light.Range = 14
			light.Parent = p
		end
	end
end

function Props.firePillar(parent, x, z)
	local y = groundY(x, z)
	local h = rng:NextNumber(5, 9)
	local p = part(parent, { Name = "FirePillar", Size = Vector3.new(3, h, 3), CFrame = CFrame.new(x, y + h / 2, z), Color = Color3.fromRGB(40, 30, 30), Material = Enum.Material.Basalt })
	local fire = Instance.new("Fire")
	fire.Size = 8
	fire.Heat = 12
	fire.Parent = p
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 140, 40)
	light.Range = 18
	light.Parent = p
end

---------------------------------------------------------------- terrain
local function fillOcean()
	local size = Settings.MapSize
	local tile = 520
	local half = size / 2
	for x = -half, half - 1, tile do
		for z = -half, half - 1, tile do
			local cx, cz = x + tile / 2, z + tile / 2
			Terrain:FillBlock(CFrame.new(cx, SEA - 64, cz), Vector3.new(tile, 16, tile), Enum.Material.Sand)
			Terrain:FillBlock(CFrame.new(cx, SEA - 28, cz), Vector3.new(tile, 56, tile), Enum.Material.Water)
			task.wait()
		end
	end
end

local function fillIsland(zone)
	local c, R, theme = zone.Center, zone.IslandRadius, zone.Theme
	local bottom = SEA - 56
	-- anneaux successifs pour une pente douce : plage -> terre
	local rings = {
		{ R + 18, SEA + 2, theme.Beach },
		{ R + 8, TOP - 3, theme.Beach },
		{ R, TOP, theme.Ground },
	}
	for _, ring in ipairs(rings) do
		local radius, top, material = ring[1], ring[2], ring[3]
		local h = top - bottom
		Terrain:FillCylinder(CFrame.new(c.X, bottom + h / 2, c.Z), h, radius, material)
	end
	-- collines
	local hills = zone.Id == "Central" and 5 or 4
	for _ = 1, hills do
		local minD = zone.Id == "Central" and R * 0.6 or R * 0.25
		local x, z = randomPoint(c, minD, R * 0.75)
		local r = rng:NextNumber(R * 0.12, R * 0.22)
		Terrain:FillBall(Vector3.new(x, TOP - r * 0.5, z), r, theme.Hill)
	end
	-- volcan
	if zone.Volcano then
		for k = 0, 6 do
			local radius = R * 0.45 * (1 - k / 8)
			Terrain:FillCylinder(CFrame.new(c.X, TOP + k * 5 + 2.5, c.Z), 6, radius, Enum.Material.Basalt)
		end
		Terrain:FillCylinder(CFrame.new(c.X, TOP + 33, c.Z), 4, R * 0.1, Enum.Material.CrackedLava)
	end
	task.wait()
end

---------------------------------------------------------------- structures
local function buildDock(parent, center, dir, startDist, length)
	local right = Vector3.new(-dir.Z, 0, dir.X)
	local width = 10
	local deckY = SEA + 3
	local m = Instance.new("Model")
	m.Name = "Dock"
	local startPos = center + dir * startDist
	local mid = startPos + dir * (length / 2)
	part(m, { Name = "Deck", Size = Vector3.new(width, 1, length), CFrame = CFrame.lookAt(Vector3.new(mid.X, deckY, mid.Z), Vector3.new(mid.X, deckY, mid.Z) + dir), Color = Color3.fromRGB(140, 100, 60), Material = Enum.Material.WoodPlanks })
	for i = 0, length, 8 do
		for _, s in ipairs({ -1, 1 }) do
			local p = startPos + dir * i + right * s * (width / 2 - 0.5)
			part(m, { Name = "Post", Size = Vector3.new(1, 10, 1), CFrame = CFrame.new(p.X, deckY - 3.5, p.Z), Color = Color3.fromRGB(100, 70, 40), Material = Enum.Material.Wood })
		end
	end
	-- rampe entre la plage et le ponton
	local rampStart = center + dir * (startDist - 14)
	local rampTop = Vector3.new(startPos.X, deckY, startPos.Z)
	local rampBottom = Vector3.new(rampStart.X, groundY(rampStart.X, rampStart.Z) + 0.5, rampStart.Z)
	local rampMid = (rampTop + rampBottom) / 2
	part(m, { Name = "Ramp", Size = Vector3.new(width, 1, (rampTop - rampBottom).Magnitude + 1), CFrame = CFrame.lookAt(rampMid, rampTop), Color = Color3.fromRGB(140, 100, 60), Material = Enum.Material.WoodPlanks })
	m.Parent = parent
	return startPos + dir * length
end

local function buildShop(parent, shopId, name, color, position, faceTo)
	local m = Instance.new("Model")
	m.Name = "Shop_" .. shopId
	local y = groundY(position.X, position.Z)
	local base = CFrame.lookAt(Vector3.new(position.X, y, position.Z), Vector3.new(faceTo.X, y, faceTo.Z))

	part(m, { Name = "Floor", Size = Vector3.new(16, 1, 12), CFrame = base * CFrame.new(0, 0.5, 0), Color = Color3.fromRGB(150, 110, 70), Material = Enum.Material.WoodPlanks })
	for _, off in ipairs({ Vector3.new(-7.5, 0, -5.5), Vector3.new(7.5, 0, -5.5), Vector3.new(-7.5, 0, 5.5), Vector3.new(7.5, 0, 5.5) }) do
		part(m, { Name = "Post", Size = Vector3.new(1, 10, 1), CFrame = base * CFrame.new(off + Vector3.new(0, 5.5, 0)), Color = Color3.fromRGB(110, 75, 45), Material = Enum.Material.Wood })
	end
	part(m, { Name = "Roof", Size = Vector3.new(18, 1, 14), CFrame = base * CFrame.new(0, 11, 0) * CFrame.Angles(math.rad(-8), 0, 0), Color = color, Material = Enum.Material.Fabric })
	local counter = part(m, { Name = "Counter", Size = Vector3.new(12, 3.5, 2), CFrame = base * CFrame.new(0, 2.75, -3), Color = Color3.fromRGB(120, 85, 50), Material = Enum.Material.Wood })
	counter:SetAttribute("ShopId", shopId)

	-- PNJ simple
	local npcBase = base * CFrame.new(0, 1, 1.5)
	part(m, { Name = "NpcLegs", Size = Vector3.new(2, 2, 1), CFrame = npcBase * CFrame.new(0, 1, 0), Color = Color3.fromRGB(40, 60, 120) })
	part(m, { Name = "NpcTorso", Size = Vector3.new(2, 2, 1), CFrame = npcBase * CFrame.new(0, 3, 0), Color = color })
	local head = part(m, { Name = "NpcHead", Size = Vector3.new(1.2, 1.2, 1.2), CFrame = npcBase * CFrame.new(0, 4.6, 0), Color = Color3.fromRGB(255, 205, 160) })
	local face = Instance.new("Decal")
	face.Texture = "rbxasset://textures/face.png"
	face.Face = Enum.NormalId.Front
	face.Parent = head

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Parler"
	prompt.ObjectText = name
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 14
	prompt.RequiresLineOfSight = false
	prompt.Parent = counter

	label(counter, name, Color3.fromRGB(255, 240, 180), Vector3.new(0, 10, 0), 150)
	m.Parent = parent
end

local function zoneSign(parent, zone, position)
	local y = groundY(position.X, position.Z)
	local post = part(parent, { Name = "ZoneSign", Size = Vector3.new(1, 8, 1), CFrame = CFrame.new(position.X, y + 4, position.Z), Color = Color3.fromRGB(110, 75, 45), Material = Enum.Material.Wood })
	local text = zone.Name .. (zone.Level > 1 and ("\nNiveau " .. zone.Level) or "")
	local gui = label(post, text, zone.Color, Vector3.new(0, 7, 0), 220)
	gui.Size = UDim2.fromOffset(300, 80)
end

local function marker(parent, name, position, attrName, attrValue)
	local p = part(parent, { Name = name, Size = Vector3.new(2, 1, 2), CFrame = CFrame.new(position), Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false })
	p:SetAttribute(attrName, attrValue)
	return p
end

---------------------------------------------------------------- île centrale
local SHOPS = {
	{ "Sell", "Vendeur de Poissons", Color3.fromRGB(60, 170, 90) },
	{ "Rods", "Cannes à Pêche", Color3.fromRGB(60, 130, 220) },
	{ "Baits", "Appâts", Color3.fromRGB(220, 140, 60) },
	{ "Weapons", "Armurerie", Color3.fromRGB(200, 60, 60) },
	{ "Rebirth", "Autel de Renaissance", Color3.fromRGB(170, 90, 230) },
	{ "Travel", "Capitaine du Port", Color3.fromRGB(240, 200, 60) },
}

local function buildCentral(zone)
	local c = zone.Center
	local f = folder("Central", map)
	-- place pavée
	Terrain:FillCylinder(CFrame.new(c.X, TOP - 2, c.Z), 4, 80, Enum.Material.Pavement)

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Spawn"
	spawn.Anchored = true
	spawn.Size = Vector3.new(12, 1, 12)
	spawn.CFrame = CFrame.new(c.X, TOP + 0.5, c.Z)
	spawn.Color = Color3.fromRGB(80, 180, 255)
	spawn.Material = Enum.Material.Neon
	spawn.Duration = 0
	spawn.Parent = f
	marker(f, "SpawnMarker", Vector3.new(c.X, TOP + 1, c.Z), "SpawnZone", "Central")

	-- fontaine décorative
	part(f, { Name = "FountainBase", Shape = Enum.PartType.Cylinder, Size = Vector3.new(2, 18, 18), CFrame = CFrame.new(c.X, TOP + 1, c.Z + 28) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(200, 200, 210), Material = Enum.Material.Marble })
	part(f, { Name = "FountainWater", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.5, 15, 15), CFrame = CFrame.new(c.X, TOP + 2, c.Z + 28) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(80, 170, 255), Material = Enum.Material.Glass, Transparency = 0.3, CanCollide = false })

	-- boutiques en cercle autour de la place
	local shopsFolder = folder("Shops", f)
	for i, shop in ipairs(SHOPS) do
		local a = math.rad(-90 + (i - 1) * (360 / #SHOPS) + 30)
		local pos = c + Vector3.new(math.cos(a), 0, math.sin(a)) * 58
		buildShop(shopsFolder, shop[1], shop[2], shop[3], pos, c)
	end

	-- pontons de pêche (entre les îles thématiques)
	for _, deg in ipairs({ 30, 150, 270 }) do
		local dir = Vector3.new(math.cos(math.rad(deg)), 0, math.sin(math.rad(deg)))
		buildDock(f, c, dir, zone.IslandRadius + 12, DOCK_LENGTH)
	end
	zoneSign(f, zone, c + Vector3.new(0, 0, -30))
end

---------------------------------------------------------------- îles thématiques
local function buildThemedIsland(zone)
	local c = zone.Center
	local f = folder(zone.Id, map)
	local R = zone.IslandRadius
	local dir = (Vector3.new(0, 0, 0) - Vector3.new(c.X, 0, c.Z)).Unit -- ponton tourné vers l'île centrale

	local dockEnd = buildDock(f, c, dir, R + 12, DOCK_LENGTH)
	local spawnPos = c + dir * (R - 18)
	marker(f, "SpawnMarker", Vector3.new(spawnPos.X, groundY(spawnPos.X, spawnPos.Z) + 1, spawnPos.Z), "SpawnZone", zone.Id)
	local anchor = dockEnd + dir * 30
	marker(f, "BossAnchor", Vector3.new(anchor.X, SEA, anchor.Z), "BossZone", zone.Id)
	zoneSign(f, zone, c + dir * (R - 6) + Vector3.new(-dir.Z, 0, dir.X) * 8)

	if zone.Volcano then
		local crater = part(f, { Name = "Lava", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, R * 0.18, R * 0.18), CFrame = CFrame.new(c.X, TOP + 35, c.Z) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(255, 90, 20), Material = Enum.Material.Neon })
		local fire = Instance.new("Fire")
		fire.Size = 25
		fire.Heat = 25
		fire.Parent = crater
		local smoke = Instance.new("Smoke")
		smoke.Size = 30
		smoke.Opacity = 0.2
		smoke.RiseVelocity = 8
		smoke.Parent = crater
	end
end

---------------------------------------------------------------- décoration
local function decorate(zone)
	local f = map:FindFirstChild(zone.Id)
	local props = folder("Props", f)
	local c, R = zone.Center, zone.IslandRadius
	local minD = zone.Id == "Central" and 90 or (zone.Volcano and R * 0.5 or 10)
	local dockDir = zone.Id ~= "Central" and (Vector3.new(0, 0, 0) - Vector3.new(c.X, 0, c.Z)).Unit
	for propName, count in pairs(zone.Theme.Props) do
		local fn = Props[propName]
		for _ = 1, count do
			local x, z = randomPoint(c, minD, R * 0.9)
			-- pas de décor sur le chemin du ponton
			local blocked = false
			if dockDir then
				local rel = Vector3.new(x - c.X, 0, z - c.Z)
				blocked = rel.Unit:Dot(dockDir) > 0.92
			end
			if fn and not blocked then
				fn(props, x, z)
			end
		end
	end
end

---------------------------------------------------------------- ambiance
local function setupLighting()
	Lighting.ClockTime = 14
	Lighting.Brightness = 2.5
	Lighting.OutdoorAmbient = Color3.fromRGB(140, 140, 150)
	Lighting.GlobalShadows = true
	if not Lighting:FindFirstChildOfClass("Atmosphere") then
		local atm = Instance.new("Atmosphere")
		atm.Density = 0.3
		atm.Haze = 1
		atm.Color = Color3.fromRGB(200, 225, 255)
		atm.Parent = Lighting
	end
	Terrain.WaterColor = Color3.fromRGB(30, 140, 190)
	Terrain.WaterTransparency = 0.6
	Terrain.WaterWaveSize = 0.2
	Terrain.WaterWaveSpeed = 8
	Terrain.WaterReflectance = 0.5
end

---------------------------------------------------------------- lecture des points
local function collectPoints()
	for _, d in ipairs(map:GetDescendants()) do
		if d:IsA("BasePart") then
			local shopId = d:GetAttribute("ShopId")
			if shopId then
				MapBuilder.Points.Shops[shopId] = { Position = d.Position, Prompt = d:FindFirstChildOfClass("ProximityPrompt") }
			end
			local spawnZone = d:GetAttribute("SpawnZone")
			if spawnZone then
				MapBuilder.Points.Spawns[spawnZone] = d.Position
			end
			local bossZone = d:GetAttribute("BossZone")
			if bossZone then
				MapBuilder.Points.BossAnchors[bossZone] = d.Position
			end
		end
	end
end

function MapBuilder.Build()
	map = workspace:FindFirstChild("Map")
	if map and map:GetAttribute("Generated") then
		collectPoints()
		return
	end
	local t0 = os.clock()
	map = Instance.new("Model")
	map.Name = "Map"
	map.Parent = workspace

	setupLighting()
	fillOcean()
	for _, zoneId in ipairs(Zones.Order) do
		local zone = Zones.Get(zoneId)
		if zone.Center then
			fillIsland(zone)
		end
	end
	for _, zoneId in ipairs(Zones.Order) do
		local zone = Zones.Get(zoneId)
		if zoneId == "Central" then
			buildCentral(zone)
		elseif zone.Center then
			buildThemedIsland(zone)
		end
	end
	for _, zoneId in ipairs(Zones.Order) do
		local zone = Zones.Get(zoneId)
		if zone.Center then
			decorate(zone)
		end
	end
	map:SetAttribute("Generated", true)
	collectPoints()
	print(string.format("[MapBuilder] Carte générée en %.1fs", os.clock() - t0))
end

return MapBuilder
