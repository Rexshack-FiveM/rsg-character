-- Shops, clothing rooms, outfits and commands.
local blips, points = {}, {}

local function help(text)
    BeginTextCommandDisplayHelp('STRING')
    AddTextComponentSubstringPlayerName(text)
    EndTextCommandDisplayHelp(0, false, false, -1)
end

local function addBlips()
    for kind, shop in pairs(Config.Shops) do
        if shop.blip then
            for _, loc in ipairs(shop.locations) do
                local b = AddBlipForCoord(loc.x, loc.y, loc.z)
                SetBlipSprite(b, shop.blip.sprite)
                SetBlipColour(b, shop.blip.colour or 0)
                SetBlipScale(b, shop.blip.scale or 0.7)
                SetBlipAsShortRange(b, true)
                BeginTextCommandSetBlipName('STRING')
                AddTextComponentSubstringPlayerName(L('shop_' .. kind))
                EndTextCommandSetBlipName(b)
                blips[#blips + 1] = b
            end
        end
    end
end

-- Only made again when the job changes: the record changes with every dollar and every item.
local builtFor
local function buildPoints(data)
    local job = data and data.job.name
    if job == builtFor then return end
    points, builtFor = {}, job
    if not data then return end
    for kind, shop in pairs(Config.Shops) do
        for _, loc in ipairs(shop.locations) do points[#points + 1] = { coords = loc, kind = kind, label = L('shop_' .. kind) } end
    end
    for _, room in ipairs(Config.ClothingRooms) do
        if room.job == job then points[#points + 1] = { coords = room.coords, kind = 'room', label = L('clothing_room') } end
    end
end
AddEventHandler('rsg-core:client:dataChanged', buildPoints)

local function current()
    local d = exports['rsg-core']:GetPlayerData()
    return d and d.appearance
end

local function openShop(kind, price)
    local a = current()
    if not a or Editor.open or IsEntityDead(PlayerPedId()) then return end
    a = Appearance.clean(a)
    if not Config.Shops[kind] then return end
    if a.model and kind ~= 'clothing' then return exports['rsg-core']:Notify(L('freemode_only'), 'warn') end
    local coupon = false
    if not price and kind == 'clothing' and Config.CouponItem and Callback.await('hasCoupon') then coupon = true end
    Editor.show({
        mode = 'shop', kind = kind, appearance = a, sections = Appearance.ShopSections[kind], coupon = coupon,
        price = coupon and 0 or price or Config.Shops[kind].price, outfits = kind == 'clothing',
        focus = (kind == 'barber' or kind == 'surgeon') and 'face' or 'body',
    })
end

local function openOutfits()
    local a = current()
    if not a or Editor.open or IsEntityDead(PlayerPedId()) then return end
    Editor.show({ mode = 'outfits', appearance = a, sections = {}, outfits = true })
end

RegisterNetEvent('rsg-character:client:openShop', openShop) -- from the server's OpenShop export
RegisterNetEvent('rsg-character:client:outfits', openOutfits)

RegisterNetEvent('rsg-character:client:pedmenu', function(a)
    if Editor.open then Editor.close(true) end
    Editor.show({ mode = 'pedmenu', appearance = a, sections = { model = true, heritage = true, hair = true, clothes = true, tattoos = true } })
end)

-- The server changed the look (outfit, export, admin): put it on.
RegisterNetEvent('rsg-character:client:apply', function(a)
    if Editor.open then Editor.saved = Appearance.clean(a) end
    Editor.apply(a)
end)

CreateThread(function()
    addBlips()
    buildPoints(exports['rsg-core']:GetPlayerData())
    while true do
        local sleep = 1000
        if #points > 0 and not Editor.open then
            local pos = GetEntityCoords(PlayerPedId())
            for _, p in ipairs(points) do
                local away = #(pos - p.coords)
                if away < 10.0 then
                    sleep = 0
                    DrawMarker(2, p.coords.x, p.coords.y, p.coords.z + 0.2, 0, 0, 0, 0, 0, 0, 0.2, 0.2, 0.2, 245, 158, 11, 160, false, true, 2, false, nil, nil, false)
                    if away <= Config.ShopDistance then
                        help(L('press_open', p.label))
                        if IsControlJustReleased(0, 38) then -- E
                            if p.kind == 'room' then openOutfits() else openShop(p.kind) end
                        end
                    end
                end
            end
        end
        Wait(sleep)
    end
end)

-- Outfit menu actions. The server does the checks and sends the new look back.
local function outfitCall(name)
    RegisterNUICallback(name, function(data, cb)
        if not Editor.open or Editor.mode == 'create' then return cb({}) end
        local result = Callback.await(name, data)
        if type(result) == 'table' and result.appearance then
            Editor.saved = result.appearance
            Editor.apply(result.appearance)
        end
        if type(result) == 'table' and result.error then result.error = L(result.error) end
        cb(type(result) == 'table' and result or { error = L('failed') })
    end)
end
for _, name in ipairs({ 'outfits', 'saveOutfit', 'wearOutfit', 'renameOutfit', 'deleteOutfit', 'shareOutfit', 'importOutfit', 'wearJobOutfit', 'wearCivilian', 'presets', 'savePreset', 'loadPreset', 'renamePreset', 'deletePreset', 'sharePreset', 'importPreset' }) do
    outfitCall(name)
end

local lastReload = 0
RegisterCommand('reloadskin', function()
    local a = current()
    if not a or Editor.open or GetGameTimer() - lastReload < 5000 then return end
    lastReload = GetGameTimer()
    Editor.apply(a)
end, false)

AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    for _, b in ipairs(blips) do RemoveBlip(b) end
end)

exports('OpenOutfits', openOutfits)
