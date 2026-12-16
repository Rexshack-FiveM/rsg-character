local function int(v, min, max)
    v = math.tointeger(tonumber(v))
    if not v then return min end
    return math.max(min, math.min(max, v))
end

local function num(v, min, max)
    v = tonumber(v) or 0.0
    if v ~= v then v = 0.0 end
    return math.max(min, math.min(max, v + 0.0))
end

local function cleanName(v)
    if type(v) ~= 'string' then return nil end
    v = v:match('^%s*(.-)%s*$')
    local length = utf8.len(v)
    if not length or length < 2 or length > 30 or v:find('[%c%d<>&"\\]') then return nil end
    return v
end

local function cleanAppearance(a)
    a = type(a) == 'table' and a or {}
    local out = {
        sex = int(a.sex, 0, 1),
        mother = int(a.mother, 0, 45), father = int(a.father, 0, 45),
        mix = num(a.mix, 0.0, 1.0), skin = num(a.skin, 0.0, 1.0),
        hair = int(a.hair, 0, 80), hairColour = int(a.hairColour, 0, 63),
        eyes = int(a.eyes, 0, 31), beard = int(a.beard, -1, 28),
        features = {}, clothes = {},
    }
    local f = type(a.features) == 'table' and a.features or {}
    for i = 1, 20 do out.features[i] = num(f[i], -1.0, 1.0) end
    local c = type(a.clothes) == 'table' and a.clothes or {}
    for key in pairs(Config.Components) do out.clothes[key] = int(c[key], 0, 500) end
    return out
end

local function isolate(src, on)
    if on then SetRoutingBucketPopulationEnabled(1000 + src, false) end -- no NPCs or traffic in the preview
    SetPlayerRoutingBucket(src, on and (1000 + src) or 0)
end

Callback.register('list', function(src)
    if exports['rsg-core']:GetPlayerData(src) then return false end
    isolate(src, true)
    return exports['rsg-core']:GetCharacters(src)
end)

Callback.register('create', function(src, data)
    if type(data) ~= 'table' or exports['rsg-core']:GetPlayerData(src) then return false end
    local first, last = cleanName(data.firstname), cleanName(data.lastname)
    local y, m, d = tostring(data.birthdate):match('^(%d%d%d%d)%-(%d%d)%-(%d%d)$')
    y, m, d = tonumber(y), tonumber(m), tonumber(d)
    if not first or not last or not y or y < 1900 or y > 2010 or m < 1 or m > 12 or d < 1 or d > 31 then return false end
    local slot = int(data.slot, 1, Config.Slots)
    local appearance = cleanAppearance(data.appearance)
    local info = { firstname = first, lastname = last, birthdate = ('%04d-%02d-%02d'):format(y, m, d) }
    return exports['rsg-core']:CreateCharacter(src, slot, info, appearance)
end)

Callback.register('delete', function(src, citizenid)
    if not Config.AllowDelete or type(citizenid) ~= 'string' then return false end
    return exports['rsg-core']:DeleteCharacter(src, citizenid)
end)

Callback.register('play', function(src, citizenid)
    if type(citizenid) ~= 'string' then return false end
    local data = exports['rsg-core']:Login(src, citizenid)
    if not data then return false end
    isolate(src, false)
    return { position = data.position, appearance = data.appearance }
end)

RegisterCommand('logout', function(src)
    if src == 0 then return end
    exports['rsg-core']:Logout(src)
    TriggerClientEvent('rsg-character:client:open', src)
end, true)
