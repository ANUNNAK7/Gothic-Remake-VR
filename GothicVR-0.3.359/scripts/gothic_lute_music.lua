-- Call only from the game tick. The private component follows the instrument.
local Music = {}
local npc_event = 'SFX/Actions/LutePlay/SFX_ACTION_LutePlay_Loop'
local programmer_event = 'VO/VO_Smalltalk'
local stems = {
    'oldCampGomez_day_LUTE', 'newCampTavern_LUTE',
    'oldCampRing_day_LUTE', 'oldCampRing_night_LUTE',
}
local rest_seconds = 0.85
local release_seconds = 5.0
local next_track
-- The stock bus has a neutral runtime fader. The user's music slider is on
-- a separate FMOD VCA; voice and the independent lute stems use other buses.
local bus_path = 'bySNAP_NONDIEGETIC/byVCA_MUSIC'
local mix = {gain=1,target=1,elapsed=0,active=false}
Music.mix = mix

local function resolve_bus(lib, live)
    local bus = uevr.api:find_uobject('FMODBus /Game/FMOD/Buses/'..bus_path..'.byVCA_MUSIC')
    if not live(bus) then bus = lib:FindAssetByName('bus:/'..bus_path) end
    if live(bus) then return bus end
end

local function duck(session, lib, live)
    if mix.owner == session or session.mix_error then return end
    if not live(mix.bus) and live(session.mix_bus) then mix.bus = session.mix_bus end
    if not live(mix.bus) then
        local ok, bus = pcall(resolve_bus, lib, live)
        if not ok or not bus then
            session.mix_error = ok and 'Music bus unavailable' or tostring(bus)
            return
        end
        mix.bus, session.mix_bus = bus, bus
    end
    mix.lib, mix.live, mix.owner = lib, live, session
    mix.target, mix.active, mix.retry = 0, true, nil
end

local function unduck(session)
    if mix.owner == session then
        mix.owner, mix.target = nil, 1
    end
end

local function write_gain(value)
    if not mix.live(mix.lib) then
        local cls = uevr.api:find_uobject('Class /Script/FMODStudio.FMODBlueprintStatics')
        mix.lib = cls and cls:get_class_default_object()
    end
    if not mix.live(mix.lib) then error('FMOD library unavailable') end
    if not mix.live(mix.bus) then mix.bus = resolve_bus(mix.lib, mix.live) end
    if not mix.bus then error('Music bus unavailable') end
    mix.lib:BusSetVolume(mix.bus,value)
    mix.gain = value
end

local function release_handles()
    mix.lib, mix.bus, mix.live, mix.owner, mix.retry, mix.interrupted = nil, nil, nil, nil, nil, nil
    mix.gain, mix.target, mix.elapsed, mix.active = 1, 1, 0, false
end

-- A holstered item has no more item ticks. Finish its release on the common
-- game tick. At steady gain there are no mixer calls, lookups or polling.
function Music.tick_mix(dt, interrupted)
    if interrupted and not mix.interrupted then
        Music.reset_mix()
        mix.interrupted = mix.active
        return
    elseif not interrupted then
        mix.interrupted = nil
    end
    if mix.gain == mix.target then
        if not mix.owner and mix.active then release_handles() end
        return
    end
    mix.elapsed = mix.elapsed + math.max(0,dt or 0)
    if mix.elapsed < (mix.retry and 1 or 1/24) then return end
    local step = (mix.target < mix.gain and 4.8 or 2.8)*mix.elapsed
    local value = mix.target < mix.gain and math.max(mix.target,mix.gain-step) or math.min(mix.target,mix.gain+step)
    mix.elapsed = 0
    local ok, reason = pcall(write_gain,value)
    if not ok then
        if mix.owner then mix.owner.mix_error = tostring(reason) end
        mix.owner, mix.target, mix.bus, mix.retry = nil, 1, nil, true
    elseif mix.gain == 1 and not mix.owner then
        release_handles()
    end
end

-- Called before the world or Lua VM disappears; only global FMOD objects are
-- eligible here. Dropping a departing pawn must never call through its audio component.
function Music.reset_mix()
    if not mix.active then return end
    mix.owner, mix.target = nil, 1
    if mix.gain == 1 or pcall(write_gain,1) then
        release_handles()
    else
        mix.retry, mix.elapsed = true, 0
    end
end

local function cached_stems()
    local ready = {}
    local ok, cache = pcall(function() return json.load_file('gothic_vr_lute_cache.json') end)
    if ok and type(cache) == 'table' and cache.schema == 2 and type(cache.tracks) == 'table' then
        for _, row in ipairs(cache.tracks) do
            if type(row) == 'table' and type(row.name) == 'string' and type(row.sha256) == 'string'
                and #row.sha256 == 64 and row.sha256:match('^%x+$') then
                ready[row.name] = true
            end
        end
    end
    return ready
end

local function playlist()
    local list = {}
    local ok, record = pcall(function() return json.load_file('gothic_vr_lute_repertoire.json') end)
    if ok and type(record)=='table' and record.schema==1 and type(record.tracks)=='table' then
        for _, track in ipairs({
            {name='Vista Point', file='VistaPoint.wav', gain=1.75},
            {name='Herr Mannelig', file='HerrMannelig.wav', gain=1.75},
        }) do
            local hash=record.tracks[track.file]
            if type(hash)=='string' and #hash==64 and hash:match('^%x+$') then
                track.extra=true
                list[#list+1]=track
            end
        end
    end
    local ready = cached_stems()
    local extras = #list
    for _, name in ipairs(stems) do
        if ready[name] then
            list[#list+1] = {name=name, file=name..'.wav'}
        end
    end
    if extras > 0 and #list == extras then
        list[#list+1]={name=npc_event}
    end
    return list
end

function Music.new(live, engine_vec)
    local session = {retry_in=0, source='idle'}
    local component, owner, portable, library, tracks, index
    local quiet, age, paused, check_age = 0, 0, false, 0

    local function skip_unavailable()
        if index and tracks[index] and tracks[index].extra then
            table.remove(tracks,index)
            next_track=index
        else
            tracks={}
        end
    end

    function session:stop()
        unduck(self)
        local previous = component
        owner, component = nil, nil
        quiet, age, paused, check_age = 0, 0, false, 0
        self.retry_in = 0
        self.audible = false
        self.source, self.track = 'idle', nil
        if previous and live(previous) then
            pcall(function() previous:Stop() end)
        end
    end

    local function start(mesh, track)
        local cls = uevr.api:find_uobject('Class /Script/FMODStudio.FMODBlueprintStatics')
        local lib = cls and cls:get_class_default_object()
        if not lib then return end
        library = lib
        local path = portable and programmer_event or npc_event
        local name = path:match('[^/]+$')
        local event = uevr.api:find_uobject('FMODEvent /Game/FMOD/Events/'..path..'.'..name)
        if not live(event) then event = lib:FindEventByName('event:/'..path) end
        if not live(event) then return end
        local source = lib:PlayEventAttached(event, mesh, 'None', engine_vec(0,0,0), 0, true, not portable, true)
        if portable and live(source) then
            -- This stock event has exactly one programmer instrument. Play only
            -- our source on it, without entering NPC speech or changing music.
            local ok, reason = pcall(function()
                source:SetProgrammerSoundName('GothicVRLuteCache/'..track.file)
                source:Play()
                -- FMOD creates the Studio instance in Play; its fader is local
                -- to this performance and accepts linear gain above unity.
                source:SetVolume(track.gain or 2)
            end)
            if not ok then
                pcall(function() source:Stop() end)
                if live(source) then pcall(function() source:K2_DestroyComponent(source:GetOwner()) end) end
                error(reason)
            end
            session.source, session.track = 'local_stem', track.name
        elseif live(source) then
            session.source, session.track = 'npc_event', npc_event
        end
        age, check_age, quiet, paused = 0, 0, 0, false
        return source
    end

    function session:update(mesh, stroke, dt)
        if owner and owner ~= mesh then self:stop() end
        if not mesh then return end
        owner = mesh
        dt = math.max(dt or 0, 0)
        self.retry_in = math.max(self.retry_in - dt, 0)
        if component then
            quiet = quiet + dt
            if not paused then
                age = age + dt
                check_age = check_age + dt
            end
            if stroke or check_age >= 0.5 then
                local ended = not live(component)
                if not ended and portable and not paused and check_age >= 0.5 then
                    local ok, playing = pcall(function() return component:IsPlaying() end)
                    ended = ok and not playing
                    if ok and playing then self.audible=true;duck(self,library,live) end
                end
                if ended then
                    if portable and age < 2 then
                        skip_unavailable()
                        self.cache_error = 'Isolated track ended during startup'
                    end
                    self:stop()
                    owner = mesh
                end
            end
            if check_age >= 0.5 then
                check_age = 0
            end
        end
        if stroke then
            quiet = 0
            if component then
                if paused then
                    local ok = pcall(function() component:SetPaused(false) end)
                    if not ok then self:stop() end
                    if ok and portable then duck(self,library,live) end
                    if ok then self.audible=true end
                    paused = false
                end
                if component then return end
            end
            if self.retry_in > 0 or not live(mesh) then return end
            owner = mesh
            if not tracks then tracks = playlist() end
            index=#tracks>0 and (((next_track or 1)-1) % #tracks + 1) or nil
            local track = index and tracks[index]
            portable = track and track.file ~= nil or false
            local ok, source = pcall(start, mesh, track)
            if portable and (not ok or not live(source)) then
                self.cache_error = ok and 'Programmer event unavailable' or tostring(source)
                skip_unavailable()
                index=nil
                portable = false
                ok, source = pcall(start, mesh)
            end
            if ok and live(source) then
                if index and #tracks > 0 then next_track = index % #tracks + 1 end
                component = source
                self.error = nil
                self.audible = not portable
                if portable then
                    local checked, playing = pcall(function() return component:IsPlaying() end)
                    if checked and playing then self.audible=true;duck(self,library,live) end
                end
            else
                self.retry_in = 2
                local message = ok and 'FMOD event unavailable' or tostring(source)
                if self.error ~= message then print('[GothicVR] Lute: '..message) end
                self.error = message
            end
        elseif component and quiet >= rest_seconds then
            if not portable or quiet >= release_seconds then
                self:stop()
            elseif not paused then
                local ok = pcall(function() component:SetPaused(true) end)
                if ok then paused = true; self.audible=false; unduck(self) else self:stop() end
            end
        end
    end

    return session
end

return Music
