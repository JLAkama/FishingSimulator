-- Poissons d'ambiance : ils nagent sous la surface autour du joueur (espèces de la zone)
-- et sautent hors de l'eau de temps en temps. Purement visuel, côté client.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Settings = require(Shared.Config.Settings)
local Zones = require(Shared.Config.Zones)
local Fish = require(Shared.Config.Fish)
local Rarities = require(Shared.Config.Rarities)
local Factory = require(Shared.Util.FishModelFactory)
local FishAnimator = require(Shared.Util.FishAnimator)

local Effects = require(script.Parent.Effects)

local AmbientFish = {}

local MAX_FISH = 70
local MIN_DIST, MAX_DIST, DESPAWN = 14, 160, 230
local frame = 0

local player = Players.LocalPlayer
local rng = Random.new()
local swimmers = {}
local folder

local waterParams = RaycastParams.new()
waterParams.FilterType = Enum.RaycastFilterType.Include
waterParams.FilterDescendantsInstances = { workspace.Terrain }
waterParams.IgnoreWater = false

local function isDeepWater(pos)
	local r = workspace:Raycast(Vector3.new(pos.X, Settings.SeaLevel + 20, pos.Z), Vector3.new(0, -40, 0), waterParams)
	if not r or r.Material ~= Enum.Material.Water then
		return false
	end
	-- vérifie qu'il y a du fond assez loin (pas une plage)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { workspace.Terrain }
	params.IgnoreWater = true
	local floor = workspace:Raycast(Vector3.new(pos.X, Settings.SeaLevel - 0.5, pos.Z), Vector3.new(0, -12, 0), params)
	return floor == nil
end

-- Espèce au hasard dans la zone (les communs sont plus fréquents)
local function pickFish(zoneId)
	local list = Fish.ByZone[zoneId]
	if not list or #list == 0 then
		return nil
	end
	local total = 0
	for _, f in ipairs(list) do
		total += Rarities.Get(f.Rarity).Weight ^ 0.6
	end
	local roll = rng:NextNumber() * total
	for _, f in ipairs(list) do
		roll -= Rarities.Get(f.Rarity).Weight ^ 0.6
		if roll <= 0 then
			return f
		end
	end
	return list[1]
end

local function spawnOne(rootPos)
	local a = rng:NextNumber(0, math.pi * 2)
	local d = rng:NextNumber(MIN_DIST, MAX_DIST)
	local pos = Vector3.new(rootPos.X + math.cos(a) * d, Settings.SeaLevel - rng:NextNumber(1.8, 4), rootPos.Z + math.sin(a) * d)
	if not isDeepWater(pos) then
		return
	end
	local fish = pickFish(Zones.GetAt(pos).Id)
	if not fish then
		return
	end
	-- les poissons communs nagent souvent en banc (3 à 6), les plus rares seuls
	local rarity = Rarities.Get(fish.Rarity)
	local count = (rarity.Rank <= 2 and rng:NextNumber() < 0.75) and rng:NextInteger(4, 8) or (rarity.Rank <= 3 and rng:NextInteger(1, 3) or 1)
	local school = {
		Heading = rng:NextNumber(0, math.pi * 2),
		Turn = 0,
		Speed = rng:NextNumber(5, 11),
		Leader = nil,
	}
	local scale = count > 1 and rng:NextNumber(0.9, 1.4) or rng:NextNumber(1.2, 2.3)
	for k = 1, count do
		local offset = k == 1 and Vector3.zero or Vector3.new(rng:NextNumber(-4, 4), rng:NextNumber(-1, 0.6), rng:NextNumber(-4, 4))
		local model = Factory.GetFishModel(fish, scale * rng:NextNumber(0.85, 1.1))
		model.Parent = folder
		local s = {
			Model = model,
			Anim = FishAnimator.new(model, { speed = rng:NextNumber(0.9, 1.3) }),
			Pos = pos + offset,
			Offset = offset,
			School = school,
			Depth = pos.Y + offset.Y,
			NextJump = os.clock() + rng:NextNumber(8, 35),
			JumpT = nil,
		}
		school.Leader = school.Leader or s
		table.insert(swimmers, s)
	end
end

local function update(dt)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local now = os.clock()
	frame += 1
	-- direction de chaque banc (calculée une fois par banc, sur son meneur)
	for _, s in ipairs(swimmers) do
		local school = s.School
		if school.Leader == s or not (school.Leader and school.Leader.Model.Parent) then
			school.Leader = s
			school.Turn = math.clamp(school.Turn + rng:NextNumber(-1, 1) * dt * 1.5, -0.8, 0.8)
			school.Heading += school.Turn * dt
			local dir = Vector3.new(math.cos(school.Heading), 0, math.sin(school.Heading))
			if rng:NextNumber() < dt * 2 and not isDeepWater(s.Pos + dir * 10) then
				school.Heading += math.pi
			end
		end
	end
	for i = #swimmers, 1, -1 do
		local s = swimmers[i]
		if (s.Pos - root.Position).Magnitude > DESPAWN or not s.Model.Parent then
			s.Model:Destroy()
			table.remove(swimmers, i)
		else
			local school = s.School
			local dir = Vector3.new(math.cos(school.Heading), 0, math.sin(school.Heading))
			local pos
			if school.Leader ~= s and school.Leader then
				-- suit le meneur en gardant sa place dans le banc
				local target = school.Leader.Pos + s.Offset
				local delta = Vector3.new(target.X - s.Pos.X, 0, target.Z - s.Pos.Z)
				pos = s.Pos + dir * school.Speed * dt + delta * math.min(1, dt * 2)
			else
				pos = s.Pos + dir * school.Speed * dt
			end
			local y = s.Depth + math.sin(now * 1.3 + i) * 0.3
			local pitch = 0
			-- saut hors de l'eau (seulement les poissons seuls ou meneurs)
			if school.Leader == s and not s.JumpT and now > s.NextJump then
				s.JumpT = 0
				s.Anim:Attack(0.6)
				Effects.Splash(Vector3.new(pos.X, Settings.SeaLevel, pos.Z), 5)
			end
			if s.JumpT then
				s.JumpT += dt
				local k = s.JumpT / 1.1
				if k >= 1 then
					s.JumpT = nil
					s.NextJump = now + rng:NextNumber(8, 35)
					Effects.Splash(Vector3.new(pos.X, Settings.SeaLevel, pos.Z), 6)
				else
					y = s.Depth + math.sin(k * math.pi) * 9
					pitch = math.cos(k * math.pi) * 0.9
					pos += dir * school.Speed * dt * 1.5
				end
			end
			s.Pos = Vector3.new(pos.X, y, pos.Z)
			-- animation complète de près, une image sur trois de loin (performances)
			s.AnimAcc = (s.AnimAcc or 0) + dt
			local camPos = workspace.CurrentCamera and workspace.CurrentCamera.CFrame.Position or root.Position
			local far = (s.Pos - camPos).Magnitude > 70
			if not far or frame % 3 == i % 3 then
				s.Anim:Step(s.AnimAcc, CFrame.lookAt(s.Pos, s.Pos + dir) * CFrame.Angles(pitch, 0, 0))
				s.AnimAcc = 0
			end
		end
	end
end

function AmbientFish.Init()
	folder = Instance.new("Folder")
	folder.Name = "AmbientFish"
	folder.Parent = workspace
	RunService.RenderStepped:Connect(update)
	task.spawn(function()
		while true do
			task.wait(0.2)
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if root and #swimmers < MAX_FISH and ReplicatedStorage:GetAttribute("MapReady") then
				for _ = 1, 3 do
					if #swimmers < MAX_FISH then
						spawnOne(root.Position)
					end
				end
			end
		end
	end)
end

return AmbientFish
