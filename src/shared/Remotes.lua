-- Création / récupération des RemoteEvents et RemoteFunctions
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Remotes = {}

local FUNCTIONS = {
	"GetData",
	"RequestCast",
	"FinishCatch",
	"BuyRod",
	"EquipRod",
	"BuyBait",
	"EquipBait",
	"BuyWeapon",
	"EquipWeapon",
	"SellFish",
	"SellAll",
	"Rebirth",
	"Travel",
	"RequestPurchase",
	"BuyBoat",
	"EquipBoat",
	"SpawnBoat",
	"CompleteTutorial",
}

local EVENTS = {
	"DataUpdated", -- serveur -> client : nouvelles données
	"Notify", -- serveur -> client : message (texte, type)
	"OpenShop", -- serveur -> client : ouvrir une boutique (prompt PNJ)
	"BossAttack", -- client -> serveur : attaquer un boss
	"BossSlam", -- serveur -> clients : attaque de zone d'un boss
	"BossHit", -- serveur -> client : dégâts infligés (affichage)
	"ChestOpened", -- serveur -> client : coffre ouvert (animation)
}

local folder

local function getFolder()
	if folder then
		return folder
	end
	if RunService:IsServer() then
		folder = ReplicatedStorage:FindFirstChild("Remotes")
		if not folder then
			folder = Instance.new("Folder")
			folder.Name = "Remotes"
			for _, name in ipairs(FUNCTIONS) do
				local r = Instance.new("RemoteFunction")
				r.Name = name
				r.Parent = folder
			end
			for _, name in ipairs(EVENTS) do
				local r = Instance.new("RemoteEvent")
				r.Name = name
				r.Parent = folder
			end
			folder.Parent = ReplicatedStorage
		end
	else
		folder = ReplicatedStorage:WaitForChild("Remotes")
	end
	return folder
end

function Remotes.Get(name)
	local remote = getFolder():WaitForChild(name, 15)
	assert(remote, "Remote introuvable : " .. tostring(name))
	return remote
end

return Remotes
