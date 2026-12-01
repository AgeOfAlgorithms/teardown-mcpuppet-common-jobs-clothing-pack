#version 2
-- McPuppet Common Jobs Clothing Pack Vol 1: work clothes for 22 jobs (jobs_items.lua, made by wardrobe/tools/make_jobs.py)
-- for the McPuppet Inventory System, registered through the public calls of inventory_api.lua as anyone's pack is.
-- The Inventory mod puts them on the characters and applies their stats; without it this mod does nothing.
-- jobs_lamp.lua: the miner helmet's lamp.
#include "inventory_api.lua"
#include "jobs_items.lua"
#include "jobs_lamp.lua"

JobsItems()

function server.init()
	InventoryServerInit()
end

function client.tick(dt)
	InventoryClientTick()            -- (registers the clothes; spawns them from this mod's own files, on every machine)
	JobsLampTick()
end
