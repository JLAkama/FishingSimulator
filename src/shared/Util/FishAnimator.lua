--[[
	Animation procédurale des poissons (nage + attaque), côté client.

	- Modèle importé de Blender (os Root/Body/Head/Tail1/Tail2) : on règle Bone.Transform.
	- Modèle de secours en Parts : on fait pivoter les segments (attribut "Seg") autour
	  des articulations J1/J2/J3, puis on déplace tout d'un coup avec workspace:BulkMoveTo.

	Utilisation :
		local anim = FishAnimator.new(model, { speed = 1, amp = 1 })
		RunService.RenderStepped:Connect(function(dt) anim:Step(dt, cframeVoulu) end)
		anim:Attack()  -- recul + morsure
]]
local FishAnimator = {}
FishAnimator.__index = FishAnimator

local BONE_NAMES = { "Root", "Body", "Head", "Tail1", "Tail2" }

local function rotAbout(z, pitch, yaw)
	return CFrame.new(0, 0, z) * CFrame.Angles(pitch, yaw, 0) * CFrame.new(0, 0, -z)
end

function FishAnimator.new(model, opts)
	opts = opts or {}
	local self = setmetatable({}, FishAnimator)
	self.Model = model
	self.Speed = opts.speed or 1
	self.Amp = opts.amp or 1
	self.t = math.random() * 10
	self.Mode = model:GetAttribute("AnimMode") or "swim"

	local tail = model:FindFirstChild("Tail1", true)
	if tail and tail:IsA("Bone") then
		-- squelette importé
		self.Bones = {}
		local pivot = model:GetPivot()
		for _, name in ipairs(BONE_NAMES) do
			local b = model:FindFirstChild(name, true)
			if b and b:IsA("Bone") then
				self.Bones[name] = {
					Bone = b,
					Up = b.WorldCFrame:VectorToObjectSpace(pivot.UpVector),
					Side = b.WorldCFrame:VectorToObjectSpace(pivot.RightVector),
					Forward = b.WorldCFrame:VectorToObjectSpace(pivot.LookVector),
				}
			end
		end
		local size = model:GetExtentsSize()
		self.Length = math.max(size.X, size.Y, size.Z)
	else
		-- segments en Parts : positions de repos relatives à la pièce principale
		self.Pivot = model.PrimaryPart
		self.Parts, self.Offsets, self.Segs = {}, {}, {}
		local base = self.Pivot.CFrame
		for _, p in ipairs(model:GetDescendants()) do
			if p:IsA("BasePart") then
				table.insert(self.Parts, p)
				table.insert(self.Offsets, base:ToObjectSpace(p.CFrame))
				table.insert(self.Segs, p:GetAttribute("Seg") or 1)
			end
		end
		-- les articulations sont stockées à l'échelle 1 : on les remet à l'échelle du modèle
		self.ScaleAtInit = model:GetScale()
		self.J1 = (model:GetAttribute("J1") or 0) * self.ScaleAtInit
		self.J2 = (model:GetAttribute("J2") or 0) * self.ScaleAtInit
		self.J3 = (model:GetAttribute("J3") or 0) * self.ScaleAtInit
		self.Length = (model:GetAttribute("Length") or 3) * self.ScaleAtInit
		self.cfs = table.create(#self.Parts)
	end
	return self
end

function FishAnimator:Attack(duration)
	self.AttackStart = os.clock()
	self.AttackDur = duration or 0.7
end

-- Calcule la pose : angles (rad) et avancée (fraction de longueur)
function FishAnimator:_pose(dt)
	self.t += dt * self.Speed
	local ph = self.t * math.pi * 2 * 1.3
	local a = self.Amp
	local pose = {
		head = math.sin(ph) * 0.1 * a,
		body = math.sin(ph - 0.6) * 0.05 * a,
		tail1 = math.sin(ph - 1.2) * 0.32 * a,
		tail2 = math.sin(ph - 1.9) * 0.5 * a,
		pitch = 0,
		lunge = 0,
		bob = math.sin(ph * 0.5) * 0.04 * a,
	}
	if self.AttackStart then
		local k = (os.clock() - self.AttackStart) / self.AttackDur
		if k >= 1 then
			self.AttackStart = nil
		elseif k < 0.3 then -- recul, tête qui se lève
			local u = k / 0.3
			pose.pitch = 0.35 * u
			pose.lunge = -0.12 * u
			pose.tail1 += 0.45 * u
			pose.tail2 += 0.6 * u
		elseif k < 0.5 then -- morsure vers l'avant
			local u = (k - 0.3) / 0.2
			pose.pitch = 0.35 - 0.6 * u
			pose.lunge = -0.12 + 0.4 * u
			pose.tail1 += 0.45 - 0.8 * u
			pose.tail2 += 0.6 - 1.1 * u
		else -- retour
			local u = (k - 0.5) / 0.5
			pose.pitch = -0.25 * (1 - u)
			pose.lunge = 0.28 * (1 - u)
		end
	end
	return pose
end

-- dt : temps écoulé ; target : CFrame voulu pour le poisson (tête vers -Z)
function FishAnimator:Step(dt, target)
	local pose = self:_pose(dt)
	local L = self.Length

	if self.Mode == "bob" then
		pose.lunge = pose.lunge * 0.5
	end

	if self.Bones then
		self.Model:PivotTo(target)
		local B = self.Bones
		-- rotation d'un os autour d'un de ses axes (Up = lacet, Side = tangage)
		local function rot(name, axis, angle)
			local b = B[name]
			return b and CFrame.fromAxisAngle(b[axis], angle) or CFrame.identity
		end
		local function set(name, cf)
			local b = B[name]
			if b then
				b.Bone.Transform = cf
			end
		end
		if self.Mode == "bob" then
			set("Root", CFrame.new(B.Root and B.Root.Up * (pose.bob * L) or Vector3.zero))
			set("Tail1", rot("Tail1", "Side", pose.tail1 * 0.6))
			set("Tail2", rot("Tail2", "Side", pose.tail2 * 0.6))
		else
			-- Forward = avant du poisson ; une avancée positive le pousse vers l'avant
			set("Root", CFrame.new(B.Root and B.Root.Forward * (pose.lunge * L) or Vector3.zero))
			set("Body", rot("Body", "Up", pose.body))
			set("Head", rot("Head", "Up", pose.head) * rot("Head", "Side", pose.pitch))
			set("Tail1", rot("Tail1", "Up", pose.tail1))
			set("Tail2", rot("Tail2", "Up", pose.tail2))
		end
		return
	end

	-- segments en Parts
	local base
	if self.Mode == "bob" then
		base = target * CFrame.new(0, pose.bob * L, -pose.lunge * L)
	else
		base = target * CFrame.new(0, 0, -pose.lunge * L) * CFrame.Angles(0, pose.body, 0)
	end
	local head = rotAbout(self.J1, pose.pitch, pose.head)
	local t1 = rotAbout(self.J2, 0, pose.tail1)
	local t2 = t1 * rotAbout(self.J3, 0, pose.tail2)
	local cfs = self.cfs
	for i, off in ipairs(self.Offsets) do
		local seg = self.Segs[i]
		if self.Mode == "bob" then
			local wave = seg >= 2 and CFrame.Angles(math.sin(self.t * 6 + i) * 0.12, 0, 0) or CFrame.identity
			cfs[i] = base * off * wave
		elseif seg == 0 then
			cfs[i] = base * head * off
		elseif seg == 1 then
			cfs[i] = base * off
		elseif seg == 2 then
			cfs[i] = base * t1 * off
		else
			cfs[i] = base * t2 * off
		end
	end
	workspace:BulkMoveTo(self.Parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
end

return FishAnimator
