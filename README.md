# FOXPat

FOXPat is a simple modern pat protocol with a whitelist. FOXPat lets you configure:

- Whitelist
- Events
- Actions

# Whitelist

You can give other players consent to pat you through your whitelist. Whitelists support names or uuids, and can optionally be treated as a blacklist.

```lua
local foxpat = require("foxpat")

foxpat.config.whitelist = {
	Steve = true,
	["8667ba71-b85a-4004-af54-457a9734eed7"] = true,
}
foxpat.config.use_blacklist = false
```

# Events

You can create events that fire whenever someone pats you. Events are split into two subcategories, `entity` and `skull`. The included events are:

- `on_pat` - This event gets called *once* when anyone starts patting.
- `on_unpat` - This event gets called *once* when your last patter stops patting.
- `while_pat` - This event gets called every tick while being patted.
- `each_pat` - This event gets called for every individual pat received.

Calling `table.insert` allows you to register an event function.

```lua
local foxpat = require("foxpat")

-- Create the each_pat event, indexing into foxpat.events.entity
table.insert(foxpat.events.entity.each_pat, function(patter)
	sounds:playSound("minecraft:entity.fox.ambient", player:getPos(), 0.5)
end)
```

The `each_pat` event can return whether you want the patter to swing their arm or spawn particles on you. These features are only enabled with `immediate_events` set to true.

By default, returning nothing will allow pats but deny hearts

- yesPats: The first return from an event allows for allowing or denying pats *or swinging for old protocols*. Returning nil here defaults to true. A single **false** returned from any each_pat event called will **deny patting.**
- yesHearts: The second return from an event allows for allowing or denying pat particles. Returning nil here defaults to false. A single **true** returned from any each_pat event called will **allow particles.**

```lua
local foxpat = require("foxpat")

-- Enable immediate_events
foxpat.config.immediate_events = true

-- Create the each_pat event
table.insert(foxpat.events.entity.each_pat, function(patter)
	-- Deny pats from the patter if they aren't looking at you
	if patter:getTargetedEntity() ~= player then return false, nil end

	sounds:playSound("minecraft:entity.fox.ambient", player:getPos(), 0.5)
end)

table.insert(foxpat.events.entity.each_pat, function(patter)
	-- Allow the patter to spawn their own particles
	return nil, true
end)
```

# Actions

Actions are functions which let you control how your player reacts to being patted or patting something.

```lua
-- Uses a BlockBench animation for swinging instead of the vanilla swing action.
function lib.action.swing_arm()
	animations.model.pat:play()
end

-- Uses cherry leaves instead of heart particle, and inflates the area size by 0.5 blocks. Also creates 3 particles per pat instead of 1.
function foxpat.action.create_particle(pos, size, target)
	size = size + 0.5

	for _ = 1, 3 do
		local offset = vec(math.random(), math.random(), math.random()) - vec(0.5, 0, 0.5)
		particles:newParticle("cherry_leaves", offset * size + pos)
	end
end

-- Prints and plays a sound whenever a non-whitelisted player tries patting you
function foxpat.action.failed_pat(patter)
	if host:isHost() then
		print(patter:getName() .. " tried to pat you but isn't whitelisted")
	end

	sounds:playSound("minecraft:entity.skeleton.ambient", player:getPos())
end
```

Of course, if there are any features that FOXPat doesn't support that you need, you are free to modify FOXPat in any way you'd like. FOXPat is, by design, a simple script with only the bare minimum features required.
