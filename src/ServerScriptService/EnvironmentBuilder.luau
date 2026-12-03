-- Phase 2A: modern restaurant district with four expandable plots.
-- Public API used by gameplay is unchanged:
--   Build, IsBuilt, GetPlotPosition, GetPlot, SetSign, ClearSign, ApplyUpgrade
-- Runtime-generated only; unrelated Workspace content is never touched.

local GameConfig = require(game.ReplicatedStorage.Shared.Config.GameConfig)
local ThemeCatalog = require(script.Parent:WaitForChild("ThemeCatalog"))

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
	center: Vector3,
	facing: number,
}

-- Four symmetric plots around the plaza. Index order is unchanged.
local PLOT_CENTERS = {
	Vector3.new(-60, 0, -60),
	Vector3.new(60, 0, -60),
	Vector3.new(-60, 0, 60),
	Vector3.new(60, 0, 60),
}

-- +1 faces toward the plaza from the north side, -1 from the south side.
local PLOT_FACINGS = { 1, 1, -1, -1 }
local PLOT_COUNT = math.min(GameConfig.MaxPlayers, #PLOT_CENTERS)

-- Reserved land for each plot. Identical for all four.
local STARTER_SIZE = Vector2.new(26, 20)
local LEVEL2_SIZE = Vector2.new(30, 24)
local LEVEL3_SIZE = Vector2.new(44, 36)

local Palette = {
	Ground = Color3.fromRGB(126, 176, 112),
	FlowerPink = Color3.fromRGB(255, 168, 196),
	FlowerGold = Color3.fromRGB(255, 222, 130),
	ConcreteWhite = Color3.fromRGB(245, 246, 244),
	ConcreteLight = Color3.fromRGB(214, 218, 220),
	ConcreteDark = Color3.fromRGB(178, 184, 188),
	Charcoal = Color3.fromRGB(48, 52, 58),
	Glass = Color3.fromRGB(186, 220, 236),
	Wood = Color3.fromRGB(176, 132, 88),
	Green = Color3.fromRGB(86, 150, 110),
	GreenDark = Color3.fromRGB(58, 115, 84),
	WarmLight = Color3.fromRGB(255, 224, 176),
	Water = Color3.fromRGB(128, 196, 218),
	Marking = Color3.fromRGB(250, 250, 245),
}

local PlotAccents = {
	Color3.fromRGB(108, 168, 158),
	Color3.fromRGB(140, 166, 196),
	Color3.fromRGB(196, 146, 120),
	Color3.fromRGB(168, 156, 196),
}

local _plots: { [number]: PlotParts } = {}
local _themes: { [number]: string } = {}
local _vendorPrompt: ProximityPrompt? = nil
local _built = false

local function themeAccent(index: number): Color3
	local themeId = _themes[index]
	local theme = themeId and ThemeCatalog[themeId]

	if theme and themeId ~= "Classic" then
		return theme.Accent
	end

	return PlotAccents[((index - 1) % #PlotAccents) + 1]
end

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
	local housing = orb(name, 0.55, position, color, Enum.Material.SmoothPlastic, parent, 0)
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

local function buildRoads(decor: Folder)
	block("Ground", Vector3.new(210, 1, 210), Vector3.new(0, -0.5, 0), Palette.Ground, Enum.Material.Grass, decor)

	local meadowSpots = {
		Vector3.new(-18, 0, -56),
		Vector3.new(18, 0, -56),
		Vector3.new(-18, 0, 56),
		Vector3.new(18, 0, 56),
		Vector3.new(-56, 0, -18),
		Vector3.new(-56, 0, 18),
		Vector3.new(56, 0, -18),
		Vector3.new(56, 0, 18),
		Vector3.new(-22, 0, -70),
		Vector3.new(22, 0, 70),
	}
	for patchIndex, spot in ipairs(meadowSpots) do
		block(
			`MeadowPatch_{patchIndex}`,
			Vector3.new(16, 0.06, 16),
			spot + Vector3.new(0, 0.03, 0),
			patchIndex % 2 == 0 and Palette.Green or Palette.GreenDark,
			Enum.Material.Grass,
			decor,
			0.1
		).CanCollide =
			false

		for bloom = 1, 3 do
			orb(
				`MeadowFlower_{patchIndex}_{bloom}`,
				0.8,
				spot + Vector3.new(-4 + (bloom - 1) * 4, 0.4, 0),
				bloom % 2 == 0 and Palette.FlowerPink or Palette.FlowerGold,
				nil,
				decor,
				0
			)
		end
	end

	-- Inner ring road only spans the gaps between plots; it never crosses reserved land.
	block("RoadNorth", Vector3.new(68, 0.08, 8), Vector3.new(0, 0.05, -40), Palette.ConcreteDark, nil, decor)
	block("RoadSouth", Vector3.new(68, 0.08, 8), Vector3.new(0, 0.05, 40), Palette.ConcreteDark, nil, decor)
	block("RoadWest", Vector3.new(8, 0.08, 68), Vector3.new(-40, 0.05, 0), Palette.ConcreteDark, nil, decor)
	block("RoadEast", Vector3.new(8, 0.08, 68), Vector3.new(40, 0.05, 0), Palette.ConcreteDark, nil, decor)

	-- Outer ring sits beyond every plot's level-3 boundary.
	block("OuterRoadNorth", Vector3.new(180, 0.08, 8), Vector3.new(0, 0.05, -88), Palette.ConcreteDark, nil, decor)
	block("OuterRoadSouth", Vector3.new(180, 0.08, 8), Vector3.new(0, 0.05, 88), Palette.ConcreteDark, nil, decor)
	block("OuterRoadWest", Vector3.new(8, 0.08, 180), Vector3.new(-88, 0.05, 0), Palette.ConcreteDark, nil, decor)
	block("OuterRoadEast", Vector3.new(8, 0.08, 180), Vector3.new(88, 0.05, 0), Palette.ConcreteDark, nil, decor)

	-- Connectors run through the open gaps between plots.
	block("ConnectorNorth", Vector3.new(8, 0.08, 44), Vector3.new(0, 0.05, -66), Palette.ConcreteDark, nil, decor)
	block("ConnectorSouth", Vector3.new(8, 0.08, 44), Vector3.new(0, 0.05, 66), Palette.ConcreteDark, nil, decor)
	block("ConnectorWest", Vector3.new(44, 0.08, 8), Vector3.new(-66, 0.05, 0), Palette.ConcreteDark, nil, decor)
	block("ConnectorEast", Vector3.new(44, 0.08, 8), Vector3.new(66, 0.05, 0), Palette.ConcreteDark, nil, decor)

	-- Sidewalks on the inner edge of the ring road.
	block("WalkNorth", Vector3.new(68, 0.1, 3), Vector3.new(0, 0.1, -34.5), Palette.ConcreteLight, nil, decor)
	block("WalkSouth", Vector3.new(68, 0.1, 3), Vector3.new(0, 0.1, 34.5), Palette.ConcreteLight, nil, decor)
	block("WalkWest", Vector3.new(3, 0.1, 68), Vector3.new(-34.5, 0.1, 0), Palette.ConcreteLight, nil, decor)
	block("WalkEast", Vector3.new(3, 0.1, 68), Vector3.new(34.5, 0.1, 0), Palette.ConcreteLight, nil, decor)

	for dash = 1, 7 do
		local offset = -30 + (dash - 1) * 10
		block(
			`RoadMarkN_{dash}`,
			Vector3.new(4, 0.03, 0.28),
			Vector3.new(offset, 0.1, -40),
			Palette.Marking,
			nil,
			decor,
			0.2
		).CanCollide =
			false
		block(
			`RoadMarkS_{dash}`,
			Vector3.new(4, 0.03, 0.28),
			Vector3.new(offset, 0.1, 40),
			Palette.Marking,
			nil,
			decor,
			0.2
		).CanCollide =
			false
		block(
			`RoadMarkW_{dash}`,
			Vector3.new(0.28, 0.03, 4),
			Vector3.new(-40, 0.1, offset),
			Palette.Marking,
			nil,
			decor,
			0.2
		).CanCollide =
			false
		block(
			`RoadMarkE_{dash}`,
			Vector3.new(0.28, 0.03, 4),
			Vector3.new(40, 0.1, offset),
			Palette.Marking,
			nil,
			decor,
			0.2
		).CanCollide =
			false
	end

	-- Modern raised curbs around the inner ring road.
	block("CurbNorthOuter", Vector3.new(68, 0.3, 0.5), Vector3.new(0, 0.2, -44.5), Palette.ConcreteWhite, nil, decor)
	block("CurbNorthInner", Vector3.new(68, 0.3, 0.5), Vector3.new(0, 0.2, -35.5), Palette.ConcreteWhite, nil, decor)
	block("CurbSouthOuter", Vector3.new(68, 0.3, 0.5), Vector3.new(0, 0.2, 44.5), Palette.ConcreteWhite, nil, decor)
	block("CurbSouthInner", Vector3.new(68, 0.3, 0.5), Vector3.new(0, 0.2, 35.5), Palette.ConcreteWhite, nil, decor)
	block("CurbWestOuter", Vector3.new(0.5, 0.3, 68), Vector3.new(-44.5, 0.2, 0), Palette.ConcreteWhite, nil, decor)
	block("CurbWestInner", Vector3.new(0.5, 0.3, 68), Vector3.new(-35.5, 0.2, 0), Palette.ConcreteWhite, nil, decor)
	block("CurbEastOuter", Vector3.new(0.5, 0.3, 68), Vector3.new(44.5, 0.2, 0), Palette.ConcreteWhite, nil, decor)
	block("CurbEastInner", Vector3.new(0.5, 0.3, 68), Vector3.new(35.5, 0.2, 0), Palette.ConcreteWhite, nil, decor)

	-- Pedestrian spurs and zebra crossings from the inner ring road to every plot.
	for index = 1, PLOT_COUNT do
		local center = PLOT_CENTERS[index]
		local facing = PLOT_FACINGS[index]
		local spurCenterX = if center.X < 0 then center.X + 13 else center.X - 13

		block(
			`RoadSpur_{index}`,
			Vector3.new(26, 0.08, 8),
			Vector3.new(spurCenterX, 0.05, center.Z + facing * 22),
			Palette.ConcreteDark,
			nil,
			decor
		)

		for stripe = 1, 4 do
			block(
				`Crosswalk_{index}_{stripe}`,
				Vector3.new(1.1, 0.04, 8),
				Vector3.new(center.X - 3.3 + (stripe - 1) * 2.2, 0.12, center.Z + facing * 22),
				Palette.Marking,
				nil,
				decor,
				0.1
			).CanCollide =
				false
		end

		block(
			`PlotSpur_{index}`,
			Vector3.new(5, 0.08, 7),
			Vector3.new(center.X, 0.09, center.Z + facing * 15),
			Palette.ConcreteWhite,
			nil,
			decor
		)
		for bollard = 1, 3 do
			block(
				`Bollard_{index}_{bollard}`,
				Vector3.new(0.35, 1.1, 0.35),
				Vector3.new(center.X - 2.5, 0.55, center.Z + facing * (17 + bollard * 2)),
				Palette.Charcoal,
				nil,
				decor
			)
		end
	end
end

local function buildPlaza(decor: Folder)
	block("PlazaDeck", Vector3.new(56, 0.24, 56), Vector3.new(0, 0.12, 0), Palette.ConcreteWhite, nil, decor)

	for tile = 1, 6 do
		local offset = -24 + (tile - 1) * 8
		block(
			`PlazaGridX_{tile}`,
			Vector3.new(54, 0.04, 0.25),
			Vector3.new(0, 0.26, offset),
			Palette.ConcreteLight,
			nil,
			decor
		).CanCollide =
			false
		block(
			`PlazaGridZ_{tile}`,
			Vector3.new(0.25, 0.04, 54),
			Vector3.new(offset, 0.26, 0),
			Palette.ConcreteLight,
			nil,
			decor
		).CanCollide =
			false
	end

	-- Modern central water feature.
	block("FountainBase", Vector3.new(16, 1.2, 16), Vector3.new(0, 0.6, 0), Palette.Charcoal, nil, decor)
	block(
		"FountainWater",
		Vector3.new(14, 0.12, 14),
		Vector3.new(0, 1.25, 0),
		Palette.Water,
		Enum.Material.Glass,
		decor,
		0.3
	).CanCollide =
		false
	block("FountainColumn", Vector3.new(2.2, 4.5, 2.2), Vector3.new(0, 2.55, 0), Palette.ConcreteWhite, nil, decor)
	block("FountainTier2", Vector3.new(7, 0.5, 7), Vector3.new(0, 5.35, 0), Palette.ConcreteWhite, nil, decor)
	orb("FountainOrb", 2.6, Vector3.new(0, 6.8, 0), Palette.Water, Enum.Material.Glass, decor, 0.2)
	addLight("FountainLight", Palette.WarmLight, 0.5, 20, Vector3.new(0, 7.4, 0), decor)

	-- Landscaping: modern planters, trees, benches, lamps.
	local treeSpots = {
		Vector3.new(-20, 0, -20),
		Vector3.new(20, 0, -20),
		Vector3.new(-20, 0, 20),
		Vector3.new(20, 0, 20),
	}
	for treeIndex, spot in ipairs(treeSpots) do
		block(
			`TreePlanter_{treeIndex}`,
			Vector3.new(4, 0.8, 4),
			spot + Vector3.new(0, 0.65, 0),
			Palette.ConcreteLight,
			nil,
			decor
		)
		block(
			`TreeTrunk_{treeIndex}`,
			Vector3.new(0.5, 2.6, 0.5),
			spot + Vector3.new(0, 2.3, 0),
			Palette.Wood,
			Enum.Material.Wood,
			decor
		)
		orb(`TreeCrown_{treeIndex}`, 4.5, spot + Vector3.new(0, 4.6, 0), Palette.Green, nil, decor, 0)
		orb(`TreeCrownTop_{treeIndex}`, 3, spot + Vector3.new(0, 6, 0), Palette.GreenDark, nil, decor, 0)
	end

	local benchSpots = {
		{ position = Vector3.new(-13, 0, 23), angle = 0 },
		{ position = Vector3.new(13, 0, 23), angle = 0 },
		{ position = Vector3.new(-13, 0, -23), angle = 0 },
		{ position = Vector3.new(13, 0, -23), angle = 0 },
		{ position = Vector3.new(23, 0, 0), angle = 90 },
		{ position = Vector3.new(-23, 0, 0), angle = 90 },
	}
	for benchIndex, bench in ipairs(benchSpots) do
		local seat = block(
			`BenchSeat_{benchIndex}`,
			Vector3.new(3.6, 0.25, 1.1),
			bench.position + Vector3.new(0, 1.1, 0),
			Palette.Wood,
			Enum.Material.Wood,
			decor
		)
		seat.Orientation = Vector3.new(0, bench.angle, 0)
		local back = block(
			`BenchBack_{benchIndex}`,
			Vector3.new(3.6, 1, 0.22),
			bench.position + Vector3.new(0, 1.8, -0.5),
			Palette.Charcoal,
			nil,
			decor
		)
		back.Orientation = Vector3.new(0, bench.angle, 0)
		block(
			`BenchLeg_{benchIndex}`,
			Vector3.new(0.3, 1, 0.3),
			bench.position + Vector3.new(-1.4, 0.5, 0),
			Palette.Charcoal,
			nil,
			decor
		).Orientation =
			Vector3.new(0, bench.angle, 0)
	end

	for lampIndex = 1, 8 do
		local angle = (lampIndex - 1) * (math.pi / 4)
		local lampPosition = Vector3.new(math.cos(angle) * 25, 0, math.sin(angle) * 25)
		block(
			`PlazaLampPost_{lampIndex}`,
			Vector3.new(0.22, 5, 0.22),
			lampPosition + Vector3.new(0, 2.6, 0),
			Palette.Charcoal,
			nil,
			decor
		)
		addLight(`PlazaLamp_{lampIndex}`, Palette.WarmLight, 0.45, 16, lampPosition + Vector3.new(0, 5.2, 0), decor)
	end

	for planterIndex = 1, 8 do
		local angle = (planterIndex - 1) * (math.pi / 4) + math.pi / 8
		local spot = Vector3.new(math.cos(angle) * 17, 0, math.sin(angle) * 17)
		block(
			`PlazaPlanter_{planterIndex}`,
			Vector3.new(1.8, 0.6, 1.8),
			spot + Vector3.new(0, 0.6, 0),
			Palette.ConcreteLight,
			nil,
			decor
		)
		orb(`PlazaBush_{planterIndex}`, 1.6, spot + Vector3.new(0, 1.3, 0), Palette.Green, nil, decor, 0)
	end

	-- Plaza flower beds: small colourful clusters between trees and walkways.
	local flowerBedSpots = {
		Vector3.new(18, 0, -8),
		Vector3.new(-18, 0, -8),
		Vector3.new(18, 0, 8),
		Vector3.new(-18, 0, 8),
	}
	for bedIndex, bedSpot in ipairs(flowerBedSpots) do
		for flower = 1, 5 do
			orb(
				`PlazaFlower_${bedIndex}_${flower}`,
				0.55,
				bedSpot + Vector3.new((flower - 1) * 2.4 - 4.8, 0.35, (if flower % 2 == 0 then 1.2 else -1.2)),
				(flower % 2 == 0 and Palette.FlowerPink) or Palette.FlowerGold,
				nil,
				decor,
				0
			)
		end
	end

	-- Plaza trash bins beside the main pedestrian walkways.
	local binSpots = {
		Vector3.new(0, 0, -16),
		Vector3.new(0, 0, 16),
		Vector3.new(16, 0, 0),
		Vector3.new(-16, 0, 0),
	}
	for binIndex, binSpot in ipairs(binSpots) do
		orb(`PlazaBin_${binIndex}`, 1.5, binSpot + Vector3.new(0, 0.75, 0), Palette.Charcoal, nil, decor, 0)
		block(
			`PlazaBinLid_${binIndex}`,
			Vector3.new(1.7, 0.35, 1.7),
			binSpot + Vector3.new(0, 1.85, 0),
			Palette.ConcreteDark,
			nil,
			decor
		)
	end
end

local function buildPlot(index: number, plotFolder: Instance, spawnFolder: Instance): PlotParts
	local center = PLOT_CENTERS[index]
	local facing = PLOT_FACINGS[index]
	local accent = PlotAccents[((index - 1) % #PlotAccents) + 1]
	local function zAt(offset: number): number
		return center.Z + facing * offset
	end

	local model = Instance.new("Folder")
	model.Name = `Plot_{index}`
	model.Parent = plotFolder

	-- Reserved expansion land: boundary lines and corner posts only.
	block(
		"ReserveFront",
		Vector3.new(LEVEL3_SIZE.X, 0.06, 0.22),
		Vector3.new(center.X, 0.3, zAt(LEVEL3_SIZE.Y / 2)),
		accent,
		nil,
		model,
		0.35
	).CanCollide =
		false
	block(
		"ReserveBack",
		Vector3.new(LEVEL3_SIZE.X, 0.06, 0.22),
		Vector3.new(center.X, 0.3, zAt(-LEVEL3_SIZE.Y / 2)),
		accent,
		nil,
		model,
		0.35
	).CanCollide =
		false
	block(
		"ReserveLeft",
		Vector3.new(0.22, 0.06, LEVEL3_SIZE.Y),
		Vector3.new(center.X - LEVEL3_SIZE.X / 2, 0.3, center.Z),
		accent,
		nil,
		model,
		0.35
	).CanCollide =
		false
	block(
		"ReserveRight",
		Vector3.new(0.22, 0.06, LEVEL3_SIZE.Y),
		Vector3.new(center.X + LEVEL3_SIZE.X / 2, 0.3, center.Z),
		accent,
		nil,
		model,
		0.35
	).CanCollide =
		false

	for corner = 1, 4 do
		local cornerX = center.X + (if corner % 2 == 1 then -1 else 1) * LEVEL3_SIZE.X / 2
		local cornerZ = center.Z + (if corner <= 2 then -1 else 1) * LEVEL3_SIZE.Y / 2
		block(
			`ReservePost_{corner}`,
			Vector3.new(0.4, 0.9, 0.4),
			Vector3.new(cornerX, 0.75, cornerZ),
			Palette.Charcoal,
			nil,
			model
		)
	end

	-- Level 1 starter footprint.
	block(
		"StarterPad",
		Vector3.new(STARTER_SIZE.X, 0.35, STARTER_SIZE.Y),
		Vector3.new(center.X, 0.28, zAt(-2)),
		Palette.ConcreteWhite,
		nil,
		model
	)

	block(
		"BackWall",
		Vector3.new(STARTER_SIZE.X, 8, 0.7),
		Vector3.new(center.X, 4.4, zAt(-11)),
		Palette.ConcreteWhite,
		nil,
		model
	)
	block(
		"SideWallLeft",
		Vector3.new(0.7, 8, STARTER_SIZE.Y),
		Vector3.new(center.X - 13, 4.4, zAt(-2)),
		Palette.ConcreteWhite,
		nil,
		model
	)
	block(
		"SideWallRight",
		Vector3.new(0.7, 8, STARTER_SIZE.Y),
		Vector3.new(center.X + 13, 4.4, zAt(-2)),
		Palette.ConcreteWhite,
		nil,
		model
	)

	for windowIndex = 1, 4 do
		local windowX = center.X - 8.4 + (windowIndex - 1) * 5.6
		block(
			`Window_{windowIndex}`,
			Vector3.new(4.6, 3, 0.14),
			Vector3.new(windowX, 5, zAt(-10.6)),
			Palette.Glass,
			Enum.Material.Glass,
			model,
			0.45
		)
		block(
			`WindowFrame_{windowIndex}`,
			Vector3.new(4.8, 0.16, 0.2),
			Vector3.new(windowX, 6.6, zAt(-10.5)),
			accent,
			nil,
			model
		)
	end

	block("Door", Vector3.new(2.8, 4, 0.2), Vector3.new(center.X, 2.4, zAt(-10.55)), Palette.Charcoal, nil, model)
	block(
		"DoorGlass",
		Vector3.new(2, 1.9, 0.12),
		Vector3.new(center.X, 2.7, zAt(-10.4)),
		Palette.Glass,
		Enum.Material.Glass,
		model,
		0.4
	)

	block("Canopy", Vector3.new(28, 0.6, 14), Vector3.new(center.X, 9.2, zAt(-4)), Palette.ConcreteLight, nil, model)
	block("CanopyTrim", Vector3.new(28.4, 0.35, 0.25), Vector3.new(center.X, 8.9, zAt(3.4)), accent, nil, model)

	for post = 1, 3 do
		block(
			`CanopyPost_{post}`,
			Vector3.new(0.3, 8.7, 0.3),
			Vector3.new(center.X - 11 + (post - 1) * 11, 4.6, zAt(3.4)),
			Palette.Charcoal,
			nil,
			model
		)
	end

	local sign = block(
		"SignBoard",
		Vector3.new(9, 2, 0.25),
		Vector3.new(center.X, 10.6, zAt(-11.5)),
		Palette.Charcoal,
		nil,
		model
	)
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "OwnerSign"
	billboard.Size = UDim2.fromOffset(420, 96)
	billboard.MaxDistance = 180
	billboard.AlwaysOnTop = true
	billboard.Parent = sign

	local signLabel = Instance.new("TextLabel")
	signLabel.Name = "OwnerLabel"
	signLabel.Size = UDim2.fromScale(1, 1)
	signLabel.BackgroundTransparency = 1
	signLabel.TextColor3 = Palette.ConcreteWhite
	signLabel.Font = Enum.Font.GothamBold
	signLabel.TextScaled = true
	signLabel.Text = `Plot {index} — Open`
	signLabel.Parent = billboard

	block(
		"Counter",
		Vector3.new(12, 1.1, 2),
		Vector3.new(center.X, 1.05, zAt(2)),
		Palette.Wood,
		Enum.Material.Wood,
		model
	)
	block(
		"CounterTop",
		Vector3.new(12.4, 0.18, 2.3),
		Vector3.new(center.X, 1.68, zAt(2)),
		Palette.ConcreteWhite,
		nil,
		model
	)

	local station = block(
		"GrillStation",
		Vector3.new(2.8, 1.8, 2.4),
		Vector3.new(center.X + 8, 1.25, zAt(-1)),
		Palette.Charcoal,
		Enum.Material.Metal,
		model
	)
	block(
		"GrillTop",
		Vector3.new(3, 0.12, 2.6),
		Vector3.new(center.X + 8, 2.2, zAt(-1)),
		Palette.ConcreteDark,
		Enum.Material.Metal,
		model
	)
	local cookPrompt = Instance.new("ProximityPrompt")
	cookPrompt.Name = "CookPrompt"
	cookPrompt.ActionText = "Cook Burger"
	cookPrompt.ObjectText = "Grill"
	cookPrompt.KeyboardKeyCode = Enum.KeyCode.E
	cookPrompt.HoldDuration = 0.2
	cookPrompt.MaxActivationDistance = 10
	cookPrompt.RequiresLineOfSight = false
	cookPrompt.Parent = station

	local upgradeStand = block(
		"UpgradeStand",
		Vector3.new(2.2, 1.8, 2.2),
		Vector3.new(center.X - 8, 1.25, zAt(-1)),
		Palette.Wood,
		Enum.Material.Wood,
		model
	)
	block("UpgradeStandTop", Vector3.new(2.4, 0.14, 2.4), Vector3.new(center.X - 8, 2.2, zAt(-1)), accent, nil, model)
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
		local tableX = center.X + (if tableIndex == 1 then -5 else 5)
		block(
			`TableTop_{tableIndex}`,
			Vector3.new(2.6, 0.18, 2.6),
			Vector3.new(tableX, 1.15, zAt(6)),
			Palette.Wood,
			Enum.Material.Wood,
			model
		)
		block(
			`TableLeg_{tableIndex}`,
			Vector3.new(0.4, 1.05, 0.4),
			Vector3.new(tableX, 0.55, zAt(6)),
			Palette.Charcoal,
			nil,
			model
		)
		block(`ChairA_{tableIndex}`, Vector3.new(1.1, 0.8, 1.1), Vector3.new(tableX, 0.6, zAt(8.2)), accent, nil, model)
		block(`ChairB_{tableIndex}`, Vector3.new(1.1, 0.8, 1.1), Vector3.new(tableX, 0.6, zAt(3.8)), accent, nil, model)
	end

	block(
		"FrontPlanterLeft",
		Vector3.new(1.6, 0.8, 1.6),
		Vector3.new(center.X - 11, 0.65, zAt(5)),
		Palette.ConcreteLight,
		nil,
		model
	)
	block(
		"FrontPlanterRight",
		Vector3.new(1.6, 0.8, 1.6),
		Vector3.new(center.X + 11, 0.65, zAt(5)),
		Palette.ConcreteLight,
		nil,
		model
	)
	orb("FrontBushLeft", 1.5, Vector3.new(center.X - 11, 1.4, zAt(5)), Palette.Green, nil, model, 0)
	orb("FrontBushRight", 1.5, Vector3.new(center.X + 11, 1.4, zAt(5)), Palette.Green, nil, model, 0)

	addLight(`RestaurantLight_{index}`, Palette.WarmLight, 0.55, 20, Vector3.new(center.X, 7.5, zAt(-3)), model)

	local waiting = Vector3.new(center.X, 0.3, zAt(10))
	block("WaitingSpot", Vector3.new(2.2, 0.06, 2.2), waiting, accent, nil, model, 0.55).CanCollide = false

	local spawn = Vector3.new(center.X, 0.3, zAt(26))
	block(`Spawn_{index}`, Vector3.new(2.2, 0.06, 2.2), spawn, Palette.ConcreteWhite, nil, spawnFolder, 0.5).CanCollide =
		false

	return {
		model = model,
		station = station,
		upgradeStand = upgradeStand,
		cookPrompt = cookPrompt,
		upgradePrompt = upgradePrompt,
		signLabel = signLabel,
		waiting = waiting,
		spawn = spawn,
		exit = Vector3.new(center.X, 0.3, zAt(16)),
		center = center,
		facing = facing,
	}
end

local function buildVendor(decor: Folder)
	local npc = Instance.new("Model")
	npc.Name = "DesignVendor"
	npc.Parent = decor

	block("VendorPad", Vector3.new(11, 0.4, 7), Vector3.new(0, 0.25, -18), Palette.ConcreteWhite, nil, npc)
	block("VendorWall", Vector3.new(10, 5, 0.5), Vector3.new(0, 2.8, -20.6), Palette.ConcreteWhite, nil, npc)
	block("VendorCanopy", Vector3.new(12, 0.4, 7), Vector3.new(0, 5.5, -18), Palette.ConcreteLight, nil, npc)
	block("VendorCounter", Vector3.new(8, 1, 1.6), Vector3.new(0, 1, -16.8), Palette.Wood, Enum.Material.Wood, npc)

	local function npcPart(name: string, size: Vector3, position: Vector3, color: Color3): BasePart
		local part = Instance.new("Part")
		part.Name = name
		part.Size = size
		part.Position = position
		part.Color = color
		part.Material = Enum.Material.SmoothPlastic
		part.Anchored = true
		part.Parent = npc
		return part
	end

	npcPart("VendorTorso", Vector3.new(1.8, 2, 1), Vector3.new(0, 2.1, -18.8), Palette.Charcoal)
	local head =
		npcPart("VendorHead", Vector3.new(1.5, 1.5, 1.5), Vector3.new(0, 3.9, -18.8), Color3.fromRGB(255, 224, 189))
	npcPart("VendorCap", Vector3.new(1.8, 0.35, 1.8), Vector3.new(0, 4.7, -18.8), Palette.FlowerGold)
	npcPart("VendorArmLeft", Vector3.new(0.5, 1.6, 0.5), Vector3.new(-1.2, 2.2, -18.8), Palette.Charcoal)
	npcPart("VendorArmRight", Vector3.new(0.5, 1.6, 0.5), Vector3.new(1.2, 2.2, -18.8), Palette.Charcoal)

	local billboard = Instance.new("BillboardGui")
	billboard.Name = "VendorSign"
	billboard.Size = UDim2.fromOffset(440, 150)
	billboard.MaxDistance = 150
	billboard.AlwaysOnTop = true
	billboard.Parent = head
	local text = Instance.new("TextLabel")
	text.Name = "VendorLabel"
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundTransparency = 1
	text.Text = "DESIGN SHOP\nClassic - Free\nGarden - 150\nSunset - 300\nOcean - 300"
	text.Font = Enum.Font.GothamBold
	text.TextColor3 = Palette.ConcreteWhite
	text.TextScaled = true
	text.TextXAlignment = Enum.TextXAlignment.Center
	text.Parent = billboard

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "ThemePrompt"
	prompt.ActionText = "Buy Stall Design"
	prompt.ObjectText = "Design Vendor"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.HoldDuration = 0.2
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = npc:FindFirstChild("VendorCounter") :: BasePart
	_vendorPrompt = prompt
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

	buildRoads(decor)
	buildPlaza(decor)
	buildVendor(decor)

	for index = 1, PLOT_COUNT do
		_plots[index] = buildPlot(index, plotFolder, spawnFolder)
	end

	local spawnLocation = workspace:FindFirstChildOfClass("SpawnLocation")
	if not spawnLocation then
		spawnLocation = Instance.new("SpawnLocation")
		spawnLocation.Name = "SpawnLocation"
		spawnLocation.Parent = workspace
	end
	spawnLocation.Position = Vector3.new(0, 1, 24)
	spawnLocation.Neutral = true
	spawnLocation.Enabled = true

	local lighting = game:GetService("Lighting")
	lighting.Ambient = Color3.fromRGB(84, 88, 94)
	lighting.OutdoorAmbient = Color3.fromRGB(168, 176, 184)
	lighting.Brightness = 0.85
	lighting.ClockTime = 12.0
end

function EnvironmentBuilder.GetPlotPosition(index: number): Vector3
	local plot = _plots[index]
	return if plot then Vector3.new(plot.center.X, 0, plot.center.Z) else Vector3.zero
end

function EnvironmentBuilder.GetPlot(index: number): PlotParts?
	return _plots[index]
end

function EnvironmentBuilder.GetTheme(index: number): string
	return _themes[index] or "Classic"
end

function EnvironmentBuilder.SetTheme(index: number, themeId: string): boolean
	local plot = _plots[index]
	local theme = ThemeCatalog[themeId]
	if not plot or not theme then
		return false
	end

	_themes[index] = themeId
	local accent = if themeId == "Classic" then PlotAccents[((index - 1) % #PlotAccents) + 1] else theme.Accent

	for _, instance in ipairs(plot.model:GetDescendants()) do
		if not instance:IsA("BasePart") then
			continue
		end

		local name = instance.Name
		if
			name == "CanopyTrim"
			or name:find("WindowFrame_")
			or name == "UpgradeStandTop"
			or name == "WaitingSpot"
			or name == "SignBoard"
		then
			instance.Color = accent
		elseif name == "CounterTop" or name:find("FrontPlanter") or name:find("FrontBush") then
			instance.Color = theme.Secondary
		end
	end

	return true
end

function EnvironmentBuilder.GetThemePrompt(): ProximityPrompt?
	return _vendorPrompt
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

	local center = plot.center
	local facing = plot.facing
	local accent = themeAccent(index)
	local function zAt(offset: number): number
		return center.Z + facing * offset
	end

	-- Level 2 fills part of the reserved level-2 footprint.
	block(
		"Upgrade_AnnexLeft",
		Vector3.new(10, 4.2, 10),
		Vector3.new(center.X - 10, 2.4, zAt(-5)),
		Palette.ConcreteWhite,
		nil,
		plot.model
	)
	block(
		"Upgrade_AnnexRoof",
		Vector3.new(11, 0.3, 11),
		Vector3.new(center.X - 10, 4.7, zAt(-5)),
		accent,
		nil,
		plot.model
	)
	block(
		"Upgrade_AnnexWindow",
		Vector3.new(5, 1.8, 0.14),
		Vector3.new(center.X - 10, 2.8, zAt(0.2)),
		Palette.Glass,
		Enum.Material.Glass,
		plot.model,
		0.45
	)

	for seat = 1, 2 do
		block(
			`Upgrade_Table_{seat}`,
			Vector3.new(2.2, 0.18, 2.2),
			Vector3.new(center.X - 9 + (seat - 1) * 4, 1.1, zAt(8)),
			Palette.Wood,
			Enum.Material.Wood,
			plot.model
		)
	end

	block(
		"Upgrade_Planter",
		Vector3.new(2, 0.8, 2),
		Vector3.new(center.X, 0.65, zAt(13)),
		Palette.ConcreteLight,
		nil,
		plot.model
	)
	orb("Upgrade_Bush", 1.8, Vector3.new(center.X, 1.5, zAt(13)), Palette.Green, nil, plot.model, 0)
	addLight("Upgrade_Light", Palette.WarmLight, 0.4, 18, Vector3.new(center.X - 10, 4.2, zAt(-3)), plot.model)

	if level >= 3 then
		block(
			"Upgrade_PremiumAnnex",
			Vector3.new(12, 5, 11),
			Vector3.new(center.X + 11, 2.8, zAt(-5)),
			Palette.ConcreteWhite,
			nil,
			plot.model
		)
		block(
			"Upgrade_PremiumRoof",
			Vector3.new(13, 0.35, 12),
			Vector3.new(center.X + 11, 5.5, zAt(-5)),
			Palette.ConcreteLight,
			nil,
			plot.model
		)
		block(
			"Upgrade_PremiumCanopy",
			Vector3.new(LEVEL2_SIZE.X, 0.35, 16),
			Vector3.new(center.X, 5.4, zAt(5)),
			accent,
			nil,
			plot.model
		)

		for seat = 1, 4 do
			block(
				`Upgrade_PremiumSeat_{seat}`,
				Vector3.new(1.8, 0.8, 1.8),
				Vector3.new(center.X - 12 + (seat - 1) * 8, 0.7, zAt(10)),
				Palette.Wood,
				Enum.Material.Wood,
				plot.model
			)
		end

		for hedge = 1, 4 do
			orb(
				`Upgrade_Hedge_{hedge}`,
				1.6,
				Vector3.new(center.X - 15 + (hedge - 1) * 10, 0.9, zAt(16)),
				Palette.GreenDark,
				nil,
				plot.model,
				0
			)
		end

		block(
			"Upgrade_FeatureSign",
			Vector3.new(8, 1.6, 0.25),
			Vector3.new(center.X, 7.4, zAt(-9.5)),
			accent,
			nil,
			plot.model
		)
	end

	EnvironmentBuilder.SetTheme(index, EnvironmentBuilder.GetTheme(index))
end

return EnvironmentBuilder
