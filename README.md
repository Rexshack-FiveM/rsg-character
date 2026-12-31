# rsg-character

> **For FiveM for GTA V Enhanced only.** Not tested on FiveM Legacy, and not for RedM.

Character selection, creation, appearance and spawning, plus clothing shops, barbers, tattoo parlours, a plastic surgeon, saved outfits, saved face presets, job clothing rooms and an admin ped menu.

Requires oxmysql and rsg-core 2.3.2 or later. Add `ensure rsg-character` to server.cfg after its dependencies. It creates the `rsg_outfits` and `rsg_face_presets` tables itself (`sql/rsg-character.sql` is the manual option); characters stay in rsg-core's `rsg_characters`.

Settings: `shared/config.lua` (slots, spawn, preview position, shops and prices, clothing rooms, job outfits, restricted clothing, ped list).

See DOCS.md for the API.

ESC leaves the creator and returns to the character list, and closes a shop without paying.

## What's new in 2.8.0
- **Tattoo parlour:** clothes that cover the chosen body part come off by themselves while a player looks at tattoos, and go back on when they leave. Which clothes come off is set in `Config.TattooUndress`. The button that said "Remove all" now says "Remove all tattoos". Not yet tested in game.

## What's new in 2.7.0
- **Work clothes:** garbage collectors get overalls, forklift drivers a reflective vest and pizza riders the game's own Pizza This... outfit, by themselves when they start work. Their own clothes come back when they stop. Outfits and jobs are in `Config.WorkClothes`. Not yet tested in game.

## What's new in 2.5.0
- **Clothing coupon:** the rsg-inventory item `clothing_coupon` (`Config.CouponItem`, the Lucky Wheel in rsg-casino gives it) pays for one outfit at a clothing store. The store shows the price as free with the coupon, and the server takes one coupon when the outfit is bought (only when something changed). Redemptions are logged to Discord (channel `character`, event `coupon`, switch `Config.LogCoupon`). Barber, surgeon and tattoo shops do not take it. New locale key `coupon_free` in all 10 languages. Untested in game.

## What's new in 2.4.0
- New look: icon tabs, SVG icons, sliders with value read-outs and a reset button each, colour swatches for hair and makeup colours (numbered steppers if the game build gives no RGB values), visible focus rings and labelled icon buttons.
- Undo (button or Ctrl+Z, 40 steps), reset this tab, random face, and an eye button on every clothing part to take it off and put it back.
- Third parent for the face blend (`third`, `thirdMix`).
- Face presets: save, load, rename, delete and share faces with an 8 character code at the plastic surgeon, the barber and in /pedmenu (`Config.MaxFacePresets`).

## Credits
Feature ideas come from [illenium-appearance](https://github.com/iLLeniumStudios/illenium-appearance) (MIT). The tattoo list in `shared/tattoos.lua` and the shop locations are converted from its data: Copyright (c) 2021 snakewiz, MIT licence. The code is written for RSG.

## Discord log
Uses the shared webhook system of rsg-core, channel `character`. Set `set rsg_webhook_character "https://discord.com/api/webhooks/..."` (or the default `set rsg_webhook`) in server.cfg. Nothing is sent until a webhook is set.
Characters created and deleted (deletion is an alert), and optionally paid appearance changes (`Config.LogAppearance`).

## Notifications (2.6.0)
Messages to the player now use rsg-core's notification system (needs rsg-core 2.11.0 or newer): each one has a type (info, success, warning or error) and, where it helps, an icon, and players can review them with `/notifications` or silence the quiet ones with `/dnd`. No settings or behaviour changed.

## 2.6.1: fixes

- Deleting a character also deletes its saved face presets straight away (before, they stayed until the next restart).

## 2.6.2: fixes

- Players are no longer invincible while a clothing shop, wardrobe or `/pedmenu` is open. It could be used to escape a fight, and the anti-cheat saw it as god mode. The screen closes when the player dies, as before.
- Unused code removed.

## 2.6.3: fixes

- The editor no longer opens on a player who was knocked out while it was loading.
- The list of shop markers is only worked out again when the job changes.

## 2.6.4: fix
The outfits page no longer shows the word "null" when there are no job outfits or civilian clothes.

## License
Copyright (C) 2026 RexShack. Released under the [GNU General Public License v3.0](LICENSE) (GPLv3). Material from others keeps its own licence, see [THIRD-PARTY-LICENSES.md](THIRD-PARTY-LICENSES.md).
