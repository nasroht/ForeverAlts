# Changelog

All notable changes to **ForeverAlts** will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [2.0.5] - 2027-01-02

### Added
- **Role hover tooltips with `target_level` (`data.lua`, `ui.lua`, `tests/selftest.lua`)**: Added `ForeverAlts.ROLE_INFO`, `GetRoleDefaultTarget`, and `ShowRoleTooltip` and attached hover tooltips to role buttons in the Dossier popup (`btnSetCore`, `btnSetAlt`, `btnSetBank`, `btnUnset`) and the row right-click context menu (**Core**, **Alt**, **Bank Mule**). Tooltips explain how each role affects Plan Session, Smart Rotation, Consumables distribution, recipe-learning ties, and Bank overflow/exclusions, display the character's `target_level`, and note that trade-good mail follows stream checkboxes and profession skill.

### Changed
- **Core default target level `35` → `60` (`data.lua`, `core.lua`, `ui.lua`, `modules/professions.lua`, `tests/selftest.lua`)**: Updated `CORE` default target level to `60` across role assignment, tier cycling, rotation/priority scoring, profession milestones, UI labels, and Quick Guide help text.
- Thanks to **@manuelk89** on CurseForge for the feedback on clarifying character roles.

## [2.0.4] - 2027-01-02

### Fixed
- **Send Mail Auto-Fill button covering postage text (`ui/mailbox.lua`, `tests/selftest.lua`)**: Moved `ForeverAltsMailSplitBtn` (and its adjacent mode dropdown button) below `SendMailFrame` beside the Inbox/Send Mail tabs (`TOPRIGHT` → `BOTTOMRIGHT`, `-31, -3`) so the postage cost next to the `To` field stays readable.
- **Mailbox Mode menu screen clamping (`ui/mailbox.lua`)**: Added guarded `SetClampedToScreen(true)` on `ForeverAltsMailModeMenu` so the dropdown stays fully on screen when opening from the lower anchor. Added 2 regression assertions.
- Thanks to **@boktai1000** for [PR #5](https://github.com/nasroht/ForeverAlts/pull/5).

## [2.0.3] - 2027-01-02

### Added
- **Dedicated Edit Note modal (`ui.lua`)**: Added `ForeverAlts:ShowNoteDialog(char)` (`ForeverAltsNoteDialog`, `FULLSCREEN_DIALOG`, combat-safe, `UISpecialFrames` ESC support) with pre-filled note text, `Save`, `Clear`, `Cancel`, and `Enter`/`Esc` keyboard shortcuts.

### Fixed
- **`Edit note` button in Character Details (`ui.lua`, `tests/selftest.lua`)**: Replaced the broken write into the hidden v2.0 `cmdBar.promptBox` with the new `ForeverAltsNoteDialog` modal, supporting single- and two-part character names.
- **Top search bar `>` command filtering & feedback (`ui.lua`)**: `searchBox:OnTextChanged` now skips `SetFilter` for `>`-prefixed commands so the roster stays visible while typing, and `SetPromptFeedback` prints command confirmations/errors to chat when `cmdBar` is hidden.
- Thanks to **@user_lpvybnth44ce12dv** on CurseForge for reporting the notes issue.

## [2.0.2] - 2027-01-01

### Fixed
- **Character notes for two-part names (`data.lua`, `core.lua`, `ui.lua`)**: Resolve the longest matching character name before parsing note text, fixing reading, setting, and clearing notes through slash commands and the dashboard Edit Note prompt.
- **Dashboard Edit Note workflow (`ui.lua`)**: Prefill the prompt with the existing note and refresh the detail panel after submission.
- Added regression coverage for two-part names, slash and prompt submissions, clearing, and updated dashboard display.
- Thanks to **@user_lpvybnth44ce12dv** on CurseForge for reporting the notes issue.

## [2.0.1] - 2026-12-28

### Fixed
- **32-bit `GetTime()` rollover on multi-day trade cooldowns (`data.lua`, `tests/selftest.lua`)**: Unwrapped `startTime > GetTime() + 1` by subtracting `2^32 / 1000` (`4294967.296s`, ~49d 17h) and clamped remaining time to `[0, duration]`, fixing 48h `Transmute: Arcanite` cooldowns showing `~50d 19h` instead of `~1d 2h` after a reboot or rollover.
- **Self-healing corrupted cooldown timestamps & authoritative updates (`data.lua`)**: Discards implausible `> 14 day` readings and self-heals already-saved 50-day timestamps on the next login/scan, while allowing authoritative profession window reads (`C_TradeSkillUI` / `GetTradeSkillCooldown`) to replace earlier untrusted spell-cooldown reads. Added 4 regression assertions.
- Thanks to **@manuelk89** on CurseForge for reporting the `50d 19h` Transmute: Arcanite timer.

## [2.0.0] - 2026-12-27

### Added
- **Obsidian Gold Design System (`theme.lua`, `ui/routing_kit.lua`, `ui/gallery.lua`)**: Single authoritative token source powering 4 modern themes (`OBSIDIAN`, `MIDNIGHT`, `COLORBLIND`, `GRAPHITE`) with automatic legacy theme migration (`THEME_MIGRATION`), native WoW typography (`STANDARD_TEXT_FONT`, 4-step `12/14/16/19pt` scale), unified 4-step `UI Size` (`Compact 85%`, `Standard 100%`, `Large 115%`, `Extra Large 130%`), expanded `RoutingKit` components (`Row`, `Header`, `EmptyState`), and `/falts gallery`.
- **Modern App Shell (`ui/shell.lua`)**: Dual-purpose top search bar with `>` Command Palette + `Commands` popover, collapsible contextual right detail drawer, explicit Well Rested `R0–R5` perk picker (`Change` button — top badge & rested card are read-only), and `Features` folded into `Settings` (`[ General | Features ]`).
- **Unified Action Center (`ui/tabs_action_center.lua`)**: New default landing view aggregating capped rested XP (excluding Bank Alts), profession training with faction trainer locations, ready trade cooldowns, expiring mail, and active lockouts, plus an `"All clear"` empty state and friendly `"Welcome to ForeverAlts"` first-run state for 0–1 alt rosters.
- **Mail Routing Materials Grid (`ui/tabs_mail.lua`)**: Default Tab 7 view is now **`Material -> Goes to -> Why -> Change`**, with a 3-way `[ Materials | By Alt | How it works ]` switcher, collapsed excluded alts in `By Alt`, auxiliary stream resolution for Mage Scrolls / Cooking / First Aid, and the 9-gate diagram + item trace inside `How it works`.
- **Unified Split Mailbox Control (`ui/mailbox.lua`)**: Compact split button (`98×22` + `22×22` mode dropdown) on `SendMailFrame` replacing the three bracket buttons with one coherent switcher across **Materials** (`Auto-Fill`), **Consumables** (`Buffs`), and **Petty Cash** (`Top Up`), preserving Right-Click auto-send and Shift+Left-Click partial flushing.

### Changed
- **Clean Overview & Quieter Reference Tabs (`ui/tabs_overview.lua`, `ui.lua`)**: Next Session collapses to a 38px quiet strip when 0 alts are urgent, shows a single status pill per row (amber `Train <Prof>`, never red), hides zero-count and redundant single-faction filter chips, removes `[CITY]` and single-faction subline noise, excludes Bank Alts from the `Capped` chip, and simplifies `Professions` and `World & Locks`.
- **Bags & Consumables v2 (`ui/tabs_bags.lua`, `ui/tabs_consumables.lua`, `ui.lua`)**: Level-aware bag upgrade thresholds (`Lv 1–9` empty slots only, `Lv 10–29` `<10`, `Lv 30–49` `<12`, `Lv 50+` `<14`, Bank Alts exempt), clean purchased bank tabs + 1 `+ Next` placeholder, consolidated `Options [v]` header menu, shared waiting banner de-duplication (keeping `Find sources` and `Why?` visible on waiting cards across all 6 categories), and non-red 4-state `12pt`/`28px` Targets cells.
- **Permanent Redesign Cutover (`data.lua`, `ui/tabs_settings.lua`)**: Retired all 8 temporary UI rollout flags (`routingUiV2`, `designSystemV3`, `shellV3`, `overviewV3`, `actionCenterV3`, `mailV3`, `bagsConsV3`, `polishV3`) from `FEATURE_REGISTRY` so the v2.0.0 experience is always active. Functional routing, tooltip, tab-visibility, and automation preferences remain configurable.

### Fixed
- **Expanded Buff Food Recognition (`modules/potions.lua`)**: Added **Blood Sausage** (`3220`, Req Lv 5, `+3 Strength` + `+5% kill XP`) to `food_str` (lowering its min-level gate from `45` to `5`), **Spiced Wolf Meat** (`2680`) to `food_agi`, and Classic/Forever Well Fed foods (`724`, `1082`, `3727`, `12210`, `3729`, `17222`, `18045`) to `food_stam`.
- **`LIGHT -> GRAPHITE` Toggle Contrast (`ui/widgets.lua`)**: `IsLightThemeActive()` now derives light/dark mode strictly from the resolved theme's panel luminance instead of the raw `"LIGHT"` string, preventing inverted dark-on-dark toggle text for users migrating from the legacy Light theme.
- **Consumables Header Overlap & Stream Picker Tooltips (`ui.lua`, `ui/tabs_mail.lua`)**: Fixed `Auto-Send: ON` overlapping `Fill Mail (0)` in Targets view, kept `Find sources` accessible on all 6 categories when `sharedWait` hides redundant pills, and fixed `ForeverAltsMailStreamPicker` strata from `TOOLTIP` to `FULLSCREEN_DIALOG` so hover tooltips render in front.
- **Bug Fixes Across Overview & Action Center**: Fixed duplicate `"Low urgency"` overwrite on Next Session cards, phantom `World & Locks` ready cooldown count from `unlockedRaids`, inaccurate `98-Slot` bank tab header label, and removed unsupported Unicode glyphs (`▾`, `≈`, `✓`).

## [1.16.0] - 2026-12-27

### Added
- **Interactive Mail Route Map Editor (`ui/tabs_routing_map.lua`, `ui.lua`, `modules/route_explain.lua`)**: Tab 7 now opens on an interactive visual route map by default (`[ Map | List ]` switcher; classic table remains available under `List` or by turning off **New routing screens** in Features). Clicking any material stream or destination opens a pooled stream picker with pre-click engine-parity outcome badges (`PreviewStreamAssignment`), optional *"Also remove from other alts (N)"*, and *"Use profession default"*.
- **Consumables Meter Cards (`ui.lua`, `modules/route_explain.lua`)**: Tab 11's Act view now renders pooled alt cards with 2-column In-Bags / Incoming progress meters, expandable `+N more` family grids, a single primary `Fill mail (N stacks)` action, inline `Find sources`, `Why?` / `Map` route-map deep links, and a collapsible stocked-alts footer.
- **Shared Routing UI Kit & Plain-Language Copy (`ui/routing_kit.lua`, `theme.lua`, `ForeverAlts.toc`)**: Added `ForeverAlts.RoutingKit` (`Pool`, `Card`, `Pill`, `Meter`, `Button`, `ClassIcon`, pooled pixel-snapped wires), centralized `ForeverAlts.ROUTING_COPY`, and added distinct `ready` / `danger` tokens for the Colorblind theme.

### Fixed
- **Logged-In Bank Alt & Stream Owner Recognition (`modules/route_explain.lua`)**: `GetRouteMapMail` now recognizes when the currently logged-in character owns the Bank Alt or material stream role and displays `(You — stays in bags)` instead of false `"No bank alt configured"` / `"No one assigned"` warnings.
- **Obsidian Gold Theme RGB Completeness (`ui.lua`)**: Added missing RGB color tables (`accent`, `ready`, `pending`, `blocked`, `rowOdd`, `rowEven`, `rowHover`) to `THEMES["OBSIDIAN"]` and fallback guards in `GetTheme()`, fixing a Lua error when opening `ShowMailRouteDialog` under Obsidian Gold.
- **Route Map Layering, List Switching & Font Glyphs (`ui/tabs_routing_map.lua`, `ui.lua`, `data.lua`)**: Raised `ForeverAltsRouteMapFrame` to `FULLSCREEN_DIALOG` strata so `Why?` / `Map` opens cleanly in front of the main dashboard, hid `mailMapPanel` when toggling Tab 7 to `List`, widened Consumables card right-side clearance so meters never overlap `Why?`, and removed unsupported Unicode `✓` glyphs from Assigned Materials text.

## [1.15.2] - 2026-12-26

### Added
- **Seasonal Easter Bunny Ears (`media/easter_ears.tga`, `minimap.lua`)**: Added a fluffy bunny ears overlay peeking out from behind the minimap icon around Easter each year. Uses the Gregorian Computus algorithm (`GetEasterSunday`, `IsEasterEarsActive`) and displays automatically from 4 days before Easter Sunday through 2 days after (inclusive, 7 days total).

## [1.15.1] - 2026-12-26

### Added
- **Seasonal Minimap Santa Hat (`media/xmas_hat.tga`, `minimap.lua`)**: Added a small festive Santa hat overlay perched on top of the minimap icon that automatically appears from **December 20 through January 3** (inclusive) and hides outside that window (`IsXmasHatActive`, `UpdateMinimapSeasonalOverlay`).

## [1.15.0] - 2026-12-24

### Fixed
- **BoE Upgrade tooltips missing on bag items (`ui.lua`, `data.lua`)**: `ToggleAltCountTooltips(false)` (Settings → General "Alt Count Tooltips", `/fa tooltip`) also wrote the master `showInventoryTooltips = false`, which silently hid the BoE alt-upgrade, Who Needs Bag and Mail Router lines. `AddInventoryInfoToTooltip` also bailed out whenever alt counts and mail tags were both off. The master gate is no longer tied to alt counts, each line now honors only its own feature toggle, and a one-time `InitDB` repair re-opens the gate for affected SavedVariables (counts preference preserved). Regression test added.
- **Route Map trace (`modules/route_explain.lua`)**: `TraceMailItem` no longer guesses "kept in bags" when item info is not cached yet, accepts optional metadata with or without `equipLoc`, and Lockbox falls back to a Rogue by class.
- Thanks to **@Madlander** for reporting the missing BoE alt-upgrade tooltip.

### Added
- **Mail Route Dialog (`ui.lua`, `data.lua`)**: Cooking (Meat & Fish), First Aid (Bandage Cloth) and Mage Scrolls are now unified stream checkboxes; inline conflict / outranked-crafter warnings (`GetMailStreamTickWarnings`); collapsible Advanced Custom Keyword section with wipe confirmation.
- **Assigned Materials union (`data.lua`)**: `GetCharacterAssignedMaterialsUnion` shows explicit ticked streams plus auto-detected profession routes. Legacy supply-role keywords now match whole words only.
- **Consumables Act view (`ui.lua`, `modules/route_explain.lua`)**: Act / Targets mode toggle (Act default), priority transparency tooltip on the ALT (PRIORITY) header, and a deterministic lazy source finder (`FindConsumableSourcesFor`: best sender + up to 2 alternatives).
- **Route Map Mail view (`ui/tabs_routing_map.lua`)**: Gate 6 fans out into per-stream rows with health colors and markers, stream tooltips and pin lines, and a "no Bank overflow alt" banner.

## [1.14.2] - 2026-12-23

### Fixed
- **Alchemy Transmute cooldowns not tracked (`data.lua`, `core.lua`)**: `CollectTradeCooldowns` only used the legacy `GetNumTradeSkills` / `GetTradeSkillCooldown` API and silently recorded nothing when it was unavailable. Cooldowns are now read from three sources: known cooldown spells (`C_Spell.GetSpellCooldown` / `GetSpellCooldown`, gated by `IsPlayerSpell`, so tracking works without opening the profession window), modern `C_TradeSkillUI` recipe cooldowns, and the legacy API as a fallback.
- **Ready cooldowns never recorded**: Ready recipes return `nil` (not `0`), so a Transmute that was off cooldown was never stored. `nil` is now treated as ready for known cooldown recipes.
- **Shared Transmute cooldown**: All `Transmute: X` recipes are stored under one `Transmute` key (`Xm` pill) instead of one entry per recipe; older per-recipe entries are migrated automatically.
- **Refresh after crafting**: Added `TRADE_SKILL_LIST_UPDATE`, `TRADE_SKILL_DATA_SOURCE_CHANGED`, `TRADE_SKILL_ITEM_CRAFTED_RESULT`, and player `UNIT_SPELLCAST_SUCCEEDED` (cooldown spells only) triggers for a lightweight, debounced cooldown-only rescan.
- Thanks to **@manuelk89** for reporting the missing Transmute cooldown.

## [1.14.1] - 2026-12-23

### Fixed
- **False `[Bank ?]` after bag-only crafting (`core.lua`)**: Removed the `TRADE_SKILL_ITEM_CRAFTED_RESULT` handler that marked the bank stale whenever the bank was closed. Crafting cannot consume bank materials.
- **Bank staleness cleared without a bank visit (`data.lua`)**: `CollectCurrentCharacter` snapshots (e.g. on `UPDATE_EXHAUSTION`) rebuilt the character record without `inventoryFreshness` / `inventoryContainers`, so real staleness vanished and a later bags-only scan re-initialized the bank as fresh. Both fields are now preserved; regression tests added.
- Thanks to **@Raelea** for the report and root-cause diagnosis.

## [1.14.0] - 2026-12-22

### Added
- **Route Map Viewer (`modules/route_explain.lua`, `ui/tabs_routing_map.lua`, `core.lua`, `ForeverAlts.toc`)**: Added a read-only, lazy-built diagnostic window opened with `/falts routemap [mail|cons|trace <itemID or link>|off]` (alias `/falts map`):
  - **Mail View**: Live 9-gate Mail routing ladder with bag item counts and trace highlighting, single-item tracer (`/falts routemap trace <itemID or link>`), and a **By Stream** claimant & warning table flagging `NO_CLAIMANT`, `BANK_MISSING`, `CONFLICT_EXPLICIT`, `EXPLICIT_OVER_PROFESSION`, `HIDDEN_AUTO`, and `LEGACY_OVERCLAIM`.
  - **Consumables View**: Category tabs (shortened **`Imbues`** label to fit cleanly), session-only **`Plan as`** sender simulator with explanatory tooltip, Act list with verbatim waiting causes and lazy **`Find sources`** lookup, quantity-scaled pooled texture flow diagram, and next-sender hint footer.

### Fixed
- **Overview Rested XP Ring Alignment (`ui.lua`)**: Updated the Overview `gaugeRest` circular gauge readout to display **`% of Cap`** (matching its filled arc and Tab 3's Rested XP Monitor instead of `% of level`), and reordered the hover tooltip to lead with `% of cap` alongside `% of level`.

## [1.13.1] - 2026-12-22

### Changed
- **Custom Obsidian & Gold `FA` Minimap Icon (`media/minimap_icon.tga`, `minimap.lua`, `ForeverAlts.toc`)**: Replaced the generic Blizzard book icon (`INV_Misc_Book_09`, which collided with the Dungeon Journal icon in minimap drawers) with a custom 64×64 uncompressed 32-bit BGRA obsidian-and-gold `FA` emblem wired into `CreateMinimapButton()`, `InitLDB()`, and `IconTexture`.

## [1.13.0] - 2026-12-22

### Added
- **Obsidian Gold (Spacious) Theme (`ui.lua`, `ui/tabs_settings.lua`, `data.lua`, `core.lua`)**: Promoted the warm obsidian & gold spacious layout theme (`OBSIDIAN`) to a full selectable option in **Settings → Color Themes**, `CycleTheme()`, prompt autocomplete, and `/falts theme obsidian` (with `/falts blizzui [on|off]` kept as a shortcut). Selecting `OBSIDIAN` automatically enables the spacious row spacing (`IsBlizzUiPreviewEnabled()`). Thanks to **Raza** from the guild **Has-Epix** for testing the theme layout!
- **Native Blizzard Settings Entry (`ui/tabs_settings.lua`, `core.lua`)**: Added idempotent `RegisterBlizzardSettingsPanel()` under **Options → AddOns → ForeverAlts** with `InCombatLockdown()`-guarded launcher buttons for Dashboard, Features, and Settings, plus legacy `InterfaceOptions_AddCategory` fallback.
- **Shared Styling & Pooled UI Primitives (`theme.lua`, `ui/widgets.lua`)**: Added `TEMPLATE_SPECS`, `GetPixelScale`, `PixelSnap`, `ApplyTemplate`, `AttachTooltip`, shared widgets (`CreateSectionHeader`, `CreateToggleSwitch`, `CreateScrollArea`, `CreateActionButton`), and pooled `RenderFeatureSchema`.

### Changed
- **Modular Architecture Extraction**: Extracted `modules/professions.lua`, `modules/bags_routing.lua`, `modules/mail_router.lua`, `ui/tabs_bags.lua`, and `ui/tabs_settings.lua` from `data.lua` and `ui.lua` (preserving all existing APIs, compatibility aliases, and unconditional routing guards).

### Fixed
- **Phase 5 Hardening (`modules/mail_router.lua`, `data.lua`, `ui.lua`, `core.lua`, `ui/tabs_settings.lua`)**: Fixed global `GetItemInfo` / `GetItemInfoInstant` fallback arity so `self` is never passed as argument #1; added nil-guards to all remaining popup/context-menu `:SetBackdropColor` / `:SetBackdropBorderColor` pairs; removed dead branch in `SaveRole` and duplicate `THEME_MAP` fallback in `core.lua`; added `GameTooltip` method nil-guards and word-wrap on the Consumables Settings tooltip.

## [1.12.4] - 2026-12-22

### Fixed
- **Black Minimap Button (`minimap.lua`)**: Added a proper `.icon` `ARTWORK` texture (FileDataID `133741` / `INV_Misc_Book_09` with `SetTexCoord(0.08, 0.92, 0.08, 0.92)`), switched minimap button layers to standard Blizzard FileDataIDs (`136467` background with `.background` alias, `136430` tracking border, `136477` zoom highlight), removed the legacy `[A]` FontString, and stopped tinting `bg` near-black with `t.bg` in `CreateMinimapButton()` and `UpdateMinimapTheme()`. Thanks to Raza from the guild Has-Epix for reporting this!

## [1.12.3] - 2026-12-22

### Fixed
- **Saved UI Scale Sanitization (`data.lua`, `ui.lua`)**: Added `ForeverAlts:NormalizeScale(scale)` and applied it in `InitDB()`, `CreateModernMainFrame()`, `SetScale()`, and `CycleScale()`. Automatically converts percentage values (e.g. `100` written by a colliding SavedVariables file) to multiplier form (`1.0x`), replaces invalid/`NaN`/`inf` values with `1.0`, and clamps to `0.7–1.8`, preventing `Texture:SetTexCoord(): TexCoord out of range` crashes inside `Toggle()`. Thanks to Raza from the guild Has-Epix for reporting and beta-testing this fix!

## [1.12.2] - 2026-12-22

### Fixed & Improved
- **Verified All 12 WoW Forever Profession Trainer Locations (`data.lua`)**: Updated `PROFESSION_TRAINER_LOCATIONS` across Journeyman, Expert, and Artisan for both Alliance and Horde with exact NPC names, zones, coordinates, books, and quests cross-checked against 2+ sources (Wowhead, Icy Veins, Mobalytics, Method, WarcraftMaps, OutOfGames, BuyBoost, RankedBoost).

## [1.12.1] - 2026-12-22

### Fixed
- **WoW Forever Alchemy Trainer Locations (`data.lua`)**: Updated Expert & Artisan Alchemy tooltips with accurate NPC names and coordinates (Alliance Expert: Ainethil in Darnassus `54.9, 24.0` or Dalaran `18.6, 62.4`; Horde Expert: Doctor Herbert Halsey in Undercity `47.8, 73.3`; Artisan: Kylanna Windwhisper `32.6, 43.8` / Rogvar `48.5, 55.8` / Shurome in Felwood `51.4, 82.0`).

## [1.12.0] - 2026-12-22

### Added
- **Faction-Aware Profession Trainer Tooltips (`data.lua`, `ui.lua`, Tab 4)**:
  - Added `PROFESSION_TRAINER_LOCATIONS` and `ForeverAlts:GetProfessionTrainerLocations(profName, nextRankTitle, faction)` covering all 12 professions (Alchemy, Blacksmithing, Enchanting, Engineering, Herbalism, Leatherworking, Mining, Skinning, Tailoring, Cooking, First Aid, Fishing) across Journeyman, Expert, and Artisan for both Alliance and Horde.
  - Added `ForeverAlts:ShowProfessionsTooltip(owner, char)` wired into Tab 4 row hover (`OnEnter`), showing `rank / maxRank`, status (`[MAX]`, `[TRAIN NOW]`, `[Req Lv X]`, `[Cap Soon]`), and the exact city/town trainer location(s) when capped or within 10 skill points.

## [1.11.1] - 2026-12-22

### Changed
- **Cleaner Settings & Features Header (`ui.lua`)**: Removed the redundant top-right `General` and `Features` switcher buttons inside the Settings/Features panel since both pages now have dedicated buttons in the left sidebar.

## [1.11.0] - 2026-12-22

### Added & Improved
- **Features Toggle Page (Sidebar Button Above Settings)**:
  - Added declarative `ForeverAlts.FEATURE_REGISTRY`, `IsFeatureEnabled()`, and `SetFeatureEnabled()` covering 22 toggles grouped into **Mail & Automation**, **Tooltips & World UI**, and **Dashboard Tabs & Alerts**.
  - Added dedicated **`Features`** button (`tabId = 12`) directly above **`Settings`** (`tabId = 8`) in the left sidebar, opening a scrollable page of ON/OFF pill sliders with parent/child dependency dimming (`mailRouter` → mail rules) that preserves saved preferences.
  - Wired `ApplyFeatureVisibility()` to show/hide sidebar tabs cleanly and redirect to Tab 1 (`Overview`) when the active tab is disabled; kept passive data collection and the `IsTrackedConsumable` / `IsTrackedPotion` buff-food guard unconditionally active.
  - Added independent `showWhoNeedsBagTooltips` and `showBoeUpgradeTooltips` toggles, and unified `consumablesAutoSend` directly with `ForeverAltsDB.potions.enabled`.
- **Settings Mouseover Tooltips & Skill 300 Clarity**:
  - Added `AttachSettingsTooltip()` across every button in **Settings (General)** and every row on **Features**, clarifying **`Overflow Maxed Crafters (Skill 300)`** (`300/300` Artisan max skill).
  - Documented the standing Settings tooltips rule in `AGENTS.md`.
- **Hidden Experimental UI Preview Flag**:
  - Added `"OBSIDIAN"` warm-charcoal & gold palette (`theme.lua`) and hidden `/falts blizzui [on|off]` toggle (`data.lua`, `core.lua`, `ui.lua`, off by default) for opt-in local/friend testing with spacious row heights (`56px` Features, `62px` Bags & Bank) and automatic previous-theme restore.

## [1.10.0] - 2026-12-21

Thanks to **Raza** (guild **has-epix**) for suggesting a clearer, more user-friendly bag upgrade routing workflow!

### Added & Improved
- **Who Needs Bag (Renamed & Upgraded Bag Routing UX)**:
  - Renamed *"Smart Bag Auto-Routing"* to **"Who Needs Bag"** across the UI, tooltips, `WHATS_NEW`, and documentation.
  - Added `ForeverAlts:GetWhoNeedsBagList(sizeOrBagInfo, opts)`, `ForeverAlts:GetPendingBagTransitSummary(char)`, `ForeverAlts:AddWhoNeedsBagInfoToTooltip(...)`, and `ForeverAlts:PrintWhoNeedsBag(arg)`.
  - **Clearer Bag Tooltips**: Fixed tooltip hook to pass `itemLink` to `GetMaterialDestination` and avoid duplicate bag lines; hovering an unbound tradeable bag now shows `Keep for: You (X->Y) — held by Auto-Fill` when it upgrades your current character, `Send to: Alt (empty slot · +N more)` with runner-ups, or `Bank Sale` when every alt already has that size.
  - **Bags & Bank Tab (Tab 10)**: Added **`Needs Bags`** filter chip (empty + small `<10` bags), **`+N mail`** in-transit indicator on rows with `pendingBagsInTransit`, and a live bottom-bar **`Who Needs Bag (10-slot)`** priority summary when no slot is selected.
  - **Slash Command & Cohort Priority**: Added `/falts whoneedsbag [size]` (aliases `/falts bagneed`, `/falts bagneeds`, `/falts needbag`) and optional `/falts whoneedsbag cohort [on|off]` (`IsBagPreferCohortEnabled` / `ToggleBagPreferCohort`) to prioritize `CORE > RESERVE > BANK` over character level.

## [1.9.1] - 2026-12-21

### Fixed
- **Bound Gear Mail Safety (`data.lua`)**: Added `ForeverAlts:IsBagSlotBound(bagID, slot, itemID, itemLink)` checking `C_Container.GetContainerItemInfo.isBound`, `C_Item.IsBound(ItemLocation:CreateFromBagAndSlot(...))`, and a reentrancy-guarded tooltip fallback (`Soulbound`, `Binds when picked up`, `Bind on pickup`, `Account bound`, `Warbound`, `Binds to Battle.net/Blizzard account`, `Seelengebunden`, `Lié`). Wired into `GetMaterialDestination` and `GetMailReadySummary` so previously equipped BoE (`bindType == 2`) gear and other instance-bound items are never routed or attached to Send Mail.

## [1.9.0] - 2026-12-20

### Added
- **BoE Alt Upgrade Tooltip & Mail Routing (`modules/boe_upgrades.lua`)**:
  - Scans equipped gear snapshots (slots `1–18`, excluding Shirt `4` and Tabard `19`) on login/collection and invalidates cache on `PLAYER_EQUIPMENT_CHANGED`; preserves existing gear on transient empty API reads.
  - Compares Green+ BoE (`bindType == 2`, `quality >= 2`) **item level** against the weakest matching slot (handles dual Rings, Trinkets, and dual-wield 1H weapons) after lightweight class/armor/weapon and obvious primary-stat mismatch filters (no stat weighting — players verify stats on the receiving alt).
  - Supports **Now** and **Future** upgrades (e.g., Lv 40 Plate for a Lv 36 Warrior), excludes Fishing Poles, BoP, White gear, cross-faction/ruleset/Self-Found, and unscanned alts safely, and tracks `pendingGearInTransit` per slot until looted/expired.
  - Adds compact tooltip upgrade lines (`▲` Now, `◷` Future `req Lv`, and `■ You — held by Auto-Fill` when held for the current character) and routes upgrades in `GetMaterialDestination` before falling back to Bank Alt / Disenchanting.
  - Added `/falts boeupgrades [on|off]` toggle (`boeupgrade`, `boeroute` aliases).

### Fixed & Improved
- **2H Weapon Off-Hand Guard**: When slot `16` holds an `INVTYPE_2HWEAPON`, slot `17` now uses the 2H weapon's `iLvl` instead of `0` so shields/off-hands are never falsely held or flagged as upgrades over a 2H weapon.
- **Seamless `[ AUTO-FILL ]` ↔ `[ BUFFS ]` Switching**: Clicking between `[ AUTO-FILL ]` and `[ BUFFS ]` in the same open mailbox automatically clears the previous addon-created draft (`ClearSendMailAttachments`) while keeping manual attachments and manually edited recipients protected.
- **Two-Pass Step-Down Consumable Reserve (`modules/potions.lua`)**: Protects in-range usable ranks first, and only falls back to highest drinkable outgrown ranks if the sender is still short of their reserve — preventing senders with no higher potions from dropping below their target.

## [1.8.0] - 2026-12-20

### Added
- **Consumables & Buffs Router (`modules/potions.lua`, Tab 11)**:
  - Added 6-category routing via `/falts consumables` (`/falts potions` / `/falts 11`): **Potions**, **Elixirs**, **Flasks**, **Stat Scrolls**, **Buff Food**, and **Weapon Imbues** with class-smart defaults, kit size presets (`Light` / `Standard` / `Heavy`), per-character targets (`0–60`) with `[-]`/`[+]` steppers, and per-character category toggles.
  - Added **Usable-Only Step-Down Reserve** (outgrown ranks never count toward sender reserve and are routed/liquidated cleanly), configurable **Restock Trigger** (default `50%` or deficit `>= 3`), and **lowest stock/target ratio priority** with faction/ruleset/Self-Found isolation.
  - Added exact two-step `SplitContainerItem` mailbox auto-fill, immediate send deduction, stale-cache live-bag failsafe, `pendingPotionsInTransit` inbox reconciliation, and `GetMaterialDestination` handoff so tracked consumables route exclusively through Tab 11.
  - Added scrollable list widgets and resizable window persistence in `ui.lua` and `core.lua`, and updated `README.md` documentation.

### Changed & Tested
- Updated `tests/stub.lua` and `tests/selftest.lua` with full Consumables/Potions coverage (31/31 methods), usable-only step-down & ratio-priority invariants, plus block `47` coverage for `theme.lua` (`Hex`), `minimap.lua` (`ToggleMinimap`, `UpdateMinimapPosition`, `UpdateMinimapTheme`, `InitLDB`), and `ui.lua` utility helpers.
- Removed the unused empty `CheckMailExpiryAlert` backward-compatibility stub from `data.lua`.
- Updated `modules/potions.lua` header/catalog comments to reflect all 6 consumable categories.

## [1.7.4] - 2026-12-18

### Fixed & Improved
- **Next-Frame Dirty-Container Inventory & Bank Engine (Credit: `@Raelea`, inspired by MIT-licensed [Syndicator](https://github.com/svetlocrno/Syndicator) & [BetterBags](https://github.com/Cidan/BetterBags))**:
  - Replaced the `0.5s` inventory scan timer (`core.lua`) with a generation-guarded **next-frame `OnUpdate`/frame-tick coalescer** tracking `dirtyBags[bagID]` and `dirtyBank[bagID]` separately, eliminating the <500ms rapid open-deposit-close race where `BANKFRAME_CLOSED` cancelled pending bank scans or triggered closed-bank wipes.
  - Enforced a strict `isBankOpen` gate on `PLAYERBANKSLOTS_CHANGED`, `PLAYERBANKBAGSLOTS_CHANGED`, and `BANK_TABS_CHANGED` (plus dynamic `Enum.BagIndex.CharacterBankTab_*` discovery and `C_Bank.CanViewBank` + `totalBankSlots > 0` readiness checks in `data.lua`), completely ignoring spurious login, `/reload`, and zone-transition bank events.
  - Added **Loading-Screen & Logout Hold** (`LOADING_SCREEN_ENABLED` / `PLAYER_LEAVING_WORLD` / `PLAYER_LOGOUT` -> released on `LOADING_SCREEN_DISABLED` / `PLAYER_ENTERING_WORLD`) so mid-transition partial/empty container reads never overwrite saved bag or bank data.
  - Added per-container caching (`char.inventoryContainers`) and explicit freshness tracking (`char.inventoryFreshness`, `MarkInventoryUncertain`, `[Bags ?]` / `[Bank ?]` tooltip indicators on `TRADE_SKILL_ITEM_CRAFTED_RESULT` while bank is closed or failed scans, and diagnostics reporting in `/falts diagnostics`).
  - Synced `Bags & Bank` metadata only against confirmed `wasBankScanned` outcomes so failed bank reads never zero out `bankTabs` or `bankScanned`.

## [1.7.3] - 2026-12-17

### Fixed
- **First Aid Strictly Raw Bandage Cloth (`fcf4f02`)**: Replaced the `isTailoringSupply` blacklist fallback with strict `FIRST_AID_CLOTH_IDS` / `FIRST_AID_CLOTH_NAMES` allowlists and `TAILORING_BOLT_IDS` in `data.lua`, ensuring `FA: ON` alts only receive raw bandage cloth (+ First Aid manuals). `Bolt of Linen Cloth`, `Bolt of Woolen Cloth`, `Bolt of Silk Cloth`, `Bolt of Mageweave`, `Bolt of Runecloth`, `Spider's Silk`, `Felcloth`, `Mooncloth`, and vendor threads/dyes/bleach no longer fall back to First Aid and remain in your Tailor's bags when no other Tailor exists (covered in `tests/selftest.lua` block `43`).
- **Shift+Left-Click Partial Stack Append (`49f0296`)**: Updated `FillSendMailNextBatch` (`data.lua`) so holding Shift and clicking `[ AUTO-FILL ]` while an alt is already loaded checks for newly unlocked partial gathering stacks (`not IsContainerSlotLocked`) and appends them into the remaining free Send Mail slots instead of exiting early with `"Only <Alt> has mail-ready items"` (covered in `tests/selftest.lua` block `46j`).

## [1.7.2] - 2026-12-17

### Added
- **Auto-Fill Recipient Cycling**: Clicking `[ AUTO-FILL ]` or running `/fillmail` repeatedly before sending now clears the previously auto-filled attachments back into bags (`ClearSendMailAttachments`) and advances to the next alt in the mail queue with a `[n/total]` progress message (`ui.lua`, `core.lua`, `data.lua`).
  - Added `allowCycle` and `activeMailAutoFillRecipient` tracking so explicit user clicks cycle cleanly while automatic `MAIL_SEND_SUCCESS` timers keep `allowCycle = false` and refuse to overwrite loaded mail.
  - Protects manually edited recipients (refusing to clear if the `To:` field no longer matches `activeMailAutoFillRecipient`) and never mixes items across recipients.
  - Added block `46i` unit tests in `tests/selftest.lua` covering simulated multi-alt cycling, live attachment clearing without mixing, `allowCycle = false` safety, and manual-recipient protection; added `ClearSendMail` to `.luacheckrc` and `tests/stub.lua`.

## [1.7.1] - 2026-12-17

### Fixed
- **Duplicate Bag Auto-Fill & Pre-Send Capture**: Fixed an issue where `autoFillMailOnSend` could queue extra bags to an alt (such as sending 4 bags when an alt only needed 2):
  - Removed `MAIL_SUCCESS` from outgoing mail confirmation/auto-fill handling (`core.lua`), leaving `MAIL_SEND_SUCCESS` with `mailAutoFillTimerPending` timer coalescing.
  - Added `SendMailMailButton` `PreClick` and `SendMail` hooks calling `CaptureOutgoingBagMailDraft()` using `GetSendMailItemLink` / `GetSendMailItem` so sent bags are recorded in `pendingBagsInTransit` even if `activeBagMailDraft` was cleared before clicking Send.
  - Added `HasAnySendMailAttachment()` guard to `FillSendMailNextBatch()` to refuse overwriting an already-populated Send Mail window and preserve `activeBagMailDraft` when 0 items attach, updated `CreateVirtualBagStates()` to reflect currently staged Send Mail bag attachments, and filtered `isLocked` container slots out of `GetMailReadySummary()`.
  - Added block `46h` regression tests in `tests/selftest.lua` covering double-fill refusal, draft preservation, locked-slot skipping, and `CaptureOutgoingBagMailDraft` pre-send fallback.

## [1.7.0] - 2026-12-17

### Added
- **Smart Bag Auto-Routing**: Automatically detects loose tradeable bags in your inventory (`GetBagItemInfo`, `ParseBagTooltipMeta` with `(%d+)[%s%-]+[Ss]lot`) and routes them to same-faction/realm alts via `[ AUTO-FILL ]` (`ResolveBagDestination`):
  - **Self-Upgrade Guard**: Never auto-mails a bag if it fills an empty slot or is a slot-count upgrade for the currently logged-in character (personal, reagent, bank bag slots, or eligible specialty bag).
  - **Priority Routing**: Sends loose bags first to the highest-level alt missing a personal bag slot, then to the highest-level alt needing a personal bag slot upgrade, then to alts missing or upgrading reagent/bank bag slots, then specialty bags to eligible alts missing them, and finally falls back to your designated Bank Alt for sale.
  - **Largest-First Splitting & In-Transit Tracking**: Splits multiple carried bags across needy alts without exceeding any recipient's usable slots, exempts alt upgrade routes from the sell-vs-mail profit guard, tracks `pendingBagsInTransit` via `ConfirmSentBagMail` until cleared by `ScanMailInbox`, and refreshes mail routing immediately on `PLAYER_EQUIPMENT_CHANGED`, `MAIL_SHOW`, and `MAIL_INBOX_UPDATE`.
  - **Unit Tests**: Added test block `46` (`46a`–`46g`) covering missing/upgrade priority, multi-bag splitting, self-upgrade guard, bank/reagent/specialty bags, excluded stream handling, tooltip parsing, in-transit tracking, and soulbound guards.

## [1.6.1] - 2026-12-17

### Fixed
- **Keyboard Pass-Through While Window Open**: Enabled `SetPropagateKeyboardInput(true)` by default on `ForeverAltsMainFrame` (and in `OnShow`, `OnHide`, `OnKeyUp`, focused edit boxes, and unhandled keys) so movement (`W`/`A`/`S`/`D`, `Space`) and outside keybinds work normally while ForeverAlts is open. Handled `ESCAPE`, `UP`/`DOWN`, and compact-mode `ENTER` keys are still consumed cleanly outside `InCombatLockdown()`.
- **0%-Rested `CORE` Alts Recommended in Next Session**: Replaced the unconditional flat `+25,000` `CORE` bonus in `CalculateRotationScore()` with rested-cap-progress urgency (`capProgress * 100,000`) plus a proportional `+15%` `CORE` boost applied only once an alt has `>= 5%` rested XP, and filtered `< 1%` rested alts out of `GetNextAltsPriority()` so `0%`-rested `CORE` characters never jump ahead of rested alts.

## [1.6.0] - 2026-12-17

Thanks to **`@matthewhively`** ([GitHub #2](https://github.com/nasroht/ForeverAlts/issues/2)) and **`@wolrac`** (CurseForge) for the bug reports and feature requests included in this release!

### Added
- **Overview 30-Second Login Action Nudges**:
  - **Resting / City-Park Sanity Check (`CITY` · `INN` · `WILD!`)**: `GetRestParkStatus()` checks authoritative rest state (`IsResting()` / clean logout state) before distinguishing major capital cities (`CITY`) from taverns (`INN`) or misparked outdoor logouts (`WILD!` even near inns like Dolanaar). Displayed on Overview rows, the Detail Panel, and `World & Locks` / Rested table view (`FmtRestLoc`).
  - **Mail Expiry & Outgoing Sent-Mail Nudges**: `ScanMailInbox()` + `RecordOutgoingMailToAlt()` track both scanned mailbox timers and outgoing mail sent to same-ruleset alts (30-day countdown cleared on mailbox check, configurable `trackSentMail`) and display urgent/warning pills (`[MAIL! 3 · 4d]`, `[MAIL 1 · 9d]`) on Overview rows and login digests.
  - **Profession Cap & Legacy Point Proximity Warnings**: `GetProfessionMilestoneInfo()` and `GetCharacterProfessionWarnings()` warn within 10 skill points of training walls (`75/150/225`) and `150/225/300` Legacy Point milestones (`[TRAIN!]`, `[CAP]`, `[LP]`) on Overview rows and Tab 4 (`[CAP SOON]`, `[LP SOON]`).
  - **Passive Gold Cooldowns on Overview**: Displays ready & ticking Alchemy/Tailoring cooldowns (`[Xm READY]`, `[Moon READY]`, `[Xm 14h]`) directly alongside Rested XP and in the `NEXT SESSION` badge.
- **Hide Any Alt & `Show / Hide Hidden` Button (`@matthewhively`, #2)**: Hide/unhide any alt via right-click context menu, the Detail Panel `Hide` button, or `/falts hide` (`/falts hidden`), plus a **`Show Hidden (N)` / `Hide Hidden (N)`** toggle button in the Overview controls bar. Hidden alts stay excluded from Overview & `Next Session` while still tracking bags, gold, and mail on login.
- **Ruleset Separation (`@wolrac`)**: Added `GetCharacterRuleset()`, `SetCharacterRuleset()`, and an Overview Ruleset filter button (`/falts ruleset [filter|alt mode]`). Mail Routing & Petty Cash Top-Ups are isolated per Ruleset (`NORMAL`, `PVP`, `RP`, `RPPVP`, `HARDCORE`) and block Self-Found alts, while Legacy Points (`CalculateAccountLP`) track separately per Ruleset.

### Changed
- **Bank Alt Rested XP Suppression (`@matthewhively`, #2)**: Characters flagged `tier == "BANK"` (or `ignoreRested == true`) now render a muted `---` rested circle and `"Bank Alt"` status on Overview instead of a capped warning ring, and are excluded from `Next Session` and rested alert totals.

## [1.5.2] - 2026-12-17

### Fixed
- **Sidebar Badge Contrast & Dynamic Width (`Bags & Bank` / `World & Locks`)**: Replaced the solid-amber/dark-text warning badge style (whose black `OUTLINE` smeared small counts into an unreadable dark blob) with a translucent amber pill, bright `warn` text, and `12px` monospace outlined font matching `Overview` and `Mail Routing`. Also added dynamic badge width sizing in `Render()` and right-edge label clamping so 2–3+ digit counts (e.g., total empty bag slots across alts) render crisply without clipping or overlapping the menu label.

## [1.5.1] - 2026-12-17

### Fixed
- **Character Detail Drawer Text Overflow**: Bounded `MAIL & SUPPLY STREAM` (`mailCard.stream`) to the card's width with 2-line word wrapping (`13px` font, `SetMaxLines(2)`), left-aligned `mailCard.pending` cleanly underneath, and increased `mailCard` height (`114px`) for clear spacing above the bottom action buttons. Also added right-edge bounds and wrapping/truncation guards across the detail header (`detailName`/`detailSub`), `LOCATION & STATUS`, `PROFESSIONS & COOLDOWNS`, `SAVED INSTANCES & LOCKOUTS`, and the mail stream tooltip.

## [1.5.0] - 2026-12-17

### Added
- **Bags & Bank Tab (`Tab 10`, `/falts bags` / `/falts 10`)**: Added a dedicated sidebar menu item placed directly after **Mail Routing** and above **Settings**, displaying every tracked character with visual square slots for both equipped bags (`BP + 4 Bags + Reagent`) and bank storage labeled with each bag's slot size and color-coded by capacity tier (`Empty`, `6-8`, `10-12`, `14+`).
- **Interactive Bank Mode Switcher**: Toggle live between **Bank Bag Slots** (`Base Vault + B1..B6`) and **Bank Tabs (98-slot)** (`T1..T9`), plus one-click switching on alts scanned under the alternate mode.
- **KPI Strip, Filters, Sorting & Slot Inspector**: Added roster totals (`Total Carried Slots`, `Total Bank Slots`, `Empty Bag Slots`, `Smallest Equipped Bag`), filter chips (`All Alts`, `Empty Slots`, `Small Bags (<10)`, `Bank Unscanned`), multi-mode sorting (`Smallest Bags`, `Most Empty`, `Capacity`, `Level`, `Name`), sidebar empty-slot badge counter, and a bottom slot inspector bar with bag tooltips and upgrade hints.
- **Bag & Bank Metadata Scanner**: Added `CollectBagMetadata()`, `GetNumFreeContainerSlots()`, `GetContainerBagInfo()`, `GetCharacterBagSummary()`, and `GetRosterBagMetrics()`, wired into inventory scans plus `PLAYERBANKBAGSLOTS_CHANGED` and `BANK_TABS_CHANGED` events.

### Fixed
- **WoW Forever Keyring (`-1`), Reagent Bag (`5`) & Quick-Close Bank Guards**: Updated `CollectBagMetadata()` to skip the classic bank-bag fallback when `C_Bank` Character Bank Tabs are active or when `BANK_CONTAINER` matches `Enum.BagIndex.Keyring` (`-1`), resolve classic bank bag fallbacks past `lastBag` (avoiding Reagent Bag `5`), and preserve existing `bankTabs` / `bankBags` on 0-slot mid-close reads.

## [1.4.6] - 2026-12-17

### Fixed
- **First Aid Cloth Fallback Excludes Vendor Threads & Dyes**: In `GetMaterialDestination`, vendor tailoring supplies (Coarse/Fine/Silken/Heavy Silken/Rune/Eternium Thread, Bleach, and vendor dyes) under `Trade Goods -> Cloth` (`classID == 7, subclassID == 5`) now only route to a Tailoring/Cloth recipient and no longer fall back to `FA: ON` (First Aid) alts or Bank Mules when no Tailor recipient is available. Actual cloth (Linen, Wool, Silk, Mageweave, Runecloth, etc.) continues routing to Tailoring first and falling back to First Aid.

## [1.4.5] - 2026-12-17

### Changed
- **Petty Cash Top-Up 10% Hysteresis Threshold (`altGoldTriggerPct`)**: Same-faction alts are now topped all the way up to your target `X`, and are not nagged again until their effective gold (`on-hand + pendingGoldInTransit`) drops to `<= 10%` of `X` (configurable `1–100%`). Updated the `[ TOP UP (N) ]` tooltip to display both the active trigger threshold and target `X`.

### Added
- **Gold/Silver & Threshold Slash Syntax**: `/falts topup <Xg|Xs|pct N|fill|off>` now supports gold targets (e.g. `/falts topup 2g`, `/falts topup 1.5g`), silver targets (`50s` or bare `75`), and trigger percentage (`pct 15` / `threshold 15`), with expanded unit tests covering the 10% boundary and gold/silver parsing.

## [1.4.4] - 2026-12-16

### Added
- **Auto-Sync Chat Layout to All Alts**: Designate a master character (Settings → `[ CHAT LAYOUT CLONER ]` or `/falts syncchat <character_name>`) to automatically apply its chat windows, tabs, font sizes, colors, message groups, channels, and positions to every alt upon login via WoW's live Lua API (persisting through server-side `chat-cache.txt` sync). Includes change-signature detection when editing the master character, safe `InCombatLockdown()` deferral until `PLAYER_REGEN_ENABLED`, a `[ Re-Sync All Alts ]` button (`/falts syncchat now`), and `/falts syncchat off`.
- **Smart Full-Stack Gathering Mail (`mailFullStacksOnly`, ON by default)**: Holds partial Common/White (`quality <= 1`) stacks of Leather, Herbs, and Ore & Stone until full stacks to minimize 30c-per-slot postage, while Uncommon+ (`quality >= 2`) rare materials and Cloth continue mailing immediately. Toggle in the Tab 7 banner or `/falts fullstacks [on|off]`, and **Shift + Left-Click** `[ AUTO-FILL ]` anytime to flush profitable partials (e.g. when leaving a zone).
- **Postage Profit Guard (`mailProfitGuard`, ON by default)**: Never mails any stack whose total vendor value (`sellPrice * count`) is `<= 30c` (1 attachment slot postage), even when Shift-flushing, while exempting zero-vendor-price valuable items (Enchanting mats, Lockboxes, Mage Scrolls) and Learnable recipes (`/falts profitguard [on|off]`).
- **Low-Alt Petty Cash Top-Up (`[ TOP UP (N) ]`)**: Shows a `[ TOP UP (N) ]` button on `SendMailFrame` whenever you are logged into a character with spare gold above your `1g` reserve and same-faction alts are below your `50s` floor, pre-filling recipient and exact copper deficit for 1-click review (`/falts topup <silver|fill|off>`). Tracks in-transit gold (`pendingGoldInTransit`) immediately on `MAIL_SEND_SUCCESS` so funded alts drop off the queue and auto-advance to the next alt, allows repeated clicks before sending to cycle through alts, and clears automatically once the recipient loots their mailbox.
- **Multi-Version "What's New" History**: The What's New popup (`ForeverAltsWhatsNewPopup`) now renders the latest 4 versions (`1.4.4` down to `1.4.1`) in a scrollable panel divided by version headers.

### Fixed
- **Chat Layout Cloner Voice Window, Clickability & Docking**: Fixed `0` being passed to modern WoW boolean C-APIs (`SetChatWindowShown`, `SetChatWindowLocked`, `SetChatWindowUninteractable`), which previously popped open Blizzard's hidden Voice Transcription (`ChatFrame3`) window and made copied chat windows uninteractable. Now excludes and self-heals `ChatFrame3` (Voice Transcription), preserves multi-tab dock indices (`2+`), recovers docked sub-tabs from legacy v1 snapshots, uses Blizzard `FCF_*` docking/closing helpers cleanly, and guards against `fontSize = 0` and `InCombatLockdown()`.

## [1.4.3] - 2026-12-16

### Added
- **Once-Per-Account "What's New" Update Popup**: Displays a compact retro-themed summary of new features on the first login after updating, and immediately marks `lastSeenVersion` account-wide so it never repeats when switching between alts. Includes a `[x] Show What's New on updates` opt-out checkbox, safe deferral while in combat (`InCombatLockdown()`), and `/falts whatsnew` (`/falts changelog`) to reopen anytime or toggle `on`/`off`.

## [1.4.2] - 2026-12-16

### Added
- **Multi-Select Mail Routing & Bank Overflow**: Replaced single-select mail presets with multi-select stream checkboxes in the Mail Routing dialog (`Cloth`, `Herbs`, `Ore & Stone`, `Leather & Hides`, `Enchanting Mats`, `Gems / Elemental / Misc`, `BoE Gear (Green+)`, `Lockboxes`, `Bank Overflow (Catch-All)`, and `Exclude`), so Bank Alts can explicitly claim BoEs, Leathers, Ores, or Misc Trade Goods while keeping Enchanting mats separate or acting as catch-all overflow.
- **Overflow Maxed (300) Crafters to Bank**: Added `skipMaxedCrafters` setting (enabled by default; toggleable in the Tab 7 banner, Settings Dialog, or `/falts overflowbank`) so auto-matched rank-300 crafters stop claiming crafting materials and automatically overflow them to the Bank Alt unless explicitly overridden.
- **Tab 7 Active Mail Routing Summary Banner**: Added an at-a-glance summary strip on Tab 7 showing the resolved recipient for every material category (`Cloth`, `Herbs`, `Ore`, `Leather`, `Ench`, `Misc`, `BoE`, `Lockbox`, `Scrolls`, `Overflow`).

### Fixed
- **Learnable vs. Bank Recipe Routing**: Recipes now only route as learnable to alts who actually have that profession and haven't learned it yet (never falsely routing recipes to a Bank Alt as a learner); unneeded or duplicate recipes cleanly fall back to the Bank Alt (`Bank Mule (Unneeded Recipe)` / `Bank Mule (Duplicate Recipe)`).
- **White Gear Protection**: Explicitly preserved White/Common equipment (`quality == 1`) in player bags while continuing to route White crafting trade goods normally.
- **WoW Forever (`16001`) Container Numbering**: Fixed carried bag scanning (`Enum.BagIndex.Backpack` `0` through `Enum.BagIndex.ReagentBag` `5`) and Mail Routing so the Reagent Bag is scanned as carried inventory, Keyring (`-1`) and unimplemented `-3` are excluded, and character bank tabs are scanned via `C_Bank.FetchPurchasedBankTabIDs` (`CharacterBankTab_1`–`CharacterBankTab_9`, `6`–`14`) with snapshot rollback on unavailable bank reads.

## [1.4.1] - 2026-12-09

### Fixed
- **Mage Comprehension Scrolls Mail Routing**: Added pattern matching for untranslated WoW Forever Comprehension world drops (`Scroll: <gibberish>`) and missing deciphered scrolls (`Scroll of Liminal Passage`, `Scroll of Imbue Lesser Frost`, `Scroll of Imbue Spellbreak`), plus modern `C_Item.GetItemInfo` fallback in `ForeverAlts.GetItemInfo` and `FindMageScrollReceiver` candidate scanning so designated Mages receive both untranslated and deciphered scrolls reliably.
- **Time to Cap & Cross-Faction Sorting**: Made Alliance/Horde faction grouping an opt-in setting (`Group By Faction`, disabled by default; toggleable in Settings or via `/falts groupfaction`) so sorting by Time to Cap and other columns strictly orders the entire roster across both factions. Fixed `maxXP == 0` characters being falsely flagged as rested-capped/wasting and ensured stale/incomplete/max-level characters sort cleanly at the bottom.
- **Legacy Points (LP) Calculation**: Rewrote Legacy Point tracking to match current WoW Forever rules: whole integers (1 LP per milestone) at Levels 25/45/60 (deduplicated per unique class) and Skill 150/225/300 for the 6 primary crafting professions only (deduplicated account-wide; Skinning, Mining, Herbalism, and secondary skills award 0 LP). Added `/falts lp bonus <n>` to account for PvP, Exploration, and Dungeon/Raid LP.
- **`/fa` Slash Command Conflict with ForeverAuras**: Added `/falts` as an always-registered short alias and automatically yield `/fa` when ForeverAuras is installed/loaded (or `/FA` is already claimed).
- Preserve rested XP in intermediate snapshots when the raw XP maximum is unavailable, even after the saved maximum has been restored. Include raw and saved rested XP in diagnostics.
- Preserve character level and XP when logout teardown returns a stale positive level and unavailable XP values. Retain the highest confirmed level per character session, use the `PLAYER_LEVEL_UP` payload, and accept legitimate zero XP after leveling.
- Store basic progress before auxiliary collectors run so unrelated collection errors cannot block progress snapshots. Preserve cached auxiliary data at logout and after collector exceptions.

### Added
- `/falts` short slash command alias (conflict-free alongside `/foreveralts` and `/forever`).
- `/falts lp bonus <0-65|reset>` to add PvP, Exploration, and Dungeon/Raid Legacy Points on top of auto-scanned character/crafting milestones.
- `Group By Faction` toggle in Settings (Tab 8) and `/falts groupfaction` command.
- `/fa diagnostics [character]` reports saved snapshots, recent collection errors, and bounded per-character API/event traces for investigating save failures.
- Character-saving regression coverage, including the captured level 1-to-2 teardown sequence and forced manual snapshots via `/fa save`.

### Changed
- Keep `PLAYER_LEAVING_WORLD` diagnostics-only and omit the additional `UNIT_LEVEL` handler. Diagnostics build 4 retains the logout fix without adding collection or analytics calls on those events.

## [1.4.0] - 2026-11-24

### Added
- **Mage Comprehension Scrolls Routing (Tiers 1–4)**: Added support for designating a single alt to automatically receive all 28 WoW Forever Mage Comprehension Scrolls via Mail Routing (`[ MAGE SCROLLS ]` toggle in the Mail Routing dialog, `/fa scrolls <name>`, or `scrolls <name>` in the command bar). Enabling it on one character automatically clears any previous designation, routes scrolls even when *Auto-Mail Consumables* is disabled, and never mails scrolls to yourself when logged into the designated Mage.

### Fixed
- **CurseForge Packaging Assets**: Updated `.pkgmeta` so runtime font and ring gauge textures (`media/VT323-Regular.ttf`, `media/ring_bg.tga`, `media/ring_swipe.tga`) are included in packaged releases.
- **Performance & Session Initialization**: Throttled the bag sort button `OnUpdate` watcher (`0.15s` accumulator), avoided re-running full login/session initialization on subsequent `PLAYER_ENTERING_WORLD` zone transitions, and removed hardcoded addon folder names from ring texture paths.

## [1.3.3] - 2026-10-18

### Fixed
- **Combat Lockdown & Protected Action Taint (ADDON_ACTION_BLOCKED)**: Removed deprecated `SetOverrideBindingClick` and `ClearOverrideBindings` protected API calls from `OnShow`, `OnHide`, and `PLAYER_REGEN_DISABLED`. Window closing on ESC is handled natively via Blizzard's `UISpecialFrames` system without any taint or protected key overrides, allowing the addon to be opened, toggled, and closed smoothly during combat or high-load encounters without triggering UI action blocked errors.
- **Combat Safety Test Coverage**: Added simulation of Blizzard's protected function combat enforcement in unit tests and automated regression assertions ensuring combat-safe Show/Hide lifecycle handling.

## [1.3.2] - 2026-10-17

### Fixed & Improved
- **Overview Tab "TIME TO CAP" Sorting**: Resolved an issue where sorting by Time To Cap failed to order alts actively accumulating rested XP. Introduced continuous time-to-cap scoring where urgent/wasting alts sort first, followed by capped alts (0s), ascending time remaining until cap, with max-level characters cleanly grouped at the end.
- **Rested XP Sorting by Percentage**: Sorted characters by the normalized rested percentage (`r.currentRested / char.maxXP * 100`) matching the exact value displayed in the circular gauge, preventing higher-level alts with small percentages from superseding low-level alts at 150% cap.
- **Overview Tab "CHARACTER" Column Sort by Level**: Clicking the `CHARACTER` column header on the Overview dashboard now sorts by character level (highest level first: 60 → 1, tie-breaking alphabetically), providing immediate one-click progression ordering without cluttering the consolidated gauge layout.
- **Level Sort Direction Polish**: Clicking `level` or `CHARACTER` on Overview now defaults to descending (highest level 60 first) on first click, reversing to ascending on second click.

## [1.3.1] - 2026-10-17

### Added
- **Third-Party Bag Addon Auto-Detection**: Added instantaneous in-memory detection of third-party bag management and alt tracking addons (`Bagnon`, `Baganator`, `AdiBags`, `ArkInventory`, `BetterBags`, `Inventorian`, `Combuctor`, `LiteBag`, `tdBag2`, `cargBags_Nivaya`, and `Altoholic`).
- **Conflict Auto-Resolution for Bag Sort Button**: When a supported third-party bag addon is loaded, ForeverAlts automatically disables and hides its duplicate `[S]` sort button to eliminate interface clutter, issuing a single polite chat notice on first login.
- **Granular Tooltip Split & Mail Router Tag Retention**: Split cross-character item hover tooltips into independent controls (`showAltCountTooltips` and `showMailRouteTooltips`). When Bagnon, Baganator, or Altoholic is detected, duplicate alt item counts are suppressed while **Inter-Alt Mail Router destination tags remain fully active** (`[Mail Router] Send to: <Alt> (<Reason>)`).
- **Dynamic Auto-Restoration & Manual Overrides**: If third-party bag addons are uninstalled or disabled in the future, ForeverAlts automatically detects their removal on login and restores its default `[S]` button and alt item tooltips. Full manual control is supported via `/fa sortbtn`, `/fa tooltip`, and the Settings Dialog.

## [1.3.0] - 2026-10-17

### Added
- **Instant ESC Key Dismissal**: Pressing `ESC` anywhere while viewing the addon cleanly dismisses open dialogs, clears input focus, or closes the main panel immediately without opening the World of Warcraft game menu.
- **Overview Table View Toggle**: Added interactive `[ View: Gauges | View: Table ]` view toggle button to the filter bar and `/fa view` slash command, allowing instant switching between visual gauges and condensed analysis columns.
- **Pending Mail Tooltip Inspection**: Hovering over the pending mail counter on character cards now reveals a full itemized tooltip breakdown including item names, stack counts, and quality color borders.

### Improved & Fixed
- **UI Strata & HUD Elevation (`DIALOG`)**: Elevated the main window to the `DIALOG` frame strata, ensuring it renders strictly above action bars, custom HUDs, combat text, and unit frames; elevated all overlay modals to `FULLSCREEN_DIALOG`.
- **Rested Accumulation Rate Consistency**: Unified rested rate calculations across the entire interface. The character dossier now displays the exact offline resting accrual rate (`+146 XP/hr`) matching the gauge hover tooltips rather than active combat grinding rates.
- **Streamlined Time to Cap Column**: Replaced redundant numeric rested pool values in the Overview table with a single, vertically centered **TIME TO CAP** countdown (`Caps in ...`, `At Cap`, or `Level Cap Reached`).
- **Dossier Avatar & Identity Simplification**: Replaced the placeholder avatar initial with the character's level badge and simplified the identity subline to cleanly show race and class.
- **Engine Performance**: Added reusable scratch buffers and column metadata caching to eliminate table render allocations.

## [1.2.2] - 2026-10-16

### Added
- **`/fa version` Slash Command**: Instantly prints the installed ForeverAlts version (`v1.2.2`) and CurseForge project reference (`#1747176`) to the chat window (aliases: `/fa ver`, `/fa -v`, `/fa --version`).
- **Interactive Terminal Command Prompt Support**: Added `version` to the bottom command bar and autocomplete list, with live feedback on the current build.
- **`CLIAlts:PrintVersion()` API**: Programmatic helper for version inspection across modules and diagnostics.

### Fixed & Improved
- **Detail Panel Rested Card Boundaries**: Fixed unbounded FontStrings in the character detail dossier (`restedCard.perkLine` and `restedCard.rate`). Added strict right border anchors, disabled word wrap, and reduced secondary font size to 11pt, eliminating all text overflow past card borders across all addon UI scales (80%–145%).
- **Rested XP Gauge Level Accuracy**: Gauge percentage now displays exact character level rested percentage (e.g. `12.6%` / `454 XP`) rather than the normalized cap ratio.
- **Character Identity Isolation**: Resolved player identification collision where characters sharing a first name (e.g. "Nas Brother" vs "Nas Uncle") could cross-match live session rested data.
- **Early Login Zero Guard**: Prevented early login client zeroes and wilderness logout uninitialized flags from overwriting saved rested XP or money pools.
- **Sidebar Tab & Badge Explanations**: Added rich tooltips explaining each navigation tab and unassigned / alert badge counter.
- **Play Next Session Cards**: Redesigned recommendation engine into modern "Next Session" priority cards with actionable leveling targets.

## [1.2.1] - 2026-10-15

### Changed
- **Rebrand to ForeverAlts**: Dedicated exclusively to World of Warcraft: Forever.
- **CurseForge Integration**: Updated packaging for new CurseForge project ID `1747176`.
- **Slash Commands**: Registered primary commands `/foreveralts`, `/fa`, and `/forever` (with `/clialts` and `/ca` preserved as legacy aliases).
- **Dual SavedVariables**: Added seamless `ForeverAltsDB` and `CLIAltsDB` aliasing so existing character data and configurations carry forward automatically.
- **Media**: Added official ForeverAlts CRT terminal emblem and updated project documentation.

## [1.2.0] - 2026-10-15

### Added
- **Modern Executive Dashboard**: Complete UI overhaul featuring a high-resolution 1440px wide executive layout, large 18pt typography, class-colored avatar rings, and visual level XP and Rested XP progress bars.
- **"Play Next" Intelligence & Leveling Session Planner**: Intelligent rotation scoring banner with actionable alt cards, Rested XP burn rates, and automated session planning.
- **WoW Forever & Classic Suite (Components 1–6)**:
  - **Component 1 (Roster Categorization & Cohorts)**: Core, Alt, and Bank cohorts with dynamic target leveling goals ("Target Level Reached") and WoW Forever dual-name surname recognition.
  - **Component 2 (Smart Rotation Engine)**: Calibrated for WoW Forever's *Well Rested* legacy perk (Ranks 0–5) and offline rested calculations.
  - **Component 3 (Profession Milestones)**: Training thresholds, cooldown monitors, and recipe eligibility tracking.
  - **Component 4 (Automated Dungeon Quest Tracker)**: Pre-requisite quest chain tracking and dungeon readiness overview.
  - **Component 5 (Inter-Alt Mail & Supply Chain Router)**: Auto-fill button on `SendMailFrame`, intelligent material destination routing, and instant recipe recognition.
  - **Component 6 (Legacy Point Progress Tracker)**: In-game LP tracking for milestone rewards.
- **Secondary Profession Opt-In Routing**:
  - Dedicated character-level toggles for Cooking (Meat & Fish) and First Aid (Cloth / Bandages) in the Mail Route Dialog, modern detail card, and slash commands (`/ca cook`, `/ca firstaid`).
  - Cooking and First Aid materials default to safely ignored (kept in player bags) unless explicitly enabled on an alt.
- **Bag Management & Auto-Sort Engine**:
  - Built-in `[S]` auto-sort button anchored directly to the backpack (`ContainerFrame1` / `ContainerFrameCombinedBags`) with self-healing visibility monitoring.
  - Automated multi-bag stack consolidation and fallback sorting engine across Vanilla, Classic Era, and Retail clients.
- **Cross-Character Inventory & Bank Item Hover Tooltips**: Hover over any item in the world, bags, or bank to view exact item counts held across all tracked alts on the realm.
- **Dedicated Settings & Preferences Dialog (`/ca settings`)**: Theme picker (Dracula, Amber CRT, Green CRT, Cyberpunk, Classic Dark), font scaling, audio toggles, and feature controls.
- **Chat Layout Cloner Engine (`/ca clonechat`)**: Clone chat window dimensions, tabs, font sizes, colors, and channels across alts.
- **Account Liquid Wealth & Dynamic Trend Engine**: Real-time liquid gold calculation and weekly trend indicators.

### Fixed
- Fixed container item link scanning on Classic Era and WoW Forever 1.12 6-argument container APIs so items and recipes in bags are immediately recognized.
- Restored direct container frame parenting and frame level layering for the bag auto-sort button to eliminate visual occlusion under WoW's `toplevel="true"` bag windows.
- Fixed cross-faction mailing guards and self-mailing prevention checks.
- Eliminated all potential UI taint on Blizzard action bars and bag micro-buttons by decoupling container visibility inspection into an unhooked event watcher.

---

## [1.1.0] - 2026-10-13

### Added
- **Colorblind-Safe Phosphor Theme (`SAFE`)**: Added high-contrast cerulean blue, sky blue, slate, and vivid amber/gold CRT palette (`COLORBLIND` / `SAFE`) accessible via title bar theme cycle, prompt command (`> theme safe`, `> theme colorblind`), or slash command (`/ca theme safe`).
- **One-Key Compact Mode (`C`)**: Added one-key toggle with `C` key and `[ C: COMPACT ]` title bar button. Hides the XP bar column in Tab 1 and rest bar in Tab 2 (reducing line width from 85 to 68 characters) and automatically shrinks the main window from 780px to 630px for narrow windows and high UI scaling (130%–145%). Keypress is focus-aware, preserving full functionality of the terminal prompt.
- **Monochrome-Safe Capped Indicators**: Replaced reliance on red/green colors with unambiguous textual glyphs and alert markers:
  - Capped rested percentage marked with an explicit asterisk (`150%*`).
  - Rested ETA displays `[CAP]` when full and `!1d 2h` with amber styling when actively wasting.
  - Rested visual bar displays solid hash glyphs `[##########] 150%*` for capped alts vs step blocks `[========..]` for accruing alts.
  - Minimap and LibDataBroker tooltips display `[!]` and `[*]` tags with amber warning colors instead of red vs green.
- **Optional LibDataBroker-1.1 Integration**: Added LDB data source object (`CLIAlts`) for Titan Panel, Bazooka, ChocolateBar, and other broker displays. Shows capped alt count, total rested XP waste, and quick summary with zero memory overhead when LDB is absent.
- **Hearthstone Location & Inactivity Pruner**:
  - Added bind location tracking (`HEARTH` column in Tab 1) via `GetBindLocation()`.
  - Added stale alt flag (`STALE`) for characters not visited in N days.
  - Added bulk prune command (`/ca prune <days> [confirm]` and `> prune <days>`) with a retro ASCII confirmation modal dialog.
- **Interactive Item Watchlist & Chat Linking**:
  - Hooked `ChatEdit_InsertLink` so Shift-clicking any item in bags, bank, or chat pastes directly into the terminal prompt.
  - Parsed item IDs (`|Hitem:(%d+)`) to ensure resilience against localized clients and duplicate item names.
  - Dropped watchlist counts automatically cleaned up upon item removal.
- **Raid & Dungeon Lockout Gap Finder**: Added `> unlocked <instance>` / `/ca unlocked <instance>` to find characters eligible for raids or dungeons with no active lockout for the reset cycle, complete with raid aliases and auto-complete suggestions.
- **Per-Alt Notes System**: Added `> note <name> <text>` / `/ca note <name> <text>` for customizable character notes (e.g. `farm mooncloth`, `banker`), integrated into character tooltips, Dossier modal, search filters, and table sorting.
- **Leveling Session Planner**: Added `> plan [hours]` / `/ca plan [hours]` to calculate session schedules based on live session XP/hour tracking and calibrated rested pool burn rates.
- **Unified Login Digest**: Added consolidated boxed ASCII login banner (<= 5 lines) showing capped alts, ready cooldowns, expiring mail, and reset timers, with category toggles via `/ca alerts`.
- **Performance Profiling & Automated Self-Test**:
  - Added `/ca perf` displaying exponential moving averages (EMA) for Collect and Render runtimes in milliseconds, plus addon memory usage.
  - Added `/ca selftest` suite containing 11 assertion sections covering rested projections, waste calculations, calibration, compact mode, and phosphor themes.

### Changed
- Standardized slash command aliases to `/clialts`, `/cli`, and `/ca`.
- Optimized watchlist event updates to drop redundant iterations.
- Dynamically resized border lines to match table width across normal and compact layouts.

---

## [1.0.0] - 2026-10-12

### Added
- **Retro Monospace CRT Terminal TUI**: DEC VT220 style ASCII interface with green, amber, cyan, and monochrome phosphor palettes.
- **Interactive Terminal Prompt (`>`)**: Full command prompt with up/down command history, tab auto-completion, and direct commands.
- **5 Dashboard Tabs**: Overview, Rested XP Monitor, Professions & Recipes, Economy / Bags / Bank, and Cooldowns & Instance Lockouts.
- **Rested XP Engine & Projection**: Accurate offline accumulation formulas for inns/cities (10 days) vs wilderness (40 days).
- **WoW Forever Custom Perks**: Native support for Well Rested legacy perk ranks (0–5).
- **Rested XP Waste Tracker**: Monitors time sitting at rested cap and accrued wasted XP.
- **Item Watchlist**: Bag and bank tracking for specific items.
- **Gold History & ASCII Sparklines**: 90-day snapshot history and status bar sparkline rendering.
- **Mail Expiry Tracking**: Inbox scan and login warnings for mail expiring in <= 3 days.
- **In-Game CSV Export**: Spreadsheets-ready CSV exporter.
- **Minimap Orbiting Button**: Movable circular ASCII button with quick-look tooltip.
