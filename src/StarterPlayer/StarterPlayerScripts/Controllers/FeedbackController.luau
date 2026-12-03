-- Purely visual presentation layer: reward popups and customer-arrival callouts.
-- It reacts to existing remote traffic and never changes gameplay state.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Registry = require(game.ReplicatedStorage.Remotes.Registry)

local FeedbackController = {
	Name = "FeedbackController",
	Priority = 15,
	_gui = nil :: ScreenGui?,
	_knownCustomers = {} :: { [string]: boolean },
}

function FeedbackController:Init() end

function FeedbackController:Start()
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	local gui = Instance.new("ScreenGui")
	gui.Name = "GameFeedback"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.Parent = playerGui
	self._gui = gui

	Registry.Notify.OnClientEvent:Connect(function(message: string, _kind: string?)
		if message:find("+", 1, true) and message:find("coins", 1, true) then
			self:RewardPopup(message)
		end
	end)

	Registry.CustomerUpdated.OnClientEvent:Connect(function(snapshot: any)
		for _, customer in ipairs(snapshot or {}) do
			if not self._knownCustomers[customer.Id] then
				self._knownCustomers[customer.Id] = true
				self:Announce("NEW CUSTOMER ARRIVED!")
			end
		end
	end)
end

function FeedbackController:makeText(text: string, position: UDim2, color: Color3, size: UDim2): TextLabel
	local label = Instance.new("TextLabel")
	label.Size = size
	label.Position = position
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextColor3 = color
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.Parent = self._gui
	return label
end

function FeedbackController:RewardPopup(message: string)
	local label = self:makeText(
		message:upper(),
		UDim2.fromScale(0.5, 0.46),
		Color3.fromRGB(255, 209, 102),
		UDim2.new(0.32, 0, 0.07, 0)
	)

	local tween = TweenService:Create(label, TweenInfo.new(1.1), {
		Position = UDim2.fromScale(0.5, 0.32),
		TextTransparency = 1,
	})
	tween:Play()
	tween.Completed:Once(function()
		label:Destroy()
	end)
end

function FeedbackController:Announce(message: string)
	local label =
		self:makeText(message, UDim2.fromScale(0.5, 0.18), Color3.fromRGB(79, 209, 165), UDim2.new(0.34, 0, 0.055, 0))

	local tween = TweenService:Create(label, TweenInfo.new(1.3), {
		Position = UDim2.fromScale(0.5, 0.13),
		TextTransparency = 1,
	})
	tween:Play()
	tween.Completed:Once(function()
		label:Destroy()
	end)
end

return FeedbackController
