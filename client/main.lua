-- Character selection, creation and spawning.
local selecting = false

local function place(c)
    local ped = PlayerPedId()
    RequestCollisionAtCoord(c.x, c.y, c.z)
    SetEntityCoordsNoOffset(ped, c.x, c.y, c.z, false, false, false)
    SetEntityHeading(ped, c.w)
end

-- Stream the area in before showing it, giving up after 10 seconds.
local function loadArea(c)
    local timeout = GetGameTimer() + 10000
    SetFocusPosAndVel(c.x, c.y, c.z, 0.0, 0.0, 0.0)
    NewLoadSceneStartSphere(c.x, c.y, c.z, 50.0, 0)
    while not IsNewLoadSceneLoaded() and GetGameTimer() < timeout do Wait(50) end
    while not HasCollisionLoadedAroundEntity(PlayerPedId()) and GetGameTimer() < timeout do
        RequestCollisionAtCoord(c.x, c.y, c.z)
        Wait(50)
    end
    NewLoadSceneStop()
    ClearFocus()
end

local function refresh()
    local list = Callback.await('list')
    if not list then return end
    SendNUIMessage({ action = 'open', characters = list, slots = Config.Slots, allowDelete = Config.AllowDelete, locale = LocaleTable() })
end

local function show()
    if selecting then return end
    selecting = true
    if Editor.open then Editor.close(false) end
    DoScreenFadeOut(0)
    local c = Config.PreviewCoords
    Editor.mode, Editor.stage = 'create', c
    -- Without spawnmanager the player has never been spawned, so do it here.
    NetworkResurrectLocalPlayer(c.x, c.y, c.z, c.w, 0, false)
    Editor.apply({ sex = 0 })
    place(c)
    FreezeEntityPosition(PlayerPedId(), true)
    SetEntityVisible(PlayerPedId(), true, false)
    loadArea(c)
    NetworkOverrideClockTime(12, 0, 0)
    Wait(500)
    Editor.camera('body')
    DisplayRadar(false)
    SetNuiFocus(true, true)
    refresh()
    DoScreenFadeIn(500)
end

RegisterNetEvent('rsg-character:client:open', show)

RegisterNUICallback('hover', function(data, cb)
    if selecting and not Editor.open and type(data.appearance) == 'table' then Editor.apply(data.appearance) end
    cb({})
end)

RegisterNUICallback('creator', function(data, cb)
    cb({})
    if not selecting then return end
    local starters = {}
    for sex = 0, 1 do
        starters[sex + 1] = {}
        for i, o in ipairs(Config.StarterOutfits[sex] or {}) do starters[sex + 1][i] = { label = o.label, components = o.components, props = o.props } end
    end
    local a = { sex = 0, mother = 21, father = 0, mix = 0.5, skin = 0.5, hair = { 1, 0, 0, 0 } }
    local first = Config.StarterOutfits[0] and Config.StarterOutfits[0][1]
    a = Appearance.clean(a)
    if first then a = Appearance.wear(a, first) end
    Editor.show({
        mode = 'create', stage = Config.PreviewCoords, appearance = a, starters = starters, extra = { slot = data.slot },
        sections = { model = true, heritage = true, hair = true, clothes = true, tattoos = Config.CreationTattoos or nil },
    })
end)

RegisterNUICallback('leaveCreator', function(_, cb)
    Editor.close(false)
    cb({})
end)

RegisterNUICallback('create', function(data, cb)
    local ok = Callback.await('create', data)
    cb({ ok = ok ~= false })
    if ok then
        Editor.close(false)
        refresh()
    end
end)

RegisterNUICallback('delete', function(data, cb)
    Callback.await('delete', data.citizenid)
    cb({})
    refresh()
end)

RegisterNUICallback('play', function(data, cb)
    cb({})
    local result = Callback.await('play', data.citizenid)
    if not result then return end
    DoScreenFadeOut(300)
    Wait(350)
    selecting = false
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'close' })
    Editor.apply(result.appearance)
    Editor.mode, Editor.stage = nil, nil
    -- Stay frozen until the destination has loaded, or the ped falls through the map.
    FreezeEntityPosition(PlayerPedId(), true)
    local p = result.position
    local target = p and vector4(p.x, p.y, p.z, p.w) or Config.Spawn
    NetworkClearClockTimeOverride()
    place(target)
    loadArea(target)
    Editor.destroyCam()
    Wait(1000)
    FreezeEntityPosition(PlayerPedId(), false)
    DisplayRadar(true)
    TriggerEvent('rsg-core:client:spawned') -- restores saved health
    DoScreenFadeIn(800)
end)

CreateThread(function()
    while not NetworkIsSessionStarted() do Wait(100) end
    if GetResourceState('spawnmanager') == 'started' then exports.spawnmanager:setAutoSpawn(false) end
    ShutdownLoadingScreen()
    ShutdownLoadingScreenNui()
    -- Restarting this resource must not send a logged-in player back to the creator.
    if not exports['rsg-core']:GetPlayerData() then show() end
end)
