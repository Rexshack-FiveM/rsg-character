-- Work clothes: watches who is at work and tells their game with the state bag 'rsg_work' (the job, or nil).
-- The jobs themselves need no code for it: each already has an export that says whether a player is at work.
local core = exports['rsg-core']
local jobs, worn = {}, {} -- per src: the job being worked, and the clothes last asked for; cleared on drop because IDs are reused

local function atWork(src, job)
    local def = Config.WorkClothes.Jobs[job]
    if not def or GetResourceState(def.resource) ~= 'started' then return false end
    local ok, on = pcall(function() return exports[def.resource][def.duty](nil, src) end)
    return ok and on == true
end

local function set(src, job)
    if worn[src] == job then return end
    worn[src] = job
    Player(src).state:set('rsg_work', job or nil, true)
end

AddEventHandler('rsg-core:server:playerLoaded', function(src, d) jobs[src] = d.job and d.job.name end)
AddEventHandler('rsg-core:server:jobChanged', function(src, job) jobs[src] = job and job.name end)
AddEventHandler('rsg-core:server:playerUnloaded', function(src)
    jobs[src] = nil
    if GetPlayerName(src) then set(src, false) end -- at the character screen the player stays connected
    worn[src] = nil
end)
AddEventHandler('playerDropped', function() jobs[source], worn[source] = nil, nil end)

CreateThread(function()
    if not Config.WorkClothes.Enabled then return end
    for _, id in ipairs(GetPlayers()) do -- after a restart of this resource
        local src = tonumber(id)
        local d = core:GetPlayerData(src)
        if d then jobs[src] = d.job and d.job.name end
    end
    while true do
        Wait(1000)
        local list = {}
        for src in pairs(jobs) do list[#list + 1] = src end
        for _, src in ipairs(list) do
            local job = jobs[src]
            if job then set(src, atWork(src, job) and job or false) end
        end
    end
end)
