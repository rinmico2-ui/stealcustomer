-- Authoritative recipe lookup. The catalog itself lives outside the Services
-- folder so the bootstrap does not try to lifecycle it.

local Catalog = require(script.Parent.Parent:WaitForChild("RecipeCatalog"))

local RecipeService = {
	Name = "RecipeService",
	Priority = 35,
}

function RecipeService:Init() end

function RecipeService:Start() end

function RecipeService:Get(recipeId: string): any?
	return Catalog[recipeId]
end

function RecipeService:GetAll(): { [string]: any }
	return Catalog
end

return RecipeService
