# rsg-character documentation

> **For FiveM for GTA V Enhanced only.** Not tested on FiveM Legacy, and not for RedM.

## Overview
Character selection, creation, appearance and spawning.

## Configuration
Settings: `shared/config.lua` (slots, spawn, preview position, models).

`Config.PreviewCoords` is where the character stands during creation and selection, and its heading sets the camera direction. The z value is the middle of the ped (about 1 m above the ground) and must be outdoors or in an interior the game has loaded. `Config.Spawn` is where a new character enters the world. Each player is in a private routing bucket with no NPCs or traffic while choosing.

## API
Client export: `ApplyAppearance(appearance)`. Command (ace restricted): `/logout`.

## Database
Uses `rsg_characters` through rsg-core.

## Languages
en, de, el, es, fr, ja, nl, pl, pt-br, ro

## Known limitations
Not yet run on a live Enhanced server. Item labels are not translated.

## Controls
ESC leaves the creator and returns to the character list.
