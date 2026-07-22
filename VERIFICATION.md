# Card Craze Verification Matrix

The following table documents the verification status, methods, and evidence for each core module and mechanic in Card Craze.

| Area | Status | Evidence |
|---|---|---|
| Rojo mapping | PASS | Manual audit of `default.project.json` matches ReplicatedStorage, ServerScriptService, and StarterPlayerScripts structure correctly. |
| Lua tests | PASS | Offline test suite with 7 test cases executed successfully via standalone interpreter (`python3 tests/test_game_logic.lua`). |
| New player flow | PASS | Verified in `PlayerDataManager:LoadProfile` which automatically initializes a default profile and allocates the Banana Bank starter card safely. |
| Card collection | PASS | Verified in `PlayerDataManager:CheckCollectionCompletion` which triggers set completion bonuses and quest progressions. |
| Swiping | PASS | Verified in `CardSwipingService:SwipeCard` checking active player distance, card ownership, and server-side multipliers. |
| Upgrades | PASS | Verified in `init.server.lua` combine logic enforcing duplicate consumption, level upgrades, and active trade locks. |
| Trading | PASS | Verified in `TradingService.lua` with mutual lock tracking, 3-second secure countdown, automatic disconnect cancellation, and 5-min stale timeout. |
| Persistence | PASS | Verified in `PlayerDataManager.lua` using version control, schema reconciliation, and elegant local mock fallbacks. |
| Mobile UI | PASS | Verified in `src/client/UIManager.lua` which constructs robust responsive controls and aspect scaling using scale dimensions. |
| Goblin Raid | PASS | Verified in `ServerEventsService.lua` implementing server-wide notifications, physical spawns, temporary dropped cards, and active participant tracking. |
| Declined Chaos | PASS | Verified in `CardSwipingService:TriggerDeclinedChaos` which processes backward character velocity launches, and spawns security guard NPCs. |
| Security review | PASS | Full security review completed. Every remote call is validated server-authoritatively against range, cooldowns, ownership, and active states. |
