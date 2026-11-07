--[[
	Modèles 3D des poissons (style low-poly Roblox à facettes).

	1) Si un modèle importé depuis Blender existe dans
	   ReplicatedStorage.Assets.FishModels.<FishId> (ou BossModels.<BossId>), il est utilisé.
	   Il contient un MeshPart texturé et des os (Root/Body/Head/Tail1/Tail2) que FishAnimator anime.
	2) Sinon, un modèle de secours est construit en Parts : corps octogonal en segments
	   (tête / corps / queue 1 / queue 2), nageoires plates, décor selon le Style.
	   Chaque part porte l'attribut "Seg" (0 = tête, 1 = corps, 2 = queue 1, 3 = queue 2)
	   et le modèle porte J1/J2/J3 (articulations) : FishAnimator fait onduler les segments.

	Repère : la tête est vers -Z, le dos vers +Y.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Factory = {}

local rng = Random.new()
local M = Enum.Material

local function darker(color, f)
	f = f or 0.6
	return Color3.new(color.R * f, color.G * f, color.B * f)
end

local function lighter(color, f)
	return color:Lerp(Color3.new(1, 1, 1), f or 0.5)
end

local function part(model, name, size, cf, color, material, extra)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.Massless = true
	p.CastShadow = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or M.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if extra then
		for k, v in pairs(extra) do
			p[k] = v
		end
	end
	p.Parent = model
	return p
end

local function ball(model, name, d, pos, color, material)
	local p = part(model, name, Vector3.new(d, d, d), CFrame.new(pos), color, material)
	p.Shape = Enum.PartType.Ball
	return p
end

local function cylinder(model, name, length, d, cf, color, material)
	local p = part(model, name, Vector3.new(length, d, d), cf, color, material)
	p.Shape = Enum.PartType.Cylinder
	return p
end

-- Segment de corps à section octogonale (3 blocs croisés) entre z0 et z1
local function segment(model, name, z0, z1, w, h, yOff, color, material)
	local len = z1 - z0
	local cf = CFrame.new(0, yOff, (z0 + z1) / 2)
	local a = part(model, name, Vector3.new(w, h * 0.6, len), cf, color, material)
	part(model, name .. "B", Vector3.new(w * 0.6, h, len), cf, color, material)
	local d = math.min(w, h) * 0.8
	part(model, name .. "C", Vector3.new(d, d, len), cf * CFrame.Angles(0, 0, math.rad(45)), color, material)
	for _, p in ipairs({ a, model[name .. "B"], model[name .. "C"] }) do
		p:SetAttribute("Hull", true)
	end
	return a
end

-- largeur, hauteur, longueur
local SHAPES = {
	normal = Vector3.new(1.0, 1.4, 3.2),
	long = Vector3.new(0.85, 1.05, 4.2),
	round = Vector3.new(1.4, 1.9, 2.6),
	flat = Vector3.new(1.6, 0.85, 3.0),
	octopus = Vector3.new(2, 2.2, 2),
	machine = Vector3.new(1.3, 1.3, 3.4),
}

local JOINTS = { -0.2, 0.15, 0.33 } -- fractions de L

local function eachHull(m, fn)
	for _, p in ipairs(m:GetChildren()) do
		if p:IsA("BasePart") and p:GetAttribute("Hull") then
			fn(p)
		end
	end
end

---------------------------------------------------------------- décors par style
local Styles = {}

Styles.lava = function(m, size, color)
	local lava = Color3.fromRGB(255, 110, 25)
	eachHull(m, function(p)
		p.Color = Color3.fromRGB(50, 42, 42)
		p.Material = M.Basalt
	end)
	-- glyphes de lave sur les flancs
	local glyphs = { { -0.22, 0.12, 0.3, 0.06 }, { -0.05, 0.2, 0.06, 0.3 }, { 0.05, 0, 0.25, 0.06 }, { 0.18, 0.15, 0.06, 0.28 }, { -0.12, -0.22, 0.25, 0.06 } }
	for _, side in ipairs({ -1, 1 }) do
		for _, g in ipairs(glyphs) do
			part(m, "Glyph", Vector3.new(0.06, g[4] * size.Y, g[3] * size.Z), CFrame.new(side * size.X * 0.51, g[2] * size.Y, g[1] * size.Z), lava, M.Neon)
		end
	end
	for _, n in ipairs({ "TailTop", "TailBottom", "Dorsal", "FinL", "FinR" }) do
		local p = m:FindFirstChild(n)
		if p then
			p.Color = lava
			p.Material = M.Neon
		end
	end
	for _, n in ipairs({ "EyeL", "EyeR" }) do
		m[n].Color = Color3.fromRGB(255, 160, 40)
		m[n].Material = M.Neon
	end
end

Styles.ice = function(m, size, color)
	eachHull(m, function(p)
		p.Color = Color3.fromRGB(170, 215, 255)
		p.Material = M.Glass
		p.Transparency = 0.05
	end)
	for i = 0, 5 do
		local z = -size.Z * 0.25 + i * size.Z * 0.12
		local h = 0.5 + 0.25 * math.sin(i * 1.3)
		part(m, "IceSpike", Vector3.new(0.18, h, 0.18), CFrame.new(0, size.Y * 0.5 + h * 0.35, z) * CFrame.Angles(math.rad(-20), math.rad(45), 0), Color3.fromRGB(215, 240, 255), M.Ice)
	end
	for i = 0, 3 do
		part(m, "IceSpike", Vector3.new(0.12, 0.35, 0.12), CFrame.new(0, -size.Y * 0.5 - 0.1, -size.Z * 0.15 + i * size.Z * 0.15) * CFrame.Angles(math.rad(200), math.rad(45), 0), Color3.fromRGB(215, 240, 255), M.Ice)
	end
end

Styles.forest = function(m, size, color)
	eachHull(m, function(p)
		p.Color = Color3.fromRGB(105, 80, 45)
		p.Material = M.Wood
	end)
	local leafColors = { Color3.fromRGB(80, 170, 60), Color3.fromRGB(60, 145, 50), Color3.fromRGB(100, 185, 70) }
	for i = 0, 3 do
		local z = -size.Z * 0.15 + i * size.Z * 0.1
		part(m, "Leaf", Vector3.new(0.06, 0.6, 0.35), CFrame.new(0, size.Y * 0.5 + 0.25, z) * CFrame.Angles(math.rad(-25), 0, 0), leafColors[i % 3 + 1], M.Grass)
	end
	for _, n in ipairs({ "TailTop", "TailBottom", "FinL", "FinR", "Dorsal" }) do
		local p = m:FindFirstChild(n)
		if p then
			p.Color = leafColors[1]
			p.Material = M.Grass
		end
	end
	local base = Vector3.new(0.05, size.Y * 0.45, size.Z * 0.12)
	local tip = base + Vector3.new(0.1, 0.6, 0.25)
	part(m, "Branch", Vector3.new(0.12, 0.12, (tip - base).Magnitude), CFrame.lookAt((base + tip) / 2, tip), Color3.fromRGB(80, 60, 35), M.Wood)
	part(m, "Moss", Vector3.new(size.X * 0.6, 0.12, size.Z * 0.3), CFrame.new(0, size.Y * 0.47, -size.Z * 0.05), Color3.fromRGB(90, 145, 50), M.Grass)
end

Styles.crystal = function(m, size, color)
	for i = 1, 6 do
		local h = rng:NextNumber(0.5, 1.1)
		local z = rng:NextNumber(-size.Z * 0.3, size.Z * 0.25)
		local cf = CFrame.new(rng:NextNumber(-0.15, 0.15), size.Y * 0.45 + h * 0.3, z) * CFrame.Angles(rng:NextNumber(-0.5, 0.2), rng:NextNumber(0, 3), rng:NextNumber(-0.5, 0.5))
		part(m, "Crystal" .. i, Vector3.new(0.28, h, 0.28), cf, lighter(color, 0.3), M.Glass, { Transparency = 0.1 })
	end
	ball(m, "Gem", 0.4, Vector3.new(size.X * 0.48, 0, -size.Z * 0.05), darker(color, 0.7), M.Neon)
	ball(m, "Gem", 0.4, Vector3.new(-size.X * 0.48, 0, -size.Z * 0.05), darker(color, 0.7), M.Neon)
end

Styles.fire = function(m, size, color)
	for i = 0, 5 do
		local z = -size.Z * 0.15 + i * size.Z * 0.09
		local h = rng:NextNumber(0.5, 1)
		part(m, "Flame", Vector3.new(0.06, h, 0.3), CFrame.new(0, size.Y * 0.5 + h * 0.4, z) * CFrame.Angles(math.rad(-25), 0, 0), i % 2 == 0 and Color3.fromRGB(255, 120, 20) or Color3.fromRGB(255, 210, 60), M.Neon)
	end
	for _, n in ipairs({ "TailTop", "TailBottom" }) do
		m[n].Material = M.Neon
		m[n].Color = Color3.fromRGB(255, 160, 40)
	end
	local fire = Instance.new("Fire")
	fire.Size = 3
	fire.Heat = 4
	fire.Parent = m.Body
end

Styles.toxic = function(m, size, color)
	for i = 1, 5 do
		ball(m, "Blob" .. i, rng:NextNumber(0.2, 0.4), Vector3.new(rng:NextNumber(-0.2, 0.2), size.Y * 0.47, rng:NextNumber(-size.Z * 0.3, size.Z * 0.2)), Color3.fromRGB(120, 255, 60), M.Neon)
	end
end

Styles.steampunk = function(m, size, color)
	eachHull(m, function(p)
		p.Material = M.CorrodedMetal
	end)
	cylinder(m, "Chimney", 0.8, 0.35, CFrame.new(0, size.Y * 0.65, -size.Z * 0.05) * CFrame.Angles(0, 0, math.rad(90)), darker(color, 0.8), M.Metal)
	for _, side in ipairs({ -1, 1 }) do
		cylinder(m, "Gear", 0.12, 0.8, CFrame.new(side * size.X * 0.55, -0.1, size.Z * 0.1), Color3.fromRGB(205, 150, 70), M.Metal)
		cylinder(m, "Porthole", 0.1, 0.45, CFrame.new(side * size.X * 0.52, 0.15, -size.Z * 0.25), Color3.fromRGB(120, 200, 230), M.Glass)
	end
	for i = 0, 2 do
		part(m, "Propeller", Vector3.new(0.1, 1.1, 0.3), CFrame.new(0, 0, size.Z * 0.55) * CFrame.Angles(0, 0, math.rad(i * 60)), Color3.fromRGB(205, 150, 70), M.Metal)
	end
end

Styles.space = function(m, size, color)
	eachHull(m, function(p)
		p.Color = darker(color, 0.8)
	end)
	for i = 1, 14 do
		local side = i % 2 == 0 and 1 or -1
		ball(m, "Star", rng:NextNumber(0.06, 0.14), Vector3.new(side * size.X * 0.5, rng:NextNumber(-0.4, 0.4) * size.Y, rng:NextNumber(-0.4, 0.4) * size.Z), Color3.new(1, 1, 1), M.Neon)
	end
	local light = Instance.new("PointLight")
	light.Color = lighter(color, 0.3)
	light.Range = 8
	light.Parent = m.Body
end

Styles.storm = function(m, size, color)
	for i = 1, 5 do
		part(m, "Bolt", Vector3.new(0.08, 0.08, rng:NextNumber(0.6, 1.2)), CFrame.new(rng:NextNumber(-0.5, 0.5) * size.X, rng:NextNumber(-0.4, 0.4) * size.Y, rng:NextNumber(-0.3, 0.3) * size.Z) * CFrame.Angles(rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), 0), i % 2 == 0 and Color3.fromRGB(255, 240, 80) or Color3.fromRGB(90, 220, 255), M.Neon)
	end
	for _ = 1, 4 do
		ball(m, "Cloud", rng:NextNumber(0.5, 0.9), Vector3.new(rng:NextNumber(-0.3, 0.3), size.Y * 0.45, rng:NextNumber(0, 0.45) * size.Z), Color3.fromRGB(110, 115, 130))
	end
end

Styles.electric = function(m, size, color)
	eachHull(m, function(p)
		p.Color = Color3.fromRGB(30, 40, 60)
	end)
	for i = 0, 4 do
		local z = -size.Z * 0.3 + i * size.Z * 0.13
		part(m, "Circuit", Vector3.new(size.X * 1.05, size.Y * 0.75, 0.08), CFrame.new(0, 0, z), Color3.fromRGB(60, 220, 255), M.Neon)
	end
end

Styles.candy = function(m, size, color)
	eachHull(m, function(p)
		p.Color = Color3.fromRGB(255, 240, 240)
	end)
	for i = 0, 2 do
		part(m, "Stripe", Vector3.new(size.X * 1.05, size.Y * 0.95, 0.25), CFrame.new(0, 0, -size.Z * 0.2 + i * size.Z * 0.18), Color3.fromRGB(230, 30, 50))
	end
end

Styles.sand = function(m, size, color)
	for i = 1, 6 do
		part(m, "Spine", Vector3.new(0.08, 0.55, 0.12), CFrame.new(0, size.Y * 0.5 + 0.2, -size.Z * 0.25 + i * 0.25) * CFrame.Angles(math.rad(-20), 0, 0), lighter(color, 0.2))
	end
	for i = 1, 4 do
		ball(m, "Stinger", 0.32 - i * 0.04, Vector3.new(0, 0.3 + i * 0.32, size.Z * 0.45 + 0.3 - i * 0.14), darker(color, 0.85))
	end
end

Styles.pirate = function(m, size, color)
	part(m, "Bandana", Vector3.new(size.X * 1.05, 0.3, 0.7), CFrame.new(0, size.Y * 0.42, -size.Z * 0.3), Color3.fromRGB(200, 30, 30))
	part(m, "EyePatch", Vector3.new(0.05, 0.35, 0.35), CFrame.new(size.X * 0.47, size.Y * 0.15, -size.Z * 0.33), Color3.new(0, 0, 0))
	for i = 1, 3 do
		part(m, "Stripe", Vector3.new(size.X * 1.04, size.Y * 0.9, 0.2), CFrame.new(0, 0, -size.Z * 0.08 + i * size.Z * 0.1), Color3.fromRGB(25, 25, 25))
	end
end

Styles.mushroom = function(m, size, color)
	for i = 1, 3 do
		local z = -size.Z * 0.15 + (i - 1) * size.Z * 0.15
		local h = rng:NextNumber(0.4, 0.7)
		part(m, "Stem", Vector3.new(0.16, h, 0.16), CFrame.new(0, size.Y * 0.48 + h / 2, z), Color3.fromRGB(240, 230, 210))
		cylinder(m, "Cap", 0.25, 0.75, CFrame.new(0, size.Y * 0.48 + h, z) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(220, 60, 40))
	end
end

Styles.cloud = function(m, size, color)
	for i = 1, 5 do
		ball(m, "Puff" .. i, rng:NextNumber(0.6, 1), Vector3.new(rng:NextNumber(-0.4, 0.4), rng:NextNumber(-0.4, 0.3), size.Z * 0.3 + rng:NextNumber(0, 0.6)), Color3.new(1, 1, 1))
	end
	for _, side in ipairs({ -1, 1 }) do
		part(m, "Wing", Vector3.new(0.9, 0.08, 0.6), CFrame.new(side * (size.X * 0.5 + 0.3), size.Y * 0.35, -0.1) * CFrame.Angles(0, 0, side * math.rad(30)), Color3.new(1, 1, 1))
	end
end

Styles.skeleton = function(m, size, color)
	eachHull(m, function(p)
		p.Transparency = 1
	end)
	part(m, "Spine", Vector3.new(0.15, 0.15, size.Z * 0.75), CFrame.new(0, 0, 0.1), color)
	for i = 1, 6 do
		part(m, "Rib", Vector3.new(size.X * 0.9, size.Y * 0.75, 0.08), CFrame.new(0, 0, -size.Z * 0.12 + i * size.Z * 0.075), color, nil, { Transparency = 0.15 })
	end
	part(m, "Skull", Vector3.new(size.X * 0.9, size.Y * 0.8, size.Z * 0.25), CFrame.new(0, 0, -size.Z * 0.33), color)
end

Styles.rune = function(m, size, color)
	eachHull(m, function(p)
		p.Material = M.Slate
	end)
	for i = 1, 6 do
		local side = i % 2 == 0 and 1 or -1
		part(m, "Rune", Vector3.new(0.05, 0.25, 0.15), CFrame.new(side * size.X * 0.51, rng:NextNumber(-0.3, 0.3), rng:NextNumber(-0.3, 0.3) * size.Z), Color3.fromRGB(255, 200, 60), M.Neon)
	end
end

Styles.coral = function(m, size, color)
	local colors = { Color3.fromRGB(255, 90, 140), Color3.fromRGB(60, 220, 210), Color3.fromRGB(255, 160, 60) }
	for i = 1, 6 do
		local h = rng:NextNumber(0.4, 0.8)
		part(m, "Coral", Vector3.new(0.12, h, 0.12), CFrame.new(rng:NextNumber(-0.2, 0.2), size.Y * 0.48 + h / 2, rng:NextNumber(-0.25, 0.2) * size.Z) * CFrame.Angles(rng:NextNumber(-0.5, 0.5), 0, rng:NextNumber(-0.5, 0.5)), colors[i % 3 + 1])
	end
end

Styles.angler = function(m, size, color)
	part(m, "Stalk", Vector3.new(0.08, 0.08, 1.2), CFrame.new(0, size.Y * 0.65, -size.Z * 0.4) * CFrame.Angles(math.rad(35), 0, 0), darker(color))
	local lure = ball(m, "Lure", 0.35, Vector3.new(0, size.Y * 0.85, -size.Z * 0.62), Color3.fromRGB(150, 230, 255), M.Neon)
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(150, 230, 255)
	light.Range = 10
	light.Parent = lure
end

Styles.gold = function(m, size, color)
	eachHull(m, function(p)
		p.Reflectance = 0.3
		p.Material = M.Foil
	end)
	local sparkles = Instance.new("Sparkles")
	sparkles.SparkleColor = Color3.fromRGB(255, 230, 120)
	sparkles.Parent = m.Body
end

Styles.bubble = function(m, size, color)
	eachHull(m, function(p)
		p.Material = M.Glass
		p.Transparency = 0.3
	end)
	for i = 1, 5 do
		ball(m, "Bubble" .. i, rng:NextNumber(0.15, 0.35), Vector3.new(rng:NextNumber(-0.7, 0.7), rng:NextNumber(0.5, 1.1), rng:NextNumber(-0.4, 0.4) * size.Z), Color3.fromRGB(200, 255, 255), M.Glass).Transparency = 0.4
	end
end

Styles.basic = function() end

---------------------------------------------------------------- construction
local function buildOctopus(model, size, color)
	local head = ball(model, "Body", size.X, Vector3.new(0, 0.3, 0), color)
	head:SetAttribute("Hull", true)
	for _, side in ipairs({ -1, 1 }) do
		ball(model, side < 0 and "EyeWhiteL" or "EyeWhiteR", 0.45, Vector3.new(side * 0.55, 0.5, -0.8), Color3.new(1, 1, 1))
		ball(model, side < 0 and "EyeL" or "EyeR", 0.25, Vector3.new(side * 0.6, 0.5, -0.95), Color3.fromRGB(200, 120, 255), M.Neon)
	end
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local p0 = Vector3.new(0, -size.Y * 0.2, 0) + dir * 0.5
		local d = 0.32
		for k = 1, 3 do
			local p1 = p0 + dir * 0.55 + Vector3.new(0, -0.3 + k * 0.1, 0)
			local mid = (p0 + p1) / 2
			local seg = part(model, "Tentacle", Vector3.new(d, d, (p1 - p0).Magnitude + 0.1), CFrame.lookAt(mid, p1), darker(color, 0.85))
			seg:SetAttribute("Seg", 1 + k)
			p0 = p1
			d *= 0.78
		end
	end
	model:SetAttribute("AnimMode", "bob")
	return head
end

-- opts = { Color, Shape, Style, Scale, Name }
function Factory.Build(opts)
	local color = opts.Color or Color3.fromRGB(200, 200, 200)
	local shape = SHAPES[opts.Shape] and opts.Shape or "normal"
	local size = SHAPES[shape]
	local W, H, L = size.X, size.Y, size.Z
	local model = Instance.new("Model")
	model.Name = opts.Name or "Fish"

	local body
	if shape == "octopus" then
		body = buildOctopus(model, size, color)
	else
		local finColor = darker(color, 0.75)
		if shape == "machine" then
			body = cylinder(model, "Body", L * 0.9, H, CFrame.Angles(0, math.rad(90), 0), color, M.Metal)
			body:SetAttribute("Hull", true)
		else
			-- museau, tête, plaque, corps, queue
			segment(model, "Snout", -0.5 * L, -0.42 * L, W * 0.5, H * 0.5, -H * 0.06, color)
			segment(model, "Head", -0.42 * L, -0.21 * L, W * 0.92, H * 0.94, 0, color)
			segment(model, "Plate", -0.215 * L, -0.19 * L, W * 1.05, H * 1.03, 0, darker(color, 0.8))
			body = segment(model, "Body", -0.19 * L, 0.15 * L, W, H, H * 0.02, color)
			segment(model, "Tail1", 0.15 * L, 0.33 * L, W * 0.66, H * 0.66, H * 0.02, color)
			segment(model, "Tail2", 0.33 * L, 0.48 * L, W * 0.34, H * 0.36, 0, color)
			-- ventre plus clair
			part(model, "Belly", Vector3.new(W * 0.62, 0.12, L * 0.42), CFrame.new(0, -H * 0.47, -0.08 * L), lighter(color, 0.45))
			part(model, "Mouth", Vector3.new(W * 0.45, 0.08, 0.3), CFrame.new(0, -H * 0.2, -0.48 * L), darker(color, 0.35))
		end
		-- queue en V
		local tl = L * 0.3
		part(model, "TailTop", Vector3.new(0.08, H * 0.55, tl), CFrame.new(0, H * 0.2, L * 0.5 + tl * 0.3) * CFrame.Angles(math.rad(38), 0, 0), finColor)
		part(model, "TailBottom", Vector3.new(0.08, H * 0.55, tl), CFrame.new(0, -H * 0.2, L * 0.5 + tl * 0.3) * CFrame.Angles(math.rad(-38), 0, 0), finColor)
		-- dorsale + pectorales + ventrale
		part(model, "Dorsal", Vector3.new(0.08, H * 0.4, L * 0.3), CFrame.new(0, H * 0.58, L * 0.02) * CFrame.Angles(math.rad(-22), 0, 0), finColor)
		for _, side in ipairs({ -1, 1 }) do
			part(model, side < 0 and "FinL" or "FinR", Vector3.new(0.08, H * 0.45, L * 0.18), CFrame.new(side * W * 0.55, -H * 0.3, -L * 0.1) * CFrame.Angles(math.rad(-30), 0, side * math.rad(40)), finColor)
		end
		part(model, "Ventral", Vector3.new(0.08, H * 0.25, L * 0.15), CFrame.new(0, -H * 0.55, L * 0.12) * CFrame.Angles(math.rad(25), 0, 0), finColor)
		-- yeux
		for _, side in ipairs({ -1, 1 }) do
			local eye = Vector3.new(side * W * 0.45, H * 0.15, -L * 0.33)
			ball(model, side < 0 and "EyeWhiteL" or "EyeWhiteR", 0.32, eye, Color3.new(1, 1, 1))
			ball(model, side < 0 and "EyeL" or "EyeR", 0.2, eye + Vector3.new(side * 0.08, 0, -0.03), Color3.new(0.05, 0.05, 0.05))
		end
	end
	model.PrimaryPart = body

	local style = Styles[opts.Style] or Styles.basic
	if shape ~= "octopus" or opts.Style == "space" then
		local ok, err = pcall(style, model, size, color)
		if not ok then
			warn("[FishModelFactory] style " .. tostring(opts.Style) .. " : " .. tostring(err))
		end
	end

	-- segments pour l'animation (selon la position le long du corps)
	local j1, j2, j3 = JOINTS[1] * L, JOINTS[2] * L, JOINTS[3] * L
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") and p:GetAttribute("Seg") == nil then
			local z = p.Position.Z
			p:SetAttribute("Seg", z < j1 and 0 or z < j2 and 1 or z < j3 and 2 or 3)
		end
	end
	model:SetAttribute("J1", j1)
	model:SetAttribute("J2", j2)
	model:SetAttribute("J3", j3)
	model:SetAttribute("Length", L)

	if opts.Scale and opts.Scale ~= 1 then
		model:ScaleTo(opts.Scale)
	end
	return model
end

---------------------------------------------------------------- modèles importés
local MATERIALS = {}
for _, m in ipairs(Enum.Material:GetEnumItems()) do
	MATERIALS[m.Name] = m
end

-- Prépare un modèle importé : ancré, sans collision ; couleurs/matériaux via "Role__RRGGBB__Material__n"
function Factory.Prepare(model)
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanTouch = false
			d.CanQuery = false
			local parts = string.split(d.Name, "__")
			local hex, mat = parts[2], parts[3]
			if hex and #hex == 6 then
				local ok, color = pcall(Color3.fromHex, hex)
				if ok then
					d.Color = color
				end
			end
			if mat and MATERIALS[mat] then
				d.Material = MATERIALS[mat]
			end
		end
	end
	if not model.PrimaryPart then
		model.PrimaryPart = model:FindFirstChildWhichIsA("BasePart", true)
	end
	return model
end

local function findAsset(folderName, id)
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local folder = assets and assets:FindFirstChild(folderName)
	return folder and folder:FindFirstChild(id)
end

-- Modèle d'un poisson (fish = entrée de Config/Fish)
function Factory.GetFishModel(fish, scale)
	local asset = findAsset("FishModels", fish.Id)
	if asset then
		local model = Factory.Prepare(asset:Clone())
		if scale and scale ~= 1 then
			model:ScaleTo(model:GetScale() * scale)
		end
		return model
	end
	return Factory.Build({ Color = fish.Color, Shape = fish.Shape, Style = fish.Style, Scale = scale, Name = fish.Id })
end

-- Modèle d'un boss (boss = entrée de Config/Bosses)
function Factory.GetBossModel(boss)
	local asset = findAsset("BossModels", boss.Id)
	if asset then
		local model = Factory.Prepare(asset:Clone())
		if boss.Scale then
			model:ScaleTo(model:GetScale() * boss.Scale / 3)
		end
		return model
	end
	return Factory.Build({ Color = boss.Color, Shape = boss.Shape, Style = boss.Style, Scale = boss.Scale, Name = boss.Id })
end

return Factory
