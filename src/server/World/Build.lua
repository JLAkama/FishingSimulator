-- Outils de construction partagés par tous les modules de la carte
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Settings = require(ReplicatedStorage:WaitForChild("Shared").Config.Settings)

local Build = {}

local Terrain = workspace.Terrain
Build.SEA = Settings.SeaLevel
Build.TOP = Settings.LandTop
Build.rng = Random.new(2024)
local rng = Build.rng

Build.Colors = {
	Wood = Color3.fromRGB(125, 85, 50),
	DarkWood = Color3.fromRGB(80, 55, 35),
	LightWood = Color3.fromRGB(175, 135, 85),
	Stone = Color3.fromRGB(150, 150, 150),
	DarkStone = Color3.fromRGB(95, 95, 100),
	Plaster = Color3.fromRGB(240, 230, 205),
	RoofRed = Color3.fromRGB(180, 70, 55),
	RoofBlue = Color3.fromRGB(60, 95, 160),
	Leaf = Color3.fromRGB(70, 155, 60),
	DarkLeaf = Color3.fromRGB(45, 115, 45),
	Glass = Color3.fromRGB(170, 215, 240),
	Iron = Color3.fromRGB(60, 60, 65),
	Gold = Color3.fromRGB(255, 200, 60),
	Rope = Color3.fromRGB(190, 165, 110),
}

function Build.R(a, b)
	return rng:NextNumber(a, b)
end

function Build.RI(a, b)
	return rng:NextInteger(a, b)
end

function Build.Pick(list)
	return list[rng:NextInteger(1, #list)]
end

---------------------------------------------------------------- parts
function Build.Part(parent, props)
	local p = Instance.new(props.Class or "Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if props.Shape then
		p.Shape = props.Shape
	end
	for k, v in pairs(props) do
		if k ~= "Class" and k ~= "Shape" then
			p[k] = v
		end
	end
	p.Parent = parent
	return p
end

function Build.Box(parent, size, cf, color, material, extra)
	local props = extra or {}
	props.Size, props.CFrame, props.Color = size, cf, color
	props.Material = material or Enum.Material.SmoothPlastic
	return Build.Part(parent, props)
end

function Build.Ball(parent, d, pos, color, material, extra)
	local props = extra or {}
	props.Shape = Enum.PartType.Ball
	props.Size = Vector3.new(d, d, d)
	props.CFrame = typeof(pos) == "CFrame" and pos or CFrame.new(pos)
	props.Color = color
	props.Material = material or Enum.Material.SmoothPlastic
	return Build.Part(parent, props)
end

-- Cylindre selon l'axe X de cf
function Build.Cyl(parent, length, d, cf, color, material, extra)
	local props = extra or {}
	props.Shape = Enum.PartType.Cylinder
	props.Size = Vector3.new(length, d, d)
	props.CFrame = cf
	props.Color = color
	props.Material = material or Enum.Material.SmoothPlastic
	return Build.Part(parent, props)
end

-- Cylindre vertical centré sur pos
function Build.VCyl(parent, height, d, pos, color, material, extra)
	return Build.Cyl(parent, height, d, CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)), color, material, extra)
end

-- Cylindre entre deux points
function Build.CylBetween(parent, a, b, d, color, material, extra)
	local len = (b - a).Magnitude
	if len < 0.05 then
		return nil
	end
	return Build.Cyl(parent, len, d, CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.rad(90), 0), color, material, extra)
end

-- Poutre (bloc) entre deux points
function Build.BeamBetween(parent, a, b, w, h, color, material, extra)
	local len = (b - a).Magnitude
	if len < 0.05 then
		return nil
	end
	return Build.Box(parent, Vector3.new(w, h, len), CFrame.lookAt((a + b) / 2, b), color, material, extra)
end

function Build.Model(name, parent)
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent
	return m
end

function Build.Folder(name, parent)
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end

---------------------------------------------------------------- effets
function Build.Light(part, color, range, brightness, shadows)
	local l = Instance.new("PointLight")
	l.Color = color or Color3.fromRGB(255, 200, 120)
	l.Range = range or 14
	l.Brightness = brightness or 1.5
	l.Shadows = shadows or false
	l.Parent = part
	return l
end

function Build.Fire(part, size, heat, color, secondary)
	local f = Instance.new("Fire")
	f.Size = size or 5
	f.Heat = heat or 8
	if color then
		f.Color = color
		f.SecondaryColor = secondary or color
	end
	f.Parent = part
	return f
end

function Build.Smoke(part, size, opacity, color, rise)
	local s = Instance.new("Smoke")
	s.Size = size or 5
	s.Opacity = opacity or 0.15
	s.Color = color or Color3.fromRGB(200, 200, 200)
	s.RiseVelocity = rise or 3
	s.Parent = part
	return s
end

-- Particules lumineuses (lucioles, braises, bulles...)
function Build.Particles(part, opts)
	local e = Instance.new("ParticleEmitter")
	e.Texture = opts.Texture or "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(opts.Color or Color3.new(1, 1, 0.6))
	e.LightEmission = opts.LightEmission or 1
	e.Size = NumberSequence.new(opts.Size or 0.3)
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.1), NumberSequenceKeypoint.new(0.8, 0.2), NumberSequenceKeypoint.new(1, 1) })
	e.Rate = opts.Rate or 5
	e.Lifetime = NumberRange.new(opts.Life or 3, (opts.Life or 3) * 1.6)
	e.Speed = NumberRange.new(opts.Speed or 1, (opts.Speed or 1) * 2)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Acceleration = opts.Acceleration or Vector3.new(0, 0.3, 0)
	e.Drag = opts.Drag or 1
	e.Parent = part
	return e
end

-- Zone invisible qui émet des particules
function Build.Emitter(parent, pos, size, opts)
	local p = Build.Box(parent, size, CFrame.new(pos), Color3.new(), nil, { Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false, Name = "Emitter" })
	Build.Particles(p, opts)
	return p
end

---------------------------------------------------------------- textes
function Build.Label(part, text, color, offset, maxDistance, size)
	local gui = Instance.new("BillboardGui")
	gui.Size = size or UDim2.fromOffset(280, 54)
	gui.StudsOffset = offset or Vector3.new(0, 4, 0)
	gui.MaxDistance = maxDistance or 150
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.TextColor3 = color or Color3.new(1, 1, 1)
	t.TextStrokeTransparency = 0.2
	t.Text = text
	t.Parent = gui
	gui.Parent = part
	return gui
end

-- Texte peint sur une face d'une part (enseignes)
function Build.Sign(part, face, text, color, font)
	local gui = Instance.new("SurfaceGui")
	gui.Face = face or Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = font or Enum.Font.FredokaOne
	t.TextScaled = true
	t.TextColor3 = color or Color3.fromRGB(255, 240, 200)
	t.TextStrokeTransparency = 0.3
	t.Text = text
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0.05, 0)
	pad.PaddingRight = UDim.new(0.05, 0)
	pad.Parent = t
	t.Parent = gui
	gui.Parent = part
	return gui
end

---------------------------------------------------------------- terrain
local landParams = RaycastParams.new()
landParams.FilterType = Enum.RaycastFilterType.Include
landParams.FilterDescendantsInstances = { Terrain }
landParams.IgnoreWater = true

local waterParams = RaycastParams.new()
waterParams.FilterType = Enum.RaycastFilterType.Include
waterParams.FilterDescendantsInstances = { Terrain }
waterParams.IgnoreWater = false

-- Hauteur du sol (terrain) en x, z
function Build.Ground(x, z)
	local r = workspace:Raycast(Vector3.new(x, 400, z), Vector3.new(0, -500, 0), landParams)
	if r then
		return r.Position.Y, r.Material
	end
	return Build.SEA - 30, Enum.Material.Air
end

-- Vrai si le point est sur la terre ferme (pas dans l'eau)
function Build.IsLand(x, z, minHeight)
	local r = workspace:Raycast(Vector3.new(x, 400, z), Vector3.new(0, -500, 0), waterParams)
	return r ~= nil and r.Material ~= Enum.Material.Water and r.Position.Y > (minHeight or Build.SEA + 1.5)
end

-- Cherche la côte en partant du centre dans une direction
function Build.FindShore(center, dir, fromDist, toDist)
	for d = fromDist, toDist, 4 do
		local p = center + dir * d
		if not Build.IsLand(p.X, p.Z, Build.SEA + 0.5) then
			return d
		end
	end
	return toDist
end

-- Aplatit le terrain autour de pos (sol à la hauteur pos.Y) avant de construire un bâtiment
function Build.Flatten(pos, width, depth)
	local _, mat = Build.Ground(pos.X, pos.Z)
	if mat == Enum.Material.Air or mat == Enum.Material.Water then
		mat = Enum.Material.Ground
	end
	local s = math.max(width, depth)
	Terrain:FillBlock(CFrame.new(pos.X, pos.Y - 5, pos.Z), Vector3.new(s, 10, s), mat)
	Terrain:FillBlock(CFrame.new(pos.X, pos.Y + 24, pos.Z), Vector3.new(s, 48, s), Enum.Material.Air)
	-- bord en pente douce
	Terrain:FillBlock(CFrame.new(pos.X, pos.Y - 7, pos.Z), Vector3.new(s + 12, 10, s + 12), mat)
end

---------------------------------------------------------------- placement
local reserved = {}

-- Réserve une zone circulaire (pas de décor aléatoire dedans)
function Build.Reserve(pos, radius)
	table.insert(reserved, { X = pos.X, Z = pos.Z, R = radius })
end

function Build.IsFree(x, z)
	for _, r in ipairs(reserved) do
		local dx, dz = x - r.X, z - r.Z
		if dx * dx + dz * dz < r.R * r.R then
			return false
		end
	end
	return true
end

-- Point aléatoire libre sur la terre d'une île
function Build.RandomLand(center, minD, maxD, tries)
	for _ = 1, tries or 12 do
		local a = rng:NextNumber(0, math.pi * 2)
		local d = math.sqrt(rng:NextNumber((minD / maxD) ^ 2, 1)) * maxD
		local x, z = center.X + math.cos(a) * d, center.Z + math.sin(a) * d
		if Build.IsFree(x, z) and Build.IsLand(x, z) then
			return x, z
		end
	end
	return nil
end

-- Repère posé au sol, orienté vers "faceTo"
function Build.GroundCF(x, z, faceTo)
	local y = Build.Ground(x, z)
	local pos = Vector3.new(x, y, z)
	if faceTo then
		return CFrame.lookAt(pos, Vector3.new(faceTo.X, y, faceTo.Z))
	end
	return CFrame.new(pos) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0)
end

return Build
