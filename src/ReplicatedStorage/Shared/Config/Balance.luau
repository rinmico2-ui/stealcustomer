-- Tunable gameplay numbers, read by server systems.
-- Change values here rather than editing service code.

return {
	-- Customers
	CustomerSpawnInterval = 5,
	MaxCustomersPerRestaurant = 1,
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
	UpgradeBaseCost = 250,
	UpgradeCostMultiplier = 1.6,
	UpgradeMaxLevel = 3,
	CookSpeedBonusPerUpgrade = 0.2,
	SeatBonusPerUpgrade = 2,
	BaseSeatingCapacity = 4,
	AttractionPerLevel = 8,

	-- Interaction
	InteractionRangeStuds = 12,
	ActionRateLimitSeconds = 0.2,
	CustomerRespawnDelay = 2,

	-- Competition
	LureBaseChance = 0.25,
	LureChancePerReputation = 0.004,
	LureCooldownSeconds = 20,
	LureRangeStuds = 30,

	-- Economy safety
	MaxMoneyPerTransaction = 100_000,
}
