-- Contenu de chaque île (port, village, monuments, végétation) + décor de l'océan
local Build = require(script.Parent.Build)
local Nature = require(script.Parent.Nature)
local S = require(script.Parent.Structures)
local R, RI, Pick = Build.R, Build.RI, Build.Pick
local C = Build.Colors
local M = Enum.Material

local Terrain = workspace.Terrain
local SEA, TOP = Build.SEA, Build.TOP
local UP = Vector3.new(0, 1, 0)

local Landmarks = {}
---------------------------------------------------------------- BASSIN DU PORT
local portFrame -- repère du port (rempli par port())

-- Creuse le bassin du port : appelé par MapBuilder APRÈS tout le reste de la génération.
-- Double méthode (petits blocs alignés + cylindres) puis vérification par rayon.
function Landmarks.CarvePort()
	local P = portFrame
	if not P then
		warn("[Landmarks] Port introuvable : bassin non creusé")
		return
	end
	for lx = -70, 70, 10 do
		for lz = 6, -112, -10 do
			local p = (P * CFrame.new(lx, 0, lz)).Position
			-- vider la terre au-dessus du niveau de la mer
			Terrain:FillBlock(CFrame.new(p.X, SEA + 30, p.Z), Vector3.new(12, 60, 12), M.Air)
			Terrain:FillCylinder(CFrame.new(p.X, SEA + 30, p.Z), 60, 8, M.Air)
			-- remplir d'eau jusqu'au fond
			Terrain:FillBlock(CFrame.new(p.X, SEA - 18, p.Z), Vector3.new(12, 36, 12), M.Water)
			-- fond de sable
			Terrain:FillBlock(CFrame.new(p.X, SEA - 38, p.Z), Vector3.new(12, 4, 12), M.Sand)
		end
		task.wait()
	end
	-- vérification au centre du bassin
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { Terrain }
	params.IgnoreWater = false
	local center = (P * CFrame.new(0, 0, -50)).Position
	local hit = workspace:Raycast(center + Vector3.new(0, 40, 0), Vector3.new(0, -80, 0), params)
	print("[Landmarks] Bassin du port :", hit and hit.Material.Name or "rien", hit and math.floor(hit.Position.Y) or "")
end


local function dirAngle(deg)
	local a = math.rad(deg)
	return Vector3.new(math.cos(a), 0, math.sin(a))
end

local function marker(parent, name, pos, attr, value)
	local p = Build.Box(parent, Vector3.new(2, 1, 2), CFrame.new(pos), Color3.new(), nil, { Name = name, Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false })
	p:SetAttribute(attr, value)
	return p
end

local function groundPos(v)
	return Vector3.new(v.X, Build.Ground(v.X, v.Z), v.Z)
end

-- Chemin pavé (terrain) entre deux points
local function path(a, b, width, material)
	local mid = (a + b) / 2
	local len = (Vector3.new(b.X, 0, b.Z) - Vector3.new(a.X, 0, a.Z)).Magnitude
	Terrain:FillBlock(CFrame.lookAt(Vector3.new(mid.X, TOP - 1, mid.Z), Vector3.new(b.X, TOP - 1, b.Z)), Vector3.new(width or 14, 2, len), material or M.Cobblestone)
	for t = 0, 1, 0.1 do
		local p = a:Lerp(b, t)
		Build.Reserve(p, (width or 14) * 0.8)
	end
end

-- Disperse des décors sur une île : list = { { fn, count }, ... }
local function scatter(parent, zone, list, minD, maxD)
	for _, item in ipairs(list) do
		local fn, count = item[1], item[2]
		for _ = 1, count do
			local x, z = Build.RandomLand(zone.Center, minD or 0, maxD or zone.IslandRadius * 1.05)
			if x then
				fn(parent, x, z)
				Build.Reserve(Vector3.new(x, 0, z), item[3] or 4)
			end
		end
		task.wait()
	end
end

local function fireflies(parent, zone, count, color)
	for _ = 1, count do
		local x, z = Build.RandomLand(zone.Center, 0, zone.IslandRadius)
		if x then
			Build.Emitter(parent, Vector3.new(x, Build.Ground(x, z) + 6, z), Vector3.new(30, 8, 30), { Color = color or Color3.fromRGB(220, 255, 120), Size = 0.35, Rate = 6, Life = 4, Speed = 0.8 })
		end
	end
end

-- Ponton + arche + spawn + ancre de boss, communs à toutes les îles thématiques
local function arrival(zone, f, archColor, archMaterial)
	local c = zone.Center
	local dir = (Vector3.new(0, 0, 0) - Vector3.new(c.X, 0, c.Z)).Unit
	local shore = Build.FindShore(c, dir, zone.IslandRadius * 0.4, zone.IslandRadius * 1.6)
	local dockStart = c + dir * (shore - 4)
	local dockEnd = S.Dock(f, dockStart, dir, 64, 14)
	marker(f, "BossAnchor", Vector3.new(dockEnd.X, SEA, dockEnd.Z) + dir * 34, "BossZone", zone.Id)
	local spawnPos = c + dir * (shore - 34)
	marker(f, "SpawnMarker", groundPos(spawnPos) + UP * 3, "SpawnZone", zone.Id)
	local archPos = groundPos(c + dir * (shore - 16))
	S.Arch(f, CFrame.lookAt(archPos, archPos + dir), zone.Name .. "  •  Niv. " .. zone.Level, archColor or zone.Color, archMaterial)
	path(c + dir * (shore - 70), c + dir * shore, 14, M.Ground)
	Build.Reserve(spawnPos, 22)
	local right = Vector3.new(-dir.Z, 0, dir.X)
	for _, side in ipairs({ -1, 1 }) do
		S.Lamp(f, groundPos(c + dir * (shore - 26) + right * side * 10))
	end
	-- panneau bateaux : le bateau apparaît à côté du ponton, tourné vers l'île principale
	local boatSpawn = dockEnd - dir * 20 + right * 16
	S.BoatPost(f, groundPos(c + dir * (shore - 8) + right * 10), Vector3.new(boatSpawn.X, SEA, boatSpawn.Z), dir)
	return dir, shore
end

---------------------------------------------------------------- ÎLE PRINCIPALE
local SHOP_SLOTS = {
	{ "Sell", "Vendeur de Poissons", 135 },
	{ "Weapons", "Armurerie", 200 },
	{ "Rods", "Cannes à Pêche", 20 },
	{ "Baits", "Appâts", 75 },
}

local function rebirthAltar(f, cf)
	local m = Build.Model("Shop_Rebirth", f)
	local purple = Color3.fromRGB(170, 90, 255)
	for i = 0, 2 do
		Build.VCyl(m, 1.2, 40 - i * 6, (cf * CFrame.new(0, 0.6 + i * 1.2, 0)).Position, Color3.fromRGB(225, 220, 235), M.Marble)
	end
	for k = 0, 5 do
		local a = k / 6 * math.pi * 2
		local p = (cf * CFrame.new(math.cos(a) * 15, 3.6, math.sin(a) * 15)).Position
		S.Column(m, p, 14, { color = Color3.fromRGB(230, 225, 240), material = M.Marble, glow = purple })
		Nature.Crystals(m, p.X, p.Z, purple, 0.5)
	end
	local altar = Build.Box(m, Vector3.new(10, 4, 5), cf * CFrame.new(0, 5.6, -4), Color3.fromRGB(70, 50, 100), M.Marble)
	altar:SetAttribute("ShopId", "Rebirth")
	local orb = Build.Ball(m, 5, (cf * CFrame.new(0, 14, 2)).Position, purple, M.Neon)
	Build.Light(orb, purple, 40, 3)
	Build.Particles(orb, { Color = purple, Size = 0.5, Rate = 25, Life = 2.5, Speed = 2 })
	for k = 0, 11 do
		local a = k / 12 * math.pi * 2
		Build.Box(m, Vector3.new(1.2, 0.2, 2.4), cf * CFrame.new(math.cos(a) * 10, 3.65, math.sin(a) * 10) * CFrame.Angles(0, -a, 0), purple, M.Neon)
	end
	S.NPC(m, cf * CFrame.new(0, 3.6, 0), { shirt = Color3.fromRGB(90, 50, 160), pants = Color3.fromRGB(50, 30, 90), hat = "wizard" })
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Parler"
	prompt.ObjectText = "Autel de Renaissance"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 16
	prompt.RequiresLineOfSight = false
	prompt.Parent = altar
	Build.Label(altar, "Autel de Renaissance", Color3.fromRGB(220, 180, 255), Vector3.new(0, 16, 0), 160)
end

local function port(zone, f)
	local c = zone.Center
	local dir = dirAngle(135) -- sud-ouest
	local right = Vector3.new(-dir.Z, 0, dir.X)
	local shore = Build.FindShore(c, dir, zone.IslandRadius * 0.6, zone.IslandRadius * 1.5)
	local origin = c + dir * (shore - 60)
	local P = CFrame.lookAt(Vector3.new(origin.X, SEA, origin.Z), Vector3.new(origin.X, SEA, origin.Z) + dir)
	local pf = Build.Folder("Port", f)

	-- le bassin est creusé à la toute fin de la génération (Landmarks.CarvePort)
	portFrame = P
	-- quais en pierre
	local wallH = TOP - SEA + 8
	Build.Box(pf, Vector3.new(158, wallH, 6), P * CFrame.new(0, TOP - wallH / 2, 3), C.DarkStone, M.Cobblestone)
	for _, sx in ipairs({ -1, 1 }) do
		Build.Box(pf, Vector3.new(6, wallH, 118), P * CFrame.new(sx * 78, TOP - wallH / 2, -53), C.DarkStone, M.Cobblestone)
		for z = 0, 110, 14 do
			Build.VCyl(pf, 2, 1.6, (P * CFrame.new(sx * 78, TOP + 1, -z)).Position, C.Iron, M.Metal)
		end
		S.Lantern(pf, P * CFrame.new(sx * 78, TOP + 4, -112))
		Build.Box(pf, Vector3.new(1, 5, 1), P * CFrame.new(sx * 78, TOP + 2.5, -112), C.Iron, M.Metal)
	end
	-- esplanade en bois derrière le quai
	Build.Box(pf, Vector3.new(170, 1, 30), P * CFrame.new(0, TOP + 0.3, 20), C.Wood, M.WoodPlanks)

	-- jetées
	for _, x in ipairs({ -35, 35 }) do
		S.Dock(pf, (P * CFrame.new(x, 0, 0)).Position, dir, 150, 12, TOP + 0.4)
	end
	-- navires
	S.Ship(pf, P * CFrame.new(0, SEA + 1.5, -70), { scale = 1, sail = Color3.fromRGB(245, 240, 225) })
	S.Rowboat(pf, P * CFrame.new(-57, SEA + 0.6, -30) * CFrame.Angles(0, 0.2, 0))
	S.Rowboat(pf, P * CFrame.new(57, SEA + 0.6, -45) * CFrame.Angles(0, -0.3, 0))
	S.Rowboat(pf, P * CFrame.new(-55, SEA + 0.6, -85) * CFrame.Angles(0, 3.1, 0))
	S.Ship(pf, P * CFrame.new(-20, SEA + 1.5, -210) * CFrame.Angles(0, math.rad(70), 0), { scale = 1.2, sail = Color3.fromRGB(220, 60, 50), hull = Color3.fromRGB(70, 50, 35) })
	S.Ship(pf, P * CFrame.new(60, SEA + 1.5, -180) * CFrame.Angles(0, math.rad(-30), 0), { scale = 0.7, sail = Color3.fromRGB(80, 140, 230) })

	-- capitainerie (voyage), entrepôt, grue, marchandises
	local office = P * CFrame.new(-45, 0, 62)
	S.Shop(f, CFrame.new(groundPos(office.Position)) * (office - office.Position), "Travel", "Capitaine du Port")
	local wh = P * CFrame.new(45, 0, 66)
	S.House(pf, CFrame.new(groundPos(wh.Position)) * (wh - wh.Position), { Name = "Warehouse", W = 40, D = 26, H = 13, Wall = Color3.fromRGB(150, 100, 70), WallMaterial = M.WoodPlanks, Roof = Color3.fromRGB(90, 90, 100), Sign = "Entrepôt", Chimney = false })
	S.Crane(pf, P * CFrame.new(66, TOP, 14))
	for _, x in ipairs({ -60, -18, 18 }) do
		S.Cargo(pf, P * CFrame.new(x, TOP + 0.8, 22))
	end
	-- filets de pêche qui sèchent
	for i = 0, 2 do
		local base = P * CFrame.new(-75 + i * 9, TOP, 32)
		Build.Box(pf, Vector3.new(0.6, 8, 0.6), base * CFrame.new(-4, 4, 0), C.Wood, M.Wood)
		Build.Box(pf, Vector3.new(0.6, 8, 0.6), base * CFrame.new(4, 4, 0), C.Wood, M.Wood)
		Build.Box(pf, Vector3.new(8, 5, 0.15), base * CFrame.new(0, 5, 0), Color3.fromRGB(70, 110, 90), M.Fabric, { Transparency = 0.35, CanCollide = false })
	end
	for x = -80, 80, 32 do
		S.Lamp(pf, (P * CFrame.new(x, 0, 34)).Position)
	end
	local sign = Build.Box(pf, Vector3.new(30, 6, 1), P * CFrame.new(0, TOP + 14, 36), C.Wood, M.WoodPlanks)
	Build.Sign(sign, Enum.NormalId.Front, "⚓ Port de l'Île Principale ⚓")
	for _, x in ipairs({ -14, 14 }) do
		Build.Box(pf, Vector3.new(1, 16, 1), P * CFrame.new(x, TOP + 8, 36), C.DarkWood, M.Wood)
	end

	Build.Reserve(origin, 150)
	-- chantier naval (achat des bateaux) + panneau d'appel au bord du bassin
	local yard = P * CFrame.new(-110, 0, 28)
	S.Shop(f, CFrame.new(groundPos(yard.Position)) * (yard - yard.Position), "Boats", "Chantier Naval")
	local postPos = (P * CFrame.new(18, TOP, 8)).Position
	local spawnAt = (P * CFrame.new(0, SEA, -130)).Position
	S.BoatPost(pf, postPos, spawnAt, dir)
	Build.Reserve((P * CFrame.new(-110, 0, 28)).Position, 30)

	path(c + dir * 140, c + dir * (shore - 75), 18)
end

function Landmarks.Central(zone, f)
	local c = zone.Center
	-- place pavée
	Terrain:FillCylinder(CFrame.new(c.X, TOP - 1, c.Z), 2, 135, M.Pavement)
	Terrain:FillCylinder(CFrame.new(c.X, TOP - 1, c.Z), 2, 32, M.Cobblestone)
	Build.Reserve(c, 150)

	port(zone, f)

	-- spawn + fontaine + statue
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Spawn"
	spawn.Anchored = true
	spawn.Size = Vector3.new(14, 1, 14)
	spawn.CFrame = CFrame.new(c.X, TOP + 0.5, c.Z + 40)
	spawn.Color = Color3.fromRGB(80, 180, 255)
	spawn.Material = M.Neon
	spawn.Duration = 0
	spawn.Parent = f
	marker(f, "SpawnMarker", Vector3.new(c.X, TOP + 2, c.Z + 40), "SpawnZone", "Central")
	S.Fountain(f, Vector3.new(c.X, TOP, c.Z))
	S.Statue(f, Vector3.new(c.X, TOP, c.Z - 60))

	-- boutiques autour de la place
	for _, slot in ipairs(SHOP_SLOTS) do
		local pos = groundPos(c + dirAngle(slot[3]) * 105)
		S.Shop(f, CFrame.lookAt(pos, Vector3.new(c.X, pos.Y, c.Z)), slot[1], slot[2])
	end
	local altarPos = groundPos(c + dirAngle(260) * 100)
	Build.Flatten(altarPos, 46, 46)
	rebirthAltar(f, CFrame.lookAt(altarPos, Vector3.new(c.X, altarPos.Y, c.Z)))

	-- marché, bancs, lampadaires, parterres
	for k = 0, 5 do
		local a = 30 + k * 60
		local pos = groundPos(c + dirAngle(a) * 58)
		S.MarketStall(f, CFrame.lookAt(pos, Vector3.new(c.X, pos.Y, c.Z)))
	end
	for k = 0, 11 do
		local a = k * 30 + 15
		S.Lamp(f, c + dirAngle(a) * 128)
		local bp = groundPos(c + dirAngle(a + 15) * 36)
		S.Bench(f, CFrame.lookAt(bp, Vector3.new(c.X, bp.Y, c.Z)))
	end
	for k = 0, 7 do
		local p = c + dirAngle(k * 45 + 22) * 80
		Nature.Flowers(f, p.X, p.Z)
		Nature.Bush(f, p.X + 4, p.Z + 4, nil, Color3.fromRGB(230, 60, 80))
	end

	-- pontons de pêche
	for _, deg in ipairs({ 20, 270, 210 }) do
		local dir = dirAngle(deg)
		local shore = Build.FindShore(c, dir, zone.IslandRadius * 0.6, zone.IslandRadius * 1.5)
		local dockEnd = S.Dock(f, c + dir * (shore - 4), dir, 60, 12)
		local right = Vector3.new(-dir.Z, 0, dir.X)
		local boatSpawn = dockEnd - dir * 15 + right * 14
		S.BoatPost(f, groundPos(c + dir * (shore - 10) + right * 9), Vector3.new(boatSpawn.X, SEA, boatSpawn.Z), dir)
		path(c + dir * 135, c + dir * shore, 12)
	end

	-- phare au nord-est sur un rocher
	local ldir = dirAngle(315)
	local lshore = Build.FindShore(c, ldir, zone.IslandRadius * 0.6, zone.IslandRadius * 1.5)
	local lpos = c + ldir * (lshore + 6)
	Terrain:FillBall(Vector3.new(lpos.X, TOP - 14, lpos.Z), 30, M.Rock)
	Terrain:FillCylinder(CFrame.new(lpos.X, TOP - 1, lpos.Z), 4, 14, M.Slate)
	S.Lighthouse(f, groundPos(lpos))
	Build.Reserve(lpos, 40)
	path(c + ldir * 135, c + ldir * (lshore - 10), 10)

	-- village : maisons autour de la place
	local village = Build.Folder("Village", f)
	local houseColors = { C.Plaster, Color3.fromRGB(245, 215, 180), Color3.fromRGB(215, 230, 240), Color3.fromRGB(240, 200, 200) }
	local roofs = { C.RoofRed, C.RoofBlue, Color3.fromRGB(80, 130, 80), Color3.fromRGB(140, 80, 50) }
	local placed = 0
	for _ = 1, 60 do
		if placed >= 14 then
			break
		end
		local a = R(0, 360)
		local d = R(175, 270)
		local pos = c + dirAngle(a) * d
		if Build.IsFree(pos.X, pos.Z) and Build.IsLand(pos.X, pos.Z, TOP - 2) then
			local g = groundPos(pos)
			S.House(village, CFrame.lookAt(g, Vector3.new(c.X, g.Y, c.Z)), {
				W = RI(16, 22), D = RI(14, 18), H = 10, Floors = RI(1, 2),
				Wall = Pick(houseColors), Roof = Pick(roofs), Shutters = Pick(roofs),
			})
			-- jardin
			local gcf = CFrame.lookAt(g, Vector3.new(c.X, g.Y, c.Z))
			S.Fence(village, (gcf * CFrame.new(-14, 0, -14)).Position, (gcf * CFrame.new(-6, 0, -14)).Position)
			S.Fence(village, (gcf * CFrame.new(6, 0, -14)).Position, (gcf * CFrame.new(14, 0, -14)).Position)
			Nature.Flowers(village, (gcf * CFrame.new(-10, 0, -11)).X, (gcf * CFrame.new(-10, 0, -11)).Z)
			Build.Reserve(pos, 26)
			placed += 1
		end
	end
	task.wait()

	-- nature
	scatter(f, zone, {
		{ function(p, x, z) Nature.Tree(p, x, z, { fruit = Pick({ Color3.fromRGB(230, 50, 50), Color3.fromRGB(255, 160, 40) }) }) end, 70, 8 },
		{ function(p, x, z) Nature.Pine(p, x, z) end, 45, 6 },
		{ Nature.Bush, 60 },
		{ Nature.Flowers, 60 },
		{ Nature.TallGrass, 90 },
		{ Nature.Stump, 10 },
		{ Nature.Log, 8, 6 },
		{ Nature.Mushrooms, 20 },
		{ Nature.Butterflies, 12 },
		{ Nature.FallingLeaves, 8 },
		{ Nature.Stump, 6 },
	}, 150, zone.IslandRadius * 0.85)
	-- plage
	scatter(f, zone, {
		{ Nature.Palm, 45, 6 },
		{ function(p, x, z) S.Umbrella(p, groundPos(Vector3.new(x, 0, z))) end, 14, 8 },
		{ Nature.Starfish, 25 },
		{ Nature.Driftwood, 12 },
		{ Nature.Reeds, 18 },
	}, zone.IslandRadius * 0.85, zone.IslandRadius * 1.15)
end

---------------------------------------------------------------- JUNGLE
function Landmarks.Jungle(zone, f)
	local c = zone.Center
	local dir = arrival(zone, f, Color3.fromRGB(90, 160, 70), M.Cobblestone)
	local right = Vector3.new(-dir.Z, 0, dir.X)

	-- falaise + cascade + bassin
	local cliffPos = c - dir * 120 + right * 40
	local cliffCF = CFrame.lookAt(Vector3.new(cliffPos.X, TOP + 18, cliffPos.Z), Vector3.new(c.X, TOP + 18, c.Z))
	Terrain:FillBlock(cliffCF, Vector3.new(90, 44, 40), M.Slate)
	Terrain:FillBlock(cliffCF * CFrame.new(0, 22, 0), Vector3.new(90, 4, 40), M.LeafyGrass)
	Terrain:FillBlock(cliffCF * CFrame.new(0, 23, 6), Vector3.new(20, 4, 20), M.Water)
	local poolPos = (cliffCF * CFrame.new(0, 0, -36)).Position
	Terrain:FillCylinder(CFrame.new(poolPos.X, TOP - 3, poolPos.Z), 6, 20, M.Water)
	Terrain:FillCylinder(CFrame.new(poolPos.X, TOP - 7, poolPos.Z), 2, 22, M.Sand)
	local fallTop = (cliffCF * CFrame.new(0, 24, -20.5)).Position
	S.Waterfall(f, fallTop, TOP - 1, 16, (cliffCF.LookVector))
	Build.Reserve(cliffPos, 70)
	Build.Reserve(poolPos, 28)
	Nature.LilyPads(f, Vector3.new(poolPos.X, TOP - 0.3, poolPos.Z), 16)
	for k = 0, 5 do
		local a = k / 6 * math.pi * 2
		local p = poolPos + Vector3.new(math.cos(a), 0, math.sin(a)) * 26
		Nature.Rocks(f, p.X, p.Z, { moss = true, scale = 0.8 })
		Nature.Fern(f, p.X + 3, p.Z + 3)
	end

	-- arbre géant
	local giant = c + right * -80 + dir * -20
	Nature.GiantTree(f, giant.X, giant.Z)
	Build.Reserve(giant, 40)

	-- ruines
	local ruinPos = groundPos(c - dir * 40 - right * 90)
	S.RuinArch(f, CFrame.lookAt(ruinPos, ruinPos + dir))
	Build.Reserve(ruinPos, 40)
	local templePos = groundPos(c + right * 100 - dir * 60)
	S.Temple(f, CFrame.lookAt(templePos, Vector3.new(c.X, templePos.Y, c.Z)), { color = Color3.fromRGB(140, 140, 125), material = M.Cobblestone, ruined = true, moss = true, W = 26, D = 32 })
	Build.Reserve(templePos, 40)

	scatter(f, zone, {
		{ Nature.JungleTree, 75, 9 },
		{ function(p, x, z) Nature.Bush(p, x, z, Color3.fromRGB(40, 130, 50), Color3.fromRGB(230, 50, 80)) end, 45 },
		{ Nature.Fern, 70 },
		{ Nature.Bamboo, 28, 5 },
		{ Nature.Hibiscus, 22 },
		{ function(p, x, z) Nature.TallGrass(p, x, z, Color3.fromRGB(70, 160, 55)) end, 70 },
		{ Nature.Log, 12, 6 },
		{ Nature.Mushrooms, 25 },
		{ Nature.Butterflies, 10 },
		{ function(p, x, z) Nature.FallingLeaves(p, x, z) end, 16 },
		{ Nature.Flowers, 35 },
		{ function(p, x, z) Nature.Rocks(p, x, z, { moss = true }) end, 20 },
		{ function(p, x, z) S.Column(p, groundPos(Vector3.new(x, 0, z)), 12, { broken = true, moss = true, color = Color3.fromRGB(140, 140, 125), material = M.Cobblestone }) end, 10 },
	})
	fireflies(f, zone, 16)
end

---------------------------------------------------------------- DÉSERT
function Landmarks.Desert(zone, f)
	local c = zone.Center
	local dir = arrival(zone, f, Color3.fromRGB(230, 180, 90), M.Sandstone)
	local right = Vector3.new(-dir.Z, 0, dir.X)

	local pyr = groundPos(c - dir * 110 - right * 60)
	S.Pyramid(f, pyr, 90)
	Build.Reserve(pyr, 75)
	for _, sx in ipairs({ -1, 1 }) do
		S.Obelisk(f, groundPos(pyr + dir * 62 + right * sx * 22))
	end

	-- village / forteresse en adobe
	local fort = c + right * 85 - dir * 30
	for i = 0, 4 do
		local p = groundPos(fort + dirAngle(i * 72) * 30)
		S.AdobeHouse(f, CFrame.lookAt(p, Vector3.new(fort.X, p.Y, fort.Z)), i == 0 and 1.5 or R(0.9, 1.2))
	end
	S.MarketStall(f, CFrame.new(groundPos(fort)), Color3.fromRGB(200, 120, 40))
	S.Campfire(f, groundPos(fort + Vector3.new(8, 0, 8)))
	Build.Reserve(fort, 55)

	-- oasis
	local oasis = c + right * -20 + dir * 40
	Terrain:FillCylinder(CFrame.new(oasis.X, TOP - 3, oasis.Z), 6, 22, M.Water)
	Terrain:FillCylinder(CFrame.new(oasis.X, TOP - 7, oasis.Z), 2, 24, M.Sand)
	for k = 0, 7 do
		local p = oasis + dirAngle(k * 45 + R(-10, 10)) * R(28, 34)
		Nature.Palm(f, p.X, p.Z)
	end
	for k = 0, 3 do
		local p = oasis + dirAngle(k * 90 + 20) * 26
		Nature.Bush(f, p.X, p.Z, Color3.fromRGB(90, 150, 60))
	end
	Build.Reserve(oasis, 38)
	Nature.LilyPads(f, Vector3.new(oasis.X, TOP - 0.3, oasis.Z), 18)

	for i = 1, 3 do
		local p = groundPos(c + dirAngle(R(0, 360)) * R(60, 180))
		if Build.IsFree(p.X, p.Z) then
			S.Tent(f, CFrame.new(p) * CFrame.Angles(0, R(0, 6), 0))
			Build.Reserve(p, 10)
		end
	end

	scatter(f, zone, {
		{ Nature.Cactus, 55, 5 },
		{ function(p, x, z) Nature.TallGrass(p, x, z, Color3.fromRGB(200, 180, 100)) end, 45 },
		{ Nature.Tumbleweed, 12 },
		{ Nature.Bones, 8, 5 },
		{ function(p, x, z) Nature.Rocks(p, x, z, { color = Color3.fromRGB(200, 160, 100), material = M.Sandstone }) end, 25 },
		{ function(p, x, z) S.Column(p, groundPos(Vector3.new(x, 0, z)), 14, { broken = true, color = Color3.fromRGB(215, 185, 125), material = M.Sandstone }) end, 12 },
		{ function(p, x, z) Nature.DeadTree(p, x, z, Color3.fromRGB(150, 120, 90)) end, 10 },
		{ Nature.Palm, 15 },
	})
end

---------------------------------------------------------------- PIRATE
function Landmarks.Pirate(zone, f)
	local c = zone.Center
	local dir = arrival(zone, f, Color3.fromRGB(120, 200, 80), M.WoodPlanks)
	local right = Vector3.new(-dir.Z, 0, dir.X)

	-- rocher crâne
	local skull = groundPos(c - dir * 140 + right * 50)
	Terrain:FillBall(Vector3.new(skull.X, TOP - 10, skull.Z), 45, M.Rock)
	S.SkullRock(f, groundPos(skull), 70)
	Build.Reserve(skull, 70)

	-- épaves sur la plage
	for _, side in ipairs({ -1, 1 }) do
		local a = dir * 0.2 + right * side
		local shore = Build.FindShore(c, a.Unit, zone.IslandRadius * 0.4, zone.IslandRadius * 1.6)
		local p = c + a.Unit * (shore + 6)
		S.Ship(f, CFrame.lookAt(Vector3.new(p.X, SEA + 1, p.Z), Vector3.new(p.X, SEA + 1, p.Z) + right) , { wreck = true, pirate = true, scale = 1.1 })
		Build.Reserve(p, 30)
	end

	-- camp des gobelins
	local camp = c + right * -70 - dir * 40
	S.Campfire(f, groundPos(camp))
	for k = 0, 5 do
		local p = groundPos(camp + dirAngle(k * 60) * 20)
		S.Tent(f, CFrame.lookAt(p, Vector3.new(camp.X, p.Y, camp.Z)), Pick({ Color3.fromRGB(190, 60, 50), Color3.fromRGB(90, 150, 60), Color3.fromRGB(70, 90, 160) }))
	end
	for k = 0, 2 do
		local p = groundPos(camp + dirAngle(k * 120 + 30) * 10)
		S.NPC(f, CFrame.lookAt(p, Vector3.new(camp.X, p.Y, camp.Z)), { skin = Color3.fromRGB(110, 170, 70), shirt = Color3.fromRGB(110, 80, 50), pants = Color3.fromRGB(70, 50, 35), hat = k == 0 and "pirate" or "hood" })
	end
	Build.Reserve(camp, 32)

	-- cabanes de pirates
	for i = 0, 2 do
		local p = groundPos(c + right * (40 + i * 30) + dir * (20 - i * 35))
		if Build.IsFree(p.X, p.Z) then
			S.House(f, CFrame.lookAt(p, Vector3.new(c.X, p.Y, c.Z)), { W = 16, D = 14, H = 9, Wall = Color3.fromRGB(110, 75, 45), WallMaterial = M.WoodPlanks, Timber = Color3.fromRGB(60, 40, 25), Roof = Color3.fromRGB(190, 160, 90), RoofMaterial = M.Grass, Shutters = Color3.fromRGB(40, 30, 20), FlowerBoxes = false })
			Build.Reserve(p, 18)
		end
	end
	-- drapeaux pirates
	for k = 0, 3 do
		local p = groundPos(c + dirAngle(k * 90 + 45) * 120)
		Build.VCyl(f, 22, 0.8, p + UP * 11, C.DarkWood, M.Wood)
		local flag = Build.Box(f, Vector3.new(0.2, 5, 8), CFrame.new(p + Vector3.new(0, 19.5, 4)), Color3.fromRGB(20, 20, 20), M.Fabric)
		Build.Sign(flag, Enum.NormalId.Left, "☠", Color3.new(1, 1, 1))
		Build.Sign(flag, Enum.NormalId.Right, "☠", Color3.new(1, 1, 1))
	end
	-- canons (les vrais coffres au trésor sont placés par Landmarks.Chests)
	for k = 0, 3 do
		local p = groundPos(c + dir * 80 + right * (k - 1.5) * 18)
		local cf = CFrame.lookAt(p + UP * 2, p + UP * 2 + dir)
		Build.Cyl(f, 6, 1.6, cf * CFrame.Angles(0, math.rad(90), 0) * CFrame.new(0, 0, 0), Color3.fromRGB(30, 30, 30), M.Metal)
		for _, sx in ipairs({ -1, 1 }) do
			Build.Cyl(f, 0.5, 2.4, cf * CFrame.new(sx * 1.2, -0.8, 1), C.Wood, M.Wood)
		end
	end

	scatter(f, zone, {
		{ Nature.Palm, 45, 6 },
		{ function(p, x, z) S.Cargo(p, Build.GroundCF(x, z)) end, 8, 8 },
		{ Nature.Bush, 30 },
		{ Nature.TallGrass, 50 },
		{ Nature.Log, 6, 6 },
		{ Nature.Mushrooms, 10 },
		{ function(p, x, z) Nature.Rocks(p, x, z) end, 20 },
		{ Nature.Starfish, 15 },
	})
end

---------------------------------------------------------------- NEIGE
function Landmarks.Snow(zone, f)
	local c = zone.Center
	local dir = arrival(zone, f, Color3.fromRGB(170, 220, 255), M.Ice)
	local right = Vector3.new(-dir.Z, 0, dir.X)

	-- montagne de glace
	local mtn = c - dir * 120 + right * 40
	for i = 0, 5 do
		Terrain:FillBall(Vector3.new(mtn.X + R(-20, 20), TOP + i * 12, mtn.Z + R(-20, 20)), 70 - i * 10, i < 4 and M.Glacier or M.Snow)
	end
	Build.Reserve(mtn, 95)

	-- lac gelé
	local lake = c + right * -80 + dir * 10
	Terrain:FillCylinder(CFrame.new(lake.X, TOP - 1, lake.Z), 2.5, 40, M.Ice)
	Build.Reserve(lake, 44)
	for k = 0, 3 do
		local p = lake + dirAngle(k * 90 + 10) * 34
		S.Snowman(f, groundPos(p))
	end

	-- village d'igloos et chalets
	local vil = c + right * 70 - dir * 10
	for k = 0, 3 do
		S.Igloo(f, groundPos(vil + dirAngle(k * 90 + 20) * 28))
	end
	S.Campfire(f, groundPos(vil))
	Build.Reserve(vil, 42)
	for i = 0, 1 do
		local p = groundPos(c + dir * 60 + right * (i == 0 and -50 or 45))
		S.House(f, CFrame.lookAt(p, Vector3.new(c.X, p.Y, c.Z)), { W = 18, D = 16, H = 10, Wall = Color3.fromRGB(120, 80, 50), WallMaterial = M.WoodPlanks, Roof = Color3.fromRGB(245, 250, 255), RoofMaterial = M.Snow, Shutters = Color3.fromRGB(180, 50, 50) })
		Build.Reserve(p, 18)
	end

	-- banquise autour de l'île
	for _ = 1, 16 do
		local a = R(0, math.pi * 2)
		local d = zone.IslandRadius * R(1.25, 1.6)
		local p = c + Vector3.new(math.cos(a), 0, math.sin(a)) * d
		if Build.IsFree(p.X, p.Z) then
			Terrain:FillCylinder(CFrame.new(p.X, SEA + 0.5, p.Z), 3, R(8, 18), M.Ice)
		end
	end

	scatter(f, zone, {
		{ function(p, x, z) Nature.Pine(p, x, z, { snow = true, scale = R(1, 1.5) }) end, 85, 7 },
		{ Nature.IceSpikes, 22, 6 },
		{ Nature.SnowPile, 30 },
		{ function(p, x, z) Nature.TallGrass(p, x, z, Color3.fromRGB(200, 220, 230)) end, 25 },
		{ function(p, x, z) Nature.Rocks(p, x, z, { snow = true, color = Color3.fromRGB(140, 150, 165) }) end, 18 },
		{ function(p, x, z) Nature.Bush(p, x, z, Color3.fromRGB(225, 240, 250)) end, 25 },
	})
	fireflies(f, zone, 10, Color3.fromRGB(230, 245, 255))
end

---------------------------------------------------------------- VOLCAN
function Landmarks.Volcano(zone, f)
	local c = zone.Center
	local dir = arrival(zone, f, Color3.fromRGB(255, 100, 40), M.Basalt)
	local R0 = zone.IslandRadius
	local craterY = TOP + 100

	-- cratère
	Terrain:FillBall(Vector3.new(c.X, craterY + 8, c.Z), R0 * 0.14, M.Air)
	Terrain:FillCylinder(CFrame.new(c.X, craterY - 4, c.Z), 4, R0 * 0.12, M.CrackedLava)
	local lava = Build.VCyl(f, 1, R0 * 0.22, Vector3.new(c.X, craterY - 1, c.Z), Color3.fromRGB(255, 90, 20), M.Neon)
	Build.Fire(lava, 30, 25)
	Build.Smoke(lava, 60, 0.35, Color3.fromRGB(80, 80, 80), 18)
	Build.Light(lava, Color3.fromRGB(255, 120, 40), 60, 4)
	Build.Emitter(f, Vector3.new(c.X, craterY + 10, c.Z), Vector3.new(30, 4, 30), { Color = Color3.fromRGB(255, 140, 40), Size = 0.5, Rate = 30, Life = 3, Speed = 10, Acceleration = Vector3.new(0, -15, 0) })
	Build.Reserve(c, R0 * 0.55)

	-- rivières de lave qui descendent du cratère
	for k = 0, 3 do
		local a = R(0, math.pi * 2)
		local d = Vector3.new(math.cos(a), 0, math.sin(a))
		if d:Dot(dir) < 0.6 then
			local prev
			for t = R0 * 0.1, R0 * 1.05, 8 do
				local p = c + d * t + Vector3.new(-d.Z, 0, d.X) * math.sin(t * 0.05) * 10
				local y = Build.Ground(p.X, p.Z)
				local cur = Vector3.new(p.X, y + 0.4, p.Z)
				Terrain:FillBlock(CFrame.new(p.X, y - 1, p.Z), Vector3.new(10, 3, 10), M.CrackedLava)
				if prev then
					local seg = Build.BeamBetween(f, prev, cur, 5, 0.6, Color3.fromRGB(255, 100, 20), M.Neon, { CanCollide = false })
					if t % 40 < 8 then
						Build.Light(seg, Color3.fromRGB(255, 120, 40), 18, 2)
					end
				end
				prev = cur
				Build.Reserve(p, 8)
			end
		end
	end

	-- bassins de lave
	for _ = 1, 8 do
		local x, z = Build.RandomLand(c, R0 * 0.55, R0 * 0.95)
		if x then
			local y = Build.Ground(x, z)
			local pool = Build.VCyl(f, 0.6, R(8, 14), Vector3.new(x, y + 0.1, z), Color3.fromRGB(255, 110, 20), M.Neon, { CanCollide = false })
			Build.Light(pool, Color3.fromRGB(255, 120, 40), 20, 2)
			Build.Emitter(f, Vector3.new(x, y + 2, z), Vector3.new(6, 1, 6), { Color = Color3.fromRGB(255, 160, 50), Size = 0.3, Rate = 8, Life = 2, Speed = 3 })
			Build.Reserve(Vector3.new(x, 0, z), 10)
		end
	end
	-- forge en ruines
	local forge = groundPos(c + dir * (R0 * 0.62) + Vector3.new(-dir.Z, 0, dir.X) * 60)
	S.Temple(f, CFrame.lookAt(forge, Vector3.new(c.X, forge.Y, c.Z)), { color = Color3.fromRGB(60, 50, 50), material = M.Basalt, ruined = true, glow = Color3.fromRGB(255, 110, 30), W = 22, D = 26 })
	for k = 0, 3 do
		S.Brazier(f, groundPos(forge + dirAngle(k * 90 + 45) * 22))
	end
	Build.Reserve(forge, 30)

	scatter(f, zone, {
		{ Nature.LavaRock, 30, 6 },
		{ Nature.AshVent, 12, 6 },
		{ Nature.Bones, 5, 5 },
		{ function(p, x, z) Nature.DeadTree(p, x, z) end, 30, 5 },
		{ function(p, x, z) Nature.Rocks(p, x, z, { color = Color3.fromRGB(35, 30, 30), material = M.Basalt, scale = 1.4 }) end, 25 },
		{ function(p, x, z) Nature.Crystals(p, x, z, Color3.fromRGB(255, 80, 30), 0.8) end, 10 },
	}, R0 * 0.45)
end

---------------------------------------------------------------- ABYSSES
function Landmarks.Abyss(zone, f)
	local c = zone.Center
	local dir = arrival(zone, f, Color3.fromRGB(80, 220, 230), M.Slate)
	local right = Vector3.new(-dir.Z, 0, dir.X)
	local cyan, violet = Color3.fromRGB(70, 230, 240), Color3.fromRGB(190, 90, 255)

	-- temple englouti
	local temple = groundPos(c - dir * 70)
	S.Temple(f, CFrame.lookAt(temple, Vector3.new(c.X, temple.Y, c.Z) + dir), { color = Color3.fromRGB(70, 110, 120), material = M.Slate, glow = cyan, W = 34, D = 44 })
	Build.Reserve(temple, 50)
	-- portail
	local portal = groundPos(c + right * 100)
	S.Portal(f, CFrame.lookAt(portal, Vector3.new(c.X, portal.Y, c.Z)), violet)
	Build.Reserve(portal, 20)
	-- pics rocheux noirs
	for _ = 1, 10 do
		local x, z = Build.RandomLand(c, 60, zone.IslandRadius * 0.9)
		if x then
			local y = Build.Ground(x, z)
			local h = R(15, 35)
			Build.Box(f, Vector3.new(R(6, 10), h, R(6, 10)), CFrame.new(x, y + h / 2 - 2, z) * CFrame.Angles(R(-0.2, 0.2), R(0, 6), R(-0.2, 0.2)), Color3.fromRGB(30, 30, 45), M.Basalt)
			Nature.Crystals(f, x + 6, z, Pick({ cyan, violet }), 0.7)
			Build.Reserve(Vector3.new(x, 0, z), 10)
		end
	end
	-- ruines lumineuses
	for _ = 1, 10 do
		local x, z = Build.RandomLand(c, 40, zone.IslandRadius * 0.9)
		if x then
			S.Column(f, groundPos(Vector3.new(x, 0, z)), 16, { broken = true, color = Color3.fromRGB(70, 110, 120), material = M.Slate, glow = Pick({ cyan, violet }) })
		end
	end

	scatter(f, zone, {
		{ function(p, x, z) Nature.Crystals(p, x, z, Pick({ cyan, violet, Color3.fromRGB(90, 160, 255) }), R(0.8, 1.6)) end, 40, 6 },
		{ Nature.Coral, 50, 4 },
		{ Nature.Kelp, 40 },
		{ Nature.Anemone, 30 },
		{ Nature.GlowMushroom, 30, 4 },
		{ function(p, x, z) Nature.Rocks(p, x, z, { color = Color3.fromRGB(35, 40, 55), material = M.Basalt }) end, 20 },
	})
	for _ = 1, 14 do
		local x, z = Build.RandomLand(c, 0, zone.IslandRadius)
		if x then
			Build.Emitter(f, Vector3.new(x, Build.Ground(x, z) + 3, z), Vector3.new(20, 2, 20), { Color = Pick({ cyan, violet }), Size = 0.4, Rate = 6, Life = 5, Speed = 0.6, Acceleration = Vector3.new(0, 1, 0) })
		end
	end
end

---------------------------------------------------------------- OCÉAN
function Landmarks.Ocean(zones, f, mapSize)
	local half = mapSize / 2 -- rayon jouable
	local function nearIsland(p, margin)
		for _, zone in pairs(zones) do
			if zone.Center then
				local d = (Vector3.new(p.X, 0, p.Z) - zone.Center).Magnitude
				if d < zone.IslandRadius * 1.35 + margin then
					return true
				end
			end
		end
		return false
	end
	local function randomSea(margin)
		for _ = 1, 30 do
			-- position au hasard dans le disque jouable (à l'intérieur de la chaîne de montagnes)
			local a, d = R(0, math.pi * 2), math.sqrt(R(0, 1)) * half
			local p = Vector3.new(math.cos(a) * d, SEA, math.sin(a) * d)
			if not nearIsland(p, margin) then
				return p
			end
		end
	end

	-- bouées (balisent les routes entre les îles)
	for _, zone in pairs(zones) do
		if zone.Center and zone.Id ~= "Central" then
			for t = 0.3, 0.75, 0.15 do
				local p = zone.Center * t + Vector3.new(R(-30, 30), 0, R(-30, 30))
				if not nearIsland(p, 40) then
					S.Buoy(f, Vector3.new(p.X, SEA - 1, p.Z), t % 0.3 < 0.1 and Color3.fromRGB(230, 60, 40) or Color3.fromRGB(60, 180, 90))
				end
			end
		end
	end
	task.wait()
	-- voiliers et barques au mouillage
	for i = 1, 14 do
		local p = randomSea(80)
		if p then
			local cf = CFrame.new(p + UP * 1.5) * CFrame.Angles(0, R(0, 6), 0)
			if i % 3 == 0 then
				S.Rowboat(f, cf * CFrame.new(0, -0.9, 0))
			else
				S.Ship(f, cf, { scale = R(0.45, 0.8), sail = Pick({ Color3.fromRGB(245, 240, 225), Color3.fromRGB(220, 70, 60), Color3.fromRGB(80, 140, 230) }), hull = Pick({ Color3.fromRGB(110, 70, 40), Color3.fromRGB(240, 240, 240), Color3.fromRGB(60, 100, 170) }) })
			end
		end
	end
	task.wait()
	-- serpents de mer
	for _ = 1, 8 do
		local p = randomSea(150)
		if p then
			S.SeaSerpent(f, p, dirAngle(R(0, 360)), Pick({ Color3.fromRGB(60, 160, 140), Color3.fromRGB(70, 120, 180), Color3.fromRGB(120, 90, 170) }))
		end
	end
	-- îlots rocheux
	for _ = 1, 16 do
		local p = randomSea(120)
		if p then
			local r = R(10, 22)
			Terrain:FillBall(Vector3.new(p.X, SEA - r * 0.55, p.Z), r, M.Rock)
			Terrain:FillCylinder(CFrame.new(p.X, SEA + 0.5, p.Z), 2, r * 0.7, M.Sand)
			if R(0, 1) < 0.6 then
				Nature.Palm(f, p.X + R(-3, 3), p.Z + R(-3, 3))
			end
		end
	end
end

---------------------------------------------------------------- COFFRES AU TRÉSOR
-- Place les coffres d'une île (identifiants stables : <Zone>_<Tier>_<n>)
function Landmarks.Chests(zone, f)
	local ChestConfig = require(game:GetService("ReplicatedStorage").Shared.Config.Chests)
	local c, R0 = zone.Center, zone.IslandRadius
	local folder = Build.Folder("Chests", f)
	for _, tier in ipairs(ChestConfig.TierOrder) do
		local info = ChestConfig.Tiers[tier]
		for n = 1, ChestConfig.PerIsland[tier] do
			-- le légendaire est caché loin du centre, les autres un peu partout
			local minD = tier == "Legendary" and R0 * 0.6 or R0 * 0.2
			local maxD = tier == "Legendary" and R0 * 1.0 or R0 * 0.9
			local x, z = Build.RandomLand(c, minD, maxD, 40)
			if x then
				local g = Vector3.new(x, Build.Ground(x, z), z)
				local cf = CFrame.lookAt(g, Vector3.new(c.X, g.Y, c.Z)) * CFrame.Angles(0, R(-0.4, 0.4), 0)
				S.TreasureChest(folder, cf, tier, zone.Id .. "_" .. tier .. "_" .. n, zone.Id, info.Name)
				Build.Reserve(g, tier == "Legendary" and 10 or 6)
			end
		end
	end
end

return Landmarks
