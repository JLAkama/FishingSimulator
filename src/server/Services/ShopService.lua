-- Boutiques (cannes, appâts, armes), vente de poissons et ouverture des PNJ
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared.Config
local Settings = require(Config.Settings)
local Rods = require(Config.Rods)
local Baits = require(Config.Baits)
local Weapons = require(Config.Weapons)
local Boats = require(Config.Boats)
local Fish = require(Config.Fish)
local Zones = require(Config.Zones)
local Remotes = require(Shared.Remotes)

local DataService = require(script.Parent.DataService)
local StatsService = require(script.Parent.StatsService)
local ToolService = require(script.Parent.ToolService)
local Notifier = require(script.Parent.Notifier)
local MapBuilder = require(script.Parent.Parent.World.MapBuilder)

local ShopService = {}

local function fail(msg)
	return { ok = false, msg = msg }
end

local function rootOf(player)
	local c = player.Character
	return c and c:FindFirstChild("HumanoidRootPart")
end

local function onCentralIsland(player)
	local root = rootOf(player)
	if not root then
		return false
	end
	local center = Zones.Get("Central").Center
	return Vector3.new(root.Position.X - center.X, 0, root.Position.Z - center.Z).Magnitude <= Settings.ShopIslandRadius
end

local function nearVendor(player)
	local root = rootOf(player)
	local shop = MapBuilder.Points.Shops.Sell
	if not root or not shop then
		return false
	end
	return (root.Position - shop.Position).Magnitude <= Settings.SellRange
end

---------------------------------------------------------------- achats génériques
local function buyItem(player, catalog, ownedKey, equipKey, id, onEquip)
	local data = DataService.Get(player)
	local item = catalog.List[id]
	if not data or not item then
		return fail("Article inconnu")
	end
	if data[ownedKey][id] then
		return fail("Tu l'as déjà")
	end
	if not onCentralIsland(player) then
		return fail("Les boutiques sont sur l'île centrale")
	end
	if data.Level < item.Level then
		return fail("Niveau " .. item.Level .. " requis")
	end
	if data.Gold < item.Price then
		return fail("Pas assez de gold")
	end
	data.Gold -= item.Price
	data[ownedKey][id] = true
	data[equipKey] = id
	DataService.MarkDirty(player)
	onEquip(player)
	return { ok = true, msg = item.Name .. " achetée et équipée !" }
end

local function equipItem(player, catalog, ownedKey, equipKey, id, onEquip)
	local data = DataService.Get(player)
	if not data or not catalog.List[id] or not data[ownedKey][id] then
		return fail("Tu ne possèdes pas cet objet")
	end
	data[equipKey] = id
	DataService.MarkDirty(player)
	onEquip(player)
	return { ok = true }
end

---------------------------------------------------------------- vente
local function sellValue(player, data, entry)
	return math.floor(Fish.ValueOf(entry.Id, entry.W) * StatsService.GoldMult(player, data))
end

local function onSellFish(player, index)
	local data = DataService.Get(player)
	if not data or type(index) ~= "number" or not data.Inventory[index] then
		return fail("Poisson introuvable")
	end
	if not nearVendor(player) then
		return fail("Va voir le Vendeur de Poissons sur l'île centrale")
	end
	local entry = table.remove(data.Inventory, index)
	local gold = sellValue(player, data, entry)
	data.Gold += gold
	data.Stats.GoldEarned += gold
	DataService.MarkDirty(player)
	return { ok = true, Gold = gold }
end

local function onSellAll(player)
	local data = DataService.Get(player)
	if not data then
		return fail("Données introuvables")
	end
	if not nearVendor(player) then
		return fail("Va voir le Vendeur de Poissons sur l'île centrale")
	end
	if #data.Inventory == 0 then
		return fail("Ton sac est vide")
	end
	local total, count = 0, 0
	local kept = {}
	for _, entry in ipairs(data.Inventory) do
		local fish = Fish.Get(entry.Id)
		if fish and fish.IsBossTrophy then
			table.insert(kept, entry) -- les trophées se vendent un par un
		else
			total += sellValue(player, data, entry)
			count += 1
		end
	end
	data.Inventory = kept
	data.Gold += total
	data.Stats.GoldEarned += total
	DataService.MarkDirty(player)
	return { ok = true, Gold = total, Count = count }
end

function ShopService.Init()
	local refreshTools = function(player)
		ToolService.Refresh(player)
	end

	Remotes.Get("BuyRod").OnServerInvoke = function(player, id)
		return buyItem(player, Rods, "Rods", "EquippedRod", id, refreshTools)
	end
	Remotes.Get("EquipRod").OnServerInvoke = function(player, id)
		return equipItem(player, Rods, "Rods", "EquippedRod", id, refreshTools)
	end
	Remotes.Get("BuyWeapon").OnServerInvoke = function(player, id)
		return buyItem(player, Weapons, "Weapons", "EquippedWeapon", id, refreshTools)
	end
	Remotes.Get("EquipWeapon").OnServerInvoke = function(player, id)
		return equipItem(player, Weapons, "Weapons", "EquippedWeapon", id, refreshTools)
	end
	-- Bateaux : achetés au Chantier Naval, appelés depuis les pontons (BoatService)
	local noRefresh = function() end
	Remotes.Get("BuyBoat").OnServerInvoke = function(player, id)
		local res = buyItem(player, Boats, "Boats", "EquippedBoat", id, noRefresh)
		if res.ok then
			res.msg = Boats.Get(id).Name .. " acheté ! Appelle-le depuis un ponton 🚤"
		end
		return res
	end
	Remotes.Get("EquipBoat").OnServerInvoke = function(player, id)
		return equipItem(player, Boats, "Boats", "EquippedBoat", id, noRefresh)
	end

	-- Appâts : achetés par paquets, cumulables
	Remotes.Get("BuyBait").OnServerInvoke = function(player, id)
		local data = DataService.Get(player)
		local bait = Baits.Get(id)
		if not data or not bait then
			return fail("Appât inconnu")
		end
		if not onCentralIsland(player) then
			return fail("Les boutiques sont sur l'île centrale")
		end
		if data.Level < bait.Level then
			return fail("Niveau " .. bait.Level .. " requis")
		end
		if data.Gold < bait.Price then
			return fail("Pas assez de gold")
		end
		data.Gold -= bait.Price
		data.Baits[id] = (data.Baits[id] or 0) + bait.PackSize
		if not data.EquippedBait then
			data.EquippedBait = id
		end
		DataService.MarkDirty(player)
		return { ok = true, msg = "+" .. bait.PackSize .. " " .. bait.Name }
	end
	Remotes.Get("EquipBait").OnServerInvoke = function(player, id)
		local data = DataService.Get(player)
		if not data then
			return fail("Données introuvables")
		end
		if id == nil then
			data.EquippedBait = nil
		elseif (data.Baits[id] or 0) > 0 then
			data.EquippedBait = id
		else
			return fail("Tu n'as pas cet appât")
		end
		DataService.MarkDirty(player)
		return { ok = true }
	end

	Remotes.Get("SellFish").OnServerInvoke = onSellFish
	Remotes.Get("SellAll").OnServerInvoke = onSellAll

	-- PNJ : ProximityPrompts -> ouverture de la boutique côté client
	local openShop = Remotes.Get("OpenShop")
	for shopId, shop in pairs(MapBuilder.Points.Shops) do
		shop.Prompt.Triggered:Connect(function(player)
			openShop:FireClient(player, shopId)
		end)
	end
end

return ShopService
