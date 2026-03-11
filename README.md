# kxs-recycling

A FiveM recycling job script where players enter a K4MB1 warehouse shell, clock in, scrap supply boxes for recycle box items, trade those at a vendor for raw materials, and use a Rust-style stash recycler to break down items into components.

## Features

- **Shell-based interior** using K4MB1 warehouse shell — shared between all players
- **Clock in/out system** via a laptop prop on a desk
- **Supply box scrapping** — 5 fixed supply boxes, one randomly highlighted (blue outline) per player; scrap it and carry the box to a drop-off point to earn `recycle_box` items
- **Recycling vendor** — NPC inside the shell lets you trade recycle boxes for materials (copper, plastic, metalscrap, steel, glass, iron, rubber, aluminum) with configurable min/max amounts and selectable quantities (1/5/10/50/100)
- **Stash-based recycler** (Rust-style) — open the recycler stash, place scrappable items in input slots (1-5), start recycling, and materials appear in output slots (6-10) over time
  - Prevents placing items in output slots
  - Prevents removing items while recycling is active
  - Auto-stops when no scrappable items remain
  - 25% chance for bonus rewards
- **Multi-player support** — first player spawns a networked shell, others join the same instance; shell is cleaned up when the last player leaves
- **Multi-framework** — supports QBCore, QBox, and ESX via bridge system

## Dependencies

- [ox_lib](https://github.com/overextended/ox_lib)
- [ox_target](https://github.com/overextended/ox_target)
- [ox_inventory](https://github.com/overextended/ox_inventory)
- [K4MB1-StarterShells](https://github.com/K4MB1/K4MB1-StarterShells)
- [qb-menu](https://github.com/qbcore-framework/qb-menu) *(QBCore only)*

## Installation

1. Download and place the `kxs-recycling` folder in your server's `resources` directory
2. Add `ensure kxs-recycling` to your `server.cfg` (after all dependencies)
3. Configure `config.lua` to your liking

## Configuration

All settings are in `config.lua`:

| Section | Description |
|---|---|
| `Config.EnterLocation` | Outside entrance coords, blip settings |
| `Config.Shell` | Shell model, spawn coords, player spawn, desk/laptop props |
| `Config.RecycleBoxes` | Supply box positions inside the shell |
| `Config.DropOff` | Drop-off zone for carrying scrapped boxes |
| `Config.ScrapBin` | Recycler prop, stash settings, allowed items, efficiency |
| `Config.Recyclables` | Per-item scrap rewards, timing, and bonus rewards |
| `Config.Reward` | Reward item for dropping off supply boxes |
| `Config.RecyclePed` | Vendor NPC model and position |
| `Config.TradeRewards` | Materials available from the vendor |
| `Config.ProgressTime` | Duration of the scrapping progress bar |
| `Config.ProgressAnimation` | Animation dict/clip for scrapping |
| `Config.Notifications` | All notification messages |

### Adding New Scrappable Items

1. Add the item name to `Config.ScrapBin.canRecycle`
2. Add a matching entry to `Config.Recyclables` with rewards, timing, and optional bonus rewards

Example:
```lua
Config.ScrapBin.canRecycle = {"phone", "recycle_box", "WEAPON_PISTOL", "radio"}

Config.Recyclables.radio = {
    recycleAmount = 1,
    recycleTime = 4,
    rewards = {
        {item = "copper", label = "Copper", minAmount = 2, maxAmount = 4},
        {item = "plastic", label = "Plastic", minAmount = 1, maxAmount = 2},
    },
    bonusRewards = {
        {item = "glass", label = "Glass", minAmount = 1, maxAmount = 1},
    },
}
```

## File Structure

```
kxs-recycling/
  fxmanifest.lua       -- Resource manifest
  config.lua           -- All configurable settings
  client.lua           -- Client-side logic (shell, props, UI, zones)
  server.lua           -- Server-side logic (stash, recycling, trading, shell tracking)
  bridge/
    shared.lua         -- Framework detection (QBCore/QBox/ESX)
    client.lua         -- Client bridge (ox_target/qb-target, menus, notifications)
    server.lua         -- Server bridge (ox_inventory wrappers)
```

## Current Scrappable Items

| Item | Time | Rewards | Bonus (25%) |
|---|---|---|---|
| Phone | 3s | Copper (1-2), Plastic (1-3), Glass (1-2) | Metal Scrap (1) |
| Recycle Box | 4s | Plastic (2-5), Metal Scrap (1-3), Rubber (1-2) | Copper (1-2) |
| Pistol | 6s | Steel (3-6), Metal Scrap (2-5), Iron (2-4) | Aluminum (1-3) |
