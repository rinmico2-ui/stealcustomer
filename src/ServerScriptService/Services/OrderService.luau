-- Owns the order lifecycle. A served order credits exactly one reward because
-- its status changes before any money moves.

local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local Balance = require(game.ReplicatedStorage.Shared.Config.Balance)
local Types = require(game.ReplicatedStorage.Shared.Types.Types)
local Registry = require(game.ReplicatedStorage.Remotes.Registry)

type OrderData = Types.OrderData

local OrderService = {
	Name = "OrderService",
	Priority = 60,
	_data = nil :: any,
	_economy = nil :: any,
	_restaurants = nil :: any,
	_recipes = nil :: any,
	_kitchen = nil :: any,
	_customers = nil :: any,
	_orders = {} :: { [string]: OrderData },
}

function OrderService:Init(context: any)
	self._data = context:Get("DataService")
	self._economy = context:Get("EconomyService")
	self._restaurants = context:Get("RestaurantService")
	self._recipes = context:Get("RecipeService")
	self._kitchen = context:Get("KitchenService")
	self._customers = context:Get("CustomerService")
end

function OrderService:Start() end

function OrderService:PlaceOrder(customerId: string, restaurantId: string, recipeId: string): string?
	local recipe = self._recipes:Get(recipeId)
	if not recipe or not self._restaurants:GetById(restaurantId) then
		return nil
	end

	local orderId = HttpService:GenerateGUID(false)
	self._orders[orderId] = {
		Id = orderId,
		CustomerId = customerId,
		RestaurantId = restaurantId,
		RecipeId = recipeId,
		Status = "Queued",
		PlacedAt = os.time(),
	}
	self:Push(restaurantId)
	return orderId
end

function OrderService:FindActive(customerId: string): OrderData?
	for _, order in pairs(self._orders) do
		if order.CustomerId == customerId and order.Status == "Queued" then
			return order
		end
	end
	return nil
end

function OrderService:Serve(player: Player, customerId: string): (boolean, string?)
	local order = self:FindActive(customerId)
	if not order then
		return false, "No active order for this customer"
	end

	local restaurant = self:GetByOwner(player)
	if not restaurant or restaurant.Id ~= order.RestaurantId then
		return false, "This is not your customer"
	end

	if not self._customers:IsWaiting(customerId) then
		return false, "The customer is not waiting"
	end

	if not self._kitchen:ConsumeBurger(player) then
		return false, "Cook and collect a burger first"
	end

	order.Status = "Served"

	local recipe = self._recipes:Get(order.RecipeId)
	local reward = recipe.SellPrice
	local ok, reason = self._economy:Credit(player, reward, "burger served")
	if not ok then
		order.Status = "Queued"
		return false, reason
	end

	local data = self._data:Get(player)
	if data then
		local statistics = table.clone(data.Statistics)
		statistics.OrdersServed += 1
		statistics.TotalRevenue += reward
		self._data:Patch(player, {
			Statistics = statistics,
			Reputation = data.Reputation + Balance.LoyaltyGainPerServedOrder,
		})
	end

	self._customers:OnServed(customerId)
	self:Push(order.RestaurantId)
	Registry.Notify:FireClient(player, `+{reward} coins served!`, "success")
	return true, nil
end

function OrderService:Expire(customerId: string)
	local order = self:FindActive(customerId)
	if not order then
		return
	end

	order.Status = "Expired"
	self:Push(order.RestaurantId)
end

function OrderService:GetByOwner(player: Player): any?
	return self._restaurants:GetByOwner(player)
end

function OrderService:GetSnapshotForOwner(userId: number)
	local restaurant = self._restaurants:GetByUserId(userId)
	local result = {}
	if not restaurant then
		return result
	end

	for _, order in pairs(self._orders) do
		if order.RestaurantId == restaurant.Id then
			table.insert(result, {
				Id = order.Id,
				CustomerId = order.CustomerId,
				RecipeId = order.RecipeId,
				Status = order.Status,
			})
		end
	end
	return result
end

function OrderService:Push(restaurantId: string)
	local restaurant = self._restaurants:GetById(restaurantId)
	if not restaurant then
		return
	end

	local player = Players:GetPlayerByUserId(restaurant.OwnerId)
	if player then
		Registry.OrderUpdated:FireClient(player, self:GetSnapshotForOwner(restaurant.OwnerId))
	end
end

function OrderService:ClearForRestaurant(restaurantId: string)
	for orderId, order in pairs(self._orders) do
		if order.RestaurantId == restaurantId then
			self._orders[orderId] = nil
		end
	end
end

return OrderService
