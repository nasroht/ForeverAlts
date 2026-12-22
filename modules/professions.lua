-- ============================================================================
-- ForeverAlts: Profession Milestones, Abbreviations & Trainer Locations
-- File: modules/professions.lua
-- Extracted from data.lua (Phase 3 Seam 3a).
-- ============================================================================

local addonName, addonTable = ...
local ForeverAlts = addonTable or _G["ForeverAlts"] or _G["CLIAlts"] or {}
_G["ForeverAlts"] = ForeverAlts
_G["CLIAlts"] = ForeverAlts

-- WoW Forever: Profession Milestone Thresholds (Component 3)
-- ----------------------------------------------------------------------------
ForeverAlts.PROFESSION_MILESTONES = {
    { phase = "P1", milestone = 75,  rankTitle = "Apprentice", nextRank = "Journeyman", reqLevel = 5,  nextReqLevel = 10, minSkillToTrainNext = 50 },
    { phase = "P2", milestone = 150, rankTitle = "Journeyman", nextRank = "Expert",     reqLevel = 10, nextReqLevel = 20, minSkillToTrainNext = 125 },
    { phase = "P3", milestone = 225, rankTitle = "Expert",     nextRank = "Artisan",    reqLevel = 20, nextReqLevel = 35, minSkillToTrainNext = 200 },
    { phase = "P4", milestone = 300, rankTitle = "Artisan",    nextRank = "Master",     reqLevel = 35, nextReqLevel = 50, minSkillToTrainNext = 275 },
}

local PROF_ABBREVIATIONS = {
    ["Leatherworking"] = "LW",
    ["Tailoring"]      = "Tailor",
    ["Alchemy"]        = "Alch",
    ["Blacksmithing"]  = "BS",
    ["Enchanting"]     = "Ench",
    ["Engineering"]    = "Engi",
    ["Mining"]         = "Mining",
    ["Herbalism"]      = "Herb",
    ["Skinning"]       = "Skin",
    ["Cooking"]        = "Cook",
    ["First Aid"]      = "FirstAid",
    ["Fishing"]        = "Fish",
}

function ForeverAlts:GetProfessionAbbr(profName)
    if not profName or profName == "" then return "Prof" end
    if PROF_ABBREVIATIONS[profName] then return PROF_ABBREVIATIONS[profName] end
    local lowerName = profName:lower()
    for name, abbr in pairs(PROF_ABBREVIATIONS) do
        if name:lower() == lowerName then
            return abbr
        end
    end
    return profName:sub(1, 6)
end

-- Canonical 6 crafting professions that count toward WoW Forever Legacy Points.
-- Gathering professions (Skinning, Mining, Herbalism) and secondary skills award 0 LP.
local LP_CRAFTING_PROFS = {
    ["alchemy"] = "Alchemy",
    ["blacksmithing"] = "Blacksmithing",
    ["enchanting"] = "Enchanting",
    ["engineering"] = "Engineering",
    ["leatherworking"] = "Leatherworking",
    ["tailoring"] = "Tailoring",
}

function ForeverAlts.GetCanonicalCraftingProf(profName)
    if type(profName) ~= "string" then return nil end
    local clean = profName:lower():match("^%s*(.-)%s*$")
    return clean and LP_CRAFTING_PROFS[clean] or nil
end

local PROFESSION_TRAINER_LOCATIONS = {
    ["Alchemy"] = {
        Journeyman = { ALLIANCE = "Stormwind, Ironforge, Darnassus", HORDE = "Orgrimmar, Undercity, Thunder Bluff" },
        Expert     = { ALLIANCE = "Darnassus (Ainethil, 54.9, 24.0) or Dalaran (Alterac Mtns, 18.6, 62.4)", HORDE = "Undercity (Doctor Herbert Halsey, 47.8, 73.3)" },
        Artisan    = { ALLIANCE = "Feathermoon Stronghold, Feralas (Kylanna Windwhisper, 32.6, 43.8) or Felwood (Shurome, 51.4, 82.0)", HORDE = "Stonard, Swamp of Sorrows (Rogvar, 48.5, 55.8) or Felwood (Shurome, 51.4, 82.0)" },
    },
    ["Blacksmithing"] = {
        Journeyman = { ALLIANCE = "Stormwind, Ironforge, Darnassus", HORDE = "Orgrimmar, Undercity, Thunder Bluff" },
        Expert     = { ALLIANCE = "Ironforge (Bengus Deepforge, 51.5, 42.4)", HORDE = "Orgrimmar (Saru Steelfury, 82.3, 23.3)" },
        Artisan    = { ALLIANCE = "Booty Bay, Stranglethorn Vale (Brikk Keencraft, 29.0, 75.5)", HORDE = "Booty Bay, Stranglethorn Vale (Brikk Keencraft, 29.0, 75.5)" },
    },
    ["Enchanting"] = {
        Journeyman = { ALLIANCE = "Stormwind, Ironforge, Darnassus", HORDE = "Orgrimmar, Undercity, Thunder Bluff" },
        Expert     = { ALLIANCE = "Elwynn Forest — Tower of Azora (Kitta Firewind, 64.9, 70.7)", HORDE = "Stonetalon Mtns — Sun Rock Retreat (Hgarth, 49.2, 57.1)" },
        Artisan    = { ALLIANCE = "Uldaman Dungeon, Badlands (Annora — backdoor entrance)", HORDE = "Uldaman Dungeon, Badlands (Annora — backdoor entrance)" },
    },
    ["Engineering"] = {
        Journeyman = { ALLIANCE = "Stormwind, Ironforge, Darnassus", HORDE = "Orgrimmar, Undercity" },
        Expert     = { ALLIANCE = "Ironforge (Trixie Quikswitch, 67.5, 42.9), Stormwind (Lilliam Sparkspindle, 62.2, 30.5) or Darkshire (77.4, 48.8)", HORDE = "Orgrimmar (Nogg, 75.6, 25.0)" },
        Artisan    = { ALLIANCE = "Gadgetzan, Tanaris (Buzzek Bracketswing, 52.2, 27.6) or Ironforge (Springspindle, 68.5, 43.5)", HORDE = "Gadgetzan, Tanaris (Buzzek Bracketswing, 52.2, 27.6)" },
    },
    ["Herbalism"] = {
        Journeyman = { ALLIANCE = "Stormwind, Ironforge, Darnassus", HORDE = "Orgrimmar, Undercity, Thunder Bluff" },
        Expert     = { ALLIANCE = "Darnassus (Firodren Mooncaller, 47, 68), capitals or Booty Bay", HORDE = "Orgrimmar, Undercity, Thunder Bluff, Tarren Mill or Booty Bay" },
        Artisan    = { ALLIANCE = "Major capitals (Stormwind, Ironforge, Darnassus) or Booty Bay", HORDE = "Major capitals (Orgrimmar, Undercity, Thunder Bluff) or Booty Bay" },
    },
    ["Leatherworking"] = {
        Journeyman = { ALLIANCE = "Stormwind, Ironforge, Darnassus", HORDE = "Orgrimmar, Undercity, Thunder Bluff" },
        Expert     = { ALLIANCE = "Darnassus (Telonis, 64.4, 21.4)", HORDE = "Thunder Bluff (Una, 41.4, 42.6)" },
        Artisan    = { ALLIANCE = "Aerie Peak, The Hinterlands (Drakk Stonehand, 13.4, 43.4)", HORDE = "Camp Mojache, Feralas (Hahrana Ironhide, 74.4, 43.0)" },
    },
    ["Mining"] = {
        Journeyman = { ALLIANCE = "Stormwind, Ironforge", HORDE = "Orgrimmar, Undercity, Thunder Bluff" },
        Expert     = { ALLIANCE = "Ironforge (Geofram Bouldertoe, 50, 26) or Stormwind", HORDE = "Orgrimmar, Undercity or Thunder Bluff" },
        Artisan    = { ALLIANCE = "Major capitals (Stormwind, Ironforge) or Booty Bay", HORDE = "Major capitals (Orgrimmar, Undercity, Thunder Bluff) or Booty Bay" },
    },
    ["Skinning"] = {
        Journeyman = { ALLIANCE = "Stormwind, Ironforge, Darnassus", HORDE = "Orgrimmar, Undercity, Thunder Bluff" },
        Expert     = { ALLIANCE = "Darnassus (Eladriel, 63, 22), Redridge (Wilma Ranthal, 83, 71) or capitals", HORDE = "Orgrimmar, Undercity or Thunder Bluff" },
        Artisan    = { ALLIANCE = "Major capitals (Stormwind, Ironforge, Darnassus) or Booty Bay", HORDE = "Major capitals, Camp Mojache (Feralas) or Booty Bay" },
    },
    ["Tailoring"] = {
        Journeyman = { ALLIANCE = "Stormwind, Ironforge, Darnassus", HORDE = "Orgrimmar, Undercity, Thunder Bluff" },
        Expert     = { ALLIANCE = "Stormwind (Georgio Bolero, 53.2, 81.5)", HORDE = "Undercity (Josef Gregorian, 70.4, 30.5) or Orgrimmar (Magar)" },
        Artisan    = { ALLIANCE = "Theramore Isle, Dustwallow Marsh (Timothy Worthington, 66.2, 51.6)", HORDE = "Tarren Mill, Hillsbrad Foothills (Daryl Stack, 63.5, 20.8)" },
    },
    ["Cooking"] = {
        Journeyman = { ALLIANCE = "Stormwind, Ironforge, Darnassus", HORDE = "Orgrimmar, Undercity, Thunder Bluff" },
        Expert     = { ALLIANCE = "Ashenvale — Silverwind Refuge (Shandrina, 49.5, 67.1 — Expert Cookbook)", HORDE = "Desolace — Shadowprey Village (Wulan, 26.2, 69.7 — Expert Cookbook)" },
        Artisan    = { ALLIANCE = "Gadgetzan, Tanaris (Dirge Quikcleave — 'Clamlette Surprise' quest)", HORDE = "Gadgetzan, Tanaris (Dirge Quikcleave — 'Clamlette Surprise' quest)" },
    },
    ["First Aid"] = {
        Journeyman = { ALLIANCE = "Stormwind, Ironforge, Darnassus", HORDE = "Orgrimmar, Undercity, Thunder Bluff" },
        Expert     = { ALLIANCE = "Arathi Highlands — Stromgarde (Deneb Walker, 27.0, 58.8 — book)", HORDE = "Dustwallow Marsh — Brackenwall (Balai Lok'Wein, 36.5, 30.4 — book)" },
        Artisan    = { ALLIANCE = "Theramore Isle, Dustwallow Marsh (Dr. Gustaf VanHowzen — 'Triage' quest)", HORDE = "Hammerfall, Arathi Highlands (Dr. Gregory Victor — 'Triage' quest)" },
    },
    ["Fishing"] = {
        Journeyman = { ALLIANCE = "Stormwind (Arnold Leland, 55.0, 69.4), Ironforge (48.4, 6.4), Darnassus (47.6, 56.8)", HORDE = "Orgrimmar (Lumak, 69.8, 29.6), Undercity (81.6, 30.8), Thunder Bluff" },
        Expert     = { ALLIANCE = "Booty Bay, STV (Old Man Heming, 27.4, 77.0 — book)", HORDE = "Booty Bay, STV (Old Man Heming, 27.4, 77.0 — book)" },
        Artisan    = { ALLIANCE = "Dustwallow Marsh (Nat Pagle, 58.5, 60.1 — 'Nat Pagle, Angler Extreme' quest)", HORDE = "Dustwallow Marsh (Nat Pagle, 58.5, 60.1 — 'Nat Pagle, Angler Extreme' quest)" },
    },
}

function ForeverAlts:GetProfessionTrainerLocations(profName, nextRankTitle, faction)
    if not profName or not nextRankTitle then return nil end
    local canonical = nil
    local pLower = tostring(profName):lower()
    for name in pairs(PROFESSION_TRAINER_LOCATIONS) do
        if name:lower() == pLower or self:ProfessionsMatch(name, profName) then
            canonical = name
            break
        end
    end
    local entry = canonical and PROFESSION_TRAINER_LOCATIONS[canonical]
    local rankEntry = entry and entry[nextRankTitle]
    if not rankEntry then return nil end

    local fac = tostring(faction or ""):upper()
    if fac == "ALLIANCE" then
        return rankEntry.ALLIANCE
    elseif fac == "HORDE" then
        return rankEntry.HORDE
    end
    return nil
end

function ForeverAlts:GetProfessionMilestoneInfo(char, prof)
    if not prof then return nil end
    local rank = tonumber(prof.rank) or 0
    local maxRank = tonumber(prof.maxRank) or 75
    local charLevel = (char and tonumber(char.level)) or 1
    local profName = prof.name or "Profession"
    local abbr = self:GetProfessionAbbr(profName)

    local targetMilestone, targetPhase

    if rank < 75 then
        targetMilestone = 75
        targetPhase = "P1"
    elseif rank < 150 then
        targetMilestone = 150
        targetPhase = "P2"
    elseif rank < 225 then
        targetMilestone = 225
        targetPhase = "P3"
    else
        targetMilestone = 300
        targetPhase = "P4"
    end

    local isDone = (rank >= 300)
    local isCappedAtCurrentRank = (rank >= maxRank and rank < 300)
    local canTrainNext = false
    local levelBottleneck = false
    local nextReqLevel = 10
    local nextRankTitle = "Journeyman"

    if maxRank <= 75 then
        nextRankTitle = "Journeyman"
        nextReqLevel = 10
        if rank >= 50 then
            if charLevel >= 10 then
                canTrainNext = true
            else
                levelBottleneck = true
            end
        end
    elseif maxRank <= 150 then
        nextRankTitle = "Expert"
        nextReqLevel = 20
        if rank >= 125 then
            if charLevel >= 20 then
                canTrainNext = true
            else
                levelBottleneck = true
            end
        end
    elseif maxRank <= 225 then
        nextRankTitle = "Artisan"
        nextReqLevel = 35
        if rank >= 200 then
            if charLevel >= 35 then
                canTrainNext = true
            else
                levelBottleneck = true
            end
        end
    end

    local tier = char and char.tier
    local targetLvl = (char and tonumber(char.target_level)) or ((tier == "CORE" and 35) or (tier == "RESERVE" and 25) or 60)
    local isTargetReached = (charLevel >= targetLvl)
    local isMilestoneHit = (rank >= targetMilestone)
    local needed = math.max(0, targetMilestone - rank)
    local pointsToCap = math.max(0, maxRank - rank)
    local nearCap = (not isDone and not isCappedAtCurrentRank and maxRank < 300 and pointsToCap > 0 and pointsToCap <= 10)

    local nextLPMilestone = nil
    local nearLP = false
    local pointsToLP = nil
    if ForeverAlts.GetCanonicalCraftingProf(profName) then
        if rank < 150 then
            nextLPMilestone = 150
        elseif rank < 225 then
            nextLPMilestone = 225
        elseif rank < 300 then
            nextLPMilestone = 300
        end
        if nextLPMilestone then
            pointsToLP = nextLPMilestone - rank
            if pointsToLP > 0 and pointsToLP <= 10 then
                nearLP = true
            end
        end
    end

    return {
        name = profName,
        abbr = abbr,
        rank = rank,
        maxRank = maxRank,
        targetMilestone = targetMilestone,
        targetPhase = targetPhase,
        needed = needed,
        pointsToCap = pointsToCap,
        nearCap = nearCap,
        nextLPMilestone = nextLPMilestone,
        pointsToLP = pointsToLP,
        nearLP = nearLP,
        isDone = isDone,
        isMilestoneHit = isMilestoneHit,
        isCappedAtCurrentRank = isCappedAtCurrentRank,
        canTrainNext = canTrainNext,
        levelBottleneck = levelBottleneck,
        nextRankTitle = nextRankTitle,
        nextReqLevel = nextReqLevel,
        isTargetReached = isTargetReached,
    }
end

function ForeverAlts:FormatProfessionMilestone(char, prof, compact)
    local m = self:GetProfessionMilestoneInfo(char, prof)
    local t = self.GetTheme and self:GetTheme()
    local mutedHex = (t and t.mutedHex) or "a9a08c"
    local accentHex = (t and t.accentHex) or "57d6e8"
    local readyHex = (t and t.readyHex) or "55e39a"
    local pendingHex = (t and t.pendingHex) or "ffb547"

    if not m then return string.format("|cff%s---|r", mutedHex) end

    local nameStr = compact and m.abbr or m.name

    if m.isDone then
        return string.format("|cff%s%s: %d/%d [DONE]|r", accentHex, nameStr, m.rank, m.maxRank)
    end

    if m.canTrainNext and m.isCappedAtCurrentRank then
        return string.format("|cff%s%s: %d/%d [TRAIN %s]|r", readyHex, nameStr, m.rank, m.maxRank, m.nextRankTitle:upper())
    end

    if m.levelBottleneck and m.isCappedAtCurrentRank then
        return string.format("|cff%s%s: %d/%d [Req Lvl %d]|r", pendingHex, nameStr, m.rank, m.maxRank, m.nextReqLevel)
    end

    if m.isMilestoneHit and m.rank == m.maxRank then
        return string.format("|cff%s%s: %d/%d [DONE]|r", accentHex, nameStr, m.rank, m.maxRank)
    end

    return string.format("%s: %d/%d [%s Target]", nameStr, m.rank, m.targetMilestone, m.targetPhase)
end

function ForeverAlts:GetCharacterProfessionAlerts(char)
    local alerts = {}
    if not char or not char.professions or not char.professions.primary then
        return alerts
    end
    for _, prof in ipairs(char.professions.primary) do
        local m = self:GetProfessionMilestoneInfo(char, prof)
        if m then
            if m.canTrainNext and m.isCappedAtCurrentRank then
                table.insert(alerts, {
                    type = "TRAIN",
                    prof = prof.name,
                    abbr = m.abbr,
                    rank = m.rank,
                    maxRank = m.maxRank,
                    nextRankTitle = m.nextRankTitle,
                    nextReqLevel = m.nextReqLevel,
                    tag = string.format("[TRAIN %s]", m.nextRankTitle:upper()),
                    text = string.format("%s at cap (%d/%d): eligible to train %s (Req Lvl %d met)!",
                        prof.name, m.rank, m.maxRank, m.nextRankTitle, m.nextReqLevel),
                })
            elseif m.levelBottleneck and m.isCappedAtCurrentRank then
                table.insert(alerts, {
                    type = "BOTTLENECK",
                    prof = prof.name,
                    abbr = m.abbr,
                    rank = m.rank,
                    maxRank = m.maxRank,
                    nextRankTitle = m.nextRankTitle,
                    nextReqLevel = m.nextReqLevel,
                    tag = string.format("[Req Lvl %d]", m.nextReqLevel),
                    text = string.format("%s at cap (%d/%d): level bottleneck (reach Level %d to train %s)",
                        prof.name, m.rank, m.maxRank, m.nextReqLevel, m.nextRankTitle),
                })
            end
        end
    end
    return alerts
end

function ForeverAlts:GetCharacterProfessionWarnings(char)
    local warnings = {}
    if not char or not char.professions or not char.professions.primary then
        return warnings
    end
    for _, prof in ipairs(char.professions.primary) do
        local m = self:GetProfessionMilestoneInfo(char, prof)
        if m then
            if m.isCappedAtCurrentRank and m.canTrainNext then
                table.insert(warnings, {
                    kind = "capped",
                    priority = 1,
                    tag = string.format("%s %d/%d TRAIN!", m.abbr, m.rank, m.maxRank),
                    info = m,
                })
            elseif m.nearLP then
                table.insert(warnings, {
                    kind = "lp",
                    priority = 2,
                    tag = string.format("%s %d->%d LP", m.abbr, m.rank, m.nextLPMilestone),
                    info = m,
                })
            elseif m.nearCap then
                table.insert(warnings, {
                    kind = "soon",
                    priority = 3,
                    tag = string.format("%s %d/%d CAP", m.abbr, m.rank, m.maxRank),
                    info = m,
                })
            end
        end
    end
    table.sort(warnings, function(a, b) return a.priority < b.priority end)
    return warnings
end

function ForeverAlts:PrintProfessionMilestones()
    self:Print("--- WoW Forever: Profession Milestones & Training Report ---")
    local chars = self:GetCharactersList("cohort", true)
    local totalAlerts = 0

    for _, c in ipairs(chars) do
        if c.tier ~= "BANK" and c.professions and c.professions.primary and #c.professions.primary > 0 then
            local coloredName = self:ColorizePlayerName(c.name, c.classFile)
            local tierStr = c.tier and (" [" .. c.tier .. "]") or ""
            local profLines = {}
            for _, p in ipairs(c.professions.primary) do
                local m = self:GetProfessionMilestoneInfo(c, p)
                if m then
                    local line = self:FormatProfessionMilestone(c, p, false)
                    if m.canTrainNext and m.isCappedAtCurrentRank then
                        totalAlerts = totalAlerts + 1
                    end
                    table.insert(profLines, line)
                end
            end
            if #profLines > 0 then
                if DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.AddMessage then
                    DEFAULT_CHAT_FRAME:AddMessage(string.format("  * %s (Lvl %d%s): %s",
                        coloredName, c.level or 1, tierStr, table.concat(profLines, " | ")))
                end
            end
        end
    end

    if totalAlerts > 0 then
        self:Print(string.format("|cff00ff66Notice:|r %d character(s) at skill cap eligible to train next profession rank now!", totalAlerts))
    else
        self:Print("All characters are currently within their skill limits (no wasted skillups).")
    end
end
