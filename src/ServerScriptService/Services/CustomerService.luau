-- Spawns one NPC per restaurant, walks it to the ordering spot, and owns its
-- lifecycle. Movement uses Humanoid:MoveTo with bounded timeouts, not per-frame loops.

local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local TweenService = game:GetService("TweenService")
local Balance = require(game.ReplicatedStorage.Shared.Config.Balance)
local Registry = require(game.ReplicatedStorage.Remotes.Registry)
local Environment = require(script.Parent.Parent:WaitForChild("EnvironmentBuilder"))

local CUSTOMER_NAMES = { "Mia", "Leo", "Ava", "Noah", "Zoe", "Kai" }
local SHIRT_COLORS = {
	Color3.fromRGB(255, 138, 61),
	Color3.fromRGB(79, 209, 165),
	Color3.fromRGB(122, 154, 255),
	Color3.fromRGB(255, 209, 102),
}

local CustomerService = {
	Name = "CustomerService",
	Priority = 50,
	_orders = nil :: any,
	_restaurants = nil :: any,
	_customers = {} :: { [string]: { [string]: any } },
	_byRestaurant = {} :: { [string]: string },
}

local function buildModel(customerName: string, shirtColor: Color3)
	local model = Instance.new("Model")
	model.Name = `Customer_{customerName}`

	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Size = Vector3.new(2, 2, 1)
	root.Transparency = 1
	root.CanCollide = false
	root.Parent = model

	local function addPart(name: string, size: Vector3, offset: Vector3, color: Color3)
		local part = Instance.new("Part")
		part.Name = name
		part.Size = size
		part.Position = offset
		part.Color = color
		part.Material = Enum.Material.SmoothPlastic
		part.Parent = model

		local weld = Instance.new("WeldConstraint")
		weld.Part0 = root
		weld.Part1 = part
		weld.Parent = root
		return part
	end

	local skin = Color3.fromRGB(255, 224, 189)
	addPart("Torso", Vector3.new(2, 2, 1), Vector3.new(0, 0.5, 0), shirtColor)
	local head = addPart("Head", Vector3.new(1.6, 1.6, 1.6), Vector3.new(0, 2, 0), skin)
	addPart("LeftArm", Vector3.new(0.7, 1.8, 0.7), Vector3.new(-1.3, 0.7, 0), shirtColor)
	addPart("RightArm", Vector3.new(0.7, 1.8, 0.7), Vector3.new(1.3, 0.7, 0), shirtColor)
	addPart("LeftLeg", Vector3.new(0.7, 1.8, 0.7), Vector3.new(-0.5, -1.2, 0), Color3.fromRGB(72, 84, 110))
	addPart("RightLeg", Vector3.new(0.7, 1.8, 0.7), Vector3.new(0.5, -1.2, 0), Color3.fromRGB(72, 84, 110))

	local humanoid = Instance.new("Humanoid")
	humanoid.Name = "Humanoid"
	humanoid.RigType = Enum.HumanoidRigType.R6
	humanoid.WalkSpeed = Balance.CustomerWalkSpeed
	humanoid.Parent = model
	model.PrimaryPart = root

	local billboard = Instance.new("BillboardGui")
	billboard.Name = "OrderIndicator"
	billboard.Size = UDim2.fromOffset(280, 110)
	billboard.StudsToPixels = 14
	billboard.MaxDistance = 140
	billboard.Parent = head

	local background = Instance.new("Frame")
	background.Size = UDim2.fromScale(1, 1)
	background.BackgroundColor3 = Color3.fromRGB(43, 27, 23)
	background.BackgroundTransparency = 0.15
	background.Parent = billboard
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.25, 0)
	corner.Parent = background

	local orderLabel = Instance.new("TextLabel")
	orderLabel.Name = "OrderLabel"
	orderLabel.Size = UDim2.new(1, 0, 0.62, 0)
	orderLabel.BackgroundTransparency = 1
	orderLabel.Text = "BURGER"
	orderLabel.TextColor3 = Color3.fromRGB(255, 250, 240)
	orderLabel.Font = Enum.Font.GothamBold
	orderLabel.TextScaled = true
	orderLabel.Parent = background

	local patienceBack = Instance.new("Frame")
	patienceBack.Size = UDim2.new(0.82, 0, 0.12, 0)
	patienceBack.Position = UDim2.fromScale(0.09, 0.74)
	patienceBack.BackgroundColor3 = Color3.fromRGB(255, 245, 230)
	patienceBack.Parent = background
	local barCorner = Instance.new("UICorner")
	barCorner.CornerRadius = UDim.new(0.5, 0)
	barCorner.Parent = patienceBack

	local patienceBar = Instance.new("Frame")
	patienceBar.Size = UDim2.new(1, 0, 1, 0)
	patienceBar.BackgroundColor3 = Color3.fromRGB(79, 209, 165)
	patienceBar.Parent = patienceBack
	local fillCorner = Instance.new("UICorner")
	fillCorner.CornerRadius = UDim.new(0.5, 0)
	fillCorner.Parent = patienceBar

	return model, humanoid, root, orderLabel, patienceBar
end

function CustomerService:Init(context: any)
	self._orders = context:Get("OrderService")
	self._restaurants = context:Get("RestaurantService")

	Players.PlayerAdded:Connect(function(player: Player)
		task.delay(0.3, function()
			local restaurant = self._restaurants:GetByOwner(player)
			if restaurant then
				self:SpawnForRestaurant(restaurant)
			end
		end)
	end)

	Players.PlayerRemoving:Connect(function(player: Player)
		for customerId, record in pairs(self._customers) do
			if record.OwnerId == player.UserId then
				self:DestroyRecord(customerId)
			end
		end
	end)
end

function CustomerService:Start()
	for _, restaurant in self._restaurants:GetAll() do
		self:SpawnForRestaurant(restaurant)
	end
end

function CustomerService:SpawnForRestaurant(restaurant: { [string]: any })
	if self._byRestaurant[restaurant.Id] then
		return
	end

	local plot = Environment.GetPlot(restaurant.PlotIndex)
	if not plot then
		return
	end

	local seed = math.random(1, #CUSTOMER_NAMES)
	local customerName = CUSTOMER_NAMES[seed]
	local shirtColor = SHIRT_COLORS[math.random(1, #SHIRT_COLORS)]
	local model, humanoid, root, orderLabel, patienceBar = buildModel(customerName, shirtColor)
	model:PivotTo(CFrame.new(plot.spawn + Vector3.new(0, 2.1, 0)))

	local customerId = HttpService:GenerateGUID(false)
	local record = {
		Id = customerId,
		Name = customerName,
		RestaurantId = restaurant.Id,
		OwnerId = restaurant.OwnerId,
		PlotIndex = restaurant.PlotIndex,
		Model = model,
		Humanoid = humanoid,
		Root = root,
		OrderLabel = orderLabel,
		PatienceBar = patienceBar,
		State = "Entering",
		OrderId = nil,
		Active = true,
		Connections = {},
	}

	self._customers[customerId] = record
	self._byRestaurant[restaurant.Id] = customerId
	self:Broadcast()

	local arrived = false
	local moveConnection
	moveConnection = humanoid.MoveToFinished:Connect(function(reached: boolean)
		arrived = true
		if moveConnection then
			moveConnection:Disconnect()
		end
		if not record.Active then
			return
		end
		if reached then
			self:OnArrived(record)
		else
			self:DestroyRecord(customerId)
		end
	end)
	table.insert(record.Connections, moveConnection)

	humanoid:MoveTo(plot.waiting)

	task.delay(20, function()
		if record.Active and not arrived then
			self:DestroyRecord(customerId)
		end
	end)
end

function CustomerService:OnArrived(record: { [string]: any })
	record.State = "Waiting"
	record.OrderId = self._orders:PlaceOrder(record.Id, record.RestaurantId, "Burger")
	record.OrderLabel.Text = "BURGER"
	self:Broadcast()
	self:RunPatience(record)
end

function CustomerService:RunPatience(record: { [string]: any })
	local expiresAt = os.time() + Balance.CustomerPatienceSeconds

	task.spawn(function()
		while record.Active and record.State == "Waiting" and os.time() < expiresAt do
			local ratio = math.clamp((expiresAt - os.time()) / Balance.CustomerPatienceSeconds, 0, 1)
			local tween = TweenService:Create(record.PatienceBar, TweenInfo.new(0.4), {
				Size = UDim2.new(ratio, 0, 1, 0),
				BackgroundColor3 = if ratio > 0.4 then Color3.fromRGB(79, 209, 165) else Color3.fromRGB(239, 71, 111),
			})
			tween:Play()
			task.wait(1)
		end

		if record.Active and record.State == "Waiting" then
			self:OnExpired(record)
		end
	end)
end

function CustomerService:IsWaiting(customerId: string): boolean
	local record = self._customers[customerId]
	return record ~= nil and record.State == "Waiting"
end

function CustomerService:OnServed(customerId: string)
	local record = self._customers[customerId]
	if not record or not record.Active then
		return
	end

	record.State = "Leaving"
	record.OrderLabel.Text = "THANKS!"
	local tween = TweenService:Create(record.OrderLabel, TweenInfo.new(0.3), {
		TextColor3 = Color3.fromRGB(79, 209, 165),
	})
	tween:Play()
	self:Broadcast()

	task.wait(1.2)
	if record.Active then
		self:WalkOut(record)
	end
end

function CustomerService:OnExpired(customerId: string)
	local record = self._customers[customerId]
	if not record or not record.Active then
		return
	end

	record.State = "Leaving"
	record.OrderLabel.Text = "TOO SLOW"
	self._orders:Expire(customerId)
	self:Broadcast()

	task.wait(0.8)
	if record.Active then
		self:WalkOut(record)
	end
end

function CustomerService:WalkOut(record: { [string]: any })
	local plot = Environment.GetPlot(record.PlotIndex)
	if not plot then
		self:DestroyRecord(record.Id)
		return
	end

	local leaveConnection
	leaveConnection = record.Humanoid.MoveToFinished:Connect(function()
		if leaveConnection then
			leaveConnection:Disconnect()
		end
		self:DestroyRecord(record.Id)
	end)
	table.insert(record.Connections, leaveConnection)
	record.Humanoid:MoveTo(plot.exit)

	task.delay(15, function()
		if record.Active then
			self:DestroyRecord(record.Id)
		end
	end)
end

function CustomerService:DestroyRecord(customerId: string)
	local record = self._customers[customerId]
	if not record or not record.Active then
		return
	end

	record.Active = false
	for _, connection in ipairs(record.Connections) do
		connection:Disconnect()
	end
	record.Model:Destroy()
	self._customers[customerId] = nil
	if self._byRestaurant[record.RestaurantId] == customerId then
		self._byRestaurant[record.RestaurantId] = nil
	end
	self:Broadcast()

	local restaurantId = record.RestaurantId
	task.delay(Balance.CustomerRespawnDelay, function()
		local restaurant = self._restaurants:GetById(restaurantId)
		if restaurant then
			self:SpawnForRestaurant(restaurant)
		end
	end)
end

function CustomerService:GetSnapshotForOwner(userId: number)
	local result = {}
	for _, record in pairs(self._customers) do
		if record.OwnerId == userId and record.Active then
			table.insert(result, {
				Id = record.Id,
				Name = record.Name,
				State = record.State,
				RestaurantId = record.RestaurantId,
				OrderId = record.OrderId,
			})
		end
	end
	return result
end

function CustomerService:Broadcast()
	for _, player in Players:GetPlayers() do
		Registry.CustomerUpdated:FireClient(player, self:GetSnapshotForOwner(player.UserId))
	end
end

return CustomerService
