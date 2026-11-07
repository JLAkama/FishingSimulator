-- Bâtiments et structures détaillés (repère local : l'avant est vers -Z)
local Build = require(script.Parent.Build)
local Nature = require(script.Parent.Nature)
local R, RI, Pick = Build.R, Build.RI, Build.Pick
local C = Build.Colors
local M = Enum.Material

local S = {}

local UP = Vector3.new(0, 1, 0)

---------------------------------------------------------------- petits éléments
function S.Lantern(parent, cf, color)
	local col = color or Color3.fromRGB(255, 200, 110)
	Build.Box(parent, Vector3.new(1, 0.2, 1), cf * CFrame.new(0, 0.8, 0), C.Iron, M.Metal)
	local glass = Build.Box(parent, Vector3.new(0.8, 1.2, 0.8), cf, col, M.Neon, { Transparency = 0.15 })
	Build.Box(parent, Vector3.new(1, 0.2, 1), cf * CFrame.new(0, -0.7, 0), C.Iron, M.Metal)
	Build.Light(glass, col, 16, 1.6)
	return glass
end

function S.Lamp(parent, pos, color)
	local m = Build.Model("Lamp", parent)
	local y = Build.Ground(pos.X, pos.Z)
	local base = Vector3.new(pos.X, y, pos.Z)
	Build.VCyl(m, 1, 1.6, base + UP * 0.5, C.Iron, M.Metal)
	Build.VCyl(m, 11, 0.5, base + UP * 6, C.Iron, M.Metal)
	Build.Box(m, Vector3.new(0.3, 0.3, 2.4), CFrame.new(base + UP * 11.2 + Vector3.new(0, 0, -0.9)), C.Iron, M.Metal)
	S.Lantern(m, CFrame.new(base + UP * 10.2 + Vector3.new(0, 0, -1.8)), color)
	return m
end

function S.Crate(parent, cf, size)
	size = size or R(2.5, 4)
	local m = Build.Model("Crate", parent)
	local box = Build.Box(m, Vector3.new(size, size, size), cf * CFrame.new(0, size / 2, 0), C.LightWood, M.WoodPlanks)
	for _, sy in ipairs({ -0.35, 0.35 }) do
		Build.Box(m, Vector3.new(size + 0.15, size * 0.12, size + 0.15), box.CFrame * CFrame.new(0, sy * size, 0), C.DarkWood, M.Wood)
	end
	return m
end

function S.Barrel(parent, pos)
	local m = Build.Model("Barrel", parent)
	local h = 3.6
	Build.VCyl(m, h, 2.6, pos + UP * h / 2, C.Wood, M.Wood)
	for _, k in ipairs({ 0.2, 0.8 }) do
		Build.VCyl(m, 0.25, 2.75, pos + UP * h * k, C.Iron, M.Metal)
	end
	Build.VCyl(m, 0.1, 2.3, pos + UP * h, C.DarkWood, M.Wood)
	return m
end

-- Tas de caisses / tonneaux
function S.Cargo(parent, cf)
	local m = Build.Model("Cargo", parent)
	for i = 1, RI(3, 6) do
		local off = Vector3.new(R(-4, 4), 0, R(-4, 4))
		local p = cf * CFrame.new(off)
		if i % 3 == 0 then
			S.Barrel(m, p.Position)
		else
			S.Crate(m, p * CFrame.Angles(0, R(-0.4, 0.4), 0))
		end
	end
	S.Crate(m, cf * CFrame.new(0, 3.2, 0) * CFrame.Angles(0, R(0, 1), 0), 2.6)
	return m
end

function S.Bench(parent, cf)
	local m = Build.Model("Bench", parent)
	Build.Box(m, Vector3.new(6, 0.4, 1.8), cf * CFrame.new(0, 1.8, 0), C.LightWood, M.WoodPlanks)
	Build.Box(m, Vector3.new(6, 1.6, 0.3), cf * CFrame.new(0, 2.9, 0.8) * CFrame.Angles(math.rad(-10), 0, 0), C.LightWood, M.WoodPlanks)
	for _, x in ipairs({ -2.5, 2.5 }) do
		Build.Box(m, Vector3.new(0.4, 1.8, 1.6), cf * CFrame.new(x, 0.9, 0), C.Iron, M.Metal)
	end
	return m
end

function S.Fence(parent, a, b, color)
	local m = Build.Model("Fence", parent)
	local col = color or C.LightWood
	local len = (b - a).Magnitude
	local n = math.max(1, math.floor(len / 5))
	for i = 0, n do
		local p = a:Lerp(b, i / n)
		local y = Build.Ground(p.X, p.Z)
		Build.Box(m, Vector3.new(0.5, 3.4, 0.5), CFrame.new(p.X, y + 1.5, p.Z), col, M.Wood)
	end
	local ya, yb = Build.Ground(a.X, a.Z), Build.Ground(b.X, b.Z)
	for _, h in ipairs({ 1.2, 2.6 }) do
		Build.BeamBetween(m, Vector3.new(a.X, ya + h, a.Z), Vector3.new(b.X, yb + h, b.Z), 0.3, 0.4, col, M.Wood)
	end
	return m
end

function S.Campfire(parent, pos)
	local m = Build.Model("Campfire", parent)
	for k = 0, 3 do
		local a = k * math.pi / 2 + 0.4
		Build.CylBetween(m, pos + Vector3.new(math.cos(a) * 1.6, 0.3, math.sin(a) * 1.6), pos + Vector3.new(-math.cos(a) * 0.3, 1.1, -math.sin(a) * 0.3), 0.5, C.DarkWood, M.Wood)
	end
	for k = 0, 7 do
		local a = k * math.pi / 4
		Build.Ball(m, 0.8, pos + Vector3.new(math.cos(a) * 2.2, 0.2, math.sin(a) * 2.2), C.DarkStone, M.Slate)
	end
	local core = Build.Box(m, Vector3.new(1, 0.5, 1), CFrame.new(pos + UP * 0.6), Color3.fromRGB(255, 120, 30), M.Neon, { CanCollide = false })
	Build.Fire(core, 4, 9)
	Build.Light(core, Color3.fromRGB(255, 150, 60), 20, 2)
	return m
end

function S.Chest(parent, cf)
	local m = Build.Model("Chest", parent)
	Build.Box(m, Vector3.new(3.4, 2, 2.2), cf * CFrame.new(0, 1, 0), C.Wood, M.Wood)
	Build.Box(m, Vector3.new(3.5, 0.8, 2.3), cf * CFrame.new(0, 2.2, 0.9) * CFrame.Angles(math.rad(-60), 0, 0) * CFrame.new(0, 0, -1.1), C.Wood, M.Wood)
	for _, x in ipairs({ -1.4, 1.4 }) do
		Build.Box(m, Vector3.new(0.3, 2.1, 2.3), cf * CFrame.new(x, 1, 0), C.Gold, M.Metal)
	end
	for _ = 1, 8 do
		Build.Cyl(m, 0.15, 0.6, cf * CFrame.new(R(-1.2, 1.2), 2.1 + R(0, 0.4), R(-0.6, 0.6)) * CFrame.Angles(0, 0, math.rad(90)), C.Gold, M.Neon, { CanCollide = false })
	end
	return m
end

-- Coffre au trésor ouvrable (tier : Common | Rare | Legendary)
-- Le couvercle s'appelle "Lid" (animé par le client), la base porte le ProximityPrompt
function S.TreasureChest(parent, cf, tier, id, zoneId, title)
	local m = Build.Model("TreasureChest", parent)
	local s = tier == "Legendary" and 1.5 or (tier == "Rare" and 1.2 or 1)
	local wood = tier == "Legendary" and Color3.fromRGB(70, 35, 90) or (tier == "Rare" and Color3.fromRGB(95, 55, 30) or C.Wood)
	local metal = tier == "Common" and Color3.fromRGB(110, 110, 115) or C.Gold
	local glow = tier == "Legendary" and Color3.fromRGB(200, 120, 255) or (tier == "Rare" and Color3.fromRGB(255, 210, 90) or Color3.fromRGB(255, 190, 110))
	local W, H, D = 4 * s, 2.4 * s, 2.8 * s
	local lidH = 1 * s

	local base = Build.Box(m, Vector3.new(W, H, D), cf * CFrame.new(0, H / 2, 0), wood, M.WoodPlanks)
	base.Name = "ChestBase"
	-- lueur à l'intérieur (visible quand le couvercle s'ouvre)
	local inner = Build.Box(m, Vector3.new(W - 0.4, 0.3, D - 0.4), cf * CFrame.new(0, H - 0.1, 0), glow, M.Neon, { CanCollide = false, Name = "Glow" })
	-- pièces d'or qui dépassent
	for k = 1, 5 do
		Build.Cyl(m, 0.12, 0.55 * s, cf * CFrame.new((k - 3) * 0.6 * s, H + 0.05, (k % 2 - 0.5) * 0.6) * CFrame.Angles(0, 0, math.rad(90)), C.Gold, M.Metal, { CanCollide = false })
	end
	local lid = Build.Box(m, Vector3.new(W + 0.1, lidH, D + 0.1), cf * CFrame.new(0, H + lidH / 2, 0), wood, M.WoodPlanks)
	lid.Name = "Lid"
	-- cerclages métalliques
	for _, x in ipairs({ -W * 0.35, W * 0.35 }) do
		Build.Box(m, Vector3.new(0.3 * s, H + 0.05, D + 0.12), cf * CFrame.new(x, H / 2, 0), metal, M.Metal)
		local band = Build.Box(m, Vector3.new(0.3 * s, lidH + 0.05, D + 0.22), cf * CFrame.new(x, H + lidH / 2, 0), metal, M.Metal, { Name = "LidBand" })
		band:SetAttribute("FollowLid", true)
	end
	Build.Box(m, Vector3.new(W + 0.15, 0.25, D + 0.15), cf * CFrame.new(0, H, 0), metal, M.Metal)
	-- serrure
	Build.Box(m, Vector3.new(0.7 * s, 0.8 * s, 0.25), cf * CFrame.new(0, H - 0.1, -D / 2 - 0.1), metal, M.Metal)
	Build.Ball(m, 0.25 * s, (cf * CFrame.new(0, H - 0.2, -D / 2 - 0.25)).Position, Color3.fromRGB(30, 25, 20))
	if tier ~= "Common" then
		for _, x in ipairs({ -W * 0.18, W * 0.18 }) do
			local gem = Build.Ball(m, 0.4 * s, (cf * CFrame.new(x, H + lidH * 0.5, -D / 2 - 0.12)).Position, tier == "Legendary" and Color3.fromRGB(190, 90, 255) or Color3.fromRGB(80, 200, 255), M.Neon)
			gem.Name = "LidGem"
			gem:SetAttribute("FollowLid", true)
		end
	end
	local light = Build.Light(inner, glow, tier == "Legendary" and 22 or 12, 1.5)
	light.Name = "ChestLight"
	local sparkle = Build.Particles(inner, { Color = glow, Size = 0.3, Rate = tier == "Legendary" and 10 or 4, Life = 1.5, Speed = 1.5 })
	sparkle.Name = "ChestSparkle"
	-- coffre légendaire : colonne de lumière visible de loin
	if tier == "Legendary" then
		Build.VCyl(m, 60, 2.5, (cf * CFrame.new(0, 30, 0)).Position, glow, M.ForceField, { CanCollide = false, Transparency = 0.4, Name = "LightBeam" })
		for k = 0, 3 do
			local a = k * math.pi / 2
			Nature.Crystals(m, (cf * CFrame.new(math.cos(a) * 4.5, 0, math.sin(a) * 4.5)).X, (cf * CFrame.new(math.cos(a) * 4.5, 0, math.sin(a) * 4.5)).Z, glow, 0.5)
		end
	end

	base:SetAttribute("ChestId", id)
	base:SetAttribute("ChestZone", zoneId)
	base:SetAttribute("ChestTier", tier)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Ouvrir"
	prompt.ObjectText = title
	prompt.HoldDuration = 1
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = base
	return m, base
end

---------------------------------------------------------------- personnages
local SKINS = { Color3.fromRGB(255, 205, 160), Color3.fromRGB(225, 170, 120), Color3.fromRGB(150, 100, 70) }

-- hat : "captain" | "pirate" | "chef" | "cap" | "hood" | "wizard"
function S.NPC(parent, cf, o)
	o = o or {}
	local m = Build.Model("NPC", parent)
	local skin = o.skin or Pick(SKINS)
	local shirt = o.shirt or Color3.fromRGB(70, 120, 200)
	local pants = o.pants or Color3.fromRGB(40, 50, 80)
	for _, x in ipairs({ -0.5, 0.5 }) do
		Build.Box(m, Vector3.new(1, 2, 1), cf * CFrame.new(x, 1, 0), pants)
		Build.Box(m, Vector3.new(1.05, 0.4, 1.2), cf * CFrame.new(x, 0.2, -0.1), Color3.fromRGB(40, 30, 25))
	end
	local torso = Build.Box(m, Vector3.new(2, 2, 1), cf * CFrame.new(0, 3, 0), shirt)
	Build.Box(m, Vector3.new(2.05, 0.3, 1.05), cf * CFrame.new(0, 2.1, 0), Color3.fromRGB(50, 35, 25))
	for _, x in ipairs({ -1.5, 1.5 }) do
		Build.Box(m, Vector3.new(1, 2, 1), cf * CFrame.new(x, 3, -0.2) * CFrame.Angles(math.rad(15), 0, 0), shirt)
		Build.Box(m, Vector3.new(1, 0.6, 1), cf * CFrame.new(x, 1.95, -0.45), skin)
	end
	local head = Build.Box(m, Vector3.new(1.3, 1.3, 1.3), cf * CFrame.new(0, 4.65, 0), skin)
	local face = Instance.new("Decal")
	face.Texture = "rbxasset://textures/face.png"
	face.Face = Enum.NormalId.Front
	face.Parent = head
	local hc = cf * CFrame.new(0, 5.4, 0)
	if o.hat == "captain" then
		Build.Box(m, Vector3.new(1.6, 0.6, 1.6), hc * CFrame.new(0, 0.2, 0), Color3.fromRGB(240, 240, 240))
		Build.Box(m, Vector3.new(1.4, 0.15, 0.6), hc * CFrame.new(0, -0.05, -0.9), Color3.fromRGB(20, 20, 30))
		Build.Box(m, Vector3.new(1.62, 0.2, 1.62), hc * CFrame.new(0, -0.05, 0), Color3.fromRGB(20, 20, 30))
	elseif o.hat == "pirate" then
		Build.Box(m, Vector3.new(2.4, 0.3, 1.6), hc, Color3.fromRGB(25, 25, 25))
		Build.Box(m, Vector3.new(1.5, 0.8, 1.3), hc * CFrame.new(0, 0.5, 0), Color3.fromRGB(25, 25, 25))
		Build.Box(m, Vector3.new(2.45, 0.1, 0.1), hc * CFrame.new(0, 0.15, -0.8), C.Gold, M.Metal)
	elseif o.hat == "chef" then
		Build.VCyl(m, 1.4, 1.4, hc.Position + UP * 0.6, Color3.new(1, 1, 1))
		Build.Ball(m, 1.7, hc.Position + UP * 1.4, Color3.new(1, 1, 1))
	elseif o.hat == "hood" then
		Build.Box(m, Vector3.new(1.5, 1.5, 1.5), hc * CFrame.new(0, -0.55, 0.1), shirt, M.Fabric)
	elseif o.hat == "wizard" then
		for i = 0, 3 do
			Build.Box(m, Vector3.new(1.8 - i * 0.4, 0.6, 1.8 - i * 0.4), hc * CFrame.new(0, i * 0.55, 0) * CFrame.Angles(0, i * 0.3, 0), Color3.fromRGB(110, 60, 200))
		end
	else -- casquette
		Build.Box(m, Vector3.new(1.4, 0.4, 1.4), hc * CFrame.new(0, -0.1, 0), o.hatColor or Color3.fromRGB(200, 50, 50))
		Build.Box(m, Vector3.new(1.2, 0.12, 0.8), hc * CFrame.new(0, -0.25, -0.9), o.hatColor or Color3.fromRGB(200, 50, 50))
	end
	if o.apron then
		Build.Box(m, Vector3.new(1.8, 2.4, 0.1), cf * CFrame.new(0, 2.6, -0.55), o.apron, M.Fabric)
	end
	return m, torso
end

---------------------------------------------------------------- maisons
local function window(m, cf, o)
	local frame = o.trim or C.DarkWood
	Build.Box(m, Vector3.new(3, 3.2, 0.2), cf * CFrame.new(0, 0, -0.1), C.Glass, M.Glass, { Transparency = 0.25 })
	for _, x in ipairs({ -1.6, 1.6 }) do
		Build.Box(m, Vector3.new(0.35, 3.8, 0.35), cf * CFrame.new(x, 0, -0.2), frame, M.Wood)
	end
	for _, y in ipairs({ -1.75, 1.75 }) do
		Build.Box(m, Vector3.new(3.6, 0.35, 0.35), cf * CFrame.new(0, y, -0.2), frame, M.Wood)
	end
	Build.Box(m, Vector3.new(0.15, 3.2, 0.25), cf * CFrame.new(0, 0, -0.2), frame, M.Wood)
	Build.Box(m, Vector3.new(3, 0.15, 0.25), cf * CFrame.new(0, 0, -0.2), frame, M.Wood)
	if o.shutters then
		for _, x in ipairs({ -2.6, 2.6 }) do
			Build.Box(m, Vector3.new(1.5, 3.4, 0.2), cf * CFrame.new(x, 0, -0.2), o.shutters, M.WoodPlanks)
		end
	end
	if o.flowerBox then
		Build.Box(m, Vector3.new(3.6, 0.8, 1), cf * CFrame.new(0, -2.3, -0.6), frame, M.Wood)
		for k = -1, 1 do
			Build.Ball(m, 0.7, (cf * CFrame.new(k * 1.1, -1.7, -0.6)).Position, Pick({ Color3.fromRGB(255, 90, 120), Color3.fromRGB(255, 220, 70), Color3.fromRGB(190, 110, 255) }), M.SmoothPlastic, { CanCollide = false })
		end
	end
end

--[[
	o = { W, D, H, Floors, Wall, WallMaterial, Timber, Roof, RoofMaterial, Shutters,
	      Sign, Awning = {c1, c2}, Chimney, Name }
	cf : centre du bâtiment au sol, façade vers -Z
]]
function S.House(parent, cf, o)
	o = o or {}
	local m = Build.Model(o.Name or "House", parent)
	-- terrain plat sous la maison (et devant, pour le comptoir et l'auvent)
	Build.Flatten((cf * CFrame.new(0, 0, -6)).Position, (o.W or 20) + 8, (o.D or 16) + 28)
	local W, D, H = o.W or 20, o.D or 16, o.H or 10
	local floors = o.Floors or 1
	local total = H * floors
	local wall = o.Wall or C.Plaster
	local wallMat = o.WallMaterial or M.SmoothPlastic
	local timber = o.Timber or C.DarkWood
	local roofColor = o.Roof or C.RoofRed

	-- fondation profonde (+ plancher) : elle s'enfonce dans le sol, aucun vide visible même en pente
	Build.Box(m, Vector3.new(W + 2, 10, D + 2), cf * CFrame.new(0, -4, 0), C.DarkStone, M.Cobblestone)
	local base = cf * CFrame.new(0, 1, 0)
	Build.Box(m, Vector3.new(W - 1, 0.3, D - 1), base * CFrame.new(0, 0.15, 0), C.LightWood, M.WoodPlanks)
	-- marches devant la porte
	Build.Box(m, Vector3.new(7, 6, 2), cf * CFrame.new(0, -2.5, -D / 2 - 2), C.Stone, M.Cobblestone)
	Build.Box(m, Vector3.new(8, 6, 2), cf * CFrame.new(0, -3, -D / 2 - 3.8), C.Stone, M.Cobblestone)

	-- murs (ouverture pour la porte)
	local doorW, doorH = 5, 8
	Build.Box(m, Vector3.new(W, total, 1), base * CFrame.new(0, total / 2, D / 2 - 0.5), wall, wallMat)
	Build.Box(m, Vector3.new(1, total, D), base * CFrame.new(-(W / 2 - 0.5), total / 2, 0), wall, wallMat)
	Build.Box(m, Vector3.new(1, total, D), base * CFrame.new(W / 2 - 0.5, total / 2, 0), wall, wallMat)
	local sideW = (W - doorW) / 2
	Build.Box(m, Vector3.new(sideW, total, 1), base * CFrame.new(-(doorW / 2 + sideW / 2), total / 2, -D / 2 + 0.5), wall, wallMat)
	Build.Box(m, Vector3.new(sideW, total, 1), base * CFrame.new(doorW / 2 + sideW / 2, total / 2, -D / 2 + 0.5), wall, wallMat)
	Build.Box(m, Vector3.new(doorW, total - doorH, 1), base * CFrame.new(0, doorH + (total - doorH) / 2, -D / 2 + 0.5), wall, wallMat)
	-- porte fermée, encastrée dans l'ouverture (plus de porte de travers qui traverse le mur)
	local door = Build.Box(m, Vector3.new(doorW, doorH, 0.5), base * CFrame.new(0, doorH / 2, -D / 2 + 0.6), C.Wood, M.WoodPlanks)
	for _, x in ipairs({ -1.2, 1.2 }) do
		Build.Box(m, Vector3.new(1.6, doorH - 1.6, 0.1), door.CFrame * CFrame.new(x, -0.2, -0.3), C.DarkWood, M.WoodPlanks, { CanCollide = false })
	end
	Build.Box(m, Vector3.new(1.6, 1.2, 0.1), door.CFrame * CFrame.new(0, doorH / 2 - 1.2, -0.3), C.Glass, M.Glass, { CanCollide = false, Transparency = 0.2 })
	Build.Ball(m, 0.4, (door.CFrame * CFrame.new(doorW / 2 - 0.7, -0.4, -0.35)).Position, C.Gold, M.Metal, { CanCollide = false })
	-- encadrement de porte
	for _, x in ipairs({ -doorW / 2 - 0.3, doorW / 2 + 0.3 }) do
		Build.Box(m, Vector3.new(0.6, doorH + 0.6, 1.3), base * CFrame.new(x, doorH / 2, -D / 2 + 0.5), timber, M.Wood)
	end
	Build.Box(m, Vector3.new(doorW + 1.2, 0.7, 1.3), base * CFrame.new(0, doorH + 0.3, -D / 2 + 0.5), timber, M.Wood)

	-- colombages
	for _, x in ipairs({ -W / 2, W / 2 }) do
		for _, z in ipairs({ -D / 2, D / 2 }) do
			Build.Box(m, Vector3.new(1.3, total, 1.3), base * CFrame.new(x, total / 2, z), timber, M.Wood)
		end
	end
	for f = 1, floors do
		local y = f * H
		Build.Box(m, Vector3.new(W + 0.3, 0.8, 0.4), base * CFrame.new(0, y - 0.4, -D / 2 - 0.05), timber, M.Wood)
		Build.Box(m, Vector3.new(W + 0.3, 0.8, 0.4), base * CFrame.new(0, y - 0.4, D / 2 + 0.05), timber, M.Wood)
		Build.Box(m, Vector3.new(0.4, 0.8, D + 0.3), base * CFrame.new(-W / 2 - 0.05, y - 0.4, 0), timber, M.Wood)
		Build.Box(m, Vector3.new(0.4, 0.8, D + 0.3), base * CFrame.new(W / 2 + 0.05, y - 0.4, 0), timber, M.Wood)
		-- croisillons sur les côtés
		local y0 = (f - 1) * H
		for _, x in ipairs({ -W / 2 - 0.1, W / 2 + 0.1 }) do
			Build.BeamBetween(m, (base * CFrame.new(x, y0 + 0.5, -D / 2 + 1)).Position, (base * CFrame.new(x, y - 1, -1)).Position, 0.3, 0.5, timber, M.Wood)
			Build.BeamBetween(m, (base * CFrame.new(x, y0 + 0.5, D / 2 - 1)).Position, (base * CFrame.new(x, y - 1, 1)).Position, 0.3, 0.5, timber, M.Wood)
		end
	end

	-- fenêtres
	local wo = { trim = timber, shutters = o.Shutters, flowerBox = o.FlowerBoxes ~= false }
	for f = 0, floors - 1 do
		local wy = f * H + H * 0.55
		for _, x in ipairs({ -(doorW / 2 + sideW / 2), doorW / 2 + sideW / 2 }) do
			window(m, base * CFrame.new(x, wy, -D / 2), wo)
		end
		if f > 0 then
			window(m, base * CFrame.new(0, wy, -D / 2), wo)
		end
		for _, x in ipairs({ -W / 4, W / 4 }) do
			window(m, base * CFrame.new(x, wy, D / 2) * CFrame.Angles(0, math.pi, 0), wo)
		end
		window(m, base * CFrame.new(W / 2, wy, 0) * CFrame.Angles(0, -math.pi / 2, 0), wo)
		window(m, base * CFrame.new(-W / 2, wy, 0) * CFrame.Angles(0, math.pi / 2, 0), wo)
	end

	-- toit à deux pans (faîtage selon X)
	local pitch = math.rad(o.Pitch or 32)
	local half = D / 2 + 1.8
	local rise = half * math.tan(pitch)
	local slabLen = half / math.cos(pitch)
	for _, sgn in ipairs({ -1, 1 }) do
		local slab = Build.Box(m, Vector3.new(W + 3.2, 0.9, slabLen + 0.4), base * CFrame.new(0, total + rise / 2 + 0.3, sgn * half / 2) * CFrame.Angles(sgn * pitch, 0, 0), roofColor, o.RoofMaterial or M.Slate)
		for k = -2, 2 do
			Build.Box(m, Vector3.new(W + 3.3, 0.2, 0.45), slab.CFrame * CFrame.new(0, 0.5, k * slabLen / 5.5), roofColor:Lerp(Color3.new(0, 0, 0), 0.2), o.RoofMaterial or M.Slate)
		end
	end
	Build.Box(m, Vector3.new(W + 3.6, 1, 1), base * CFrame.new(0, total + rise + 0.6, 0), timber, M.Wood)
	-- pignons (triangles en escalier)
	for _, x in ipairs({ -(W / 2 - 0.5), W / 2 - 0.5 }) do
		for i = 0, 4 do
			local h = rise / 5
			Build.Box(m, Vector3.new(1, h, D * (1 - (i + 0.5) / 5)), base * CFrame.new(x, total + h * (i + 0.5), 0), wall, wallMat)
		end
		Build.VCyl(m, 0.3, 2, (base * CFrame.new(x * 1.06, total + rise * 0.45, 0)).Position, C.Glass, M.Glass)
	end

	-- cheminée
	if o.Chimney ~= false then
		local ch = Build.Box(m, Vector3.new(2.6, rise + 5, 2.6), base * CFrame.new(W / 3, total + (rise + 5) / 2, D / 4), Color3.fromRGB(150, 75, 60), M.Brick)
		Build.Box(m, Vector3.new(3.2, 0.6, 3.2), ch.CFrame * CFrame.new(0, (rise + 5) / 2, 0), C.DarkStone, M.Slate)
		Build.Smoke(ch, 3, 0.1, nil, 4)
	end

	-- lanternes de chaque côté de la porte
	for _, x in ipairs({ -doorW / 2 - 1.6, doorW / 2 + 1.6 }) do
		S.Lantern(m, base * CFrame.new(x, 6.5, -D / 2 - 0.9))
	end

	-- enseigne suspendue
	if o.Sign then
		local arm = base * CFrame.new(doorW / 2 + 3, doorH + 2.5, -D / 2 - 2)
		Build.Box(m, Vector3.new(0.3, 0.3, 4), arm * CFrame.new(0, 0, 0.6), C.Iron, M.Metal)
		local board = Build.Box(m, Vector3.new(0.4, 2.6, 5), arm * CFrame.new(0, -1.8, -0.4), timber, M.Wood)
		Build.Sign(board, Enum.NormalId.Left, o.Sign)
		Build.Sign(board, Enum.NormalId.Right, o.Sign)
		-- grand panneau au-dessus de la porte
		local plate = Build.Box(m, Vector3.new(W * 0.7, 2.4, 0.4), base * CFrame.new(0, total - 1.6, -D / 2 - 0.3), o.SignColor or timber, M.Wood)
		Build.Sign(plate, Enum.NormalId.Front, o.Sign)
	end

	-- auvent rayé
	if o.Awning then
		local depth = o.AwningDepth or 7
		local stripes = 8
		local aw = W * 0.9 / stripes
		for i = 0, stripes - 1 do
			local x = -W * 0.45 + aw * (i + 0.5)
			Build.Box(m, Vector3.new(aw, 0.3, depth), base * CFrame.new(x, doorH + 1.6, -D / 2 - depth / 2) * CFrame.Angles(math.rad(-14), 0, 0), i % 2 == 0 and o.Awning[1] or o.Awning[2], M.Fabric)
		end
		for _, x in ipairs({ -W * 0.45, W * 0.45 }) do
			Build.Box(m, Vector3.new(0.5, doorH + 0.5, 0.5), base * CFrame.new(x, (doorH + 0.5) / 2, -D / 2 - depth + 0.3), timber, M.Wood)
		end
	end
	return m
end

---------------------------------------------------------------- boutiques
local SHOP_STYLE = {
	Sell = { Wall = Color3.fromRGB(235, 225, 200), Roof = Color3.fromRGB(60, 140, 90), Awning = { Color3.fromRGB(60, 170, 90), Color3.new(1, 1, 1) }, Npc = { shirt = Color3.fromRGB(60, 150, 90), hat = "chef", apron = Color3.new(1, 1, 1) } },
	Rods = { Wall = Color3.fromRGB(230, 215, 180), Roof = C.RoofBlue, Awning = { Color3.fromRGB(60, 120, 210), Color3.new(1, 1, 1) }, Npc = { shirt = Color3.fromRGB(60, 110, 200), hat = "cap", hatColor = Color3.fromRGB(40, 90, 180) } },
	Baits = { Wall = Color3.fromRGB(240, 220, 190), Roof = Color3.fromRGB(200, 120, 50), Awning = { Color3.fromRGB(230, 140, 50), Color3.fromRGB(255, 240, 200) }, Npc = { shirt = Color3.fromRGB(200, 120, 60), hat = "cap", hatColor = Color3.fromRGB(80, 140, 60) } },
	Weapons = { Wall = Color3.fromRGB(170, 160, 150), WallMaterial = M.Cobblestone, Roof = Color3.fromRGB(150, 50, 45), Awning = { Color3.fromRGB(170, 40, 40), Color3.fromRGB(40, 40, 40) }, Npc = { shirt = Color3.fromRGB(90, 90, 100), hat = "hood", apron = Color3.fromRGB(80, 55, 35) } },
	Boats = { Wall = Color3.fromRGB(150, 105, 65), WallMaterial = M.WoodPlanks, Roof = Color3.fromRGB(40, 110, 190), Awning = { Color3.fromRGB(40, 110, 190), Color3.fromRGB(255, 255, 255) }, Npc = { shirt = Color3.fromRGB(240, 240, 240), pants = Color3.fromRGB(40, 60, 110), hat = "cap", hatColor = Color3.fromRGB(40, 110, 190) } },
	Travel = { Wall = Color3.fromRGB(230, 225, 215), Roof = Color3.fromRGB(40, 70, 130), Awning = { Color3.fromRGB(40, 70, 130), Color3.fromRGB(240, 240, 240) }, Npc = { shirt = Color3.fromRGB(30, 50, 110), hat = "captain" } },
}

-- Décor spécifique devant chaque boutique
local function shopProps(m, shopId, front)
	if shopId == "Sell" then
		for i = -1, 1 do
			local crate = front * CFrame.new(i * 3.5, 0, -2)
			S.Crate(m, crate, 2.4)
			Build.Box(m, Vector3.new(2.2, 0.3, 2.2), crate * CFrame.new(0, 2.5, 0), Color3.fromRGB(220, 240, 255), M.Ice)
			for k = 1, 3 do
				Nature.Ellipsoid(m, Vector3.new(0.6, 0.5, 1.6), crate * CFrame.new(R(-0.6, 0.6), 2.9, R(-0.5, 0.5)) * CFrame.Angles(0, R(0, 3), 0), Pick({ Color3.fromRGB(150, 180, 210), Color3.fromRGB(255, 140, 80), Color3.fromRGB(230, 200, 80) }), M.SmoothPlastic)
			end
		end
		-- balance
		Build.VCyl(m, 3, 0.3, (front * CFrame.new(7, 1.5, -1)).Position, C.Iron, M.Metal)
		Build.Box(m, Vector3.new(3, 0.2, 0.2), front * CFrame.new(7, 3, -1), C.Iron, M.Metal)
		for _, x in ipairs({ 5.6, 8.4 }) do
			Build.VCyl(m, 0.15, 1.2, (front * CFrame.new(x, 2.2, -1)).Position, C.Gold, M.Metal)
		end
	elseif shopId == "Rods" then
		local rack = front * CFrame.new(-8, 0, -1)
		Build.Box(m, Vector3.new(6, 0.5, 1), rack * CFrame.new(0, 1, 0), C.Wood, M.Wood)
		Build.Box(m, Vector3.new(6, 0.5, 1), rack * CFrame.new(0, 6, 0.8), C.Wood, M.Wood)
		for i = 0, 4 do
			local col = Pick({ Color3.fromRGB(200, 180, 110), Color3.fromRGB(60, 160, 220), Color3.fromRGB(170, 175, 185), Color3.fromRGB(255, 110, 150) })
			Build.BeamBetween(m, (rack * CFrame.new(-2.4 + i * 1.2, 1.2, 0)).Position, (rack * CFrame.new(-2.4 + i * 1.2, 9, 1)).Position, 0.2, 0.2, col, M.SmoothPlastic)
		end
		Build.Ball(m, 1.2, (front * CFrame.new(8, 0.6, -2)).Position, Color3.fromRGB(255, 255, 255), M.SmoothPlastic)
		Build.Ball(m, 0.6, (front * CFrame.new(8, 1.3, -2)).Position, Color3.fromRGB(230, 40, 40), M.SmoothPlastic)
	elseif shopId == "Baits" then
		for i = 0, 3 do
			local p = (front * CFrame.new(-9 + i * 2.6, 0, -2)).Position
			Build.VCyl(m, 2, 2, p + UP, Pick({ Color3.fromRGB(80, 130, 200), Color3.fromRGB(200, 80, 60), Color3.fromRGB(230, 200, 60) }), M.SmoothPlastic)
			for _ = 1, 3 do
				Build.Box(m, Vector3.new(0.25, 0.25, 1), CFrame.new(p + Vector3.new(R(-0.5, 0.5), 2.1, R(-0.5, 0.5))) * CFrame.Angles(0, R(0, 3), 0), Color3.fromRGB(210, 120, 120), M.SmoothPlastic)
			end
		end
	elseif shopId == "Weapons" then
		-- enclume + râtelier d'armes
		local anvil = front * CFrame.new(8, 0, -2)
		Build.Box(m, Vector3.new(1.4, 1.6, 1.4), anvil * CFrame.new(0, 0.8, 0), C.Iron, M.Metal)
		Build.Box(m, Vector3.new(1.6, 0.8, 3.2), anvil * CFrame.new(0, 2, 0), C.Iron, M.Metal)
		local rack = front * CFrame.new(-8, 0, -1)
		Build.Box(m, Vector3.new(6, 0.5, 1), rack * CFrame.new(0, 4, 0), C.Wood, M.Wood)
		for i = 0, 3 do
			local x = -2.2 + i * 1.5
			Build.Box(m, Vector3.new(0.3, 4, 0.1), rack * CFrame.new(x, 2.4, -0.6), Color3.fromRGB(200, 200, 210), M.Metal)
			Build.Box(m, Vector3.new(1, 0.25, 0.3), rack * CFrame.new(x, 4.6, -0.6), C.Gold, M.Metal)
		end
		local shield = Build.Cyl(m, 0.3, 3.4, rack * CFrame.new(0, 7, 0.3) * CFrame.Angles(0, math.rad(90), 0), Color3.fromRGB(170, 40, 40), M.Metal)
		Build.Cyl(m, 0.4, 1.2, shield.CFrame, C.Gold, M.Metal)
	elseif shopId == "Boats" then
		-- ancre, rouleaux de cordage et petite coque en réparation
		local anchor = front * CFrame.new(-8, 0, -2)
		Build.Box(m, Vector3.new(0.6, 5, 0.6), anchor * CFrame.new(0, 2.8, 0), C.Iron, M.Metal)
		Build.Box(m, Vector3.new(3.4, 0.6, 0.6), anchor * CFrame.new(0, 4.6, 0), C.Iron, M.Metal)
		Build.Box(m, Vector3.new(3.6, 0.6, 0.6), anchor * CFrame.new(0, 0.6, 0), C.Iron, M.Metal)
		Build.VCyl(m, 1, 1.2, (anchor * CFrame.new(0, 5.6, 0)).Position, C.Iron, M.Metal)
		for i = 0, 1 do
			Build.VCyl(m, 0.8, 2.4, (front * CFrame.new(7 + i * 2.6, 0.4, -2)).Position, C.Rope, M.Fabric)
		end
		-- barque en réparation posée sur des tréteaux
		local yardBoat = front * CFrame.new(0, 3.2, -11) * CFrame.Angles(0, math.rad(90), 0)
		for _, dz in ipairs({ -3.5, 3.5 }) do
			Build.Box(m, Vector3.new(5.6, 2.8, 0.8), yardBoat * CFrame.new(0, -1.7, dz), C.DarkWood, M.Wood)
		end
		S.Rowboat(m, yardBoat, Color3.fromRGB(40, 110, 190))
		Build.Box(m, Vector3.new(0.6, 0.6, 3), yardBoat * CFrame.new(3.4, -2.8, 0) * CFrame.Angles(0, 0.4, 0), C.LightWood, M.WoodPlanks)
	elseif shopId == "Travel" then
		-- mappemonde + barre de bateau
		Build.Box(m, Vector3.new(5, 0.3, 3.5), front * CFrame.new(-8, 3.6, -2), Color3.fromRGB(230, 210, 160), M.Fabric)
		local wheel = front * CFrame.new(8, 3.5, -1.5)
		Build.Cyl(m, 0.4, 3.2, wheel * CFrame.Angles(0, math.rad(90), 0), C.Wood, M.Wood)
		for k = 0, 3 do
			Build.Box(m, Vector3.new(0.25, 4.4, 0.25), wheel * CFrame.Angles(0, 0, k * math.pi / 4), C.Wood, M.Wood)
		end
		Build.Box(m, Vector3.new(0.5, 3.5, 0.5), front * CFrame.new(8, 1.75, -1.2), C.DarkWood, M.Wood)
	end
end

-- Boutique complète : maison + comptoir + PNJ + ProximityPrompt
function S.Shop(parent, cf, shopId, name)
	local st = SHOP_STYLE[shopId] or SHOP_STYLE.Sell
	local W, D = 24, 18
	local m = S.House(parent, cf, {
		Name = "Shop_" .. shopId,
		W = W, D = D, H = 11, Floors = 2,
		Wall = st.Wall, WallMaterial = st.WallMaterial, Roof = st.Roof,
		Shutters = st.Roof, Sign = name, Awning = st.Awning, AwningDepth = 9,
	})
	local front = cf * CFrame.new(0, 1, -D / 2 - 8)
	-- comptoir
	local counter = Build.Box(m, Vector3.new(14, 3.6, 2.4), front * CFrame.new(0, 1.8, 0), C.Wood, M.WoodPlanks)
	Build.Box(m, Vector3.new(14.6, 0.4, 3), front * CFrame.new(0, 3.8, 0), C.LightWood, M.Wood)
	counter:SetAttribute("ShopId", shopId)
	S.NPC(m, front * CFrame.new(0, 0, 2.8), st.Npc)
	shopProps(m, shopId, front * CFrame.new(0, 0, -1))

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Parler"
	prompt.ObjectText = name
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 16
	prompt.RequiresLineOfSight = false
	prompt.Parent = counter
	Build.Label(counter, name, Color3.fromRGB(255, 240, 180), Vector3.new(0, 14, 0), 160)
	return m, counter
end

---------------------------------------------------------------- îles : pontons, arches
-- Ponton détaillé depuis "start" dans la direction "dir". Renvoie le point au bout.
function S.Dock(parent, start, dir, length, width, deckY)
	local m = Build.Model("Dock", parent)
	width = width or 12
	deckY = deckY or Build.SEA + 3
	local right = Vector3.new(-dir.Z, 0, dir.X)
	local look = CFrame.lookAt(Vector3.new(start.X, deckY, start.Z), Vector3.new(start.X, deckY, start.Z) + dir)
	-- planches
	local plank = 3
	for i = 0, math.floor(length / plank) - 1 do
		local shade = (i % 3 == 0) and C.Wood or C.LightWood
		Build.Box(m, Vector3.new(width, 0.8, plank - 0.25), look * CFrame.new(0, 0, -(i + 0.5) * plank), shade, M.WoodPlanks)
	end
	-- poutres + pilotis + cordes
	for _, sx in ipairs({ -1, 1 }) do
		Build.Box(m, Vector3.new(0.8, 1, length), look * CFrame.new(sx * (width / 2 - 0.4), -0.6, -length / 2), C.DarkWood, M.Wood)
		local prev
		for z = 0, length, 8 do
			local p = (look * CFrame.new(sx * (width / 2 - 0.4), 0, -z)).Position
			Build.VCyl(m, 14, 1.3, p + Vector3.new(0, -5, 0), C.DarkWood, M.Wood)
			Build.Ball(m, 1.4, p + UP * 2.2, C.DarkWood, M.Wood)
			local top = p + UP * 2
			if prev then
				Build.CylBetween(m, prev, top, 0.25, C.Rope, M.Fabric, { CanCollide = false })
			end
			prev = top
		end
	end
	-- lanternes et bollards au bout
	local tip = look * CFrame.new(0, 0, -length)
	for _, sx in ipairs({ -1, 1 }) do
		Build.Box(m, Vector3.new(0.4, 5, 0.4), tip * CFrame.new(sx * (width / 2 - 0.4), 3, 0.5), C.DarkWood, M.Wood)
		S.Lantern(m, tip * CFrame.new(sx * (width / 2 - 0.4), 6, 0.5))
	end
	S.Barrel(m, (look * CFrame.new(width / 2 - 2, 0.4, -length * 0.6)).Position)
	S.Crate(m, look * CFrame.new(-width / 2 + 2, 0.4, -length * 0.4) * CFrame.Angles(0, 0.3, 0), 2.4)
	return tip.Position, m
end

-- Arche d'entrée avec panneau
function S.Arch(parent, cf, text, color, material)
	local m = Build.Model("Arch", parent)
	local col = color or C.Stone
	for _, x in ipairs({ -9, 9 }) do
		Build.Box(m, Vector3.new(3, 1.5, 3), cf * CFrame.new(x, 0.75, 0), col:Lerp(Color3.new(0, 0, 0), 0.2), material or M.Cobblestone)
		Build.Box(m, Vector3.new(2.2, 16, 2.2), cf * CFrame.new(x, 8, 0), col, material or M.Cobblestone)
		local torch = Build.Box(m, Vector3.new(0.8, 0.8, 0.8), cf * CFrame.new(x, 17, 0), Color3.fromRGB(255, 140, 40), M.Neon)
		Build.Fire(torch, 3, 6)
		Build.Light(torch, Color3.fromRGB(255, 160, 70), 22, 2)
	end
	Build.Box(m, Vector3.new(22, 2, 2.6), cf * CFrame.new(0, 16, 0), C.DarkWood, M.Wood)
	local board = Build.Box(m, Vector3.new(16, 4, 0.6), cf * CFrame.new(0, 13, -0.6), C.Wood, M.WoodPlanks)
	Build.Sign(board, Enum.NormalId.Front, text, color and color:Lerp(Color3.new(1, 1, 1), 0.5))
	Build.Sign(board, Enum.NormalId.Back, text, color and color:Lerp(Color3.new(1, 1, 1), 0.5))
	return m
end

-- Panneau "Appeler mon bateau" : le bateau apparaît à spawnPos, tourné vers dir
function S.BoatPost(parent, pos, spawnPos, dir)
	local m = Build.Model("BoatPost", parent)
	Build.Box(m, Vector3.new(1, 9, 1), CFrame.new(pos + UP * 4.5), C.DarkWood, M.Wood)
	local board = Build.Box(m, Vector3.new(7, 3, 0.5), CFrame.lookAt(pos + UP * 8, pos + UP * 8 + dir), Color3.fromRGB(40, 110, 190), M.WoodPlanks)
	Build.Sign(board, Enum.NormalId.Front, "🚤 Bateaux")
	Build.Sign(board, Enum.NormalId.Back, "🚤 Bateaux")
	-- bouée accrochée
	Build.Cyl(m, 0.6, 2.6, CFrame.new(pos + UP * 4) * CFrame.lookAt(Vector3.zero, dir) * CFrame.new(0, 0, -0.8) * CFrame.Angles(0, math.rad(90), 0), Color3.fromRGB(230, 60, 40))
	local base = Build.Box(m, Vector3.new(2, 1, 2), CFrame.new(pos + UP * 0.5), C.DarkStone, M.Cobblestone)
	base:SetAttribute("BoatSpawn", spawnPos)
	base:SetAttribute("BoatDir", dir)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Appeler mon bateau"
	prompt.ObjectText = "Ponton"
	prompt.KeyboardKeyCode = Enum.KeyCode.B
	prompt.HoldDuration = 0.3
	prompt.MaxActivationDistance = 14
	prompt.RequiresLineOfSight = false
	prompt.Parent = base
	return m
end

---------------------------------------------------------------- port
-- Navire (proue vers -Z). o = { scale, sail, pirate, wreck, hull }
function S.Ship(parent, cf, o)
	o = o or {}
	local m = Build.Model(o.wreck and "Shipwreck" or "Ship", parent)
	local s = o.scale or 1
	local L, W, H = 44 * s, 13 * s, 7 * s
	local hull = o.hull or Color3.fromRGB(110, 70, 40)
	local sailCol = o.sail or Color3.fromRGB(245, 240, 225)
	local stripe = o.pirate and Color3.fromRGB(30, 30, 30) or Color3.fromRGB(220, 180, 60)
	if o.wreck then
		cf = cf * CFrame.Angles(math.rad(8), 0, math.rad(18)) * CFrame.new(0, -3 * s, 0)
		hull = hull:Lerp(Color3.fromRGB(60, 60, 50), 0.4)
		sailCol = Color3.fromRGB(150, 140, 120)
	end
	-- coque
	Build.Box(m, Vector3.new(W, H, L * 0.62), cf, hull, M.WoodPlanks)
	Build.Box(m, Vector3.new(W * 0.55, H * 0.6, L * 0.75), cf * CFrame.new(0, -H * 0.55, -L * 0.03), hull:Lerp(Color3.new(0, 0, 0), 0.3), M.WoodPlanks)
	local bowSteps = { { 0.78, 0.36 }, { 0.55, 0.42 }, { 0.3, 0.475 } }
	for _, b in ipairs(bowSteps) do
		Build.Box(m, Vector3.new(W * b[1], H, L * 0.07), cf * CFrame.new(0, 0, -L * b[2]), hull, M.WoodPlanks)
	end
	for _, sx in ipairs({ -1, 1 }) do
		Build.BeamBetween(m, (cf * CFrame.new(sx * W / 2, 0, -L * 0.31)).Position, (cf * CFrame.new(0, 0, -L * 0.52)).Position, 0.6, H, hull, M.WoodPlanks)
	end
	-- château arrière
	Build.Box(m, Vector3.new(W * 0.95, H * 1.7, L * 0.2), cf * CFrame.new(0, H * 0.35, L * 0.37), hull, M.WoodPlanks)
	for i = -1, 1 do
		Build.Box(m, Vector3.new(1.4 * s, 1.2 * s, 0.3), cf * CFrame.new(i * 3 * s, H * 0.6, L * 0.475), Color3.fromRGB(255, 210, 120), M.Neon)
	end
	-- bandes + pont
	Build.Box(m, Vector3.new(W + 0.2, 0.9 * s, L * 0.62), cf * CFrame.new(0, H * 0.2, 0), stripe, M.WoodPlanks)
	Build.Box(m, Vector3.new(W - 1, 0.4, L * 0.62), cf * CFrame.new(0, H / 2, 0), C.LightWood, M.WoodPlanks)
	-- bastingage
	for _, sx in ipairs({ -1, 1 }) do
		Build.Box(m, Vector3.new(0.5, 0.5, L * 0.62), cf * CFrame.new(sx * (W / 2 - 0.25), H / 2 + 2.2 * s, 0), C.DarkWood, M.Wood)
		for z = -L * 0.3, L * 0.3, 3 * s do
			Build.Box(m, Vector3.new(0.4, 2.2 * s, 0.4), cf * CFrame.new(sx * (W / 2 - 0.25), H / 2 + 1.1 * s, z), C.DarkWood, M.Wood)
		end
		-- hublots / canons
		for k = -2, 2 do
			local p = cf * CFrame.new(sx * (W / 2 + 0.05), -H * 0.1, k * L * 0.1)
			if o.pirate then
				Build.Cyl(m, 3 * s, 1 * s, p * CFrame.new(sx * 0.8 * s, 0, 0), Color3.fromRGB(30, 30, 30), M.Metal)
			else
				Build.Cyl(m, 0.3, 1.2 * s, p, Color3.fromRGB(240, 220, 150), M.Neon)
			end
		end
	end
	-- beaupré
	Build.CylBetween(m, (cf * CFrame.new(0, H * 0.4, -L * 0.48)).Position, (cf * CFrame.new(0, H * 1.2, -L * 0.7)).Position, 0.8 * s, C.DarkWood, M.Wood)
	-- mâts, vergues, voiles
	local masts = { { -0.18, 34 }, { 0.12, 28 } }
	for i, mast in ipairs(masts) do
		local z = L * mast[1]
		local h = mast[2] * s
		local broken = o.wreck and i == 1
		local mh = broken and h * 0.45 or h
		Build.VCyl(m, mh, 1.3 * s, (cf * CFrame.new(0, H / 2 + mh / 2, z)).Position, C.DarkWood, M.Wood)
		if not broken then
			for k, frac in ipairs({ 0.45, 0.8 }) do
				local y = H / 2 + h * frac
				local sw = W * (k == 1 and 1.5 or 1.1)
				Build.Cyl(m, sw, 0.5 * s, cf * CFrame.new(0, y + 3 * s, z), C.DarkWood, M.Wood)
				local sail = Build.Box(m, Vector3.new(sw * 0.92, 7 * s, 0.3), cf * CFrame.new(0, y - 0.6 * s, z - 0.8 * s) * CFrame.Angles(math.rad(-6), 0, 0), sailCol, M.Fabric, { CanCollide = false, Transparency = o.wreck and 0.3 or 0 })
				if o.pirate and k == 1 then
					Build.Sign(sail, Enum.NormalId.Front, "☠", Color3.fromRGB(30, 30, 30))
				end
			end
			-- nid de pie + drapeau
			Build.VCyl(m, 1.4 * s, 3.4 * s, (cf * CFrame.new(0, H / 2 + h * 0.92, z)).Position, C.Wood, M.WoodPlanks)
			local flag = Build.Box(m, Vector3.new(0.1, 2.4 * s, 4 * s), cf * CFrame.new(0, H / 2 + h + 1.2 * s, z + 2 * s), o.pirate and Color3.fromRGB(20, 20, 20) or Color3.fromRGB(220, 50, 50), M.Fabric, { CanCollide = false })
			if o.pirate then
				Build.Sign(flag, Enum.NormalId.Left, "☠", Color3.new(1, 1, 1))
				Build.Sign(flag, Enum.NormalId.Right, "☠", Color3.new(1, 1, 1))
			end
		end
	end
	-- haubans
	for _, sx in ipairs({ -1, 1 }) do
		Build.CylBetween(m, (cf * CFrame.new(sx * W / 2, H / 2 + 2, -L * 0.25)).Position, (cf * CFrame.new(0, H / 2 + 26 * s, -L * 0.18)).Position, 0.15, C.Rope, M.Fabric, { CanCollide = false })
		Build.CylBetween(m, (cf * CFrame.new(sx * W / 2, H / 2 + 2, L * 0.05)).Position, (cf * CFrame.new(0, H / 2 + 22 * s, L * 0.12)).Position, 0.15, C.Rope, M.Fabric, { CanCollide = false })
	end
	-- barre
	local wheel = cf * CFrame.new(0, H * 1.5 + 2 * s, L * 0.3)
	Build.Cyl(m, 0.4, 2.6 * s, wheel * CFrame.Angles(0, math.rad(90), 0), C.Wood, M.Wood)
	S.Barrel(m, (cf * CFrame.new(W * 0.3, H / 2, -L * 0.05)).Position)
	S.Crate(m, cf * CFrame.new(-W * 0.3, H / 2, L * 0.02), 2.6)
	return m
end

-- Petite barque décorative : carène en V, proue effilée, bancs, rames, cordage
function S.Rowboat(parent, cf, color)
	local m = Build.Model("Rowboat", parent)
	local col = color or Pick({ Color3.fromRGB(200, 60, 50), Color3.fromRGB(60, 120, 200), Color3.fromRGB(240, 240, 240) })
	local inside = C.LightWood
	-- carène : couches de plus en plus étroites vers le bas
	for i, ly in ipairs({ { 5, 1.2, 0.6, 8.6 }, { 3.8, 0.7, -0.35, 8 }, { 2, 0.5, -0.9, 8.6 } }) do
		local w, h, y, len = ly[1], ly[2], ly[3], ly[4]
		local c2 = i == 1 and col or col:Lerp(Color3.new(0, 0, 0), 0.15 * i)
		Build.Box(m, Vector3.new(w, h, len), cf * CFrame.new(0, y, 0.6), c2, M.WoodPlanks)
		-- proue effilée
		for k, f in ipairs({ 0.8, 0.58, 0.36, 0.16 }) do
			Build.Box(m, Vector3.new(w * f, h, 0.8), cf * CFrame.new(0, y + k * 0.06, 0.6 - len / 2 - (k - 0.5) * 0.8), c2, M.WoodPlanks)
		end
		-- poupe arrondie
		Build.Box(m, Vector3.new(w * 0.9, h, 0.6), cf * CFrame.new(0, y, 0.6 + len / 2 + 0.2), c2, M.WoodPlanks)
	end
	-- intérieur en bois clair + bandes
	Build.Box(m, Vector3.new(4.2, 0.2, 8.4), cf * CFrame.new(0, 1.05, 0.6), inside, M.WoodPlanks)
	for _, sx in ipairs({ -1, 1 }) do
		Build.Box(m, Vector3.new(0.35, 0.3, 9), cf * CFrame.new(sx * 2.55, 1.3, 0.4), col:Lerp(Color3.new(0, 0, 0), 0.4), M.Wood)
		Build.Box(m, Vector3.new(0.08, 0.25, 8.4), cf * CFrame.new(sx * 2.52, 0.55, 0.6), Color3.fromRGB(245, 245, 245))
	end
	Build.Box(m, Vector3.new(0.35, 1.6, 0.5), cf * CFrame.new(0, 0.7, -4.3) * CFrame.Angles(math.rad(-15), 0, 0), C.DarkWood, M.Wood)
	-- bancs + coussin
	for _, z in ipairs({ -1.2, 2.4 }) do
		Build.Box(m, Vector3.new(4.4, 0.3, 1.1), cf * CFrame.new(0, 1.35, z), C.Wood, M.Wood)
	end
	Build.Box(m, Vector3.new(3.4, 0.3, 0.9), cf * CFrame.new(0, 1.6, 2.4), Color3.fromRGB(70, 110, 170), M.Fabric)
	-- rames posées
	for _, sx in ipairs({ -1, 1 }) do
		Build.BeamBetween(m, (cf * CFrame.new(sx * 1.2, 1.7, -2.5)).Position, (cf * CFrame.new(sx * 1.6, 1.7, 3.5)).Position, 0.22, 0.22, C.LightWood, M.Wood)
		Build.Box(m, Vector3.new(0.12, 0.7, 1.4), cf * CFrame.new(sx * 1.6, 1.7, 4.1), C.LightWood, M.Wood)
	end
	-- cordage
	Build.Cyl(m, 0.35, 1.2, cf * CFrame.new(-1.2, 1.35, -3) * CFrame.Angles(0, 0, math.rad(90)), C.Rope, M.Fabric)
	return m
end

function S.Lighthouse(parent, pos)
	local m = Build.Model("Lighthouse", parent)
	local y = pos.Y
	Build.VCyl(m, 6, 22, Vector3.new(pos.X, y + 1, pos.Z), C.DarkStone, M.Cobblestone)
	local h = 0
	for i = 0, 6 do
		local d = 14 - i * 0.8
		Build.VCyl(m, 6, d, Vector3.new(pos.X, y + 7 + h, pos.Z), i % 2 == 0 and Color3.fromRGB(230, 50, 50) or Color3.fromRGB(245, 245, 245), M.SmoothPlastic)
		h += 6
	end
	local top = y + 4 + h
	-- porte + fenêtres
	Build.Box(m, Vector3.new(4, 7, 1), CFrame.new(pos.X, y + 7.5, pos.Z - 7.2), C.Wood, M.WoodPlanks)
	for i = 1, 3 do
		Build.Box(m, Vector3.new(1.6, 2.6, 0.8), CFrame.new(pos.X, y + 8 + i * 9, pos.Z - (14 - i * 1.6) / 2 - 0.1), C.Glass, M.Glass)
	end
	-- balcon
	Build.VCyl(m, 1, 16, Vector3.new(pos.X, top + 0.5, pos.Z), C.Iron, M.Metal)
	for k = 0, 15 do
		local a = k / 16 * math.pi * 2
		Build.Box(m, Vector3.new(0.3, 3, 0.3), CFrame.new(pos.X + math.cos(a) * 7.6, top + 2.5, pos.Z + math.sin(a) * 7.6), C.Iron, M.Metal)
	end
	Build.VCyl(m, 0.3, 15.6, Vector3.new(pos.X, top + 4, pos.Z), C.Iron, M.Metal)
	-- lanterne
	Build.VCyl(m, 7, 9, Vector3.new(pos.X, top + 4.5, pos.Z), C.Glass, M.Glass, { Transparency = 0.5 })
	local bulb = Build.Ball(m, 4, Vector3.new(pos.X, top + 4.5, pos.Z), Color3.fromRGB(255, 240, 160), M.Neon)
	Build.Light(bulb, Color3.fromRGB(255, 240, 180), 60, 3)
	local spot = Instance.new("SpotLight")
	spot.Range = 60
	spot.Angle = 50
	spot.Brightness = 4
	spot.Face = Enum.NormalId.Front
	spot.Parent = bulb
	-- toit
	for i = 0, 3 do
		Build.VCyl(m, 1.5, 11 - i * 2.8, Vector3.new(pos.X, top + 8.5 + i * 1.4, pos.Z), Color3.fromRGB(200, 40, 40), M.SmoothPlastic)
	end
	Build.Ball(m, 1.6, Vector3.new(pos.X, top + 14.5, pos.Z), C.Gold, M.Metal)
	return m
end

function S.Crane(parent, cf)
	local m = Build.Model("Crane", parent)
	for _, x in ipairs({ -2.5, 2.5 }) do
		for _, z in ipairs({ -2.5, 2.5 }) do
			Build.Box(m, Vector3.new(1, 22, 1), cf * CFrame.new(x, 11, z), C.DarkWood, M.Wood)
		end
	end
	for y = 5, 20, 7.5 do
		Build.Box(m, Vector3.new(6, 0.7, 6), cf * CFrame.new(0, y, 0), C.Wood, M.Wood)
	end
	Build.Box(m, Vector3.new(1.2, 1.2, 26), cf * CFrame.new(0, 22.5, -9), C.Wood, M.Wood)
	Build.CylBetween(m, (cf * CFrame.new(0, 22, -21)).Position, (cf * CFrame.new(0, 8, -21)).Position, 0.25, C.Rope, M.Fabric, { CanCollide = false })
	S.Crate(m, cf * CFrame.new(0, 5.2, -21), 3)
	Build.Box(m, Vector3.new(1.2, 1.2, 1.2), cf * CFrame.new(0, 8.3, -21), C.Iron, M.Metal)
	return m
end

function S.MarketStall(parent, cf, color)
	local m = Build.Model("MarketStall", parent)
	local col = color or Pick({ Color3.fromRGB(220, 60, 60), Color3.fromRGB(60, 120, 220), Color3.fromRGB(240, 180, 40) })
	for _, x in ipairs({ -4.5, 4.5 }) do
		for _, z in ipairs({ -3, 3 }) do
			Build.Box(m, Vector3.new(0.6, 8, 0.6), cf * CFrame.new(x, 4, z), C.Wood, M.Wood)
		end
	end
	Build.Box(m, Vector3.new(10, 3, 3), cf * CFrame.new(0, 1.5, -2), C.LightWood, M.WoodPlanks)
	for i = 0, 5 do
		Build.Box(m, Vector3.new(10.6 / 6, 0.25, 8), cf * CFrame.new(-5.3 + (i + 0.5) * 10.6 / 6, 8.4, 0) * CFrame.Angles(math.rad(10), 0, 0), i % 2 == 0 and col or Color3.new(1, 1, 1), M.Fabric)
	end
	for _ = 1, 10 do
		Build.Ball(m, R(0.6, 1), (cf * CFrame.new(R(-4, 4), 3.4, R(-3, -1))).Position, Pick({ Color3.fromRGB(230, 50, 50), Color3.fromRGB(255, 200, 40), Color3.fromRGB(120, 200, 60), Color3.fromRGB(255, 140, 40) }), M.SmoothPlastic)
	end
	S.Barrel(m, (cf * CFrame.new(6, 0, -3)).Position)
	return m
end

-- Fontaine réaliste : bassin rempli de vraie eau (Terrain), margelle en pierre,
-- deux vasques avec rideaux d'eau (particules), 4 jets en arc, jet au sommet, lumières sous l'eau
function S.Fountain(parent, pos)
	local m = Build.Model("Fountain", parent)
	local Terrain = workspace.Terrain
	local stone = Color3.fromRGB(215, 210, 200)
	local stoneDark = Color3.fromRGB(170, 165, 155)
	local waterTint = Color3.fromRGB(110, 190, 235)
	local RAD = 13
	local y = pos.Y

	-- bassin : on creuse puis on remplit d'eau Terrain (animée, transparente)
	Terrain:FillCylinder(CFrame.new(pos.X, y + 1, pos.Z), 8, RAD + 0.5, Enum.Material.Air)
	Terrain:FillCylinder(CFrame.new(pos.X, y - 4.5, pos.Z), 3, RAD + 3, Enum.Material.Slate)
	Terrain:FillCylinder(CFrame.new(pos.X, y - 1.6, pos.Z), 2.8, RAD + 0.5, Enum.Material.Water)
	Build.VCyl(m, 0.4, RAD * 2 + 1, Vector3.new(pos.X, y - 3, pos.Z), Color3.fromRGB(70, 120, 140), M.Slate)
	-- pièces au fond
	for _ = 1, 14 do
		local a, d = R(0, math.pi * 2), R(2, RAD - 2)
		Build.Cyl(m, 0.12, 0.6, CFrame.new(pos.X + math.cos(a) * d, y - 2.7, pos.Z + math.sin(a) * d) * CFrame.Angles(R(-0.2, 0.2), R(0, 6), math.rad(90)), C.Gold, M.Metal, { CanCollide = false })
	end
	-- lumières sous l'eau
	for k = 0, 3 do
		local a = k * math.pi / 2 + math.pi / 4
		local l = Build.Box(m, Vector3.new(0.6, 0.3, 0.6), CFrame.new(pos.X + math.cos(a) * (RAD - 2), y - 2.6, pos.Z + math.sin(a) * (RAD - 2)), Color3.fromRGB(160, 220, 255), M.Neon, { CanCollide = false })
		Build.Light(l, Color3.fromRGB(120, 200, 255), 14, 1.2)
	end

	-- margelle : 28 blocs en arc + chaperon
	local n = 28
	for k = 0, n - 1 do
		local a = k / n * math.pi * 2
		local cf = CFrame.new(pos.X + math.cos(a) * (RAD + 0.6), y + 0.4, pos.Z + math.sin(a) * (RAD + 0.6)) * CFrame.Angles(0, -a, 0)
		Build.Box(m, Vector3.new(1.6, 2.4, 3.2), cf, k % 2 == 0 and stone or stoneDark, M.Marble)
		Build.Box(m, Vector3.new(2.2, 0.5, 3.4), cf * CFrame.new(0.15, 1.4, 0), stone, M.Marble)
	end

	-- colonne centrale octogonale
	Build.VCyl(m, 2, 6, Vector3.new(pos.X, y - 1.8, pos.Z), stoneDark, M.Marble)
	for k = 0, 1 do
		Build.Box(m, Vector3.new(3, 7, 3), CFrame.new(pos.X, y + 2, pos.Z) * CFrame.Angles(0, math.rad(45 * k), 0), stone, M.Marble)
	end

	-- vasques : plateau + lèvre + disque d'eau + rideau d'eau qui retombe
	local function basin(height, d)
		local c = Vector3.new(pos.X, y + height, pos.Z)
		Build.VCyl(m, 0.9, d, c, stone, M.Marble)
		Build.VCyl(m, 0.5, d + 0.6, c + Vector3.new(0, 0.55, 0), stoneDark, M.Marble)
		Build.VCyl(m, 0.25, d - 0.6, c + Vector3.new(0, 0.75, 0), waterTint, M.Glass, { Transparency = 0.25, CanCollide = false })
		-- dessous sculpté
		Build.VCyl(m, 0.6, d * 0.6, c - Vector3.new(0, 0.7, 0), stoneDark, M.Marble)
		local drops = 14
		for k = 0, drops - 1 do
			local a = k / drops * math.pi * 2
			local e = Build.Box(m, Vector3.new(0.4, 0.2, 0.4), CFrame.new(c + Vector3.new(math.cos(a) * (d / 2 + 0.25), 0.7, math.sin(a) * (d / 2 + 0.25))), waterTint, nil, { Transparency = 1, CanCollide = false, CanQuery = false, Name = "Spill" })
			local p = Build.Particles(e, { Color = Color3.fromRGB(200, 235, 255), Size = 0.35, Rate = 22, Life = 0.4, Speed = 1, LightEmission = 0.15, Acceleration = Vector3.new(math.cos(a) * 3, -40, math.sin(a) * 3), Drag = 0 })
			p.SpreadAngle = Vector2.new(5, 5)
			p.EmissionDirection = Enum.NormalId.Bottom
			p.Lifetime = NumberRange.new(height / 10, height / 9)
		end
	end
	basin(5.8, 13)
	Build.VCyl(m, 3, 1.8, Vector3.new(pos.X, y + 7.6, pos.Z), stone, M.Marble)
	basin(9.2, 6.5)

	-- sommet : pomme de pin en pierre + jet vertical
	Build.VCyl(m, 1.4, 1.2, Vector3.new(pos.X, y + 10.6, pos.Z), stone, M.Marble)
	local top = Build.Ball(m, 1.6, Vector3.new(pos.X, y + 11.8, pos.Z), stone, M.Marble)
	local jet = Build.Particles(top, { Color = Color3.fromRGB(215, 240, 255), Size = 0.45, Rate = 60, Life = 1.1, Speed = 13, LightEmission = 0.2, Acceleration = Vector3.new(0, -28, 0), Drag = 0 })
	jet.SpreadAngle = Vector2.new(9, 9)
	jet.EmissionDirection = Enum.NormalId.Top

	-- 4 jets en arc depuis la margelle vers le centre
	for k = 0, 3 do
		local a = k * math.pi / 2
		local from = Vector3.new(pos.X + math.cos(a) * (RAD - 0.5), y + 1.9, pos.Z + math.sin(a) * (RAD - 0.5))
		-- petite gargouille en forme de poisson
		Nature.Ellipsoid(m, Vector3.new(1.2, 1.1, 2.4), CFrame.lookAt(from, Vector3.new(pos.X, y + 1.9, pos.Z)), stoneDark, M.Marble)
		local nozzle = Build.Box(m, Vector3.new(0.3, 0.3, 0.3), CFrame.lookAt(from, Vector3.new(pos.X, y + 9, pos.Z)) * CFrame.new(0, 0, -1.3), waterTint, nil, { Transparency = 1, CanCollide = false, CanQuery = false })
		local arc = Build.Particles(nozzle, { Color = Color3.fromRGB(205, 235, 255), Size = 0.35, Rate = 40, Life = 1, Speed = 12, LightEmission = 0.15, Acceleration = Vector3.new(0, -32, 0), Drag = 0 })
		arc.SpreadAngle = Vector2.new(3, 3)
		arc.EmissionDirection = Enum.NormalId.Front
	end

	-- brume et éclaboussures à la surface
	Build.Emitter(m, Vector3.new(pos.X, y - 0.2, pos.Z), Vector3.new(14, 0.5, 14), { Color = Color3.fromRGB(235, 248, 255), Texture = "rbxasset://textures/particles/smoke_main.dds", Size = 2.5, Rate = 6, Life = 2, Speed = 0.6, LightEmission = 0.1 })
	return m
end

function S.Statue(parent, pos)
	local m = Build.Model("FishermanStatue", parent)
	local stone = Color3.fromRGB(190, 190, 185)
	Build.Box(m, Vector3.new(8, 4, 8), CFrame.new(pos + UP * 2), C.DarkStone, M.Marble)
	Build.Box(m, Vector3.new(6.5, 1, 6.5), CFrame.new(pos + UP * 4.5), stone, M.Marble)
	local npc = S.NPC(m, CFrame.new(pos + UP * 5) * CFrame.Angles(0, math.pi, 0), { shirt = stone, pants = stone, skin = stone, hat = "captain" })
	npc:ScaleTo(2)
	npc:PivotTo(CFrame.new(pos + UP * 5 + UP * 5) * CFrame.Angles(0, math.pi, 0))
	for _, d in ipairs(npc:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Color = stone
			d.Material = M.Marble
		elseif d:IsA("Decal") then
			d:Destroy()
		end
	end
	Build.CylBetween(m, pos + Vector3.new(3, 9, 0), pos + Vector3.new(7, 19, -2), 0.4, C.DarkStone, M.Marble)
	Nature.Ellipsoid(m, Vector3.new(1.6, 2.2, 5), CFrame.new(pos + Vector3.new(4.5, 10, -3)) * CFrame.Angles(0.4, 0.4, 0), C.Gold, M.Metal)
	local plate = Build.Box(m, Vector3.new(6, 1.6, 0.3), CFrame.new(pos + Vector3.new(0, 2, -4.1)), C.Gold, M.Metal)
	Build.Sign(plate, Enum.NormalId.Front, "Le Premier Pêcheur", Color3.fromRGB(60, 40, 10))
	return m
end

function S.Umbrella(parent, pos, color)
	local m = Build.Model("Umbrella", parent)
	local col = color or Pick({ Color3.fromRGB(230, 60, 60), Color3.fromRGB(60, 140, 230), Color3.fromRGB(250, 200, 50) })
	Build.VCyl(m, 8, 0.3, pos + UP * 4, Color3.new(1, 1, 1), M.Metal)
	for k = 0, 7 do
		local a = k / 8 * math.pi * 2
		Build.Box(m, Vector3.new(2.6, 0.2, 4.2), CFrame.new(pos + UP * 7.6) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -2) * CFrame.Angles(math.rad(-16), 0, 0), k % 2 == 0 and col or Color3.new(1, 1, 1), M.Fabric, { CanCollide = false })
	end
	Build.Box(m, Vector3.new(3, 0.1, 6), CFrame.new(pos + Vector3.new(3.5, 0.05, 0)) * CFrame.Angles(0, R(-0.3, 0.3), 0), Pick({ Color3.fromRGB(255, 140, 180), Color3.fromRGB(120, 220, 200) }), M.Fabric, { CanCollide = false })
	return m
end

---------------------------------------------------------------- îles thématiques
function S.Tent(parent, cf, color)
	local m = Build.Model("Tent", parent)
	local col = color or Pick({ Color3.fromRGB(190, 60, 50), Color3.fromRGB(60, 90, 170), Color3.fromRGB(200, 170, 110) })
	for _, sx in ipairs({ -1, 1 }) do
		Build.Box(m, Vector3.new(6, 0.3, 9), cf * CFrame.new(sx * 2.1, 2.8, 0) * CFrame.Angles(0, 0, sx * math.rad(-50)), col, M.Fabric)
	end
	Build.CylBetween(m, (cf * CFrame.new(0, 0, -4.5)).Position, (cf * CFrame.new(0, 5.2, -4.5)).Position, 0.3, C.Wood, M.Wood)
	Build.CylBetween(m, (cf * CFrame.new(0, 0, 4.5)).Position, (cf * CFrame.new(0, 5.2, 4.5)).Position, 0.3, C.Wood, M.Wood)
	Build.Box(m, Vector3.new(7, 0.1, 10), cf * CFrame.new(0, 0.05, 0), col:Lerp(Color3.new(0, 0, 0), 0.4), M.Fabric)
	return m
end

function S.Igloo(parent, pos)
	local m = Build.Model("Igloo", parent)
	local snow = Color3.fromRGB(240, 248, 255)
	Build.Ball(m, 18, pos, snow, M.Snow)
	for i = 1, 3 do
		Build.VCyl(m, 0.2, 18.2 - i * 3.2, pos + UP * (i * 2.4), Color3.fromRGB(215, 230, 245), M.Ice)
	end
	local door = CFrame.new(pos + Vector3.new(0, 2.5, -9))
	Build.Cyl(m, 6, 6.5, door * CFrame.Angles(0, math.rad(90), 0), snow, M.Snow)
	Build.Cyl(m, 0.3, 4.5, door * CFrame.new(0, -0.3, -3.1) * CFrame.Angles(0, math.rad(90), 0), Color3.fromRGB(30, 40, 60), M.SmoothPlastic)
	return m
end

function S.Snowman(parent, pos)
	local m = Build.Model("Snowman", parent)
	local snow = Color3.fromRGB(245, 250, 255)
	Build.Ball(m, 5, pos + UP * 2.2, snow, M.Snow)
	Build.Ball(m, 3.8, pos + UP * 5.6, snow, M.Snow)
	Build.Ball(m, 2.8, pos + UP * 8.3, snow, M.Snow)
	Build.Box(m, Vector3.new(0.3, 0.3, 1.4), CFrame.new(pos + Vector3.new(0, 8.3, -1.9)), Color3.fromRGB(255, 130, 30), M.SmoothPlastic)
	for _, x in ipairs({ -0.5, 0.5 }) do
		Build.Ball(m, 0.35, pos + Vector3.new(x, 8.8, -1.25), Color3.new(0, 0, 0))
	end
	Build.VCyl(m, 0.3, 2.6, pos + UP * 9.75, Color3.fromRGB(30, 30, 30))
	Build.VCyl(m, 1.8, 1.8, pos + UP * 10.8, Color3.fromRGB(30, 30, 30))
	Build.VCyl(m, 0.5, 3.2, pos + UP * 7.3, Color3.fromRGB(200, 40, 40), M.Fabric)
	for _, sx in ipairs({ -1, 1 }) do
		Build.CylBetween(m, pos + Vector3.new(sx * 1.6, 6, 0), pos + Vector3.new(sx * 4, 7.5, 0), 0.25, C.DarkWood, M.Wood)
	end
	return m
end

function S.Pyramid(parent, pos, size)
	local m = Build.Model("Pyramid", parent)
	Build.Flatten(pos, size + 14, size + 20)
	local steps = 10
	local col = Color3.fromRGB(220, 190, 130)
	for i = 0, steps - 1 do
		local w = size * (1 - i / steps)
		Build.Box(m, Vector3.new(w, size / steps * 0.75, w), CFrame.new(pos + UP * (i + 0.5) * size / steps * 0.75), col:Lerp(Color3.fromRGB(190, 160, 100), (i % 2) * 0.3), M.Sandstone)
	end
	local cap = Build.Box(m, Vector3.new(size / steps, size / steps, size / steps), CFrame.new(pos + UP * (steps * size / steps * 0.75 + size / steps * 0.3)) * CFrame.Angles(0, math.rad(45), 0), C.Gold, M.Neon)
	Build.Light(cap, C.Gold, 30, 2)
	-- entrée
	Build.Box(m, Vector3.new(8, 10, 6), CFrame.new(pos + Vector3.new(0, 5, -size / 2)), Color3.fromRGB(200, 170, 110), M.Sandstone)
	Build.Box(m, Vector3.new(5, 7, 1), CFrame.new(pos + Vector3.new(0, 3.5, -size / 2 - 3)), Color3.fromRGB(30, 20, 10), M.SmoothPlastic)
	return m
end

function S.AdobeHouse(parent, cf, scale)
	local m = Build.Model("AdobeHouse", parent)
	Build.Flatten(cf.Position, 26 * (scale or 1), 24 * (scale or 1))
	local s = scale or 1
	local col = Color3.fromRGB(215, 165, 105)
	local W, D, H = 18 * s, 14 * s, 10 * s
	Build.Box(m, Vector3.new(W, H, D), cf * CFrame.new(0, H / 2, 0), col, M.Sandstone)
	Build.Box(m, Vector3.new(W + 1, 8, D + 1), cf * CFrame.new(0, -3.6, 0), col:Lerp(Color3.new(0, 0, 0), 0.2), M.Sandstone)
	Build.Box(m, Vector3.new(W * 0.55, H * 0.7, D * 0.6), cf * CFrame.new(W * 0.15, H + H * 0.35, D * 0.1), col:Lerp(Color3.new(1, 1, 1), 0.1), M.Sandstone)
	Build.Box(m, Vector3.new(W + 0.6, 0.8, D + 0.6), cf * CFrame.new(0, H, 0), col:Lerp(Color3.new(0, 0, 0), 0.15), M.Sandstone)
	-- poutres qui dépassent
	for i = -3, 3 do
		Build.Cyl(m, 2.5, 0.6, cf * CFrame.new(i * W / 8, H - 1.5, -D / 2 - 0.5) * CFrame.Angles(0, math.rad(90), 0), C.DarkWood, M.Wood)
	end
	Build.Box(m, Vector3.new(4 * s, 7 * s, 0.6), cf * CFrame.new(0, 3.5 * s, -D / 2), Color3.fromRGB(70, 45, 25), M.WoodPlanks)
	for _, x in ipairs({ -W / 3, W / 3 }) do
		Build.Box(m, Vector3.new(2.4, 2.4, 0.6), cf * CFrame.new(x, H * 0.6, -D / 2), Color3.fromRGB(40, 30, 25))
	end
	Build.Box(m, Vector3.new(2.4, 2.4, 0.6), cf * CFrame.new(W * 0.15, H * 1.4, -D * 0.2), Color3.fromRGB(40, 30, 25))
	-- jarres
	for i = 1, 3 do
		local p = (cf * CFrame.new(-W / 2 + i * 2.2, 0, -D / 2 - 2)).Position
		Build.Ball(m, 2, p + UP, Color3.fromRGB(180, 100, 60), M.Slate)
		Build.VCyl(m, 0.8, 1, p + UP * 2.2, Color3.fromRGB(180, 100, 60), M.Slate)
	end
	return m
end

function S.Obelisk(parent, pos, color)
	local m = Build.Model("Obelisk", parent)
	local col = color or Color3.fromRGB(210, 180, 120)
	Build.Box(m, Vector3.new(7, 2, 7), CFrame.new(pos + UP), col:Lerp(Color3.new(0, 0, 0), 0.2), M.Sandstone)
	for i = 0, 4 do
		local w = 4 - i * 0.4
		Build.Box(m, Vector3.new(w, 6, w), CFrame.new(pos + UP * (5 + i * 6)), col, M.Sandstone)
	end
	local top = Build.Box(m, Vector3.new(2, 2, 2), CFrame.new(pos + UP * 35) * CFrame.Angles(0, math.rad(45), math.rad(45)), C.Gold, M.Neon)
	Build.Light(top, C.Gold, 20, 2)
	return m
end

-- Colonne (cassée ou entière), option mousse
function S.Column(parent, pos, h, o)
	o = o or {}
	local m = Build.Model("Column", parent)
	local col = o.color or Color3.fromRGB(170, 170, 160)
	Build.Box(m, Vector3.new(4.4, 1.4, 4.4), CFrame.new(pos + UP * 0.7), col:Lerp(Color3.new(0, 0, 0), 0.15), o.material or M.Limestone)
	local shaft = o.broken and h * R(0.35, 0.7) or h
	Build.VCyl(m, shaft, 3.2, pos + UP * (1.4 + shaft / 2), col, o.material or M.Limestone)
	if o.broken then
		Build.Box(m, Vector3.new(3, 1.6, 3), CFrame.new(pos + Vector3.new(R(-3, 3), 0.8, R(-3, 3))) * CFrame.Angles(R(0, 1), R(0, 3), R(0, 1)), col, o.material or M.Limestone)
	else
		Build.Box(m, Vector3.new(4.6, 1.4, 4.6), CFrame.new(pos + UP * (1.4 + shaft + 0.7)), col:Lerp(Color3.new(0, 0, 0), 0.15), o.material or M.Limestone)
	end
	if o.moss then
		Build.Box(m, Vector3.new(3.4, 0.5, 3.4), CFrame.new(pos + UP * (1.4 + shaft + (o.broken and 0.2 or 1.6))), Color3.fromRGB(80, 150, 55), M.Grass, { CanCollide = false })
		Build.Box(m, Vector3.new(0.4, shaft * 0.6, 0.4), CFrame.new(pos + Vector3.new(1.6, 1.4 + shaft * 0.7, 0)), Color3.fromRGB(70, 140, 50), M.Grass, { CanCollide = false })
	end
	if o.glow then
		local rune = Build.Box(m, Vector3.new(3.3, 0.6, 3.3), CFrame.new(pos + UP * (1.4 + shaft * 0.5)), o.glow, M.Neon)
		Build.Light(rune, o.glow, 12, 1.5)
	end
	return m
end

function S.Brazier(parent, pos, color)
	local m = Build.Model("Brazier", parent)
	Build.Box(m, Vector3.new(1, 4, 1), CFrame.new(pos + UP * 2), C.Iron, M.Metal)
	Build.VCyl(m, 1.4, 3.2, pos + UP * 4.6, C.Iron, M.Metal)
	local coal = Build.VCyl(m, 0.5, 2.8, pos + UP * 5.3, color or Color3.fromRGB(255, 120, 30), M.Neon)
	Build.Fire(coal, 5, 10, color)
	Build.Light(coal, color or Color3.fromRGB(255, 150, 60), 22, 2)
	return m
end

-- Cascade : de "top" jusqu'à la hauteur bottomY
function S.Waterfall(parent, top, bottomY, width, facing)
	local m = Build.Model("Waterfall", parent)
	local h = top.Y - bottomY
	local cf = CFrame.lookAt(top, top + facing)
	for i, t in ipairs({ 0.35, 0.5, 0.65 }) do
		Build.Box(m, Vector3.new(width * (1 - i * 0.12), h, 0.4), cf * CFrame.new(0, -h / 2, -i * 0.6), Color3.fromRGB(150, 210, 245), M.Glass, { Transparency = t, CanCollide = false })
	end
	local foot = cf * CFrame.new(0, -h + 0.5, -3)
	for _ = 1, 8 do
		Build.Ball(m, R(2, 4), (foot * CFrame.new(R(-width / 2, width / 2), 0, R(-2, 2))).Position, Color3.fromRGB(240, 250, 255), M.SmoothPlastic, { Transparency = 0.2, CanCollide = false })
	end
	Build.Emitter(m, foot.Position, Vector3.new(width, 1, 4), { Color = Color3.fromRGB(230, 245, 255), Size = 2, Rate = 25, Life = 2, Speed = 3, LightEmission = 0.2, Texture = "rbxasset://textures/particles/smoke_main.dds" })
	return m
end

function S.Portal(parent, cf, color)
	local m = Build.Model("Portal", parent)
	local col = color or Color3.fromRGB(80, 230, 240)
	local n = 16
	for k = 0, n - 1 do
		local a = k / n * math.pi * 2
		Build.Box(m, Vector3.new(2.4, 2.4, 2), cf * CFrame.new(math.cos(a) * 9, 10 + math.sin(a) * 9, 0) * CFrame.Angles(0, 0, a), k % 2 == 0 and Color3.fromRGB(40, 50, 70) or col, k % 2 == 0 and M.Slate or M.Neon)
	end
	local core = Build.Cyl(m, 0.3, 16, cf * CFrame.new(0, 10, 0) * CFrame.Angles(0, math.rad(90), 0), col, M.ForceField, { Transparency = 0.2, CanCollide = false })
	Build.Light(core, col, 30, 3)
	Build.Particles(core, { Color = col, Size = 0.6, Rate = 30, Life = 2, Speed = 2 })
	return m
end

function S.Buoy(parent, pos, color)
	local m = Build.Model("Buoy", parent)
	local col = color or Color3.fromRGB(230, 60, 40)
	Build.VCyl(m, 3, 3.6, pos + UP * 0.5, col)
	Build.VCyl(m, 0.8, 3.8, pos + UP * 1.2, Color3.new(1, 1, 1))
	for i = 0, 2 do
		Build.VCyl(m, 1, 2.6 - i * 0.8, pos + UP * (2.5 + i), col)
	end
	local light = Build.Ball(m, 0.8, pos + UP * 5.2, Color3.fromRGB(255, 240, 120), M.Neon)
	Build.Light(light, Color3.fromRGB(255, 220, 120), 18, 2)
	return m
end

-- Serpent de mer décoratif : quelques bosses + une tête qui sortent de l'eau
function S.SeaSerpent(parent, pos, dir, color)
	local m = Build.Model("SeaSerpent", parent)
	local col = color or Color3.fromRGB(60, 160, 140)
	local sea = Build.SEA
	for hump = 0, 2 do
		local c = pos + dir * hump * 14
		for k = 0, 8 do
			local a = k / 8 * math.pi
			local p = c + dir * (math.cos(a) * -5) + UP * (sea - 1 + math.sin(a) * 6)
			p = Vector3.new(p.X, sea - 1 + math.sin(a) * 6, p.Z)
			Build.Ball(m, 3.6, p, col, M.SmoothPlastic, { CanCollide = false })
			if k % 2 == 0 then
				Build.Box(m, Vector3.new(0.4, 2, 1.4), CFrame.new(p + UP * 2), col:Lerp(Color3.fromRGB(255, 220, 120), 0.4), M.SmoothPlastic, { CanCollide = false })
			end
		end
	end
	local head = pos - dir * 10 + UP * (sea + 7)
	head = Vector3.new(head.X, sea + 7, head.Z)
	Build.CylBetween(m, Vector3.new(head.X, sea - 1, head.Z) + dir * 3, head, 3.4, col, M.SmoothPlastic, { CanCollide = false })
	local skull = Nature.Ellipsoid(m, Vector3.new(4, 3.5, 6), CFrame.lookAt(head, head - dir), col, M.SmoothPlastic, { CanCollide = false })
	for _, sx in ipairs({ -1, 1 }) do
		Build.Ball(m, 1, (skull.CFrame * CFrame.new(sx * 1.6, 0.8, -1.2)).Position, Color3.fromRGB(255, 230, 60), M.Neon, { CanCollide = false })
	end
	return m
end

function S.SkullRock(parent, pos, size)
	local m = Build.Model("SkullRock", parent)
	local s = size / 40
	local col = Color3.fromRGB(200, 195, 180)
	Build.Ball(m, 40 * s, pos + UP * 26 * s, col, M.Slate)
	Build.Box(m, Vector3.new(26 * s, 12 * s, 22 * s), CFrame.new(pos + Vector3.new(0, 8 * s, -6 * s)), col, M.Slate)
	for _, sx in ipairs({ -1, 1 }) do
		Build.Ball(m, 11 * s, pos + Vector3.new(sx * 8 * s, 26 * s, -15 * s), Color3.fromRGB(25, 20, 20), M.Slate)
	end
	Build.Box(m, Vector3.new(5 * s, 6 * s, 4 * s), CFrame.new(pos + Vector3.new(0, 17 * s, -18 * s)) * CFrame.Angles(0, math.rad(45), 0), Color3.fromRGB(25, 20, 20), M.Slate)
	for i = -2, 2 do
		Build.Box(m, Vector3.new(3.6 * s, 5 * s, 2 * s), CFrame.new(pos + Vector3.new(i * 4.4 * s, 11 * s, -16.5 * s)), Color3.fromRGB(235, 230, 215), M.Slate)
	end
	-- lueur dans les yeux
	for _, sx in ipairs({ -1, 1 }) do
		local eye = Build.Ball(m, 3 * s, pos + Vector3.new(sx * 8 * s, 26 * s, -19 * s), Color3.fromRGB(120, 255, 120), M.Neon)
		Build.Light(eye, Color3.fromRGB(120, 255, 120), 25, 2)
	end
	return m
end

-- Temple englouti / ruines (style grec)
function S.Temple(parent, cf, o)
	o = o or {}
	local m = Build.Model("Temple", parent)
	Build.Flatten(cf.Position, (o.W or 30) + 14, (o.D or 40) + 14)
	local col = o.color or Color3.fromRGB(110, 150, 150)
	local W, D = o.W or 30, o.D or 40
	-- socle enterré (pas de vide sous les marches)
	Build.Box(m, Vector3.new(W + 8, 8, D + 8), cf * CFrame.new(0, -3.9, 0), col:Lerp(Color3.new(0, 0, 0), 0.35), o.material or M.Slate)
	for i = 0, 2 do
		Build.Box(m, Vector3.new(W + 8 - i * 3, 1.5, D + 8 - i * 3), cf * CFrame.new(0, 0.75 + i * 1.5, 0), col:Lerp(Color3.new(0, 0, 0), 0.25 - i * 0.05), o.material or M.Slate)
	end
	local base = cf * CFrame.new(0, 4.5, 0)
	local h = 18
	for _, x in ipairs({ -W / 2 + 2, -W / 6, W / 6, W / 2 - 2 }) do
		for _, z in ipairs({ -D / 2 + 2, D / 2 - 2 }) do
			S.Column(m, (base * CFrame.new(x, 0, z)).Position, h, { color = col, material = o.material or M.Slate, broken = o.ruined and R(0, 1) < 0.35, glow = o.glow, moss = o.moss })
		end
	end
	if not o.ruined then
		Build.Box(m, Vector3.new(W + 2, 2, D + 2), base * CFrame.new(0, h + 3.2, 0), col, o.material or M.Slate)
		for _, sgn in ipairs({ -1, 1 }) do
			Build.Box(m, Vector3.new(W + 3, 1, D / 2 + 2), base * CFrame.new(0, h + 6, sgn * D / 4) * CFrame.Angles(sgn * math.rad(15), 0, 0), col:Lerp(Color3.new(0, 0, 0), 0.15), o.material or M.Slate)
		end
	end
	-- autel / statue
	Build.Box(m, Vector3.new(6, 3, 4), base * CFrame.new(0, 1.5, D / 4), col:Lerp(Color3.new(0, 0, 0), 0.3), o.material or M.Slate)
	if o.glow then
		local orb = Build.Ball(m, 3, (base * CFrame.new(0, 5, D / 4)).Position, o.glow, M.Neon)
		Build.Light(orb, o.glow, 30, 3)
		Build.Particles(orb, { Color = o.glow, Size = 0.4, Rate = 15, Life = 2, Speed = 1.5 })
	end
	return m
end

-- Arche de ruines (jungle)
function S.RuinArch(parent, cf)
	local m = Build.Model("RuinArch", parent)
	local col = Color3.fromRGB(140, 140, 125)
	for _, x in ipairs({ -8, 8 }) do
		for i = 0, 3 do
			Build.Box(m, Vector3.new(4, 4, 4), cf * CFrame.new(x + R(-0.3, 0.3), 2 + i * 4, 0) * CFrame.Angles(0, R(-0.1, 0.1), 0), col:Lerp(Color3.new(0, 0, 0), R(0, 0.2)), M.Cobblestone)
		end
	end
	Build.Box(m, Vector3.new(21, 4, 4.4), cf * CFrame.new(0, 18, 0), col, M.Cobblestone)
	Build.Box(m, Vector3.new(18, 1, 4.6), cf * CFrame.new(0, 20.4, 0), Color3.fromRGB(80, 150, 55), M.Grass)
	for i = 1, 4 do
		Build.Box(m, Vector3.new(0.4, R(4, 10), 0.4), cf * CFrame.new(R(-9, 9), 14, -2.3), Color3.fromRGB(60, 130, 45), M.Grass, { CanCollide = false })
	end
	-- marches + statue de tête
	for i = 0, 3 do
		Build.Box(m, Vector3.new(14 - i * 2, 1, 4), cf * CFrame.new(0, 0.5 + i, 6 + i * 3), col, M.Cobblestone)
	end
	local head = Build.Box(m, Vector3.new(7, 9, 6), cf * CFrame.new(0, 8.5, 18), col, M.Cobblestone)
	for _, sx in ipairs({ -1.6, 1.6 }) do
		Build.Box(m, Vector3.new(1.4, 0.8, 0.3), head.CFrame * CFrame.new(sx, 1.5, -3.1), Color3.fromRGB(120, 255, 140), M.Neon)
	end
	Build.Box(m, Vector3.new(4, 1, 0.4), head.CFrame * CFrame.new(0, -2, -3.1), Color3.fromRGB(50, 50, 45), M.Slate)
	return m
end

return S
