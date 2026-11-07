-- Gestion du lancer, de l'attente de la touche et du mini-jeu
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Rods = require(Shared.Config.Rods)
local Rarities = require(Shared.Config.Rarities)
local Fish = require(Shared.Config.Fish)
local Settings = require(Shared.Config.Settings)
local Remotes = require(Shared.Remotes)

local Notifications = require(script.Parent.Parent.UI.Notifications)
local Minigame = require(script.Parent.Parent.UI.Minigame)
local DataController = require(script.Parent.DataController)
local Effects = require(script.Parent.Effects)
local SoundPlayer = require(script.Parent.SoundPlayer)
local InputMode = require(script.Parent.InputMode)

local FishingController = {}

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local screenGui
local state = "Idle"
local cancelled = false
local savedMovement

local function getRoot()
	local c = player.Character
	return c and c:FindFirstChild("HumanoidRootPart"), c and c:FindFirstChildOfClass("Humanoid")
end

local function freeze(on)
	local _, humanoid = getRoot()
	if not humanoid then
		return
	end
	if on then
		savedMovement = savedMovement or { humanoid.WalkSpeed, humanoid.JumpPower, humanoid.JumpHeight }
		humanoid.WalkSpeed = 0
		humanoid.JumpPower = 0
		humanoid.JumpHeight = 0
	elseif savedMovement then
		humanoid.WalkSpeed, humanoid.JumpPower, humanoid.JumpHeight = table.unpack(savedMovement)
		savedMovement = nil
	end
end

-- Trouve le point d'eau visé :
--   PC          : là où pointe la souris
--   console     : le centre de l'écran (la caméra), sinon devant le personnage
--   mobile      : devant le personnage
local function findWaterTarget(range)
	local root = getRoot()
	if not root then
		return nil
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { player.Character, workspace:FindFirstChild("ClientEffects"), workspace:FindFirstChild("AmbientFish") }
	params.IgnoreWater = false

	local function waterAt(origin, direction)
		local result = workspace:Raycast(origin, direction, params)
		if result and result.Material == Enum.Material.Water then
			local pos = result.Position
			local flat = Vector3.new(pos.X - root.Position.X, 0, pos.Z - root.Position.Z).Magnitude
			return Vector3.new(pos.X, Settings.SeaLevel, pos.Z), flat
		end
		return nil
	end

	-- vise devant le personnage (du plus loin au plus près) jusqu'à trouver de l'eau
	local function aheadTarget(dirSource)
		local look = Vector3.new(dirSource.X, 0, dirSource.Z)
		look = look.Magnitude > 0.01 and look.Unit or Vector3.new(0, 0, -1)
		for d = range * 0.7, 6, -6 do
			local p = root.Position + look * d
			local pos = waterAt(p + Vector3.new(0, 60, 0), Vector3.new(0, -120, 0))
			if pos then
				return pos
			end
		end
		return nil
	end

	if InputMode.IsGamepad() then
		local vp = camera.ViewportSize
		local ray = camera:ViewportPointToRay(vp.X / 2, vp.Y / 2)
		local pos, flat = waterAt(ray.Origin, ray.Direction * 1000)
		if pos and flat <= range then
			return pos
		end
		local ahead = aheadTarget(camera.CFrame.LookVector) or aheadTarget(root.CFrame.LookVector)
		if ahead then
			return ahead
		end
		return nil, "Tourne-toi vers l'eau pour lancer !"
	elseif InputMode.IsTouch() or not UserInputService.MouseEnabled then
		local ahead = aheadTarget(root.CFrame.LookVector)
		if ahead then
			return ahead
		end
		return nil, "Tourne-toi vers l'eau pour lancer !"
	end

	local mouse = UserInputService:GetMouseLocation()
	local ray = camera:ViewportPointToRay(mouse.X, mouse.Y)
	local pos, flat = waterAt(ray.Origin, ray.Direction * 1000)
	if not pos then
		return nil, "Vise l'eau pour lancer !"
	end
	if flat > range then
		return nil, "Trop loin ! (portée " .. range .. ")"
	end
	return pos
end

function FishingController.Cancel()
	if state ~= "Idle" then
		cancelled = true
	end
end

function FishingController.IsBusy()
	return state ~= "Idle"
end

function FishingController.OnActivated(tool)
	if state ~= "Idle" or not DataController.Data then
		return
	end
	local rod = Rods.Get(DataController.Data.EquippedRod)
	local target, err = findWaterTarget(rod.CastRange)
	if not target then
		Notifications.Show(err or "Vise l'eau !", "error")
		return
	end

	state = "Casting"
	cancelled = false
	local ok, res = pcall(function()
		return Remotes.Get("RequestCast"):InvokeServer(target)
	end)
	if not ok or not res or not res.ok then
		Notifications.Show(res and res.msg or "Impossible de lancer", "error")
		state = "Idle"
		return
	end

	freeze(true)
	local bobber = Effects.CastBobber(tool, target)
	state = "Waiting"

	local function isCancelled()
		local _, humanoid = getRoot()
		return cancelled or not tool.Parent or tool.Parent ~= player.Character or not humanoid or humanoid.Health <= 0
	end

	local waited = 0
	while waited < res.BiteDelay do
		if isCancelled() then
			break
		end
		waited += task.wait()
	end

	local success = false
	local reel
	if not isCancelled() then
		local rarity = Rarities.Get(res.Rarity)
		bobber.Bite(rarity and rarity.Color)
		-- ça mord ! gros plouf au bouchon + signal
		SoundPlayer.Play("Bite", { position = target })
		SoundPlayer.Play("BiteAlert")
		state = "Minigame"
		reel = SoundPlayer.Loop("Reel", workspace.CurrentCamera)
		success = Minigame.Run(res.Params, res.Rarity, isCancelled)
	end
	if reel then
		reel:Destroy()
	end

	local okFinish, result = pcall(function()
		return Remotes.Get("FinishCatch"):InvokeServer(res.Token, success)
	end)
	bobber.Cleanup()
	freeze(false)

	if okFinish and result and result.ok and result.Caught then
		Effects.ShowCatch(target, result.FishId, result.Weight)
		Effects.CatchCard(screenGui, result)
		-- le poisson jaillit de l'eau + jingle (plus de notes pour les poissons rares)
		SoundPlayer.Play("Catch", { position = target })
		local fish = Fish.Get(result.FishId)
		local rank = fish and Rarities.Get(fish.Rarity) and Rarities.Get(fish.Rarity).Rank or 1
		SoundPlayer.Jingle(math.min(2 + rank, 7))
	elseif okFinish and result and not result.ok then
		Notifications.Show(result.msg or "Le poisson s'est échappé...", "error")
		SoundPlayer.Play("Escape", { position = target })
	elseif cancelled or not success then
		Notifications.Show("Le poisson s'est échappé...", "info")
		SoundPlayer.Play("Escape", { position = target })
	end
	state = "Idle"
end

function FishingController.Init(gui)
	screenGui = gui
	player.CharacterAdded:Connect(function()
		savedMovement = nil
		cancelled = true
	end)
end

return FishingController
