--[[
	Cannes à pêche low-poly (planche "Fishing Rod Progression") construites en Parts.

	  branch    : branche de bois tordue, cordes enroulées, feuilles, brindille
	  steampunk : tube en laiton, poignée cuivre/cuir, moulinet-engrenage, manomètres, tuyau
	  ice       : tige de glace translucide, couronne de cristaux, gemme lumineuse, pointe de cristal
	  magma     : segments de roche volcanique à facettes, fissures de lave, anneau de lave
	  cosmic    : tige nuit étoilée, anneaux dorés, étoile au bout, croissant ailé doré

	Repère : la canne est le long de Z, la pointe vers -Z, le talon vers +Z.
	Build(rodId) renvoie un Model dont la pièce "Handle" (invisible, sur toute la longueur)
	porte l'attachment "RodTip" ; toutes les pièces sont soudées à Handle.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Rods = require(ReplicatedStorage:WaitForChild("Shared").Config.Rods)

local RodFactory = {}

local M = Enum.Material
local L = 8 -- longueur de la canne
local TIP, BUTT = -L / 2, L / 2

local function darker(c, f)
	f = f or 0.6
	return Color3.new(c.R * f, c.G * f, c.B * f)
end

---------------------------------------------------------------- outils de construction
local function newKit(model, handle)
	local k = {}
	function k.part(name, size, cf, color, material, opts)
		opts = opts or {}
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.CFrame = cf
		p.Color = color
		p.Material = material or M.SmoothPlastic
		p.Anchored = false
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.Massless = true
		p.CastShadow = false
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		if opts.shape then
			p.Shape = opts.shape
			p.Size = size
		end
		if opts.transparency then
			p.Transparency = opts.transparency
		end
		p.Parent = model
		local w = Instance.new("WeldConstraint")
		w.Part0 = handle
		w.Part1 = p
		w.Parent = p
		return p
	end
	-- cylindre entre deux points
	function k.cyl(name, a, b, d, color, material, opts)
		local len = (b - a).Magnitude
		return k.part(name, Vector3.new(len, d, d), CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.rad(90), 0), color, material, { shape = Enum.PartType.Cylinder, transparency = opts and opts.transparency })
	end
	-- anneau (disque perpendiculaire à la canne) à la position z
	function k.ring(name, z, d, thick, color, material, offset)
		return k.part(name, Vector3.new(thick, d, d), CFrame.new(offset or Vector3.new(0, 0, z)) * CFrame.Angles(0, math.rad(90), 0), color, material, { shape = Enum.PartType.Cylinder })
	end
	function k.ball(name, d, pos, color, material)
		return k.part(name, Vector3.new(d, d, d), CFrame.new(pos), color, material, { shape = Enum.PartType.Ball })
	end
	-- segment octogonal (2 blocs croisés) entre z0 et z1
	function k.octo(name, z0, z1, d, color, material, y)
		local cf = CFrame.new(0, y or 0, (z0 + z1) / 2)
		local len = math.abs(z1 - z0)
		k.part(name, Vector3.new(d, d, len), cf, color, material)
		k.part(name, Vector3.new(d, d, len), cf * CFrame.Angles(0, 0, math.rad(45)), color, material)
	end
	function k.light(part, color, range)
		local l = Instance.new("PointLight")
		l.Color = color
		l.Range = range or 8
		l.Brightness = 1.5
		l.Parent = part
	end
	-- œillets (anneaux guides) le long de la canne
	function k.guides(color, material, count, y)
		for i = 1, count do
			local z = BUTT - 2.6 - i * (L - 3) / (count + 0.5)
			k.ring("Guide", z, 0.32, 0.06, color, material, Vector3.new(0, (y or 0) - 0.18, z))
		end
	end
	return k
end

---------------------------------------------------------------- designs
local Styles = {}

-- 1. Branche de bois
Styles.branch = function(k, p)
	local wood, rope, leaf = p[1], p[2], p[3]
	local pts = { Vector3.new(0, 0, BUTT), Vector3.new(0.08, 0.04, 1.2), Vector3.new(-0.07, 0.1, -1.4), Vector3.new(0.05, 0.06, TIP + 0.1) }
	local dias = { 0.42, 0.32, 0.22 }
	for i = 1, 3 do
		k.cyl("Wood", pts[i], pts[i + 1], dias[i], i == 1 and darker(wood, 0.9) or wood, M.Wood)
		k.ball("Knot", dias[i] * 1.05, pts[i + 1], darker(wood, 0.85), M.Wood)
	end
	k.ball("Butt", 0.46, pts[1], darker(wood, 0.8), M.Wood)
	-- cordes enroulées sur la poignée
	local wraps = p.reinforced and 7 or 4
	for i = 0, wraps - 1 do
		k.ring("Rope", BUTT - 0.35 - i * 0.22, 0.48, 0.08, rope, M.Fabric)
	end
	if p.reinforced then
		k.ring("Band", 1.2, 0.4, 0.15, Color3.fromRGB(120, 120, 125), M.Metal, pts[2])
		k.ring("Band", -1.4, 0.3, 0.12, Color3.fromRGB(120, 120, 125), M.Metal, pts[3])
	end
	-- brindille + feuilles
	local twigBase = pts[2] + Vector3.new(0, 0.08, -0.3)
	local twigTip = twigBase + Vector3.new(0.35, 0.45, -0.7)
	k.cyl("Twig", twigBase, twigTip, 0.09, wood, M.Wood)
	for i, pos in ipairs({ twigTip, pts[3] + Vector3.new(0.05, 0.18, -0.4), pts[4] + Vector3.new(0, 0.12, 0.6) }) do
		k.part("Leaf", Vector3.new(0.32, 0.04, 0.5), CFrame.new(pos) * CFrame.Angles(math.rad(-25), i * 0.9, math.rad(20)), leaf, M.Grass)
	end
	-- fil qui pend au bout
	k.cyl("Line", pts[4], pts[4] + Vector3.new(0, -0.9, 0.15), 0.03, Color3.fromRGB(230, 225, 200), M.Fabric)
end

-- 2. Métal steampunk
Styles.steampunk = function(k, p)
	local brass, copper, face = p[1], p[2], p[3]
	k.cyl("Tube", Vector3.new(0, 0, BUTT - 1.8), Vector3.new(0, 0, TIP), 0.16, brass, M.Metal)
	k.cyl("Grip", Vector3.new(0, 0, BUTT), Vector3.new(0, 0, BUTT - 1.8), 0.38, copper, M.Metal)
	for i = 0, 3 do
		k.ring("Leather", BUTT - 0.3 - i * 0.4, 0.42, 0.14, Color3.fromRGB(95, 60, 35), M.Fabric)
	end
	k.ring("Cap", BUTT, 0.46, 0.2, brass, M.Metal)
	k.ring("Collar", BUTT - 1.85, 0.4, 0.18, brass, M.Metal)
	-- moulinet-engrenage
	local gearPos = Vector3.new(0.36, -0.05, BUTT - 2.3)
	k.part("Gear", Vector3.new(0.14, 0.9, 0.9), CFrame.new(gearPos), brass, M.Metal, { shape = Enum.PartType.Cylinder })
	for t = 0, 7 do
		local a = t / 8 * math.pi * 2
		k.part("Tooth", Vector3.new(0.14, 0.14, 0.14), CFrame.new(gearPos + Vector3.new(0, math.cos(a) * 0.5, math.sin(a) * 0.5)) * CFrame.Angles(a, 0, 0), brass, M.Metal)
	end
	k.part("Axle", Vector3.new(0.3, 0.16, 0.16), CFrame.new(gearPos + Vector3.new(0.1, 0, 0)), copper, M.Metal, { shape = Enum.PartType.Cylinder })
	-- manomètres
	for i, z in ipairs({ BUTT - 1.6, BUTT - 2.6 }) do
		local pos = Vector3.new(-0.3, -0.12, z)
		k.part("GaugeRim", Vector3.new(0.12, 0.55 - i * 0.08, 0.55 - i * 0.08), CFrame.new(pos), copper, M.Metal, { shape = Enum.PartType.Cylinder })
		k.part("GaugeFace", Vector3.new(0.13, 0.42 - i * 0.08, 0.42 - i * 0.08), CFrame.new(pos + Vector3.new(-0.01, 0, 0)), face, M.SmoothPlastic, { shape = Enum.PartType.Cylinder })
		k.part("Needle", Vector3.new(0.02, 0.18, 0.03), CFrame.new(pos + Vector3.new(-0.08, 0.04, 0)) * CFrame.Angles(0.6, 0, 0), Color3.fromRGB(200, 40, 40))
	end
	-- tuyau
	k.cyl("Pipe", Vector3.new(0, 0.22, BUTT - 1.2), Vector3.new(0, 0.42, BUTT - 1.2), 0.08, copper, M.Metal)
	k.cyl("Pipe", Vector3.new(0, 0.42, BUTT - 1.2), Vector3.new(0, 0.42, BUTT - 2.2), 0.08, copper, M.Metal)
	k.cyl("Pipe", Vector3.new(0, 0.42, BUTT - 2.2), Vector3.new(0, 0.15, BUTT - 2.2), 0.08, copper, M.Metal)
	k.guides(brass, M.Metal, 4)
	k.ring("TipRing", TIP + 0.05, 0.12, 0.1, brass, M.Metal)
end

-- 3. Glace (ou corail)
Styles.ice = function(k, p)
	local ice, deep, glow = p[1], p[2], p[3]
	k.cyl("Shaft", Vector3.new(0, 0, BUTT - 0.6), Vector3.new(0, 0, TIP + 0.35), 0.2, ice, M.Glass, { transparency = 0.1 })
	k.cyl("Grip", Vector3.new(0, 0, BUTT), Vector3.new(0, 0, BUTT - 1.6), 0.34, deep, M.SmoothPlastic)
	-- pointe et talon en cristal
	k.part("TipSpike", Vector3.new(0.14, 0.14, 0.7), CFrame.new(0, 0, TIP + 0.1) * CFrame.Angles(0, 0, math.rad(45)), glow, M.Neon)
	k.part("ButtSpike", Vector3.new(0.3, 0.3, 0.5), CFrame.new(0, 0, BUTT + 0.15) * CFrame.Angles(0, 0, math.rad(45)), ice, M.Glass)
	-- couronne de cristaux autour de la gemme
	local center = Vector3.new(0, 0.05, BUTT - 2.1)
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		local dir = Vector3.new(0, math.cos(a), math.sin(a) * 0.6)
		local len = (i % 2 == 0) and 1.1 or 0.7
		k.part("Crystal", Vector3.new(0.2, len, 0.2), CFrame.lookAt(center + dir * len * 0.45, center + dir * 2) * CFrame.Angles(math.rad(90), 0, math.rad(45)), i % 2 == 0 and ice or glow, i % 2 == 0 and M.Glass or M.Neon, { transparency = i % 2 == 0 and 0.15 or 0 })
	end
	local gem = k.ball("Gem", 0.55, center + Vector3.new(0.12, 0, 0), glow, M.Neon)
	k.part("GemFrame", Vector3.new(0.1, 0.75, 0.75), CFrame.new(center + Vector3.new(0.05, 0, 0)), Color3.fromRGB(210, 225, 240), M.Metal, { shape = Enum.PartType.Cylinder })
	k.light(gem, glow, 10)
	k.guides(glow, M.Neon, 3)
	local spark = Instance.new("Sparkles")
	spark.SparkleColor = glow
	spark.Parent = gem
end

-- 4. Magma volcanique (ou phénix)
Styles.magma = function(k, p)
	local rock, lava, glow = p[1], p[2], p[3]
	local segs = { { BUTT, BUTT - 1.5, 0.55 }, { BUTT - 1.5, BUTT - 3.2, 0.48 }, { BUTT - 3.2, -1.2, 0.38 }, { -1.2, -2.8, 0.28 }, { -2.8, TIP + 0.2, 0.18 } }
	for i, s in ipairs(segs) do
		k.octo("Rock", s[1], s[2] + 0.05, s[3], rock, p.phoenix and M.Metal or M.Basalt, (i % 2 == 0) and 0.02 or -0.02)
	end
	k.part("TipStone", Vector3.new(0.12, 0.12, 0.45), CFrame.new(0, 0, TIP + 0.05) * CFrame.Angles(0, 0, math.rad(45)), lava, M.Neon)
	-- fissures de lave
	local rng = Random.new(7)
	for i = 1, 14 do
		local z = rng:NextNumber(TIP + 0.6, BUTT - 0.2)
		local seg
		for _, s in ipairs(segs) do
			if z <= s[1] and z >= s[2] then
				seg = s
			end
		end
		local r = (seg and seg[3] or 0.3) / 2 + 0.01
		local a = rng:NextNumber(0, math.pi * 2)
		k.part("Crack", Vector3.new(0.04, 0.05, rng:NextNumber(0.25, 0.6)), CFrame.new(0, 0, z) * CFrame.Angles(0, 0, a) * CFrame.new(0, r, 0) * CFrame.Angles(0, rng:NextNumber(-0.6, 0.6), 0), lava, M.Neon)
	end
	-- joints de lave entre les segments
	for _, s in ipairs(segs) do
		k.ring("Seam", s[2] + 0.05, s[3] * 0.92, 0.07, lava, M.Neon)
	end
	-- anneau de lave près de la poignée
	local ringZ = BUTT - 2.1
	for i = 0, 9 do
		local a = i / 10 * math.pi * 2
		k.part("LavaRing", Vector3.new(0.2, 0.2, 0.3), CFrame.new(0, math.cos(a) * 0.5, ringZ + math.sin(a) * 0.5) * CFrame.Angles(a, 0, 0), i % 2 == 0 and rock or lava, i % 2 == 0 and M.Basalt or M.Neon)
	end
	local core = k.ball("Core", 0.35, Vector3.new(0, 0, ringZ), lava, M.Neon)
	k.light(core, glow, 10)
	if p.phoenix then
		-- plumes de feu
		for i = 0, 4 do
			local a = -0.8 + i * 0.4
			local base = Vector3.new(0, 0.2, BUTT - 1.2)
			k.part("Feather", Vector3.new(0.05, 0.9, 0.22), CFrame.new(base) * CFrame.Angles(math.rad(35), 0, a) * CFrame.new(0, 0.45, 0), i % 2 == 0 and lava or Color3.fromRGB(255, 110, 30), M.Neon)
		end
		local fire = Instance.new("Fire")
		fire.Size = 2
		fire.Heat = 3
		fire.Color = Color3.fromRGB(255, 170, 40)
		fire.SecondaryColor = Color3.fromRGB(255, 70, 0)
		fire.Parent = core
	end
end

-- 5. Céleste cosmique (ou infini)
Styles.cosmic = function(k, p)
	local night, gold, glow = p[1], p[2], p[3]
	local shaft = k.cyl("Shaft", Vector3.new(0, 0, BUTT - 0.2), Vector3.new(0, 0, TIP + 0.5), 0.2, night, M.SmoothPlastic)
	k.cyl("Grip", Vector3.new(0, 0, BUTT), Vector3.new(0, 0, BUTT - 1.5), 0.32, night, M.SmoothPlastic)
	-- étoiles sur la tige
	local rng = Random.new(3)
	for _ = 1, 10 do
		local z = rng:NextNumber(TIP + 0.6, BUTT - 0.2)
		local a = rng:NextNumber(0, math.pi * 2)
		k.part("Star", Vector3.new(0.04, 0.04, 0.04), CFrame.new(0, 0, z) * CFrame.Angles(0, 0, a) * CFrame.new(0, 0.11, 0), Color3.new(1, 1, 1), M.Neon)
	end
	-- anneaux dorés
	for _, z in ipairs({ BUTT, BUTT - 1.5, 0.9, -1.1, -2.9 }) do
		k.ring("GoldRing", z, 0.38, 0.14, gold, M.Foil)
	end
	k.ball("Pommel", 0.42, Vector3.new(0, 0, BUTT + 0.2), gold, M.Foil)
	-- étoile au bout
	local starPos = Vector3.new(0, 0, TIP + 0.25)
	for i = 0, 1 do
		k.part("TipStar", Vector3.new(0.12, 0.7, 0.12), CFrame.new(starPos) * CFrame.Angles(0, 0, math.rad(45) * i), gold, M.Neon)
		k.part("TipStar", Vector3.new(0.12, 0.12, 0.7), CFrame.new(starPos) * CFrame.Angles(math.rad(45) * i, 0, 0), gold, M.Neon)
	end
	local star = k.ball("TipCore", 0.22, starPos, Color3.new(1, 1, 1), M.Neon)
	k.light(star, glow, 10)
	-- croissant doré ailé (moulinet)
	local center = Vector3.new(0, -0.35, BUTT - 2.2)
	for i = 0, 11 do
		local a = math.rad(40) + i / 12 * math.rad(290)
		k.part("Crescent", Vector3.new(0.12, 0.14, 0.24), CFrame.new(center + Vector3.new(0, math.cos(a) * 0.55, math.sin(a) * 0.55)) * CFrame.Angles(a, 0, 0), gold, M.Foil)
	end
	k.ball("Orb", 0.35, center, glow, M.Neon)
	for i = 0, 2 do
		k.part("Wing", Vector3.new(0.05, 0.6 - i * 0.12, 0.18), CFrame.new(center + Vector3.new(0, 0.55, 0.15)) * CFrame.Angles(math.rad(-40 - i * 18), 0, 0) * CFrame.new(0, 0.3, 0), gold, M.Foil)
	end
	k.guides(gold, M.Foil, 3)
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(glow)
	e.LightEmission = 1
	e.Size = NumberSequence.new(0.15)
	e.Rate = 8
	e.Lifetime = NumberRange.new(0.6, 1.2)
	e.Speed = NumberRange.new(0.2, 0.6)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Parent = shaft
end

---------------------------------------------------------------- construction
-- Renvoie un Model (Handle + pièces soudées) ; Handle porte l'attachment RodTip
function RodFactory.Build(rodId)
	local cfg = Rods.Get(rodId)
	local model = Instance.new("Model")
	model.Name = cfg.Name

	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(0.25, 0.25, L)
	handle.CFrame = CFrame.new()
	handle.Transparency = 1
	handle.CanCollide = false
	handle.CanTouch = false
	handle.Massless = true
	handle.Parent = model
	model.PrimaryPart = handle

	local tip = Instance.new("Attachment")
	tip.Name = "RodTip"
	tip.Position = Vector3.new(0, 0, TIP)
	tip.Parent = handle

	local kit = newKit(model, handle)
	local style = Styles[cfg.Style] or Styles.branch
	style(kit, cfg.Palette)
	return model
end

-- Distance entre le talon et le point de prise en main (pour Tool.Grip)
RodFactory.Length = L

return RodFactory
