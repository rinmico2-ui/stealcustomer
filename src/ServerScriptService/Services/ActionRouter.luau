-- Single validated ingress point for every client intent.
-- Clients never submit prices, rewards, or state — only action names and IDs.

local Balance = require(game.ReplicatedStorage.Shared.Config.Balance)
local Types = require(game.ReplicatedStorage.Shared.Types.Types)
local Registry = require(game.ReplicatedStorage.Remotes.Registry)

local ActionRouter = {
	Name = "ActionRouter",
	Priority = 95,
	_context = nil :: any,
	_lastAction = {} :: { [number]: { [string]: number } },
}

local function makeResult(ok: boolean, data: any?, reason: string?): Types.ActionResult
	return { ok = ok, data = data, reason = reason }
end

function ActionRouter:Init(context: any)
	self._context = context
	Registry.RequestAction.OnServerInvoke = function(player: Player, payload: any)
		return self:Handle(player, payload)
	end
end

function ActionRouter:Start() end

function ActionRouter:IsRateLimited(player: Player, action: string): boolean
	local bucket = self._lastAction[player.UserId]
	if not bucket then
		bucket = {}
		self._lastAction[player.UserId] = bucket
	end

	local now = os.clock()
	local last = bucket[action] or 0
	if now - last < Balance.ActionRateLimitSeconds then
		return true
	end

	bucket[action] = now
	return false
end

function ActionRouter:Handle(player: Player, payload: any): Types.ActionResult
	if type(payload) ~= "table" or type(payload.action) ~= "string" then
		return makeResult(false, nil, "Invalid request")
	end

	if self:IsRateLimited(player, payload.action) then
		return makeResult(false, nil, "Slow down")
	end

	local dataService = self._context:Get("DataService")
	local restaurantService = self._context:Get("RestaurantService")
	local kitchenService = self._context:Get("KitchenService")
	local orderService = self._context:Get("OrderService")
	local customerService = self._context:Get("CustomerService")
	local recipeService = self._context:Get("RecipeService")

	if payload.action == "get_initial_state" then
		local data = dataService:Get(player)
		if not data then
			return makeResult(false, nil, "Player data missing")
		end

		return makeResult(true, {
			playerData = dataService:Snapshot(data),
			restaurants = restaurantService:GetSnapshot(),
			customers = customerService:GetSnapshotForOwner(player.UserId),
			orders = orderService:GetSnapshotForOwner(player.UserId),
			kitchen = kitchenService:GetSnapshot(player),
			recipes = recipeService:GetAll(),
			themes = self._context:Get("CosmeticService"):GetCatalog(),
		})
	end

	if payload.action == "start_cook" then
		if type(payload.recipeId) ~= "string" or payload.recipeId ~= "Burger" then
			return makeResult(false, nil, "Unknown recipe")
		end
		if type(payload.plotIndex) ~= "number" or payload.plotIndex % 1 ~= 0 then
			return makeResult(false, nil, "Invalid station")
		end

		local ok, reason = kitchenService:StartCook(player, payload.plotIndex, "Burger")
		return makeResult(ok, nil, reason)
	end

	if payload.action == "collect_burger" then
		local ok, reason = kitchenService:Collect(player)
		return makeResult(ok, nil, reason)
	end

	if payload.action == "serve_order" then
		if type(payload.customerId) ~= "string" or #payload.customerId == 0 then
			return makeResult(false, nil, "Invalid customer")
		end

		local ok, reason = orderService:Serve(player, payload.customerId)
		return makeResult(ok, nil, reason)
	end

	if payload.action == "purchase_upgrade" then
		local ok, reason = restaurantService:PurchaseUpgrade(player)
		return makeResult(ok, nil, reason)
	end

	if payload.action == "purchase_theme" then
		if type(payload.themeId) ~= "string" then
			return makeResult(false, nil, "Invalid design")
		end

		local ok, reason = self._context:Get("CosmeticService"):PurchaseTheme(player, payload.themeId)
		return makeResult(ok, nil, reason)
	end

	return makeResult(false, nil, "Unknown action")
end

return ActionRouter
