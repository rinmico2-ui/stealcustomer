-- Compile-time type declarations shared by server and client.
-- No side effects: no services, no events, no mutable state.

export type PlayerStatistics = {
	OrdersServed: number,
	OrdersExpired: number,
	TotalRevenue: number,
	CustomersLured: number,
	CustomersLost: number,
}

export type PlayerData = {
	UserId: number,
	DisplayName: string,
	Money: number,
	Reputation: number,
	Restaurant: RestaurantData?,
	Theme: string,
	Inventory: { [string]: number },
	Statistics: PlayerStatistics,
	JoinedAt: number,
}

export type RestaurantData = {
	Id: string,
	OwnerId: number,
	Name: string,
	Level: number,
	PlotIndex: number,
	Position: Vector3,
	Attraction: number,
	Capacity: number,
}

export type CustomerState = "Entering" | "Seating" | "Waiting" | "Eating" | "Leaving"

export type CustomerData = {
	Id: string,
	Name: string,
	State: CustomerState,
	Loyalty: number,
	Patience: number,
	HomeRestaurantId: string?,
	CurrentOrderId: string?,
}

export type OrderStatus = "Queued" | "Preparing" | "Ready" | "Served" | "Expired"

export type OrderData = {
	Id: string,
	CustomerId: string,
	RestaurantId: string,
	RecipeId: string,
	Status: OrderStatus,
	PlacedAt: number,
}

export type StationKind = "Grill" | "Prep" | "Oven" | "Drink"

export type KitchenStationData = {
	Id: string,
	RestaurantId: string,
	Kind: StationKind,
	Busy: boolean,
	RecipeId: string?,
	ReadyAt: number,
}

export type RecipeData = {
	Id: string,
	Name: string,
	Cost: number,
	SellPrice: number,
	PrepTimeSeconds: number,
	RequiredLevel: number,
	StationKind: StationKind,
}

export type KitchenJobData = {
	UserId: number,
	RestaurantId: string,
	RecipeId: string,
	StartedAt: number,
	ReadyAt: number,
}

export type UpgradeData = {
	Id: string,
	Name: string,
	Level: number,
	Cost: number,
	Effect: string,
}

export type ActionResult = {
	ok: boolean,
	data: any,
	reason: string?,
}

export type Service = {
	Name: string,
	Priority: number?,
	Init: (self: Service, context: any) -> (),
	Start: (self: Service) -> (),
}

export type Controller = {
	Name: string,
	Priority: number?,
	Init: (self: Controller) -> (),
	Start: (self: Controller) -> (),
}

return {}
