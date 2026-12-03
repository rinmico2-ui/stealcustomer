-- Client entry point: discover, validate, and boot all controller modules.
-- A controller is a ModuleScript exposing Name, Init(), and Start().

local ControllersFolder = script.Parent:WaitForChild("Controllers")

type Controller = {
	Name: string,
	Priority: number?,
	Init: (self: Controller) -> (),
	Start: (self: Controller) -> (),
}

type Entry = {
	name: string,
	controller: Controller,
}

local controllers: { Controller } = {}
local entries: { Entry } = {}

for _, child in ipairs(ControllersFolder:GetChildren()) do
	if not child:IsA("ModuleScript") then
		continue
	end

	local ok, module = pcall(require, child)
	if not ok or type(module) ~= "table" then
		warn(`[Client] Could not load controller '{child.Name}'`)
		continue
	end

	if type(module.Name) ~= "string" or type(module.Init) ~= "function" or type(module.Start) ~= "function" then
		warn(`[Client] '{child.Name}' does not implement the controller contract`)
		continue
	end

	if module.Priority == nil then
		module.Priority = 100
	end

	table.insert(entries, {
		name = child.Name,
		controller = module,
	})
end

table.sort(entries, function(a: Entry, b: Entry): boolean
	local priorityA = a.controller.Priority or 100
	local priorityB = b.controller.Priority or 100

	if priorityA == priorityB then
		return a.name < b.name
	end

	return priorityA < priorityB
end)

for _, entry in ipairs(entries) do
	table.insert(controllers, entry.controller)
end

for _, controller in ipairs(controllers) do
	local ok, err = pcall(controller.Init, controller)
	if not ok then
		warn(`[Client] {controller.Name}.Init failed: {err}`)
	end
end

for _, controller in ipairs(controllers) do
	local ok, err = pcall(controller.Start, controller)
	if not ok then
		warn(`[Client] {controller.Name}.Start failed: {err}`)
	end
end

print(`[Steal My Customers] Booted {#controllers} client controller(s).`)
