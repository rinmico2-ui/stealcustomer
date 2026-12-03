-- Server-only recipe definitions. Clients receive presentation data through snapshots,
-- never through this module.

local Types = require(game.ReplicatedStorage.Shared.Types.Types)

type RecipeData = Types.RecipeData

local RecipeCatalog: { [string]: RecipeData } = {
	Burger = {
		Id = "Burger",
		Name = "Burger",
		Cost = 40,
		SellPrice = 120,
		PrepTimeSeconds = 5,
		RequiredLevel = 1,
		StationKind = "Grill",
	},
}

return RecipeCatalog
