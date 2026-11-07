-- Bateaux : achat / équipement (via ShopService), apparition aux pontons, conduite
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Boats = require(Shared.Config.Boats)
local Settings = require(Shared.Config.Settings)
local Remotes = require(Shared.Remotes)

local DataService = require(script.Parent.DataService)
local Notifier = require(script.Parent.Notifier)
local MapBuilder = require(script.Parent.Parent.World.MapBuilder)
local BoatFactory = require(script.Parent.Parent.World.BoatFactory)

local BoatService = {}

local POST_RANGE = 70
local COOLDOWN = 4

local folder
local active = {} -- [player] = model
local lastSpawn = {}

local function despawn(player)
	local boat = active[player]
	active[player] = nil
	if boat then
		boat:Destroy()
	end
end

local function stop(hull)
	local drive, steer = hull:FindFirstChild("Drive"), hull:FindFirstChild("Steer")
	if drive then
		drive.PlaneVelocity = Vector2.zero
	end
	if steer then
		steer.AngularVelocity = Vector3.zero
	end
end

local function nearestPost(position)
	local best, bestDist = nil, POST_RANGE
	for _, post in ipairs(MapBuilder.Points.BoatPosts) do
		local d = (post.Position - position).Magnitude
		if d < bestDist then
			best, bestDist = post, d
		end
	end
	return best
end

local waterParams = RaycastParams.new()
waterParams.FilterType = Enum.RaycastFilterType.Include
waterParams.FilterDescendantsInstances = { workspace.Terrain }
waterParams.IgnoreWater = false

-- Si le joueur est dans l'eau (ou juste à sa surface), renvoie un point d'apparition sous lui
local function waterSpawn(root)
	if root.Position.Y > Settings.SeaLevel + 3 then
		return nil -- sur un ponton, un bateau ou la terre ferme
	end
	local hit = workspace:Raycast(root.Position + Vector3.new(0, 6, 0), Vector3.new(0, -20, 0), waterParams)
	if not hit or hit.Material ~= Enum.Material.Water then
		return nil
	end
	local look = root.CFrame.LookVector
	local dir = Vector3.new(look.X, 0, look.Z)
	dir = dir.Magnitude > 0.01 and dir.Unit or Vector3.new(0, 0, -1)
	return { Spawn = Vector3.new(root.Position.X, Settings.SeaLevel, root.Position.Z), Dir = dir }
end

function BoatService.Spawn(player, post)
	local data = DataService.Get(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not data or not root or not humanoid or humanoid.Health <= 0 then
		return { ok = false, msg = "Personnage introuvable" }
	end
	-- dans l'eau (en train de nager) : le bateau apparaît directement sous le joueur
	post = post or waterSpawn(root) or nearestPost(root.Position)
	if not post then
		return { ok = false, msg = "Nage dans l'eau ou va sur un ponton 🚤 pour appeler ton bateau" }
	end
	if lastSpawn[player] and os.clock() - lastSpawn[player] < COOLDOWN then
		return { ok = false, msg = "Attends un peu..." }
	end
	lastSpawn[player] = os.clock()

	despawn(player)
	local cfg = Boats.Get(data.EquippedBoat)
	local spawnPos = Vector3.new(post.Spawn.X, Settings.SeaLevel + 1.5, post.Spawn.Z)
	local boat = BoatFactory.Build(cfg.Id, CFrame.lookAt(spawnPos, spawnPos + post.Dir))
	boat.Name = player.Name .. "_" .. cfg.Id
	boat:SetAttribute("BoatOwner", player.UserId)
	local seat = boat:FindFirstChild("DriverSeat")
	seat:SetAttribute("BoatOwner", player.UserId)
	boat.Parent = folder
	active[player] = boat

	local hull = boat.PrimaryPart
	hull:SetNetworkOwner(nil)
	seat:GetPropertyChangedSignal("Occupant"):Connect(function()
		local occupant = seat.Occupant
		if occupant then
			local driver = Players:GetPlayerFromCharacter(occupant.Parent)
			if driver ~= player then
				occupant.Sit = false
				if driver then
					Notifier.Send(driver, "Ce n'est pas ton bateau ! Prends une place passager.", "error")
				end
				return
			end
			pcall(function()
				hull:SetNetworkOwner(player)
			end)
		else
			stop(hull)
			pcall(function()
				hull:SetNetworkOwner(nil)
			end)
		end
	end)

	-- le joueur est placé directement à la barre
	task.delay(0.2, function()
		if seat.Parent and humanoid.Parent and humanoid.Health > 0 then
			pcall(function()
				player:RequestStreamAroundAsync(spawnPos, 5)
			end)
			seat:Sit(humanoid)
		end
	end)
	return { ok = true, msg = cfg.Name .. " prêt ! (Z/Q/S/D ou W/A/S/D pour naviguer, Espace pour descendre)" }
end

function BoatService.Init()
	folder = Instance.new("Folder")
	folder.Name = "Boats"
	folder.Parent = workspace

	Remotes.Get("SpawnBoat").OnServerInvoke = function(player)
		return BoatService.Spawn(player)
	end

	-- panneaux "Appeler mon bateau" des pontons
	for _, post in ipairs(MapBuilder.Points.BoatPosts) do
		if post.Prompt then
			post.Prompt.Triggered:Connect(function(player)
				local res = BoatService.Spawn(player, post)
				if res.msg then
					Notifier.Send(player, res.msg, res.ok and "success" or "error")
				end
			end)
		end
	end

	Players.PlayerRemoving:Connect(function(player)
		despawn(player)
		lastSpawn[player] = nil
	end)

	-- bateaux sans conducteur : léger balancement sur les vagues (côté serveur)
	task.spawn(function()
		while true do
			task.wait(0.15)
			local t = os.clock()
			for _, boat in pairs(active) do
				local hull = boat.PrimaryPart
				local seat = boat:FindFirstChild("DriverSeat")
				local keep = hull and hull:FindFirstChild("KeepUpright")
				if keep and seat and not seat.Occupant then
					local phase = boat:GetAttribute("BoatOwner") or 0
					local look = hull.CFrame.LookVector
					local flat = Vector3.new(look.X, 0, look.Z)
					local yaw = CFrame.lookAt(Vector3.zero, flat.Magnitude > 0.01 and flat.Unit or Vector3.new(0, 0, -1))
					local roll = math.sin(t * 1.1 + phase) * 0.05
					local pitch = math.sin(t * 0.8 + phase * 0.5) * 0.035
					keep.PrimaryAxis = yaw:VectorToWorldSpace(CFrame.Angles(pitch, 0, roll).UpVector)
				end
			end
		end
	end)
end

return BoatService
