# rsg-character documentation

> **For FiveM for GTA V Enhanced only.** Not tested on FiveM Legacy, and not for RedM.

## Overview
Character selection, creation, appearance and spawning, and everything that changes a character's look afterwards: clothing shops, barbers, tattoo parlours, the plastic surgeon, saved outfits, job clothing rooms, the outfit bag and the admin ped menu.

## Configuration
Settings: `shared/config.lua`.

- `Config.PreviewCoords` is where the character stands during creation and selection, and its heading sets the camera direction. The z value is the middle of the ped (about 1 m above the ground) and must be outdoors or in an interior the game has loaded. `Config.Spawn` is where a new character enters the world. Each player is in a private routing bucket with no NPCs or traffic while choosing.
- `Config.Bare` is what a freemode ped wears with nothing on; `Config.StarterOutfits` are offered in the creator (the first one is put on by default). `Config.CreationTattoos` lets new characters pick tattoos for free.
- `Config.Shops`: price, blip and locations of each shop type (`clothing`, `barber`, `tattoo`, `surgeon`). The price is paid once per visit that changes something (per new tattoo in tattoo parlours), from cash first, then bank. `Config.ShopDistance` is how close the player must stand.
- `Config.MaxOutfits`, `Config.OutfitBagItem`, `Config.OutfitBagMinutes`: saved outfits and the outfit bag.
- `Config.ClothingRooms` and `Config.JobOutfits`: job locker rooms and the outfits each grade may wear. The drawable numbers shipped are examples; check them in game.
- `Config.Restricted`: clothing only some jobs (from a grade) or ace holders may pick, for example VIP clothing.
- `Config.Peds` and `Config.PedMenuMinutes`: models `/pedmenu` can turn a player into.

## What each place may change
The server never stores what the client sends as it is. It cleans every value, then copies only the part of the look the place may change onto the saved look:

| Place | Changes |
| --- | --- |
| Character creator | Everything except the ped model (tattoos only with `Config.CreationTattoos`) |
| Clothing shop | Clothes and accessories |
| Barber | Hair, eye colour, beard, eyebrows, chest hair and makeup |
| Plastic surgeon | Parents, resemblance, skin tone and face shape |
| Tattoo parlour | Tattoos (removing them is free) |
| `/pedmenu` | Everything, including the ped model, for 10 minutes or one save |
| Outfits | The clothes and accessories of a saved outfit, or a job outfit |

Shops check that the player is standing at one (unless opened with the `OpenShop` export), and nothing is charged when nothing changed. Restricted clothing is put back to what the player wore before.

## Editor
Tabs: Identity (creation only), Body, Heritage, Face (20 named features), Hair, Makeup (13 head overlays with opacity and colours), Clothes (10 components with variants), Accessories (hats, glasses, ears, watches, bracelets), Tattoos (775 game tattoos by zone, with search), Outfits. Limits are read from the game, so addon clothing shows up. Camera presets (face, torso, body, legs, feet), drag on the game view to turn the ped, scroll to zoom, a hands-up pose, a random outfit button, and face codes to copy a face as text and paste it back.

Editor tools: undo (button or Ctrl+Z, 40 steps), reset this tab, a reset button on every heritage, face and opacity slider, random face, random outfit, and an eye button on every clothing part that takes it off and puts it back as it was. Hair and makeup colours are swatches when the game gives their RGB values (`GetPedHairRgbColor`, `GetPedMakeupRgbColor`, read once per editor open); otherwise they are numbered steppers. Heritage has a third parent (`third`) and its mix (`thirdMix`).

## Face presets
Tab Presets at the plastic surgeon, the barber and in /pedmenu (freemode characters only). A preset keeps heritage (with the third parent), the 20 face features, eyes, hair and the head overlays. Loading one only fills the editor: the look is saved and paid for by the normal Save, so shop prices and restrictions still apply, and a barber only takes the hair, eyes and overlays. Players can rename, delete and share a preset with an 8 character code that another player imports. `Config.MaxFacePresets` (10) limits how many a character has. The server checks the player is at a surgeon or barber, or has a shop grant, and cleans every preset on save and load. Presets are stored in `rsg_face_presets`; those of deleted characters are removed at start. Nothing is logged to Discord for presets.

## Outfits
Saved at clothing shops, at the player's job clothing room, or anywhere for a few minutes after using the outfit bag. Players can save what they wear, wear, rename and delete outfits, and share one with an 8 character code that another player imports. Job clothing rooms also list the job's outfits for the player's grade, and a Civilian clothes button puts back what they wore before.

## API
Client exports: `ApplyAppearance(appearance)`, `GetAppearance()`, `OpenOutfits()`.

Server exports:
- `GetAppearance(src)`: the saved appearance.
- `SetAppearance(src, appearance)`: cleans, saves and puts it on. Trusted, so it may change anything.
- `OpenShop(src, kind, price)`: opens a shop wherever the player is; `price` overrides the shop's (0 for free). The grant lasts 10 minutes.
- `OpenOutfits(src, minutes)`: opens the outfit menu wherever the player is.

Commands: `/reloadskin` (everyone, puts the saved look back on), `/pedmenu [id]` and `/logout` (ace restricted).

rsg-inventory item `outfitbag` opens the outfit menu (server event `rsg-character:server:outfitBag`, not callable by clients).

## Appearance format
`{ v = 2, sex, model?, mother, father, third, mix, thirdMix, skin, features[20], eyes, hair = { style, texture, colour, highlight }, overlays = { name = { style, opacity, colour, colour2 } }, components = { part = { drawable, texture } }, props = { part = { drawable, texture } }, tattoos = { 'collection:overlay' }, civilian? }`. Characters saved by 2.1 are converted when they log in.

## Database
Uses `rsg_characters` through rsg-core, `rsg_outfits` and `rsg_face_presets` (created at start; `sql/rsg-character.sql` is the manual option, and the txAdmin recipe imports it). Outfits and face presets of deleted characters are removed.

## Languages
en, de, el, es, fr, ja, nl, pl, pt-br, ro

## Known limitations
Not yet run on a live Enhanced server. Tattoo names and ped model names are in English. No hair fades, auto-arms or clothing thumbnails. A ped model change from `/pedmenu` drops weapons the ped was holding.

## Controls
E opens a shop or clothing room. ESC leaves the creator and returns to the character list, or closes a shop without paying.

## Discord log
Uses the shared webhook system of rsg-core, channel `character`. Set `set rsg_webhook_character "https://discord.com/api/webhooks/..."` (or the default `set rsg_webhook`) in server.cfg. Nothing is sent until a webhook is set.
Characters created and deleted (deletion is an alert), and optionally paid appearance changes (`Config.LogAppearance`).
Entries are embeds with the player, character, job, Discord mention, license and position. Use `/webhooktest character` to check it. See the rsg-core DOCS.md for every option.

## Colour blindness
Good and bad states use a teal and an orange (and a vermillion for solid buttons with white text) instead of green and red, so they stay apart for red-green colour blindness. State is also shown by a sign, symbol, label or position, not by colour alone.

## Clothing coupon (2.5.0)
Item `clothing_coupon` (`Config.CouponItem`; created on start if missing and seeded by rsg-inventory's items sql). In the `purchase` callback, for the clothing store only and only when the price is above 0 (something changed), the server removes one coupon with `RemoveItem` and charges nothing; if the removal fails the normal price is paid. The client only asks the callback `hasCoupon` to show the price as free; it is never trusted. Logged to the `character` Discord channel as `coupon` when `Config.LogCoupon` is on. Grants with their own price (`OpenShop`) and other shop kinds do not use it.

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

## Work clothes (2.7.0)
Players at work in one of the jobs in `Config.WorkClothes.Jobs` wear that job's clothes. Now: `garbage` (during a round), `forklift` and `pizza` (during a shift).

- **When:** once a second `server/work.lua` asks the job's own export (`resource`, `duty`) whether the player is at work, and sets the player's state bag `rsg_work` to the job or nil. The job resources have no code for it, so any reason a shift ends also takes the clothes off.
- **How:** `client/work.lua` puts the clothes on over the saved look at the end of every `Editor.apply`. They are never saved: after a logout, a crash or a restart the player has their own clothes. The clothing shop and the outfits page show and save the player's own clothes; the work clothes come back when the page closes.
- **Another job:** add a line to `Config.WorkClothes.Jobs` with the job name from rsg-core, `resource`, `duty`, and the parts for `[0]` (men) and `[1]` (women) as `{ drawable, texture }`. Parts not listed stay as they are.
- **Game outfits:** `outfit` is the name of an outfit of the game. The client looks its parts up and prints them once in the F8 console. When it is not found, the parts next to it are worn, and F8 says so.
- Players with a ped model from `/pedmenu` keep their look. `Enabled = false` turns it all off.
- Nothing is logged to Discord: the jobs log their own shifts.

Check in game: sleeves and hands of all three outfits for men and women, the vest over the shirt, and what F8 says about the pizza outfit.

## Clothes off for tattoos (2.8.0)
On the tattoo page (tattoo parlour, `/pedmenu`, and the creator with `Config.CreationTattoos`) the clothes over the chosen body part come off: the top for torso and arms (and watch and bracelet for arms), the top, mask, hat, glasses and earrings for the head, trousers and shoes for the legs. `Config.TattooUndress` lists the parts for each zone; an empty table (`torso = {}`) keeps the clothes on. What is worn instead comes from `Config.Bare`.

It is only the preview: the page sends the zone with each `preview`, and the client takes the parts off a copy of the look. The look that is saved and paid for keeps its clothes. Choosing another body part, another tab, saving, closing or dying puts them back on. Other players nearby see the player undressed for that time.

The button "Remove all tattoos" (locale key `remove_all`) takes every tattoo off the preview. It is free, is only saved with Save, and can be undone with Ctrl+Z.

Check in game: that each body part is really bare for men and women, and that the clothes are back after saving and after closing.
