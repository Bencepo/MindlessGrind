-- Mindless Grind: the loop
-- Copyright (c) 2026 Bencepo. All rights reserved.
--
-- What one press does, from the lists in Classes.lua and the build in Talents.lua. Out of combat plain
-- addon code picks the step (Loop.Decide) and hands its macro to the button and to the macro on the
-- action bar. In combat nothing can be changed or read any more, so one fixed macro runs: a priority
-- list where the game skips what is not ready.
-- One press never casts more than one spell on the global cooldown, and nothing runs without a press.
-- Spells are identified by spell ID; macros get the client's own name for them.

local _, ns = ...
local ipairs, pcall, select, type = ipairs, pcall, select, type
local GetTime, InCombatLockdown = GetTime, InCombatLockdown
local L = ns.L

local Loop = {}
ns.Loop = Loop

local AUTO_SHOT, SHOOT = 75, 5019
local HUMANOID = 7
local TRIES = 3          -- presses in range before a step that does not work is skipped
local MACRO_MAX = 255
local MACRO = "Mindless" -- macro names have 16 characters at most

-- Off until the player switches them on: they pull more mobs, cost much mana or need longer fights.
local OFF = { [5171] = true, [19306] = true }

-- Spells that need a fight of some length to pay off, in seconds: debuffs and damage over time. Rake
-- after the Wowhead guide, the others from their duration (about 60 % of it) or, for Hunter's Mark,
-- what the global cooldown for it costs.
local PAYS = { [1130] = 15, [1978] = 9, [772] = 9, [589] = 10, [2944] = 10, [172] = 8, [980] = 14, [18265] = 15, [348] = 8,
	[8050] = 6, [8921] = 6, [5570] = 7, [1822] = 6 }

local issecret = issecretvalue or function() return false end

-- The value of a game function, or nil when it fails or the game hides the value.
local function read(fn, ...)
	if not fn then return nil end
	local ok, a, b = pcall(fn, ...)
	if not ok or issecret(a) then return nil end
	if issecret(b) then b = nil end
	return a, b
end

local function cond(c) return SecureCmdOptionParse("[" .. c .. "]1;0") == "1" end

local names, knownCache = {}, {}
local function name(id)
	local n = names[id]
	if not n then
		n = read(C_Spell.GetSpellName, id)
		names[id] = n
	end
	return n
end
Loop.Name = name

-- Known in any rank: the spell book answers by name.
local function known(id)
	local v = knownCache[id]
	if v == nil then
		local n = name(id)
		if not n then return false end -- not loaded yet: ask again next time
		v = (C_SpellBook and read(C_SpellBook.IsSpellKnown, id)) or read(C_Spell.GetSpellInfo, n) ~= nil
		knownCache[id] = v
	end
	return v
end
Loop.Known = known
function Loop.Forget() knownCache = {} end

local function db() return ns.db end

-- The switch of a spell.
function Loop.On(id)
	local v = db().spells[id]
	if v == nil then return not OFF[id] end
	return v
end
local function use(id) return id and known(id) and Loop.On(id) end

-- How long a fight lasts: the addon cannot read an enemy's health, but it can measure how long your
-- targets take to die, which is their health divided by your damage. A running average per kind of
-- enemy (normal, elite ...) and character.
local FIRST = { normal = 10, trivial = 4, minus = 4 } -- before the first kill; elites and the like: 40
local fightOf, fightAt
local alive, plate -- the target was seen alive; its nameplate, to look at it after the target changed

local function kindOfTarget()
	return read(UnitClassification, "target") or "normal"
end

local function times()
	local all = db().fights
	local me = (UnitName("player") or "?") .. " - " .. (GetRealmName() or "?")
	all[me] = all[me] or {}
	return all[me]
end

-- Seconds a fight with this kind of enemy takes (default: the target, without one a normal enemy).
function Loop.Expected(kind)
	kind = kind or (cond("harm,nodead") and kindOfTarget()) or "normal"
	return times()[kind] or FIRST[kind] or 40
end

-- How many enemies fight you at once: counted by their nameplates in every fight, averaged over the last
-- few. The macro cannot change in combat, so the last fights decide about the next one. Without enemy
-- nameplates it stays at one.
local packNow = 0
function Loop.Pack() return times().pack or 1 end

local function countPack()
	local n = 0
	for i = 1, 40 do
		local unit = "nameplate" .. i
		if read(UnitIsUnit, unit, "target") then plate = unit end
		if read(UnitCanAttack, "player", unit) and read(UnitAffectingCombat, unit)
			and (read(UnitThreatSituation, "player", unit) or read(UnitThreatSituation, "pet", unit)) then n = n + 1 end
	end
	if n > packNow then packNow = n end
end

-- Close enough to hit, told by the game's own check (about 10 yards); out of combat only.
local function close() return read(CheckInteractDistance, "target", 3) == true end

-- The target died. Without a clock it died to the first hit.
local function killed()
	if fightAt or alive and ns.Learn.Any() then
		ns.Kills.Report("target")
		local t = math.max(fightAt and GetTime() - fightAt or 0, 1)
		local kind = fightOf or "normal"
		if t <= 120 then
			local all = times()
			local old = all[kind]
			all[kind] = old and old * 0.7 + t * 0.3 or t
			ns.Learn.Kill(t, kind)
		end
	end
	fightAt, alive = nil, false
end

-- Called often: starts the clock with a living target in combat, stops it when that target is dead.
function Loop.Watch()
	if InCombatLockdown() then countPack() end
	if cond("dead") then
		killed()
	elseif cond("harm,nodead") then
		if not alive then alive, fightOf = true, kindOfTarget() end
		if not fightAt and InCombatLockdown() then fightAt = GetTime() end
	end
end

local function pays(id) return not (db().smart and PAYS[id]) or Loop.Expected() >= PAYS[id] end

local function weapon(slot, wanted)
	local id = read(GetInventoryItemID, "player", slot)
	if not id then return false end
	local ok, _, _, _, _, _, class, sub = pcall(C_Item.GetItemInfoInstant, id)
	return ok and class == 2 and sub == wanted
end
function Loop.Dagger(slot) return weapon(slot, 15) end
function Loop.Wand() return known(SHOOT) and weapon(18, 19) end

local function inRange(id) return read(C_Spell.IsSpellInRange, name(id), "target") == true end

local function busy()
	local ok, a = pcall(UnitCastingInfo, "player")
	if ok and (issecret(a) or a ~= nil) then return true end
	ok, a = pcall(UnitChannelInfo, "player")
	return ok and (issecret(a) or a ~= nil)
end

---------------------------------------------------------------------------
-- The fight: one macro, built out of combat
---------------------------------------------------------------------------

local TARGET = "/targetenemy [noharm][dead]"
local ON = "[harm,nodead]"

-- The class's pets fight along: switched on, and not a Lone Wolf hunter.
local function withPet()
	local c = ns.Class
	return c.pet and db().pet and not (c.loneWolf and ns.Talents.Has(c.loneWolf))
end

function Loop.Lines()
	local b = ns.Class.builds[ns.Talents.Spec()]
	b = type(b) == "function" and b() or b
	if ns.Learn.Ready() then return ns.Learn.Lines(b) end
	return b
end

local function sequence(ids, stop)
	local seq = {}
	for _, id in ipairs(ids) do seq[#seq + 1] = name(id) end
	if stop then seq[#seq + 1] = "null" end -- a step that never casts: the rest of the fight waits here
	return "/castsequence " .. ON .. " reset=target " .. table.concat(seq, ", ")
end

local PLAIN = {
	target = function() return TARGET end,
	stop = function() return "/stopmacro [channeling]" end,
	attack = function() return "/startattack " .. ON end,
	pet = function() return withPet() and "/petattack " .. ON end,
	auto = function() return known(AUTO_SHOT) and "/cast " .. ON .. " !" .. name(AUTO_SHOT) end,
	wand = function() return db().wand and Loop.Wand() and "/cast " .. ON .. " !" .. name(SHOOT) end,
}

-- force: a spell the player uses by hand, also when it is off by default
local function wants(e, id)
	if e.force then return known(id) and db().spells[id] ~= false end
	return use(id)
end

local KINDS = {
	aoe = function(e) return use(e[2]) and Loop.Pack() >= e[3] - 0.25 and "/cast " .. name(e[2]) end,
	open = function(e) return wants(e, e[2]) and not (e.far and close()) and "/cast [nocombat] " .. name(e[2]) end,
	cast = function(e) return wants(e, e[2]) and "/cast " .. name(e[2]) end,
	form = function(e) return use(e[2]) and "/cast [noform] " .. name(e[2]) end,
	once = function(e)
		if e.pick then
			local id = e.pick()
			return id and Loop.On(e.key) and sequence({ id }, true)
		end
		local ids = {}
		for i = 2, #e do
			if wants(e, e[i]) and (e.force or pays(e[i])) then ids[#ids + 1] = e[i] end
		end
		return #ids > 0 and sequence(ids, true)
	end,
	round = function(e)
		local ids = {}
		for i = 2, #e do
			if known(e[i]) then ids[#ids + 1] = e[i] end
		end
		return #ids > 0 and sequence(ids)
	end,
	combo = function(e)
		local builder, finisher = e.builder(), e.finisher()
		if not (builder and known(builder) and finisher and known(finisher)) then return nil end
		local ids = { }
		-- Slice and Dice needs a combo point, a bleed makes one
		if ns.class == "ROGUE" and use(e.first[1]) then ids[1], ids[2] = builder, e.first[1]
		elseif use(e.first[1]) and pays(e.first[1]) then ids[1] = e.first[1] end
		local n = e.points or db().points
		if builder == 1310706 and not e.points then n = math.ceil(n / 2) end -- Mutilate gives two
		for _ = 1, n do ids[#ids + 1] = builder end
		ids[#ids + 1] = finisher
		return sequence(ids)
	end,
}

function Loop.FightText()
	local out, icon = {}, nil
	for _, e in ipairs(Loop.Lines()) do
		local line, keep, main
		if type(e) == "string" then
			line, keep = PLAIN[e](), true
		else
			local ok = not (e.talent and not ns.Talents.Has(e.talent)) and not (e.when and not e.when())
			for _, id in ipairs(e.unless or {}) do
				if use(id) then ok = false end
			end
			line, keep = ok and KINDS[e[1]](e), e.keep
			main = e[1] == "combo" and e.builder() or (e[1] == "cast" or e[1] == "once" or e[1] == "aoe") and e[2]
		end
		if line then
			out[#out + 1] = { line, keep }
			icon = icon or main
		end
	end
	Loop.main = icon or AUTO_SHOT
	local function join()
		local t = { "#showtooltip" .. (icon and name(icon) and " " .. name(icon) or "") }
		for _, l in ipairs(out) do t[#t + 1] = l[1] end
		return table.concat(t, "\n")
	end
	local text = join()
	while #text > MACRO_MAX do
		-- the icon first, then the least important line that may go
		if icon then
			icon = nil
		else
			local i = #out
			while i > 1 and out[i][2] do i = i - 1 end
			table.remove(out, i > 1 and i or #out)
		end
		text = join()
	end
	return text
end

-- A character macro keeps the place in the cast sequence between presses. Character macros only: an
-- account macro would be shared with other classes. nil when all 18 places are taken.
local function macroIndex()
	local first = (MAX_ACCOUNT_MACROS or 120) + 1
	local _, count = GetNumMacros()
	for i = first, first + (count or 0) - 1 do
		if GetMacroInfo(i) == MACRO then return i end
	end
end

local fight = { text = "" }
Loop.fight = fight

function Loop.FindMacro()
	fight.index = macroIndex()
	if fight.index then fight.told = nil end
	return fight.index
end

-- The character macro is the button for the action bar: out of combat its text follows the loop, for
-- a fight it holds the fight macro. (A macro with /click on our button would do nothing: the game
-- does not let a macro click a button that runs a macro.)
-- text: this step's macro, nil: the fight macro. true when the macro now has that text.
function Loop.Sync(text)
	local index = fight.index
	if not index then return false end
	text = text or fight.text
	local n, _, body = GetMacroInfo(index)
	if n ~= MACRO then -- macros were added or deleted: the places moved
		index = Loop.FindMacro()
		if not index then return false end
		body = select(3, GetMacroInfo(index))
	end
	if body == text then return true end
	if InCombatLockdown() or (MacroFrame and MacroFrame:IsShown()) then return false end
	pcall(EditMacro, index, MACRO, nil, text)
	return select(3, GetMacroInfo(index)) == text
end

-- Out of combat: another kind of target or a new average can change what pays off.
local lastExpected
function Loop.Adapt()
	local e = math.floor(Loop.Expected()) .. (close() and "c" or "f") .. math.floor(Loop.Pack() * 4)
	if e ~= lastExpected then
		lastExpected = e
		fight.text = Loop.FightText()
	end
end

-- Returns false when it has to wait for the end of combat.
function Loop.Build()
	if InCombatLockdown() then return false end
	fight.text = Loop.FightText()
	if not Loop.FindMacro() then
		pcall(CreateMacro, MACRO, "INV_MISC_QUESTIONMARK", fight.text, true)
		Loop.FindMacro()
	end
	if not fight.index and not fight.told then
		fight.told = true
		print(ns.PREFIX .. L["All character macro slots are taken. Delete one (/macro), then Mindless Grind can make its macro for your action bar."])
	end
	return true
end

---------------------------------------------------------------------------
-- State between presses (all of it only matters out of combat)
---------------------------------------------------------------------------

local st = { pocketTries = 0, openerTries = 0, waitUntil = 0 }
Loop.st = st
local tries, triedAt = {}, {} -- by step key: a step that does not work is skipped for a minute

local function left(key, most)
	if triedAt[key] and GetTime() - triedAt[key] > 60 then tries[key] = nil end
	return (tries[key] or 0) < (most or TRIES)
end

function Loop.NewTarget()
	st.pocketDone, st.pocketTries, st.openerTries, st.openerFailed = nil, 0, 0, nil
	-- the game can take the next enemy at once: did the last one die?
	if plate and read(UnitIsDead, plate) then killed() end
	fightAt, plate, alive = nil, nil, false
	ns.Learn.NewTarget()
	Loop.Watch()
end

function Loop.CombatEnded()
	if packNow > 0 then
		local all = times()
		all.pack = ((all.pack or 1) + packNow) / 2
		packNow = 0
	end
end

function Loop.PetChanged() tries.pet = nil end

-- A spell of the player went off.
function Loop.Cast(spellID)
	if issecret(spellID) or not spellID then return end
	ns.Learn.Cast(spellID)
	local n = name(spellID)
	if not n then return end
	if ns.Class.pocket and n == name(ns.Class.pocket) then
		st.pocketDone = true
		st.waitUntil = GetTime() + 0.5 -- the loot comes a moment later; an opener now would lose it
	end
end

-- An error text of the game.
function Loop.Error(msg)
	if issecret(msg) or not msg then return end
	if msg == ERR_ALREADY_PICKPOCKETED or msg == SPELL_FAILED_TARGET_NO_POCKETS then
		st.pocketDone = true
	elseif msg == SPELL_FAILED_NOT_BEHIND then
		st.openerFailed = true
	end
end

---------------------------------------------------------------------------
-- Out of combat: which step comes next
---------------------------------------------------------------------------

-- Names of the player's buffs, read at most once a second; nil when the game hides them.
local buffs, buffsAt = {}, -1
local function readBuffs()
	local now = GetTime()
	if now - buffsAt < 1 then return buffs end
	buffsAt, buffs = now, {}
	for i = 1, 60 do
		local ok, aura = pcall(C_UnitAuras.GetAuraDataByIndex, "player", i, "HELPFUL")
		if not ok or issecret(aura) then buffs = nil break end
		if not aura then break end
		if issecret(aura.name) then buffs = nil break end
		buffs[aura.name] = true
	end
	return buffs
end

local function buffed(ids)
	local b = readBuffs()
	if not b then return true end -- hidden: do not guess
	for _, id in ipairs(ids) do
		if b[name(id) or ""] then return true end
	end
	return false
end

-- The key of a prep entry's switch.
function Loop.PrepKey(e) return e.key or e[1] end

local function prep()
	for _, e in ipairs(ns.Class.prep) do
		local key = Loop.PrepKey(e)
		if Loop.On(key) and left(key) and not (e.build and e.build ~= ns.Talents.Spec()) then
			local id
			if e.pick then id = e.pick() else
				for _, c in ipairs(e) do
					if known(c) then id = c break end
				end
			end
			if id then
				local missing
				if e.kind == "imbue" then
					missing = read(GetWeaponEnchantInfo) == false
				else
					missing = not buffed(e.group or { id })
				end
				if missing then
					return "prep", id, (e.human and "/cancelform [form]\n" or "") .. "/cast " .. name(id), nil, key
				end
			end
		end
	end
end

local function pet()
	if not withPet() then return end
	local c = ns.Class
	if cond("@pet,dead") and c.revive and known(c.revive) and left("pet", 4) then
		return "prep", c.revive, "/cast " .. name(c.revive), nil, "pet"
	elseif cond("nopet") and left("pet", 4) then
		local first, second = c.pet[1], c.revive or c.pet[2]
		if c.pets and db().petSpell ~= "auto" and known(db().petSpell) then first = db().petSpell end
		if not known(first) then first = second end
		if not (first and known(first)) then return end
		-- after two failures: a dead pet that vanished needs Revive Pet, a warlock without a shard the Imp
		local id = ((tries.pet or 0) >= 2 and second and known(second)) and second or first
		return "prep", id, "/cast " .. name(id), nil, "pet"
	end
end

-- The opener as a spell ID, nil when none is known.
function Loop.Opener()
	local want = db().opener
	if ns.class == "ROGUE" and type(want) == "number" and known(want) and (want ~= 8676 or Loop.Dagger(16)) then return want end
	for _, id in ipairs(ns.Class.openers or {}) do
		if known(id) and (id ~= 8676 or Loop.Dagger(16)) then return id end
	end
end

-- Pulls start hidden: rogues, and cats who want to.
function Loop.Sneaks()
	local c = ns.Class
	if not (c.stealth and known(c.stealth)) then return false end
	if c.stealthForm then return db().prowl and c.form() == c.stealthForm end
	return db().stealth
end

local function wantsPocket()
	local id = ns.Class.pocket
	if not (id and db().pocket and known(id)) or st.pocketDone or st.pocketTries >= TRIES then return false end
	local kind, kindID = read(UnitCreatureType, "target")
	return kind == nil or kindID == nil or kindID == HUMANOID -- hidden by the game: just try
end

-- Eating and drinking: off until the player switches it on. Only where the game tells the health.
local FOOD, DRINK = 433, 430 -- the spells behind every food and drink
local bags -- { [FOOD] = itemID, [DRINK] = itemID }: the best ones carried

function Loop.BagsChanged() bags = nil end

local function percent(now, most, ...)
	local a, b = read(now, "player", ...), read(most, "player", ...)
	return a and b and b > 0 and a / b * 100 or nil
end
local function healthLeft() return percent(UnitHealth, UnitHealthMax) end
function Loop.CanRest() return healthLeft() ~= nil end

local function carried()
	if bags then return bags end
	bags = {}
	local level, best = UnitLevel("player"), {}
	for bag = 0, 4 do
		for slot = 1, C_Container.GetContainerNumSlots(bag) or 0 do
			local item = read(C_Container.GetContainerItemID, bag, slot)
			local spell = item and read(C_Item.GetItemSpell, item)
			for _, kind in ipairs({ FOOD, DRINK }) do
				if spell and spell == name(kind) then
					local need = select(5, C_Item.GetItemInfo(item or 0)) or 0
					if need <= level and need >= (best[kind] or 0) then bags[kind], best[kind] = item, need end
				end
			end
		end
	end
	return bags
end

-- Food below the limit, drink below it for those with mana; while it works the button waits.
local function rest()
	if not db().rest then return end
	local health, mana = healthLeft(), percent(UnitPower, UnitPowerMax, 0)
	if not health then return end
	local b, limit = readBuffs() or {}, db().restAt
	local eating, drinking = b[name(FOOD) or ""], b[name(DRINK) or ""]
	local function take(kind, value, active)
		local item = value and value < limit and not active and carried()[kind]
		if not (item and left("rest" .. kind)) then return end
		return "rest", kind, ("#showtooltip item:%d\n/use item:%d"):format(item, item), nil, "rest" .. kind
	end
	local step, id, text, why, key = take(FOOD, health, eating)
	if not step then step, id, text, why, key = take(DRINK, mana, drinking) end
	if step then return step, id, text, why, key end
	if eating and health < 95 or drinking and mana and mana < 95 then return "idle", nil, "", L["Eating and drinking"] end
end

local function idle(why) return "idle", nil, "", why end

local function decide()
	if InCombatLockdown() then return "fight" end
	if UnitIsDeadOrGhost("player") then return idle(L["You are dead"]) end
	if IsMounted() then return idle(L["Mounted"]) end
	if read(UnitOnTaxi, "player") then return idle(L["On a flight"]) end
	if busy() then return idle(L["Casting"]) end
	local c, now = ns.Class, GetTime()
	local hidden = cond("stealth")
	if not hidden then
		local step, id, text, why, key = rest()
		if step then return step, id, text, why, key end
		step, id, text, _, key = pet()
		if not step then step, id, text, _, key = prep() end
		if step then return step, id, text, nil, key end
	end
	local form = c.form and c.form()
	if form and Loop.On(form) and cond("noform") and left("form") then
		return "prep", form, "/cast " .. name(form), nil, "form"
	end
	local target = cond("harm,nodead")
	if Loop.Sneaks() then
		if not hidden then return "stealth", c.stealth, "/cast [nostealth,nocombat] " .. name(c.stealth) end
		if not target then return "target", nil, TARGET end
		if now < st.waitUntil then return "pocket", c.pocket, "" end
		if wantsPocket() then return "pocket", c.pocket, "/cast " .. ON .. " " .. name(c.pocket) end
		local opener = Loop.Opener()
		if opener and not st.openerFailed and st.openerTries < TRIES then
			return "opener", opener, "/cast " .. ON .. " " .. name(opener)
		end
		return "opener", Loop.main
	end
	if not target then return "target", nil, TARGET end
	return "fight", Loop.main
end

-- step key, spell ID for the icon, macro text (nil: the fight macro; without a cast when there is
-- nothing to do now), reason, key for counting tries. Reads only, so the symbol can ask at any time.
function Loop.Decide()
	local step, id, text, why, key = decide()
	if text and text:sub(1, 1) ~= "#" then
		-- the icon on the action bar shows the step
		local n = name(id or ns.Class.stealth or Loop.main or AUTO_SHOT)
		text = "#showtooltip " .. (n or "") .. (text ~= "" and "\n" .. text or "")
	end
	return step, id, text, why, key
end

-- Counts a press of a step that may never work, so the loop cannot get stuck on it.
function Loop.Pressed(step, id, key)
	local now = GetTime()
	if now - (st.pressedAt or 0) < 0.2 then return end -- one press can be reported twice
	st.pressedAt = now
	if key then
		if now - (triedAt[key] or 0) > 1.5 then tries[key], triedAt[key] = (tries[key] or 0) + 1, now end
	elseif step == "pocket" and now >= st.waitUntil then
		if inRange(ns.Class.pocket) then st.pocketTries = st.pocketTries + 1 end
	elseif step == "opener" and id and id ~= Loop.main then
		if inRange(id) then st.openerTries = st.openerTries + 1 end
	end
end

-- The spells of a build's fight that get a switch, in order. Second: which of them are for packs.
function Loop.Switches()
	local list, seen, packs = {}, {}, {}
	for _, e in ipairs(Loop.Lines()) do
		if type(e) == "table" and e[1] == "aoe" then packs[e[2]] = true end
	end
	local function add(id)
		if id and not seen[id] then seen[id] = true list[#list + 1] = id end
	end
	for _, e in ipairs(Loop.Lines()) do
		if type(e) == "table" and not (e.talent and not ns.Talents.Has(e.talent)) then
			if e.key then add(e.key)
			elseif e[1] == "combo" then add(e.first[1])
			elseif e[1] == "aoe" then add(e[2])
			elseif e[1] ~= "round" and e[1] ~= "form" and not e.keep then
				for i = 2, #e do add(e[i]) end
			end
		end
	end
	return list, packs
end
