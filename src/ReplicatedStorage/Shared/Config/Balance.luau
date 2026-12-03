-- Tunable gameplay numbers, read by server systems.
-- Change values here rather than editing service code.

return {
	-- Customers
	CustomerSpawnInterval = 5,
	MaxCustomersPerRestaurant = 8,
	CustomerPatienceSeconds = 45,
	CustomerWalkSpeed = 8,
	LoyaltyGainPerServedOrder = 12,
	LoyaltyDecayPerSecond = 0.4,

	-- Orders and kitchen
	MaxOrdersPerCustomer = 1,
	CookSpeedMultiplierPerLevel = 0.1,
	OrderRewardMultiplierPerLevel = 0.15,
	MaxConcurrentCookJobs = 2,

	-- Restaurant progression
	UpgradeBaseCost = 150,
	UpgradeCostMultiplier = 1.6,
	BaseSeatingCapacity = 4,
	AttractionPerLevel = 8,

	-- Competition
	LureBaseChance = 0.25,
	LureChancePerReputation = 0.004,
	LureCooldownSeconds = 20,
	LureRangeStuds = 30,

	-- Economy safety
	MaxMoneyPerTransaction = 100_000,
}
