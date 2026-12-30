-- Work clothes: worn over the saved look while the player is at work (server/work.lua says when).
-- They are never saved, so a logout or a crash in the middle of a shift cannot cost anybody their own clothes.
local current -- the job whose clothes are on, or nil
local outfits = {} -- game outfits already looked up, by name; false when the game did not have it

local function blob(size) return string.blob and string.blob(size) or ('\0'):rep(size) end
local function field(data, n) return (string.unpack('<i4', data, n * 8 + 1)) end -- the game's structs have 8 bytes for each field
local function same(a, b) return (a & 0xFFFFFFFF) == (b & 0xFFFFFFFF) end

-- The drawable and texture of a clothing item, by the hash of its name. New items are at the end, so look from there.
local function find(count, textures, name, hash)
    for d = count - 1, 0, -1 do
        for t = 0, textures(d) - 1 do
            if same(name(d, t), hash) then return { d, t } end
        end
    end
end

-- Reads one of the game's own outfits (its DLC name) for the freemode ped the player is now.
local function lookUp(name)
    local ped, hash = PlayerPedId(), joaat(name)
    local info = blob(256)
    Citizen.InvokeNative(0xB7952076E444979D, hash, info) -- GET_SHOP_PED_OUTFIT
    if not same(field(info, 1), hash) then return end
    local parts, props = {}, {}
    for part, id in pairs(Appearance.Components) do parts[id] = part end
    for part, id in pairs(Appearance.Props) do props[id] = part end
    local out = { components = {}, props = {} }
    for slot = 0, math.min(field(info, 4), 15) - 1 do
        local item = blob(128)
        if Citizen.InvokeNative(0x19F2A026EDF0013F, hash, slot, item, Citizen.ResultAsInteger()) ~= 0 then -- GET_SHOP_PED_OUTFIT_COMPONENT_VARIANT
            local key, number, id = field(item, 0), field(item, 1), field(item, 2)
            local part = parts[id]
            if part and key ~= 0 and key ~= -1 and not same(key, joaat('0')) then
                out.components[part] = find(GetNumberOfPedDrawableVariations(ped, id),
                    function(d) return GetNumberOfPedTextureVariations(ped, id, d) end,
                    function(d, t) return GetHashNameForComponent(ped, id, d, t) end, key)
            elseif number >= 0 and number < 256 then -- clothes of the base game have a number instead of a name
                if part == 'arms' and number < 16 then out.components.arms = { number, 0 }
                elseif part == 'legs' or part == 'shoes' then out.components[part] = { number // 16, number % 16 } end
            end
        end
    end
    for slot = 0, math.min(field(info, 3), 15) - 1 do
        local item = blob(128)
        if Citizen.InvokeNative(0xA9F9C2E0FDE11CBB, hash, slot, item, Citizen.ResultAsInteger()) ~= 0 then -- GET_SHOP_PED_OUTFIT_PROP_VARIANT
            local key, id = field(item, 0), field(item, 2)
            if props[id] and key ~= 0 and key ~= -1 and not same(key, joaat('0')) then
                out.props[props[id]] = find(GetNumberOfPedPropDrawableVariations(ped, id),
                    function(d) return GetNumberOfPedPropTextureVariations(ped, id, d) end,
                    function(d, t) return GetHashNameForProp(ped, id, d, t) end, key)
            end
        end
    end
    return out.components.torso and out or nil -- without a top it was not found
end

local function gameOutfit(name)
    if outfits[name] == nil then
        local ok, res = pcall(lookUp, name)
        outfits[name] = ok and res or false
        if outfits[name] then
            local list = {}
            for _, kind in ipairs({ 'components', 'props' }) do
                for part, v in pairs(res[kind]) do list[#list + 1] = ('%s = { %d, %d }'):format(part, v[1], v[2]) end
            end
            print(('[rsg-character] outfit %s: %s'):format(name, table.concat(list, ', ')))
        else
            print(('[rsg-character] outfit %s not found, using the clothes in the config%s'):format(name, ok and '' or ': ' .. tostring(res)))
        end
    end
    return outfits[name] or nil
end

local function put(ped, clothes)
    for part, v in pairs(clothes.components or {}) do
        local id = Appearance.Components[part]
        if id and v[1] < GetNumberOfPedDrawableVariations(ped, id) then SetPedComponentVariation(ped, id, v[1], v[2] or 0, 0) end
    end
    for part, v in pairs(clothes.props or {}) do
        local id = Appearance.Props[part]
        if id then
            if v[1] < 0 then ClearPedProp(ped, id) else SetPedPropIndex(ped, id, v[1], v[2] or 0, true) end
        end
    end
end

-- Called at the end of every Editor.apply. The editor itself always shows the player's own clothes.
function WearWork(a)
    local def = current and Config.WorkClothes.Jobs[current]
    if not def or a.model or Editor.open or Editor.mode == 'create' then return end
    local clothes = def[a.sex]
    if not clothes then return end
    local ped = PlayerPedId()
    put(ped, Config.WorkClothes.Always)
    put(ped, clothes.outfit and gameOutfit(clothes.outfit) or clothes)
end

local function change(job)
    job = type(job) == 'string' and Config.WorkClothes.Jobs[job] and job or nil
    if job == current then return end
    current = job
    if Editor.open or Editor.mode == 'create' then return end -- closing the editor puts everything on again
    local d = exports['rsg-core']:GetPlayerData()
    if d then Editor.apply(d.appearance) end
end

AddStateBagChangeHandler('rsg_work', nil, function(bag, _, value)
    if bag ~= ('player:%s'):format(GetPlayerServerId(PlayerId())) then return end
    CreateThread(function() change(value) end)
end)
CreateThread(function()
    Wait(1000)
    change(LocalPlayer.state.rsg_work)
end)

AddEventHandler('onResourceStop', function(res)
    if res == GetCurrentResourceName() then change(nil) end
end)
