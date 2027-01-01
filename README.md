# FOXPat (DIY)

> [!WARNING]
> Just downloading `diypat.lua` isn't enough! Read [Setting up events](#setting-up-events) for a snippet, or read into the events to learn how to use DIYPat

*Now with 300 less lines of code!*

DIYPat is a branch of FOXPat without these features:
- Patter expiry ticking (on_pat, on_unpat, while_pat events)
- Support for multiple events
- Whitelist system
- Event queuing
- Configs other than events

The only features found in this branch:
- 100% support for old and modern pat protocols
- UUID validation
- Incoming pat acceptor event
- Skull and entity pat events
- Custom particle and swing events

# Outline

DIYPat, like FOXPat, is split into the outgoing library and incoming library separated by regions.

The outgoing library holds 2 ping functions, a function for calling patter avatar store functions, and a function for patting the target every 3 ticks.

The incoming library holds a function for validating the uuid, 2 functions stored to avatar store for patters to pat you, and avatar store functions for old pat script compatibility.

# Events

DIYPat exposes a few events. The following is possible with events alone, and snippets of these are given in [Useful snippets](#useful-snippets):

- Running multiple functions through an event
- Adding a custom whitelist/blacklist handler
- Calling a function whenever you start or stop being patted
- Restricting patting to a certain part of your body
- Allowing other players to spawn particles on you
- Making a looping pat animation stop playing when you stop patting

This is an inexhaustive list, though it is encouraged to modify the pat script directly for anything not possible with events.

## Setting up events

After you've downloaded `diypat.lua` and moved it to your avatar, add these defaults to another script in your avatar.

> [!IMPORTANT]
> Just returning true in your `accept_incoming` event will allow anyone to pat you! See [Whitelist](#whitelist) for a whitelist snippet.

> [!CAUTION]
> Trying to create duplicate events will overwrite the previous event!

```lua
local diypat = require("diypat")

function diypat.accept_incoming(patter_uuid)
	return true
end

function diypat.entity_pat(patter_uuid)
	local yesPats, yesHearts = true, true

	return yesPats, yesHearts
end

function diypat.skull_pat(patter_uuid, pos)
	local yesPats, yesHearts = true, true

	return yesPats, yesHearts
end

function diypat.swing_arm()
	host:swingArm()
end

function diypat.create_particle(root_pos, hitbox_size, pattee_uuid)
	local offset = vec(math.random(), math.random(), math.random()) - vec(0.5, 0, 0.5)
	particles:newParticle("heart", offset * hitbox_size + root_pos)
end
```

## accept_incoming

Event called each time someone attempts to pat you.

Gives 1 value as an event callback:
- `patter_uuid`: The first callback is the patter's uuid as a string.

Expects 1 return:
- `accepted`: Returning true will accept the pat.

```lua
function diypat.accept_incoming()
	return true
end
```

## entity_pat

Event called each time someone pats your player after their pat is accepted by `accept_incoming`.

Gives 1 value as an event callback:
- `patter_uuid`: The first callback is the patter's uuid as a string.

Expects 2 returns:
- `yesPats`: Returning true as the first return accepts the pat. Returning nil or false denies it.
- `yesHearts`: Returning true as the second return allows particles spawned by the patter on you.

```lua
function diypat.entity_pat(patter_uuid)
	local yesPats, yesHearts = true, true

	return yesPats, yesHearts
end
```

## skull_pat

Event called each time someone pats one of your player skulls after their pat is accepted by `accept_incoming`.

Gives 2 values as event callbacks:
- `patter_uuid`: The first callback is the patter's uuid as a string.
- `pos`: The second callback is the block position of the skull being patted.

Expects 2 returns:
- `yesPats`: Returning true as the first return accepts the pat. Returning nil or false denies it.
- `yesHearts`: Returning true as the second return allows particles spawned by the patter on your skull.

```lua
function diypat.skull_pat(patter_uuid, pos)
	local yesPats, yesHearts = true, true

	return yesPats, yesHearts
end
```

## swing_arm

Event called each time you pat something else.

This event has no callbacks or returns.

```lua
function diypat.swing_arm()
	host:swingArm()
end
```

## create_particle

Event called each time you are patted by someone, or you pat something which allows you to create particles on it.

Gives 3 values as event callbacks:
- `root_pos`: The first callback is the world position at the bottom center of your pattee.
- `hitbox_size`: The second callback is the total hitbox or bounding box size of your pattee.
- `pattee_uuid`: The third callback is your pattee's uuid as a string.

```lua
function diypat.create_particle(root_pos, hitbox_size, pattee_uuid)
	local offset = vec(math.random(), math.random(), math.random()) - vec(0.5, 0, 0.5)
	particles:newParticle("heart", offset * hitbox_size + root_pos)
end
```

# Useful snippets

These snippets are written for your convenience.

## Multiple functions, one event

This snippet is for demonstrational purposes only. For cases where functions exist in multiple scripts throughout your avatar, it may be a good idea to write a pat handler script.

Calls multiple functions inside your event function.

```lua
local function squish()
	spring:applyForce(vec(0, -0.1, 0))
end

local function yip()
	sounds:playSound("minecraft:entity.fox.ambient", pos, 0.5, (math.random() - 0.5) * 0.2 + 1)
end

local function diypat.entity_pat(patter_uuid)
	squish()
	yip()
end
```

## Whitelist

Find and overwrite your `accept_incoming` event with this snippet.

Checks the patter against a whitelist before allowing them to pat you or a skull.

```lua
local whitelist = {
	["18af3143-5056-4122-9c8c-9d3eb956c407"] = true,
	JohnFigura = true,
}

local function is_whitelisted(uuid)
	local entity = world.getEntity(uuid)
	return entity and whitelist[entity:getName()] or whitelist[uuid]
end

function diypat.accept_incoming(patter_uuid)
	return is_whitelisted(patter_uuid)
end
```

## Blacklist

Find and overwrite your `accept_incoming` event with this snippet.

Checks the patter against a blacklist before allowing them to pat you or a skull.

```lua
local blacklist = {
	["18af3143-5056-4122-9c8c-9d3eb956c407"] = true,
	JohnFigura = true,
}

local function is_blacklisted(uuid)
	local entity = world.getEntity(uuid)
	return entity and blacklist[entity:getName()] or blacklist[uuid]
end

function diypat.accept_incoming(patter_uuid)
	return not is_blacklisted(patter_uuid) -- Take note of the `not` here
end
```

## on_pat, on_unpat, while_pat

Find and overwrite your `entity_pat` event with this snippet.

Adds on_pat, on_unpat, and while_pat functions which get called on a 15 tick timer.

```lua
local function on_pat()

end

local function on_unpat()

end

local function while_pat()

end

local pat_expire_time = 0
function events.tick()
	pat_expire_time = pat_expire_time - 1
	if pat_expire_time < 0 then return end

	while_pat()

	if pat_expire_time == 0 then
		on_unpat()
	end
end

function diypat.entity_pat(patter_uuid)
	local yesPats, yesHearts = true, true

	if pat_expire_time < 0 then
		on_pat()
	end

	pat_expire_time = 15

	return yesPats, yesHearts
end
```

## Automatically stop looping animation

Find and overwrite your `swing_arm` event with this snippet.

Automatically stop playing your swinging animation 20 ticks after you stop patting. This is an animation you create in Blockbench and index yourself https://figura-wiki.pages.dev/tutorials/Animations

```lua
local pat_animation = animations.model.pat_animation

local animation_expire_time = 0
function events.tick()
	animation_expire_time = animation_expire_time - 1
	if animation_expire_time == 0 then 
		pat_animation:stop()
	end
end

function diypat.swing_arm()
	animation_expire_time = 20

	pat_animation:play()
end
```

## Allow only head pats

Find and overwrite your `entity_pat` event with this snippet.

Lazily checks the hit position of the patter patting you, denying patting if they aren't looking at your head.

```lua
function diypat.entity_pat(patter_uuid)
	local _, hit_pos = world.getEntity(patter_uuid):getTargetedEntity()
	if not hit_pos then return false, false end
	local yesPats = (player:getPos() - hit_pos):length() > 1.35
	if not yesPats then return false, false end

	return yesPats, true
end
```