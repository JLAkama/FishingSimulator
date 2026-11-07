-- Attaque des boss avec l'arme équipée
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Weapons = require(Shared.Config.Weapons)
local BossPath = require(Shared.Util.BossPath)
local SoundPlayer = require(script.Parent.SoundPlayer)
local Remotes = require(Shared.Remotes)

local DataController = require(script.Parent.DataController)
local Effects = require(script.Parent.Effects)
local Notifications = require(script.Parent.Parent.UI.Notifications)

local CombatController = {}

local player = Players.LocalPlayer
local lastAttack = 0

local function findTarget(range)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local folder = workspace:FindFirstChild("Bosses")
	if not root or not folder then
		return nil
	end
	local best, bestDist = nil, math.huge
	for _, model in ipairs(folder:GetChildren()) do
		if model:IsA("Model") and (model:GetAttribute("Health") or 0) > 0 then
			local dist = (root.Position - BossPath.CFrameAt(model).Position).Magnitude - (model:GetAttribute("HitRadius") or 0)
			if dist < bestDist then
				best, bestDist = model, dist
			end
		end
	end
	if best and bestDist <= range then
		return best
	end
	return nil, best and bestDist
end

-- Animation d'attaque par défaut de Roblox (le script Animate lit la valeur "toolanim")
local function playSlash(tool)
	local anim = Instance.new("StringValue")
	anim.Name = "toolanim"
	anim.Value = "Slash"
	anim.Parent = tool
	task.delay(0.3, function()
		anim:Destroy()
	end)
end

function CombatController.OnActivated(tool)
	if not DataController.Data then
		return
	end
	local weapon = Weapons.Get(DataController.Data.EquippedWeapon)
	local now = os.clock()
	if now - lastAttack < weapon.Cooldown then
		return
	end
	lastAttack = now
	playSlash(tool)
	-- sifflement de la lame (plus aigu pour les armes à distance)
	SoundPlayer.Play("Swing", { parent = tool:FindFirstChild("Handle"), speed = (weapon.Ranged and 1.3 or 1) * (0.92 + math.random() * 0.16) })

	local target, dist = findTarget(weapon.Range)
	if not target then
		if dist and dist < 150 then
			Notifications.Show("Trop loin du boss ! (portée " .. weapon.Range .. ")", "error")
		end
		return
	end
	if weapon.Ranged then
		local handle = tool:FindFirstChild("Handle")
		if handle then
			Effects.Projectile(handle.Position, BossPath.CFrameAt(target).Position, weapon.Color)
		end
	end
	Remotes.Get("BossAttack"):FireServer(target)
end

function CombatController.Init()
	Remotes.Get("BossHit").OnClientEvent:Connect(function(model, amount)
		Effects.DamageNumber(model, amount)
		-- impact sur le boss (+ éclaboussure, il est dans l'eau)
		local pos = BossPath.CFrameAt(model).Position
		SoundPlayer.Play("Hit", { position = pos, speed = 0.9 + math.random() * 0.2, range = 150 })
		SoundPlayer.Play("HitSplash", { position = pos, range = 150 })
	end)
	Remotes.Get("BossSlam").OnClientEvent:Connect(function(center, radius, delayTime, color)
		Effects.BossSlam(center, radius, delayTime, color)
	end)
end

return CombatController
