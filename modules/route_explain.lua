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

        if not classID then
            local rawInstant = nil
            if selfRef.GetItemInfoInstant then
                local ok, res = pcall(function() return { selfRef.GetItemInfoInstant(queryTarget) } end)
                if ok and type(res) == "table" and res[6] then
                    rawInstant = res
                end
            end
            if not rawInstant and C_Item and C_Item.GetItemInfoInstant then
                local ok, res = pcall(function() return { C_Item.GetItemInfoInstant(queryTarget) } end)
                if ok and type(res) == "table" and res[6] then
                    rawInstant = res
                end
            end
            if not rawInstant and GetItemInfoInstant then
                local ok, res = pcall(function() return { GetItemInfoInstant(queryTarget) } end)
                if ok and type(res) == "table" and res[6] then
                    rawInstant = res
                end
            end
            if rawInstant and rawInstant[6] then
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
    if not seenCodes[code] then
        seenCodes[code] = true
        table.insert(stream.warnings, code)
    end
    table.insert(warningsList, {
        code = code,
        streamKey = stream.key,
        charName = charName,
        text = text,
    })
end

local function GetCharKeySafe(char, fallback)
    if char and char.key then return char.key end
    if char and char.fullName then return char.fullName end
    if char and char.name then return char.name end
    return fallback
end

-- ----------------------------------------------------------------------------
-- A1. Mail Route Map Model
-- Note: GetMailRoutingOverview()'s "cloth" entry falls back to a First Aid
-- recipient for any cloth item, whereas GetMaterialDestination() only routes
-- raw bandage cloth (FIRST_AID_CLOTH_IDS / FIRST_AID_CLOTH_NAMES) to First Aid.
-- ----------------------------------------------------------------------------
function ForeverAlts:GetRouteMapMail()
    local overview = (self.GetMailRoutingOverview and self:GetMailRoutingOverview()) or {}
    local overviewByKey = {}
    for _, entry in ipairs(overview) do
        overviewByKey[entry.key] = entry
    end

    local scrollChar = (self.FindMageScrollReceiver and self:FindMageScrollReceiver()) or nil
    local boeE = overviewByKey["boe"]
    local lbE = overviewByKey["lockbox"]
    local ovE = overviewByKey["overflow"]

    local gates = {
        {
            id = "bound_ignore",
            label = "Bound or on ignore list",
            destLabel = "Stays in bags",
            defaultDestLabel = "Stays in bags",
            destChar = nil,
            kind = "keep",
        },
        {
            id = "scrolls",
            label = "Mage scroll",
            destChar = scrollChar,
            destLabel = scrollChar and (scrollChar.name or "Unknown") or "Designated Mage alt",
            defaultDestLabel = "Designated Mage alt",
            reason = scrollChar and "Mage Scrolls" or nil,
            kind = "alt",
        },
        {
            id = "consumable",
            label = "Tracked consumable",
            destLabel = "Tab 11 planner (tier, stock)",
            defaultDestLabel = "Tab 11 planner (tier, stock)",
            destChar = nil,
            kind = "engine",
        },
        {
            id = "bags",
            label = "Bag (container) item",
            destLabel = "Who-needs-bag planner",
            defaultDestLabel = "Who-needs-bag planner",
            destChar = nil,
            kind = "engine",
        },
        {
            id = "recipe",
            label = "Recipe or pattern",
            destLabel = "Best recipe learner alt",
            defaultDestLabel = "Best recipe learner alt",
            destChar = nil,
            kind = "dynamic",
        },
        {
            id = "trade",
            label = "Trade good (by stream)",
            destLabel = "Crafter alt for that stream",
            defaultDestLabel = "Crafter alt for that stream",
            destChar = nil,
            kind = "stream",
        },
        {
            id = "boe",
            label = "BoE gear, Green and up",
            destChar = boeE and boeE.destChar or nil,
            destLabel = (boeE and boeE.destName) or "Upgrade alt, else DE or bank",
            defaultDestLabel = "Upgrade alt, else DE or bank",
            reason = boeE and boeE.reason or nil,
            kind = "alt",
        },
        {
            id = "lockbox",
            label = "Lockbox",
            destChar = lbE and lbE.destChar or nil,
            destLabel = (lbE and lbE.destName) or "Lockbox stream alt (else Rogue)",
            defaultDestLabel = "Lockbox stream alt (else Rogue)",
            reason = lbE and lbE.reason or nil,
            kind = "alt",
        },
        {
            id = "overflow",
            label = "Anything else",
            destChar = ovE and ovE.destChar or nil,
            destLabel = (ovE and ovE.destName) or "Bank overflow alt",
            defaultDestLabel = "Bank overflow alt",
            reason = ovE and ovE.reason or nil,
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

            local stream = {
                key = key,
                label = entry.label,
                winner = winner,
                winnerName = winnerName,
                classFile = entry.classFile,
                reason = entry.reason,
                tier = tier,
                claimants = {},
                warnings = {},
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
                local detail = winnerProfDetail or tostring(entry.reason or "auto")
                local text = string.format("%s also receives %s via %s (not shown in Assigned Materials)",
                    tostring(winnerName or "?"), entry.label, detail)
                AddStreamWarning(stream, warnings, seenCodes, "HIDDEN_AUTO", winnerName, text)
            end

            for _, lo in ipairs(legacyOverclaimers) do
                local text = string.format('%s supply_role "%s" also claims %s via substring match',
                    lo.name, lo.role, key)
                AddStreamWarning(stream, warnings, seenCodes, "LEGACY_OVERCLAIM", lo.name, text)
            end

            table.insert(streams, stream)
            streamsByKey[key] = stream
        end
    end

    if not (ovE and ovE.destChar) then
        table.insert(warnings, {
            code = "BANK_MISSING",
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
end

-- ----------------------------------------------------------------------------
-- A2. Single-Item Mail Trace
-- ----------------------------------------------------------------------------
function ForeverAlts:TraceMailItem(itemIDOrLink, optEquipLoc, optClassID, optSubClassID, optQuality)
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
            note = "No route (kept in bags): bound, ignored, held partial stack, or tracked consumable",
        }
    end

    local gateId = MapReasonToGateId(dest.reason, dest.category)
    return {
        ok = true,
        itemID = itemID,
        name = name,
        dest = dest.destName,
        destChar = dest.destChar,
        classFile = dest.classFile,
        reason = dest.reason,
        gateId = gateId,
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
-- A4. Consumables Act View Model & Lazy Source Finder
-- ----------------------------------------------------------------------------
function ForeverAlts:GetConsumableStatusBucket(status)
    return STATUS_BUCKETS[status] or "NA"
end

function ForeverAlts:GetConsumablesActModel(opts)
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
    local waitingAltCount = 0
    local waitingCellCount = 0

    for _, char in ipairs(dist.rankedAlts or {}) do
        local altKey = GetCharKeySafe(char)
        if altKey then
            local isSender = (dist.senderKey ~= nil and altKey == dist.senderKey)
            local shortfalls = {}
            local incoming = {}
            local waiting = {}

            for _, fam in ipairs(targetFamilies) do
                local cell = dist.cellPlan and dist.cellPlan[altKey .. ":" .. fam.id]
                if cell then
                    local have = (tonumber(cell.bagsUsable) or 0) + (tonumber(cell.sentUsable) or 0)
                    local target = tonumber(cell.target) or 0
                    if target > have then
                        table.insert(shortfalls, {
                            famId = fam.id,
                            short = fam.short,
                            have = have,
                            target = target,
                        })
                    end
                    local bucket = self:GetConsumableStatusBucket(cell.status)
                    if bucket == "INCOMING" and (tonumber(cell.queued) or 0) > 0 then
                        table.insert(incoming, {
                            famId = fam.id,
                            short = fam.short,
                            qty = cell.queued,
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
                end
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
            }

            if isSender then
                senderRow = row
            elseif #incoming > 0 or #waiting > 0 then
                table.insert(rows, row)
                if #waiting > 0 then
                    waitingAltCount = waitingAltCount + 1
                end
            end
        end
    end

    local flows = {}
    local flowByKey = {}
    for _, pkg in ipairs(dist.packages or {}) do
        if not pkg.isBankSale then
            for _, it in ipairs(pkg.items or {}) do
                local fam = it.fam
                local famId = fam and fam.id or "unknown"
                local famShort = fam and fam.short or famId
                local fKey = famId .. ":" .. tostring(pkg.destKey)
                local existing = flowByKey[fKey]
                if existing then
                    existing.qty = existing.qty + (tonumber(it.qty) or 0)
                else
                    existing = {
                        famId = famId,
                        famShort = famShort,
                        destKey = pkg.destKey,
                        destName = pkg.destName,
                        classFile = pkg.classFile,
                        priority = pkg.priority or 99,
                        qty = tonumber(it.qty) or 0,
                        r = fam and fam.r or 0.4,
                        g = fam and fam.g or 0.8,
                        b = fam and fam.b or 0.9,
                    }
                    flowByKey[fKey] = existing
                    table.insert(flows, existing)
                end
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
        flows = flows,
        bankSale = { totalQty = dist.totalBankQueued or 0 },
        hint = hint,
        totals = {
            toAlts = dist.totalAltQueued or 0,
            toBank = dist.totalBankQueued or 0,
            waiting = waitingAltCount,
            waitingCells = waitingCellCount,
        },
    }
end

function ForeverAlts:ClearRouteMapCaches()
    wipe(sourceCache)
end

function ForeverAlts:FindConsumableSourcesFor(altKey, categoryId)
    if not altKey or not (ForeverAltsDB and ForeverAltsDB.characters) then
        return nil
    end
    local cacheKey = tostring(altKey) .. ":" .. tostring(categoryId or "all")
    if sourceCache[cacheKey] ~= nil then
        return sourceCache[cacheKey] or nil
    end

    local checked = 0
    local maxChecks = 30
    local found = nil

    for k, c in pairs(ForeverAltsDB.characters) do
        if checked >= maxChecks then break end
        if type(c) == "table" and not c.ignored then
            local cKey = GetCharKeySafe(c, k)
            if cKey and cKey ~= altKey then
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
                            found = {
                                senderKey = cKey,
                                senderName = c.name or cKey,
                                classFile = c.classFile or c.class or "WARRIOR",
                                totalQty = pkg.totalQty,
                                items = pkg.items,
                            }
                            break
                        end
                    end
                    if found then break end
                end
            end
        end
    end

    sourceCache[cacheKey] = found or false
    return found
end
