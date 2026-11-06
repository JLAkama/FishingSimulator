-- Végétation et décor naturel détaillés
local Build = require(script.Parent.Build)
local R, RI, Pick = Build.R, Build.RI, Build.Pick
local C = Build.Colors
local M = Enum.Material

local Nature = {}

local UP = Vector3.new(0, 1, 0)

local function ellipsoid(parent, size, cf, color, material, extra)
	local p = Build.Box(parent, size, cf, color, material, extra)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = p
	return p
end
Nature.Ellipsoid = ellipsoid

local function randDir()
	local a = R(0, math.pi * 2)
	return Vector3.new(math.cos(a), 0, math.sin(a))
end

local function leafCluster(m, pos, s, colors, material, count)
	for _ = 1, count or 3 do
		local d = R(4.5, 7) * s
		Build.Ball(m, d, pos + Vector3.new(R(-1.6, 1.6), R(-0.8, 1.2), R(-1.6, 1.6)) * s, Pick(colors), material or M.Grass, { CanCollide = false })
	end
end

---------------------------------------------------------------- arbres
-- o = { scale, trunk, leaves = {colors}, leafMaterial, vines, fruit, branches }
function Nature.Tree(parent, x, z, o)
	o = o or {}
	local s = (o.scale or 1) * R(0.85, 1.2)
	local y = Build.Ground(x, z)
	local m = Build.Model("Tree", parent)
	local trunkColor = o.trunk or C.Wood
	local leaves = o.leaves or { C.Leaf, C.DarkLeaf, Color3.fromRGB(95, 175, 70) }

	-- tronc en 3 segments légèrement tordus
	local pts = { Vector3.new(x, y - 1, z) }
	local d0 = 2.2 * s
	for i = 1, 3 do
		local prev = pts[i]
		table.insert(pts, prev + Vector3.new(R(-1, 1) * s, 5 * s, R(-1, 1) * s))
	end
	for i = 1, 3 do
		local dia = d0 * (1 - (i - 1) * 0.2)
		Build.CylBetween(m, pts[i], pts[i + 1], dia, trunkColor, M.Wood)
		Build.Ball(m, dia, pts[i + 1], trunkColor, M.Wood)
	end
	-- racines
	for _ = 1, 4 do
		local dir = randDir()
		Build.CylBetween(m, pts[1] + UP * 1.6 * s + dir * 0.6 * s, pts[1] + dir * 3 * s - UP * 0.2, 0.8 * s, trunkColor, M.Wood)
	end
	-- branches + feuillages
	local top = pts[4]
	for i = 1, o.branches or 4 do
		local start = pts[3] + (top - pts[3]) * R(0, 0.8)
		local dir = randDir()
		local tip = start + dir * R(4, 6) * s + UP * R(2, 4) * s
		Build.CylBetween(m, start, tip, 0.7 * s, trunkColor, M.Wood)
		leafCluster(m, tip, s, leaves, o.leafMaterial, 3)
		if o.fruit and i % 2 == 0 then
			Build.Ball(m, 0.7 * s, tip - UP * 2.2 * s, o.fruit, M.SmoothPlastic, { CanCollide = false })
		end
	end
	leafCluster(m, top + UP * 2 * s, s * 1.2, leaves, o.leafMaterial, 4)

	-- lianes qui pendent
	if o.vines then
		for _ = 1, RI(3, 6) do
			local from = top + Vector3.new(R(-5, 5), R(-1, 1), R(-5, 5)) * s
			local len = R(5, 11) * s
			Build.Box(m, Vector3.new(0.25, len, 0.25), CFrame.new(from - UP * len / 2), Color3.fromRGB(60, 120, 40), M.Grass, { CanCollide = false })
			for k = 1, 3 do
				Build.Ball(m, 0.6, from - UP * len * k / 4 + Vector3.new(0.3, 0, 0), Color3.fromRGB(80, 160, 60), M.Grass, { CanCollide = false })
			end
		end
	end
	return m
end

function Nature.JungleTree(parent, x, z)
	return Nature.Tree(parent, x, z, {
		scale = R(1.2, 1.7),
		trunk = Color3.fromRGB(100, 75, 50),
		leaves = { Color3.fromRGB(50, 150, 55), Color3.fromRGB(35, 120, 45), Color3.fromRGB(90, 185, 70) },
		vines = true,
		branches = 5,
	})
end

function Nature.GiantTree(parent, x, z)
	local m = Nature.Tree(parent, x, z, {
		scale = 3.6,
		trunk = Color3.fromRGB(95, 70, 48),
		leaves = { Color3.fromRGB(50, 150, 55), Color3.fromRGB(35, 120, 45), Color3.fromRGB(90, 185, 70) },
		vines = true,
		branches = 8,
	})
	m.Name = "GiantTree"
	return m
end

function Nature.Palm(parent, x, z, o)
	o = o or {}
	local s = (o.scale or 1) * R(0.85, 1.25)
	local y = Build.Ground(x, z)
	local m = Build.Model("Palm", parent)
	local lean = randDir()
	local pos = Vector3.new(x, y - 0.5, z)
	local segLen = 2.6 * s
	for k = 0, 6 do
		local a = 0.08 + k * 0.06
		local nxt = pos + (lean * math.sin(a) + UP * math.cos(a)) * segLen
		local dia = (1.6 - k * 0.08) * s
		Build.CylBetween(m, pos, nxt, dia, Color3.fromRGB(150, 115, 75), M.Wood)
		Build.CylBetween(m, nxt - (nxt - pos).Unit * 0.25, nxt, dia * 1.15, Color3.fromRGB(120, 90, 55), M.Wood)
		pos = nxt
	end
	-- palmes retombantes en 3 segments
	local fronds = o.fronds or 8
	for i = 1, fronds do
		local a = i / fronds * math.pi * 2 + R(-0.2, 0.2)
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local p = pos
		local elev = { 0.45, -0.1, -0.6 }
		local widths = { 1.8, 1.4, 0.8 }
		for k = 1, 3 do
			local nxt = p + (dir * math.cos(elev[k]) + UP * math.sin(elev[k])) * 3.4 * s
			Build.BeamBetween(m, p, nxt, widths[k] * s, 0.2, k == 2 and Color3.fromRGB(70, 160, 60) or Color3.fromRGB(85, 175, 70), M.Grass, { CanCollide = false })
			p = nxt
		end
	end
	for _ = 1, 3 do
		Build.Ball(m, 0.9 * s, pos + Vector3.new(R(-0.6, 0.6), -0.8, R(-0.6, 0.6)) * s, Color3.fromRGB(110, 75, 40), M.SmoothPlastic)
	end
	return m
end

-- Sapin en étages (option neige)
function Nature.Pine(parent, x, z, o)
	o = o or {}
	local s = (o.scale or 1) * R(0.8, 1.3)
	local y = Build.Ground(x, z)
	local m = Build.Model("Pine", parent)
	Build.VCyl(m, 6 * s, 1.4 * s, Vector3.new(x, y + 2.5 * s, z), Color3.fromRGB(90, 60, 40), M.Wood)
	local green = o.dark and Color3.fromRGB(30, 80, 50) or Color3.fromRGB(40, 105, 60)
	local tiers = 5
	for i = 0, tiers - 1 do
		local w = (10 - i * 1.8) * s
		local ty = y + (5 + i * 3.2) * s
		for k = 0, 2 do
			Build.Box(m, Vector3.new(w, 2.6 * s, w), CFrame.new(x, ty, z) * CFrame.Angles(0, math.rad(k * 30), 0), green, M.Grass, { CanCollide = i == 0 })
		end
		if o.snow then
			for k = 0, 2 do
				Build.Box(m, Vector3.new(w * 0.85, 0.5 * s, w * 0.85), CFrame.new(x, ty + 1.45 * s, z) * CFrame.Angles(0, math.rad(k * 30 + 15), 0), Color3.fromRGB(245, 250, 255), M.Snow, { CanCollide = false })
			end
		end
	end
	Build.Box(m, Vector3.new(1.2, 2.5, 1.2) * s, CFrame.new(x, y + (5 + tiers * 3.2) * s, z) * CFrame.Angles(0, math.rad(45), 0), o.snow and Color3.fromRGB(245, 250, 255) or green, M.Grass)
	return m
end

function Nature.DeadTree(parent, x, z, color)
	local y = Build.Ground(x, z)
	local m = Build.Model("DeadTree", parent)
	local col = color or Color3.fromRGB(45, 35, 30)
	local base = Vector3.new(x, y - 0.5, z)
	local top = base + Vector3.new(R(-1, 1), R(9, 13), R(-1, 1))
	Build.CylBetween(m, base, top, 1.5, col, M.Wood)
	for _ = 1, RI(3, 5) do
		local start = base + (top - base) * R(0.4, 0.95)
		local tip = start + randDir() * R(3, 5) + UP * R(1, 3)
		Build.CylBetween(m, start, tip, 0.6, col, M.Wood)
		Build.CylBetween(m, tip, tip + randDir() * 1.5 + UP * 1.2, 0.35, col, M.Wood)
	end
	return m
end

---------------------------------------------------------------- petite végétation
function Nature.Bush(parent, x, z, color, berries)
	local y = Build.Ground(x, z)
	local m = Build.Model("Bush", parent)
	local col = color or Color3.fromRGB(55, 135, 55)
	for _ = 1, RI(3, 5) do
		local d = R(2.5, 4.5)
		Build.Ball(m, d, Vector3.new(x + R(-1.5, 1.5), y + d * 0.3, z + R(-1.5, 1.5)), col:Lerp(Color3.new(0, 0, 0), R(0, 0.25)), M.Grass, { CanCollide = false })
	end
	if berries then
		for _ = 1, 5 do
			Build.Ball(m, 0.4, Vector3.new(x + R(-2, 2), y + R(1, 2.5), z + R(-2, 2)), berries, M.SmoothPlastic, { CanCollide = false })
		end
	end
	return m
end

function Nature.Fern(parent, x, z, color)
	local y = Build.Ground(x, z)
	local m = Build.Model("Fern", parent)
	local col = color or Color3.fromRGB(60, 150, 60)
	for i = 1, 7 do
		local a = i / 7 * math.pi * 2 + R(-0.3, 0.3)
		local cf = CFrame.new(x, y + 0.6, z) * CFrame.Angles(0, a, 0) * CFrame.Angles(math.rad(R(20, 40)), 0, 0) * CFrame.new(0, 0, -1.6)
		Build.Box(m, Vector3.new(0.9, 0.12, 3.4), cf, col, M.Grass, { CanCollide = false })
	end
	return m
end

local FLOWER_COLORS = {
	Color3.fromRGB(255, 90, 120), Color3.fromRGB(255, 220, 70), Color3.fromRGB(180, 110, 255),
	Color3.fromRGB(255, 255, 255), Color3.fromRGB(255, 140, 50), Color3.fromRGB(90, 170, 255),
}

function Nature.Flowers(parent, x, z, colors)
	local m = Build.Model("Flowers", parent)
	local palette = colors or FLOWER_COLORS
	for _ = 1, RI(4, 8) do
		local fx, fz = x + R(-2.5, 2.5), z + R(-2.5, 2.5)
		local y = Build.Ground(fx, fz)
		local h = R(0.8, 1.6)
		Build.Box(m, Vector3.new(0.12, h, 0.12), CFrame.new(fx, y + h / 2, fz), Color3.fromRGB(60, 140, 50), M.Grass, { CanCollide = false })
		local col = Pick(palette)
		for k = 0, 3 do
			local a = k * math.pi / 2
			Build.Ball(m, 0.45, Vector3.new(fx + math.cos(a) * 0.25, y + h, fz + math.sin(a) * 0.25), col, M.SmoothPlastic, { CanCollide = false })
		end
		Build.Ball(m, 0.3, Vector3.new(fx, y + h + 0.1, fz), Color3.fromRGB(255, 230, 80), M.SmoothPlastic, { CanCollide = false })
	end
	return m
end

function Nature.Rocks(parent, x, z, o)
	o = o or {}
	local y = Build.Ground(x, z)
	local m = Build.Model("Rocks", parent)
	local s = (o.scale or 1) * R(0.7, 1.4)
	local col = o.color or Color3.fromRGB(125, 125, 130)
	for i = 1, RI(2, 4) do
		local size = Vector3.new(R(3, 6), R(2, 4.5), R(3, 6)) * s * (i == 1 and 1.3 or 0.8)
		local p = Build.Box(m, size, CFrame.new(x + R(-3, 3) * s, y + size.Y * 0.3, z + R(-3, 3) * s) * CFrame.Angles(R(-0.4, 0.4), R(0, 6), R(-0.4, 0.4)), col:Lerp(Color3.new(0, 0, 0), R(0, 0.2)), o.material or M.Slate)
		if o.moss and i == 1 then
			Build.Box(m, Vector3.new(size.X * 0.8, 0.4, size.Z * 0.8), p.CFrame * CFrame.new(0, size.Y / 2, 0), Color3.fromRGB(80, 150, 55), M.Grass, { CanCollide = false })
		end
		if o.snow and i == 1 then
			Build.Box(m, Vector3.new(size.X * 0.85, 0.5, size.Z * 0.85), p.CFrame * CFrame.new(0, size.Y / 2, 0), Color3.fromRGB(245, 250, 255), M.Snow, { CanCollide = false })
		end
	end
	for _ = 1, 3 do
		Build.Ball(m, R(0.6, 1.2) * s, Vector3.new(x + R(-5, 5) * s, y + 0.2, z + R(-5, 5) * s), col, o.material or M.Slate)
	end
	return m
end

---------------------------------------------------------------- thèmes
function Nature.Cactus(parent, x, z)
	local y = Build.Ground(x, z)
	local m = Build.Model("Cactus", parent)
	local green = Color3.fromRGB(70, 140, 60)
	local h = R(7, 13)
	Build.VCyl(m, h, 2, Vector3.new(x, y + h / 2 - 0.5, z), green, M.Grass)
	Build.Ball(m, 2, Vector3.new(x, y + h - 0.5, z), green, M.Grass)
	for _ = 1, RI(1, 2) do
		local dir = randDir()
		local armY = y + h * R(0.35, 0.6)
		local elbow = Vector3.new(x, armY, z) + dir * 2.6
		Build.CylBetween(m, Vector3.new(x, armY, z), elbow, 1.3, green, M.Grass)
		local armTop = elbow + UP * R(2.5, 4)
		Build.CylBetween(m, elbow, armTop, 1.3, green, M.Grass)
		Build.Ball(m, 1.3, elbow, green, M.Grass)
		Build.Ball(m, 1.3, armTop, green, M.Grass)
	end
	if RI(1, 3) == 1 then
		Build.Ball(m, 0.8, Vector3.new(x, y + h + 0.4, z), Color3.fromRGB(255, 110, 170), M.SmoothPlastic)
	end
	-- épines
	for _ = 1, 8 do
		local a = R(0, math.pi * 2)
		Build.Box(m, Vector3.new(0.08, 0.08, 0.5), CFrame.new(x + math.cos(a) * 1.05, y + R(1, h - 1), z + math.sin(a) * 1.05) * CFrame.Angles(0, -a + math.pi / 2, 0), Color3.fromRGB(240, 230, 190), M.SmoothPlastic, { CanCollide = false })
	end
	return m
end

function Nature.IceSpikes(parent, x, z)
	local y = Build.Ground(x, z)
	local m = Build.Model("IceSpikes", parent)
	for _ = 1, RI(3, 6) do
		local h = R(5, 16)
		Build.Box(m, Vector3.new(R(1.5, 3), h, R(1.5, 3)), CFrame.new(x + R(-3, 3), y + h / 2 - 1, z + R(-3, 3)) * CFrame.Angles(R(-0.35, 0.35), R(0, 6), R(-0.35, 0.35)), Color3.fromRGB(170, 220, 255), M.Ice, { Transparency = 0.15 })
	end
	return m
end

function Nature.Crystals(parent, x, z, color, scale)
	local y = Build.Ground(x, z)
	local m = Build.Model("Crystals", parent)
	local s = scale or 1
	local col = color or Pick({ Color3.fromRGB(80, 230, 240), Color3.fromRGB(150, 110, 255), Color3.fromRGB(90, 160, 255) })
	local first
	for i = 1, RI(3, 6) do
		local h = R(4, 12) * s
		local p = Build.Box(m, Vector3.new(1.6, h, 1.6) * Vector3.new(s, 1, s), CFrame.new(x + R(-2.5, 2.5) * s, y + h / 2 - 1, z + R(-2.5, 2.5) * s) * CFrame.Angles(R(-0.45, 0.45), R(0, 6), R(-0.45, 0.45)), col, i % 2 == 0 and M.Neon or M.Glass, { Transparency = i % 2 == 0 and 0 or 0.2 })
		first = first or p
	end
	Build.Light(first, col, 16 * s, 2)
	return m
end

function Nature.Coral(parent, x, z, color)
	local y = Build.Ground(x, z)
	local m = Build.Model("Coral", parent)
	local col = color or Pick({ Color3.fromRGB(255, 80, 200), Color3.fromRGB(80, 255, 230), Color3.fromRGB(170, 90, 255) })
	local function branch(from, dir, len, d, depth)
		local tip = from + dir * len
		Build.CylBetween(m, from, tip, d, col, M.Neon, { CanCollide = false })
		Build.Ball(m, d * 1.4, tip, col, M.Neon, { CanCollide = false })
		if depth > 0 then
			for _ = 1, 2 do
				local nd = (dir + Vector3.new(R(-0.7, 0.7), R(0.1, 0.5), R(-0.7, 0.7))).Unit
				branch(tip, nd, len * 0.7, d * 0.7, depth - 1)
			end
		end
	end
	branch(Vector3.new(x, y - 0.3, z), UP, R(2, 3.5), 0.7, 2)
	Build.Light(m:FindFirstChildWhichIsA("BasePart"), col, 12, 1.5)
	return m
end

function Nature.GlowMushroom(parent, x, z, color)
	local y = Build.Ground(x, z)
	local m = Build.Model("Mushroom", parent)
	local col = color or Pick({ Color3.fromRGB(80, 230, 255), Color3.fromRGB(200, 90, 255) })
	for _ = 1, RI(2, 4) do
		local h = R(1.5, 4.5)
		local mx, mz = x + R(-2, 2), z + R(-2, 2)
		Build.VCyl(m, h, 0.5 * h / 2.5, Vector3.new(mx, y + h / 2 - 0.2, mz), Color3.fromRGB(230, 225, 210), M.SmoothPlastic, { CanCollide = false })
		local cap = ellipsoid(m, Vector3.new(h * 0.9, h * 0.35, h * 0.9), CFrame.new(mx, y + h, mz), col, M.Neon, { CanCollide = false })
		if h > 3.5 then
			Build.Light(cap, col, 10, 1.5)
		end
	end
	return m
end

function Nature.LavaRock(parent, x, z)
	local m = Nature.Rocks(parent, x, z, { color = Color3.fromRGB(40, 35, 35), material = M.Basalt })
	local y = Build.Ground(x, z)
	local glow = Build.Box(m, Vector3.new(R(2, 4), 0.3, R(2, 4)), CFrame.new(x + R(-3, 3), y + 0.05, z + R(-3, 3)) * CFrame.Angles(0, R(0, 6), 0), Color3.fromRGB(255, 100, 20), M.Neon, { CanCollide = false })
	Build.Light(glow, Color3.fromRGB(255, 120, 40), 10, 2)
	return m
end

function Nature.Driftwood(parent, x, z)
	local y = Build.Ground(x, z)
	local m = Build.Model("Driftwood", parent)
	local a = Vector3.new(x, y + 0.3, z)
	local b = a + randDir() * R(4, 7)
	Build.CylBetween(m, a, b, 0.8, Color3.fromRGB(170, 150, 120), M.Wood)
	Build.CylBetween(m, (a + b) / 2, (a + b) / 2 + randDir() * 1.5 + UP * 0.8, 0.35, Color3.fromRGB(170, 150, 120), M.Wood)
	return m
end

function Nature.Starfish(parent, x, z)
	local y = Build.Ground(x, z)
	local m = Build.Model("Starfish", parent)
	local col = Pick({ Color3.fromRGB(255, 120, 80), Color3.fromRGB(255, 80, 120), Color3.fromRGB(255, 190, 70) })
	for k = 0, 4 do
		local cf = CFrame.new(x, y + 0.1, z) * CFrame.Angles(0, k * math.pi * 2 / 5, 0) * CFrame.new(0, 0, -0.5)
		Build.Box(m, Vector3.new(0.35, 0.18, 1), cf, col, M.SmoothPlastic, { CanCollide = false })
	end
	return m
end

return Nature
