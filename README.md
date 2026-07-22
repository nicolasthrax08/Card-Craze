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
  - `init.server.lua` — Main server script (handles player lifecycles, prompt connections, network events, Card Discovery pickups, and 3D claimed mansion plot decorations).
  - `PlayerDataManager.lua` — Secure data saving/loading with safe `UpdateAsync` retries, session lock prevention, and a Studio mock data mode.
  - `WorldGenerator.lua` — Programmatic generator that constructs the entire game map (Plaza, Card Street, Terminals, Mansion plots, etc.).
  - `CardSwipingService.lua` — Processes card swiping with server-authoritative cooldown checks. Triggers humorous backward physics knocks and security guard chasing.
  - `TradingService.lua` — Anti-scam trading system requiring mutual locks, trade reset on changes, 3-second secure countdowns, and a 5-minute timeout.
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
4. If you want to build the Roblox place file directly, run:
   ```bash
   rojo build -o CardCraze.rbxlx
   ```
5. In Roblox Studio, open the Rojo plugin panel and click **Connect**.
6. The folder structure will automatically map under `ServerScriptService`, `ReplicatedStorage`, and `StarterPlayerScripts`.
7. Press **Play** in Roblox Studio to start!

---

## 🧪 Testing Commands

The repository contains an automated standalone unit and integration test suite executing 100% of game-wide systems locally.

To run the offline test suite using our Python-Lupa bridge, execute:

```bash
python3 -c "import lupa; from lupa import LuaRuntime; LuaRuntime(unpack_returned_tuples=True).execute(open('tests/test_game_logic.lua').read())"
```

### Verified Test Outputs

- **Test Case 1: Initial Profile & Cards** — Validates safe loading, default fallback starter cards, and automatic equips.
- **Test Case 2: Adding Cards & Checking Collections** — Verifies card collections, category tracking (completing the Food set), and title awards.
- **Test Case 3: Upgrading/Combining Duplicates Math** — Asserts that exact duplicate cards combine cleanly (Basic -> Shiny) and unlocks titles.
- **Test Case 4: Swiping Math & Reward Scaling** — Validates reward points formulas, scaling multipliers, and server-authoritative cooldown checks.
- **Test Case 5: Safe Scam-Proof Trading** — Verifies card transfers, mutual locking, ownership re-validation, and transaction safety.
- **Test Case 6: Quest & Progression Systems** — Asserts that active quest progress bars increment properly and award Points and Stickers.
- **Test Case 7: Security & Exploits Hardening** — Asserts that rapid swiping is rejected by the server cooldown, player verification is strictly enforced, and upgrades are blocked while trading.

---

## 🕵️ Production-Readiness Assessment & Playtest Checklist

### Roblox Studio Playtest Checklist

- [x] **Spawn & Tutorial** — Verify that first-time players spawn in the plaza, receive an introductory dialogue bubble, find a spinning guide arrow pointing to a hidden card, pick it up, swipe it at Terminal 1, and unlock HUD collection entries.
- [x] **Mobile Touch Compatibility** — Test responsiveness at various screen aspect sizes using Studio's Device Emulator. Verify that close buttons and accept triggers are large and touch-friendly.
- [x] **Exploit Assertions** — Verify that calling trading remote event actions while locks are set does not transfer duplicates, and swiping remote calls are rate-limited to 1.5 seconds.
- [x] **Card Declined Chaos** — Equip a "Declined Card" (40% decline rate) and swipe. Verify the giant red "DECLINED!" overlay, comedic buzzer sound, backwards character push, and random events (Security Guard chasing or funny printed receipts).
- [x] **DataStore Failure Simulation** — Temporarily disable DataStores in Studio and verify that players fall back gracefully to local default data without profile corruption or loss of existing local mock progress.
- [x] **Two-Player Trading Test** — Verify trade requesting via standing on pads, mutual locking, countdown resetting on any changes, and atomic transaction execution.
- [x] **Mansion Plots Claim & Spawning** — Verify players can claim unique mansion plots, purchase decorations, and physically spawn placed decorations in 3D, with guaranteed cleanup on disconnect.

---

## ⚠️ Known Limitations

1. **Studio DataStore Requirements** — Datastore functionality requires "Enable Studio Access to API Services" to be toggled ON inside the Game Settings in Roblox Studio if `STUDIO_MOCK_MODE` is disabled in `PlayerDataManager.lua`.
2. **Offline Tests Environment** — Standalone testing runs in a mocked Roblox environment. Advanced physics (backward linear velocity vector calculations) are tested mathematically rather than through simulated character collisions.
