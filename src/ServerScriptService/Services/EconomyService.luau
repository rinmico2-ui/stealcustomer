-- The only module allowed to change coin balances. All amounts are validated
-- and all rewards are calculated on the server.

local Balance = require(game.ReplicatedStorage.Shared.Config.Balance)

local EconomyService = {
	Name = "EconomyService",
	Priority = 20,
	_data = nil :: any,
}

function EconomyService:Init(context: any)
	self._data = context:Get("DataService")
end

function EconomyService:Start() end

function EconomyService:GetBalance(player: Player): number
	local data = self._data:Get(player)
	return data and data.Money or 0
end

function EconomyService:IsValidAmount(amount: any): boolean
	return type(amount) == "number" and amount > 0 and amount <= Balance.MaxMoneyPerTransaction and amount % 1 == 0
end

function EconomyService:CanAfford(player: Player, cost: number): boolean
	return self:IsValidAmount(cost) and self:GetBalance(player) >= cost
end

function EconomyService:Debit(player: Player, amount: number, reason: string): (boolean, string?)
	if not self:IsValidAmount(amount) then
		return false, "Invalid cost"
	end

	local data = self._data:Get(player)
	if not data or data.Money < amount then
		return false, "Not enough coins"
	end

	self._data:Patch(player, { Money = data.Money - amount })
	return true, nil
end

function EconomyService:Credit(player: Player, amount: number, reason: string): (boolean, string?)
	if not self:IsValidAmount(amount) then
		return false, "Invalid reward"
	end

	local data = self._data:Get(player)
	if not data then
		return false, "Player data missing"
	end

	self._data:Patch(player, { Money = data.Money + amount })
	return true, nil
end

return EconomyService
