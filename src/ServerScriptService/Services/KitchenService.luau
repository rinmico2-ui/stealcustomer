-- One grill per restaurant. Cooking jobs, timings, and the burger inventory
-- are authoritative and owned here.

local Players = game:GetService("Players")
local GameConfig = require(game.ReplicatedStorage.Shared.Config.GameConfig)
local Balance = require(game.ReplicatedStorage.Shared.Config.Balance)
local Types = require(game.ReplicatedStorage.Shared.Types.Types)
local Registry = require(game.ReplicatedStorage.Remotes.Registry)
local Environment = require(script.Parent.Parent:WaitForChild("EnvironmentBuilder"))

type KitchenJobData = Types.KitchenJobData

local KitchenService = {
	Name = "KitchenService",
	Priority = 40,
	_data = nil :: any,
	_economy = nil :: any,
	_restaurants = nil :: any,
	_recipes = nil :: any,
	_jobs = {} :: { [number]: KitchenJobData },
}

function KitchenService:Init(context: any)
	self._data = context:Get("DataService")
	self._economy = context:Get("EconomyService")
	self._restaurants = context:Get("RestaurantService")
	self._recipes = context:Get("RecipeService")

	Players.PlayerRemoving:Connect(function(player: Player)
		self._jobs[player.UserId] = nil
	end)
end

function KitchenService:Start()
	for index = 1, GameConfig.MaxPlayers do
		local plot = Environment.GetPlot(index)
		if plot then
			plot.cookPrompt.Triggered:Connect(function(player: Player)
				self:StartCook(player, index, "Burger")
			end)
		end
	end
end

function KitchenService:IsNear(player: Player, part: BasePart): boolean
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return false
	end
	return (root.Position - part.Position).Magnitude <= Balance.InteractionRangeStuds
end

function KitchenService:StartCook(player: Player, plotIndex: number, recipeId: string): (boolean, string?)
	local restaurant = self._restaurants:GetByPlotIndex(plotIndex)
	if not restaurant or restaurant.OwnerId ~= player.UserId then
		return false, "This is not your restaurant"
	end

	if recipeId ~= "Burger" then
		return false, "Unknown recipe"
	end

	local recipe = self._recipes:Get(recipeId)
	if not recipe or restaurant.Level < recipe.RequiredLevel then
		return false, "Recipe is locked"
	end

	if self._jobs[player.UserId] then
		return false, "A burger is already cooking"
	end

	local plot = Environment.GetPlot(plotIndex)
	if not plot or not self:IsNear(player, plot.station) then
		return false, "Move closer to the grill"
	end

	local ok, reason = self._economy:Debit(player, recipe.Cost, "burger ingredients")
	if not ok then
		return false, reason
	end

	local speed = 1 - (restaurant.Level - 1) * Balance.CookSpeedBonusPerUpgrade
	local prepTime = math.max(1, math.floor(recipe.PrepTimeSeconds * speed * 10) / 10)
	local now = os.time()
	local job: KitchenJobData = {
		UserId = player.UserId,
		RestaurantId = restaurant.Id,
		RecipeId = recipeId,
		StartedAt = now,
		ReadyAt = now + math.ceil(prepTime),
	}
	self._jobs[player.UserId] = job
	self:Push(player)

	task.delay(math.ceil(prepTime), function()
		if self._jobs[player.UserId] == job then
			Registry.Notify:FireClient(player, "Burger ready! Collect it at the grill.", "success")
			self:Push(player)
		end
	end)

	return true, nil
end

function KitchenService:Collect(player: Player): (boolean, string?)
	local job = self._jobs[player.UserId]
	if not job then
		return false, "Nothing is cooking"
	end

	if os.time() < job.ReadyAt then
		return false, "The burger is still cooking"
	end

	self._jobs[player.UserId] = nil
	local data = self._data:Ensure(player)
	local inventory = table.clone(data.Inventory)
	inventory.Burger = (inventory.Burger or 0) + 1
	self._data:Patch(player, { Inventory = inventory })
	self:Push(player)
	Registry.Notify:FireClient(player, "Burger collected. Serve it to your customer!", "success")
	return true, nil
end

function KitchenService:ConsumeBurger(player: Player): boolean
	local data = self._data:Get(player)
	if not data or (data.Inventory.Burger or 0) < 1 then
		return false
	end

	local inventory = table.clone(data.Inventory)
	inventory.Burger -= 1
	self._data:Patch(player, { Inventory = inventory })
	self:Push(player)
	return true
end

function KitchenService:GetSnapshot(player: Player): { [string]: any }
	local job = self._jobs[player.UserId]
	local data = self._data:Get(player)
	local recipe = job and self._recipes:Get(job.RecipeId)

	return {
		recipeId = job and job.RecipeId or nil,
		recipeName = recipe and recipe.Name or "",
		startedAt = job and job.StartedAt or 0,
		readyAt = job and job.ReadyAt or 0,
		ready = job ~= nil and os.time() >= job.ReadyAt,
		cost = recipe and recipe.Cost or 0,
		heldBurgers = data and (data.Inventory.Burger or 0) or 0,
	}
end

function KitchenService:Push(player: Player)
	Registry.KitchenUpdated:FireClient(player, self:GetSnapshot(player))
end

return KitchenService
