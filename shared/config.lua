Config = {}
Config.Slots = 4
Config.AllowDelete = true
Config.PreviewCoords = vector4(-1037.7, -2737.8, 20.17, 330.0) -- must be above ground
Config.Spawn = vector4(-1037.7, -2737.8, 20.17, 330.0)
Config.Models = { 'mp_m_freemode_01', 'mp_f_freemode_01' }

-- What a freemode ped wears when a part is taken off. Starter outfits are offered in the creator.
Config.Bare = {
    [0] = { torso = { 15, 0 }, undershirt = { 15, 0 }, arms = { 15, 0 }, legs = { 61, 0 }, shoes = { 34, 0 } },
    [1] = { torso = { 15, 0 }, undershirt = { 14, 0 }, arms = { 15, 0 }, legs = { 15, 0 }, shoes = { 35, 0 } },
}
Config.StarterOutfits = {
    [0] = {
        { label = 'Casual', components = { torso = { 0, 0 }, undershirt = { 15, 0 }, arms = { 0, 0 }, legs = { 0, 0 }, shoes = { 1, 0 } } },
        { label = 'Smart', components = { torso = { 4, 0 }, undershirt = { 4, 0 }, arms = { 4, 0 }, legs = { 10, 0 }, shoes = { 10, 0 } } },
    },
    [1] = {
        { label = 'Casual', components = { torso = { 0, 0 }, undershirt = { 14, 0 }, arms = { 0, 0 }, legs = { 0, 0 }, shoes = { 1, 0 } } },
        { label = 'Smart', components = { torso = { 7, 0 }, undershirt = { 14, 0 }, arms = { 5, 0 }, legs = { 6, 0 }, shoes = { 6, 0 } } },
    },
}
Config.CreationTattoos = false -- let new characters pick tattoos for free

-- Clothes taken off while a player looks at tattoos, by body part. They go bare (Config.Bare) only on
-- screen: nothing is saved, and everything is back on when the player leaves the tattoo page.
local top = { 'torso', 'undershirt', 'arms', 'accessory', 'armour', 'decals', 'bag' }
Config.TattooUndress = {
    torso = { components = top },
    head = { components = { 'mask', table.unpack(top) }, props = { 'hat', 'glasses', 'ears' } }, -- with the top: collars hide neck tattoos
    left_arm = { components = top, props = { 'watch', 'bracelet' } },
    right_arm = { components = top, props = { 'watch', 'bracelet' } },
    left_leg = { components = { 'legs', 'shoes' } },
    right_leg = { components = { 'legs', 'shoes' } },
}

-- Shops. price is per visit (per new tattoo in tattoo shops), paid from cash, then bank.
Config.ShopDistance = 3.0
Config.Shops = {
    clothing = { price = 100, blip = { sprite = 73, colour = 47 }, locations = {
        vector3(1693.2, 4828.11, 42.07), vector3(-705.5, -149.22, 37.42), vector3(-1192.61, -768.4, 17.32),
        vector3(425.91, -801.03, 29.49), vector3(-168.73, -301.41, 39.73), vector3(75.39, -1398.28, 29.38),
        vector3(-827.39, -1075.93, 11.33), vector3(-1445.86, -240.78, 49.82), vector3(9.22, 6515.74, 31.88),
        vector3(615.35, 2762.72, 42.09), vector3(1191.61, 2710.91, 38.22), vector3(-3171.32, 1043.56, 20.86),
        vector3(-1105.52, 2707.79, 19.11), vector3(-1119.24, -1440.6, 5.23), vector3(124.82, -224.36, 54.56),
    } },
    barber = { price = 50, blip = { sprite = 71, colour = 0 }, locations = {
        vector3(-814.22, -183.7, 37.57), vector3(136.78, -1708.4, 29.29), vector3(-1282.57, -1116.84, 6.99),
        vector3(1931.41, 3729.73, 32.84), vector3(1212.8, -472.9, 65.2), vector3(-32.9, -152.3, 56.1),
        vector3(-278.1, 6228.5, 30.7),
    } },
    tattoo = { price = 75, blip = { sprite = 75, colour = 1 }, locations = {
        vector3(1322.6, -1651.9, 51.2), vector3(-1154.01, -1425.31, 4.95), vector3(322.62, 180.34, 103.59),
        vector3(-3169.52, 1074.86, 20.83), vector3(1864.1, 3747.91, 33.03), vector3(-294.24, 6200.12, 31.49),
    } },
    surgeon = { price = 1000, blip = { sprite = 102, colour = 4 }, locations = { vector3(298.78, -572.81, 43.26) } },
}

-- Saved outfits can be worn and saved at clothing shops, clothing rooms and with the outfit bag.
Config.MaxOutfits = 20
-- Face presets are saved and loaded at the plastic surgeon and barber (and /pedmenu). Per character.
Config.MaxFacePresets = 10
Config.OutfitBagItem = 'outfitbag' -- rsg-inventory item that opens the outfit menu; false to turn off
Config.OutfitBagMinutes = 5 -- how long a used bag lets the player change outfits

-- Job clothing rooms. Outfits list the parts they change: { drawable, texture }, props use -1 for none.
Config.ClothingRooms = {
    { job = 'police', coords = vector3(454.91, -990.89, 30.69) },
    { job = 'ambulance', coords = vector3(298.6, -598.5, 43.28) },
}
Config.JobOutfits = {
    police = {
        { label = 'Patrol', grade = 0, [0] = { components = { torso = { 55, 0 }, undershirt = { 58, 0 }, arms = { 19, 0 }, legs = { 24, 0 }, shoes = { 51, 0 } }, props = { hat = { -1, 0 } } },
          [1] = { components = { torso = { 48, 0 }, undershirt = { 35, 0 }, arms = { 14, 0 }, legs = { 34, 0 }, shoes = { 52, 0 } }, props = { hat = { -1, 0 } } } },
    },
    ambulance = {
        { label = 'Paramedic', grade = 0, [0] = { components = { torso = { 250, 0 }, undershirt = { 15, 0 }, arms = { 85, 0 }, legs = { 96, 0 }, shoes = { 54, 0 } } },
          [1] = { components = { torso = { 258, 0 }, undershirt = { 14, 0 }, arms = { 109, 0 }, legs = { 99, 0 }, shoes = { 55, 0 } } } },
    },
}

-- Work clothes: put on by themselves while a player is at work, and taken off again afterwards. Never saved.
-- resource, duty: the resource and its server export that says whether a player is at work.
-- [0] is for men, [1] for women. Parts that are not listed stay as the player has them.
-- outfit: one of the game's own outfits by name; the parts next to it are used when the game does not have it.
Config.WorkClothes = {
    Enabled = true,
    Always = { components = { accessory = { 0, 0 }, armour = { 0, 0 }, decals = { 0, 0 } } }, -- things that would stick through the clothes
    Jobs = {
        garbage = { resource = 'rsg-garbage', duty = 'IsOnRound', -- green overalls. Second number of torso and legs: 0 red, 1 black, 2 green, 3 blue
            [0] = { components = { torso = { 65, 2 }, undershirt = { 15, 0 }, arms = { 4, 0 }, legs = { 38, 2 }, shoes = { 25, 0 } } },
            [1] = { components = { torso = { 59, 2 }, undershirt = { 14, 0 }, arms = { 3, 0 }, legs = { 38, 2 }, shoes = { 25, 0 } } },
        },
        forklift = { resource = 'rsg-forklift', duty = 'IsOnShift', -- reflective vest (it is an undershirt). Second number: 0 yellow, 1 orange
            [0] = { components = { torso = { 56, 0 }, undershirt = { 59, 0 }, arms = { 0, 0 }, legs = { 36, 0 }, shoes = { 25, 0 } } },
            [1] = { components = { torso = { 49, 0 }, undershirt = { 36, 0 }, arms = { 14, 0 }, legs = { 35, 0 }, shoes = { 25, 0 } } },
        },
        pizza = { resource = 'rsg-pizza', duty = 'IsOnShift', -- the game's Pizza This... outfit, or else a pizza hoodie
            [0] = { outfit = 'DLC_MP_SUM24_M_OUTFIT_0', components = { torso = { 279, 10 }, undershirt = { 15, 0 }, arms = { 4, 0 } } },
            [1] = { outfit = 'DLC_MP_SUM24_F_OUTFIT_0', components = { torso = { 292, 10 }, undershirt = { 14, 0 }, arms = { 3, 0 } } },
        },
    },
}

-- Clothing only some players may pick. Allowed if the player has one of the jobs (at that grade or
-- higher) or the ace. Example: { sex = 0, part = 'torso', drawables = { 55 }, jobs = { police = 0 }, ace = 'rsg.vip' }
Config.Restricted = {}

-- /pedmenu (ace restricted) can also turn a player into one of these models.
Config.Peds = { 'a_m_y_hipster_01', 'a_f_y_hipster_01', 'a_m_m_beach_01', 'a_f_y_beach_01', 's_m_y_cop_01', 's_f_y_cop_01' }
Config.PedMenuMinutes = 10 -- how long a /pedmenu grant lasts

-- Discord log (rsg-core webhook channel "character"): characters created and deleted.
Config.CouponItem = 'clothing_coupon' -- rsg-inventory item: one coupon pays for one clothing store outfit (the Lucky Wheel gives them); false to turn off
Config.LogCoupon = true -- log every coupon that is redeemed
Config.LogAppearance = false -- also log paid appearance changes (clothing, barber, tattoo shops)
