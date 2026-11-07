-- Lecture des sons (voir Config/Sounds) : sons 2D, sons placés dans le monde, boucles
local SoundService = game:GetService("SoundService")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Sounds = require(ReplicatedStorage:WaitForChild("Shared").Config.Sounds)

local SoundPlayer = {}

local function soundId(def)
	if def.Id and def.Id ~= "" then
		return def.Id
	end
	return def.Fallback or ""
end

local function make(name, opts)
	local def = Sounds[name]
	if not def then
		return nil
	end
	local id = soundId(def)
	if id == "" then
		return nil -- pas de son configuré
	end
	opts = opts or {}
	local s = Instance.new("Sound")
	s.Name = name
	s.SoundId = id
	s.Volume = (def.Volume or 0.5) * (opts.volume or 1)
	s.PlaybackSpeed = (def.Speed or 1) * (opts.speed or 1)
	s.Looped = def.Looped == true
	s.RollOffMaxDistance = opts.range or 120
	s.RollOffMinDistance = 8
	return s
end

-- Joue un son. opts = { position = Vector3 | parent = Instance, volume, speed, range }
function SoundPlayer.Play(name, opts)
	opts = opts or {}
	local s = make(name, opts)
	if not s then
		return nil
	end
	if opts.parent then
		s.Parent = opts.parent
	elseif opts.position then
		-- son 3D : petite pièce invisible à l'endroit voulu
		local holder = Instance.new("Part")
		holder.Name = "SoundAt"
		holder.Anchored = true
		holder.CanCollide = false
		holder.CanQuery = false
		holder.CanTouch = false
		holder.Transparency = 1
		holder.Size = Vector3.new(0.2, 0.2, 0.2)
		holder.CFrame = CFrame.new(opts.position)
		holder.Parent = workspace
		s.Parent = holder
		Debris:AddItem(holder, 6)
	else
		s.Parent = SoundService
	end
	s:Play()
	if not s.Looped then
		s.Ended:Connect(function()
			s:Destroy()
		end)
		Debris:AddItem(s, 8)
	end
	return s
end

-- Son en boucle attaché à un objet (renvoie le Sound, à arrêter avec :Destroy())
function SoundPlayer.Loop(name, parent, opts)
	opts = opts or {}
	opts.parent = parent
	return SoundPlayer.Play(name, opts)
end

-- Petit jingle : plusieurs notes de plus en plus aiguës
function SoundPlayer.Jingle(notes)
	notes = math.clamp(notes or 3, 1, 7)
	local steps = { 1, 1.26, 1.5, 1.68, 2, 2.52, 3 } -- do, mi, sol, la, do aigu...
	task.spawn(function()
		for i = 1, notes do
			SoundPlayer.Play("CatchJingle", { speed = steps[i] })
			task.wait(0.11)
		end
	end)
end

return SoundPlayer
