-- Owns the in-memory PlayerData cache and pushes snapshots to clients.
-- Persistence is deliberately deferred; nothing here claims to save progress.

local Players = game:GetService("Players")
local GameConfig = require(game.ReplicatedStorage.Shared.Config.GameConfig)
local Types = require(game.ReplicatedStorage.Shared.Types.Types)
local Registry = require(game.ReplicatedStorage.Remotes.Registry)

type PlayerData = Types.PlayerData

local DataService = {
	Name = "DataService",
	Priority = 10,
	_cache = {} :: { [number]: PlayerData },
}

function DataService:Init()
	Players.PlayerAdded:Connect(function(player: Player)
		self:Ensure(player)
	end)

	Players.PlayerRemoving:Connect(function(player: Player)
		self._cache[player.UserId] = nil
	end)
end

function DataService:Start()
	for _, player in Players:GetPlayers() do
		self:Ensure(player)
	end
end

function DataService:Ensure(player: Player): PlayerData
	local data = self._cache[player.UserId]

	if not data then
		data = {
			UserId = player.UserId,
			DisplayName = player.DisplayName,
			Money = GameConfig.StartingMoney,
			Reputation = GameConfig.StartingReputation,
			Restaurant = nil,
			Theme = "Classic",
			Inventory = {},
			Statistics = {
				OrdersServed = 0,
				OrdersExpired = 0,
				TotalRevenue = 0,
				CustomersLured = 0,
				CustomersLost = 0,
			},
			JoinedAt = os.time(),
		}
		self._cache[player.UserId] = data
		self:Push(player)
	end

	return data
end

function DataService:Get(player: Player): PlayerData?
	return self._cache[player.UserId]
end

function DataService:Patch(player: Player, changes: { [string]: any })
	local data = self:Ensure(player)

	for key, value in pairs(changes) do
		(data :: any)[key] = value
	end

	self:Push(player)
end

function DataService:Push(player: Player)
	local data = self._cache[player.UserId]
	if data then
		Registry.PlayerDataUpdated:FireClient(player, self:Snapshot(data))
	end
end

function DataService:Snapshot(data: PlayerData): { [string]: any }
	return {
		UserId = data.UserId,
		DisplayName = data.DisplayName,
		Money = data.Money,
		Reputation = data.Reputation,
		Restaurant = data.Restaurant,
		Theme = data.Theme,
		Inventory = table.clone(data.Inventory),
		Statistics = table.clone(data.Statistics),
		JoinedAt = data.JoinedAt,
	}
end

return DataService
