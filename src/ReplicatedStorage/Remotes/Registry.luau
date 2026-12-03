-- Resolves the remote instances declared in default.project.json.
-- Both server and client require this module once at startup.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local remotes = ReplicatedStorage:WaitForChild("Remotes")

local Registry = {
	-- Client -> Server
	RequestAction = remotes:WaitForChild("RequestAction"),

	-- Server -> Client
	PlayerDataUpdated = remotes:WaitForChild("PlayerDataUpdated"),
	RestaurantUpdated = remotes:WaitForChild("RestaurantUpdated"),
	CustomerUpdated = remotes:WaitForChild("CustomerUpdated"),
	OrderUpdated = remotes:WaitForChild("OrderUpdated"),
	KitchenUpdated = remotes:WaitForChild("KitchenUpdated"),
	LeaderboardUpdated = remotes:WaitForChild("LeaderboardUpdated"),
	MatchStateUpdated = remotes:WaitForChild("MatchStateUpdated"),
	Notify = remotes:WaitForChild("Notify"),
}

return Registry
