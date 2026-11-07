-- Conduite du bateau : le client du conducteur possède la physique du bateau
-- et règle les moteurs (vitesse horizontale + virage) selon Z/Q/S/D, W/A/S/D, flèches ou joystick.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Boats = require(Shared.Config.Boats)

local UIKit = require(script.Parent.Parent.UI.UIKit)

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
		Text = "Avancer / Tourner : ZQSD • WASD • flèches   |   Espace : descendre",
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

	-- sillage
	local wake = hull:FindFirstChild("WakePoint")
	local emitter = wake and wake:FindFirstChild("Wake")
	if emitter then
		emitter.Rate = math.abs(speed) > 4 and math.abs(speed) * 1.5 or 0
	end
	if hud then
		hud.Visible = true
		hud.Speed.Text = string.format("⛵ %s   %d nœuds", cfg.Name, math.floor(math.abs(speed) * 0.6))
	end
end

function BoatController.Init(screenGui)
	buildHud(screenGui)
	RunService.Heartbeat:Connect(step)
end

return BoatController
