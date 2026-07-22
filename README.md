# Card Craze 💳

A colorful, family-friendly Roblox card-collecting simulator game called **Card Craze**, fully configured and structured for Rojo synchronization.

Players find fictional collectible credit-card-style pets, equip them, swipe them at interactive stations, earn Reward Points, upgrade duplicates, complete sets, trade safely, and experience humorous "Card Declined Chaos" server events!

---

## 📂 Project Architecture

The codebase follows the recommended Roblox-Rojo layout:

- **`default.project.json`** — Rojo mappings to synchronize source folders with Roblox services.
- **`src/shared/`** — Shared game-wide configurations and metadata.
  - `GameConfig.lua` — Contains the 40 fictional cards, 8 categories, 7 rarities, 4 upgrade levels, 20 quests, 10 titles, 15 decorations, daily rewards, and card packs.
- **`src/server/`** — Server-authoritative logic.
  - `init.server.lua` — Main server script (handles player lifecycles, prompt connections, network events).
  - `PlayerDataManager.lua` — Secure data saving/loading with safe `UpdateAsync` retries, session lock prevention, and a Studio mock data mode.
  - `WorldGenerator.lua` — Programmatic generator that constructs the entire game map (Plaza, Card Street, Terminals, Mansion plots, etc.).
  - `CardSwipingService.lua` — Processes card swiping with server-authoritative cooldown checks. Triggers humorous backward physics knocks and security guard chasing.
  - `TradingService.lua` — Anti-scam trading system requiring mutual locks, trade reset on changes, and 3-second secure countdowns.
  - `ServerEventsService.lua` — Directs periodic "Card Goblin Raid" events.
- **`src/client/`** — Client-side visual presenters.
  - `init.client.lua` — Main client controller (gathers remote triggers, plays comical buzzer sounds, displays overlays, handles screen shakes).
  - `UIManager.lua` — Builds Mobile & PC responsive HUDs, collection scrolling lists, and trade panels.
  - `TutorialAndBillboardManager.lua` — Controls the guided introductory tutorial, spinning guide arrows, and floating player billboard displays.

---

## 🚀 Rojo Synchronization Instructions

To sync this project into your Roblox Studio place:

1. Install [Rojo](https://rojo.space/) on your machine.
2. Open Roblox Studio with a blank/default template place.
3. Open your terminal at the root of this project and run:
   ```bash
   rojo serve
   ```
4. In Roblox Studio, open the Rojo plugin panel and click **Connect**.
5. The folder structure will automatically map under `ServerScriptService`, `ReplicatedStorage`, and `StarterPlayerScripts`.
6. Press **Play** in Roblox Studio to start!

---

## 🧪 Testing Commands

The repository contains an automated standalone unit and integration test suite executing 100% of game-wide systems locally.

Run the test suite using standard Lua:

```bash
lua tests/test_game_logic.lua
```

### Verified Test Outputs

- **Test Case 1: Initial Profile & Cards** — Validates safe loading, default fallback starter cards, and automatic equips.
- **Test Case 2: Adding Cards & Checking Collections** — Verifies card collections, category tracking (completing the Food set), and title awards.
- **Test Case 3: Upgrading/Combining Duplicates Math** — Asserts that exact duplicate cards combine cleanly (Basic -> Shiny) and unlocks titles.
- **Test Case 4: Swiping Math & Reward Scaling** — Validates reward points formulas, scaling multipliers, and server-authoritative cooldown checks.
- **Test Case 5: Safe Scam-Proof Trading** — Verifies card transfers, mutual locking, ownership re-validation, and transaction safety.
- **Test Case 6: Quest & Progression Systems** — Asserts that active quest progress bars increment properly and award Points and Stickers.

---

## 🕵️ Production-Readiness Assessment & Playtest Checklist

### First Playtest Checklist

- [ ] **Spawn & Tutorial** — Verify that first-time players spawn in the plaza, receive an introductory dialogue bubble, find a spinning guide arrow pointing to a hidden card, pick it up, swipe it at Terminal 1, and unlock HUD collection entries.
- [ ] **Mobile Touch Compatibility** — Test responsiveness at various screen aspect sizes using Studio's Device Emulator. Verify that close buttons and accept triggers are large and touch-friendly.
- [ ] **Exploit Assertions** — Verify that calling trading remote event actions while locks are set does not transfer duplicates, and swiping remote calls are rate-limited to 1.5 seconds.
- [ ] **Card Declined Chaos** — Equip a "Declined Card" (40% decline rate) and swipe. Verify the giant red "DECLINED!" overlay, comedic buzzer sound, backwards character push, and random events (Security Guard chasing or funny printed receipts).
- [ ] **DataStore Failure Simulation** — Temporarily disable DataStores in Studio and verify that players fall back gracefully to local default data without profile corruption or loss of existing local mock progress.
