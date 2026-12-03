-- Builds the starter plaza procedurally on the server.
-- Only touches the Workspace folders declared in default.project.json;
-- any other Workspace content is left untouched.

local GameConfig = require(game.ReplicatedStorage.Shared.Config.GameConfig)

type PlotParts = {
	model: Folder,
	station: BasePart,
	upgradeStand: BasePart,
	cookPrompt: ProximityPrompt,
	upgradePrompt: ProximityPrompt,
	signLabel: TextLabel,
	waiting: Vector3,
	spawn: Vector3,
	exit: Vector3,
}

local PLOT_SPACING = 26
local PLOT_COUNT = GameConfig.MaxPlayers

local Palette = {
	Ground = Color3.fromRGB(247, 236, 214),
	Path = Color3.fromRGB(255, 209, 102),
	Platform = Color3.fromRGB(214, 168, 122),
	Wall = Color3.fromRGB(255, 245, 230),
	Coral = Color3.fromRGB(255, 138, 61),
	Mint = Color3.fromRGB(79, 209, 165),
	Wood = Color3.fromRGB(176, 121, 74),
	Station = Color3.fromRGB(62, 62, 70),
	Gold = Color3.fromRGB(255, 209, 102),
	Cocoa = Color3.fromRGB(43, 27, 23),
	Cream = Color3.fromRGB(255, 250, 240),
}

local _plots: { [number]: PlotParts } = {}
local _built = false

local function createPart(
	name: string,
	size: Vector3,
	position: Vector3,
	color: Color3,
	material: Enum.Material,
	parent: Instance
): BasePart
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Position = position
	part.Color = color
	part.Material = material
	part.Anchored = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

local function createPrompt(name: string, actionText: string, parent: BasePart): ProximityPrompt
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = name
	prompt.ActionText = actionText
	prompt.ObjectText = "Kitchen"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.HoldDuration = 0.2
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = parent
	return prompt
end

local function buildPlot(index: number, plotFolder: Instance, spawnFolder: Instance): PlotParts
	local plotX = (index - (PLOT_COUNT + 1) / 2) * PLOT_SPACING
	local model = Instance.new("Folder")
	model.Name = `Plot_{index}`
	model.Parent = plotFolder

	createPart(
		"Platform",
		Vector3.new(22, 0.4, 18),
		Vector3.new(plotX, 0.2, 0),
		Palette.Platform,
		Enum.Material.SmoothPlastic,
		model
	)
	createPart(
		"BackWall",
		Vector3.new(20, 7, 1),
		Vector3.new(plotX, 3.7, -7.5),
		Palette.Wall,
		Enum.Material.SmoothPlastic,
		model
	)
	createPart(
		"LeftWall",
		Vector3.new(1, 7, 14),
		Vector3.new(plotX - 9.5, 3.7, -1),
		Palette.Wall,
		Enum.Material.SmoothPlastic,
		model
	)
	createPart(
		"RightWall",
		Vector3.new(1, 7, 14),
		Vector3.new(plotX + 9.5, 3.7, -1),
		Palette.Wall,
		Enum.Material.SmoothPlastic,
		model
	)

	for stripe = 1, 6 do
		local stripeX = plotX - 8.33 + (stripe - 1) * 3.33
		local color = if stripe % 2 == 0 then Palette.Cream else Palette.Coral
		createPart(
			`Awning_{stripe}`,
			Vector3.new(3.2, 0.35, 3),
			Vector3.new(stripeX, 7.3, -5.5),
			color,
			Enum.Material.SmoothPlastic,
			model
		)
	end

	createPart(
		"Counter",
		Vector3.new(14, 1.2, 2),
		Vector3.new(plotX, 1, -4.5),
		Palette.Mint,
		Enum.Material.SmoothPlastic,
		model
	)

	local station = createPart(
		"GrillStation",
		Vector3.new(3, 2, 2.5),
		Vector3.new(plotX + 6, 1.2, -3.5),
		Palette.Station,
		Enum.Material.Metal,
		model
	)
	local cookPrompt = createPrompt("CookPrompt", "Cook Burger", station)
	cookPrompt.ObjectText = "Grill"

	local upgradeStand = createPart(
		"UpgradeStand",
		Vector3.new(2.5, 2, 2.5),
		Vector3.new(plotX - 6, 1.2, -3.5),
		Palette.Gold,
		Enum.Material.SmoothPlastic,
		model
	)
	local upgradePrompt = createPrompt("UpgradePrompt", "Upgrade Restaurant", upgradeStand)
	upgradePrompt.ObjectText = "Upgrade Stand"

	for tableIndex = 1, 2 do
		local tableX = plotX + (if tableIndex == 1 then -4 else 4)
		createPart(
			`Table_{tableIndex}_Top`,
			Vector3.new(3, 0.2, 3),
			Vector3.new(tableX, 1.15, 2),
			Palette.Wood,
			Enum.Material.Wood,
			model
		)
		createPart(
			`Table_{tableIndex}_Leg`,
			Vector3.new(0.6, 1.1, 0.6),
			Vector3.new(tableX, 0.55, 2),
			Palette.Wood,
			Enum.Material.Wood,
			model
		)
		createPart(
			`Chair_{tableIndex}`,
			Vector3.new(1.2, 0.8, 1.2),
			Vector3.new(tableX, 0.6, 4.3),
			if tableIndex == 1 then Palette.Coral else Palette.Mint,
			Enum.Material.SmoothPlastic,
			model
		)
	end

	local sign = createPart(
		"SignBoard",
		Vector3.new(8, 1.8, 0.3),
		Vector3.new(plotX, 8.6, -7.2),
		Palette.Cocoa,
		Enum.Material.SmoothPlastic,
		model
	)
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "OwnerSign"
	billboard.Size = UDim2.fromOffset(420, 94)
	billboard.MaxDistance = 180
	billboard.AlwaysOnTop = true
	billboard.Parent = sign

	local signLabel = Instance.new("TextLabel")
	signLabel.Name = "OwnerLabel"
	signLabel.Size = UDim2.fromScale(1, 1)
	signLabel.BackgroundTransparency = 1
	signLabel.TextColor3 = Palette.Cream
	signLabel.Font = Enum.Font.GothamBold
	signLabel.TextScaled = true
	signLabel.Text = `Plot {index} — Open`
	signLabel.Parent = billboard

	local waitingPos = Vector3.new(plotX, 0.3, 5.5)
	local waitingMarker =
		createPart("WaitingSpot", Vector3.new(2, 0.08, 2), waitingPos, Palette.Mint, Enum.Material.SmoothPlastic, model)
	waitingMarker.Transparency = 0.6
	waitingMarker.CanCollide = false

	local spawnPos = Vector3.new(plotX, 0.3, 24)
	local spawnMarker = createPart(
		`Spawn_{index}`,
		Vector3.new(2, 0.08, 2),
		spawnPos,
		Palette.Path,
		Enum.Material.SmoothPlastic,
		spawnFolder
	)
	spawnMarker.Transparency = 0.6
	spawnMarker.CanCollide = false

	local light = Instance.new("PointLight")
	light.Color = Palette.Gold
	light.Brightness = 1.1
	light.Range = 32
	light.Parent = createPart(
		"Lamp",
		Vector3.new(0.5, 0.5, 0.5),
		Vector3.new(plotX, 7.8, -3),
		Palette.Gold,
		Enum.Material.Neon,
		model
	)

	return {
		model = model,
		station = station,
		upgradeStand = upgradeStand,
		cookPrompt = cookPrompt,
		upgradePrompt = upgradePrompt,
		signLabel = signLabel,
		waiting = waitingPos,
		spawn = spawnPos,
		exit = Vector3.new(plotX, 0.3, -22),
	}
end

local EnvironmentBuilder = {}

function EnvironmentBuilder.Build()
	if _built then
		return
	end
	_built = true

	local plotFolder = workspace:FindFirstChild("RestaurantPlots")
	if not plotFolder or not plotFolder:IsA("Folder") then
		plotFolder = Instance.new("Folder")
		plotFolder.Name = "RestaurantPlots"
		plotFolder.Parent = workspace
	end

	local spawnFolder = workspace:FindFirstChild("CustomerSpawns")
	if not spawnFolder or not spawnFolder:IsA("Folder") then
		spawnFolder = Instance.new("Folder")
		spawnFolder.Name = "CustomerSpawns"
		spawnFolder.Parent = workspace
	end

	createPart(
		"PlazaFloor",
		Vector3.new(124, 1, 72),
		Vector3.new(0, -0.5, 0),
		Palette.Ground,
		Enum.Material.SmoothPlastic,
		workspace
	)
	createPart(
		"Walkway",
		Vector3.new(114, 0.08, 8),
		Vector3.new(0, 0.04, 17),
		Palette.Path,
		Enum.Material.SmoothPlastic,
		workspace
	)

	for index = 1, PLOT_COUNT do
		_plots[index] = buildPlot(index, plotFolder, spawnFolder)
	end

	local lighting = game:GetService("Lighting")
	lighting.Ambient = Color3.fromRGB(74, 62, 56)
	lighting.OutdoorAmbient = Color3.fromRGB(148, 136, 126)
	lighting.Brightness = 1.35
	lighting.ClockTime = 14
end

function EnvironmentBuilder.GetPlotPosition(index: number): Vector3
	local plot = _plots[index]
	return if plot then Vector3.new(plot.station.Position.X, 0, 0) else Vector3.zero
end

function EnvironmentBuilder.GetPlot(index: number): PlotParts?
	return _plots[index]
end

function EnvironmentBuilder.SetSign(index: number, ownerName: string, level: number)
	local plot = _plots[index]
	if plot then
		plot.signLabel.Text = `{ownerName}  •  Lv.{level}`
	end
end

function EnvironmentBuilder.ClearSign(index: number)
	local plot = _plots[index]
	if plot then
		plot.signLabel.Text = `Plot {index} — Open`
	end
end

function EnvironmentBuilder.ApplyUpgrade(index: number, level: number)
	local plot = _plots[index]
	if not plot or level < 2 then
		return
	end

	local trim = createPart(
		`UpgradeTrim_{level}`,
		Vector3.new(20, 0.18, 0.18),
		Vector3.new(plot.station.Position.X, 7.05, -4),
		Palette.Gold,
		Enum.Material.Neon,
		plot.model
	)
	trim.Name = `UpgradeTrim_Level{level}`

	for _, existing in ipairs(plot.model:GetChildren()) do
		if existing.Name:find("UpgradeTrim_Level") and existing ~= trim then
			existing:Destroy()
		end
	end
end

return EnvironmentBuilder
