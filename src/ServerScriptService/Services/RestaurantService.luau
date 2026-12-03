-- Assigns one plot per player, owns restaurant state, and handles upgrades.

local Players = game:GetService("Players")
local GameConfig = require(game.ReplicatedStorage.Shared.Config.GameConfig)
local Balance = require(game.ReplicatedStorage.Shared.Config.Balance)
local Types = require(game.ReplicatedStorage.Shared.Types.Types)
local Registry = require(game.ReplicatedStorage.Remotes.Registry)
local Environment = require(script.Parent.Parent:WaitForChild("EnvironmentBuilder"))

type RestaurantData = Types.RestaurantData

local RestaurantService = {
	Name = "RestaurantService",
	Priority = 30,
	_data = nil :: any,
	_economy = nil :: any,
	_restaurants = {} :: { [number]: RestaurantData },
	_plots = {} :: { [number]: number },
	_ready = false,
}

local _pending: { Player } = {}

local function toSnapshot(restaurants: { RestaurantData })
	local result = {}
	for _, restaurant in ipairs(restaurants) do
		table.insert(result, {
			Id = restaurant.Id,
			OwnerId = restaurant.OwnerId,
			Name = restaurant.Name,
			Level = restaurant.Level,
			PlotIndex = restaurant.PlotIndex,
			Attraction = restaurant.Attraction,
			Capacity = restaurant.Capacity,
			UpgradeCost = RestaurantService:GetUpgradeCost(restaurant),
		})
	end
	return result
end

function RestaurantService:Init(context: any)
	self._data = context:Get("DataService")
	self._economy = context:Get("EconomyService")

	Players.PlayerAdded:Connect(function(player: Player)
		if self._ready then
			self:Assign(player)
		else
			table.insert(_pending, player)
		end
	end)

	Players.PlayerRemoving:Connect(function(player: Player)
		self:Release(player)
	end)
end

function RestaurantService:Start()
	Environment.Build()
	self._ready = true

	for _, player in Players:GetPlayers() do
		self:Assign(player)
	end

	for _, player in ipairs(_pending) do
		self:Assign(player)
	end

	table.clear(_pending)
end

function RestaurantService:Assign(player: Player): boolean
	local existing = self._restaurants[player.UserId]
	if existing then
		return true
	end

	local plotIndex
	for index = 1, GameConfig.MaxPlayers do
		if not self._plots[index] then
			plotIndex = index
			break
		end
	end

	if not plotIndex then
		Registry.Notify:FireClient(player, "All restaurant plots are taken.", "error")
		return false
	end

	local position = Environment.GetPlotPosition(plotIndex)
	local restaurant: RestaurantData = {
		Id = `Restaurant_{player.UserId}`,
		OwnerId = player.UserId,
		Name = `{player.Name}'s Restaurant`,
		Level = 1,
		PlotIndex = plotIndex,
		Position = position,
		Attraction = Balance.BaseAttraction,
		Capacity = Balance.BaseSeatingCapacity,
	}

	self._restaurants[player.UserId] = restaurant
	self._plots[plotIndex] = player.UserId
	Environment.SetSign(plotIndex, player.Name, restaurant.Level)

	local playerData = self._data:Get(player)
	if playerData and playerData.Theme then
		Environment.SetTheme(plotIndex, playerData.Theme)
	end

	self._data:Patch(player, { Restaurant = restaurant })
	self:Broadcast()
	Registry.Notify:FireClient(player, "Your restaurant is ready. Cook a burger to begin!", "success")
	return true
end

function RestaurantService:Release(player: Player)
	local restaurant = self._restaurants[player.UserId]
	if not restaurant then
		return
	end

	self._plots[restaurant.PlotIndex] = nil
	self._restaurants[player.UserId] = nil
	Environment.ClearSign(restaurant.PlotIndex)
	self:Broadcast()
end

function RestaurantService:GetByOwner(player: Player): RestaurantData?
	return self._restaurants[player.UserId]
end

function RestaurantService:GetByUserId(userId: number): RestaurantData?
	return self._restaurants[userId]
end

function RestaurantService:GetById(restaurantId: string): RestaurantData?
	for _, restaurant in pairs(self._restaurants) do
		if restaurant.Id == restaurantId then
			return restaurant
		end
	end
	return nil
end

function RestaurantService:GetByPlotIndex(plotIndex: number): RestaurantData?
	for userId, restaurant in pairs(self._restaurants) do
		if restaurant.PlotIndex == plotIndex then
			return restaurant
		end
	end
	return nil
end

function RestaurantService:GetAll(): { RestaurantData }
	local result = {}
	for _, restaurant in pairs(self._restaurants) do
		table.insert(result, restaurant)
	end
	return result
end

function RestaurantService:GetSnapshot()
	return toSnapshot(self:GetAll())
end

function RestaurantService:Broadcast()
	Registry.RestaurantUpdated:FireAllClients(self:GetSnapshot())
end

function RestaurantService:GetUpgradeCost(restaurant: RestaurantData): number
	return math.floor(Balance.UpgradeBaseCost * (Balance.UpgradeCostMultiplier ^ (restaurant.Level - 1)))
end

function RestaurantService:PurchaseUpgrade(player: Player): (boolean, string?)
	local restaurant = self:GetByOwner(player)
	if not restaurant then
		return false, "You do not own a restaurant"
	end

	if restaurant.Level >= Balance.UpgradeMaxLevel then
		return false, "Restaurant is already at max level"
	end

	local cost = self:GetUpgradeCost(restaurant)
	local ok, reason = self._economy:Debit(player, cost, "restaurant upgrade")
	if not ok then
		return false, reason
	end

	restaurant.Level += 1
	restaurant.Capacity += Balance.SeatBonusPerUpgrade
	restaurant.Attraction += Balance.AttractionPerLevel

	Environment.ApplyUpgrade(restaurant.PlotIndex, restaurant.Level)
	Environment.SetSign(restaurant.PlotIndex, player.Name, restaurant.Level)

	local playerData = self._data:Get(player)
	if playerData and playerData.Theme then
		Environment.SetTheme(restaurant.PlotIndex, playerData.Theme)
	end

	self._data:Patch(player, { Restaurant = restaurant })
	self:Broadcast()
	Registry.Notify:FireClient(player, `Restaurant upgraded to Lv.{restaurant.Level}!`, "success")
	return true, nil
end

return RestaurantService
