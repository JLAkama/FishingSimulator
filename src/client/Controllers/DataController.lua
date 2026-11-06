-- Données du joueur côté client (copie envoyée par le serveur)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Remotes = require(ReplicatedStorage:WaitForChild("Shared").Remotes)

local DataController = {
	Data = nil,
	Extras = {},
	TimeOffset = 0, -- os.time() serveur - os.time() client
}

local changed = Instance.new("BindableEvent")
DataController.Changed = changed.Event

local function apply(snapshot)
	if not snapshot then
		return
	end
	DataController.Data = snapshot.Data
	DataController.Extras = snapshot.Extras or {}
	DataController.TimeOffset = (snapshot.ServerTime or os.time()) - os.time()
	changed:Fire(DataController.Data)
end

function DataController.ServerTime()
	return os.time() + DataController.TimeOffset
end

function DataController.Init()
	Remotes.Get("DataUpdated").OnClientEvent:Connect(apply)
	task.spawn(function()
		while not DataController.Data do
			local ok, snapshot = pcall(function()
				return Remotes.Get("GetData"):InvokeServer()
			end)
			if ok and snapshot then
				apply(snapshot)
			else
				task.wait(1)
			end
		end
	end)
end

return DataController
