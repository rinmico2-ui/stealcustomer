-- Owns stall designs bought from the plaza NPC vendor.
-- Prices come from the server catalog; money moves only through EconomyService.

local Catalog = require(script.Parent.Parent:WaitForChild("ThemeCatalog"))
local Environment = require(script.Parent.Parent:WaitForChild("EnvironmentBuilder"))
local Registry = require(game.ReplicatedStorage.Remotes.Registry)

local THEME_ORDER = { "Classic", "Garden", "Sunset", "Ocean" }

local CosmeticService = {
	Name = "CosmeticService",
	Priority = 45,
	_data = nil :: any,
	_economy = nil :: any,
	_restaurants = nil :: any,
}

function CosmeticService:Init(context: any)
	self._data = context:Get("DataService")
	self._economy = context:Get("EconomyService")
	self._restaurants = context:Get("RestaurantService")
end

function CosmeticService:Start()
	local prompt = Environment.GetThemePrompt()
	if prompt then
		prompt.Triggered:Connect(function(player: Player)
			self:PurchaseNext(player)
		end)
	end
end

function CosmeticService:GetCatalog()
	return Catalog
end

function CosmeticService:PurchaseTheme(player: Player, themeId: string): (boolean, string?)
	local theme = Catalog[themeId]
	if not theme then
		return false, "Unknown stall design"
	end

	local data = self._data:Get(player)
	if not data then
		return false, "Player data missing"
	end

	if data.Theme == themeId then
		return false, "Design already active"
	end

	if theme.Cost > 0 then
		local ok, reason = self._economy:Debit(player, theme.Cost, "stall design")
		if not ok then
			return false, reason
		end
	end

	local restaurant = self._restaurants:GetByOwner(player)
	if restaurant then
		Environment.SetTheme(restaurant.PlotIndex, themeId)
	end

	self._data:Patch(player, { Theme = themeId })
	Registry.Notify:FireClient(player, `{theme.Name} design applied!`, "success")
	return true, nil
end

function CosmeticService:PurchaseNext(player: Player)
	local data = self._data:Get(player)
	if not data then
		return
	end

	for index, themeId in ipairs(THEME_ORDER) do
		if themeId == data.Theme then
			local nextId = THEME_ORDER[index + 1]
			if not nextId then
				Registry.Notify:FireClient(player, "All stall designs unlocked!", "error")
				return
			end

			self:PurchaseTheme(player, nextId)
			return
		end
	end

	self:PurchaseTheme(player, "Garden")
end

return CosmeticService
