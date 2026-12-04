# rsg-character 0.1.0 - Technical Documentation

> **Platform: FiveM for GTA V Enhanced only.** You need the Enhanced server (Cfx Server, `cfx-server`), and players need GTA V Enhanced and the FiveM for GTA V Enhanced client. This is not built for FiveM Legacy. Enhanced is in early access, and the framework has not yet been tested on a live server.

## Summary
Character selection and creator. Players pick, create or delete characters, set heritage, face, hair and clothing, then spawn.

| | |
|---|---|
| Version | 0.1.0 |
| Platform | FiveM for GTA V Enhanced (not Legacy) |
| Dependencies | rsg-core, oxmysql |
| Optional | spawnmanager (autospawn is turned off if running) |
| Database tables | Uses rsg_characters from rsg-core |
| Exports | None |
| Commands | None |
| Interface | NUI panel |

## Contents
1. [Installation](#1-installation)
2. [Architecture](#2-architecture)
3. [How it works](#3-how-it-works)
4. [Configuration](#4-configuration)
5. [Items and commands](#5-items-and-commands)
6. [Exports](#6-exports)
7. [Events and callbacks](#7-events-and-callbacks)
8. [Data and database](#8-data-and-database)
9. [Security](#9-security)
10. [Integration examples](#10-integration-examples)
11. [Localisation](#11-localisation)
12. [Server owner how-tos](#12-server-owner-how-tos)
13. [Troubleshooting](#13-troubleshooting)
14. [Known limitations](#14-known-limitations)

## 1. Installation
Start `ensure rsg-character` after rsg-core. No tables or items of its own.

## 2. Architecture
| File | Side | Purpose |
|---|---|---|
| config.lua | shared | Settings |
| server/main.lua | server | List, create, select, delete, validation |
| client/main.lua | client | Camera, appearance, spawn, NUI |
| html/ | NUI | Interface |

## 3. How it works
On join the player is moved to a private routing bucket and shown their characters. Selecting or creating logs them in, returns them to bucket 0, applies the saved appearance and places them at their last position. New characters get 3 water, 3 bread and 1 phone. `/logout` returns to selection.

## 4. Configuration
| Option | Default | Description |
|---|---|---|
| MaxCharacters | 4 | Slots per license |
| AllowDelete | true | Show and allow delete |
| CreatorCoords | 402.92, -996.87, -99.0, 180.0 | Preview location |
| AllowPushToTalkWhileOpen | true | Push-to-talk works with the UI open |
| PushToTalkControls | { 249 } | Controls left enabled |

## 5. Items and commands
No useable items or commands.

## 6. Exports
None. This resource has no exports.

## 7. Events and callbacks
Server callbacks: `rsg-character:getCharacters()`, `select(citizenid)`, `create(info, skin)`, `delete(citizenid)`, `getSkin()`, each prefixed `rsg-character:`. These are internal.

NUI callbacks: preview, camera, rotate, select, create, delete. The resource also listens for `rsg-core:client:playerUnloaded`.

## 8. Data and database
`rsg_characters.skin` stores the appearance as JSON numbers. `charinfo` stores firstname, lastname, nationality, birthdate and gender (0 male, 1 female).

## 9. Security
Names are 2 to 40 characters of letters, spaces, apostrophes or hyphens (non-ASCII bytes are accepted). Birth year must be 1900 to 2015. Skin data is rebuilt from known numeric fields. Select and delete are limited to the player's own license. Creation is locked against double submits.

## 10. Integration examples
```lua
-- client: run something once the player is in
RegisterNetEvent('rsg-core:client:playerLoaded', function(data)
    print(data.charinfo.firstname)
end)
```

## 11. Localisation
en, de, el, es, fr, ja, nl, pl, pt-br, ro. Set with `setr rsg_locale de` in server.cfg (default en). Translations are machine-written and not checked by native speakers.

## 12. Server owner how-tos
Change the slot limit with `Config.MaxCharacters`. Move the preview spot with `Config.CreatorCoords`.

## 13. Troubleshooting
| Problem | Cause / fix |
|---|---|
| Stuck on loading screen | Check the server console for database errors |
| Spawns before selection | Another resource is spawning the player; disable it |

## 14. Known limitations
- Not yet run on a live FiveM for GTA V Enhanced server.
- FiveM Legacy is not a target and is not supported.
- Face features are numbered, not named.
- Clothing is a basic set (top, undershirt, arms, trousers, shoes) chosen by drawable number, with no check that a variant exists. No hats, glasses, makeup or later editing.
- No spawn location picker.

Support: https://rexshack.tebex.store
