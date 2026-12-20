local Voice = {}

function Voice.new(api, live, engine_vec, clock)
    local bag, clips, current = {}, nil, nil
    clock = clock or os.clock
    -- In the shipped VO.bank this 2D programmer event stays centred and
    -- audible while STATE_Conversation moves the listener to its shot camera.
    local player = {event = 'event:/VO/VO_UI'}

    function player:leave(pawn)
        local source, owner = current, self.owner
        current, self.owner, self.ready_at = nil, nil, nil
        if owner == pawn and live(pawn) and live(source) then
            pcall(function() source:Stop() end)
        end
    end

    local function choose()
        if not clips then
            local list = json.load_file('gothic_vr_understood.json')
            clips = {}
            for _, row in ipairs(list.clips) do
                if type(row.file) == 'string' and row.file:match('^[%w_]+%.wav$') and
                    type(row.seconds) == 'number' and row.seconds > 0 then
                    clips[#clips+1] = row
                end
            end
        end
        if #bag == 0 then
            for i, clip in ipairs(clips) do bag[i] = clip end
            for i = #bag, 2, -1 do
                local j = math.random(i)
                bag[i], bag[j] = bag[j], bag[i]
            end
            if #bag > 1 and bag[#bag].file == player.last then bag[1], bag[#bag] = bag[#bag], bag[1] end
        end
        return bag[#bag]
    end

    function player:press(pawn)
        if not live(pawn) or not live(pawn.Mesh) then return 'no_pawn' end
        if self.owner and self.owner ~= pawn then self:leave(nil) end
        if current then
            -- The event's 2 s timeline can continue beyond the actual WAV.
            -- Debounce the decoded phrase plus a short FMOD startup allowance.
            if live(current) and clock() < self.ready_at then return 'already_playing' end
            self:leave(pawn)
        end
        local clip = choose()
        if not clip then return 'no_clip' end
        local cls = api:find_uobject('Class /Script/FMODStudio.FMODBlueprintStatics')
        local lib = cls and cls:get_class_default_object()
        if not lib then return 'no_fmod' end
        local found,event=pcall(function() return lib:FindEventByName(self.event) end)
        if not found or not live(event) then event=api:find_uobject('FMODEvent /Game/FMOD/Events/VO/VO_UI.VO_UI') end
        if not live(event) then return 'no_event' end
        current = lib:PlayEventAttached(event, pawn.Mesh, 'None',
            engine_vec(0,0,0), 0, true, false, true)
        if not live(current) then return 'no_component' end
        local ok, err = pcall(function()
            current:SetProgrammerSoundName('GothicVRVoices/'..clip.file)
            current:Play()
            current:SetVolume(0.5)
        end)
        if not ok then
            pcall(function() current:K2_DestroyComponent(current:GetOwner()) end)
            current = nil
            error(err)
        end
        table.remove(bag)
        self.owner = pawn
        self.last = clip.file
        self.duration = clip.seconds
        self.ready_at = clock() + clip.seconds + .12
        self.count = (self.count or 0) + 1
        return 'started'
    end
    return player
end

return Voice
