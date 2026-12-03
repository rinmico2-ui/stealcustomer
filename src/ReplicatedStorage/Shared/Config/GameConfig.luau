-- Game-wide constants shared by server and client.
-- Gameplay tuning lives in Balance.luau; presentation-only values may live here.

type GameConfig = {
	DisplayName: string,
	InternalName: string,
	Version: string,
	MaxPlayers: number,
	StartingMoney: number,
	StartingReputation: number,
	DataStoreName: string,
	TickRate: number,
	SaveIntervalSeconds: number,
}

local GameConfig: GameConfig = {
	DisplayName = "Steal My Customers!",
	InternalName = "StealMyCustomers",
	Version = "0.2.0",
	MaxPlayers = 12,
	StartingMoney = 500,
	StartingReputation = 0,
	DataStoreName = "StealMyCustomers_PlayerData_v1",
	TickRate = 20,
	SaveIntervalSeconds = 60,
}

return GameConfig
