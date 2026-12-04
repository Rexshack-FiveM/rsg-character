local Core = exports['rsg-core']:GetCoreObject()
local uiFocus, cam = false, nil
local currentModel

local function applyNuiFocus(enable)
    uiFocus = enable
    if enable then
        SetNuiFocus(true, true)
        if Config.AllowPushToTalkWhileOpen then SetNuiFocusKeepInput(true) end
    else
        SetNuiFocusKeepInput(false)
        SetNuiFocus(false, false)
    end
end

CreateThread(function()
    while true do
        if uiFocus and Config.AllowPushToTalkWhileOpen then
            Wait(0)
            for group = 0, 2 do
                DisableAllControlActions(group)
                for _, c in ipairs(Config.PushToTalkControls) do EnableControlAction(group, c, true) end
            end
        else
            Wait(250)
        end
    end
end)

local function applySkin(skin)
    local model = skin.model == 1 and `mp_f_freemode_01` or `mp_m_freemode_01`
    if currentModel ~= model or GetEntityModel(PlayerPedId()) ~= model then
        RequestModel(model)
        while not HasModelLoaded(model) do Wait(0) end
        SetPlayerModel(PlayerId(), model)
        SetModelAsNoLongerNeeded(model)
        SetPedDefaultComponentVariation(PlayerPedId())
        currentModel = model
    end
    local ped = PlayerPedId()
    local function int(v) return math.floor(v or 0) end
    SetPedHeadBlendData(ped, int(skin.mother), int(skin.father), 0, int(skin.mother), int(skin.father), 0,
        (skin.shapeMix or 0.5) + 0.0, (skin.skinMix or 0.5) + 0.0, 0.0, false)
    for i = 1, 20 do SetPedFaceFeature(ped, i - 1, (skin.features and skin.features[i] or 0) + 0.0) end
    SetPedComponentVariation(ped, 2, int(skin.hair), 0, 0)
    SetPedHairColor(ped, int(skin.hairColor), int(skin.hairColor))
    SetPedHeadOverlay(ped, 2, int(skin.eyebrows), 1.0)
    SetPedHeadOverlayColor(ped, 2, 1, int(skin.hairColor), int(skin.hairColor))
    SetPedHeadOverlay(ped, 1, skin.beard and skin.beard >= 0 and int(skin.beard) or 255, 1.0)
    SetPedHeadOverlayColor(ped, 1, 1, int(skin.hairColor), int(skin.hairColor))
    SetPedEyeColor(ped, int(skin.eyeColor))
    SetPedComponentVariation(ped, 11, int(skin.tops), int(skin.topsTexture), 0)
    SetPedComponentVariation(ped, 8, int(skin.undershirt), 0, 0)
    SetPedComponentVariation(ped, 3, int(skin.arms), 0, 0)
    SetPedComponentVariation(ped, 4, int(skin.legs), int(skin.legsTexture), 0)
    SetPedComponentVariation(ped, 6, int(skin.shoes), int(skin.shoesTexture), 0)
end

local function setCamera(view)
    local c = Config.CreatorCoords
    local rad = math.rad(c.w)
    local fx, fy = -math.sin(rad), math.cos(rad)
    local dist, height = 2.8, 0.2
    if view == 'face' then dist, height = 0.9, 0.65 end
    if not cam then cam = CreateCam('DEFAULT_SCRIPTED_CAMERA', true) end
    SetCamCoord(cam, c.x + fx * dist, c.y + fy * dist, c.z + height)
    PointCamAtCoord(cam, c.x, c.y, c.z + height)
    SetCamActive(cam, true)
    RenderScriptCams(true, false, 0, true, true)
end

local function destroyCamera()
    if not cam then return end
    RenderScriptCams(false, false, 0, true, true)
    DestroyCam(cam, false)
    cam = nil
end

local function placeAt(c)
    local ped = PlayerPedId()
    RequestCollisionAtCoord(c.x, c.y, c.z)
    SetEntityCoordsNoOffset(ped, c.x, c.y, c.z, false, false, false)
    SetEntityHeading(ped, c.w or 0.0)
    local timeout = GetGameTimer() + 5000
    while not HasCollisionLoadedAroundEntity(ped) and GetGameTimer() < timeout do Wait(0) end
end

local function openSelection()
    Core.Functions.TriggerCallback('rsg-character:getCharacters', function(data)
        if not data then return end
        DoScreenFadeOut(250)
        Wait(300)
        applySkin({ model = 0, mother = 21, father = 0 })
        local c = Config.CreatorCoords
        NetworkResurrectLocalPlayer(c.x, c.y, c.z, c.w, 0, false)
        placeAt(c)
        FreezeEntityPosition(PlayerPedId(), true)
        SetEntityVisible(PlayerPedId(), false, false)
        DisplayRadar(false)
        setCamera('body')
        ShutdownLoadingScreen()
        ShutdownLoadingScreenNui()
        DoScreenFadeIn(500)
        applyNuiFocus(true)
        local strings = {}
        for k in pairs(Locales.en) do strings[k] = L(k) end
        SendNUIMessage({ action = 'open', data = data, strings = strings })
    end)
end

local function enterWorld()
    DoScreenFadeOut(300)
    Wait(350)
    applyNuiFocus(false)
    SendNUIMessage({ action = 'close' })
    destroyCamera()
    Core.Functions.TriggerCallback('rsg-character:getSkin', function(skin)
        if skin then applySkin(skin) end
        local pos = Core.Functions.GetPlayerData().position or Core.Config.DefaultSpawn
        placeAt(pos)
        local ped = PlayerPedId()
        FreezeEntityPosition(ped, false)
        SetEntityVisible(ped, true, false)
        DisplayRadar(true)
        DoScreenFadeIn(800)
    end)
end

RegisterNUICallback('preview', function(skin, cb)
    SetEntityVisible(PlayerPedId(), skin ~= nil, false)
    if skin and skin.model then
        applySkin(skin)
        FreezeEntityPosition(PlayerPedId(), true)
        SetEntityHeading(PlayerPedId(), Config.CreatorCoords.w)
    else
        SetEntityVisible(PlayerPedId(), false, false)
    end
    cb({})
end)

RegisterNUICallback('camera', function(data, cb)
    setCamera(data.view)
    cb({})
end)

RegisterNUICallback('rotate', function(data, cb)
    local ped = PlayerPedId()
    SetEntityHeading(ped, GetEntityHeading(ped) + (tonumber(data.by) or 0.0))
    cb({})
end)

RegisterNUICallback('select', function(data, cb)
    Core.Functions.TriggerCallback('rsg-character:select', function(ok)
        cb({ ok = ok })
        if ok then enterWorld() end
    end, data.citizenid)
end)

RegisterNUICallback('create', function(data, cb)
    Core.Functions.TriggerCallback('rsg-character:create', function(ok)
        cb({ ok = ok })
        if ok then enterWorld() end
    end, data.info, data.skin)
end)

RegisterNUICallback('delete', function(data, cb)
    Core.Functions.TriggerCallback('rsg-character:delete', function(ok)
        cb({ ok = ok })
        if ok then openSelection() end
    end, data.citizenid)
end)

RegisterNetEvent('rsg-core:client:playerUnloaded', openSelection)

CreateThread(function()
    while not NetworkIsSessionStarted() do Wait(100) end
    if GetResourceState('spawnmanager') == 'started' then exports.spawnmanager:setAutoSpawn(false) end
    Wait(1000)
    if not LocalPlayer.state.isLoggedIn then openSelection() end
end)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= GetCurrentResourceName() then return end
    if uiFocus then applyNuiFocus(false) end
    destroyCamera()
end)
