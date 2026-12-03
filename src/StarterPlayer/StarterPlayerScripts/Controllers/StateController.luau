-- Client-side cache of server snapshots. It never computes or stores authority.

local Registry = require(game.ReplicatedStorage.Remotes.Registry)

local StateController = {
	Name = "StateController",
	Priority = 5,
	_state = {
		playerData = nil :: any,
		restaurants = {} :: { [string]: any },
		customers = {} :: { [string]: any },
		orders = {} :: { [string]: any },
		kitchen = nil :: any,
		recipes = {} :: { [string]: any },
	},
	_listeners = {} :: { (state: { [string]: any }) -> () },
	_notifyListeners = {} :: { (message: string, kind: string?) -> () },
}

function StateController:Init()
	Registry.PlayerDataUpdated.OnClientEvent:Connect(function(snapshot: any)
		self._state.playerData = snapshot
		self:Emit()
	end)

	Registry.RestaurantUpdated.OnClientEvent:Connect(function(snapshot: any)
		self._state.restaurants = snapshot or {}
		self:Emit()
	end)

	Registry.CustomerUpdated.OnClientEvent:Connect(function(snapshot: any)
		self._state.customers = snapshot or {}
		self:Emit()
	end)

	Registry.OrderUpdated.OnClientEvent:Connect(function(snapshot: any)
		self._state.orders = snapshot or {}
		self:Emit()
	end)

	Registry.KitchenUpdated.OnClientEvent:Connect(function(snapshot: any)
		self._state.kitchen = snapshot
		self:Emit()
	end)

	Registry.Notify.OnClientEvent:Connect(function(message: string, kind: string?)
		for _, listener in ipairs(self._notifyListeners) do
			listener(message, kind)
		end
	end)
end

function StateController:Start()
	local response = Registry.RequestAction:InvokeServer({ action = "get_initial_state" })
	if type(response) == "table" and response.ok and type(response.data) == "table" then
		for key, value in pairs(response.data) do
			self._state[key] = value
		end
		self:Emit()
	end
end

function StateController:Get(): { [string]: any }
	return self._state
end

function StateController:Subscribe(listener: (state: { [string]: any }) -> ())
	table.insert(self._listeners, listener)
	listener(self._state)
end

function StateController:OnNotification(listener: (message: string, kind: string?) -> ())
	table.insert(self._notifyListeners, listener)
end

function StateController:Emit()
	for _, listener in ipairs(self._listeners) do
		listener(self._state)
	end
end

return StateController
