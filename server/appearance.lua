-- Shops, outfits, clothing rooms, /pedmenu and the appearance exports.
local core = exports['rsg-core']
local grants, bags = {}, {} -- per src: { kind, price, expires } and bag expiry; cleared on drop because IDs are reused

MySQL.ready(function()
    MySQL.query([[CREATE TABLE IF NOT EXISTS rsg_outfits (
        id INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
        citizenid VARCHAR(12) NOT NULL,
        name VARCHAR(40) NOT NULL,
        code VARCHAR(10) NULL,
        data TEXT NOT NULL,
        UNIQUE KEY code (code),
        KEY citizenid (citizenid)
    )]])
    MySQL.query([[CREATE TABLE IF NOT EXISTS rsg_face_presets (
        id INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
        citizenid VARCHAR(12) NOT NULL,
        name VARCHAR(40) NOT NULL,
        code VARCHAR(10) NULL,
        data TEXT NOT NULL,
        UNIQUE KEY code (code),
        KEY citizenid (citizenid)
    )]])
    -- Outfits and face presets of deleted characters.
    MySQL.query('DELETE FROM rsg_outfits WHERE citizenid NOT IN (SELECT citizenid FROM rsg_characters)')
    MySQL.query('DELETE FROM rsg_face_presets WHERE citizenid NOT IN (SELECT citizenid FROM rsg_characters)')
end)

local function current(src)
    local d = core:GetPlayerData(src)
    if not d then return nil end
    return Appearance.clean(d.appearance), d
end

local function store(src, a)
    core:SetAppearance(src, a)
    TriggerClientEvent('rsg-character:client:apply', src, a)
end

local function near(src, list, dist)
    local ped = GetPlayerPed(src)
    if ped == 0 then return false end
    local pos = GetEntityCoords(ped)
    for _, c in ipairs(list) do
        if #(pos - vector3(c.x, c.y, c.z)) <= dist then return true end
    end
    return false
end

local function myRooms(d)
    local list = {}
    for _, room in ipairs(Config.ClothingRooms) do
        if d and room.job == d.job.name then list[#list + 1] = room.coords end
    end
    return list
end

local function allowedEntry(src, d, r)
    if r.jobs and d and r.jobs[d.job.name] and (d.job.grade or 0) >= r.jobs[d.job.name] then return true end
    return r.ace ~= nil and IsPlayerAceAllowed(src, r.ace)
end

-- Puts back any restricted piece the player may not wear.
function Restrict(src, d, a, old)
    if a.model then return a end
    for _, r in ipairs(Config.Restricted) do
        if (r.sex == nil or r.sex == a.sex) and not allowedEntry(src, d, r) then
            local key = r.prop or r.part
            local list, oldList = r.prop and a.props or a.components, old and (r.prop and old.props or old.components)
            local v = list[key]
            for _, drawable in ipairs(v and r.drawables or {}) do
                if v[1] == drawable then
                    local back = oldList and oldList[key]
                    list[key] = back and back[1] ~= drawable and { back[1], back[2] } or (r.prop and { -1, 0 } or Appearance.cleanClothes({}, a.sex).components[key])
                end
            end
        end
    end
    return a
end

Callback.register('blocked', function(src)
    local d = core:GetPlayerData(src)
    local out = {}
    for _, r in ipairs(Config.Restricted) do
        if not allowedEntry(src, d, r) then out[#out + 1] = { sex = r.sex, part = r.part, prop = r.prop, drawables = r.drawables } end
    end
    return out
end)

local function pay(src, price)
    return core:RemoveMoney(src, 'cash', price, 'service:appearance') or core:RemoveMoney(src, 'bank', price, 'service:appearance')
end

local function grant(src)
    local g = grants[src]
    if g and g.expires < os.time() then grants[src], g = nil, nil end
    return g
end

Callback.register('purchase', function(src, kind, data)
    local cur, d = current(src)
    if not cur or type(kind) ~= 'string' then return { error = 'failed' } end
    local g, new = grant(src), Appearance.clean(data)
    local sections, price
    if kind == 'pedmenu' then
        if not g or g.kind ~= 'pedmenu' then return { error = 'not_allowed' } end
        sections, price = Appearance.Sections, 0
    else
        local shop = Config.Shops[kind]
        sections = Appearance.ShopSections[kind]
        if not shop or not sections then return { error = 'failed' } end
        if cur.model and kind ~= 'clothing' then return { error = 'freemode_only' } end
        if g and g.kind == kind then
            price = g.price
        elseif near(src, shop.locations, Config.ShopDistance + 2.0) then
            price = shop.price
        else
            return { error = 'too_far' }
        end
    end
    local out = Appearance.merge(cur, new, sections)
    if kind ~= 'pedmenu' then Restrict(src, d, out, cur) end
    if kind == 'tattoo' then
        local had, added = {}, 0
        for _, key in ipairs(cur.tattoos) do had[key] = true end
        for _, key in ipairs(out.tattoos) do if not had[key] then added = added + 1 end end
        price = price * added
    end
    if Appearance.same(out, cur) then price = 0 end
    price = Economy.Price('service', price) -- multipliers and sales tax from the economy
    local coupon = false
    if price > 0 and kind == 'clothing' and Config.CouponItem and exports['rsg-inventory']:RemoveItem(src, Config.CouponItem, 1) == true then
        price, coupon = 0, true -- the coupon pays for this outfit
    end
    if price > 0 and not pay(src, price) then return { error = 'no_money' } end
    if price > 0 then Economy.Collect(price, 'sales tax: appearance') end
    if g and (g.kind == kind or kind == 'pedmenu') then grants[src] = nil end
    core:SetAppearance(src, out)
    if Config.LogAppearance and price > 0 then
        core:Log('character', 'appearance', { src = src, title = 'Appearance purchase', fields = { { name = 'Shop', value = kind }, { name = 'Price', value = '$' .. price } } })
    end
    if coupon and Config.LogCoupon then
        core:Log('character', 'coupon', { src = src, title = 'Clothing coupon redeemed', level = 'info', fields = { { name = 'Item', value = Config.CouponItem } } })
    end
    return { ok = true, appearance = out, paid = price, coupon = coupon }
end)

-- Does the player hold a coupon? Only used to show the price as free; the purchase checks and takes it again.
Callback.register('hasCoupon', function(src)
    return Config.CouponItem and (exports['rsg-inventory']:GetItemCount(src, Config.CouponItem) or 0) > 0 or false
end)

-- The coupon item is created the first time the resource runs (also seeded by rsg-inventory's items sql).
CreateThread(function()
    Wait(2000)
    if not Config.CouponItem or GetResourceState('rsg-inventory') ~= 'started' then return end
    local ok, row = pcall(MySQL.scalar.await, 'SELECT name FROM rsg_items WHERE name = ?', { Config.CouponItem })
    if ok and not row then
        exports['rsg-inventory']:AddItemDefinition(Config.CouponItem, { label = 'Clothing coupon', weight = 10, stack = 20, description = 'Hand it in at a clothing store for a free outfit.' })
    end
end)

-- Outfits ---------------------------------------------------------------------------------------

local function canChange(src, d)
    if bags[src] and bags[src] >= os.time() then return true end
    local g = grant(src)
    if g and g.kind == 'clothing' then return true end
    return near(src, Config.Shops.clothing.locations, Config.ShopDistance + 2.0) or near(src, myRooms(d), Config.ShopDistance + 2.0)
end

local function cleanLabel(v)
    if type(v) ~= 'string' then return nil end
    v = v:match('^%s*(.-)%s*$')
    local length = utf8.len(v)
    if not length or length < 1 or length > 30 or v:find('[%c<>&"\\]') then return nil end
    return v
end

local function own(d, id)
    id = math.tointeger(tonumber(id))
    return id and MySQL.single.await('SELECT * FROM rsg_outfits WHERE id = ? AND citizenid = ?', { id, d.citizenid })
end

local function count(d) return MySQL.scalar.await('SELECT COUNT(*) FROM rsg_outfits WHERE citizenid = ?', { d.citizenid }) or 0 end

local function jobOutfits(src, d, a)
    if not near(src, myRooms(d), Config.ShopDistance + 2.0) or a.model then return nil end
    local list = {}
    for i, o in ipairs(Config.JobOutfits[d.job.name] or {}) do
        if (d.job.grade or 0) >= (o.grade or 0) and o[a.sex] then list[#list + 1] = { index = i, label = o.label } end
    end
    return list
end

-- Every outfit callback takes one table and checks where the player is.
local function outfitCallback(name, fn)
    Callback.register(name, function(src, data)
        local a, d = current(src)
        if not a then return { error = 'failed' } end
        if not canChange(src, d) then return { error = 'too_far' } end
        return fn(src, type(data) == 'table' and data or {}, a, d)
    end)
end

outfitCallback('outfits', function(src, _, a, d)
    local rows = MySQL.query.await('SELECT id, name, code FROM rsg_outfits WHERE citizenid = ? ORDER BY name', { d.citizenid })
    return { list = rows, max = Config.MaxOutfits, job = jobOutfits(src, d, a), civilian = a.civilian ~= nil and jobOutfits(src, d, a) ~= nil }
end)

outfitCallback('saveOutfit', function(_, data, a, d)
    local label = cleanLabel(data.name)
    if not label then return { error = 'invalid_name' } end
    if count(d) >= Config.MaxOutfits then return { error = 'too_many' } end
    local outfit = { sex = a.sex, model = a.model, components = a.components, props = a.props }
    MySQL.insert.await('INSERT INTO rsg_outfits (citizenid, name, data) VALUES (?, ?, ?)', { d.citizenid, label, json.encode(outfit) })
    return { ok = true }
end)

outfitCallback('wearOutfit', function(src, data, a, d)
    local row = own(d, data.id)
    if not row then return { error = 'failed' } end
    local outfit = json.decode(row.data) or {}
    if outfit.sex ~= a.sex or outfit.model ~= a.model then return { error = 'wrong_model' } end
    local out = Restrict(src, d, Appearance.wear(a, Appearance.cleanClothes(outfit, a.sex)), a)
    core:SetAppearance(src, out)
    return { ok = true, appearance = out }
end)

outfitCallback('renameOutfit', function(_, data, _, d)
    local label, row = cleanLabel(data.name), own(d, data.id)
    if not label or not row then return { error = 'invalid_name' } end
    MySQL.update.await('UPDATE rsg_outfits SET name = ? WHERE id = ?', { label, row.id })
    return { ok = true }
end)

outfitCallback('deleteOutfit', function(_, data, _, d)
    local row = own(d, data.id)
    if row then MySQL.update.await('DELETE FROM rsg_outfits WHERE id = ?', { row.id }) end
    return { ok = true }
end)

-- tbl is only ever one of our own two table names, never player input.
local function newCode(tbl)
    local chars, code = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789', nil
    repeat
        code = ''
        for _ = 1, 8 do
            local n = math.random(#chars)
            code = code .. chars:sub(n, n)
        end
    until not MySQL.scalar.await('SELECT 1 FROM ' .. tbl .. ' WHERE code = ?', { code })
    return code
end

outfitCallback('shareOutfit', function(_, data, _, d)
    local row = own(d, data.id)
    if not row then return { error = 'failed' } end
    if row.code then return { ok = true, code = row.code } end
    local code = newCode('rsg_outfits')
    MySQL.update.await('UPDATE rsg_outfits SET code = ? WHERE id = ?', { code, row.id })
    return { ok = true, code = code }
end)

outfitCallback('importOutfit', function(_, data, _, d)
    local code = type(data.code) == 'string' and data.code:upper():match('^%s*([A-Z0-9]+)%s*$')
    local row = code and #code <= 10 and MySQL.single.await('SELECT name, data FROM rsg_outfits WHERE code = ?', { code })
    if not row then return { error = 'bad_code' } end
    if count(d) >= Config.MaxOutfits then return { error = 'too_many' } end
    MySQL.insert.await('INSERT INTO rsg_outfits (citizenid, name, data) VALUES (?, ?, ?)', { d.citizenid, row.name, row.data })
    return { ok = true }
end)

outfitCallback('wearJobOutfit', function(src, data, a, d)
    local list = jobOutfits(src, d, a)
    local index = math.tointeger(tonumber(data.index))
    local o = list and index and Config.JobOutfits[d.job.name][index]
    if not o or (d.job.grade or 0) < (o.grade or 0) or not o[a.sex] then return { error = 'not_allowed' } end
    local out = Appearance.wear(a, o[a.sex])
    out.civilian = a.civilian or { components = a.components, props = a.props }
    core:SetAppearance(src, out)
    return { ok = true, appearance = out }
end)

outfitCallback('wearCivilian', function(src, _, a, d)
    if not a.civilian or not jobOutfits(src, d, a) then return { error = 'failed' } end
    local out = Appearance.wear(a, a.civilian)
    out.civilian = nil
    core:SetAppearance(src, out)
    return { ok = true, appearance = out }
end)

-- Face presets ------------------------------------------------------------------------------------
-- Heritage, features, eyes, hair and head overlays, saved per character and shareable with a code.
-- Loading only fills the editor; the look is saved and paid for through the normal purchase.

local function canPreset(src)
    local g = grant(src)
    if g and (g.kind == 'surgeon' or g.kind == 'barber' or g.kind == 'pedmenu') then return true end
    return near(src, Config.Shops.surgeon.locations, Config.ShopDistance + 2.0) or near(src, Config.Shops.barber.locations, Config.ShopDistance + 2.0)
end

local function ownPreset(d, id)
    id = math.tointeger(tonumber(id))
    return id and MySQL.single.await('SELECT * FROM rsg_face_presets WHERE id = ? AND citizenid = ?', { id, d.citizenid })
end

local function presetCount(d) return MySQL.scalar.await('SELECT COUNT(*) FROM rsg_face_presets WHERE citizenid = ?', { d.citizenid }) or 0 end

local function presetCallback(name, fn)
    Callback.register(name, function(src, data)
        local a, d = current(src)
        if not a or a.model then return { error = 'freemode_only' } end
        if not canPreset(src) then return { error = 'too_far' } end
        return fn(src, type(data) == 'table' and data or {}, a, d)
    end)
end

presetCallback('presets', function(_, _, _, d)
    return { list = MySQL.query.await('SELECT id, name, code FROM rsg_face_presets WHERE citizenid = ? ORDER BY name', { d.citizenid }), max = Config.MaxFacePresets }
end)

presetCallback('savePreset', function(_, data, _, d)
    local label = cleanLabel(data.name)
    if not label then return { error = 'invalid_name' } end
    if presetCount(d) >= Config.MaxFacePresets then return { error = 'too_many' } end
    local face = Appearance.cleanFace(data.appearance)
    MySQL.insert.await('INSERT INTO rsg_face_presets (citizenid, name, data) VALUES (?, ?, ?)', { d.citizenid, label, json.encode(face) })
    return { ok = true }
end)

presetCallback('loadPreset', function(_, data, _, d)
    local row = ownPreset(d, data.id)
    if not row then return { error = 'failed' } end
    return { ok = true, face = Appearance.cleanFace(json.decode(row.data)) }
end)

presetCallback('renamePreset', function(_, data, _, d)
    local label, row = cleanLabel(data.name), ownPreset(d, data.id)
    if not label or not row then return { error = 'invalid_name' } end
    MySQL.update.await('UPDATE rsg_face_presets SET name = ? WHERE id = ?', { label, row.id })
    return { ok = true }
end)

presetCallback('deletePreset', function(_, data, _, d)
    local row = ownPreset(d, data.id)
    if row then MySQL.update.await('DELETE FROM rsg_face_presets WHERE id = ?', { row.id }) end
    return { ok = true }
end)

presetCallback('sharePreset', function(_, data, _, d)
    local row = ownPreset(d, data.id)
    if not row then return { error = 'failed' } end
    if row.code then return { ok = true, code = row.code } end
    local code = newCode('rsg_face_presets')
    MySQL.update.await('UPDATE rsg_face_presets SET code = ? WHERE id = ?', { code, row.id })
    return { ok = true, code = code }
end)

presetCallback('importPreset', function(_, data, _, d)
    local code = type(data.code) == 'string' and data.code:upper():match('^%s*([A-Z0-9]+)%s*$')
    local row = code and #code <= 10 and MySQL.single.await('SELECT name, data FROM rsg_face_presets WHERE code = ?', { code })
    if not row then return { error = 'bad_code' } end
    if presetCount(d) >= Config.MaxFacePresets then return { error = 'too_many' } end
    MySQL.insert.await('INSERT INTO rsg_face_presets (citizenid, name, data) VALUES (?, ?, ?)', { d.citizenid, row.name, json.encode(Appearance.cleanFace(json.decode(row.data))) })
    return { ok = true }
end)

-- rsg-inventory runs this (server side only) when the outfit bag item is used.
AddEventHandler('rsg-character:server:outfitBag', function(src, item)
    if not Config.OutfitBagItem or type(item) ~= 'table' or item.name ~= Config.OutfitBagItem then return end
    bags[src] = os.time() + Config.OutfitBagMinutes * 60
    TriggerClientEvent('rsg-character:client:outfits', src)
end)

-- Admin and everyday commands -------------------------------------------------------------------

RegisterCommand('pedmenu', function(src, args)
    local target = math.tointeger(tonumber(args[1])) or src
    local a = target ~= 0 and current(target)
    if not a then
        if src == 0 then return print(L('usage', '/pedmenu [id]')) end
        return TriggerClientEvent('rsg-core:client:notify', src, L('usage', '/pedmenu [id]'))
    end
    grants[target] = { kind = 'pedmenu', price = 0, expires = os.time() + Config.PedMenuMinutes * 60 }
    TriggerClientEvent('rsg-character:client:pedmenu', target, a)
end, true)

AddEventHandler('rsg-core:server:playerLoaded', function(src, d)
    -- Characters made before 2.2 are upgraded to the new format once.
    if type(d.appearance) ~= 'table' or d.appearance.v ~= 2 then core:SetAppearance(src, Appearance.clean(d.appearance)) end
end)

local function forget(src) grants[src], bags[src] = nil, nil end
AddEventHandler('playerDropped', function() forget(source) end)
AddEventHandler('rsg-core:server:playerUnloaded', forget)

-- Exports ---------------------------------------------------------------------------------------

exports('GetAppearance', function(src) return (current(src)) end)

-- Trusted: other resources may change anything, including the model.
exports('SetAppearance', function(src, a)
    if not core:GetPlayerData(src) then return false end
    store(src, Appearance.clean(a))
    return true
end)

-- Opens a shop anywhere. price overrides the shop's price (0 for free); the grant lasts 10 minutes.
exports('OpenShop', function(src, kind, price)
    if not Config.Shops[kind] or not core:GetPlayerData(src) then return false end
    price = math.tointeger(price) or Config.Shops[kind].price
    grants[src] = { kind = kind, price = math.max(0, price), expires = os.time() + 600 }
    TriggerClientEvent('rsg-character:client:openShop', src, kind, price)
    return true
end)

exports('OpenOutfits', function(src, minutes)
    if not core:GetPlayerData(src) then return false end
    bags[src] = os.time() + (tonumber(minutes) or Config.OutfitBagMinutes) * 60
    TriggerClientEvent('rsg-character:client:outfits', src)
    return true
end)
