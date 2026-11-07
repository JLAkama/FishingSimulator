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
				local r = R * rng:NextNumber(0.07, 0.15)
				local p = c + dir * d
				Terrain:FillBall(Vector3.new(p.X, TOP - r * 0.45, p.Z), r, theme.Hill)
				break
			end
		end
	end
	-- falaises rocheuses sur les bords
	for _ = 1, 4 do
		local a = rng:NextNumber(0, math.pi * 2)
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		if dir:Dot(avoid) < 0.5 then
			local p = c + dir * R * 0.92
			Terrain:FillBlock(CFrame.lookAt(Vector3.new(p.X, TOP + 2, p.Z), Vector3.new(c.X, TOP + 2, c.Z)) * CFrame.Angles(rng:NextNumber(-0.2, 0.2), 0, rng:NextNumber(-0.2, 0.2)), Vector3.new(rng:NextNumber(30, 55), rng:NextNumber(16, 26), rng:NextNumber(14, 22)), theme.Cliff)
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

function MapBuilder.Build()
	map = workspace:FindFirstChild("Map")
	if map and map:GetAttribute("Generated") then
		collectPoints()
		ReplicatedStorage:SetAttribute("MapReady", true)
		return
	end
	local t0 = os.clock()
	map = Instance.new("Model")
	map.Name = "Map"
	map.Parent = workspace

	step("Ambiance", setupLighting)
	step("Océan", fillOcean)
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
			end)
			task.wait()
		end
	end
	step("Décor de l'océan", function()
		Landmarks.Ocean(Zones.List, Build.Folder("Ocean", map), Settings.MapSize)
	end)

	map:SetAttribute("Generated", true)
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
