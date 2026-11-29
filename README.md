# Murim Idle - Roblox Cultivation Game

A Chinese murim-themed idle game built with Rojo for Roblox.

## Project Structure

```
murim-idle-roblox/
├── src/
│   ├── ReplicatedStorage/
│   │   └── Shared/              # Shared modules (Realms, Remotes, UITheme)
│   ├── ServerScriptService/     # Server-side logic (CultivationService)
│   └── StarterPlayer/
│       └── StarterPlayerScripts/ # Client-side UI (CultivationHUD)
├── default.project.json          # Rojo project configuration
├── rokit.toml                    # Tool dependencies (Rojo, StyLua, Selene)
└── .github/workflows/ci.yml      # CI pipeline
```

## Getting Started

### Prerequisites

- [Roblox Studio](https://www.roblox.com/create)
- [Rokit](https://github.com/rojo-rbx/rokit) (tool manager)

### Installation

1. Clone this repository:
   ```bash
   git clone https://github.com/yibinzhenna/murim-idle-roblox.git
   cd murim-idle-roblox
   ```

2. Install tools with Rokit:
   ```bash
   rokit install
   ```

### Running the Project

1. Start the Rojo server:
   ```bash
   rojo serve
   ```

2. In Roblox Studio:
   - Install the [Rojo plugin](https://create.roblox.com/marketplace/asset/13916111004/Rojo) if not already installed
   - Open a new place or existing place
   - Click the **Rojo** button in the toolbar
   - Click **Connect** (default port 34872)
   - Click **Sync In** to load the project

3. Press **Play** to test the game!

### Building

To build a standalone `.rbxlx` file:

```bash
rojo build -o murim-idle.rbxlx
```

## Development

### Formatting

Format code with StyLua:

```bash
stylua src/
```

### Linting

Lint code with Selene:

```bash
selene src/
```

### CI

GitHub Actions automatically runs on PRs:
- Builds the project with Rojo
- Checks formatting with StyLua
- Lints code with Selene

## Gameplay

### Qi Cultivation System

- **Passive Qi Generation**: Automatically gain Qi over time based on your current realm
- **Meditation**: Toggle meditation for bonus Qi generation
- **Realm Breakthrough**: Advance to higher realms when you've accumulated enough Qi

### Murim War Prologue

- First-time players open on the Siege of Jade Lotus Peak, told in a visual-novel dialogue overlay (click to complete/advance, or Skip Prologue)
- Elder Shen, Lin Mei and General Wei then guide a free, one-time Tutorial 10x Summon that guarantees all three as companions
- Companions add a flat Qi bonus on top of your best manual

### Martial Realms

1. **Qi Condensation I-III**: Early cultivation stages
2. **Foundation Establishment**: Solidify your foundation
3. **Core Formation**: Form your golden core
4. **Nascent Soul**: Birth your nascent soul
5. **Heavenly Tribulation**: Face heavenly trials

## License

MIT

## Story Mode & Economy

- `Shared/StoryActs.luau` — Acts → Episodes story tree; each episode unlocks once the previous one is cleared.
- `Shared/Gear.luau` — per-character gear slots (Weapon, Robe, Talisman, Manual), Coin upgrade costs and power scaling.
- `Shared/Economy.luau` — Gem shop: Coin Pouches, Spirit Stone Bundles, Refinement Scrolls.
- `ServerScriptService/StoryEconomyService.server.luau` — server-authoritative Coins, Gems, story progress, gear and power; remotes live in `ReplicatedStorage.StoryEconomyRemotes`.
- `StarterPlayerScripts/StoryEconomyUI.client.luau` — bottom-left Story / Gear / Shop bar with live Coins and Gems.

Purchased Spirit Stones fire `ServerStorage.StoryEconomyBridge.SpiritStonesGranted` (`player, amount`) so the summon service can credit them.

## Story Stages & Idle Spoils

- `ReplicatedStorage/StageConfig.luau` — idle spoils tuning (8h cap, one mob cycle per minute) and the shared pot math; `StageRemotes.luau` holds the `StageAction` / `StageSync` remotes.
- `ServerScriptService/Stages/StageService.luau` — server-authoritative Story Stage progress, squad level/XP and the idle pot, saved as the optional profile key `stages`. AutoBattleService seeds its squad from it and reports every stage clear, which advances the farm stage.
- `StarterPlayerScripts/IdleSpoilsUI.client.luau` — the top-right 寶 chest button and the Idle Spoils panel with its Collect button (`ActivePanel == "IdleSpoils"`).

Collected Coins go through `ServerStorage.StoryEconomyBridge.GrantCoins` (`player, amount -> boolean`). Each Spirit Iron cache pays out as one idle-wave drop through `GearService.grantArenaRewards`. In Studio, set the ServerScriptService attribute `StudioSimulateOfflineSeconds` to start the idle pot that many seconds old on the next join.
