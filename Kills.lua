-- Mindless Grind: kills, streaks and the next small goal
-- Copyright (c) 2026 Bencepo. All rights reserved.
--
-- Three witnesses report a kill: the loop (your target died), the game's PARTY_KILL event (also enemies
-- you did not target) and the experience message. Each sees some kills the others miss, so within a
-- moment the highest count of any witness is the number of kills. The combat log is closed to addons.

local _, ns = ...
local pcall, type = pcall, type
local GetTime, InCombatLockdown = GetTime, InCombatLockdown
local L = ns.L
local issecret = issecretvalue or function() return false end

local Kills = { streak = 0, left = 0, by = { target = 0, party = 0, xp = 0 }, counted = 0 }
ns.Kills = Kills

local MOMENT = 1 -- seconds in which the witnesses report the same deaths
local SOUNDS = "Interface\\AddOns\\MindlessGrind\\Sounds\\k%02d.ogg"
local QUIPS = {
	[10] = L["Ten. Your brain may leave now."],
	[25] = L["Twenty-five. Nobody is steering."],
	[50] = L["Fifty. The key is doing its best."],
	[100] = L["One hundred. Blink twice if you are fine."],
}
local STEPS = { [100] = true, [50] = true, [25] = true, [10] = true, [5] = true, [3] = true, [1] = true } -- kills to go that are worth a word

local moment, momentAt = {}, -10
local momentKills = 0
local xpPer, xpWas, lastStep -- experience per kill (average), experience before, the last number announced

local function store() return ns.db.kills end

-- Kills left to the next level; nil at the highest level, without experience or before the first kill.
local function toLevel()
	if not xpPer or xpPer <= 0 or IsXPUserDisabled and IsXPUserDisabled() then return nil end
	if GetMaxPlayerLevel and UnitLevel("player") >= GetMaxPlayerLevel() then return nil end
	local now, all = UnitXP("player"), UnitXPMax("player")
	if issecret(now) or issecret(all) or not all or all <= 0 then return nil end
	return math.ceil((all - now) / xpPer)
end

local function goal()
	local s, best = Kills.streak, Kills.bestBefore or 0
	if best >= 5 then
		if s == best + 1 then return L["New best: x%d"]:format(s) end
		if s == best - 2 then return L["3 to beat your best"] end
	end
	local n = toLevel()
	if n and STEPS[n] and n ~= lastStep then
		lastStep = n
		return n == 1 and L["1 kill to level"] or L["%d kills to level"]:format(n)
	end
end

local function count()
	local db, all = ns.db, store()
	Kills.counted = Kills.counted + 1
	all.total = all.total + 1
	if Kills.streak == 0 then Kills.bestBefore = all.best end
	Kills.streak, Kills.left = Kills.streak + 1, db.streakTime
	if Kills.streak > all.best then all.best = Kills.streak end
	if db.killSound == "scale" then
		ns.UI:PlaySound("file:" .. SOUNDS:format(math.min(Kills.streak, 13)))
	else
		ns.UI:PlaySound(db.killSound)
	end
	local Symbol = ns.Symbol
	if db.streaks then Symbol.Streak(Kills.streak, db.streakTime) end
	if db.eyes and QUIPS[Kills.streak] then
		Symbol.Spin()
		Symbol.Note(QUIPS[Kills.streak])
	elseif db.goals then
		-- a moment later: the experience of this kill is in by then
		C_Timer.After(0.3, function()
			local text = goal()
			if text then Symbol.Note(text) end
		end)
	end
end

function Kills.Report(who)
	local now = GetTime()
	if now - momentAt > MOMENT then moment, momentKills = {}, 0 end
	momentAt = now
	Kills.by[who] = Kills.by[who] + 1
	moment[who] = (moment[who] or 0) + 1
	if moment[who] > momentKills then
		momentKills = moment[who]
		count()
	end
end

-- Called often. The clock of the streak stands still in combat: a long fight does not break it.
local tickAt
function Kills.Tick()
	local now = GetTime()
	local passed = now - (tickAt or now)
	tickAt = now
	if Kills.streak == 0 then return end
	local fighting = InCombatLockdown()
	if not fighting then Kills.left = Kills.left - passed end
	if Kills.left <= 0 then
		Kills.streak = 0
		ns.Symbol.Streak(0)
	else
		ns.Symbol.Clock(Kills.left, ns.db.streakTime, fighting)
	end
end

-- Yours or your pet's. When the game hides who it was: yes, unless others in a group could have done it.
local function mine(guid)
	if guid == nil or issecret(guid) then return not IsInGroup() end
	return guid == UnitGUID("player") or guid == UnitGUID("pet")
end

-- "You gain 120 experience." without a dead enemy: a place found, not a kill.
local function fromKill(text)
	if issecret(text) or type(text) ~= "string" then return true end
	local plain = COMBATLOG_XPGAIN_FIRSTPERSON_UNNAMED
	local start = type(plain) == "string" and plain:match("^(.-)%%") or ""
	return start == "" or text:sub(1, #start) ~= start
end

function Kills.Start()
	xpWas = UnitXP("player")
	local f = CreateFrame("Frame")
	for _, e in ipairs({ "PARTY_KILL", "CHAT_MSG_COMBAT_XP_GAIN", "PLAYER_XP_UPDATE" }) do pcall(f.RegisterEvent, f, e) end
	f:SetScript("OnEvent", function(_, event, arg1)
		if event == "PARTY_KILL" then
			if mine(arg1) then Kills.Report("party") end
		elseif event == "CHAT_MSG_COMBAT_XP_GAIN" then
			if fromKill(arg1) then Kills.Report("xp") end
		else
			local now = UnitXP("player")
			if issecret(now) then return end
			local gain = now - (xpWas or now)
			xpWas = now
			if gain < 0 then lastStep = nil return end -- a new level
			if gain > 0 and GetTime() - momentAt < MOMENT then
				gain = gain / math.max(momentKills, 1)
				xpPer = xpPer and xpPer * 0.7 + gain * 0.3 or gain
			end
		end
	end)
end
