<div align="center">
  <img src="https://raw.githubusercontent.com/nasroht/ForeverAlts/main/media/logo.jpg" alt="ForeverAlts Logo" width="220" style="border-radius: 16px;" />
  <h1>ForeverAlts</h1>
  <p><strong>Manage your alts. Make the most of your rested XP. Keep your army working together.</strong></p>
  <p>
    <a href="https://github.com/nasroht/ForeverAlts/actions/workflows/ci.yml"><img src="https://img.shields.io/github/actions/workflow/status/nasroht/ForeverAlts/ci.yml?branch=main&amp;style=flat-square&amp;logo=githubactions&amp;label=CI%20%26%20Lua%20Tests" alt="CI &amp; Lua Tests" /></a>
    <a href="https://github.com/nasroht/ForeverAlts/releases"><img src="https://img.shields.io/github/v/release/nasroht/ForeverAlts?style=flat-square&amp;logo=github&amp;label=Release" alt="Latest Release" /></a>
    <a href="https://github.com/nasroht/ForeverAlts/commits/main"><img src="https://img.shields.io/github/last-commit/nasroht/ForeverAlts?style=flat-square&amp;logo=git&amp;label=Last%20Commit" alt="Last Commit" /></a>
    <img src="https://img.shields.io/badge/WoW%20Forever-16001-f59e0b?style=flat-square" alt="WoW Forever 16001" />
    <a href="https://www.curseforge.com/wow/addons/foreveralts"><img src="https://img.shields.io/curseforge/dt/1747176?style=flat-square&amp;logo=curseforge&amp;label=CurseForge&amp;color=f16436" alt="CurseForge Downloads" /></a>
    <a href="https://github.com/nasroht/ForeverAlts/blob/main/LICENSE"><img src="https://img.shields.io/badge/License-MIT-3b82f6?style=flat-square" alt="License: MIT" /></a>
  </p>
</div>

---

ForeverAlts was created to solve a problem I had as a World of Warcraft player: managing an army of alts.

My goal in WoW has always been to have 3–4 main characters, supported by a bunch of alts. Characters to level, professions to maintain, materials to gather, and rested XP to make the most of. Before long, keeping track of everything becomes a job of its own.

ForeverAlts is my solution to that problem.

---

## What does it do?

### Rested XP and Levelling

ForeverAlts tracks your characters' levels, current XP, rested XP, and rested XP progression. It also remembers where each character logged out and whether they were resting in an inn or another location.

The idea is simple: know which character to play next and make the most of your available rested XP. Spend less time figuring out who to level and more time actually playing.

### Profession-Based Mailing Routes

Gathering materials on one character only to need them on another is part of the alt life. ForeverAlts helps keep that organised.

You can assign characters with crafting professions as recipients for the relevant reagents and materials. You can also designate a primary cook to receive meat and other cooking supplies, or opt into First Aid cloth routing.

- **Mage Comprehension Scrolls (Tiers 1–4)**: Designate a single alt via `[ MAGE SCROLLS ]` in the Mail Routing dialog or `/falts scrolls <alt>` to automatically receive both untranslated world drops (`Scroll: ...`) and deciphered Comprehension Scrolls, even when *Auto-Mail Consumables* is disabled.
- **Multi-Select Mail Streams & Bank Overflow**: Configure multiple checkboxes per character (`Cloth`, `Herbs`, `Ore & Stone`, `Leather & Hides`, `Enchanting Mats`, `Gems / Elemental / Misc`, `BoE Gear (Green+)`, `Lockboxes`, `Bank Overflow`, `Exclude`). Bank alts automatically catch unassigned/unneeded items and overflow from maxed (`300`) crafters (`/falts overflowbank`), unneeded/duplicate recipes route to Bank while learnable recipes route to crafters, and White gear always stays safely in your bags.
- **Smart Full-Stack Gathering Hold & Postage Profit Guard**: Partial Common/White stacks of **Leather**, **Herbs**, and **Ore & Stone** are held until full (`mailFullStacksOnly`, ON by default; toggle in Tab 7 or `/falts fullstacks [on|off]`) to minimize `30c`-per-slot postage, while **Green+ rare mats** and **Cloth** bypass the hold. Hold **Shift + Left-Click** on `[ AUTO-FILL ]` anytime to flush profitable partials when leaving a zone. Meanwhile, the **Postage Profit Guard** (`mailProfitGuard`, ON by default; `/falts profitguard [on|off]`) blocks mailing any stack whose vendor value is `<= 30c` (even on Shift-flush) while exempting `0c`-vendor valuables (Enchanting mats, Lockboxes, Mage Scrolls) and learnable recipes.
- **Who Needs Bag (Bag Upgrade Routing)**: Tradeable bags in your inventory (standard bags, Reagent Bags, and specialty bags like Herb/Soul/Enchanting/Quivers) are automatically held if they would fill or upgrade the currently logged-in character (shown on tooltips as `Keep for: You — held by Auto-Fill`), and otherwise split largest-first to the highest-level same-faction/same-ruleset alt missing a bag or needing an upgrade (with runner-ups shown on tooltips and optional `CORE > RESERVE > BANK` priority via `/falts whoneedsbag cohort on`). Excess bags route to your Bank Alt for sale, and sent bag upgrades are tracked in transit with `+N mail` badges in Tab 10 so alts are never over-sent.
- **Low-Alt Petty Cash Top-Up**: When logged into an alt with spare gold above your `1g` reserve and same-faction alts drop to or below **10% of your target** (default `50s` target -> triggers at `<= 5s`), a `[ TOP UP (N) ]` button appears on `SendMailFrame` to pre-fill recipient and exact deficit back to `X` (and won't nag again until they fall to `<= 10%` of `X`). Tracks in-transit gold on send (`pendingGoldInTransit`), auto-advances to the next low alt, supports click-to-cycle before sending, and clears automatically when looted (`/falts topup <Xg|Xs|pct N|fill|off>`).
- **BoE Alt Upgrade Tooltips & Routing (`/falts boeupgrades [on|off]`)**: Scans equipped gear (slots `1–18`, excluding Shirt/Tabard) and highlights Green+ BoE items with higher `iLvl` for same-faction/ruleset alts — both current (**Now**) and **Future** level upgrades — after lightweight class/armor/weapon and obvious primary-stat mismatch filters (no stat weighting; players verify stats on the receiving alt). Holds `Now` upgrades for your currently logged-in character (explicitly shown on the tooltip as `— held by Auto-Fill`), protects 2H-weapon off-hands from false shield matches, tracks in-transit gear per slot (`pendingGearInTransit`), and falls back to your Bank Alt / Disenchanting route when no alt needs it.
- **Consumables & Buffs Routing (6 Categories)**: Dedicated **Consumables** tab (`/falts consumables` / `/falts potions` / `/falts 11`) with 6 horizontal sub-tabs — **Potions**, **Elixirs**, **Flasks**, **Scrolls**, **Buff Food** (Well-Fed buffs only), and **Weapon Imbues** (Sharpening Stones, Weightstones, Wizard Oils, Mana Oils) — with category-smart defaults (`10` Potions/Scrolls/Buff Food, `5` Elixirs/Weapon Imbues, `2` Flasks; `0` for unusable class stats and Bank Alts), real in-game icons and tooltips, visible `[-]` `Target` `[+]` steppers (`±1`, `Shift` `±5`, or click the number to type `0–60`, saved **per character**), and live bag + in-mail tracking. Every character's single **Target** is both what they receive from others and what they keep in reserve when logged in as the sender — using **two-pass step-down reserve protection** (in-range usable ranks first, falling back to highest drinkable outgrown ranks if still short), so **any** alt can safely rebalance dropped consumables across the roster (with exact `SplitContainerItem` stack splitting at the mailbox), sending lowest surplus ranks to lowest-level eligible alts first, liquidating outgrown lower ranks to your Bank Alt for sale when covered, and prioritizing lowest stock/target ratio across the roster. Clicking between `[ AUTO-FILL ]` and `[ BUFFS ]` works seamlessly in the same open mailbox window.
- The mailing route feature is deliberately straightforward: configure who should receive what, and let your characters work together instead of leaving useful materials scattered across your roster.

### Character and Progression Tracking

ForeverAlts keeps useful information about your characters in one place:

- **Character levels and XP progression**
- **Rested XP and rested location**
- **Last logged-out location**
- **Gold balances**
- **Professions and profession skill levels**
- **Dungeon lockouts** *(experimental; still needs testing)*
- **Legacy rested perks**, configurable from 0 to 5 points per character
- **WoW Forever Legacy Points (LP)**: Integer milestone calculation (1 LP per milestone at Levels 25, 45, and 60 per unique class, plus Skill 150, 225, and 300 across the 6 primary crafting professions), with `/falts lp bonus <n>` for PvP, Exploration, and Dungeon/Raid LP
- **Optional Faction Grouping**: Toggle `Group By Faction` in Settings or via `/falts groupfaction` (disabled by default for strict cross-faction column sorting)

### Bags & Third-Party Bag Addon Compatibility

ForeverAlts includes a built-in bag auto-sort engine with a discreet `[S]` button attached to the top-right corner of Blizzard's default bag frames (supporting both combined and separate bag views).

**Third-Party Bag Addon Auto-Detection**:
If you use a dedicated bag management addon like **Bagnon**, **Baganator**, **AdiBags**, **ArkInventory**, **BetterBags**, **Inventorian**, **Combuctor**, or **LiteBag**:
- ForeverAlts automatically detects it on login and disables its duplicate `[S]` button to prevent UI clutter.
- On mouseover tooltips, ForeverAlts automatically suppresses duplicate alt item counts while **keeping its unique Inter-Alt Mail Router tags active** (`[Mail Router] Send to: Mule (Cloth)`).
- If you ever uninstall or disable your third-party bag addon, ForeverAlts automatically restores its default sort button and item counts.
- Full manual control is always available via `/falts sortbtn`, `/falts tooltip`, or the integrated Settings panel (`/falts config`).

---

## Why ForeverAlts?

I mainly made this addon for myself. I wanted something that did what I needed, without a pile of features I didn't.

ForeverAlts is about managing a roster, making efficient use of rested XP, and getting materials to the characters who need them.

Nothing more, nothing less.

If you're also playing WoW with a growing army of alts, I hope it helps you as much as it helps me.

---

## Dashboard Overview & Features

ForeverAlts provides a focused, retro-terminal dashboard with 10 dedicated views (including Bags & Bank and Consumables):

1. **Overview (`/falts 1`)**:
   - **Gauges & Table View Toggle (`/falts view`)**: Switch seamlessly between visual dual-gauge cards and condensed table columns (`[ View: Gauges | View: Table ]`).
   - **Next Session / Play Next Cards**: Instant recommendations highlighting who to play next based on rested XP waste, current rested bonus, and time to cap.
   - **Dual Circular Gauges**: At-a-glance circular meters showing current level XP progress (`% of lvl`) and rested XP (`% of level` with precise decimal display and progress toward cap).
   - **Details Subline**: Accrual telemetry (`+... XP/h (Inn)` or `Wild · 4x in Inn`) and countdown time to cap.
   - **Urgency & 30s Login Nudges**: Capped and XP-wasting alts stand out with warning borders, while compact row tags show **`[CITY]`/`[INN]`/`[WILD!]`** parking status, **`[Xm READY]`/`[Moon READY]`** cooldowns, **`[MAIL]`** expiry timers (including outgoing sent mail), and **Profession Cap / Legacy Point** proximity warnings.
   - **Bank Alt Mute & Hide Toggle**: Bank Alts display a muted `---` rested circle (never drawing focus as capped), and you can hide any alt with the **`Show Hidden / Hide Hidden`** toggle button.
   - **Ruleset Isolation**: Mail Routing and Legacy Points are isolated per Ruleset (`Normal`, `PvP`, `RP`, `Hardcore`, and `Self-Found`), with an Overview Ruleset filter when multiple rulesets exist.
   - **Liquid Wealth**: Coin display with colored gold, silver, and copper tokens.

2. **Forever Route (`/falts 2`)**:
   - Strategic leveling priority ranking and rotation recommendations across cohort tiers (**`CORE`**, **`RESERVE`**, **`BANK`**).

3. **Rested XP Monitor (`/falts 3`)**:
   - 10 streamlined analysis columns with right-aligned numeric data: Current XP, Rested Pool, Perk Bonus, Rested Cap, Rest Location, and Time to Cap.
   - Progress bars calibrated to individual perk caps with standardized states (`Accruing`, `[CAPPED]`, `[+WASTED]`).

4. **Professions (`/falts 4`)**:
   - Primary and secondary profession ranks, skill caps (75/150/225/300), and recipe discovery tracking.

5. **Economy (`/falts 5`)**:
   - Total account treasury across all alts, individual gold balances, and wealth trends.

6. **Cooldowns & Locks (`/falts 6`)**:
   - Crafting trade cooldowns (Transmutes, Mooncloth, Salt Shaker) and raid/dungeon instance reset timers.

7. **Mail Routing (`/falts 7`)**:
   - Automated supply chain routing with an **Active Mail Routing Summary** banner (including one-click `Full Stacks (Mats)` and `Overflow Maxed (300)` toggles).
   - 1-click `[ AUTO-FILL ]` button at mailboxes (with **Shift+Left-Click** partial flush, live `30c`/slot postage telemetry, and `> 30c` Postage Profit Guard) plus `[ TOP UP (N) ]` for funding low alts.
   - Includes cross-faction safety guards and a customizable `/falts mailignore` list.

8. **Bags & Bank (`/falts bags` or `/falts 10`)**:
   - Roster-wide visual slot grid tracking equipped bags (`BP + 4 Bags + Reagent`) and bank storage with the slot size inside each box and color-coded capacity tiers (`Empty`, `6–8`, `10–12`, `14+`).
   - Includes a live **Bank Mode switcher** (`Bank Bag Slots` vs `Bank Tabs (98-slot)`), KPI summary cards, filter chips (`All Alts`, `Needs Bags`, `Empty Slots`, `Small (<10)`, `Bank Unscanned`), `+N mail` in-transit badges, sorting, and a bottom **`Who Needs Bag`** priority summary + slot inspector bar.

9. **Consumables & Buffs (`/falts consumables` / `/falts potions` / `/falts 11`)**:
   - 6 horizontal sub-tabs (**Potions**, **Elixirs**, **Flasks**, **Scrolls**, **Buff Food**, **Weapon Imbues** — Sharpening Stones, Weightstones, Wizard Oils, Mana Oils) with live queued badges per sub-tab, in-game WoW icons, `GameTooltip` stats + live breakdown, visible `[-]` `Target` `[+]` stepper controls (`±1`, `Shift` `±5`, or click the number to type `0–60`), and `Optimize Class` (Click = active sub-tab, Shift+Click = all 6 categories).
   - Compact active-sender banner showing which alt is balancing drops right now: each character's single target acts as both their request and their step-down keep-reserve when sending, so any class can mail surplus drops to higher-level alts first, route lowest surplus ranks to lowest-level eligible alts, liquidate outgrown lower ranks to your Bank Alt for sale, track sent-in-mail counts until looted, and attach exact splits via `[ BUFFS (N) ]` on `SendMailFrame`.

10. **Settings & Preferences (`/falts 8` or `/falts config`)**:
   - Integrated configuration panel to adjust CRT themes, UI scaling, font sizes, alert digests, **Chat Layout Cloner & Auto-Sync to All Alts** (`/falts syncchat`), and the scrollable multi-version **What's New** history popup (`/falts whatsnew`).

---

## Command & Slash Reference

You can type commands into the in-game chat (`/falts`, `/foreveralts`, or `/fa` when ForeverAuras is not installed) or directly into the dashboard terminal prompt (`> `):

| Command | Action |
| :--- | :--- |
| `/falts` | Toggle the main alt monitor dashboard |
| `/falts [1-8|10|11]` | Switch directly to a specific tab (Overview, Route, Rested, Profs, Economy, CDs, Mail, Settings, Bags & Bank, Consumables) |
| `/falts bags` | Open the Bags & Bank storage tracker tab (Tab 10) |
| `/falts whoneedsbag [size\|cohort]` | Show ranked alt priority for a bag size (alias: `/falts bagneed`), or toggle `CORE > RESERVE > BANK` cohort priority |
| `/falts consumables [subtab\|fill\|optimize\|on\|off]` | Open Tab 11 on a sub-tab (`potions`, `elixirs`, `flasks`, `scrolls`, `food`, `imbues`), fill queued buff mail, reset defaults, or toggle auto-send |
| `/falts view [gauges\|table]` | Toggle Overview between Circular Gauges and Table view |
| `/falts config` | Open the integrated Settings & Preferences view (Tab 8) |
| `/falts tour` | Launch the interactive first-run onboarding tour |
| `/falts compact` | Toggle 680px compact mode |
| `/falts theme [name]` | Cycle or set phosphor theme (`AMBER`, `GREEN`, `CYAN`, `MONO`, `SAFE`, `SYNTHWAVE`, `DRACULA`) |
| `/falts scale <val>` | Adjust UI scale (`0.8` to `1.45`) |
| `/falts font <size>` | Set monospace font size (`12` to `24`) |
| `/falts copychat <alt>` | Copy chat window layout and channels from another character |
| `/falts syncchat <alt\|now\|off>` | Designate a master chat source to auto-sync to all alts on login (`now` to re-sync all, `off` to disable) |
| `/falts sort <col>` | Sort table by column (`name`, `level`, `xp`, `rested`, `bonus`, `progress`, `cap`, `loc`, `waste`, `gold`) |
| `/falts filter <query>`| Filter characters by faction, level, class, or profession |
| `/falts clear` | Clear the active search filter |
| `/falts next` | Recommend top alts losing rested XP |
| `/falts plan [hours]` | Generate an optimal leveling session schedule (default: 2h) |
| `/falts role <alt> [role]` | View or assign cohort role (`core`, `reserve`, `bank`, `none`) |
| `/falts supply <alt> [role]` | Set supply chain role (`Cloth`, `Herbs`, `Ore`, `Leather`, `DE`, `auto`) |
| `/falts cook <alt>` | Toggle Cooking (Meat & Fish) opt-in routing for character |
| `/falts firstaid <alt>` | Toggle First Aid (Cloth) opt-in routing for character |
| `/falts scrolls <alt>` | Designate alt to receive all Mage Comprehension Scrolls (Tiers 1–4) |
| `/falts dungeon [inst]`| Inspect dungeon quest readiness (RFC, WC, DM, SFK, BFD) |
| `/falts mail` | Print inter-alt mail routing summary for bag items |
| `/falts mailignore <item>` | Add an item to the mail ignore list |
| `/falts mailunignore <item>` | Remove an item from the mail ignore list |
| `/falts mailconsumables` | Toggle auto-routing of food/water/potions (safe by default) |
| `/falts overflowbank` | Toggle overflowing maxed (`300`) crafter materials to Bank Alt |
| `/falts fullstacks [on\|off]` | Toggle holding partial White Leather/Herbs/Ore until full stacks |
| `/falts profitguard [on\|off]` | Toggle blocking mail whose vendor value is `<= 30c` postage |
| `/falts topup <Xg\|Xs\|pct N\|fill\|off>` | View low-alt gold queue, set target in gold/silver or trigger %, pre-fill `[ TOP UP ]`, or disable |
| `/falts sortbags` | Trigger bag auto-sort and consolidation |
| `/falts sortbtn [reset]` | Toggle `[S]` sort button on bags (or reset auto-detection) |
| `/falts tooltip [mail\|reset]` | Toggle alt count tooltips, mail router tags, or reset auto-detection |
| `/falts perk [0-5] [alt]` | Set or cycle Well Rested legacy perk rank (0–5) for current or specified character |
| `/falts watch <item>` | Add item to bag & bank watchlist tracker |
| `/falts unwatch <item>` | Remove item from watchlist |
| `/falts watchlist` | Display inventory totals for watched items |
| `/falts note <alt> [text]` | Set custom per-character note |
| `/falts prune <days>` | Scan and prompt to prune alts unseen for N days |
| `/falts backup` / `restore` | Backup or restore character database snapshot |
| `/falts export` | Open copyable CSV roster export modal |
| `/falts reset` | Reset main window size (`1440×800`) and position to screen center |
| `/falts perf` | Run active benchmark of `Render()` with `debugprofilestop()` and print memory usage |
| `/falts save` | Force refresh of the current character's recorded information |
| `/falts diagnostics [character]` | Show recorded character progress and troubleshooting details |
| `/falts lp [bonus <n>]` | Show Legacy Point breakdown or add PvP/Exploration/Dungeon bonus LP |
| `/falts groupfaction` | Toggle optional Alliance/Horde grouping in roster sorting |
| `/falts selftest` | Run complete unit test assertions suite |
| `/falts version` | Print installed ForeverAlts version and CurseForge project ID |
| `/falts whatsnew [on\|off]` | Open the What's New update popup or toggle update popups |
| `/falts hide <alt>` / `unhide` | Hide or unhide an alt from Overview & Next Session recommendations |
| `/falts hidden [show\|hide]` | Toggle displaying hidden alts in Overview |
| `/falts ruleset <alt\|filter> <mode>` | Set an alt's Ruleset/Self-Found mode or filter Overview by Ruleset |
| `/falts help` | Open the in-game Quick Guide manual |

*(Note: `/falts`, `/foreveralts`, and `/forever` are always registered; `/fa` automatically yields if ForeverAuras is installed. Legacy aliases `/clialts` and `/ca` remain fully supported. Right-click any character row in the dashboard to open the quick context menu to adjust individual Well Rested perk ranks, delete records, or inspect full alt details).*

---

## Retro CRT Phosphor Themes

Choose your preferred retro visual aesthetic from `/falts config` or via `/falts theme <name>`:

| Theme Key | Name | Palette Description |
| :--- | :--- | :--- |
| **`AMBER`** | VT220 Amber | Classic warm P4 amber phosphor on deep terminal black (Default) |
| **`GREEN`** | Phosphor Green | Traditional P1 monochrome green CRT display |
| **`CYAN`** | Cyberdeck Cyan | High-tech BBS neon cyan on midnight blue |
| **`MONO`** | VT100 Monochrome | Crisp high-contrast white phosphor on jet black |
| **`SAFE`** | Phosphor Safe | Colorblind-accessible cerulean, slate, and amber palette |
| **`SYNTHWAVE`** | Synthwave Neon | Retrowave magenta, hot pink, and purple phosphor glow |
| **`DRACULA`** | Dracula Modern | Dark gothic purple and mint modern terminal theme |

---

<details>
<summary><strong>Under the Hood (For Developers &amp; Power Users)</strong></summary>

- **Automated CI Quality Gate**: Every push and release tag runs `Luacheck` (0 warnings, 0 errors) plus a headless **Lua 5.1 test suite** (`1,907` core assertions in `tests/selftest.lua` and `38` character-saving regression tests in `tests/character_saving.lua`) — and players can run `/falts selftest` live in-game.
- **Resizable & Scrollable UI**: Drag the bottom-right corner grip to resize the dashboard (`1080×560` to `1920×1200`, double-click to reset to `1440×800`) with saved size & position across reloads, and scroll smoothly through full alt rosters on all tabs (Main, Bags & Bank, Consumables) inside clipped `ScrollFrame`s with slim theme-colored scrollbars.
- **Built-in Profiler & Diagnostics**: Run `/falts perf` to benchmark `Render()` with `debugprofilestop()` and report live addon memory usage, or `/falts diagnostics [alt]` to inspect saved snapshots and bounded API/event traces.
- **Zero-Taint Combat Safety**: ESC window dismissal uses Blizzard's native `UISpecialFrames` system (avoiding `ADDON_ACTION_BLOCKED` protected key overrides), and UI show/hide/layout changes defer safely while `InCombatLockdown()` is active.
- **Modern WoW Forever APIs & Low GC**: Uses `C_Item`, `C_Spell`, `C_Container`, `BackdropTemplateMixin`, hardware-accelerated `CooldownFrameTemplate` radial gauges, reusable scratch buffers to minimize garbage collection churn, a reentrancy-guarded dedicated tooltip scanner (`CLIAltsScanTip`), and dual `ForeverAltsDB` / `CLIAltsDB` SavedVariables compatibility.

</details>

---

## Installation

1. Download the latest release from [CurseForge](https://www.curseforge.com/wow/addons/foreveralts) or [GitHub Releases](https://github.com/nasroht/ForeverAlts/releases).
2. Extract the `ForeverAlts` folder into your World of Warcraft AddOns directory:
   ```text
   World of Warcraft\_forever_\Interface\AddOns\ForeverAlts
   ```
   *(Or `World of Warcraft\_classic_beta_\Interface\AddOns\ForeverAlts` if running the legacy beta client folder.)*
3. Ensure the folder is named `ForeverAlts` and contains `ForeverAlts.toc`, `data.lua`, `theme.lua`, `minimap.lua`, `ui.lua`, `core.lua`, and the `modules/` folder (including `modules/potions.lua`).
4. Launch World of Warcraft, enable **ForeverAlts** in your AddOns menu, and log into any character.
5. Type `/falts` or click the minimap button to launch your dashboard!

---

## Acknowledgements & Open-Source Inspiration

ForeverAlts is shaped by community bug reports, pull requests, and permissive open-source WoW addon engineering:

- **Community Contributors & Feedback:**
  - **Raza** *(guild **has-epix**)* — Suggested the **Who Needs Bag** rename and more intuitive bag upgrade routing UX.
  - **[@Raelea](https://github.com/Raelea)** — Character-saving & logout regression suite ([PR #1](https://github.com/nasroht/ForeverAlts/pull/1)), WoW: Forever container numbering diagnosis (reagent bag slot `5`, keyring `-1`, `C_Bank` tabs), and bank inventory freshness/rollback research.
  - **[@matthewhively](https://github.com/matthewhively)** — Bank Alt Rested-XP muting and Overview alt hiding ([Issue #2](https://github.com/nasroht/ForeverAlts/issues/2)).
  - **@wolrac** *(CurseForge)* — Per-Ruleset Mail Routing, Petty Cash Top-Up, Legacy Point, and Self-Found isolation.
  - **@seirodomo**, **@rendymonyab**, and **@MaffG** *(CurseForge)* — ForeverAuras `/fa` slash-command coexistence, updated WoW: Forever Legacy Point thresholds, and Rested time-to-cap sorting feedback.
- **Open-Source Addons & Tooling:**
  - **[Syndicator](https://github.com/svetlocrno/Syndicator)** *(MIT License, upstream by plusmouse / TheMouseNest)* — Architectural inspiration for next-frame dirty-container inventory coalescing, strict `bankOpen` event gating, and closed-bank crafting staleness tracking.
  - **[BetterBags](https://github.com/Cidan/BetterBags)** *(MIT License, by Cidan & contributors)* — Architectural inspiration for loading-screen container-scan holds, dynamic `Enum.BagIndex` bank tab discovery, and WoW: Forever (*Camelot*) container layout research.
  - **LibDataBroker-1.1** and **BigWigs Packager** — Broker feed interoperability and automated release packaging.

---

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.
