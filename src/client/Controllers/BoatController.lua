-- Conduite du bateau : le client du conducteur possède la physique du bateau
-- et règle les moteurs (vitesse horizontale + virage) selon Z/Q/S/D, W/A/S/D, flèches ou joystick.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Boats = require(Shared.Config.Boats)

local UIKit = require(script.Parent.Parent.UI.UIKit)
local Notifications = require(script.Parent.Parent.UI.Notifications)
local Remotes = require(Shared.Remotes)
local SoundPlayer = require(script.Parent.SoundPlayer)
local InputMode = require(script.Parent.InputMode)

local BoatController = {}

local player = Players.LocalPlayer
local speed = 0
local hud

local function buildHud(screenGui)
	hud = UIKit.new("Frame", {
		Name = "BoatHud",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -20),
		Size = UDim2.fromOffset(320, 64),
		BackgroundColor3 = UIKit.Colors.Bg,
		BackgroundTransparency = 0.2,
		Visible = false,
		Parent = screenGui,
	}, { UIKit.Corner(12), UIKit.Stroke(Color3.fromRGB(60, 160, 255), 2) })
	UIKit.new("TextLabel", {
		Name = "Speed",
		Position = UDim2.fromOffset(10, 4),
		Size = UDim2.new(1, -20, 0, 32),
		BackgroundTransparency = 1,
		Font = Enum.Font.FredokaOne,
		Text = "",
		Parent = hud,
	}, { UIKit.TextStroke(1.5) })
	UIKit.new("TextLabel", {
		Position = UDim2.fromOffset(10, 38),
		Size = UDim2.new(1, -20, 0, 20),
		BackgroundTransparency = 1,
		Font = Enum.Font.Gotham,
		TextColor3 = UIKit.Colors.Sub,
		Name = "Controls",
		Text = "",
		Parent = hud,
	}, { UIKit.TextSize(14) })
end

local function drivingSeat()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local seat = humanoid and humanoid.SeatPart
	if seat and seat:IsA("VehicleSeat") and seat:GetAttribute("BoatOwner") == player.UserId then
		return seat
	end
	return nil
end

local function step(dt)
	local seat = drivingSeat()
	if not seat then
		speed = 0
		if hud then
			hud.Visible = false
		end
		return
	end
	local boat = seat:FindFirstAncestorOfClass("Model")
	local hull = boat and boat.PrimaryPart
	if not hull then
		return
	end
	local drive, steer = hull:FindFirstChild("Drive"), hull:FindFirstChild("Steer")
	if not drive or not steer then
		return
	end
	local cfg = Boats.Get(boat:GetAttribute("BoatId"))
	local throttle, turn = seat.ThrottleFloat, seat.SteerFloat
	local target = throttle >= 0 and throttle * cfg.Speed or throttle * cfg.Speed * 0.4
	local accel = (math.abs(target) > math.abs(speed)) and 0.9 or 1.6
	speed += (target - speed) * math.min(1, dt * accel)

	local look = hull.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	if flat.Magnitude > 0.01 then
		flat = flat.Unit
	end
	drive.PlaneVelocity = Vector2.new(flat.X * speed, flat.Z * speed)
	local turnFactor = 0.35 + 0.65 * math.min(1, math.abs(speed) / cfg.Speed)
	steer.AngularVelocity = Vector3.new(0, -turn * cfg.Turn * turnFactor * (speed < -0.5 and -1 or 1), 0)

	-- tangage sur les vagues + inclinaison dans les virages (vraie physique : on penche
	-- l'axe "haut" que vise l'AlignOrientation ; le client du conducteur possède le bateau)
	local keep = hull:FindFirstChild("KeepUpright")
	if keep then
		local t = os.clock()
		local ratio = math.min(1, math.abs(speed) / cfg.Speed)
		local roll = -turn * ratio * 0.16 + math.sin(t * 1.1) * 0.035
		local pitch = math.sin(t * 0.8 + 1) * 0.03 + (throttle > 0 and ratio * 0.05 or 0)
		local yaw = CFrame.lookAt(Vector3.zero, flat.Magnitude > 0 and flat or Vector3.new(0, 0, -1))
		keep.PrimaryAxis = yaw:VectorToWorldSpace(CFrame.Angles(pitch, 0, roll).UpVector)
	end

	if hud then
		hud.Visible = true
		hud.Speed.Text = string.format("⛵ %s   %d nœuds", cfg.Name, math.floor(math.abs(speed) * 0.6))
		hud.Controls.Text = InputMode.Text({
			Keyboard = "Avancer / Tourner : ZQSD • WASD • flèches   |   Espace : descendre",
			Gamepad = "Joystick gauche : naviguer   |   R2 : pêcher   |   A : descendre",
			Touch = "Joystick : naviguer   |   Saut : descendre",
		})
	end
end

-- Animation de TOUS les bateaux proches (vue locale) : rames, hélices, voiles, drapeaux,
-- barre, radar, écume et sillage selon la vitesse réelle du bateau
local jointCache = {} -- [boat] = { joints = {...}, spray = {...}, wake = emitter }
local clock = 0

local function cacheFor(boat)
	local c = jointCache[boat]
	local count = #boat:GetDescendants()
	if c and c.count == count then
		return c
	end
	c = { joints = {}, spray = {}, count = count }
	for _, d in ipairs(boat:GetDescendants()) do
		if d:IsA("Motor6D") and d.Name == "AnimJoint" and d.Part1 then
			local anim = d.Part1:GetAttribute("Anim")
			table.insert(c.joints, { Joint = d, Anim = anim, Side = d.Part1:GetAttribute("Side") or 1, Phase = math.random() * 6 })
			c.hasOars = c.hasOars or anim == "Oar"
			c.hasProp = c.hasProp or anim == "Prop"
		elseif d:IsA("ParticleEmitter") and d.Name == "Spray" then
			table.insert(c.spray, d)
		elseif d:IsA("ParticleEmitter") and d.Name == "Wake" then
			c.wake = d
		end
	end
	jointCache[boat] = c
	return c
end

-- Sons : un « splash » à chaque coup de rame, moteur en boucle (si un son est configuré)
local engines = {} -- [boat] = { Holder, Sound } (rangés hors du bateau pour ne pas fausser le cache)
local function boatSounds(boat, hull, c, spd)
	local cam = workspace.CurrentCamera
	local near = cam and (hull.Position - cam.CFrame.Position).Magnitude < 150
	if c.hasOars then
		local s = math.sin(clock * 4)
		-- la rame entre dans l'eau une fois par cycle
		if near and spd > 3 and c.lastStroke and c.lastStroke < 0 and s >= 0 then
			SoundPlayer.Play("Row", { position = hull.Position, speed = 0.9 + math.random() * 0.2, range = 90 })
		end
		c.lastStroke = s
	end
	if c.hasProp then
		local e = engines[boat]
		if not e and near then
			local holder = Instance.new("Part")
			holder.Name = "EngineSound"
			holder.Anchored = true
			holder.CanCollide = false
			holder.CanQuery = false
			holder.Transparency = 1
			holder.Size = Vector3.new(0.2, 0.2, 0.2)
			holder.Parent = workspace
			local sound = SoundPlayer.Loop("Engine", holder, { range = 160 })
			if not sound then
				holder:Destroy()
				c.hasProp = false -- aucun son de moteur configuré
				return
			end
			e = { Holder = holder, Sound = sound }
			engines[boat] = e
		end
		if e then
			e.Holder.CFrame = hull.CFrame
			e.Sound.PlaybackSpeed = 0.7 + math.min(spd / 50, 1) * 0.8
			e.Sound.Volume = 0.15 + math.min(spd / 40, 1) * 0.45
		end
	end
end

local function animateBoats(dt)
	clock += dt
	local folder = workspace:FindFirstChild("Boats")
	if not folder then
		return
	end
	local cam = workspace.CurrentCamera
	for boat in pairs(jointCache) do
		if not boat.Parent then
			jointCache[boat] = nil
		end
	end
	for _, boat in ipairs(folder:GetChildren()) do
		local hull = boat:IsA("Model") and boat.PrimaryPart
		if hull and cam and (hull.Position - cam.CFrame.Position).Magnitude < 400 then
			local c = cacheFor(boat)
			local v = hull.AssemblyLinearVelocity
			local spd = Vector3.new(v.X, 0, v.Z).Magnitude
			local yawRate = hull.AssemblyAngularVelocity.Y
			local moving = math.min(1, spd / 20)
			for _, j in ipairs(c.joints) do
				local t = clock + j.Phase
				local tf
				if j.Anim == "Prop" then
					tf = CFrame.Angles(0, 0, clock * (4 + spd * 1.5))
				elseif j.Anim == "Oar" then
					-- coup de rame : balayage + levée, seulement quand le bateau avance
					local stroke = clock * 4
					tf = CFrame.Angles(0, j.Side * math.sin(stroke) * 0.55 * moving, j.Side * (math.cos(stroke) * 0.18 - 0.05) * moving)
				elseif j.Anim == "Sail" then
					tf = CFrame.Angles(math.sin(t * 1.3) * 0.02, math.sin(t * 0.9) * (0.04 + 0.06 * moving), 0)
				elseif j.Anim == "Flag" then
					tf = CFrame.Angles(0, math.sin(t * 6) * (0.25 + 0.25 * moving), 0)
				elseif j.Anim == "Wheel" then
					tf = CFrame.Angles(-yawRate * 2.5, 0, 0)
				elseif j.Anim == "Radar" then
					tf = CFrame.Angles(0, clock * 2, 0)
				end
				if tf then
					j.Joint.Transform = tf
				end
			end
			for _, s in ipairs(c.spray) do
				s.Rate = spd > 8 and spd * 1.2 or 0
			end
			if c.wake then
				c.wake.Rate = spd > 4 and spd * 1.5 or 0
			end
			boatSounds(boat, hull, c, spd)
		end
	end
	-- moteurs des bateaux disparus / trop loin
	for boat, e in pairs(engines) do
		if not boat.Parent then
			e.Holder:Destroy()
			engines[boat] = nil
		end
	end
end

-- Appel du bateau depuis l'eau : bouton visible quand on nage + touche B
local calling = false
local function callBoat()
	if calling then
		return
	end
	calling = true
	local ok, res = pcall(function()
		return Remotes.Get("SpawnBoat"):InvokeServer()
	end)
	if ok and res and res.msg then
		Notifications.Show(res.msg, res.ok and "success" or "error")
	end
	task.delay(1, function()
		calling = false
	end)
end

local function buildSwimButton(screenGui)
	local button = UIKit.Button({
		Name = "CallBoat",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -130),
		Size = UDim2.fromOffset(280, 52),
		Text = "🚤 Appeler mon bateau  [B]",
		BackgroundColor3 = Color3.fromRGB(40, 110, 190),
		Visible = false,
		MaxText = 22,
		Parent = screenGui,
	}, callBoat)
	RunService.RenderStepped:Connect(function()
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		button.Visible = humanoid ~= nil and humanoid:GetState() == Enum.HumanoidStateType.Swimming and not humanoid.SeatPart
		button.Text = InputMode.Text({ Keyboard = "🚤 Appeler mon bateau  [B]", Gamepad = "🚤 Appeler mon bateau  [Y]", Touch = "🚤 Appeler mon bateau" })
	end)
	UserInputService.InputBegan:Connect(function(input, processed)
		if not processed and (input.KeyCode == Enum.KeyCode.B or input.KeyCode == Enum.KeyCode.ButtonY) and button.Visible then
			callBoat()
		end
	end)
end

function BoatController.Init(screenGui)
	buildHud(screenGui)
	buildSwimButton(screenGui)
	RunService.Heartbeat:Connect(step)
	RunService.RenderStepped:Connect(animateBoats)
end

return BoatController
