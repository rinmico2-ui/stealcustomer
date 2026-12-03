-- Compact, professional HUD. All values come from server snapshots;
-- buttons only send intent through RequestAction.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Registry = require(game.ReplicatedStorage.Remotes.Registry)

local COLORS = {
	Cocoa = Color3.fromRGB(43, 27, 23),
	Cream = Color3.fromRGB(255, 250, 240),
	Gold = Color3.fromRGB(255, 209, 102),
	Mint = Color3.fromRGB(79, 209, 165),
	Coral = Color3.fromRGB(255, 138, 61),
	Error = Color3.fromRGB(239, 71, 111),
	Muted = Color3.fromRGB(150, 132, 120),
	Panel = Color3.fromRGB(58, 38, 32),
}

local TITLE_FONT = Enum.Font.GothamBold
local BODY_FONT = Enum.Font.Gotham

local function makeFrame(
	name: string,
	parent: Instance,
	size: UDim2,
	position: UDim2,
	anchor: Vector2,
	color: Color3,
	transparency: number,
	radius: number?
): Frame
	local element = Instance.new("Frame")
	element.Name = name
	element.Size = size
	element.Position = position
	element.AnchorPoint = anchor
	element.BackgroundColor3 = color
	element.BackgroundTransparency = transparency
	element.BorderSizePixel = 0
	element.Parent = parent

	if radius then
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, radius)
		corner.Parent = element
	end

	return element
end

local function makeLabel(
	name: string,
	parent: Instance,
	text: string,
	size: UDim2,
	position: UDim2,
	anchor: Vector2,
	font: Enum.Font,
	color: Color3,
	textSize: number?
): TextLabel
	local element = Instance.new("TextLabel")
	element.Name = name
	element.Size = size
	element.Position = position
	element.AnchorPoint = anchor
	element.BackgroundTransparency = 1
	element.Text = text
	element.Font = font
	element.TextColor3 = color
	element.TextWrapped = false

	if textSize then
		element.TextScaled = false
		element.TextSize = textSize
	else
		element.TextScaled = true
	end

	element.Parent = parent
	return element
end

local function makeButton(
	name: string,
	parent: Instance,
	text: string,
	size: UDim2,
	position: UDim2,
	color: Color3,
	textSize: number,
	onClick: () -> ()
): TextButton
	local element = Instance.new("TextButton")
	element.Name = name
	element.Size = size
	element.Position = position
	element.BackgroundColor3 = color
	element.BorderSizePixel = 0
	element.Font = TITLE_FONT
	element.Text = text
	element.TextColor3 = COLORS.Cocoa
	element.TextScaled = false
	element.TextSize = textSize
	element.Parent = parent

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = element

	local stroke = Instance.new("UIStroke")
	stroke.Color = COLORS.Cream
	stroke.Thickness = 1.5
	stroke.Parent = element

	element.MouseButton1Click:Connect(onClick)
	return element
end

local HUDController = {
	Name = "HUDController",
	Priority = 10,
	_state = nil :: any,
	_gui = nil :: ScreenGui?,
	_plotIndex = 0,
}

function HUDController:Init()
	self._state = require(script.Parent:WaitForChild("StateController"))
end

function HUDController:Start()
	self:Build()
	self._state:Subscribe(function(state: { [string]: any })
		self:Render(state)
	end)
	self._state:OnNotification(function(message: string, kind: string?)
		self:Toast(message, kind)
	end)
	self:BindKeys()
	self:StartProgressTimer()
end

function HUDController:Invoke(payload: { [string]: any })
	task.spawn(function()
		local response = Registry.RequestAction:InvokeServer(payload)
		if type(response) == "table" and response.ok == false then
			self:Toast(response.reason or "That action failed.", "error")
		end
	end)
end

function HUDController:Build()
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "GameHUD"
	screenGui.ResetOnSpawn = false
	screenGui.IgnoreGuiInset = true
	screenGui.Parent = playerGui
	self._gui = screenGui

	-- Top bar: fixed 56px height, compact pills.
	local topBar = makeFrame(
		"TopBar",
		screenGui,
		UDim2.new(0.94, 0, 0, 56),
		UDim2.new(0.03, 0, 0, 12),
		Vector2.new(0, 0),
		COLORS.Panel,
		0.15,
		14
	)

	local moneyPill = makeFrame(
		"MoneyPill",
		topBar,
		UDim2.new(0, 190, 0, 34),
		UDim2.new(0, 12, 0, 11),
		Vector2.new(0, 0),
		COLORS.Gold,
		0,
		17
	)
	self.moneyLabel = makeLabel(
		"Money",
		moneyPill,
		"500 COINS",
		UDim2.new(1, -16, 1, 0),
		UDim2.new(0, 8, 0, 0),
		Vector2.new(0, 0),
		TITLE_FONT,
		COLORS.Cocoa,
		17
	)

	self.restaurantLabel = makeLabel(
		"RestaurantName",
		topBar,
		"Finding your restaurant...",
		UDim2.new(0.48, 0, 0, 34),
		UDim2.new(0.26, 0, 0, 11),
		Vector2.new(0, 0),
		TITLE_FONT,
		COLORS.Cream,
		16
	)

	local plotPill = makeFrame(
		"PlotPill",
		topBar,
		UDim2.new(0, 104, 0, 34),
		UDim2.new(1, -116, 0, 11),
		Vector2.new(0, 0),
		COLORS.Mint,
		0,
		17
	)
	self.plotLabel = makeLabel(
		"Plot",
		plotPill,
		"—",
		UDim2.new(1, -12, 1, 0),
		UDim2.new(0, 6, 0, 0),
		Vector2.new(0, 0),
		TITLE_FONT,
		COLORS.Cocoa,
		15
	)

	makeLabel(
		"ControlsHint",
		screenGui,
		"E cook  •  R collect  •  F serve  •  U upgrade",
		UDim2.new(0, 360, 0, 18),
		UDim2.new(0.03, 0, 0, 74),
		Vector2.new(0, 0),
		BODY_FONT,
		COLORS.Cream,
		12
	)

	-- Order card: fixed 320x150 in the top-right.
	local orderCard = makeFrame(
		"OrderCard",
		screenGui,
		UDim2.new(0, 320, 0, 150),
		UDim2.new(1, -334, 0, 80),
		Vector2.new(0, 0),
		COLORS.Cream,
		0.05,
		16
	)
	makeLabel(
		"OrderTitle",
		orderCard,
		"CURRENT ORDER",
		UDim2.new(1, -24, 0, 20),
		UDim2.new(0, 12, 0, 10),
		Vector2.new(0, 0),
		TITLE_FONT,
		COLORS.Coral,
		12
	)
	self.customerLabel = makeLabel(
		"Customer",
		orderCard,
		"No customer yet",
		UDim2.new(1, -24, 0, 26),
		UDim2.new(0, 12, 0, 34),
		Vector2.new(0, 0),
		BODY_FONT,
		COLORS.Cocoa,
		16
	)
	self.orderLabel = makeLabel(
		"Order",
		orderCard,
		"Waiting for a customer",
		UDim2.new(1, -24, 0, 30),
		UDim2.new(0, 12, 0, 64),
		Vector2.new(0, 0),
		TITLE_FONT,
		COLORS.Cocoa,
		18
	)
	self.orderHint = makeLabel(
		"OrderHint",
		orderCard,
		"Cook a burger, then serve it.",
		UDim2.new(1, -24, 0, 22),
		UDim2.new(0, 12, 0, 112),
		Vector2.new(0, 0),
		BODY_FONT,
		COLORS.Muted,
		12
	)

	-- Cooking panel: 440x50, sits just above the action bar.
	local cookPanel = makeFrame(
		"CookPanel",
		screenGui,
		UDim2.new(0, 440, 0, 50),
		UDim2.new(0.5, 0, 1, -100),
		Vector2.new(0.5, 1),
		COLORS.Panel,
		0.12,
		12
	)
	self.cookLabel = makeLabel(
		"CookStatus",
		cookPanel,
		"Grill idle",
		UDim2.new(1, -24, 0, 20),
		UDim2.new(0, 12, 0, 5),
		Vector2.new(0, 0),
		TITLE_FONT,
		COLORS.Cream,
		13
	)
	local progressBack = makeFrame(
		"ProgressBack",
		cookPanel,
		UDim2.new(1, -24, 0, 12),
		UDim2.new(0, 12, 0, 30),
		Vector2.new(0, 0),
		COLORS.Cocoa,
		0,
		6
	)
	self.cookFill = makeFrame(
		"ProgressFill",
		progressBack,
		UDim2.fromScale(0, 1),
		UDim2.fromScale(0, 0),
		Vector2.new(0, 0),
		COLORS.Mint,
		0,
		6
	)

	self.heldLabel = makeLabel(
		"HeldBurgers",
		screenGui,
		"Burgers ready: 0",
		UDim2.new(0, 180, 0, 18),
		UDim2.new(0.03, 0, 1, -112),
		Vector2.new(0, 1),
		BODY_FONT,
		COLORS.Cream,
		12
	)

	-- Action bar: fixed 72px height, compact 46px buttons.
	local actionBar = makeFrame(
		"ActionBar",
		screenGui,
		UDim2.new(0.94, 0, 0, 72),
		UDim2.new(0.03, 0, 1, -12),
		Vector2.new(0, 1),
		COLORS.Panel,
		0.12,
		14
	)

	self.cookButton = makeButton(
		"CookButton",
		actionBar,
		"Cook • 40",
		UDim2.new(0.225, 0, 0, 46),
		UDim2.new(0.02, 0, 0, 13),
		COLORS.Coral,
		18,
		function()
			if self._plotIndex > 0 then
				self:Invoke({ action = "start_cook", recipeId = "Burger", plotIndex = self._plotIndex })
			end
		end
	)

	self.collectButton = makeButton(
		"CollectButton",
		actionBar,
		"Collect",
		UDim2.new(0.225, 0, 0, 46),
		UDim2.new(0.26, 0, 0, 13),
		COLORS.Mint,
		18,
		function()
			self:Invoke({ action = "collect_burger" })
		end
	)

	self.serveButton = makeButton(
		"ServeButton",
		actionBar,
		"Serve",
		UDim2.new(0.225, 0, 0, 46),
		UDim2.new(0.5, 0, 0, 13),
		COLORS.Gold,
		18,
		function()
			local customer = self:FirstWaitingCustomer()
			if customer then
				self:Invoke({ action = "serve_order", customerId = customer.Id })
			else
				self:Toast("No customer is waiting.", "error")
			end
		end
	)

	self.upgradeButton = makeButton(
		"UpgradeButton",
		actionBar,
		"Upgrade",
		UDim2.new(0.225, 0, 0, 46),
		UDim2.new(0.74, 0, 0, 13),
		COLORS.Cream,
		18,
		function()
			self:Invoke({ action = "purchase_upgrade" })
		end
	)

	self.toastContainer = makeFrame(
		"Toasts",
		screenGui,
		UDim2.new(0, 300, 0, 150),
		UDim2.new(1, -314, 0, 244),
		Vector2.new(0, 0),
		COLORS.Cocoa,
		1,
		0
	)
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 6)
	layout.Parent = self.toastContainer
end

function HUDController:FirstWaitingCustomer(): { [string]: any }?
	for _, customer in ipairs(self._state:Get().customers or {}) do
		if customer.State == "Waiting" then
			return customer
		end
	end
	return nil
end

function HUDController:OwnRestaurant(): { [string]: any }?
	for _, restaurant in ipairs(self._state:Get().restaurants or {}) do
		if restaurant.OwnerId == Players.LocalPlayer.UserId then
			return restaurant
		end
	end
	return nil
end

function HUDController:Render(state: { [string]: any })
	local data = state.playerData
	local restaurant = self:OwnRestaurant()
	local kitchen = state.kitchen
	local recipe = state.recipes and state.recipes.Burger
	local customer = self:FirstWaitingCustomer()

	self.moneyLabel.Text = `{data and data.Money or 0} COINS`
	self.restaurantLabel.Text = restaurant and `{restaurant.Name}  •  LV.{restaurant.Level}`
		or "Finding your restaurant..."
	self._plotIndex = restaurant and restaurant.PlotIndex or 0
	self.plotLabel.Text = restaurant and `PLOT {restaurant.PlotIndex}` or "—"

	self.customerLabel.Text = customer and customer.Name or "No customer yet"
	self.orderLabel.Text = customer and "BURGER" or "Waiting for a customer"
	self.orderHint.Text = kitchen and kitchen.heldBurgers > 0 and "Burger ready — serve it!"
		or "Cook a burger, then serve it."

	if kitchen and kitchen.recipeId then
		self.cookLabel.Text = kitchen.ready and "Burger ready - collect it!" or `Cooking {kitchen.recipeName}...`
		self.cookFill.BackgroundColor3 = kitchen.ready and COLORS.Mint or COLORS.Gold
	else
		self.cookLabel.Text = "Grill idle"
		self.cookFill.Size = UDim2.fromScale(0, 1)
	end

	self.heldLabel.Text = `Burgers ready: {kitchen and kitchen.heldBurgers or 0}`

	local money = data and data.Money or 0
	local cost = recipe and recipe.Cost or 0
	self.cookButton.Text = `Cook • {cost}`
	self.cookButton.Interactable = restaurant ~= nil and kitchen ~= nil and not kitchen.recipeId and money >= cost
	self.collectButton.Interactable = kitchen ~= nil and kitchen.ready == true
	self.serveButton.Interactable = customer ~= nil and kitchen ~= nil and kitchen.heldBurgers > 0
	self.upgradeButton.Text = restaurant and restaurant.UpgradeCost and `Upgrade • {restaurant.UpgradeCost}`
		or "Upgrade"
	self.upgradeButton.Interactable = restaurant ~= nil
		and restaurant.UpgradeCost ~= nil
		and money >= restaurant.UpgradeCost
end

function HUDController:StartProgressTimer()
	task.spawn(function()
		while true do
			local kitchen = self._state:Get().kitchen
			if kitchen and kitchen.recipeId and not kitchen.ready then
				local duration = math.max(1, kitchen.readyAt - kitchen.startedAt)
				local ratio = math.clamp((os.time() - kitchen.startedAt) / duration, 0, 1)
				self.cookFill.Size = UDim2.new(ratio, 0, 1, 0)
			end
			task.wait(0.25)
		end
	end)
end

function HUDController:Toast(message: string, kind: string?)
	local toast = makeFrame(
		"Toast",
		self.toastContainer,
		UDim2.new(1, 0, 0, 36),
		UDim2.fromScale(0, 0),
		Vector2.new(0, 0),
		kind == "error" and COLORS.Error or COLORS.Mint,
		1,
		10
	)
	local text = makeLabel(
		"Message",
		toast,
		message,
		UDim2.new(1, -20, 1, 0),
		UDim2.new(0, 10, 0, 0),
		Vector2.new(0, 0),
		TITLE_FONT,
		COLORS.Cocoa,
		13
	)
	text.TextWrapped = true

	local tween = TweenService:Create(toast, TweenInfo.new(0.25), { BackgroundTransparency = 0.05 })
	tween:Play()
	task.delay(3.2, function()
		if toast.Parent then
			toast:Destroy()
		end
	end)
end

function HUDController:BindKeys()
	UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
		if gameProcessed or UserInputService:GetFocusedTextBox() then
			return
		end

		if input.KeyCode == Enum.KeyCode.E then
			if self._plotIndex > 0 then
				self:Invoke({ action = "start_cook", recipeId = "Burger", plotIndex = self._plotIndex })
			end
		elseif input.KeyCode == Enum.KeyCode.R then
			self:Invoke({ action = "collect_burger" })
		elseif input.KeyCode == Enum.KeyCode.F then
			local customer = self:FirstWaitingCustomer()
			if customer then
				self:Invoke({ action = "serve_order", customerId = customer.Id })
			end
		elseif input.KeyCode == Enum.KeyCode.U then
			self:Invoke({ action = "purchase_upgrade" })
		end
	end)
end

return HUDController
