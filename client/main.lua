local cam, open = nil, false

local function loadModel(sex)
    local model = joaat(Config.Models[sex + 1])
    if GetEntityModel(PlayerPedId()) == model then return end
    local heading = GetEntityHeading(PlayerPedId())
    RequestModel(model)
    while not HasModelLoaded(model) do Wait(0) end
    SetPlayerModel(PlayerId(), model)
    SetModelAsNoLongerNeeded(model)
    SetPedDefaultComponentVariation(PlayerPedId())
    if open then
        -- A model swap makes a new ped, so put it back on the preview spot.
        local c = Config.PreviewCoords
        SetEntityCoordsNoOffset(PlayerPedId(), c.x, c.y, c.z, false, false, false)
        SetEntityHeading(PlayerPedId(), heading)
    end
    FreezeEntityPosition(PlayerPedId(), open)
    SetEntityVisible(PlayerPedId(), true, false)
end

local function apply(a)
    loadModel(a.sex)
    local ped = PlayerPedId()
    SetPedHeadBlendData(ped, a.mother, a.father, 0, a.mother, a.father, 0, a.mix + 0.0, a.skin + 0.0, 0.0, false)
    for i = 1, 20 do SetPedFaceFeature(ped, i - 1, (a.features[i] or 0) + 0.0) end
    SetPedComponentVariation(ped, 2, a.hair, 0, 0)
    SetPedHairColor(ped, a.hairColour, a.hairColour)
    SetPedEyeColor(ped, a.eyes)
    SetPedHeadOverlay(ped, 1, a.beard < 0 and 255 or a.beard, 1.0)
    SetPedHeadOverlayColor(ped, 1, 1, a.hairColour, a.hairColour)
    for key, id in pairs(Config.Components) do
        SetPedComponentVariation(ped, id, a.clothes[key] or 0, 0, 0)
    end
end
exports('ApplyAppearance', apply)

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

local function camera(focus)
    local c = Config.PreviewCoords
    local dist, height = 2.8, 0.2
    if focus == 'face' then dist, height = 0.9, 0.65 end
    -- Use the spot's heading, not the ped's, so rotating turns the ped and not the camera.
    local heading = math.rad(c.w)
    local forward = vector3(-math.sin(heading), math.cos(heading), 0.0)
    if not cam then cam = CreateCam('DEFAULT_SCRIPTED_CAMERA', true) end
    SetCamCoord(cam, c.x + forward.x * dist, c.y + forward.y * dist, c.z + height)
    PointCamAtCoord(cam, c.x, c.y, c.z + height)
    RenderScriptCams(true, false, 0, true, true)
end

local function refresh()
    local list = Callback.await('list')
    if not list then return end
    SendNUIMessage({ action = 'open', characters = list, slots = Config.Slots, allowDelete = Config.AllowDelete, locale = LocaleTable() })
end

local function show()
    if open then return end
    open = true
    DoScreenFadeOut(0)
    local c = Config.PreviewCoords
    -- Without spawnmanager the player has never been spawned, so do it here.
    NetworkResurrectLocalPlayer(c.x, c.y, c.z, c.w, 0, false)
    loadModel(0)
    place(c)
    FreezeEntityPosition(PlayerPedId(), true)
    SetEntityVisible(PlayerPedId(), true, false)
    loadArea(c)
    NetworkOverrideClockTime(12, 0, 0)
    Wait(500)
    camera()
    DisplayRadar(false)
    SetNuiFocus(true, true)
    refresh()
    DoScreenFadeIn(500)
end

RegisterNetEvent('rsg-character:client:open', show)

RegisterNUICallback('preview', function(data, cb)
    if open and data.appearance then apply(data.appearance) camera(data.focus) end
    cb({})
end)

RegisterNUICallback('rotate', function(data, cb)
    if open then SetEntityHeading(PlayerPedId(), GetEntityHeading(PlayerPedId()) + (tonumber(data.by) or 0)) end
    cb({})
end)

RegisterNUICallback('create', function(data, cb)
    local ok = Callback.await('create', data)
    cb({ ok = ok ~= false })
    if ok then refresh() end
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
    open = false
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'close' })
    apply(result.appearance)
    -- Stay frozen until the destination has loaded, or the ped falls through the map.
    FreezeEntityPosition(PlayerPedId(), true)
    local p = result.position
    local target = p and vector4(p.x, p.y, p.z, p.w) or Config.Spawn
    NetworkClearClockTimeOverride()
    place(target)
    loadArea(target)
    RenderScriptCams(false, false, 0, true, true)
    if cam then DestroyCam(cam, false) cam = nil end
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
