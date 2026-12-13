-- The active GA owns the V2 widget even when old instances still exist in Player_UI.
local M={}
function M.new(api,live,hero,enabled,trace,get_bridge)
    local m={hooks={},sequence=0}
    -- ConversationPresetsV2 hides a whole participant for its flat-camera
    -- reverse shots. In first person the player still faces that participant.
    local original_modes={}
    local original_lights={}
    local checked_lights={}
    local original_fade={}
    local world_channels=73 -- channel zero for speaker, listener and additional actors
    local world_class
    local function usable_in(obj,world)
        if not live(obj) then return false end
        if not world or not world_class then return true end
        local outer=obj
        for i=1,16 do
            if outer==world then return true end
            if outer:is_a(world_class) then return false end
            outer=outer:get_outer()
            if not live(outer) then return true end -- global asset or class default
        end
        return false
    end
    function m.prepare_camera(camera)
        if not live(camera) then return end
        local r,p=camera.AlphaFadeRadius,camera.AlphaFadePercentage
        if type(r)~='number' or type(p)~='number' then return end
        local box=camera.HideCharacterAroundCameraExtent
        if not original_fade[camera] then
            original_fade[camera]={radius=r,percent=p,x=box and box.x,y=box and box.y,z=box and box.z}
        end
        camera.AlphaFadeRadius=0
        camera.AlphaFadePercentage=0
        if box then box.x,box.y,box.z=0,0,0 end
        return true
    end
    function m.restore_shots(current_world)
        local bridge=m.shot_bridge
        for preset,mask in pairs(original_lights) do
            if usable_in(preset,current_world) and live(bridge) then pcall(function()
                if bridge:GetVRDialogueChannels(preset)==world_channels then bridge:SetVRDialogueChannels(preset,mask) end
            end) end
            original_lights[preset]=nil
        end
        for camera,values in pairs(original_fade) do
            if usable_in(camera,current_world) then pcall(function()
                if camera.AlphaFadeRadius==0 then camera.AlphaFadeRadius=values.radius end
                if camera.AlphaFadePercentage==0 then camera.AlphaFadePercentage=values.percent end
                local box=camera.HideCharacterAroundCameraExtent
                if box and values.x and box.x==0 and box.y==0 and box.z==0 then
                    box.x,box.y,box.z=values.x,values.y,values.z
                end
            end) end
            original_fade[camera]=nil
        end
        for preset,mode in pairs(original_modes) do
            if usable_in(preset,current_world) then
                pcall(function() if preset.HideMode==0 then preset.HideMode=mode end end)
            end
            original_modes[preset]=nil
        end
        checked_lights={}
        m.shot_world=nil;m.shot_dialogue=nil;m.shot_retry=nil;m.shot_bridge=nil;m.shot_refresh=nil
    end
    function m.prepare_shots(world,talking)
        if m.shot_world and m.shot_world~=world then m.restore_shots(world) end
        local now=os.clock()
        if m.shot_world==world and (not talking or (m.shot_dialogue and now<(m.shot_refresh or 0))) then
            m.shot_dialogue=talking;return
        end
        if m.shot_retry and now<m.shot_retry then return end
        m.shot_retry=now+1
        local cls=api:find_uobject('Class /Script/G1R.ConversationCameraPresetBase')
        if not live(cls) then return end
        world_class=world_class or api:find_uobject('Class /Script/Engine.World')
        local changed,lights=0,0
        local bridge
        if get_bridge then local ok,obj=pcall(get_bridge);if ok then bridge=obj end end
        m.shot_bridge=bridge or m.shot_bridge
        for _,preset in ipairs(cls:get_objects_matching(true) or {}) do
            if not checked_lights[preset] and usable_in(preset,world) then pcall(function()
                local mode=preset.HideMode
                if mode and mode>=1 and mode<=6 then
                    preset.HideMode=0
                    original_modes[preset]=original_modes[preset] or mode
                    changed=changed+1
                end
                if live(bridge) then
                    local mask=bridge:GetVRDialogueChannels(preset)
                    if mask==world_channels then
                        checked_lights[preset]=true
                    elseif mask>=0 then
                        original_lights[preset]=original_lights[preset] or mask
                        bridge:SetVRDialogueChannels(preset,world_channels)
                        if bridge:GetVRDialogueChannels(preset)==world_channels then
                            checked_lights[preset]=true
                            lights=lights+1
                        end
                    end
                end
            end) end
        end
        for preset in pairs(original_modes) do if not live(preset) then original_modes[preset]=nil end end
        for preset in pairs(original_lights) do if not live(preset) then original_lights[preset]=nil end end
        for preset in pairs(checked_lights) do if not live(preset) then checked_lights[preset]=nil end end
        for camera in pairs(original_fade) do if not live(camera) then original_fade[camera]=nil end end
        if get_bridge then
            local cameras=api:find_uobject('Class /Script/G1R.ConversationCameraPresetChoice')
            if live(cameras) then
                for _,camera in ipairs(cameras:get_objects_matching(false) or {}) do
                    if not original_fade[camera] and usable_in(camera,world) then pcall(m.prepare_camera,camera) end
                end
            end
        end
        m.shot_world=world;m.shot_dialogue=talking;m.shot_retry=nil;m.shot_refresh=now+1.5
        if json and (changed>0 or lights>0 or not m.shot_recorded) then
            pcall(json.dump_file,'gothic_vr_dialogue_shots.json',{adjusted=changed,lighting=lights,dialogue=talking},0)
            m.shot_recorded=true
        end
    end
    local function local_owner(ability,pawn)
        if not live(ability) or not live(pawn) then return false end
        local owner=ability:get_outer()
        for i=1,4 do
            if not live(owner) then break end
            if owner==pawn or owner==pawn.PlayerState then return true end
            owner=owner:get_outer()
        end
        return false
    end
    local function receive(obj,kind,params)
        local pawn=hero()
        if not enabled() or not live(obj) or not obj:is_a(m.cls) or not local_owner(obj,pawn) then return end
        if kind=='speech_started' or kind=='speech_ended' then
            m.speech_group=obj.ConversationGroup;m.speaking=kind=='speech_started'
            m.sequence=m.sequence+1
            return
        end
        m.ability=obj;m.pawn=pawn
        m.offer=nil;m.displayed=nil;m.recovery=nil;m.sequence=m.sequence+1;m.event=kind
        if kind~='main' and kind~='sub' then return end
        local group=obj.ConversationGroup
        if not live(group) then return end
        local offer={group=group,sub=kind=='sub',elapsed=0}
        m.offer=offer
        if not params then return end
        -- Both stock client RPCs originate in native code. Read named UEVR
        -- StructObject parameters only for their verified, non-Kismet signature.
        -- Never retain FFrame, its locals, or a reference to its TArray.
        local items=params.AvailableTopics
        if type(items)~='table' then return end
        if #items==0 or #items>128 then m.offer=nil;return end
        local topics={}
        for i=1,#items do
            if not live(items[i]) or not items[i]:is_a(m.topic_class) then m.offer=nil;return end
            topics[i]=items[i]
        end
        offer.topics=topics
    end
    function m.install()
        if m.installed then return end
        local cls=api:find_uobject('Class /Script/G1R.GameplayAbilityConversationV2WithUI')
        m.topic_class=api:find_uobject('Class /Script/G1R.ConversationTopic')
        if not cls or not m.topic_class then return end
        m.installed=true;m.cls=cls
        for _,row in ipairs({{'ClientShowConversationUI','open'},{'ClientShowChoiceUI','main'},
            {'ClientShowSubChoiceUI','sub'},{'ServerRequestStartActingTopic','selected'},
            {'ServerRequestStartActingSubTopic','selected'},{'ClientHandleStartedActingTopic','acting'},
            {'ClientHandleParticipantSpeaking','speech_started'},{'ClientHandleParticipantFinishedSpeaking','speech_ended'}}) do
            local name,kind=row[1],row[2]
            pcall(function()
                local fn=assert(cls:find_function(name))
                local choices=kind=='main' or kind=='sub'
                local typed=false
                if choices and fn:get_function_flags()==0x01020cc0 then
                    local p=fn:get_child_properties()
                    typed=p and p:get_fname():to_string()=='AvailableTopics' and p:get_class():get_name()=='ArrayProperty'
                end
                local function observe(_,obj,args)
                    pcall(receive,obj,kind,typed and args or nil)
                end
                -- Opening or selecting may synchronously issue the next set of
                -- choices. Invalidate the previous set before entering Gothic.
                if choices then fn:hook_ptr(nil,observe) else fn:hook_ptr(observe,nil) end
                m.hooks[name]=typed and 'typed' or 'signal'
            end)
        end
    end
    local function subtitles(active)
        if active and not m.settings_checked then
            local c=api:find_uobject('Class /Script/G1R.GothicGameUserSettings')
            local settings=c and c:get_class_default_object():GetGothicGameUserSettings()
            if live(settings) then
                m.stock_subtitles=settings:IsShowSubtitles()
                if m.stock_subtitles==false then
                    m.settings=settings
                    settings:SetShowSubtitles(true)
                end
                m.effective_subtitles=settings:IsShowSubtitles()
                m.settings_checked=m.effective_subtitles==true
            end
        elseif not active then
            local settings=m.settings
            m.settings=nil;m.settings_checked=nil;m.stock_subtitles=nil;m.effective_subtitles=nil
            if live(settings) and settings:IsShowSubtitles() then settings:SetShowSubtitles(false) end
        end
    end
    function m.finish()
        m.pawn=nil;m.ability=nil;m.widget=nil;m.offer=nil;m.event=nil;m.session=nil
        m.displayed=nil;m.resume_group=nil;m.resume_delay=0;m.recovery=nil
        m.speech_group=nil;m.speaking=nil
        m.last_trace=nil;m.can_skip=false;m.skip=nil;m.search=0
    end
    function m.close()
        pcall(subtitles,false)
        m.prepared=nil;m.retry=nil
        m.finish()
    end
    function m.prepare(pawn,dt)
        -- The first guard line can play before the conversation tag is polled.
        -- Arm the native subtitle setting on the ordinary live gameplay tick.
        if not enabled() or not live(pawn) then m.close();return end
        if m.prepared and m.prepared~=pawn then m.close() end
        m.prepared=pawn
        if m.settings_checked then return end
        m.retry=math.max(0,(m.retry or 0)-(dt or 0))
        if m.retry==0 then m.retry=1;pcall(subtitles,true) end
    end
    local function binding(a,pawn,pc)
        if not local_owner(a,pawn) then return end
        local group,w=a.ConversationGroup,a.PlayerConversationWidget
        if not live(group) or not live(w) or not group:IsParticipating(pawn) or
            w:GetOwningPlayer()~=pc or not w:IsActivated() or not w:IsVisible() then return end
        return group,w
    end
    -- The two stock lists keep their rows when their parent borders collapse.
    -- Only inspect the chain inside this ability's activated conversation widget.
    local function choice_visibility(w,list,border)
        local tree=w.WidgetTree
        if not live(tree) or not live(list) or not live(border) then return nil end
        local canvas=tree.RootWidget
        local hidden,has_border=nil,false
        local current=list
        for depth=1,16 do
            if not live(current) then break end
            if current==border then has_border=true end
            if current==canvas then
                if has_border and canvas:IsVisible() then return hidden==nil,hidden end
                break
            end
            if not current:IsVisible() and (not hidden or current~=border) then hidden=current end
            current=current:GetParent()
        end
        return nil
    end
    local function valid_topic(t)
        return live(t) and t:is_a(m.topic_class)
    end
    local function current_rows(list,n,group)
        if n<1 or n>128 then return end
        local rows={}
        for i=1,n do
            local topic=list:GetItemAt(i-1)
            if not valid_topic(topic) or topic:GetCurrentConversationGroup()~=group then return end
            rows[i]=topic
        end
        return rows
    end
    local function same_rows(list,n,topics)
        if not topics or n~=#topics then return false end
        for i,t in ipairs(topics) do if not valid_topic(t) or list:GetItemAt(i-1)~=t then return false end end
        return true
    end
    local function check_offer(w,group,sub,acting,menu_tag,dt)
        local offer=m.offer or m.displayed
        local speaking=m.speaking and m.speech_group==group
        if not offer and m.event==nil and m.resume_group~=group and menu_tag and not acting then
            -- Reset scripts can miss the RPC. Never adopt cached rows from a
            -- different conversation, or interrupt a healthy presentation.
            m.resume_delay=math.max(0,(m.resume_delay or 0)-dt)
            if m.resume_delay>0 or speaking then return end
            m.resume_delay=.5
            local list=sub and w.SubTopicList or w.TopicList
            local border=sub and w.SubTopicListContainer or w.TopicListContainer
            local visible=choice_visibility(w,list,border)
            if visible then m.resume_group=group;return end
            if visible==false then
                local rows=current_rows(list,list:GetNumItems(),group)
                if rows then
                    offer={group=group,sub=not not sub,topics=rows,elapsed=0}
                    m.offer=offer;m.resume_group=group
                end
            end
        end
        if not offer then return end
        if offer.group~=group then m.offer=nil;m.displayed=nil;return end
        if not menu_tag or speaking or offer.sub~=(not not sub) or
            (not sub and acting) then offer.elapsed=0;return end
        local list=offer.sub and w.SubTopicList or w.TopicList
        local border=offer.sub and w.SubTopicListContainer or w.TopicListContainer
        offer.elapsed=offer.elapsed+dt
        if m.displayed and offer.elapsed<.5 then return end
        local n=list:GetNumItems()
        local shown,hidden=choice_visibility(w,list,border)
        if shown==nil then offer.visibility='unresolved'
        elseif shown then offer.visibility='visible'
        elseif hidden==border then offer.visibility='hidden_border'
        elseif hidden==list then offer.visibility='hidden_list'
        else offer.visibility='hidden_ancestor' end
        if shown==nil then return end
        if not offer.topics then
            if offer.elapsed<.35 then return end
            offer.topics=current_rows(list,n,group)
            if not offer.topics then offer.elapsed=0;return end
        end
        if shown and same_rows(list,n,offer.topics) then
            m.displayed=offer;m.offer=nil
            offer.elapsed=0
            return
        end
        -- An already presented list may be intentionally emptied on advance.
        -- Only restore that list if its hidden rows still match the same offer.
        if m.displayed and (shown or not same_rows(list,n,offer.topics)) then
            m.displayed=nil;return
        end
        if offer.elapsed<.35 then return end
        offer.elapsed=0
        if not offer.retried then
            for _,t in ipairs(offer.topics) do if not valid_topic(t) then m.offer=nil;m.displayed=nil;return end end
            offer.retried=true;m.recovery='redispatched'
            -- Use the Blueprint entry point. It also arms the next choice and
            -- switches the widget between main and nested navigation.
            if offer.sub then w:ShowSubTopicSelection(offer.topics)
            else w:ShowTopicSelection(offer.topics) end
        elseif not offer.revealed and hidden==border and same_rows(list,n,offer.topics) then
            -- Match the stock presenter's exact two Border states. A hidden
            -- list, common parent or root must remain under Gothic's control.
            local sibling=offer.sub and w.TopicListContainer or w.SubTopicListContainer
            if not live(sibling) then return end
            offer.revealed=true;m.recovery='revealed'
            sibling:SetVisibility(1)
            border:SetVisibility(0)
        end
    end
    function m.tick(pawn,pc,dt,acting_tag,menu_tag)
        if not enabled() or not live(pawn) then m.close();return end
        if m.pawn and m.pawn~=pawn then m.close() end
        m.session=pawn;m.can_skip=false
        m.prepare(pawn,dt)
        if not m.installed then pcall(m.install) end
        local group,w=binding(m.ability,pawn,pc)
        m.search=math.max(0,(m.search or 0)-(dt or 0))
        if not w and m.cls and m.search==0 then
            m.search=.8
            for _,a in ipairs(m.cls:get_objects_matching(false) or {}) do
                local ok,g,widget=pcall(binding,a,pawn,pc)
                if ok and widget then
                    if a~=m.ability then m.offer=nil;m.displayed=nil;m.event=nil;m.resume_group=nil end
                    m.ability=a;m.pawn=pawn;group=g;w=widget;break
                end
            end
        end
        m.widget=w
        local sub,acting,main_n,sub_n
        if w then
            sub=group:IsInSubdialog();acting=group:IsActingTopic()
            main_n=w.TopicList:GetNumItems();sub_n=w.SubTopicList:GetNumItems()
            check_offer(w,group,sub,acting,menu_tag,dt or 0)
            m.can_skip=menu_tag and acting_tag and acting and not sub and main_n==0 and sub_n==0 and not m.offer
            if m.skip and m.skip==w and m.can_skip then
                w:NotifyUserRequestedSkip();m.event='manual_skip'
            end
        end
        m.skip=nil
        local subtitle_visible
        if w then
            pcall(function() subtitle_visible=w.SubtitleContainer:IsVisible() end)
        end
        local tracked=m.offer or m.displayed
        local branch_visibility=tracked and tracked.visibility
        local key=table.concat({tostring(m.sequence),m.event or '',tostring(main_n),tostring(sub_n),tostring(acting),
            tostring(acting_tag),tostring(menu_tag),tostring(m.offer and m.offer.retried),tostring(m.effective_subtitles),
            tostring(subtitle_visible),m.recovery or '',tostring(m.displayed~=nil),branch_visibility or ''},'|')
        if key~=m.last_trace then
            m.last_trace=key
            trace({source=w and 'PlayerConversationWidget' or 'waiting_ability',widget=w and w:get_full_name(),
                event=m.event,group_acting=acting,asc_acting=acting_tag,menu=menu_tag,subdialog=sub,
                version='0.3.298',main_rows=main_n,sub_rows=sub_n,offered=m.offer and m.offer.topics and #m.offer.topics,
                speaking=m.speech_group==group and m.speaking or false,events=m.sequence,
                recovery=m.recovery,branch_visibility=branch_visibility,displayed=m.displayed~=nil,
                replayed=m.recovery~=nil,stock_subtitles=m.stock_subtitles,
                effective_subtitles=m.effective_subtitles,subtitle_visible=subtitle_visible,hooks=m.hooks})
        end
    end
    return m
end
return M
