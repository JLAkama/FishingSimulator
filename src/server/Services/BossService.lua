--[[
	Boss poissons
	- Un boss nage en cercle au bout du ponton de chaque île thématique.
	- Il frappe régulièrement une zone (cercle rouge) : il faut se déplacer pour l'esquiver.
	- Les joueurs l'attaquent avec leur arme (portée + cooldown vérifiés par le serveur).
	- À sa mort : gold + XP pour chaque participant, chance d'obtenir son trophée. Respawn après un délai.
]]
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared.Config
local Settings = require(Config.Settings)
local Bosses = require(Config.Bosses)
local Zones = require(Config.Zones)
local Weapons = require(Config.Weapons)
local Format = require(Shared.Util.Format)
local Factory = require(Shared.Util.FishModelFactory)
local BossPath = require(Shared.Util.BossPath)
local Remotes = require(Shared.Remotes)

local DataService = require(script.Parent.DataService)
local StatsService = require(script.Parent.StatsService)
local LevelService = require(script.Parent.LevelService)
local FishingService = require(script.Parent.FishingService)
local Notifier = require(script.Parent.Notifier)
local MapBuilder = require(script.Parent.Parent.World.MapBuilder)

local BossService = {}

local folder
local states = {} -- [bossId] = state
local lastAttack = {}
local rng = Random.new()


local function buildHealthBar(state)
	local model = state.Model
	local gui = Instance.new("BillboardGui")
	gui.Name = "BossBar"
	gui.Size = UDim2.fromOffset(260, 56)
	gui.StudsOffsetWorldSpace = Vector3.new(0, model:GetExtentsSize().Y / 2 + 6, 0)
	gui.AlwaysOnTop = true
	gui.MaxDistance = 250
	-- la barre est rangée DANS la hitbox : avec le streaming, elle disparaît avec elle
	-- (sinon, sans pièce chargée, le client l'affichait au centre de la carte)

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, 0, 0, 24)
	title.BackgroundTransparency = 1
	title.Font = Enum.Font.FredokaOne
	title.TextScaled = true
	title.TextColor3 = Color3.fromRGB(255, 90, 70)
	title.TextStrokeTransparency = 0.3
	title.Text = state.Config.Name
	title.Parent = gui

	local bg = Instance.new("Frame")
	bg.Name = "Bg"
	bg.Position = UDim2.fromOffset(0, 28)
	bg.Size = UDim2.new(1, 0, 0, 22)
	bg.BackgroundColor3 = Color3.fromRGB(30, 20, 20)
	bg.Parent = gui
	Instance.new("UICorner", bg).CornerRadius = UDim.new(0, 6)

	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = Color3.fromRGB(230, 50, 50)
	fill.Parent = bg
	Instance.new("UICorner", fill).CornerRadius = UDim.new(0, 6)

	local text = Instance.new("TextLabel")
	text.Name = "HpText"
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundTransparency = 1
	text.Font = Enum.Font.GothamBold
	text.TextScaled = true
	text.TextColor3 = Color3.new(1, 1, 1)
	text.TextStrokeTransparency = 0.4
	text.ZIndex = 2
	text.Parent = bg

	gui.Parent = model.PrimaryPart
	state.Bar = { Fill = fill, Text = text }
end

local function setHealth(state, hp)
	state.Health = math.max(0, hp)
	state.Model:SetAttribute("Health", state.Health)
	local ratio = state.Health / state.Stats.MaxHealth
	state.Bar.Fill.Size = UDim2.fromScale(ratio, 1)
	state.Bar.Text.Text = Format.Number(state.Health) .. " / " .. Format.Number(state.Stats.MaxHealth)
end

local function spawnBoss(bossId)
	local cfg = Bosses.Get(bossId)
	local anchor = MapBuilder.Points.BossAnchors[cfg.Zone]
	if not anchor then
		warn("[BossService] Pas d'ancre pour", bossId)
		return
	end
	local stats = Bosses.Stats(bossId)
	-- le modèle visuel n'existe que chez les clients (animé) : ici on mesure sa taille puis on garde une hitbox
	local visual = Factory.GetBossModel(cfg)
	local size = visual:GetExtentsSize()
	visual:Destroy()

	local model = Instance.new("Model")
	model.Name = bossId
	local root = Instance.new("Part")
	root.Name = "Root"
	root.Anchored = true
	root.CanCollide = false
	root.CanTouch = false
	root.Transparency = 1
	root.Size = Vector3.new(math.max(size.X, 1), math.max(size.Y, 1), math.max(size.Z, 1))
	root.Parent = model
	model.PrimaryPart = root
	model:SetAttribute("BossId", bossId)
	model:SetAttribute("Zone", cfg.Zone)
	model:SetAttribute("MaxHealth", stats.MaxHealth)
	model:SetAttribute("HitRadius", math.max(size.X, size.Z) * 0.35)
	model:SetAttribute("Anchor", anchor)
	model:SetAttribute("Angle0", rng:NextNumber(0, math.pi * 2))
	model:SetAttribute("StartTime", workspace:GetServerTimeNow())
	root.CFrame = BossPath.CFrameAt(model)

	local state = {
		Id = bossId,
		Config = cfg,
		Stats = stats,
		Model = model,
		Anchor = anchor,
		Damage = {},
		Alive = true,
		NextSlam = os.clock() + cfg.SlamInterval,
	}
	states[bossId] = state
	buildHealthBar(state)
	setHealth(state, stats.MaxHealth)
	model.Parent = folder
end

local function defeat(state)
	state.Alive = false
	local cfg, stats = state.Config, state.Stats
	Notifier.All(cfg.Name .. " a été vaincu !", "boss")

	for player, dmg in pairs(state.Damage) do
		local data = player.Parent and DataService.Get(player)
		if data then
			local share = dmg / stats.MaxHealth
			local mult = share >= 0.03 and 1 or 0.25
			local gold = math.floor(stats.Gold * mult * StatsService.GoldMult(player, data))
			data.Gold += gold
			data.Stats.GoldEarned += gold
			data.Stats.BossKills += 1
			DataService.MarkDirty(player)
			LevelService.AddXp(player, stats.Xp * mult * StatsService.XpMult(player, data))
			Notifier.Send(player, "Récompense : +" .. Format.Number(gold) .. " gold", "success")
			if rng:NextNumber() < cfg.TrophyChance * mult then
				local weight = math.floor(rng:NextNumber(200, 500) * 100) / 100
				if FishingService.GiveFish(player, cfg.Trophy.Id, weight) then
					Notifier.Send(player, "Trophée obtenu : " .. cfg.Trophy.Name .. " !", "rare")
				end
			end
		end
	end

	state.Model:Destroy()
	task.delay(cfg.RespawnTime, function()
		spawnBoss(state.Id)
		Notifier.All(cfg.Name .. " est réapparu sur " .. Zones.Get(cfg.Zone).Name .. " !", "boss")
	end)
end

local function onAttack(player, model)
	if typeof(model) ~= "Instance" or model.Parent ~= folder then
		return
	end
	local state = states[model.Name]
	if not state or not state.Alive or state.Model ~= model then
		return
	end
	local data = DataService.Get(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not data or not root or not humanoid or humanoid.Health <= 0 then
		return
	end
	local tool = character:FindFirstChildOfClass("Tool")
	if not tool or tool:GetAttribute("ToolType") ~= "Weapon" then
		return
	end
	local zone = Zones.Get(state.Config.Zone)
	if data.Level < zone.Level then
		Notifier.Send(player, "Niveau " .. zone.Level .. " requis pour combattre ce boss", "error")
		return
	end
	local weapon = Weapons.Get(data.EquippedWeapon)
	local now = os.clock()
	if lastAttack[player] and now - lastAttack[player] < weapon.Cooldown * 0.9 then
		return
	end
	local dist = (root.Position - model:GetPivot().Position).Magnitude - model:GetAttribute("HitRadius")
	if dist > weapon.Range + 4 then
		return
	end
	lastAttack[player] = now

	local dmg = math.floor(StatsService.Damage(player, data))
	state.Damage[player] = (state.Damage[player] or 0) + dmg
	setHealth(state, state.Health - dmg)
	Remotes.Get("BossHit"):FireClient(player, model, dmg)
	if state.Health <= 0 then
		defeat(state)
	end
end

local function slam(state)
	local bossPos = state.Model:GetPivot().Position
	local targets = {}
	for _, player in ipairs(Players:GetPlayers()) do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if root and humanoid and humanoid.Health > 0 and (root.Position - bossPos).Magnitude < 90 then
			table.insert(targets, root)
		end
	end
	if #targets == 0 then
		return
	end
	local target = targets[rng:NextInteger(1, #targets)]
	local center = target.Position - Vector3.new(0, 3, 0)
	local radius = state.Config.SlamRadius
	local delayTime = 1.5
	Remotes.Get("BossSlam"):FireAllClients(center, radius, delayTime, state.Config.Color, state.Id)
	task.delay(delayTime, function()
		if not state.Alive then
			return
		end
		for _, player in ipairs(Players:GetPlayers()) do
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			if root and humanoid then
				local offset = root.Position - center
				if Vector3.new(offset.X, 0, offset.Z).Magnitude <= radius and math.abs(offset.Y) < 14 then
					humanoid:TakeDamage(state.Stats.Damage)
				end
			end
		end
	end)
end

function BossService.Init()
	folder = Instance.new("Folder")
	folder.Name = "Bosses"
	folder.Parent = workspace

	for _, bossId in ipairs(Bosses.Order) do
		spawnBoss(bossId)
	end

	Remotes.Get("BossAttack").OnServerEvent:Connect(onAttack)
	Players.PlayerRemoving:Connect(function(player)
		lastAttack[player] = nil
		for _, state in pairs(states) do
			state.Damage[player] = nil
		end
	end)

	-- Hitbox (10 fois / seconde, même trajectoire que l'affichage client) et attaques
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.1 then
			return
		end
		acc = 0
		local now = os.clock()
		for _, state in pairs(states) do
			if state.Alive then
				state.Model.PrimaryPart.CFrame = BossPath.CFrameAt(state.Model)
				if now >= state.NextSlam then
					state.NextSlam = now + state.Config.SlamInterval
					task.spawn(slam, state)
				end
			end
		end
	end)
end

return BossService
