-- Envoi de notifications au client
-- kind : "info" | "success" | "error" | "rare" | "boss"
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Remotes = require(ReplicatedStorage:WaitForChild("Shared").Remotes)

local Notifier = {}

function Notifier.Send(player, text, kind)
	Remotes.Get("Notify"):FireClient(player, text, kind or "info")
end

function Notifier.All(text, kind)
	Remotes.Get("Notify"):FireAllClients(text, kind or "info")
end

return Notifier
