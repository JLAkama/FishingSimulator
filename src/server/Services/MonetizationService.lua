-- Boutique Robux : produits (boosts chance / gold / xp, packs de gold) et game passes
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Monetization = require(Shared.Config.Monetization)
local Settings = require(Shared.Config.Settings)
local Remotes = require(Shared.Remotes)

local DataService = require(script.Parent.DataService)
local Notifier = require(script.Parent.Notifier)

local MonetizationService = {}

local ownedPasses = {} -- [player] = { [passKey] = true }

function MonetizationService.HasPass(player, passKey)
	local owned = ownedPasses[player]
	return owned ~= nil and owned[passKey] == true
end

local function grantProduct(player, productKey)
	local product = Monetization.Products[productKey]
	local data = DataService.Get(player)
	if not product or not data then
		return false
	end
	if product.Boost then
		local now = os.time()
		data.Boosts[product.Boost] = math.max(now, data.Boosts[product.Boost] or 0) + product.Duration
		Notifier.Send(player, product.Name .. " activé !", "success")
	elseif product.GoldPerLevel then
		local amount = product.GoldPerLevel * data.Level
		data.Gold += amount
		Notifier.Send(player, "+" .. amount .. " gold !", "success")
	end
	DataService.MarkDirty(player)
	return true
end

local function grantPass(player, passKey)
	ownedPasses[player] = ownedPasses[player] or {}
	ownedPasses[player][passKey] = true
	Notifier.Send(player, Monetization.Passes[passKey].Name .. " débloqué !", "success")
	DataService.MarkDirty(player)
end

local function productKeyFromId(id)
	for key, product in pairs(Monetization.Products) do
		if product.Id == id and id ~= 0 then
			return key
		end
	end
end

local function loadPasses(player)
	ownedPasses[player] = {}
	for key, pass in pairs(Monetization.Passes) do
		if pass.Id ~= 0 then
			local ok, owns = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, pass.Id)
			if ok and owns then
				ownedPasses[player][key] = true
			end
		end
	end
	DataService.MarkDirty(player)
end

function MonetizationService.Init()
	Players.PlayerAdded:Connect(loadPasses)
	for _, p in ipairs(Players:GetPlayers()) do
		task.spawn(loadPasses, p)
	end
	Players.PlayerRemoving:Connect(function(player)
		ownedPasses[player] = nil
	end)

	MarketplaceService.ProcessReceipt = function(receipt)
		local player = Players:GetPlayerByUserId(receipt.PlayerId)
		if not player or not DataService.Get(player) then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		local key = productKeyFromId(receipt.ProductId)
		if not key or not grantProduct(player, key) then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		task.spawn(DataService.Save, player)
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end

	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
		if not purchased then
			return
		end
		for key, pass in pairs(Monetization.Passes) do
			if pass.Id == passId then
				grantPass(player, key)
			end
		end
	end)

	-- kind = "Product" | "Pass"
	Remotes.Get("RequestPurchase").OnServerInvoke = function(player, kind, key)
		local item = (kind == "Product" and Monetization.Products[key]) or (kind == "Pass" and Monetization.Passes[key])
		if not item then
			return { ok = false, msg = "Article inconnu" }
		end
		if kind == "Pass" and MonetizationService.HasPass(player, key) then
			return { ok = false, msg = "Tu possèdes déjà ce pass" }
		end
		if item.Id ~= 0 then
			if kind == "Product" then
				MarketplaceService:PromptProductPurchase(player, item.Id)
			else
				MarketplaceService:PromptGamePassPurchase(player, item.Id)
			end
			return { ok = true }
		end
		-- ID non configuré
		if RunService:IsStudio() and Settings.StudioFreePurchases then
			if kind == "Product" then
				grantProduct(player, key)
			else
				grantPass(player, key)
			end
			return { ok = true, msg = "(Studio) achat simulé" }
		end
		return { ok = false, msg = "Cet article n'est pas encore disponible" }
	end
end

return MonetizationService
