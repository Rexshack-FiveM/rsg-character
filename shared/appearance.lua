-- The appearance format, shared by the client and the server.
-- { v = 2, sex, model?, mother, father, third, mix, thirdMix, skin, features[20], eyes,
--   hair = { style, texture, colour, highlight }, overlays = { name = { style, opacity, colour, colour2 } },
--   components = { part = { drawable, texture } }, props = { part = { drawable, texture } },
--   tattoos = { 'collection:overlay' }, civilian? = { components, props } }
Appearance = {}

Appearance.Components = { mask = 1, arms = 3, legs = 4, bag = 5, shoes = 6, accessory = 7, undershirt = 8, armour = 9, decals = 10, torso = 11 }
Appearance.ComponentOrder = { 'torso', 'undershirt', 'arms', 'legs', 'shoes', 'accessory', 'bag', 'mask', 'armour', 'decals' }
Appearance.Props = { hat = 0, glasses = 1, ears = 2, watch = 6, bracelet = 7 }
Appearance.PropOrder = { 'hat', 'glasses', 'ears', 'watch', 'bracelet' }
-- id, colour type (0 none, 1 hair colours, 2 makeup colours)
Appearance.Overlays = {
    blemishes = { 0, 0 }, beard = { 1, 1 }, eyebrows = { 2, 1 }, ageing = { 3, 0 }, makeup = { 4, 2 }, blush = { 5, 2 },
    complexion = { 6, 0 }, sundamage = { 7, 0 }, lipstick = { 8, 2 }, freckles = { 9, 0 }, chesthair = { 10, 1 },
    bodyblemishes = { 11, 0 }, addbodyblemishes = { 12, 0 },
}
Appearance.OverlayOrder = { 'beard', 'eyebrows', 'chesthair', 'makeup', 'blush', 'lipstick', 'ageing', 'complexion', 'sundamage', 'freckles', 'blemishes', 'bodyblemishes', 'addbodyblemishes' }
Appearance.Sections = { heritage = true, hair = true, clothes = true, tattoos = true, model = true }
Appearance.ShopSections = { clothing = { clothes = true }, barber = { hair = true }, surgeon = { heritage = true }, tattoo = { tattoos = true } }
Appearance.TattooZones = { 'torso', 'head', 'left_arm', 'right_arm', 'left_leg', 'right_leg' }

-- Tattoo lookup by 'collection:overlay'.
Appearance.TattooByKey = {}
for i, t in ipairs(Tattoos) do
    t.key = t[2] .. ':' .. (t[3] ~= '' and t[3] or t[4])
    t.index = i
    Appearance.TattooByKey[t.key] = t
end

local function int(v, min, max, default)
    v = math.tointeger(tonumber(v))
    if not v then return default or min end
    return math.max(min, math.min(max, v))
end

local function num(v, min, max)
    v = tonumber(v) or 0.0
    if v ~= v then v = 0.0 end
    return math.max(min, math.min(max, v + 0.0))
end

local function pair(p, min, default)
    p = type(p) == 'table' and p or {}
    return { int(p[1], min, 4095, default and default[1]), int(p[2], 0, 255, default and default[2] or 0) }
end

local function cleanClothes(src, sex)
    src = type(src) == 'table' and src or {}
    local out, bare = { components = {}, props = {} }, Config.Bare[sex] or Config.Bare[0]
    local comps = type(src.components) == 'table' and src.components or {}
    for part in pairs(Appearance.Components) do out.components[part] = pair(comps[part], 0, bare[part] or { 0, 0 }) end
    local props = type(src.props) == 'table' and src.props or {}
    for part in pairs(Appearance.Props) do out.props[part] = pair(props[part], -1, { -1, 0 }) end
    return out
end
Appearance.cleanClothes = cleanClothes

local pedModels = {}
for _, m in ipairs(Config.Peds) do pedModels[m] = true end

-- Converts the 2.1 format and makes every field safe. Never trusts its input.
function Appearance.clean(a)
    a = type(a) == 'table' and a or {}
    if a.v ~= 2 then
        local clothes = type(a.clothes) == 'table' and a.clothes or {}
        local comps = {}
        for part, d in pairs(clothes) do comps[part] = { d, 0 } end
        local colour = a.hairColour or 0
        a = {
            sex = a.sex, mother = a.mother, father = a.father, mix = a.mix, skin = a.skin, features = a.features, eyes = a.eyes,
            hair = { a.hair or 0, 0, colour, colour },
            overlays = { beard = { a.beard or -1, 1.0, colour, colour } },
            components = comps,
        }
    end
    local sex = int(a.sex, 0, 1)
    local out = {
        v = 2, sex = sex, model = type(a.model) == 'string' and pedModels[a.model] and a.model or nil,
        mother = int(a.mother, 0, 45), father = int(a.father, 0, 45), third = int(a.third, 0, 45),
        mix = num(a.mix, 0.0, 1.0), skin = num(a.skin, 0.0, 1.0), thirdMix = num(a.thirdMix, 0.0, 1.0), eyes = int(a.eyes, 0, 31),
        features = {}, overlays = {}, tattoos = {},
    }
    local f = type(a.features) == 'table' and a.features or {}
    for i = 1, 20 do out.features[i] = num(f[i], -1.0, 1.0) end
    local h = type(a.hair) == 'table' and a.hair or {}
    out.hair = { int(h[1], 0, 255), int(h[2], 0, 63), int(h[3], 0, 63), int(h[4], 0, 63) }
    local o = type(a.overlays) == 'table' and a.overlays or {}
    for name in pairs(Appearance.Overlays) do
        local v = type(o[name]) == 'table' and o[name] or {}
        out.overlays[name] = { int(v[1], -1, 255, -1), num(v[2] or 1.0, 0.0, 1.0), int(v[3], 0, 63), int(v[4], 0, 63) }
    end
    local clothes = cleanClothes(a, sex)
    out.components, out.props = clothes.components, clothes.props
    local seen = {}
    for _, key in ipairs(type(a.tattoos) == 'table' and a.tattoos or {}) do
        if Appearance.TattooByKey[key] and not seen[key] and #out.tattoos < 200 then
            seen[key] = true
            out.tattoos[#out.tattoos + 1] = key
        end
    end
    if type(a.civilian) == 'table' then out.civilian = cleanClothes(a.civilian, sex) end
    return out
end

local function copy(t)
    if type(t) ~= 'table' then return t end
    local out = {}
    for k, v in pairs(t) do out[k] = copy(v) end
    return out
end
Appearance.copy = copy

-- Copies the given sections of `new` over `saved`; both must be clean.
function Appearance.merge(saved, new, sections)
    local out = copy(saved)
    if sections.model then out.sex, out.model = new.sex, new.model end
    if sections.heritage then
        out.mother, out.father, out.third, out.mix, out.skin, out.thirdMix, out.features =
            new.mother, new.father, new.third, new.mix, new.skin, new.thirdMix, new.features
    end
    if sections.hair then out.hair, out.eyes, out.overlays = new.hair, new.eyes, new.overlays end
    if sections.clothes then out.components, out.props = new.components, new.props end
    if sections.tattoos then out.tattoos = new.tattoos end
    return out
end

-- Puts an outfit's listed parts on, leaving the rest as they are.
function Appearance.wear(a, outfit)
    local out = copy(a)
    for part, v in pairs(outfit.components or {}) do if out.components[part] then out.components[part] = { v[1], v[2] or 0 } end end
    for part, v in pairs(outfit.props or {}) do if out.props[part] then out.props[part] = { v[1], v[2] or 0 } end end
    return out
end

local function same(a, b)
    if type(a) ~= 'table' or type(b) ~= 'table' then return a == b end
    for k, v in pairs(a) do if not same(v, b[k]) then return false end end
    for k in pairs(b) do if a[k] == nil then return false end end
    return true
end
Appearance.same = same

-- The part of an appearance a saved face preset keeps: heritage, features, eyes, hair and head overlays.
function Appearance.facePart(a)
    return {
        mother = a.mother, father = a.father, third = a.third, mix = a.mix, skin = a.skin, thirdMix = a.thirdMix,
        eyes = a.eyes, features = copy(a.features), hair = copy(a.hair), overlays = copy(a.overlays),
    }
end

-- Makes stored or received preset data safe.
function Appearance.cleanFace(data)
    local t = type(data) == 'table' and data or {}
    t.v = 2
    return Appearance.facePart(Appearance.clean(t))
end
