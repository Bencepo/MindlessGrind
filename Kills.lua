-- Mindless Grind: kills, streaks, the next small goal, ranks and the receipt
-- Copyright (c) 2026 Bencepo. All rights reserved.
--
-- Three witnesses report a kill: the loop (your target died), the game's PARTY_KILL event (also enemies
-- you did not target) and the experience message. Each sees some kills the others miss, so within a
-- moment the highest count of any witness is the number of kills. The combat log is closed to addons.

local _, ns = ...
local ipairs, pcall, type = ipairs, pcall, type
local GetTime, InCombatLockdown = GetTime, InCombatLockdown
local L = ns.L
local issecret = ns.issecret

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
local unpaid = 0 -- kills of this moment whose experience is not matched yet
local gained, gainedAt = 0, -10 -- experience that came in just now
local xpPer, xpWas, lastStep -- experience per kill (average), experience before, the last number announced

local function store() return ns.db.kills end

-- { kills in total, title }
Kills.RANKS = { { 0, L["Button Curious"] }, { 100, L["Thumb Warmer"] }, { 500, L["Key Masher"] }, { 1000, L["Spacebar Menace"] },
	{ 2500, L["Professional Repeater"] }, { 5000, L["Glazed Over"] }, { 10000, L["Hollow-Eyed"] }, { 25000, L["Fully Mindless"] },
	{ 50000, L["One With the Key"] } }

-- The place in the list above for a number of kills.
function Kills.Rank(total)
	local r = 1
	for i, v in ipairs(Kills.RANKS) do
		if total >= v[1] then r = i end
	end
	return r
end

-- The session: from the first kill until five minutes without one. Kept in the saved table, so a reload
-- does not end it. { kills, best streak, from, to (clock times), zone }
local PAUSE, WORTH = 300, 10 -- seconds; kills that are worth a receipt
local LINK = "addon:MindlessGrind:receipt"

local function session()
	local all, t = store(), time()
	local s = all.session
	if not s then
		s = { kills = 0, best = 0, from = t, zone = GetZoneText() or "" }
		all.session = s
	end
	s.kills, s.to = s.kills + 1, t
	if Kills.streak > s.best then s.best = Kills.streak end
end

local function closeSession()
	local all = store()
	local s = all.session
	if not s or time() - s.to < PAUSE then return end
	all.session = nil
	if s.kills < WORTH then return end
	all.last = s
	if ns.db.receipt then
		print(ns.PREFIX .. L["%d kills, best streak %d."]:format(s.kills, s.best) .. " |cfff5785c|H" .. LINK .. "|h[" .. L["Receipt"] .. "]|h|r")
	end
end

local card
local function makeCard()
	local UI, T = ns.UI, ns.T
	card = CreateFrame("Frame", "MindlessGrindReceipt", UIParent)
	card.T, card.art = T, UI:Art("MindlessGrind")
	card:SetSize(250, 232)
	card:SetPoint("CENTER", 0, 80)
	card:SetFrameStrata("DIALOG")
	card:SetClampedToScreen(true)
	card:SetMovable(true)
	card:EnableMouse(true)
	card:RegisterForDrag("LeftButton")
	card:SetScript("OnDragStart", card.StartMoving)
	card:SetScript("OnDragStop", card.StopMovingOrSizing)
	UI:Skin(card, T, { alpha = 0.96, top = true })
	tinsert(UISpecialFrames, "MindlessGrindReceipt") -- Escape closes it
	local function text(y, font, color)
		local fs = card:CreateFontString(nil, "OVERLAY", font)
		fs:SetPoint("TOP", 0, y)
		fs:SetWidth(222)
		fs:SetTextColor(color[1], color[2], color[3])
		return fs
	end
	local logo = card:CreateTexture(nil, "ARTWORK")
	logo:SetTexture("Interface\\AddOns\\MindlessGrind\\Icons\\logo")
	logo:SetSize(20, 20)
	local title = card:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	UI:TitleFont(title, "MindlessGrind", 14, "GameFontNormal")
	title:SetPoint("TOP", 13, -14)
	title:SetText("Mindless Grind")
	title:SetTextColor(T.accent[1], T.accent[2], T.accent[3])
	logo:SetPoint("RIGHT", title, "LEFT", -6, 0)
	card.where = text(-38, "GameFontHighlightSmall", T.muted)
	for _, y in ipairs({ -62, -174 }) do
		for x = 16, 226, 8 do -- a dashed line
			local d = card:CreateTexture(nil, "ARTWORK")
			d:SetColorTexture(T.muted[1], T.muted[2], T.muted[3], 0.5)
			d:SetSize(4, 1)
			d:SetPoint("TOPLEFT", x, y)
		end
	end
	card.rows = {}
	for i, label in ipairs({ L["Kills"], L["Longest streak"], L["Your record"], L["Thoughts"] }) do
		local l = card:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
		l:SetPoint("TOPLEFT", 16, -50 - i * 24)
		l:SetTextColor(T.muted[1], T.muted[2], T.muted[3])
		l:SetText(label)
		local v = card:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
		v:SetPoint("TOPRIGHT", -16, -50 - i * 24)
		card.rows[i] = v
	end
	text(-190, "GameFontHighlightSmall", T.muted):SetText(L["Thank you for not thinking."])
	local close = UI:RoundButton(card, "close", 18, L["Close"], nil, function() card:Hide() end)
	close:ClearAllPoints()
	close:SetPoint("TOPRIGHT", -6, -6)
	card:Hide()
end

-- Only on a click or the command, never by itself.
function Kills.Receipt()
	local all = store()
	local s = all.session or all.last
	if not s then print(ns.PREFIX .. L["Nothing to bill yet."]) return end
	if not card then makeCard() end
	local m = math.max(math.floor((s.to - s.from) / 60 + 0.5), 1)
	card.where:SetText(("%s, %s"):format(s.zone, m >= 60 and L["%d h %d min"]:format(math.floor(m / 60), m % 60) or L["%d min"]:format(m)))
	for i, v in ipairs({ s.kills, "x" .. s.best, "x" .. all.best, 0 }) do card.rows[i]:SetText(v) end
	card:Show()
end

-- Kills left to the next level; nil at the highest level, without experience or before the first kill.
local function toLevel()
	if not xpPer or xpPer <= 0 or IsXPUserDisabled and IsXPUserDisabled() then return nil end
	if GetMaxPlayerLevel and UnitLevel("player") >= GetMaxPlayerLevel() then return nil end
	local now, all = UnitXP("player"), UnitXPMax("player")
	if issecret(now) or issecret(all) or not all or all <= 0 then return nil end
	return math.ceil((all - now) / xpPer - 0.01) -- the average can be a hair below a whole number
end

-- The experience can come in before or after the word of the kill, so it is matched a moment later.
local function learnXP()
	if gained <= 0 or GetTime() - gainedAt > MOMENT then return end
	local one = gained / math.max(unpaid, 1)
	gained, unpaid = 0, 0
	xpPer = xpPer and xpPer * 0.7 + one * 0.3 or one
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

-- The player's pick for the n-th kill in a row.
function Kills.Sound(n)
	local pick = ns.db.killSound
	ns.UI:PlaySound(pick == "scale" and "file:" .. SOUNDS:format(math.min(n, 13)) or pick)
end

local function count()
	local db, all = ns.db, store()
	Kills.counted, unpaid = Kills.counted + 1, unpaid + 1
	all.total = all.total + 1
	if Kills.streak == 0 then Kills.bestBefore = all.best end
	Kills.streak, Kills.left = Kills.streak + 1, db.streakTime
	if Kills.streak > all.best then all.best = Kills.streak end
	session()
	local rank = Kills.Rank(all.total)
	local risen = rank > Kills.Rank(all.total - 1) and L["New rank: %s"]:format(Kills.RANKS[rank][2])
	if risen then print(ns.PREFIX .. risen) end
	Kills.Sound(Kills.streak)
	local Symbol = ns.Symbol
	local quip = db.eyes and QUIPS[Kills.streak]
	if quip then Symbol.Spin() end
	if db.streaks then Symbol.Streak(Kills.streak, db.streakTime) end
	local said = risen or quip
	if said then Symbol.Note(said) end
	C_Timer.After(0.3, function()
		learnXP()
		local text = db.goals and not said and goal()
		if text then Symbol.Note(text) end
	end)
end

-- Shows how ten in a row look and sound; counts nothing.
function Kills.Test()
	local db, Symbol = ns.db, ns.Symbol
	Symbol.Streak(10, db.streakTime)
	Symbol.Spin()
	Symbol.Note(QUIPS[10])
	Kills.Sound(10)
	C_Timer.After(6, function() Symbol.Streak(db.streaks and Kills.streak or 0, db.streakTime, Kills.left) end)
end

function Kills.Report(who)
	local now = GetTime()
	if now - momentAt > MOMENT then moment, momentKills, unpaid = {}, 0, 0 end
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
	local fighting = InCombatLockdown()
	if not fighting then closeSession() end
	if Kills.streak == 0 then return end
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
	hooksecurefunc("SetItemRef", function(link)
		if type(link) == "string" and link == LINK then Kills.Receipt() end
	end)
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
			if GetTime() - gainedAt > MOMENT then gained = 0 end
			gained, gainedAt = gained + gain, GetTime()
		end
	end)
end
