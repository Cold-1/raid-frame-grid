# Raid Frame Grid

A World of Warcraft: Forever addon that arranges the default raid frames as a 2x4 grid of groups instead of one row of 8.

| Before (1x8) | After (2x4) |
| :---: | :---: |
| ![Default raid frames, one row of 8 groups](screenshots/before.png) | ![Raid frames as a 2x4 grid of groups](screenshots/after.png) |

```
Before:  1 2 3 4 5 6 7 8

After:   1 3 5 7
         2 4 6 8
```

## Features

- Uses Blizzard's own raid frames, so your size, border and aura settings still apply.
- Keeps the grid in combat, even when players join or leave.
- Skips empty groups, so there are no holes in the grid.
- Keeps main tanks on the left and pets to the right of the grid.
- Nothing to configure.

## Installation

1. Copy the `RaidFrameGrid` folder into `World of Warcraft\_forever_\Interface\AddOns\`.
2. Restart the game.
3. Make sure **Raid Frame Grid** is enabled in the AddOns list.

## Usage

The grid applies when the raid frames are set to **Separate Groups (Vertical)** in Edit Mode. The other layouts are left as they are.

To see it without being in a raid, open Edit Mode, turn on Raid Frames and set the raid size to 40.

## How it works

Blizzard's layout code gives every raid group its own column. The addon moves the groups into a grid after each layout. Raid frames are protected in combat, so the move is done by a secure snippet that a state driver runs again whenever Blizzard resets the layout.

## Compatibility

Written for World of Warcraft: Forever 1.60.1 (interface 16001).

## License

[MIT](LICENSE)
