--[[
____  ___ __   __
| __|/ _ \\ \ / /
| _|| (_) |> w <
|_|  \___//_/ \_\
FOX's Patpat (DIY)

Github: https://github.com/Bitslayn/FOXPat/tree/DIY
]]

--==============================================================================================================================
--#REGION ˚♡ Events ♡˚
--==============================================================================================================================

local pat_events = {
	---@type fun(patter_uuid: string): accepted: boolean
	accept_incoming = function(patter_uuid) end,
	---@type fun(patter_uuid: string): yesPats: boolean, yesHearts: boolean
	entity_pat = function(patter_uuid) end,
	---@type fun(patter_uuid: string, pos: Vector3): yesPats: boolean, yesHearts: boolean
	skull_pat = function(patter_uuid, pos) end,
	---@type fun(pattee_uuid: string)
	swing_arm = function(pattee_uuid)
		host:swingArm()
	end,
	---@type fun(root_pos: Vector3, hitbox_size: Vector3, pattee_uuid: string)
	create_particle = function(root_pos, hitbox_size, pattee_uuid)
		local offset = vec(math.random(), math.random(), math.random()) - vec(0.5, 0, 0.5)
		particles:newParticle("heart", offset * hitbox_size + root_pos)
	end,
}

--#ENDREGION --=================================================================================================================
--#REGION ˚♡ Incoming Library ♡˚
--==============================================================================================================================

--[[Handles:
	- Receiving pats
	- Calling pat events
]]

local vars = {}
avatar:store("patpat", vars)

---Makes sure your patter is who they say they are
---@type fun(patter_uuid): boolean
local function validate_uuid(patter_uuid)
	local ok, valid = pcall(function()
		return world.avatarVars()[patter_uuid].patpat.target == avatar:getUUID()
	end)
	return ok and valid
end

---Pats this avatar's entity
---@type fun(patter_uuid: string): accepted: boolean, fields: {yesPats: boolean?, yesHearts: boolean?}?
function vars.player(patter_uuid)
	if not validate_uuid(patter_uuid) then return false end
	if not pat_events.accept_incoming(patter_uuid) then return false end

	local yesPats, yesHearts = pat_events.entity_pat(patter_uuid)
	if yesPats and not yesHearts then
		pat_events.create_particle(player:getPos(), player:getBoundingBox(), avatar:getUUID())
	end

	return true, { yesPats = yesPats, yesHearts = yesHearts }
end

---Pats one of this avatar's skulls
---@type fun(patter_uuid: string, x: integer, y: integer, z: integer): accepted: boolean, fields: {yesPats: boolean?, yesHearts: boolean?}?
function vars.skull(patter_uuid, x, y, z)
	if not validate_uuid(patter_uuid) then return false end
	if not pat_events.accept_incoming(patter_uuid) then return false end

	local pos = vectors.vec3(x, y, z):floor()

	local yesPats, yesHearts = pat_events.skull_pat(patter_uuid, pos)
	if yesPats and not yesHearts then
		pat_events.create_particle(pos + vec(0.5, 0, 0.5), vec(0.5, 0.5, 0.5), avatar:getUUID())
	end

	return true, { yesPats = yesPats, yesHearts = yesHearts }
end

-- Backport patpat.player(): yesPats, yesHearts -> petpet(): noPats, noHearts

avatar:store("petpet", function(uuid)
	local _, fields = vars.player(uuid)
	if not fields then return end
	return not fields.yesPats, not fields.yesHearts
end)

avatar:store("petpet.playerHead", function(uuid, _, x, y, z)
	local _, fields = vars.skull(uuid, x, y, z)
	if not fields then return end
	return not fields.yesPats, not fields.yesHearts
end)

avatar:store("patpat.noHearts", true)

--#ENDREGION --=================================================================================================================
--#REGION ˚♡ Outgoing Library ♡˚
--==============================================================================================================================

--[[Handles:
	- Keybind for beginning a pat
	- Filtering and sorting potential pattee
	- Calling ping functions
	- Calling target avatar store functions (Modern standardized pat protocol)
]]

local old_keys = { player = "petpet", skull = "petpet.playerHead" }

---Calls avatar var functions and processes returns
---@type fun(mode: "player"|"skull", pattee_uuid: string?, x: integer?, y: integer?, z: integer?): yesPats: boolean?, yesHearts: boolean?
local function send_pat(mode, pattee_uuid, x, y, z)
	if not pattee_uuid then return end

	local target_vars = world.avatarVars()[pattee_uuid]
	if target_vars.patpat then -- Modern
		vars.target = pattee_uuid
		local _, yesPats, yesHearts = pcall(function()
			local accepted, fields = target_vars.patpat[mode](avatar:getUUID(), x, y, z)
			if not accepted then return end
			if type(fields) ~= "table" then return true end
			return rawget(fields, "yesPats"), rawget(fields, "yesHearts")
		end)
		vars.target = nil

		return yesPats, yesHearts
	elseif target_vars.petpet then -- Old
		local _, noPats, noHearts = pcall(function()
			return target_vars[old_keys[mode]](avatar:getUUID(), 15, x, y, z)
		end)

		return not noPats, not noHearts
	end
end

---Pats an entity. Expects the uuid as 4 integers
---@type fun(a: integer, b: integer, c: integer, d: integer)
function pings.pat_entity(a, b, c, d)
	if not player:isLoaded() then return end

	local pattee_uuid = client.intUUIDToString(a, b, c, d)
	local entity = world.getEntity(pattee_uuid)

	if not entity:isPlayer() then
		pat_events.swing_arm(pattee_uuid)
		pat_events.create_particle(entity:getPos(), entity:getBoundingBox(), pattee_uuid)
		return
	end

	local yesPats, yesHearts = send_pat("player", pattee_uuid)
	if yesPats == true then pat_events.swing_arm(pattee_uuid) end
	if yesHearts == true then pat_events.create_particle(entity:getPos(), entity:getBoundingBox(), pattee_uuid) end
end

---Pats a skull. Expects a block position as 3 integers, though naturally, floats are supported too
---@type fun(x: integer, y: integer, z: integer)
function pings.pat_block(x, y, z)
	if not player:isLoaded() then return end

	local block = world.getBlockState(x, y, z)
	local nbt = block:getEntityData()
	local pattee_uuid = nbt and nbt.SkullOwner and nbt.SkullOwner.Id and client.intUUIDToString(table.unpack(nbt.SkullOwner.Id))
	if not pattee_uuid then return end

	local yesPats, yesHearts = send_pat("skull", pattee_uuid, x, y, z)
	if yesPats == true then pat_events.swing_arm(pattee_uuid) end
	if yesHearts == true then pat_events.create_particle(vec(x + 0.5, y, z + 0.5), vec(0.5, 0.5, 0.5), pattee_uuid) end
end

local delay = -1

---The main pat loop. Runs every tick
local function tick_patting()
	delay = delay + 1
	if delay % 3 ~= 0 then return end

	local reach = host:getReachDistance()
	local entity, entity_hit = player:getTargetedEntity(reach)
	local block, block_hit = player:getTargetedBlock(true, reach)

	local eye_pos = player:getPos():add(0, player:getEyeHeight()):add(renderer:getEyeOffset())

	local is_entity = entity_hit and (entity_hit - eye_pos):length() < (block_hit - eye_pos):length()
	entity = is_entity and entity or nil
	block = not is_entity and block or nil

	if entity then
		pings.pat_entity(client.uuidToIntArray(entity:getUUID()))
	elseif block then
		pings.pat_block(block:getPos():unpack())
	end
end

local sneak_key = keybinds:fromVanilla("key.sneak")
keybinds:fromVanilla("key.use")
	:onPress(function()
		if not (sneak_key:isPressed() and player:getHeldItem().id == "minecraft:air") then return end
		events.tick:register(tick_patting)
	end)
	:onRelease(function()
		delay = -1
		events.tick:remove(tick_patting)
	end)

return pat_events

--#ENDREGION
