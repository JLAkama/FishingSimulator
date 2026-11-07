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

local MAX_FISH = 12
local MIN_DIST, MAX_DIST, DESPAWN = 25, 110, 200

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
	local pos = Vector3.new(rootPos.X + math.cos(a) * d, Settings.SeaLevel - rng:NextNumber(1.8, 3.5), rootPos.Z + math.sin(a) * d)
	if not isDeepWater(pos) then
		return
	end
	local fish = pickFish(Zones.GetAt(pos).Id)
	if not fish then
		return
	end
	local model = Factory.GetFishModel(fish, rng:NextNumber(1.1, 2.2))
	model.Parent = folder
	table.insert(swimmers, {
		Model = model,
		Anim = FishAnimator.new(model, { speed = rng:NextNumber(0.8, 1.3) }),
		Pos = pos,
		Heading = rng:NextNumber(0, math.pi * 2),
		Turn = 0,
		Speed = rng:NextNumber(5, 11),
		Depth = pos.Y,
		NextJump = os.clock() + rng:NextNumber(6, 25),
		JumpT = nil,
	})
end

local function update(dt)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local now = os.clock()
	for i = #swimmers, 1, -1 do
		local s = swimmers[i]
		if (s.Pos - root.Position).Magnitude > DESPAWN or not s.Model.Parent then
			s.Model:Destroy()
			table.remove(swimmers, i)
		else
			-- direction : virages doux aléatoires, demi-tour devant la terre
			s.Turn += rng:NextNumber(-1, 1) * dt * 1.5
			s.Turn = math.clamp(s.Turn, -0.8, 0.8)
			s.Heading += s.Turn * dt
			local dir = Vector3.new(math.cos(s.Heading), 0, math.sin(s.Heading))
			if rng:NextNumber() < dt * 2 and not isDeepWater(s.Pos + dir * 8) then
				s.Heading += math.pi
				dir = -dir
			end
			local pos = s.Pos + dir * s.Speed * dt
			local y = s.Depth + math.sin(now * 1.3 + i) * 0.3
			local pitch = 0
			-- saut hors de l'eau
			if not s.JumpT and now > s.NextJump then
				s.JumpT = 0
				s.Anim:Attack(0.6)
				Effects.Splash(Vector3.new(pos.X, Settings.SeaLevel, pos.Z), 5)
			end
			if s.JumpT then
				s.JumpT += dt
				local k = s.JumpT / 1.1
				if k >= 1 then
					s.JumpT = nil
					s.NextJump = now + rng:NextNumber(8, 30)
					Effects.Splash(Vector3.new(pos.X, Settings.SeaLevel, pos.Z), 6)
				else
					y = s.Depth + math.sin(k * math.pi) * 9
					pitch = math.cos(k * math.pi) * 0.9
					pos += dir * s.Speed * dt * 1.5
				end
			end
			s.Pos = Vector3.new(pos.X, y, pos.Z)
			local cf = CFrame.lookAt(s.Pos, s.Pos + dir) * CFrame.Angles(pitch, 0, 0)
			s.Anim:Step(dt, cf)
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
			task.wait(0.8)
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if root and #swimmers < MAX_FISH and ReplicatedStorage:GetAttribute("MapReady") then
				spawnOne(root.Position)
			end
		end
	end)
end

return AmbientFish
