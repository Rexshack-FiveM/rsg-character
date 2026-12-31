-- Applying appearances, and the editor used by the creator, shops and /pedmenu.
Editor = { open = false } -- mode ('create', 'shop', 'pedmenu', 'outfits'), kind, stage (vector4), saved
local cam, zoom, focus, posed = nil, 1.0, 'body', false
local Focus = { face = { 0.9, 0.65 }, torso = { 1.5, 0.35 }, body = { 2.8, 0.2 }, legs = { 1.6, -0.45 }, feet = { 1.2, -0.8 } }

local function loadModel(name)
    local model = joaat(name)
    if GetEntityModel(PlayerPedId()) == model then return end
    if not IsModelInCdimage(model) then return end
    local ped = PlayerPedId()
    local heading, health, armour = GetEntityHeading(ped), GetEntityHealth(ped), GetPedArmour(ped)
    RequestModel(model)
    local timeout = GetGameTimer() + 5000
    while not HasModelLoaded(model) and GetGameTimer() < timeout do Wait(0) end
    if not HasModelLoaded(model) then return end
    SetPlayerModel(PlayerId(), model)
    SetModelAsNoLongerNeeded(model)
    ped = PlayerPedId()
    SetPedDefaultComponentVariation(ped)
    -- A model swap makes a new ped, so put it back where the old one was.
    if Editor.stage then
        local c = Editor.stage
        SetEntityCoordsNoOffset(ped, c.x, c.y, c.z, false, false, false)
        SetEntityHeading(ped, heading)
        FreezeEntityPosition(ped, true)
    end
    if Editor.mode ~= 'create' and health > 100 then
        SetPedMaxHealth(ped, 200)
        SetEntityHealth(ped, health)
        SetPedArmour(ped, armour)
    end
    SetEntityVisible(ped, true, false)
end

local function apply(a)
    a = Appearance.clean(a)
    loadModel(a.model or Config.Models[a.sex + 1])
    local ped = PlayerPedId()
    if not a.model then
        SetPedHeadBlendData(ped, a.mother, a.father, a.third, a.mother, a.father, a.third, a.mix, a.skin, a.thirdMix, false)
        for i = 1, 20 do SetPedFaceFeature(ped, i - 1, a.features[i]) end
        SetPedComponentVariation(ped, 2, a.hair[1], a.hair[2], 0)
        SetPedHairColor(ped, a.hair[3], a.hair[4])
        SetPedEyeColor(ped, a.eyes)
        for name, o in pairs(Appearance.Overlays) do
            local v = a.overlays[name]
            SetPedHeadOverlay(ped, o[1], v[1] < 0 and 255 or v[1], v[2])
            if o[2] > 0 then SetPedHeadOverlayColor(ped, o[1], o[2], v[3], v[4]) end
        end
    end
    for part, id in pairs(Appearance.Components) do
        local v = a.components[part]
        SetPedComponentVariation(ped, id, v[1], v[2], 0)
    end
    for part, id in pairs(Appearance.Props) do
        local v = a.props[part]
        if v[1] < 0 then ClearPedProp(ped, id) else SetPedPropIndex(ped, id, v[1], v[2], true) end
    end
    ClearPedDecorations(ped)
    if not a.model then
        for _, key in ipairs(a.tattoos) do
            local t = Appearance.TattooByKey[key]
            local overlay = a.sex == 1 and t[4] or t[3]
            if overlay ~= '' then AddPedDecorationFromHashes(ped, joaat(t[2]), joaat(overlay)) end
        end
    end
    WearWork(a) -- client/work.lua
end
Editor.apply = apply

-- A copy of the look without the clothes that cover a tattoo zone. Only for the preview, never saved.
local function undress(a, zone)
    local off = Config.TattooUndress[zone]
    a = Appearance.clean(a)
    if not off or a.model then return a end
    local bare = Config.Bare[a.sex] or {}
    for _, part in ipairs(off.components or {}) do a.components[part] = bare[part] or { 0, 0 } end
    for _, part in ipairs(off.props or {}) do a.props[part] = { -1, 0 } end
    return a
end

-- How many drawables, textures and colours the current ped has, for the editor's steppers.
local function limits()
    local ped = PlayerPedId()
    local l = { components = {}, props = {}, overlays = {}, hairColours = GetNumHairColors(), makeupColours = GetNumMakeupColors() }
    for part, id in pairs(Appearance.Components) do
        l.components[part] = { GetNumberOfPedDrawableVariations(ped, id), GetNumberOfPedTextureVariations(ped, id, GetPedDrawableVariation(ped, id)) }
    end
    for part, id in pairs(Appearance.Props) do
        local d = GetPedPropIndex(ped, id)
        l.props[part] = { GetNumberOfPedPropDrawableVariations(ped, id), d >= 0 and GetNumberOfPedPropTextureVariations(ped, id, d) or 0 }
    end
    l.hair = { GetNumberOfPedDrawableVariations(ped, 2), GetNumberOfPedTextureVariations(ped, 2, GetPedDrawableVariation(ped, 2)) }
    for name, o in pairs(Appearance.Overlays) do l.overlays[name] = GetPedHeadOverlayNum(o[1]) end
    return l
end

local function camera(ease)
    local s, f = Editor.stage, Focus[focus] or Focus.body
    -- Use the stage's heading, not the ped's, so rotating turns the ped and not the camera.
    local heading = math.rad(s.w)
    local dist = f[1] * zoom
    if not cam then cam = CreateCam('DEFAULT_SCRIPTED_CAMERA', true) end
    SetCamCoord(cam, s.x - math.sin(heading) * dist, s.y + math.cos(heading) * dist, s.z + f[2])
    PointCamAtCoord(cam, s.x, s.y, s.z + f[2])
    RenderScriptCams(true, ease == true, 500, true, true)
end
Editor.camera = function(name) focus = name or 'body' zoom = 1.0 camera() end

local function setPose(on)
    local ped = PlayerPedId()
    if on then
        RequestAnimDict('missminuteman_1ig_2')
        local timeout = GetGameTimer() + 2000
        while not HasAnimDictLoaded('missminuteman_1ig_2') and GetGameTimer() < timeout do Wait(0) end
        TaskPlayAnim(ped, 'missminuteman_1ig_2', 'handsup_base', 8.0, 8.0, -1, 49, 0, false, false, false)
    elseif posed then
        ClearPedTasks(ped)
    end
    posed = on
end

-- Push-to-talk keeps working while the editor has focus; every other control is blocked.
local function focusLoop()
    SetNuiFocus(true, true)
    SetNuiFocusKeepInput(true)
    CreateThread(function()
        while Editor.open do
            DisableAllControlActions(0)
            DisableAllControlActions(1)
            DisableAllControlActions(2)
            EnableControlAction(0, 249, true) -- INPUT_PUSH_TO_TALK
            if IsEntityDead(PlayerPedId()) then Editor.close(true) end
            Wait(0)
        end
    end)
end

-- RGB values of the hair and makeup colour ids, for the colour swatches. If the game build has no such
-- native, the lists stay empty and the editor falls back to numbered steppers.
local colourList
local function colours()
    if colourList then return colourList end
    colourList = { hair = {}, makeup = {} }
    local function collect(fn, count, out)
        if type(fn) ~= 'function' then return end
        for i = 0, count - 1 do
            local ok, r, g, b = pcall(fn, i)
            if not ok or type(r) ~= 'number' or type(g) ~= 'number' or type(b) ~= 'number' then
                for k in pairs(out) do out[k] = nil end
                return
            end
            out[i + 1] = { r, g, b }
        end
    end
    collect(GetPedHairRgbColor, GetNumHairColors(), colourList.hair)
    collect(GetPedMakeupRgbColor, GetNumMakeupColors(), colourList.makeup)
    return colourList
end

local tattooList
local function tattoos()
    if tattooList then return tattooList end
    tattooList = {}
    for _, t in ipairs(Tattoos) do tattooList[#tattooList + 1] = { t.key, t[1], t[5], t[3] ~= '', t[4] ~= '' } end
    return tattooList
end

-- opts: mode, kind (shop type), sections, appearance, stage, extra (sent as is to the page).
function Editor.show(opts)
    if Editor.open then return end
    Editor.open, Editor.mode, Editor.kind = true, opts.mode, opts.kind
    local ped = PlayerPedId()
    Editor.stage = opts.stage or vector4(GetEntityCoords(ped), GetEntityHeading(ped))
    Editor.saved = Appearance.clean(opts.appearance)
    focus, zoom = opts.focus or 'body', 1.0
    if opts.mode ~= 'create' then
        FreezeEntityPosition(ped, true)
        ClearPedTasksImmediately(ped)
    end
    apply(Editor.saved)
    camera(opts.mode ~= 'create')
    DisplayRadar(false)
    if opts.mode ~= 'create' then focusLoop() end
    local blocked = Callback.await('blocked') or {}
    if not Editor.open then return end -- closed (the player died) while the server answered
    SendNUIMessage({
        action = 'editor', mode = opts.mode, kind = opts.kind, sections = opts.sections, appearance = Editor.saved,
        limits = limits(), price = opts.price, blocked = blocked, tattoos = opts.sections.tattoos and tattoos() or nil,
        peds = opts.sections.model and Config.Peds or nil, starters = opts.starters, extra = opts.extra,
        outfits = opts.outfits, focus = focus, locale = LocaleTable(), bare = Config.Bare, colours = colours(),
        presets = opts.mode ~= 'create' and (opts.sections.heritage or opts.sections.hair) and not Editor.saved.model or false,
        maxPresets = Config.MaxFacePresets, coupon = opts.coupon or false,
    })
end

function Editor.close(restore)
    if not Editor.open then return end
    Editor.open = false
    setPose(false)
    SendNUIMessage({ action = 'closeEditor' })
    if Editor.mode == 'create' then return end
    SetNuiFocusKeepInput(false)
    SetNuiFocus(false, false)
    if restore and Editor.saved then apply(Editor.saved) end
    local ped = PlayerPedId()
    Editor.stage = nil
    FreezeEntityPosition(ped, false)
    RenderScriptCams(false, true, 500, true, true)
    if cam then DestroyCam(cam, false) cam = nil end
    DisplayRadar(true)
end

function Editor.destroyCam()
    RenderScriptCams(false, false, 0, true, true)
    if cam then DestroyCam(cam, false) cam = nil end
end

RegisterNUICallback('preview', function(data, cb)
    if not Editor.open or type(data.appearance) ~= 'table' then return cb({}) end
    apply(data.zone and undress(data.appearance, data.zone) or data.appearance)
    if data.focus then focus = data.focus camera() end
    cb({ limits = limits() })
end)

RegisterNUICallback('camera', function(data, cb)
    if Editor.open then
        if Focus[data.focus] then focus, zoom = data.focus, 1.0 end
        if tonumber(data.zoom) then zoom = math.max(0.4, math.min(1.6, zoom + tonumber(data.zoom))) end
        camera()
    end
    cb({})
end)

RegisterNUICallback('rotate', function(data, cb)
    if Editor.open then SetEntityHeading(PlayerPedId(), GetEntityHeading(PlayerPedId()) + (tonumber(data.by) or 0)) end
    cb({})
end)

RegisterNUICallback('pose', function(_, cb)
    if Editor.open then setPose(not posed) end
    cb({ on = posed })
end)

-- Paying in a shop, or saving from /pedmenu.
RegisterNUICallback('purchase', function(data, cb)
    if not Editor.open or (Editor.mode ~= 'shop' and Editor.mode ~= 'pedmenu') then return cb({}) end
    local result = Callback.await('purchase', Editor.mode == 'pedmenu' and 'pedmenu' or Editor.kind, data.appearance)
    if type(result) ~= 'table' or not result.ok then return cb({ error = L(type(result) == 'table' and result.error or 'failed') }) end
    Editor.saved = result.appearance
    Editor.close(false)
    apply(result.appearance)
    exports['rsg-core']:Notify({ description = result.paid and result.paid > 0 and L('paid', result.paid) or L('saved'), type = 'success', icon = result.paid and result.paid > 0 and 'money' or nil })
    cb({ ok = true })
end)

RegisterNUICallback('cancel', function(_, cb)
    if Editor.open and Editor.mode ~= 'create' then Editor.close(true) end
    cb({})
end)

AddEventHandler('onResourceStop', function(res)
    if res == GetCurrentResourceName() and Editor.open and Editor.mode ~= 'create' then Editor.close(true) end
end)

exports('ApplyAppearance', apply)
exports('GetAppearance', function()
    local d = exports['rsg-core']:GetPlayerData()
    return d and Appearance.clean(d.appearance) or nil
end)
