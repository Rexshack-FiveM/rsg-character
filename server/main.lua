local Core = exports['rsg-core']:GetCoreObject()
local busy = {}

local function license(src) return GetPlayerIdentifierByType(src, 'license') end

local function listCharacters(src)
    local rows = MySQL.query.await('SELECT citizenid, slot, charinfo, money, skin FROM rsg_characters WHERE license = ? ORDER BY slot', { license(src) }) or {}
    local list = {}
    for _, r in ipairs(rows) do
        list[#list + 1] = { citizenid = r.citizenid, slot = r.slot, charinfo = json.decode(r.charinfo),
                            money = json.decode(r.money), skin = r.skin and json.decode(r.skin) or nil }
    end
    return list
end

local function setSelectionBucket(src, selecting)
    SetPlayerRoutingBucket(src, selecting and (1000 + src) or 0)
end

local function cleanName(value)
    if type(value) ~= 'string' then return nil end
    value = value:match('^%s*(.-)%s*$')
    -- bytes >= 128 allow accented and non-Latin letters
    if #value < 2 or #value > 40 or not value:match("^[%a\128-\255 '%-]+$") then return nil end
    return value
end

local function cleanInfo(info)
    if type(info) ~= 'table' then return nil end
    local first, last, nationality = cleanName(info.firstname), cleanName(info.lastname), cleanName(info.nationality)
    local y, m, d = tostring(info.birthdate):match('^(%d%d%d%d)%-(%d%d)%-(%d%d)$')
    y, m, d = tonumber(y), tonumber(m), tonumber(d)
    if not (first and last and nationality and y) then return nil end
    if y < 1900 or y > 2015 or m < 1 or m > 12 or d < 1 or d > 31 then return nil end
    return { firstname = first, lastname = last, nationality = nationality, birthdate = info.birthdate,
             gender = info.gender == 1 and 1 or 0 }
end

-- Rebuild the skin from numbers only so a client cannot store arbitrary data.
local function cleanSkin(skin)
    if type(skin) ~= 'table' then return nil end
    local function num(v) v = tonumber(v); if v and v == v and v >= -1 and v <= 2000 then return v end return 0 end
    local out = {}
    for _, k in ipairs({ 'model', 'mother', 'father', 'shapeMix', 'skinMix', 'hair', 'hairColor', 'eyebrows',
                         'beard', 'eyeColor', 'tops', 'undershirt', 'arms', 'legs', 'shoes',
                         'topsTexture', 'legsTexture', 'shoesTexture' }) do
        out[k] = num(skin[k])
    end
    out.features = {}
    for i = 1, 20 do
        local v = num(type(skin.features) == 'table' and skin.features[i])
        out.features[i] = math.max(-1.0, math.min(1.0, v))
    end
    return out
end

local function newCitizenId()
    local chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789'
    while true do
        local id = ''
        for _ = 1, 8 do
            local i = math.random(#chars)
            id = id .. chars:sub(i, i)
        end
        if not MySQL.scalar.await('SELECT 1 FROM rsg_characters WHERE citizenid = ?', { id }) then return id end
    end
end

Core.Functions.CreateCallback('rsg-character:getCharacters', function(src, cb)
    if Core.Functions.GetPlayer(src) or not license(src) then return cb(nil) end
    setSelectionBucket(src, true)
    cb({ characters = listCharacters(src), max = Config.MaxCharacters, allowDelete = Config.AllowDelete })
end)

Core.Functions.CreateCallback('rsg-character:select', function(src, cb, citizenid)
    if type(citizenid) ~= 'string' or not Core.Functions.Login(src, citizenid) then return cb(false) end
    setSelectionBucket(src, false)
    cb(true)
end)

local function create(src, info, skin)
    info, skin = cleanInfo(info), cleanSkin(skin)
    if not info or not skin or Core.Functions.GetPlayer(src) then return false end
    local used = {}
    for _, c in ipairs(listCharacters(src)) do used[c.slot] = true end
    local slot
    for i = 1, Config.MaxCharacters do
        if not used[i] then slot = i break end
    end
    if not slot then return false end
    local citizenid = newCitizenId()
    local cfg = Core.Config
    MySQL.insert.await('INSERT INTO rsg_characters (citizenid, license, slot, charinfo, money, job, metadata, skin, inventory) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)', {
        citizenid, license(src), slot, json.encode(info), json.encode(cfg.StartingMoney),
        json.encode({ name = 'unemployed', grade = { level = 0 } }), json.encode({ hunger = 100, thirst = 100 }),
        json.encode(skin), json.encode({
            { slot = 1, name = 'water', amount = 3 },
            { slot = 2, name = 'bread', amount = 3 },
            { slot = 3, name = 'phone', amount = 1 },
        }),
    })
    if not Core.Functions.Login(src, citizenid) then return false end
    setSelectionBucket(src, false)
    return true
end

Core.Functions.CreateCallback('rsg-character:create', function(src, cb, info, skin)
    if busy[src] or not license(src) then return cb(false) end
    busy[src] = true
    local ok, result = pcall(create, src, info, skin)
    busy[src] = nil
    if not ok then print(('[rsg-character] create failed: %s'):format(result)) end
    cb(ok and result)
end)

Core.Functions.CreateCallback('rsg-character:delete', function(src, cb, citizenid)
    if not Config.AllowDelete or Core.Functions.GetPlayer(src) or type(citizenid) ~= 'string' then return cb(false) end
    local changed = MySQL.update.await('DELETE FROM rsg_characters WHERE citizenid = ? AND license = ?', { citizenid, license(src) })
    cb(changed == 1)
end)

Core.Functions.CreateCallback('rsg-character:getSkin', function(src, cb)
    local player = Core.Functions.GetPlayer(src)
    if not player then return cb(nil) end
    local skin = MySQL.scalar.await('SELECT skin FROM rsg_characters WHERE citizenid = ?', { player.PlayerData.citizenid })
    cb(skin and json.decode(skin) or nil)
end)

AddEventHandler('playerDropped', function() busy[source] = nil end)
