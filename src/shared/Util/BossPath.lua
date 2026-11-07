-- Trajectoire des boss, calculée de la même façon par le serveur et par les clients
-- (le serveur déplace une hitbox invisible, le client affiche le modèle animé au même endroit).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Settings = require(ReplicatedStorage:WaitForChild("Shared").Config.Settings)

local BossPath = {}

BossPath.Radius = 16
BossPath.AngularSpeed = 0.3

-- model : le Model du boss (attributs Anchor, Angle0, StartTime)
function BossPath.CFrameAt(model, t)
	local anchor = model:GetAttribute("Anchor")
	if not anchor then
		return model:GetPivot()
	end
	t = t or workspace:GetServerTimeNow()
	local a = (model:GetAttribute("Angle0") or 0) + BossPath.AngularSpeed * (t - (model:GetAttribute("StartTime") or 0))
	local pos = Vector3.new(anchor.X + math.cos(a) * BossPath.Radius, Settings.SeaLevel + 1 + math.sin(t * 1.5) * 1.2, anchor.Z + math.sin(a) * BossPath.Radius)
	local dir = Vector3.new(-math.sin(a), 0, math.cos(a))
	return CFrame.lookAt(pos, pos + dir)
end

return BossPath
