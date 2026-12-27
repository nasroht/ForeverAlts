-- ============================================================================
-- ForeverAlts: Route Map Prototype - Pure Read-Only Routing Explanation Engine
-- File: modules/route_explain.lua
-- Pure logic only (no frames, no events, no SavedVariables writes).
-- ============================================================================

local addonName, addonTable = ...
local ForeverAlts = addonTable or _G["ForeverAlts"] or _G["CLIAlts"] or {}
_G["ForeverAlts"] = ForeverAlts
_G["CLIAlts"] = ForeverAlts

local POTIONS_DB_KEYS = {
    "enabled",
    "targets",
    "log",
    "charCatDisabled",
    "kitPreset",
    "restockPct",
    "restockMinDeficit",
}

local function WithReadOnlyPotionsDB(fn)
    local db = ForeverAltsDB
    local hadPotions = (db ~= nil and db.potions ~= nil)
    local snap = nil
    if hadPotions and type(db.potions) == "table" then
        snap = {}
        for _, k in ipairs(POTIONS_DB_KEYS) do
            snap[k] = db.potions[k]
        end
    end

    local ok, res = pcall(fn)

    if db ~= nil then
        if not hadPotions then
            db.potions = nil
        elseif snap and type(db.potions) == "table" then
            for _, k in ipairs(POTIONS_DB_KEYS) do
                db.potions[k] = snap[k]
            end
        end
    end

    if not ok then
        error(res, 0)
    end
    return res
end

local function WithReadOnlyCharKeys(fn)
    local db = ForeverAltsDB
    local missingKeys = nil
    if db and type(db.characters) == "table" then
        missingKeys = {}
        for k, c in pairs(db.characters) do
            if type(c) == "table" and rawget(c, "key") == nil then
                missingKeys[k] = true
            end
        end
    end

    local ok, res = pcall(fn)

    if missingKeys and db and type(db.characters) == "table" then
        for k in pairs(missingKeys) do
            local c = db.characters[k]
            if type(c) == "table" then
                c.key = nil
            end
        end
    end

    if not ok then
        error(res, 0)
    end
    return res
end

local STREAM_PROFESSIONS = {
    cloth = { "Tailoring" },
    herbs = { "Alchemy" },
    ore = { "Blacksmithing", "Engineering" },
    leather = { "Leatherworking" },
    ench = { "Enchanting" },
    trade_misc = {},
    boe = { "Enchanting" },
    lockbox = {},
}

local STREAM_WHOLE_WORDS = {
    cloth = { cloth = true, tailor = true, tailoring = true },
    herbs = { herb = true, herbs = true, herbalism = true, alch = true, alchemy = true, alchemist = true },
    ore = {
        ore = true, ores = true, mine = true, miner = true, mining = true,
        stone = true, stones = true, smith = true, blacksmith = true,
        blacksmithing = true, bs = true, eng = true, engineer = true, engineering = true,
    },
    leather = {
        leather = true, leatherworking = true, leatherworker = true,
        skin = true, skinning = true, skinner = true, lw = true,
        hide = true, hides = true,
    },
    ench = {
        ench = true, enchant = true, enchanting = true, enchanter = true,
        de = true, disenchant = true, disenchanter = true, disenchanting = true,
    },
    trade_misc = {
        gem = true, gems = true, elemental = true, elementals = true,
        misc = true, miscellaneous = true, trade_misc = true,
    },
    boe = {
        boe = true, boes = true,
        de = true, disenchant = true, disenchanter = true, disenchanting = true,
    },
    lockbox = {
        lock = true, lockbox = true, lockboxes = true, lockpicking = true,
        box = true, boxes = true,
    },
}

local WARNING_SEVERITY = {
    NO_CLAIMANT = "warn",
    BANK_MISSING = "error",
    CONFLICT_EXPLICIT = "warn",
    EXPLICIT_OVER_PROFESSION = "warn",
    LEGACY_OVERCLAIM = "warn",
    HIDDEN_AUTO = "warn",
    CLASS_FALLBACK = "info",
}

local TRADE_REASONS = {
    ["Tailoring"] = true,
    ["First Aid"] = true,
    ["Alchemy"] = true,
    ["Blacksmithing/Engineering"] = true,
    ["Leatherworking"] = true,
    ["Enchanting"] = true,
    ["Misc Trade Goods"] = true,
    ["Cooking"] = true,
}

local SUBCLASS_TO_STREAM = {
    [5] = "cloth",
    [9] = "herbs",
    [7] = "ore",
    [6] = "leather",
    [12] = "ench",
}

local REASON_TO_STREAM = {
    ["Tailoring"] = "cloth",
    ["First Aid"] = "cloth",
    ["Alchemy"] = "herbs",
    ["Blacksmithing/Engineering"] = "ore",
    ["Leatherworking"] = "leather",
    ["Enchanting"] = "ench",
    ["Misc Trade Goods"] = "trade_misc",
}

local STATUS_BUCKETS = {
    ["ok"] = "STOCKED",
    ["sender-exact"] = "STOCKED",
    ["sender-surplus"] = "STOCKED",
    ["transit"] = "STOCKED",
    ["queued"] = "INCOMING",
    ["partial"] = "INCOMING",
    ["locked"] = "WAITING",
    ["empty-surplus"] = "WAITING",
    ["sender-low"] = "WAITING",
    ["na"] = "NA",
    ["paused"] = "NA",
    ["bank"] = "NA",
}

local sourceCache = {}

local function MapReasonToGateId(reason, category)
    if type(reason) == "string" then
        if reason == "Mage Scrolls" then
            return "scrolls"
        elseif TRADE_REASONS[reason] then
            return "trade"
        elseif reason:find("^BoE") or reason:find("^Future BoE") or reason:find("^Disenchanting") then
            return "boe"
        elseif reason == "Lockboxes" or reason == "Lockpicking" then
            return "lockbox"
        elseif reason == "Bank Overflow" then
            return "overflow"
        elseif reason:find("Learn", 1, true) or reason:find("Recipe", 1, true) then
            return "recipe"
        elseif reason:find("Bag", 1, true) then
            return "bags"
        end
    end
    if category == "Bag" then
        return "bags"
    elseif category == "Recipe" then
        return "recipe"
    end
    return "overflow"
end

local function ResolveStreamKey(classID, subclassID, reason)
    if type(reason) == "string" and REASON_TO_STREAM[reason] then
        return REASON_TO_STREAM[reason]
    end
    if classID == 7 and subclassID ~= nil then
        if SUBCLASS_TO_STREAM[subclassID] then
            return SUBCLASS_TO_STREAM[subclassID]
        end
        if subclassID ~= 8 then
            return "trade_misc"
        end
    end
    return nil
end

local function ResolveItemMeta(selfRef, queryTarget, optEquipLoc, optClassID, optSubClassID, optQuality, itemLink)
    local itemName = nil
    local quality = optQuality
    local equipLoc = optEquipLoc
    local classID = optClassID
    local subclassID = optSubClassID

    if queryTarget ~= nil then
        local rawInfo = nil
        if selfRef.GetItemInfo then
            local ok, res = pcall(function() return { selfRef.GetItemInfo(queryTarget) } end)
            if ok and type(res) == "table" and res[1] then
                rawInfo = res
            end
        end
        if not rawInfo and GetItemInfo then
            local ok, res = pcall(function() return { GetItemInfo(queryTarget) } end)
            if ok and type(res) == "table" and res[1] then
                rawInfo = res
            end
        end
        if rawInfo and rawInfo[1] then
            itemName = rawInfo[1]
            quality = quality or rawInfo[3]
            equipLoc = equipLoc or rawInfo[9]
            classID = classID or rawInfo[12]
            subclassID = subclassID or rawInfo[13]
        end

        if classID == nil then
            local rawInstant = nil
            if selfRef.GetItemInfoInstant then
                local ok, res = pcall(function() return { selfRef.GetItemInfoInstant(queryTarget) } end)
                if ok and type(res) == "table" and res[6] ~= nil then
                    rawInstant = res
                end
            end
            if not rawInstant and C_Item and C_Item.GetItemInfoInstant then
                local ok, res = pcall(function() return { C_Item.GetItemInfoInstant(queryTarget) } end)
                if ok and type(res) == "table" and res[6] ~= nil then
                    rawInstant = res
                end
            end
            if not rawInstant and GetItemInfoInstant then
                local ok, res = pcall(function() return { GetItemInfoInstant(queryTarget) } end)
                if ok and type(res) == "table" and res[6] ~= nil then
                    rawInstant = res
                end
            end
            if rawInstant and rawInstant[6] ~= nil then
                equipLoc = equipLoc or rawInstant[4]
                classID = classID or rawInstant[6]
                subclassID = subclassID or rawInstant[7]
            end
        end
    end

    if not itemName and type(itemLink) == "string" then
        itemName = itemLink:match("%[(.-)%]")
    end

    return itemName, quality, equipLoc, classID, subclassID
end

local function FindMatchingProfession(selfRef, char, profList, skipMaxed)
    if not char or not char.professions or type(char.professions.primary) ~= "table" then
        return nil, nil
    end
    for _, targetProf in ipairs(profList or {}) do
        for _, p in ipairs(char.professions.primary) do
            local pName = type(p) == "table" and p.name or p
            local pRank = type(p) == "table" and (tonumber(p.rank) or 0) or 0
            if selfRef:ProfessionsMatch(pName, targetProf) then
                if not (skipMaxed and pRank >= 300) then
                    return targetProf, pRank
                end
            end
        end
    end
    return nil, nil
end

local function RoleHasWholeWordForStream(supplyRole, streamKey)
    local words = STREAM_WHOLE_WORDS[streamKey]
    if not words then return false end
    local lower = (supplyRole or ""):lower()
    for token in lower:gmatch("[%w]+") do
        if words[token] then
            return true
        end
    end
    return false
end

local function AddStreamWarning(stream, warningsList, seenCodes, code, charName, text)
    local severity = WARNING_SEVERITY[code] or "warn"
    if not seenCodes[code] then
        seenCodes[code] = true
        table.insert(stream.warnings, code)
    end
    table.insert(stream.warningDetails, {
        code = code,
        severity = severity,
        charName = charName,
        text = text,
    })
    table.insert(warningsList, {
        code = code,
        severity = severity,
        streamKey = stream.key,
        charName = charName,
        text = text,
    })
end

local function ComputeStreamHealth(stream)
    if stream.tier == "none" or stream.tier == "overflow" then
        return "error"
    end
    local hasInfo = false
    for _, wd in ipairs(stream.warningDetails or {}) do
        if wd.severity == "warn" or wd.severity == "error" then
            return "warn"
        elseif wd.severity == "info" then
            hasInfo = true
        end
    end
    if hasInfo then
        return "info"
    end
    return "ok"
end

local function GetCharKeySafe(char, fallback)
    if char and char.key then return char.key end
    if char and char.fullName then return char.fullName end
    if char and char.name then return char.name end
    return fallback
end

local function ResolveCurrentCharReadOnly(selfRef)
    local db = ForeverAltsDB
    if not (db and type(db.characters) == "table") then return nil end
    if selfRef.curPlayerKey and db.characters[selfRef.curPlayerKey] then
        return db.characters[selfRef.curPlayerKey]
    end
    if selfRef.curPlayerFullName and db.characters[selfRef.curPlayerFullName] then
        return db.characters[selfRef.curPlayerFullName]
    end
    if selfRef.IsCurrentPlayer then
        for _, c in pairs(db.characters) do
            if type(c) == "table" and selfRef:IsCurrentPlayer(c) then
                return c
            end
        end
    end
    return nil
end

local function IsUsableSelfChar(selfRef, curChar)
    if type(curChar) ~= "table" or curChar.ignored then
        return false
    end
    if selfRef.IsCharacterMailExcluded and selfRef:IsCharacterMailExcluded(curChar) then
        return false
    end
    if selfRef.GetCharacterRuleset then
        local _, isSF = selfRef:GetCharacterRuleset(curChar)
        if isSF then return false end
    end
    return true
end

local function IsSelfBankMule(selfRef, curChar)
    if not IsUsableSelfChar(selfRef, curChar) then return false end
    if type(curChar.mailStreams) == "table" and curChar.mailStreams.bank_overflow == true then
        return true
    end
    if type(curChar.mailStreams) ~= "table" then
        local srole = (curChar.supply_role or ""):lower()
        if curChar.tier == "BANK"
            or srole:find("bank", 1, true)
            or srole:find("mule", 1, true)
            or srole:find("storage", 1, true) then
            return true
        end
    end
    return false
end

local function GetSelfStreamMatch(selfRef, curChar, streamKey, skipMaxed)
    if not IsUsableSelfChar(selfRef, curChar) or not streamKey then
        return nil, nil
    end
    if streamKey == "scrolls" then
        if curChar.routeMageScrolls == true then
            return "explicit", "You — stays in bags"
        end
        return nil, nil
    end
    if selfRef.HasExplicitMailStream and selfRef:HasExplicitMailStream(curChar, streamKey) then
        return "explicit", "You — stays in bags"
    end
    local profName, profRank = FindMatchingProfession(selfRef, curChar, STREAM_PROFESSIONS[streamKey], skipMaxed)
    if profName then
        return "profession", string.format("%s %d (You — stays in bags)", profName, profRank or 0)
    end
    if streamKey == "lockbox" and curChar.classFile == "ROGUE" then
        return "profession", "Rogue (You — stays in bags)"
    end
    return nil, nil
end

-- ----------------------------------------------------------------------------
-- A1. Mail Route Map Model
-- Note: GetMailRoutingOverview()'s "cloth" entry falls back to a First Aid
-- recipient for any cloth item, whereas GetMaterialDestination() only routes
-- raw bandage cloth (FIRST_AID_CLOTH_IDS / FIRST_AID_CLOTH_NAMES) to First Aid.
-- ----------------------------------------------------------------------------
function ForeverAlts:GetRouteMapMail()
    return WithReadOnlyCharKeys(function()
    local overview = (self.GetMailRoutingOverview and self:GetMailRoutingOverview()) or {}
    local overviewByKey = {}
    for _, entry in ipairs(overview) do
        overviewByKey[entry.key] = entry
    end

    local curChar = ResolveCurrentCharReadOnly(self)
    local selfIsBank = IsSelfBankMule(self, curChar)
    local scrollChar = (self.FindMageScrollReceiver and self:FindMageScrollReceiver()) or nil
    local scrollReason = scrollChar and "Mage Scrolls" or nil
    if not scrollChar and IsUsableSelfChar(self, curChar) and curChar.routeMageScrolls == true then
        scrollChar = curChar
        scrollReason = "You — stays in bags"
    end
    local boeE = overviewByKey["boe"]
    local lbE = overviewByKey["lockbox"]
    local ovE = overviewByKey["overflow"]
    local ovDestChar = (ovE and ovE.destChar) or (selfIsBank and curChar or nil)
    local ovDestLabel = (ovE and ovE.destName) or (selfIsBank and curChar and (curChar.name or "You")) or "Bank overflow alt"
    local ovReason = (ovE and ovE.reason) or (selfIsBank and "You — stays in bags" or nil)
    local ovIsSelf = (not (ovE and ovE.destChar)) and selfIsBank

    local gates = {
        {
            id = "bound_ignore",
            label = "Bound or on ignore list",
            desc = "Skips items that are bound or on your ignore list.",
            destLabel = "Stays in bags",
            defaultDestLabel = "Stays in bags",
            destChar = nil,
            kind = "keep",
        },
        {
            id = "scrolls",
            label = "Mage scroll",
            desc = "Routes Mage Comprehension Scrolls to your designated Mage.",
            destChar = scrollChar,
            destLabel = scrollChar and (scrollChar.name or "Unknown") or "Designated Mage alt",
            defaultDestLabel = "Designated Mage alt",
            reason = scrollReason,
            kind = "alt",
        },
        {
            id = "consumable",
            label = "Tracked consumable",
            desc = "Buff food, potions, flasks, elixirs, imbues: handled by the Consumables planner.",
            destLabel = "Consumables planner (tier, stock)",
            defaultDestLabel = "Consumables planner (tier, stock)",
            destChar = nil,
            kind = "engine",
        },
        {
            id = "bags",
            label = "Bag (container) item",
            desc = "Containers and specialty bags: handled by the Bag upgrade planner.",
            destLabel = "Bag upgrade planner",
            defaultDestLabel = "Bag upgrade planner",
            destChar = nil,
            kind = "engine",
        },
        {
            id = "recipe",
            label = "Recipe or pattern",
            desc = "Unlearned patterns, plans, schematics, formulas: sent to best learner.",
            destLabel = "Best recipe learner alt",
            defaultDestLabel = "Best recipe learner alt",
            destChar = nil,
            kind = "dynamic",
        },
        {
            id = "trade",
            label = "Trade good (by material)",
            desc = "Cloth, herbs, ore, leather, enchanting mats: pick a handler on the right.",
            destLabel = "Crafter alt for that material",
            defaultDestLabel = "Crafter alt for that material",
            destChar = nil,
            kind = "stream",
        },
        {
            id = "boe",
            label = "BoE gear, Green and up",
            desc = "Green+ BoE gear: upgrades first, then BoE stream, Disenchanter, or Bank.",
            destChar = boeE and boeE.destChar or nil,
            destLabel = (boeE and boeE.destName) or "Upgrade alt, else DE or bank",
            defaultDestLabel = "Upgrade alt, else DE or bank",
            reason = boeE and boeE.reason or nil,
            kind = "alt",
        },
        {
            id = "lockbox",
            label = "Lockbox",
            desc = "Lockboxes & strongboxes: explicit Lockbox stream, else a Rogue.",
            destChar = lbE and lbE.destChar or nil,
            destLabel = (lbE and lbE.destName) or "Lockbox stream alt (else Rogue)",
            defaultDestLabel = "Lockbox stream alt (else Rogue)",
            reason = lbE and lbE.reason or nil,
            kind = "alt",
        },
        {
            id = "overflow",
            label = "Anything else",
            desc = "Unmatched tradeable items fall through to your Bank overflow alt.",
            destChar = ovDestChar,
            destLabel = ovDestLabel,
            defaultDestLabel = "Bank overflow alt",
            reason = ovReason,
            isSelf = ovIsSelf,
            kind = "overflow",
        },
    }

    local candidates = {}
    if self.GetCharactersList then
        local allChars = self:GetCharactersList("level", false) or {}
        for _, c in ipairs(allChars) do
            if self:IsMailCandidate(c) and not self:IsCharacterMailExcluded(c) then
                table.insert(candidates, c)
            end
        end
    end
    local skipMaxed = (ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.skipMaxedCrafters == true)

    local streams = {}
    local streamsByKey = {}
    local warnings = {}

    for _, entry in ipairs(overview) do
        local key = entry.key
        if key ~= "scrolls" and key ~= "overflow" then
            local winner = entry.destChar
            local winnerName = entry.destName
            local winnerClass = entry.classFile
            local winnerReason = entry.reason
            local isSelf = false
            local explicitWinner = (self.FindExplicitStreamRecipient and self:FindExplicitStreamRecipient(key)) or nil

            local tier
            if not winner then
                tier = "none"
            elseif explicitWinner and explicitWinner == winner then
                tier = "explicit"
            elseif entry.reason == "Overflow" or entry.reason == "Bank Overflow" then
                tier = "overflow"
            else
                tier = "profession"
            end

            if tier == "none" or tier == "overflow" then
                local selfTier, selfReason = GetSelfStreamMatch(self, curChar, key, skipMaxed)
                if selfTier then
                    winner = curChar
                    winnerName = curChar.name or "You"
                    winnerClass = curChar.classFile
                    tier = selfTier
                    winnerReason = selfReason
                    isSelf = true
                elseif tier == "none" and selfIsBank then
                    winner = curChar
                    winnerName = curChar.name or "You"
                    winnerClass = curChar.classFile
                    tier = "overflow"
                    winnerReason = "Bank overflow (You — stays in bags)"
                    isSelf = true
                end
            end

            local stream = {
                key = key,
                label = entry.label,
                winner = winner,
                winnerName = winnerName,
                classFile = winnerClass,
                reason = winnerReason,
                tier = tier,
                isSelf = isSelf,
                claimants = {},
                warnings = {},
                warningDetails = {},
                health = "ok",
            }
            local seenCodes = {}

            local explicitClaimants = {}
            local profOthers = {}
            local legacyOverclaimers = {}
            local winnerProfDetail = nil

            for _, c in ipairs(candidates) do
                local cName = c.name or "Unknown"
                local hasTable = (type(c.mailStreams) == "table")
                local isTick = hasTable and (c.mailStreams[key] == true)
                local isLegacy = (not hasTable) and self:HasExplicitMailStream(c, key)
                local profName, profRank = FindMatchingProfession(self, c, STREAM_PROFESSIONS[key], skipMaxed)
                local isRogueForLockbox = (key == "lockbox" and c.classFile == "ROGUE")

                if isTick or isLegacy then
                    table.insert(explicitClaimants, { char = c, name = cName, isTick = isTick })
                end

                if (not hasTable) and type(c.supply_role) == "string" and c.supply_role ~= "" and isLegacy then
                    if not RoleHasWholeWordForStream(c.supply_role, key) then
                        table.insert(legacyOverclaimers, { char = c, name = cName, role = c.supply_role })
                    end
                end

                local profDetail = nil
                if profName then
                    profDetail = string.format("%s %d", profName, profRank or 0)
                elseif isRogueForLockbox then
                    profDetail = "Rogue (Lockpicking)"
                end

                if c == winner then
                    winnerProfDetail = profDetail
                else
                    if isTick then
                        table.insert(stream.claimants, {
                            char = c,
                            name = cName,
                            source = "tick",
                            detail = "Ticked in mailStreams",
                        })
                    elseif isLegacy then
                        table.insert(stream.claimants, {
                            char = c,
                            name = cName,
                            source = "legacy-text",
                            detail = string.format('supply_role: "%s"', tostring(c.supply_role or "")),
                        })
                    elseif profDetail then
                        table.insert(stream.claimants, {
                            char = c,
                            name = cName,
                            source = "profession",
                            detail = profDetail,
                        })
                    end

                    if profName then
                        table.insert(profOthers, { char = c, name = cName, detail = profDetail })
                    end
                end
            end

            if tier == "overflow" or tier == "none" then
                local text = (tier == "overflow")
                    and string.format("%s has no claimant; falls to Bank overflow (%s)", entry.label, tostring(winnerName or "none"))
                    or string.format("%s has no claimant and no Bank overflow alt", entry.label)
                AddStreamWarning(stream, warnings, seenCodes, "NO_CLAIMANT", nil, text)
            end

            if #explicitClaimants >= 2 then
                local others = {}
                for _, ec in ipairs(explicitClaimants) do
                    if ec.char ~= winner then
                        table.insert(others, ec.name)
                    end
                end
                local text = string.format("%s has %d explicit claimants: %s wins over %s",
                    entry.label, #explicitClaimants, tostring(winnerName or "?"), table.concat(others, ", "))
                AddStreamWarning(stream, warnings, seenCodes, "CONFLICT_EXPLICIT", winnerName, text)
            end

            if tier == "explicit" and #profOthers > 0 then
                local firstProf = profOthers[1]
                local text = string.format("%s ticked %s and outranks %s (%s)",
                    tostring(winnerName or "?"), entry.label, firstProf.name, firstProf.detail or "")
                AddStreamWarning(stream, warnings, seenCodes, "EXPLICIT_OVER_PROFESSION", winnerName, text)
            end

            if tier == "profession" and winner and type(winner.mailStreams) == "table" and winner.mailStreams[key] ~= true then
                if key == "lockbox" then
                    -- F1: Lockbox falls back to a Rogue by class, not by profession.
                    local text = string.format("Rogue %s receives Lockboxes by class (no Lockbox stream ticked)",
                        tostring(winnerName or "?"))
                    AddStreamWarning(stream, warnings, seenCodes, "CLASS_FALLBACK", winnerName, text)
                else
                    local detail = winnerProfDetail or tostring(entry.reason or "auto")
                    local text = string.format("%s also receives %s via %s (not shown in Assigned Materials)",
                        tostring(winnerName or "?"), entry.label, detail)
                    AddStreamWarning(stream, warnings, seenCodes, "HIDDEN_AUTO", winnerName, text)
                end
            end

            for _, lo in ipairs(legacyOverclaimers) do
                local text = string.format('%s supply_role "%s" also claims %s via substring match',
                    lo.name, lo.role, key)
                AddStreamWarning(stream, warnings, seenCodes, "LEGACY_OVERCLAIM", lo.name, text)
            end

            stream.health = ComputeStreamHealth(stream)
            table.insert(streams, stream)
            streamsByKey[key] = stream
        end
    end

    local boeSt = streamsByKey["boe"]
    if gates[7] and gates[7].destChar == nil and boeSt and boeSt.winner and boeSt.tier ~= "overflow" then
        gates[7].destChar = boeSt.winner
        gates[7].destLabel = boeSt.winnerName
        gates[7].reason = boeSt.reason
        gates[7].isSelf = boeSt.isSelf
    end
    local lbSt = streamsByKey["lockbox"]
    if gates[8] and gates[8].destChar == nil and lbSt and lbSt.winner and lbSt.tier ~= "overflow" then
        gates[8].destChar = lbSt.winner
        gates[8].destLabel = lbSt.winnerName
        gates[8].reason = lbSt.reason
        gates[8].isSelf = lbSt.isSelf
    end

    if not ovDestChar then
        table.insert(warnings, {
            code = "BANK_MISSING",
            severity = WARNING_SEVERITY["BANK_MISSING"],
            streamKey = nil,
            charName = nil,
            text = "No Bank overflow alt configured; unmatched items stay in bags.",
        })
    end

    return {
        gates = gates,
        streams = streams,
        warnings = warnings,
        streamsByKey = streamsByKey,
    }
    end)
end

-- ----------------------------------------------------------------------------
-- A2. Single-Item Mail Trace
-- Optional item metadata overrides are accepted in either form:
--   TraceMailItem(itemIDOrLink, classID, subclassID, quality)
--   TraceMailItem(itemIDOrLink, equipLoc, classID, subclassID, quality)
-- ----------------------------------------------------------------------------
function ForeverAlts:TraceMailItem(itemIDOrLink, arg2, arg3, arg4, arg5)
    local optEquipLoc, optClassID, optSubClassID, optQuality
    if type(arg2) == "number" then
        optEquipLoc = nil
        optClassID = arg2
        optSubClassID = arg3
        optQuality = arg4
    else
        optEquipLoc = arg2
        optClassID = arg3
        optSubClassID = arg4
        optQuality = arg5
    end

    local itemID = tonumber(itemIDOrLink)
    local itemLink = nil
    if type(itemIDOrLink) == "string" then
        if itemIDOrLink:find("|Hitem:", 1, true) then
            itemLink = itemIDOrLink
        end
        if not itemID then
            local match = itemIDOrLink:match("item:(%d+)")
            if match then
                itemID = tonumber(match)
            end
        end
    end

    local queryTarget = itemID or itemIDOrLink
    local name, quality, equipLoc, classID, subclassID = ResolveItemMeta(
        self, queryTarget, optEquipLoc, optClassID, optSubClassID, optQuality, itemLink
    )
    if not name then
        name = itemID and ("Item #" .. tostring(itemID)) or tostring(itemIDOrLink or "Unknown")
    end

    -- F2: Do not guess "kept in bags" when item info is not cached yet.
    if classID == nil and subclassID == nil then
        return {
            ok = false,
            itemID = itemID,
            name = name,
            dest = nil,
            reason = nil,
            gateId = nil,
            streamKey = nil,
            note = "Item info not loaded yet. Hover the item (or link it in chat) and try again.",
        }
    end

    local ok, dest = pcall(
        self.GetMaterialDestination, self,
        queryTarget, equipLoc, classID, subclassID, quality, itemLink, nil, nil
    )
    if not ok then
        return {
            ok = false,
            itemID = itemID,
            name = name,
            dest = nil,
            reason = nil,
            gateId = nil,
            streamKey = nil,
            note = "Trace error: " .. tostring(dest),
        }
    end

    if not dest then
        return {
            ok = true,
            itemID = itemID,
            name = name,
            dest = nil,
            reason = nil,
            gateId = nil,
            streamKey = nil,
            note = "No route (kept in bags): bound, ignored, held partial stack, or tracked consumable",
        }
    end

    local gateId = MapReasonToGateId(dest.reason, dest.category)
    local streamKey = (gateId == "trade") and ResolveStreamKey(classID, subclassID, dest.reason) or nil
    return {
        ok = true,
        itemID = itemID,
        name = name,
        dest = dest.destName,
        destChar = dest.destChar,
        classFile = dest.classFile,
        reason = dest.reason,
        gateId = gateId,
        streamKey = streamKey,
        note = string.format("%s -> %s (%s)", name, tostring(dest.destName or "?"), tostring(dest.reason or "?")),
    }
end

-- ----------------------------------------------------------------------------
-- A3. Bag Flow Aggregation (caps at 300 slots)
-- ----------------------------------------------------------------------------
function ForeverAlts:GetRouteMapBagFlow()
    local flow = {}
    local scanned = 0
    local maxSlots = 300

    if not self.GetContainerItemData or not self.GetNumContainerSlots then
        return flow
    end

    for bagID = 0, 4 do
        if scanned >= maxSlots then break end
        local okN, numSlots = pcall(self.GetNumContainerSlots, self, bagID)
        numSlots = (okN and tonumber(numSlots)) or 0
        for slot = 1, numSlots do
            if scanned >= maxSlots then break end
            scanned = scanned + 1
            local okD, itemID, count, link = pcall(self.GetContainerItemData, self, bagID, slot)
            if okD and itemID then
                local _, quality, _, classID, subclassID = ResolveItemMeta(self, itemID, nil, nil, nil, nil, link)
                if classID then
                    local okR, dest = pcall(
                        self.GetMaterialDestination, self,
                        itemID, nil, classID, subclassID, quality, link, bagID, slot
                    )
                    if okR and dest then
                        local gateId = MapReasonToGateId(dest.reason, dest.category)
                        local entry = flow[gateId]
                        if not entry then
                            entry = { count = 0, stacks = 0, dests = {} }
                            flow[gateId] = entry
                        end
                        local qty = tonumber(count) or 1
                        entry.count = entry.count + qty
                        entry.stacks = entry.stacks + 1
                        local dName = dest.destName or "Unknown"
                        entry.dests[dName] = (entry.dests[dName] or 0) + qty
                    end
                end
            end
        end
    end

    return flow
end

-- ----------------------------------------------------------------------------
-- A4. Consumables Act View Model & Deterministic Lazy Source Finder
-- ----------------------------------------------------------------------------
function ForeverAlts:GetConsumableStatusBucket(status)
    return STATUS_BUCKETS[status] or "NA"
end

function ForeverAlts:GetConsumablesActModel(opts)
    return WithReadOnlyCharKeys(function()
    local options = opts or {}
    local catId = options.categoryId
    local dist = WithReadOnlyPotionsDB(function()
        return self:ComputePotionDistribution({
            senderKey = options.planAsKey,
            categoryId = catId,
        })
    end)

    local targetFamilies = self.ALL_CONSUMABLE_FAMILIES or {}
    if catId and self.CONSUMABLE_CATEGORY_BY_ID and self.CONSUMABLE_CATEGORY_BY_ID[catId] then
        targetFamilies = self.CONSUMABLE_CATEGORY_BY_ID[catId].families or {}
    end

    local senderRow = nil
    local rows = {}
    local stockedRows = {}
    local waitingAlts = {}
    local waitingAltCount = 0
    local waitingCellCount = 0
    local fixableAltCount = 0

    for _, char in ipairs(dist.rankedAlts or {}) do
        local altKey = GetCharKeySafe(char)
        if altKey then
            local isSender = (dist.senderKey ~= nil and altKey == dist.senderKey)
            local isBank = (dist.bankAltKey ~= nil and altKey == dist.bankAltKey) or (char.tier == "BANK")
            local shortfalls = {}
            local incoming = {}
            local waiting = {}
            local families = {}

            for _, fam in ipairs(targetFamilies) do
                local cell = dist.cellPlan and dist.cellPlan[altKey .. ":" .. fam.id]
                if cell then
                    local rawHave = (tonumber(cell.bagsUsable) or 0) + (tonumber(cell.sentUsable) or 0)
                    local target = tonumber(cell.target) or 0
                    if target > rawHave then
                        table.insert(shortfalls, {
                            famId = fam.id,
                            short = fam.short,
                            have = rawHave,
                            target = target,
                        })
                    end
                    local bucket = self:GetConsumableStatusBucket(cell.status)
                    local incQty = 0
                    if bucket == "INCOMING" and (tonumber(cell.queued) or 0) > 0 then
                        incQty = tonumber(cell.queued) or 0
                        table.insert(incoming, {
                            famId = fam.id,
                            short = fam.short,
                            qty = incQty,
                        })
                    elseif bucket == "WAITING" then
                        table.insert(waiting, {
                            famId = fam.id,
                            short = fam.short,
                            cause = cell.reason or "",
                        })
                        if not isSender then
                            waitingCellCount = waitingCellCount + 1
                        end
                    end

                    if target > 0 and bucket ~= "NA" then
                        local clampedHave = math.min(target, math.max(0, rawHave))
                        local clampedInc = math.max(0, incQty)
                        if clampedHave + clampedInc > target then
                            clampedInc = math.max(0, target - clampedHave)
                        end
                        table.insert(families, {
                            famId = fam.id,
                            short = fam.short,
                            name = fam.name or fam.short,
                            have = clampedHave,
                            rawHave = rawHave,
                            incoming = clampedInc,
                            target = target,
                            bucket = bucket,
                            cause = cell.reason or "",
                            status = cell.status,
                            sortOrder = (bucket == "WAITING" and 1) or (bucket == "INCOMING" and 2) or 3,
                            catIndex = #families + 1,
                        })
                    end
                end
            end

            table.sort(families, function(a, b)
                if a.sortOrder ~= b.sortOrder then return a.sortOrder < b.sortOrder end
                return a.catIndex < b.catIndex
            end)
            for _, fe in ipairs(families) do
                fe.sortOrder = nil
                fe.catIndex = nil
            end

            local row = {
                altKey = altKey,
                name = char.name or altKey,
                level = tonumber(char.level) or 1,
                classFile = char.classFile or char.class or "WARRIOR",
                priority = (dist.priorityOf and dist.priorityOf[altKey]) or 99,
                tier = char.tier or "UNASSIGNED",
                shortfalls = shortfalls,
                incoming = incoming,
                waiting = waiting,
                families = families,
            }

            if isSender then
                senderRow = row
            elseif #incoming > 0 or #waiting > 0 then
                table.insert(rows, row)
                if #incoming > 0 then
                    fixableAltCount = fixableAltCount + 1
                end
                if #waiting > 0 then
                    waitingAltCount = waitingAltCount + 1
                    if #incoming == 0 then
                        table.insert(waitingAlts, row)
                    end
                end
            elseif not isBank and #families > 0 then
                table.insert(stockedRows, row)
            end
        end
    end

    local flows = {}
    local flowByKey = {}
    local bankFlows = {}
    local bankFlowByFam = {}

    for _, pkg in ipairs(dist.packages or {}) do
        if pkg.isBankSale then
            for _, it in ipairs(pkg.items or {}) do
                local fam = it.fam
                local famId = fam and fam.id or "unknown"
                local famShort = fam and fam.short or famId
                local qty = tonumber(it.qty) or 0
                local rank = it.rank
                local bf = bankFlowByFam[famId]
                if not bf then
                    bf = {
                        famId = famId,
                        famShort = famShort,
                        qty = 0,
                        r = fam and fam.r or 0.6,
                        g = fam and fam.g or 0.65,
                        b = fam and fam.b or 0.72,
                        ranks = {},
                    }
                    bankFlowByFam[famId] = bf
                    table.insert(bankFlows, bf)
                end
                bf.qty = bf.qty + qty
                table.insert(bf.ranks, {
                    short = rank and rank.short or famShort,
                    name = rank and rank.name or famShort,
                    qty = qty,
                })
            end
        else
            for _, it in ipairs(pkg.items or {}) do
                local fam = it.fam
                local famId = fam and fam.id or "unknown"
                local famShort = fam and fam.short or famId
                local qty = tonumber(it.qty) or 0
                local rank = it.rank
                local fKey = famId .. ":" .. tostring(pkg.destKey)
                local existing = flowByKey[fKey]
                if not existing then
                    existing = {
                        famId = famId,
                        famShort = famShort,
                        destKey = pkg.destKey,
                        destName = pkg.destName,
                        classFile = pkg.classFile,
                        priority = pkg.priority or 99,
                        qty = 0,
                        r = fam and fam.r or 0.4,
                        g = fam and fam.g or 0.8,
                        b = fam and fam.b or 0.9,
                        ranks = {},
                    }
                    flowByKey[fKey] = existing
                    table.insert(flows, existing)
                end
                existing.qty = existing.qty + qty
                table.insert(existing.ranks, {
                    short = rank and rank.short or famShort,
                    name = rank and rank.name or famShort,
                    qty = qty,
                })
            end
        end
    end

    local outboundStacks = 0
    for _, pkg in ipairs(dist.packages or {}) do
        if type(pkg.items) == "table" then
            outboundStacks = outboundStacks + #pkg.items
        end
    end
    local totalOutboundStacks = outboundStacks
    if catId ~= nil then
        local allDist = WithReadOnlyPotionsDB(function()
            return self:ComputePotionDistribution({ senderKey = options.planAsKey })
        end)
        totalOutboundStacks = 0
        for _, pkg in ipairs((allDist and allDist.packages) or {}) do
            if type(pkg.items) == "table" then
                totalOutboundStacks = totalOutboundStacks + #pkg.items
            end
        end
    end

    local hint = nil
    if self.GetNextConsumableSenderHint and dist.senderKey then
        hint = WithReadOnlyPotionsDB(function()
            return self:GetNextConsumableSenderHint(dist.senderKey, catId)
        end)
    end

    return {
        senderKey = dist.senderKey,
        senderName = (dist.sender and dist.sender.name) or dist.senderKey or "Unknown",
        categoryId = catId,
        enabled = dist.enabled,
        senderRow = senderRow,
        rows = rows,
        stockedRows = stockedRows,
        stockedAltCount = #stockedRows,
        shortAltCount = #rows,
        fixableAltCount = fixableAltCount,
        outboundStacks = outboundStacks,
        totalOutboundStacks = totalOutboundStacks,
        waitingAlts = waitingAlts,
        flows = flows,
        bankFlows = bankFlows,
        bankSale = {
            totalQty = dist.totalBankQueued or 0,
            destName = dist.bankAlt and dist.bankAlt.name or nil,
        },
        hint = hint,
        totals = {
            toAlts = dist.totalAltQueued or 0,
            toBank = dist.totalBankQueued or 0,
            waiting = waitingAltCount,
            waitingCells = waitingCellCount,
        },
    }
    end)
end

-- ----------------------------------------------------------------------------
-- WP3: Read-only PreviewStreamAssignment (mirrors exact engine scoring rules)
-- ----------------------------------------------------------------------------
local function GetExplicitTierScore(char)
    local tier = char and char.tier
    if tier == "CORE" then return 300 end
    if tier == "RESERVE" then return 200 end
    if tier == "BANK" then return 100 end
    return 50
end

local function GetIneligibleReason(selfRef, char)
    if selfRef.IsCurrentPlayer and selfRef:IsCurrentPlayer(char) then
        return "Logged-in character (cannot mail to self)"
    end
    if selfRef.IsCharacterMailExcluded and selfRef:IsCharacterMailExcluded(char) then
        return "Excluded from mail routing"
    end
    local curChar = nil
    if selfRef.curPlayerKey and ForeverAltsDB and ForeverAltsDB.characters then
        curChar = ForeverAltsDB.characters[selfRef.curPlayerKey]
    end
    if not curChar and selfRef.curPlayerFullName and ForeverAltsDB and ForeverAltsDB.characters then
        curChar = ForeverAltsDB.characters[selfRef.curPlayerFullName]
    end
    local curRealm = (curChar and curChar.realm) or (selfRef.GetPlayerRealm and selfRef:GetPlayerRealm()) or (GetRealmName and GetRealmName())
    if curRealm and curRealm ~= "" and char.realm and char.realm ~= "" and curRealm ~= char.realm then
        return "Different realm"
    end
    local curFaction = (curChar and curChar.faction) or (UnitFactionGroup and UnitFactionGroup("player"))
    if curFaction and curFaction ~= "" and char.faction and char.faction ~= "" and curFaction ~= char.faction then
        return "Opposite faction"
    end
    return "Self-Found or different ruleset"
end

function ForeverAlts:PreviewStreamAssignment(streamKey, charKey)
    return WithReadOnlyCharKeys(function()
        local copy = self.ROUTING_COPY and self.ROUTING_COPY.picker
        local sKey = (streamKey == "overflow") and "bank_overflow" or streamKey
        if not sKey or not (ForeverAltsDB and ForeverAltsDB.characters) then
            return { outcome = "ineligible", rival = nil, reason = "Character not found" }
        end

        local char = nil
        if type(charKey) == "table" then
            char = charKey
        elseif type(charKey) == "string" then
            char = ForeverAltsDB.characters[charKey]
            if not char then
                for k, c in pairs(ForeverAltsDB.characters) do
                    if type(c) == "table" and (k == charKey or c.fullName == charKey or c.name == charKey) then
                        char = c
                        break
                    end
                end
            end
        end

        if not char then
            return { outcome = "ineligible", rival = nil, reason = "Character not found" }
        end

        if not self:IsMailCandidate(char) or self:IsCharacterMailExcluded(char) then
            local inelReason = GetIneligibleReason(self, char)
            if self.IsCurrentPlayer and self:IsCurrentPlayer(char) then
                local ownsStream = (sKey == "bank_overflow" and IsSelfBankMule(self, char))
                    or (sKey == "scrolls" and char.routeMageScrolls == true)
                    or (self.HasExplicitMailStream and self:HasExplicitMailStream(char, sKey))
                if ownsStream then
                    inelReason = "Assigned to you (stays in bags; edit via List view)"
                end
            end
            return { outcome = "ineligible", rival = nil, reason = inelReason }
        end

        -- Determine current winner using the engine functions directly
        local curWinner = nil
        if sKey == "cooking" then
            curWinner = self.FindBestCrafterForTrade and self:FindBestCrafterForTrade("Cooking", "Cook") or nil
        elseif sKey == "firstaid" then
            curWinner = self.FindBestCrafterForTrade and self:FindBestCrafterForTrade("First Aid", "First Aid") or nil
        else
            local ovKey = (sKey == "bank_overflow") and "overflow" or sKey
            local overview = (self.GetMailRoutingOverview and self:GetMailRoutingOverview()) or {}
            for _, entry in ipairs(overview) do
                if entry.key == ovKey then
                    if sKey ~= "bank_overflow" and (entry.reason == "Overflow" or entry.reason == "Bank Overflow") then
                        curWinner = nil
                    else
                        curWinner = entry.destChar
                    end
                    break
                end
            end
        end

        if curWinner == char then
            return {
                outcome = "current",
                rival = nil,
                reason = (copy and copy.current) or "Current",
            }
        end

        -- Mage scrolls always reassign exclusively (clears others)
        if sKey == "scrolls" then
            return {
                outcome = "takes_over",
                rival = curWinner and (curWinner.name or "Unknown") or nil,
                reason = (copy and copy.takes_over) or "Would take over",
            }
        end

        local chars = (self.GetCharactersList and self:GetCharactersList("level", false)) or {}
        local bestChar = nil
        local bestScore = -1
        local targetTierScore
        local bestTierScore = 0

        if sKey == "bank_overflow" then
            targetTierScore = (char.tier == "BANK") and 200 or 100
            for _, c in ipairs(chars) do
                if self:IsMailCandidate(c) and not self:IsCharacterMailExcluded(c) then
                    local score = -1
                    local cTier = (c.tier == "BANK") and 200 or 100
                    if c == char then
                        score = 3000 + cTier
                    elseif type(c.mailStreams) == "table" and c.mailStreams.bank_overflow == true then
                        score = 3000 + cTier
                    elseif type(c.mailStreams) ~= "table" then
                        local srole = (c.supply_role or ""):lower()
                        if c.tier == "BANK" then
                            score = 2000
                        elseif srole:find("bank", 1, true) or srole:find("mule", 1, true) or srole:find("storage", 1, true) then
                            score = 1000
                        end
                    end
                    if score > bestScore then
                        bestScore = score
                        bestChar = c
                        bestTierScore = cTier
                    end
                end
            end
        elseif sKey == "cooking" or sKey == "firstaid" then
            targetTierScore = (char.tier == "CORE" and 1000) or (char.tier == "RESERVE" and 500) or 100
            for _, c in ipairs(chars) do
                if self:IsMailCandidate(c) and not self:IsCharacterMailExcluded(c) then
                    local matches = (c == char)
                    if not matches then
                        local srole = (c.supply_role or ""):lower()
                        if sKey == "cooking" then
                            matches = (c.routeCooking == true)
                                or (type(c.mailStreams) ~= "table" and srole ~= "" and (srole:find("cook", 1, true) or srole:find("meat", 1, true) or srole:find("fish", 1, true)))
                        else
                            matches = (c.routeFirstAid == true)
                                or (type(c.mailStreams) ~= "table" and srole ~= "" and (srole:find("first aid", 1, true) or srole:find("bandage", 1, true)))
                        end
                    end
                    if matches then
                        local overrideScore = (type(c.mailStreams) == "table") and 3000 or 2000
                        local cTier = (c.tier == "CORE" and 1000) or (c.tier == "RESERVE" and 500) or 100
                        local score = overrideScore + cTier + 150
                        if score > bestScore then
                            bestScore = score
                            bestChar = c
                            bestTierScore = cTier
                        end
                    end
                end
            end
        else
            targetTierScore = GetExplicitTierScore(char)
            for _, c in ipairs(chars) do
                if self:IsMailCandidate(c) and not self:IsCharacterMailExcluded(c) then
                    local cTier = GetExplicitTierScore(c)
                    local score = -1
                    if c == char then
                        score = 3000 + cTier
                    elseif self:HasExplicitMailStream(c, sKey) then
                        local explicitTableScore = (type(c.mailStreams) == "table" and c.mailStreams[sKey] == true) and 3000 or 2000
                        score = explicitTableScore + cTier
                    end
                    if score > bestScore then
                        bestScore = score
                        bestChar = c
                        bestTierScore = cTier
                    end
                end
            end
        end

        if bestChar == char then
            return {
                outcome = "takes_over",
                rival = curWinner and (curWinner.name or "Unknown") or nil,
                reason = (copy and copy.takes_over) or "Would take over",
            }
        end

        local rivalName = (bestChar and bestChar.name) or (curWinner and curWinner.name) or "another alt"
        local fmt = (bestTierScore > targetTierScore)
            and ((copy and copy.loses_tier_fmt) or "Would lose to %s (higher tier)")
            or ((copy and copy.loses_level_fmt) or "Would lose to %s (higher level)")
        return {
            outcome = "loses",
            rival = rivalName,
            reason = string.format(fmt, rivalName),
        }
    end)
end

function ForeverAlts:ClearRouteMapCaches()
    wipe(sourceCache)
end

-- F3: Deterministic lazy source finder. Evaluates all eligible candidates
-- (capped at 30) in GetCharactersList order and returns best + up to 2 others.
-- Top-level senderName/totalQty fields mirror best for backwards compatibility.
function ForeverAlts:FindConsumableSourcesFor(altKey, categoryId, excludeSenderKey)
    if not altKey or not (ForeverAltsDB and ForeverAltsDB.characters) then
        return nil
    end

    local effExclude = excludeSenderKey
    if effExclude == nil then
        effExclude = self.curPlayerKey
    elseif effExclude == false then
        effExclude = nil
    end

    local cacheKey = tostring(altKey) .. ":" .. tostring(categoryId or "all") .. ":" .. tostring(effExclude or "")
    if sourceCache[cacheKey] ~= nil then
        return sourceCache[cacheKey] or nil
    end

    local ordered = {}
    if self.GetCharactersList then
        ordered = self:GetCharactersList("level", false) or {}
    end

    local checked = 0
    local maxChecks = 30
    local matches = {}

    for _, c in ipairs(ordered) do
        if checked >= maxChecks then break end
        if type(c) == "table" and not c.ignored then
            local cKey = GetCharKeySafe(c)
            if cKey and cKey ~= altKey and cKey ~= effExclude then
                checked = checked + 1
                local dist = WithReadOnlyPotionsDB(function()
                    return self:ComputePotionDistribution({
                        senderKey = cKey,
                        categoryId = categoryId,
                    })
                end)
                if dist and dist.enabled and dist.packages then
                    for _, pkg in ipairs(dist.packages) do
                        if not pkg.isBankSale and pkg.destKey == altKey and (pkg.totalQty or 0) > 0 then
                            table.insert(matches, {
                                senderKey = cKey,
                                senderName = c.name or cKey,
                                classFile = c.classFile or c.class or "WARRIOR",
                                level = tonumber(c.level) or 1,
                                totalQty = pkg.totalQty,
                                items = pkg.items,
                            })
                            break
                        end
                    end
                end
            end
        end
    end

    if #matches == 0 then
        sourceCache[cacheKey] = false
        return nil
    end

    table.sort(matches, function(a, b)
        if a.totalQty ~= b.totalQty then return a.totalQty > b.totalQty end
        if a.level ~= b.level then return a.level > b.level end
        return tostring(a.senderName) < tostring(b.senderName)
    end)

    local best = matches[1]
    local others = {}
    for i = 2, math.min(3, #matches) do
        table.insert(others, matches[i])
    end

    local result = {
        best = best,
        others = others,
        senderKey = best.senderKey,
        senderName = best.senderName,
        classFile = best.classFile,
        level = best.level,
        totalQty = best.totalQty,
        items = best.items,
    }
    sourceCache[cacheKey] = result
    return result
end
