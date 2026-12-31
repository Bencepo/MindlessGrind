-- Mindless Grind: the loop
-- Copyright (c) 2026 Bencepo. All rights reserved.
--
-- What one press does. Out of combat plain addon code picks the step (Loop.Decide) and hands its
-- macro to the secure button before the click. In combat nothing can be changed or read any more, so
-- one fixed macro runs: a cast sequence plus a priority list, where the game skips what is not ready.
-- One press never casts more than one spell on the global cooldown, and nothing runs without a press.
-- Spells are identified by spell ID; macros get the client's own name for them.

local _, ns = ...
local ipairs, pcall, select = ipairs, pcall, select
local GetTime, InCombatLockdown = GetTime, InCombatLockdown
local L = ns.L

local Loop = {}
ns.Loop = Loop

local S = { -- rank 1 IDs
	stealth = 1784, pocket = 921, ambush = 8676, garrote = 703, cheap = 1833,
	sinister = 1752, backstab = 53, hemo = 16511, evis = 2098, slice = 5171, riposte = 14251,
	auto = 75, mark = 1130, sting = 1978, arcane = 3044, aimed = 19434, multi = 2643,
	raptor = 2973, mongoose = 1495, call = 883, revive = 982, mend = 136, hawk = 13165,
}
Loop.S = S
local ASPECTS = { 13163, 13165, 13161, 5118, 13159, 20043 }
local HUMANOID = 7
local TRIES = 3          -- presses in range before a step that does not work is skipped
local MACRO_MAX = 255
local MACRO = "Mindless" -- macro names have 16 characters at most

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

local function inRange(id) return read(C_Spell.IsSpellInRange, name(id), "target") == true end

local function busy()
	local ok, a = pcall(UnitCastingInfo, "player")
	if ok and (issecret(a) or a ~= nil) then return true end
	ok, a = pcall(UnitChannelInfo, "player")
	return ok and (issecret(a) or a ~= nil)
end

local function db() return ns.db end

---------------------------------------------------------------------------
-- The fight: one macro, built out of combat
---------------------------------------------------------------------------

local TARGET = "/targetenemy [noharm][dead]"
local ON = "[harm,nodead]"

function Loop.Builder()
	local want = db().builder
	if want == "hemo" and known(S.hemo) then return S.hemo end
	if want == "backstab" and known(S.backstab) then return S.backstab end
	return S.sinister
end

local function has(id, key) return (not key or db()[key]) and known(id) end

-- Lines from most to least important; from the end they are dropped until the macro fits.
local function rogueLines()
	local builder = name(Loop.Builder())
	if not builder then return {} end
	local t = { TARGET, "/startattack " .. ON }
	if has(S.riposte) then t[#t + 1] = "/cast " .. name(S.riposte) end
	if known(S.evis) then
		local seq = {}
		if has(S.slice, "slice") then
			seq[1], seq[2] = builder, name(S.slice)
		end
		for _ = 1, db().points do seq[#seq + 1] = builder end
		seq[#seq + 1] = name(S.evis)
		t[#t + 1] = "/castsequence " .. ON .. " reset=target " .. table.concat(seq, ", ")
	end
	-- also the way out when the finisher has no combo points (all builders missed), and in front of
	-- the target when Backstab does not work
	t[#t + 1] = "/cast " .. ON .. " " .. name(S.sinister)
	return t
end

local function hunterLines()
	local t = { TARGET }
	if db().pet then t[#t + 1] = "/petattack " .. ON end
	if name(S.auto) then t[#t + 1] = "/cast " .. ON .. " !" .. name(S.auto) end
	local once = {}
	if has(S.mark, "mark") then once[#once + 1] = name(S.mark) end
	if has(S.sting, "sting") then once[#once + 1] = name(S.sting) end
	if #once > 0 then
		-- once per target: the sequence then waits on a step that never casts
		once[#once + 1] = "null"
		t[#t + 1] = "/castsequence " .. ON .. " reset=target " .. table.concat(once, ", ")
	end
	for _, e in ipairs({ { S.arcane, "arcane" }, { S.raptor }, { S.aimed, "aimed" }, { S.multi, "multi" }, { S.mongoose } }) do
		if has(e[1], e[2]) then t[#t + 1] = "/cast " .. name(e[1]) end
	end
	return t
end

function Loop.FightText()
	local lines = ns.class == "ROGUE" and rogueLines() or hunterLines()
	table.insert(lines, 1, ns.class == "ROGUE" and "#showtooltip " .. (name(Loop.Builder()) or "") or "#showtooltip")
	local text = table.concat(lines, "\n")
	while #text > MACRO_MAX and #lines > 1 do
		lines[#lines] = nil
		text = table.concat(lines, "\n")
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

local st = { pocketTries = 0, openerTries = 0, petTries = 0, hawkTries = 0, mendTries = 0,
	petAt = 0, hawkAt = 0, mendAt = 0, lootUntil = 0, waitUntil = 0 }
Loop.st = st

function Loop.NewTarget()
	st.pocketDone, st.pocketTries, st.openerTries, st.openerFailed = nil, 0, 0, nil
end

function Loop.CombatEnded()
	st.lootUntil = GetTime() + (db().lootPause or 0)
	st.mend = ns.class == "HUNTER" and db().mend or nil
	st.mendTries = 0
end

function Loop.PetChanged() st.petTries = 0 end

-- A spell of the player went off.
function Loop.Cast(spellID)
	if issecret(spellID) or not spellID then return end
	local n = name(spellID)
	if not n then return end
	if n == name(S.pocket) then
		st.pocketDone = true
		st.waitUntil = GetTime() + 0.5 -- the loot comes a moment later; an opener now would lose it
	elseif n == name(S.mend) then
		st.mend = nil
	elseif n == name(S.hawk) then
		st.hawkTries = 0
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

local function daggerInHand()
	local id = read(GetInventoryItemID, "player", 16)
	if not id then return false end
	local ok, _, _, _, _, _, class, sub = pcall(C_Item.GetItemInfoInstant, id)
	return ok and class == 2 and sub == 15
end

-- The opener as a spell ID, nil when none is known.
function Loop.Opener()
	local want = db().opener
	if want ~= "auto" and S[want] and known(S[want]) and (want ~= "ambush" or daggerInHand()) then return S[want] end
	if known(S.ambush) and daggerInHand() then return S.ambush end
	if known(S.cheap) then return S.cheap end
	if known(S.garrote) then return S.garrote end
end

local function wantsPocket()
	if not db().pocket or not known(S.pocket) or st.pocketDone or st.pocketTries >= TRIES then return false end
	local kind, id = read(UnitCreatureType, "target")
	return kind == nil or id == nil or id == HUMANOID -- hidden by the game: just try
end

-- true: an aspect is on, or the game does not say
local aspectAt, aspectOn = 0, true
local function aspectActive()
	local now = GetTime()
	if now - aspectAt < 1 then return aspectOn end
	aspectAt, aspectOn = now, false
	for i = 1, 40 do
		local ok, aura = pcall(C_UnitAuras.GetAuraDataByIndex, "player", i, "HELPFUL")
		if not ok or issecret(aura) then aspectOn = true break end
		if not aura then break end
		local n = aura.name
		if issecret(n) then aspectOn = true break end
		for _, id in ipairs(ASPECTS) do
			if n == name(id) then aspectOn = true end
		end
		if aspectOn then break end
	end
	return aspectOn
end

local function rogue(target)
	if db().stealth and known(S.stealth) then
		if not cond("stealth") then return "stealth", S.stealth, "/cast [nostealth,nocombat] " .. name(S.stealth) end
		if not target then return "target", nil, TARGET end
		if GetTime() < st.waitUntil then return "pocket", S.pocket, "" end
		if wantsPocket() then return "pocket", S.pocket, "/cast " .. ON .. " " .. name(S.pocket) end
		local opener = Loop.Opener()
		if opener and not st.openerFailed and st.openerTries < TRIES then
			return "opener", opener, "/cast " .. ON .. " " .. name(opener)
		end
		return "opener", Loop.Builder()
	end
	if not target then return "target", nil, TARGET end
	return "fight", Loop.Builder()
end

local function hunter(target)
	local d, now = db(), GetTime()
	if d.pet and known(S.call) then
		if now - st.petAt > 60 then st.petTries = 0 end
		if cond("@pet,dead") and known(S.revive) and st.petTries < 4 then
			return "pet", S.revive, "/cast " .. name(S.revive)
		elseif cond("nopet") and st.petTries < 4 then
			-- a pet that died and vanished only answers to Revive Pet
			local id = (st.petTries >= 2 and known(S.revive)) and S.revive or S.call
			return "pet", id, "/cast " .. name(id)
		end
	end
	if st.mend and known(S.mend) and cond("@pet,exists,nodead") and st.mendTries < TRIES then
		return "mend", S.mend, "/cast " .. name(S.mend)
	end
	if now < st.lootUntil then return "loot", nil, "" end
	if d.hawk and known(S.hawk) then
		if now - st.hawkAt > 60 then st.hawkTries = 0 end
		if st.hawkTries < TRIES and not aspectActive() then
			return "pet", S.hawk, "/cast " .. name(S.hawk)
		end
	end
	return target and "fight" or "target", target and (known(S.arcane) and S.arcane or S.auto) or S.mark
end

local function decide()
	if InCombatLockdown() then return "fight" end
	if UnitIsDeadOrGhost("player") then return "idle", nil, "", L["You are dead"] end
	if IsMounted() then return "idle", nil, "", L["Mounted"] end
	if read(UnitOnTaxi, "player") then return "idle", nil, "", L["On a flight"] end
	if busy() then return "idle", nil, "", L["Casting"] end
	local target = cond("harm,nodead")
	if ns.class == "ROGUE" then
		if GetTime() < st.lootUntil then return "loot", nil, "" end
		return rogue(target)
	end
	return hunter(target)
end

-- step key, spell ID for the icon, macro text (nil: the fight macro; without a cast when there is
-- nothing to do now), reason. Reads only, so the panel can ask at any time.
function Loop.Decide()
	local step, id, text, why = decide()
	if text then
		-- the icon on the action bar shows the step
		local n = name(id or (ns.class == "ROGUE" and S.stealth or S.auto))
		text = "#showtooltip " .. (n or "") .. (text ~= "" and "\n" .. text or "")
	end
	return step, id, text, why
end

-- Counts a press of a step that may never work, so the loop cannot get stuck on it.
function Loop.Pressed(step, id)
	local now = GetTime()
	if now - (st.pressedAt or 0) < 0.2 then return end -- one press can be reported twice
	st.pressedAt = now
	if step == "pocket" and now >= st.waitUntil then
		if inRange(S.pocket) then st.pocketTries = st.pocketTries + 1 end
	elseif step == "opener" and id and id ~= Loop.Builder() then
		if inRange(id) then st.openerTries = st.openerTries + 1 end
	elseif step == "pet" then
		local tries, at = "petTries", "petAt"
		if id == S.hawk then tries, at = "hawkTries", "hawkAt" end
		if now - st[at] > 1.5 then st[tries], st[at] = st[tries] + 1, now end
	elseif step == "mend" and now - st.mendAt > 1.5 then
		st.mendTries, st.mendAt = st.mendTries + 1, now
	end
end

-- The steps shown on the panel: { key, icon of the toolkit's art, label }
function Loop.Steps()
	local d, t = db(), {}
	local function add(key, icon, label) t[#t + 1] = { key, icon, label } end
	if ns.class == "ROGUE" then
		local sneaky = d.stealth and known(S.stealth)
		if sneaky then add("stealth", "eye_off", L["Stealth"]) end
		add("target", "target", L["Target"])
		if sneaky and d.pocket and known(S.pocket) then add("pocket", "coin", L["Pocket"]) end
		if sneaky then add("opener", "star", L["Opener"]) end
		add("fight", "sword", L["Fight"])
	else
		if (d.pet and known(S.call)) or (d.hawk and known(S.hawk)) then add("pet", "users", L["Prepare"]) end
		add("target", "target", L["Pull"])
		add("fight", "sword", L["Fight"])
		if d.mend and known(S.mend) then add("mend", "droplet", L["Mend"]) end
	end
	if (d.lootPause or 0) > 0 then add("loot", "bag", L["Loot"]) end
	return t
end
