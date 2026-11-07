--[[
	Armes low-poly (planche "Weapon Progression") construites en Parts.

	  fishbone : épée en arête de poisson (côtes en dents de scie, poignée cordée, pommeau queue de poisson)
	  harpoon  : lame de harpon (lame d'acier, barbillons, poignée bois rivetée, pommeau doré)
	  frost    : dague de givre (lame de glace à facettes, garde en cristaux, stalactites)
	  volcanic : épée de minerai volcanique (lame de roche à facettes, fissures de lave, garde de lave)
	  trident  : trident céleste (hampe étoilée, anneaux dorés, croissant ailé, 3 pointes dorées)

	Repère : la lame va vers -Z, le pommeau vers +Z. La pièce "Handle" (invisible) est la poignée.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Weapons = require(ReplicatedStorage:WaitForChild("Shared").Config.Weapons)

local WeaponFactory = {}

local M = Enum.Material

local function kitFor(model, handle)
	local k = {}
	function k.part(name, size, cf, color, material, opts)
		opts = opts or {}
		local p = Instance.new("Part")
		p.Name = name
		if opts.shape then
			p.Shape = opts.shape
		end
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
	function k.cyl(name, a, b, d, color, material)
		return k.part(name, Vector3.new((b - a).Magnitude, d, d), CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.rad(90), 0), color, material, { shape = Enum.PartType.Cylinder })
	end
	function k.ring(name, pos, d, thick, color, material)
		return k.part(name, Vector3.new(thick, d, d), CFrame.new(pos) * CFrame.Angles(0, math.rad(90), 0), color, material, { shape = Enum.PartType.Cylinder })
	end
	function k.ball(name, d, pos, color, material)
		return k.part(name, Vector3.new(d, d, d), CFrame.new(pos), color, material, { shape = Enum.PartType.Ball })
	end
	-- segment octogonal
	function k.octo(name, z0, z1, w, h, color, material)
		local cf = CFrame.new(0, 0, (z0 + z1) / 2)
		local len = math.abs(z1 - z0)
		k.part(name, Vector3.new(w, h, len), cf, color, material)
		local d = math.min(w, h) * 0.85
		k.part(name, Vector3.new(d, d, len), cf * CFrame.Angles(0, 0, math.rad(45)), color, material)
	end
	-- pointe de flèche (2 lames inclinées qui se rejoignent en z)
	function k.arrowhead(name, tip, size, color, material, vertical)
		for _, s in ipairs({ -1, 1 }) do
			local cf = vertical and (CFrame.new(tip + Vector3.new(0, s * size * 0.3, size * 0.45)) * CFrame.Angles(s * math.rad(-32), 0, 0))
				or (CFrame.new(tip + Vector3.new(s * size * 0.3, 0, size * 0.45)) * CFrame.Angles(0, s * math.rad(32), 0))
			k.part(name, vertical and Vector3.new(0.1, 0.14, size) or Vector3.new(0.14, 0.1, size), cf, color, material)
		end
	end
	function k.light(part, color, range)
		local l = Instance.new("PointLight")
		l.Color = color
		l.Range = range or 8
		l.Brightness = 1.5
		l.Parent = part
	end
	function k.sparkle(part, color, rate)
		local e = Instance.new("ParticleEmitter")
		e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		e.Color = ColorSequence.new(color)
		e.LightEmission = 1
		e.Size = NumberSequence.new(0.15)
		e.Rate = rate or 8
		e.Lifetime = NumberRange.new(0.5, 1)
		e.Speed = NumberRange.new(0.2, 0.6)
		e.SpreadAngle = Vector2.new(180, 180)
		e.Parent = part
	end
	return k
end

local Styles = {}

-- 1. Épée en arête de poisson
Styles.fishbone = function(k, p)
	local bone, wood, rope = p[1], p[2], p[3]
	k.cyl("Grip", Vector3.new(0, 0, 0.85), Vector3.new(0, 0, -0.75), 0.34, wood, M.Wood)
	for i = 0, 3 do
		k.ring("Rope", Vector3.new(0, 0, 0.6 - i * 0.38), 0.4, 0.09, rope, M.Fabric)
	end
	-- pommeau queue de poisson
	for _, s in ipairs({ -1, 1 }) do
		k.part("Tail", Vector3.new(0.07, 0.75, 0.5), CFrame.new(0, s * 0.22, 1.15) * CFrame.Angles(s * math.rad(-38), 0, 0), bone, M.SmoothPlastic)
	end
	-- arête centrale + côtes en dents de scie
	k.cyl("Spine", Vector3.new(0, 0, -0.75), Vector3.new(0, 0, -4.5), 0.22, bone, M.SmoothPlastic)
	for i = 0, 9 do
		local h = 0.95 - i * 0.07
		k.part("Rib", Vector3.new(0.07, h, 0.13), CFrame.new(0, 0.08 + h / 2, -1.05 - i * 0.35) * CFrame.Angles(math.rad(22), 0, 0), bone, M.SmoothPlastic)
	end
	for i = 0, 4 do
		k.part("Spike", Vector3.new(0.06, 0.32, 0.1), CFrame.new(0, -0.24, -1.3 - i * 0.6) * CFrame.Angles(math.rad(-25), 0, 0), bone, M.SmoothPlastic)
	end
	k.arrowhead("Point", Vector3.new(0, 0, -5.2), 0.9, bone, M.SmoothPlastic, true)
	k.part("PointCore", Vector3.new(0.1, 0.18, 0.7), CFrame.new(0, 0, -4.85), bone, M.SmoothPlastic)
end

-- 2. Lame harpon
Styles.harpoon = function(k, p)
	local steel, wood, gold = p[1], p[2], p[3]
	k.cyl("Grip", Vector3.new(0, 0, 0.9), Vector3.new(0, 0, -0.6), 0.36, wood, M.Wood)
	for _, z in ipairs({ 0.55, 0.05, -0.4 }) do
		for _, s in ipairs({ -1, 1 }) do
			k.ball("Rivet", 0.1, Vector3.new(s * 0.17, 0, z), gold, M.Metal)
		end
	end
	k.ring("Pommel", Vector3.new(0, 0, 0.95), 0.44, 0.18, gold, M.Metal)
	k.ball("PommelCap", 0.32, Vector3.new(0, 0, 1.08), gold, M.Metal)
	for i = 0, 2 do
		k.ring("Rope", Vector3.new(0, 0, -0.62 - i * 0.12), 0.42, 0.1, Color3.fromRGB(190, 160, 105), M.Fabric)
	end
	-- lame
	k.part("Blade", Vector3.new(0.1, 0.48, 3.4), CFrame.new(0, 0.02, -2.6), steel, M.Metal)
	k.part("Ridge", Vector3.new(0.16, 0.08, 3.3), CFrame.new(0, 0.06, -2.6), steel:Lerp(Color3.new(1, 1, 1), 0.3), M.Metal)
	k.part("Edge", Vector3.new(0.06, 0.06, 3.2), CFrame.new(0, -0.24, -2.6), steel:Lerp(Color3.new(1, 1, 1), 0.5), M.Metal)
	-- barbillon arrière (vers la garde)
	k.part("Barb", Vector3.new(0.08, 0.1, 0.7), CFrame.new(0, -0.38, -1.45) * CFrame.Angles(math.rad(-28), 0, 0), steel, M.Metal)
	-- pointe de harpon avec barbillons
	k.arrowhead("Head", Vector3.new(0, 0.02, -4.75), 1.1, steel, M.Metal, true)
	k.part("HeadCore", Vector3.new(0.1, 0.24, 0.6), CFrame.new(0, 0.02, -4.45), steel, M.Metal)
end

-- 3. Dague de givre
Styles.frost = function(k, p)
	local ice, deep, glow = p[1], p[2], p[3]
	k.cyl("Grip", Vector3.new(0, 0, 0.8), Vector3.new(0, 0, -0.5), 0.3, deep, M.SmoothPlastic)
	k.part("Pommel", Vector3.new(0.32, 0.32, 0.5), CFrame.new(0, 0, 1.05) * CFrame.Angles(0, 0, math.rad(45)), glow, M.Neon)
	-- garde en cristaux (croix)
	local guard = Vector3.new(0, 0, -0.6)
	for i = 0, 5 do
		local a = i / 6 * math.pi * 2
		local len = (i % 3 == 0) and 0.9 or 0.6
		local dir = Vector3.new(0, math.cos(a), math.sin(a) * 0.35)
		k.part("GuardCrystal", Vector3.new(0.18, len, 0.18), CFrame.lookAt(guard + dir * len * 0.5, guard + dir * 2) * CFrame.Angles(math.rad(90), 0, math.rad(45)), i % 2 == 0 and ice or glow, i % 2 == 0 and M.Glass or M.Neon, { transparency = i % 2 == 0 and 0.1 or 0 })
	end
	local gem = k.ball("Gem", 0.36, guard, glow, M.Neon)
	-- lame à facettes, plus fine vers la pointe
	local segs = { { -0.7, -1.7, 0.55 }, { -1.7, -2.6, 0.45 }, { -2.6, -3.4, 0.32 } }
	for _, s in ipairs(segs) do
		local cf = CFrame.new(0, 0, (s[1] + s[2]) / 2)
		k.part("Blade", Vector3.new(0.14, s[3], math.abs(s[2] - s[1]) + 0.05), cf, ice, M.Glass, { transparency = 0.08 })
		k.part("Facet", Vector3.new(0.24, s[3] * 0.5, math.abs(s[2] - s[1]) + 0.05), cf, ice:Lerp(Color3.new(1, 1, 1), 0.3), M.Ice)
	end
	k.part("Tip", Vector3.new(0.14, 0.25, 0.25), CFrame.new(0, 0, -3.5) * CFrame.Angles(math.rad(45), 0, 0), glow, M.Neon)
	-- stalactites sous la lame
	for i = 0, 3 do
		local h = 0.45 - i * 0.07
		k.part("Icicle", Vector3.new(0.09, h, 0.09), CFrame.new(0, -0.27 - h / 2, -1.0 - i * 0.6) * CFrame.Angles(0, math.rad(45), 0), ice:Lerp(Color3.new(1, 1, 1), 0.4), M.Ice)
	end
	k.light(gem, glow, 10)
	k.sparkle(gem, glow, 10)
end

-- 4. Épée de minerai volcanique
Styles.volcanic = function(k, p)
	local rock, lava, glow = p[1], p[2], p[3]
	k.octo("Grip", 0.85, -0.55, 0.34, 0.34, rock, M.Basalt)
	local pommel = k.ball("Pommel", 0.45, Vector3.new(0, 0, 1.05), lava, M.Neon)
	k.light(pommel, glow, 8)
	-- garde : anneau octogonal de lave
	local gz = -0.7
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		k.part("Guard", Vector3.new(0.3, 0.26, 0.3), CFrame.new(0, math.cos(a) * 0.45, gz + math.sin(a) * 0.12) * CFrame.Angles(a, 0, 0), i % 2 == 0 and rock or lava, i % 2 == 0 and M.Basalt or M.Neon)
	end
	local core = k.ball("GuardCore", 0.38, Vector3.new(0, 0, gz), lava, M.Neon)
	-- lame de roche à facettes
	local segs = { { -0.8, -1.9, 0.34, 0.75 }, { -1.9, -3.0, 0.3, 0.68 }, { -3.0, -4.0, 0.26, 0.56 }, { -4.0, -4.7, 0.2, 0.4 } }
	for _, s in ipairs(segs) do
		k.octo("Blade", s[1], s[2] - 0.04, s[3], s[4], rock, M.Basalt)
		k.part("Seam", Vector3.new(s[3] * 1.05, s[4] * 1.02, 0.07), CFrame.new(0, 0, s[2]), lava, M.Neon)
	end
	k.part("Tip", Vector3.new(0.18, 0.3, 0.3), CFrame.new(0, 0, -4.85) * CFrame.Angles(math.rad(45), 0, 0), rock, M.Basalt)
	-- fissures de lave
	local rng = Random.new(11)
	for _ = 1, 10 do
		local z = rng:NextNumber(-4.4, -0.9)
		local side = rng:NextInteger(0, 1) == 0 and -1 or 1
		k.part("Crack", Vector3.new(0.04, rng:NextNumber(0.15, 0.4), rng:NextNumber(0.2, 0.5)), CFrame.new(side * 0.16, rng:NextNumber(-0.25, 0.25), z) * CFrame.Angles(rng:NextNumber(-0.8, 0.8), 0, 0), lava, M.Neon)
	end
	k.light(core, glow, 10)
	local smoke = Instance.new("Smoke")
	smoke.Size = 0.6
	smoke.Opacity = 0.12
	smoke.RiseVelocity = 1.5
	smoke.Color = Color3.fromRGB(90, 80, 80)
	smoke.Parent = core
end

-- 5. Trident céleste
Styles.trident = function(k, p)
	local night, gold, glow = p[1], p[2], p[3]
	local shaft = k.cyl("Shaft", Vector3.new(0, 0, 1.8), Vector3.new(0, 0, -4.1), 0.22, night, M.SmoothPlastic)
	for _, z in ipairs({ 1.6, 0.6, -0.6, -1.9, -3.1 }) do
		k.ring("GoldRing", Vector3.new(0, 0, z), 0.34, 0.14, gold, M.Foil)
	end
	-- étoiles sur la hampe
	local rng = Random.new(5)
	for _ = 1, 8 do
		local a = rng:NextNumber(0, math.pi * 2)
		k.part("Star", Vector3.new(0.05, 0.05, 0.05), CFrame.new(0, 0, rng:NextNumber(-3.8, 1.5)) * CFrame.Angles(0, 0, a) * CFrame.new(0, 0.12, 0), Color3.new(1, 1, 1), M.Neon)
	end
	-- pommeau étoile
	local star = Vector3.new(0, 0, 2.1)
	for i = 0, 1 do
		k.part("PommelStar", Vector3.new(0.1, 0.6, 0.1), CFrame.new(star) * CFrame.Angles(0, 0, math.rad(45) * i), gold, M.Neon)
		k.part("PommelStar", Vector3.new(0.1, 0.1, 0.6), CFrame.new(star) * CFrame.Angles(math.rad(45) * i, 0, 0), gold, M.Neon)
	end
	-- croissant ailé + étoile centrale
	local center = Vector3.new(0, 0, -3.65)
	for i = 0, 11 do
		local a = math.rad(200) + i / 12 * math.rad(320)
		k.part("Crescent", Vector3.new(0.12, 0.12, 0.22), CFrame.new(center + Vector3.new(0, math.cos(a) * 0.5, math.sin(a) * 0.5)) * CFrame.Angles(a, 0, 0), gold, M.Foil)
	end
	local orb = k.ball("Orb", 0.3, center, Color3.new(1, 1, 1), M.Neon)
	for _, s in ipairs({ -1, 1 }) do
		for i = 0, 2 do
			k.part("Wing", Vector3.new(0.05, 0.55 - i * 0.12, 0.16), CFrame.new(center + Vector3.new(0, s * 0.5, 0.25)) * CFrame.Angles(s * math.rad(40 + i * 18), 0, 0) * CFrame.new(0, s * 0.27, 0), gold, M.Foil)
		end
	end
	-- 3 pointes
	local base = -4.1
	k.part("Crossbar", Vector3.new(0.14, 1.3, 0.16), CFrame.new(0, 0, base), gold, M.Foil)
	k.cyl("Prong", Vector3.new(0, 0, base), Vector3.new(0, 0, base - 1.9), 0.14, gold, M.Foil)
	k.arrowhead("ProngHead", Vector3.new(0, 0, base - 2.3), 0.7, gold, M.Neon, true)
	for _, s in ipairs({ -1, 1 }) do
		local a = Vector3.new(0, s * 0.62, base)
		local b = Vector3.new(0, s * 0.62, base - 1.4)
		k.cyl("Prong", a, b, 0.12, gold, M.Foil)
		k.arrowhead("ProngHead", b + Vector3.new(0, 0, -0.4), 0.6, gold, M.Neon, true)
	end
	k.light(orb, glow, 10)
	k.sparkle(shaft, glow, 8)
end

-- Renvoie un Model (Handle + pièces soudées)
function WeaponFactory.Build(weaponId)
	local cfg = Weapons.Get(weaponId)
	local model = Instance.new("Model")
	model.Name = cfg.Name
	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(0.3, 0.3, 1.4)
	handle.CFrame = CFrame.new()
	handle.Transparency = 1
	handle.CanCollide = false
	handle.CanTouch = false
	handle.Massless = true
	handle.Parent = model
	model.PrimaryPart = handle
	local style = Styles[cfg.Style] or Styles.fishbone
	style(kitFor(model, handle), cfg.Palette)
	return model
end

return WeaponFactory
