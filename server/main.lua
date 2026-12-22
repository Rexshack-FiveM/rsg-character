local function int(v, min, max)
    v = math.tointeger(tonumber(v))
    if not v then return min end
    return math.max(min, math.min(max, v))
end

local function cleanName(v)
    if type(v) ~= 'string' then return nil end
    v = v:match('^%s*(.-)%s*$')
    local length = utf8.len(v)
    if not length or length < 2 or length > 30 or v:find('[%c%d<>&"\\]') then return nil end
    return v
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
    -- Reject dates that do not exist, such as 31 February.
    if os.date('!%Y-%m-%d', os.time({ year = y, month = m, day = d, hour = 12 })) ~= ('%04d-%02d-%02d'):format(y, m, d) then return false end
    local slot = int(data.slot, 1, Config.Slots)
    -- New characters are always freemode peds, with tattoos only if the config allows it.
    local appearance = Appearance.clean(data.appearance)
    appearance.model, appearance.civilian = nil, nil
    if not Config.CreationTattoos then appearance.tattoos = {} end
    Restrict(src, nil, appearance)
    local info = { firstname = first, lastname = last, birthdate = ('%04d-%02d-%02d'):format(y, m, d) }
    local res = exports['rsg-core']:CreateCharacter(src, slot, info, appearance)
    if res then
        exports['rsg-core']:Log('character', 'create', { src = src, title = 'Character created', level = 'success', fields = {
            { name = 'Name', value = first .. ' ' .. last }, { name = 'Born', value = info.birthdate }, { name = 'Slot', value = slot } } })
    end
    return res
end)

Callback.register('delete', function(src, citizenid)
    if not Config.AllowDelete or type(citizenid) ~= 'string' then return false end
    local ok = exports['rsg-core']:DeleteCharacter(src, citizenid)
    if ok then
        MySQL.update('DELETE FROM rsg_outfits WHERE citizenid = ?', { citizenid })
        MySQL.update('DELETE FROM rsg_face_presets WHERE citizenid = ?', { citizenid })
        exports['rsg-core']:Log('character', 'delete', { src = src, title = 'Character deleted', level = 'alert', fields = { { name = 'Citizen ID', value = citizenid:sub(1, 12) } } })
    end
    return ok
end)

Callback.register('play', function(src, citizenid)
    if type(citizenid) ~= 'string' then return false end
    local data = exports['rsg-core']:Login(src, citizenid)
    if not data then return false end
    isolate(src, false)
    return { position = data.position, appearance = Appearance.clean(data.appearance) }
end)

RegisterCommand('logout', function(src)
    if src == 0 then return end
    exports['rsg-core']:Logout(src)
    TriggerClientEvent('rsg-character:client:open', src)
end, true)
