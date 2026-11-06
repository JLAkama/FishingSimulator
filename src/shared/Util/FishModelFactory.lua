--[[
	Modèles 3D des poissons.

	1) Si un modèle importé depuis Blender existe dans
	   ReplicatedStorage.Assets.FishModels.<FishId>, il est utilisé.
	   Les pièces nommées "Role__RRGGBB__Material__n" (convention du script
	   blender/generate_fish.py) sont recolorées automatiquement.
	2) Sinon, un modèle de secours est construit avec des Parts
	   (forme + décor selon le Style du poisson : cristal, lave, feuilles, engrenages...).
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Factory = {}

local rng = Random.new()

local function darker(color, f)
	f = f or 0.6
	return Color3.new(color.R * f, color.G * f, color.B * f)
end

local function lighter(color, f)
	f = f or 0.5
	return color:Lerp(Color3.new(1, 1, 1), f)
end

local function part(model, name, size, cf, color, material, class)
	local p = Instance.new(class or "Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.Massless = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = model
	return p
end

local function ellipsoid(model, name, size, cf, color, material)
	local p = part(model, name, size, cf, color, material)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = p
	return p
end

local function ball(model, name, d, pos, color, material)
	local p = part(model, name, Vector3.new(d, d, d), CFrame.new(pos), color, material)
	p.Shape = Enum.PartType.Ball
	return p
end

local function cylinder(model, name, length, d, cf, color, material)
	-- cylindre orienté selon l'axe X de cf
	local p = part(model, name, Vector3.new(length, d, d), cf, color, material)
	p.Shape = Enum.PartType.Cylinder
	return p
end

local SHAPES = {
	normal = Vector3.new(0.9, 1.5, 3),
	long = Vector3.new(0.8, 1.1, 4),
	round = Vector3.new(1.4, 2, 2.4),
	flat = Vector3.new(1.6, 0.9, 3),
	octopus = Vector3.new(2, 2.2, 2),
	machine = Vector3.new(1.2, 1.2, 3.4),
}

---------------------------------------------------------------- décors par style
local Styles = {}

Styles.crystal = function(m, size, color)
	for i = 1, 6 do
		local h = rng:NextNumber(0.5, 1.2)
		local z = rng:NextNumber(-size.Z * 0.35, size.Z * 0.3)
		local cf = CFrame.new(rng:NextNumber(-0.2, 0.2), size.Y * 0.4 + h * 0.3, z)
			* CFrame.Angles(rng:NextNumber(-0.5, 0.5), rng:NextNumber(0, 3), rng:NextNumber(-0.5, 0.5))
		local p = part(m, "Crystal" .. i, Vector3.new(0.3, h, 0.3), cf, lighter(color, 0.3), Enum.Material.Glass)
		p.Transparency = 0.15
	end
	ball(m, "Gem", 0.45, Vector3.new(size.X * 0.45, 0, 0), darker(color, 0.7), Enum.Material.Neon)
end

Styles.ice = function(m, size, color)
	for i = 1, 5 do
		local z = -size.Z * 0.35 + (i - 1) * size.Z * 0.17
		part(m, "IceSpike" .. i, Vector3.new(0.15, 0.8, 0.3), CFrame.new(0, size.Y * 0.45 + 0.3, z) * CFrame.Angles(math.rad(-25), 0, 0), lighter(color, 0.4), Enum.Material.Ice)
	end
end

Styles.lava = function(m, size, color)
	m.Body.Material = Enum.Material.Basalt
	for i = 1, 5 do
		local z = rng:NextNumber(-size.Z * 0.35, size.Z * 0.35)
		part(m, "Crack" .. i, Vector3.new(size.X * 1.02, 0.08, 0.12), CFrame.new(0, rng:NextNumber(-0.3, 0.3), z) * CFrame.Angles(0, 0, rng:NextNumber(-0.6, 0.6)), Color3.fromRGB(255, 110, 20), Enum.Material.Neon)
	end
	for _, eye in ipairs({ m:FindFirstChild("EyeL"), m:FindFirstChild("EyeR") }) do
		eye.Color = Color3.fromRGB(255, 230, 60)
		eye.Material = Enum.Material.Neon
	end
end

Styles.fire = function(m, size, color)
	local fire = Instance.new("Fire")
	fire.Size = 4
	fire.Heat = 6
	fire.Color = Color3.fromRGB(255, 140, 30)
	fire.SecondaryColor = Color3.fromRGB(255, 40, 0)
	fire.Parent = m.Body
	for _, n in ipairs({ "TailTop", "TailBottom", "Dorsal" }) do
		local p = m:FindFirstChild(n)
		if p then
			p.Material = Enum.Material.Neon
			p.Color = Color3.fromRGB(255, 170, 40)
		end
	end
end

Styles.forest = function(m, size, color)
	m.Body.Material = Enum.Material.Wood
	for i = 1, 6 do
		local cf = CFrame.new(rng:NextNumber(-0.3, 0.3), size.Y * 0.35, rng:NextNumber(-size.Z * 0.3, size.Z * 0.4))
			* CFrame.Angles(rng:NextNumber(-0.8, 0.8), rng:NextNumber(0, 3), rng:NextNumber(-0.8, 0.8))
		part(m, "Leaf" .. i, Vector3.new(0.6, 0.06, 0.35), cf, Color3.fromRGB(80, 170, 60), Enum.Material.Grass)
	end
	part(m, "Moss", Vector3.new(size.X * 0.8, 0.15, size.Z * 0.5), CFrame.new(0, size.Y * 0.45, 0), Color3.fromRGB(90, 140, 50), Enum.Material.Grass)
end

Styles.toxic = function(m, size, color)
	for i = 1, 5 do
		ball(m, "Blob" .. i, rng:NextNumber(0.25, 0.5), Vector3.new(rng:NextNumber(-0.2, 0.2), size.Y * 0.42, rng:NextNumber(-size.Z * 0.3, size.Z * 0.3)), Color3.fromRGB(120, 255, 60), Enum.Material.Neon)
	end
	local smoke = Instance.new("Smoke")
	smoke.Color = Color3.fromRGB(100, 220, 60)
	smoke.Opacity = 0.15
	smoke.Size = 2
	smoke.RiseVelocity = 1
	smoke.Parent = m.Body
end

Styles.steampunk = function(m, size, color)
	m.Body.Material = Enum.Material.CorrodedMetal
	cylinder(m, "Chimney", 0.9, 0.35, CFrame.new(0, size.Y * 0.6, -size.Z * 0.1) * CFrame.Angles(0, 0, math.rad(90)), darker(color, 0.8), Enum.Material.Metal)
	for i, z in ipairs({ -0.15, 0.2 }) do
		cylinder(m, "Gear" .. i, 0.15, 0.9, CFrame.new(size.X * 0.55, -0.1, z * size.Z), Color3.fromRGB(190, 140, 60), Enum.Material.Metal)
	end
	ball(m, "Porthole", 0.5, Vector3.new(size.X * 0.5, 0.15, -size.Z * 0.25), Color3.fromRGB(120, 200, 230), Enum.Material.Glass)
	for i = 0, 2 do
		part(m, "Propeller" .. i, Vector3.new(0.1, 1.2, 0.3), CFrame.new(0, 0, size.Z * 0.62) * CFrame.Angles(0, 0, math.rad(i * 60)), Color3.fromRGB(180, 120, 60), Enum.Material.Metal)
	end
end

Styles.space = function(m, size, color)
	m.Body.Material = Enum.Material.Neon
	m.Body.Color = darker(color, 0.8)
	local sparkle = Instance.new("ParticleEmitter")
	sparkle.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sparkle.Rate = 8
	sparkle.Lifetime = NumberRange.new(0.8, 1.5)
	sparkle.Speed = NumberRange.new(0.2, 0.6)
	sparkle.Size = NumberSequence.new(0.25)
	sparkle.Color = ColorSequence.new(Color3.new(1, 1, 1))
	sparkle.Parent = m.Body
	local light = Instance.new("PointLight")
	light.Color = lighter(color, 0.3)
	light.Range = 8
	light.Parent = m.Body
end

Styles.storm = function(m, size, color)
	for i = 1, 4 do
		part(m, "Bolt" .. i, Vector3.new(0.08, 0.08, rng:NextNumber(0.6, 1.4)), CFrame.new(rng:NextNumber(-0.5, 0.5), rng:NextNumber(-0.4, 0.4), rng:NextNumber(-1, 1)) * CFrame.Angles(rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), 0), i % 2 == 0 and Color3.fromRGB(255, 240, 80) or Color3.fromRGB(90, 220, 255), Enum.Material.Neon)
	end
	for i = 1, 4 do
		ball(m, "Cloud" .. i, rng:NextNumber(0.6, 1), Vector3.new(rng:NextNumber(-0.4, 0.4), size.Y * 0.4, rng:NextNumber(-1, 1.5)), Color3.fromRGB(110, 115, 130))
	end
end

Styles.electric = function(m, size, color)
	for i = 1, 5 do
		local z = -size.Z * 0.35 + (i - 1) * size.Z * 0.18
		part(m, "Circuit" .. i, Vector3.new(size.X * 1.04, size.Y * 0.8, 0.08), CFrame.new(0, 0, z), Color3.fromRGB(60, 220, 255), Enum.Material.Neon)
	end
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(60, 220, 255)
	light.Parent = m.Body
end

Styles.candy = function(m, size, color)
	m.Body.Color = Color3.fromRGB(255, 240, 240)
	for i = 1, 3 do
		local z = -size.Z * 0.25 + (i - 1) * size.Z * 0.25
		part(m, "Stripe" .. i, Vector3.new(size.X * 1.04, size.Y * 0.85, 0.25), CFrame.new(0, 0, z), Color3.fromRGB(230, 30, 50))
	end
	local sprinkles = { Color3.fromRGB(80, 200, 255), Color3.fromRGB(255, 220, 60), Color3.fromRGB(120, 230, 90), Color3.fromRGB(200, 100, 255) }
	for i = 1, 8 do
		ball(m, "Sprinkle" .. i, 0.18, Vector3.new(rng:NextNumber(-0.3, 0.3), size.Y * 0.42, rng:NextNumber(-1, 1)), sprinkles[i % 4 + 1])
	end
end

Styles.sand = function(m, size, color)
	for i = 1, 6 do
		part(m, "Spine" .. i, Vector3.new(0.08, 0.6, 0.12), CFrame.new(0, size.Y * 0.45 + 0.2, -size.Z * 0.3 + i * 0.25) * CFrame.Angles(math.rad(-20), 0, 0), lighter(color, 0.2))
	end
	for i = 1, 4 do -- queue de scorpion
		ball(m, "Stinger" .. i, 0.35 - i * 0.04, Vector3.new(0, 0.3 + i * 0.35, size.Z * 0.5 + 0.3 - i * 0.15), darker(color, 0.85))
	end
end

Styles.pirate = function(m, size, color)
	part(m, "Bandana", Vector3.new(size.X * 1.05, 0.3, 0.7), CFrame.new(0, size.Y * 0.3, -size.Z * 0.3), Color3.fromRGB(200, 30, 30))
	part(m, "EyePatch", Vector3.new(0.05, 0.35, 0.35), CFrame.new(size.X * 0.42, size.Y * 0.15, -size.Z * 0.35), Color3.new(0, 0, 0))
	for i = 1, 3 do
		part(m, "Stripe" .. i, Vector3.new(size.X * 1.03, size.Y * 0.8, 0.2), CFrame.new(0, 0, -size.Z * 0.05 + i * size.Z * 0.13), Color3.fromRGB(25, 25, 25))
	end
end

Styles.mushroom = function(m, size, color)
	for i = 1, 3 do
		local z = -size.Z * 0.2 + (i - 1) * size.Z * 0.2
		local h = rng:NextNumber(0.4, 0.8)
		part(m, "Stem" .. i, Vector3.new(0.18, h, 0.18), CFrame.new(0, size.Y * 0.45 + h / 2, z), Color3.fromRGB(240, 230, 210))
		ellipsoid(m, "Cap" .. i, Vector3.new(0.8, 0.4, 0.8), CFrame.new(0, size.Y * 0.45 + h, z), Color3.fromRGB(220, 60, 40))
	end
end

Styles.cloud = function(m, size, color)
	m.Body.Color = Color3.fromRGB(200, 230, 255)
	for i = 1, 5 do
		ball(m, "Puff" .. i, rng:NextNumber(0.7, 1.1), Vector3.new(rng:NextNumber(-0.4, 0.4), rng:NextNumber(-0.6, 0.2), size.Z * 0.3 + rng:NextNumber(0, 0.8)), Color3.new(1, 1, 1))
	end
	for _, side in ipairs({ -1, 1 }) do
		part(m, "Wing" .. side, Vector3.new(0.9, 0.08, 0.6), CFrame.new(side * (size.X * 0.5 + 0.3), size.Y * 0.35, -0.1) * CFrame.Angles(0, 0, side * math.rad(30)), Color3.new(1, 1, 1))
	end
end

Styles.skeleton = function(m, size, color)
	m.Body.Transparency = 1
	part(m, "Spine", Vector3.new(0.15, 0.15, size.Z * 0.8), CFrame.new(0, 0, 0.1), color)
	for i = 1, 6 do
		part(m, "Rib" .. i, Vector3.new(size.X * 0.9, size.Y * 0.7, 0.08), CFrame.new(0, 0, -size.Z * 0.15 + i * size.Z * 0.09), color).Transparency = 0.2
	end
	ellipsoid(m, "Skull", Vector3.new(size.X, size.Y * 0.8, size.Z * 0.3), CFrame.new(0, 0, -size.Z * 0.35), color)
end

Styles.rune = function(m, size, color)
	m.Body.Material = Enum.Material.Slate
	for i = 1, 6 do
		local side = i % 2 == 0 and 1 or -1
		part(m, "Rune" .. i, Vector3.new(0.05, 0.25, 0.15), CFrame.new(side * size.X * 0.5, rng:NextNumber(-0.4, 0.4), rng:NextNumber(-1, 1)), Color3.fromRGB(255, 200, 60), Enum.Material.Neon)
	end
end

Styles.coral = function(m, size, color)
	local colors = { Color3.fromRGB(255, 90, 140), Color3.fromRGB(60, 220, 210), Color3.fromRGB(255, 160, 60) }
	for i = 1, 6 do
		local h = rng:NextNumber(0.4, 0.9)
		part(m, "Coral" .. i, Vector3.new(0.12, h, 0.12), CFrame.new(rng:NextNumber(-0.2, 0.2), size.Y * 0.45 + h / 2, rng:NextNumber(-0.8, 0.6)) * CFrame.Angles(rng:NextNumber(-0.5, 0.5), 0, rng:NextNumber(-0.5, 0.5)), colors[i % 3 + 1])
	end
end

Styles.angler = function(m, size, color)
	part(m, "Stalk", Vector3.new(0.08, 0.08, 1.3), CFrame.new(0, size.Y * 0.6, -size.Z * 0.45) * CFrame.Angles(math.rad(35), 0, 0), darker(color))
	local lure = ball(m, "Lure", 0.35, Vector3.new(0, size.Y * 0.85, -size.Z * 0.7), Color3.fromRGB(150, 230, 255), Enum.Material.Neon)
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(150, 230, 255)
	light.Range = 10
	light.Parent = lure
	for i = 1, 4 do
		part(m, "Tooth" .. i, Vector3.new(0.08, 0.3, 0.08), CFrame.new(-0.3 + i * 0.12, -size.Y * 0.1, -size.Z * 0.48), Color3.new(1, 1, 1))
	end
end

Styles.gold = function(m, size, color)
	m.Body.Reflectance = 0.35
	local sparkles = Instance.new("Sparkles")
	sparkles.SparkleColor = Color3.fromRGB(255, 230, 120)
	sparkles.Parent = m.Body
end

Styles.bubble = function(m, size, color)
	m.Body.Material = Enum.Material.Glass
	m.Body.Transparency = 0.3
	for i = 1, 6 do
		ball(m, "Bubble" .. i, rng:NextNumber(0.15, 0.4), Vector3.new(rng:NextNumber(-0.8, 0.8), rng:NextNumber(0.5, 1.2), rng:NextNumber(-1, 1)), Color3.fromRGB(200, 255, 255), Enum.Material.Glass).Transparency = 0.4
	end
end

Styles.octopus = function(m, size, color)
	for _, n in ipairs({ "TailTop", "TailBottom", "Dorsal", "FinL", "FinR" }) do
		local p = m:FindFirstChild(n)
		if p then
			p:Destroy()
		end
	end
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local start = Vector3.new(0, -size.Y * 0.35, 0) + dir * 0.5
		local finish = start + dir * 1.6 + Vector3.new(0, -0.8, 0)
		local mid = (start + finish) / 2
		local p = part(m, "Tentacle" .. i, Vector3.new(0.3, 0.3, (finish - start).Magnitude), CFrame.lookAt(mid, finish), darker(color, 0.85))
		p.Shape = Enum.PartType.Cylinder
		p.Size = Vector3.new((finish - start).Magnitude, 0.3, 0.3)
		p.CFrame = CFrame.lookAt(mid, finish) * CFrame.Angles(0, math.rad(90), 0)
	end
end

Styles.basic = function() end

---------------------------------------------------------------- construction
-- opts = { Color, Shape, Style, Scale, Name }
function Factory.Build(opts)
	local color = opts.Color or Color3.fromRGB(200, 200, 200)
	local size = SHAPES[opts.Shape] or SHAPES.normal
	local model = Instance.new("Model")
	model.Name = opts.Name or "Fish"

	local bodyMaterial = Enum.Material.SmoothPlastic
	local body
	if opts.Shape == "machine" then
		body = cylinder(model, "Body", size.Z, size.Y, CFrame.Angles(0, math.rad(90), 0), color, Enum.Material.Metal)
	else
		body = ellipsoid(model, "Body", size, CFrame.new(), color, bodyMaterial)
	end
	model.PrimaryPart = body

	-- ventre plus clair
	if opts.Shape ~= "machine" and opts.Shape ~= "octopus" then
		ellipsoid(model, "Belly", size * Vector3.new(0.85, 0.6, 0.85), CFrame.new(0, -size.Y * 0.18, 0), lighter(color, 0.45), bodyMaterial)
	end

	-- queue (deux nageoires en V)
	local finColor = darker(color, 0.75)
	local tailLen = size.Z * 0.3
	part(model, "TailTop", Vector3.new(0.1, size.Y * 0.55, tailLen), CFrame.new(0, size.Y * 0.18, size.Z * 0.5 + tailLen * 0.3) * CFrame.Angles(math.rad(35), 0, 0), finColor)
	part(model, "TailBottom", Vector3.new(0.1, size.Y * 0.55, tailLen), CFrame.new(0, -size.Y * 0.18, size.Z * 0.5 + tailLen * 0.3) * CFrame.Angles(math.rad(-35), 0, 0), finColor)
	-- nageoire dorsale
	part(model, "Dorsal", Vector3.new(0.1, size.Y * 0.4, size.Z * 0.3), CFrame.new(0, size.Y * 0.5, size.Z * 0.05) * CFrame.Angles(math.rad(-20), 0, 0), finColor)
	-- nageoires latérales
	for _, side in ipairs({ -1, 1 }) do
		part(model, side < 0 and "FinL" or "FinR", Vector3.new(0.5, 0.08, 0.35), CFrame.new(side * size.X * 0.5, -size.Y * 0.15, -size.Z * 0.1) * CFrame.Angles(0, 0, side * math.rad(-25)), finColor)
	end
	-- yeux
	for _, side in ipairs({ -1, 1 }) do
		local eyePos = Vector3.new(side * size.X * 0.4, size.Y * 0.15, -size.Z * 0.33)
		ball(model, side < 0 and "EyeWhiteL" or "EyeWhiteR", 0.32, eyePos, Color3.new(1, 1, 1))
		ball(model, side < 0 and "EyeL" or "EyeR", 0.2, eyePos + Vector3.new(side * 0.08, 0, -0.03), Color3.new(0.05, 0.05, 0.05))
	end

	local style = Styles[opts.Style] or Styles.basic
	style(model, size, color)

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

-- Applique couleurs / matériaux selon la convention de nommage Blender : Role__RRGGBB__Material__n
function Factory.Prepare(model)
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanTouch = false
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
	local model
	if asset then
		model = Factory.Prepare(asset:Clone())
		if scale and scale ~= 1 then
			model:ScaleTo(model:GetScale() * scale)
		end
	else
		model = Factory.Build({ Color = fish.Color, Shape = fish.Shape, Style = fish.Style, Scale = scale, Name = fish.Id })
	end
	return model
end

-- Modèle d'un boss (boss = entrée de Config/Bosses)
function Factory.GetBossModel(boss)
	local asset = findAsset("BossModels", boss.Id)
	if asset then
		local model = Factory.Prepare(asset:Clone())
		return model
	end
	return Factory.Build({ Color = boss.Color, Shape = boss.Shape, Style = boss.Style, Scale = boss.Scale, Name = boss.Id })
end

return Factory
