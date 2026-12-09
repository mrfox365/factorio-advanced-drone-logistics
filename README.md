# Advanced Drone Logistics: Dispatch, Command Hub & Inertialess Drones

A **Factorio 2.1 (Space Age)** late-game logistics mod built for high-throughput megabases. Adds two next-generation roboport tiers, four specialized bladeless drone models, a 4-tier charging port expansion tree, a 12-tier charging speed tree (up to **10×** base speed), and infinite drone battery research — all 100% event-driven with **zero `on_tick` UPS overhead**.

- **Factorio Version:** 2.1 (Space Age + Quality required)
- **Mod Portal:** [Advanced Drone Logistics on mods.factorio.com](https://mods.factorio.com/mod/advanced-drone-logistics)
- **Localizations:** English, Ukrainian (`uk`), Russian (`ru`)
- **License:** MIT

## Features

### New Roboports
All charging ports are distributed symmetrically across exterior pylons/corners in round-robin order for even drone distribution.

| Building | Size | Base Ports (L4 Max) | Base Charge / Port (Speed L12) | Energy Buffer | Robot / Material Slots | Supply / Construction / Radar | Health |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| **Roboport** *(Vanilla)* | 4×4 | 4 *(20)* | 500 kW *(5.0 MW)* | 100 MJ | 7 / 7 | 50×50 / 110×110 / 2 | 500 |
| **Drone Dispatch Center** | 4×4 | 12 *(60)* | 750 kW *(7.5 MW)* | 300 MJ | 14 / 10 | 80×80 / 176×176 / 4 | 900 |
| **Command Drone Hub** | 6×6 | 48 *(240)* | 1.5 MW *(15.0 MW)* | 1.8 GJ | 42 / 16 | 160×160 / 352×352 / 12 | 2,400 |

- **Drone Dispatch Center** — Unlocked with Vulcanus, Gleba, and Fulgora science (1,500 packs).
- **Command Drone Hub** — Unlocked with Promethium science and Fusion Reactor (4,000 packs). Crafted in a Cryogenic Plant; features an animated rotating Promethium AESA ground radar that pauses when unpowered.

### New Robots
All four models feature 16-direction HD animated sprites (`160×160`) with bladeless propulsion, reduced energy-per-tile draw, and Space Age resistances.

| Robot | Base Speed | Base Payload | Battery | Energy / Tile | Health | Resistances |
| :--- | :---: | :---: | :---: | :---: | :---: | :--- |
| **Ion Logistic Robot** | 16.2 km/h | 9 | 3.75 MJ | 3.75 kJ *(-25%)* | 200 | Fire 100%, Electric 50% |
| **Ion Construction Robot** | 16.2 km/h | 9 | 4.5 MJ | 3.75 kJ *(-25%)* | 300 | Phys 5/30%, Acid 5/40%, Expl 5/30%, Elec 75%, Fire 100% |
| **Inertialess Logistic Robot** | 32.4 km/h | 21 | 11.25 MJ | 2.0 kJ *(-60%)* | 400 | Phys 8/40%, Acid 8/50%, Expl 8/40%, Elec 85%, Fire 100% |
| **Inertialess Construction Robot** | 24.3 km/h | 21 | 9.0 MJ | 2.0 kJ *(-60%)* | 900 | Phys 20/70%, Acid 20/75%, Expl 15/65%, Elec 95%, Fire 100% |

### Technologies
- **Roboport Charging Port Expansion (Levels 1–4):** Applies to Vanilla Roboports, Dispatch Centers, and Command Hubs. Expands ports up to **5×** (+400%) with a temporary charging speed trade-off (net **0.50×** at Level 4).
- **Roboport Charging Speed Boost (Levels 1–12):** Unlocked after Port Expansion 4. Adds **+950%** cumulative charging speed (**10.0×** net base speed at Level 12) across Space, Fulgora, and Promethium science tiers.
- **Lithium Drone Battery Capacity (Infinite):** **+10%** worker robot battery capacity per level (Vulcanus + Fulgora + Aquilo science).

## Installation

Install directly from the in-game Mod Manager / [Factorio Mod Portal](https://mods.factorio.com/mod/advanced-drone-logistics), or download the latest `.zip` from [GitHub Releases](../../releases) and place it in your Factorio `mods` folder.

## License

Released under the [MIT License](LICENSE).
