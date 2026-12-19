# rsg-character

> **For FiveM for GTA V Enhanced only.** Not tested on FiveM Legacy, and not for RedM.

Character selection, creation, appearance and spawning, plus clothing shops, barbers, tattoo parlours, a plastic surgeon, saved outfits, job clothing rooms and an admin ped menu.

Requires oxmysql and rsg-core 2.3.2 or later. Add `ensure rsg-character` to server.cfg after its dependencies. It creates the `rsg_outfits` table itself (`sql/rsg-character.sql` is the manual option); characters stay in rsg-core's `rsg_characters`.

Settings: `shared/config.lua` (slots, spawn, preview position, shops and prices, clothing rooms, job outfits, restricted clothing, ped list).

See DOCS.md for the API.

ESC leaves the creator and returns to the character list, and closes a shop without paying.

## Credits
Feature ideas come from [illenium-appearance](https://github.com/iLLeniumStudios/illenium-appearance) (MIT). The tattoo list in `shared/tattoos.lua` and the shop locations are converted from its data: Copyright (c) 2021 snakewiz, MIT licence. The code is written for RSG.

## Discord log
Uses the shared webhook system of rsg-core, channel `character`. Set `set rsg_webhook_character "https://discord.com/api/webhooks/..."` (or the default `set rsg_webhook`) in server.cfg. Nothing is sent until a webhook is set.
Characters created and deleted (deletion is an alert), and optionally paid appearance changes (`Config.LogAppearance`).
