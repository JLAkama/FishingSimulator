--[[
	Construction des bateaux pilotables (assemblage non ancré, soudé à la coque).
	La coque est légère : elle flotte toute seule sur l'eau Terrain.
	Moteurs (pilotés par le client du conducteur) :
	  - LinearVelocity en mode Plan (vitesse horizontale, la hauteur reste libre pour flotter)
	  - AngularVelocity (virages)
	  - AlignOrientation (garde le bateau droit)
	Repère : l'avant du bateau est vers -Z.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Boats = require(ReplicatedStorage:WaitForChild("Shared").Config.Boats)

local BoatFactory = {}

local M = Enum.Material
local WOOD = Color3.fromRGB(140, 95, 55)
local DARK = Color3.fromRGB(80, 55, 35)
local WHITE = Color3.fromRGB(245, 245, 245)
local GLASS = Color3.fromRGB(150, 210, 240)
local METAL = Color3.fromRGB(70, 70, 75)

local function newBuilder(model, hull)
	local b = {}
	-- pièce soudée à la coque, sans masse ; collision seulement si demandée
	function b.part(name, size, cf, color, material, opts)
		opts = opts or {}
		local p = Instance.new(opts.Class or "Part")
		p.Name = name
		p.Size = size
		p.CFrame = hull.CFrame * cf
		p.Color = color
		p.Material = material or M.SmoothPlastic
		p.Anchored = false
		p.Massless = true
		p.CanCollide = opts.collide == true
		p.CanTouch = false
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		if opts.shape then
			p.Shape = opts.shape
		end
		if opts.transparency then
			p.Transparency = opts.transparency
		end
		p.Parent = model
		if opts.anim then
			-- pièce animée côté client : articulation Motor6D autour du point "pivot" (repère coque)
			local pivot = opts.pivot or cf
			local joint = Instance.new("Motor6D")
			joint.Name = "AnimJoint"
			joint.Part0 = hull
			joint.Part1 = p
			joint.C0 = pivot
			joint.C1 = p.CFrame:ToObjectSpace(hull.CFrame * pivot)
			joint.Parent = p
			p:SetAttribute("Anim", opts.anim)
			if opts.side then
				p:SetAttribute("Side", opts.side)
			end
			return p
		end
		local w = Instance.new("WeldConstraint")
		w.Part0 = hull
		w.Part1 = p
		w.Parent = p
		return p
	end
	-- hélice : deux pales croisées qui tournent autour de l'axe avant-arrière
	function b.propeller(pos, size, color)
		for i = 0, 1 do
			b.part("Prop", Vector3.new(0.15, size, 0.35), CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90 * i)), color or Color3.fromRGB(200, 200, 210), M.Metal, { anim = "Prop", pivot = CFrame.new(pos) })
		end
	end
	function b.seat(name, cf, isDriver)
		local s = Instance.new(isDriver and "VehicleSeat" or "Seat")
		s.Name = name
		s.Size = Vector3.new(2, 1, 2)
		s.CFrame = hull.CFrame * cf
		s.Color = Color3.fromRGB(60, 60, 70)
		s.Material = M.Fabric
		s.Anchored = false
		s.Massless = true
		if isDriver then
			s.MaxSpeed = 0
			s.Torque = 0
			s.HeadsUpDisplay = false
		end
		s.Parent = model
		local w = Instance.new("WeldConstraint")
		w.Part0 = hull
		w.Part1 = s
		w.Parent = s
		return s
	end
	-- murets latéraux + pointe avant
	function b.sides(W, H, L, y, color, material)
		for _, sx in ipairs({ -1, 1 }) do
			b.part("Side", Vector3.new(0.5, H, L * 0.72), CFrame.new(sx * (W / 2 - 0.25), y, L * 0.1), color, material, { collide = true })
			local a = Vector3.new(sx * (W / 2 - 0.25), y, -L * 0.26)
			local c = Vector3.new(0, y, -L / 2)
			b.part("Bow", Vector3.new(0.5, H, (c - a).Magnitude + 0.3), CFrame.lookAt((a + c) / 2, c), color, material, { collide = true })
		end
		b.part("Stern", Vector3.new(W, H, 0.5), CFrame.new(0, y, L * 0.46 - 0.25), color, material, { collide = true })
		-- liston (rebord sombre) en haut des murets
		for _, sx in ipairs({ -1, 1 }) do
			b.part("Rail", Vector3.new(0.7, 0.3, L * 0.72), CFrame.new(sx * (W / 2 - 0.25), y + H / 2 + 0.15, L * 0.1), color:Lerp(Color3.new(0, 0, 0), 0.45), M.Wood)
		end
		b.part("Rail", Vector3.new(W + 0.2, 0.3, 0.7), CFrame.new(0, y + H / 2 + 0.15, L * 0.46 - 0.25), color:Lerp(Color3.new(0, 0, 0), 0.45), M.Wood)
	end
	-- Coque visible en forme de carène (la vraie coque physique "Hull" est invisible)
	--   couches de plus en plus étroites vers le bas, proue effilée, poupe arrondie,
	--   bande de flottaison et quille
	function b.shell(W, H, L, hullColor, stripeColor, material)
		material = material or M.WoodPlanks
		local layers = {
			{ w = W, h = H * 0.55, y = H / 2 - H * 0.275, len = L * 0.7 },
			{ w = W * 0.74, h = H * 0.3, y = H / 2 - H * 0.7, len = L * 0.64 },
			{ w = W * 0.38, h = H * 0.3, y = -H / 2 - 0.05, len = L * 0.72 },
		}
		for i, ly in ipairs(layers) do
			local col = i == 1 and hullColor or hullColor:Lerp(Color3.new(0, 0, 0), 0.12 * i)
			b.part("Shell", Vector3.new(ly.w, ly.h, ly.len), CFrame.new(0, ly.y, L * 0.09), col, material)
			-- proue : tranches de plus en plus étroites
			local zStart = L * 0.09 - ly.len / 2
			for k, f in ipairs({ 0.82, 0.62, 0.42, 0.22 }) do
				local sliceLen = (L / 2 + zStart) / 4 + 0.05
				b.part("Bow", Vector3.new(ly.w * f, ly.h * (1 - k * 0.05), math.abs(sliceLen)), CFrame.new(0, ly.y + k * 0.04 * H, zStart - (k - 0.5) * math.abs(sliceLen)), col, material)
			end
			-- poupe arrondie
			for _, sx in ipairs({ -1, 1 }) do
				b.part("SternRound", Vector3.new(ly.h, ly.w * 0.3, ly.w * 0.3), CFrame.new(sx * ly.w * 0.35, ly.y, L * 0.09 + ly.len / 2 - ly.w * 0.05) * CFrame.Angles(0, 0, math.rad(90)), col, material, { shape = Enum.PartType.Cylinder })
			end
		end
		-- bande de flottaison + étrave
		for _, sx in ipairs({ -1, 1 }) do
			b.part("Stripe", Vector3.new(0.12, H * 0.12, L * 0.68), CFrame.new(sx * (W / 2 + 0.03), H * 0.05, L * 0.09), stripeColor, M.SmoothPlastic)
		end
		b.part("Stem", Vector3.new(0.4, H * 1.15, 0.6), CFrame.new(0, H * 0.1, -L / 2 + 0.2) * CFrame.Angles(math.rad(-12), 0, 0), hullColor:Lerp(Color3.new(0, 0, 0), 0.35), M.Wood)
	end
	-- bouée de sauvetage (anneau de petits blocs rouges et blancs)
	function b.lifebuoy(cf)
		for k = 0, 9 do
			local a = k / 10 * math.pi * 2
			b.part("Lifebuoy", Vector3.new(0.35, 0.45, 0.6), cf * CFrame.Angles(a, 0, 0) * CFrame.new(0, 0.75, 0), k % 2 == 0 and Color3.fromRGB(230, 50, 40) or Color3.fromRGB(250, 250, 250), M.SmoothPlastic)
		end
	end
	-- défenses (pare-chocs) qui pendent le long de la coque
	function b.fenders(W, H, L, count)
		for _, sx in ipairs({ -1, 1 }) do
			for k = 1, count or 2 do
				local z = -L * 0.2 + (k - 1) * L * 0.35 / math.max(1, (count or 2) - 1)
				b.part("Fender", Vector3.new(1.4, 0.7, 0.7), CFrame.new(sx * (W / 2 + 0.35), H * 0.2, z) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(240, 240, 240), M.SmoothPlastic, { shape = Enum.PartType.Cylinder })
			end
		end
	end
	-- rambarde métallique (poteaux + main courante)
	function b.railing(W, L, y, color)
		color = color or Color3.fromRGB(210, 215, 225)
		for _, sx in ipairs({ -1, 1 }) do
			for z = -L * 0.3, L * 0.38, L * 0.12 do
				b.part("RailPost", Vector3.new(0.15, 1.6, 0.15), CFrame.new(sx * (W / 2 - 0.3), y + 0.8, z), color, M.Metal)
			end
			b.part("Handrail", Vector3.new(0.18, 0.18, L * 0.7), CFrame.new(sx * (W / 2 - 0.3), y + 1.6, L * 0.04), color, M.Metal)
		end
	end
	function b.lantern(pos, color)
		b.part("LanternPost", Vector3.new(0.2, 1.8, 0.2), CFrame.new(pos + Vector3.new(0, 0.9, 0)), Color3.fromRGB(50, 50, 55), M.Metal)
		local glass = b.part("Lantern", Vector3.new(0.6, 0.7, 0.6), CFrame.new(pos + Vector3.new(0, 2.1, 0)), color or Color3.fromRGB(255, 210, 120), M.Neon)
		local l = Instance.new("PointLight")
		l.Color = color or Color3.fromRGB(255, 210, 120)
		l.Range = 14
		l.Parent = glass
	end
	function b.cushion(cf, w, d, color)
		b.part("Cushion", Vector3.new(w, 0.5, d), cf, color or Color3.fromRGB(240, 230, 210), M.Fabric)
	end
	return b
end

-- Coque (flotteur) + moteurs
local function makeHull(model, W, H, L, color, material)
	local hull = Instance.new("Part")
	hull.Name = "Hull"
	hull.Size = Vector3.new(W, H, L * 0.92)
	hull.Color = color
	hull.Material = material or M.WoodPlanks
	hull.Transparency = 1 -- la coque visible est construite par b.shell (carène)
	hull.CustomPhysicalProperties = PhysicalProperties.new(0.22, 0.4, 0.2, 1, 1)
	hull.TopSurface = Enum.SurfaceType.Smooth
	hull.BottomSurface = Enum.SurfaceType.Smooth
	hull.Parent = model
	model.PrimaryPart = hull

	local center = Instance.new("Attachment")
	center.Name = "Center"
	center.Parent = hull
	local upright = Instance.new("Attachment")
	upright.Name = "Upright"
	upright.CFrame = CFrame.fromMatrix(Vector3.zero, Vector3.yAxis, Vector3.zAxis)
	upright.Parent = hull

	local lv = Instance.new("LinearVelocity")
	lv.Name = "Drive"
	lv.Attachment0 = center
	lv.RelativeTo = Enum.ActuatorRelativeTo.World
	lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
	lv.PrimaryTangentAxis = Vector3.xAxis
	lv.SecondaryTangentAxis = Vector3.zAxis
	lv.PlaneVelocity = Vector2.zero
	lv.MaxForce = 60000
	lv.Parent = hull

	local av = Instance.new("AngularVelocity")
	av.Name = "Steer"
	av.Attachment0 = center
	av.RelativeTo = Enum.ActuatorRelativeTo.World
	av.AngularVelocity = Vector3.zero
	av.MaxTorque = 400000
	av.Parent = hull

	local ao = Instance.new("AlignOrientation")
	ao.Name = "KeepUpright"
	ao.Mode = Enum.OrientationAlignmentMode.OneAttachment
	ao.Attachment0 = upright
	ao.AlignType = Enum.AlignType.PrimaryAxisParallel
	ao.PrimaryAxis = Vector3.yAxis
	ao.MaxTorque = 400000
	ao.Responsiveness = 15
	ao.Parent = hull

	-- sillage (activé par le client du conducteur)
	local wake = Instance.new("Attachment")
	wake.Name = "WakePoint"
	wake.Position = Vector3.new(0, -H / 2 + 0.3, L * 0.46)
	wake.Parent = hull
	local e = Instance.new("ParticleEmitter")
	e.Name = "Wake"
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(Color3.fromRGB(235, 248, 255))
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.5), NumberSequenceKeypoint.new(1, 5) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(1, 1.6)
	e.Speed = NumberRange.new(2, 4)
	e.SpreadAngle = Vector2.new(30, 30)
	e.Rate = 0
	e.Parent = wake

	-- gerbes d'écume à la proue (débit réglé par chaque client selon la vitesse)
	for _, sx in ipairs({ -1, 1 }) do
		local a = Instance.new("Attachment")
		a.Name = "SprayPoint"
		a.CFrame = CFrame.new(sx * W * 0.35, -H / 2 + 0.6, -L * 0.38) * CFrame.Angles(0, sx * math.rad(-60), 0)
		a.Parent = hull
		local s = Instance.new("ParticleEmitter")
		s.Name = "Spray"
		s.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		s.Color = ColorSequence.new(Color3.fromRGB(230, 245, 255))
		s.LightEmission = 0.2
		s.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 0.15) })
		s.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
		s.Lifetime = NumberRange.new(0.4, 0.7)
		s.Speed = NumberRange.new(8, 12)
		s.SpreadAngle = Vector2.new(20, 25)
		s.Acceleration = Vector3.new(0, -35, 0)
		s.EmissionDirection = Enum.NormalId.Top
		s.Rate = 0
		s.Parent = a
	end
	return hull
end

---------------------------------------------------------------- modèles
local Builders = {}

Builders.Rowboat = function(model)
	local W, H, L = 6, 2, 13
	local hull = makeHull(model, W, H, L, WOOD)
	local b = newBuilder(model, hull)
	b.shell(W, H, L, WOOD, Color3.fromRGB(190, 70, 55))
	b.sides(W, 1.8, L, H / 2 + 0.6, Color3.fromRGB(190, 70, 55), M.WoodPlanks)
	b.cushion(CFrame.new(0, H / 2 + 0.95, -1), W - 1.4, 1.2, Color3.fromRGB(70, 110, 170))
	b.part("RopeCoil", Vector3.new(0.4, 1.4, 1.4), CFrame.new(1.6, H / 2 + 0.4, -4.5) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(190, 165, 110), M.Fabric, { shape = Enum.PartType.Cylinder })
	b.lantern(Vector3.new(-1.8, H / 2 + 0.2, 4.6))
	b.part("Bench", Vector3.new(W - 1, 0.4, 1.4), CFrame.new(0, H / 2 + 0.6, -1), DARK, M.Wood)
	for _, sx in ipairs({ -1, 1 }) do
		b.part("Oar", Vector3.new(0.3, 0.3, 7), CFrame.new(sx * (W / 2 + 1.5), H / 2 + 0.6, 0) * CFrame.Angles(0, sx * 1.2, sx * 0.4), Color3.fromRGB(190, 160, 110), M.Wood, { anim = "Oar", side = sx, pivot = CFrame.new(sx * (W / 2), H / 2 + 0.8, 0) })
	end
	b.seat("DriverSeat", CFrame.new(0, H / 2 + 0.5, 3.5), true)
	b.seat("Seat1", CFrame.new(0, H / 2 + 0.5, -3.5))
end

Builders.FishingBoat = function(model)
	local W, H, L = 9, 3, 22
	local blue = Color3.fromRGB(60, 120, 200)
	local hull = makeHull(model, W, H, L, blue, M.WoodPlanks)
	local b = newBuilder(model, hull)
	b.part("Deck", Vector3.new(W - 1, 0.3, L * 0.85), CFrame.new(0, H / 2 + 0.15, 0.5), Color3.fromRGB(180, 140, 90), M.WoodPlanks, { collide = true })
	b.shell(W, H, L, Color3.fromRGB(60, 120, 200), Color3.fromRGB(230, 60, 50))
	b.sides(W, 1.6, L, H / 2 + 0.8, WHITE, M.WoodPlanks)
	b.fenders(W, H, L, 3)
	b.lifebuoy(CFrame.new(3.25, H / 2 + 3.5, 4) * CFrame.Angles(0, math.rad(90), 0))
	b.part("Antenna", Vector3.new(0.12, 3, 0.12), CFrame.new(2, H / 2 + 7.8, 6), Color3.fromRGB(60, 60, 65), M.Metal)
	for _, x in ipairs({ -3.2, 3.2 }) do
		b.part("RodHolder", Vector3.new(0.12, 4, 0.12), CFrame.new(x, H / 2 + 2.6, -8) * CFrame.Angles(math.rad(-25), 0, x > 0 and -0.3 or 0.3), Color3.fromRGB(200, 180, 110), M.SmoothPlastic)
	end
	b.part("Stripe", Vector3.new(W + 0.1, 0.5, L * 0.85), CFrame.new(0, 0.4, 0.5), Color3.fromRGB(230, 60, 50))
	-- cabine
	local cz = 4
	b.part("CabinBack", Vector3.new(6, 6, 0.4), CFrame.new(0, H / 2 + 3, cz + 3), WHITE, M.WoodPlanks, { collide = true })
	for _, sx in ipairs({ -1, 1 }) do
		b.part("CabinSide", Vector3.new(0.4, 6, 6), CFrame.new(sx * 3, H / 2 + 3, cz), WHITE, M.WoodPlanks, { collide = true })
		b.part("Window", Vector3.new(0.45, 1.6, 2.5), CFrame.new(sx * 3, H / 2 + 4.2, cz), GLASS, M.Glass, { transparency = 0.3 })
	end
	b.part("Windshield", Vector3.new(6, 2.4, 0.3), CFrame.new(0, H / 2 + 4.6, cz - 3), GLASS, M.Glass, { transparency = 0.4 })
	b.part("CabinFront", Vector3.new(6, 3.2, 0.4), CFrame.new(0, H / 2 + 1.6, cz - 3), WHITE, M.WoodPlanks, { collide = true })
	b.part("Roof", Vector3.new(7, 0.4, 7), CFrame.new(0, H / 2 + 6.2, cz), Color3.fromRGB(230, 60, 50), M.SmoothPlastic, { collide = true })
	b.part("Mast", Vector3.new(0.4, 6, 0.4), CFrame.new(0, H / 2 + 9.2, cz + 1), METAL, M.Metal)
	local lamp = b.part("MastLamp", Vector3.new(0.8, 0.8, 0.8), CFrame.new(0, H / 2 + 12.4, cz + 1), Color3.fromRGB(255, 230, 140), M.Neon)
	local light = Instance.new("PointLight")
	light.Range = 18
	light.Parent = lamp
	-- filets et caisses
	b.part("Net", Vector3.new(4, 0.6, 3), CFrame.new(-1.5, H / 2 + 0.6, -5), Color3.fromRGB(70, 110, 90), M.Fabric)
	b.part("Crate", Vector3.new(2, 2, 2), CFrame.new(2.5, H / 2 + 1.3, -6), Color3.fromRGB(175, 135, 85), M.WoodPlanks)
	b.part("Crane", Vector3.new(0.3, 5, 0.3), CFrame.new(-3, H / 2 + 2.5, -7) * CFrame.Angles(0, 0, 0.4), METAL, M.Metal)
	b.propeller(Vector3.new(0, -H / 2 + 0.4, L * 0.47), 1.6)
	b.seat("DriverSeat", CFrame.new(0, H / 2 + 0.8, cz), true)
	b.seat("Seat1", CFrame.new(-2.5, H / 2 + 0.8, -2))
	b.seat("Seat2", CFrame.new(2.5, H / 2 + 0.8, -2))
end

Builders.Speedboat = function(model)
	local W, H, L = 7, 2.2, 18
	local red = Color3.fromRGB(230, 60, 50)
	local hull = makeHull(model, W, H, L, WHITE, M.SmoothPlastic)
	local b = newBuilder(model, hull)
	b.shell(W, H, L, WHITE, Color3.fromRGB(230, 60, 50), M.SmoothPlastic)
	b.sides(W, 1.4, L, H / 2 + 0.6, WHITE, M.SmoothPlastic)
	b.fenders(W, H, L, 2)
	b.part("StarFlag", Vector3.new(0.1, 1, 1.6), CFrame.new(0, H / 2 + 3.6, L / 2 - 0.2), Color3.fromRGB(230, 60, 50), M.Fabric, { anim = "Flag", pivot = CFrame.new(0, H / 2 + 3.6, L / 2 - 1) })
	b.part("FlagPole", Vector3.new(0.12, 3, 0.12), CFrame.new(0, H / 2 + 2.4, L / 2 - 1), Color3.fromRGB(200, 200, 210), M.Metal)
	for _, sx in ipairs({ -1, 1 }) do
		b.part("Stripe", Vector3.new(0.55, 0.5, L * 0.7), CFrame.new(sx * (W / 2 - 0.2), H / 2 + 0.4, L * 0.1), red)
	end
	b.part("Nose", Vector3.new(W * 0.7, 0.4, L * 0.3), CFrame.new(0, H / 2 + 1.2, -L * 0.3) * CFrame.Angles(math.rad(-8), 0, 0), WHITE, M.SmoothPlastic, { collide = true })
	b.part("Windshield", Vector3.new(W - 1, 1.8, 0.2), CFrame.new(0, H / 2 + 2, -1.5) * CFrame.Angles(math.rad(-30), 0, 0), GLASS, M.Glass, { transparency = 0.35 })
	b.part("Motor", Vector3.new(1.6, 2.4, 1.6), CFrame.new(0, H / 2 + 0.6, L / 2 + 0.3), Color3.fromRGB(30, 30, 35), M.Metal)
	b.part("MotorLeg", Vector3.new(0.5, 2.4, 0.5), CFrame.new(0, -0.4, L / 2 + 0.4), Color3.fromRGB(30, 30, 35), M.Metal)
	b.propeller(Vector3.new(0, -H / 2 - 0.2, L / 2 + 0.75), 1.3)
	b.part("MotorTop", Vector3.new(1.8, 0.6, 1.8), CFrame.new(0, H / 2 + 2, L / 2 + 0.3), red)
	b.part("Seats", Vector3.new(W - 1.2, 1, 3), CFrame.new(0, H / 2 + 0.5, 3.8), Color3.fromRGB(240, 230, 210), M.Fabric)
	b.seat("DriverSeat", CFrame.new(-1.3, H / 2 + 0.6, 0.5), true)
	b.seat("Seat1", CFrame.new(1.3, H / 2 + 0.6, 0.5))
end

Builders.Sailboat = function(model)
	local W, H, L = 8, 2.6, 22
	local hull = makeHull(model, W, H, L, WHITE, M.WoodPlanks)
	local b = newBuilder(model, hull)
	b.part("Deck", Vector3.new(W - 1, 0.3, L * 0.85), CFrame.new(0, H / 2 + 0.15, 0.5), Color3.fromRGB(190, 150, 100), M.WoodPlanks, { collide = true })
	b.shell(W, H, L, WHITE, Color3.fromRGB(40, 70, 130), M.SmoothPlastic)
	b.sides(W, 1, L, H / 2 + 0.6, Color3.fromRGB(40, 70, 130), M.WoodPlanks)
	b.railing(W, L, H / 2 + 1.1)
	b.fenders(W, H, L, 2)
	b.lifebuoy(CFrame.new(0, H / 2 + 1.8, L * 0.44))
	-- haubans du mât
	for _, z in ipairs({ -L * 0.48, L * 0.44 }) do
		local a, top = Vector3.new(0, H / 2 + 1, z), Vector3.new(0, H / 2 + 21, -3)
		b.part("Stay", Vector3.new(0.08, 0.08, (top - a).Magnitude), CFrame.lookAt((a + top) / 2, top), Color3.fromRGB(200, 200, 200), M.Metal)
	end
	b.part("Mast", Vector3.new(0.6, 22, 0.6), CFrame.new(0, H / 2 + 11, -3), DARK, M.Wood)
	b.part("Boom", Vector3.new(0.4, 0.4, 10), CFrame.new(0, H / 2 + 3, 2), DARK, M.Wood)
	b.part("Sail", Vector3.new(0.15, 17, 9.5), CFrame.new(0.2, H / 2 + 12, 1.7) * CFrame.Angles(0, math.rad(8), 0), WHITE, M.Fabric, { anim = "Sail", pivot = CFrame.new(0, H / 2 + 12, -3) })
	b.part("Jib", Vector3.new(0.15, 14, 6), CFrame.new(0.2, H / 2 + 8, -7.5) * CFrame.Angles(math.rad(25), math.rad(-8), 0), Color3.fromRGB(240, 240, 230), M.Fabric, { anim = "Sail", pivot = CFrame.new(0, H / 2 + 8, -3) })
	b.part("Cabin", Vector3.new(5, 2, 5), CFrame.new(0, H / 2 + 1, 5), Color3.fromRGB(190, 150, 100), M.WoodPlanks, { collide = true })
	b.part("Flag", Vector3.new(0.1, 1.4, 2.2), CFrame.new(0, H / 2 + 22.5, -1.6), Color3.fromRGB(60, 120, 220), M.Fabric, { anim = "Flag", pivot = CFrame.new(0, H / 2 + 22.5, -2.7) })
	b.seat("DriverSeat", CFrame.new(0, H / 2 + 0.8, 9), true)
	for i, x in ipairs({ -2.5, 2.5, 0 }) do
		b.seat("Seat" .. i, CFrame.new(x, H / 2 + 0.8, i == 3 and -6 or 0))
	end
end

Builders.PirateShip = function(model)
	local W, H, L = 12, 4, 34
	local hull = makeHull(model, W, H, L, Color3.fromRGB(70, 45, 30), M.WoodPlanks)
	local b = newBuilder(model, hull)
	b.part("Deck", Vector3.new(W - 1, 0.3, L * 0.85), CFrame.new(0, H / 2 + 0.15, 0.5), Color3.fromRGB(150, 110, 70), M.WoodPlanks, { collide = true })
	b.shell(W, H, L, Color3.fromRGB(70, 45, 30), Color3.fromRGB(220, 180, 60))
	b.sides(W, 2.4, L, H / 2 + 1.2, Color3.fromRGB(60, 40, 25), M.WoodPlanks)
	for _, sx in ipairs({ -1, 1 }) do
		b.lantern(Vector3.new(sx * (W / 2 - 1), H / 2 + 3, L * 0.42), Color3.fromRGB(255, 170, 80))
	end
	b.part("Figurehead", Vector3.new(0.8, 2.2, 1.6), CFrame.new(0, H * 0.6, -L / 2 - 0.6) * CFrame.Angles(math.rad(-30), 0, 0), Color3.fromRGB(220, 180, 60), M.Metal)
	b.part("Stripe", Vector3.new(W + 0.1, 0.7, L * 0.85), CFrame.new(0, 0.6, 0.5), Color3.fromRGB(220, 180, 60))
	b.part("Castle", Vector3.new(W - 1, 3, 7), CFrame.new(0, H / 2 + 1.5, L * 0.36), Color3.fromRGB(80, 55, 35), M.WoodPlanks, { collide = true })
	for i, z in ipairs({ -8, 3 }) do
		local h = i == 1 and 26 or 22
		b.part("Mast", Vector3.new(0.9, h, 0.9), CFrame.new(0, H / 2 + h / 2, z), DARK, M.Wood)
		for k, frac in ipairs({ 0.45, 0.8 }) do
			local sw = W * (k == 1 and 1.3 or 1)
			b.part("Yard", Vector3.new(sw, 0.5, 0.5), CFrame.new(0, H / 2 + h * frac + 2.5, z), DARK, M.Wood)
			local sail = b.part("Sail", Vector3.new(sw * 0.92, 6, 0.25), CFrame.new(0, H / 2 + h * frac - 1, z - 0.6), Color3.fromRGB(25, 25, 25), M.Fabric, { anim = "Sail", pivot = CFrame.new(0, H / 2 + h * frac - 1, z) })
			if k == 1 then
				local g = Instance.new("SurfaceGui")
				g.Face = Enum.NormalId.Front
				local t = Instance.new("TextLabel")
				t.Size = UDim2.fromScale(1, 1)
				t.BackgroundTransparency = 1
				t.Text = "☠"
				t.TextScaled = true
				t.TextColor3 = WHITE
				t.Parent = g
				g.Parent = sail
			end
		end
	end
	for _, sx in ipairs({ -1, 1 }) do
		for k = -2, 2 do
			b.part("Cannon", Vector3.new(2.6, 0.9, 0.9), CFrame.new(sx * (W / 2 + 0.6), H / 2 + 1, k * 5), Color3.fromRGB(30, 30, 30), M.Metal, { shape = Enum.PartType.Cylinder })
		end
	end
	b.part("Wheel", Vector3.new(0.4, 2.6, 2.6), CFrame.new(0, H / 2 + 4.2, L * 0.3) * CFrame.Angles(0, math.rad(90), 0), Color3.fromRGB(120, 80, 45), M.Wood, { shape = Enum.PartType.Cylinder, anim = "Wheel", pivot = CFrame.new(0, H / 2 + 4.2, L * 0.3) * CFrame.Angles(0, math.rad(90), 0) })
	b.seat("DriverSeat", CFrame.new(0, H / 2 + 3.5, L * 0.36), true)
	for i, p in ipairs({ { -3, -4 }, { 3, -4 }, { -3, 6 }, { 3, 6 }, { 0, -13 } }) do
		b.seat("Seat" .. i, CFrame.new(p[1], H / 2 + 0.8, p[2]))
	end
end

Builders.Yacht = function(model)
	local W, H, L = 12, 3.6, 34
	local hull = makeHull(model, W, H, L, WHITE, M.SmoothPlastic)
	local b = newBuilder(model, hull)
	b.part("Deck", Vector3.new(W - 1, 0.3, L * 0.85), CFrame.new(0, H / 2 + 0.15, 0.5), Color3.fromRGB(200, 165, 120), M.WoodPlanks, { collide = true })
	b.shell(W, H, L, WHITE, Color3.fromRGB(30, 40, 70), M.SmoothPlastic)
	b.sides(W, 1.2, L, H / 2 + 0.6, WHITE, M.SmoothPlastic)
	b.railing(W, L, H / 2 + 1.2)
	b.fenders(W, H, L, 3)
	b.lifebuoy(CFrame.new(W / 2 - 3.2, H / 2 + 2.6, 4) * CFrame.Angles(0, math.rad(90), 0))
	b.lantern(Vector3.new(0, H / 2 + 7.3, 2), Color3.fromRGB(200, 230, 255))
	b.part("Stripe", Vector3.new(W + 0.1, 0.8, L * 0.85), CFrame.new(0, 0.2, 0.5), Color3.fromRGB(30, 40, 70))
	-- deux niveaux de cabine vitrée
	b.part("Cabin1", Vector3.new(W - 3, 4, 14), CFrame.new(0, H / 2 + 2, 4), WHITE, M.SmoothPlastic, { collide = true })
	b.part("Glass1", Vector3.new(W - 2.8, 2, 13), CFrame.new(0, H / 2 + 2.6, 4), Color3.fromRGB(40, 60, 90), M.Glass, { transparency = 0.2 })
	b.part("Cabin2", Vector3.new(W - 5, 3, 8), CFrame.new(0, H / 2 + 5.5, 6), WHITE, M.SmoothPlastic, { collide = true })
	b.part("Glass2", Vector3.new(W - 4.8, 1.6, 7.5), CFrame.new(0, H / 2 + 5.8, 5.8), Color3.fromRGB(40, 60, 90), M.Glass, { transparency = 0.2 })
	b.part("SunDeck", Vector3.new(W - 4, 0.3, 9), CFrame.new(0, H / 2 + 7.1, 6), Color3.fromRGB(200, 165, 120), M.WoodPlanks, { collide = true })
	b.part("Radar", Vector3.new(0.3, 3, 0.3), CFrame.new(0, H / 2 + 8.7, 8), METAL, M.Metal)
	b.part("RadarBar", Vector3.new(3, 0.3, 0.5), CFrame.new(0, H / 2 + 10.2, 8), WHITE, nil, { anim = "Radar", pivot = CFrame.new(0, H / 2 + 10.2, 8) })
	b.propeller(Vector3.new(-2.5, -H / 2 + 0.3, L * 0.47), 1.8)
	b.propeller(Vector3.new(2.5, -H / 2 + 0.3, L * 0.47), 1.8)
	b.part("Pool", Vector3.new(5, 0.4, 5), CFrame.new(0, H / 2 + 0.35, -9), Color3.fromRGB(70, 200, 240), M.Glass, { transparency = 0.2 })
	b.part("Lounger", Vector3.new(2, 0.6, 4), CFrame.new(-4, H / 2 + 0.5, -9), Color3.fromRGB(240, 240, 240), M.Fabric)
	b.part("Lounger", Vector3.new(2, 0.6, 4), CFrame.new(4, H / 2 + 0.5, -9), Color3.fromRGB(240, 240, 240), M.Fabric)
	b.seat("DriverSeat", CFrame.new(0, H / 2 + 0.8, -2.5), true)
	for i, p in ipairs({ { -3, -14 }, { 3, -14 }, { -4, 13 }, { 4, 13 }, { 0, 14 } }) do
		b.seat("Seat" .. i, CFrame.new(p[1], H / 2 + 0.8, p[2]))
	end
end

-- Construit le bateau "boatId" à la position cf (sur l'eau)
function BoatFactory.Build(boatId, cf)
	local cfg = Boats.Get(boatId)
	local model = Instance.new("Model")
	model.Name = cfg.Name
	model:SetAttribute("BoatId", cfg.Id)
	-- on construit à l'origine puis on déplace tout
	Builders[cfg.Id](model)
	model:PivotTo(cf)
	return model
end

return BoatFactory
