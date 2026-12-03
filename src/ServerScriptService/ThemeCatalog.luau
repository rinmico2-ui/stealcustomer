-- Server-only stall design catalog. Prices and colours are never trusted from the client.

export type ThemeData = {
	Id: string,
	Name: string,
	Cost: number,
	Accent: Color3,
	Secondary: Color3,
	Description: string,
}

local ThemeCatalog: { [string]: ThemeData } = {
	Classic = {
		Id = "Classic",
		Name = "Classic",
		Cost = 0,
		Accent = Color3.fromRGB(108, 168, 158),
		Secondary = Color3.fromRGB(214, 218, 220),
		Description = "The original modern stall look",
	},
	Garden = {
		Id = "Garden",
		Name = "Garden",
		Cost = 150,
		Accent = Color3.fromRGB(86, 150, 110),
		Secondary = Color3.fromRGB(196, 226, 186),
		Description = "Fresh green, plant-filled styling",
	},
	Sunset = {
		Id = "Sunset",
		Name = "Sunset",
		Cost = 300,
		Accent = Color3.fromRGB(232, 132, 96),
		Secondary = Color3.fromRGB(255, 208, 150),
		Description = "Warm amber and terracotta",
	},
	Ocean = {
		Id = "Ocean",
		Name = "Ocean",
		Cost = 300,
		Accent = Color3.fromRGB(92, 154, 196),
		Secondary = Color3.fromRGB(196, 226, 240),
		Description = "Cool blue coastal finish",
	},
}

return ThemeCatalog
