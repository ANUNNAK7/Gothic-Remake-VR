-- Station-local cosmetics. The crafting owner supplies a positioned VR mesh and
-- the geometric heat/interaction condition. Never attach to the NPC or station.
local M={}
local cooks='SFX/Objects/Cooking/SFX_OBJ_Cooking_'
local alchemy='SFX/Objects/Crafting/Alchemy/SFX_OBJ_Alchemy_'
local particles='/Game/Assets/VFX/Particles/'
local specs={
    pan={loop=cooks..'Pan_FryLoop', begin=cooks..'Pan_FryStart', finish=cooks..'Pan_FryEnd',
        continuous=particles..'General/Particles/P_PanCook', z=3, scale=.72,
        toss={sound=cooks..'Pan_TossFood',interval=.55}},
    pot={z=8,scale=.45,stir={sound=cooks..'Couldron_Stir',
        visual=particles..'Ambient/CharacterFX/Cauldron/P_CauldronShake_01',interval=.72}},
    alchemy={z=25,scale=.23,shake={sound=alchemy..'IngredientSplash',
        visual=particles..'TrailerVFX/P_Trailer_Alchemy_Splashes',interval=.45}},
}
local function default_backend(live)
    local api=uevr.api
    local function cdo(path) return api:find_uobject('Class /Script/'..path):get_class_default_object() end
    local function vec(x,y,z)
        local v=StructObject.new(api:find_uobject('ScriptStruct /Script/CoreUObject.Vector'))
        v.X,v.Y,v.Z=x,y,z
        return v
    end
    local function visual_asset(package)
        local name=package:match('[^/]+$')
        local function resolve()
            local data=StructObject.new(api:find_uobject('ScriptStruct /Script/CoreUObject.AssetData'))
            local strings=cdo('Engine.KismetStringLibrary')
            local function fname(value) return strings:Conv_StringToName(value) end
            data.PackageName=fname(package)
            data.PackagePath=fname(package:match('^(.+)/'))
            data.AssetName=fname(name)
            data.AssetClassPath.PackageName=fname('/Script/Niagara')
            data.AssetClassPath.AssetName=fname('NiagaraSystem')
            local asset=cdo('AssetRegistry.AssetRegistryHelpers'):GetAsset(data)
            if live(asset) and asset:get_full_name():gsub('%z+$','')=='NiagaraSystem '..package..'.'..name then return asset end
        end
        local ok,found=pcall(resolve)
        if ok and found then return found end
        return api:find_uobject('NiagaraSystem '..package..'.'..name)
    end
    return {
        load=function(key,is_sound)
            if not is_sound then return visual_asset(key) end
            local ok,asset=pcall(function() return cdo('FMODStudio.FMODBlueprintStatics'):FindEventByName('event:/'..key) end)
            if ok and live(asset) then return asset end
            return api:find_uobject('FMODEvent /Game/FMOD/Events/'..key..'.'..key:match('[^/]+$'))
        end,
        sound=function(event,mesh,point)
            return cdo('FMODStudio.FMODBlueprintStatics'):PlayEventAttached(event,mesh,'None',vec(point.x,point.y,point.z),0,true,true,true)
        end,
        visual=function(asset,mesh,point,scale,vertical)
            local rot=cdo('Engine.KismetMathLibrary'):MakeRotator(0,0,0)
            local component=cdo('Niagara.NiagaraFunctionLibrary'):SpawnSystemAttached(asset,mesh,'None',vec(point.x,point.y,point.z),rot,0,false,false,0,false)
            if live(component) then
                -- A cosmetic parent may have non-unit scale. Keep emitted drops
                -- flask-sized in world space and let the local origin follow it.
                local ok,err=pcall(function()
                    component:SetAbsolute(false,vertical,true)
                    if vertical then
                        local hit=StructObject.new(api:find_uobject('ScriptStruct /Script/Engine.HitResult'))
                        component:K2_SetWorldRotation(rot,false,hit,true)
                    end
                    component:SetWorldScale3D(vec(scale,scale,scale))
                    component:Activate(true)
                end)
                if not ok then
                    pcall(function() component:K2_DestroyComponent(component:GetOwner()) end)
                    error(err)
                end
            end
            return component
        end,
        stop=function(c,sound)
            if sound then c:Stop() else c:Deactivate() end
            if live(c) then c:K2_DestroyComponent(c:GetOwner()) end
        end,
        complete=function(c) return c:IsComplete() end,
    }
end
function M.new(host)
    local live=assert(host.live)
    local backend=host.backend or default_backend(live)
    local self={assets={},active=false,count=0}
    local function safe(f,...)
        local ok,value=pcall(f,...)
        if not ok then self.last_error=tostring(value);return nil end
        return value
    end
    -- UFMODAudioComponent pausing keeps the event instance under the BP's
    -- control: if InteractionEnds stops it we never restart it on release.
    local function restore_borrowed(slot,world_valid)
        local entry=self[slot]
        self[slot]=nil
        if not world_valid or not entry or not entry.owned or not live(entry.component) then return end
        local c=entry.component
        safe(function()
            if slot=='stock_audio' then
                if c:GetPaused() then c:SetPaused(false) end
            elseif c.bHiddenInGame then
                c:SetHiddenInGame(false,false)
            end
        end)
    end
    local function suppress(slot,c)
        local entry=self[slot]
        if entry and entry.component~=c then restore_borrowed(slot,true);entry=nil end
        if not live(c) then return end
        if not entry then entry={component=c,owned=false};self[slot]=entry end
        safe(function()
            if slot=='stock_audio' then
                if c:IsPlaying() and c:GetPaused()==false then c:SetPaused(true);entry.owned=true end
            elseif c.bHiddenInGame==false then
                c:SetHiddenInGame(true,false);entry.owned=true
            end
        end)
    end
    local function stock_pan(now)
        if not host.station or now<(self.next_stock or 0) then return end
        self.next_stock=now+.15
        local actor=host.station
        if type(actor)=='function' then actor=safe(actor) end
        if not live(actor) then actor=nil end
        if self.station~=actor then
            restore_borrowed('stock_audio',true);restore_borrowed('stock_smoke',true)
            self.station=actor
        end
        if actor then
            -- These are named component properties in Interactive_Pan_C.
            suppress('stock_audio',safe(function() return actor.AudioComponent_PanFizzle end))
            suppress('stock_smoke',safe(function() return actor.VFX_PanSmoke end))
        end
    end
    local function stop(slot,sound)
        local c=self[slot]
        self[slot]=nil
        if c and live(c) then safe(backend.stop,c,sound) end
    end
    local function play(slot,key,sound,now)
        if not key then return end
        stop(slot,sound)
        local cache=self.assets[key]
        if not cache or not live(cache.asset) then
            if cache and now<cache.retry then return end
            cache={asset=safe(backend.load,key,sound),retry=now+4}
            self.assets[key]=cache
        end
        if not live(cache.asset) then return end
        local sp=specs[self.kind]
        self[slot]=safe(sound and backend.sound or backend.visual,cache.asset,self.mesh,self.point,sp.scale,self.kind~="alchemy")
    end
    function self:reset(worldValid)
        restore_borrowed('stock_audio',worldValid~=false);restore_borrowed('stock_smoke',worldValid~=false)
        self.station,self.next_stock=nil,0
        if worldValid~=false then
            stop('loop',true);stop('edge',true);stop('shot',true);stop('steam',false);stop('splash',false)
        else
            self.loop,self.edge,self.shot,self.steam,self.splash=nil,nil,nil,nil,nil
        end
        self.kind,self.mesh,self.active,self.until_time,self.next_check=nil,nil,false,0,0
        self.assets={}
        self.point=nil
    end
    function self:update(kind,mesh,engaged,now,point)
        now=tonumber(now) or 0
        if not specs[kind] or not live(mesh) then
            if self.mesh then self:reset(true) end
            return
        end
        if self.mesh~=mesh or self.kind~=kind then
            self:reset(true)
            self.mesh,self.kind=mesh,kind
        end
        local sp=specs[kind]
        if kind=='pan' then stock_pan(now) end
        self.point=point or self.point or {x=0,y=0,z=sp.z}
        engaged=not not engaged
        if self.active~=engaged then
            self.active=engaged
            if engaged then
                play('edge',sp.begin,true,now);play('loop',sp.loop,true,now)
                play('steam',sp.continuous,false,now)
                self.next_check=now+1
            else
                stop('loop',true);stop('steam',false)
                stop('shot',true);stop('splash',false)
                play('edge',sp.finish,true,now)
            end
        elseif engaged and sp.continuous and now>=self.next_check then
            self.next_check=now+1
            if not live(self.steam) or safe(backend.complete,self.steam) then play('steam',sp.continuous,false,now) end
            if not live(self.loop) then play('loop',sp.loop,true,now) end
        end
    end
    function self:trigger(action,now)
        now=tonumber(now) or 0
        local rule=self.kind and specs[self.kind][action]
        if not rule or not live(self.mesh) or now<self.until_time then return false end
        if action=='stir' and not self.active then return false end
        self.until_time=now+rule.interval
        play('shot',rule.sound,true,now);play('splash',rule.visual,false,now)
        self.count=self.count+1
        return true
    end
    return self
end
return M
