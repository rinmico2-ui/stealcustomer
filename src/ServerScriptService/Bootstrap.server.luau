-- Server entry point: discover, validate, and boot all service modules.
-- A service is a ModuleScript exposing Name, Init(context), and Start().

local ServicesFolder = script.Parent:WaitForChild("Services")

type Service = {
	Name: string,
	Priority: number?,
	Init: (self: Service, context: any) -> (),
	Start: (self: Service) -> (),
}

type Entry = {
	name: string,
	service: Service,
}

local services: { Service } = {}
local byName: { [string]: Service } = {}
local entries: { Entry } = {}

-- Services resolve each other through this context instead of circular requires.
local context = {
	Get = function(_, name: string): Service?
		return byName[name]
	end,

	All = function(_): { Service }
		return services
	end,
}

for _, child in ipairs(ServicesFolder:GetChildren()) do
	if not child:IsA("ModuleScript") then
		continue
	end

	local ok, module = pcall(require, child)
	if not ok or type(module) ~= "table" then
		warn(`[Bootstrap] Could not load service '{child.Name}'`)
		continue
	end

	if type(module.Name) ~= "string" or type(module.Init) ~= "function" or type(module.Start) ~= "function" then
		warn(`[Bootstrap] '{child.Name}' does not implement the service contract`)
		continue
	end

	if module.Priority == nil then
		module.Priority = 100
	end

	table.insert(entries, {
		name = child.Name,
		service = module,
	})
end

table.sort(entries, function(a: Entry, b: Entry): boolean
	local priorityA = a.service.Priority or 100
	local priorityB = b.service.Priority or 100

	if priorityA == priorityB then
		return a.name < b.name
	end

	return priorityA < priorityB
end)

for _, entry in ipairs(entries) do
	local service = entry.service

	if byName[service.Name] ~= nil then
		warn(`[Bootstrap] Duplicate service name '{service.Name}' — skipped`)
		continue
	end

	byName[service.Name] = service
	table.insert(services, service)
end

for _, service in ipairs(services) do
	local ok, err = pcall(service.Init, service, context)
	if not ok then
		warn(`[Bootstrap] {service.Name}.Init failed: {err}`)
	end
end

for _, service in ipairs(services) do
	local ok, err = pcall(service.Start, service)
	if not ok then
		warn(`[Bootstrap] {service.Name}.Start failed: {err}`)
	end
end

local GameConfig = require(game.ReplicatedStorage.Shared.Config.GameConfig)
local Environment = require(script.Parent:WaitForChild("EnvironmentBuilder"))
print(`[Steal My Customers] v{GameConfig.Version} booted {#services} service(s); plaza built: {Environment.IsBuilt()}.`)
