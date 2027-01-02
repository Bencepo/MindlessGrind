-- Mindless Grind: learns from how you play
-- Copyright (c) 2026 Bencepo. All rights reserved.
--
-- Notes your own attack spells per killed target and how long the kill took, apart for fights by hand
-- and fights with the button. From enough fights by hand it makes a priority list like the ones in
-- Classes.lua. Only the player's own casts, kept on this computer; nothing is sent anywhere.
-- MindlessGrindDB.learn["Name - Realm"][tree] = {
--   own = { n, time, s = { [spellID] = { casts, kills it was used in, sum of its first positions } } },
--   loop = { n, time } }

local _, ns = ...
local ipairs, pairs, type = ipairs, pairs, type

local Learn = { MIN = 10 } -- fights by hand before the list can be used
ns.Learn = Learn

local KEEP = 60 -- fights that count; then the old ones fade, so it follows new spells and gear
local AUTO = { [75] = true, [5019] = true }
local read, issecret = ns.read, ns.issecret

local casts, byLoop, pressedAt = {}, false, -10

-- One ID for all ranks of a spell: the first one seen in this build's data or the class lists.
local ids, listed = nil, {}
local function baseID(spellID)
	local Loop = ns.Loop
	if not ids then
		ids, listed = {}, {}
		local function add(id)
			local n = type(id) == "number" and Loop.Name(id)
			if n and not ids[n] then ids[n], listed[id] = id, true end
		end
		for _, b in ipairs(ns.Class.builds) do
			for _, e in ipairs(type(b) == "function" and b() or b) do
				if type(e) == "table" then
					for i = 2, #e do add(e[i]) end
					if e.builder then add(e.builder()) add(e.finisher()) end
				end
			end
		end
		-- spells outside the class lists keep the ID they were learned with, whatever rank comes next
		for _, tree in pairs(ns.db.learn[ns.Me()] or {}) do
			for id in pairs(tree.own.s) do
				local n = Loop.Name(id)
				if n and not ids[n] then ids[n] = id end
			end
		end
	end
	local n = Loop.Name(spellID)
	if not n then return nil end
	ids[n] = ids[n] or spellID
	return ids[n]
end

function Learn.Forget() ids = nil end

local function data(create)
	local all = ns.db.learn
	local me = ns.Me()
	local tree = ns.Talents.Spec()
	if create then
		all[me] = all[me] or {}
		all[me][tree] = all[me][tree] or { own = { n = 0, time = 0, s = {} }, loop = { n = 0, time = 0 } }
	end
	return all[me] and all[me][tree]
end

-- A press in combat can take the next enemy and hit it at once: then the press came a moment before.
function Learn.NewTarget() casts, byLoop = {}, GetTime() - pressedAt < 0.5 end

-- The button or the macro was pressed in this fight.
function Learn.Pressed() byLoop, pressedAt = true, GetTime() end

function Learn.Any() return #casts > 0 end

function Learn.Cast(spellID)
	if issecret(spellID) or not spellID or AUTO[spellID] then return end
	local id = baseID(spellID)
	-- buffs, heals and the like are not learned; the game does not call attacks around you harmful, the class list knows them
	if id and (listed[id] or read(C_Spell.IsSpellHarmful, spellID)) then casts[#casts + 1] = id end
end

local ELITE = { elite = true, rareelite = true, worldboss = true }

function Learn.Kill(seconds, kind)
	Learn.last = ("%s, %s, %d attacks"):format(kind, byLoop and "button" or "by hand", #casts)
	Learn.changed = true
	if not ELITE[kind] and #casts > 0 then
		local d = data(true)
		local side = byLoop and d.loop or d.own
		if side.n >= KEEP then
			side.n, side.time = side.n / 2, side.time / 2
			for _, s in pairs(side.s or {}) do s[1], s[2], s[3] = s[1] / 2, s[2] / 2, s[3] / 2 end
		end
		side.n, side.time = side.n + 1, side.time + seconds
		if not byLoop then
			local seen = {}
			for pos, id in ipairs(casts) do
				local s = side.s[id] or { 0, 0, 0 }
				side.s[id] = s
				s[1] = s[1] + 1
				if not seen[id] then
					seen[id] = true
					s[2], s[3] = s[2] + 1, s[3] + pos
				end
			end
		end
	end
	Learn.NewTarget()
end

-- Fights and average seconds: by hand, with the button.
function Learn.Stats()
	local d = data()
	if not d then return 0, 0, 0, 0 end
	local own, loop = d.own, d.loop
	return math.floor(own.n), own.n > 0 and own.time / own.n or 0, math.floor(loop.n), loop.n > 0 and loop.time / loop.n or 0
end

-- The class list's own filler, for a list without anything to press again: nil when auto attack, Auto
-- Shot or the wand fill the gaps.
local function spare(base)
	local Loop, last = ns.Loop, nil
	for _, e in ipairs(base) do
		if e == "attack" or e == "auto" or e == "wand" and ns.db.wand and Loop.Wand() then return nil end
		if type(e) == "table" and e[1] == "cast" and Loop.Fits(e) and Loop.Known(e[2]) and Loop.On(e[2]) then last = e[2] end
	end
	return last and { "cast", last, keep = true }
end

function Learn.Ready() return ns.db.learned and Learn.Stats() >= Learn.MIN end

-- The class list with the player's own spells and order in it. The frame (target, attack, pet, form,
-- combo, wand) stays; combo gets the player's own number of builders.
function Learn.Lines(base)
	local own = data().own
	local list, combo, taken = {}, nil, {}
	-- the way out of Stealth is a step of its own
	for _, id in ipairs(ns.Class.openers or {}) do taken[id] = true end
	taken[ns.Class.pocket or 0] = true
	for _, e in ipairs(base) do
		if type(e) == "table" and e[1] == "combo" then
			-- the builder the player uses most
			local builder, most = e.builder(), 0
			for _, id in ipairs(ns.Class.builders or {}) do
				local s = own.s[id]
				if s and s[1] > most and ns.Loop.Known(id) then builder, most = id, s[1] end
				taken[id] = true
			end
			local f = own.s[e.finisher() or 0]
			taken[e.finisher() or 0], taken[e.first[1]] = true, true
			combo = { "combo", first = e.first, finisher = e.finisher, builder = function() return builder end,
				lead = e.lead, double = e.double,
				points = f and most > 0 and math.max(1, math.min(5, math.floor(most / f[1] + 0.5))) or nil }
		end
	end
	for id, s in pairs(own.s) do
		-- used in four of ten fights or more
		if not taken[id] and s[2] >= own.n * 0.4 and ns.Loop.Known(id) then
			local cd = read(GetSpellBaseCooldown, id)
			list[#list + 1] = { id = id, pos = s[3] / s[2], per = s[1] / s[2],
				cd = type(cd) == "number" and cd > 1500 }
		end
	end
	table.sort(list, function(a, b) return a.pos < b.pos or a.pos == b.pos and a.id < b.id end)
	local pull, once, ready, filler = {}, { "once", force = true }, {}, nil
	for _, s in ipairs(list) do
		if s.pos < 1.3 and s.per < 1.2 and not next(pull) then pull[1] = { "open", s.id, force = true }
		elseif s.cd then ready[#ready + 1] = { "cast", s.id, force = true }
		elseif s.per < 1.3 or ns.Loop.Lasts(s.id) then once[#once + 1] = s.id
		elseif not filler or s.per >= filler.per then filler = { "cast", s.id, force = true, keep = true, per = s.per } end
	end
	local out = {}
	local function addAll(t) for _, e in ipairs(t) do out[#out + 1] = e end end
	for _, e in ipairs(base) do
		if type(e) == "string" and e ~= "wand" or type(e) == "table" and e[1] == "form" then out[#out + 1] = e end
	end
	addAll(pull)
	if #once > 1 then out[#out + 1] = once end
	addAll(ready)
	if combo then out[#out + 1] = combo end
	-- a spell without a cooldown stops everything below it: only the one used most, and last
	if filler then
		out[#out + 1] = filler
	elseif not combo then
		out[#out + 1] = spare(base)
	end
	for _, e in ipairs(base) do
		if e == "wand" or type(e) == "table" and e.keep and (combo or not filler) then out[#out + 1] = e end
	end
	return out
end
