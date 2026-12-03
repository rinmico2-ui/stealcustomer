-- Builds the stylized restaurant district on the server at runtime.
-- Public API is preserved for gameplay systems:
--   Build, GetPlotPosition, GetPlot, SetSign, ClearSign, ApplyUpgrade
-- Only Workspace containers declared in default.project.json (plus self-healing
-- folders) are modified; unrelated Workspace content is left alone.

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

local PLOT_SPACING = 32
local PLOT_COUNT = GameConfig.MaxPlayers

local Palette = {
	Ground = Color3.fromRGB(245, 235, 218),
	Pavement = Color3.fromRGB(255, 250, 240),
	PavementLine = Color3.fromRGB(255, 209, 102),
	Road = Color3.fromRGB(96, 102, 122),
	RoadLine = Color3.fromRGB(255, 245, 220),
	Sidewalk = Color3.fromRGB(226, 214, 196),
	Wood = Color3.fromRGB(176, 121, 74),
	Stone = Color3.fromRGB(224, 220, 212),
	Cocoa = Color3.fromRGB(43, 27, 23),
	Cream = Color3.fromRGB(255, 250, 240),
	Water = Color3.fromRGB(126, 205, 232),
	LeafDark = Color3.fromRGB(63, 145, 112),
	LeafLight = Color3.fromRGB(105, 190, 138),
	FlowerPink = Color3.fromRGB(255, 145, 180),
	FlowerGold = Color3.fromRGB(255, 209, 102),
	FlowerWhite = Color3.fromRGB(255, 250, 240),
	Glass = Color3.fromRGB(190, 230, 245),
	Station = Color3.fromRGB(62, 62, 70),
	Metal = Color3.fromRGB(150, 160, 172),
	WarmLight = Color3.fromRGB(255, 214, 150),
}

local PlotAccents = {
	Color3.fromRGB(255, 138, 61),
	Color3.fromRGB(79, 209, 165),
	Color3.fromRGB(122, 178, 255),
	Color3.fromRGB(255, 209, 102),
}

local _plots: { [number]: PlotParts } = {}
local _built = false

local function block(
	name: string,
	size: Vector3,
	position: Vector3,
	color: Color3,
	material: Enum.Material?,
	parent: Instance,
	transparency: number?
): BasePart
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Position = position
	part.Color = color
	part.Material = material or Enum.Material.SmoothPlastic
	part.Anchored = true
	part.CanCollide = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Transparency = transparency or 0
	part.Parent = parent
	return part
end

local function orb(
	name: string,
	diameter: number,
	position: Vector3,
	color: Color3,
	material: Enum.Material?,
	parent: Instance,
	transparency: number?
): BasePart
	local part = Instance.new("Part")
	part.Name = name
	part.Shape = Enum.PartType.Ball
	part.Size = Vector3.new(diameter, diameter, diameter)
	part.Position = position
	part.Color = color
	part.Material = material or Enum.Material.SmoothPlastic
	part.Anchored = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Transparency = transparency or 0
	part.Parent = parent
	return part
end

local function addLight(
	name: string,
	color: Color3,
	brightness: number,
	range: number,
	position: Vector3,
	parent: Instance
)
	local housing = orb(name, 0.8, position, color, Enum.Material.Neon, parent, 0)
	local light = Instance.new("PointLight")
	light.Name = `${name}_Light`
	light.Color = color
	light.Brightness = brightness
	light.Range = range
	light.Parent = housing
end

local function ensureFolder(name: string, parent: Instance): Folder
	local folder = parent:FindFirstChild(name)
	if not folder or not folder:IsA("Folder") then
		folder = Instance.new("Folder")
		folder.Name = name
		folder.Parent = parent
	end
	return folder :: Folder
end

local function buildPlaza(decor: Folder)
	block(
		"PlazaFloor",
		Vector3.new(180, 1, 124),
		Vector3.new(0, -0.5, 0),
		Palette.Ground,
		Enum.Material.SmoothPlastic,
		decor
	)

	block(
		"CentralPavement",
		Vector3.new(58, 0.08, 58),
		Vector3.new(0, 0.04, 0),
		Palette.Pavement,
		Enum.Material.SmoothPlastic,
		decor
	)

	for stripe = 1, 8 do
		local angle = (stripe - 1) * 22.5
		local line = block(
			`PavementLine_{stripe}`,
			Vector3.new(52, 0.06, 0.5),
			Vector3.new(0, 0.1, 0),
			Palette.PavementLine,
			Enum.Material.SmoothPlastic,
			decor
		)
		line.Orientation = Vector3.new(0, angle, 0)
		line.CanCollide = false
	end

	-- Road, sidewalks, and dashed centre line.
	block(
		"Road",
		Vector3.new(180, 0.08, 10),
		Vector3.new(0, 0.05, 28),
		Palette.Road,
		Enum.Material.SmoothPlastic,
		decor
	)
	block(
		"NorthSidewalk",
		Vector3.new(180, 0.1, 3),
		Vector3.new(0, 0.1, 21.5),
		Palette.Sidewalk,
		Enum.Material.SmoothPlastic,
		decor
	)
	block(
		"SouthSidewalk",
		Vector3.new(180, 0.1, 3),
		Vector3.new(0, 0.1, 34.5),
		Palette.Sidewalk,
		Enum.Material.SmoothPlastic,
		decor
	)

	for dash = 1, 12 do
		block(
			`RoadDash_{dash}`,
			Vector3.new(4, 0.04, 0.35),
			Vector3.new(-77 + (dash - 1) * 14, 0.11, 28),
			Palette.RoadLine,
			Enum.Material.SmoothPlastic,
			decor,
			0.1
		).CanCollide =
			false
	end

	for index = 1, PLOT_COUNT do
		local plotX = (index - (PLOT_COUNT + 1) / 2) * PLOT_SPACING
		block(
			`PlotPath_{index}`,
			Vector3.new(4.5, 0.08, 14),
			Vector3.new(plotX, 0.08, 10),
			Palette.PavementLine,
			Enum.Material.SmoothPlastic,
			decor
		)
	end

	-- Central fountain.
	block(
		"FountainBase",
		Vector3.new(15, 0.7, 15),
		Vector3.new(0, 0.35, 0),
		Palette.Stone,
		Enum.Material.SmoothPlastic,
		decor
	)
	block(
		"FountainWater",
		Vector3.new(13.4, 0.12, 13.4),
		Vector3.new(0, 0.76, 0),
		Palette.Water,
		Enum.Material.Glass,
		decor,
		0.35
	).CanCollide =
		false
	block(
		"FountainPillar",
		Vector3.new(2.2, 2.6, 2.2),
		Vector3.new(0, 2, 0),
		Palette.Stone,
		Enum.Material.SmoothPlastic,
		decor
	)
	orb("FountainTop", 3, Vector3.new(0, 3.8, 0), Palette.FlowerGold, Enum.Material.Neon, decor, 0)
	for corner = 1, 4 do
		local angle = (corner - 1) * math.pi / 2
		orb(
			`FountainJet_{corner}`,
			1.4,
			Vector3.new(math.cos(angle) * 4.8, 1.4, math.sin(angle) * 4.8),
			Palette.Water,
			Enum.Material.Glass,
			decor,
			0.3
		)
	end
	addLight("FountainGlow", Palette.Water, 0.9, 26, Vector3.new(0, 4, 0), decor)

	-- Trees, flowers, benches, bins, and street lamps.
	local treePositions = {
		Vector3.new(-26, 0, -18),
		Vector3.new(26, 0, -18),
		Vector3.new(-26, 0, 16),
		Vector3.new(26, 0, 16),
		Vector3.new(-68, 0, 0),
		Vector3.new(68, 0, 0),
	}

	for treeIndex, treePosition in ipairs(treePositions) do
		block(
			`TreeTrunk_{treeIndex}`,
			Vector3.new(0.9, 3.2, 0.9),
			treePosition + Vector3.new(0, 1.6, 0),
			Palette.Wood,
			Enum.Material.Wood,
			decor
		)
		orb(`TreeCrownLow_{treeIndex}`, 5, treePosition + Vector3.new(0, 4.2, 0), Palette.LeafDark, nil, decor, 0)
		orb(`TreeCrownMid_{treeIndex}`, 4, treePosition + Vector3.new(0, 5.6, 0), Palette.LeafLight, nil, decor, 0)
		orb(`TreeCrownTop_{treeIndex}`, 2.8, treePosition + Vector3.new(0, 6.8, 0), Palette.LeafLight, nil, decor, 0)
	end

	local flowerColors = { Palette.FlowerPink, Palette.FlowerGold, Palette.FlowerWhite }
	local flowerPositions = {
		Vector3.new(-12, 0, -12),
		Vector3.new(12, 0, -12),
		Vector3.new(-12, 0, 12),
		Vector3.new(12, 0, 12),
		Vector3.new(-40, 0, 18),
		Vector3.new(40, 0, 18),
	}

	for bedIndex, bedPosition in ipairs(flowerPositions) do
		block(
			`FlowerBed_{bedIndex}`,
			Vector3.new(2.4, 0.7, 2.4),
			bedPosition + Vector3.new(0, 0.35, 0),
			Palette.Stone,
			nil,
			decor
		)
		for petal = 1, 3 do
			orb(
				`Flower_{bedIndex}_{petal}`,
				1,
				bedPosition + Vector3.new(-0.7 + (petal - 1) * 0.7, 1, 0),
				flowerColors[petal],
				nil,
				decor,
				0
			)
		end
	end

	for patch = 1, 6 do
		local patchX = -60 + (patch - 1) * 24
		block(
			`GrassStrip_{patch}`,
			Vector3.new(14, 0.06, 3),
			Vector3.new(patchX, 0.08, 41),
			Palette.LeafLight,
			nil,
			decor,
			0.15
		).CanCollide =
			false
		for bloom = 1, 4 do
			orb(
				`GrassFlower_{patch}_{bloom}`,
				0.7,
				Vector3.new(patchX - 5 + (bloom - 1) * 3.4, 0.45, 41),
				bloom % 2 == 0 and Palette.FlowerPink or Palette.FlowerGold,
				nil,
				decor,
				0
			)
		end
	end

	local benchPositions = {
		Vector3.new(-18, 0, 8),
		Vector3.new(18, 0, 8),
		Vector3.new(-18, 0, -8),
		Vector3.new(18, 0, -8),
	}

	for benchIndex, benchPosition in ipairs(benchPositions) do
		block(
			`BenchSeat_{benchIndex}`,
			Vector3.new(4, 0.3, 1.3),
			benchPosition + Vector3.new(0, 1.1, 0),
			Palette.Wood,
			Enum.Material.Wood,
			decor
		)
		block(
			`BenchBack_{benchIndex}`,
			Vector3.new(4, 1.2, 0.3),
			benchPosition + Vector3.new(0, 1.8, -0.6),
			Palette.Wood,
			Enum.Material.Wood,
			decor
		)
		block(
			`BenchLegA_{benchIndex}`,
			Vector3.new(0.4, 1, 0.4),
			benchPosition + Vector3.new(-1.6, 0.5, 0),
			Palette.Stone,
			nil,
			decor
		)
		block(
			`BenchLegB_{benchIndex}`,
			Vector3.new(0.4, 1, 0.4),
			benchPosition + Vector3.new(1.6, 0.5, 0),
			Palette.Stone,
			nil,
			decor
		)
		block(
			`Bin_{benchIndex}`,
			Vector3.new(1.2, 1.5, 1.2),
			benchPosition + Vector3.new(2.2, 0.75, 1.4),
			Palette.Metal,
			Enum.Material.Metal,
			decor
		)
		block(
			`BinLid_{benchIndex}`,
			Vector3.new(1.4, 0.2, 1.4),
			benchPosition + Vector3.new(2.2, 1.6, 1.4),
			Palette.Cocoa,
			nil,
			decor
		)
	end

	for lampIndex = 1, 7 do
		local lampX = -72 + (lampIndex - 1) * 24
		block(
			`LampPost_{lampIndex}`,
			Vector3.new(0.3, 5, 0.3),
			Vector3.new(lampX, 2.5, 22),
			Palette.Metal,
			Enum.Material.Metal,
			decor
		)
		addLight(`StreetLamp_{lampIndex}`, Palette.WarmLight, 0.55, 18, Vector3.new(lampX, 5.2, 22), decor)
	end

	block("SignPost", Vector3.new(0.3, 4, 0.3), Vector3.new(0, 2, 38), Palette.Metal, Enum.Material.Metal, decor)
	block("SignBoard", Vector3.new(7, 1.6, 0.25), Vector3.new(0, 4.4, 38), Palette.Cocoa, nil, decor)

	-- Welcome arch at the player spawn: instantly readable landmark.
	block("TitlePostLeft", Vector3.new(1, 8, 1), Vector3.new(-6.5, 4, 36), Palette.Cocoa, nil, decor)
	block("TitlePostRight", Vector3.new(1, 8, 1), Vector3.new(6.5, 4, 36), Palette.Cocoa, nil, decor)
	block("TitleBeam", Vector3.new(14, 1.1, 1), Vector3.new(0, 8.4, 36), Palette.FlowerGold, Enum.Material.Neon, decor)
	local titleBoard =
		block("TitleBoard", Vector3.new(13, 2.4, 0.3), Vector3.new(0, 9.9, 36), Palette.Cocoa, nil, decor)
	local titleGui = Instance.new("BillboardGui")
	titleGui.Name = "TitleSign"
	titleGui.Size = UDim2.fromOffset(620, 120)
	titleGui.MaxDistance = 220
	titleGui.AlwaysOnTop = true
	titleGui.Parent = titleBoard
	local titleLabel = Instance.new("TextLabel")
	titleLabel.Name = "Title"
	titleLabel.Size = UDim2.fromScale(1, 1)
	titleLabel.BackgroundTransparency = 1
	titleLabel.Text = "STEAL MY CUSTOMERS!"
	titleLabel.Font = Enum.Font.GothamBold
	titleLabel.TextColor3 = Palette.Cream
	titleLabel.TextScaled = true
	titleLabel.Parent = titleGui
end

local function buildPlot(index: number, plotFolder: Instance, spawnFolder: Instance): PlotParts
	local plotX = (index - (PLOT_COUNT + 1) / 2) * PLOT_SPACING
	local accent = PlotAccents[((index - 1) % #PlotAccents) + 1]

	local model = Instance.new("Folder")
	model.Name = `Plot_{index}`
	model.Parent = plotFolder

	block("Platform", Vector3.new(28, 0.4, 24), Vector3.new(plotX, 0.2, -1), Palette.Stone, nil, model)
	block("PlatformTrimFront", Vector3.new(28, 0.14, 0.4), Vector3.new(plotX, 0.45, 11), accent, nil, model)
	block("PlatformTrimLeft", Vector3.new(0.4, 0.14, 24), Vector3.new(plotX - 14, 0.45, -1), accent, nil, model)
	block("PlatformTrimRight", Vector3.new(0.4, 0.14, 24), Vector3.new(plotX + 14, 0.45, -1), accent, nil, model)

	block("BackWall", Vector3.new(20, 7, 1), Vector3.new(plotX, 3.7, -9), Palette.Pavement, nil, model)
	block("LeftWall", Vector3.new(1, 6, 15), Vector3.new(plotX - 9.5, 3, -2), Palette.Pavement, nil, model)
	block("RightWall", Vector3.new(1, 6, 15), Vector3.new(plotX + 9.5, 3, -2), Palette.Pavement, nil, model)

	for windowIndex = 1, 3 do
		local windowX = plotX - 6.4 + (windowIndex - 1) * 6.4
		block(
			`Window_{windowIndex}`,
			Vector3.new(4.5, 2.6, 0.16),
			Vector3.new(windowX, 4.3, -8.42),
			Palette.Glass,
			Enum.Material.Glass,
			model,
			0.45
		)
		block(
			`WindowFrame_{windowIndex}`,
			Vector3.new(4.8, 0.22, 0.24),
			Vector3.new(windowX, 5.7, -8.4),
			accent,
			nil,
			model
		)
	end

	for windowIndex = 1, 3 do
		local windowX = plotX - 6.4 + (windowIndex - 1) * 6.4
		for mullion = 1, 2 do
			block(
				`WindowMullion_{windowIndex}_{mullion}`,
				Vector3.new(0.16, 2.6, 0.2),
				Vector3.new(windowX - 1.1 + (mullion - 1) * 2.2, 4.3, -8.3),
				accent,
				nil,
				model
			)
		end
	end

	block("Door", Vector3.new(3, 3.2, 0.24), Vector3.new(plotX, 1.9, -8.4), Palette.Cocoa, nil, model)
	orb("DoorHandle", 0.3, Vector3.new(plotX + 1, 2, -8.1), Palette.FlowerGold, Enum.Material.Neon, model, 0)
	block(
		"DoorGlass",
		Vector3.new(2.1, 1.7, 0.14),
		Vector3.new(plotX, 2.3, -8.24),
		Palette.Glass,
		Enum.Material.Glass,
		model,
		0.4
	)

	for stripe = 1, 6 do
		local stripeX = plotX - 8.75 + (stripe - 1) * 3.5
		block(
			`Awning_{stripe}`,
			Vector3.new(3.4, 0.35, 3.2),
			Vector3.new(stripeX, 6.8, -6.6),
			if stripe % 2 == 0 then Palette.Cream else accent,
			nil,
			model
		)
	end

	for scallop = 1, 6 do
		orb(
			`AwningScallop_{scallop}`,
			0.8,
			Vector3.new(plotX - 8.75 + (scallop - 1) * 3.5, 6.4, -5),
			if scallop % 2 == 0 then Palette.Cream else accent,
			nil,
			model,
			0
		)
	end

	block("Roof", Vector3.new(22, 0.5, 11), Vector3.new(plotX, 7.5, -4.5), accent, nil, model).Transparency = 0.05

	local sign = block("SignBoard", Vector3.new(9, 2, 0.3), Vector3.new(plotX, 9, -8.7), Palette.Cocoa, nil, model)
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "OwnerSign"
	billboard.Size = UDim2.fromOffset(460, 100)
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

	block("Counter", Vector3.new(14, 1.2, 2), Vector3.new(plotX, 1, -5.5), accent, nil, model)
	block("CounterTop", Vector3.new(14.4, 0.2, 2.4), Vector3.new(plotX, 1.7, -5.5), Palette.Cream, nil, model)

	block("Patio", Vector3.new(22, 0.06, 10), Vector3.new(plotX, 0.46, 5), Palette.Pavement, nil, model).CanCollide =
		false
	block("PatioEdge", Vector3.new(22, 0.12, 0.3), Vector3.new(plotX, 0.5, 10), accent, nil, model)

	block(
		"MenuPost",
		Vector3.new(0.3, 3, 0.3),
		Vector3.new(plotX + 9.5, 2.1, 3.5),
		Palette.Metal,
		Enum.Material.Metal,
		model
	)
	block("MenuBoard", Vector3.new(2.6, 1.8, 0.22), Vector3.new(plotX + 9.5, 4, 3.5), Palette.Cocoa, nil, model)
	block("MenuStrip", Vector3.new(2.2, 0.12, 0.24), Vector3.new(plotX + 9.5, 4.4, 3.4), accent, nil, model)

	for hedge = 1, 4 do
		orb(`Hedge_{hedge}`, 1.4, Vector3.new(plotX - 9 + (hedge - 1) * 6, 0.9, 10.4), Palette.LeafDark, nil, model, 0)
	end

	local station = block(
		"GrillStation",
		Vector3.new(3.2, 2, 2.8),
		Vector3.new(plotX + 7, 1.2, -4),
		Palette.Station,
		Enum.Material.Metal,
		model
	)
	block(
		"GrillTop",
		Vector3.new(3.4, 0.16, 3),
		Vector3.new(plotX + 7, 2.28, -4),
		Palette.FlowerGold,
		Enum.Material.Neon,
		model
	)
	orb("GrillFlame", 1.2, Vector3.new(plotX + 7, 2.9, -4), Palette.FlowerPink, Enum.Material.Neon, model, 0)
	local cookPrompt = Instance.new("ProximityPrompt")
	cookPrompt.Name = "CookPrompt"
	cookPrompt.ActionText = "Cook Burger"
	cookPrompt.ObjectText = "Grill"
	cookPrompt.KeyboardKeyCode = Enum.KeyCode.E
	cookPrompt.HoldDuration = 0.2
	cookPrompt.MaxActivationDistance = 10
	cookPrompt.RequiresLineOfSight = false
	cookPrompt.Parent = station

	local upgradeStand =
		block("UpgradeStand", Vector3.new(2.6, 2, 2.6), Vector3.new(plotX - 7, 1.2, -4), Palette.FlowerGold, nil, model)
	orb("UpgradeOrb", 1.3, Vector3.new(plotX - 7, 2.5, -4), Palette.WarmLight, Enum.Material.Neon, model, 0)
	local upgradePrompt = Instance.new("ProximityPrompt")
	upgradePrompt.Name = "UpgradePrompt"
	upgradePrompt.ActionText = "Upgrade Restaurant"
	upgradePrompt.ObjectText = "Upgrade Stand"
	upgradePrompt.KeyboardKeyCode = Enum.KeyCode.E
	upgradePrompt.HoldDuration = 0.2
	upgradePrompt.MaxActivationDistance = 10
	upgradePrompt.RequiresLineOfSight = false
	upgradePrompt.Parent = upgradeStand

	for tableIndex = 1, 2 do
		local tableX = plotX + (if tableIndex == 1 then -4 else 4)
		block(
			`TableTop_{tableIndex}`,
			Vector3.new(3.4, 0.2, 3.4),
			Vector3.new(tableX, 1.2, 2),
			Palette.Wood,
			Enum.Material.Wood,
			model
		)
		block(
			`TableLeg_{tableIndex}`,
			Vector3.new(0.6, 1.1, 0.6),
			Vector3.new(tableX, 0.55, 2),
			Palette.Wood,
			Enum.Material.Wood,
			model
		)
		block(`ChairFront_{tableIndex}`, Vector3.new(1.4, 0.9, 1.4), Vector3.new(tableX, 0.6, 4.6), accent, nil, model)
		block(`ChairBack_{tableIndex}`, Vector3.new(1.4, 0.9, 1.4), Vector3.new(tableX, 0.6, -0.6), accent, nil, model)
		block(
			`ChairRest_{tableIndex}_A`,
			Vector3.new(1.4, 0.8, 0.2),
			Vector3.new(tableX, 1.2, 5.15),
			accent,
			nil,
			model
		)
		block(
			`ChairRest_{tableIndex}_B`,
			Vector3.new(1.4, 0.8, 0.2),
			Vector3.new(tableX, 1.2, -1.25),
			accent,
			nil,
			model
		)
	end

	for planterIndex = 1, 2 do
		local planterX = plotX + (if planterIndex == 1 then -11 else 11)
		block(
			`Planter_{planterIndex}`,
			Vector3.new(1.8, 1, 1.8),
			Vector3.new(planterX, 0.8, 2),
			Palette.Wood,
			Enum.Material.Wood,
			model
		)
		orb(`PlanterBush_{planterIndex}`, 2, Vector3.new(planterX, 1.9, 2), Palette.LeafLight, nil, model, 0)
	end

	addLight(`RestaurantLight_{index}`, Palette.WarmLight, 0.7, 24, Vector3.new(plotX, 5.2, -5), model)

	local waiting = Vector3.new(plotX, 0.3, 6)
	block("WaitingSpot", Vector3.new(2.4, 0.08, 2.4), waiting, Palette.FlowerGold, nil, model, 0.55).CanCollide = false

	local spawn = Vector3.new(plotX, 0.3, 26)
	block(`Spawn_{index}`, Vector3.new(2.4, 0.08, 2.4), spawn, accent, nil, spawnFolder, 0.5).CanCollide = false

	return {
		model = model,
		station = station,
		upgradeStand = upgradeStand,
		cookPrompt = cookPrompt,
		upgradePrompt = upgradePrompt,
		signLabel = signLabel,
		waiting = waiting,
		spawn = spawn,
		exit = Vector3.new(plotX, 0.3, 18),
	}
end

local EnvironmentBuilder = {}

function EnvironmentBuilder.IsBuilt(): boolean
	return _built
end

function EnvironmentBuilder.Build()
	if _built then
		return
	end
	_built = true

	local decor = ensureFolder("PlazaDecor", workspace)
	local plotFolder = ensureFolder("RestaurantPlots", workspace)
	local spawnFolder = ensureFolder("CustomerSpawns", workspace)

	buildPlaza(decor)

	for index = 1, PLOT_COUNT do
		_plots[index] = buildPlot(index, plotFolder, spawnFolder)
	end

	local spawnLocation = workspace:FindFirstChildOfClass("SpawnLocation")
	if not spawnLocation then
		spawnLocation = Instance.new("SpawnLocation")
		spawnLocation.Name = "SpawnLocation"
		spawnLocation.Parent = workspace
	end
	spawnLocation.Position = Vector3.new(0, 1, 38)
	spawnLocation.Neutral = true
	spawnLocation.Enabled = true

	local lighting = game:GetService("Lighting")
	lighting.Ambient = Color3.fromRGB(100, 96, 92)
	lighting.OutdoorAmbient = Color3.fromRGB(202, 206, 214)
	lighting.Brightness = 1.25
	lighting.ClockTime = 14.5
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
		plot.signLabel.Text = `{ownerName}  •  LV.{level}`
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

	for _, child in ipairs(plot.model:GetChildren()) do
		if child.Name:find("Upgrade_") then
			child:Destroy()
		end
	end

	local plotX = plot.station.Position.X
	local accent = PlotAccents[((index - 1) % #PlotAccents) + 1]

	block(
		"Upgrade_NeonTrim",
		Vector3.new(21, 0.2, 0.2),
		Vector3.new(plotX, 7.15, -8.7),
		accent,
		Enum.Material.Neon,
		plot.model
	)
	addLight("Upgrade_WarmLight", Palette.WarmLight, 0.5, 18, Vector3.new(plotX, 6.2, -6), plot.model)

	for lightIndex = 1, 3 do
		orb(
			`Upgrade_StringLight_{lightIndex}`,
			0.6,
			Vector3.new(plotX - 5 + (lightIndex - 1) * 5, 6.2, -5),
			Palette.WarmLight,
			Enum.Material.Neon,
			plot.model,
			0
		)
	end

	block(
		"Upgrade_Planter",
		Vector3.new(2, 1.1, 2),
		Vector3.new(plotX, 0.9, 8.4),
		Palette.Wood,
		Enum.Material.Wood,
		plot.model
	)
	orb("Upgrade_PlanterBush", 2.2, Vector3.new(plotX, 2, 8.4), Palette.LeafLight, nil, plot.model, 0)

	if level >= 3 then
		block(
			"Upgrade_SignPanel",
			Vector3.new(11, 2.6, 0.2),
			Vector3.new(plotX, 9, -8.85),
			accent,
			Enum.Material.Neon,
			plot.model
		)
		block(
			"Upgrade_RoofTrim",
			Vector3.new(23, 0.18, 0.2),
			Vector3.new(plotX, 7.8, -8.8),
			Palette.FlowerGold,
			Enum.Material.Neon,
			plot.model
		)
		orb("Upgrade_RoofGem", 2, Vector3.new(plotX, 8.4, -4.5), accent, Enum.Material.Neon, plot.model, 0)
	end
end

return EnvironmentBuilder
