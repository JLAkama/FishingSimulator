-- Affiche et anime les boss côté client (nage fluide + attaque quand le boss frappe)

local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Bosses = require(Shared.Config.Bosses)
local Factory = require(Shared.Util.FishModelFactory)
local FishAnimator = require(Shared.Util.FishAnimator)
local BossPath = require(Shared.Util.BossPath)
local Remotes = require(Shared.Remotes)

local BossRenderer = {}

local visuals = {} -- [bossModel] = { Model, Anim }
local container
local VIEW_DISTANCE = 700

local function getContainer()
	if not container or not container.Parent then
		container = Instance.new("Folder")
		container.Name = "BossVisuals"
		container.Parent = workspace
	end
	return container
end

local function add(model)
	if visuals[model] or not model:IsA("Model") then
		return
	end
	local cfg = Bosses.Get(model:GetAttribute("BossId") or model.Name)
	if not cfg then
		return
	end
	local visual = Factory.GetBossModel(cfg)
	visual.Name = model.Name .. "_Visual"
	visual.Parent = getContainer()
	visuals[model] = { Model = visual, Anim = FishAnimator.new(visual, { speed = 0.7, amp = 1 }) }
end

local function remove(model)
	local v = visuals[model]
	if v then
		visuals[model] = nil
		v.Model:Destroy()
	end
end

-- Position du boss (même calcul que le serveur)
function BossRenderer.GetPosition(model)
	return BossPath.CFrameAt(model).Position
end

function BossRenderer.Init()
	local folder = workspace:WaitForChild("Bosses")
	for _, m in ipairs(folder:GetChildren()) do
		add(m)
	end
	folder.ChildAdded:Connect(add)
	folder.ChildRemoved:Connect(remove)

	Remotes.Get("BossSlam").OnClientEvent:Connect(function(_center, _radius, _delay, _color, bossId)
		for model, v in pairs(visuals) do
			if model.Name == bossId then
				v.Anim:Attack(1)
			end
		end
	end)
	Remotes.Get("BossHit").OnClientEvent:Connect(function(model)
		local v = visuals[model]
		if v and not v.Anim.AttackStart then
			v.Anim.t += 0.15 -- petit sursaut quand on le touche
		end
	end)

	RunService.RenderStepped:Connect(function(dt)
		local cam = workspace.CurrentCamera
		local camPos = cam and cam.CFrame.Position or Vector3.zero
		local now = workspace:GetServerTimeNow()
		for model, v in pairs(visuals) do
			local cf = BossPath.CFrameAt(model, now)
			local near = (cf.Position - camPos).Magnitude < VIEW_DISTANCE
			if near then
				if v.Model.Parent ~= container then
					v.Model.Parent = getContainer()
				end
				v.Anim:Step(dt, cf)
			elseif v.Model.Parent then
				v.Model.Parent = nil
			end
		end
	end)

end

return BossRenderer
