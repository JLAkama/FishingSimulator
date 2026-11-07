--[[
	Génération de la carte (disposition de la "World Map") :
	  - Grand océan de Settings.MapSize studs (eau Terrain) avec bouées, bateaux, serpents de mer, îlots
	  - Île Principale (grande, au centre) : place, boutiques, village, marché, phare, PORT
	  - 6 îles thématiques : Jungle, Désertique, Gobelin/Pirate, Enneigée, Volcanique, Abysses

	Modules : Build (outils), Nature (végétation), Structures (bâtiments), Landmarks (contenu des îles).

	Pour figer la carte et la retoucher à la main : lance le jeu en Studio, copie Workspace.Map
	et sauvegarde le Terrain, puis colle-les dans la place. Si Workspace.Map a l'attribut
	Generated = true, la génération est ignorée et les points sont relus depuis la carte.
]]
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = ReplicatedStorage:WaitForChild("Shared").Config
local Settings = require(Config.Settings)
local Zones = require(Config.Zones)

local Build = require(script.Parent.Build)
local Landmarks = require(script.Parent.Landmarks)

local MapBuilder = {}

MapBuilder.Points = {
	Shops = {}, -- [shopId] = { Position = Vector3, Prompt = ProximityPrompt }
	Spawns = {}, -- [zoneId] = Vector3
	BossAnchors = {}, -- [zoneId] = Vector3
	BoatPosts = {}, -- { { Position, Spawn, Dir, Prompt } } panneaux "Appeler mon bateau"
	Chests = {}, -- { { Id, Zone, Tier, Position, Prompt } } coffres au trésor
}

local Terrain = workspace.Terrain
local SEA, TOP = Build.SEA, Build.TOP
local rng = Build.rng
local map

local function cyl(pos, radius, bottom, top, material)
	local h = top - bottom
	Terrain:FillCylinder(CFrame.new(pos.X, bottom + h / 2, pos.Z), h, radius, material)
end

---------------------------------------------------------------- océan
local function fillOcean()
	local size = Settings.MapSize
	local tile = 600
	local half = size / 2
	for x = -half, half - 1, tile do
		for z = -half, half - 1, tile do
			local cx, cz = x + tile / 2, z + tile / 2
			Terrain:FillBlock(CFrame.new(cx, SEA - 40, cz), Vector3.new(tile, 8, tile), Enum.Material.Sand)
			Terrain:FillBlock(CFrame.new(cx, SEA - 18, cz), Vector3.new(tile, 36, tile), Enum.Material.Water)
		end
		task.wait()
	end
end

---------------------------------------------------------------- limite de la carte
-- Chaîne de montagnes tout autour de l'océan + mur invisible juste devant (impossible
-- d'escalader, de sauter ou de passer en bateau)
local function buildBoundary()
	local R0 = Settings.BoundaryRadius
	local rngB = Random.new(77)
	local n = math.floor(2 * math.pi * R0 / 105)
	for i = 0, n - 1 do
		local a = i / n * math.pi * 2 + rngB:NextNumber(-0.01, 0.01)
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local r = rngB:NextNumber(85, 140)
		local p = dir * (R0 + r * 0.5 + rngB:NextNumber(0, 40))
		-- massif rocheux
		Terrain:FillBall(Vector3.new(p.X, SEA - r * 0.2, p.Z), r, Enum.Material.Rock)
		-- crête en ardoise
		local r2 = r * rngB:NextNumber(0.45, 0.62)
		local top = Vector3.new(p.X, SEA + r * 0.55, p.Z) + dir * rngB:NextNumber(-10, 25)
		Terrain:FillBall(top, r2, Enum.Material.Slate)
		-- sommet enneigé
		Terrain:FillBall(top + Vector3.new(0, r2 * 0.72, 0), r2 * 0.42, Enum.Material.Snow)
		-- second rang de pics derrière, plus hauts
		if i % 2 == 0 then
			local back = dir * (R0 + r * 1.3 + 60)
			Terrain:FillBall(Vector3.new(back.X, SEA + r * 0.5, back.Z), r * 0.8, Enum.Material.Rock)
			Terrain:FillBall(Vector3.new(back.X, SEA + r * 1.15, back.Z), r * 0.35, Enum.Material.Snow)
		end
		if i % 3 == 0 then
			task.wait()
		end
	end

	-- mur invisible (polygone de 120 côtés) devant le pied des montagnes
	local wallFolder = Instance.new("Folder")
	wallFolder.Name = "Boundary"
	wallFolder.Parent = map
	local segs = 120
	local wr = R0 - 80
	local segLen = 2 * math.pi * wr / segs + 8
	for i = 0, segs - 1 do
		local a = (i + 0.5) / segs * math.pi * 2
		local pos = Vector3.new(math.cos(a) * wr, SEA + 300, math.sin(a) * wr)
		local wall = Instance.new("Part")
		wall.Name = "InvisibleWall"
		wall.Anchored = true
		wall.CanCollide = true
		wall.CanQuery = false
		wall.CanTouch = false
		wall.Transparency = 1
		wall.Size = Vector3.new(segLen, 700, 8)
		wall.CFrame = CFrame.lookAt(pos, Vector3.new(0, pos.Y, 0))
		wall.Parent = wallFolder
	end
end

---------------------------------------------------------------- îles
local function islandLobes(zone)
	local c, R = zone.Center, zone.IslandRadius
	local seed = rng:NextNumber(0, 1000)
	local lobes = { { Pos = c, R = R * 0.8 } }
	local n = 24
	for i = 1, n do
		local a = i / n * math.pi * 2 + rng:NextNumber(-0.08, 0.08)
		local noise = math.noise(seed, i * 0.45)
		local d = R * (0.62 + noise * 0.25)
		local r = R * (0.36 + noise * 0.1)
		table.insert(lobes, { Pos = c + Vector3.new(math.cos(a) * d, 0, math.sin(a) * d), R = r })
	end
	return lobes
end

local function avoidDir(zone)
	if zone.Id == "Central" then
		local a = math.rad(135) -- port
		return Vector3.new(math.cos(a), 0, math.sin(a))
	end
	return (Vector3.new(0, 0, 0) - Vector3.new(zone.Center.X, 0, zone.Center.Z)).Unit -- ponton
end

local function fillIsland(zone)
	local theme = zone.Theme
	local c, R = zone.Center, zone.IslandRadius
	local bottom = SEA - 40
	local lobes = islandLobes(zone)
	-- pente douce : hauts-fonds -> plage -> herbe, par petites marches que le terrain lisse
	local steps = {
		{ 34, SEA - 3, theme.Beach },
		{ 27, SEA + 0.5, theme.Beach },
		{ 20, SEA + 2, theme.Beach },
		{ 14, SEA + 3.5, theme.Beach },
		{ 8, TOP - 2.5, theme.Beach },
		{ 4, TOP - 1, theme.Ground },
		{ 0, TOP, theme.Ground },
	}
	for _, s in ipairs(steps) do
		for _, l in ipairs(lobes) do
			cyl(l.Pos, l.R + s[1], bottom, s[2], s[3])
		end
		task.wait()
	end
	task.wait()

	local avoid = avoidDir(zone)
	-- collines
	local hills = math.floor(R / 35)
	for _ = 1, hills do
		for _ = 1, 10 do
			local a = rng:NextNumber(0, math.pi * 2)
			local dir = Vector3.new(math.cos(a), 0, math.sin(a))
			local minD = zone.Id == "Central" and 0.5 or 0.3
			local d = R * rng:NextNumber(minD, 0.78)
			if dir:Dot(avoid) < 0.75 then
				local r = R * rng:NextNumber(0.1, 0.18)
				local p = c + dir * d
				-- collines douces : seule une calotte basse dépasse du sol (pas de « monts » abrupts)
				Terrain:FillBall(Vector3.new(p.X, TOP - r * 0.85, p.Z), r, theme.Hill)
				break
			end
		end
	end
	-- cône du volcan
	if zone.Id == "Volcano" then
		for k = 0, 10 do
			local radius = R * 0.55 * (1 - k / 11)
			Terrain:FillCylinder(CFrame.new(c.X, TOP + k * 10 + 5, c.Z), 10, radius, k % 3 == 2 and Enum.Material.Rock or Enum.Material.Basalt)
			task.wait()
		end
	end
	task.wait()
end

---------------------------------------------------------------- ambiance
local function setupLighting()
	Lighting.ClockTime = 14.5
	Lighting.Brightness = 2.6
	Lighting.OutdoorAmbient = Color3.fromRGB(140, 140, 155)
	Lighting.GlobalShadows = true
	Lighting.EnvironmentDiffuseScale = 0.5
	Lighting.EnvironmentSpecularScale = 0.5
	if not Lighting:FindFirstChildOfClass("Atmosphere") then
		local atm = Instance.new("Atmosphere")
		atm.Density = 0.28
		atm.Offset = 0.1
		atm.Haze = 1.2
		atm.Glare = 0.3
		atm.Color = Color3.fromRGB(200, 225, 255)
		atm.Decay = Color3.fromRGB(110, 150, 200)
		atm.Parent = Lighting
	end
	if not Lighting:FindFirstChildOfClass("BloomEffect") then
		local bloom = Instance.new("BloomEffect")
		bloom.Intensity = 0.6
		bloom.Size = 30
		bloom.Threshold = 1.6
		bloom.Parent = Lighting
	end
	if not Lighting:FindFirstChildOfClass("ColorCorrectionEffect") then
		local cc = Instance.new("ColorCorrectionEffect")
		cc.Saturation = 0.15
		cc.Contrast = 0.05
		cc.Parent = Lighting
	end
	if not Lighting:FindFirstChildOfClass("SunRaysEffect") then
		local rays = Instance.new("SunRaysEffect")
		rays.Intensity = 0.05
		rays.Parent = Lighting
	end
	Terrain.WaterColor = Color3.fromRGB(25, 150, 200)
	Terrain.WaterTransparency = 0.55
	Terrain.WaterWaveSize = 0.25
	Terrain.WaterWaveSpeed = 9
	Terrain.WaterReflectance = 0.6
	Terrain.Decoration = true -- herbe animée
	Terrain:SetMaterialColor(Enum.Material.Grass, Color3.fromRGB(95, 175, 70))
	Terrain:SetMaterialColor(Enum.Material.LeafyGrass, Color3.fromRGB(70, 150, 55))
	Terrain:SetMaterialColor(Enum.Material.Sand, Color3.fromRGB(235, 210, 150))
	Terrain:SetMaterialColor(Enum.Material.Slate, Color3.fromRGB(80, 85, 100))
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
			local chestId = d:GetAttribute("ChestId")
			if chestId then
				table.insert(MapBuilder.Points.Chests, { Id = chestId, Zone = d:GetAttribute("ChestZone"), Tier = d:GetAttribute("ChestTier"), Position = d.Position, Prompt = d:FindFirstChildOfClass("ProximityPrompt") })
			end
			local boatSpawn = d:GetAttribute("BoatSpawn")
			if boatSpawn then
				table.insert(MapBuilder.Points.BoatPosts, { Position = d.Position, Spawn = boatSpawn, Dir = d:GetAttribute("BoatDir") or Vector3.new(0, 0, -1), Prompt = d:FindFirstChildOfClass("ProximityPrompt") })
			end
		end
	end
end

local function step(name, fn)
	local t0 = os.clock()
	local ok, err = pcall(fn)
	if not ok then
		warn("[MapBuilder] Erreur pendant '" .. name .. "' : " .. tostring(err))
	else
		print(string.format("[MapBuilder] %s (%.1fs)", name, os.clock() - t0))
	end
end

-- À augmenter quand la génération change : une carte sauvegardée plus ancienne est refaite
MapBuilder.VERSION = 4

function MapBuilder.Build()
	map = workspace:FindFirstChild("Map")
	if map and map:GetAttribute("Generated") then
		if map:GetAttribute("MapVersion") == MapBuilder.VERSION then
			collectPoints()
			ReplicatedStorage:SetAttribute("MapReady", true)
			return
		end
		-- ancienne carte (sauvegardée dans la place) : on efface tout et on régénère
		warn("[MapBuilder] Carte sauvegardée obsolète (version " .. tostring(map:GetAttribute("MapVersion")) .. ") : régénération")
		map:Destroy()
		Terrain:Clear()
	end
	local t0 = os.clock()
	map = Instance.new("Model")
	map.Name = "Map"
	map.Parent = workspace

	step("Ambiance", setupLighting)
	step("Océan", fillOcean)
	step("Chaîne de montagnes (limite de la carte)", buildBoundary)
	for _, zoneId in ipairs(Zones.Order) do
		local zone = Zones.Get(zoneId)
		if zone.Center then
			step("Terrain " .. zone.Name, function()
				fillIsland(zone)
			end)
		end
	end
	for _, zoneId in ipairs(Zones.Order) do
		local zone = Zones.Get(zoneId)
		local builder = Landmarks[zoneId]
		if zone.Center and builder then
			local folder = Build.Folder(zoneId, map)
			step("Décor " .. zone.Name, function()
				builder(zone, folder)
				Landmarks.Chests(zone, folder)
			end)
			task.wait()
		end
	end
	step("Décor de l'océan", function()
		Landmarks.Ocean(Zones.List, Build.Folder("Ocean", map), (Settings.BoundaryRadius - 250) * 2)
	end)

	-- le bassin du port est creusé EN DERNIER : aucune autre étape ne peut le reboucher
	step("Bassin du port", function()
		Landmarks.CarvePort()
	end)

	map:SetAttribute("Generated", true)
	map:SetAttribute("MapVersion", MapBuilder.VERSION)
	collectPoints()
	local parts = 0
	for _, d in ipairs(map:GetDescendants()) do
		if d:IsA("BasePart") then
			parts += 1
		end
	end
	print(string.format("[MapBuilder] Carte générée en %.1fs (%d parts)", os.clock() - t0, parts))
	ReplicatedStorage:SetAttribute("MapReady", true)
end

return MapBuilder
