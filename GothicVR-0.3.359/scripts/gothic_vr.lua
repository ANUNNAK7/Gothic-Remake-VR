-- GothicVR 0.3.1: исследовательский прототип. Требует UEVR с Lua API.
local Core = {}
-- LOD0 nock ring centre and displacements (mesh-space cm), decoded from
-- each shipped skeletal mesh's position buffer and compressed morph batches.
-- XYZ rest, -X stretch, +X squash, +Y right, -Y left, +Z up, -Z down.
Core.bow_nocks={
    diego_sm_itrw_bow_diego={-16.67,-0.06,-0.0,80.03,9.99,19.98,20.02,30.01,30.0},
    long_01={-16.61,-0.02,0.0,80.03,10.04,20.08,20.06,30.0,30.03},
    long_02={-16.67,-0.0,0.0,79.7,9.99,20.05,19.74,29.97,29.99},
    long_03={-16.66,-0.04,0.0,79.94,9.77,20.01,20.12,30.0,29.84},
    long_04={-16.69,0.02,0.03,79.96,10.0,19.98,20.01,29.97,30.01},
    long_05={-16.69,-0.0,0.0,79.92,10.05,20.03,19.98,29.99,30.02},
    long_06={-16.69,-0.04,0.0,80.0,10.0,20.11,19.72,29.92,30.01},
    long_07={-16.69,0.0,-0.0,79.9,10.26,20.02,20.02,30.07,30.04},
    long_08={-16.56,-0.0,-0.0,80.0,10.11,20.04,19.76,30.14,29.98},
    long_09={-16.67,0.23,0.0,80.03,9.48,19.68,19.95,30.08,29.89},
    long={-16.66,-0.04,0.0,79.94,9.77,20.01,20.12,30.0,29.84},
    small_01={-16.55,0.03,-0.0,80.03,9.92,19.97,19.97,30.05,30.01},
    small_02={-16.55,-0.02,0.0,80.02,9.56,20.07,20.08,30.0,29.66},
    small_03={-16.58,-0.0,0.0,79.96,10.11,19.96,19.92,30.1,30.08},
    small_04={-16.55,0.03,-0.0,80.04,10.11,19.99,19.99,30.0,29.99},
    small_05={-16.55,0.02,-0.0,80.06,10.08,19.96,19.96,30.01,30.01},
    war_01={-16.67,-0.09,-0.0,80.04,10.0,20.04,20.04,29.97,30.0},
    war_02={-16.62,-0.23,-0.0,80.13,9.89,20.23,19.95,29.71,29.71},
    war_03={-16.53,0.0,-0.0,80.16,9.52,20.04,20.04,30.06,29.99},
    war_04={-16.61,-0.0,0.0,80.03,10.01,19.99,19.99,30.0,30.0},
    war_05={-16.61,0.01,0.0,80.0,10.0,20.04,20.04,29.99,29.99},
    wolf={-16.67,0.0,-0.0,80.03,9.48,20.03,19.98,29.5,29.51},
}

Core.bow_morph_names={'Bow_stretch','Bow_squash','Bow_R','Bow_L','Bow_Up','Bow_Dwn'}
-- Long 10/11/12 share the cooked export SK_ItRw_Bow_Long.
Core.bow_nocks.long_10=Core.bow_nocks.long
-- Cooked SK_ItRw_Crossbow_01..04 LOD0: longitudinal +Z, transverse Y.
-- All four share the same root/HandleSocket and crossbow_barret reference frame.
-- LOD0 median of the central string ring (54 distinct rest/delta pairs per
-- SK, |Y| < 2.5 cm and stretch delta Z < -18 cm). Position then morph delta.
Core.crossbow_nocks={
    {-2.1133,-.0005,46.0625, 0,0,-20.256},
    {-1.9775,0,46.0938, -.420,0,-19.956},
    {-2.3984,-.0146,46.0312, 0,0,-19.968},
    {-1.9976,-.0239,46.0938, 0,0,-19.944},
}
Core.crossbow_fingers={thumb=.72,index=.38,middle=.86,ring=.87,pinky=.83}
-- Local X, outer Y and selected longitudinal contact on each cooked lower lever.
-- Keep the headset-confirmed 01. On 02..04 the next nearby LOD0 cross-section
-- is 1.30..2.43 cm farther forward, seating the stock that much toward the shoulder.
Core.crossbow_trigger={{4.43,.44,13.37},{4.38,.33,14.67},{4.47,.21,15.80},{4.36,.47,15.73}}
-- Parent-local right finger rotations, A_Man_Crossbow_N_Aim_Idle (also Shoot frame 0).
Core.crossbow_aim_grip={side='r',fingers={
    thumb_01_r={x=-.593869,y=-.509783,z=.307340,w=.541280},
    thumb_02_r={x=-.033894,y=.020101,z=.359544,w=.932296},
    thumb_03_r={x=0,y=0,z=-.077846,w=-.996965},
    index_01_r={x=.063560,y=.297187,z=.335522,w=.891664},
    index_02_r={x=-.076257,y=-.002230,z=.095772,w=.992476},
    index_03_r={x=.045408,y=.021433,z=.180161,w=.982355},
    middle_01_r={x=-.027831,y=.281596,z=.314523,w=.906093},
    middle_02_r={x=0,y=0,z=.269155,w=.963097},
    middle_03_r={x=.009237,y=-.005523,z=.276798,w=.960868},
    ring_01_r={x=.131538,y=.246442,z=.492351,w=.824351},
    ring_02_r={x=0,y=0,z=.310437,w=.950594},
    ring_03_r={x=0,y=0,z=-.055061,w=.998483},
    pinky_01_r={x=.194876,y=.131481,z=.622210,w=.746720},
    pinky_02_r={x=0,y=0,z=-.072017,w=-.997403},
    pinky_03_r={x=0,y=0,z=.174632,w=.984634},
}}
function Core.crossbow_model(name)
    return tonumber((name or ''):lower():match('itrw_crossbow_0([1-4])%f[^%d]'))
end
-- Left support hand from standing A_Man_Crossbow_N_Aim_Idle, parent-local rotations.
Core.crossbow_support_grip={side='l',fingers={
    thumb_01_l={x=-.559608,y=-.461838,z=-.238575,w=.645466},
    thumb_02_l={x=0,y=0,z=.213129,w=.977024},
    thumb_03_l={x=0,y=0,z=-.005463,w=.999985},
    index_01_l={x=.040596,y=.099643,z=.093759,w=.989764},
    index_02_l={x=0,y=0,z=.574322,w=.818630},
    index_03_l={x=0,y=0,z=.173734,w=.984793},
    middle_01_l={x=.032812,y=.022269,z=.289557,w=.956339},
    middle_02_l={x=0,y=0,z=.581816,w=.813321},
    middle_03_l={x=0,y=0,z=.233592,w=.972335},
    ring_01_l={x=.081011,y=.002474,z=.332951,w=.939455},
    ring_02_l={x=0,y=0,z=.523648,w=.851935},
    ring_03_l={x=0,y=0,z=.280750,w=.959781},
    pinky_01_l={x=.196028,y=.036477,z=.378967,w=.903674},
    pinky_02_l={x=0,y=0,z=.365155,w=.930947},
    pinky_03_l={x=0,y=0,z=.317550,w=.948241},
}}
function Core.crossbow_left_pose(input,phase,support)
    if not input or not input.enabled then return 'open' end
    if input.left and (phase=='held' or phase=='drawing') then return phase end
    if input.grip then return support and 'support' or 'closed' end
    return 'open'
end
function Core.is_hand_bow(def,name)
    if not def then return false end
    local ok,tag=pcall(function() return def:GetItemType().TagName:to_string():lower() end)
    if ok and tag and tag~='' and tag~='none' then
        return tag=='item.weapon.bow' or tag:sub(1,16)=='item.weapon.bow.'
    end
    local id=(name or ''):lower()
    return id:find('itrw_bow_',1,true)~=nil or id:match('^bow_testweapon_')~=nil
        or id:find('default__bow_testweapon_',1,true)~=nil
end
function Core.solve_bow_nock(p,point,weights)
    local x,y,z=point.X-p[1],point.Y-p[2],point.Z-p[3]
    x=math.max(-p[4],math.min(p[5],x))
    y=math.max(-p[7],math.min(p[6],y))
    z=math.max(-p[9],math.min(p[8],z))
    weights.Bow_stretch=math.max(0,-x)/p[4];weights.Bow_squash=math.max(0,x)/p[5]
    weights.Bow_R=math.max(0,y)/p[6];weights.Bow_L=math.max(0,-y)/p[7]
    weights.Bow_Up=math.max(0,z)/p[8];weights.Bow_Dwn=math.max(0,-z)/p[9]
    return p[1]+x,p[2]+y,p[3]+z
end
function Core.profile_clock() return (os and os.clock and os.clock()) or 0 end
function Core.bow_shape(previous,target,dt)
    target=math.max(0,math.min(1,target or 0))
    if not previous then return target end
    local value=previous+(target-previous)*(1-math.exp(-14*math.max(0,math.min(.1,dt or 0))))
    if target==0 and value<.003 then return 0 end
    return value
end

function Core.magic_float(w,i,p,side,time)
    local f={x=(i.x+p.x)*.5-w.x,y=(i.y+p.y)*.5-w.y,z=(i.z+p.z)*.5-w.z}
    local a={x=i.x-p.x,y=i.y-p.y,z=i.z-p.z}
    local sign=side=='r' and -1 or 1
    local n={x=sign*(a.y*f.z-a.z*f.y),y=sign*(a.z*f.x-a.x*f.z),z=sign*(a.x*f.y-a.y*f.x)}
    local length=math.sqrt(n.x*n.x+n.y*n.y+n.z*n.z)
    if length<.001 then return {x=0,y=0,z=0} end
    local height=9+.6*math.sin((time or 0)*2.2)
    return {x=n.x/length*height,y=n.y/length*height,z=n.z/length*height}
end

function Core.stow_zone(forward,lateral,dz)
    local shoulder=forward < -7 and forward > -55 and lateral>3 and lateral<55 and dz> -42 and dz<14
    -- Below the mouth, above the knees; an elliptical torso, not a box around the player.
    local torso=dz < -22 and dz > -88 and ((forward+2)/23)^2+(lateral/29)^2 < 1
    return shoulder or torso
end

-- World centimetres relative to the HMD, along the avatar's horizontal axes.
function Core.quiver_zone(forward,right,height)
    local shoulder=forward>=-55 and forward<=8 and right>=4 and right<=55 and height>=-32 and height<=28
    local behind_head=forward>=-48 and forward<=-10 and right>=-20 and right<=30 and height>=-14 and height<=32
    return shoulder or behind_head
end

-- XInput can poll several times between game ticks. A click belongs to the
-- phase in which it was made, and equipping with a trigger held is inert.
function Core.crossbow_input(input,g,active,phase)
    if not active then
        input.enabled=false
        input.grip=false;input.support_press=nil
        input.seeking=nil;input.fire=nil;input.dropped=nil
        return
    end
    local grip=math.floor(g.wButtons/256)%2==1
    if not grip then input.support_press=nil
    elseif input.enabled and not input.grip and (phase=='empty' or phase=='loaded') then input.support_press=true end
    input.grip=grip
    local left=g.bLeftTrigger>90
    local right=g.bRightTrigger>90
    if input.enabled and left and not input.left and phase~='loaded' then input.seeking=true end
    if not left then
        if input.enabled and input.left then input.dropped=true end
        input.seeking=nil
    end
    -- Tracking and XInput are sampled separately. The same game tick can
    -- seat the bolt and receive a fresh click; a click earlier in the draw expires.
    if input.enabled and right and not input.right and (phase=='loaded' or phase=='drawing') then input.fire=true end
    if grip then g.wButtons=g.wButtons-256 end
    g.bLeftTrigger=0
    g.bRightTrigger=0
    input.left=left
    input.right=right
    input.enabled=active
end

-- Inputs are world centimetres in the frame of the currently held stock.
-- Progress describes the tail of the bolt on the rail (front=0, latch=1).
function Core.crossbow_slide(loadout,hand,front,rear,up,held,dt)
    if loadout.phase=='loaded' or loadout.phase=='empty' then return end
    if not held or not hand or not front or not rear or not up or dt<=0 or dt>.15 then
        loadout.phase='empty'
        loadout.progress=0
        return
    end
    local x,y,z=rear.X-front.X,rear.Y-front.Y,rear.Z-front.Z
    local length=math.sqrt(x*x+y*y+z*z)
    if length<6 then return end
    x,y,z=x/length,y/length,z/length
    local hx,hy,hz=hand.X-front.X,hand.Y-front.Y,hand.Z-front.Z
    local along=hx*x+hy*y+hz*z
    local rx,ry,rz=hx-along*x,hy-along*y,hz-along*z
    local above=rx*up.X+ry*up.Y+rz*up.Z
    local radius=loadout.phase=='drawing' and 15 or 12
    local aligned=above>=-4 and rx*rx+ry*ry+rz*rz<=radius*radius
    if loadout.phase=='held' then
        if aligned and along>=-9 and along<=math.min(9,length*.27) then
            loadout.phase='drawing'
            loadout.entry=math.max(0,along)
        else return end
    elseif not aligned or along< -12 or along>length+14 or
        math.abs(along-loadout.last_along)>math.min(24,4+420*dt) then
        loadout.phase='held'
        loadout.progress=0
        return
    end
    loadout.last_along=along
    loadout.progress=math.max(0,math.min(1,along/length))
    if along>=length-math.min(5,length*.13) and along-loadout.entry>=length*.60 then
        loadout.progress=1
        loadout.phase='loaded'
    end
end

function Core.magic_cast_pose(name)
    local n=(name or ''):lower()
    return n:find('/runescrolls/cast/',1,true)~=nil and not n:find('/equip/',1,true)
end

Core.grip_items={
["apple_test"]="round_food",
["axe1h_testweapon_long"]="weapon_handle",
["axe1h_testweapon_longest_sickle"]="weapon_handle",
["axe1h_testweapon_short"]="weapon_handle",
["axe1htest_weapon"]="weapon_handle",
["axe2h_testweapon_long"]="weapon_handle",
["axe2h_testweapon_short"]="weapon_handle",
["axe2h_testweapon_shortest_pickaxe"]="weapon_handle",
["berrys_01_empty"]="food",
["bloodwood_01_empty"]="food",
["bow_testweapon_long"]="bow",
["bow_testweapon_small"]="bow",
["crossbow_testweapon_narrow"]="crossbow",
["crossbow_testweapon_wide"]="crossbow",
["crw_armor_h"]="armor",
["dmb_armor_m"]="armor",
["ebr_armor_h_01"]="armor",
["ebr_armor_h_02"]="armor",
["ebr_armor_m"]="armor",
["flameberry_01_empty"]="food",
["grd_armor"]="armor",
["gur_armor_h"]="armor",
["gur_armor_m"]="armor",
["healthpotion01"]="bottle",
["healthpotion02"]="bottle",
["healthpotion03"]="bottle",
["herb_01_empty"]="food",
["herb_02_empty"]="food",
["herb_03_empty"]="food",
["intermediateswordh1basic"]="torch",
["itai_box"]="ambient",
["itai_brushwood"]="ambient",
["itai_foodbag"]="ambient",
["itai_orebag"]="material",
["itai_plank"]="ambient",
["itam_arrow"]="unclassified",
["itam_bolt"]="unclassified",
["itar_rune_balllightning"]="weapon_handle",
["itar_rune_breathofdeath"]="weapon_handle",
["itar_rune_chainlightning"]="weapon_handle",
["itar_rune_charm"]="rune",
["itar_rune_control"]="rune",
["itar_rune_deathtotheundead"]="rune",
["itar_rune_fireball"]="rune",
["itar_rune_firebolt"]="rune",
["itar_rune_firerain"]="rune",
["itar_rune_fistofwind"]="rune",
["itar_rune_heal"]="rune",
["itar_rune_iceblock"]="rune",
["itar_rune_icebolt"]="rune",
["itar_rune_icewave"]="rune",
["itar_rune_light"]="rune",
["itar_rune_pyrokinesis"]="weapon_handle",
["itar_rune_sleep"]="rune",
["itar_rune_stormfist"]="rune",
["itar_rune_stormoffire"]="weapon_handle",
["itar_rune_telekinesis"]="rune",
["itar_rune_teleporttomagiciansoffire"]="rune",
["itar_rune_teleporttomagiciansofwater"]="rune",
["itar_rune_teleporttonecromancer"]="rune",
["itar_rune_teleporttosunkentower"]="rune",
["itar_rune_teleporttoswampcamp"]="rune",
["itar_rune_urizielwaveofdeath"]="rune",
["itar_scroll_balllightning"]="scroll",
["itar_scroll_chainlightning"]="scroll",
["itar_scroll_charm"]="scroll",
["itar_scroll_control"]="scroll",
["itar_scroll_deathtotheundead"]="scroll",
["itar_scroll_fear"]="scroll",
["itar_scroll_fireball"]="scroll",
["itar_scroll_firebolt"]="scroll",
["itar_scroll_firerain"]="scroll",
["itar_scroll_fistofwind"]="scroll",
["itar_scroll_heal"]="scroll",
["itar_scroll_iceblock"]="scroll",
["itar_scroll_icebolt"]="scroll",
["itar_scroll_icewave"]="scroll",
["itar_scroll_innospray"]="scroll",
["itar_scroll_light"]="scroll",
["itar_scroll_pyrokinesis"]="scroll",
["itar_scroll_shrink"]="scroll",
["itar_scroll_sleep"]="scroll",
["itar_scroll_stormfist"]="scroll",
["itar_scroll_stormoffire"]="scroll",
["itar_scroll_summonarmyofdarkness"]="scroll",
["itar_scroll_summondemon"]="scroll",
["itar_scroll_summongolem"]="scroll",
["itar_scroll_summonskeletons"]="scroll",
["itar_scroll_telekinesis"]="scroll",
["itar_scroll_transformbiter"]="scroll",
["itar_scroll_transformbloodfly"]="scroll",
["itar_scroll_transformbloodhound"]="scroll",
["itar_scroll_transformfirelizard"]="scroll",
["itar_scroll_transformharpy"]="scroll",
["itar_scroll_transformlizard"]="scroll",
["itar_scroll_transformlurker"]="scroll",
["itar_scroll_transformmeatbug"]="scroll",
["itar_scroll_transformminecrawler"]="scroll",
["itar_scroll_transformmolerat"]="scroll",
["itar_scroll_transformorcdog"]="scroll",
["itar_scroll_transformrazor"]="scroll",
["itar_scroll_transformscavenger"]="scroll",
["itar_scroll_transformshadowbeast"]="scroll",
["itar_scroll_transformsnapper"]="scroll",
["itar_scroll_transformswampshark"]="scroll",
["itar_scroll_transformwolf"]="scroll",
["itat_amulet_brotherhood"]="small_pinch",
["itat_amulet_dexterity_01"]="small_pinch",
["itat_amulet_dexterity_02"]="small_pinch",
["itat_amulet_enlight"]="small_pinch",
["itat_amulet_fire"]="small_pinch",
["itat_amulet_innos"]="small_pinch",
["itat_amulet_life"]="small_pinch",
["itat_amulet_magic_01"]="small_pinch",
["itat_amulet_magic_02"]="small_pinch",
["itat_amulet_magicfire"]="small_pinch",
["itat_amulet_neks"]="small_pinch",
["itat_amulet_orc"]="small_pinch",
["itat_amulet_orcmummy"]="small_pinch",
["itat_amulet_power"]="small_pinch",
["itat_amulet_projectile"]="small_pinch",
["itat_amulet_protection"]="small_pinch",
["itat_amulet_ranged"]="small_pinch",
["itat_amulet_strong_01"]="small_pinch",
["itat_amulet_strong_02"]="small_pinch",
["itat_amulet_ulu_talisman"]="small_pinch",
["itat_amulet_water"]="small_pinch",
["itat_amulet_weapon"]="small_pinch",
["itat_biter_01"]="material",
["itat_biter_02"]="material",
["itat_biter_03"]="material",
["itat_bloodfly_01"]="material",
["itat_bloodfly_02"]="material",
["itat_bloodfly_03"]="material",
["itat_bloodhound_01"]="material",
["itat_bloodhound_02"]="material",
["itat_crawler_01"]="material",
["itat_crawler_02"]="material",
["itat_crawlerqueen"]="material",
["itat_damlurker_01"]="material",
["itat_firegolem_01"]="material",
["itat_firegolem_02"]="material",
["itat_firelizard_01"]="material",
["itat_firelizard_02"]="material",
["itat_firelizard_03"]="material",
["itat_firelizard_04"]="material",
["itat_firelizard_05"]="material",
["itat_harpy_01"]="material",
["itat_harpy_02"]="material",
["itat_icegolem_01"]="material",
["itat_icegolem_02"]="material",
["itat_lizard_01"]="material",
["itat_lizard_02"]="material",
["itat_lizard_03"]="material",
["itat_lurker_01"]="material",
["itat_lurker_02"]="material",
["itat_lurker_03"]="material",
["itat_meatbug_01"]="food",
["itat_minecrawlerqueen_01"]="material",
["itat_orcdog_01"]="material",
["itat_orcdog_02"]="material",
["itat_razor_01"]="material",
["itat_razor_02"]="material",
["itat_ring_enlight"]="small_pinch",
["itat_ring_fire_01"]="small_pinch",
["itat_ring_fire_02"]="small_pinch",
["itat_ring_life_01"]="small_pinch",
["itat_ring_life_02"]="small_pinch",
["itat_ring_magic_01"]="small_pinch",
["itat_ring_magic_02"]="small_pinch",
["itat_ring_magic_03"]="small_pinch",
["itat_ring_magicfire_01"]="small_pinch",
["itat_ring_magicfire_02"]="small_pinch",
["itat_ring_mordrag"]="small_pinch",
["itat_ring_power"]="small_pinch",
["itat_ring_projectile_01"]="small_pinch",
["itat_ring_projectile_02"]="small_pinch",
["itat_ring_ranged_01"]="small_pinch",
["itat_ring_ranged_02"]="small_pinch",
["itat_ring_scatty"]="small_pinch",
["itat_ring_skill_01"]="small_pinch",
["itat_ring_skill_02"]="small_pinch",
["itat_ring_strong_01"]="small_pinch",
["itat_ring_strong_02"]="small_pinch",
["itat_ring_total_01"]="small_pinch",
["itat_ring_total_02"]="small_pinch",
["itat_ring_weapon_01"]="small_pinch",
["itat_ring_weapon_02"]="small_pinch",
["itat_scavenger_01"]="material",
["itat_scavenger_02"]="material",
["itat_shadow_01"]="material",
["itat_shadow_02"]="material",
["itat_shadow_03"]="material",
["itat_shadow_04"]="material",
["itat_shadow_05"]="material",
["itat_shadow_06"]="material",
["itat_snapper_01"]="material",
["itat_snapper_02"]="material",
["itat_stonegolem_01"]="material",
["itat_stonegolem_02"]="material",
["itat_swampshark_01"]="material",
["itat_swampshark_02"]="material",
["itat_swampshark_03"]="material",
["itat_swampshark_04"]="material",
["itat_teeth_01"]="material",
["itat_troll_01"]="material",
["itat_troll_02"]="material",
["itat_troll_03"]="material",
["itat_wolf_01"]="material",
["itat_wolf_02"]="material",
["itat_wolf_03"]="material",
["itchestkey01"]="food",
["itdoorkey01"]="food",
["itfo_apple"]="round_food",
["itfo_cabbage"]="round_food",
["itfo_carrot"]="long_food",
["itfo_cheese"]="wide_food",
["itfo_crawlersoup"]="bowl",
["itfo_dragonsbreathstew"]="bowl",
["itfo_grilledscavenger"]="food",
["itfo_lemon"]="round_food",
["itfo_loaf"]="wide_food",
["itfo_meatbugragout"]="bowl",
["itfo_meatbugsauteed"]="bowl",
["itfo_mushroomstew"]="bowl",
["itfo_mutton_01"]="food",
["itfo_mutton_02"]="food",
["itfo_muttonraw"]="food",
["itfo_onion"]="round_food",
["itfo_ottostew"]="bowl",
["itfo_pear"]="round_food",
["itfo_plants_berrys_01"]="herb",
["itfo_plants_bloodwood_01"]="herb",
["itfo_plants_coral"]="herb",
["itfo_plants_darkshade"]="herb",
["itfo_plants_dewleaf"]="herb",
["itfo_plants_duskbell"]="herb",
["itfo_plants_flameberry_01"]="herb",
["itfo_plants_herb_01"]="herb",
["itfo_plants_herb_02"]="herb",
["itfo_plants_herb_03"]="herb",
["itfo_plants_lobelia"]="herb",
["itfo_plants_mistcap"]="herb",
["itfo_plants_mountainmoss_01"]="herb",
["itfo_plants_mountainmoss_02"]="herb",
["itfo_plants_mushroom_01"]="herb",
["itfo_plants_mushroom_02"]="herb",
["itfo_plants_nightshadow_01"]="herb",
["itfo_plants_nightshadow_02"]="herb",
["itfo_plants_orcherb_01"]="herb",
["itfo_plants_orcherb_02"]="herb",
["itfo_plants_orcspore"]="herb",
["itfo_plants_ravenherb_01"]="herb",
["itfo_plants_ravenherb_02"]="herb",
["itfo_plants_seraphis_01"]="herb",
["itfo_plants_siren"]="herb",
["itfo_plants_stoneroot_01"]="herb",
["itfo_plants_stoneroot_02"]="herb",
["itfo_plants_trollbane"]="herb",
["itfo_plants_velayis_01"]="herb",
["itfo_plants_widow"]="herb",
["itfo_potato"]="round_food",
["itfo_potion_beer"]="bottle",
["itfo_potion_booze"]="bottle",
["itfo_potion_dex_01"]="bottle",
["itfo_potion_dex_02"]="bottle",
["itfo_potion_dex_03"]="bottle",
["itfo_potion_haste_01"]="bottle",
["itfo_potion_haste_02"]="bottle",
["itfo_potion_haste_03"]="bottle",
["itfo_potion_health_01"]="bottle",
["itfo_potion_health_02"]="bottle",
["itfo_potion_health_03"]="bottle",
["itfo_potion_health_perma_01"]="bottle",
["itfo_potion_health_perma_02"]="bottle",
["itfo_potion_health_perma_03"]="bottle",
["itfo_potion_health_quick"]="bottle",
["itfo_potion_mana_01"]="bottle",
["itfo_potion_mana_02"]="bottle",
["itfo_potion_mana_03"]="bottle",
["itfo_potion_mana_perma_01"]="bottle",
["itfo_potion_mana_perma_02"]="bottle",
["itfo_potion_mana_perma_03"]="bottle",
["itfo_potion_master_01"]="bottle",
["itfo_potion_master_02"]="bottle",
["itfo_potion_orcmedicine"]="bottle",
["itfo_potion_strength_01"]="bottle",
["itfo_potion_strength_02"]="bottle",
["itfo_potion_strength_03"]="bottle",
["itfo_potion_strongbeer"]="bottle",
["itfo_potion_water_01"]="bottle",
["itfo_potion_wine"]="bottle",
["itfo_rice"]="bowl",
["itfo_sausage"]="long_food",
["itfo_seaforestbrew"]="bottle",
["itfo_soup"]="bowl",
["itfo_syrarecipe"]="bowl",
["itfo_whitemeat"]="food",
["itfo_wineberrys_01"]="bottle",
["itig_worldsplitter"]="material",
["itke_abandonedgallery_01"]="small_pinch",
["itke_abandonedmine_01"]="small_pinch",
["itke_banditcell"]="small_pinch",
["itke_berg_01"]="small_pinch",
["itke_captainship"]="small_pinch",
["itke_cavalorn_01"]="small_pinch",
["itke_cellarcages_01"]="small_pinch",
["itke_dungeonkey"]="small_pinch",
["itke_firemagesroom"]="small_pinch",
["itke_fiskstorage"]="small_pinch",
["itke_focus_04"]="small_pinch",
["itke_focus_05"]="small_pinch",
["itke_freemine"]="small_pinch",
["itke_gomez_01"]="small_pinch",
["itke_gomezcastlemaster"]="small_pinch",
["itke_graveyardlever"]="small_pinch",
["itke_kalom_01"]="small_pinch",
["itke_leedoor"]="small_pinch",
["itke_lockpick"]="small_pinch",
["itke_lootcage_01"]="small_pinch",
["itke_merchantcellardoor"]="small_pinch",
["itke_om_02"]="small_pinch",
["itke_om_03"]="small_pinch",
["itke_orcgraveyard"]="small_pinch",
["itke_orcgraveyardpiece_01"]="small_pinch",
["itke_orcgraveyardpiece_02"]="small_pinch",
["itke_quentin_01"]="small_pinch",
["itke_raventower"]="small_pinch",
["itke_ricelord_01"]="small_pinch",
["itke_smith_01"]="small_pinch",
["itke_storage_01"]="small_pinch",
["itke_sunkentower"]="small_pinch",
["itke_taverndoor"]="small_pinch",
["itke_tower_01"]="small_pinch",
["itmi_alchemy_alcohol_01"]="material",
["itmi_alchemy_flask"]="bottle",
["itmi_alchemy_ink"]="unclassified",
["itmi_alchemy_moleratlubric_01"]="unclassified",
["itmi_alchemy_quicksilver_01"]="material",
["itmi_alchemy_salt_01"]="material",
["itmi_alchemy_sulphur_01"]="material",
["itmi_alchemy_syranoil_01"]="unclassified",
["itmi_candle_01"]="unclassified",
["itmi_coop"]="unclassified",
["itmi_hammer"]="tool",
["itmi_inscription_parchment"]="book_paper",
["itmi_joint_01"]="cigarette",
["itmi_joint_02"]="cigarette",
["itmi_joint_03"]="cigarette",
["itmi_judgehat"]="unclassified",
["itmi_lute"]="unclassified",
["itmi_oldcoin_01"]="small_pinch",
["itmi_orenugget"]="material",
["itmi_plants_swampherb_01"]="herb",
["itmi_smith_1h_axe_01"]="weapon_handle",
["itmi_smith_1h_axe_02"]="weapon_handle",
["itmi_smith_1h_axe_hatchet_01"]="weapon_handle",
["itmi_smith_1h_axe_old_01"]="weapon_handle",
["itmi_smith_1h_axe_sickle_01"]="weapon_handle",
["itmi_smith_1h_mace_01"]="weapon_handle",
["itmi_smith_1h_mace_02"]="weapon_handle",
["itmi_smith_1h_mace_03"]="weapon_handle",
["itmi_smith_1h_mace_04"]="weapon_handle",
["itmi_smith_1h_mace_light_01"]="weapon_handle",
["itmi_smith_1h_mace_sledgehammer_01"]="weapon_handle",
["itmi_smith_1h_mace_war_01"]="weapon_handle",
["itmi_smith_1h_mace_war_02"]="weapon_handle",
["itmi_smith_1h_mace_war_03"]="weapon_handle",
["itmi_smith_1h_mace_warhammer_02"]="weapon_handle",
["itmi_smith_1h_sword_01"]="weapon_handle",
["itmi_smith_1h_sword_02"]="weapon_handle",
["itmi_smith_1h_sword_03"]="weapon_handle",
["itmi_smith_1h_sword_04"]="weapon_handle",
["itmi_smith_1h_sword_05"]="weapon_handle",
["itmi_smith_1h_sword_bastard_02"]="weapon_handle",
["itmi_smith_1h_sword_broad_01"]="weapon_handle",
["itmi_smith_1h_sword_broad_02"]="weapon_handle",
["itmi_smith_1h_sword_long_01"]="weapon_handle",
["itmi_smith_1h_sword_scythe_01"]="weapon_handle",
["itmi_smith_1h_sword_short_01"]="weapon_handle",
["itmi_smith_1h_sword_short_02"]="weapon_handle",
["itmi_smith_1h_sword_short_03"]="weapon_handle",
["itmi_smith_1h_sword_short_04"]="weapon_handle",
["itmi_smith_1h_sword_short_05"]="weapon_handle",
["itmi_smith_2h_axe_heavy_02"]="weapon_handle",
["itmi_smith_2h_axe_light_01"]="weapon_handle",
["itmi_smith_2h_axe_light_02"]="weapon_handle",
["itmi_smith_2h_axe_old_02"]="weapon_handle",
["itmi_smith_2h_axe_pickaxe"]="weapon_handle",
["itmi_smith_2h_sword_01"]="weapon_handle",
["itmi_smith_2h_sword_heavy_01"]="weapon_handle",
["itmi_smith_2h_sword_light_01"]="weapon_handle",
["itmi_smith_2h_sword_light_02"]="weapon_handle",
["itmi_smith_2h_sword_light_03"]="weapon_handle",
["itmi_smith_blade_arming"]="weapon_handle",
["itmi_smith_blade_flamberge"]="weapon_handle",
["itmi_smith_blade_great"]="weapon_handle",
["itmi_smith_blade_long"]="weapon_handle",
["itmi_smith_blade_short"]="weapon_handle",
["itmi_smith_blade_sickle"]="weapon_handle",
["itmi_smith_blade_singleedge"]="weapon_handle",
["itmi_smith_gold"]="material",
["itmi_smith_head_battleaxe"]="weapon_handle",
["itmi_smith_head_broadaxe"]="weapon_handle",
["itmi_smith_head_club"]="weapon_handle",
["itmi_smith_head_fledged"]="weapon_handle",
["itmi_smith_head_greatbattleaxe"]="weapon_handle",
["itmi_smith_head_hammer"]="weapon_handle",
["itmi_smith_head_morningstar"]="weapon_handle",
["itmi_smith_head_pickaxe"]="weapon_handle",
["itmi_smith_head_poleaxe"]="weapon_handle",
["itmi_smith_head_scythe"]="weapon_handle",
["itmi_smith_head_warhammer"]="weapon_handle",
["itmi_smith_intermediate_blade_arming"]="weapon_handle",
["itmi_smith_intermediate_blade_flamberge"]="weapon_handle",
["itmi_smith_intermediate_blade_great"]="weapon_handle",
["itmi_smith_intermediate_blade_long"]="weapon_handle",
["itmi_smith_intermediate_blade_short"]="weapon_handle",
["itmi_smith_intermediate_blade_sickle"]="weapon_handle",
["itmi_smith_intermediate_blade_singleedge"]="weapon_handle",
["itmi_smith_intermediate_head_battleaxe"]="weapon_handle",
["itmi_smith_intermediate_head_broadaxe"]="weapon_handle",
["itmi_smith_intermediate_head_club"]="weapon_handle",
["itmi_smith_intermediate_head_fledged"]="weapon_handle",
["itmi_smith_intermediate_head_greatbattleaxe"]="weapon_handle",
["itmi_smith_intermediate_head_hammer"]="weapon_handle",
["itmi_smith_intermediate_head_morningstar"]="weapon_handle",
["itmi_smith_intermediate_head_pickaxe"]="weapon_handle",
["itmi_smith_intermediate_head_poleaxe"]="weapon_handle",
["itmi_smith_intermediate_head_scythe"]="weapon_handle",
["itmi_smith_intermediate_head_warhammer"]="weapon_handle",
["itmi_smith_iron"]="material",
["itmi_smith_ironwood"]="material",
["itmi_smith_leatherstraps"]="material",
["itmi_smith_oak"]="material",
["itmi_smith_obsidian"]="material",
["itmi_smith_petrifiedwood"]="material",
["itmi_smith_ruby"]="material",
["itmi_smith_steel"]="material",
["itmi_smith_swordblade"]="material",
["itmi_smith_swordbladehot"]="material",
["itmi_smith_swordraw"]="weapon_handle",
["itmi_smith_swordrawhot"]="material",
["itmi_smith_willow"]="material",
["itmi_specialjoint"]="cigarette",
["itmi_stomper"]="unclassified",
["itmi_stuff_alarmhorn"]="unclassified",
["itmi_stuff_amphore_01"]="material",
["itmi_stuff_barbknife_01"]="unclassified",
["itmi_stuff_brush"]="tool",
["itmi_stuff_candlestick_01"]="unclassified",
["itmi_stuff_cup_01"]="cup",
["itmi_stuff_cup_02"]="cup",
["itmi_stuff_gearwheel_01"]="unclassified",
["itmi_stuff_idologront_01"]="unclassified",
["itmi_stuff_idolsleeper_01"]="unclassified",
["itmi_stuff_mug_01"]="cup",
["itmi_stuff_pan_01"]="tool",
["itmi_stuff_pipe_01"]="unclassified",
["itmi_stuff_plate_01"]="bowl",
["itmi_stuff_silverware_01"]="unclassified",
["itmi_urizielgem_01"]="unclassified",
["itmi_urizielgem_02"]="unclassified",
["itmi_urizielgem_03"]="unclassified",
["itmi_urizielgem_04"]="unclassified",
["itmi_urizielgem_05"]="unclassified",
["itmi_wedel"]="unclassified",
["itms_ashes"]="unclassified",
["itms_axe_bran"]="unclassified",
["itms_book_innos"]="book_paper",
["itms_book_watermages"]="book_paper",
["itms_demonprank"]="unclassified",
["itms_draxhunterknife"]="unclassified",
["itms_explosionbarrel"]="unclassified",
["itms_explosionscroll"]="scroll",
["itms_fakediggerclothes"]="unclassified",
["itms_focus_01"]="unclassified",
["itms_focus_02"]="unclassified",
["itms_focus_03"]="unclassified",
["itms_focus_04"]="unclassified",
["itms_focus_05"]="unclassified",
["itms_glossary"]="unclassified",
["itms_lightbringer"]="small_pinch",
["itms_remedy"]="unclassified",
["itms_scavengerwhistle"]="unclassified",
["itms_scroll_abandonedguy"]="scroll",
["itms_scroll_inextremo"]="scroll",
["itms_scroll_loveinterest"]="scroll",
["itms_scroll_loveinterest_2"]="scroll",
["itms_scroll_lovestoryfogtower"]="scroll",
["itms_scroll_lovestorywomen"]="scroll",
["itms_scroll_oldrecipe"]="scroll",
["itms_scroll_painterscave"]="scroll",
["itms_scroll_serialkiller"]="scroll",
["itms_scroll_syrarecipe"]="scroll",
["itms_scroll_toymaker"]="scroll",
["itms_scroll_weapondesign"]="scroll",
["itms_scroll_womensrevenge"]="scroll",
["itms_spellblade"]="unclassified",
["itms_stonesketch"]="book_paper",
["itms_sunkentowerstone_01"]="unclassified",
["itms_sunkentowerstone_02"]="unclassified",
["itms_timeblade"]="unclassified",
["itms_toymaker_000"]="unclassified",
["itms_toymaker_001"]="unclassified",
["itms_toymaker_005"]="unclassified",
["itms_toymaker_007"]="unclassified",
["itms_toymaker_009"]="unclassified",
["itms_toymaker_013"]="unclassified",
["itms_uriziel"]="unclassified",
["itms_winch"]="unclassified",
["itms_worldsplitter"]="unclassified",
["itmw_1h_axe_01"]="weapon_handle",
["itmw_1h_axe_02"]="weapon_handle",
["itmw_1h_axe_03"]="weapon_handle",
["itmw_1h_axe_bran"]="weapon_handle",
["itmw_1h_axe_cord"]="weapon_handle",
["itmw_1h_axe_hatchet_01"]="weapon_handle",
["itmw_1h_axe_lares"]="weapon_handle",
["itmw_1h_axe_old_01"]="weapon_handle",
["itmw_1h_axe_sickle_01"]="weapon_handle",
["itmw_1h_axe_silas"]="weapon_handle",
["itmw_1h_mace_01"]="weapon_handle",
["itmw_1h_mace_02"]="weapon_handle",
["itmw_1h_mace_03"]="weapon_handle",
["itmw_1h_mace_04"]="weapon_handle",
["itmw_1h_mace_club_01"]="weapon_handle",
["itmw_1h_mace_fortuno"]="weapon_handle",
["itmw_1h_mace_lester"]="weapon_handle",
["itmw_1h_mace_light_01"]="weapon_handle",
["itmw_1h_mace_nailmace_01"]="weapon_handle",
["itmw_1h_mace_namib"]="weapon_handle",
["itmw_1h_mace_orun"]="weapon_handle",
["itmw_1h_mace_poker_01"]="weapon_handle",
["itmw_1h_mace_sledgehammer_01"]="weapon_handle",
["itmw_1h_mace_war_01"]="weapon_handle",
["itmw_1h_mace_war_02"]="weapon_handle",
["itmw_1h_mace_war_03"]="weapon_handle",
["itmw_1h_mace_warhammer_01"]="weapon_handle",
["itmw_1h_mace_warhammer_02"]="weapon_handle",
["itmw_1h_mace_warhammer_03"]="weapon_handle",
["itmw_1h_sword_01"]="weapon_handle",
["itmw_1h_sword_02"]="weapon_handle",
["itmw_1h_sword_03"]="weapon_handle",
["itmw_1h_sword_04"]="weapon_handle",
["itmw_1h_sword_05"]="weapon_handle",
["itmw_1h_sword_arto"]="weapon_handle",
["itmw_1h_sword_bastard_01"]="weapon_handle",
["itmw_1h_sword_bastard_02"]="weapon_handle",
["itmw_1h_sword_bastard_03"]="weapon_handle",
["itmw_1h_sword_bastard_04"]="weapon_handle",
["itmw_1h_sword_broad_01"]="weapon_handle",
["itmw_1h_sword_broad_02"]="weapon_handle",
["itmw_1h_sword_broad_03"]="weapon_handle",
["itmw_1h_sword_broad_04"]="weapon_handle",
["itmw_1h_sword_kalom"]="weapon_handle",
["itmw_1h_sword_lightguard_01"]="weapon_handle",
["itmw_1h_sword_long_01"]="weapon_handle",
["itmw_1h_sword_long_02"]="weapon_handle",
["itmw_1h_sword_long_03"]="weapon_handle",
["itmw_1h_sword_long_04"]="weapon_handle",
["itmw_1h_sword_long_05"]="weapon_handle",
["itmw_1h_sword_old_01"]="weapon_handle",
["itmw_1h_sword_old_01_playerplaytest"]="weapon_handle",
["itmw_1h_sword_old_02"]="weapon_handle",
["itmw_1h_sword_paw"]="weapon_handle",
["itmw_1h_sword_qa"]="weapon_handle",
["itmw_1h_sword_raven"]="weapon_handle",
["itmw_1h_sword_scar"]="weapon_handle",
["itmw_1h_sword_scythe_01"]="weapon_handle",
["itmw_1h_sword_short_01"]="weapon_handle",
["itmw_1h_sword_short_02"]="weapon_handle",
["itmw_1h_sword_short_03"]="weapon_handle",
["itmw_1h_sword_short_04"]="weapon_handle",
["itmw_1h_sword_short_05"]="weapon_handle",
["itmw_1h_sword_whistler"]="weapon_handle",
["itmw_1h_torch"]="torch",
["itmw_1h_torch_gob"]="torch",
["itmw_2h_axe_gorn"]="weapon_handle",
["itmw_2h_axe_heavy_01"]="weapon_handle",
["itmw_2h_axe_heavy_02"]="weapon_handle",
["itmw_2h_axe_heavy_03"]="weapon_handle",
["itmw_2h_axe_heavy_04"]="weapon_handle",
["itmw_2h_axe_lee"]="weapon_handle",
["itmw_2h_axe_light_01"]="weapon_handle",
["itmw_2h_axe_light_02"]="weapon_handle",
["itmw_2h_axe_light_03"]="weapon_handle",
["itmw_2h_axe_old_01"]="weapon_handle",
["itmw_2h_axe_old_02"]="weapon_handle",
["itmw_2h_axe_old_03"]="weapon_handle",
["itmw_2h_axe_orc_01"]="weapon_handle",
["itmw_2h_axe_orc_01_vorc"]="weapon_handle",
["itmw_2h_axe_orc_02"]="weapon_handle",
["itmw_2h_axe_orc_02_vorc"]="weapon_handle",
["itmw_2h_axe_orc_03"]="weapon_handle",
["itmw_2h_axe_orc_03_vorc"]="weapon_handle",
["itmw_2h_axe_orc_04"]="weapon_handle",
["itmw_2h_axe_orc_04_vorc"]="weapon_handle",
["itmw_2h_axe_orik"]="weapon_handle",
["itmw_2h_axe_pickaxe"]="weapon_handle",
["itmw_2h_axe_torlof"]="weapon_handle",
["itmw_2h_mace_orc_01"]="weapon_handle",
["itmw_2h_mace_orc_01_vorc"]="weapon_handle",
["itmw_2h_scepter_skeletonmage"]="weapon_handle",
["itmw_2h_staff_02"]="weapon_handle",
["itmw_2h_staff_orc"]="weapon_handle",
["itmw_2h_staff_orc_vorc"]="weapon_handle",
["itmw_2h_staff_scepter"]="weapon_handle",
["itmw_2h_staff_ulumulu"]="weapon_handle",
["itmw_2h_staff_unorc"]="weapon_handle",
["itmw_2h_staff_unorc_gvarushat_vorc"]="weapon_handle",
["itmw_2h_staff_unorc_vhashor_vorc"]="weapon_handle",
["itmw_2h_staff_unorc_vkasorg_vorc"]="weapon_handle",
["itmw_2h_staff_unorc_vorc"]="weapon_handle",
["itmw_2h_staff_unorc_vruuushk_vorc"]="weapon_handle",
["itmw_2h_staff_unorc_vunhilqt_vorc"]="weapon_handle",
["itmw_2h_sword_01"]="weapon_handle",
["itmw_2h_sword_02"]="weapon_handle",
["itmw_2h_sword_03"]="weapon_handle",
["itmw_2h_sword_beliar"]="weapon_handle",
["itmw_2h_sword_heavy_01"]="weapon_handle",
["itmw_2h_sword_heavy_02"]="weapon_handle",
["itmw_2h_sword_heavy_03"]="weapon_handle",
["itmw_2h_sword_heavy_04"]="weapon_handle",
["itmw_2h_sword_innos"]="weapon_handle",
["itmw_2h_sword_light_01"]="weapon_handle",
["itmw_2h_sword_light_02"]="weapon_handle",
["itmw_2h_sword_light_03"]="weapon_handle",
["itmw_2h_sword_light_04"]="weapon_handle",
["itmw_2h_sword_light_05"]="weapon_handle",
["itmw_2h_sword_old_01"]="weapon_handle",
["itmw_2h_sword_orc_01"]="weapon_handle",
["itmw_2h_sword_orc_01_vorc"]="weapon_handle",
["itmw_2h_sword_thorus"]="weapon_handle",
["itmw_2h_sword_uriziel_01"]="weapon_handle",
["itmw_2h_sword_uriziel_02"]="weapon_handle",
["itmw_2h_sword_uriziel_03"]="weapon_handle",
["itmw_2h_sword_wind"]="weapon_handle",
["itrw_bow_diego"]="bow",
["itrw_bow_long_01"]="bow",
["itrw_bow_long_02"]="bow",
["itrw_bow_long_03"]="bow",
["itrw_bow_long_04"]="bow",
["itrw_bow_long_05"]="bow",
["itrw_bow_long_06"]="bow",
["itrw_bow_long_07"]="bow",
["itrw_bow_long_08"]="bow",
["itrw_bow_long_09"]="bow",
["itrw_bow_long_10"]="bow",
["itrw_bow_long_11"]="bow",
["itrw_bow_long_12"]="bow",
["itrw_bow_qa"]="bow",
["itrw_bow_small_01"]="bow",
["itrw_bow_small_02"]="bow",
["itrw_bow_small_03"]="bow",
["itrw_bow_small_04"]="bow",
["itrw_bow_small_05"]="bow",
["itrw_bow_war_01"]="bow",
["itrw_bow_war_02"]="bow",
["itrw_bow_war_03"]="bow",
["itrw_bow_war_04"]="bow",
["itrw_bow_war_05"]="bow",
["itrw_bow_wolf"]="bow",
["itrw_crossbow_01"]="crossbow",
["itrw_crossbow_02"]="crossbow",
["itrw_crossbow_03"]="crossbow",
["itrw_crossbow_04"]="crossbow",
["itwr_book_arcanum"]="book_paper",
["itwr_book_artfighting"]="book_paper",
["itwr_book_astronomy"]="book_paper",
["itwr_book_battle_varant_01"]="book_paper",
["itwr_book_battle_varant_02"]="book_paper",
["itwr_book_bestiary_01"]="book_paper",
["itwr_book_bestiary_02"]="book_paper",
["itwr_book_bestiary_03"]="book_paper",
["itwr_book_bestiary_04"]="book_paper",
["itwr_book_bestiary_05"]="book_paper",
["itwr_book_bloodfly_01"]="book_paper",
["itwr_book_chromanin_01"]="book_paper",
["itwr_book_chromanin_02"]="book_paper",
["itwr_book_chromanin_03"]="book_paper",
["itwr_book_chromanin_04"]="book_paper",
["itwr_book_chromanin_05"]="book_paper",
["itwr_book_chromanin_06"]="book_paper",
["itwr_book_circle_00"]="book_paper",
["itwr_book_circle_01"]="book_paper",
["itwr_book_circle_02"]="book_paper",
["itwr_book_circle_03"]="book_paper",
["itwr_book_circle_04"]="book_paper",
["itwr_book_circle_05"]="book_paper",
["itwr_book_circle_06"]="book_paper",
["itwr_book_demon"]="book_paper",
["itwr_book_firelizards"]="book_paper",
["itwr_book_firemages"]="book_paper",
["itwr_book_focus"]="book_paper",
["itwr_book_gods_01"]="book_paper",
["itwr_book_gods_02"]="book_paper",
["itwr_book_gods_03"]="book_paper",
["itwr_book_godsgift"]="book_paper",
["itwr_book_golem_01"]="book_paper",
["itwr_book_golem_02"]="book_paper",
["itwr_book_hunt"]="book_paper",
["itwr_book_lyric"]="book_paper",
["itwr_book_magicore"]="book_paper",
["itwr_book_powerfulart"]="book_paper",
["itwr_book_recipes_01"]="book_paper",
["itwr_book_recipes_02"]="book_paper",
["itwr_book_secrets"]="book_paper",
["itwr_book_slave"]="book_paper",
["itwr_book_troll"]="book_paper",
["itwr_book_true_power"]="book_paper",
["itwr_book_zombie"]="book_paper",
["itwr_map_cliff"]="book_paper",
["itwr_map_focus"]="book_paper",
["itwr_map_lighthouse"]="book_paper",
["itwr_map_newcamp"]="book_paper",
["itwr_map_oldcamp"]="book_paper",
["itwr_map_oldmine"]="book_paper",
["itwr_map_oldminesc"]="book_paper",
["itwr_map_orc"]="book_paper",
["itwr_map_swampcamp"]="book_paper",
["itwr_map_temple"]="book_paper",
["itwr_map_world"]="book_paper",
["itwr_map_worldcomplete"]="book_paper",
["itwr_scroll_1h_axe_01"]="scroll",
["itwr_scroll_1h_axe_02"]="scroll",
["itwr_scroll_1h_mace_02"]="scroll",
["itwr_scroll_1h_mace_03"]="scroll",
["itwr_scroll_1h_mace_04"]="scroll",
["itwr_scroll_1h_mace_light_01"]="scroll",
["itwr_scroll_1h_mace_war_01"]="scroll",
["itwr_scroll_1h_mace_war_02"]="scroll",
["itwr_scroll_1h_mace_war_03"]="scroll",
["itwr_scroll_1h_sword_02"]="scroll",
["itwr_scroll_1h_sword_bastard_02"]="scroll",
["itwr_scroll_1h_sword_broad_01"]="scroll",
["itwr_scroll_1h_sword_broad_02"]="scroll",
["itwr_scroll_1h_sword_long_01"]="scroll",
["itwr_scroll_1h_sword_short_02"]="scroll",
["itwr_scroll_1h_sword_short_04"]="scroll",
["itwr_scroll_1h_sword_short_05"]="scroll",
["itwr_scroll_2h_axe_heavy_02"]="scroll",
["itwr_scroll_2h_axe_light_02"]="scroll",
["itwr_scroll_2h_axe_old_02"]="scroll",
["itwr_scroll_2h_sword_01"]="scroll",
["itwr_scroll_2h_sword_heavy_01"]="scroll",
["itwr_scroll_2h_sword_light_01"]="scroll",
["itwr_scroll_2h_sword_light_02"]="scroll",
["itwr_scroll_2h_sword_light_03"]="scroll",
["itwr_scroll_abandonminesketch"]="scroll",
["itwr_scroll_balllightning"]="scroll",
["itwr_scroll_bran_01"]="scroll",
["itwr_scroll_certificate"]="scroll",
["itwr_scroll_crawlersoup"]="bowl",
["itwr_scroll_cronos"]="scroll",
["itwr_scroll_dragonsbreathstew"]="bowl",
["itwr_scroll_dreamuniverse"]="scroll",
["itwr_scroll_dreamworld"]="scroll",
["itwr_scroll_firebolt"]="scroll",
["itwr_scroll_firerain"]="scroll",
["itwr_scroll_fistofwind"]="scroll",
["itwr_scroll_heal"]="scroll",
["itwr_scroll_icebolt"]="scroll",
["itwr_scroll_icewave"]="scroll",
["itwr_scroll_ink"]="scroll",
["itwr_scroll_jacko_01"]="scroll",
["itwr_scroll_kalom"]="scroll",
["itwr_scroll_letter_01"]="scroll",
["itwr_scroll_letter_02"]="scroll",
["itwr_scroll_list"]="scroll",
["itwr_scroll_listnc"]="scroll",
["itwr_scroll_meatbugsauteed"]="bowl",
["itwr_scroll_milten"]="scroll",
["itwr_scroll_mushroomstew"]="bowl",
["itwr_scroll_mysteriousnote"]="scroll",
["itwr_scroll_orkparcment_01"]="scroll",
["itwr_scroll_orkparcment_02"]="scroll",
["itwr_scroll_potion_health_02"]="bottle",
["itwr_scroll_potion_health_03"]="bottle",
["itwr_scroll_potion_health_perma_03"]="bottle",
["itwr_scroll_potion_mana_02"]="bottle",
["itwr_scroll_potion_mana_03"]="bottle",
["itwr_scroll_potion_mana_perma_03"]="bottle",
["itwr_scroll_potion_master_01"]="bottle",
["itwr_scroll_potion_master_02"]="bottle",
["itwr_scroll_pyrokinesis"]="scroll",
["itwr_scroll_rankwatermages"]="scroll",
["itwr_scroll_seaforestbrew"]="scroll",
["itwr_scroll_sketch"]="scroll",
["itwr_scroll_soup"]="bowl",
["itwr_scroll_stormfist"]="scroll",
["itwr_scroll_stormoffire"]="scroll",
["itwr_scroll_syranote"]="scroll",
["itwr_scroll_telekinesis"]="scroll",
["itwr_scroll_transformbiter"]="scroll",
["itwr_scroll_transformbloodfly"]="scroll",
["itwr_scroll_transformbloodhound"]="scroll",
["itwr_scroll_transformharpy"]="scroll",
["itwr_scroll_transformlizard"]="scroll",
["itwr_scroll_transformlurker"]="scroll",
["itwr_scroll_transformminecrawler"]="scroll",
["itwr_scroll_transformorcdog"]="scroll",
["itwr_scroll_transformrazor"]="scroll",
["itwr_scroll_transformshadowbeast"]="scroll",
["itwr_scroll_transformsnapper"]="scroll",
["itwr_scroll_transformswampshark"]="scroll",
["kdf_armor_h"]="armor",
["kdf_armor_l"]="armor",
["kdw_armor_h"]="armor",
["kdw_armor_l"]="armor",
["law_armor"]="armor",
["mace1h_testweapon_long"]="weapon_handle",
["mace1h_testweapon_short"]="weapon_handle",
["mace2h_testweapon_long"]="weapon_handle",
["mace2h_testweapon_short"]="weapon_handle",
["mace2h_testweapon_short_mace"]="weapon_handle",
["matore"]="material",
["nh_armor"]="armor",
["nightshadow_01_empty"]="food",
["nightshadow_02_empty"]="food",
["nov_armor"]="armor",
["orcherb_01_empty"]="food",
["orcherb_02_empty"]="food",
["ore_armor_h"]="armor",
["ore_armor_m"]="armor",
["org_armor"]="armor",
["ravenherb_01_empty"]="food",
["ravenherb_02_empty"]="food",
["ryl_armor"]="armor",
["seraphis_01_empty"]="food",
["sfb_armor_l"]="armor",
["sld_armor"]="armor",
["staff2h_testweapon_long_ulumulu"]="weapon_handle",
["staff2h_testweapon_short"]="weapon_handle",
["stoneroot_01_empty"]="food",
["stoneroot_02_empty"]="food",
["stt_armor"]="armor",
["swampherb_01_empty"]="food",
["sword1h_knockbacktest_weapon"]="weapon_handle",
["sword1h_s1h_ripostetest_weapon"]="weapon_handle",
["sword1h_testweapon_layerhits"]="weapon_handle",
["sword1h_testweapon_long"]="weapon_handle",
["sword1h_testweapon_long_back"]="weapon_handle",
["sword1h_testweapon_short"]="weapon_handle",
["sword2h_testweapon_long"]="weapon_handle",
["sword2h_testweapon_longest_uriziel"]="weapon_handle",
["sword2h_testweapon_short"]="weapon_handle",
["swordblade"]="material",
["swordbladehot"]="material",
["tpl_armor"]="armor",
["velayis_01_empty"]="food",
["vlk_armor_l"]="armor",
["vlk_armor_m"]="armor",
["weakfishingrod"]="weapon_handle",
}
function Core.grip_family(name)
    name=name:lower()
    local id=name:match('bp_(it[%w_]+)') or name:match('default__(it[%w_]+)')
    if id then
        id=id:gsub('_c$','')
        if id:sub(-7)=='_visual' then id=id:sub(1,-8)
        elseif id:sub(-6)=='_world' then id=id:sub(1,-7) end
        if Core.grip_items[id] then return Core.grip_items[id] end
    end
    if name:find('joint',1,true) then return 'cigarette' end
    if name:find('torch',1,true) then return 'torch' end
    return 'unclassified'
end


-- A steep push stops; shallow motion retains its tangential component.
function Core.weapon_glide(delta,normal)
    local length=math.sqrt(delta.x^2+delta.y^2+delta.z^2)
    local nl=math.sqrt(normal.x^2+normal.y^2+normal.z^2)
    if length<.001 or nl<.001 then return 1 end
    local incidence=-(delta.x*normal.x+delta.y*normal.y+delta.z*normal.z)/(length*nl)
    local t=math.max(0,math.min(1,(incidence-.7071)/(.9397-.7071)))
    return 1-t*t*(3-2*t)
end
-- First entering root of aa*t^2 + 2*bb*t + cc. Use the conjugate
-- to avoid subtracting near-equal values on a grazing or near-start hit.
local function entering_root(aa,bb,cc)
    if aa<=0 or bb>=0 or cc<0 then return nil end
    local disc=bb*bb-aa*cc
    if disc < -1e-12*bb*bb then return nil end
    return cc/(-bb+math.sqrt(math.max(0,disc)))
end
function Core.capsule_sweep(a,b,c,d,r,limit)
    local vx,vy,vz=b.x-a.x,b.y-a.y,b.z-a.z
    local ex,ey,ez=a.x+limit*vx,a.y+limit*vy,a.z+limit*vz
    if math.max(a.x,ex)<math.min(c.x,d.x)-r or math.min(a.x,ex)>math.max(c.x,d.x)+r
        or math.max(a.y,ey)<math.min(c.y,d.y)-r or math.min(a.y,ey)>math.max(c.y,d.y)+r
        or math.max(a.z,ez)<math.min(c.z,d.z)-r or math.min(a.z,ez)>math.max(c.z,d.z)+r then return end

    local x,y,z=a.x-c.x,a.y-c.y,a.z-c.z
    local sx,sy,sz=d.x-c.x,d.y-c.y,d.z-c.z
    local length2=sx*sx+sy*sy+sz*sz
    local origin_u=length2>0 and (x*sx+y*sy+z*sz)/length2 or 0
    local u=math.max(0,math.min(1,origin_u))
    local nx,ny,nz=x-u*sx,y-u*sy,z-u*sz
    local rr=r*r
    local best=0
    if nx*nx+ny*ny+nz*nz>rr then
        local vv=vx*vx+vy*vy+vz*vz
        if limit<=0 or vv==0 then return end
        best=entering_root(vv,vx*x+vy*y+vz*z,x*x+y*y+z*z-rr)
        if length2>0 then
            local dx,dy,dz=x-sx,y-sy,z-sz
            local cap=entering_root(vv,vx*dx+vy*dy+vz*dz,dx*dx+dy*dy+dz*dz-rr)
            if cap and (not best or cap<best) then best=cap end
            -- Intersect the infinite side, then require the root between its caps.
            local travel_u=(vx*sx+vy*sy+vz*sz)/length2
            local px,py,pz=x-sx*origin_u,y-sy*origin_u,z-sz*origin_u
            local tx,ty,tz=vx-sx*travel_u,vy-sy*travel_u,vz-sz*travel_u
            local side=entering_root(tx*tx+ty*ty+tz*tz,tx*px+ty*py+tz*pz,px*px+py*py+pz*pz-rr)
            if side and (not best or side<best) then
                local at=origin_u+travel_u*side
                if at>=0 and at<=1 then best=side end
            end
            if best then u=math.max(0,math.min(1,origin_u+travel_u*best)) end
        end
        if not best or best>limit then return end
        nx,ny,nz=x+vx*best-u*sx,y+vy*best-u*sy,z+vz*best-u*sz
    end
    local length=math.max(.001,math.sqrt(nx*nx+ny*ny+nz*nz))
    return best,{x=nx/length,y=ny/length,z=nz/length},u
end
-- Fit the guard to the held model, including short blades and long hafts.
-- Positive local Z is the authored grip-to-tip direction on the Gothic swords.
function Core.weapon_axis(origin,extent)
    local axis='z'
    if extent.x>extent.z and extent.x>=extent.y then axis='x'
    elseif extent.y>extent.z then axis='y' end
    local half=extent[axis]
    if half<6 or half>150 then return end
    local a={x=origin.x,y=origin.y,z=origin.z}
    local b={x=origin.x,y=origin.y,z=origin.z}
    a[axis],b[axis]=origin[axis]-half,origin[axis]+half
    -- Some models face the other way. The grip is at the local origin.
    if math.abs(b[axis])<math.abs(a[axis]) then a,b=b,a end
    local narrow=math.min(extent.x,extent.y,extent.z)
    return a,b,math.max(.8,math.min(3.8,narrow+.5))
end

do
    local function blend(a,b,t)
        return {x=a.x+(b.x-a.x)*t,y=a.y+(b.y-a.y)*t,z=a.z+(b.z-a.z)*t}
    end
    local function dot(a,b) return a.x*b.x+a.y*b.y+a.z*b.z end
    local function clamp(t) return math.max(0,math.min(1,t)) end
    -- Closest pair on two finite line segments (both ordering and end caps matter).
    local function pair(a,b,c,d)
        local u,v,w=Core.relative(b,a),Core.relative(d,c),Core.relative(a,c)
        local aa,bb,cc=dot(u,u),dot(u,v),dot(v,v)
        local dd,ee=dot(u,w),dot(v,w)
        local det=aa*cc-bb*bb
        local s=det>1e-8 and clamp((bb*ee-cc*dd)/det) or 0
        local t=cc>1e-8 and clamp((bb*s+ee)/cc) or 0
        s=aa>1e-8 and clamp((bb*t-dd)/aa) or 0
        return blend(a,b,s),blend(c,d,t),s,t
    end
    function Core.blade_crossing(a0,b0,a1,b1,c0,d0,c1,d1,radius)
        for _,k in ipairs({'x','y','z'}) do
            if math.max(a0[k],b0[k],a1[k],b1[k])+radius<math.min(c0[k],d0[k],c1[k],d1[k]) or
                math.max(c0[k],d0[k],c1[k],d1[k])+radius<math.min(a0[k],b0[k],a1[k],b1[k]) then return end
        end
        local da,db=Core.relative(a1,a0),Core.relative(b1,b0)
        local dc,dd=Core.relative(c1,c0),Core.relative(d1,d0)
        -- Maximum relative endpoint displacement bounds how far two segments
        -- can approach during a fraction of this particular game frame.
        local speed=math.max(Core.distance(da,dc),Core.distance(da,dd),Core.distance(db,dc),Core.distance(db,dd))
        local t=0
        for i=1,24 do
            local p,q,s,u=pair(blend(a0,a1,t),blend(b0,b1,t),blend(c0,c1,t),blend(d0,d1,t))
            local gap=Core.distance(p,q)-radius
            if gap<.035 then
                local relative=Core.relative(blend(da,db,s),blend(dc,dd,u))
                local n=Core.surface_normal(Core.relative(p,q),{x=-relative.x,y=-relative.y,z=-relative.z})
                if n and (t>.00001 or dot(relative,n)<=.01) then return t,n,p,s end
                return
            end
            if speed<.001 then return end
            t=t+gap/speed
            if t>1 then return end
        end
    end
end
-- Palm collision in the displayed mesh's local centimetres. These rounded
-- sections follow the solid stock and each curved limb of the four LOD0s.
-- The gap between limb and string stays open for the loading gesture.
do
    local sections={}
    for model,dims in ipairs({{-16,63,32,57},{-16,69,37,62},{-16,64,30,57},{-11,65,36,60}}) do
        local function point(x,y,z) return {x=x,y=y,z=z} end
        local root=point(1,0,dims[2]-2)
        local row={{point(.2,0,dims[1]+2),root,2.6}}
        if model==3 then row[#row+1]={root,point(.4,0,67),2} end
        if model==4 then row[#row+1]={root,point(5.2,0,75),2.3} end
        for _,sign in ipairs({-1,1}) do
            local mid=point(1,sign*dims[3]*.60,dims[4])
            local tip=point(1.2,sign*(dims[3]-1),46.5)
            row[#row+1]={root,mid,2}
            row[#row+1]={mid,tip,1.5}
        end
        sections[model]=row
    end
    function Core.crossbow_surface(model,a,b,pad,limit)
        local best,point,normal
        for _,part in ipairs(sections[model] or {}) do
            local c,d,r=part[1],part[2],part[3]
            local t,n,u=Core.capsule_sweep(a,b,c,d,r+pad,best or limit)
            if t then
                local x,y,z=c.x+(d.x-c.x)*u,c.y+(d.y-c.y)*u,c.z+(d.z-c.z)*u
                if n.x==0 and n.y==0 and n.z==0 then n={x=1,y=0,z=0} end
                local end_gap=(b.x-x)*n.x+(b.y-y)*n.y+(b.z-z)*n.z
                if t>0 or end_gap<=r+pad+.01 then
                    best,normal=t,n
                    point={x=x+n.x*r,y=y+n.y*r,z=z+n.z*r}
                end
            end
        end
        return point,normal,best
    end
end
function Core.blade_clearance(points,plane,normal,radius)
    local shift=0
    for _,p in pairs(points) do
        local gap=(p.x-plane.x)*normal.x+(p.y-plane.y)*normal.y+(p.z-plane.z)*normal.z
        shift=math.max(shift,radius-gap)
    end
    return shift
end
function Core.weapon_slide(delta,normal)
    local n2=normal.x^2+normal.y^2+normal.z^2
    if n2<.0001 then return {x=0,y=0,z=0} end
    local inward=math.min(0,(delta.x*normal.x+delta.y*normal.y+delta.z*normal.z)/n2)
    return {x=delta.x-inward*normal.x,y=delta.y-inward*normal.y,z=delta.z-inward*normal.z}
end

-- A sweep can begin within the blade's skin. Reject departing and grazing
-- contacts, but measure a shallow approach against the surface, not against
-- a fixed travel-per-frame threshold (which lets slow pressure sink in).
function Core.blade_leaves_surface(start,goal,point,normal,radius)
    local dx,dy,dz=goal.x-start.x,goal.y-start.y,goal.z-start.z
    local inward=-(dx*normal.x+dy*normal.y+dz*normal.z)
    if inward<=0 then return true end
    if inward*inward>(dx*dx+dy*dy+dz*dz)*.0009 then return false end
    local gap=(goal.x-point.x)*normal.x+(goal.y-point.y)*normal.y+(goal.z-point.z)*normal.z
    return gap>=radius-.06
end

-- The first plane has already clipped the inward motion. At a second
-- surface keep motion along that face, or along their common edge if needed.
function Core.weapon_edge_slide(remaining,first,second)
    local slide=Core.weapon_slide(remaining,second)
    if slide.x*first.x+slide.y*first.y+slide.z*first.z>=0 then return slide end
    local x=first.y*second.z-first.z*second.y
    local y=first.z*second.x-first.x*second.z
    local z=first.x*second.y-first.y*second.x
    local length2=x*x+y*y+z*z
    if length2<1e-14 then return Core.weapon_slide(slide,first) end
    local along=(remaining.x*x+remaining.y*y+remaining.z*z)/length2
    return {x=x*along,y=y*along,z=z*along}
end

-- UEVR enforces the reflected struct type. HitResult's six vector fields
-- include FVector_NetQuantize and FVector_NetQuantizeNormal.
function Core.fill_body_hit(hit,body,time,from,to)
    local function write(field,v)
        local typed=hit[field]
        typed.X=v.X or v.x;typed.Y=v.Y or v.y;typed.Z=v.Z or v.z
        hit[field]=typed
    end
    write('Location',body.point);write('ImpactPoint',body.point)
    write('Normal',body.normal);write('ImpactNormal',body.normal)
    write('TraceStart',from);write('TraceEnd',to)
    hit.Time=time;hit.bBlockingHit=true
end

function Core.surface_normal(normal,fallback)
    for _,n in ipairs({normal or {},fallback or {}}) do
        local x,y,z=n.x or 0,n.y or 0,n.z or 0
        local length=math.sqrt(x*x+y*y+z*z)
        if length==length and length>.001 and length<1e8 then return {x=x/length,y=y/length,z=z/length} end
    end
end
function Core.hand_strike(grip,velocity,normal,points)
    if not velocity or not normal then return false end
    local speed=math.sqrt(velocity.x^2+velocity.y^2+velocity.z^2)
    local approach=-(velocity.x*normal.x+velocity.y*normal.y+velocity.z*normal.z)
    if not (speed<=1200 and approach>=(grip and 180 or 300)) then return false end
    if grip then return 'fist' end
    if approach<.7*speed or not points then return false end
    local u=Core.relative(points[2],points[1])
    local v=Core.relative(points[3],points[1])
    local palm=Core.surface_normal({x=u.y*v.z-u.z*v.y,y=u.z*v.x-u.x*v.z,z=u.x*v.y-u.y*v.x})
    if palm and math.abs(palm.x*normal.x+palm.y*normal.y+palm.z*normal.z)>=.5 then return 'slap' end
    return false
end

-- A sweep can keep a hand on one collision patch throughout a whole stroke.
function Core.hand_strike_rearmed(contact,actor,motion,normal)
    if contact.stroke_actor~=actor then
        contact.stroke_gap=0;contact.stroke_ready=false;contact.stroke_actor=actor
    elseif motion and normal and not contact.stroke_ready then
        local step=motion.x*normal.x+motion.y*normal.y+motion.z*normal.z
        contact.stroke_gap=math.max(0,(contact.stroke_gap or 0)+step)
        if contact.stroke_gap>=5 then contact.stroke_ready=true end
    end
    return contact.stroke_ready==true
end
-- The wrist and two proximal knuckles form a mirrored dorsal normal.
-- A free hand pushes with its palmar side moving into the contacted surface.
function Core.open_palm_push(side,points,velocity,normal,curls,trigger)
    if not points or not velocity or not normal then return false end
    if trigger and trigger>.25 then return false end
    if curls and curls.level~='unknown' then
        local index=curls.index or 1
        if side=='r' and curls.level=='estimated' and curls.index then
            index=Core.controller_index(curls,trigger)
        end
        if index>.4 or (curls.middle or 1)>.4 or (curls.ring or 1)>.4 or (curls.pinky or 1)>.4 then return false end
    elseif trigger==nil then return false end
    local speed=math.sqrt(velocity.x^2+velocity.y^2+velocity.z^2)
    if speed>1200 then return false end
    local u=Core.relative(points[2],points[1])
    local v=Core.relative(points[3],points[1])
    local dorsal=Core.surface_normal({x=u.y*v.z-u.z*v.y,y=u.z*v.x-u.x*v.z,z=u.x*v.y-u.y*v.x})
    if not dorsal then return false end
    return (side=='r' and 1 or -1)*(dorsal.x*normal.x+dorsal.y*normal.y+dorsal.z*normal.z)>=.5
end
function Core.palm_clearance(goal,points,normal)
    local clearance=2.2
    for _,p in ipairs(points) do
        clearance=math.max(clearance,2.2+(goal.x-p.x)*normal.x+(goal.y-p.y)*normal.y+(goal.z-p.z)*normal.z)
    end
    return math.min(12,clearance)
end
-- Sweep the leading wrist/knuckle from its last solved position. A rotating hand
-- can cross a surface even when its centre stands still. Reuse the three sockets
-- sampled for the hand shape; no additional bone lookups are needed.
function Core.leading_palm_site(last,goal,points,old_goal,old_points,skip)
    if not old_points or not old_goal then return end
    local dx,dy,dz=goal.x-last.x,goal.y-last.y,goal.z-last.z
    local distance=math.sqrt(dx*dx+dy*dy+dz*dz)
    local best,score,start=nil,0,nil
    local rotating=false
    for i,p in ipairs(points) do
        local old=old_points[i]
        local x,y,z=p.x-goal.x,p.y-goal.y,p.z-goal.z
        local ox,oy,oz=old.x-old_goal.x,old.y-old_goal.y,old.z-old_goal.z
        local rotation=math.sqrt((x-ox)^2+(y-oy)^2+(z-oz)^2)
        if rotation>.04 and rotation>distance*.5 then rotating=true end
        local lead=distance>.01 and (x*dx+y*dy+z*dz)/distance or 0
        local weight=lead+rotation
        if i~=skip and weight>score and (lead>.6 or rotation>.04) and distance+rotation>.02 then
            best,score,start=i,weight,{x=last.x+ox,y=last.y+oy,z=last.z+oz}
        end
    end
    return start,points[best],best,rotating
end

-- UE can report the sphere centre as ImpactPoint when a query starts inside
-- geometry. In that case recover the surface from its minimum separation.
function Core.palm_hit_plane(hit,radius)
    local p,n=hit.ImpactPoint,hit.Normal
    local fallback=hit.ImpactNormal
    local normal=Core.surface_normal(n and {x=n.X,y=n.Y,z=n.Z},fallback and {x=fallback.X,y=fallback.Y,z=fallback.Z})
    if not normal or not p then return end
    local point={x=p.X,y=p.Y,z=p.Z}
    if hit.bStartPenetrating then
        local location=hit.Location
        local depth=hit.PenetrationDepth
        if location and depth and depth>0 and depth<65 and
            math.abs(location.X-p.X)+math.abs(location.Y-p.Y)+math.abs(location.Z-p.Z)<.01 then
            point={x=p.X+(depth-radius)*normal.x,y=p.Y+(depth-radius)*normal.y,z=p.Z+(depth-radius)*normal.z}
        end
    end
    return point,normal
end
function Core.palm_pressure_goal(goal,normal,clearance)
    return {x=goal.x-normal.x*clearance,y=goal.y-normal.y*clearance,z=goal.z-normal.z*clearance}
end
function Core.npc_clearance(goal,points,normal)
    -- Clothing sits outside the skeletal collision bodies. Keep the world-wall
    -- calibration unchanged; the character-only margin is 1.2 cm.
    return Core.palm_clearance(goal,points,normal)+1.2
end
function Core.retain_body_surface(goal,point,normal,clearance)
    local d=Core.relative(goal,point)
    local gap=d.x*normal.x+d.y*normal.y+d.z*normal.z
    local lateral=math.sqrt(math.max(0,d.x*d.x+d.y*d.y+d.z*d.z-gap*gap))
    -- A bounded local patch can bridge a missed sweep, never become an infinite wall.
    return gap<clearance+1.2 and gap> -35 and lateral<8
end

-- Power phase: draw the hand towards the chest. Recovery away from it adds no thrust.
-- Positions are centimetres relative to the head in world axes; locomotion cancels out.
function Core.swim_stroke(memory,point,dt,active,grip,normal,forward,side)
    local zero={x=0,y=0,z=0}
    memory.forward_work=0
    if grip or not active or not point or dt<=0 or dt>.1 then
        memory.push_distance=nil;memory.push_window=0;memory.pull_distance=0;memory.pull_peak=nil;memory.water_axis=nil
        memory.last=nil;memory.drive=nil;memory.stroke_mode=nil;memory.forward_return=nil;memory.rest=0;memory.force=zero;return zero
    end
    local old=memory.last;memory.last=point
    if not old or Core.distance(old,point)>35 then memory.drive=nil;memory.stroke_mode=nil;memory.push_distance=nil;memory.push_window=0;memory.pull_distance=0;memory.pull_peak=nil;memory.water_axis=nil;memory.forward_return=nil;memory.rest=0;memory.force=zero;return zero end
    local d=Core.relative(point,old)
    local length=Core.distance(old,point)
    local speed=length/dt
    local face=normal and math.abs(d.x*normal.x+d.y*normal.y+d.z*normal.z)/math.max(.001,length) or 1
    memory.rest=speed<11 and ((memory.rest or 0)+dt) or 0
    if memory.rest>.45 then memory.drive=nil;memory.stroke_mode=nil;memory.water_axis=nil;memory.forward_return=nil end
    -- A curved recovery can start behind the chest and turn away from the
    -- previous stroke axis. Never let it pick a new drive axis on that arc.
    local vertical=side and normal and length>0 and math.abs(d.z)>.55*length
    local palm_z=vertical and normal.z*(side=='l' and 1 or -1) or 0
    local palm_drive=vertical and palm_z*(d.z/length)>.18
    local forward_travel=forward and d.x*forward.x+d.y*forward.y or 0
    local side_travel=forward and d.y*forward.x-d.x*forward.y or 0
    -- During continuous forward swimming the return hand often travels
    -- broadside. Remember the working direction through that whole reach.
    -- Either rest one hand or push forward with both palms to change mode.
    local axis_sign=side=='l' and 1 or -1
    local face_forward=forward and normal and (normal.x*forward.x+normal.y*forward.y)*axis_sign or 0
    -- Pair the onsets of two outward pushes. They may start from any
    -- reach, and the leading hand can finish before the other catches up.
    memory.push_window=math.max(0,(memory.push_window or 0)-dt)
    local horizontal_sweep=forward and side and math.abs(forward_travel)>.61*length
    -- A pull ending at the hip is followed by an outward reach. A curved
    -- recovery often rolls the broad face of the palm back into the water.
    -- Keep the phase through that roll; a new pull or a pause rearms it.
    if forward and side and memory.stroke_mode=='forward' then
        local reach=point.x*forward.x+point.y*forward.y
        if forward_travel<-.4*length and speed>18 then
            memory.forward_return=nil
            if reach<9 then memory.forward_return='finish' end
        elseif memory.forward_return=='finish' and forward_travel>0 then
            memory.forward_return='reach'
        end
    end
    if forward and side and memory.forward_return=='reach' and math.abs(forward_travel)<.18*length and normal and
        (normal.y*forward.x-normal.x*forward.y)*axis_sign*side_travel>.55*length then
        memory.side_exit=(memory.side_exit or 0)+math.abs(side_travel)
        if memory.side_exit>=6 then memory.forward_return=nil end
    else memory.side_exit=0 end
    local recovery=memory.forward_return=='reach'
    if horizontal_sweep and forward_travel<0 then
        if -forward_travel/dt>13 then memory.push_window=0 end
        if (memory.pull_distance or 0)==0 then memory.pull_peak=0 end
        memory.pull_distance=(memory.pull_distance or 0)-forward_travel
        memory.pull_peak=math.max(memory.pull_peak or 0,-forward_travel/dt)
    else memory.pull_distance=0 end
    -- Bent fingers can leave the skinned palm triangle almost edge-on.
    -- A stronger outward stroke than the preceding inward recovery is
    -- independent evidence when both hands displace water together.
    local fast_push=forward_travel/dt>math.max(46,(memory.pull_peak or 60)*1.28)
    memory.solo_push=false
    local pushes_water=not normal or face_forward>.3 or
        (normal.x*d.x+normal.y*d.y+normal.z*d.z)*axis_sign>.32*length
    if not recovery and horizontal_sweep and (pushes_water or fast_push) and speed>18 and forward_travel>0 then
        local width=(point.y*forward.x-point.x*forward.y)*axis_sign
        local inward_face=normal and (normal.y*forward.x-normal.x*forward.y) or 0
        local joined=width> -7 and inward_face>.47
        if not joined then
            local previous=memory.push_distance or 0
            memory.push_distance=math.min(12,previous+forward_travel)
            memory.solo_push=memory.push_distance>=10 and face_forward>.50 and forward_travel/dt>36
            local threshold=face_forward>.32 and 4.5 or 8
            if previous<threshold and memory.push_distance>=threshold then memory.push_window=.34 end
        else memory.push_distance=nil end
    else memory.push_distance=nil end
    local pulling=forward and side and (not vertical or horizontal_sweep) and forward_travel<-.48*length and speed>24 and
        (memory.stroke_mode~='back' or (face_forward<-.57 and speed>44 and memory.pull_distance>=6))
    if pulling then
        memory.push_window=0
        memory.stroke_mode='forward'
        face=math.max(face,.78)
        memory.drive={x=d.x/length,y=d.y/length,z=d.z/length}
    end
    local deliberate_back=memory.stroke_mode~='forward' and forward_travel>.55*length and
        face_forward>(memory.stroke_mode=='back' and .23 or .51)
    local lateral=math.abs(side_travel)>.66*length and forward_travel<.4*length
    -- A palm facing into its horizontal sweep displaces water. This
    -- distinguishes a backward paddle from an edge-on forward recovery.
    local directional=forward and side and normal and length>0 and not vertical and
        (deliberate_back or lateral) and
        (d.x*normal.x+d.y*normal.y)*axis_sign>(deliberate_back and memory.stroke_mode=='back' and .19 or .34)*length
    local reaching=forward and not palm_drive and not directional and forward_travel>.27*length
    if reaching then face=0;memory.turn_distance=0 end
    if directional and speed>24 then
        if deliberate_back then memory.stroke_mode='back' end
        face=math.max(face,.82)
        memory.drive={x=d.x/length,y=d.y/length,z=d.z/length}
    end
    if vertical then
        if not palm_drive then face=0
        elseif speed>24 then
            -- The calibrated VR wrist is often oblique. For a predominantly
            -- vertical stroke, test the active face once, without squaring
            -- the oblique angle a second time as a thrust penalty.
            face=math.max(.78,face)
            memory.drive={x=d.x/length,y=d.y/length,z=d.z/length}
        end
    end
    if not memory.drive and speed>24 and face>.20 then
        if not reaching then memory.drive={x=d.x/length,y=d.y/length,z=d.z/length} end
    end
    if memory.drive then
        local axis=memory.drive
        local along=(axis.x*d.x+axis.y*d.y+axis.z*d.z)/math.max(.001,length)
        if math.abs(along)<.40 and speed>28 and face>.25 then
            memory.turn_distance=(memory.turn_distance or 0)+length
            if memory.turn_distance>=4 then
                memory.drive={x=d.x/length,y=d.y/length,z=d.z/length}
                along=1;memory.turn_distance=0
            end
        else memory.turn_distance=0 end
        if along<.05 then face=0 end
        -- A fresh lateral or vertical stroke can turn away from the old plane;
        -- a straight reversal remains unpowered even with a flat palm.
        if speed>28 and face>.25 and along>.05 and along<.85 then
            memory.drive={x=d.x/length,y=d.y/length,z=d.z/length}
        end
    else face=0 end
    local strength=math.min(5.0,math.max(0,(speed-19)/22))*face*face
    if directional then strength=strength*1.55 end
    if directional and deliberate_back then strength=math.max(strength,math.min(4.6,(speed-16)*.07)) end
    local gain=math.min(1,850/math.max(1,speed*strength))
    local target={x=-d.x/dt*strength*gain,y=-d.y/dt*strength*gain,z=-d.z/dt*strength*gain}
    if side and forward then
        -- Torso direction helps recognise an ambiguous return. Once a palm
        -- pushes water, its planar reaction follows the measured sweep.
        local planar=math.sqrt(d.x*d.x+d.y*d.y)
        local planar_speed=planar/dt
        local signed_face=normal and axis_sign*(normal.x*d.x+normal.y*d.y)/math.max(planar,.001) or 0
        local axis=memory.water_axis
        local aligned=axis and (axis.x*d.x+axis.y*d.y)/math.max(planar,.001) or 0
        local turned=planar>.61*length and signed_face>.32 and
            (memory.stroke_mode~='forward' or forward_travel<.75*planar) and
            (axis and aligned>-.30 or not axis and math.abs(side_travel)>.45*planar)
        local backward=horizontal_sweep and forward_travel>0 and memory.stroke_mode=='back'
        local recovering=memory.stroke_mode=='back' and forward_travel<-.48*length and not pulling
        local working=not recovering and (pulling or directional or backward or turned)
        local power=math.sqrt(target.x*target.x+target.y*target.y)
        if working and planar_speed>15 then
            power=math.max(power,math.min(740,(planar_speed-15)*5))
            local nx,ny=d.x/planar,d.y/planar
            -- Filter wrist-scale wavering within a stroke. A new direction
            -- starts afresh, so a sustained diagonal stays a diagonal.
            if axis and aligned>.90 then
                local mix=1-math.exp(-dt*15)
                nx=axis.x+(nx-axis.x)*mix;ny=axis.y+(ny-axis.y)*mix
                local norm=math.sqrt(nx*nx+ny*ny);nx=nx/norm;ny=ny/norm
            end
            memory.water_axis={x=nx,y=ny}
        elseif reaching or recovering or (axis and aligned<-.30 and planar>.61*length) then power=0 end
        if recovery then target.x=0;target.y=0;memory.push_window=0;memory.solo_push=false
        elseif working and memory.water_axis and planar_speed>15 then
            target.x=-power*memory.water_axis.x;target.y=-power*memory.water_axis.y
        elseif planar>.001 then
            target.x=-power*d.x/planar;target.y=-power*d.y/planar
        end
    elseif forward and not (directional and deliberate_back) then
        local backward=math.min(0,target.x*forward.x+target.y*forward.y)
        target.x=target.x-backward*forward.x;target.y=target.y-backward*forward.y
    end
    local previous=memory.force or zero
    local reversing=horizontal_sweep and (previous.x*forward.x+previous.y*forward.y)*forward_travel>0
    local k=1-math.exp(-dt*(reversing and 26 or 12))
    memory.force={x=previous.x+(target.x-previous.x)*k,y=previous.y+(target.y-previous.y)*k,z=previous.z+(target.z-previous.z)*k}
    if side and forward and target.x*target.x+target.y*target.y<1 then memory.force.x=0;memory.force.y=0 end
    if pulling and not recovery and not vertical and target.x*forward.x+target.y*forward.y>12 then
        -- Qualify effort by hand travel during the power phase, measured
        -- relative to the head. Returning the hand earns no extra speed.
        memory.forward_work=math.min(160,math.max(0,-forward_travel/dt-48))
    end
    return memory.force
end

-- Integrate the horizontal stroke once. The hull coasts on recovery; a
-- stroke against the current direction first cancels that momentum.
function Core.swim_glide(swim,force,dt,forward_work)
    if dt<=0 or dt>.10 then swim.glide_x=0;swim.glide_y=0;swim.work_rate=0;return 0,0 end
    local x,y=swim.glide_x or 0,swim.glide_y or 0
    local work=swim.work_rate or 0
    work=work+((forward_work or 0)-work)*(1-math.exp(-dt*1.8))
    swim.work_rate=work
    local effort=math.max(0,math.min(1,(work-16)/60))
    local boost=(forward_work or 0)>0 and effort or 0
    local power=math.sqrt(force.x*force.x+force.y*force.y)
    local drag=1.35
    local impulse=0
    if power>12 then
        local along=(x*force.x+y*force.y)/power
        local slip=math.max(.4,math.min(1.65,1-along/(240+190*boost)))
        impulse=math.min(power*1.24*(1+1.45*boost),1050+680*boost)/power*slip
    end
    local decay=math.exp(-drag*dt)
    local step=(1-decay)/drag*impulse
    x=x*decay+force.x*step;y=y*decay+force.y*step
    local max_speed=170+130*effort
    local limit=max_speed/math.max(max_speed,math.sqrt(x*x+y*y))
    swim.glide_x=x*limit;swim.glide_y=y*limit
    return swim.glide_x,swim.glide_y
end

function Core.swim_vertical(memory,force,dt)
    local horizontal=math.sqrt(force.x^2+force.y^2)
    local threshold=math.max(25,.18*horizontal)
    if math.abs(force.z)>=threshold then
        memory.vertical=force.z>0 and 'up' or 'down'
        memory.hold=.16
    else
        memory.hold=math.max(0,(memory.hold or 0)-dt)
        if memory.hold==0 then memory.vertical=nil end
    end
    return memory.vertical
end

-- cm/s in world Z. This is a water-relative target; the native movement
-- component still handles the actual capsule and its collisions.
function Core.swim_vertical_speed(previous,thrust,dt)
    local idle=-5
    if not previous or dt<=0 or dt>.1 then previous=idle end
    local magnitude=math.abs(thrust)
    local goal=idle
    local response=3.2
    if magnitude>9 then
        goal=math.min(145,(magnitude-9)*2.2)*(thrust>0 and 1 or -1)
        response=12
    end
    return previous+(goal-previous)*(1-math.exp(-response*math.max(0,math.min(dt,.1))))
end

Core.swim_buttons={Gamepad_FaceButton_Bottom=4096,Gamepad_FaceButton_Right=8192,Gamepad_FaceButton_Left=16384,
    Gamepad_FaceButton_Top=32768,Gamepad_LeftThumbstick=64,Gamepad_RightThumbstick=128,
    Gamepad_LeftShoulder=256,Gamepad_RightShoulder=512,Gamepad_DPad_Up=1,Gamepad_DPad_Down=2}
function Core.apply_swim_key(g,key)
    local mask=Core.swim_buttons[key]
    if mask and math.floor(g.wButtons/mask)%2==0 then g.wButtons=g.wButtons+mask
    elseif key=='Gamepad_LeftTrigger' then g.bLeftTrigger=255
    elseif key=='Gamepad_RightTrigger' then g.bRightTrigger=255 end
end

-- Controllers can reconnect on a different index. Resolve the current role
-- every tick, but share its one room-space sample across bow and HUD consumers.
function Core.tracking_position(cache,side,tick,vr_api,vec_type,quat_type)
    local slot=cache[side]
    if not slot then
        slot={position=vec_type.new(),rotation=quat_type.new(),point={}}
        cache[side]=slot
    end
    if slot.tick~=tick or tick==nil then
        slot.tick=tick
        slot.valid=false
        local index
        if side=='l' then index=vr_api.get_left_controller_index()
        elseif side=='r' then index=vr_api.get_right_controller_index()
        else index=vr_api.get_hmd_index() end
        if index~=nil and index>=0 then
            local p=slot.position
            p.x=0/0 -- the runtime may leave output untouched on tracking loss
            vr_api.get_pose(index,p,slot.rotation)
            local x,y,z=p.x,p.y,p.z
            if x==x and y==y and z==z then
                slot.point.x,slot.point.y,slot.point.z=x,y,z
                slot.valid=true
            end
        end
    end
    if slot.valid then return slot.point end
end

function Core.bow_math(b,api)
    if not b.math_library then
        b.math_library=api:find_uobject('Class /Script/Engine.KismetMathLibrary'):get_class_default_object()
    end
    return b.math_library
end
local bow_mesh_travel=.52 -- metres used by the single-morph animation
local bow_full_power_travel=.40
function Core.bow_charge(start,distance)
    local travel=math.max(0,distance-start)
    -- Preserve the light-shot range up to the game's minimum-speed anchor.
    local light_travel=.4*bow_mesh_travel
    if travel<=light_travel then return travel/bow_mesh_travel end
    return math.min(1,.4+.6*(travel-light_travel)/(bow_full_power_travel-light_travel))
end
-- XInput can poll several times per engine frame. Keep the press visible to
-- every poll of its first frame, then publish the falling edge on the next.
function Core.bow_trigger_packet(b,tick)
    local shot=b.shot
    if not shot or (b.pulse or 0)<=0 then return 0 end
    if shot.press_tick==nil then
        shot.press_tick=tick
        shot.press_s=shot.time
    elseif tick~=shot.press_tick then
        b.pulse=0
        shot.up_s=shot.time
        return 0
    end
    return 255
end
function Core.bow_release(left,right,start,distance,speed_min,speed_max)
    local dx,dy,dz=left.x-right.x,left.y-right.y,left.z-right.z
    local length=math.sqrt(dx*dx+dy*dy+dz*dz)
    local draw=Core.bow_charge(start,distance)
    if length<1 or length>130 or distance-start<=.12 then return nil end
    local has_profile=type(speed_min)=='number' and type(speed_max)=='number' and
                      speed_min>0 and speed_max>=speed_min and speed_max<math.huge
    -- Base game UBow.m_AimingAccuracyParams when an older definition has no readable profile.
    if not has_profile then speed_min,speed_max=2500,6000 end
    -- A short physical pull can launch below the game's tap-shot speed. The
    -- bow's native minimum anchors a 40% draw and full draw reaches its maximum.
    local speed=draw<.4 and speed_min*draw/.4 or speed_min+(speed_max-speed_min)*(draw-.4)/.6
    return {x=dx/length*speed,y=dy/length*speed,z=dz/length*speed,draw=draw,speed=speed,
            speed_min=speed_min,speed_max=speed_max,profile=has_profile and 'equipped_bow' or 'base_bow'}
end

-- Input gesture only. Projectile, ammunition and damage remain native.
function Core.bow_step(s,left,right,down,dt,valid,near_string)
    local fire=false
    if not valid or not left or not right or dt<=0 or dt>.15 then s.active=false;s.blocked=true;s.last=nil;s.down=down;return false end
    local distance=Core.distance(left,right)
    local relative=Core.relative(right,left)
    if distance>1.3 or (s.last and Core.distance(relative,s.last)>.35) then s.active=false;s.blocked=true end
    s.last=relative
    if not down then
        fire=s.active and distance-(s.start or distance)>.12 and not s.blocked
        s.active=false;s.blocked=false
    elseif not s.down and not s.blocked and (near_string==true or (near_string==nil and distance<.20)) then
        s.active=true;s.start=distance
    end
    s.draw=s.active and Core.bow_charge(s.start,distance) or 0
    s.string_stretch=s.active and math.max(0,math.min(1,(distance-s.start)/bow_mesh_travel)) or 0
    s.down=down
    return fire
end

function Core.finger_rest(joint,obj,km)
    if joint.parent==nil then joint.parent=obj:GetParentBone(joint.bone) end
    if joint.base==nil then joint.base=km:TransformRotation(joint.rest,km:MakeRotator(0,0,0)) end
    return joint.parent,joint.base
end
function Core.distance(a, b)
    local x,y,z = a.x-b.x,a.y-b.y,a.z-b.z
    return math.sqrt(x*x+y*y+z*z)
end
function Core.relative(a,b) return {x=a.x-b.x,y=a.y-b.y,z=a.z-b.z} end
function Core.speed(current, previous, dt)
    if not previous or dt < 0.001 or dt > 0.1 then return 0 end
    local distance = Core.distance(current,previous)
    if distance > 0.5 then return 0 end -- скачок трекинга, а не удар
    return distance/dt
end
-- Require sustained, coherent travel before accepting a start or reversal.
function Core.melee_contact_ready(s,speed)
    return s.active and (speed or 0)>=1.35 and (s.peak_speed or 0)>=1.8 and (s.elapsed or 0)<=.55
end
function Core.melee_hand_free(side,drawn,weapon_left,support)
    if not drawn then return true end
    local occupied=type(support)=='table' and support.side==side or support==true and side=='l'
    return side~=(weapon_left and 'l' or 'r') and not occupied
end
function Core.finisher_ready(s,speed,label,right)
    if not s.active or s.finish_reversing or (s.elapsed or 0)>.55 or (s.peak_speed or 0)<2.8 then return false end
    if (speed or 0)<2.2 and (s.finish_age or 1)>.075 then return false end
    local d=s.direction
    if not d or (s.travel or 0)<.28 then return false end
    if Core.direct_attack_tag(label) then return true end
    -- Unclassified deliberate thrust; a straight withdrawal cannot finish.
    return right~=nil and math.abs(d.y)<.55 and d.x*right.z-d.z*right.x>.75
end
-- Both blade ends must advance along the blade relative to the moving hero.
-- A sideways tip arc from rotating the wrist alone is not a thrust.
function Core.blade_thrust(a,b,old,player,dt)
    if not old or dt<=0 or dt>.1 then return false end
    local axis=Core.relative(b,a)
    local length=Core.distance(a,b)
    if length<1 then return false end
    local walk=Core.relative(player,old.player)
    local function advances(p,last)
        local x,y,z=p.x-last.x-walk.x,p.y-last.y-walk.y,p.z-last.z-walk.z
        local along=(x*axis.x+y*axis.y+z*axis.z)/length
        return along>=100*dt and along>=.75*math.sqrt(x*x+y*y+z*z)
    end
    return advances(a,old.a) and advances(b,old.b)
end
function Core.raw_grip_position(position,relative,base)
    if not relative or not base then return position end
    return {X=position.X-relative.X+base.x,Y=position.Y-relative.Y+base.y,Z=position.Z-relative.Z+base.z}
end
function Core.swing_step(s,speed,dt,valid,direction,min_speed)
    if not valid or dt<=0 or dt>0.1 then
        s.active=false;s.seen={};s.quiet=0;s.direction=nil;s.candidate=nil;return
    end
    if s.active then
        s.elapsed=(s.elapsed or 0)+dt
        local aligned=direction and s.direction and
            direction.x*s.direction.x+direction.y*s.direction.y+direction.z*s.direction.z or 0
        s.finish_reversing=aligned<-.25
        if aligned<-.25 then s.finish_age=nil
        elseif speed>=2.2 and aligned>.45 then s.finish_age=0
        else s.finish_age=(s.finish_age or 1)+dt end
        s.travel=(s.travel or 0)+speed*dt
        s.peak_speed=math.max(s.peak_speed or 0,speed)
        -- A moving recovery can already be well below striking speed. Keeping
        -- that stroke active until the hand nearly stops can strand later
        -- same-direction attacks behind the age limit in melee_contact_ready.
        s.quiet=speed<1.0 and (s.quiet or 0)+dt or 0
        if s.quiet>=0.15 then s.active=false;s.seen={};s.candidate=nil end
    end
    local reverse=s.active and direction and s.direction and (s.elapsed or 0)>=0.25
        and direction.x*s.direction.x+direction.y*s.direction.y+direction.z*s.direction.z < -0.5
    local required_speed=math.max(min_speed or 3.0,reverse and (s.peak_speed or 0)*0.5 or 0)
    if speed<required_speed or not direction or (s.active and not reverse) then s.candidate=nil;return end
    local c=s.candidate
    if c then
        local length=math.sqrt(c.x*c.x+c.y*c.y+c.z*c.z)
        if length>0 and (c.x*direction.x+c.y*direction.y+c.z*direction.z)/length<0.5 then c=nil end
    end
    c=c or {x=0,y=0,z=0,time=0}
    c.x=c.x+direction.x*speed*dt;c.y=c.y+direction.y*speed*dt;c.z=c.z+direction.z*speed*dt
    c.time=c.time+dt;s.candidate=c
    local length=math.sqrt(c.x*c.x+c.y*c.y+c.z*c.z)
    local duration=reverse and .08 or .040
    local distance=reverse and .18 or .13
    if c.time+1e-9>=duration and length+1e-9>=distance then
        s.active=true;s.seen={};s.quiet=0;s.number=(s.number or 0)+1;s.elapsed=0;s.peak_speed=speed
        s.direction={x=c.x/length,y=c.y/length,z=c.z/length}
        s.start_delta={x=c.x*100,y=c.y*100,z=c.z*100}
        s.travel=length
        s.finish_age=speed>=2.2 and 0 or nil
        s.finish_reversing=false
        s.candidate=nil
    end
end
-- Tip displacement in centimetres, projected onto the hero's right and up axes.
function Core.blade_direction(delta,yaw)
    local angle=math.rad(yaw)
    local right=-delta.x*math.sin(angle)+delta.y*math.cos(angle)
    local forward=delta.x*math.cos(angle)+delta.y*math.sin(angle)
    local up=delta.z
    local primary=math.max(math.abs(right),math.abs(up))
    if primary<8 or primary<math.abs(forward)*0.8 then return nil end
    if math.abs(right)>=math.abs(up)*1.15 then
        return right<0 and 'справа налево' or 'слева направо'
    elseif math.abs(up)>=math.abs(right)*1.15 then
        return up<0 and 'сверху вниз' or 'снизу вверх'
    end
end
-- Accumulate short tracking intervals to avoid alternating stale/new pose spikes.
function Core.hand_swing_step(s,m,position,dt,valid,min_speed)
    if not valid or not position or dt<=0 or dt>0.1 then
        m.previous=nil;m.elapsed=0;m.speed=0
        Core.swing_step(s,0,0,false);return
    end
    if not m.previous then m.previous=position;m.elapsed=0;return end
    m.elapsed=(m.elapsed or 0)+dt
    if m.elapsed<0.04 then return end
    local delta=Core.relative(position,m.previous)
    local length=Core.distance(position,m.previous)
    local elapsed=m.elapsed
    m.previous=position;m.elapsed=0
    if length>0.5 or elapsed>0.1 then
        m.speed=0;Core.swing_step(s,0,0,false);return
    end
    m.speed=length/elapsed
    local direction=length>0.0001 and {x=delta.x/length,y=delta.y/length,z=delta.z/length} or nil
    Core.swing_step(s,m.speed,elapsed,true,direction,min_speed or 1.2)
end
-- Tracking space is metres, Y up. Freeze the horizontal HMD right axis at swing start.
function Core.view_right(q)
    local x,z=1-2*(q.y*q.y+q.z*q.z),2*(q.x*q.z-q.w*q.y)
    local length=math.sqrt(x*x+z*z)
    if length<0.1 then return nil end
    return {x=x/length,y=0,z=z/length}
end
function Core.hand_direction(delta,right)
    if not right then return nil end
    local side=delta.x*right.x+delta.z*right.z
    local up=delta.y
    local forward=-delta.x*right.z+delta.z*right.x
    local primary=math.max(math.abs(side),math.abs(up))
    if primary<0.06 or primary<math.abs(forward)*0.8 then return nil end
    if math.abs(side)>=math.abs(up)*1.15 then return side<0 and 'справа налево' or 'слева направо' end
    if math.abs(up)>=math.abs(side)*1.15 then return up<0 and 'сверху вниз' or 'снизу вверх' end
end
-- Quantized stick changes are recorded even when no button changes.
function Core.input_signature(g)
    local function axis(v) return math.floor(((v or 0)+2048)/4096) end
    return table.concat({g.wButtons,math.floor(g.bLeftTrigger/32),math.floor(g.bRightTrigger/32),
        axis(g.sThumbLX),axis(g.sThumbLY),axis(g.sThumbRX),axis(g.sThumbRY)},'/')
end
function Core.arm_ik(shoulder,target,pole,upper,lower)
    assert(upper>0 and lower>0,'Invalid arm lengths')
    local delta=Core.relative(target,shoulder)
    local distance=Core.distance(target,shoulder)
    if distance<0.001 then return nil end
    local axis={x=delta.x/distance,y=delta.y/distance,z=delta.z/distance}
    local reach=math.max(math.abs(upper-lower)+0.001,math.min(upper+lower-0.001,distance))
    local projection=pole.x*axis.x+pole.y*axis.y+pole.z*axis.z
    local bend={x=pole.x-projection*axis.x,y=pole.y-projection*axis.y,z=pole.z-projection*axis.z}
    local length=math.sqrt(bend.x*bend.x+bend.y*bend.y+bend.z*bend.z)
    if length<0.001 then return nil end
    local along=(upper*upper-lower*lower+reach*reach)/(2*reach)
    local height=math.sqrt(math.max(0,upper*upper-along*along))
    local elbow={};local wrist={}
    for _,k in ipairs({'x','y','z'}) do
        elbow[k]=shoulder[k]+axis[k]*along+bend[k]/length*height
        wrist[k]=shoulder[k]+axis[k]*reach
    end
    return {elbow=elbow,wrist=wrist,error=math.abs(distance-reach)}
end
function Core.quat_mul(a,b)
    return {x=a.w*b.x+a.x*b.w+a.y*b.z-a.z*b.y,
        y=a.w*b.y-a.x*b.z+a.y*b.w+a.z*b.x,
        z=a.w*b.z+a.x*b.y-a.y*b.x+a.z*b.w,
        w=a.w*b.w-a.x*b.x-a.y*b.y-a.z*b.z}
end
function Core.turn_quat(a,b)
    local la=math.sqrt(a.x*a.x+a.y*a.y+a.z*a.z)
    local lb=math.sqrt(b.x*b.x+b.y*b.y+b.z*b.z)
    if la<0.001 or lb<0.001 then return nil end
    a={x=a.x/la,y=a.y/la,z=a.z/la};b={x=b.x/lb,y=b.y/lb,z=b.z/lb}
    local dot=a.x*b.x+a.y*b.y+a.z*b.z
    local q={x=a.y*b.z-a.z*b.y,y=a.z*b.x-a.x*b.z,z=a.x*b.y-a.y*b.x,w=1+dot}
    if dot<-.99999 then
        if math.abs(a.x)<.8 then q={x=0,y=a.z,z=-a.y,w=0}
        else q={x=-a.z,y=0,z=a.x,w=0} end
    end
    local length=math.sqrt(q.x*q.x+q.y*q.y+q.z*q.z+q.w*q.w)
    for _,k in ipairs({'x','y','z','w'}) do q[k]=q[k]/length end
    return q
end
function Core.wrap_angle(a) return (a+180)%360-180 end
-- Socket points already include mesh scale and avatar yaw, but no world translation.
function Core.swim_stereo_height(water,tick,base)
    if water and water.stereo_tick and tick>=water.stereo_tick and tick-water.stereo_tick<=2 and base then
        return base.z+(water.stereo_min+water.stereo_max)*.5
    end
end

function Core.rotate_by_quat(q,p)
    local x=2*(q.y*p.z-q.z*p.y)
    local y=2*(q.z*p.x-q.x*p.z)
    local z=2*(q.x*p.y-q.y*p.x)
    return {x=p.x+q.w*x+q.y*z-q.z*y,y=p.y+q.w*y+q.z*x-q.x*z,z=p.z+q.w*z+q.x*y-q.y*x}
end
-- Mesh-space handle, including the butt end behind the primary grip.
function Core.support_point(span,palm,primary)
    local point={x=span[3] or 0,y=span[4] or 0,z=math.max(span[1],math.min(span[2],palm.z))}
    if Core.distance(point,palm)<=6 and Core.distance(point,primary)>=6 then return point end
end
function Core.melee_finger_pose(grip,side,primary,hold)
    if side==primary then
        if grip and grip.side==side then return grip end
        return nil,'closed'
    end
    if hold and hold.side==side then
        local support=grip and grip.support
        if support and support.side==side then return support end
        -- Gothic's native two-handed animations use the left hand for support.
        -- The opposite wrist needs its own palm and knuckle axes to curl correctly.
        return nil,'closed'
    end
end
function Core.support_pose(origin,rotation,pivot,handle,hand,primary)
    local tracking=primary~=nil
    primary=primary or pivot
    local current=Core.relative(handle,pivot)
    local wanted=Core.relative(hand,primary)
    local reach=Core.distance(hand,primary)
    if not (reach>=0 and reach<=250) then return end
    if not tracking and (reach<4 or math.abs(Core.distance(handle,pivot)-reach)>32) then return end
    -- When the tracked palms coincide there is no reliable steering axis.
    -- Preserve the primary wrist orientation and the already acquired hold.
    local turn=reach<4 and {x=0,y=0,z=0,w=1} or Core.turn_quat(current,wanted)
    if not turn then return end
    local arm=Core.rotate_by_quat(turn,Core.relative(origin,pivot))
    local point={x=primary.x+arm.x,y=primary.y+arm.y,z=primary.z+arm.z}
    local rot=Core.quat_mul(turn,rotation)
    if not (math.abs(point.x)<1e8 and math.abs(point.y)<1e8 and math.abs(point.z)<1e8
        and math.abs(rot.x)<=1.01 and math.abs(rot.y)<=1.01 and math.abs(rot.z)<=1.01 and math.abs(rot.w)<=1.01) then return end
    return point,rot
end
function Core.swimmer_placement(eyes,left,right,pelvis,yaw,rest_width)
    local width=Core.distance(left,right)
    if width<10 or width>90 then return end
    local shoulder={x=(left.x+right.x)*.5,y=(left.y+right.y)*.5,z=(left.z+right.z)*.5}
    local cx,sy=math.cos(math.rad(yaw)),math.sin(math.rad(yaw))
    -- The leg animation can twist and bank the source shoulders. Align the
    -- actual left-to-right axis first, then pitch the spine about that axis.
    local level=Core.turn_quat(Core.relative(right,left),{x=-sy,y=cx,z=0})
    if not level then return end
    local spine=Core.rotate_by_quat(level,Core.relative(pelvis,shoulder))
    local forward=spine.x*cx+spine.y*sy
    if forward*forward+spine.z*spine.z<64 then return end
    local atan2=math.atan2 or math.atan
    local tilt=atan2(-forward,-spine.z)
    local half=(math.rad(42)-tilt)*.5
    local pitch={x=-sy*math.sin(half),y=cx*math.sin(half),z=0,w=math.cos(half)}
    local correction=Core.quat_mul(pitch,level)
    local down=math.max(16,math.min(25,(rest_width or width)*.53))
    local back=down*.32
    local target={x=eyes.x-cx*back,y=eyes.y-sy*back,z=eyes.z-down}
    return Core.relative(target,Core.rotate_by_quat(correction,shoulder)),correction,target,width
end

function Core.swim_foot_target(hip,knee,ankle,toe,floor,normal,forward)
    if normal.z<.65 then return end
    local function clearance(point,sole)
        local dx,dy=point.x-floor.x,point.y-floor.y
        if dx*dx+dy*dy>75^2 then return 0 end
        return floor.z-(dx*normal.x+dy*normal.y)/normal.z+sole-point.z
    end
    local lift=math.max(clearance(ankle,7),toe and clearance(toe,2.5) or 0)
    if lift<=0 or lift>75 then return end
    local target={x=ankle.x,y=ankle.y,z=math.min(ankle.z+lift,hip.z-9)}
    if target.z<=ankle.z then return end
    local upper,lower=Core.distance(hip,knee),Core.distance(knee,ankle)
    if upper<5 or lower<5 then return end
    local pole=Core.relative(knee,hip)
    local solution=Core.arm_ik(hip,target,pole,upper,lower)
    return solution or Core.arm_ik(hip,target,forward,upper,lower)
end
-- Boots reach toward the same wall plane as the corresponding hand. The
-- animated knee remains the bend guide. Neither leg drives the pawn capsule.
function Core.climb_foot_target(hip,knee,ankle,toe,point,normal)
    local horizontal=math.sqrt(normal.x^2+normal.y^2)
    if horizontal<.65 then return end
    local nx,ny=normal.x/horizontal,normal.y/horizontal
    local function gap(p) return (p.x-point.x)*nx+(p.y-point.y)*ny end
    local nearest=math.min(gap(ankle)-6,toe and gap(toe)-3 or math.huge)
    if nearest>85 or nearest < -35 then return end
    local shift=math.max(-24,math.min(20,-nearest))
    if math.abs(shift)<.15 then return end
    local target={x=ankle.x+shift*nx,y=ankle.y+shift*ny,z=ankle.z}
    local upper,lower=Core.distance(hip,knee),Core.distance(knee,ankle)
    if upper<5 or lower<5 then return end
    return Core.arm_ik(hip,target,Core.relative(knee,hip),upper,lower)
        or Core.arm_ik(hip,target,{x=-nx,y=-ny,z=0},upper,lower)
end
function Core.follow_body_yaw(body,view,base_delta,dt,limit)
    body=Core.wrap_angle(body+base_delta)
    local gap=Core.wrap_angle(view-body)
    local excess=math.max(0,math.abs(gap)-limit)
    local step=math.min(excess,120*math.max(0,math.min(dt,.1)))
    return Core.wrap_angle(body+(gap<0 and -step or step))
end
function Core.reachable_arm(shoulder,target,pole,upper,lower)
    local distance=Core.distance(shoulder,target)
    local stretch=math.max(1,(distance+.01)/(upper+lower))
    -- Limit scale on bad tracking; valid reach uses proportional extension of both segments.
    stretch=math.min(1.5,stretch)
    local solution=Core.arm_ik(shoulder,target,pole,upper*stretch,lower*stretch)
    if solution then solution.stretch=stretch end
    return solution
end
function Core.turn_input(value)
    local axis=math.max(-1,math.min(1,value/32767))
    if math.abs(axis)<=.2 then return 0 end
    return (axis<0 and -1 or 1)*(math.abs(axis)-.2)/.8
end
function Core.rebase_point(point,old,new)
    if not old or not new then return point end
    local angle=math.rad(Core.wrap_angle(new.yaw-old.yaw))
    local x,y=point.x-old.x,point.y-old.y
    local c,s=math.cos(angle),math.sin(angle)
    return {x=new.x+x*c-y*s,y=new.y+x*s+y*c,z=new.z+point.z-old.z}
end
-- Positions are in cm. The engine plane is 100 cm wide at scale 1.
Core.wheel_layout={radius=16.2,card=.0576,map_card=.0666,edge=.0027,icon=.0423,hover=.0549}
-- Choose the opening offset in the player's view. Keep an outlying wrist
-- from placing the entire ring behind the head or below the hip.
function Core.wheel_anchor(wrist,eye,yaw,pitch)
    local y,p=math.rad(yaw),math.rad(pitch)
    local cy,sy,cp,sp=math.cos(y),math.sin(y),math.cos(p),math.sin(p)
    local horizontal=(wrist.x-eye.x)*cy+(wrist.y-eye.y)*sy
    local side=-(wrist.x-eye.x)*sy+(wrist.y-eye.y)*cy
    local dz=wrist.z-eye.z
    local depth=horizontal*cp+dz*sp
    local up=dz*cp-horizontal*sp
    local radius=18 -- retain the established wrist/fallback placement threshold
    if depth>=20 and math.abs(side)+radius<=depth*1.05
        and math.abs(up)+radius<=depth*.88 then return wrist end
    return {x=eye.x+(46*cp+5*sp)*cy,y=eye.y+(46*cp+5*sp)*sy,z=eye.z+46*sp-5*cp}
end
function Core.longitudinal_scale(axis,stretch)
    local key='x'
    if math.abs(axis.y)>math.abs(axis[key]) then key='y' end
    if math.abs(axis.z)>math.abs(axis[key]) then key='z' end
    local scale={x=1000,y=1000,z=1000};scale[key]=1000*stretch
    return scale
end
-- Hand-local index/pinky knuckles identify the length and width even when
-- the left and right wrist frames are mirrored. Keep length at its old scale.
function Core.wrist_seam_shape(index,pinky)
    local along={x=index.x+pinky.x,y=index.y+pinky.y,z=index.z+pinky.z}
    local across=Core.relative(index,pinky)
    local length='x'
    for _,k in ipairs({'y','z'}) do if math.abs(along[k])>math.abs(along[length]) then length=k end end
    local width
    for _,k in ipairs({'x','y','z'}) do
        if k~=length and (not width or math.abs(across[k])>math.abs(across[width])) then width=k end
    end
    if math.abs(along[length])<1 or math.abs(across[width])<1 then return {x=160,y=160,z=160} end
    local scale={x=300,y=300,z=300}
    scale[length]=160;scale[width]=420
    return scale
end

-- Reverse contact is concentrated at the knuckle. Keep the interphalangeal
-- joints from folding backwards together. Positive curl retains the grip pose.
function Core.contact_finger_degrees(angle,grip,contact,segment,thumb)
    local weight=segment==1 and .65 or 1
    if contact>=0 then return math.min(angle,angle*grip+contact*weight) end
    if thumb then weight=segment==1 and 1.18 or (segment==2 and .87 or .6)
    else weight=segment==1 and 1.5 or (segment==2 and .5 or .65) end
    return math.min(angle,angle*grip+math.max(-32,contact)*weight)
end
-- Free Touch controller hand. The index touches the trigger before the lever moves.
function Core.controller_index(hand,raw)
    if hand and hand.trigger_pull~=nil then
        local pull=math.max(0,(hand.trigger_pull*255-2)/253)
        if hand.trigger_touch or pull>0 then return .16+.84*pull end
        -- Some driver bindings animate the skeleton without setting the component touch bit.
        return math.max(0,(hand.index-.08)/.92)
    end
    if hand then return hand.index end -- other devices retain the skeletal input
    return raw
end
-- Finger joint angles approximate the curvature across an animated limb. Along
-- its axis (or anywhere on a broad torso) the pads stay almost flat.
function Core.npc_grip_degrees(radius,alignment,joint)
    local broad=joint.finger=='thumb' and 12 or (joint.segment==1 and 7 or 10)
    if not radius then return broad end
    local length=joint.finger=='thumb' and 2.4 or (joint.segment==1 and 3.4 or (joint.segment==2 and 2.5 or 1.8))
    if joint.finger=='pinky' then length=length*.82 end
    local curvature=1-math.min(1,alignment*alignment)
    return math.min(joint.angle,broad+math.deg(length/(radius+.85))*curvature)
end

function Core.npc_grip_search(hand,down)
    return down and not hand.npc and (not hand.down or (hand.grip_start and (hand.npc_grip_age or 0)<=.17))
end

-- Lift a penetrating pad along the palm normal. A pad beyond the side of a
-- cylindrical limb stays in place, even if it is behind the tangent plane.
-- Filter only the displayed contact, in the NPC's translating frame. The
-- solved point, velocities and the native physics handle still use the raw pose.
function Core.contact_display(point,n,origin,previous,dt)
    local local_point=Core.relative(point,origin)
    if not previous or dt<=0 or dt>.08 or Core.distance(previous,local_point)>10 then return point,local_point end
    local delta=Core.relative(previous,local_point)
    local along=delta.x*n.x+delta.y*n.y+delta.z*n.z
    if along<0 then delta.x=delta.x-along*n.x;delta.y=delta.y-along*n.y;delta.z=delta.z-along*n.z end
    local length=math.sqrt(delta.x^2+delta.y^2+delta.z^2)
    local k=math.min(math.exp(-34*dt),1/math.max(.001,length))
    local dx,dy,dz=k*delta.x,k*delta.y,k*delta.z
    return {x=point.x+dx,y=point.y+dy,z=point.z+dz},{x=local_point.x+dx,y=local_point.y+dy,z=local_point.z+dz}
end
function Core.npc_pad_lift(p,n,point,center,axis,radius,pad)
    local x,y,z=p.x-point.x,p.y-point.y,p.z-point.z
    if not radius then return math.max(0,.85-x*n.x-y*n.y-z*n.z) end
    x,y,z=p.x-center.x,p.y-center.y,p.z-center.z
    local u=x*axis.x+y*axis.y+z*axis.z
    x,y,z=x-u*axis.x,y-u*axis.y,z-u*axis.z
    local w=n.x*axis.x+n.y*axis.y+n.z*axis.z
    local nx,ny,nz=n.x-w*axis.x,n.y-w*axis.y,n.z-w*axis.z
    local a=nx*nx+ny*ny+nz*nz
    local c=x*x+y*y+z*z-(radius+(pad or .85))^2
    if c>=0 or a<.05 then return 0 end
    local b=x*nx+y*ny+z*nz
    return (math.sqrt(b*b-a*c)-b)/a
end
-- Return how far the hand must move along the outward normal for the pads of
-- this finger to clear the surface. Positions and sweep radius are world cm.
function Core.finger_clearance(from,tip,mid,distal,t,n,point,radius,penetration)
    t=math.max(0,math.min(1,t))
    local cx,cy,cz=from.x+(tip.x-from.x)*t,from.y+(tip.y-from.y)*t,from.z+(tip.z-from.z)*t
    local plane=cx*n.x+cy*n.y+cz*n.z-radius
    if point then
        local x,y,z=point.x-cx,point.y-cy,point.z-cz
        if x*x+y*y+z*z<=(radius+1.8)^2 then plane=point.x*n.x+point.y*n.y+point.z*n.z end
    end
    if t<.001 and penetration and penetration>0 then
        plane=math.max(plane,cx*n.x+cy*n.y+cz*n.z-radius+math.min(penetration,10))
    end
    local need=math.max(plane+.88-tip.x*n.x-tip.y*n.y-tip.z*n.z,
        plane+.82-distal.x*n.x-distal.y*n.y-distal.z*n.z,
        plane+.86-mid.x*n.x-mid.y*n.y-mid.z*n.z)
    return math.max(0,math.min(11,need)),plane
end
function Core.finger_support(contacts,prev,dt)
    if #contacts==0 then
        if not prev then return nil end
        local k=math.exp(-math.min(dt,.1)*29)
        if (prev.x*prev.x+prev.y*prev.y+prev.z*prev.z)*k*k<.0025 then return nil end
        return {x=prev.x*k,y=prev.y*k,z=prev.z*k}
    end
    local x,y,z=0,0,0
    for pass=1,3 do
        for _,c in ipairs(contacts) do
            local n=c.normal
            local add=math.max(0,c.need-(x*n.x+y*n.y+z*n.z))
            x=x+add*n.x;y=y+add*n.y;z=z+add*n.z
        end
    end
    local scale=12/math.max(12,math.sqrt(x*x+y*y+z*z))
    if x*x+y*y+z*z<.0004 then return nil end
    return {x=x*scale,y=y*scale,z=z*scale}
end
function Core.walk_axes(x,y,yaw)
    x=x/32767;y=y/32767
    local length=math.sqrt(x*x+y*y)
    if length<=.2 then return {x=0,y=0,z=0,amount=0} end
    local amount=math.min(1,(length-.2)/.8)
    x=x/length;y=y/length
    local angle=math.rad(yaw)
    return {x=y*math.cos(angle)-x*math.sin(angle),y=y*math.sin(angle)+x*math.cos(angle),z=0,amount=amount}
end
function Core.attack_mask(direction)
    return ({['справа налево']=16384,['слева направо']=8192,
        ['сверху вниз']=4096,['снизу вверх']=32768})[direction]
end
function Core.swing_hit(s,key)
    if not s.active or not key or s.seen[key] then return false end
    s.seen[key]=true
    return true
end
function Core.direct_attack_tag(direction)
    return ({['справа налево']='Combat.Attack.Right',['слева направо']='Combat.Attack.Left',
        ['сверху вниз']='Combat.Attack.Top',['снизу вверх']='Combat.Attack.Bottom'})[direction]
end
function Core.direct_source_tag(source,target,yaw)
    local dx,dy=source.x-target.x,source.y-target.y
    if dx*dx+dy*dy<1 then return nil end
    local r=math.rad(yaw)
    local front=dx*math.cos(r)+dy*math.sin(r)
    local right=-dx*math.sin(r)+dy*math.cos(r)
    if math.abs(front)>=math.abs(right) then return front>=0 and 'Combat.Direction.Front' or 'Combat.Direction.Back' end
    return right>=0 and 'Combat.Direction.Right' or 'Combat.Direction.Left'
end

-- Pure input routing: no engine objects on the XInput thread.
function Core.dialogue_packet(g, latch)
    local y=g.sThumbRY or 0
    local direction=0
    if y>18000 then direction=1 elseif y< -18000 then direction=2 end
    if math.abs(y)<11000 then latch.direction=0 end
    if direction~=0 then latch.direction=direction end
    g.sThumbLX=0;g.sThumbLY=0;g.sThumbRX=0;g.sThumbRY=0
    local mask=latch.direction or 0
    if mask~=0 and math.floor(g.wButtons/mask)%2==0 then g.wButtons=g.wButtons+mask end
    -- A is already XInput A (4096); preserve it for the game's UI.
end

function Core.weapon_click(g,input,vr,world)
    local buttons=g.wButtons
    local down=math.floor(buttons/128)%2==1
    if vr and down and world and not input.weapon_click_down and math.floor(buttons/64)%2==0 then
        input.weapon_toggle=3 -- explicit holster, including repeated presses while unarmed
    end
    if not world or not vr then input.weapon_toggle=nil end
    input.weapon_click_down=down
    if vr and world and down then g.wButtons=buttons-128 end
end
function Core.at_station(s)
    return s.station_candidate or s.crafting_menu or s.station_session~=nil
        or (s.action_pawn~=nil and s.action_pawn==s.session_pawn and s.station_input_tag)
        or (s.station_montage and s.station_montage:find('/actions/crafting/',1,true)~=nil) or false
end
function Core.station_mode(s,menu,dialogue)
    if not menu then return false end
    if dialogue or s.loading or s.downed_pawn or menu.overlay or menu.trading or menu.requested or (menu.close_grace or 0)>0 then return false end
    if menu.menu_kind then return menu.menu_kind=='crafting' end
    if menu.widget_menu then return menu.widget_kind=='crafting' end
    return not menu.blocking and Core.at_station(s)
end
function Core.social_hands(s,menu,dialogue)
    if Core.station_mode(s,menu,dialogue) then return 'station' end
    if Core.at_station(s) then return false end
    if not dialogue and not s.furniture_pawn then return false end
    if s.loading or s.downed_pawn or menu.overlay or menu.trading or menu.blocking or
        (menu.widget_menu and menu.widget_mounted~=false) or menu.requested or
        (menu.close_grace or 0)>0 then return false end
    if dialogue then return 'dialogue' end
    if s.furniture_pawn and not menu.blocking and not s.menu_active and s.native_hands~='pickup' then return 'furniture' end
    return false
end

-- Sample physical controls before crossbow, magic or the menu rewrites them.
-- A trigger that changed owner must be released before it can activate the new owner.
function Core.grip_transition(g,s,side,mask,changed,enabled,hand)
    local pressed=math.floor(g.wButtons/mask)%2==1
    local key='control_grip_'..side
    local gate='mute_grip_'..side
    if not pressed then s[gate]=nil
    elseif changed and s[key] and not (hand and (hand.actor or hand.menu_def)) then s[gate]=true end
    s[key]=pressed
    if enabled and pressed and s[gate] then g.wButtons=g.wButtons-mask end
end
function Core.map_pencil_input(g,s,map,active)
    local raw=g.bRightTrigger or 0
    if raw<45 then s.paper_rt_captured=nil end
    if map and active then
        local pressed=raw>90
        local stick=math.floor(g.wButtons/128)%2==1
        if pressed and not map.rt_down or stick and not map.stick_down then map.pen_toggle=true end
        if pressed then map.rt_down=true;s.paper_rt_captured=true
        elseif raw<45 then map.rt_down=false end
        map.stick_down=stick
        if stick then g.wButtons=g.wButtons-128 end
        s.weapon_toggle=nil
        g.bRightTrigger=0
    elseif s.paper_rt_captured then
        g.bRightTrigger=0
    end
end
function Core.play_controls(g,s,enabled,context,weapon,held_item,hands)
    local rt=(g.bRightTrigger or 0)>90
    local lt=(g.bLeftTrigger or 0)>90
    local y=math.floor(g.wButtons/32768)%2==1
    local b=math.floor(g.wButtons/16384)%2==1
    local changed=context~=s.control_context and s.control_context~=nil
    Core.grip_transition(g,s,'l',256,changed,enabled,hands and hands.l)
    Core.grip_transition(g,s,'r',512,changed,enabled,hands and hands.r)
    if changed or not enabled then
        s.weapon_toggle=nil;s.understood_pending=nil;s.pause_y=nil
        if rt and s.control_rt then s.mute_rt=true end
        if lt and s.control_lt then s.mute_lt=true end
        if y and s.control_y then s.mute_y=true end
        if b and s.control_b then s.mute_b=true end
    end
    if not rt then s.mute_rt=nil end
    if not lt then s.mute_lt=nil end
    if not y then s.mute_y=nil;s.pause_y=nil end
    if not b then s.mute_b=nil end
    if enabled then
        local world=context=='world'
        if world and y and not s.control_y and not weapon then s.pause_y=true end
        if world and y and s.pause_y and not s.mute_y and math.floor(g.wButtons/16)%2==0 then
            g.wButtons=g.wButtons+16 -- DT_Input_Generic.PauseMenu / Gamepad_Special_Right
        end
        -- Seated Gothic owns FaceButton_Top for its wait shortcut, including
        -- the held part of the press. A press carried across contexts stays muted.
        if y and (world or s.mute_y or context=='dialogue' or (context=='wheel' and s.furniture_pawn)) then
            g.wButtons=g.wButtons-32768
        end
        if b and s.mute_b then g.wButtons=g.wButtons-16384 end
        if context=='dialogue' and lt and not s.control_lt and not s.mute_lt then s.understood_pending=true end
        -- An empty-hand squeeze belongs to the index finger. Carry its release
        -- across equipping from the wheel so it cannot fire the newly drawn item.
        if world and rt and not held_item and (not weapon or weapon=='melee' or y) then s.mute_rt=true end
        if s.mute_lt or context=='dialogue' or context=='furniture' or context=='wheel' or
            (world and weapon~='crossbow') then g.bLeftTrigger=0 end
        if s.mute_rt or context=='dialogue' or context=='furniture' or context=='wheel' or
            (world and not held_item and (not weapon or weapon=='melee')) then g.bRightTrigger=0 end
    end
    s.control_rt=rt;s.control_lt=lt;s.control_y=y;s.control_b=b;s.control_context=context
end
function Core.vertical_stick(y,previous)
    if math.abs(y)<9000 then return 0,nil end
    local direction=y>22000 and 1 or (y< -22000 and -1 or 0)
    return direction~=0 and direction or previous,previous==0 and direction~=0 and direction or nil
end
-- Measure wrist travel in the tracking base. Locomotion and stick turns
-- must not add an impulse when the controller stays still.
function Core.throw_sample(history,point,base,dt)
    local origin={x=0,y=0,z=0,yaw=0}
    local local_point=Core.rebase_point(point,base,origin)
    local previous=history.point
    history.point=local_point
    if not previous or dt<=.001 or dt>.10 then history.steps={};return end
    local delta=Core.relative(local_point,previous)
    local distance=Core.distance(previous,local_point)
    if distance>95 or distance/dt>1500 then history.steps={};return end
    local steps=history.steps
    steps[#steps+1]={delta=delta,time=dt}
    local t,x,y,z=0,0,0,0
    for i=#steps,1,-1 do
        local step=steps[i]
        local span=math.min(step.time,.032-t)
        local fraction=span/step.time
        x=x+step.delta.x*fraction;y=y+step.delta.y*fraction;z=z+step.delta.z*fraction
        t=t+span
        if t>=.03199 then
            for j=1,i-1 do table.remove(steps,1) end
            break
        end
    end
    if t<.006 then return end
    local speed=math.sqrt(x*x+y*y+z*z)/t
    if speed<32 then return end
    local scale=math.min(1.12,900/speed)/t
    local yaw=math.rad(base and base.yaw or 0)
    local c,s=math.cos(yaw),math.sin(yaw)
    return {x=(x*c-y*s)*scale,y=(x*s+y*c)*scale,z=z*scale}
end
-- Keep one recent horizontal stroke for a release that arrives during its
-- follow-through. The instantaneous step vetoes a deliberate stop or reversal.
function Core.item_release_motion(m,measured,dt,yaw,blocked)
    local step=m.steps[#m.steps]
    local peak=m.release_peak
    local age=peak and peak.age+dt
    local angle=math.rad(yaw)
    local c,s=math.cos(angle),math.sin(angle)
    if blocked or not step or not measured then
        m.release_peak=nil
        return measured,blocked and 'contact' or 'current'
    end
    local dx,dy,dz=step.delta.x/step.time,step.delta.y/step.time,step.delta.z/step.time
    local vx,vy=measured.x*c+measured.y*s,measured.y*c-measured.x*s
    local planar=math.sqrt(vx*vx+vy*vy)
    local instant=math.sqrt(dx*dx+dy*dy)
    if instant*instant+dz*dz<22*22 then m.release_peak=nil;return nil,'stopped' end
    if peak then
        local along=(dx*peak.x+dy*peak.y)/peak.speed
        if age>.065 or along<=0 or along<instant*.65 or dz< -math.max(145,instant*1.5) then
            m.release_peak=nil;peak=nil
        end
    end
    if planar>=130 and instant>=planar*.8 and dx*vx+dy*vy>=.8*instant*planar and
        math.abs(dz)<instant and (not peak or planar>=peak.speed*.98) then
        m.release_peak={x=vx,y=vy,z=measured.z,speed=planar,age=0}
        return measured,'current'
    end
    if peak then
        peak.age=age
        local keep=1-.35*age/.065
        if planar<peak.speed*keep then
            -- Retain horizontal travel, with at most a level release when the
            -- recent stroke has already turned downward. Never amplify height.
            return {x=(peak.x*c-peak.y*s)*keep,y=(peak.x*s+peak.y*c)*keep,
                z=math.max(measured.z,math.min(0,peak.z))},'recent_stroke',age
        end
    end
    return measured,'current'
end
function Core.item_launch_scale(weight,strength)
    if not (type(weight)=='number' and weight>0 and weight<math.huge) then weight=.2 end
    if not (type(strength)=='number' and strength>=0 and strength<math.huge) then strength=10 end
    -- A lighter default toss, with a modest advantage for a heavier prop at
    -- equal hand speed, as requested. Both curves approach a finite limit.
    return (.50+.46*strength/(strength+70))*(.96+.21*weight/(weight+.8))
end
function Core.climb_delta(anchor,hand)
    local d=Core.relative(anchor,hand)
    local length=math.sqrt(d.x*d.x+d.y*d.y+d.z*d.z)
    if length>80 then return nil end
    local scale=length>12 and 12/length or 1
    return {x=d.x*scale,y=d.y*scale,z=d.z*scale}
end
-- Climbing follows tracking-space translation only. A rendered palm is not an
-- input: its collision correction and the pawn's camera offset create feedback.
function Core.climb_target(grab,raw)
    local d=Core.relative(grab.raw,raw)
    if d.x~=d.x or d.y~=d.y or d.z~=d.z or math.abs(d.x)>5 or math.abs(d.y)>5 or math.abs(d.z)>5 then return nil end
    local b=grab.basis
    return {x=grab.pawn.x+100*(b[1].x*d.x+b[2].x*d.y+b[3].x*d.z),
        y=grab.pawn.y+100*(b[1].y*d.x+b[2].y*d.y+b[3].y*d.z),
        z=grab.pawn.z+100*(b[1].z*d.x+b[2].z*d.y+b[3].z*d.z)}
end
function Core.climb_step(target,pawn,dt)
    local d=Core.relative(target,pawn)
    local length=math.sqrt(d.x*d.x+d.y*d.y+d.z*d.z)
    if length~=length or length>80 then return nil end
    if length<=.15 then return {x=0,y=0,z=0} end
    dt=math.max(0,math.min(.05,dt or 0))
    local amount=math.min((length-.15)*(1-math.exp(-35*dt)),450*dt)
    return {x=d.x*amount/length,y=d.y*amount/length,z=d.z*amount/length}
end
function Core.walk_camera_z(previous,target,dt)
    if not previous or math.abs(target-previous)>45 or dt<=0 or dt>.12 then return target end
    return previous+(target-previous)*(1-math.exp(-14*dt))
end
function Core.grounded_height(previous,target,dt)
    if not previous or math.abs(target-previous)>45 or dt<=0 or dt>.12 then return target end
    local delta=target-previous
    -- CharacterMovement adjusts floor distance on triangle seams. Keep sub-centimetre
    -- corrections out of the tracking origin while allowing real stairs and ramps.
    if math.abs(delta)<=.85 then return previous end
    return Core.walk_camera_z(previous,target-(delta>0 and .85 or -.85),dt)
end
-- Only bridge the discontinuity between the surface-eye and standing-capsule
-- camera bases. HMD tracking and the stereo offsets are applied afterwards.
function Core.shore_eye(body,pawn,frame,view,swimming,dt)
    local target=view.z
    local shore=body.shore_camera
    if shore and (shore.pawn~=pawn or shore.frame+1~=frame or dt<=0 or dt>.15
        or math.abs(target-shore.target)>220
        or (view.x-shore.x)^2+(view.y-shore.y)^2>220^2) then
        body.shore_camera=nil;shore=nil
    end
    if not shore then
        if not swimming then return end
        shore={pawn=pawn,z=target,water=true}
        body.shore_camera=shore
    elseif shore.water and not swimming then
        -- The movement mode may switch before the capsule regains standing height.
        shore.blending=true;shore.settle=.35
    end
    if shore.blending then
        local delta=target-shore.z
        local step=math.min(math.abs(delta)*(1-math.exp(-9*dt)),200*dt)
        view.z=shore.z+(delta<0 and -step or step)
        shore.settle=math.max(0,(shore.settle or 0)-dt)
        if math.abs(target-view.z)<.15 then
            view.z=target;shore.blending=shore.settle>0
        end
    end
    if not swimming and not shore.blending then body.shore_camera=nil;return end
    shore.frame=frame;shore.water=swimming;shore.x=view.x;shore.y=view.y
    shore.z=view.z;shore.target=target
end
-- UPicksData_Human and weapon-specific standing/crouched variants use
-- PickUp_{Down,Front,Up}_{L,R}; drawing straight from the ground uses PickAndEquip.
function Core.native_pick_side(montage)
    local direction,side=montage:match('_pickup_(%a+)_([lr])_montage')
    if not side then direction,side=montage:match('_pickandequip_(%a+)_([lr])_montage') end
    if direction=='down' or direction=='front' or direction=='up' then return side end
end
function Core.montage_hand_action(montage)
    if montage:find('man_waterpipe_pose0',1,true) then return 'waterpipe' end
    if Core.native_pick_side(montage) or montage:find('man_takeuriziel_montage',1,true)
        or montage:find('man_deactivatefocusbarrier_02_montage',1,true) then return 'pickup' end
    if montage:find('/living/cook/',1,true) or montage:find('/crafting/coocking/',1,true) then return 'cooking' end
    if montage:find('_interact_openlockedchest',1,true) or montage:find('_openchest',1,true) then return 'chest' end
end
-- Distances are from the tracked wrist to the mouth, in Unreal centimetres.
-- A separate rearm radius prevents reusing a stack while the hand stays at the face.
function Core.mouth_zone(distance,id)
    if id and id:match('^ItMi_Joint') then return distance<15,distance>23 end
    return distance<22,distance>29
end
function Core.context_pose(name,drop,sideways,speed,crouched,falling,walking,furniture,grounded_stance)
    if furniture then return true end
    name=(name or ''):lower()
    for _,key in ipairs({'interactiveobjects','knockdown','knock_down','getup','get_up','ragdoll','sleep','sitdown','sitting','standup','cooking','cauldron','frying','bed_'}) do
        if name:find(key,1,true) then return true end
    end
    -- On a live, grounded character an offset head can just be a combat stance.
    if crouched or grounded_stance then return false end
    if name:find('sprint',1,true) or name:find('jog',1,true) or name:find('crouch',1,true) or name:find('sneak',1,true) then return false end
    if falling and drop>80 then return true end
    if walking or speed>=8 then return false end
    return drop>24 or sideways>40
end
function Core.magic_packet(g,key,ready)
    local value=g.bRightTrigger
    g.bRightTrigger=0
    if not ready then return end
    if key=='Gamepad_RightTrigger' or key=='Gamepad_RightTriggerAxis' then g.bRightTrigger=value
    elseif key=='Gamepad_LeftTrigger' or key=='Gamepad_LeftTriggerAxis' then g.bLeftTrigger=value
    else
        local mask=({Gamepad_FaceButton_Bottom=4096,Gamepad_FaceButton_Right=8192,Gamepad_FaceButton_Left=16384,Gamepad_FaceButton_Top=32768,Gamepad_LeftShoulder=256,Gamepad_RightShoulder=512})[key]
        if mask and value>90 and math.floor(g.wButtons/mask)%2==0 then g.wButtons=g.wButtons+mask end
    end
end
-- Death moves only the tracking origin. Keep the previous base yaw so UEVR
-- continues to apply the player's actual head orientation and room-scale motion.
function Core.death_camera_goal(start,native,heading)
    local angle=math.rad(heading)
    local bx,by=-math.cos(angle),-math.sin(angle)
    if native then
        local x,y,z=native.x-start.x,native.y-start.y,native.z-start.z
        local distance=math.sqrt(x*x+y*y+z*z)
        if distance>=45 and distance<500 and (x*bx+y*by)/distance>.55 then
            local k=math.min(1,145/distance)
            return {x=start.x+x*k,y=start.y+y*k,z=start.z+math.max(-32,math.min(30,z*k))}
        end
    end
    return {x=start.x+bx*135,y=start.y+by*135,z=start.z-14}
end
function Core.death_camera_step(camera,dt)
    camera.elapsed=math.min(1.2,camera.elapsed+math.min(.06,math.max(0,dt)))
    local t=camera.elapsed/1.2
    local f=t*t*(3-2*t)
    local a,b=camera.start,camera.goal
    return {x=a.x+(b.x-a.x)*f,y=a.y+(b.y-a.y)*f,z=a.z+(b.z-a.z)*f,yaw=a.yaw}
end
function Core.note_death_phase(d,phase,tick)
    if not d or not d.confirmed or not json then return end
    local trace=d.trace
    if not trace then
        trace={started=os.clock(),events={},seen={}}
        d.trace=trace
    end
    if trace.seen[phase] then return end
    trace.seen[phase]=true
    trace.events[#trace.events+1]={phase=phase,tick=tick,seconds=os.clock()-trace.started}
    pcall(json.dump_file,'gothic_vr_death_transition.json',{version='0.3.359',events=trace.events},2)
end
if not uevr then return Core end -- возможность проверки вне игры

local function error_trace(err)
    if type(debug)=='table' and type(debug.traceback)=='function' then
        return debug.traceback(tostring(err),2)
    end
    return tostring(err)
end

local cb,vr = uevr.sdk.callbacks,uevr.params.vr
local cfg = {distant_fires=true,compact_arms=false,enabled=false,hide_body=true,player_view=true,height=5,forward=8,threshold=1.5,
    vr_walk=false,smooth_turn=false,body_turn_limit=65,stable_body=false,right_arm_model=false,right_arm_preview=false,arm_model=false,arm_preview=false,hands=false,real_hands=false,clone_test=false,clone_poseable=false,clone_follow=false,clone_pose=false,wrist_test=false,align_wrist=false,full_size=false,hand_only=false,live_pose=true,lock_grip=true,hx=-73,hy=-134.125,hz=10,right_hand=false,rhx=-31.375,rhy=-88.250,rhz=-21.375,show_body=false,attack_on_contact=false,blade_contact=false,swing_min_speed=1.8,blade_markers=false,blade_base=10,blade_tip=82.942,weapon=false,weapon_left=false,wx=2.500,wy=-2.813,wz=1.562,rx=18.125,ry=-6.750,rz=18.000}
local state = {message='Загрузите сохранение',left=0,right=0,draw=0,swings=0}
if cb.on_lua_event then state.read_fingers=require('gothic_finger_input').new(cb,os.clock) end
local walk_input={x=0,y=0,age=1,status="VR-ходьба выключена"}
local smooth_turn={axis=0,age=1}
local dialogue_input={active=false,direction=0,status='Диалог: ожидание',elapsed=0}
local rendered_base=nil
local sampled_base=nil
local snapshot=nil
local previous=nil
local cooldown=0
local report_requested=false
local font=nil
local font_attempted=false
local last_error=nil
UEVR_UObjectHook.activate()

local api_probe_done=false
local function probe_mesh_api(pawn)
    if api_probe_done then return end
    api_probe_done=true
    local report={version='0.3.297',classes={}}
    local methods={'SetSkeletalMesh','SetSkeletalMeshAsset','SetSkinnedAssetAndUpdate',
        'GetSkeletalMeshAsset','SetAnimationMode','SetComponentTickEnabled','SetLeaderPoseComponent'}
    for _,path in ipairs({'Class /Script/Engine.SkeletalMeshComponent','Class /Script/Engine.SkinnedMeshComponent',
        'Class /Script/Engine.PoseableMeshComponent'}) do
        local entry={path=path,methods={}}
        report.classes[#report.classes+1]=entry
        local ok,err=pcall(function()
            local cls=uevr.api:find_uobject(path)
            entry.found=cls~=nil
            if cls then
                for _,name in ipairs(methods) do
                    local read_ok,fn=pcall(function() return cls:find_function(name) end)
                    if read_ok then entry.methods[name]=fn~=nil
                    else entry.methods[name]='Ошибка чтения: '..tostring(fn) end
                end
            end
        end)
        if not ok then entry.error=tostring(err) end
    end
    local ok,result=pcall(function() return json.dump_file('gothic_mesh_api.json',report,4) end)
    state.api_probe=ok and result==true and 'Список методов записан: data/gothic_mesh_api.json'
        or 'Не удалось записать список методов: '..tostring(result)
end

-- Собственные компоненты: оригинальное оружие не перемещаем, физику боя не меняем.
-- Удаление компонента удаляет и его привязку UObjectHook при уничтожении UObject.
local rig={owned={},actors={},anchors={},pawn=nil,hands={},weapon=nil,source=nil,originals={},
    status='VR-объекты выключены',blocked=false}
local function live(obj) return obj and UEVR_UObjectHook.exists(obj) end
local function diagnostic_read(fn)
    local ok,result=pcall(fn)
    if ok then return result end
    return 'недоступно: '..tostring(result)
end
local function diagnostic_vec(v)
    return {x=v.X or v.x,y=v.Y or v.y,z=v.Z or v.z}
end
local function save_rig_diagnostic()
    if not state.verbose_diagnostics then return end
    if not cfg.hands and not cfg.real_hands and not cfg.clone_test and not cfg.weapon then return end
    if (state.ticks or 0)%120~=0 then return end
    local report={version='0.3.297',tick=state.ticks,status=rig.status,blocked=rig.blocked,
        enabled=cfg.enabled,cubes=cfg.hands,hands=cfg.real_hands,
        left_index=vr.get_left_controller_index(),right_index=vr.get_right_controller_index(),
        hook_disabled=diagnostic_read(function() return UEVR_UObjectHook.is_disabled() end),objects={}}
    report.using_controllers=diagnostic_read(function() return vr.is_using_controllers() end)
    if rig.clone then
        if rig.hand_driver then report.hand_angles={x=cfg.hx,y=cfg.hy,z=cfg.hz} end
        if rig.right_driver then report.right_hand=rig.right_driver.report end
        report.pose_sample=rig.pose_sample
        report.clone={alive=not not live(rig.clone),kind=rig.clone_kind,follow=rig.clone_follow,
            location=diagnostic_read(function() return diagnostic_vec(rig.clone:K2_GetComponentLocation()) end),
            name=diagnostic_read(function() return rig.clone:get_full_name() end)}
    end
    for hand,obj in pairs(rig.hands) do
        local owner=rig.owned[obj]
        report.objects[#report.objects+1]={hand=hand,alive=not not live(obj),
            name=diagnostic_read(function() return obj:get_full_name() end),
            visible=diagnostic_read(function() return obj.bVisible end),
            hidden=diagnostic_read(function() return obj.bHiddenInGame end),
            owner_no_see=diagnostic_read(function() return obj.bOwnerNoSee end),
            location=diagnostic_read(function() return diagnostic_vec(obj:K2_GetComponentLocation()) end),
            scale=diagnostic_read(function() return diagnostic_vec(obj:K2_GetComponentScale()) end),
            owner_location=diagnostic_read(function() return diagnostic_vec(owner:K2_GetActorLocation()) end),
            owner_hidden=diagnostic_read(function() return owner.bHidden end)}
    end
    if live(rig.weapon) then
        report.weapon={
            name=diagnostic_read(function() return rig.weapon:get_full_name() end),
            source=diagnostic_read(function() return rig.source:get_full_name() end),
            asset=diagnostic_read(function() return rig.asset:get_full_name() end),
            scale=diagnostic_read(function() return diagnostic_vec(rig.weapon:K2_GetComponentScale()) end),
            local_bounds=diagnostic_read(function()
                local bounds=rig.asset:GetBounds()
                return {origin=diagnostic_vec(bounds.Origin),extent=diagnostic_vec(bounds.BoxExtent),
                    radius=bounds.SphereRadius}
            end),
            bounding_box=diagnostic_read(function()
                local box=rig.asset:GetBoundingBox()
                return {min=diagnostic_vec(box.Min),max=diagnostic_vec(box.Max)}
            end),
            sockets=diagnostic_read(function()
                local result={}
                for _,name in ipairs(rig.weapon:GetAllSocketNames() or {}) do
                    result[#result+1]={name=name:to_string(),
                        local_position=diagnostic_vec(rig.weapon:GetSocketTransform(name,1).Translation),
                        world_position=diagnostic_vec(rig.weapon:GetSocketLocation(name))}
                end
                return result
            end)}
    end
    if snapshot then report.camera={x=snapshot.x,y=snapshot.y,z=snapshot.z} end
    local ok,result=pcall(function() return json.dump_file('gothic_vr_rig_status.json',report,4) end)
    state.diagnostic=ok and result==true and 'Снимок VR-объектов записан' or 'Снимок не записан: '..tostring(result)
end
local function vec(x,y,z)
    local v=UEVR_Vector3f.new();v.x,v.y,v.z=x,y,z;return v
end
-- Unreal FVector и трекинговый UEVR_Vector3f — разные типы аргументов.
local vector_struct=nil
local function engine_vec(x,y,z)
    vector_struct=vector_struct or uevr.api:find_uobject('ScriptStruct /Script/CoreUObject.Vector')
    if not vector_struct then error('Не найден тип Unreal FVector') end
    local v=StructObject.new(vector_struct)
    v.X,v.Y,v.Z=x,y,z
    return v
end
-- Cache names by component AND mesh asset; never keep animated transforms here.
local skeleton_cache=setmetatable({}, {__mode='k'})
local mesh_frame={}
local function bone_named(mesh,name)
    local asset=mesh.SkeletalMesh
    local entry=skeleton_cache[mesh]
    if not entry or entry.asset~=asset then
        local names={}
        for i=0,mesh:GetNumBones()-1 do
            local bone=mesh:GetBoneName(i);names[bone:to_string()]=bone
        end
        entry={asset=asset,names=names};skeleton_cache[mesh]=entry
    end
    return entry.names[name]
end
local function character_mesh(pawn)
    -- Most outfits keep the same primary body across thousands of frames.
    -- Alternate modular bodies retain the per-tick component search.
    if mesh_frame.pawn==pawn and live(mesh_frame.mesh) then
        if mesh_frame.tick==state.ticks then return mesh_frame.mesh end
        if mesh_frame.primary and pawn.Mesh==mesh_frame.mesh and mesh_frame.mesh.SkeletalMesh==mesh_frame.asset
            and state.ticks<(mesh_frame.rescan or 0) then
            mesh_frame.tick=state.ticks
            return mesh_frame.mesh
        end
    end
    local cls=uevr.api:find_uobject('Class /Script/Engine.SkeletalMeshComponent')
    for _,mesh in ipairs(pawn:K2_GetComponentsByClass(cls)) do
        if not rig.owned[mesh] and mesh:GetNumBones()>0 and bone_named(mesh,'hand_l') and bone_named(mesh,'hand_r') then
            mesh_frame={pawn=pawn,tick=state.ticks,mesh=mesh,asset=mesh.SkeletalMesh,
                primary=mesh==pawn.Mesh and live(mesh.SkeletalMesh),rescan=state.ticks+15};return mesh
        end
    end
    error('Не найдена модель героя с обеими кистями')
end
local function destroy_visual(obj)
    if not obj then return end
    local owner=rig.owned[obj]
    if live(obj) then
        obj:SetVisibility(false,false)
        obj:K2_DestroyComponent(rig.owned[obj])
    end
    rig.owned[obj]=nil
    rig.anchors[obj]=nil
    if owner and rig.actors[owner] then
        if live(owner) then owner:K2_DestroyActor() end
        rig.actors[owner]=nil
    end
end
local function clear_blade_markers()
    for _,obj in ipairs(rig.blade_markers or {}) do destroy_visual(obj) end
    rig.blade_markers=nil
end
local function clear_weapon()
    rig.lodge=nil
    rig.guard_profile=nil;rig.enemy_blades=nil
    rig.support_handle=nil;rig.support_hold=nil;rig.support_item=nil
    rig.crossbow_model=nil;rig.crossbow_fitted=nil;rig.crossbow_string_weight=nil
    rig.equipped_torch=nil
    if rig.parked_arrow then
        local parked=rig.parked_arrow;rig.parked_arrow=nil
        if live(parked.mesh) then parked.mesh:SetHiddenInGame(parked.hidden,false) end
    end
    if rig.quiver_arrow then
        local preview=rig.quiver_arrow
        rig.quiver_arrow=nil
        if live(preview.node) then preview.node:K2_DestroyComponent(preview.owner) end
    end
    if rig.weapon or rig.source then rig.refresh_body_attachments=true end
    rig.weapon_grip=nil;rig.weapon_grip_fit=nil;rig.weapon_grip_due=nil;rig.arrow_carry_grip=nil
    if rig.weapon_anim_source and live(rig.weapon_anim_source) then
        pcall(function() rig.weapon_anim_source.VisibilityBasedAnimTickOption=rig.weapon_anim_tick end)
    end
    rig.bow_pose=nil;rig.bow_morph=nil;rig.bow_nock=nil;rig.bow_string_socket=nil
    rig.weapon_anim_source=nil;rig.weapon_anim_tick=nil;rig.scroll_fitted=nil;rig.scroll_due=nil
    destroy_visual(rig.stopped_weapon);rig.stopped_weapon=nil;rig.wall_pose=nil;rig.wall_points=nil;rig.wall_hand=nil;rig.wall_desired=nil;rig.wall_active=false;rig.clash_actor=nil
    clear_blade_markers()
    destroy_visual(rig.weapon);rig.weapon=nil;rig.source=nil;rig.asset=nil
    local owner=rig.weapon_owner
    if owner and rig.actors[owner] then if live(owner) then owner:K2_DestroyActor() end;rig.actors[owner]=nil end
    rig.weapon_owner=nil
    for obj,original in pairs(rig.originals) do
        if live(obj) then obj:SetHiddenInGame(original,false) end
        rig.originals[obj]=nil
    end
end
local restore_body_attachments=function() end
local function clear_rig()
    rig.drawn_definition=nil;rig.drawn_name=nil;rig.drawn_crossbow=nil
    rig.drawn_melee=nil;rig.drawn_melee_class=nil
    if state.station_session and Core.stop_station_tools then Core.stop_station_tools(false) end
    restore_body_attachments()
    clear_weapon()
    for obj in pairs(rig.owned) do destroy_visual(obj) end
    for actor in pairs(rig.actors) do
        if live(actor) then actor:K2_DestroyActor() end
        rig.actors[actor]=nil
    end
    rig.right_driver=nil;rig.hand_driver=nil;rig.hands={};rig.pawn=nil;rig.clone=nil
end
local function bind_visual(obj,hand)
    local motion=UEVR_UObjectHook.get_or_add_motion_controller_state(rig.anchors[obj] or obj)
    if not motion then error('UEVR не создал привязку контроллера') end
    motion:set_hand(hand)
    -- Для собственных копий не откатываем transform между кадрами:
    -- прежнее положение может попасть в расчёт видимости/bounds.
    -- Это не запись профиля: копия удаляется обычным clear_rig/reset.
    motion:set_permanent(true)
    return motion
end
local training={status='Тестовая цель не создана'}
local function training_class(name)
    for _,package in ipairs({'Angelscript','G1R','Gothic','Alkimia'}) do
        local cls=uevr.api:find_uobject('Class /Script/'..package..'.'..name)
        if cls then return cls end
    end
    local classes=assert(uevr.api:find_uobject('Class /Script/CoreUObject.Class'),'Нет списка классов')
    for _,cls in ipairs(classes:get_objects_matching(false)) do
        local path=cls:get_full_name()
        if path:sub(-#name-1)=='.'..name then return cls end
    end
    error('Не найден класс '..name)
end
local function training_report(err)
    training.status=err and ('Ошибка тестовой цели: '..tostring(err)) or training.status
    pcall(json.dump_file,'gothic_vr_training.json',{version='0.3.297',status=training.status,
        inspection=training.inspection,attempted=training.attempted,candidates=training.candidates,classes=training.classes,spawn_result=training.result,
        actor=live(training.actor) and training.actor:get_full_name() or nil},4)
end
local function probe_training()
    local report={version='0.3.297',functions={}}
    local ok,err=pcall(function()
        local helper=training_class('CheatModeHelper')
        report.helper=helper:get_full_name()
        for _,name in ipairs({'SpawnNPC','GetAllSpawnableCharacters'}) do
            local fn=helper:find_function(name)
            local entry={name=name,found=fn~=nil,parameters={}}
            report.functions[#report.functions+1]=entry
            if fn then
                local property=fn:get_child_properties()
                local count=0
                while property and count<40 do
                    entry.parameters[#entry.parameters+1]={name=property:get_fname():to_string(),type=property:get_class():get_name()}
                    property=property:get_next();count=count+1
                end
            end
        end
    end)
    if not ok then report.error=tostring(err) end
    local saved,result=pcall(json.dump_file,'gothic_vr_training_api.json',report,4)
    training.status=ok and saved and result~=false and 'Отчёт API тестовой цели записан' or 'Ошибка диагностики тестовой цели'
end
local function create_training(pawn)
    if training.attempted then error('Создание уже запрошено; сначала удалите цель или загрузите сохранение') end
    local helper=training_class('CheatModeHelper')
    local definition=training_class('SpawnAIAgentDefinition_AITestDummy')
    local routine=training_class('DailyRoutine_AITestDummy')
    training.classes={helper:get_full_name(),definition:get_full_name(),routine:get_full_name()}
    assert(helper:find_function('SpawnNPC'),'SpawnNPC недоступна через UEVR')
    local characters=assert(uevr.api:find_uobject('Class /Script/Engine.Character'))
    local before={}
    for _,actor in ipairs(characters:get_objects_matching(false)) do before[actor:get_full_name()]=true end
    local location=diagnostic_vec(pawn:K2_GetActorLocation())
    local rotation=pawn:K2_GetActorRotation()
    local yaw=math.rad(rotation.Yaw)
    local point=engine_vec(location.x+math.cos(yaw)*200,location.y+math.sin(yaw)*200,location.z)
    rotation.Pitch=0;rotation.Roll=0;rotation.Yaw=rotation.Yaw+180
    local km=uevr.api:find_uobject('Class /Script/Engine.KismetMathLibrary'):get_class_default_object()
    local transform=km:MakeTransform(point,rotation,engine_vec(1,1,1))
    training.attempted=true
    local result=helper:get_class_default_object():SpawnNPC(pawn,'GothicVR_Training',definition,routine,transform)
    training.result=tostring(result)
    local found={}
    for _,actor in ipairs(characters:get_objects_matching(false)) do
        if live(actor) and actor~=pawn and not before[actor:get_full_name()] then found[#found+1]=actor end
    end
    if #found==1 then
        training.actor=found[1];training.status='Тестовая цель создана; проверьте поведение'
    else training.status='Запрос создания отправлен; новых персонажей: '..#found end
    training_report()
end
local function recover_training()
    local characters=assert(uevr.api:find_uobject('Class /Script/Engine.Character'))
    local matches={};training.candidates={}
    local pawn=uevr.api:get_local_pawn(0)
    for _,actor in ipairs(characters:get_objects_matching(false)) do
        if live(actor) and actor~=pawn then
            local path=actor:get_full_name()
            if path:find('GothicVR_Training',1,true) then matches[#matches+1]=actor end
            if path:find('GothicVR',1,true) or path:find('Dummy',1,true) then
                training.candidates[#training.candidates+1]=path
            end
        end
    end
    assert(#matches==1,'По уникальному имени найдено целей: '..#matches..'; см. отчёт')
    training.actor=matches[1]
    return training.actor
end
local function enable_training_reactions(read_only)
    local actor=recover_training()
    assert(actor~=uevr.api:get_local_pawn(0) and actor:get_full_name():find('Character_AITestDummy-GothicVR_Training',1,true),'Нужен созданный тренировочный NPC')
    local report={version='0.3.297',actor=actor:get_full_name(),stage='inspect'}
    local function save()
        local ok,result=pcall(json.dump_file,'gothic_vr_training_reactions.json',report,4)
        assert(ok and result~=false,'Не удалось сохранить отчёт реакций')
    end
    save()
    local gas=assert(uevr.api:find_uobject('Class /Script/G1R.GothicGASLibrary')):get_class_default_object()
    local asc=assert(gas:GetAbilitySystemComponent(actor),'Нет ASC тестовой цели')
    local armor
    report.class_lookup={}
    for _,path in ipairs({'Class /Script/G1R.AttributeSet_Armor',
        'ASClass /Script/Angelscript.AttributeSet_Armor','Class /Script/Angelscript.AttributeSet_Armor'}) do
        local found=uevr.api:find_uobject(path)
        report.class_lookup[#report.class_lookup+1]={path=path,found=found~=nil}
        if found then armor=found;report.armor_class=found:get_full_name();break end
    end
    save()
    assert(armor,'Нет AttributeSet_Armor; точечные пути записаны в отчёт')
    local function validate(name,expected)
        local fn=assert(asc:get_class():find_function(name),'Нет '..name)
        local prop=fn:get_child_properties();local params={}
        while prop and #params<12 do
            params[#params+1]={name=prop:get_fname():to_string(),type=prop:get_class():get_name()};prop=prop:get_next()
        end
        report[name]=params;save()
        assert(not prop and #params==#expected,'Сигнатура '..name..' отличается')
        for i,item in ipairs(expected) do assert(params[i].name==item[1] and params[i].type==item[2],'Параметр '..name..' отличается') end
    end
    validate('GetAttributeCurrentValue',{{'AttributeSetClass','ClassProperty'},{'AttributeName','NameProperty'},{'DefaultValue','FloatProperty'},{'ReturnValue','FloatProperty'}})
    validate('TrySetAttributeBaseValue',{{'AttributeSetClass','ClassProperty'},{'AttributeName','NameProperty'},{'NewBaseValue','FloatProperty'},{'ReturnValue','BoolProperty'}})
    validate('GetAttributeBaseValue',{{'AttributeSetClass','ClassProperty'},{'AttributeName','NameProperty'},{'DefaultValue','FloatProperty'},{'ReturnValue','FloatProperty'}})
    local strings=uevr.api:find_uobject('Class /Script/Engine.KismetStringLibrary'):get_class_default_object()
    local max_name=strings:Conv_StringToName('MaxSuperArmor')
    local cur_name=strings:Conv_StringToName('SuperArmor')
    local old_max=asc:GetAttributeBaseValue(armor,max_name,-1)
    local old_cur=asc:GetAttributeBaseValue(armor,cur_name,-1)
    assert(old_max>=0 and old_cur>=0,'Атрибут устойчивости отсутствует')
    report.before={max=old_max,current=old_cur}
    report.current={max=asc:GetAttributeCurrentValue(armor,max_name,-1),current=asc:GetAttributeCurrentValue(armor,cur_name,-1)}
    report.read_only=not not read_only
    if read_only then
        report.stage='inspected';save()
        training.status='Устойчивость цели прочитана; значения не менялись';training_report();return
    end
    report.stage='before_set';save()
    local ok,err=pcall(function()
        assert(asc:TrySetAttributeBaseValue(armor,max_name,1),'Не изменён MaxSuperArmor')
        assert(asc:TrySetAttributeBaseValue(armor,cur_name,1),'Не изменён SuperArmor')
        report.after={max=asc:GetAttributeCurrentValue(armor,max_name,-1),current=asc:GetAttributeCurrentValue(armor,cur_name,-1)}
        assert(math.abs(report.after.max-1)<.01 and math.abs(report.after.current-1)<.01,'Текущая устойчивость отличается от заданной')
    end)
    if not ok then
        local restored,restore_err=pcall(function()
            assert(asc:TrySetAttributeBaseValue(armor,max_name,old_max))
            assert(asc:TrySetAttributeBaseValue(armor,cur_name,old_cur))
        end)
        report.restored=restored;report.restore_error=not restored and tostring(restore_err) or nil
        report.error=tostring(err);report.stage='failed';save();error(err)
    end
    report.stage='finished';save()
    training.status='Устойчивость цели снижена; проверьте реакции на удары'
    training_report()
end

local function remove_training()
    local actor=live(training.actor) and training.actor or recover_training()
    assert(actor~=uevr.api:get_local_pawn(0),'Удаление героя запрещено')
    local character_state=assert(actor.PlayerState,'Нет PlayerState тестовой цели')
    training.inspection={state=character_state:get_full_name(),class=character_state:get_class():get_full_name(),properties={}}
    local cls=character_state:get_class()
    local depth=0
    while cls and depth<12 do
        local prop=cls:get_child_properties()
        local count=0
        while prop and count<150 do
            training.inspection.properties[#training.inspection.properties+1]={name=prop:get_fname():to_string(),type=prop:get_class():get_name()}
            prop=prop:get_next();count=count+1
        end
        cls=cls:get_super_struct();depth=depth+1
    end
    training_report()
    local npc=character_state.NPCState
    local npc_class=training_class('GothicNPCState')
    if not npc and character_state:is_a(npc_class) then npc=character_state end
    assert(live(npc) and npc:is_a(npc_class),'Не подтверждено состояние NPC; диагностика записана')
    local fn=assert(npc:get_class():find_function('RemoveFromWorld'),'RemoveFromWorld недоступна; диагностика записана')
    training.inspection.remove_parameters={}
    local prop=fn:get_child_properties()
    while prop do
        local name=prop:get_fname():to_string()
        training.inspection.remove_parameters[#training.inspection.remove_parameters+1]={name=name,type=prop:get_class():get_name()}
        prop=prop:get_next()
    end
    training_report()
    for _,param in ipairs(training.inspection.remove_parameters) do
        assert(param.name=='ReturnValue','RemoveFromWorld требует параметры; см. отчёт')
    end
    training.removing=actor
    npc:RemoveFromWorld()
    training.status='Удаление запрошено; проверяем исчезновение цели'
    training_report()
end
local function check_training_removal()
    if training.removing and not live(training.removing) then
        training.actor=nil;training.removing=nil;training.attempted=nil
        training.status='Тестовая цель удалена';training_report()
    end
end
local function new_visual(pawn,kind,asset,hand,defer_activation,world_location,is_weapon)
    local cls=uevr.api:find_uobject('Class /Script/'..(kind=='WidgetComponent' and 'UMG.' or 'Engine.')..kind)
    if not cls then error('Нет класса '..kind) end
    if kind~='WidgetComponent' and kind~='TextRenderComponent' and kind~='StaticMeshComponent' and not uevr.api:find_uobject('Function /Script/Engine.SkinnedMeshComponent.SetSkinnedAssetAndUpdate') then
        error('Нет подтверждённого API назначения скелетного ресурса; создание отменено')
    end
    local owner_type=kind=='PoseableMeshComponent' and 'ASClass /Script/Angelscript.GothicVRPoseOwner' or 'Class /Script/Engine.Actor'
    local actor_cls=uevr.api:find_uobject(owner_type)
    if not actor_cls then error('Не найден класс владельца VR-модели: '..owner_type) end
    local statics_cls=uevr.api:find_uobject('Class /Script/Engine.GameplayStatics')
    local math_cls=uevr.api:find_uobject('Class /Script/Engine.KismetMathLibrary')
    if not statics_cls or not math_cls then error('Нет классов для независимого VR-актора') end
    local statics=statics_cls:get_class_default_object()
    local km=math_cls:get_class_default_object()
    local rotation=pawn:K2_GetActorRotation()
    rotation.Pitch,rotation.Yaw,rotation.Roll=0,0,0
    local transform=km:MakeTransform(world_location or pawn:K2_GetActorLocation(),rotation,engine_vec(1,1,1))
    local owner=statics:BeginDeferredActorSpawnFromClass(pawn,actor_cls,transform,1,nil)
    if not owner then error('Не удалось создать независимый VR-актор') end
    if is_weapon then rig.weapon_owner=owner end
    rig.actors[owner]=true -- регистрируем до дальнейшей настройки для cleanup при ошибке
    statics:FinishSpawningActor(owner,transform)
    owner:SetActorHiddenInGame(false)
    owner:SetActorEnableCollision(false)
    local anchor=nil
    if kind=='PoseableMeshComponent' or is_weapon=='scroll' or is_weapon=='bow' or is_weapon=='melee' then
        anchor=owner.RootComponent
        if not anchor then
            local scene_cls=uevr.api:find_uobject('Class /Script/Engine.SceneComponent')
            if not scene_cls then error('Нет SceneComponent для промежуточной привязки') end
            anchor=uevr.api:add_component_by_class(owner,scene_cls)
            if not anchor then error('Не удалось создать промежуточную привязку') end
        end
        anchor:SetMobility(2)
        anchor:SetHiddenInGame(false,false)
        anchor:SetVisibility(true,false)
        if owner.RootComponent~=anchor then error('Промежуточный компонент не стал корневым') end
    end
    local obj=uevr.api:add_component_by_class(owner,cls)
    if not obj then error('Не удалось создать '..kind) end
    if is_weapon then rig.weapon=obj end
    rig.owned[obj]=owner -- не pawn: прозрачность/скрытие героя не должно влиять на VR-объект
    if anchor then
        rig.anchors[obj]=anchor
        if obj.AttachParent~=anchor then error('Кисть не прикреплена к промежуточному компоненту') end
    end
    obj:SetVisibility(false,false)
    obj:SetMobility(2)
    obj:SetCollisionEnabled(0)
    obj:SetGenerateOverlapEvents(false)
    if kind=='StaticMeshComponent' then
        if not obj:SetStaticMesh(asset) then error('Не удалось назначить модель') end
    elseif kind~='TextRenderComponent' and kind~='WidgetComponent' then obj:SetSkinnedAssetAndUpdate(asset,true) end
    if world_location then
        -- Пустой actor не имел root при spawn. Добавленный позднее mesh оказался в (0,0,0).
        local hit_type=uevr.api:find_uobject('ScriptStruct /Script/Engine.HitResult')
        if not hit_type then error('Не найден тип результата перемещения') end
        local hit=StructObject.new(hit_type)
        local target=anchor or obj
        target:K2_SetWorldTransform(transform,false,hit,true)
    end
    obj:SetOwnerNoSee(false)
    obj:SetHiddenInGame(defer_activation==true,false)
    if not defer_activation then
        bind_visual(obj,hand)
        obj:SetVisibility(true,false)
    end
    return obj
end
local function create_real_hand(pawn,source,hand)
    -- Пока настраивается скелет, объект не должен попадать в рендер/VR attachments.
    local obj=new_visual(pawn,'PoseableMeshComponent',source.SkeletalMesh,hand,true)
    obj:SetLeaderPoseComponent(source,true,false)
    obj:SetLeaderPoseComponent(nil,false,false)
    obj:CopyPoseFromSkeletalComponent(source)
    local wrist=bone_named(obj,hand==0 and 'hand_l' or 'hand_r')
    if not wrist then error('Нет кости кисти в копии модели') end
    local km=uevr.api:find_uobject('Class /Script/Engine.KismetMathLibrary'):get_class_default_object()
    local rotation=pawn:K2_GetActorRotation()
    rotation.Pitch,rotation.Yaw,rotation.Roll=0,0,0
    local collapsed=km:MakeTransform(engine_vec(0,0,0),rotation,engine_vec(0.001,0.001,0.001))
    local inverse=km:InvertTransform(obj:GetBoneTransformByName(wrist,1))
    local transforms={}
    -- Сначала снимок позы. Иначе преобразование родителя испортит данные потомков.
    for i=0,obj:GetNumBones()-1 do
        local bone=obj:GetBoneName(i)
        local keep=bone:to_string()==wrist:to_string() or obj:BoneIsChildOf(bone,wrist)
        transforms[#transforms+1]={bone=bone,transform=keep and
            km:ComposeTransforms(obj:GetBoneTransformByName(bone,1),inverse) or collapsed}
    end
    for _,entry in ipairs(transforms) do obj:SetBoneTransformByName(entry.bone,entry.transform,1) end
    for i=0,source:GetNumMaterials()-1 do obj:SetMaterial(i,source:GetMaterial(i)) end
    obj:SetWorldScale3D(source:K2_GetComponentScale())
    obj.BoundsScale=4
    obj:SetCastShadow(false)
    bind_visual(obj,hand)
    obj:SetHiddenInGame(false,false)
    obj:SetVisibility(true,false)
    return obj
end
local function rotate_motion(motion,rx,ry,rz,tilt)
    -- Углы вокруг локальных осей пространства трекинга, порядок Z*Y*X.
    local x,y,z=math.rad(rx)/2,math.rad(ry)/2,math.rad(rz)/2
    local sx,cx,sy,cy,sz,cz=math.sin(x),math.cos(x),math.sin(y),math.cos(y),math.sin(z),math.cos(z)
    local q=UEVR_Quaternionf.new()
    q.x,q.y,q.z,q.w=sx*cy*cz-cx*sy*sz,cx*sy*cz+sx*cy*sz,cx*cy*sz-sx*sy*cz,cx*cy*cz+sx*sy*sz
    if tilt and tilt~=0 then
        local half=math.rad(tilt)/2
        local rotated=Core.quat_mul({x=math.sin(half),y=0,z=0,w=math.cos(half)},{x=q.x,y=q.y,z=q.z,w=q.w})
        q.x,q.y,q.z,q.w=rotated.x,rotated.y,rotated.z,rotated.w
    end
    motion:set_rotation_offset(q)
end
local function weapon_offset(obj,item_name,bow)
    local motion=bind_visual(obj,(cfg.weapon_left or bow) and 0 or 1)
    local name=(item_name or ''):lower()
    local rune=name:find('_rune_',1,true)~=nil
    local scroll=name:find('_scroll_',1,true)~=nil
    motion:set_location_offset(vec(cfg.wx,cfg.wy,cfg.wz-(rune and 2 or 0)))
    rotate_motion(motion,cfg.rx,cfg.ry+(scroll and 180 or 0),cfg.rz)
end
local function align_clone_wrist(obj,wrist,report,finger_name)
    local anchor=rig.anchors[obj]
    local km=uevr.api:find_uobject('Class /Script/Engine.KismetMathLibrary'):get_class_default_object()
    local offset=km:InverseTransformLocation(anchor:K2_GetComponentToWorld(),obj:GetSocketLocation(wrist))
    -- Anchor has unit scale; a point 4 cm along the palm becomes the grip centre.
    local dx,dy,dz=0,0,0
    if finger_name then
        local finger=bone_named(obj,finger_name)
        if finger then
            local p=km:InverseTransformLocation(anchor:K2_GetComponentToWorld(),obj:GetSocketLocation(finger))
            local x,y,z=p.X-offset.X,p.Y-offset.Y,p.Z-offset.Z
            local length=math.sqrt(x*x+y*y+z*z)
            if length>1e-6 then dx,dy,dz=4*x/length,4*y/length,4*z/length end
        end
        report.palm_shift_cm=math.sqrt(dx*dx+dy*dy+dz*dz)
    end
    local pos=obj.RelativeLocation
    local target=engine_vec(pos.X-offset.X-dx,pos.Y-offset.Y-dy,pos.Z-offset.Z-dz)
    local hit=StructObject.new(uevr.api:find_uobject('ScriptStruct /Script/Engine.HitResult'))
    obj:K2_SetRelativeLocation(target,false,hit,true)
    report.wrist_offset=diagnostic_vec(target)
    report.wrist_residual=diagnostic_read(function()
        return diagnostic_vec(km:InverseTransformLocation(anchor:K2_GetComponentToWorld(),obj:GetSocketLocation(wrist)))
    end)
end
-- Component space keeps the saved angle relative to the tracked mesh as the controller turns.
Core.bow_carry_fingers={thumb=.88,index=.76,middle=.28,ring=.36,pinky=.43}
Core.bow_draw_fingers={thumb=.66,index=.89,middle=.93,ring=.78,pinky=.37}
Core.pencil_fingers={thumb=.85,index=.72,middle=.8,ring=.88,pinky=.91}
Core.colony_map_fingers={thumb=.68,index=.46,middle=.37,ring=.46,pinky=.55}
local function curl_fingers(obj,driver,source,side,left_pose)
    local km=driver.finger_math
    if not km then
        local cls=uevr.api:find_uobject('Class /Script/Engine.KismetMathLibrary')
        km=cls:get_class_default_object()
        driver.direct_quat=cls:find_function('Conv_RotatorToQuaternion')~=nil
        driver.finger_math=km
    end
    if not driver.fingers then
        driver.fingers={}
        for _,finger in ipairs({'index','middle','ring','pinky','thumb'}) do
            for segment=1,3 do
                local bone=bone_named(obj,finger..'_0'..segment..'_'..side)
                if bone then driver.fingers[#driver.fingers+1]={bone=bone,segment=segment,rest=source:GetSocketTransform(bone,3),finger=finger,angle=finger=='thumb' and 18 or (finger=='index' and ({38,52,32}) or ({48,65,40}))[segment]} end
            end
        end
    end
    local crossbow=side=='r' and state.crossbow_active
    local station_grip=state.station_work and state['station_grip_'..side]
    local holding_map=side=='l' and state.item_grip_l and state.item_grip_l==Core.colony_map_fingers
    local pencil=side=='r' and state.pencil_pose
    local closed=pencil or holding_map or station_grip or state['prop_pose_'..side] or state['grip_'..side] or (side=='l' and state.lute_held) or crossbow or left_pose=='closed'
    if not driver.palm_index then
        driver.palm_index=assert(bone_named(obj,'index_01_'..side))
        driver.palm_pinky=assert(bone_named(obj,'pinky_01_'..side))
    end
    local i=diagnostic_vec(obj:GetSocketLocation(driver.palm_index))
    local p=diagnostic_vec(obj:GetSocketLocation(driver.palm_pinky))
    local axis=Core.relative(p,i)
    local width=Core.distance(p,i)
    local wrist=diagnostic_vec(obj:GetSocketLocation(driver.wrist))
    local length=Core.distance(wrist,i)
    local thumb_axis=Core.relative(i,wrist)
    local profile=pencil and Core.pencil_fingers or crossbow and Core.crossbow_fingers or state['item_grip_'..side]
    local base_grip=closed and (state['wrap_'..side] or 1) or 0
    local climbing=state['climb_hand_'..side]
    local arrow_grip=side=='r' and state.bow_active and state.bow_arrow_held and
        (state.bow_arrow_nocked and Core.bow_draw_fingers or Core.bow_carry_fingers)
    if left_pose=='held' then arrow_grip=Core.bow_carry_fingers
    elseif left_pose=='drawing' then arrow_grip=Core.bow_draw_fingers end
    if state.station_work then
        closed=station_grip or (state['control_grip_'..side] and not state['mute_grip_'..side])
        profile=station_grip and state['station_profile_'..side] or nil
        base_grip=closed and 1 or 0
        arrow_grip=nil;climbing=nil
    end
    local tracked, weight
    local free_pose=not (profile or arrow_grip or climbing or left_pose or driver.npc_wrap
        or state.station_work or state.lute_held or state.bow_active or state.crossbow_active
        or state.menu_active or state.ui_blocked or state.interacting or state.melee_drawn or state.magic_ready)
    if free_pose and state.read_fingers then
        tracked, weight=state.read_fingers(side)
    end
    local controller_pose=free_pose and (not tracked or tracked.level=='estimated')
    local index=controller_pose and side=='r' and Core.controller_index(tracked,state.finger_trigger_r)
    local spread_x,spread_y,spread_z,spread_length
    if controller_pose then
        -- Wrist-to-index crossed with index-to-pinky gives a mirrored palm normal.
        -- Rotating the thumb root away from the pinky opens it sideways on either hand.
        spread_x=thumb_axis.y*axis.z-thumb_axis.z*axis.y
        spread_y=thumb_axis.z*axis.x-thumb_axis.x*axis.z
        spread_z=thumb_axis.x*axis.y-thumb_axis.y*axis.x
        spread_length=math.sqrt(spread_x*spread_x+spread_y*spread_y+spread_z*spread_z)
    end
    for _,joint in ipairs(driver.fingers) do
        local parent,base=Core.finger_rest(joint,obj,km)
        local rot=km:TransformRotation(obj:GetSocketTransform(parent,0),base)
        local grip=base_grip
        if tracked then
            local curl=tracked[joint.finger]
            if index and joint.finger=='index' then curl=index end
            if controller_pose and joint.finger=='thumb' then curl=math.max(0,math.min(1,(curl-.08)/.78)) end
            grip=grip+(curl-grip)*weight
        elseif index and joint.finger=='index' and not closed then grip=index end
        if closed and profile then grip=profile[joint.finger] end
        if arrow_grip then grip=arrow_grip[joint.finger] end
        if climbing and left_pose~='held' and left_pose~='drawing' then grip=joint.finger=='thumb' and .3 or (joint.segment==1 and .18 or .72) end
        local amount=driver.surface_bend and driver.surface_bend[joint.finger] or 0
        local thumb=joint.finger=='thumb'
        local angle=joint.angle
        if controller_pose and thumb then angle=angle+9 end
        if index and joint.finger=='index' then angle=angle+(joint.segment==2 and 14 or 10) end
        local degrees=Core.contact_finger_degrees(angle,grip,amount,joint.segment,thumb)
        local spread=0
        if controller_pose and thumb and joint.segment==1 and spread_length>.001 and not closed then
            spread=-14*(1-grip)
        end
        local wrap=driver.npc_wrap
        if wrap and closed and not state.station_work then
            degrees=Core.npc_grip_degrees(wrap.radius,joint.finger=='thumb' and wrap.thumb or wrap.along,joint)
        end
        if (math.abs(degrees)>.01 or spread~=0) and width>.00001 and length>.00001 then
            local v,n=axis,width
            if joint.finger=='thumb' then v,n=thumb_axis,length end
            local half=math.rad(degrees)*(side=='r' and .5 or -.5)
            local k=math.sin(half)/n
            local q
            if driver.direct_quat then q=km:Conv_RotatorToQuaternion(rot)
            else
                driver.finger_zero=driver.finger_zero or engine_vec(0,0,0)
                driver.finger_one=driver.finger_one or engine_vec(1,1,1)
                q=km:MakeTransform(driver.finger_zero,rot,driver.finger_one).Rotation
            end
            local result=Core.quat_mul({x=v.x*k,y=v.y*k,z=v.z*k,w=math.cos(half)},{x=q.X,y=q.Y,z=q.Z,w=q.W})
            if spread~=0 then
                local h=math.rad(spread)*.5
                local scale=math.sin(h)/spread_length
                result=Core.quat_mul({x=spread_x*scale,y=spread_y*scale,z=spread_z*scale,w=math.cos(h)},result)
            end
            q.X,q.Y,q.Z,q.W=result.x,result.y,result.z,result.w
            rot=km:Quat_Rotator(q)
        end
        obj:SetBoneRotationByName(joint.bone,rot,0)
    end
end
-- All fifteen finger rotations are expressed relative to the wrist, so the
-- same NPC chord works after tracking turns the entire instrument in space.
function Core.lute_wrist_visual(obj,driver,held)
    if held then
        if not driver.lute_wrist then
            driver.lute_wrist={neutral=obj:GetBoneRotationByName(driver.wrist,1),joints={}}
            local joints=driver.lute_wrist.joints
            for _,digit in ipairs({'thumb','index','middle','ring','pinky'}) do
                for segment=1,3 do
                    local bone=bone_named(obj,digit..'_0'..segment..'_l')
                    if bone then
                        joints[#joints+1]={bone=bone,digit=digit,segment=segment,
                            neutral=obj:GetBoneRotationByName(bone,1)}
                    end
                end
            end
        end
        return held.wrist_rotation
    end
    local cache=driver.lute_wrist
    if cache then
        -- Parent first: restoring the parent after its children moves them.
        local neutral=driver.grip or cache.neutral
        obj:SetBoneRotationByName(driver.wrist,neutral,1)
        for _,joint in ipairs(cache.joints) do obj:SetBoneRotationByName(joint.bone,joint.neutral,1) end
        driver.lute_wrist=nil
        return neutral
    end
    return driver.grip
end
function Core.lute_chord(obj,driver,held)
    local cache=driver.lute_wrist
    local to=held.chord or 1
    local from=held.previous or to
    local step=held.previous and math.floor(held.blend*5+.5) or 5
    if cache.session==held and cache.to==to and cache.from==from and cache.step==step then return end
    local poses=held.shape.chords
    local t=step/5
    local carrier=held.carrier
    for _,joint in ipairs(cache.joints) do
        local a=poses[from][joint.digit][joint.segment]
        local b=poses[to][joint.digit][joint.segment]
        local sign=a[1]*b[1]+a[2]*b[2]+a[3]*b[3]+a[4]*b[4]<0 and -1 or 1
        local x,y,z,w=(1-t)*a[1]+sign*t*b[1],(1-t)*a[2]+sign*t*b[2],
            (1-t)*a[3]+sign*t*b[3],(1-t)*a[4]+sign*t*b[4]
        local norm=math.sqrt(x*x+y*y+z*z+w*w)
        local q=Core.quat_mul(held.wrist_q,{x=x/norm,y=y/norm,z=z/norm,w=w/norm})
        carrier.X,carrier.Y,carrier.Z,carrier.W=q.x,q.y,q.z,q.w
        obj:SetBoneRotationByName(joint.bone,held.km:Quat_Rotator(carrier),1)
    end
    cache.session,cache.to,cache.from,cache.step=held,to,from,step
end
local function copy_hand_pose(obj,driver,source)
    local side=driver==rig.right_driver and 'r' or 'l'
    local hold=rig.support_hold
    if hold and hold.display and hold.display[side] and hold.display[side].obj==obj
        and state['grip_'..hold.side] and state.melee_drawn and not state.native_hands and
        not state.station_work and not state.menu_active and not state.interacting then return end
    local station_pose=state.station_work and state['station_pose_'..side]
    if cfg.lock_grip and not driver.grip then
        local cache=rig.neutral_grips or {}
        rig.neutral_grips=cache
        local asset=source.SkeletalMesh:get_full_name()
        local rotation=driver.station_wrist_rest or (driver.lute_wrist and driver.lute_wrist.neutral) or obj:GetBoneRotationByName(driver.wrist,1)
        local saved=cache[side]
        if saved and saved.asset==asset then
            rotation.Pitch,rotation.Yaw,rotation.Roll=saved.pitch,saved.yaw,saved.roll
        else
            cache[side]={asset=asset,pitch=rotation.Pitch,yaw=rotation.Yaw,roll=rotation.Roll}
        end
        driver.grip=rotation
    elseif not cfg.lock_grip then
        driver.grip=nil
    end
    -- The tracked component retains its calibrated pose across stance changes.
    local rotation=driver.grip
    if station_pose and not station_pose.tracked_wrist then
        driver.station_wrist_rest=driver.station_wrist_rest or rotation or obj:GetBoneRotationByName(driver.wrist,1)
        rotation=station_pose.wrist
    elseif driver.station_wrist_rest then
        rotation=rotation or driver.station_wrist_rest
        driver.station_wrist_rest=nil
    end
    if driver==rig.hand_driver and not state.station_work and (state.lute_held or driver.lute_wrist) then
        rotation=Core.lute_wrist_visual(obj,driver,state.lute_held)
    end
    if rotation then obj:SetBoneRotationByName(driver.wrist,rotation,1) end
    obj:SetBoneScaleByName(driver.wrist,driver.scale,1)
    if (side=='r' and state.pencil_pose) or (side=='l' and state.item_grip_l and state.item_grip_l==Core.colony_map_fingers) then
        curl_fingers(obj,driver,source,side)
        return
    end
    if not state.station_work and side=='l' and state.lute_held then Core.lute_chord(obj,driver,state.lute_held);return end
    if not state.station_work and state.magic_cast and driver.fingers then
        local km=driver.finger_math or uevr.api:find_uobject('Class /Script/Engine.KismetMathLibrary'):get_class_default_object()
        for _,joint in ipairs(driver.fingers) do
            joint.parent=joint.parent or obj:GetParentBone(joint.bone)
            local pose=source:GetSocketTransform(joint.bone,3)
            obj:SetBoneRotationByName(joint.bone,km:TransformRotation(obj:GetSocketTransform(joint.parent,0),km:Quat_Rotator(pose.Rotation)),0)
        end
        return
    end
    local grip=side=='r' and state.crossbow_active and Core.crossbow_aim_grip or rig.weapon_grip
    local left_pose
    if rig.support_handle and state.melee_drawn and not state.crossbow_active then
        grip,left_pose=Core.melee_finger_pose(grip,side,cfg.weapon_left and 'l' or 'r',rig.support_hold)
    end
    if side=='l' and state.crossbow_active then
        left_pose=Core.crossbow_left_pose(state.crossbow_input,state.crossbow_bolt_phase,state.crossbow_support)
        grip=left_pose=='support' and Core.crossbow_support_grip or nil
    end
    if side=='r' and state.bow_active and state.bow_arrow_held and not state.bow_arrow_nocked and
        rig.arrow_carry_grip and rig.arrow_carry_grip.source==source then grip=rig.arrow_carry_grip end
    if state.station_work then grip=station_pose and next(station_pose.fingers) and station_pose or nil end
    if state['prop_pose_'..side] and not state.station_work and not state.bow_active and not state.crossbow_active then
        grip=nil
    end
    if grip and grip.side==side and driver.fingers then
        local km=driver.finger_math or uevr.api:find_uobject('Class /Script/Engine.KismetMathLibrary'):get_class_default_object()
        local pose=driver.saved_grip_pose
        if not pose or pose.grip~=grip or pose.fingers~=driver.fingers then
            pose={grip=grip,fingers=driver.fingers}
            local q=StructObject.new(uevr.api:find_uobject('ScriptStruct /Script/CoreUObject.Quat'))
            for _,joint in ipairs(driver.fingers) do
                local saved=grip.fingers[joint.bone:to_string()]
                if saved then
                    joint.parent=joint.parent or obj:GetParentBone(joint.bone)
                    q.X,q.Y,q.Z,q.W=saved.x,saved.y,saved.z,saved.w
                    pose[#pose+1]={bone=joint.bone,parent=joint.parent,rotation=km:Quat_Rotator(q)}
                end
            end
            driver.saved_grip_pose=pose
        end
        -- Parent-space grip angles are constant. Read the live world transform
        -- after each preceding joint has been posed, even during a fast turn.
        for _,joint in ipairs(pose) do
            obj:SetBoneRotationByName(joint.bone,km:TransformRotation(obj:GetSocketTransform(joint.parent,0),joint.rotation),0)
        end
        return
    end
    if not driver.curl_error or state.ticks>=(driver.curl_retry or 0) then driver.curl_error=nil;local ok,err=pcall(curl_fingers,obj,driver,source,side,left_pose);if not ok then driver.curl_retry=state.ticks+90;driver.curl_error=tostring(err);pcall(json.dump_file,'gothic_vr_grip_error.json',{error=driver.curl_error},4) end end
end
local function update_right_hand(pawn,source)
    local driver=rig.right_driver
    if not cfg.right_hand then
        if driver then destroy_visual(driver.obj);rig.right_driver=nil end
        return
    end
    if not driver then
        local obj=new_visual(pawn,'PoseableMeshComponent',source.SkeletalMesh,1,true,pawn:K2_GetActorLocation())
        obj:SetComponentTickEnabled(true)
        for i=0,source:GetNumMaterials()-1 do obj:SetMaterial(i,source:GetMaterial(i)) end
        obj:CopyPoseFromSkeletalComponent(source)
        local scale=source:K2_GetComponentScale()
        obj:SetWorldScale3D(engine_vec(scale.X*0.001,scale.Y*0.001,scale.Z*0.001))
        obj.BoundsScale=1000
        driver={obj=obj,motion=bind_visual(obj,1),due=state.ticks+30,report={frames=0}}
        rig.right_driver=driver
    end
    driver.source=source -- Native weapon grip needs the original hero mesh, not the VR copy.
    local tilt=state.melee_drawn and cfg.weapon and not state.menu_active and not dialogue_input.active and 20 or 0
    if driver.rx~=cfg.rhx or driver.ry~=cfg.rhy or driver.rz~=cfg.rhz or driver.tilt~=tilt then
        rotate_motion(driver.motion,cfg.rhx,cfg.rhy,cfg.rhz,tilt)
        driver.tilt=tilt
        driver.rx,driver.ry,driver.rz=cfg.rhx,cfg.rhy,cfg.rhz
    end
    if state.ticks<driver.due then return end
    local obj=driver.obj
    if not driver.wrist then
        driver.wrist=assert(bone_named(obj,'hand_r'),'Кость hand_r не найдена')
        local scale=obj:GetBoneScaleByName(driver.wrist,1)
        driver.scale=engine_vec(scale.X*1000,scale.Y*1000,scale.Z*1000)
        obj:SetBoneScaleByName(driver.wrist,driver.scale,1)
        align_clone_wrist(obj,driver.wrist,driver.report,'middle_01_r')
        obj:SetHiddenInGame(false,false)
        obj:SetVisibility(true,false)
    end
    if cfg.live_pose or state.pencil_pose or driver.pencil_last or state.station_work or driver.station_pose_last then
        copy_hand_pose(obj,driver,source)
        driver.pencil_last=state.pencil_pose
        driver.station_pose_last=state.station_work
        driver.report.frames=driver.report.frames+1
    end
end
local function weapon_profile()
    local profile=rig.guard_profile
    if profile and profile.asset==rig.asset and profile.base==cfg.blade_base and profile.tip==cfg.blade_tip then return profile end
    local a,b,radius
    if live(rig.asset) then
        local ok,bounds=pcall(function() return rig.asset:GetBounds() end)
        if ok and bounds then a,b,radius=Core.weapon_axis(diagnostic_vec(bounds.Origin),diagnostic_vec(bounds.BoxExtent)) end
    end
    a=a or {x=-.0602765,y=.0141359,z=10}
    b=b or {x=-.0602765,y=.0141359,z=82.942}
    local dir=Core.surface_normal(Core.relative(b,a))
    local function along(p,offset)
        return {x=p.x+dir.x*offset,y=p.y+dir.y*offset,z=p.z+dir.z*offset}
    end
    local length=Core.distance(a,b)
    a=along(a,math.min(cfg.blade_base-10,length*.4))
    b=along(b,math.max(cfg.blade_tip-82.942,-length*.4))
    profile={asset=rig.asset,base=cfg.blade_base,tip=cfg.blade_tip,radius=radius or 1.8,points={}}
    for i=0,10 do
        local u=i/10
        profile.points[i]=engine_vec(a.x+(b.x-a.x)*u,a.y+(b.y-a.y)*u,a.z+(b.z-a.z)*u)
    end
    rig.guard_profile=profile
    return profile
end
local function update_blade_markers(pawn)
    if not cfg.blade_markers then clear_blade_markers();return end
    local km=uevr.api:find_uobject('Class /Script/Engine.KismetMathLibrary'):get_class_default_object()
    local transform=rig.weapon:K2_GetComponentToWorld()
    local cube=assert(uevr.api:find_uobject('StaticMesh /Engine/BasicShapes/Cube.Cube'),'Нет модели маркера')
    rig.blade_markers=rig.blade_markers or {}
    local points=weapon_profile().points
    for i,p in ipairs({points[0],points[10]}) do
        local pos=km:TransformLocation(transform,p)
        local obj=rig.blade_markers[i]
        if not live(obj) then
            obj=new_visual(pawn,'StaticMeshComponent',cube,0,true,pos)
            rig.blade_markers[i]=obj
            obj:SetWorldScale3D(engine_vec(0.02,0.02,0.02))
            obj:SetHiddenInGame(false,false)
            obj:SetVisibility(true,false)
        end
        local hit=StructObject.new(uevr.api:find_uobject('ScriptStruct /Script/Engine.HitResult'))
        obj:K2_SetWorldLocation(pos,false,hit,true)
    end
end
local stable_body={status='Тело под шлемом выключено',attachments={}}
-- EquipData_Human for Sword2H, Axe2H, Mace2H and Staff2H uses the bare
-- weapon_hold_back_up socket while holstered. Drawn items use weapon_r.
local body_sockets={weapon_hold_back_up=true,weapon_hold_back_down_bow=true,weapon_hold_back_down_crossbow=true,
    weapon_hold_back_up_quiver=true,sword_holder_02socket=true}
function Core.swim_back_visibility(body,source,pawn_root)
    local saved=body.swim_gear or {}
    local present,visited={},{}
    local function visit(comp,on_back)
        if not live(comp) or rig.owned[comp] or visited[comp] then return end
        visited[comp]=true
        if on_back and comp.SetRenderInMainPass and comp.SetRenderInDepthPass then
            present[comp]=true
            local main,depth=comp.bRenderInMainPass,comp.bRenderInDepthPass
            local shadow=comp.CastShadow==true and comp.SetCastShadow~=nil
            if type(main)=='boolean' and type(depth)=='boolean' and (main or depth or shadow) then
                saved[comp]=saved[comp] or {main=main,depth=depth,shadow=shadow}
                if main then comp:SetRenderInMainPass(false) end
                if depth then comp:SetRenderInDepthPass(false) end
                if shadow then comp:SetCastShadow(false) end
            end
        end
        for _,child in ipairs(comp.AttachChildren or {}) do
            if live(child) then
                local socket=child.AttachSocketName
                local name=socket and socket:to_string():lower() or ''
                visit(child,on_back or name:match('^weapon_hold_back')~=nil or name=='sword_holder_02socket')
            end
        end
    end
    body.swim_gear=saved
    if source then
        if live(pawn_root) then visit(pawn_root,false) end
        visit(source,false)
    end
    for comp,entry in pairs(saved) do
        if not present[comp] then
            if live(comp) then
                if entry.main then comp:SetRenderInMainPass(true) end
                if entry.depth then comp:SetRenderInDepthPass(true) end
                if entry.shadow then comp:SetCastShadow(true) end
            end
            saved[comp]=nil
        end
    end
end
restore_body_attachments=function()
    if stable_body.swim_gear then Core.swim_back_visibility(stable_body,nil);stable_body.swim_gear=nil end
    for component,entry in pairs(stable_body.attachments) do
        if not live(component) or component.AttachParent~=stable_body.obj or component.AttachSocketName:to_string()~=entry.socket:to_string() then
            stable_body.attachments[component]=nil
        elseif live(entry.parent) then
            local ok,err=pcall(function()
                assert(component:K2_AttachTo(entry.parent,entry.socket,0,false)~=false,'Не удалось вернуть крепление')
                assert(component.AttachParent==entry.parent,'Крепление не вернулось к исходному телу')
            end)
            if ok then stable_body.attachments[component]=nil
            else error('Ошибка возврата оружия: '..tostring(err)) end
        else stable_body.attachments[component]=nil end
    end
end
local function update_body_attachments(source,obj,pawn)
    -- Gothic equips its own swimming item. Leave the stock equipment hierarchy
    -- in place throughout swimming, including its equip/unequip transitions.
    if state.swim_pose then
        if next(stable_body.attachments) then restore_body_attachments() end
        if not stable_body.swim_gear or state.ticks%5==0 then
            Core.swim_back_visibility(stable_body,source,pawn and pawn.RootComponent)
        end
        return
    end
    if stable_body.swim_gear then Core.swim_back_visibility(stable_body,nil);stable_body.swim_gear=nil end
    if state.ticks%15~=0 and not rig.refresh_body_attachments then return end
    for component,entry in pairs(stable_body.attachments) do
        if not live(component) or component.AttachParent~=obj or component.AttachSocketName:to_string()~=entry.socket:to_string() then
            stable_body.attachments[component]=nil
        end
    end
    rig.refresh_body_attachments=nil
    local candidates={}
    for _,component in ipairs(source.AttachChildren or {}) do
        if live(component) and component.AttachParent==source and not rig.owned[component] then
            local socket=component.AttachSocketName
            if socket and body_sockets[socket:to_string():lower()] and obj:DoesSocketExist(socket) then
                candidates[#candidates+1]={component=component,socket=socket}
            end
        end
    end
    for _,item in ipairs(candidates) do
        stable_body.attachments[item.component]={parent=source,socket=item.socket}
        assert(item.component:K2_AttachTo(obj,item.socket,0,false)~=false,'Не удалось перенести крепление')
        assert(item.component.AttachParent==obj,'Крепление не перешло к стабильному телу')
    end
end
local function clear_stable_body()
    if live(stable_body.embedded_runtime) then stable_body.embedded_runtime:ClearEmbeddedBody() end
    stable_body.embedded_runtime=nil
    if stable_body.saved_pose_tick~=nil and live(stable_body.source) then
        pcall(function() stable_body.source.VisibilityBasedAnimTickOption=stable_body.saved_pose_tick end)
    end
    stable_body.saved_pose_tick=nil;stable_body.entry_tracking=nil;stable_body.capsule_half=nil
    destroy_visual(stable_body.shadow_head);stable_body.shadow_head=nil;stable_body.shadow_failed=nil
    restore_body_attachments()
    destroy_visual(stable_body.obj);destroy_visual(stable_body.tracker)
    stable_body.obj=nil;stable_body.tracker=nil;stable_body.ready=false;stable_body.source=nil
    stable_body.context_blend=0;stable_body.context_active=false;stable_body.head_eye_local=nil
    stable_body.walk_camera_z=nil;stable_body.shore_camera=nil
end
local function restore_walk()
    if live(walk_input.movement) and walk_input.original then
        local o=walk_input.original
        walk_input.movement.bOrientRotationToMovement=o.orient
        walk_input.movement.bUseControllerDesiredRotation=o.desired
    end
    if live(walk_input.pawn) and walk_input.original then walk_input.pawn.bUseControllerRotationYaw=walk_input.original.yaw end
    walk_input.movement=nil;walk_input.pawn=nil;walk_input.original=nil
    walk_input.active=false;walk_input.x=0;walk_input.y=0;walk_input.age=1
end
local function update_walk(pawn,controller,dt)
    if state.swim_pose or state.native_interaction_pawn==pawn or state.interacting then
        if walk_input.original then restore_walk() end
        return
    end
    if state.vr_walk_retry and state.ticks<state.vr_walk_retry then return end
    if state.menu_active or state.ui_blocked or state.climbing or dialogue_input.active then walk_input.x=0;walk_input.y=0;walk_input.age=1;return end
    walk_input.age=walk_input.age+dt
    if not cfg.vr_walk or not cfg.enabled or not state.hmd_active or not vr.is_using_controllers() then
        if walk_input.original then restore_walk() end
        walk_input.active=false;return
    end
    local ok,err=pcall(function()
        if walk_input.pawn~=pawn then
            restore_walk()
            local movement=assert(pawn.CharacterMovement,'Нет CharacterMovement')
            local orient,desired,yaw=movement.bOrientRotationToMovement,movement.bUseControllerDesiredRotation,pawn.bUseControllerRotationYaw
            assert(type(orient)=='boolean' and type(desired)=='boolean' and type(yaw)=='boolean','Нет доступных параметров направления движения')
            assert(pawn:get_class():find_function('AddMovementInput'),'Нет AddMovementInput')
            walk_input.original={orient=orient,desired=desired,yaw=yaw}
            walk_input.movement=movement;walk_input.pawn=pawn
        end
        walk_input.movement.bOrientRotationToMovement=false
        walk_input.movement.bUseControllerDesiredRotation=true
        pawn.bUseControllerRotationYaw=true
        walk_input.active=true
        local yaw=controller:GetControlRotation().Yaw
        if stable_body.ready and live(stable_body.tracker) then
            yaw=stable_body.tracker:K2_GetComponentRotation().Yaw
            if sampled_base and snapshot then yaw=yaw+Core.wrap_angle(snapshot.yaw-sampled_base.yaw) end
        end
        local axis=Core.walk_axes(walk_input.age<.15 and walk_input.x or 0,walk_input.age<.15 and walk_input.y or 0,yaw)
        if axis.amount>0 and not controller:IsMoveInputIgnored() then
            pawn:AddMovementInput(engine_vec(axis.x,axis.y,0),axis.amount,false)
        end
        walk_input.status='VR-ходьба: левый стик относительно взгляда'
        if state.verbose_diagnostics and state.ticks%60==0 then
            pcall(json.dump_file,'gothic_vr_walk.json',{version='0.3.297',x=walk_input.x,y=walk_input.y,age=walk_input.age,
                direction=axis,yaw=yaw,max_speed=walk_input.movement.MaxWalkSpeed,status=walk_input.status},4)
        end
    end)
    if not ok then
        state.vr_walk_retry=state.ticks+60;pcall(restore_walk);walk_input.status='Ошибка VR-ходьбы: '..tostring(err)
        pcall(json.dump_file,'gothic_vr_walk.json',{version='0.3.297',error=tostring(err)},4)
    end
end
local function update_context_camera(pawn,controller,dt)
    state.magic_cast=false
    state.native_hands=nil
    stable_body.pick_side=nil
    if not snapshot or not stable_body.ready or not live(stable_body.source) or not stable_body.head_bone then return end
    local tagged=state.action_pawn==pawn and state.hand_action or nil
    if state.swim_pose and not tagged and state.furniture_pawn~=pawn then
        state.climb_exit_pawn=nil
        stable_body.walk_camera_z=nil
        stable_body.entry_tracking=nil
        if stable_body.saved_pose_tick==nil then
            local tick_option=stable_body.source.VisibilityBasedAnimTickOption
            if type(tick_option)=='number' then
                stable_body.saved_pose_tick=tick_option
                stable_body.source.VisibilityBasedAnimTickOption=0
            end
        end
        -- Use the native swimming pose on the body; view and hand endpoints stay tracked.
        stable_body.context_active=false;stable_body.context_blend=0
        state.interacting=false;state.crafting_menu=false
        if state.swim_eye_z then snapshot.z=state.swim_eye_z end
        Core.shore_eye(stable_body,pawn,state.ticks,snapshot,true,dt)
        return
    end
    local source=stable_body.source
    local origin=diagnostic_vec(pawn:K2_GetActorLocation())
    local speed=0
    pcall(function() local v=pawn:GetVelocity();speed=math.sqrt(v.X*v.X+v.Y*v.Y) end)
    local montage=''
    pcall(function()
        local anim=source:GetAnimInstance()
        local m=anim and anim:GetCurrentActiveMontage()
        if m then montage=m:get_full_name();state.frame_anim=anim;state.frame_montage=m end
    end)
    local lower_montage=montage:lower()
    state.station_montage=lower_montage
    local furniture=state.furniture_pawn==pawn
    stable_body.pick_side=Core.native_pick_side(lower_montage)
    local action=tagged or (stable_body.pick_side and 'pickup') or Core.montage_hand_action(lower_montage)
    local holding=state.social_hand_work and (furniture or dialogue_input.active) and action~='pickup'
    state.native_hands=not holding and action or nil
    state.interacting=furniture or action~=nil or lower_montage:find('interactiveobjects',1,true)~=nil
    state.crafting_menu=action=='cooking' or state.interacting and (lower_montage:find('cook',1,true) or lower_montage:find('fry',1,true) or lower_montage:find('cauldron',1,true) or lower_montage:find('alchemy',1,true))~=nil
    local crouched=false
    pcall(function() crouched=pawn.bIsCrouched==true end)
    local falling=false;pcall(function() falling=pawn.CharacterMovement:IsFalling() end)
    local downed=state.downed_pawn==pawn
    if state.climb_exit_pawn and (state.climb_exit_pawn~=pawn or not falling) then state.climb_exit_pawn=nil end
    local climbing_view=(state.climbing or state.climb_exit_pawn==pawn) and not (furniture or downed or action)
    state.magic_cast=state.magic_holding and Core.magic_cast_pose(montage) or false
    local walking=walk_input.age<.15 and (math.abs(walk_input.x or 0)>.1 or math.abs(walk_input.y or 0)>.1)
    local drop=0
    if falling and not climbing_view then
        local head=diagnostic_vec(source:GetSocketLocation(stable_body.head_bone))
        drop=origin.z+stable_body.head_offset.z-(stable_body.calibration_height or cfg.height)-head.z
    end
    local active=Core.context_pose(montage,drop,0,speed,crouched,falling,walking,furniture or downed or action,not falling)
    if climbing_view and not active then
        stable_body.context_blend=0;stable_body.entry_tracking=nil
    end
    if state.magic_cast and not action then active=false;stable_body.context_blend=0 end
    if not active and (speed>=8 or walking) then stable_body.context_blend=0 end
    local blend=stable_body.context_blend or 0
    local step=math.min(1,math.max(0,dt)*7)
    blend=blend+((active and 1 or 0)-blend)*step
    if furniture or action then blend=1 end
    local needs_pose=active or state.magic_cast
    if needs_pose and stable_body.saved_pose_tick==nil then
        local original=source.VisibilityBasedAnimTickOption
        if type(original)=='number' then stable_body.saved_pose_tick=original;source.VisibilityBasedAnimTickOption=0 end
    elseif not needs_pose and stable_body.saved_pose_tick~=nil then
        source.VisibilityBasedAnimTickOption=stable_body.saved_pose_tick;stable_body.saved_pose_tick=nil
    end
    if active and not stable_body.context_active and rendered_base and live(stable_body.tracker) then
        local h=diagnostic_vec(stable_body.tracker:K2_GetComponentLocation())
        local offset=Core.rebase_point(h,rendered_base,{x=0,y=0,z=0,yaw=0})
        if Core.distance(offset,{x=0,y=0,z=0})<220 then stable_body.entry_tracking=offset end
    end
    if not active and blend<.001 then stable_body.entry_tracking=nil end
    stable_body.context_blend=blend;stable_body.context_active=active
    if blend>.001 and stable_body.head_eye_local then
        local km=uevr.api:find_uobject('Class /Script/Engine.KismetMathLibrary'):get_class_default_object()
        local head_transform=source:GetSocketTransform(stable_body.head_bone,0)
        local eye=km:TransformLocation(head_transform,stable_body.head_eye_local)
        local target={x=eye.X,y=eye.Y,z=eye.Z+cfg.height-(stable_body.calibration_height or cfg.height)}
        -- Reject invalid samples; never retain a world position across pawn changes.
        if Core.distance(target,origin)<350 then
            if stable_body.entry_tracking then
                local zero={x=0,y=0,z=0,yaw=0}
                local offset=Core.rebase_point(stable_body.entry_tracking,zero,{x=0,y=0,z=0,yaw=snapshot.yaw})
                target=Core.relative(target,offset)
            end
            snapshot.x=snapshot.x+(target.x-snapshot.x)*blend
            snapshot.y=snapshot.y+(target.y-snapshot.y)*blend
            snapshot.z=snapshot.z+(target.z-snapshot.z)*blend
        end
    end
    if not active and blend<.001 and not falling and not crouched and not state.climbing then
        if walking or speed>=8 or (stable_body.walk_camera_z and math.abs(stable_body.walk_camera_z-snapshot.z)>.05) then
            snapshot.z=Core.grounded_height(stable_body.walk_camera_z,snapshot.z,dt)
        end
        stable_body.walk_camera_z=snapshot.z
    else stable_body.walk_camera_z=nil end
    if stable_body.shore_camera then
        if active or state.climbing then stable_body.shore_camera=nil
        else Core.shore_eye(stable_body,pawn,state.ticks,snapshot,false,dt) end
    end
    if action~=stable_body.last_hand_action then
        if action then stable_body.action_entry={kind=action,montage=montage,gas=tagged,tick=state.ticks} end
        if json then pcall(json.dump_file,'gothic_vr_animated_hands.json',{version='0.3.297',tick=state.ticks,
            entry=stable_body.action_entry,previous=stable_body.last_hand_action,active=action or false,gas=tagged,montage=montage,blend=blend,camera=snapshot},0) end
        stable_body.last_hand_action=action
    end
    -- Keep evidence even when a physical A press fails to start a recognised
    -- montage. The capture is bounded; ordinary frames perform no file writes.
    if state.trace_interact then
        stable_body.button_trace={elapsed=0,next=0,samples={}}
        state.trace_interact=nil
    end
    local trace=stable_body.button_trace
    if trace then
        trace.elapsed=trace.elapsed+dt
        if trace.elapsed>=trace.next then
            trace.samples[#trace.samples+1]={t=trace.elapsed,montage=montage,gas=tagged or false,
                hands=action or false,native=state.native_interaction_pawn==pawn,blend=blend}
            trace.next=trace.elapsed+.12
        end
        if trace.elapsed>=1.8 then
            if json then pcall(json.dump_file,'gothic_vr_button_action.json',{version='0.3.297',samples=trace.samples},0) end
            stable_body.button_trace=nil
        end
    end
    if state.verbose_diagnostics and state.ticks%90==0 then pcall(json.dump_file,'gothic_vr_context_camera.json',{active=active,furniture=furniture,downed=downed,blend=blend,montage=montage,drop=drop,speed=speed,crouched=crouched,entry_tracking=stable_body.entry_tracking,camera=snapshot},0) end
end
function Core.pose_swim_feet(obj,legs,floor,normal,yaw,km,climbing)
    local forward={x=math.cos(math.rad(yaw)),y=math.sin(math.rad(yaw)),z=0}
    for side,leg in pairs(legs) do
        if leg.thigh and leg.calf and leg.foot then
            local upper=obj:GetBoneTransformByName(leg.thigh,0)
            local lower=obj:GetBoneTransformByName(leg.calf,0)
            local foot=obj:GetBoneTransformByName(leg.foot,0)
            local hip,knee,ankle=diagnostic_vec(upper.Translation),diagnostic_vec(lower.Translation),diagnostic_vec(foot.Translation)
            local toe=leg.ball and diagnostic_vec(obj:GetBoneLocationByName(leg.ball,0))
            local solution
            if climbing then
                local grip=climbing[side].climb or climbing[side=='l' and 'r' or 'l'].climb
                if grip and grip.normal and grip.visual_point then
                    solution=Core.climb_foot_target(hip,knee,ankle,toe,grip.visual_point,grip.normal)
                end
            else solution=Core.swim_foot_target(hip,knee,ankle,toe,floor,normal,forward) end
            if solution then
                local function align(bone,transform,old_axis,new_axis)
                    local delta=Core.turn_quat(old_axis,new_axis)
                    if not delta then return end
                    local q=transform.Rotation
                    local rotated=Core.quat_mul(delta,{x=q.X,y=q.Y,z=q.Z,w=q.W})
                    q.X,q.Y,q.Z,q.W=rotated.x,rotated.y,rotated.z,rotated.w
                    obj:SetBoneRotationByName(bone,km:Quat_Rotator(q),0)
                end
                align(leg.thigh,upper,Core.relative(knee,hip),Core.relative(solution.elbow,hip))
                align(leg.calf,lower,Core.relative(ankle,knee),Core.relative(solution.wrist,solution.elbow))
                obj:SetBoneRotationByName(leg.foot,km:Quat_Rotator(foot.Rotation),0)
            end
        end
    end
end
local function update_stable_body(pawn,dt)
    if state.stable_body_retry and state.ticks<state.stable_body_retry then return end
    if not cfg.stable_body or not cfg.enabled or not cfg.show_body then
        if stable_body.obj or stable_body.tracker then clear_stable_body() end
        return
    end
    local ok,err=xpcall(function()
        stable_body.stage='source'
        local source=character_mesh(pawn)
        if stable_body.source~=source or not live(stable_body.obj) or not live(stable_body.tracker) then
            stable_body.stage='create'
            clear_stable_body()
            local cube=assert(uevr.api:find_uobject('StaticMesh /Engine/BasicShapes/Cube.Cube'))
            local tracker=new_visual(pawn,'StaticMeshComponent',cube,2,true,pawn:K2_GetActorLocation())
            stable_body.tracker=tracker;bind_visual(tracker,2)
            tracker:SetVisibility(false,false);tracker:SetHiddenInGame(true,false)
            local obj=new_visual(pawn,'PoseableMeshComponent',source.SkeletalMesh,0,true,pawn:K2_GetActorLocation())
            stable_body.obj=obj;stable_body.source=source
            obj:SetComponentTickEnabled(true)
            for i=0,source:GetNumMaterials()-1 do obj:SetMaterial(i,source:GetMaterial(i)) end
            local scale=source:K2_GetComponentScale()
            obj:SetWorldScale3D(scale);obj.BoundsScale=4
            obj:CopyPoseFromSkeletalComponent(source)
            stable_body.body_yaw=nil;stable_body.last_base_yaw=nil;stable_body.swim_width=nil
            stable_body.due=state.ticks+30;stable_body.neutral=nil;stable_body.attachment_report=nil
            -- The tracker may need rebuilding after a reflection failure in midair.
            -- Reuse the last good local pose only on the exact same hero and mesh.
            local recovery=stable_body.climb_recovery
            if recovery and recovery.pawn==pawn and recovery.source==source and recovery.asset==source.SkeletalMesh
                and recovery.forward==cfg.forward then
                stable_body.neutral=recovery.neutral;stable_body.head_eye_local=recovery.eye
                stable_body.capsule_half=recovery.half;stable_body.due=state.ticks+1
            end
            stable_body.climb_recovery=nil
            stable_body.status='Калибровка тела: стойте прямо в спокойной стойке'
            return
        end
        if state.ticks<stable_body.due then return end
        local obj=stable_body.obj
        stable_body.mathlib=stable_body.mathlib or uevr.api:find_uobject('Class /Script/Engine.KismetMathLibrary'):get_class_default_object()
        local km=stable_body.mathlib
        local anchor=assert(rig.anchors[obj])
        local raw_hmd=diagnostic_vec(stable_body.tracker:K2_GetComponentLocation())
        local corrected_hmd=Core.rebase_point(raw_hmd,sampled_base,snapshot)
        local hmd=engine_vec(corrected_hmd.x,corrected_hmd.y,corrected_hmd.z)
        stable_body.frame_shift=Core.distance(raw_hmd,corrected_hmd)
        local hmd_rotation=stable_body.tracker:K2_GetComponentRotation()
        if sampled_base and snapshot then hmd_rotation.Yaw=hmd_rotation.Yaw+Core.wrap_angle(snapshot.yaw-sampled_base.yaw) end
        if not stable_body.neutral then
            -- A body rebuilt after an error can still be hanging or airborne.
            -- A single bent pose would become the standing calibration until reload.
            if state.climbing or state.climb_exit_pawn==pawn and pawn.CharacterMovement:IsFalling() then return end
            stable_body.stage='calibration'
            stable_body.neutral={};stable_body.hide={};local pelvis,head=false,false
            stable_body.swim_legs={l={},r={}};stable_body.swim_leg_error=nil;stable_body.swim_landmarks={}
            for i=0,obj:GetNumBones()-1 do
                local bone=obj:GetBoneName(i);local name=bone:to_string():lower()
                if name=='upperarm_l' or name=='upperarm_r' or name=='pelvis' then stable_body.swim_landmarks[name]=bone end
                local joint,side=name:match('^(%a+)_([lr])$')
                if joint=='thigh' or joint=='calf' or joint=='foot' or joint=='ball' then stable_body.swim_legs[side][joint]=bone end
                if name=='upperarm_l' or name=='upperarm_r' or name=='pelvis' or name:find('spine',1,true) or name:find('clavicle',1,true) or name:find('neck',1,true) or name=='head' or name:find('weapon_hold',1,true) or name:find('sword_holder',1,true) then
                    stable_body.neutral[#stable_body.neutral+1]={bone=bone,transform=obj:GetBoneTransformByName(bone,1)}
                end
                if name=='pelvis' then pelvis=true end
                if name=='head' then head=true;stable_body.head_bone=bone;stable_body.hide[#stable_body.hide+1]=bone end
            end
            assert(pelvis and head,'Не найдены таз и голова для стабилизации тела')
            stable_body.arm_hide={l={},r={}}
            for side,bones in pairs(stable_body.arm_hide) do
                for _,prefix in ipairs({'upperarm','lowerarm','hand','thumb_01','index_01','middle_01','ring_01','pinky_01'}) do
                    local bone=bone_named(obj,prefix..'_'..side)
                    if bone then bones[#bones+1]=bone end
                end
            end
            stable_body.mesh_yaw=source:K2_GetComponentRotation().Yaw-pawn:K2_GetActorRotation().Yaw
            local source_transform=source:K2_GetComponentToWorld()
            -- Calibrate the eye point from the neutral head, never from the animated head each frame.
            local head_position=diagnostic_vec(source:GetSocketLocation(stable_body.head_bone))
            local pawn_position=diagnostic_vec(pawn:K2_GetActorLocation())
            local angle=math.rad(pawn:K2_GetActorRotation().Yaw)
            local dx,dy=head_position.x-pawn_position.x,head_position.y-pawn_position.y
            stable_body.calibration_height=cfg.height
            pcall(function() stable_body.capsule_half=pawn.CapsuleComponent:GetScaledCapsuleHalfHeight() end)
            stable_body.head_offset={x=dx*math.cos(angle)+dy*math.sin(angle)+cfg.forward,
                y=-dx*math.sin(angle)+dy*math.cos(angle),z=head_position.z-pawn_position.z+cfg.height}
            local eye_point=engine_vec(head_position.x+math.cos(angle)*cfg.forward,
                head_position.y+math.sin(angle)*cfg.forward,head_position.z+cfg.height)
            stable_body.hmd_local=km:InverseTransformLocation(source_transform,eye_point)
            stable_body.head_eye_local=km:InverseTransformLocation(source:GetSocketTransform(stable_body.head_bone,0),eye_point)
            stable_body.scale=source:K2_GetComponentScale()
            stable_body.calibrated_asset=source.SkeletalMesh
        end
        local rotation=pawn:K2_GetActorRotation()
        local base_yaw=uevr.api:get_player_controller(0):GetControlRotation().Yaw
        if cfg.smooth_turn and smooth_turn.yaw then base_yaw=smooth_turn.yaw end
        if (state.magic_ready or state.bow_active) and snapshot then base_yaw=snapshot.yaw end
        local base_delta=stable_body.last_base_yaw and Core.wrap_angle(base_yaw-stable_body.last_base_yaw) or 0
        if state.swim_pose then stable_body.body_yaw=Core.wrap_angle(hmd_rotation.Yaw)
        else
            stable_body.body_yaw=Core.follow_body_yaw(stable_body.body_yaw or pawn:K2_GetActorRotation().Yaw,
                hmd_rotation.Yaw,base_delta,dt,cfg.body_turn_limit)
        end
        stable_body.last_base_yaw=base_yaw
        rotation.Pitch=0;rotation.Roll=0;rotation.Yaw=stable_body.body_yaw+stable_body.mesh_yaw
        local rotation_transform=km:MakeTransform(engine_vec(0,0,0),rotation,stable_body.scale)
        local offset=km:TransformLocation(rotation_transform,stable_body.hmd_local)
        -- Keep the visual body's feet at the source mesh height; HMD controls horizontal placement only.
        local source_location
        if stable_body.context_active or state.verbose_diagnostics and state.ticks%60==0 then source_location=source:K2_GetComponentLocation() end
        local location=engine_vec(hmd.X-offset.X,hmd.Y-offset.Y,hmd.Z-offset.Z)
        stable_body.swim_shoulders=nil
        if state.swim_pose then
            local bones=stable_body.swim_landmarks
            if bones.upperarm_l and bones.upperarm_r and bones.pelvis then
                local function point(bone)
                    -- GetSocketTransform takes ERelativeTransformSpace: 2 is the mesh component.
                    return diagnostic_vec(km:TransformLocation(rotation_transform,source:GetSocketTransform(bone,2).Translation))
                end
                local eyes=diagnostic_vec(hmd)
                if state.swim_render_eye_z then eyes.z=state.swim_render_eye_z end
                local root,tilt,shoulders,width=Core.swimmer_placement(eyes,point(bones.upperarm_l),point(bones.upperarm_r),point(bones.pelvis),stable_body.body_yaw,stable_body.swim_width)
                if root then
                    stable_body.swim_width=stable_body.swim_width or width
                    local q=rotation_transform.Rotation
                    local result=Core.quat_mul(tilt,{x=q.X,y=q.Y,z=q.Z,w=q.W})
                    q.X,q.Y,q.Z,q.W=result.x,result.y,result.z,result.w
                    rotation=km:Quat_Rotator(q);location=engine_vec(root.x,root.y,root.z)
                    stable_body.swim_shoulders=shoulders
                end
            end
        end
        stable_body.move_hit=stable_body.move_hit or StructObject.new(uevr.api:find_uobject('ScriptStruct /Script/Engine.HitResult'))
        local hit=stable_body.move_hit
        stable_body.stage='torso_transform'
        if stable_body.context_active then
            anchor:K2_SetWorldTransform(km:MakeTransform(source_location,source:K2_GetComponentRotation(),engine_vec(1,1,1)),false,hit,true)
        else
            anchor:K2_SetWorldTransform(km:MakeTransform(location,rotation,engine_vec(1,1,1)),false,hit,true)
        end
        stable_body.stage='copy_pose'
        obj:CopyPoseFromSkeletalComponent(source)
        if not stable_body.context_active and not state.swim_pose then
            for _,entry in ipairs(stable_body.neutral) do obj:SetBoneTransformByName(entry.bone,entry.transform,1) end
        end
        stable_body.stage='legs'
        if stable_body.climb_pose then stable_body.climb_pose(pawn,obj,source,dt,km) end
        if state.swim_pose and state.swim_floor and not stable_body.swim_leg_error and not stable_body.context_active and not state.climbing then
            local posed,reason=pcall(Core.pose_swim_feet,obj,stable_body.swim_legs,state.swim_floor,state.swim_floor_normal,stable_body.body_yaw,km)
            if not posed then stable_body.swim_leg_error=tostring(reason) end
        end
        stable_body.stage='shadow'
        if not stable_body.shadow_failed then
            local ok=pcall(function()
                local pos
                if state.swim_pose and stable_body.swim_shoulders then
                    -- The swimmer's animated face may tip away from the tracked eyes.
                    local eye_z=state.swim_render_eye_z or hmd.Z
                    local f=math.rad(hmd_rotation.Yaw)
                    pos=engine_vec(hmd.X-7*math.cos(f),hmd.Y-7*math.sin(f),eye_z-9)
                else pos=obj:GetSocketLocation(stable_body.head_bone) end
                if not live(stable_body.shadow_head) then
                    local proxy=new_visual(pawn,'PoseableMeshComponent',source.SkeletalMesh,0,true,pos)
                    stable_body.shadow_head=proxy
                    stable_body.neutral_shadow=false;stable_body.shadow_pivot=nil
                    for i=0,source:GetNumMaterials()-1 do proxy:SetMaterial(i,source:GetMaterial(i)) end
                    local scale=stable_body.scale
                    proxy:SetWorldScale3D(engine_vec(scale.X*.001,scale.Y*.001,scale.Z*.001))
                    proxy.BoundsScale=1000
                    proxy.bCastHiddenShadow=true;proxy:SetCastShadow(true)
                    proxy:SetVisibility(true,false);proxy:SetHiddenInGame(true,false)
                end
                local proxy=stable_body.shadow_head
                local root=rig.anchors[proxy]
                -- Orient the hidden head in HMD space, retaining the asset's facing correction.
                local view=km:MakeTransform(pos,hmd_rotation,engine_vec(1,1,1))
                local facing=km:TransformRotation(view,km:MakeRotator(0,0,stable_body.mesh_yaw))
                local placement=km:MakeTransform(pos,facing,engine_vec(1,1,1))
                local bone=stable_body.head_bone
                if not stable_body.neutral_shadow then
                    proxy:CopyPoseFromSkeletalComponent(source)
                    for _,entry in ipairs(stable_body.neutral) do proxy:SetBoneTransformByName(entry.bone,entry.transform,1) end
                    local size=proxy:GetBoneScaleByName(bone,1)
                    proxy:SetBoneScaleByName(bone,engine_vec(size.X*1000,size.Y*1000,size.Z*1000),1)
                    stable_body.neutral_shadow=true
                end
                -- The hidden head has a frozen local pose. Its pivot is constant
                -- in root space and still includes the proxy's own mesh scale.
                if not stable_body.shadow_pivot then
                    stable_body.shadow_pivot=diagnostic_vec(km:InverseTransformLocation(root:K2_GetComponentToWorld(),proxy:GetSocketLocation(bone)))
                end
                local q=placement.Rotation
                local off=Core.rotate_by_quat({x=q.X,y=q.Y,z=q.Z,w=q.W},stable_body.shadow_pivot)
                local p=placement.Translation
                p.X,p.Y,p.Z=pos.X-off.x,pos.Y-off.y,pos.Z-off.z
                root:K2_SetWorldTransform(placement,false,hit,true)
            end)
            if not ok then stable_body.shadow_failed=true;destroy_visual(stable_body.shadow_head);stable_body.shadow_head=nil end
        end
        stable_body.stage='visibility'
        local hidden_scale=engine_vec(.001,.001,.001)
        for _,bone in ipairs(stable_body.hide) do obj:SetBoneScaleByName(bone,hidden_scale,1) end
        if cfg.arm_model and not state.native_hands then
            for _,bone in ipairs(stable_body.arm_hide.l) do obj:SetBoneScaleByName(bone,hidden_scale,1) end
        end
        if cfg.right_arm_model and not state.native_hands then
            for _,bone in ipairs(stable_body.arm_hide.r) do obj:SetBoneScaleByName(bone,hidden_scale,1) end
        end
        if obj.bHiddenInGame then obj:SetHiddenInGame(false,false) end
        if not obj.bVisible then obj:SetVisibility(true,false) end
        stable_body.stage='attachments'
        update_body_attachments(source,obj,pawn)
        stable_body.ready=true;stable_body.status='Камера у головы; корпус по герою, взгляд свободный'
        if state.verbose_diagnostics and state.ticks%60==0 then
            local stabilized={}
            for component,entry in pairs(stable_body.attachments) do stabilized[#stabilized+1]={name=component:get_full_name(),socket=entry.socket:to_string()} end
            local attachments=stable_body.attachment_report or {}
            local attachment_ok,attachment_error=true,nil
            if not stable_body.attachment_report then
            attachment_ok,attachment_error=pcall(function()
                local cls=assert(uevr.api:find_uobject('Class /Script/Engine.SceneComponent'))
                for _,component in ipairs(cls:get_objects_matching(false)) do
                    if live(component) and component.AttachParent==source and not rig.owned[component] then
                        attachments[#attachments+1]={name=component:get_full_name(),socket=component.AttachSocketName:to_string(),
                            owner=component:GetOwner() and component:GetOwner():get_full_name() or nil,
                            relative_location=diagnostic_vec(component.RelativeLocation)}
                    end
                end
            end)
            if attachment_ok then stable_body.attachment_report=attachments end
            end
            pcall(json.dump_file,'gothic_vr_body.json',{version='0.3.297',status=stable_body.status,stabilized_attachments=stabilized,attachments=attachments,attachment_error=not attachment_ok and tostring(attachment_error) or nil,source_location=diagnostic_vec(source_location),
                frame_shift=stable_body.frame_shift,head_offset=stable_body.head_offset,body_yaw_source=state.swim_pose and 'hmd_swim' or 'threshold',pawn_yaw=pawn:K2_GetActorRotation().Yaw,hmd_yaw=hmd_rotation.Yaw,hmd=diagnostic_vec(hmd),body=diagnostic_vec(location),yaw=rotation.Yaw,locked_bones=#stable_body.neutral},4)
        end
    end,error_trace)
    if not ok then
        if stable_body.ready and stable_body.neutral and stable_body.head_eye_local and
            (state.climbing or state.climb_exit_pawn==pawn) then
            stable_body.climb_recovery={pawn=pawn,source=stable_body.source,asset=stable_body.calibrated_asset,
                forward=cfg.forward,neutral=stable_body.neutral,eye=stable_body.head_eye_local,half=stable_body.capsule_half}
        end
        state.stable_body_retry=state.ticks+60;pcall(clear_stable_body)
        stable_body.status='Ошибка тела: '..tostring(err)
        pcall(json.dump_file,'gothic_vr_body.json',{version='0.3.328',stage=stable_body.stage,
            climbing=state.climbing,after_release=state.climb_exit_pawn==pawn,error=tostring(err)},4)
    end
end
local arm_preview={status='Тест локтя выключен',markers={}}
-- Wrist contact is solved first. Slide the elbow away from a wall crossed
-- by the proximal half of the forearm, keeping the tracked wrist in place.
function Core.clip_forearm(pawn,preview,solution)
    local old=preview.contact_pose
    if not old or old.tick~=state.ticks-1 or old.source~=preview.source or not solution then return end
    local elbow,wrist=solution.elbow,solution.wrist
    local travel=Core.distance(old.points[2],elbow)+Core.distance(old.points[3],wrist)
    if travel<.12 or travel>65 then return end
    local sys=uevr.api:find_uobject('Class /Script/Engine.KismetSystemLibrary'):get_class_default_object()
    local ignore={pawn}
    for actor in pairs(rig.actors) do if live(actor) then ignore[#ignore+1]=actor end end
    local color=StructObject.new(uevr.api:find_uobject('ScriptStruct /Script/CoreUObject.LinearColor'))
    local hit=StructObject.new(uevr.api:find_uobject('ScriptStruct /Script/Engine.HitResult'))
    for _,u in ipairs({0,.55}) do
        local a,b=old.points[2],old.points[3]
        local from=engine_vec(a.x+(b.x-a.x)*u,a.y+(b.y-a.y)*u,a.z+(b.z-a.z)*u)
        local to=engine_vec(elbow.x+(wrist.x-elbow.x)*u,elbow.y+(wrist.y-elbow.y)*u,elbow.z+(wrist.z-elbow.z)*u)
        local blocked
        blocked,hit=Core.world_sweep(pawn,sys,from,to,3.8,ignore,hit,color)
        if blocked then
            local comp={}
            local statics=uevr.api:find_uobject('Class /Script/Engine.GameplayStatics'):get_class_default_object()
            statics:BreakHitResult(hit,{},{},{},{},{},{},{},{},{},{},comp,{},{},{},{},{},{},{})
            if live(comp.result) and comp.result.Mobility==0 then
                local n=Core.surface_normal(diagnostic_vec(hit.ImpactNormal))
                if n then
                    local press=-((to.X-from.X)*n.x+(to.Y-from.Y)*n.y+(to.Z-from.Z)*n.z)
                    local shift=math.min(10,math.max(0,press)*(1-hit.Time)/(1-u))
                    elbow.x=elbow.x+n.x*shift;elbow.y=elbow.y+n.y*shift;elbow.z=elbow.z+n.z*shift
                end
            end
        end
    end
end
local function clear_arm_preview()
    destroy_visual(arm_preview.model);arm_preview.model=nil;arm_preview.model_due=nil
    for _,obj in pairs(arm_preview.markers) do destroy_visual(obj) end
    arm_preview.markers={};arm_preview.source=nil;arm_preview.last_bend=nil
end
-- The source pose is still sampled every frame. Reuse the world transform for
-- location, rotation and the local stretch axis before writing the IK solution.
function Core.apply_arm_pose(obj,source,upper,lower,hand,shoulder,solution,shared,km,preview)
    local u=source:GetSocketTransform(upper,0)
    local l=source:GetSocketTransform(lower,0)
    local wrist=source:GetSocketLocation(hand)
    local a,b,c=diagnostic_vec(u.Translation),diagnostic_vec(l.Translation),diagnostic_vec(wrist)
    local uq=Core.turn_quat(Core.relative(b,a),Core.relative(solution.elbow,shoulder))
    local lq=Core.turn_quat(Core.relative(c,b),Core.relative(solution.wrist,solution.elbow))
    assert(uq and lq,'Не удалось вычислить поворот руки')
    local upper_axis=diagnostic_vec(km:InverseTransformLocation(u,l.Translation))
    local lower_axis=diagnostic_vec(km:InverseTransformLocation(l,wrist))
    local us=Core.longitudinal_scale(upper_axis,solution.stretch)
    local ls=Core.longitudinal_scale(lower_axis,solution.stretch)
    local cross=Core.longitudinal_scale(lower_axis,1/1.16)
    ls.x=ls.x*cross.x/1000*1.16;ls.y=ls.y*cross.y/1000*1.16;ls.z=ls.z*cross.z/1000*1.16
    local unit=shared and .001 or 1
    local component_scale=obj:K2_GetComponentScale()
    local function place(bone,transform,delta,position,scale)
        local q=transform.Rotation
        local result=Core.quat_mul(delta,{x=q.X,y=q.Y,z=q.Z,w=q.W})
        q.X,q.Y,q.Z,q.W=result.x,result.y,result.z,result.w
        -- On a uniformly scaled mesh the world transform composed below is exactly
        -- equivalent to component-space scale plus world-space position and rotation.
        if component_scale.X>0 and component_scale.X==component_scale.Y and component_scale.X==component_scale.Z then
            local t,s=transform.Translation,transform.Scale3D
            t.X,t.Y,t.Z=position.x,position.y,position.z
            local k=component_scale.X*unit
            s.X,s.Y,s.Z=scale.x*k,scale.y*k,scale.z*k
            obj:SetBoneTransformByName(bone,transform,0)
        else
            obj:SetBoneScaleByName(bone,engine_vec(scale.x*unit,scale.y*unit,scale.z*unit),1)
            obj:SetBoneLocationByName(bone,engine_vec(position.x,position.y,position.z),0)
            obj:SetBoneRotationByName(bone,km:Quat_Rotator(q),0)
        end
    end
    if not shared then obj:CopyPoseFromSkeletalComponent(source) end
    place(upper,u,uq,shoulder,us)
    place(lower,l,lq,solution.elbow,ls)
    obj:SetBoneLocationByName(hand,engine_vec(solution.wrist.x,solution.wrist.y,solution.wrist.z),0)
    if not preview.wrist_shape then
        local fingers=preview.seam_fingers
        preview.wrist_shape={x=160,y=160,z=160}
        if fingers and #fingers==5 then
            local hand_world=source:GetSocketTransform(hand,0)
            local i=diagnostic_vec(km:InverseTransformLocation(hand_world,source:GetSocketLocation(fingers[2])))
            local p=diagnostic_vec(km:InverseTransformLocation(hand_world,source:GetSocketLocation(fingers[5])))
            preview.wrist_shape=Core.wrist_seam_shape(i,p)
        end
    end
    local shape=preview.wrist_shape
    obj:SetBoneScaleByName(hand,engine_vec(shape.x*unit,shape.y*unit,shape.z*unit),1)
end
function Core.arm_markers(preview,pawn,points,enabled)
    if not enabled then
        for i,obj in pairs(preview.markers) do destroy_visual(obj);preview.markers[i]=nil end
        return
    end
    for i,pos in ipairs(points) do
        local obj=preview.markers[i]
        if not live(obj) then
            local cube=assert(uevr.api:find_uobject('StaticMesh /Engine/BasicShapes/Cube.Cube'))
            obj=new_visual(pawn,'StaticMeshComponent',cube,0,true,engine_vec(pos.x,pos.y,pos.z))
            preview.markers[i]=obj
            local size=i==2 and .05 or .025
            obj:SetWorldScale3D(engine_vec(size,size,size));obj:SetCastShadow(false)
            obj:SetHiddenInGame(false,false);obj:SetVisibility(true,false)
        end
        preview.move_hit=preview.move_hit or StructObject.new(uevr.api:find_uobject('ScriptStruct /Script/Engine.HitResult'))
        obj:K2_SetWorldLocation(engine_vec(pos.x,pos.y,pos.z),false,preview.move_hit,true)
    end
end
local function update_arm_model(pawn,source,shoulder,solution)
    if not cfg.arm_model then
        destroy_visual(arm_preview.model);arm_preview.model=nil;return
    end
    local shared=cfg.compact_arms and stable_body.ready and live(stable_body.obj)
    if shared and arm_preview.model then
        destroy_visual(arm_preview.model);arm_preview.model=nil
    end
    local obj=shared and stable_body.obj or arm_preview.model
    if shared and not arm_preview.seam_fingers then
        arm_preview.seam_fingers={}
        for _,name in ipairs({'thumb_01_l','index_01_l','middle_01_l','ring_01_l','pinky_01_l'}) do
            local bone=bone_named(source,name);if bone then table.insert(arm_preview.seam_fingers,bone) end
        end
    end
    if not live(obj) then
        obj=new_visual(pawn,'PoseableMeshComponent',source.SkeletalMesh,0,true,engine_vec(shoulder.x,shoulder.y,shoulder.z))
        arm_preview.model=obj
        arm_preview.wrist_shape=nil
        arm_preview.seam_fingers={}
        for _,name in ipairs({'thumb_01_l','index_01_l','middle_01_l','ring_01_l','pinky_01_l'}) do
            local bone=bone_named(source,name);if bone then table.insert(arm_preview.seam_fingers,bone) end
        end
        obj:SetComponentTickEnabled(true)
        for i=0,source:GetNumMaterials()-1 do obj:SetMaterial(i,source:GetMaterial(i)) end
        obj:SetWorldScale3D(engine_vec(.001,.001,.001));obj.BoundsScale=1000
        obj:CopyPoseFromSkeletalComponent(source)
        arm_preview.model_due=state.ticks+30
        return
    end
    if not shared then
    -- The collapsed torso must travel with the shoulder as well as the IK bones.
    -- Otherwise mixed torso/arm skin weights stretch back to the spawn location.
    local anchor=assert(rig.anchors[obj],'Нет опоры копии руки')
    arm_preview.move_hit=arm_preview.move_hit or StructObject.new(uevr.api:find_uobject('ScriptStruct /Script/Engine.HitResult'))
    anchor:K2_SetWorldLocation(engine_vec(shoulder.x,shoulder.y,shoulder.z),false,arm_preview.move_hit,true)
    if state.verbose_diagnostics and state.ticks%60==0 then arm_preview.anchor=diagnostic_vec(anchor:K2_GetComponentLocation()) end
    if state.ticks<arm_preview.model_due then return end
    end
    local bones=arm_preview.bones
    arm_preview.mathlib=arm_preview.mathlib or uevr.api:find_uobject('Class /Script/Engine.KismetMathLibrary'):get_class_default_object()
    local km=arm_preview.mathlib
    Core.apply_arm_pose(obj,source,bones.upperarm_l,bones.lowerarm_l,bones.hand_l,shoulder,solution,shared,km,arm_preview)
    arm_preview.seam_scale=arm_preview.seam_scale or engine_vec(.001,.001,.001)
    for _,bone in ipairs(arm_preview.seam_fingers or {}) do obj:SetBoneScaleByName(bone,arm_preview.seam_scale,1) end
    if obj.bHiddenInGame then obj:SetHiddenInGame(false,false) end
    if not obj.bVisible then obj:SetVisibility(true,false) end
end
-- Show the source animation on the body copy, including hand and fingers.
-- Each side yields its own independently tracked wrist and sleeve.
function Core.native_pick_visual(preview,hand,active)
    if active then
        if not preview.pick_hidden then preview.pick_hidden={} end
        local function hide(obj)
            if live(obj) and obj.bVisible then
                preview.pick_hidden[obj]=true
                obj:SetVisibility(false,false)
            end
        end
        hide(hand);hide(preview.model)
        preview.contact_pose=nil
        return true
    end
    if preview.pick_hidden then
        for obj in pairs(preview.pick_hidden) do
            if (obj==hand or obj==preview.model) and live(obj) then obj:SetVisibility(true,false) end
        end
        preview.pick_hidden=nil
    end
    return false
end
local function update_arm_preview(pawn)
    if Core.native_pick_visual(arm_preview,rig.clone,stable_body.ready and state.native_hands) then return end
    if state.arm_preview_retry and state.ticks<state.arm_preview_retry then return end
    if not cfg.arm_preview then
        if arm_preview.source or arm_preview.model or next(arm_preview.markers) then clear_arm_preview() end
        return
    end
    local ok,err=pcall(function()
        assert(live(rig.clone) and rig.hand_driver and rig.hand_driver.wrist,'Включите рабочую левую кисть 1:1')
        local source=character_mesh(pawn)
        if arm_preview.source~=source then
            clear_arm_preview()
            local bones={}
            for _,name in ipairs({'upperarm_l','lowerarm_l','hand_l'}) do
                bones[name]=assert(bone_named(source,name),'Не найдена кость '..name)
            end
            local a=diagnostic_vec(source:GetSocketLocation(bones.upperarm_l))
            local b=diagnostic_vec(source:GetSocketLocation(bones.lowerarm_l))
            local c=diagnostic_vec(source:GetSocketLocation(bones.hand_l))
            arm_preview.upper=Core.distance(a,b);arm_preview.lower=Core.distance(b,c)
            assert(arm_preview.upper>5 and arm_preview.upper<100 and arm_preview.lower>5 and arm_preview.lower<100,'Неожиданные длины костей руки')
            arm_preview.bones=bones;arm_preview.source=source
        end
        local shoulder_source=stable_body.ready and live(stable_body.obj) and stable_body.obj or source
        local shoulder=diagnostic_vec(shoulder_source:GetSocketLocation(arm_preview.bones.upperarm_l))
        local target=state.climb_wrist_l or Core.rebase_point(diagnostic_vec(rig.clone:GetSocketLocation(rig.hand_driver.wrist)),sampled_base,snapshot)
        local yaw=math.rad(stable_body.ready and stable_body.body_yaw or pawn:K2_GetActorRotation().Yaw)
        local pole={x=math.sin(yaw),y=-math.cos(yaw),z=-0.7}
        local solution=Core.reachable_arm(shoulder,target,pole,arm_preview.upper,arm_preview.lower)
        Core.clip_forearm(pawn,arm_preview,solution)
        assert(solution,'Вырожденное положение руки: переместите кисть немного в сторону')
        local points={shoulder,solution.elbow,solution.wrist}
        Core.arm_markers(arm_preview,pawn,points,not cfg.arm_model or state.verbose_diagnostics)
        update_arm_model(pawn,source,shoulder,solution)
        arm_preview.contact_pose={tick=state.ticks,source=source,points=points}
        arm_preview.status=string.format('Левая рука: плечо %.1f см, предплечье %.1f см; недосягаемость %.1f см',arm_preview.upper,arm_preview.lower,solution.error)
        if state.verbose_diagnostics and state.ticks%60==0 then
            pcall(json.dump_file,'gothic_vr_arm_ik.json',{version='0.3.297',anchor=arm_preview.anchor,model_enabled=cfg.arm_model,model_created=live(arm_preview.model) or false,upper=arm_preview.upper,lower=arm_preview.lower,
                shoulder=shoulder,target=target,elbow=solution.elbow,wrist=solution.wrist,stretch=solution.stretch,reach_error=solution.error,status=arm_preview.status},4)
        end
    end)
    if not ok then
        state.arm_preview_retry=state.ticks+60;pcall(clear_arm_preview)
        arm_preview.status='Ошибка теста локтя: '..tostring(err)
        pcall(json.dump_file,'gothic_vr_arm_ik.json',{version='0.3.297',error=tostring(err)},4)
    end
end
local right_arm_preview={status='Тест локтя выключен',markers={}}
local function clear_right_arm_preview()
    destroy_visual(right_arm_preview.model);right_arm_preview.model=nil;right_arm_preview.model_due=nil
    for _,obj in pairs(right_arm_preview.markers) do destroy_visual(obj) end
    right_arm_preview.markers={};right_arm_preview.source=nil;right_arm_preview.last_bend=nil
end
local function update_right_arm_model(pawn,source,shoulder,solution)
    if not cfg.right_arm_model then
        destroy_visual(right_arm_preview.model);right_arm_preview.model=nil;return
    end
    local shared=cfg.compact_arms and stable_body.ready and live(stable_body.obj)
    if shared and right_arm_preview.model then
        destroy_visual(right_arm_preview.model);right_arm_preview.model=nil
    end
    local obj=shared and stable_body.obj or right_arm_preview.model
    if shared and not right_arm_preview.seam_fingers then
        right_arm_preview.seam_fingers={}
        for _,name in ipairs({'thumb_01_r','index_01_r','middle_01_r','ring_01_r','pinky_01_r'}) do
            local bone=bone_named(source,name);if bone then table.insert(right_arm_preview.seam_fingers,bone) end
        end
    end
    if not live(obj) then
        obj=new_visual(pawn,'PoseableMeshComponent',source.SkeletalMesh,0,true,engine_vec(shoulder.x,shoulder.y,shoulder.z))
        right_arm_preview.model=obj
        right_arm_preview.wrist_shape=nil
        right_arm_preview.seam_fingers={}
        for _,name in ipairs({'thumb_01_r','index_01_r','middle_01_r','ring_01_r','pinky_01_r'}) do
            local bone=bone_named(source,name);if bone then table.insert(right_arm_preview.seam_fingers,bone) end
        end
        obj:SetComponentTickEnabled(true)
        for i=0,source:GetNumMaterials()-1 do obj:SetMaterial(i,source:GetMaterial(i)) end
        obj:SetWorldScale3D(engine_vec(.001,.001,.001));obj.BoundsScale=1000
        obj:CopyPoseFromSkeletalComponent(source)
        right_arm_preview.model_due=state.ticks+30
        return
    end
    if not shared then
    -- The collapsed torso must travel with the shoulder as well as the IK bones.
    -- Otherwise mixed torso/arm skin weights stretch back to the spawn location.
    local anchor=assert(rig.anchors[obj],'Нет опоры копии руки')
    right_arm_preview.move_hit=right_arm_preview.move_hit or StructObject.new(uevr.api:find_uobject('ScriptStruct /Script/Engine.HitResult'))
    anchor:K2_SetWorldLocation(engine_vec(shoulder.x,shoulder.y,shoulder.z),false,right_arm_preview.move_hit,true)
    if state.verbose_diagnostics and state.ticks%60==0 then right_arm_preview.anchor=diagnostic_vec(anchor:K2_GetComponentLocation()) end
    if state.ticks<right_arm_preview.model_due then return end
    end
    local bones=right_arm_preview.bones
    right_arm_preview.mathlib=right_arm_preview.mathlib or uevr.api:find_uobject('Class /Script/Engine.KismetMathLibrary'):get_class_default_object()
    local km=right_arm_preview.mathlib
    Core.apply_arm_pose(obj,source,bones.upperarm_r,bones.lowerarm_r,bones.hand_r,shoulder,solution,shared,km,right_arm_preview)
    right_arm_preview.seam_scale=right_arm_preview.seam_scale or engine_vec(.001,.001,.001)
    for _,bone in ipairs(right_arm_preview.seam_fingers or {}) do obj:SetBoneScaleByName(bone,right_arm_preview.seam_scale,1) end
    if obj.bHiddenInGame then obj:SetHiddenInGame(false,false) end
    if not obj.bVisible then obj:SetVisibility(true,false) end
end
local function update_right_arm_preview(pawn)
    if Core.native_pick_visual(right_arm_preview,rig.right_driver and rig.right_driver.obj,stable_body.ready and state.native_hands) then return end
    if state.right_arm_preview_retry and state.ticks<state.right_arm_preview_retry then return end
    if not cfg.right_arm_preview then
        if right_arm_preview.source or right_arm_preview.model or next(right_arm_preview.markers) then clear_right_arm_preview() end
        return
    end
    local ok,err=pcall(function()
        assert(rig.right_driver and live(rig.right_driver.obj) and rig.right_driver.wrist,'Включите рабочую правую кисть 1:1')
        local source=character_mesh(pawn)
        if right_arm_preview.source~=source then
            clear_right_arm_preview()
            local bones={}
            for _,name in ipairs({'upperarm_r','lowerarm_r','hand_r'}) do
                bones[name]=assert(bone_named(source,name),'Не найдена кость '..name)
            end
            local a=diagnostic_vec(source:GetSocketLocation(bones.upperarm_r))
            local b=diagnostic_vec(source:GetSocketLocation(bones.lowerarm_r))
            local c=diagnostic_vec(source:GetSocketLocation(bones.hand_r))
            right_arm_preview.upper=Core.distance(a,b);right_arm_preview.lower=Core.distance(b,c)
            assert(right_arm_preview.upper>5 and right_arm_preview.upper<100 and right_arm_preview.lower>5 and right_arm_preview.lower<100,'Неожиданные длины костей руки')
            right_arm_preview.bones=bones;right_arm_preview.source=source
        end
        local shoulder_source=stable_body.ready and live(stable_body.obj) and stable_body.obj or source
        local shoulder=diagnostic_vec(shoulder_source:GetSocketLocation(right_arm_preview.bones.upperarm_r))
        local target=state.climb_wrist_r or Core.rebase_point(diagnostic_vec(rig.right_driver.obj:GetSocketLocation(rig.right_driver.wrist)),sampled_base,snapshot)
        local yaw=math.rad(stable_body.ready and stable_body.body_yaw or pawn:K2_GetActorRotation().Yaw)
        local pole={x=-math.sin(yaw),y=math.cos(yaw),z=-0.7}
        local solution=Core.reachable_arm(shoulder,target,pole,right_arm_preview.upper,right_arm_preview.lower)
        Core.clip_forearm(pawn,right_arm_preview,solution)
        assert(solution,'Вырожденное положение руки: переместите кисть немного в сторону')
        local points={shoulder,solution.elbow,solution.wrist}
        Core.arm_markers(right_arm_preview,pawn,points,not cfg.right_arm_model or state.verbose_diagnostics)
        update_right_arm_model(pawn,source,shoulder,solution)
        right_arm_preview.contact_pose={tick=state.ticks,source=source,points=points}
        right_arm_preview.status=string.format('Правая рука: плечо %.1f см, предплечье %.1f см; недосягаемость %.1f см',right_arm_preview.upper,right_arm_preview.lower,solution.error)
        if state.verbose_diagnostics and state.ticks%60==0 then
            pcall(json.dump_file,'gothic_vr_right_arm_ik.json',{version='0.3.297',anchor=right_arm_preview.anchor,model_enabled=cfg.right_arm_model,model_created=live(right_arm_preview.model) or false,upper=right_arm_preview.upper,lower=right_arm_preview.lower,
                shoulder=shoulder,target=target,elbow=solution.elbow,wrist=solution.wrist,stretch=solution.stretch,reach_error=solution.error,status=right_arm_preview.status},4)
        end
    end)
    if not ok then
        state.right_arm_preview_retry=state.ticks+60;pcall(clear_right_arm_preview)
        right_arm_preview.status='Ошибка теста локтя: '..tostring(err)
        pcall(json.dump_file,'gothic_vr_right_arm_ik.json',{version='0.3.297',error=tostring(err)},4)
    end
end
local contact={count=0,active=false,status='Контакты выключены',swing={},hits=0,events={}}
local function hit_actor(hit)
    local statics=uevr.api:find_uobject('Class /Script/Engine.GameplayStatics'):get_class_default_object()
    local actor,component={},{}
    -- UEVR reflected out-parameters are returned in table.result.
    statics:BreakHitResult(hit,{},{},{},{},{},{},{},{},{},actor,component,{},{},{},{},{},{},{})
    if live(actor.result) then return actor.result end
    if live(component.result) then return component.result:GetOwner() end
end
local pickup={l={},r={}}
pickup.air=require('gothic_air_catch').new({
    world=function(a)
        local level=live(a) and a:get_outer()
        return live(level) and level:get_outer() or nil
    end,
    position=function(a)
        local comp=a:GetCollisionComponent()
        if live(comp) then return diagnostic_vec(comp:K2_GetComponentLocation()) end
    end,
    eligible=function(a)
        return live(a) and not a.bHidden and not rig.actors[a] and a~=pickup.l.actor and a~=pickup.r.actor
            and live(a.RootComponent) and a.RootComponent.Mobility==2 and not live(a.RootComponent.AttachParent)
    end,
    surface=function(a,p)
        local comp=a:GetCollisionComponent()
        if not live(comp) or comp:GetOwner()~=a then return end
        local out={}
        local gap=comp:GetClosestPointOnCollision(engine_vec(p.x,p.y,p.z),out,'None')
        if gap==0 then return 0,p end
        if gap and gap>0 then return gap,diagnostic_vec(out.result or out) end
    end,
    clear=function(a,p,q)
        if Core.distance(p,q)<.1 then return true end
        local pawn=pickup.runtime_pawn
        if not live(pawn) then return false end
        local sys=uevr.api:find_uobject('Class /Script/Engine.KismetSystemLibrary'):get_class_default_object()
        local color=StructObject.new(uevr.api:find_uobject('ScriptStruct /Script/CoreUObject.LinearColor'))
        local hit=StructObject.new(uevr.api:find_uobject('ScriptStruct /Script/Engine.HitResult'))
        local ignore={pawn,a}
        for visual in pairs(rig.actors) do ignore[#ignore+1]=visual end
        return not sys:LineTraceSingle(pawn,engine_vec(p.x,p.y,p.z),engine_vec(q.x,q.y,q.z),0,false,ignore,0,hit,true,color,color,0)
    end,
})
pickup.prop_fit=require('gothic_grip_fit')
pickup.prop_grips=pickup.prop_fit.index(require('gothic_grip_catalog'))
local wheel={nodes={},models={}}
package.loaded['gothic_station_tools']=nil
package.loaded['gothic_station_effects']=nil
package.loaded['gothic_station_alchemy']=nil
package.loaded['gothic_station_cauldron']=nil
package.loaded['gothic_waterpipe']=nil
pickup.waterpipe=require('gothic_waterpipe')
pickup.station_tools=require('gothic_station_tools')
function Core.stop_station_tools(abandon)
    if pickup.recipe_cards then pickup.recipe_cards.close(abandon) end
    if state.station_session then
        if state.station_session.kind=='waterpipe' then pickup.waterpipe.reset(abandon) end
        if abandon then pickup.station_tools.abandon() else pickup.station_tools.reset() end
    end
    state.station_session=nil;state.station_work=nil;state.station_candidate=nil;state.station_bound=nil
    state.station_pose_l=nil;state.station_pose_r=nil
    state.station_grip_l=nil;state.station_grip_r=nil;state.station_profile_l=nil;state.station_profile_r=nil
end
pickup.station_paths={waterpipe={'Interactive_WaterPipe'},pan={'Food/Interactive_Pan'},pot={'Interactive_Cauldron'},
    alchemy={'Interactive_AlchemyLab_b','Interactive_AlchemyLab_Swamp_b','Interactive_AlchemyLab_XardasTower_b'}}
function pickup.station_owner(pawn,session)
    if live(session.actor) then return session.actor end
    if state.ticks<(session.scan or 0) then return end
    session.scan=state.ticks+12
    local class=uevr.api:find_uobject('Class /Script/G1R.InteractiveObjectActor')
    local interactive=uevr.api:find_uobject('Class /Script/G1R.InteractiveComponent')
    if not class or not interactive then return end
    local origin=pawn:K2_GetActorLocation()
    local points,seen={},{}
    local selected
    local function inspect(actor,known)
        if not live(actor) or seen[actor] or not actor:is_a(class) then return end
        local typed=known or pickup.station_tools.classify('',actor:get_full_name())
        if not typed then
            local ok,definition=pcall(function() return actor:GetInteractiveObjectDefinition() end)
            if ok and live(definition) then typed=pickup.station_tools.classify('',definition:get_full_name()) end
        end
        if typed~=session.kind then return end
        seen[actor]=true
        local ok,owner=pcall(function()
            local comp=actor:GetComponentByClass(interactive)
            return live(comp) and comp:GetActorToInteract() or nil
        end)
        if not ok then owner=nil end
        if owner==pawn then selected=actor;return end
        if live(owner) then return end
        local p=actor:K2_GetActorLocation()
        local x,y,z=p.X-origin.X,p.Y-origin.Y,p.Z-origin.Z
        local planar=math.sqrt(x*x+y*y)
        if planar>165 or math.abs(z)>145 then return end
        local forward=pawn:GetActorForwardVector()
        if planar>45 and (x*forward.X+y*forward.Y)<-.2*planar then return end
        points[#points+1]={actor=actor,p=p,distance=math.sqrt(planar*planar+z*z)}
    end
    local sensors=uevr.api:find_uobject('Class /Script/G1R.InteractSensor')
    local sensor=sensors and pawn:GetComponentByClass(sensors)
    if live(sensor) then pcall(function() inspect(sensor:GetNearestInteraction()) end) end
    if not selected then
        local sys=uevr.api:find_uobject('Class /Script/Engine.KismetSystemLibrary'):get_class_default_object()
        local out={}
        sys:SphereOverlapActors(pawn,origin,230,{0,1,2,3,4,5},class,{pawn},out)
        for _,actor in ipairs(out.result or out) do pcall(inspect,actor) end
    end
    -- Some stations have no overlap once their interaction menu opens. Keep only
    -- the world instances of the corresponding cooked Blueprint, never its CDO.
    if not selected then
        if state.ticks<(session.next_world_scan or 0) then return end
        session.next_world_scan=state.ticks+90
        for _,path in ipairs(pickup.station_paths[session.kind] or {}) do
            local short=path:match('[^/]+$')
            local bp=uevr.api:find_uobject('BlueprintGeneratedClass /Game/InteractiveObjects/'..path..'.'..short..'_C')
            if live(bp) then
                for _,actor in ipairs(pickup.world_actors(pawn,bp)) do pcall(inspect,actor,session.kind) end
            end
        end
    end
    if selected then session.actor=selected;session.source='interactee';return selected end
    -- An unassigned component cannot establish ownership. Resolve only an
    -- unambiguous station of the active action in the player's immediate reach.
    table.sort(points,function(a,b) return a.distance<b.distance end)
    if points[1] and (not points[2] or points[2].distance-points[1].distance>=35) then
        local best=points[1]
        local sys=uevr.api:find_uobject('Class /Script/Engine.KismetSystemLibrary'):get_class_default_object()
        local characters=uevr.api:find_uobject('Class /Script/G1R.GothicCharacter')
        if not live(characters) then return end
        local nearby={}
        sys:SphereOverlapActors(pawn,best.p,210,{2},characters,{pawn},nearby)
        for _,other in ipairs(nearby.result or nearby) do
            if live(other) and other~=pawn then
                local ok,working=pcall(function()
                    local ai=other.Mesh:GetAnimInstance()
                    local montage=ai and ai:GetCurrentActiveMontage()
                    if not live(montage) then return false end
                    local name=montage:get_full_name():lower()
                    local k=pickup.station_tools.classify(name,'') or (name:find('cookpan',1,true) and 'pan')
                    if k~=session.kind then return false end
                    local p=other:K2_GetActorLocation()
                    local x,y,z=p.X-best.p.X,p.Y-best.p.Y,p.Z-best.p.Z
                    return x*x+y*y+z*z<=(best.distance+35)^2
                end)
                if ok and working then return end
            end
        end
        session.actor=best.actor;session.source='local_station';return session.actor
    end
end
function pickup.station_tick(pawn,dt,controller)
    local tools=pickup.station_tools
    local montage=state.station_montage
    local kind=montage and montage~='' and tools.classify(montage,'') or nil
    if not kind and state.action_pawn==pawn then kind=state.station_action end
    local pipe_actor,pipe_source
    if cfg.enabled and cfg.arm_model and cfg.right_arm_model and stable_body.ready and (not kind or kind=='waterpipe') then
        pipe_actor,pipe_source=pickup.waterpipe.owner(pawn,controller,kind=='waterpipe',
            state.native_interaction_pawn==pawn or state.furniture_pawn==pawn,state.ticks,live)
        if pipe_source then kind='waterpipe' end
    end
    local entering
    if kind then
        -- Exact section FNames from the three cooked player crafting montages.
        local ok,section=pcall(function()
            return state.frame_anim:Montage_GetCurrentSection(state.frame_montage):to_string():lower():gsub('%z','')
        end)
        entering=ok and (section=='enterstation' or kind=='waterpipe' and section=='entry')
        if kind=='waterpipe' then
            -- The paired interaction and ASC may still be live between montage
            -- sections. Only an actual exit section releases the tracking.
            if ok and section:find('exit',1,true) then kind=nil end
        elseif not ok or not (entering or section=='idle' or section=='craftingitem' or
            section=='breaker' or section:match('^breaker_%d+$')) then kind=nil end
    end
    local left,right=rig.hand_driver,rig.right_driver
    if not kind or not cfg.enabled or not cfg.arm_model or not cfg.right_arm_model or not stable_body.ready or
        not left or not right or not live(rig.clone) or not live(right.obj) or not left.wrist or not right.wrist or
        not live(stable_body.source) or state.downed_pawn or dialogue_input.active then
        if kind=='waterpipe' and cfg.enabled then
            pickup.waterpipe.note('waiting_for_tracked_hands',dialogue_input.active and 'dialogue' or 'rig')
        end
        if state.station_session then Core.stop_station_tools(false) end
        return
    end
    local s=state.station_session
    if s and (s.kind~=kind or s.pawn~=pawn or s.left~=rig.clone or s.right~=right.obj or entering and state.station_candidate) then
        Core.stop_station_tools(false);s=nil
    end
    if not s then
        s={kind=kind,pawn=pawn,left=rig.clone,right=right.obj}
        state.station_session=s
        s.left_finger=bone_named(rig.clone,'middle_01_l') or left.palm_index
        s.right_finger=bone_named(right.obj,'middle_01_r') or right.palm_index
    end
    if pipe_actor then s.actor=pipe_actor;s.source=pipe_source end
    local found,actor=pcall(pickup.station_owner,pawn,s)
    if kind=='waterpipe' and (not found or not live(actor)) then
        pickup.waterpipe.note('waiting_for_player_pipe',found and 'interaction_has_no_actor' or tostring(actor))
    end
    if entering then
        -- The selected interactee can be cleared as the recipe menu takes focus.
        -- Remember the player's station on entry, while the native reach still owns the hands.
        return
    end
    -- Controller tracking belongs to both arms for the entire working section.
    -- Prop availability only determines finger grips and contact with the rim.
    state.station_candidate=true;state.station_work=true;state.crafting_menu=kind~='waterpipe'
    state.native_hands=nil;state.station_bound=false;state.station_pose_l=nil;state.station_pose_r=nil
    state.station_grip_l=nil;state.station_grip_r=nil
    -- contact_hand normally removes its previous displacement later in the tick.
    -- The station must sample uncorrected controller poses before computing its rim contact.
    for _,side in ipairs({'l','r'}) do
        local obj=side=='l' and s.left or s.right
        local c=pickup[side].contact
        if c and c.shift and c.obj==obj and c.base then
            s.hit=s.hit or StructObject.new(uevr.api:find_uobject('ScriptStruct /Script/Engine.HitResult'))
            obj:K2_SetRelativeLocation(engine_vec(c.base.x,c.base.y,c.base.z),false,s.hit,true)
            c.shift=nil
        end
    end
    local ctx={kind=kind,pawn=pawn,station=found and actor or nil,station_source=s.source,mesh=stable_body.source,
        left=s.left,right=s.right,left_wrist=left.wrist,right_wrist=right.wrist,left_finger=s.left_finger,right_finger=s.right_finger,
        left_anchor=rig.anchors[s.left],right_anchor=rig.anchors[s.right],
        left_joints=left.fingers,right_joints=right.fingers,
        right_pinch=kind=='alchemy' and pickup.bow_pinch(right) or nil,
        grip_right=state.control_grip_r==true and not state.mute_grip_r,dt=dt,live=live,asset=pickup.ember_asset,vec=engine_vec}
    if kind=='waterpipe' then
        ctx.right_index=right.palm_index;ctx.right_pinky=right.palm_pinky
        ctx.tracker=stable_body.tracker;ctx.spawn=new_visual;ctx.destroy=destroy_visual
        state.station_bound=pickup.waterpipe.update(ctx)
        state.station_grip_r=state.station_bound
        if state.station_bound and s.pipe_joints~=right.fingers then
            s.pipe_pose=pickup.waterpipe.grip(right.fingers)
            s.pipe_joints=right.fingers
        end
        state.station_pose_r=state.station_bound and s.pipe_pose or nil
        state.station_profile_r=pickup.grips.tool
        return
    end
    state.station_bound=tools.update(ctx)==true
    if state.station_bound then
        state.station_pose_l,state.station_pose_r=tools.poses()
        state.station_grip_l,state.station_grip_r=tools.grips()
        state.station_profile_l=kind=='alchemy' and pickup.grips.flask_neck or kind=='pot' and pickup.grips.ladle or pickup.grips.tool
        state.station_profile_r=kind=='alchemy' and pickup.grips.small_pinch or kind=='pot' and pickup.grips.ladle or pickup.grips.tool
    end
end
package.loaded['gothic_twohand_handles']=nil
pickup.handle_spans=require('gothic_twohand_handles')
package.loaded['gothic_crossbow_bolt']=nil
pickup.crossbow_preview=require('gothic_crossbow_bolt').new(function() return rig end,pickup,uevr.api,live,engine_vec,Core.crossbow_nocks)
state.crossbow_input={}
package.loaded['gothic_gaze']=nil
pickup.gaze=require('gothic_gaze').new(uevr.api,live,engine_vec,Core.rebase_point,Core.wrap_angle,hit_actor,
    function(pawn)
        local cache=pickup.push_cache
        if cache and state.ticks-cache.tick<=20 and cache.world==pawn:get_outer():get_outer() then return cache.list end
    end,
    function(ignore)
        for actor in pairs(rig.actors) do if live(actor) then ignore[#ignore+1]=actor end end
        for _,hand in ipairs({pickup.l,pickup.r}) do
            if live(hand.actor) then ignore[#ignore+1]=hand.actor end
            if live(hand.menu_visual) then ignore[#ignore+1]=hand.menu_visual end
        end
    end)
package.loaded['gothic_lute']=nil
package.loaded['gothic_lute_music']=nil
pickup.lute_shape=require('gothic_lute')
do
    -- UEVR adds the profile's scripts directory only while loading a script.
    -- Retain the constructor before it restores the game's package.path.
    local loaded,module=pcall(require,'gothic_lute_music')
    local factory=loaded and type(module)=='table' and module.new
    pickup.lute_audio=loaded and type(module)=='table' and type(module.mix)=='table'
        and type(module.tick_mix)=='function' and type(module.reset_mix)=='function' and module or nil
    local function silent() end
    local unavailable={source='unavailable',update=silent,stop=silent}
    local cause
    if type(factory)~='function' then
        cause=loaded and 'gothic_lute_music.new is missing' or tostring(module)
        factory=nil
    end
    function pickup.new_lute_music()
        if factory then
            local ok,session=pcall(factory,live,engine_vec)
            if ok and type(session)=='table' and type(session.update)=='function' and type(session.stop)=='function' then
                return session
            end
            cause=ok and 'Invalid lute music session' or tostring(session)
        end
        if unavailable.error~=cause then
            unavailable.error=cause
            pcall(json.dump_file,'gothic_vr_lute_error.json',{stage='audio_init',error=cause},0)
        end
        return unavailable
    end
end
package.loaded['gothic_torch_shadows']=nil
pickup.torch_shadows=require('gothic_torch_shadows')
pickup.torch_shadows.install()
-- The game Tick keeps a short list of actual wood instances near this player.
-- Run the ordinary sweep first so a nearer rock, wall or NPC retains its hit.
function pickup.trunk_hit(pawn,sys,from,to,radius,ignore,hit,color,exact)
    if exact and hit.Time<=0 then return exact,hit end
    local runtime=pickup.runtime
    if not runtime or pickup.runtime_pawn~=pawn then return exact,hit end
    local c=pickup.trunks
    if not c or c.runtime~=runtime then
        c={runtime=runtime,tick=-1,count=0,hits=0}
        pickup.trunks=c
    end
    if c.tick~=state.ticks then
        c.tick=state.ticks
        c.count=live(runtime) and runtime:GetVRWoodCount() or 0
    end
    if c.count<=0 then return exact,hit end
    local key=c.first==hit and 'second' or 'first'
    if not c[key] then
        c[key]=StructObject.new(uevr.api:find_uobject('ScriptStruct /Script/Engine.HitResult'))
    end
    local wood=c[key]
    local limit=exact and hit.Time or 1
    if runtime:SweepVRWood(from,to,radius or .1,limit,wood) and (not exact or wood.Time<limit) then
        c.hits=c.hits+1
        return true,wood
    end
    return exact,hit
end
function pickup.wood_diagnostic()
    local c=pickup.trunks
    if not json or not c or c.runtime~=pickup.runtime then return end
    local courtyard=c.runtime:IsVRYardTreeReady()
    if c.reported_count==c.count and c.reported_hits==c.hits and c.reported_error==pickup.trunk_error and c.reported_yard==courtyard then return end
    c.reported_yard=courtyard
    c.reported_count=c.count;c.reported_hits=c.hits;c.reported_error=pickup.trunk_error
    json.dump_file('gothic_vr_tree_contact.json',{version='0.3.297',tick=state.ticks,
        candidates=c.count,courtyard_ready=courtyard,hits=c.hits,error=pickup.trunk_error,mesh=c.runtime.VRWoodMesh:to_string(),
        approximate=c.runtime.VRWoodApproximate,instance=c.runtime.VRWoodInstance},0)
end
function Core.world_sweep(pawn,sys,from,to,radius,ignore,hit,color)
    local exact
    if radius then exact=sys:SphereTraceSingle(pawn,from,to,radius,0,true,ignore,0,hit,true,color,color,0)
    else exact=sys:LineTraceSingle(pawn,from,to,0,true,ignore,0,hit,true,color,color,0) end
    if pickup.trunk_retry and state.ticks<pickup.trunk_retry then return exact,hit end
    local ok,found,chosen=pcall(pickup.trunk_hit,pawn,sys,from,to,radius,ignore,hit,color,exact)
    if ok then pickup.trunk_error=nil;return found,chosen end
    pickup.trunk_retry=state.ticks+30
    if found~=pickup.trunk_error then
        pickup.trunk_error=found
        if json then pcall(json.dump_file,'gothic_vr_tree_contact.json',{error=tostring(found),tick=state.ticks},0) end
    end
    return exact,hit
end
pickup.world_sweep=Core.world_sweep
wheel.perf={enabled=true,elapsed=0,frames=0,reads=0,samples={},over_budget=0,text="Waiting for samples"}
function wheel.perf_tick(dt)
    local perf=wheel.perf
    if not perf.enabled or dt<=0 then return end
    perf.elapsed=perf.elapsed+dt;perf.frames=perf.frames+1
    perf.samples[perf.frames]=dt
    if dt>1/60 then perf.over_budget=perf.over_budget+1 end
    if perf.elapsed<1 then return end
    local ms=1000*perf.elapsed/perf.frames
    table.sort(perf.samples)
    local p95=1000*perf.samples[math.ceil(perf.frames*.95)]
    local over=100*perf.over_budget/perf.frames
    perf.samples={};perf.over_budget=0
    perf.frames=0;perf.elapsed=0;perf.reads=perf.reads+1
    if perf.reads%4==1 then pcall(json.dump_file,'gothic_vr_monitor_alive.json',{tick=perf.reads},0) end
    local ok,m=pcall(json.load_file,'gothic_vr_metrics.json')
    if not ok or type(m)~='table' then m={} end
    if m.timestamp~=perf.stamp then perf.stamp=m.timestamp;perf.changed=perf.reads end
    if perf.reads-(perf.changed or 0)>5 then m={} end
    if _G.GothicVR_record_monitor_sample then _G.GothicVR_record_monitor_sample(m) end
    local function fmt(v,pattern) return type(v)=='number' and string.format(pattern,v) or '--' end
    perf.text=string.format('Game %.0f FPS   %.1f ms   p95 %.1f ms\n>16.7 ms: %.0f%%',1000/ms,ms,p95,over)
        ..'\nGPU '..fmt(m.gpu,'%.0f%%')..'   VRAM '..fmt(m.used,'%.1f')..'/'..fmt(m.total,'%.1f')..' GiB'
        ..'\nSteamVR '..fmt(m.hmd_hz,'%.0f')..' Hz   compositor '..fmt(m.compositor,'%.1f')..' ms'
        ..'\nHMD vsync-to-light '..fmt(m.display,'%.1f')..' ms'
end
if cb.on_frame then cb.on_frame(function()
    if not wheel.perf.enabled then return end
    imgui.push_style_color(2,0x99000000)
    imgui.begin_window('GothicVR performance',true,1+2+32+64+256)
    imgui.text(wheel.perf.text)
    imgui.end_window()
    imgui.pop_style_color(1)
end) end
package.loaded['gothic_menu_pointer']=nil -- Reset scripts must load the updated module too.
local menu_pointer=require('gothic_menu_pointer')
package.loaded['gothic_paper_map']=nil
pickup.paper_ink=require('gothic_paper_map').new(uevr.api,live,engine_vec,new_visual)
package.loaded['gothic_menu_placement']=nil
menu_pointer.placement=require('gothic_menu_placement').new(menu_pointer,vr,uevr.api,live)
menu_pointer.placement.can_compensate=function()
    return cfg.enabled and snapshot~=nil and not state.loading and not state.death_menu
        and not dialogue_input.active and not pickup.magic_aim and not (pickup.bow and pickup.bow.aim)
end
function menu_pointer.restore_overlay()
    menu_pointer.placement.play_view(false)
    if menu_pointer.dialogue_saved then
        for key,value in pairs(menu_pointer.dialogue_saved) do vr.set_mod_value(key,value) end
        menu_pointer.dialogue_saved=nil
    end
    if pickup.magic_view then
        vr.set_mod_value('UI_FollowView',pickup.magic_view);pickup.magic_view=nil
    end
end
menu_pointer.placement.before_open=menu_pointer.restore_overlay
package.loaded['gothic_target_label']=nil
pickup.target_label=require('gothic_target_label').new(uevr.api,live,engine_vec,new_visual,menu_pointer.visible)
function menu_pointer.hide()
    if live(menu_pointer.beam) then menu_pointer.beam:SetVisibility(false,false) end
end
function menu_pointer.world(point)
    assert(live(stable_body.tracker),'Нет HMD tracker')
    local hp,hq=UEVR_Vector3f.new(),UEVR_Quaternionf.new();vr.get_pose(vr.get_hmd_index(),hp,hq)
    local local_point=menu_pointer.rotate({x=-hq.x,y=-hq.y,z=-hq.z,w=hq.w},{x=point.x-hp.x,y=point.y-hp.y,z=point.z-hp.z})
    local km=uevr.api:find_uobject('Class /Script/Engine.KismetMathLibrary'):get_class_default_object()
    local tr=km:MakeTransform(stable_body.tracker:K2_GetComponentLocation(),stable_body.tracker:K2_GetComponentRotation(),engine_vec(1,1,1))
    return km:TransformLocation(tr,engine_vec(-local_point.z*100,local_point.x*100,local_point.y*100))
end
function menu_pointer.ray()
    local p,q=UEVR_Vector3f.new(),UEVR_Quaternionf.new()
    vr.get_pose(vr.get_right_controller_index(),p,q)
    local d=menu_pointer.rotate(q,{x=0,y=0,z=-1})
    local driver=rig.right_driver;local obj=driver and driver.obj
    if live(obj) and live(stable_body.tracker) then
        driver.pointer_tip=driver.pointer_tip or bone_named(obj,'index_03_r') or driver.palm_index or driver.wrist
        if driver.pointer_tip then
            local tip=obj:GetSocketLocation(driver.pointer_tip)
            local km=uevr.api:find_uobject('Class /Script/Engine.KismetMathLibrary'):get_class_default_object()
            local tr=km:MakeTransform(stable_body.tracker:K2_GetComponentLocation(),stable_body.tracker:K2_GetComponentRotation(),engine_vec(1,1,1))
            local local_tip=km:InverseTransformLocation(tr,tip)
            if driver.wrist and driver.palm_index and driver.palm_pinky then
                local w=obj:GetSocketLocation(driver.wrist)
                local i=obj:GetSocketLocation(driver.palm_index)
                local k=obj:GetSocketLocation(driver.palm_pinky)
                local local_w=km:InverseTransformLocation(tr,w)
                local local_knuckles=km:InverseTransformLocation(tr,engine_vec((i.X+k.X)*.5,(i.Y+k.Y)*.5,(i.Z+k.Z)*.5))
                local hp,hq=UEVR_Vector3f.new(),UEVR_Quaternionf.new();vr.get_pose(vr.get_hmd_index(),hp,hq)
                local along=menu_pointer.rotate(hq,{x=local_knuckles.Y-local_w.Y,y=local_knuckles.Z-local_w.Z,z=local_w.X-local_knuckles.X})
                local length=math.sqrt(along.x^2+along.y^2+along.z^2)
                if length>1 then d={x=along.x/length,y=along.y/length,z=along.z/length} end
            end
            local hp,hq=UEVR_Vector3f.new(),UEVR_Quaternionf.new();vr.get_pose(vr.get_hmd_index(),hp,hq)
            local offset=menu_pointer.rotate(hq,{x=local_tip.Y/100,y=local_tip.Z/100,z=-local_tip.X/100})
            -- Inverse of menu_pointer.world: originate at the rendered finger,
            -- palm-root direction stays independent of finger curl.
            return {x=hp.x+offset.x+d.x*.012,y=hp.y+offset.y+d.y*.012,z=hp.z+offset.z+d.z*.012},d
        end
    end
    return {x=p.x+d.x*.04,y=p.y+d.y*.04,z=p.z+d.z*.04},d
end
function menu_pointer.draw(a,b)
    local pawn=uevr.api:get_local_pawn(0)
    if not live(pawn) then return end
    if not live(menu_pointer.beam) then
        local cube=uevr.api:find_uobject('StaticMesh /Engine/BasicShapes/Cube.Cube')
        menu_pointer.beam=new_visual(pawn,'StaticMeshComponent',cube,2,true,a)
        menu_pointer.beam:SetCastShadow(false)
    end
    local obj=menu_pointer.beam
    local km=uevr.api:find_uobject('Class /Script/Engine.KismetMathLibrary'):get_class_default_object()
    local hit=StructObject.new(uevr.api:find_uobject('ScriptStruct /Script/Engine.HitResult'))
    obj:K2_SetWorldLocation(engine_vec((a.X+b.X)*.5,(a.Y+b.Y)*.5,(a.Z+b.Z)*.5),false,hit,true)
    obj:K2_SetWorldRotation(km:FindLookAtRotation(a,b),false,hit,true)
    obj:SetWorldScale3D(engine_vec(Core.distance(diagnostic_vec(a),diagnostic_vec(b))/100,.002,.002))
    obj:SetVisibility(true,false)
end
pickup.leg_animation={}
function pickup.park_climb_animation()
    local a=pickup.leg_animation
    if a.running then
        if live(a.mesh) then a.mesh:SetComponentTickEnabled(false) end
        a.running=false;a.rate=0
    end
end
stable_body.climb_pose=function(pawn,body,source,dt,km)
    local a=pickup.leg_animation
    if not state.climbing and not a.running then return end
    local ok,err=pcall(function()
        if a.retry and state.ticks<a.retry then return end
        if not state.climbing then
            pickup.park_climb_animation()
            return
        end
        if live(a.mesh) and (a.pawn~=pawn or a.skinned_asset~=source.SkeletalMesh) then
            destroy_visual(a.mesh);a.mesh=nil;a.running=false
        end
        if not live(a.asset) then
            local name='A_Man_Climb_Up_C_01'
            local path='/Game/AnimLibrary/Humanoid/Man/Traversal/WallClimbing/CycleClimbing/'..name..'.'..name
            a.asset=pickup.ember_asset('AnimSequence',path)
            assert(live(a.asset),'Climb cycle unavailable: '..path)
            pcall(json.dump_file,'gothic_vr_climb_animation.json',{selected=path,status='ready'},0)
        end
        if not live(a.mesh) then
            assert(a.asset.Skeleton==source.SkeletalMesh.Skeleton,'Climb skeleton mismatch')
            a.mesh=new_visual(pawn,'SkeletalMeshComponent',source.SkeletalMesh,0,true,pawn:K2_GetActorLocation())
            a.pawn=pawn;a.skinned_asset=source.SkeletalMesh
            a.mesh:SetCollisionEnabled(0);a.mesh:SetVisibility(false,false);a.mesh:SetHiddenInGame(true,false);a.mesh:SetCastShadow(false)
            a.mesh.VisibilityBasedAnimTickOption=0
            a.mesh:PlayAnimation(a.asset,true)
            a.mesh:SetComponentTickEnabled(true)
            a.running=true
            local bones={}
            for i=0,body:GetNumBones()-1 do
                local b=body:GetBoneName(i);local n=b:to_string():lower()
                if n:find('thigh',1,true) or n:find('calf',1,true) or n:find('foot',1,true) or n:find('ball',1,true) or n:find('toe',1,true) then bones[#bones+1]=b end
            end
            a.bones=bones
            return
        end
        if not a.running then a.mesh:SetComponentTickEnabled(true);a.running=true end
        local pelvis=assert(stable_body.swim_landmarks and stable_body.swim_landmarks.pelvis,'Climb pelvis unavailable')
        local native=a.mesh:GetSocketTransform(pelvis,2).Translation
        local target=body:GetBoneLocationByName(pelvis,1)
        a.mesh:SetPlayRate(a.rate or 0)
        for _,bone in ipairs(a.bones) do
            local t=a.mesh:GetSocketTransform(bone,2)
            t.Translation.X=t.Translation.X+target.X-native.X
            t.Translation.Y=t.Translation.Y+target.Y-native.Y
            t.Translation.Z=t.Translation.Z+target.Z-native.Z
            body:SetBoneTransformByName(bone,t,1)
        end
        if stable_body.swim_legs then
            Core.pose_swim_feet(body,stable_body.swim_legs,nil,nil,0,km,pickup)
        end
    end)
    if not ok then
        if live(a.mesh) then pcall(function() a.mesh:SetComponentTickEnabled(false) end) end
        a.running=false;a.retry=state.ticks+450
        -- A partially configured sampler must be rebuilt after the cooldown.
        a.skinned_asset=nil
        pcall(json.dump_file,'gothic_vr_climb_animation.json',{error=tostring(err)},0)
    end
end
pickup.climb={}
function pickup.climb_capture(pawn,side)
    if not live(stable_body.tracker) then return nil end
    local raw,q=UEVR_Vector3f.new(),UEVR_Quaternionf.new()
    vr.get_pose(side=='l' and vr.get_left_controller_index() or vr.get_right_controller_index(),raw,q)
    local hp,hq=UEVR_Vector3f.new(),UEVR_Quaternionf.new();vr.get_pose(vr.get_hmd_index(),hp,hq)
    local km=uevr.api:find_uobject('Class /Script/Engine.KismetMathLibrary'):get_class_default_object()
    local tr=km:MakeTransform(engine_vec(0,0,0),stable_body.tracker:K2_GetComponentRotation(),engine_vec(1,1,1))
    local basis={}
    for _,axis in ipairs({{x=1,y=0,z=0},{x=0,y=1,z=0},{x=0,y=0,z=1}}) do
        local v=menu_pointer.rotate({x=-hq.x,y=-hq.y,z=-hq.z,w=hq.w},axis)
        basis[#basis+1]=diagnostic_vec(km:TransformDirection(tr,engine_vec(-v.z,v.x,v.y)))
    end
    return {raw={x=raw.x,y=raw.y,z=raw.z},pawn=diagnostic_vec(pawn:K2_GetActorLocation()),basis=basis}
end
function pickup.release_climb_hand(h)
    local v=h.climb and h.climb.visual
    if v then
        state['climb_wrist_'..v.side]=nil
        state['climb_hand_'..v.side]=false
        if live(v.obj) then
            local hit=StructObject.new(uevr.api:find_uobject('ScriptStruct /Script/Engine.HitResult'))
            v.obj:SetAbsolute(v.location,v.rotation,v.scale)
            v.obj:K2_SetRelativeTransform(v.relative,false,hit,true)
        end
    end
    if h.contact then h.contact.shift=nil;h.contact.last=nil;h.contact.raw=nil end
    h.climb=nil
end
function pickup.end_climb()
    local c=pickup.climb
    if live(c.movement) then
        c.movement:SetMovementMode(3,0) -- Falling: release must never leave the pawn suspended.
        state.climb_exit_pawn=c.pawn
    end
    pickup.release_climb_hand(pickup.l);pickup.release_climb_hand(pickup.r)
    pickup.climb={};state.climbing=false
    if pickup.leg_animation and pickup.leg_animation.running then pcall(pickup.park_climb_animation) end
end
function pickup.climb_tick(pawn,dt)
    local c=pickup.climb
    if not c.pawn and not pickup.l.climb and not pickup.r.climb then return end
    if c.pawn and c.pawn~=pawn then pickup.end_climb();c=pickup.climb end
    local before=diagnostic_vec(pawn:K2_GetActorLocation())
    local sum={x=0,y=0,z=0};local count=0
    for _,side in ipairs({'l','r'}) do
        local h=pickup[side];local a=h.climb
        if a then
            if not pickup.climb_enabled or not cfg.enabled or not state.hmd_active or state.native_hands or state.menu_active or dialogue_input.active or wheel.open or state.melee_drawn or not state['grip_'..side] or not live(a.actor) or not a.tracking then
                pickup.release_climb_hand(h)
            else
                local raw,q=UEVR_Vector3f.new(),UEVR_Quaternionf.new()
                vr.get_pose(side=='l' and vr.get_left_controller_index() or vr.get_right_controller_index(),raw,q)
                local target=Core.climb_target(a.tracking,{x=raw.x,y=raw.y,z=raw.z})
                if target and Core.climb_step(target,before,dt) then
                    sum.x=sum.x+target.x;sum.y=sum.y+target.y;sum.z=sum.z+target.z;count=count+1
                else pickup.release_climb_hand(h) end
            end
        end
    end
    if count==0 then if c.movement then pickup.end_climb() end;return end
    if not c.movement then
        local m=assert(pawn.CharacterMovement,'Нет движения для лазания')
        assert(m:get_class():find_function('SetMovementMode'),'Нет SetMovementMode')
        c.pawn=pawn;c.movement=m
        m:SetMovementMode(5,0)
    end
    state.climbing=true
    c.movement:StopMovementImmediately()
    local step=Core.climb_step({x=sum.x/count,y=sum.y/count,z=sum.z/count},before,dt)
    if not step then pickup.end_climb();return end
    local hit=StructObject.new(uevr.api:find_uobject('ScriptStruct /Script/Engine.HitResult'))
    pawn:K2_SetActorLocation(engine_vec(before.x+step.x,before.y+step.y,before.z+step.z),true,hit,false)
    local after=diagnostic_vec(pawn:K2_GetActorLocation())
    pickup.leg_animation.rate=math.min(1.5,Core.distance(after,before)/math.max(dt or .02,.001)/80)
    if snapshot then snapshot.x=snapshot.x+after.x-before.x;snapshot.y=snapshot.y+after.y-before.y;snapshot.z=snapshot.z+after.z-before.z end
    c.report_time=(c.report_time or 0)+(dt or 0)
    if json and c.report_time>=1 then
        c.report_time=0
        pcall(json.dump_file,'gothic_vr_climb.json',{version='0.3.297',hands=count,step=step,
            actual=Core.relative(after,before),source='tracking_translation',world_pinned=true},0)
    end
end
function pickup.vertical_tick(pawn)
    if state.weapon_toggle then
        local command=state.weapon_toggle
        state.weapon_toggle=nil
        if cfg.enabled and state.hmd_active and not state.menu_active and not state.ui_blocked and
           not state.interacting and not state.climbing and not state.native_hands and not wheel.open and
           not dialogue_input.active and not menu_pointer.blocking and not menu_pointer.overlay and
           live(pickup.runtime) and pickup.runtime_pawn==pawn then
            pickup.runtime:QueueVRWeaponCommand(command)
        end
    end
    local action=state.vertical_action;state.vertical_action=nil
    if state.menu_active or state.ui_blocked or state.native_interaction_pawn==pawn or state.interacting then return end
    if not action or not cfg.enabled or dialogue_input.active or wheel.open then return end
    if state.climbing then
        if action==1 then
            local movement=pawn.CharacterMovement
            local velocity=movement and movement.JumpZVelocity or 420
            if type(velocity)~='number' or velocity<100 or velocity>1200 then velocity=420 end
            pickup.end_climb()
            -- Require a fresh grip press before grabbing again after the launch.
            pickup.l.down=state.grip_l==true;pickup.r.down=state.grip_r==true
            pawn:LaunchCharacter(engine_vec(0,0,velocity),false,true)
        end
        return
    end
    if state.swim_pose then
        local water=pickup.water
        if action==1 and state.swim_floor and water and water.pawn==pawn and not state.menu_active then
            local now=Core.profile_clock()
            if now>=(water.kick_ready or 0) then
                water.kick_until=now+.32;water.kick_ready=now+.85
            end
        end
        return
    end
    if action==1 then pawn:UnCrouch(false);pawn:Jump();state.jump_release=true
    else if pawn.bIsCrouched then pawn:UnCrouch(false) else pawn:Crouch(false) end end
end
function pickup.magic_item(h)
    local id=(h.menu_id or ''):lower()
    return h.menu_def and (id:find('_rune_',1,true) or id:find('_scroll_',1,true))~=nil
end
-- Only hand-mounted presentations are moved. Original sockets and pooled
-- component ownership stay with the game so montage notify cleanup still works.
function pickup.restore_magic_effects()
    if not pickup.magic_fx then return end
    for c,old in pairs(pickup.magic_fx or {}) do
        pcall(pickup.restore_spell_emitter,c,old)
    end
    pickup.magic_fx=nil;pickup.magic_fx_due=nil
end
function pickup.restore_spell_emitter(c,old)
    if live(c) and c.AttachParent==old.parent and c.AttachSocketName:to_string()==old.socket and
        (old.heal or c[old.field]==old.asset) and old.last and Core.distance(diagnostic_vec(c.RelativeLocation),old.last)<.05 then
        c:K2_SetRelativeLocation(engine_vec(old.pos.x,old.pos.y,old.pos.z),false,old.hit,true)
    end
end
function pickup.cast_emitters(pawn)
    if not state.magic_cast then pickup.restore_magic_effects();return end
    local fx=pickup.magic_fx or {};pickup.magic_fx=fx
    if state.ticks>=(pickup.magic_fx_due or 0) then
        pickup.magic_fx_due=state.ticks+5
        local seen={}
        for _,mesh in pairs({pawn.Mesh,stable_body.source}) do
            if live(mesh) and not seen[mesh] then
                seen[mesh]=true
                for _,c in ipairs(mesh.AttachChildren or {}) do
                    if live(c) and not fx[c] then
                        local socket=c.AttachSocketName:to_string()
                        local side=socket:lower():match('^hand_([lr])$') or socket:lower():match('^hand_socket_([lr])$')
                            or socket:lower():match('^weapon_([lr])$')
                        if side then
                            local actor=c:GetOwner()
                            local heal=live(actor) and actor~=pawn and actor.RootComponent==c and actor:get_full_name():lower():find('healvisual',1,true)~=nil
                            local class=c:get_class():get_full_name():lower()
                            local field=class:find('niagaracomponent',1,true) and 'Asset'
                                or class:find('particlesystemcomponent',1,true) and 'Template'
                            local asset=field and c[field]
                            local path=live(asset) and asset:get_full_name():lower() or ''
                            if heal or (path:find('magic',1,true) or path:find('spell',1,true)) and c:IsActive() then
                                fx[c]={parent=mesh,socket=socket,side=side,heal=heal,asset=asset,field=field,pos=diagnostic_vec(c.RelativeLocation),
                                    hit=StructObject.new(uevr.api:find_uobject('ScriptStruct /Script/Engine.HitResult'))}
                            end
                        end
                    end
                end
            end
        end
    end
    local palms={}
    for c,old in pairs(fx) do
        if not live(c) or c.AttachParent~=old.parent or c.AttachSocketName:to_string()~=old.socket
            or not old.heal and (c[old.field]~=old.asset or not c:IsActive()) then
            pickup.restore_spell_emitter(c,old);fx[c]=nil
        else
            local p=palms[old.side] or pickup.spell_palm(old.side)
            if p then
                palms[old.side]=p
                c:K2_SetWorldLocation(engine_vec(p.x,p.y,p.z),false,old.hit,true)
                old.last=diagnostic_vec(c.RelativeLocation)
            end
        end
    end
end
function pickup.magic_bridge_info(bridge,casting)
    if pickup.magic_native_version==nil then
        pickup.magic_native_version=0
        if bridge:get_class():find_function('GetVRBridgeVersion') then
            pickup.magic_native_version=bridge:GetVRBridgeVersion()
        end
    end
    if pickup.magic_native_version>=204 and
        (state.ticks>=(pickup.magic_info_due or 0) or pickup.magic_info_cast~=casting) then
        pickup.magic_info_due=state.ticks+30;pickup.magic_info_cast=casting
        pickup.magic_info_hooks=bridge:GetVRMagicHookCount()
        pickup.magic_info_launches=bridge:GetVRMagicLaunchCount()
    end
    return pickup.magic_native_version,pickup.magic_info_hooks or -1,pickup.magic_info_launches or -1
end
function pickup.spell_palm(side)
    local d=side=='l' and rig.hand_driver or rig.right_driver
    local hand=side=='l' and rig.clone or (d and d.obj)
    if not d or not live(hand) or not d.palm_index or not d.palm_pinky then return end
    local w=hand:GetSocketLocation(d.wrist)
    local i=hand:GetSocketLocation(d.palm_index)
    local p=hand:GetSocketLocation(d.palm_pinky)
    local center={x=w.X*.5+(i.X+p.X)*.25,y=w.Y*.5+(i.Y+p.Y)*.25,z=w.Z*.5+(i.Z+p.Z)*.25}
    return Core.rebase_point(center,sampled_base,snapshot)
end
-- UEVR exposes rows starting at zero, and sol's four-element float arrays
-- use Lua container indices. Unavailable/invalid optics use the conservative fallback.
function Core.chain_view_limits(vr)
    local x,y
    for eye=0,1 do
        local p=UEVR_Matrix4x4f.new()
        vr.get_ue_projection_matrix(eye,p)
        local dx,dy=math.abs(p[0][1]),math.abs(p[1][2])
        if dx<.05 or dy<.05 then return end
        local a,b=(1-math.abs(p[2][1]))/dx,(1-math.abs(p[2][2]))/dy
        if not (a>.2 and a<4 and b>.2 and b<4) then return end
        x=x and math.min(x,a) or a;y=y and math.min(y,b) or b
    end
    return x,y
end
function pickup.magic_pose(pawn,h)
    if not live(stable_body.tracker) then return end
    local side=(h and h==pickup.l or not h and cfg.weapon_left) and 'l' or 'r'
    local palm=pickup.spell_palm(side)
    if not palm then return end
    local origin=engine_vec(palm.x,palm.y,palm.z)
    local raw=diagnostic_vec(stable_body.tracker:K2_GetComponentLocation())
    local eyes=Core.rebase_point(raw,sampled_base,snapshot)
    local eye=engine_vec(eyes.x,eyes.y,eyes.z)
    local dir=stable_body.tracker:GetForwardVector()
    local far=Core.rebase_point({x=raw.x+dir.X*10000,y=raw.y+dir.Y*10000,z=raw.z+dir.Z*10000},sampled_base,snapshot)
    local target=engine_vec(far.x,far.y,far.z)
    local sys=uevr.api:find_uobject('Class /Script/Engine.KismetSystemLibrary'):get_class_default_object()
    local hit=StructObject.new(uevr.api:find_uobject('ScriptStruct /Script/Engine.HitResult'))
    local color=StructObject.new(uevr.api:find_uobject('ScriptStruct /Script/CoreUObject.LinearColor'))
    local ignore={pawn};for actor in pairs(rig.actors) do ignore[#ignore+1]=actor end
    if sys:LineTraceSingle(pawn,eye,target,0,false,ignore,0,hit,true,color,color,0) then
        local point=hit.ImpactPoint
        target=engine_vec(point.X,point.Y,point.Z) -- HitResult uses Vector_NetQuantize; bridge requires Vector.
    end
    local bridge=pickup.inventory_bridge()
    if pickup.chain_ready then
        if not pickup.chain_x then
            local ok,x,y=pcall(Core.chain_view_limits,vr)
            pickup.chain_x,pickup.chain_y=ok and x or .70,ok and y or .70
        end
        local right=stable_body.tracker:GetRightVector()
        local rp=Core.rebase_point({x=raw.x+right.X,y=raw.y+right.Y,z=raw.z+right.Z},sampled_base,snapshot)
        bridge:SetVRChainView(pawn,eye,engine_vec(far.x-eyes.x,far.y-eyes.y,far.z-eyes.z),
            engine_vec(rp.x-eyes.x,rp.y-eyes.y,rp.z-eyes.z),pickup.chain_x,pickup.chain_y)
        pickup.chain_submitted=true
        if (state.ticks or 0)%12==0 and bridge.VRChainCasts~=(pickup.chain_casts or 0) then
            pickup.chain_casts=bridge.VRChainCasts
            pcall(json.dump_file,'gothic_vr_chain_lightning.json',{approved=pickup.chain_casts,
                target=bridge.VRChainLastTarget,half_tangents={pickup.chain_x,pickup.chain_y}},0)
        end
    elseif pickup.chain_submitted then
        bridge:ClearVRChainView();pickup.chain_submitted=nil
    end
    if pickup.magic_bridge_available==nil then
        pickup.magic_bridge_available=bridge:get_class():find_function('SetVRMagicPose')~=nil
    end
    if pickup.magic_bridge_available then bridge:SetVRMagicPose(pawn,origin,target) end
    local native_version,hooks,launches=pickup.magic_bridge_info(bridge,state.magic_cast==true)
    local phase=native_version>=204 and (state.magic_cast and 'casting' or 'ready') or 'restart required'
    state.magic_native_status=native_version>=204 and 'Игровой модуль магии загружен' or 'Магия: нужен полный перезапуск игры (не Reset scripts)'
    if pickup.magic_pose_phase~=phase or pickup.magic_launches~=launches or pickup.magic_hooks~=hooks then
        pickup.magic_hooks=hooks
        pickup.magic_launches=launches
        pickup.magic_pose_phase=phase
        local spawned=nil
        if native_version>=247 then spawned=bridge.VRMagicSpawnCount end
        local placement
        if native_version>=248 then
            local expected=diagnostic_vec(bridge.VRMagicStartExpected)
            local after=diagnostic_vec(bridge.VRMagicStartAfter)
            placement={early=bridge.VRMagicEarlyStarts,deferred=bridge.VRMagicLateStarts,
                before=diagnostic_vec(bridge.VRMagicStartBefore),palm=expected,after=after,
                error_cm=Core.distance(expected,after),age_s=bridge.VRMagicStartAge}
        end
        pcall(json.dump_file,'gothic_vr_magic_pose.json',{version='0.3.297',phase=phase,native_version=native_version,launches=launches,hooks=hooks,palm_spawns=spawned,placement=placement,origin=diagnostic_vec(origin),target=diagnostic_vec(target),side=side},4)
    end
end

function pickup.end_magic(controller,pawn)
    pcall(pickup.restore_magic_effects)
    -- Keep the existing 0.2s lease for a projectile born as the last scroll is consumed.
    state.magic_cast=false
    state.magic_ready=false;state.magic_holding=false
    if pickup.magic_view then pcall(function() vr.set_mod_value('UI_FollowView',pickup.magic_view) end);pickup.magic_view=nil end
    if pickup.magic_aim then
        local saved=pickup.magic_aim;pickup.magic_aim=nil
        pickup.release_aim_heading(saved,pawn,controller)
        pcall(function() vr.set_aim_method(saved.method) end)
        pcall(function() vr.set_mod_value('VR_AimModifyPlayerControlRotation',saved.modify) end)
        pcall(function() vr.set_mod_value('VR_AimInterp',saved.interp) end)
    end
end
function pickup.release_aim_heading(aim,pawn,controller)
    if not (aim and aim.last_aim) then return end
    if controller and aim.controller==controller and aim.pawn==pawn then
        local control=controller:GetControlRotation()
        local native=state.native_interaction_pawn==pawn or state.interacting or dialogue_input.active
        -- An interaction may already have set a new heading. Preserve it.
        if not native or math.abs(Core.wrap_angle(control.Yaw-aim.last_aim))<.01 then
            control.Yaw=aim.base_yaw;controller:SetControlRotation(control)
        end
    end
    aim.last_aim=nil
end
function pickup.magic_tick(pawn,controller,dt)
    pickup.chain_ready=false
    local h=pickup.magic_item(pickup.r) and pickup.r or (pickup.magic_item(pickup.l) and pickup.l or nil)
    state.magic_ready=false
    local native=false;local native_id=''
    pcall(function()
        local carry=pawn:GetCarryComponent()
        local def=carry and carry:GetEquippedItemDefinition()
        if live(def) and live(carry:GetItemVisual()) then
            native_id=def:get_full_name():lower()
            native=native_id:find('_rune_',1,true)~=nil or native_id:find('_scroll_',1,true)~=nil
        end
    end)
    if state.crossbow_active or state.menu_active or dialogue_input.active or not cfg.enabled or state.native_interaction_pawn==pawn or state.interacting then h=nil;native=false end
    if not h and not native then pickup.end_magic(controller,pawn);return end
    state.magic_holding=true
    state.magic_fire_key=state.magic_fire_key or 'Gamepad_RightTrigger'
    local inv=pawn:GetInventory()
    if h and not h.magic_attempted then
        h.magic_attempted=true
        state.magic_fire_key='Gamepad_RightTrigger'
        pcall(function()
            local contexts=uevr.api:find_uobject('Class /Script/EnhancedInput.InputMappingContext')
            for _,context in ipairs(contexts:get_objects_matching(false)) do
                for _,mapping in ipairs(context.Mappings) do
                    if live(mapping.Action) and mapping.Action:get_full_name():find('IA_Ability_Combat_Fire',1,true) then
                        local key=mapping.Key.KeyName:to_string()
                        if key:find('Gamepad_',1,true) then state.magic_fire_key=key;return end
                    end
                end
            end
        end)
        local ok,accepted=pcall(function()
            assert(inv:get_class():find_function('EquipWeaponOfClass'),'Нет EquipWeaponOfClass')
            return inv:EquipWeaponOfClass(h.menu_def)
        end)
        h.magic_equipped=ok and accepted~=false
        h.magic_wait=.6
        h.magic_count=nil
        pcall(function() h.magic_count=inv:CountItemsOfClass(h.menu_def,5) end)
        pcall(json.dump_file,'gothic_vr_magic.json',{version='0.3.297',item=h.menu_id,equipped=h.magic_equipped,fire_key=state.magic_fire_key,result=tostring(accepted)},0)
    end
    if h then h.magic_wait=math.max(0,(h.magic_wait or 0)-dt) end
    if not native then return end
    -- Magic updates before the bow. Release the previous weapon's UEVR options
    -- before recording their original values for the new owner.
    if pickup.bow and pickup.bow.aim then pickup.end_bow(controller,pawn) end
    if h and h.magic_count and h.magic_count>0 and h.menu_id:lower():find('_scroll_',1,true) then
        local ok,count=pcall(function() return inv:CountItemsOfClass(h.menu_def,5) end)
        if ok and count<h.magic_count then pickup.clear_menu(h);return end
    end
    if not pickup.magic_view then
        menu_pointer.placement.play_view(false)
        pickup.magic_view=tostring(menu_pointer.setting('UI_FollowView','false'))
        pcall(function() vr.set_mod_value('UI_FollowView','true') end)
    end
    if not pickup.magic_aim then
        pickup.magic_aim={method=vr.get_aim_method(),modify=tostring(menu_pointer.setting('VR_AimModifyPlayerControlRotation','false')),interp=tostring(menu_pointer.setting('VR_AimInterp','true'))}
        pickup.magic_aim.pawn=pawn;pickup.magic_aim.controller=controller
        pickup.magic_aim.base_yaw=snapshot and snapshot.yaw or controller:GetControlRotation().Yaw
        vr.set_aim_method(0) -- Keep HMD yaw free; our camera and control rotation already apply head tracking.
        vr.set_mod_value('VR_AimModifyPlayerControlRotation','false')
        vr.set_mod_value('VR_AimInterp','false')
    end
    if live(stable_body.tracker) then
        local aim=stable_body.tracker:K2_GetComponentRotation()
        controller:SetControlRotation(aim)
        pickup.magic_aim.last_aim=aim.Yaw
        if state.verbose_diagnostics and state.ticks%60==0 then pcall(json.dump_file,'gothic_vr_magic_aim.json',{version='0.3.297',native_item=native_id,hmd={pitch=aim.Pitch,yaw=aim.Yaw},aim_method=vr.get_aim_method(),ui_follow=menu_pointer.setting('UI_FollowView','unknown')},0) end
    end
    pickup.cast_hand=h
    pickup.chain_ready=native_id:find('_rune_chainlightning',1,true)~=nil or native_id:find('_scroll_chainlightning',1,true)~=nil
    state.magic_ready=true
end
function pickup.present_magic(pawn)
    if not state.magic_ready then return end
    local pose_ok,pose_err=pcall(pickup.magic_pose,pawn,pickup.cast_hand)
    if not pose_ok and pickup.magic_pose_error~=tostring(pose_err) then
        pickup.magic_pose_error=tostring(pose_err)
        pcall(json.dump_file,'gothic_vr_magic_pose.json',{version='0.3.297',error=tostring(pose_err)},4)
    end
    local fx_ok,fx_err=pcall(pickup.cast_emitters,pawn)
    if not fx_ok and pickup.magic_emitter_error~=tostring(fx_err) then
        pickup.magic_emitter_error=tostring(fx_err)
        pcall(json.dump_file,'gothic_vr_magic_emitters.json',{error=tostring(fx_err)},4)
    end
end
function pickup.update_camera_turn(pawn,controller,dt)
    smooth_turn.age=smooth_turn.age+dt
    local aim=pickup.magic_aim or (pickup.bow and pickup.bow.aim)
    if aim and (aim.pawn~=pawn or aim.controller~=controller or aim.last_aim==nil) then aim=nil end
    if dialogue_input.active or state.menu_active or state.native_interaction_pawn==pawn or state.interacting then
        pickup.release_aim_heading(aim,pawn,controller)
        smooth_turn.yaw=nil;smooth_turn.pawn=nil
        return
    end
    if state.ui_blocked and not aim then
        smooth_turn.yaw=nil;smooth_turn.pawn=nil
        return
    end
    if not cfg.smooth_turn and not aim then smooth_turn.yaw=nil;smooth_turn.pawn=nil;return end
    local control=controller:GetControlRotation()
    local yaw=control.Yaw
    if aim then
        -- Gothic aims using absolute tracked yaw. Feeding that back into the
        -- stereo tracking origin applies the same physical head turn every tick.
        yaw=aim.base_yaw
        if not cfg.smooth_turn and not state.ui_blocked then yaw=yaw+Core.wrap_angle(control.Yaw-aim.last_aim) end
    end
    local turn=cfg.smooth_turn and not state.ui_blocked and smooth_turn.age<.15 and smooth_turn.axis or 0
    smooth_turn.yaw=Core.wrap_angle(yaw+turn*90*math.min(dt,.1))
    smooth_turn.pawn=pawn
    if aim then aim.base_yaw=smooth_turn.yaw end
    if turn~=0 and not aim then
        control.Yaw=smooth_turn.yaw;controller:SetControlRotation(control)
    end
end
pickup.bow={}
function wheel.preview(pawn,index,texture)
    local id=texture:match('%.T_ItemIcon_([%w_]+)$')
    local folders={ItFo_Potion_Health_02='Potion',ItMw_2H_Axe_Pickaxe='Weapons/2Handed',ItMw_1H_Sword_Broad_01='Weapons/1Handed'}
    if not folders[id] then return end
    local name='SM_'..id
    local folder='/Game/Assets/Items/'..folders[id]
    local package=folder..'/'..name
    local path=package..'.'..name
    local asset=uevr.api:find_uobject('StaticMesh '..path)
    if not asset then
        local data=StructObject.new(assert(uevr.api:find_uobject('ScriptStruct /Script/CoreUObject.AssetData'),'AssetData недоступен'))
        local strings=uevr.api:find_uobject('Class /Script/Engine.KismetStringLibrary'):get_class_default_object()
        local function fname(value) return strings:Conv_StringToName(value) end
        data.PackageName=fname(package)
        data.PackagePath=fname(folder)
        data.AssetName=fname(name)
        data.AssetClassPath.PackageName=fname('/Script/Engine')
        data.AssetClassPath.AssetName=fname('StaticMesh')
        local registry=assert(uevr.api:find_uobject('Class /Script/AssetRegistry.AssetRegistryHelpers')):get_class_default_object()
        local sys=uevr.api:find_uobject('Class /Script/Engine.KismetSystemLibrary'):get_class_default_object()
        local ref=registry:ToSoftObjectPath(data)
        local loaded=pcall(function() sys:LoadAsset_Blocking(ref) end)
        asset=uevr.api:find_uobject('StaticMesh '..path) or registry:GetAsset(data)
        assert(live(asset) and asset:is_a(uevr.api:find_uobject('Class /Script/Engine.StaticMesh')),'Не загружен '..path..' (LoadAsset: '..tostring(loaded)..')')
    end
    local bounds=asset:GetBounds()
    local ext=bounds.BoxExtent
    local diameter=2*math.max(ext.X,ext.Y,ext.Z)
    if diameter<=0 then return end
    local scale=6/diameter
    local point=diagnostic_vec(wheel.nodes[index]:K2_GetComponentLocation())
    local origin=bounds.Origin
    local pos=engine_vec(point.x-origin.X*scale,point.y-origin.Y*scale,point.z-origin.Z*scale)
    local obj=new_visual(pawn,'StaticMeshComponent',asset,0,true,pos)
    wheel.models[index]={obj=obj,scale=scale}
    obj:SetWorldScale3D(engine_vec(scale,scale,scale));obj:SetCastShadow(false)
    assert(obj:K2_AttachToComponent(wheel.tracker,'None',1,1,1,false),'Не удалось привязать модель ячейки')
    obj:SetHiddenInGame(false,false);obj:SetVisibility(true,false)
    wheel.nodes[index]:SetVisibility(false,false)
    return name
end
function wheel.close(park)
    wheel.open=false;state.wheel_toggle=false;state.wheel_pressed_at=nil
    for i,m in pairs(wheel.models) do pcall(destroy_visual,m.obj);wheel.models[i]=nil end
    if wheel.open_measure then wheel.report_open('closed') end
    local pool=wheel.pool
    if park and pool and live(pool.owner) and rig.owned[pool.root]==pool.owner then
        pool.owner:SetActorHiddenInGame(true)
        if pool.attached then pool.root:K2_DetachFromComponent(1,1,1,false);pool.attached=false end
        if wheel.slot and live(wheel.nodes[wheel.slot]) then
            local size=Core.wheel_layout.icon
            wheel.nodes[wheel.slot]:SetWorldScale3D(engine_vec(size,size,1))
        end
    else
        -- The planes belong to this single actor; destroying its root also removes its children.
        if pool and rig.owned[pool.root]==pool.owner then pcall(destroy_visual,pool.root) end
        wheel.nodes={};wheel.pool=nil;wheel.icons=nil
    end
    wheel.pending_icons=nil;wheel.native_slots=nil;wheel.ids=nil;wheel.classes=nil;wheel.refresh=0;wheel.icons_checked=false;wheel.side=nil;wheel.slot=nil
    wheel.points=nil;wheel.tracker=nil;wheel.math=nil
end
function wheel.definition(slot)
    if not live(slot) then return end
    local function as_item(value)
        if not live(value) then return end
        for _,v in ipairs({value:get_class(),value}) do
            local id=v:get_full_name():match('/Script/Angelscript%.(It[%w_]+)$')
            if id then return id,v end
        end
    end
    local ok,item=pcall(function() return slot.Item end)
    if ok then local id,cls=as_item(item);if id then return id,cls end end
    local data=slot['Inventory Slot Data']
    if not live(data) then return end
    local field=data:get_class():get_child_properties()
    while field do
        local kind=field:get_class():get_name()
        if kind=='ObjectProperty' or kind=='ClassProperty' then
            local id,cls=as_item(data[field:get_fname():to_string()])
            if id then return id,cls end
        end
        field=field:get_next()
    end
end

function wheel.container(pawn)
    if not live(wheel.container_library) then
        for _,name in ipairs({'DataModuleLibrary','GothicDataModuleLibrary','DataModuleFunctionLibrary'}) do
            local cls=uevr.api:find_uobject('Class /Script/G1R.'..name)
            if cls and cls:find_function('GetContainerDataModule') then wheel.container_library=cls:get_class_default_object();break end
        end
    end
    assert(live(wheel.container_library),'Нет GetContainerDataModule')
    return assert(wheel.container_library:GetContainerDataModule(pawn),'Нет контейнера героя')
end
function wheel.native_entries(pawn)
    if not wheel.bowls_enabled then
        local ok=pcall(function() pickup.inventory_bridge():EnableVRBowls() end)
        wheel.bowls_enabled=ok
    end
    local bridge_class=uevr.api:find_uobject('ASClass /Script/Angelscript.GothicVRInventoryBridge') or uevr.api:find_uobject('Class /Script/Angelscript.GothicVRInventoryBridge')
    assert(bridge_class,'Не найден GothicVR Inventory Bridge')
    local bridge=bridge_class:get_class_default_object()
    local entries,report={},{}
    for index=1,10 do
        local kind=index==1 and 3 or (index==2 and 4 or 5)
        local slot=index>2 and index-3 or 0
        local row={index=index,inventory=kind,requested_slot=slot}
        report[index]=row
        local ok,err=pcall(function()
            local cls=bridge:GetSlotItem(pawn,kind,slot)
            row.result=tostring(cls)
            if live(cls) then
                local full=cls:get_full_name();row.class=full
                local id=full:match('%.(It[%w_]+)$')
                -- GetSlotItem already matched m_Id==slot for QuickItems.
                -- Melee/Ranged return the first equipped item, whose ID may differ.
                local slot_id=kind==5 and slot or bridge:GetSlotID(pawn,kind,slot);row.slot_id=slot_id
                if id and type(slot_id)=='number' and slot_id>=0 then
                    entries[index]={id=id,cls=cls,inventory=kind,slot_id=slot_id,count=1}
                    row.id=id
                else row.skipped='Unsupported item name or invalid slot address' end
            end
        end)
        if not ok then row.error=tostring(err) end
    end
    local parts={}
    for i,row in ipairs(report) do parts[i]=table.concat({row.class or '',tostring(row.slot_id),row.error or '',row.skipped or ''},':') end
    local signature=table.concat(parts,'|')
    if wheel.bridge_signature~=signature then
        wheel.bridge_signature=signature
        pcall(json.dump_file,'gothic_vr_wheel_bridge_slots.json',{version='0.3.312',slots=report},0)
    end
    return entries
end
function wheel.icon(id,cls,resident_only)
    if not id then return nil,'' end
    wheel.texture_cache=wheel.texture_cache or {}
    local cached=wheel.texture_cache[id]
    if cached and live(cached.texture) and cached.texture:get_full_name()==cached.path then return cached.texture,cached.path end
    local name='T_ItemIcon_'..id;local pkg='/Game/UI/Textures/ItemIcons/'..name
    local ok,declared=pcall(function() return cls:get_class_default_object().m_Icon end)
    if ok and type(declared)=='string' then
        local p,n=declared:match('(/Game/[^\"\']+)%.([%w_]+)')
        if p and n then pkg=p;name=n end
    end
    local tex=uevr.api:find_uobject('Texture2D '..pkg..'.'..name)
    if not live(tex) then
        if resident_only then return nil,'' end
        wheel.icon_retry=wheel.icon_retry or {}
        if (wheel.icon_retry[id] or 0)>state.ticks then return nil,'' end
        wheel.icon_retry[id]=state.ticks+180
        local ok,asset=pcall(function()
            local strings=uevr.api:find_uobject('Class /Script/Engine.KismetStringLibrary'):get_class_default_object()
            local data=StructObject.new(uevr.api:find_uobject('ScriptStruct /Script/CoreUObject.AssetData'))
            data.PackageName=strings:Conv_StringToName(pkg);data.PackagePath=strings:Conv_StringToName(pkg:match('^(.+)/'))
            data.AssetName=strings:Conv_StringToName(name)
            data.AssetClassPath.PackageName=strings:Conv_StringToName('/Script/Engine');data.AssetClassPath.AssetName=strings:Conv_StringToName('Texture2D')
            return uevr.api:find_uobject('Class /Script/AssetRegistry.AssetRegistryHelpers'):get_class_default_object():GetAsset(data)
        end)
        if ok then tex=asset end
    end
    if live(tex) then
        local path=tex:get_full_name()
        if path=='Texture2D '..pkg..'.'..name then wheel.texture_cache[id]={texture=tex,path=path};return tex,path end
    end
    return nil,''
end
function wheel.paint_icon(i,tex,path)
    local node=wheel.nodes[i]
    if not live(node) then return end
    if wheel.icons[i]~=path then
        if live(tex) then
            local mids=wheel.pool and wheel.pool.mids
            local mid=mids and mids[i]
            if not live(mid) then
                local mat=uevr.api:find_uobject('Material /Engine/EngineMaterials/Widget3DPassThrough.Widget3DPassThrough')
                mid=assert(node:CreateDynamicMaterialInstance(0,mat,'None'))
                if mids then mids[i]=mid end
            end
            mid:SetTextureParameterValue('SlateUI',tex)
            node:SetVisibility(true,false)
        else node:SetVisibility(false,false) end
        wheel.icons[i]=path
    end
    local sample=wheel.open_measure
    if i<=10 and sample and not sample.first_item_ms and path~='' then
        sample.first_item_ms=(Core.profile_clock()-sample.press)*1000
    end
end
function wheel.read_native(pawn)
    local entries=wheel.native_entries(pawn)
    wheel.native_slots=entries
    wheel.ids={};wheel.classes={};wheel.icons=wheel.icons or {}
    local report={}
    wheel.pending_icons={}
    for i=1,10 do
        local entry=entries[i]
        local id=entry and entry.id
        local tex,path=wheel.icon(id,entry and entry.cls,true)
        wheel.ids[i]=id;wheel.classes[i]=entry and entry.cls
        wheel.paint_icon(i,tex,path)
        if id and not live(tex) and (not wheel.icon_retry or (wheel.icon_retry[id] or 0)<=state.ticks) then
            wheel.pending_icons[#wheel.pending_icons+1]=i
        end
        report[i]={id=id,inventory=entry and entry.inventory,slot_id=entry and entry.slot_id,count=entry and entry.count}
    end
    local signature=table.concat(wheel.icons,'|')
    if wheel.signature~=signature or wheel.source~='native' then
        wheel.signature=signature;wheel.source='native'
        pcall(json.dump_file,'gothic_vr_wheel_icons.json',{version='0.3.312',source='native',slots=report,icons=wheel.icons},0)
    end
    return true
end
function wheel.is_weapon(id,cls)
    local lower=(id or ''):lower()
    if lower=='itmw_1h_torch' then return false end
    local weapon=uevr.api:find_uobject('Class /Script/G1R.WeaponDefinition')
    local ok,value=pcall(function() return weapon and cls:get_class_default_object():is_a(weapon) end)
    if ok and value then return true end
    return lower:match('^itmw_')~=nil or lower:match('^itrw_')~=nil or lower:find('_rune_',1,true)~=nil or lower:find('_scroll_',1,true)~=nil
end
function wheel.draw_weapon(pawn,index,id)
    local ok,entries=pcall(wheel.native_entries,pawn)
    local entry=ok and entries[index]
    local source='native'
    if ok then
        assert(entry,'Ячейка уже пуста')
        assert(entry.id==id,'Предмет в ячейке изменился; выберите его снова')
    else
        assert(wheel.ids and wheel.ids[index]==id,'Выбранная ячейка изменилась')
        -- These indices are the actual Slot_Melee/Slot_Ranged/Slot_Equipable0..7
        -- used by the existing hotbar reader, not an item ID guessed from an icon.
        local lower=id:lower()
        local kind=index>2 and 5 or (lower:match('^itrw_') and 4 or 3)
        entry={inventory=kind,slot_id=index>2 and index-3 or 0}
        source='current_hotbar'
    end
    wheel.close(true)
    local result=pawn:GetInventory():EquipItem(entry.inventory,entry.slot_id)
    pcall(json.dump_file,'gothic_vr_wheel_equip.json',{version='0.3.297',id=id,inventory=entry.inventory,slot_id=entry.slot_id,source=source,accepted=result},0)
    return result
end
function wheel.read_icons(pawn)
    local native_ok,native_result=pcall(wheel.read_native,pawn)
    if native_ok and native_result then return end
    wheel.native_slots=nil;wheel.source='ui';wheel.pending_icons={}
    if wheel.native_error~=tostring(native_result) then
        wheel.native_error=tostring(native_result)
        pcall(json.dump_file,'gothic_vr_wheel_native_error.json',{version='0.3.297',error=wheel.native_error},0)
    end
    if wheel.cache_pawn~=pawn then wheel.cache_pawn=pawn;wheel.cached={} end
    local slots,ranks={},{}
    local lib=uevr.api:find_uobject('Class /Script/UMG.WidgetBlueprintLibrary'):get_class_default_object()
    for _,name in ipairs({'Hotbar_Controlled','Hotbar','Crossbar'}) do
        local cls=uevr.api:find_uobject('WidgetBlueprintGeneratedClass /Game/UI/QuickSlot/W_'..name..'.W_'..name..'_C')
        if cls then
            local out={}
            pcall(function() lib:GetAllWidgetsOfClass(pawn,out,cls,false) end)
            local function inspect(v,score)
                if not live(v) then return end
                local visible_ok,visible=pcall(function() return v:IsVisible() end)
                if visible_ok and not visible then score=score-32 end
                pcall(function()
                    local parent=v:GetParent()
                    for depth=1,12 do
                        if not live(parent) then break end
                        if not parent:IsVisible() then score=score-64;break end
                        parent=parent:GetParent()
                    end
                end)
                pcall(function() if v:GetOwningPlayerPawn()==pawn then score=score+8 end end)
                pcall(function() if v:IsInViewport() then score=score+4 end end)
                pcall(function() if v:IsVisible() then score=score+2 end end)
                local function consider(i,slot)
                    local pic=live(slot) and slot.Image_Picture
                    local tex=live(pic) and pic.Brush.ResourceObject
                    local valid=live(tex) and tex:get_full_name():find('/ItemIcons/',1,true)
                    if not valid then
                        local ok,id=pcall(wheel.definition,slot)
                        valid=ok and id
                    end
                    if valid and score>(ranks[i] or -1000) then
                        slots[i],ranks[i]=slot,score
                    end
                end
                if name=='Crossbar' then
                    for half,k in ipairs({'CrossA_Show','CrossB_Show'}) do
                        local panel=v[k]
                        if live(panel) then
                            for n,key in ipairs({'SlotUp','SlotRight','SlotDown','SlotLeft'}) do pcall(consider,2+(half-1)*4+n,panel[key]) end
                        end
                    end
                else
                    for i,key in ipairs({'Slot_Melee','Slot_Ranged','Slot_Equipable0','Slot_Equipable1','Slot_Equipable2','Slot_Equipable3','Slot_Equipable4','Slot_Equipable5','Slot_Equipable6','Slot_Equipable7'}) do pcall(consider,i,v[key]) end
                end
            end
            for _,v in ipairs(out.result or out) do pcall(inspect,v,16) end
            for _,v in ipairs(cls:get_objects_matching(true) or {}) do pcall(inspect,v,0) end
        end
    end
    if not next(slots) then
        local cls=uevr.api:find_uobject('WidgetBlueprintGeneratedClass /Game/UI/ManagementUI/Inventory/W_Inventory_Slot.W_Inventory_Slot_C')
        for _,slot in ipairs(cls and cls:get_objects_matching(false) or {}) do
            if live(slot) then
                local path=slot:get_full_name()
                local k=path:match('%.Slot_Equipable(%d+)$')
                local i=k and 3+tonumber(k) or path:match('%.Slot_Melee$') and 1 or path:match('%.Slot_Ranged$') and 2
                if i and i<=10 and not slots[i] and path:find('Hotbar',1,true) then
                    local pic=slot.Image_Picture
                    local tex=live(pic) and pic.Brush.ResourceObject
                    local ok,id=pcall(wheel.definition,slot)
                    if (ok and id) or (live(tex) and tex:get_full_name():find('/ItemIcons/',1,true)) then slots[i]=slot end
                end
            end
        end
    end
    wheel.ids=wheel.ids or {};wheel.icons=wheel.icons or {}
    for i,key in ipairs({'Slot_Melee','Slot_Ranged','Slot_Equipable0','Slot_Equipable1','Slot_Equipable2','Slot_Equipable3','Slot_Equipable4','Slot_Equipable5','Slot_Equipable6','Slot_Equipable7'}) do
        local slot=slots[i]
        local picture=live(slot) and slot.Image_Picture
        local tex=live(picture) and picture.Brush.ResourceObject
        local path=live(tex) and tex:get_full_name() or ''
        local id=path:match('%.T_ItemIcon_(It[%w_]+)$')
        local ok,actual,cls=pcall(wheel.definition,slot)
        wheel.classes=wheel.classes or {}
        wheel.classes[i]=ok and cls or nil
        -- The visible brush is the current slot; Item/data can retain the previous selection.
        if id then
            if not ok or actual~=id then
                cls=uevr.api:find_uobject('ASClass /Script/Angelscript.'..id) or uevr.api:find_uobject('Class /Script/Angelscript.'..id)
            end
        elseif ok and actual and (not live(tex) or path:find('T_ItemIcon_WIP',1,true)) then
            id=actual;path=''
        else cls=nil end
        if not id and not slot and i<=2 then
            local ok,item=pcall(function()
                local inv=pawn:GetInventory()
                if i==1 then return inv:GetFirstEquippedMeleeWeapon() end
                return inv:GetFirstEquippedRangedWeapon()
            end)
            if ok and live(item) then
                cls=item:get_class();id=cls:get_full_name():match('%.(It[%w_]+)$')
            end
        end
        if id and not path:find('/ItemIcons/',1,true) then
            tex,path=wheel.icon(id,cls,true)
        end
        if slot or id then
            wheel.cached[i]={id=id,path=path,cls=cls}
        elseif wheel.cached[i] then
            local cached=wheel.cached[i]
            id,path,cls=cached.id,cached.path,cached.cls
            tex=path~='' and uevr.api:find_uobject(path)
        end
        wheel.classes[i]=live(cls) and cls or nil
        if not id or not path:match('^Texture2D ') then tex=nil;path='' end
        wheel.paint_icon(i,tex,path)
        if id and not live(tex) then wheel.pending_icons[#wheel.pending_icons+1]=i end
        wheel.ids[i]=id
    end
    local signature=table.concat(wheel.icons,'|')
    if wheel.signature~=signature then
        wheel.signature=signature;pcall(json.dump_file,'gothic_vr_wheel_icons.json',{version='0.3.297',icons=wheel.icons,ids=wheel.ids},4)
    end
end
function wheel.hand_point(obj,wrist)
    return diagnostic_vec(wheel.math:InverseTransformLocation(wheel.tracker:K2_GetComponentToWorld(),obj:GetSocketLocation(wrist)))
end
function wheel.target(pos,limit)
    local best
    for i,target in ipairs(wheel.points) do
        local distance=Core.distance(pos,target)
        if i==11 or wheel.ids and wheel.ids[i] then
            if distance<limit then best,limit=i,distance end
        elseif distance<2.9 then
            -- A 5.76 cm empty card still owns its center. Its generous grab
            -- margin must not intercept the edge of the adjacent item.
            return nil
        end
    end
    return best,limit
end
function wheel.report_open(stage)
    local sample=wheel.open_measure
    if not sample then return end
    sample.stage=stage
    sample.elapsed_ms=(Core.profile_clock()-sample.press)*1000
    sample.ready_items=0;sample.items=0
    for i=1,10 do
        if wheel.ids and wheel.ids[i] then
            sample.items=sample.items+1
            if wheel.icons and (wheel.icons[i] or '')~='' then sample.ready_items=sample.ready_items+1 end
        end
    end
    sample.map=wheel.pool and wheel.pool.map==true or false
    sample.tiles=wheel.pool and wheel.pool.tiles==2 or false
    sample.tile_style=wheel.pool and (wheel.pool.stock_tiles and 'inventory' or 'instanced') or nil
    if sample.ready_items>0 and sample.ready_items==sample.items then sample.all_items_ms=sample.all_items_ms or sample.elapsed_ms end
    sample.source=wheel.source
    wheel.open_history=wheel.open_history or {}
    if #wheel.open_history==8 then table.remove(wheel.open_history,1) end
    wheel.open_history[#wheel.open_history+1]=sample
    if json then pcall(json.dump_file,'gothic_vr_wheel_open.json',
        {version='0.3.314',clock='Windows os.clock; XInput to game-thread UI submission',recent=wheel.open_history},0) end
    wheel.open_measure=nil
end
function wheel.ensure_pool(pawn)
    local pool=wheel.pool
    if pool and (pool.pawn~=pawn or pool.tracker~=stable_body.tracker or
        rig.owned[pool.root]~=pool.owner or not live(pool.owner) or not live(pool.root)) then
        if rig.owned[pool.root]==pool.owner then pcall(destroy_visual,pool.root) end
        wheel.pool=nil;wheel.nodes={};wheel.icons=nil;wheel.ids=nil;wheel.classes=nil;wheel.pending_icons=nil;pool=nil
    end
    if pool then return pool end
    local api=uevr.api
    local tracker=stable_body.tracker
    local plane=assert(api:find_uobject('StaticMesh /Engine/BasicShapes/Plane.Plane'))
    local root=new_visual(pawn,'StaticMeshComponent',plane,0,true,tracker:K2_GetComponentLocation())
    pool={pawn=pawn,tracker=tracker,root=root,owner=rig.owned[root],plane=plane,mids={},count=0,tiles=0}
    wheel.pool=pool;wheel.icons={}
    for i=1,11 do wheel.icons[i]='' end
    pool.owner:SetActorHiddenInGame(true)
    pool.math=api:find_uobject('Class /Script/Engine.KismetMathLibrary'):get_class_default_object()
    pool.component=api:find_uobject('Class /Script/Engine.StaticMeshComponent')
    pool.rotation=StructObject.new(api:find_uobject('ScriptStruct /Script/CoreUObject.Rotator'))
    pool.zero=StructObject.new(api:find_uobject('ScriptStruct /Script/CoreUObject.Rotator'))
    pool.hit=StructObject.new(api:find_uobject('ScriptStruct /Script/Engine.HitResult'))
    root:SetCastShadow(false);root:SetHiddenInGame(false,false);root:SetVisibility(false,false)
    return pool
end
function wheel.slot_position(i)
    local theta=2*math.pi*(i-1)/10
    local radius=i==11 and 0 or Core.wheel_layout.radius
    return radius*math.cos(theta),radius*math.sin(theta)
end
function wheel.prepare(pawn,center,facing)
    local pool=wheel.ensure_pool(pawn)
    wheel.tracker=pool.tracker;wheel.math=pool.math
    if not pool.attached then
        assert(pool.root:K2_AttachToComponent(pool.tracker,'None',1,1,1,false));pool.attached=true
    end
    local yaw,pitch=math.rad(facing.Yaw),math.rad(facing.Pitch)
    local x,y=math.cos(yaw),math.sin(yaw)
    local forward,up=math.cos(pitch),math.sin(pitch)
    local rot=pool.rotation
    rot.Pitch=90+facing.Pitch;rot.Yaw=facing.Yaw;rot.Roll=0
    pool.root:K2_SetWorldLocationAndRotation(engine_vec(center.x,center.y,center.z),rot,false,pool.hit,true)
    local space=wheel.tracker:K2_GetComponentToWorld()
    local function local_point(dx,dy,dz)
        return diagnostic_vec(wheel.math:InverseTransformLocation(space,engine_vec(center.x+dx,center.y+dy,center.z+dz)))
    end
    local c,s,u=local_point(0,0,0),local_point(-y,x,0),local_point(-up*x,-up*y,forward)
    wheel.points={}
    for i=1,11 do
        local rise,side=wheel.slot_position(i)
        wheel.points[i]={x=c.x+side*(s.x-c.x)+rise*(u.x-c.x),y=c.y+side*(s.y-c.y)+rise*(u.y-c.y),
            z=c.z+side*(s.z-c.z)+rise*(u.z-c.z)}
    end
    pool.owner:SetActorHiddenInGame(false)
    return not pool.warmed
end
function wheel.add_plane(pool,kind)
    local node=assert(uevr.api:add_component_by_class(pool.owner,kind))
    node:SetVisibility(false,false);node:SetMobility(2);node:SetCastShadow(false)
    node:SetCollisionEnabled(0);node:SetGenerateOverlapEvents(false)
    assert(node:SetStaticMesh(pool.plane))
    assert(node:K2_AttachToComponent(pool.root,'None',2,2,2,false))
    node:SetHiddenInGame(false,false)
    return node
end
function wheel.tile_layer(pool,face)
    -- Each layer draws eleven instances of one small matte tile. Empty slots
    -- keep their outline. The centre card is a little larger for the map.
    local mat=assert(uevr.api:find_uobject('Material /Engine/EngineMaterials/Widget3DPassThrough.Widget3DPassThrough'))
    if not mat.bUsedWithInstancedStaticMeshes then
        -- Shipping cannot compile a missing instancing permutation. In that
        -- build use one original inventory tile per slot and share its MID.
        local i=(pool.stock_tiles or 0)+1
        local node=wheel.add_plane(pool,pool.component)
        if not pool.card_material then
            local dir='/Game/UI/Textures/ManagementUI/Inventory/T_InventorySlot_Default'
            local art=assert(pickup.ember_asset('Texture2D',dir..'.T_InventorySlot_Default'))
            local mid=assert(node:CreateDynamicMaterialInstance(0,mat,'None'))
            mid:SetTextureParameterValue('SlateUI',art)
            local color=StructObject.new(uevr.api:find_uobject('ScriptStruct /Script/CoreUObject.LinearColor'))
            color.R=.45;color.G=.40;color.B=.33;color.A=.86
            mid:SetVectorParameterValue('TintColorAndOpacity',color)
            pool.card_material=mid
        else node:SetMaterial(0,pool.card_material) end
        node:SetTranslucentSortPriority(-1)
        local rise,side=wheel.slot_position(i)
        local size=i==11 and Core.wheel_layout.map_card or Core.wheel_layout.card
        node:K2_SetRelativeLocation(engine_vec(rise,side,-.10),false,pool.hit,true)
        node:SetWorldScale3D(engine_vec(size,size,1));node:SetVisibility(true,false)
        pool.stock_tiles=i
        return i==11 and 2 or 0
    end
    local cls=assert(uevr.api:find_uobject('Class /Script/Engine.InstancedStaticMeshComponent'))
    local white=assert(pickup.ember_asset('Texture2D','/Engine/EngineResources/WhiteSquareTexture.WhiteSquareTexture'))
    local node=wheel.add_plane(pool,cls)
    local mid=assert(node:CreateDynamicMaterialInstance(0,mat,'None'))
    mid:SetTextureParameterValue('SlateUI',white)
    local tint=StructObject.new(uevr.api:find_uobject('ScriptStruct /Script/CoreUObject.LinearColor'))
    if face then tint.R=.018;tint.G=.019;tint.B=.020;tint.A=.93
    else tint.R=.18;tint.G=.12;tint.B=.065;tint.A=.92 end
    mid:SetVectorParameterValue('TintColorAndOpacity',tint)
    node:SetTranslucentSortPriority(face and -1 or -2)
    for i=1,11 do
        local rise,side=wheel.slot_position(i)
        local size=(i==11 and Core.wheel_layout.map_card or Core.wheel_layout.card)-(face and Core.wheel_layout.edge or 0)
        local tr=pool.math:MakeTransform(engine_vec(rise,side,face and -.10 or -.15),
            pool.zero,engine_vec(size,size,1))
        node:AddInstance(tr,false)
    end
    node:SetVisibility(true,false)
    return face and 2 or 1
end
function wheel.complete_art()
    local pool=wheel.pool
    if not pool then return end
    local missing
    if not wheel.nodes[11] then missing=11
    elseif wheel.ids then
        for i=1,10 do
            if wheel.ids[i] and not wheel.nodes[i] then missing=i;break end
        end
    end
    if missing then
        -- Empty slots only need cards, not icon components. A newly occupied
        -- slot gets its plane next time the live inventory snapshot changes.
        local i=missing
        local node=wheel.add_plane(pool,pool.component)
        local rise,side=wheel.slot_position(i)
        node:K2_SetRelativeLocation(engine_vec(rise,side,0),false,pool.hit,true)
        local size=wheel.slot==i and Core.wheel_layout.hover or Core.wheel_layout.icon
        node:SetWorldScale3D(engine_vec(size,size,1))
        wheel.nodes[i]=node;pool.count=pool.count+1
        local id=i==11 and 'ItWr_Map_World' or (wheel.ids and wheel.ids[i])
        local tex,path=wheel.icon(id,wheel.classes and wheel.classes[i],true)
        wheel.paint_icon(i,tex,path)
        if i==11 and live(tex) then pool.map=true end
        return
    end
    if not pool.map and (not pool.map_retry or state.ticks>=pool.map_retry) then
        pool.map_retry=state.ticks+180
        local tex,path=wheel.icon('ItWr_Map_World')
        if live(tex) then
            wheel.paint_icon(11,tex,path);pool.map=true
        end
        return
    end
    if wheel.pending_icons and #wheel.pending_icons>0 then
        local i=table.remove(wheel.pending_icons,1)
        local id=wheel.ids and wheel.ids[i]
        if id then local tex,path=wheel.icon(id,wheel.classes[i]);wheel.paint_icon(i,tex,path) end
        return
    end
    if pool.tiles<2 and not pool.tile_error then
        local ok,result=pcall(wheel.tile_layer,pool,pool.tiles==1)
        if ok then pool.tiles=result
        else
            pool.tile_error=tostring(result)
            pcall(json.dump_file,'gothic_vr_wheel_tiles.json',{error=pool.tile_error},0)
        end
        return
    end
    pool.warmed=true
    wheel.report_open('settled')
end
function wheel.prime(pawn)
    local pool=wheel.pool
    if pool and pool.warmed and pool.pawn==pawn and pool.tracker==stable_body.tracker and rig.owned[pool.root]==pool.owner then return end
    if state.ticks<(wheel.prime_at or 0) then return end
    if not stable_body.ready or not live(stable_body.tracker) then return end
    wheel.prime_at=state.ticks+180 -- retry an unavailable dependency without a tight loop
    local start=Core.profile_clock()
    local next_pool=wheel.ensure_pool(pawn)
    if pool==next_pool then
        if not wheel.ids and not pool.read_attempted then
            pool.read_attempted=true
            -- Record only identities here. Icon lookup/streaming happens in
            -- separate ticks; the live inventory is read again on the B edge.
            local ok,entries=pcall(wheel.native_entries,pawn)
            if ok then
                wheel.ids={};wheel.classes={};wheel.pending_icons={}
                for i=1,10 do
                    local entry=entries[i]
                    if entry then
                        wheel.ids[i]=entry.id;wheel.classes[i]=entry.cls
                        wheel.pending_icons[#wheel.pending_icons+1]=i
                    end
                end
            end
        else wheel.complete_art() end
    end
    -- Back off after an expensive engine allocation. Once ready this path
    -- performs no lookups, streaming calls or inventory reads.
    wheel.prime_at=state.ticks+((Core.profile_clock()-start)>.004 and 6 or 2)
end
function wheel.step(pawn)
    local social=Core.social_hands(state,menu_pointer,dialogue_input.active)
    if social=='station' or state.menu_active or not social and (state.ui_blocked or state.interacting or dialogue_input.active or Core.at_station(state)) then
        state.wheel_toggle=false;if wheel.open then wheel.close(true) end;return
    end
    if state.wheel_toggle then
        state.wheel_toggle=false
        if wheel.open then wheel.close(true);return end
        if pickup.torch_waiting_for_wheel then
            pickup.torch_waiting_for_wheel=nil
            pickup.torch_stage('next_wheel_open')
        end
        if not stable_body.ready or not live(stable_body.tracker) then return end
        wheel.open=true;wheel.cached={};wheel.refresh_at=0;wheel.icons_checked=false
        local driver=rig.right_driver
        if not driver or not driver.wrist or not live(driver.obj) then wheel.close();return end
        local center=diagnostic_vec(driver.obj:GetSocketLocation(driver.wrist))
        local eye=diagnostic_vec(stable_body.tracker:K2_GetComponentLocation())
        local facing=stable_body.tracker:K2_GetComponentRotation()
        center=Core.wheel_anchor(center,eye,facing.Yaw,facing.Pitch)
        local when=Core.profile_clock()
        wheel.open_measure={press=state.wheel_pressed_at or when,tick=state.ticks,
            origin=state.wheel_pressed_at and 'xinput' or 'game_tick'}
        state.wheel_pressed_at=nil
        wheel.open_measure.cold=wheel.prepare(pawn,center,facing)
        wheel.open_measure.layout_ms=(Core.profile_clock()-when)*1000
        wheel.open_measure.primed_nodes=wheel.pool.count
        if wheel.pool.map or wheel.pool.tiles>0 or wheel.pool.stock_tiles then wheel.open_measure.first_visible_ms=(Core.profile_clock()-wheel.open_measure.press)*1000 end
    end
    if not wheel.open then wheel.prime(pawn);return end
    if wheel.tracker~=stable_body.tracker or not live(wheel.tracker) then wheel.close();return end
    if not wheel.icons_checked or (wheel.source=='native' and state.ticks>=(wheel.refresh_at or 0)) then
        wheel.icons_checked=true;wheel.refresh_at=state.ticks+20
        local ok,err=pcall(wheel.read_icons,pawn)
        if not ok then pcall(json.dump_file,'gothic_vr_wheel_icons.json',{error=tostring(err)},4) end
    end
    local best,distance=nil,10
    for _,side in ipairs({'l','r'}) do
        local driver=side=='r' and rig.right_driver or rig.hand_driver
        local obj=side=='l' and rig.clone or (rig.right_driver and rig.right_driver.obj)
        if driver and driver.wrist and live(obj) then
            local pos=wheel.hand_point(obj,driver.wrist)
            local index,d=wheel.target(pos,distance)
            if index then best=index;distance=d;wheel.side=side end
        end
    end
    if best~=wheel.slot then
        for _,i in pairs({wheel.slot,best}) do
            local node=wheel.nodes[i]
            local size=i==best and Core.wheel_layout.hover or Core.wheel_layout.icon
            if live(node) then node:SetWorldScale3D(engine_vec(size,size,1)) end
            local m=wheel.models[i];if m and live(m.obj) then local v=m.scale*(i==best and 1.3 or 1);m.obj:SetWorldScale3D(engine_vec(v,v,v)) end
        end
        wheel.slot=best
    end
    local sample=wheel.open_measure
    if sample and not sample.ready_ms then
        sample.ready_ms=(Core.profile_clock()-sample.press)*1000 -- identities and hover are ready this tick
    else
        wheel.complete_art()
        if sample and not sample.first_visible_ms and (wheel.pool.map or wheel.pool.tiles>0 or wheel.pool.stock_tiles or sample.first_item_ms) then
            sample.first_visible_ms=(Core.profile_clock()-sample.press)*1000
        end
    end
    if sample and sample.first_item_ms and not sample.all_items_ms then
        local all=true
        for i=1,10 do if wheel.ids and wheel.ids[i] and (wheel.icons[i] or '')=='' then all=false;break end end
        if all then sample.all_items_ms=(Core.profile_clock()-sample.press)*1000 end
    end
end
function pickup.can_stow(actor)
    if not live(actor) then return false end
    local ok,allowed=pcall(function()
        local cls=uevr.api:find_uobject('Class /Script/G1R.ItemVisualWorld')
        if not cls or not actor:is_a(cls) then return false end
        local definition=actor:GetItemDefinition()
        local interactive=actor:GetInteractiveComponent()
        return live(definition) and live(interactive)
            and interactive:get_class():find_function('RemoveForever')~=nil
            and actor:get_class():find_function('K2_DestroyActor')~=nil
    end)
    return ok and allowed==true
end
function pickup.at_shoulder(obj,driver,side,controller_zone)
    if not stable_body.ready or not stable_body.body_yaw or not live(obj) or not driver or not driver.wrist or not live(stable_body.tracker) then return false end
    local anchor=controller_zone and rig.anchors[obj]
    local hand=live(anchor) and diagnostic_vec(anchor:K2_GetComponentLocation()) or diagnostic_vec(obj:GetSocketLocation(driver.wrist))
    local head=diagnostic_vec(stable_body.tracker:K2_GetComponentLocation())
    local dx,dy,dz=hand.x-head.x,hand.y-head.y,hand.z-head.z
    local yaw=math.rad(stable_body.body_yaw)
    local forward=dx*math.cos(yaw)+dy*math.sin(yaw)
    local lateral=(-dx*math.sin(yaw)+dy*math.cos(yaw))*(side=='r' and 1 or -1)
    local inside=Core.stow_zone(forward,controller_zone and math.abs(lateral) or lateral,dz)
    pickup.stow_position={forward=forward,lateral=lateral,below_head=dz,inside=inside,side=side}
    return inside
end
function pickup.stow(pawn,actor)
    local inv=assert(pawn:GetInventory())
    local def=assert(actor:GetItemDefinition()):get_class()
    local comp=assert(actor:GetInteractiveComponent())
    assert(comp:get_class():find_function('RemoveForever'),'Нет RemoveForever')
    assert(inv:get_class():find_function('AddItemOfClass'),'Нет AddItemOfClass')
    assert(actor:get_class():find_function('K2_DestroyActor'),'Нет удаления предмета')
    assert(not pickup.pending,'Предыдущая укладка не завершена')
    local item=actor:get_full_name()
    pickup.pending={actor=actor}
    actor:SetActorHiddenInGame(true)
    actor:SetActorEnableCollision(false)
    -- The game confirmed this command adds one carrot. Its reflected return is void.
    inv:AddItemOfClass(def,1)
    local removed,reason=pcall(function() comp:RemoveForever() end)
    if live(actor) then actor:K2_DestroyActor() end
    pickup.pending=nil
    return item,removed and 'RemoveForever' or tostring(reason)
end
function pickup.fit(actor,obj,driver,side,bottle,keep_contact)
    local function point(bone) return diagnostic_vec(obj:GetSocketLocation(bone)) end
    local w=point(driver.wrist)
    local i=point(assert(driver.palm_index))
    local p=point(assert(driver.palm_pinky))
    local f={x=(i.x+p.x)/2-w.x,y=(i.y+p.y)/2-w.y,z=(i.z+p.z)/2-w.z}
    local axis=Core.relative(p,i)
    local sign=side=='r' and 1 or -1
    local n={x=sign*(axis.y*f.z-axis.z*f.y),y=sign*(axis.z*f.x-axis.x*f.z),z=sign*(axis.x*f.y-axis.y*f.x)}
    local norm=math.sqrt(n.x*n.x+n.y*n.y+n.z*n.z)
    if norm<.001 then return end
    local km=uevr.api:find_uobject('Class /Script/Engine.KismetMathLibrary'):get_class_default_object()
    if bottle then actor:K2_SetActorRotation(km:MakeRotFromZ(engine_vec(-axis.x,-axis.y,-axis.z)),true) end
    local center,ext={},{}
    actor:GetActorBounds(false,center,ext,false)
    local c=diagnostic_vec(center.result or center)
    local e=diagnostic_vec(ext.result or ext)
    local radius=math.max(1,math.min(5,e.x,e.y,e.z))
    if actor:get_full_name():lower():find('torch',1,true) then
        local d=Core.relative(i,p)
        local len=Core.distance(i,p)
        if len>.01 then
            local along=math.min(18,math.max(e.x,e.y,e.z)*.45)/len
            c={x=c.x-d.x*along,y=c.y-d.y*along,z=c.z-d.z*along}
        end
    end
    local old=diagnostic_vec(actor:K2_GetActorLocation())
    if keep_contact and not bottle then
        state['wrap_'..side]=math.max(.42,math.min(.94,1.06-radius*.10));return
    end
    local reach=bottle and .87 or .55
    local gap=bottle and (radius+.8) or math.min(radius,2)
    local pos=engine_vec(old.x+w.x+reach*f.x+n.x*gap/norm-c.x,old.y+w.y+reach*f.y+n.y*gap/norm-c.y,old.z+w.z+reach*f.z+n.z*gap/norm-c.z)
    local hit=StructObject.new(uevr.api:find_uobject('ScriptStruct /Script/Engine.HitResult'))
    actor:K2_SetActorLocation(pos,false,hit,true)
    state['wrap_'..side]=math.max(.42,math.min(.94,1.06-radius*.10))
end
function pickup.prepare_torch_drop(actor)
    if actor:get_class():find_property('OnGroundFireDuration') then
        -- This delay is read by the World BP on ground impact. Its water
        -- event extinguishes the wick separately, without waiting for it.
        actor.OnGroundFireDuration=21600 -- six hours of game time on a dry floor
    end
end
function pickup.torch_stage(name)
    local history=pickup.torch_history or {}
    if #history>=20 then table.remove(history,1) end
    history[#history+1]={tick=state.ticks,stage=name}
    pickup.torch_history=history
    pcall(json.dump_file,'gothic_vr_torch_sequence.json',{version='0.3.320',events=history},0)
end
function pickup.clear_pending_torch_fades(runtime,dt)
    if pickup.torch_landing_watch~=runtime then return end
    pickup.torch_poll=(pickup.torch_poll or 0)-dt
    if pickup.torch_poll>0 then return end
    pickup.torch_poll=.05
    local serial=runtime.VRGroundFadeRequests
    if pickup.torch_fades_seen==serial then return end
    -- Only the plain BP bool is written here. Component activation remains
    -- owned by the native game Tick and there is no reflected gameplay call.
    for _=1,2 do
        local fire=runtime:GetVRPendingTorchFade()
        if not live(fire) then pickup.torch_fades_seen=serial;return end
        local ok,cleared=pcall(function()
            if not fire:get_class():find_property('ToExtinguish') then return false end
            if fire.ToExtinguish then fire.ToExtinguish=false end
            return fire.ToExtinguish==false
        end)
        runtime:AcknowledgeVRTorchFade(fire,ok and cleared==true)
    end
end
function pickup.torch_class(pawn,id,cdo,world)
    local cache=pickup.torch_classes
    if not cache or cache.pawn~=pawn then cache={pawn=pawn};pickup.torch_classes=cache end
    local key=world and 'world' or 'visual'
    if not live(cache[key]) then cache[key]=pickup.menu_class(id,cdo,world) end
    return cache[key]
end
function pickup.transfer_torch_flame(source,actor)
    -- A missing/refreshed visual must never cancel the actual item drop.
    local ok,_,_,lit=pcall(pickup.torch_segment,source)
    pcall(pickup.prepare_torch_drop,actor)
    return ok and lit==true
end
function pickup.torch(actor,held,was_lit)
    local ok,result=pcall(function()
        local _,_,lit=pickup.torch_segment(actor)
        if not held and was_lit and live(pickup.runtime) then
            local t=pickup.torch_meshes and pickup.torch_meshes[actor]
            if t and live(t.child) then
                pickup.runtime:QueueVRGroundTorch(actor,t.child,lit==true)
                if pickup.torch_landing_watch~=pickup.runtime then pickup.torch_fades_seen=nil end
                pickup.torch_landing_watch=pickup.runtime
            end
        end
        return lit
    end)
    pcall(json.dump_file,'gothic_vr_torch_'..(held and 'held' or 'drop')..'.json',{lit=ok and result or false,held_lit=was_lit,error=not ok and tostring(result) or nil},4)
end
-- Both shipped torch actors place TorchFire_ChildActor at the burning end.
-- Map its position through the source mesh when the equipped visual is a VR copy.
function pickup.torch_segment(actor,visual_mesh)
    if not live(actor) then return end
    local cache=pickup.torch_meshes or {}
    pickup.torch_meshes=cache
    local t=cache[actor]
    if not t or not live(t.mesh) or (t.fire and not live(t.fire)) then
        local mesh_class=uevr.api:find_uobject('Class /Script/Engine.StaticMeshComponent')
        local mesh
        for _,c in ipairs(actor:K2_GetComponentsByClass(mesh_class) or {}) do
            if live(c.StaticMesh) and c.StaticMesh:get_full_name():lower():find('torch',1,true) then mesh=c;break end
        end
        if not live(mesh) then return end
        local child=actor.TorchFire_ChildActor
        local km=uevr.api:find_uobject('Class /Script/Engine.KismetMathLibrary'):get_class_default_object()
        local bounds=mesh.StaticMesh:GetBounds()
        local center,e=diagnostic_vec(bounds.Origin),diagnostic_vec(bounds.BoxExtent)
        local axis=e.z>=e.x and e.z>=e.y and 'z' or (e.x>=e.y and 'x' or 'y')
        local tip={x=center.x,y=center.y,z=center.z}
        tip[axis]=center[axis]+e[axis]
        if live(child) then tip=diagnostic_vec(km:InverseTransformLocation(mesh:K2_GetComponentToWorld(),child:K2_GetComponentLocation())) end
        local base={x=center.x,y=center.y,z=center.z}
        base[axis]=center[axis]+(tip[axis]>=center[axis] and -1 or 1)*e[axis]
        if cache[actor]==nil and pickup.torch_previous then cache[pickup.torch_previous]=nil end
        pickup.torch_previous=pickup.torch_recent;pickup.torch_recent=actor
        t={mesh=mesh,child=child,km=km,base=engine_vec(base.x,base.y,base.z),tip=engine_vec(tip.x,tip.y,tip.z)}
        cache[actor]=t
    end
    local owner=live(t.child) and t.child.ChildActor
    if live(owner) and (not live(t.fire) or t.fire:GetOwner()~=owner) then t.fire=owner.Niagara end
    local lit=live(owner) and not owner.bHidden and live(t.fire) and t.fire:IsActive() and t.fire.bVisible~=false and not t.fire.bHiddenInGame
    local tr=(live(visual_mesh) and visual_mesh or t.mesh):K2_GetComponentToWorld()
    return diagnostic_vec(t.km:TransformLocation(tr,t.base)),diagnostic_vec(t.km:TransformLocation(tr,t.tip)),lit==true
end
function pickup.torch_fire_contact(pawn,side,actor,tip,lit,base)
    local h=pickup[side]
    local old=h.torch_touch
    local runtime=pickup.runtime
    local slot=side=='r' and 1 or 0
    local kind=actor and pickup.torch_meshes and pickup.torch_meshes[actor]
    if old and (not tip or not base or not lit or old.actor~=actor or old.pawn~=pawn or old.runtime~=runtime) then
        if live(old.runtime) then old.runtime:ClearVRTorchProbe(slot) end
        h.torch_touch=nil
    end
    if not tip or not base or not lit or not live(runtime) or not live(pawn) or not kind or not live(kind.fire) then return end
    if not h.torch_touch then
        h.torch_touch={actor=actor,pawn=pawn,runtime=runtime}
        if json then pcall(json.dump_file,'gothic_vr_torch_ignition_'..side..'.json',
            {stage='sampling_native',lit=true,tip=tip,tick=state.ticks},0) end
    end
    h.torch_phase='submit_native_tip'
    runtime:SubmitVRTorchTip(slot,actor,kind.fire,engine_vec(base.x,base.y,base.z),engine_vec(tip.x,tip.y,tip.z))
end
function pickup.orient_torch(actor,obj,driver)
    local meshclass=uevr.api:find_uobject('Class /Script/Engine.StaticMeshComponent')
    local km=uevr.api:find_uobject('Class /Script/Engine.KismetMathLibrary'):get_class_default_object()
    local longest=0
    local direction=nil
    local center=nil
    for _,mesh in ipairs(actor:K2_GetComponentsByClass(meshclass)) do
        if live(mesh.StaticMesh) then
            local bounds=mesh.StaticMesh:GetBounds()
            local e=bounds.BoxExtent
            local length=math.max(e.X,e.Y,e.Z)
            if length>longest then
                longest=length
                local tr=mesh:K2_GetComponentToWorld()
                center=diagnostic_vec(km:TransformLocation(tr,bounds.Origin))
                local tip=engine_vec(bounds.Origin.X+(length==e.X and length or 0),bounds.Origin.Y+(length==e.Y and length or 0),bounds.Origin.Z+(length==e.Z and length or 0))
                direction=Core.relative(diagnostic_vec(km:TransformLocation(tr,tip)),center)
            end
        end
    end
    if not direction then return end
    for _,class in ipairs({'Class /Script/Niagara.NiagaraComponent','Class /Script/Engine.PointLightComponent','Class /Script/Engine.ParticleSystemComponent'}) do
        local cls=uevr.api:find_uobject(class)
        local fx=cls and actor:GetComponentByClass(cls)
        if live(fx) then
            local d=Core.relative(diagnostic_vec(fx:K2_GetComponentLocation()),center)
            local dot=d.x*direction.x+d.y*direction.y+d.z*direction.z
            if math.abs(dot)>longest then
                if dot<0 then direction={x=-direction.x,y=-direction.y,z=-direction.z} end
                break
            end
        end
    end
    local target=Core.relative(diagnostic_vec(obj:GetSocketLocation(driver.palm_index)),diagnostic_vec(obj:GetSocketLocation(driver.palm_pinky)))
    local delta=Core.turn_quat(direction,target)
    if delta then
        local q=actor.RootComponent:K2_GetComponentToWorld().Rotation
        local r=Core.quat_mul(delta,{x=q.X,y=q.Y,z=q.Z,w=q.W})
        q.X,q.Y,q.Z,q.W=r.x,r.y,r.z,r.w
        actor:K2_SetActorRotation(km:Quat_Rotator(q),true)
    end
end
-- Per-finger closure, ordered by anatomical name. Values scale the calibrated
-- joint limits of this hand, independently of the actor that supplied the item.
pickup.grips={
    flask_neck={index=.80,middle=.84,ring=.62,pinky=.50,thumb=.87},
    ladle={index=.80,middle=.93,ring=.94,pinky=.89,thumb=.84},
    cigarette={index=.18,middle=.22,ring=.70,pinky=.78,thumb=.42},
    bottle={index=.72,middle=.78,ring=.76,pinky=.70,thumb=.78},
    belt_pouch={index=.70,middle=.76,ring=.72,pinky=.65,thumb=.78},
    torch={index=.80,middle=.88,ring=.92,pinky=.90,thumb=.80},
    weapon_handle={index=.78,middle=.90,ring=.93,pinky=.90,thumb=.82},
    tool={index=.72,middle=.85,ring=.88,pinky=.84,thumb=.78},
    bowl={index=.28,middle=.32,ring=.35,pinky=.38,thumb=.35},
    cup={index=.56,middle=.66,ring=.62,pinky=.53,thumb=.72},
    wide_food={index=.38,middle=.44,ring=.42,pinky=.37,thumb=.63},
    round_food={index=.48,middle=.54,ring=.52,pinky=.45,thumb=.72},
    long_food={index=.60,middle=.68,ring=.65,pinky=.58,thumb=.72},
    food={index=.48,middle=.56,ring=.50,pinky=.44,thumb=.68},
    herb={index=.38,middle=.34,ring=.55,pinky=.62,thumb=.66},
    small_pinch={index=.42,middle=.32,ring=.58,pinky=.65,thumb=.70},
    book_paper={index=.25,middle=.30,ring=.34,pinky=.36,thumb=.55},
    scroll={index=.25,middle=.30,ring=.34,pinky=.36,thumb=.55},
    rune={index=.45,middle=.52,ring=.48,pinky=.40,thumb=.65},
    fold={index=.78,middle=.85,ring=.81,pinky=.69,thumb=.88},
    bag={index=.83,middle=.91,ring=.89,pinky=.79,thumb=.85},
    block={index=.46,middle=.55,ring=.59,pinky=.56,thumb=.72},
    key={index=.51,middle=.26,ring=.59,pinky=.71,thumb=.87},
    disk={index=.46,middle=.49,ring=.46,pinky=.37,thumb=.79},
    handle_cup={index=.81,middle=.86,ring=.57,pinky=.36,thumb=.69},
    trophy_claw={index=.64,middle=.71,ring=.65,pinky=.52,thumb=.8},
    bar_stock={index=.67,middle=.75,ring=.78,pinky=.75,thumb=.69},
    jar={index=.51,middle=.56,ring=.62,pinky=.66,thumb=.57},
    crate={index=.54,middle=.64,ring=.68,pinky=.63,thumb=.43},
    plank={index=.58,middle=.67,ring=.69,pinky=.63,thumb=.64},
    bundle={index=.65,middle=.72,ring=.75,pinky=.69,thumb=.59},
    pelt={index=.79,middle=.85,ring=.81,pinky=.72,thumb=.87},
    unclassified={index=.45,middle=.52,ring=.48,pinky=.42,thumb=.62}
}
function pickup.item_grip(actor,obj,driver,side,pouch_source,grip_kind)
    local kind=grip_kind or (pouch_source and 'belt_pouch' or Core.grip_family(actor:get_class():get_full_name()))
    state['item_grip_'..side]=pickup.grips[kind] or pickup.grips.unclassified
    local cls=uevr.api:find_uobject('Class /Script/Engine.StaticMeshComponent')
    local chosen,bounds,volume=nil,nil,-1
    for _,mesh in ipairs(cls and actor:K2_GetComponentsByClass(cls) or {}) do
        if live(mesh.StaticMesh) then
            local b=mesh.StaticMesh:GetBounds();local e=b.BoxExtent
            local size=e.X*e.Y*e.Z
            if size>volume then chosen,bounds,volume=mesh,b,size end
        end
    end
    if not chosen then return false end -- preserve existing fallback for non-static visuals
    local km=uevr.api:find_uobject('Class /Script/Engine.KismetMathLibrary'):get_class_default_object()
    local function point(bone) return diagnostic_vec(obj:GetSocketLocation(bone)) end
    local w,i,p=point(driver.wrist),point(driver.palm_index),point(driver.palm_pinky)
    local forward={x=(i.x+p.x)*.5-w.x,y=(i.y+p.y)*.5-w.y,z=(i.z+p.z)*.5-w.z}
    local across=Core.relative(i,p)
    local sign=side=='r' and -1 or 1
    local normal={x=sign*(across.y*forward.z-across.z*forward.y),y=sign*(across.z*forward.x-across.x*forward.z),z=sign*(across.x*forward.y-across.y*forward.x)}
    local n=Core.distance(normal,{x=0,y=0,z=0})
    if n<.001 then return false end
    normal={x=normal.x/n,y=normal.y/n,z=normal.z/n}
    -- Deterministic starting rotation: a floor item's orientation must not become its grip.
    actor:K2_SetActorRotation(km:Quat_Rotator(obj:GetSocketTransform(driver.wrist,0).Rotation),true)
    local e=bounds.BoxExtent
    local ext={e.X,e.Y,e.Z};local longest,shortest=1,1
    for j=2,3 do if ext[j]>ext[longest] then longest=j end;if ext[j]<ext[shortest] then shortest=j end end
    local axis_index=longest;local target=forward
    local axis_sign=1
    if actor:get_class():get_full_name():lower():find('itfo_carrot',1,true) then target=across end
    if pouch_source then
        -- A belt mesh can have a rotated/off-centre pivot. The neck is its
        -- upper end when worn; choose that signed axis before posing the copy.
        local worn=pouch_source:K2_GetComponentToWorld()
        local vertical=0
        for j=1,3 do
            local basis=engine_vec(j==1 and 1 or 0,j==2 and 1 or 0,j==3 and 1 or 0)
            local z=km:TransformDirection(worn,basis).Z
            if math.abs(z)>math.abs(vertical) then vertical=z;axis_index=j end
        end
        axis_sign=vertical<0 and -1 or 1
        target=across
    elseif kind=='bowl' or kind=='wide_food' then axis_index=shortest;target=normal
    elseif kind=='cup' then axis_index=3;target=across
    elseif kind=='bottle' or kind=='torch' or kind=='weapon_handle' or kind=='tool' then target=across
    elseif kind=='book_paper' or kind=='scroll' then axis_index=shortest;target=normal end
    local axis=engine_vec(axis_index==1 and axis_sign or 0,axis_index==2 and axis_sign or 0,axis_index==3 and axis_sign or 0)
    local current=diagnostic_vec(km:TransformDirection(chosen:K2_GetComponentToWorld(),axis))
    local delta=Core.turn_quat(current,target)
    if delta then
        local q=actor.RootComponent:K2_GetComponentToWorld().Rotation
        local rotated=Core.quat_mul(delta,{x=q.X,y=q.Y,z=q.Z,w=q.W})
        q.X,q.Y,q.Z,q.W=rotated.x,rotated.y,rotated.z,rotated.w
        actor:K2_SetActorRotation(km:Quat_Rotator(q),true)
    end
    if kind=='torch' then pickup.orient_torch(actor,obj,driver) end
    local local_grip=engine_vec(bounds.Origin.X,bounds.Origin.Y,bounds.Origin.Z)
    local offset=pouch_source and axis_sign*ext[axis_index]*.65 or kind=='bottle' and ext[longest]*.65 or
        (kind=='torch' or kind=='weapon_handle' or kind=='tool') and -ext[longest]*.55 or
        (kind=='bowl' or kind=='wide_food') and -ext[shortest]*.65 or 0
    if axis_index==1 then local_grip.X=local_grip.X+offset
    elseif axis_index==2 then local_grip.Y=local_grip.Y+offset else local_grip.Z=local_grip.Z+offset end
    if kind=='book_paper' then
        -- Bring a long edge between thumb and fingers, leaving the page plane exposed.
        local width=6-longest-shortest
        if longest~=shortest then
            if width==1 then local_grip.X=local_grip.X-ext[1]*.8
            elseif width==2 then local_grip.Y=local_grip.Y-ext[2]*.8
            else local_grip.Z=local_grip.Z-ext[3]*.8 end
        end
    end
    local anchor=diagnostic_vec(km:TransformLocation(chosen:K2_GetComponentToWorld(),local_grip))
    local reach=(kind=='bowl' or kind=='scroll') and .60 or .78
    local clearance=kind=='bowl' and 1.0 or ((kind=='round_food' or kind=='food' or kind=='long_food' or kind=='cup') and math.min(5,ext[shortest])+.3 or 1.5)
    local target_point={x=w.x+forward.x*reach+normal.x*clearance,y=w.y+forward.y*reach+normal.y*clearance,z=w.z+forward.z*reach+normal.z*clearance}
    if kind=='cigarette' then
        local a,b=point('index_02_'..side),point('middle_02_'..side)
        target_point={x=(a.x+b.x)*.5,y=(a.y+b.y)*.5,z=(a.z+b.z)*.5}
    end
    local old=diagnostic_vec(actor:K2_GetActorLocation())
    local hit=StructObject.new(uevr.api:find_uobject('ScriptStruct /Script/Engine.HitResult'))
    actor:K2_SetActorLocation(engine_vec(old.x+target_point.x-anchor.x,old.y+target_point.y-anchor.y,old.z+target_point.z-anchor.z),false,hit,true)
    pcall(json.dump_file,'gothic_vr_grip_'..side..'.json',{version='0.3.297',item=actor:get_class():get_full_name(),family=kind,mesh=chosen.StaticMesh:get_full_name(),measured_native=false},4)
    return true
end

function pickup.observe_prop_attachment(actor,driver,side,asset,key,km)
    local function sample(body)
        if not live(body) or not live(driver.source) or not body:DoesSocketExist(driver.wrist) then return end
        if body~=driver.source and body.SkeletalMesh~=driver.source.SkeletalMesh then return end
        local anim=body:GetAnimInstance()
        if not live(anim) or live(anim:GetCurrentActiveMontage()) then return end
        local wrist=body:GetSocketTransform(driver.wrist,0)
        local found
        local count=0
        local function visit(c,owner,depth)
            count=count+1
            if count>48 or depth>5 or not live(c) or rig.owned[c] then return end
            local who=c:GetOwner()
            if not live(who) or who==actor or who~=owner or who.bHidden then return end
            local path
            pcall(function() path=c.StaticMesh:get_full_name() end)
            if not path then pcall(function() path=c.SkeletalMesh:get_full_name() end) end
            if path and pickup.prop_fit.same_mesh(path,asset) and c:IsVisible() then
                local tr=c:K2_GetComponentToWorld()
                local p=km:InverseTransformLocation(wrist,tr.Translation)
                if p.X^2+p.Y^2+p.Z^2>65^2 then return end
                local w,q=wrist.Rotation,tr.Rotation
                local rel=Core.quat_mul({x=-w.X,y=-w.Y,z=-w.Z,w=w.W},{x=q.X,y=q.Y,z=q.Z,w=q.W})
                if found then found=false;return end
                if found~=false then found={position=diagnostic_vec(p),rotation=rel} end
            end
            for _,child in ipairs(c.AttachChildren or {}) do
                if count>=48 then return end
                if live(child) and child.AttachParent==c then visit(child,owner,depth+1) end
            end
        end
        for _,c in ipairs(body.AttachChildren or {}) do
            if live(c) and c.AttachParent==body and count<48 then
                local s=c.AttachSocketName:to_string():lower()
                if s=='hand_'..side or s=='hand_socket_'..side or s=='weapon_'..side or s=='weapon_'..side..'socket' then
                    local owner=c:GetOwner()
                    if live(owner) and owner~=actor then
                        local _,other,protected=pickup.prop_fit.resolve(pickup.prop_grips,nil,owner:get_class():get_full_name())
                        if other==key and not protected then visit(c,owner,0) end
                    end
                end
            end
        end
        return found or nil
    end
    local ref=sample(driver.source)
    if ref then return ref end
    for _,h in ipairs({pickup.l,pickup.r}) do
        local t=h.npc_touch
        if t and live(t.actor) then
            local p=t.actor:K2_GetActorLocation()
            local q=actor:K2_GetActorLocation()
            if (p.X-q.X)^2+(p.Y-q.Y)^2+(p.Z-q.Z)^2<250^2 then
                ref=sample(t.actor.Mesh)
                if ref then return ref end
            end
        end
    end
end

function pickup.catalog_grip(actor,obj,driver,side,id,route)
    local fit=pickup.prop_fit
    local class=actor:get_class():get_full_name()
    local row,key,protected=fit.resolve(pickup.prop_grips,id,class)
    if protected or fit.special(key,row and row.family or Core.grip_family(class)) then return end
    local chosen,shape,best,from_mesh=nil,nil,-1,nil
    for _,field in ipairs({'StaticMesh','SkeletalMesh'}) do
        local type=uevr.api:find_uobject('Class /Script/Engine.'..field..'Component')
        for _,component in ipairs(type and actor:K2_GetComponentsByClass(type) or {}) do
            local asset=component[field]
            if live(asset) then
                local path=asset:get_full_name()
                local entry=row or (not id and fit.by_mesh(pickup.prop_grips,path))
                if not row and from_mesh and entry and from_mesh~=entry then return end
                if entry then
                    local e=asset:GetBounds().BoxExtent
                    local volume=e.X*e.Y*e.Z
                    if entry.mesh and fit.same_mesh(entry.mesh,path) then volume=math.huge end
                    if volume>best then chosen,shape,best,from_mesh=component,asset,volume,entry end
                end
            end
        end
    end
    if not row and from_mesh then key=from_mesh.id end
    row=row or from_mesh
    if not chosen or not row or fit.special(key or row.id,row.family) then return end
    local km=uevr.api:find_uobject('Class /Script/Engine.KismetMathLibrary'):get_class_default_object()
    local wrist=obj:GetSocketTransform(driver.wrist,0)
    local function quat(q) return {x=q.X,y=q.Y,z=q.Z,w=q.W} end
    local function rotate_to(current,wanted)
        local old=quat(current)
        local q=actor.RootComponent:K2_GetComponentToWorld().Rotation
        local turn=Core.quat_mul(wanted,{x=-old.x,y=-old.y,z=-old.z,w=old.w})
        local target=Core.quat_mul(turn,quat(q))
        q.X,q.Y,q.Z,q.W=target.x,target.y,target.z,target.w
        actor:K2_SetActorRotation(km:Quat_Rotator(q),true)
    end
    local ref=row[side=='r' and 'right' or 'left']
    local mesh_name=shape:get_full_name()
    local soup=fit.soup_bottom(key,mesh_name) and chosen:DoesSocketExist('Bottom')
    local soup_fingers
    local origin,wanted,source,clearance
    local baked=ref and ref.position and ref.rotation and row.mesh and fit.same_mesh(row.mesh,mesh_name)
    if soup then ref=nil;baked=nil
    elseif not baked then
        ref=nil
        if key then
            local ok,seen=pcall(pickup.observe_prop_attachment,actor,driver,side,mesh_name,key,km)
            ref=ok and seen or nil
        end
    end
    if ref and ref.position and ref.rotation then
        rotate_to(chosen:K2_GetComponentToWorld().Rotation,Core.quat_mul(quat(wrist.Rotation),ref.rotation))
        origin=diagnostic_vec(chosen:K2_GetComponentLocation())
        local offset=Core.rotate_by_quat(quat(wrist.Rotation),ref.position)
        local w=diagnostic_vec(obj:GetSocketLocation(driver.wrist))
        wanted={x=w.x+offset.x,y=w.y+offset.y,z=w.z+offset.z}
        source=baked and 'observed_mesh_to_wrist' or 'live_attached_mesh_to_wrist'
    elseif row.socket and chosen:DoesSocketExist(row.socket) then
        rotate_to(chosen:GetSocketTransform(row.socket,0).Rotation,quat(wrist.Rotation))
        origin=diagnostic_vec(chosen:GetSocketLocation(row.socket))
        wanted=diagnostic_vec(obj:GetSocketLocation(driver.wrist))
        source='item_socket'
    else
        local function point(bone) return diagnostic_vec(obj:GetSocketLocation(bone)) end
        local w,i,p=point(driver.wrist),point(driver.palm_index),point(driver.palm_pinky)
        local forward={x=(i.x+p.x)*.5-w.x,y=(i.y+p.y)*.5-w.y,z=(i.z+p.z)*.5-w.z}
        local across=Core.relative(i,p)
        local sign=side=='r' and -1 or 1
        local normal={x=sign*(across.y*forward.z-across.z*forward.y),y=sign*(across.z*forward.x-across.x*forward.z),z=sign*(across.x*forward.y-across.y*forward.x)}
        local magnitude=math.sqrt(normal.x^2+normal.y^2+normal.z^2)
        if magnitude<.001 then return end
        normal.x,normal.y,normal.z=normal.x/magnitude,normal.y/magnitude,normal.z/magnitude
        local bounds=shape:GetBounds()
        local ext=diagnostic_vec(bounds.BoxExtent)
        local axis,aim,anchor,size,roll_axis,roll_aim=fit.geometry(row,ext,diagnostic_vec(chosen:K2_GetComponentScale()))
        if soup then
            -- (index - pinky) cross wrist-to-knuckles points out of a right palm.
            normal.x,normal.y,normal.z=-normal.x,-normal.y,-normal.z
            axis,aim,roll_axis,roll_aim={x=0,y=0,z=1},'normal',{x=1,y=0,z=0},'forward'
        end
        local wrist_q=quat(wrist.Rotation)
        local directions={across=across,normal=normal,forward=forward}
        local rotation=fit.orient(Core,wrist_q,axis,directions[aim],roll_axis,directions[roll_aim])
        if not rotation then return end
        rotate_to(chosen:K2_GetComponentToWorld().Rotation,rotation)
        if soup then
            origin=diagnostic_vec(chosen:GetSocketLocation('Bottom'))
            clearance=.45
            wanted={x=w.x+.64*forward.x+clearance*normal.x,y=w.y+.64*forward.y+clearance*normal.y,z=w.z+.64*forward.z+clearance*normal.z}
            soup_fingers=fit.soup_fingers(math.max(size.x,size.y))
            source='soup_bottom_socket'
        else
            local tr=chosen:K2_GetComponentToWorld()
            local local_normal=diagnostic_vec(km:InverseTransformDirection(tr,engine_vec(normal.x,normal.y,normal.z)))
            clearance=fit.clearance(size,local_normal,anchor)
            local center=bounds.Origin
            origin=diagnostic_vec(km:TransformLocation(tr,engine_vec(center.X+anchor.x*ext.x,center.Y+anchor.y*ext.y,center.Z+anchor.z*ext.z)))
            wanted={x=w.x+.78*forward.x+clearance*normal.x,y=w.y+.78*forward.y+clearance*normal.y,z=w.z+.78*forward.z+clearance*normal.z}
            source='profile_geometry'
        end
    end
    local old=diagnostic_vec(actor:K2_GetActorLocation())
    local hit=StructObject.new(uevr.api:find_uobject('ScriptStruct /Script/Engine.HitResult'))
    actor:K2_SetActorLocation(engine_vec(old.x+wanted.x-origin.x,old.y+wanted.y-origin.y,old.z+wanted.z-origin.z),false,hit,true)
    local fingers=soup_fingers or ref and ref.fingers or row.fingers or fit.fingers(pickup.grips[row.family] or pickup.grips.unclassified,clearance or 2)
    state['item_grip_'..side]=fingers
    state['prop_pose_'..side]=true
    pcall(json.dump_file,'gothic_vr_grip_'..side..'.json',{version='0.3.333',item=key or row.id,mesh=mesh_name,side=side,
        route=route,source=source,family=row.family,clearance_cm=clearance,measured_native=baked and true or source=='live_attached_mesh_to_wrist'},4)
    return true
end
function pickup.apply_item_grip(actor,obj,driver,side,id,route)
    if pickup.prop_grips then
        local ok,used=pcall(pickup.catalog_grip,actor,obj,driver,side,id,route)
        if ok and used then return true end
        if not ok then pcall(json.dump_file,'gothic_vr_prop_fit_error.json',{item=id,hand=side,error=tostring(used)},0) end
    end
    local ok,result=pcall(pickup.item_grip,actor,obj,driver,side)
    if not ok then
        pcall(json.dump_file,'gothic_vr_grip_'..side..'.json',{version='0.3.297',error=tostring(result),item=actor:get_full_name()},4)
    end
    return ok and result
end
function pickup.flip_joint(actor)
    local km=uevr.api:find_uobject('Class /Script/Engine.KismetMathLibrary'):get_class_default_object()
    local meshclass=uevr.api:find_uobject('Class /Script/Engine.StaticMeshComponent')
    local direction=nil;local largest=0
    for _,mesh in ipairs(actor:K2_GetComponentsByClass(meshclass)) do
        if live(mesh.StaticMesh) then
            local ext=mesh.StaticMesh:GetBounds().BoxExtent
            local size=math.max(ext.X,ext.Y,ext.Z)
            if size>largest then
                largest=size
                local axis=ext.X>=ext.Y and ext.X>=ext.Z and engine_vec(1,0,0) or (ext.Y>=ext.Z and engine_vec(0,1,0) or engine_vec(0,0,1))
                direction=diagnostic_vec(km:TransformDirection(mesh:K2_GetComponentToWorld(),axis))
            end
        end
    end
    if not direction then return end
    local delta=Core.turn_quat(direction,{x=-direction.x,y=-direction.y,z=-direction.z})
    if not delta then return end
    local before={};local ext={};actor:GetActorBounds(false,before,ext,false)
    before=diagnostic_vec(before.result or before)
    local tr=actor.RootComponent:K2_GetComponentToWorld();local q=tr.Rotation
    local r=Core.quat_mul(delta,{x=q.X,y=q.Y,z=q.Z,w=q.W})
    q.X,q.Y,q.Z,q.W=r.x,r.y,r.z,r.w
    actor:K2_SetActorRotation(km:Quat_Rotator(q),true)
    local after={};actor:GetActorBounds(false,after,ext,false);after=diagnostic_vec(after.result or after)
    local pos=diagnostic_vec(actor:K2_GetActorLocation())
    local hit=StructObject.new(uevr.api:find_uobject('ScriptStruct /Script/Engine.HitResult'))
    actor:K2_SetActorLocation(engine_vec(pos.x+before.x-after.x,pos.y+before.y-after.y,pos.z+before.z-after.z),false,hit,true)
end
function pickup.try_fit(actor,obj,driver,side,bottle,keep_contact)
    local ok,err=pcall(pickup.fit,actor,obj,driver,side,bottle,keep_contact)
    if not ok then pcall(json.dump_file,'gothic_vr_grasp_error.json',{error=tostring(err)},4) end
end
function pickup.close_colony_ink(map)
    if not map.ink then return end
    local ok,err=pcall(pickup.paper_ink.close,map,destroy_visual)
    map.ink=nil
    if not ok and json then pcall(json.dump_file,'gothic_vr_colony_map_cleanup.json',{error=tostring(err)},0) end
end
function pickup.clear_menu(h)
    if h.colony_map then
        local map=h.colony_map
        state.pencil_pose=nil
        h.colony_map=nil
        pickup.close_colony_ink(map)
        if map.paper then destroy_visual(map.paper) end
    end
    h.throw_motion=nil
    if h.lute then
        pickup.lute_audience(pickup.runtime_pawn,h.lute,false,0)
        if h.lute.music then pcall(h.lute.music.stop,h.lute.music) end
        if h.lute.hidden and live(h.actor) then h.actor:SetActorHiddenInGame(false) end
        h.lute=nil;state.lute_held=nil
    end
    if h.consumption then pickup.cancel_consumption(h) end
    local side=h==pickup.r and 'r' or 'l'
    state['item_grip_'..side]=nil;state['wrap_'..side]=nil;state['prop_pose_'..side]=nil
    local visual=h.menu_visual
    h.menu_visual=nil;h.menu_def=nil;h.mouth_ready=false;h.menu_edible=nil
    if visual then rig.actors[visual]=nil;if live(visual) then visual:K2_DestroyActor() end end
end
-- Angular velocity in the tracking frame. Subtract artificial yaw before
-- differencing two poses, then rotate the resulting axis back into the world.
function pickup.spin_sample(m,q,base,dt)
    local yaw=math.rad(base and base.yaw or 0)
    local local_q=Core.quat_mul({x=0,y=0,z=-math.sin(.5*yaw),w=math.cos(.5*yaw)},
        {x=q.X,y=q.Y,z=q.Z,w=q.W})
    local last=m.rotation
    m.rotation=local_q
    if not last or dt<=.001 or dt>.10 then m.spin=nil;return end
    local delta=Core.quat_mul(local_q,{x=-last.x,y=-last.y,z=-last.z,w=last.w})
    local sin_half=math.sqrt(delta.x*delta.x+delta.y*delta.y+delta.z*delta.z)
    local rate=math.deg(2*math.atan(sin_half,math.abs(delta.w)))/dt
    if rate>1800 then m.spin=nil;return end
    local scale=sin_half>1e-6 and math.min(1080,rate)*(delta.w<0 and -1 or 1)/sin_half or 0
    local gain=1-math.exp(-dt/.016)
    local old=m.spin or {x=0,y=0,z=0}
    local v={x=old.x+(delta.x*scale-old.x)*gain,y=old.y+(delta.y*scale-old.y)*gain,
        z=old.z+(delta.z*scale-old.z)*gain}
    m.spin=v
    if v.x*v.x+v.y*v.y+v.z*v.z<35*35 then return end
    local c,s=math.cos(yaw),math.sin(yaw)
    return {x=c*v.x-s*v.y,y=s*v.x+c*v.y,z=v.z}
end
function pickup.track_throw(h,driver,obj,dt)
    local owner=h.actor or h.menu_visual
    if not live(owner) or not live(owner.RootComponent) or not driver or not driver.wrist or not live(obj) or h.consumption then
        h.throw_motion=nil;return
    end
    local m=h.throw_motion
    -- Pose blending is visual. Sampling that motion creates an artificial impulse
    -- or a dead interval on a quick catch and release. At a wall use actual travel.
    local swept=h.swept_grip
    local blocked=swept and swept.hit and swept.hit.bBlockingHit or false
    local from_hand=not blocked and (owner==h.menu_visual or swept~=nil)
    if not m or m.owner~=owner or m.from_hand~=from_hand or m.blocked~=blocked then
        m={owner=owner,from_hand=from_hand,blocked=blocked,steps={}};h.throw_motion=m
    end
    local frame=from_hand and obj:GetSocketTransform(driver.wrist,0) or owner.RootComponent:K2_GetComponentToWorld()
    local base=sampled_base or snapshot
    local measured=Core.throw_sample(m,diagnostic_vec(frame.Translation),base,dt)
    local v,phase,age=Core.item_release_motion(m,measured,dt,base and base.yaw or 0,blocked)
    m.velocity=v
    local reading=m.reading or {measured={},selected={}};m.reading=reading
    local function record(p,value)
        p.x,p.y,p.z=value and value.x or 0,value and value.y or 0,value and value.z or 0
    end
    record(reading.measured,measured);record(reading.selected,v)
    reading.phase,reading.age_ms,reading.source=phase,age and age*1000,from_hand and 'wrist' or 'item_body'
    local spin=pickup.spin_sample(m,frame.Rotation,base,dt)
    if spin then
        m.velocity=m.velocity or {x=0,y=0,z=0}
        m.velocity.spin=spin
    end
end
function pickup.drop_item(actor,velocity)
    local v=velocity or {x=0,y=0,z=0}
    local moving=v.x~=0 or v.y~=0 or v.z~=0
    local weight,strength
    if moving and pickup.finishing_bridge then
        local ok,attributes=pcall(function()
            return pickup.finishing_bridge:GetVRThrowAttributes(pickup.runtime_pawn,actor)
        end)
        if ok and attributes then weight,strength=attributes.X,attributes.Y end
    end
    local scale=Core.item_launch_scale(weight,strength)
    local linear=engine_vec(v.x*scale,v.y*scale,v.z*scale)
    actor:SetDrop(0,moving,linear)
    local spin_ok,linear_applied=false,false
    if moving or v.spin then
        -- Build106 enables simulation in SetDrop, but the native impulse on a
        -- loose apple, loaf or cup leaves launch speed near zero. Assign cm/s
        -- once on the body that actually simulates. Gravity owns later frames.
        pcall(function()
            local body=actor.RootComponent
            if not live(body) or not body:IsSimulatingPhysics('None') then body=actor:GetCollisionComponent() end
            if not live(body) or not body:IsSimulatingPhysics('None') then return end
            if moving and body:get_class():find_function('SetPhysicsLinearVelocity') then
                -- A newly spawned inventory visual may first acquire a physical
                -- mass inside SetDrop. Use it when the definition has no weight.
                if type(weight)=='number' and weight<=0 and body:get_class():find_function('GetMass') then
                    weight=body:GetMass()
                    scale=Core.item_launch_scale(weight,strength)
                    linear=engine_vec(v.x*scale,v.y*scale,v.z*scale)
                end
                body:SetPhysicsLinearVelocity(linear,false,'None')
                linear_applied=true
            end
            if v.spin and body:get_class():find_function('SetPhysicsAngularVelocityInDegrees') then
                body:SetPhysicsAngularVelocityInDegrees(engine_vec(v.spin.x,v.spin.y,v.spin.z),false,'None')
                spin_ok=true
            end
        end)
    end
    if pickup.air then pcall(pickup.air.release,actor) end
    return v.spin and spin_ok,moving and {weight=weight,strength=strength,scale=scale,
        applied=linear_applied,cm_s={x=v.x*scale,y=v.y*scale,z=v.z*scale}} or nil
end
function pickup.release(h,drop,velocity)
    if h.loose_part then
        local part,hand=h.loose_part,h.loose_hand
        h.loose_part=nil;h.loose_hand=nil;h.loose_source=nil;h.actor=nil;h.root=nil;h.grip_start=nil
        if live(part) then part:ReleaseLooseGrip(hand) end
        pickup.clear_menu(h)
        return
    end
    local reading=h.throw_motion and h.throw_motion.reading
    pickup.clear_menu(h)
    h.swept_grip=nil
    if h.attached and live(h.actor) then
        h.actor:K2_DetachFromActor(1,1,1)
    end
    h.attached=nil
    if live(h.root) and h.physics then h.root:SetSimulatePhysics(true) end
    local actor=h.actor
    h.actor=nil;h.root=nil;h.physics=nil;h.loose_id=nil;h.loose_def=nil
    if drop and live(actor) then
        h.stage='падение предмета'
        local name=actor:get_full_name()
        local spin_applied,launch,drop_called
        local ok,err=pcall(function()
            assert(actor:get_class():find_function('SetDrop'),'SetDrop недоступен')
            local torch=name:lower():find('itmw_1h_torch',1,true)
            local was_lit=false
            if torch then
                was_lit=pickup.transfer_torch_flame(actor,actor)
            end
            spin_applied,launch=pickup.drop_item(actor,velocity)
            drop_called=true
            if torch then pickup.torch(actor,false,was_lit) end
        end)
        pickup.status=ok and 'Предмет отпущен' or tostring(err)
        pcall(function() json.dump_file('gothic_vr_drop.json',{version='0.3.359',item=name,velocity=velocity,reading=reading,launch=launch,called=drop_called==true,spin_applied=spin_applied,error=not ok and tostring(err) or nil},4) end)
    end
end
function pickup.reset(controller,pawn)
    if pickup.air then pickup.air.reset() end
    pickup.clear_crossbow(pawn,false)
    pickup.torch_fire_contact(nil,'l');pickup.torch_fire_contact(nil,'r')
    pickup.torch_meshes=nil;pickup.torch_recent=nil;pickup.torch_previous=nil
    pickup.torch_classes=nil
    if pickup.end_pouch then pickup.end_pouch(pickup.l,false);pickup.end_pouch(pickup.r,false) end
    if pickup.forget_water_session then pickup.forget_water_session() end
    pickup.end_climb()
    state.vertical_action=nil;state.vertical_zone=0
    pickup.end_magic(controller,pawn)
    state.use_held=nil
    if pickup.settle then pickup.settle(true) end
    for _,side in ipairs({'l','r'}) do
        local h=pickup[side]
        h.self_grab=nil;h.self_touch=nil
        h.last_draw=nil
        pickup.stop_breath(h)
        for _,key in ipairs({'forearm','blade_proxy'}) do
            local part=h[key]
            if part and part.active and live(part.comp) then part.comp:SetCollisionEnabled(0) end
            if part then part.active=false end
        end
        h.npc=nil;h.npc_touch=nil;pickup.release(h,h.lute~=nil and h.actor~=nil);h.down=true
    end
end
pickup.world_paths={
    ['itai_box']='/Game/Items/Ambient/BP_ItAI_Box_World.BP_ItAI_Box_World_C',
    ['itai_brushwood']='/Game/Items/Ambient/BP_ItAI_BrushWood_World.BP_ItAI_BrushWood_World_C',
    ['itai_foodbag']='/Game/Items/Ambient/BP_ItAI_Foodbag_World.BP_ItAI_Foodbag_World_C',
    ['itai_orebag']='/Game/Items/Ambient/BP_ItAI_Orebag_World.BP_ItAI_Orebag_World_C',
    ['itai_plank']='/Game/Items/Ambient/BP_ItAI_Plank_World.BP_ItAI_Plank_World_C',
    ['itam_arrow']='/Game/Items/Misc/BP_ItAm_Arrow_World.BP_ItAm_Arrow_World_C',
    ['itam_bolt']='/Game/Items/Misc/BP_ItAm_Bolt_World.BP_ItAm_Bolt_World_C',
    ['itar_rune_balllightning']='/Game/Items/Rune/BP_ItAr_Rune_BallLightning_World.BP_ItAr_Rune_BallLightning_World_C',
    ['itar_rune_breathofdeath']='/Game/Items/Rune/BP_ItAr_Rune_BreathOfDeath_World.BP_ItAr_Rune_BreathOfDeath_World_C',
    ['itar_rune_chainlightning']='/Game/Items/Rune/BP_ItAr_Rune_ChainLightning_World.BP_ItAr_Rune_ChainLightning_World_C',
    ['itar_rune_charm']='/Game/Items/Rune/BP_ItAr_Rune_Charm_World.BP_ItAr_Rune_Charm_World_C',
    ['itar_rune_control']='/Game/Items/Rune/BP_ItAr_Rune_Control_World.BP_ItAr_Rune_Control_World_C',
    ['itar_rune_deathtotheundead']='/Game/Items/Rune/BP_ItAr_Rune_DeathToTheUndead_World.BP_ItAr_Rune_DeathToTheUndead_World_C',
    ['itar_rune_fireball']='/Game/Items/Rune/BP_ItAr_Rune_FireBall_World.BP_ItAr_Rune_FireBall_World_C',
    ['itar_rune_firebolt']='/Game/Items/Rune/BP_ItAr_Rune_FireBolt_World.BP_ItAr_Rune_FireBolt_World_C',
    ['itar_rune_firerain']='/Game/Items/Rune/BP_ItAr_Rune_FireRain_World.BP_ItAr_Rune_FireRain_World_C',
    ['itar_rune_fistofwind']='/Game/Items/Rune/BP_ItAr_Rune_FistOfWind_World.BP_ItAr_Rune_FistOfWind_World_C',
    ['itar_rune_heal']='/Game/Items/Rune/BP_ItAr_Rune_Heal_World.BP_ItAr_Rune_Heal_World_C',
    ['itar_rune_iceblock']='/Game/Items/Rune/BP_ItAr_Rune_IceBlock_World.BP_ItAr_Rune_IceBlock_World_C',
    ['itar_rune_icebolt']='/Game/Items/Rune/BP_ItAr_Rune_IceBolt_World.BP_ItAr_Rune_IceBolt_World_C',
    ['itar_rune_icewave']='/Game/Items/Rune/BP_ItAr_Rune_IceWave_World.BP_ItAr_Rune_IceWave_World_C',
    ['itar_rune_light']='/Game/Items/Rune/BP_ItAr_Rune_Light_World.BP_ItAr_Rune_Light_World_C',
    ['itar_rune_pyrokinesis']='/Game/Items/Rune/BP_ItAr_Rune_Pyrokinesis_World.BP_ItAr_Rune_Pyrokinesis_World_C',
    ['itar_rune_sleep']='/Game/Items/Rune/BP_ItAr_Rune_Sleep_World.BP_ItAr_Rune_Sleep_World_C',
    ['itar_rune_stormfist']='/Game/Items/Rune/BP_ItAr_Rune_StormFist_World.BP_ItAr_Rune_StormFist_World_C',
    ['itar_rune_stormoffire']='/Game/Items/Rune/BP_ItAr_Rune_StormOfFire_World.BP_ItAr_Rune_StormOfFire_World_C',
    ['itar_rune_telekinesis']='/Game/Items/Rune/BP_ItAr_Rune_Telekinesis_World.BP_ItAr_Rune_Telekinesis_World_C',
    ['itar_rune_teleporttomagiciansoffire']='/Game/Items/Rune/BP_ItAr_Rune_TeleportToMagiciansOfFire_World.BP_ItAr_Rune_TeleportToMagiciansOfFire_World_C',
    ['itar_rune_teleporttomagiciansofwater']='/Game/Items/Rune/BP_ItAr_Rune_TeleportToMagiciansOfWater_World.BP_ItAr_Rune_TeleportToMagiciansOfWater_World_C',
    ['itar_rune_teleporttonecromancer']='/Game/Items/Rune/BP_ItAr_Rune_TeleportToNecromancer_World.BP_ItAr_Rune_TeleportToNecromancer_World_C',
    ['itar_rune_teleporttosunkentower']='/Game/Items/Rune/BP_ItAr_Rune_TeleportToSunkenTower_World.BP_ItAr_Rune_TeleportToSunkenTower_World_C',
    ['itar_rune_teleporttoswampcamp']='/Game/Items/Rune/BP_ItAr_Rune_TeleportToSwampCamp_World.BP_ItAr_Rune_TeleportToSwampCamp_World_C',
    ['itar_rune_urizielwaveofdeath']='/Game/Items/Rune/BP_ItAr_Rune_UrizielWaveOfDeath_World.BP_ItAr_Rune_UrizielWaveOfDeath_World_C',
    ['itar_scroll_balllightning']='/Game/Items/Scroll/BP_ItAr_Scroll_BallLightning_World.BP_ItAr_Scroll_BallLightning_World_C',
    ['itar_scroll_chainlightning']='/Game/Items/Scroll/BP_ItAr_Scroll_ChainLightning_World.BP_ItAr_Scroll_ChainLightning_World_C',
    ['itar_scroll_charm']='/Game/Items/Scroll/BP_ItAr_Scroll_Charm_World.BP_ItAr_Scroll_Charm_World_C',
    ['itar_scroll_control']='/Game/Items/Scroll/BP_ItAr_Scroll_Control_World.BP_ItAr_Scroll_Control_World_C',
    ['itar_scroll_deathtotheundead']='/Game/Items/Scroll/BP_ItAr_Scroll_DeathToTheUndead_World.BP_ItAr_Scroll_DeathToTheUndead_World_C',
    ['itar_scroll_fear']='/Game/Items/Scroll/BP_ItAr_Scroll_Fear_World.BP_ItAr_Scroll_Fear_World_C',
    ['itar_scroll_fireball']='/Game/Items/Scroll/BP_ItAr_Scroll_FireBall_World.BP_ItAr_Scroll_FireBall_World_C',
    ['itar_scroll_firebolt']='/Game/Items/Scroll/BP_ItAr_Scroll_FireBolt_World.BP_ItAr_Scroll_FireBolt_World_C',
    ['itar_scroll_firerain']='/Game/Items/Scroll/BP_ItAr_Scroll_FireRain_World.BP_ItAr_Scroll_FireRain_World_C',
    ['itar_scroll_fistofwind']='/Game/Items/Scroll/BP_ItAr_Scroll_FistOfWind_World.BP_ItAr_Scroll_FistOfWind_World_C',
    ['itar_scroll_heal']='/Game/Items/Scroll/BP_ItAr_Scroll_Heal_World.BP_ItAr_Scroll_Heal_World_C',
    ['itar_scroll_iceblock']='/Game/Items/Scroll/BP_ItAr_Scroll_IceBlock_World.BP_ItAr_Scroll_IceBlock_World_C',
    ['itar_scroll_icebolt']='/Game/Items/Scroll/BP_ItAr_Scroll_IceBolt_World.BP_ItAr_Scroll_IceBolt_World_C',
    ['itar_scroll_icewave']='/Game/Items/Scroll/BP_ItAr_Scroll_IceWave_World.BP_ItAr_Scroll_IceWave_World_C',
    ['itar_scroll_innospray']='/Game/Items/Scroll/BP_ItAr_Scroll_InnosPray_World.BP_ItAr_Scroll_InnosPray_World_C',
    ['itar_scroll_light']='/Game/Items/Scroll/BP_ItAr_Scroll_Light_World.BP_ItAr_Scroll_Light_World_C',
    ['itar_scroll_pyrokinesis']='/Game/Items/Scroll/BP_ItAr_Scroll_Pyrokinesis_World.BP_ItAr_Scroll_Pyrokinesis_World_C',
    ['itar_scroll_shrink']='/Game/Items/Scroll/BP_ItAr_Scroll_Shrink_World.BP_ItAr_Scroll_Shrink_World_C',
    ['itar_scroll_sleep']='/Game/Items/Scroll/BP_ItAr_Scroll_Sleep_World.BP_ItAr_Scroll_Sleep_World_C',
    ['itar_scroll_stormfist']='/Game/Items/Scroll/BP_ItAr_Scroll_StormFist_World.BP_ItAr_Scroll_StormFist_World_C',
    ['itar_scroll_stormoffire']='/Game/Items/Scroll/BP_ItAr_Scroll_StormOfFire_World.BP_ItAr_Scroll_StormOfFire_World_C',
    ['itar_scroll_summonarmyofdarkness']='/Game/Items/Scroll/BP_ItAr_Scroll_SummonArmyOfDarkness_World.BP_ItAr_Scroll_SummonArmyOfDarkness_World_C',
    ['itar_scroll_summondemon']='/Game/Items/Scroll/BP_ItAr_Scroll_SummonDemon_World.BP_ItAr_Scroll_SummonDemon_World_C',
    ['itar_scroll_summongolem']='/Game/Items/Scroll/BP_ItAr_Scroll_SummonGolem_World.BP_ItAr_Scroll_SummonGolem_World_C',
    ['itar_scroll_summonskeletons']='/Game/Items/Scroll/BP_ItAr_Scroll_SummonSkeletons_World.BP_ItAr_Scroll_SummonSkeletons_World_C',
    ['itar_scroll_telekinesis']='/Game/Items/Scroll/BP_ItAr_Scroll_Telekinesis_World.BP_ItAr_Scroll_Telekinesis_World_C',
    ['itar_scroll_transformbiter']='/Game/Items/Scroll/BP_ItAr_Scroll_TransformBiter_World.BP_ItAr_Scroll_TransformBiter_World_C',
    ['itar_scroll_transformbloodfly']='/Game/Items/Scroll/BP_ItAr_Scroll_TransformBloodfly_World.BP_ItAr_Scroll_TransformBloodfly_World_C',
    ['itar_scroll_transformbloodhound']='/Game/Items/Scroll/BP_ItAr_Scroll_TransformBloodhound_World.BP_ItAr_Scroll_TransformBloodhound_World_C',
    ['itar_scroll_transformfirelizard']='/Game/Items/Scroll/BP_ItAr_Scroll_TransformFireLizard_World.BP_ItAr_Scroll_TransformFireLizard_World_C',
    ['itar_scroll_transformharpy']='/Game/Items/Scroll/BP_ItAr_Scroll_TransformHarpy_World.BP_ItAr_Scroll_TransformHarpy_World_C',
    ['itar_scroll_transformlizard']='/Game/Items/Scroll/BP_ItAr_Scroll_TransformLizard_World.BP_ItAr_Scroll_TransformLizard_World_C',
    ['itar_scroll_transformlurker']='/Game/Items/Scroll/BP_ItAr_Scroll_TransformLurker_World.BP_ItAr_Scroll_TransformLurker_World_C',
    ['itar_scroll_transformmeatbug']='/Game/Items/Scroll/BP_ItAr_Scroll_TransformMeatbug_World.BP_ItAr_Scroll_TransformMeatbug_World_C',
    ['itar_scroll_transformminecrawler']='/Game/Items/Scroll/BP_ItAr_Scroll_TransformMinecrawler_World.BP_ItAr_Scroll_TransformMinecrawler_World_C',
    ['itar_scroll_transformmolerat']='/Game/Items/Scroll/BP_ItAr_Scroll_TransformMolerat_World.BP_ItAr_Scroll_TransformMolerat_World_C',
    ['itar_scroll_transformorcdog']='/Game/Items/Scroll/BP_ItAr_Scroll_TransformOrcDog_World.BP_ItAr_Scroll_TransformOrcDog_World_C',
    ['itar_scroll_transformrazor']='/Game/Items/Scroll/BP_ItAr_Scroll_TransformRazor_World.BP_ItAr_Scroll_TransformRazor_World_C',
    ['itar_scroll_transformscavenger']='/Game/Items/Scroll/BP_ItAr_Scroll_TransformScavenger_World.BP_ItAr_Scroll_TransformScavenger_World_C',
    ['itar_scroll_transformshadowbeast']='/Game/Items/Scroll/BP_ItAr_Scroll_TransformShadowbeast_World.BP_ItAr_Scroll_TransformShadowbeast_World_C',
    ['itar_scroll_transformsnapper']='/Game/Items/Scroll/BP_ItAr_Scroll_TransformSnapper_World.BP_ItAr_Scroll_TransformSnapper_World_C',
    ['itar_scroll_transformswampshark']='/Game/Items/Scroll/BP_ItAr_Scroll_TransformSwampshark_World.BP_ItAr_Scroll_TransformSwampshark_World_C',
    ['itar_scroll_transformwolf']='/Game/Items/Scroll/BP_ItAr_Scroll_TransformWolf_World.BP_ItAr_Scroll_TransformWolf_World_C',
    ['itat_amulet_brotherhood']='/Game/Items/Amulet/BP_ItAt_Amulet_Brotherhood_World.BP_ItAt_Amulet_Brotherhood_World_C',
    ['itat_amulet_dexterity_01']='/Game/Items/Amulet/BP_ItAt_Amulet_Dexterity_01_World.BP_ItAt_Amulet_Dexterity_01_World_C',
    ['itat_amulet_dexterity_02']='/Game/Items/Amulet/BP_ItAt_Amulet_Dexterity_02_World.BP_ItAt_Amulet_Dexterity_02_World_C',
    ['itat_amulet_enlight']='/Game/Items/Amulet/BP_ItAt_Amulet_Enlight_World.BP_ItAt_Amulet_Enlight_World_C',
    ['itat_amulet_fire']='/Game/Items/Amulet/BP_ItAt_Amulet_Fire_World.BP_ItAt_Amulet_Fire_World_C',
    ['itat_amulet_innos']='/Game/Items/Amulet/BP_ItAt_Amulet_Innos_World.BP_ItAt_Amulet_Innos_World_C',
    ['itat_amulet_life']='/Game/Items/Amulet/BP_ItAt_Amulet_Life_World.BP_ItAt_Amulet_Life_World_C',
    ['itat_amulet_magic_01']='/Game/Items/Amulet/BP_ItAt_Amulet_Magic_01_World.BP_ItAt_Amulet_Magic_01_World_C',
    ['itat_amulet_magic_02']='/Game/Items/Amulet/BP_ItAt_Amulet_Magic_02_World.BP_ItAt_Amulet_Magic_02_World_C',
    ['itat_amulet_magicfire']='/Game/Items/Amulet/BP_ItAt_Amulet_Magicfire_World.BP_ItAt_Amulet_Magicfire_World_C',
    ['itat_amulet_neks']='/Game/Items/Amulet/BP_ItAt_Amulet_Neks_World.BP_ItAt_Amulet_Neks_World_C',
    ['itat_amulet_orc']='/Game/Items/Amulet/BP_ItAt_Amulet_Orc_World.BP_ItAt_Amulet_Orc_World_C',
    ['itat_amulet_orcmummy']='/Game/Items/Amulet/BP_ItAt_Amulet_OrcMummy_World.BP_ItAt_Amulet_OrcMummy_World_C',
    ['itat_amulet_power']='/Game/Items/Amulet/BP_ItAt_Amulet_Power_World.BP_ItAt_Amulet_Power_World_C',
    ['itat_amulet_projectile']='/Game/Items/Amulet/BP_ItAt_Amulet_Projectile_World.BP_ItAt_Amulet_Projectile_World_C',
    ['itat_amulet_protection']='/Game/Items/Amulet/BP_ItAt_Amulet_Protection_World.BP_ItAt_Amulet_Protection_World_C',
    ['itat_amulet_ranged']='/Game/Items/Amulet/BP_ItAt_Amulet_Ranged_World.BP_ItAt_Amulet_Ranged_World_C',
    ['itat_amulet_strong_01']='/Game/Items/Amulet/BP_ItAt_Amulet_Strong_01_World.BP_ItAt_Amulet_Strong_01_World_C',
    ['itat_amulet_strong_02']='/Game/Items/Amulet/BP_ItAt_Amulet_Strong_02_World.BP_ItAt_Amulet_Strong_02_World_C',
    ['itat_amulet_ulu_talisman']='/Game/Items/Misc/BP_ItAt_Amulet_Ulu_Talisman_World.BP_ItAt_Amulet_Ulu_Talisman_World_C',
    ['itat_amulet_water']='/Game/Items/Amulet/BP_ItAt_Amulet_Water_World.BP_ItAt_Amulet_Water_World_C',
    ['itat_amulet_weapon']='/Game/Items/Amulet/BP_ItAt_Amulet_Weapon_World.BP_ItAt_Amulet_Weapon_World_C',
    ['itat_biter_01']='/Game/Items/Material/BP_ItAt_Biter_01_World.BP_ItAt_Biter_01_World_C',
    ['itat_biter_02']='/Game/Items/Material/BP_ItAt_Biter_02_World.BP_ItAt_Biter_02_World_C',
    ['itat_biter_03']='/Game/Items/Material/BP_ItAt_Biter_03_World.BP_ItAt_Biter_03_World_C',
    ['itat_bloodfly_01']='/Game/Items/Material/BP_ItAt_Bloodfly_01_World.BP_ItAt_Bloodfly_01_World_C',
    ['itat_bloodfly_02']='/Game/Items/Material/BP_ItAt_Bloodfly_02_World.BP_ItAt_Bloodfly_02_World_C',
    ['itat_bloodfly_03']='/Game/Items/Material/BP_ItAt_Bloodfly_03_World.BP_ItAt_Bloodfly_03_World_C',
    ['itat_bloodhound_01']='/Game/Items/Material/BP_ItAt_Bloodhound_01_World.BP_ItAt_Bloodhound_01_World_C',
    ['itat_bloodhound_02']='/Game/Items/Material/BP_ItAt_Bloodhound_02_World.BP_ItAt_Bloodhound_02_World_C',
    ['itat_crawler_01']='/Game/Items/Material/BP_ItAt_Crawler_01_World.BP_ItAt_Crawler_01_World_C',
    ['itat_crawler_02']='/Game/Items/Material/BP_ItAt_Crawler_02_World.BP_ItAt_Crawler_02_World_C',
    ['itat_crawlerqueen']='/Game/Items/Material/BP_ItAt_Crawlerqueen_World.BP_ItAt_Crawlerqueen_World_C',
    ['itat_damlurker_01']='/Game/Items/Material/BP_ItAt_Damlurker_01_World.BP_ItAt_Damlurker_01_World_C',
    ['itat_firegolem_01']='/Game/Items/Material/BP_ItAt_Firegolem_01_World.BP_ItAt_Firegolem_01_World_C',
    ['itat_firegolem_02']='/Game/Items/Material/BP_ItAt_Firegolem_02_World.BP_ItAt_Firegolem_02_World_C',
    ['itat_firelizard_01']='/Game/Items/Material/BP_ItAt_Firelizard_01_World.BP_ItAt_Firelizard_01_World_C',
    ['itat_firelizard_02']='/Game/Items/Material/BP_ItAt_Firelizard_02_World.BP_ItAt_Firelizard_02_World_C',
    ['itat_firelizard_03']='/Game/Items/Material/BP_ItAt_Firelizard_03_World.BP_ItAt_Firelizard_03_World_C',
    ['itat_firelizard_04']='/Game/Items/Material/BP_ItAt_Firelizard_04_World.BP_ItAt_Firelizard_04_World_C',
    ['itat_firelizard_05']='/Game/Items/Material/BP_ItAt_Firelizard_05_World.BP_ItAt_Firelizard_05_World_C',
    ['itat_harpy_01']='/Game/Items/Material/BP_ItAt_Harpy_01_World.BP_ItAt_Harpy_01_World_C',
    ['itat_harpy_02']='/Game/Items/Material/BP_ItAt_Harpy_02_World.BP_ItAt_Harpy_02_World_C',
    ['itat_icegolem_01']='/Game/Items/Material/BP_ItAt_Icegolem_01_World.BP_ItAt_Icegolem_01_World_C',
    ['itat_icegolem_02']='/Game/Items/Material/BP_ItAt_Icegolem_02_World.BP_ItAt_Icegolem_02_World_C',
    ['itat_lizard_01']='/Game/Items/Material/BP_ItAt_Lizard_01_World.BP_ItAt_Lizard_01_World_C',
    ['itat_lizard_02']='/Game/Items/Material/BP_ItAt_Lizard_02_World.BP_ItAt_Lizard_02_World_C',
    ['itat_lizard_03']='/Game/Items/Material/BP_ItAt_Lizard_03_World.BP_ItAt_Lizard_03_World_C',
    ['itat_lurker_01']='/Game/Items/Material/BP_ItAt_Lurker_01_World.BP_ItAt_Lurker_01_World_C',
    ['itat_lurker_02']='/Game/Items/Material/BP_ItAt_Lurker_02_World.BP_ItAt_Lurker_02_World_C',
    ['itat_lurker_03']='/Game/Items/Material/BP_ItAt_Lurker_03_World.BP_ItAt_Lurker_03_World_C',
    ['itat_meatbug_01']='/Game/Items/Food/BP_ItAt_Meatbug_01_World.BP_ItAt_Meatbug_01_World_C',
    ['itat_minecrawlerqueen_01']='/Game/Items/Material/BP_ItAt_Minecrawlerqueen_01_World.BP_ItAt_Minecrawlerqueen_01_World_C',
    ['itat_orcdog_01']='/Game/Items/Material/BP_ItAt_Orcdog_01_World.BP_ItAt_Orcdog_01_World_C',
    ['itat_orcdog_02']='/Game/Items/Material/BP_ItAt_Orcdog_02_World.BP_ItAt_Orcdog_02_World_C',
    ['itat_razor_01']='/Game/Items/Material/BP_ItAt_Razor_01_World.BP_ItAt_Razor_01_World_C',
    ['itat_razor_02']='/Game/Items/Material/BP_ItAt_Razor_02_World.BP_ItAt_Razor_02_World_C',
    ['itat_ring_enlight']='/Game/Items/Ring/BP_ItAt_Ring_Enlight_World.BP_ItAt_Ring_Enlight_World_C',
    ['itat_ring_fire_01']='/Game/Items/Ring/BP_ItAt_Ring_Fire_01_World.BP_ItAt_Ring_Fire_01_World_C',
    ['itat_ring_fire_02']='/Game/Items/Ring/BP_ItAt_Ring_Fire_02_World.BP_ItAt_Ring_Fire_02_World_C',
    ['itat_ring_life_01']='/Game/Items/Ring/BP_ItAt_Ring_Life_01_World.BP_ItAt_Ring_Life_01_World_C',
    ['itat_ring_life_02']='/Game/Items/Ring/BP_ItAt_Ring_Life_02_World.BP_ItAt_Ring_Life_02_World_C',
    ['itat_ring_magic_01']='/Game/Items/Ring/BP_ItAt_Ring_Magic_01_World.BP_ItAt_Ring_Magic_01_World_C',
    ['itat_ring_magic_02']='/Game/Items/Ring/BP_ItAt_Ring_Magic_02_World.BP_ItAt_Ring_Magic_02_World_C',
    ['itat_ring_magic_03']='/Game/Items/Ring/BP_ItAt_Ring_Magic_03_World.BP_ItAt_Ring_Magic_03_World_C',
    ['itat_ring_magicfire_01']='/Game/Items/Ring/BP_ItAt_Ring_Magicfire_01_World.BP_ItAt_Ring_Magicfire_01_World_C',
    ['itat_ring_magicfire_02']='/Game/Items/Ring/BP_ItAt_Ring_Magicfire_02_World.BP_ItAt_Ring_Magicfire_02_World_C',
    ['itat_ring_mordrag']='/Game/Items/Ring/BP_ItAt_Ring_Mordrag_World.BP_ItAt_Ring_Mordrag_World_C',
    ['itat_ring_power']='/Game/Items/Ring/BP_ItAt_Ring_Power_World.BP_ItAt_Ring_Power_World_C',
    ['itat_ring_projectile_01']='/Game/Items/Ring/BP_ItAt_Ring_Projectile_01_World.BP_ItAt_Ring_Projectile_01_World_C',
    ['itat_ring_projectile_02']='/Game/Items/Ring/BP_ItAt_Ring_Projectile_02_World.BP_ItAt_Ring_Projectile_02_World_C',
    ['itat_ring_ranged_01']='/Game/Items/Ring/BP_ItAt_Ring_Ranged_01_World.BP_ItAt_Ring_Ranged_01_World_C',
    ['itat_ring_ranged_02']='/Game/Items/Ring/BP_ItAt_Ring_Ranged_02_World.BP_ItAt_Ring_Ranged_02_World_C',
    ['itat_ring_scatty']='/Game/Items/Ring/BP_ItAt_Ring_Scatty_World.BP_ItAt_Ring_Scatty_World_C',
    ['itat_ring_skill_01']='/Game/Items/Ring/BP_ItAt_Ring_Skill_01_World.BP_ItAt_Ring_Skill_01_World_C',
    ['itat_ring_skill_02']='/Game/Items/Ring/BP_ItAt_Ring_Skill_02_World.BP_ItAt_Ring_Skill_02_World_C',
    ['itat_ring_strong_01']='/Game/Items/Ring/BP_ItAt_Ring_Strong_01_World.BP_ItAt_Ring_Strong_01_World_C',
    ['itat_ring_strong_02']='/Game/Items/Ring/BP_ItAt_Ring_Strong_02_World.BP_ItAt_Ring_Strong_02_World_C',
    ['itat_ring_total_01']='/Game/Items/Ring/BP_ItAt_Ring_Total_01_World.BP_ItAt_Ring_Total_01_World_C',
    ['itat_ring_total_02']='/Game/Items/Ring/BP_ItAt_Ring_Total_02_World.BP_ItAt_Ring_Total_02_World_C',
    ['itat_ring_weapon_01']='/Game/Items/Ring/BP_ItAt_Ring_Weapon_01_World.BP_ItAt_Ring_Weapon_01_World_C',
    ['itat_ring_weapon_02']='/Game/Items/Ring/BP_ItAt_Ring_Weapon_02_World.BP_ItAt_Ring_Weapon_02_World_C',
    ['itat_scavenger_01']='/Game/Items/Material/BP_ItAt_Scavenger_01_World.BP_ItAt_Scavenger_01_World_C',
    ['itat_scavenger_02']='/Game/Items/Material/BP_ItAt_Scavenger_02_World.BP_ItAt_Scavenger_02_World_C',
    ['itat_shadow_01']='/Game/Items/Material/BP_ItAt_Shadow_01_World.BP_ItAt_Shadow_01_World_C',
    ['itat_shadow_02']='/Game/Items/Material/BP_ItAt_Shadow_02_World.BP_ItAt_Shadow_02_World_C',
    ['itat_shadow_03']='/Game/Items/Material/BP_ItAt_Shadow_03_World.BP_ItAt_Shadow_03_World_C',
    ['itat_shadow_04']='/Game/Items/Material/BP_ItAt_Shadow_04_World.BP_ItAt_Shadow_04_World_C',
    ['itat_shadow_05']='/Game/Items/Material/BP_ItAt_Shadow_05_World.BP_ItAt_Shadow_05_World_C',
    ['itat_shadow_06']='/Game/Items/Material/BP_ItAt_Shadow_06_World.BP_ItAt_Shadow_06_World_C',
    ['itat_snapper_01']='/Game/Items/Material/BP_ItAt_Snapper_01_World.BP_ItAt_Snapper_01_World_C',
    ['itat_snapper_02']='/Game/Items/Material/BP_ItAt_Snapper_02_World.BP_ItAt_Snapper_02_World_C',
    ['itat_stonegolem_01']='/Game/Items/Material/BP_ItAt_Stonegolem_01_World.BP_ItAt_Stonegolem_01_World_C',
    ['itat_stonegolem_02']='/Game/Items/Material/BP_ItAt_Stonegolem_02_World.BP_ItAt_Stonegolem_02_World_C',
    ['itat_swampshark_01']='/Game/Items/Material/BP_ItAt_Swampshark_01_World.BP_ItAt_Swampshark_01_World_C',
    ['itat_swampshark_02']='/Game/Items/Material/BP_ItAt_Swampshark_02_World.BP_ItAt_Swampshark_02_World_C',
    ['itat_swampshark_03']='/Game/Items/Material/BP_ItAt_Swampshark_03_World.BP_ItAt_Swampshark_03_World_C',
    ['itat_swampshark_04']='/Game/Items/Material/BP_ItAt_Swampshark_04_World.BP_ItAt_Swampshark_04_World_C',
    ['itat_teeth_01']='/Game/Items/Material/BP_ItAt_Teeth_01_World.BP_ItAt_Teeth_01_World_C',
    ['itat_troll_01']='/Game/Items/Material/BP_ItAt_Troll_01_World.BP_ItAt_Troll_01_World_C',
    ['itat_troll_02']='/Game/Items/Material/BP_ItAt_Troll_02_World.BP_ItAt_Troll_02_World_C',
    ['itat_troll_03']='/Game/Items/Material/BP_ItAt_Troll_03_World.BP_ItAt_Troll_03_World_C',
    ['itat_wolf_01']='/Game/Items/Material/BP_ItAt_Wolf_01_World.BP_ItAt_Wolf_01_World_C',
    ['itat_wolf_02']='/Game/Items/Material/BP_ItAt_Wolf_02_World.BP_ItAt_Wolf_02_World_C',
    ['itat_wolf_03']='/Game/Items/Material/BP_ItAt_Wolf_03_World.BP_ItAt_Wolf_03_World_C',
    ['itfo_apple']='/Game/Items/Food/BP_ItFo_Apple_World.BP_ItFo_Apple_World_C',
    ['itfo_cabbage']='/Game/Items/Food/BP_ItFo_Cabbage_World.BP_ItFo_Cabbage_World_C',
    ['itfo_carrot']='/Game/Items/Food/BP_ItFo_Carrot_World.BP_ItFo_Carrot_World_C',
    ['itfo_cheese']='/Game/Items/Food/BP_ItFo_Cheese_World.BP_ItFo_Cheese_World_C',
    ['itfo_crawlersoup']='/Game/Items/Food/BP_ItFo_Crawlersoup_World.BP_ItFo_Crawlersoup_World_C',
    ['itfo_dragonsbreathstew']='/Game/Items/Food/BP_ItFo_DragonsbreathStew_World.BP_ItFo_DragonsbreathStew_World_C',
    ['itfo_grilledscavenger']='/Game/Items/Food/BP_ItFo_Grilledscavenger_World.BP_ItFo_Grilledscavenger_World_C',
    ['itfo_lemon']='/Game/Items/Food/BP_ItFo_Lemon_World.BP_ItFo_Lemon_World_C',
    ['itfo_loaf']='/Game/Items/Food/BP_ItFo_Loaf_World.BP_ItFo_Loaf_World_C',
    ['itfo_meatbugragout']='/Game/Items/Food/BP_ItFo_Meatbugragout_World.BP_ItFo_Meatbugragout_World_C',
    ['itfo_meatbugsauteed']='/Game/Items/Food/BP_ItFo_Meatbugsauteed_World.BP_ItFo_Meatbugsauteed_World_C',
    ['itfo_mushroomstew']='/Game/Items/Food/BP_ItFo_MushroomStew_World.BP_ItFo_MushroomStew_World_C',
    ['itfo_mutton_01']='/Game/Items/Food/BP_ItFo_Mutton_01_World.BP_ItFo_Mutton_01_World_C',
    ['itfo_mutton_02']='/Game/Items/Food/BP_ItFo_Mutton_02_World.BP_ItFo_Mutton_02_World_C',
    ['itfo_muttonraw']='/Game/Items/Food/BP_ItFo_Muttonraw_World.BP_ItFo_Muttonraw_World_C',
    ['itfo_onion']='/Game/Items/Food/BP_ItFo_Onion_World.BP_ItFo_Onion_World_C',
    ['itfo_ottostew']='/Game/Items/Food/BP_ItFo_Ottostew_World.BP_ItFo_Ottostew_World_C',
    ['itfo_pear']='/Game/Items/Food/BP_ItFo_Pear_World.BP_ItFo_Pear_World_C',
    ['itfo_plants_berrys_01']='/Game/Items/Herb/BP_ItFo_Plants_Berrys_01_World.BP_ItFo_Plants_Berrys_01_World_C',
    ['itfo_plants_bloodwood_01']='/Game/Items/Herb/BP_ItFo_Plants_Bloodwood_01_World.BP_ItFo_Plants_Bloodwood_01_World_C',
    ['itfo_plants_coral']='/Game/Items/Herb/BP_ItFo_Plants_Coral_World.BP_ItFo_Plants_Coral_World_C',
    ['itfo_plants_darkshade']='/Game/Items/Herb/BP_ItFo_Plants_Darkshade_World.BP_ItFo_Plants_Darkshade_World_C',
    ['itfo_plants_dewleaf']='/Game/Items/Herb/BP_ItFo_Plants_Dewleaf_World.BP_ItFo_Plants_Dewleaf_World_C',
    ['itfo_plants_duskbell']='/Game/Items/Herb/BP_ItFo_Plants_Duskbell_World.BP_ItFo_Plants_Duskbell_World_C',
    ['itfo_plants_flameberry_01']='/Game/Items/Herb/BP_ItFo_Plants_Flameberry_01_World.BP_ItFo_Plants_Flameberry_01_World_C',
    ['itfo_plants_herb_01']='/Game/Items/Herb/BP_ItFo_Plants_Herb_01_World.BP_ItFo_Plants_Herb_01_World_C',
    ['itfo_plants_herb_02']='/Game/Items/Herb/BP_ItFo_Plants_Herb_02_World.BP_ItFo_Plants_Herb_02_World_C',
    ['itfo_plants_herb_03']='/Game/Items/Herb/BP_ItFo_Plants_Herb_03_World.BP_ItFo_Plants_Herb_03_World_C',
    ['itfo_plants_lobelia']='/Game/Items/Herb/BP_ItFo_Plants_Lobelia_World.BP_ItFo_Plants_Lobelia_World_C',
    ['itfo_plants_mistcap']='/Game/Items/Herb/BP_ItFo_Plants_Mistcap_World.BP_ItFo_Plants_Mistcap_World_C',
    ['itfo_plants_mountainmoss_01']='/Game/Items/Herb/BP_ItFo_Plants_Mountainmoss_01_World.BP_ItFo_Plants_Mountainmoss_01_World_C',
    ['itfo_plants_mountainmoss_02']='/Game/Items/Herb/BP_ItFo_Plants_Mountainmoss_02_World.BP_ItFo_Plants_Mountainmoss_02_World_C',
    ['itfo_plants_mushroom_01']='/Game/Items/Herb/BP_ItFo_Plants_Mushroom_01_World.BP_ItFo_Plants_Mushroom_01_World_C',
    ['itfo_plants_mushroom_02']='/Game/Items/Herb/BP_ItFo_Plants_Mushroom_02_World.BP_ItFo_Plants_Mushroom_02_World_C',
    ['itfo_plants_nightshadow_01']='/Game/Items/Herb/BP_ItFo_Plants_Nightshadow_01_World.BP_ItFo_Plants_Nightshadow_01_World_C',
    ['itfo_plants_nightshadow_02']='/Game/Items/Herb/BP_ItFo_Plants_Nightshadow_02_World.BP_ItFo_Plants_Nightshadow_02_World_C',
    ['itfo_plants_orcherb_01']='/Game/Items/Herb/BP_ItFo_Plants_Orcherb_01_World.BP_ItFo_Plants_Orcherb_01_World_C',
    ['itfo_plants_orcherb_02']='/Game/Items/Herb/BP_ItFo_Plants_Orcherb_02_World.BP_ItFo_Plants_Orcherb_02_World_C',
    ['itfo_plants_orcspore']='/Game/Items/Herb/BP_ItFo_Plants_OrcSpore_World.BP_ItFo_Plants_OrcSpore_World_C',
    ['itfo_plants_ravenherb_01']='/Game/Items/Herb/BP_ItFo_Plants_Ravenherb_01_World.BP_ItFo_Plants_Ravenherb_01_World_C',
    ['itfo_plants_ravenherb_02']='/Game/Items/Herb/BP_ItFo_Plants_Ravenherb_02_World.BP_ItFo_Plants_Ravenherb_02_World_C',
    ['itfo_plants_seraphis_01']='/Game/Items/Herb/BP_ItFo_Plants_Seraphis_01_World.BP_ItFo_Plants_Seraphis_01_World_C',
    ['itfo_plants_siren']='/Game/Items/Herb/BP_ItFo_Plants_Siren_World.BP_ItFo_Plants_Siren_World_C',
    ['itfo_plants_stoneroot_01']='/Game/Items/Herb/BP_ItFo_Plants_Stoneroot_01_World.BP_ItFo_Plants_Stoneroot_01_World_C',
    ['itfo_plants_stoneroot_02']='/Game/Items/Herb/BP_ItFo_Plants_Stoneroot_02_World.BP_ItFo_Plants_Stoneroot_02_World_C',
    ['itfo_plants_trollbane']='/Game/Items/Herb/BP_ItFo_Plants_Trollbane_World.BP_ItFo_Plants_Trollbane_World_C',
    ['itfo_plants_velayis_01']='/Game/Items/Herb/BP_ItFo_Plants_Velayis_01_World.BP_ItFo_Plants_Velayis_01_World_C',
    ['itfo_plants_widow']='/Game/Items/Herb/BP_ItFo_Plants_Widow_World.BP_ItFo_Plants_Widow_World_C',
    ['itfo_potato']='/Game/Items/Food/BP_ItFo_Potato_World.BP_ItFo_Potato_World_C',
    ['itfo_potion_beer']='/Game/Items/Food/BP_ItFo_Potion_Beer_World.BP_ItFo_Potion_Beer_World_C',
    ['itfo_potion_booze']='/Game/Items/Food/BP_ItFo_Potion_Booze_World.BP_ItFo_Potion_Booze_World_C',
    ['itfo_potion_dex_01']='/Game/Items/Potion/BP_ItFo_Potion_Dex_01_World.BP_ItFo_Potion_Dex_01_World_C',
    ['itfo_potion_dex_02']='/Game/Items/Potion/BP_ItFo_Potion_Dex_02_World.BP_ItFo_Potion_Dex_02_World_C',
    ['itfo_potion_dex_03']='/Game/Items/Potion/BP_ItFo_Potion_Dex_03_World.BP_ItFo_Potion_Dex_03_World_C',
    ['itfo_potion_haste_01']='/Game/Items/Potion/BP_ItFo_Potion_Haste_01_World.BP_ItFo_Potion_Haste_01_World_C',
    ['itfo_potion_haste_02']='/Game/Items/Potion/BP_ItFo_Potion_Haste_02_World.BP_ItFo_Potion_Haste_02_World_C',
    ['itfo_potion_haste_03']='/Game/Items/Potion/BP_ItFo_Potion_Haste_03_World.BP_ItFo_Potion_Haste_03_World_C',
    ['itfo_potion_health_01']='/Game/Items/Potion/BP_ItFo_Potion_Health_01_World.BP_ItFo_Potion_Health_01_World_C',
    ['itfo_potion_health_02']='/Game/Items/Potion/BP_ItFo_Potion_Health_02_World.BP_ItFo_Potion_Health_02_World_C',
    ['itfo_potion_health_03']='/Game/Items/Potion/BP_ItFo_Potion_Health_03_World.BP_ItFo_Potion_Health_03_World_C',
    ['itfo_potion_health_perma_01']='/Game/Items/Potion/BP_ItFo_Potion_Health_Perma_01_World.BP_ItFo_Potion_Health_Perma_01_World_C',
    ['itfo_potion_health_perma_02']='/Game/Items/Potion/BP_ItFo_Potion_Health_Perma_02_World.BP_ItFo_Potion_Health_Perma_02_World_C',
    ['itfo_potion_health_perma_03']='/Game/Items/Potion/BP_ItFo_Potion_Health_Perma_03_World.BP_ItFo_Potion_Health_Perma_03_World_C',
    ['itfo_potion_health_quick']='/Game/Items/Potion/BP_ItFo_Potion_Health_Quick_World.BP_ItFo_Potion_Health_Quick_World_C',
    ['itfo_potion_mana_01']='/Game/Items/Potion/BP_ItFo_Potion_Mana_01_World.BP_ItFo_Potion_Mana_01_World_C',
    ['itfo_potion_mana_02']='/Game/Items/Potion/BP_ItFo_Potion_Mana_02_World.BP_ItFo_Potion_Mana_02_World_C',
    ['itfo_potion_mana_03']='/Game/Items/Potion/BP_ItFo_Potion_Mana_03_World.BP_ItFo_Potion_Mana_03_World_C',
    ['itfo_potion_mana_perma_01']='/Game/Items/Potion/BP_ItFo_Potion_Mana_Perma_01_World.BP_ItFo_Potion_Mana_Perma_01_World_C',
    ['itfo_potion_mana_perma_02']='/Game/Items/Potion/BP_ItFo_Potion_Mana_Perma_02_World.BP_ItFo_Potion_Mana_Perma_02_World_C',
    ['itfo_potion_mana_perma_03']='/Game/Items/Potion/BP_ItFo_Potion_Mana_Perma_03_World.BP_ItFo_Potion_Mana_Perma_03_World_C',
    ['itfo_potion_master_01']='/Game/Items/Potion/BP_ItFo_Potion_Master_01_World.BP_ItFo_Potion_Master_01_World_C',
    ['itfo_potion_master_02']='/Game/Items/Potion/BP_ItFo_Potion_Master_02_World.BP_ItFo_Potion_Master_02_World_C',
    ['itfo_potion_orcmedicine']='/Game/Items/Potion/BP_ItFo_Potion_Orcmedicine_World.BP_ItFo_Potion_Orcmedicine_World_C',
    ['itfo_potion_strength_01']='/Game/Items/Potion/BP_ItFo_Potion_Strength_01_World.BP_ItFo_Potion_Strength_01_World_C',
    ['itfo_potion_strength_02']='/Game/Items/Potion/BP_ItFo_Potion_Strength_02_World.BP_ItFo_Potion_Strength_02_World_C',
    ['itfo_potion_strength_03']='/Game/Items/Potion/BP_ItFo_Potion_Strength_03_World.BP_ItFo_Potion_Strength_03_World_C',
    ['itfo_potion_strongbeer']='/Game/Items/Food/BP_ItFo_Potion_Strongbeer_World.BP_ItFo_Potion_Strongbeer_World_C',
    ['itfo_potion_water_01']='/Game/Items/Food/BP_ItFo_Potion_Water_01_World.BP_ItFo_Potion_Water_01_World_C',
    ['itfo_potion_wine']='/Game/Items/Food/BP_ItFo_Potion_Wine_World.BP_ItFo_Potion_Wine_World_C',
    ['itfo_rice']='/Game/Items/Food/BP_ItFo_Rice_World.BP_ItFo_Rice_World_C',
    ['itfo_sausage']='/Game/Items/Food/BP_ItFo_Sausage_World.BP_ItFo_Sausage_World_C',
    ['itfo_seaforestbrew']='/Game/Items/Food/BP_ItFo_SeaforestBrew_World.BP_ItFo_SeaforestBrew_World_C',
    ['itfo_soup']='/Game/Items/Food/BP_ItFo_Soup_World.BP_ItFo_Soup_World_C',
    ['itfo_syrarecipe']='/Game/Items/Food/BP_ItFo_SyraRecipe_World.BP_ItFo_SyraRecipe_World_C',
    ['itfo_whitemeat']='/Game/Items/Food/BP_ItFo_Whitemeat_World.BP_ItFo_Whitemeat_World_C',
    ['itfo_wineberrys_01']='/Game/Items/Food/BP_ItFo_Wineberrys_01_World.BP_ItFo_Wineberrys_01_World_C',
    ['itke_abandonedgallery_01']='/Game/Items/Key/BP_ItKe_AbandonedGallery_01_World.BP_ItKe_AbandonedGallery_01_World_C',
    ['itke_abandonedmine_01']='/Game/Items/Key/BP_ItKe_AbandonedMine_01_World.BP_ItKe_AbandonedMine_01_World_C',
    ['itke_banditcell']='/Game/Items/Key/BP_ItKe_BanditCell_World.BP_ItKe_BanditCell_World_C',
    ['itke_berg_01']='/Game/Items/Key/BP_ItKe_Berg_01_World.BP_ItKe_Berg_01_World_C',
    ['itke_captainship']='/Game/Items/Key/BP_ItKe_CaptainShip_World.BP_ItKe_CaptainShip_World_C',
    ['itke_cavalorn_01']='/Game/Items/Key/BP_ItKe_Cavalorn_01_World.BP_ItKe_Cavalorn_01_World_C',
    ['itke_cellarcages_01']='/Game/Items/Key/BP_ItKe_CellarCages_01_World.BP_ItKe_CellarCages_01_World_C',
    ['itke_dungeonkey']='/Game/Items/Key/BP_ItKe_Dungeonkey_World.BP_ItKe_Dungeonkey_World_C',
    ['itke_firemagesroom']='/Game/Items/Key/BP_ItKe_FireMagesRoom_World.BP_ItKe_FireMagesRoom_World_C',
    ['itke_fiskstorage']='/Game/Items/Key/BP_ItKe_FiskStorage_World.BP_ItKe_FiskStorage_World_C',
    ['itke_focus_04']='/Game/Items/Key/BP_ItKe_Focus_04_World.BP_ItKe_Focus_04_World_C',
    ['itke_focus_05']='/Game/Items/Key/BP_ItKe_Focus_05_World.BP_ItKe_Focus_05_World_C',
    ['itke_freemine']='/Game/Items/Key/BP_ItKe_Freemine_World.BP_ItKe_Freemine_World_C',
    ['itke_gomez_01']='/Game/Items/Key/BP_ItKe_Gomez_01_World.BP_ItKe_Gomez_01_World_C',
    ['itke_gomezcastlemaster']='/Game/Items/Key/BP_ItKe_GomezCastleMaster_World.BP_ItKe_GomezCastleMaster_World_C',
    ['itke_graveyardlever']='/Game/Items/Key/BP_ItKe_GraveyardLever_World.BP_ItKe_GraveyardLever_World_C',
    ['itke_kalom_01']='/Game/Items/Key/BP_ItKe_Kalom_01_World.BP_ItKe_Kalom_01_World_C',
    ['itke_leedoor']='/Game/Items/Key/BP_ItKe_LeeDoor_World.BP_ItKe_LeeDoor_World_C',
    ['itke_lockpick']='/Game/Items/Misc/BP_ItKe_Lockpick_World.BP_ItKe_Lockpick_World_C',
    ['itke_lootcage_01']='/Game/Items/Key/BP_ItKe_LootCage_01_World.BP_ItKe_LootCage_01_World_C',
    ['itke_merchantcellardoor']='/Game/Items/Key/BP_ItKe_MerchantCellarDoor_World.BP_ItKe_MerchantCellarDoor_World_C',
    ['itke_om_02']='/Game/Items/Key/BP_ItKe_Om_02_World.BP_ItKe_Om_02_World_C',
    ['itke_om_03']='/Game/Items/Key/BP_ItKe_Om_03_World.BP_ItKe_Om_03_World_C',
    ['itke_orcgraveyard']='/Game/Items/Key/BP_ItKe_OrcGraveyard_World.BP_ItKe_OrcGraveyard_World_C',
    ['itke_orcgraveyardpiece_01']='/Game/Items/Key/BP_ItKe_OrcGraveyardPiece_01_World.BP_ItKe_OrcGraveyardPiece_01_World_C',
    ['itke_orcgraveyardpiece_02']='/Game/Items/Key/BP_ItKe_OrcGraveyardPiece_02_World.BP_ItKe_OrcGraveyardPiece_02_World_C',
    ['itke_quentin_01']='/Game/Items/Key/BP_ItKe_Quentin_01_World.BP_ItKe_Quentin_01_World_C',
    ['itke_raventower']='/Game/Items/Key/BP_ItKe_RavenTower_World.BP_ItKe_RavenTower_World_C',
    ['itke_ricelord_01']='/Game/Items/Key/BP_ItKe_Ricelord_01_World.BP_ItKe_Ricelord_01_World_C',
    ['itke_smith_01']='/Game/Items/Key/BP_ItKe_Smith_01_World.BP_ItKe_Smith_01_World_C',
    ['itke_storage_01']='/Game/Items/Key/BP_ItKe_Storage_01_World.BP_ItKe_Storage_01_World_C',
    ['itke_sunkentower']='/Game/Items/Key/BP_ItKe_Sunkentower_World.BP_ItKe_Sunkentower_World_C',
    ['itke_taverndoor']='/Game/Items/Key/BP_ItKe_TavernDoor_World.BP_ItKe_TavernDoor_World_C',
    ['itke_tower_01']='/Game/Items/Key/BP_ItKe_Tower_01_World.BP_ItKe_Tower_01_World_C',
    ['itls_torchburned']='/Game/Items/Misc/BP_ItLs_Torchburned_World.BP_ItLs_Torchburned_World_C',
    ['itmi_alchemy_alcohol_01']='/Game/Items/Material/BP_ItMi_Alchemy_Alcohol_01_World.BP_ItMi_Alchemy_Alcohol_01_World_C',
    ['itmi_alchemy_flask']='/Game/Items/Material/BP_ItMi_Alchemy_Flask_World.BP_ItMi_Alchemy_Flask_World_C',
    ['itmi_alchemy_ink']='/Game/Items/Misc/BP_ItMi_Alchemy_Ink_World.BP_ItMi_Alchemy_Ink_World_C',
    ['itmi_alchemy_moleratlubric_01']='/Game/Items/Misc/BP_ItMi_Alchemy_Moleratlubric_01_World.BP_ItMi_Alchemy_Moleratlubric_01_World_C',
    ['itmi_alchemy_quicksilver_01']='/Game/Items/Material/BP_ItMi_Alchemy_Quicksilver_01_World.BP_ItMi_Alchemy_Quicksilver_01_World_C',
    ['itmi_alchemy_salt_01']='/Game/Items/Material/BP_ItMi_Alchemy_Salt_01_World.BP_ItMi_Alchemy_Salt_01_World_C',
    ['itmi_alchemy_sulphur_01']='/Game/Items/Material/BP_ItMi_Alchemy_Sulphur_01_World.BP_ItMi_Alchemy_Sulphur_01_World_C',
    ['itmi_alchemy_syranoil_01']='/Game/Items/Misc/BP_ItMi_Alchemy_Syranoil_01_World.BP_ItMi_Alchemy_Syranoil_01_World_C',
    ['itmi_candle_01']='/Game/Items/Misc/BP_ItMi_Candle_01_World.BP_ItMi_Candle_01_World_C',
    ['itmi_coop']='/Game/Items/Misc/BP_ItMi_Coop_World.BP_ItMi_Coop_World_C',
    ['itmi_hammer']='/Game/Items/Misc/BP_ItMi_Hammer_World.BP_ItMi_Hammer_World_C',
    ['itmi_inscription_parchment']='/Game/Items/Material/BP_ItMi_Inscription_Parchment_World.BP_ItMi_Inscription_Parchment_World_C',
    ['itmi_joint_01']='/Game/Items/Herb/BP_ItMi_Joint_01_World.BP_ItMi_Joint_01_World_C',
    ['itmi_joint_02']='/Game/Items/Herb/BP_ItMi_Joint_02_World.BP_ItMi_Joint_02_World_C',
    ['itmi_joint_03']='/Game/Items/Herb/BP_ItMi_Joint_03_World.BP_ItMi_Joint_03_World_C',
    ['itmi_judgehat']='/Game/Items/Misc/BP_ItMi_JudgeHat_World.BP_ItMi_JudgeHat_World_C',
    ['itmi_lute']='/Game/Items/Misc/BP_ItMi_Lute_World.BP_ItMi_Lute_World_C',
    ['itmi_oldcoin_01']='/Game/Items/Misc/BP_ItMi_Oldcoin_01_World.BP_ItMi_Oldcoin_01_World_C',
    ['itmi_orenugget']='/Game/Items/Material/BP_ItMi_Orenugget_World.BP_ItMi_Orenugget_World_C',
    ['itmi_plants_swampherb_01']='/Game/Items/Herb/BP_ItMi_Plants_Swampherb_01_World.BP_ItMi_Plants_Swampherb_01_World_C',
    ['itmi_smith_gold']='/Game/Items/Material/BP_ItMi_Smith_Gold_World.BP_ItMi_Smith_Gold_World_C',
    ['itmi_smith_iron']='/Game/Items/Material/BP_ItMi_Smith_Iron_World.BP_ItMi_Smith_Iron_World_C',
    ['itmi_smith_ironwood']='/Game/Items/Material/BP_ItMi_Smith_Ironwood_World.BP_ItMi_Smith_Ironwood_World_C',
    ['itmi_smith_leatherstraps']='/Game/Items/Material/BP_ItMi_Smith_Leatherstraps_World.BP_ItMi_Smith_Leatherstraps_World_C',
    ['itmi_smith_oak']='/Game/Items/Material/BP_ItMi_Smith_Oak_World.BP_ItMi_Smith_Oak_World_C',
    ['itmi_smith_obsidian']='/Game/Items/Material/BP_ItMi_Smith_Obsidian_World.BP_ItMi_Smith_Obsidian_World_C',
    ['itmi_smith_petrifiedwood']='/Game/Items/Material/BP_ItMi_Smith_Petrifiedwood_World.BP_ItMi_Smith_Petrifiedwood_World_C',
    ['itmi_smith_ruby']='/Game/Items/Material/BP_ItMi_Smith_Ruby_World.BP_ItMi_Smith_Ruby_World_C',
    ['itmi_smith_steel']='/Game/Items/Material/BP_ItMi_Smith_Steel_World.BP_ItMi_Smith_Steel_World_C',
    ['itmi_smith_swordblade']='/Game/Items/Material/BP_ItMi_Smith_Swordblade_World.BP_ItMi_Smith_Swordblade_World_C',
    ['itmi_smith_swordbladehot']='/Game/Items/Material/BP_ItMi_Smith_Swordbladehot_World.BP_ItMi_Smith_Swordbladehot_World_C',
    ['itmi_smith_swordrawhot']='/Game/Items/Material/BP_ItMi_Smith_Swordrawhot_World.BP_ItMi_Smith_Swordrawhot_World_C',
    ['itmi_smith_willow']='/Game/Items/Material/BP_ItMi_Smith_Willow_World.BP_ItMi_Smith_Willow_World_C',
    ['itmi_specialjoint']='/Game/Items/Misc/BP_ItMi_Specialjoint_World.BP_ItMi_Specialjoint_World_C',
    ['itmi_stomper']='/Game/Items/Misc/BP_ItMi_Stomper_World.BP_ItMi_Stomper_World_C',
    ['itmi_stuff_alarmhorn']='/Game/Items/Misc/BP_ItMi_Stuff_Alarmhorn_World.BP_ItMi_Stuff_Alarmhorn_World_C',
    ['itmi_stuff_amphore_01']='/Game/Items/Misc/BP_ItMi_Stuff_Amphore_01_World.BP_ItMi_Stuff_Amphore_01_World_C',
    ['itmi_stuff_barbknife_01']='/Game/Items/Misc/BP_ItMi_Stuff_Barbknife_01_World.BP_ItMi_Stuff_Barbknife_01_World_C',
    ['itmi_stuff_brush']='/Game/Items/Misc/BP_ItMi_Stuff_Brush_World.BP_ItMi_Stuff_Brush_World_C',
    ['itmi_stuff_candlestick_01']='/Game/Items/Misc/BP_ItMi_Stuff_Candlestick_01_World.BP_ItMi_Stuff_Candlestick_01_World_C',
    ['itmi_stuff_cup_01']='/Game/Items/Misc/BP_ItMi_Stuff_Cup_01_World.BP_ItMi_Stuff_Cup_01_World_C',
    ['itmi_stuff_cup_02']='/Game/Items/Misc/BP_ItMi_Stuff_Cup_02_World.BP_ItMi_Stuff_Cup_02_World_C',
    ['itmi_stuff_gearwheel_01']='/Game/Items/Misc/BP_ItMi_Stuff_Gearwheel_01_World.BP_ItMi_Stuff_Gearwheel_01_World_C',
    ['itmi_stuff_idologront_01']='/Game/Items/Misc/BP_ItMi_Stuff_Idologront_01_World.BP_ItMi_Stuff_Idologront_01_World_C',
    ['itmi_stuff_idolsleeper_01']='/Game/Items/Misc/BP_ItMi_Stuff_Idolsleeper_01_World.BP_ItMi_Stuff_Idolsleeper_01_World_C',
    ['itmi_stuff_mug_01']='/Game/Items/Misc/BP_ItMi_Stuff_Mug_01_World.BP_ItMi_Stuff_Mug_01_World_C',
    ['itmi_stuff_pan_01']='/Game/Items/Misc/BP_ItMi_Stuff_Pan_01_World.BP_ItMi_Stuff_Pan_01_World_C',
    ['itmi_stuff_pipe_01']='/Game/Items/Misc/BP_ItMi_Stuff_Pipe_01_World.BP_ItMi_Stuff_Pipe_01_World_C',
    ['itmi_stuff_plate_01']='/Game/Items/Misc/BP_ItMi_Stuff_Plate_01_World.BP_ItMi_Stuff_Plate_01_World_C',
    ['itmi_stuff_silverware_01']='/Game/Items/Misc/BP_ItMi_Stuff_Silverware_01_World.BP_ItMi_Stuff_Silverware_01_World_C',
    ['itmi_urizielgem_01']='/Game/Items/Misc/BP_ItMi_UrizielGem_01_World.BP_ItMi_UrizielGem_01_World_C',
    ['itmi_urizielgem_02']='/Game/Items/Misc/BP_ItMi_UrizielGem_02_World.BP_ItMi_UrizielGem_02_World_C',
    ['itmi_urizielgem_03']='/Game/Items/Misc/BP_ItMi_UrizielGem_03_World.BP_ItMi_UrizielGem_03_World_C',
    ['itmi_urizielgem_04']='/Game/Items/Misc/BP_ItMi_UrizielGem_04_World.BP_ItMi_UrizielGem_04_World_C',
    ['itmi_urizielgem_05']='/Game/Items/Misc/BP_ItMi_UrizielGem_05_World.BP_ItMi_UrizielGem_05_World_C',
    ['itmi_wedel']='/Game/Items/Misc/BP_ItMi_Wedel_World.BP_ItMi_Wedel_World_C',
    ['itms_ashes']='/Game/Items/Misc/BP_ItMs_Ashes_World.BP_ItMs_Ashes_World_C',
    ['itms_axe_bran']='/Game/Items/Misc/BP_ItMs_Axe_Bran_World.BP_ItMs_Axe_Bran_World_C',
    ['itms_book_innos']='/Game/Items/Writing/BP_ItMs_Book_Innos_World.BP_ItMs_Book_Innos_World_C',
    ['itms_book_watermages']='/Game/Items/Writing/BP_ItMs_Book_WaterMages_World.BP_ItMs_Book_WaterMages_World_C',
    ['itms_demonprank']='/Game/Items/Misc/BP_ItMs_Demonprank_World.BP_ItMs_Demonprank_World_C',
    ['itms_draxhunterknife']='/Game/Items/Misc/BP_ItMs_DraxHunterKnife_World.BP_ItMs_DraxHunterKnife_World_C',
    ['itms_explosionbarrel']='/Game/Items/Misc/BP_ItMs_ExplosionBarrel_World.BP_ItMs_ExplosionBarrel_World_C',
    ['itms_explosionscroll']='/Game/Items/Misc/BP_ItMs_ExplosionScroll_World.BP_ItMs_ExplosionScroll_World_C',
    ['itms_fakediggerclothes']='/Game/Items/Misc/BP_ItMs_FakeDiggerClothes_World.BP_ItMs_FakeDiggerClothes_World_C',
    ['itms_focus_01']='/Game/Items/Misc/BP_ItMs_Focus_01_World.BP_ItMs_Focus_01_World_C',
    ['itms_focus_02']='/Game/Items/Misc/BP_ItMs_Focus_02_World.BP_ItMs_Focus_02_World_C',
    ['itms_focus_03']='/Game/Items/Misc/BP_ItMs_Focus_03_World.BP_ItMs_Focus_03_World_C',
    ['itms_focus_04']='/Game/Items/Misc/BP_ItMs_Focus_04_World.BP_ItMs_Focus_04_World_C',
    ['itms_focus_05']='/Game/Items/Misc/BP_ItMs_Focus_05_World.BP_ItMs_Focus_05_World_C',
    ['itms_glossary']='/Game/Items/Misc/BP_ItMs_Glossary_World.BP_ItMs_Glossary_World_C',
    ['itms_lightbringer']='/Game/Items/Misc/BP_ItMs_Lightbringer_World.BP_ItMs_Lightbringer_World_C',
    ['itms_remedy']='/Game/Items/Misc/BP_ItMs_Remedy_World.BP_ItMs_Remedy_World_C',
    ['itms_scavengerwhistle']='/Game/Items/Misc/BP_ItMs_ScavengerWhistle_World.BP_ItMs_ScavengerWhistle_World_C',
    ['itms_scroll_abandonedguy']='/Game/Items/Writing/BP_ItMs_Scroll_AbandonedGuy_World.BP_ItMs_Scroll_AbandonedGuy_World_C',
    ['itms_scroll_inextremo']='/Game/Items/Writing/BP_ItMs_Scroll_InExtremo_World.BP_ItMs_Scroll_InExtremo_World_C',
    ['itms_scroll_loveinterest']='/Game/Items/Writing/BP_ItMs_Scroll_LoveInterest_World.BP_ItMs_Scroll_LoveInterest_World_C',
    ['itms_scroll_loveinterest_2']='/Game/Items/Writing/BP_ItMs_Scroll_LoveInterest_2_World.BP_ItMs_Scroll_LoveInterest_2_World_C',
    ['itms_scroll_lovestoryfogtower']='/Game/Items/Writing/BP_ItMs_Scroll_LoveStoryFogTower_World.BP_ItMs_Scroll_LoveStoryFogTower_World_C',
    ['itms_scroll_lovestorywomen']='/Game/Items/Writing/BP_ItMs_Scroll_LoveStoryWomen_World.BP_ItMs_Scroll_LoveStoryWomen_World_C',
    ['itms_scroll_oldrecipe']='/Game/Items/Writing/BP_ItMs_Scroll_OldRecipe_World.BP_ItMs_Scroll_OldRecipe_World_C',
    ['itms_scroll_painterscave']='/Game/Items/Writing/BP_ItMs_Scroll_PaintersCave_World.BP_ItMs_Scroll_PaintersCave_World_C',
    ['itms_scroll_serialkiller']='/Game/Items/Writing/BP_ItMs_Scroll_SerialKiller_World.BP_ItMs_Scroll_SerialKiller_World_C',
    ['itms_scroll_syrarecipe']='/Game/Items/Writing/BP_ItMs_Scroll_SyraRecipe_World.BP_ItMs_Scroll_SyraRecipe_World_C',
    ['itms_scroll_toymaker']='/Game/Items/Writing/BP_ItMs_Scroll_ToyMaker_World.BP_ItMs_Scroll_ToyMaker_World_C',
    ['itms_scroll_weapondesign']='/Game/Items/Writing/BP_ItMs_Scroll_WeaponDesign_World.BP_ItMs_Scroll_WeaponDesign_World_C',
    ['itms_scroll_womensrevenge']='/Game/Items/Writing/BP_ItMs_Scroll_WomensRevenge_World.BP_ItMs_Scroll_WomensRevenge_World_C',
    ['itms_spellblade']='/Game/Items/Misc/BP_ItMs_Spellblade_World.BP_ItMs_Spellblade_World_C',
    ['itms_stonesketch']='/Game/Items/Writing/BP_ItMs_StoneSketch_World.BP_ItMs_StoneSketch_World_C',
    ['itms_sunkentowerstone_01']='/Game/Items/Misc/BP_ItMS_SunkenTowerStone_01_World.BP_ItMS_SunkenTowerStone_01_World_C',
    ['itms_sunkentowerstone_02']='/Game/Items/Misc/BP_ItMS_SunkenTowerStone_02_World.BP_ItMS_SunkenTowerStone_02_World_C',
    ['itms_timeblade']='/Game/Items/Misc/BP_ItMs_Timeblade_World.BP_ItMs_Timeblade_World_C',
    ['itms_toymaker_000']='/Game/Items/Misc/BP_ItMs_ToyMaker_000_World.BP_ItMs_ToyMaker_000_World_C',
    ['itms_toymaker_001']='/Game/Items/Misc/BP_ItMs_ToyMaker_001_World.BP_ItMs_ToyMaker_001_World_C',
    ['itms_toymaker_005']='/Game/Items/Misc/BP_ItMs_ToyMaker_005_World.BP_ItMs_ToyMaker_005_World_C',
    ['itms_toymaker_007']='/Game/Items/Misc/BP_ItMs_ToyMaker_007_World.BP_ItMs_ToyMaker_007_World_C',
    ['itms_toymaker_009']='/Game/Items/Misc/BP_ItMs_ToyMaker_009_World.BP_ItMs_ToyMaker_009_World_C',
    ['itms_toymaker_013']='/Game/Items/Misc/BP_ItMs_ToyMaker_013_World.BP_ItMs_ToyMaker_013_World_C',
    ['itms_uriziel']='/Game/Items/Misc/BP_ItMs_Uriziel_World.BP_ItMs_Uriziel_World_C',
    ['itms_winch']='/Game/Items/Misc/BP_ItMs_Winch_World.BP_ItMs_Winch_World_C',
    ['itms_worldsplitter']='/Game/Items/Misc/BP_ItMs_Worldsplitter_World.BP_ItMs_Worldsplitter_World_C',
    ['itmw_1h_axe_01']='/Game/Items/Weapon/1Handed/BP_ItMw_1H_Axe_01_World.BP_ItMw_1H_Axe_01_World_C',
    ['itmw_1h_axe_02']='/Game/Items/Weapon/1Handed/BP_ItMw_1H_Axe_02_World.BP_ItMw_1H_Axe_02_World_C',
    ['itmw_1h_axe_03']='/Game/Items/Weapon/1Handed/BP_ItMw_1H_Axe_03_World.BP_ItMw_1H_Axe_03_World_C',
    ['itmw_1h_axe_bran']='/Game/Items/Weapon/1Handed/BP_ItMw_1H_Axe_Bran_World.BP_ItMw_1H_Axe_Bran_World_C',
    ['itmw_1h_axe_cord']='/Game/Items/Weapon/1Handed/BP_ItMw_1H_Axe_Cord_World.BP_ItMw_1H_Axe_Cord_World_C',
    ['itmw_1h_axe_hatchet_01']='/Game/Items/Weapon/1Handed/BP_ItMw_1H_Axe_Hatchet_01_World.BP_ItMw_1H_Axe_Hatchet_01_World_C',
    ['itmw_1h_axe_lares']='/Game/Items/Weapon/1Handed/BP_ItMw_1H_Axe_Lares_World.BP_ItMw_1H_Axe_Lares_World_C',
    ['itmw_1h_axe_old_01']='/Game/Items/Weapon/1Handed/BP_ItMw_1H_Axe_Old_01_World.BP_ItMw_1H_Axe_Old_01_World_C',
    ['itmw_1h_axe_sickle_01']='/Game/Items/Weapon/1Handed/BP_ItMw_1H_Axe_Sickle_01_World.BP_ItMw_1H_Axe_Sickle_01_World_C',
    ['itmw_1h_axe_silas']='/Game/Items/Weapon/1Handed/BP_ItMw_1H_Axe_Silas_World.BP_ItMw_1H_Axe_Silas_World_C',
    ['itmw_1h_mace_01']='/Game/Items/Weapon/1Handed/BP_ItMw_1H_Mace_01_World.BP_ItMw_1H_Mace_01_World_C',
    ['itmw_1h_mace_02']='/Game/Items/Weapon/1Handed/BP_ItMw_1H_Mace_02_World.BP_ItMw_1H_Mace_02_World_C',
    ['itmw_1h_mace_03']='/Game/Items/Weapon/1Handed/BP_ItMw_1H_Mace_03_World.BP_ItMw_1H_Mace_03_World_C',
    ['itmw_1h_mace_04']='/Game/Items/Weapon/1Handed/BP_ItMw_1H_Mace_04_World.BP_ItMw_1H_Mace_04_World_C',
    ['itmw_1h_mace_club_01']='/Game/Items/Weapon/1Handed/BP_ItMw_1H_Mace_Club_01_World.BP_ItMw_1H_Mace_Club_01_World_C',
    ['itmw_1h_mace_fortuno']='/Game/Items/Weapon/1Handed/BP_ItMw_1H_Mace_Fortuno_World.BP_ItMw_1H_Mace_Fortuno_World_C',
    ['itmw_1h_mace_lester']='/Game/Items/Weapon/1Handed/BP_ItMw_1H_Mace_Lester_World.BP_ItMw_1H_Mace_Lester_World_C',
    ['itmw_1h_mace_light_01']='/Game/Items/Weapon/1Handed/BP_ItMw_1H_Mace_Light_01_World.BP_ItMw_1H_Mace_Light_01_World_C',
    ['itmw_1h_mace_nailmace_01']='/Game/Items/Weapon/1Handed/BP_ItMw_1H_Mace_Nailmace_01_World.BP_ItMw_1H_Mace_Nailmace_01_World_C',
    ['itmw_1h_mace_namib']='/Game/Items/Weapon/1Handed/BP_ItMw_1H_Mace_Namib_World.BP_ItMw_1H_Mace_Namib_World_C',
    ['itmw_1h_mace_orun']='/Game/Items/Weapon/1Handed/BP_ItMw_1H_Mace_Orun_World.BP_ItMw_1H_Mace_Orun_World_C',
    ['itmw_1h_mace_poker_01']='/Game/Items/Weapon/1Handed/BP_ItMw_1H_Mace_Poker_01_World.BP_ItMw_1H_Mace_Poker_01_World_C',
    ['itmw_1h_mace_sledgehammer_01']='/Game/Items/Weapon/1Handed/BP_ItMw_1H_Mace_Sledgehammer_01_World.BP_ItMw_1H_Mace_Sledgehammer_01_World_C',
    ['itmw_1h_mace_war_01']='/Game/Items/Weapon/1Handed/BP_ItMw_1H_Mace_War_01_World.BP_ItMw_1H_Mace_War_01_World_C',
    ['itmw_1h_mace_war_02']='/Game/Items/Weapon/1Handed/BP_ItMw_1H_Mace_War_02_World.BP_ItMw_1H_Mace_War_02_World_C',
    ['itmw_1h_mace_war_03']='/Game/Items/Weapon/1Handed/BP_ItMw_1H_Mace_War_03_World.BP_ItMw_1H_Mace_War_03_World_C',
    ['itmw_1h_mace_warhammer_01']='/Game/Items/Weapon/1Handed/BP_ItMw_1H_Mace_Warhammer_01_World.BP_ItMw_1H_Mace_Warhammer_01_World_C',
    ['itmw_1h_mace_warhammer_02']='/Game/Items/Weapon/1Handed/BP_ItMw_1H_Mace_Warhammer_02_World.BP_ItMw_1H_Mace_Warhammer_02_World_C',
    ['itmw_1h_mace_warhammer_03']='/Game/Items/Weapon/1Handed/BP_ItMw_1H_Mace_Warhammer_03_World.BP_ItMw_1H_Mace_Warhammer_03_World_C',
    ['itmw_1h_sword_01']='/Game/Items/Weapon/1Handed/BP_ItMw_1H_Sword_01_World.BP_ItMw_1H_Sword_01_World_C',
    ['itmw_1h_sword_02']='/Game/Items/Weapon/1Handed/BP_ItMw_1H_Sword_02_World.BP_ItMw_1H_Sword_02_World_C',
    ['itmw_1h_sword_03']='/Game/Items/Weapon/1Handed/BP_ItMw_1H_Sword_03_World.BP_ItMw_1H_Sword_03_World_C',
    ['itmw_1h_sword_04']='/Game/Items/Weapon/1Handed/BP_ItMw_1H_Sword_04_World.BP_ItMw_1H_Sword_04_World_C',
    ['itmw_1h_sword_05']='/Game/Items/Weapon/1Handed/BP_ItMw_1H_Sword_05_World.BP_ItMw_1H_Sword_05_World_C',
    ['itmw_1h_sword_arto']='/Game/Items/Weapon/1Handed/BP_ItMw_1H_Sword_Arto_World.BP_ItMw_1H_Sword_Arto_World_C',
    ['itmw_1h_sword_bastard_01']='/Game/Items/Weapon/1Handed/BP_ItMw_1H_Sword_Bastard_01_World.BP_ItMw_1H_Sword_Bastard_01_World_C',
    ['itmw_1h_sword_bastard_02']='/Game/Items/Weapon/1Handed/BP_ItMw_1H_Sword_Bastard_02_World.BP_ItMw_1H_Sword_Bastard_02_World_C',
    ['itmw_1h_sword_bastard_03']='/Game/Items/Weapon/1Handed/BP_ItMw_1H_Sword_Bastard_03_World.BP_ItMw_1H_Sword_Bastard_03_World_C',
    ['itmw_1h_sword_bastard_04']='/Game/Items/Weapon/1Handed/BP_ItMw_1H_Sword_Bastard_04_World.BP_ItMw_1H_Sword_Bastard_04_World_C',
    ['itmw_1h_sword_broad_01']='/Game/Items/Weapon/1Handed/BP_ItMw_1H_Sword_Broad_01_World.BP_ItMw_1H_Sword_Broad_01_World_C',
    ['itmw_1h_sword_broad_02']='/Game/Items/Weapon/1Handed/BP_ItMw_1H_Sword_Broad_02_World.BP_ItMw_1H_Sword_Broad_02_World_C',
    ['itmw_1h_sword_broad_03']='/Game/Items/Weapon/1Handed/BP_ItMw_1H_Sword_Broad_03_World.BP_ItMw_1H_Sword_Broad_03_World_C',
    ['itmw_1h_sword_broad_04']='/Game/Items/Weapon/1Handed/BP_ItMw_1H_Sword_Broad_04_World.BP_ItMw_1H_Sword_Broad_04_World_C',
    ['itmw_1h_sword_kalom']='/Game/Items/Weapon/1Handed/BP_ItMw_1H_Sword_Kalom_World.BP_ItMw_1H_Sword_Kalom_World_C',
    ['itmw_1h_sword_lightguard_01']='/Game/Items/Weapon/1Handed/BP_ItMw_1H_Sword_Lightguard_01_World.BP_ItMw_1H_Sword_Lightguard_01_World_C',
    ['itmw_1h_sword_long_01']='/Game/Items/Weapon/1Handed/BP_ItMw_1H_Sword_Long_01_World.BP_ItMw_1H_Sword_Long_01_World_C',
    ['itmw_1h_sword_long_02']='/Game/Items/Weapon/1Handed/BP_ItMw_1H_Sword_Long_02_World.BP_ItMw_1H_Sword_Long_02_World_C',
    ['itmw_1h_sword_long_03']='/Game/Items/Weapon/1Handed/BP_ItMw_1H_Sword_Long_03_World.BP_ItMw_1H_Sword_Long_03_World_C',
    ['itmw_1h_sword_long_04']='/Game/Items/Weapon/1Handed/BP_ItMw_1H_Sword_Long_04_World.BP_ItMw_1H_Sword_Long_04_World_C',
    ['itmw_1h_sword_long_05']='/Game/Items/Weapon/1Handed/BP_ItMw_1H_Sword_Long_05_World.BP_ItMw_1H_Sword_Long_05_World_C',
    ['itmw_1h_sword_old_01']='/Game/Items/Weapon/1Handed/BP_ItMw_1H_Sword_Old_01_World.BP_ItMw_1H_Sword_Old_01_World_C',
    ['itmw_1h_sword_old_02']='/Game/Items/Weapon/1Handed/BP_ItMw_1H_Sword_Old_02_World.BP_ItMw_1H_Sword_Old_02_World_C',
    ['itmw_1h_sword_paw']='/Game/Items/Weapon/1Handed/BP_ItMw_1H_Sword_Paw_World.BP_ItMw_1H_Sword_Paw_World_C',
    ['itmw_1h_sword_raven']='/Game/Items/Weapon/1Handed/BP_ItMw_1H_Sword_Raven_World.BP_ItMw_1H_Sword_Raven_World_C',
    ['itmw_1h_sword_scar']='/Game/Items/Weapon/1Handed/BP_ItMw_1H_Sword_Scar_World.BP_ItMw_1H_Sword_Scar_World_C',
    ['itmw_1h_sword_scythe_01']='/Game/Items/Weapon/1Handed/BP_ItMw_1H_Sword_Scythe_01_World.BP_ItMw_1H_Sword_Scythe_01_World_C',
    ['itmw_1h_sword_short_01']='/Game/Items/Weapon/1Handed/BP_ItMw_1H_Sword_Short_01_World.BP_ItMw_1H_Sword_Short_01_World_C',
    ['itmw_1h_sword_short_02']='/Game/Items/Weapon/1Handed/BP_ItMw_1H_Sword_Short_02_World.BP_ItMw_1H_Sword_Short_02_World_C',
    ['itmw_1h_sword_short_03']='/Game/Items/Weapon/1Handed/BP_ItMw_1H_Sword_Short_03_World.BP_ItMw_1H_Sword_Short_03_World_C',
    ['itmw_1h_sword_short_04']='/Game/Items/Weapon/1Handed/BP_ItMw_1H_Sword_Short_04_World.BP_ItMw_1H_Sword_Short_04_World_C',
    ['itmw_1h_sword_short_05']='/Game/Items/Weapon/1Handed/BP_ItMw_1H_Sword_Short_05_World.BP_ItMw_1H_Sword_Short_05_World_C',
    ['itmw_1h_sword_whistler']='/Game/Items/Weapon/1Handed/BP_ItMw_1H_Sword_Whistler_World.BP_ItMw_1H_Sword_Whistler_World_C',
    ['itmw_1h_torch']='/Game/Items/Weapon/1Handed/BP_ItMw_1H_Torch_World.BP_ItMw_1H_Torch_World_C',
    ['itmw_2h_axe_gorn']='/Game/Items/Weapon/2Handed/BP_ItMw_2H_Axe_Gorn_World.BP_ItMw_2H_Axe_Gorn_World_C',
    ['itmw_2h_axe_heavy_01']='/Game/Items/Weapon/2Handed/BP_ItMw_2H_Axe_Heavy_01_World.BP_ItMw_2H_Axe_Heavy_01_World_C',
    ['itmw_2h_axe_heavy_02']='/Game/Items/Weapon/2Handed/BP_ItMw_2H_Axe_Heavy_02_World.BP_ItMw_2H_Axe_Heavy_02_World_C',
    ['itmw_2h_axe_heavy_03']='/Game/Items/Weapon/2Handed/BP_ItMw_2H_Axe_Heavy_03_World.BP_ItMw_2H_Axe_Heavy_03_World_C',
    ['itmw_2h_axe_heavy_04']='/Game/Items/Weapon/2Handed/BP_ItMw_2H_Axe_Heavy_04_World.BP_ItMw_2H_Axe_Heavy_04_World_C',
    ['itmw_2h_axe_lee']='/Game/Items/Weapon/2Handed/BP_ItMw_2H_Axe_Lee_World.BP_ItMw_2H_Axe_Lee_World_C',
    ['itmw_2h_axe_light_01']='/Game/Items/Weapon/2Handed/BP_ItMw_2H_Axe_Light_01_World.BP_ItMw_2H_Axe_Light_01_World_C',
    ['itmw_2h_axe_light_02']='/Game/Items/Weapon/2Handed/BP_ItMw_2H_Axe_Light_02_World.BP_ItMw_2H_Axe_Light_02_World_C',
    ['itmw_2h_axe_light_03']='/Game/Items/Weapon/2Handed/BP_ItMw_2H_Axe_Light_03_World.BP_ItMw_2H_Axe_Light_03_World_C',
    ['itmw_2h_axe_old_01']='/Game/Items/Weapon/2Handed/BP_ItMw_2H_Axe_Old_01_World.BP_ItMw_2H_Axe_Old_01_World_C',
    ['itmw_2h_axe_old_02']='/Game/Items/Weapon/2Handed/BP_ItMw_2H_Axe_Old_02_World.BP_ItMw_2H_Axe_Old_02_World_C',
    ['itmw_2h_axe_old_03']='/Game/Items/Weapon/2Handed/BP_ItMw_2H_Axe_Old_03_World.BP_ItMw_2H_Axe_Old_03_World_C',
    ['itmw_2h_axe_orc_01']='/Game/Items/Weapon/2Handed/BP_ItMw_2H_Axe_Orc_01_World.BP_ItMw_2H_Axe_Orc_01_World_C',
    ['itmw_2h_axe_orc_01_vorc']='/Game/Items/Weapon/2Handed/BP_ItMw_2H_Axe_Orc_01_vOrc_World.BP_ItMw_2H_Axe_Orc_01_vOrc_World_C',
    ['itmw_2h_axe_orc_02']='/Game/Items/Weapon/2Handed/BP_ItMw_2H_Axe_Orc_02_World.BP_ItMw_2H_Axe_Orc_02_World_C',
    ['itmw_2h_axe_orc_02_vorc']='/Game/Items/Weapon/2Handed/BP_ItMw_2H_Axe_Orc_02_vOrc_World.BP_ItMw_2H_Axe_Orc_02_vOrc_World_C',
    ['itmw_2h_axe_orc_03']='/Game/Items/Weapon/2Handed/BP_ItMw_2H_Axe_Orc_03_World.BP_ItMw_2H_Axe_Orc_03_World_C',
    ['itmw_2h_axe_orc_03_vorc']='/Game/Items/Weapon/2Handed/BP_ItMw_2H_Axe_Orc_03_vOrc_World.BP_ItMw_2H_Axe_Orc_03_vOrc_World_C',
    ['itmw_2h_axe_orc_04']='/Game/Items/Weapon/2Handed/BP_ItMw_2H_Axe_Orc_04_World.BP_ItMw_2H_Axe_Orc_04_World_C',
    ['itmw_2h_axe_orc_04_vorc']='/Game/Items/Weapon/2Handed/BP_ItMw_2H_Axe_Orc_04_vOrc_World.BP_ItMw_2H_Axe_Orc_04_vOrc_World_C',
    ['itmw_2h_axe_orik']='/Game/Items/Weapon/2Handed/BP_ItMw_2H_Axe_Orik_World.BP_ItMw_2H_Axe_Orik_World_C',
    ['itmw_2h_axe_pickaxe']='/Game/Items/Weapon/2Handed/BP_ItMw_2H_Axe_Pickaxe_World.BP_ItMw_2H_Axe_Pickaxe_World_C',
    ['itmw_2h_axe_torlof']='/Game/Items/Weapon/2Handed/BP_ItMw_2H_Axe_Torlof_World.BP_ItMw_2H_Axe_Torlof_World_C',
    ['itmw_2h_mace_orc_01']='/Game/Items/Weapon/2Handed/BP_ItMw_2H_Mace_Orc_01_World.BP_ItMw_2H_Mace_Orc_01_World_C',
    ['itmw_2h_mace_orc_01_vorc']='/Game/Items/Weapon/2Handed/BP_ItMw_2H_Mace_Orc_01_vOrc_World.BP_ItMw_2H_Mace_Orc_01_vOrc_World_C',
    ['itmw_2h_scepter_skeletonmage']='/Game/Items/Weapon/2Handed/BP_ItMw_2H_Scepter_Skeletonmage_World.BP_ItMw_2H_Scepter_Skeletonmage_World_C',
    ['itmw_2h_staff_02']='/Game/Items/Weapon/2Handed/BP_ItMw_2H_Staff_02_World.BP_ItMw_2H_Staff_02_World_C',
    ['itmw_2h_staff_orc']='/Game/Items/Weapon/2Handed/BP_ItMw_2H_Staff_Orc_World.BP_ItMw_2H_Staff_Orc_World_C',
    ['itmw_2h_staff_orc_vorc']='/Game/Items/Weapon/2Handed/BP_ItMw_2H_Staff_Orc_vOrc_World.BP_ItMw_2H_Staff_Orc_vOrc_World_C',
    ['itmw_2h_staff_scepter']='/Game/Items/Weapon/2Handed/BP_ItMw_2H_Staff_Scepter_World.BP_ItMw_2H_Staff_Scepter_World_C',
    ['itmw_2h_staff_ulumulu']='/Game/Items/Weapon/2Handed/BP_ItMw_2H_Staff_Ulumulu_World.BP_ItMw_2H_Staff_Ulumulu_World_C',
    ['itmw_2h_staff_unorc']='/Game/Items/Weapon/2Handed/BP_ItMw_2H_Staff_Unorc_World.BP_ItMw_2H_Staff_Unorc_World_C',
    ['itmw_2h_staff_unorc_gvarushat_vorc']='/Game/Items/Weapon/2Handed/BP_ItMw_2H_Staff_Unorc_GVArushat_vOrc_World.BP_ItMw_2H_Staff_Unorc_GVArushat_vOrc_World_C',
    ['itmw_2h_staff_unorc_vhashor_vorc']='/Game/Items/Weapon/2Handed/BP_ItMw_2H_Staff_Unorc_VHashor_vOrc_World.BP_ItMw_2H_Staff_Unorc_VHashor_vOrc_World_C',
    ['itmw_2h_staff_unorc_vkasorg_vorc']='/Game/Items/Weapon/2Handed/BP_ItMw_2H_Staff_Unorc_VKasorg_vOrc_World.BP_ItMw_2H_Staff_Unorc_VKasorg_vOrc_World_C',
    ['itmw_2h_staff_unorc_vorc']='/Game/Items/Weapon/2Handed/BP_ItMw_2H_Staff_Unorc_vOrc_World.BP_ItMw_2H_Staff_Unorc_vOrc_World_C',
    ['itmw_2h_staff_unorc_vruuushk_vorc']='/Game/Items/Weapon/2Handed/BP_ItMw_2H_Staff_Unorc_VRuuushk_vOrc_World.BP_ItMw_2H_Staff_Unorc_VRuuushk_vOrc_World_C',
    ['itmw_2h_staff_unorc_vunhilqt_vorc']='/Game/Items/Weapon/2Handed/BP_ItMw_2H_Staff_Unorc_VUnhilqt_vOrc_World.BP_ItMw_2H_Staff_Unorc_VUnhilqt_vOrc_World_C',
    ['itmw_2h_sword_01']='/Game/Items/Weapon/2Handed/BP_ItMw_2H_Sword_01_World.BP_ItMw_2H_Sword_01_World_C',
    ['itmw_2h_sword_02']='/Game/Items/Weapon/2Handed/BP_ItMw_2H_Sword_02_World.BP_ItMw_2H_Sword_02_World_C',
    ['itmw_2h_sword_03']='/Game/Items/Weapon/2Handed/BP_ItMw_2H_Sword_03_World.BP_ItMw_2H_Sword_03_World_C',
    ['itmw_2h_sword_beliar']='/Game/Items/Weapon/2Handed/BP_ItMw_2H_Sword_Beliar_World.BP_ItMw_2H_Sword_Beliar_World_C',
    ['itmw_2h_sword_heavy_01']='/Game/Items/Weapon/2Handed/BP_ItMw_2H_Sword_Heavy_01_World.BP_ItMw_2H_Sword_Heavy_01_World_C',
    ['itmw_2h_sword_heavy_02']='/Game/Items/Weapon/2Handed/BP_ItMw_2H_Sword_Heavy_02_World.BP_ItMw_2H_Sword_Heavy_02_World_C',
    ['itmw_2h_sword_heavy_03']='/Game/Items/Weapon/2Handed/BP_ItMw_2H_Sword_Heavy_03_World.BP_ItMw_2H_Sword_Heavy_03_World_C',
    ['itmw_2h_sword_heavy_04']='/Game/Items/Weapon/2Handed/BP_ItMw_2H_Sword_Heavy_04_World.BP_ItMw_2H_Sword_Heavy_04_World_C',
    ['itmw_2h_sword_innos']='/Game/Items/Weapon/2Handed/BP_ItMw_2H_Sword_Innos_World.BP_ItMw_2H_Sword_Innos_World_C',
    ['itmw_2h_sword_light_01']='/Game/Items/Weapon/2Handed/BP_ItMw_2H_Sword_Light_01_World.BP_ItMw_2H_Sword_Light_01_World_C',
    ['itmw_2h_sword_light_02']='/Game/Items/Weapon/2Handed/BP_ItMw_2H_Sword_Light_02_World.BP_ItMw_2H_Sword_Light_02_World_C',
    ['itmw_2h_sword_light_03']='/Game/Items/Weapon/2Handed/BP_ItMw_2H_Sword_Light_03_World.BP_ItMw_2H_Sword_Light_03_World_C',
    ['itmw_2h_sword_light_04']='/Game/Items/Weapon/2Handed/BP_ItMw_2H_Sword_Light_04_World.BP_ItMw_2H_Sword_Light_04_World_C',
    ['itmw_2h_sword_light_05']='/Game/Items/Weapon/2Handed/BP_ItMw_2H_Sword_Light_05_World.BP_ItMw_2H_Sword_Light_05_World_C',
    ['itmw_2h_sword_old_01']='/Game/Items/Weapon/2Handed/BP_ItMw_2H_Sword_Old_01_World.BP_ItMw_2H_Sword_Old_01_World_C',
    ['itmw_2h_sword_orc_01']='/Game/Items/Weapon/2Handed/BP_ItMw_2H_Sword_Orc_01_World.BP_ItMw_2H_Sword_Orc_01_World_C',
    ['itmw_2h_sword_orc_01_vorc']='/Game/Items/Weapon/2Handed/BP_ItMw_2H_Sword_Orc_01_vOrc_World.BP_ItMw_2H_Sword_Orc_01_vOrc_World_C',
    ['itmw_2h_sword_thorus']='/Game/Items/Weapon/2Handed/BP_ItMw_2H_Sword_Thorus_World.BP_ItMw_2H_Sword_Thorus_World_C',
    ['itmw_2h_sword_uriziel_01']='/Game/Items/Weapon/2Handed/BP_ItMw_2H_Sword_Uriziel_01_World.BP_ItMw_2H_Sword_Uriziel_01_World_C',
    ['itmw_2h_sword_uriziel_02']='/Game/Items/Weapon/2Handed/BP_ItMw_2H_Sword_Uriziel_02_World.BP_ItMw_2H_Sword_Uriziel_02_World_C',
    ['itmw_2h_sword_uriziel_03']='/Game/Items/Weapon/2Handed/BP_ItMw_2H_Sword_Uriziel_03_World.BP_ItMw_2H_Sword_Uriziel_03_World_C',
    ['itmw_2h_sword_wind']='/Game/Items/Weapon/2Handed/BP_ItMw_2H_Sword_Wind_World.BP_ItMw_2H_Sword_Wind_World_C',
    ['itrw_bow_diego']='/Game/Items/Weapon/Ranged/BP_ItRw_Bow_Diego_World.BP_ItRw_Bow_Diego_World_C',
    ['itrw_bow_long_01']='/Game/Items/Weapon/Ranged/BP_ItRw_Bow_Long_01_World.BP_ItRw_Bow_Long_01_World_C',
    ['itrw_bow_long_02']='/Game/Items/Weapon/Ranged/BP_ItRw_Bow_Long_02_World.BP_ItRw_Bow_Long_02_World_C',
    ['itrw_bow_long_03']='/Game/Items/Weapon/Ranged/BP_ItRw_Bow_Long_03_World.BP_ItRw_Bow_Long_03_World_C',
    ['itrw_bow_long_04']='/Game/Items/Weapon/Ranged/BP_ItRw_Bow_Long_04_World.BP_ItRw_Bow_Long_04_World_C',
    ['itrw_bow_long_05']='/Game/Items/Weapon/Ranged/BP_ItRw_Bow_Long_05_World.BP_ItRw_Bow_Long_05_World_C',
    ['itrw_bow_long_06']='/Game/Items/Weapon/Ranged/BP_ItRw_Bow_Long_06_World.BP_ItRw_Bow_Long_06_World_C',
    ['itrw_bow_long_07']='/Game/Items/Weapon/Ranged/BP_ItRw_Bow_Long_07_World.BP_ItRw_Bow_Long_07_World_C',
    ['itrw_bow_long_08']='/Game/Items/Weapon/Ranged/BP_ItRw_Bow_Long_08_World.BP_ItRw_Bow_Long_08_World_C',
    ['itrw_bow_long_09']='/Game/Items/Weapon/Ranged/BP_ItRw_Bow_Long_09_World.BP_ItRw_Bow_Long_09_World_C',
    ['itrw_bow_long_10']='/Game/Items/Weapon/Ranged/BP_ItRw_Bow_Long_10_World.BP_ItRw_Bow_Long_10_World_C',
    ['itrw_bow_long_11']='/Game/Items/Weapon/Ranged/BP_ItRw_Bow_Long_11_World.BP_ItRw_Bow_Long_11_World_C',
    ['itrw_bow_long_12']='/Game/Items/Weapon/Ranged/BP_ItRw_Bow_Long_12_World.BP_ItRw_Bow_Long_12_World_C',
    ['itrw_bow_small_01']='/Game/Items/Weapon/Ranged/BP_ItRw_Bow_Small_01_World.BP_ItRw_Bow_Small_01_World_C',
    ['itrw_bow_small_02']='/Game/Items/Weapon/Ranged/BP_ItRw_Bow_Small_02_World.BP_ItRw_Bow_Small_02_World_C',
    ['itrw_bow_small_03']='/Game/Items/Weapon/Ranged/BP_ItRw_Bow_Small_03_World.BP_ItRw_Bow_Small_03_World_C',
    ['itrw_bow_small_04']='/Game/Items/Weapon/Ranged/BP_ItRw_Bow_Small_04_World.BP_ItRw_Bow_Small_04_World_C',
    ['itrw_bow_small_05']='/Game/Items/Weapon/Ranged/BP_ItRw_Bow_Small_05_World.BP_ItRw_Bow_Small_05_World_C',
    ['itrw_bow_war_01']='/Game/Items/Weapon/Ranged/BP_ItRw_Bow_War_01_World.BP_ItRw_Bow_War_01_World_C',
    ['itrw_bow_war_02']='/Game/Items/Weapon/Ranged/BP_ItRw_Bow_War_02_World.BP_ItRw_Bow_War_02_World_C',
    ['itrw_bow_war_03']='/Game/Items/Weapon/Ranged/BP_ItRw_Bow_War_03_World.BP_ItRw_Bow_War_03_World_C',
    ['itrw_bow_war_04']='/Game/Items/Weapon/Ranged/BP_ItRw_Bow_War_04_World.BP_ItRw_Bow_War_04_World_C',
    ['itrw_bow_war_05']='/Game/Items/Weapon/Ranged/BP_ItRw_Bow_War_05_World.BP_ItRw_Bow_War_05_World_C',
    ['itrw_bow_wolf']='/Game/Items/Weapon/Ranged/BP_ItRw_Bow_Wolf_World.BP_ItRw_Bow_Wolf_World_C',
    ['itrw_crossbow_01']='/Game/Items/Weapon/Ranged/BP_ItRw_Crossbow_01_World.BP_ItRw_Crossbow_01_World_C',
    ['itrw_crossbow_02']='/Game/Items/Weapon/Ranged/BP_ItRw_Crossbow_02_World.BP_ItRw_Crossbow_02_World_C',
    ['itrw_crossbow_03']='/Game/Items/Weapon/Ranged/BP_ItRw_Crossbow_03_World.BP_ItRw_Crossbow_03_World_C',
    ['itrw_crossbow_04']='/Game/Items/Weapon/Ranged/BP_ItRw_Crossbow_04_World.BP_ItRw_Crossbow_04_World_C',
    ['itwr_book_arcanum']='/Game/Items/Writing/BP_ItWr_Book_Arcanum_World.BP_ItWr_Book_Arcanum_World_C',
    ['itwr_book_artfighting']='/Game/Items/Writing/BP_ItWr_Book_Artfighting_World.BP_ItWr_Book_Artfighting_World_C',
    ['itwr_book_astronomy']='/Game/Items/Writing/BP_ItWr_Book_Astronomy_World.BP_ItWr_Book_Astronomy_World_C',
    ['itwr_book_battle_varant_01']='/Game/Items/Writing/BP_ItWr_Book_Battle_Varant_01_World.BP_ItWr_Book_Battle_Varant_01_World_C',
    ['itwr_book_battle_varant_02']='/Game/Items/Writing/BP_ItWr_Book_Battle_Varant_02_World.BP_ItWr_Book_Battle_Varant_02_World_C',
    ['itwr_book_bestiary_01']='/Game/Items/Writing/BP_ItWr_Book_Bestiary_01_World.BP_ItWr_Book_Bestiary_01_World_C',
    ['itwr_book_bestiary_02']='/Game/Items/Writing/BP_ItWr_Book_Bestiary_02_World.BP_ItWr_Book_Bestiary_02_World_C',
    ['itwr_book_bestiary_03']='/Game/Items/Writing/BP_ItWr_Book_Bestiary_03_World.BP_ItWr_Book_Bestiary_03_World_C',
    ['itwr_book_bestiary_04']='/Game/Items/Writing/BP_ItWr_Book_Bestiary_04_World.BP_ItWr_Book_Bestiary_04_World_C',
    ['itwr_book_bestiary_05']='/Game/Items/Writing/BP_ItWr_Book_Bestiary_05_World.BP_ItWr_Book_Bestiary_05_World_C',
    ['itwr_book_bloodfly_01']='/Game/Items/Writing/BP_ItWr_Book_Bloodfly_01_World.BP_ItWr_Book_Bloodfly_01_World_C',
    ['itwr_book_chromanin_01']='/Game/Items/Writing/BP_ItWr_Book_Chromanin_01_World.BP_ItWr_Book_Chromanin_01_World_C',
    ['itwr_book_chromanin_02']='/Game/Items/Writing/BP_ItWr_Book_Chromanin_02_World.BP_ItWr_Book_Chromanin_02_World_C',
    ['itwr_book_chromanin_03']='/Game/Items/Writing/BP_ItWr_Book_Chromanin_03_World.BP_ItWr_Book_Chromanin_03_World_C',
    ['itwr_book_chromanin_04']='/Game/Items/Writing/BP_ItWr_Book_Chromanin_04_World.BP_ItWr_Book_Chromanin_04_World_C',
    ['itwr_book_chromanin_05']='/Game/Items/Writing/BP_ItWr_Book_Chromanin_05_World.BP_ItWr_Book_Chromanin_05_World_C',
    ['itwr_book_chromanin_06']='/Game/Items/Writing/BP_ItWr_Book_Chromanin_06_World.BP_ItWr_Book_Chromanin_06_World_C',
    ['itwr_book_circle_00']='/Game/Items/Writing/BP_ItWr_Book_Circle_00_World.BP_ItWr_Book_Circle_00_World_C',
    ['itwr_book_circle_01']='/Game/Items/Writing/BP_ItWr_Book_Circle_01_World.BP_ItWr_Book_Circle_01_World_C',
    ['itwr_book_circle_02']='/Game/Items/Writing/BP_ItWr_Book_Circle_02_World.BP_ItWr_Book_Circle_02_World_C',
    ['itwr_book_circle_03']='/Game/Items/Writing/BP_ItWr_Book_Circle_03_World.BP_ItWr_Book_Circle_03_World_C',
    ['itwr_book_circle_04']='/Game/Items/Writing/BP_ItWr_Book_Circle_04_World.BP_ItWr_Book_Circle_04_World_C',
    ['itwr_book_circle_05']='/Game/Items/Writing/BP_ItWr_Book_Circle_05_World.BP_ItWr_Book_Circle_05_World_C',
    ['itwr_book_circle_06']='/Game/Items/Writing/BP_ItWr_Book_Circle_06_World.BP_ItWr_Book_Circle_06_World_C',
    ['itwr_book_demon']='/Game/Items/Writing/BP_ItWr_Book_Demon_World.BP_ItWr_Book_Demon_World_C',
    ['itwr_book_firelizards']='/Game/Items/Writing/BP_ItWr_Book_FireLizards_World.BP_ItWr_Book_FireLizards_World_C',
    ['itwr_book_firemages']='/Game/Items/Writing/BP_ItWr_Book_FireMages_World.BP_ItWr_Book_FireMages_World_C',
    ['itwr_book_focus']='/Game/Items/Writing/BP_ItWr_Book_Focus_World.BP_ItWr_Book_Focus_World_C',
    ['itwr_book_gods_01']='/Game/Items/Writing/BP_ItWr_Book_Gods_01_World.BP_ItWr_Book_Gods_01_World_C',
    ['itwr_book_gods_02']='/Game/Items/Writing/BP_ItWr_Book_Gods_02_World.BP_ItWr_Book_Gods_02_World_C',
    ['itwr_book_gods_03']='/Game/Items/Writing/BP_ItWr_Book_Gods_03_World.BP_ItWr_Book_Gods_03_World_C',
    ['itwr_book_godsgift']='/Game/Items/Writing/BP_ItWr_Book_Godsgift_World.BP_ItWr_Book_Godsgift_World_C',
    ['itwr_book_golem_01']='/Game/Items/Writing/BP_ItWr_Book_Golem_01_World.BP_ItWr_Book_Golem_01_World_C',
    ['itwr_book_golem_02']='/Game/Items/Writing/BP_ItWr_Book_Golem_02_World.BP_ItWr_Book_Golem_02_World_C',
    ['itwr_book_hunt']='/Game/Items/Writing/BP_ItWr_Book_Hunt_World.BP_ItWr_Book_Hunt_World_C',
    ['itwr_book_lyric']='/Game/Items/Writing/BP_ItWr_Book_Lyric_World.BP_ItWr_Book_Lyric_World_C',
    ['itwr_book_magicore']='/Game/Items/Writing/BP_ItWr_Book_Magicore_World.BP_ItWr_Book_Magicore_World_C',
    ['itwr_book_powerfulart']='/Game/Items/Writing/BP_ItWr_Book_Powerfulart_World.BP_ItWr_Book_Powerfulart_World_C',
    ['itwr_book_recipes_01']='/Game/Items/Writing/BP_ItWr_Book_Recipes_01_World.BP_ItWr_Book_Recipes_01_World_C',
    ['itwr_book_recipes_02']='/Game/Items/Writing/BP_ItWr_Book_Recipes_02_World.BP_ItWr_Book_Recipes_02_World_C',
    ['itwr_book_secrets']='/Game/Items/Writing/BP_ItWr_Book_Secrets_World.BP_ItWr_Book_Secrets_World_C',
    ['itwr_book_slave']='/Game/Items/Writing/BP_ItWr_Book_Slave_World.BP_ItWr_Book_Slave_World_C',
    ['itwr_book_troll']='/Game/Items/Writing/BP_ItWr_Book_Troll_World.BP_ItWr_Book_Troll_World_C',
    ['itwr_book_true_power']='/Game/Items/Writing/BP_ItWr_Book_True_Power_World.BP_ItWr_Book_True_Power_World_C',
    ['itwr_book_zombie']='/Game/Items/Writing/BP_ItWr_Book_Zombie_World.BP_ItWr_Book_Zombie_World_C',
    ['itwr_map_cliff']='/Game/Items/Writing/BP_ItWr_Map_Cliff_World.BP_ItWr_Map_Cliff_World_C',
    ['itwr_map_focus']='/Game/Items/Writing/BP_ItWr_Map_Focus_World.BP_ItWr_Map_Focus_World_C',
    ['itwr_map_lighthouse']='/Game/Items/Writing/BP_ItWr_Map_Lighthouse_World.BP_ItWr_Map_Lighthouse_World_C',
    ['itwr_map_newcamp']='/Game/Items/Writing/BP_ItWr_Map_NewCamp_World.BP_ItWr_Map_NewCamp_World_C',
    ['itwr_map_oldcamp']='/Game/Items/Writing/BP_ItWr_Map_OldCamp_World.BP_ItWr_Map_OldCamp_World_C',
    ['itwr_map_oldmine']='/Game/Items/Writing/BP_ItWr_Map_OldMine_World.BP_ItWr_Map_OldMine_World_C',
    ['itwr_map_oldminesc']='/Game/Items/Writing/BP_ItWr_Map_OldMineSC_World.BP_ItWr_Map_OldMineSC_World_C',
    ['itwr_map_orc']='/Game/Items/Writing/BP_ItWr_Map_Orc_World.BP_ItWr_Map_Orc_World_C',
    ['itwr_map_swampcamp']='/Game/Items/Writing/BP_ItWr_Map_SwampCamp_World.BP_ItWr_Map_SwampCamp_World_C',
    ['itwr_map_temple']='/Game/Items/Writing/BP_ItWr_Map_Temple_World.BP_ItWr_Map_Temple_World_C',
    ['itwr_map_world']='/Game/Items/Writing/BP_ItWr_Map_World_World.BP_ItWr_Map_World_World_C',
    ['itwr_map_worldcomplete']='/Game/Items/Writing/BP_ItWr_Map_WorldComplete_World.BP_ItWr_Map_WorldComplete_World_C',
    ['itwr_scroll_1h_axe_01']='/Game/Items/Writing/BP_ItWr_Scroll_1H_Axe_01_World.BP_ItWr_Scroll_1H_Axe_01_World_C',
    ['itwr_scroll_1h_axe_02']='/Game/Items/Writing/BP_ItWr_Scroll_1H_Axe_02_World.BP_ItWr_Scroll_1H_Axe_02_World_C',
    ['itwr_scroll_1h_mace_02']='/Game/Items/Writing/BP_ItWr_Scroll_1H_Mace_02_World.BP_ItWr_Scroll_1H_Mace_02_World_C',
    ['itwr_scroll_1h_mace_03']='/Game/Items/Writing/BP_ItWr_Scroll_1H_Mace_03_World.BP_ItWr_Scroll_1H_Mace_03_World_C',
    ['itwr_scroll_1h_mace_04']='/Game/Items/Writing/BP_ItWr_Scroll_1H_Mace_04_World.BP_ItWr_Scroll_1H_Mace_04_World_C',
    ['itwr_scroll_1h_mace_light_01']='/Game/Items/Writing/BP_ItWr_Scroll_1H_Mace_Light_01_World.BP_ItWr_Scroll_1H_Mace_Light_01_World_C',
    ['itwr_scroll_1h_mace_war_01']='/Game/Items/Writing/BP_ItWr_Scroll_1H_Mace_War_01_World.BP_ItWr_Scroll_1H_Mace_War_01_World_C',
    ['itwr_scroll_1h_mace_war_02']='/Game/Items/Writing/BP_ItWr_Scroll_1H_Mace_War_02_World.BP_ItWr_Scroll_1H_Mace_War_02_World_C',
    ['itwr_scroll_1h_mace_war_03']='/Game/Items/Writing/BP_ItWr_Scroll_1H_Mace_War_03_World.BP_ItWr_Scroll_1H_Mace_War_03_World_C',
    ['itwr_scroll_1h_sword_02']='/Game/Items/Writing/BP_ItWr_Scroll_1H_Sword_02_World.BP_ItWr_Scroll_1H_Sword_02_World_C',
    ['itwr_scroll_1h_sword_bastard_02']='/Game/Items/Writing/BP_ItWr_Scroll_1H_Sword_Bastard_02_World.BP_ItWr_Scroll_1H_Sword_Bastard_02_World_C',
    ['itwr_scroll_1h_sword_broad_01']='/Game/Items/Writing/BP_ItWr_Scroll_1H_Sword_Broad_01_World.BP_ItWr_Scroll_1H_Sword_Broad_01_World_C',
    ['itwr_scroll_1h_sword_broad_02']='/Game/Items/Writing/BP_ItWr_Scroll_1H_Sword_Broad_02_World.BP_ItWr_Scroll_1H_Sword_Broad_02_World_C',
    ['itwr_scroll_1h_sword_long_01']='/Game/Items/Writing/BP_ItWr_Scroll_1H_Sword_Long_01_World.BP_ItWr_Scroll_1H_Sword_Long_01_World_C',
    ['itwr_scroll_1h_sword_short_02']='/Game/Items/Writing/BP_ItWr_Scroll_1H_Sword_Short_02_World.BP_ItWr_Scroll_1H_Sword_Short_02_World_C',
    ['itwr_scroll_1h_sword_short_04']='/Game/Items/Writing/BP_ItWr_Scroll_1H_Sword_Short_04_World.BP_ItWr_Scroll_1H_Sword_Short_04_World_C',
    ['itwr_scroll_1h_sword_short_05']='/Game/Items/Writing/BP_ItWr_Scroll_1H_Sword_Short_05_World.BP_ItWr_Scroll_1H_Sword_Short_05_World_C',
    ['itwr_scroll_2h_axe_heavy_02']='/Game/Items/Writing/BP_ItWr_Scroll_2H_Axe_Heavy_02_World.BP_ItWr_Scroll_2H_Axe_Heavy_02_World_C',
    ['itwr_scroll_2h_axe_light_02']='/Game/Items/Writing/BP_ItWr_Scroll_2H_Axe_Light_02_World.BP_ItWr_Scroll_2H_Axe_Light_02_World_C',
    ['itwr_scroll_2h_axe_old_02']='/Game/Items/Writing/BP_ItWr_Scroll_2H_Axe_Old_02_World.BP_ItWr_Scroll_2H_Axe_Old_02_World_C',
    ['itwr_scroll_2h_sword_01']='/Game/Items/Writing/BP_ItWr_Scroll_2H_Sword_01_World.BP_ItWr_Scroll_2H_Sword_01_World_C',
    ['itwr_scroll_2h_sword_heavy_01']='/Game/Items/Writing/BP_ItWr_Scroll_2H_Sword_Heavy_01_World.BP_ItWr_Scroll_2H_Sword_Heavy_01_World_C',
    ['itwr_scroll_2h_sword_light_01']='/Game/Items/Writing/BP_ItWr_Scroll_2H_Sword_Light_01_World.BP_ItWr_Scroll_2H_Sword_Light_01_World_C',
    ['itwr_scroll_2h_sword_light_02']='/Game/Items/Writing/BP_ItWr_Scroll_2H_Sword_Light_02_World.BP_ItWr_Scroll_2H_Sword_Light_02_World_C',
    ['itwr_scroll_2h_sword_light_03']='/Game/Items/Writing/BP_ItWr_Scroll_2H_Sword_Light_03_World.BP_ItWr_Scroll_2H_Sword_Light_03_World_C',
    ['itwr_scroll_abandonminesketch']='/Game/Items/Writing/BP_ItWr_Scroll_AbandonMineSketch_World.BP_ItWr_Scroll_AbandonMineSketch_World_C',
    ['itwr_scroll_balllightning']='/Game/Items/Writing/BP_ItWr_Scroll_BallLightning_World.BP_ItWr_Scroll_BallLightning_World_C',
    ['itwr_scroll_bran_01']='/Game/Items/Writing/BP_ItWr_Scroll_Bran_01_World.BP_ItWr_Scroll_Bran_01_World_C',
    ['itwr_scroll_certificate']='/Game/Items/Writing/BP_ItWr_Scroll_Certificate_World.BP_ItWr_Scroll_Certificate_World_C',
    ['itwr_scroll_crawlersoup']='/Game/Items/Writing/BP_ItWr_Scroll_Crawlersoup_World.BP_ItWr_Scroll_Crawlersoup_World_C',
    ['itwr_scroll_cronos']='/Game/Items/Writing/BP_ItWr_Scroll_Cronos_World.BP_ItWr_Scroll_Cronos_World_C',
    ['itwr_scroll_dragonsbreathstew']='/Game/Items/Writing/BP_ItWr_Scroll_DragonsbreathStew_World.BP_ItWr_Scroll_DragonsbreathStew_World_C',
    ['itwr_scroll_dreamuniverse']='/Game/Items/Writing/BP_ItWr_Scroll_DreamUniverse_World.BP_ItWr_Scroll_DreamUniverse_World_C',
    ['itwr_scroll_dreamworld']='/Game/Items/Writing/BP_ItWr_Scroll_DreamWorld_World.BP_ItWr_Scroll_DreamWorld_World_C',
    ['itwr_scroll_firebolt']='/Game/Items/Writing/BP_ItWr_Scroll_FireBolt_World.BP_ItWr_Scroll_FireBolt_World_C',
    ['itwr_scroll_firerain']='/Game/Items/Writing/BP_ItWr_Scroll_FireRain_World.BP_ItWr_Scroll_FireRain_World_C',
    ['itwr_scroll_fistofwind']='/Game/Items/Writing/BP_ItWr_Scroll_FistOfWind_World.BP_ItWr_Scroll_FistOfWind_World_C',
    ['itwr_scroll_heal']='/Game/Items/Writing/BP_ItWr_Scroll_Heal_World.BP_ItWr_Scroll_Heal_World_C',
    ['itwr_scroll_icebolt']='/Game/Items/Writing/BP_ItWr_Scroll_IceBolt_World.BP_ItWr_Scroll_IceBolt_World_C',
    ['itwr_scroll_icewave']='/Game/Items/Writing/BP_ItWr_Scroll_IceWave_World.BP_ItWr_Scroll_IceWave_World_C',
    ['itwr_scroll_ink']='/Game/Items/Writing/BP_ItWr_Scroll_Ink_World.BP_ItWr_Scroll_Ink_World_C',
    ['itwr_scroll_jacko_01']='/Game/Items/Writing/BP_ItWr_Scroll_Jacko_01_World.BP_ItWr_Scroll_Jacko_01_World_C',
    ['itwr_scroll_kalom']='/Game/Items/Writing/BP_ItWr_Scroll_Kalom_World.BP_ItWr_Scroll_Kalom_World_C',
    ['itwr_scroll_letter_01']='/Game/Items/Writing/BP_ItWr_Scroll_Letter_01_World.BP_ItWr_Scroll_Letter_01_World_C',
    ['itwr_scroll_letter_02']='/Game/Items/Writing/BP_ItWr_Scroll_Letter_02_World.BP_ItWr_Scroll_Letter_02_World_C',
    ['itwr_scroll_list']='/Game/Items/Writing/BP_ItWr_Scroll_List_World.BP_ItWr_Scroll_List_World_C',
    ['itwr_scroll_listnc']='/Game/Items/Writing/BP_ItWr_Scroll_Listnc_World.BP_ItWr_Scroll_Listnc_World_C',
    ['itwr_scroll_meatbugsauteed']='/Game/Items/Writing/BP_ItWr_Scroll_Meatbugsauteed_World.BP_ItWr_Scroll_Meatbugsauteed_World_C',
    ['itwr_scroll_milten']='/Game/Items/Writing/BP_ItWr_Scroll_Milten_World.BP_ItWr_Scroll_Milten_World_C',
    ['itwr_scroll_mushroomstew']='/Game/Items/Writing/BP_ItWr_Scroll_MushroomStew_World.BP_ItWr_Scroll_MushroomStew_World_C',
    ['itwr_scroll_mysteriousnote']='/Game/Items/Writing/BP_ItWr_Scroll_Mysteriousnote_World.BP_ItWr_Scroll_Mysteriousnote_World_C',
    ['itwr_scroll_orkparcment_01']='/Game/Items/Writing/BP_ItWr_Scroll_Orkparcment_01_World.BP_ItWr_Scroll_Orkparcment_01_World_C',
    ['itwr_scroll_orkparcment_02']='/Game/Items/Writing/BP_ItWr_Scroll_Orkparcment_02_World.BP_ItWr_Scroll_Orkparcment_02_World_C',
    ['itwr_scroll_potion_health_02']='/Game/Items/Writing/BP_ItWr_Scroll_Potion_Health_02_World.BP_ItWr_Scroll_Potion_Health_02_World_C',
    ['itwr_scroll_potion_health_03']='/Game/Items/Writing/BP_ItWr_Scroll_Potion_Health_03_World.BP_ItWr_Scroll_Potion_Health_03_World_C',
    ['itwr_scroll_potion_health_perma_03']='/Game/Items/Writing/BP_ItWr_Scroll_Potion_Health_Perma_03_World.BP_ItWr_Scroll_Potion_Health_Perma_03_World_C',
    ['itwr_scroll_potion_mana_02']='/Game/Items/Writing/BP_ItWr_Scroll_Potion_Mana_02_World.BP_ItWr_Scroll_Potion_Mana_02_World_C',
    ['itwr_scroll_potion_mana_03']='/Game/Items/Writing/BP_ItWr_Scroll_Potion_Mana_03_World.BP_ItWr_Scroll_Potion_Mana_03_World_C',
    ['itwr_scroll_potion_mana_perma_03']='/Game/Items/Writing/BP_ItWr_Scroll_Potion_Mana_Perma_03_World.BP_ItWr_Scroll_Potion_Mana_Perma_03_World_C',
    ['itwr_scroll_potion_master_01']='/Game/Items/Writing/BP_ItWr_Scroll_Potion_Master_01_World.BP_ItWr_Scroll_Potion_Master_01_World_C',
    ['itwr_scroll_potion_master_02']='/Game/Items/Writing/BP_ItWr_Scroll_Potion_Master_02_World.BP_ItWr_Scroll_Potion_Master_02_World_C',
    ['itwr_scroll_pyrokinesis']='/Game/Items/Writing/BP_ItWr_Scroll_Pyrokinesis_World.BP_ItWr_Scroll_Pyrokinesis_World_C',
    ['itwr_scroll_rankwatermages']='/Game/Items/Writing/BP_ItWr_Scroll_RankWaterMages_World.BP_ItWr_Scroll_RankWaterMages_World_C',
    ['itwr_scroll_seaforestbrew']='/Game/Items/Writing/BP_ItWr_Scroll_SeaforestBrew_World.BP_ItWr_Scroll_SeaforestBrew_World_C',
    ['itwr_scroll_sketch']='/Game/Items/Writing/BP_ItWr_Scroll_Sketch_World.BP_ItWr_Scroll_Sketch_World_C',
    ['itwr_scroll_soup']='/Game/Items/Writing/BP_ItWr_Scroll_Soup_World.BP_ItWr_Scroll_Soup_World_C',
    ['itwr_scroll_stormfist']='/Game/Items/Writing/BP_ItWr_Scroll_StormFist_World.BP_ItWr_Scroll_StormFist_World_C',
    ['itwr_scroll_stormoffire']='/Game/Items/Writing/BP_ItWr_Scroll_StormOfFire_World.BP_ItWr_Scroll_StormOfFire_World_C',
    ['itwr_scroll_syranote']='/Game/Items/Writing/BP_ItWr_Scroll_SyraNote_World.BP_ItWr_Scroll_SyraNote_World_C',
    ['itwr_scroll_telekinesis']='/Game/Items/Writing/BP_ItWr_Scroll_Telekinesis_World.BP_ItWr_Scroll_Telekinesis_World_C',
    ['itwr_scroll_transformbiter']='/Game/Items/Writing/BP_ItWr_Scroll_TransformBiter_World.BP_ItWr_Scroll_TransformBiter_World_C',
    ['itwr_scroll_transformbloodfly']='/Game/Items/Writing/BP_ItWr_Scroll_TransformBloodfly_World.BP_ItWr_Scroll_TransformBloodfly_World_C',
    ['itwr_scroll_transformbloodhound']='/Game/Items/Writing/BP_ItWr_Scroll_TransformBloodhound_World.BP_ItWr_Scroll_TransformBloodhound_World_C',
    ['itwr_scroll_transformharpy']='/Game/Items/Writing/BP_ItWr_Scroll_TransformHarpy_World.BP_ItWr_Scroll_TransformHarpy_World_C',
    ['itwr_scroll_transformlizard']='/Game/Items/Writing/BP_ItWr_Scroll_TransformLizard_World.BP_ItWr_Scroll_TransformLizard_World_C',
    ['itwr_scroll_transformlurker']='/Game/Items/Writing/BP_ItWr_Scroll_TransformLurker_World.BP_ItWr_Scroll_TransformLurker_World_C',
    ['itwr_scroll_transformminecrawler']='/Game/Items/Writing/BP_ItWr_Scroll_TransformMinecrawler_World.BP_ItWr_Scroll_TransformMinecrawler_World_C',
    ['itwr_scroll_transformorcdog']='/Game/Items/Writing/BP_ItWr_Scroll_TransformOrcDog_World.BP_ItWr_Scroll_TransformOrcDog_World_C',
    ['itwr_scroll_transformrazor']='/Game/Items/Writing/BP_ItWr_Scroll_TransformRazor_World.BP_ItWr_Scroll_TransformRazor_World_C',
    ['itwr_scroll_transformshadowbeast']='/Game/Items/Writing/BP_ItWr_Scroll_TransformShadowbeast_World.BP_ItWr_Scroll_TransformShadowbeast_World_C',
    ['itwr_scroll_transformsnapper']='/Game/Items/Writing/BP_ItWr_Scroll_TransformSnapper_World.BP_ItWr_Scroll_TransformSnapper_World_C',
    ['itwr_scroll_transformswampshark']='/Game/Items/Writing/BP_ItWr_Scroll_TransformSwampshark_World.BP_ItWr_Scroll_TransformSwampshark_World_C',
}
function pickup.menu_class(id,cdo,world)
        local sys=uevr.api:find_uobject('Class /Script/Engine.KismetSystemLibrary'):get_class_default_object()
        local path=pickup.world_paths[id:lower()]
        if not world and path then path=path:gsub('_World','_Visual') end
        local visual=path and uevr.api:find_uobject('BlueprintGeneratedClass '..path)
        if not visual then
            local ok,loaded=pcall(function() return sys:LoadClassAsset_Blocking(world and cdo.m_ItemVisualWorld or cdo.m_ItemVisual) end)
            if ok then visual=loaded end
        end
        if not visual and path then
            local package,name=path:match('^(.+)%.([^%.]+)$')
            local strings=uevr.api:find_uobject('Class /Script/Engine.KismetStringLibrary'):get_class_default_object()
            local function fname(v) return strings:Conv_StringToName(v) end
            local data=StructObject.new(uevr.api:find_uobject('ScriptStruct /Script/CoreUObject.AssetData'))
            data.PackageName=fname(package);data.PackagePath=fname(package:match('^(.+)/'));data.AssetName=fname(name)
            data.AssetClassPath.PackageName=fname('/Script/Engine');data.AssetClassPath.AssetName=fname('BlueprintGeneratedClass')
            visual=uevr.api:find_uobject('Class /Script/AssetRegistry.AssetRegistryHelpers'):get_class_default_object():GetAsset(data)
        end
        assert(visual,'Не загружена модель '..id)
    return visual
end
-- VR consumption owns its visual; native animation never owns this actor.
function pickup.consumable_data()
    if not pickup.food_data then pickup.food_data={items={
  ["ItAt_Meatbug_01"]="Item_Food",
  ["ItFo_Apple"]="Item_Food",
  ["ItFo_Cabbage"]="Item_Food",
  ["ItFo_Carrot"]="Item_Food",
  ["ItFo_Cheese"]="Item_Food",
  ["ItFo_Crawlersoup"]="Item_Food_Bowl",
  ["ItFo_DragonsbreathStew"]="Item_Food_Bowl",
  ["ItFo_Grilledscavenger"]="Item_Food",
  ["ItFo_Lemon"]="Item_Food",
  ["ItFo_Loaf"]="Item_Food",
  ["ItFo_Meatbugragout"]="Item_Food_Bowl",
  ["ItFo_Meatbugsauteed"]="Item_Food_Bowl",
  ["ItFo_MushroomStew"]="Item_Food_Bowl",
  ["ItFo_Mutton_01"]="Item_Food",
  ["ItFo_Mutton_02"]="Item_Food",
  ["ItFo_Muttonraw"]="Item_Food",
  ["ItFo_Onion"]="Item_Food",
  ["ItFo_Ottostew"]="Item_Food_Bowl",
  ["ItFo_Pear"]="Item_Food",
  ["ItFo_Plants_Berrys_01"]="Item_Herb",
  ["ItFo_Plants_Bloodwood_01"]="Item_Herb",
  ["ItFo_Plants_Coral"]="Item_Herb",
  ["ItFo_Plants_Darkshade"]="Item_Herb",
  ["ItFo_Plants_Dewleaf"]="Item_Herb",
  ["ItFo_Plants_Duskbell"]="Item_Herb",
  ["ItFo_Plants_Flameberry_01"]="Item_Herb",
  ["ItFo_Plants_Herb_01"]="Item_Herb",
  ["ItFo_Plants_Herb_02"]="Item_Herb",
  ["ItFo_Plants_Herb_03"]="Item_Herb",
  ["ItFo_Plants_Lobelia"]="Item_Herb",
  ["ItFo_Plants_Mistcap"]="Item_Herb",
  ["ItFo_Plants_Mountainmoss_01"]="Item_Herb",
  ["ItFo_Plants_Mountainmoss_02"]="Item_Herb",
  ["ItFo_Plants_Mushroom_01"]="Item_Herb",
  ["ItFo_Plants_Mushroom_02"]="Item_Herb",
  ["ItFo_Plants_Nightshadow_01"]="Item_Herb",
  ["ItFo_Plants_Nightshadow_02"]="Item_Herb",
  ["ItFo_Plants_OrcSpore"]="Item_Herb",
  ["ItFo_Plants_Orcherb_01"]="Item_Herb",
  ["ItFo_Plants_Orcherb_02"]="Item_Herb",
  ["ItFo_Plants_Ravenherb_01"]="Item_Herb",
  ["ItFo_Plants_Ravenherb_02"]="Item_Herb",
  ["ItFo_Plants_Seraphis_01"]="Item_Herb",
  ["ItFo_Plants_Siren"]="Item_Herb",
  ["ItFo_Plants_Stoneroot_01"]="Item_Herb",
  ["ItFo_Plants_Stoneroot_02"]="Item_Herb",
  ["ItFo_Plants_Trollbane"]="Item_Herb",
  ["ItFo_Plants_Velayis_01"]="Item_Herb",
  ["ItFo_Plants_Widow"]="Item_Herb",
  ["ItFo_Potato"]="Item_Food",
  ["ItFo_Potion_Beer"]="Item_Potion",
  ["ItFo_Potion_Booze"]="Item_Potion",
  ["ItFo_Potion_Dex_01"]="Item_Potion",
  ["ItFo_Potion_Dex_02"]="Item_Potion",
  ["ItFo_Potion_Dex_03"]="Item_Potion",
  ["ItFo_Potion_Haste_01"]="Item_Potion",
  ["ItFo_Potion_Haste_02"]="Item_Potion",
  ["ItFo_Potion_Haste_03"]="Item_Potion",
  ["ItFo_Potion_Health_01"]="Item_Potion",
  ["ItFo_Potion_Health_02"]="Item_Potion",
  ["ItFo_Potion_Health_03"]="Item_Potion",
  ["ItFo_Potion_Health_Perma_01"]="Item_Potion",
  ["ItFo_Potion_Health_Perma_02"]="Item_Potion",
  ["ItFo_Potion_Health_Perma_03"]="Item_Potion",
  ["ItFo_Potion_Health_Quick"]="Item_Potion",
  ["ItFo_Potion_Mana_01"]="Item_Potion",
  ["ItFo_Potion_Mana_02"]="Item_Potion",
  ["ItFo_Potion_Mana_03"]="Item_Potion",
  ["ItFo_Potion_Mana_Perma_01"]="Item_Potion",
  ["ItFo_Potion_Mana_Perma_02"]="Item_Potion",
  ["ItFo_Potion_Mana_Perma_03"]="Item_Potion",
  ["ItFo_Potion_Master_01"]="Item_Potion",
  ["ItFo_Potion_Master_02"]="Item_Potion",
  ["ItFo_Potion_Orcmedicine"]="Item_Potion",
  ["ItFo_Potion_Strength_01"]="Item_Potion",
  ["ItFo_Potion_Strength_02"]="Item_Potion",
  ["ItFo_Potion_Strength_03"]="Item_Potion",
  ["ItFo_Potion_Strongbeer"]="Item_Potion",
  ["ItFo_Potion_Water_01"]="Item_Potion",
  ["ItFo_Potion_Wine"]="Item_Potion",
  ["ItFo_Rice"]="Item_Food_Bowl",
  ["ItFo_Sausage"]="Item_Food",
  ["ItFo_SeaforestBrew"]="Item_Potion",
  ["ItFo_Soup"]="Item_Food_Bowl",
  ["ItFo_SyraRecipe"]="Item_Food_Bowl",
  ["ItFo_Whitemeat"]="Item_Food",
  ["ItFo_Wineberrys_01"]="Item_Food",
  ["ItMi_Joint_01"]="Item_Drug",
  ["ItMi_Joint_02"]="Item_Drug",
  ["ItMi_Joint_03"]="Item_Drug",
  ["ItMi_Plants_Swampherb_01"]="Item_Herb",
},animations={
  Item_Potion={Standing="/Game/AnimLibrary/Humanoid/Man/Actions/ConsumePotions/A_Man_N_Consume_Potions_Montage.A_Man_N_Consume_Potions_Montage",Crouching="/Game/AnimLibrary/Humanoid/Man/Actions/ConsumePotions/A_Man_STL_Consume_Potions_Montage.A_Man_STL_Consume_Potions_Montage",Riding="/Game/AnimLibrary/Humanoid/Man/Actions/ConsumePotions/A_Man_Sitting_Consume_Drink_Montage.A_Man_Sitting_Consume_Drink_Montage",Sitting="/Game/AnimLibrary/Humanoid/Man/Actions/ConsumePotions/A_Man_Sitting_Consume_Drink_Montage.A_Man_Sitting_Consume_Drink_Montage"},
  Item_Drink={Standing="/Game/AnimLibrary/Humanoid/Man/Actions/ConsumePotions/A_Man_N_Consume_Drink_Montage.A_Man_N_Consume_Drink_Montage",Crouching="/Game/AnimLibrary/Humanoid/Man/Actions/ConsumePotions/A_Man_STL_Consume_Drink_Montage.A_Man_STL_Consume_Drink_Montage",Riding="/Game/AnimLibrary/Humanoid/Man/Actions/ConsumePotions/A_Man_Sitting_Consume_Drink_Montage.A_Man_Sitting_Consume_Drink_Montage",Sitting="/Game/AnimLibrary/Humanoid/Man/Actions/ConsumePotions/A_Man_Sitting_Consume_Drink_Montage.A_Man_Sitting_Consume_Drink_Montage"},
  Item_Food={Standing="/Game/AnimLibrary/Humanoid/Man/Actions/Consumefood/A_Man_N_Consume_Food_Montage.A_Man_N_Consume_Food_Montage",Sitting="/Game/AnimLibrary/Humanoid/Man/Actions/Consumefood/A_Man_N_Consume_Food_Sitting_Montage.A_Man_N_Consume_Food_Sitting_Montage",Crouching="/Game/AnimLibrary/Humanoid/Man/Actions/Consumefood/A_Man_STL_Consume_Food_Montage.A_Man_STL_Consume_Food_Montage"},
  Item_Food_Bowl={Standing="/Game/AnimLibrary/Humanoid/Man/Actions/Consumefood/A_Man_N_Consume_FoodBowl_Montage.A_Man_N_Consume_FoodBowl_Montage",Sitting="/Game/AnimLibrary/Humanoid/Man/Actions/Consumefood/A_Man_N_Consume_FoodBowl_Sitting_Montage.A_Man_N_Consume_FoodBowl_Sitting_Montage",Crouching="/Game/AnimLibrary/Humanoid/Man/Actions/Consumefood/Man_STL_ConsumeBowl_Montage.Man_STL_ConsumeBowl_Montage"},
  Item_Herb={Standing="/Game/AnimLibrary/Humanoid/Man/Actions/Consumefood/A_Man_N_Consume_Herbs_Montage.A_Man_N_Consume_Herbs_Montage",Sitting="/Game/AnimLibrary/Humanoid/Man/Actions/Consumefood/A_Man_N_Consume_Herbs_Sitting_Montage.A_Man_N_Consume_Herbs_Sitting_Montage",Crouching="/Game/AnimLibrary/Humanoid/Man/Actions/Consumefood/A_Man_STL_Consume_Herbs_Montage.A_Man_STL_Consume_Herbs_Montage"},
  Item_Drug={Standing="/Game/AnimLibrary/Humanoid/Man/Actions/ConsumeWeed/Man_Smoke_L_Montage.Man_Smoke_L_Montage",Sitting="/Game/AnimLibrary/Humanoid/Man/Actions/ConsumeWeed/Man_Smoke_L_Sitting_Montage.Man_Smoke_L_Sitting_Montage",Crouching="/Game/AnimLibrary/Humanoid/Man/Actions/ConsumeWeed/Man_Smoke_L_STL_Montage.Man_Smoke_L_STL_Montage"},
  Item_Recipe={Standing="/Game/AnimLibrary/Humanoid/Man/Actions/ConsumeLearn/A_Man_N_Consume_Learn_Montage.A_Man_N_Consume_Learn_Montage",Sitting="/Game/AnimLibrary/Humanoid/Man/Actions/ConsumeLearn/A_Man_N_Consume_Learn_Sitting_Montage.A_Man_N_Consume_Learn_Sitting_Montage",Crouching="/Game/AnimLibrary/Humanoid/Man/Actions/ConsumeLearn/A_Man_N_Consume_Learn_Sitting_Montage.A_Man_N_Consume_Learn_Sitting_Montage"},
}} end
    return pickup.food_data
end
function pickup.consume_report(h,stage,extra)
    pickup.consume_events=pickup.consume_events or {}
    local events=pickup.consume_events
    events[#events+1]={item=h.menu_id,stage=stage,detail=extra}
    if #events>24 then table.remove(events,1) end
    pcall(json.dump_file,'gothic_vr_consumption.json',{version='0.3.297',item=h.menu_id,stage=stage,detail=extra,events=events},4)
end
function pickup.inventory_bridge()
    local cls=uevr.api:find_uobject('ASClass /Script/Angelscript.GothicVRInventoryBridge')
    assert(cls and cls:find_function('ConsumeVRItem'),'Перезапусти игру: требуется новый GothicVRBridge')
    return cls:get_class_default_object()
end
function pickup.consume_count(pawn,def)
    local count=pickup.inventory_bridge():CountVRItem(pawn,def)
    assert(type(count)=='number' and count>=0,'Не прочитан контейнер предмета')
    return count
end
function pickup.smoke(actor,on)
    local count=0
    local report={version='0.3.297',actor=actor:get_full_name(),effects={},components={}}
    for _,name in ipairs({'Class /Script/Niagara.NiagaraComponent','Class /Script/Engine.ParticleSystemComponent'}) do
        local cls=uevr.api:find_uobject(name)
        if cls then
            for _,fx in ipairs(actor:K2_GetComponentsByClass(cls) or {}) do
                local row={name=fx:get_full_name()};report.effects[#report.effects+1]=row
                local ok,err=pcall(function()
                    if on then
                        fx:SetHiddenInGame(false,false);fx:SetVisibility(true,false)
                        fx:SetComponentTickEnabled(true);fx:Activate(true)
                    else fx:Deactivate() end
                    row.active=fx:IsActive()
                    count=count+1
                end)
                if not ok then row.error=tostring(err) end
            end
        end
    end
    if on and state.verbose_diagnostics then
        -- These reflection reports are only needed while investigating an asset.
        local ok,err=pcall(function()
            local cls=uevr.api:find_uobject('Class /Script/Engine.ActorComponent')
            for _,component in ipairs(actor:K2_GetComponentsByClass(cls) or {}) do
                local row={name=component:get_full_name(),class=component:get_class():get_full_name(),methods={},properties={}}
                report.components[#report.components+1]=row
                for _,method in ipairs({'StartLit','StopLit','IsFireOn','StartSmoking','StopSmoking','SetSmoking','GetFireComponent'}) do
                    row.methods[method]=component:get_class():find_function(method)~=nil
                end
                local prop=component:get_class():get_child_properties()
                local n=0
                while prop and n<48 do
                    local name=prop:get_fname():to_string()
                    row.properties[#row.properties+1]={name=name,type=prop:get_class():get_name()}
                    prop=prop:get_next();n=n+1
                end
            end
        end)
        if not ok then report.error=tostring(err) end
        if not pickup.smoke_assets_checked then
            pickup.smoke_assets_checked=true
            local assets={}
            local scanned,reason=pcall(function()
                for _,name in ipairs({'Class /Script/Niagara.NiagaraSystem','Class /Script/Engine.ParticleSystem'}) do
                    local cls=uevr.api:find_uobject(name)
                    for _,asset in ipairs(cls and cls:get_objects_matching(false) or {}) do
                        local path=asset:get_full_name();local lower=path:lower()
                        if lower:find('smok',1,true) or lower:find('joint',1,true) or lower:find('weed',1,true) then
                            assets[#assets+1]=path
                            if #assets>=80 then break end
                        end
                    end
                end
            end)
            pcall(json.dump_file,'gothic_vr_smoke_assets.json',{assets=assets,error=not scanned and tostring(reason) or nil},4)
        end
        report.count=count
        pcall(json.dump_file,'gothic_vr_smoke.json',report,4)
    end
    return count
end
function pickup.consume_asset(path)
    pickup.consume_assets=pickup.consume_assets or {}
    local asset=pickup.consume_assets[path]
    if live(asset) then return asset end
    asset=uevr.api:find_uobject('AnimMontage '..path)
    if not live(asset) then
        local strings=uevr.api:find_uobject('Class /Script/Engine.KismetStringLibrary'):get_class_default_object()
        local data=StructObject.new(uevr.api:find_uobject('ScriptStruct /Script/CoreUObject.AssetData'))
        local package,name=path:match('^(.+)%.([^%.]+)$')
        data.PackageName=strings:Conv_StringToName(package);data.PackagePath=strings:Conv_StringToName(package:match('^(.+)/'))
        data.AssetName=strings:Conv_StringToName(name)
        data.AssetClassPath.PackageName=strings:Conv_StringToName('/Script/Engine');data.AssetClassPath.AssetName=strings:Conv_StringToName('AnimMontage')
        asset=uevr.api:find_uobject('Class /Script/AssetRegistry.AssetRegistryHelpers'):get_class_default_object():GetAsset(data)
    end
    assert(live(asset),'Не загружена анимация употребления')
    pickup.consume_assets[path]=asset
    return asset
end
-- A tiny mesh attached in cigarette-local space; no light, collision or shadow.
-- It belongs to this consumption, never to the next cigarette in the stack.
function pickup.clear_ember(h)
    local ember=h.ember
    h.ember=nil
    if ember then
        rig.owned[ember.node]=nil
        if live(ember.node) then pcall(function() ember.node:K2_DestroyComponent(h.menu_visual) end) end
    end
end
function pickup.ember_asset(kind,path)
    local asset=uevr.api:find_uobject(kind..' '..path)
    if live(asset) then return asset end
    local strings=uevr.api:find_uobject('Class /Script/Engine.KismetStringLibrary'):get_class_default_object()
    local data=StructObject.new(uevr.api:find_uobject('ScriptStruct /Script/CoreUObject.AssetData'))
    local pkg,name=path:match('^(.+)%.([^%.]+)$')
    data.PackageName=strings:Conv_StringToName(pkg);data.PackagePath=strings:Conv_StringToName(pkg:match('^(.+)/'))
    data.AssetName=strings:Conv_StringToName(name)
    data.AssetClassPath.PackageName=strings:Conv_StringToName(kind=='NiagaraSystem' and '/Script/Niagara' or '/Script/Engine');data.AssetClassPath.AssetName=strings:Conv_StringToName(kind)
    return uevr.api:find_uobject('Class /Script/AssetRegistry.AssetRegistryHelpers'):get_class_default_object():GetAsset(data)
end
function pickup.start_ember(h)
    pickup.clear_ember(h)
    local ok,err=pcall(function()
        local cls=uevr.api:find_uobject('Class /Script/Engine.StaticMeshComponent')
        local source,bounds,volume=nil,nil,-1
        for _,mesh in ipairs(h.menu_visual:K2_GetComponentsByClass(cls) or {}) do
            if live(mesh.StaticMesh) then
                local b=mesh.StaticMesh:GetBounds();local e=b.BoxExtent
                if e.X*e.Y*e.Z>volume then source,bounds,volume=mesh,b,e.X*e.Y*e.Z end
            end
        end
        assert(source,'Нет модели сигареты')
        local sphere=pickup.ember_asset('StaticMesh','/Engine/BasicShapes/Sphere.Sphere')
        if not live(sphere) then sphere=uevr.api:find_uobject('StaticMesh /Engine/BasicShapes/Cube.Cube') end
        assert(live(sphere),'Нет модели уголька')
        local material=assert(pickup.ember_asset('Material','/Engine/EngineMaterials/Widget3DPassThrough.Widget3DPassThrough'),'Нет материала уголька')
        local white=assert(pickup.ember_asset('Texture2D','/Engine/EngineResources/WhiteSquareTexture.WhiteSquareTexture'),'Нет белой текстуры')
        local node=assert(uevr.api:add_component_by_class(h.menu_visual,cls))
        h.ember={node=node,source=source,next_update=0}
        rig.owned[node]=h.menu_visual
        node:SetVisibility(false,false);node:SetMobility(2);node:SetCollisionEnabled(0)
        node:SetGenerateOverlapEvents(false);node:SetCastShadow(false);node:SetOwnerNoSee(false)
        assert(node:SetStaticMesh(sphere),'Не назначена модель уголька')
        node:K2_AttachToComponent(source,'None',1,1,1,false)
        assert(node.AttachParent==source,'Уголёк не закрепился на сигарете')
        local e,o=bounds.BoxExtent,bounds.Origin
        local ext={e.X,e.Y,e.Z};local axis=1
        for i=2,3 do if ext[i]>ext[axis] then axis=i end end
        local pos={o.X,o.Y,o.Z};pos[axis]=pos[axis]+ext[axis]-.025
        local radii={math.max(.1,e.X*.95),math.max(.1,e.Y*.95),math.max(.1,e.Z*.95)}
        radii[axis]=.12
        local se=sphere:GetBounds().BoxExtent
        local km=uevr.api:find_uobject('Class /Script/Engine.KismetMathLibrary'):get_class_default_object()
        local tr=km:MakeTransform(engine_vec(pos[1],pos[2],pos[3]),km:MakeRotator(0,0,0),engine_vec(radii[1]/se.X,radii[2]/se.Y,radii[3]/se.Z))
        node:K2_SetRelativeTransform(tr,false,StructObject.new(uevr.api:find_uobject('ScriptStruct /Script/Engine.HitResult')),true)
        local mid=assert(node:CreateDynamicMaterialInstance(0,material,'None'))
        h.ember.material=mid
        mid:SetTextureParameterValue('SlateUI',white)
        h.ember.color=StructObject.new(uevr.api:find_uobject('ScriptStruct /Script/CoreUObject.LinearColor'))
        local color=h.ember.color;color.R=2;color.G=.12;color.B=.008;color.A=1
        mid:SetVectorParameterValue('TintColorAndOpacity',color)
        node:SetHiddenInGame(false,false);node:SetVisibility(true,false)
        pickup.consume_report(h,'ember_started',{axis=axis,tip=pos})
    end)
    if not ok then pickup.clear_ember(h);pickup.consume_report(h,'ember_failed',tostring(err)) end
end
function pickup.step_ember(h)
    local ember,c=h.ember,h.consumption
    if not ember or not c then return end
    if not live(ember.node) or not live(ember.source) then pickup.clear_ember(h);return end
    if c.elapsed<ember.next_update then return end
    ember.next_update=c.elapsed+.1 -- attach handles motion; only brightness needs 10 Hz.
    local near=0
    if live(stable_body.tracker) then
        local head=diagnostic_vec(stable_body.tracker:K2_GetComponentLocation());head.z=head.z-9
        local tip=diagnostic_vec(ember.node:K2_GetComponentLocation())
        near=math.max(0,math.min(1,(23-Core.distance(head,tip))/10))
    end
    local glow=1.6+near*2.4+.12*math.sin(c.elapsed*5)
    local color=ember.color;color.R=glow;color.G=.06+near*.25;color.B=.006;color.A=1
    ember.material:SetVectorParameterValue('TintColorAndOpacity',color)
end
function pickup.cancel_consumption(h)
    local c=h.consumption
    pickup.clear_ember(h)
    if h.native_visible then
        for component,visible in pairs(h.native_visible) do if live(component) then pcall(function() component:SetVisibility(visible,false) end) end end
        h.native_visible=nil
    end
    if h.native_components then
        for component,hidden in pairs(h.native_components) do if live(component) then pcall(function() component:SetHiddenInGame(hidden,false) end) end end
        h.native_components=nil
    end
    h.native_tree_reported=nil
    if h.native_hidden then
        for actor,hidden in pairs(h.native_hidden) do if live(actor) then pcall(function() actor:SetActorHiddenInGame(hidden) end) end end
        h.native_hidden=nil
    end
    h.consumption=nil
    if pickup.consuming_hand==h then pickup.consuming_hand=nil end
    if c and c.serial and live(c.runtime) then pcall(function() c.runtime:CancelVRConsumption(c.serial) end) end
    if live(h.menu_visual) then pcall(pickup.smoke,h.menu_visual,false) end
    h.mouth_ready=false;h.consume_rearm=true
end
function pickup.stop_breath(h)
    if live(h.breath_fx) then pcall(function() h.breath_fx:Deactivate() end) end
    h.breath_fx=nil;h.breath_time=nil
end
function pickup.breath(h,pawn)
    local ok,err=pcall(function()
        local asset=pickup.ember_asset('NiagaraSystem','/Game/Assets/VFX/Particles/Ambient/CharacterFX/PS_CharacterFX_Smoke_Breath_03.PS_CharacterFX_Smoke_Breath_03')
        assert(live(asset),'Не загружен эффект выдоха')
        local anchor=assert(stable_body.tracker,'Нет опоры головы VR')
        local lib=uevr.api:find_uobject('Class /Script/Niagara.NiagaraFunctionLibrary'):get_class_default_object()
        local km=uevr.api:find_uobject('Class /Script/Engine.KismetMathLibrary'):get_class_default_object()
        local mouth=km:TransformLocation(anchor:K2_GetComponentToWorld(),engine_vec(4,0,-8))
        pickup.stop_breath(h)
        h.breath_fx=lib:SpawnSystemAtLocation(pawn,asset,mouth,anchor:K2_GetComponentRotation(),engine_vec(2.5,2.5,2.5),true,true,0,false)
        assert(live(h.breath_fx),'Не создан эффект выдоха')
        h.breath_time=1.1 -- end emission; existing particles finish in world space
    end)
    pickup.consume_report(h,'breath',{created=ok,error=not ok and tostring(err) or nil})
end
function pickup.joint_distance(driver,obj)
    if not driver or not driver.wrist or not live(obj) or not live(stable_body.tracker) then return end
    local head=diagnostic_vec(stable_body.tracker:K2_GetComponentLocation())
    head.z=head.z-9
    return Core.distance(head,diagnostic_vec(obj:GetSocketLocation(driver.wrist)))
end
function pickup.light_joint(h,c)
    if c.lit then return end
    c.lit=true
    pcall(pickup.smoke,h.menu_visual,true)
    pickup.start_ember(h)
end
function pickup.finish_draw(h,pawn,driver,obj)
    if h.last_draw~=pawn then h.last_draw=nil;return end
    local d=pickup.joint_distance(driver,obj)
    if d and d>23 then
        h.last_draw=nil
        pickup.breath(h,pawn)
    end
end
function pickup.begin_consumption(pawn,h,at_mouth)
    if h.consumption or pickup.consuming_hand or h.consume_rearm or not h.menu_def or not live(h.menu_visual) then return false end
    h.consume_rearm=true;h.mouth_ready=false
    local ok,err=pcall(function()
        local data=pickup.consumable_data()
        local tag=assert(data.items[h.menu_id],'Нет анимации для этого предмета')
        local map=assert(data.animations[tag])
        local stance='Standing'
        pcall(function() if pawn.bIsCrouched then stance='Crouching' end end)
        local count=pickup.consume_count(pawn,h.menu_def)
        assert(h.actor or count>0,'В инвентаре больше нет предмета')
        local runtime=assert(pickup.runtime,'Нет игрового обработчика предмета')
        local duration,montage=4,nil
        pcall(function() montage=pickup.consume_asset(map[stance] or map.Standing);duration=math.max(.5,montage:GetPlayLength()) end)
        local wheel_food=h.actor==nil and h.menu_origin~=nil and
            (tag=='Item_Food' or tag=='Item_Food_Bowl' or tag=='Item_Herb' or tag=='Item_Drink' or tag=='Item_Potion')
        local play_rate=wheel_food and 2 or 1
        local c={pawn=pawn,elapsed=0,before=count,def=h.menu_def,duration=duration/play_rate,wheel_food=wheel_food,
            runtime=runtime,world=h.actor~=nil,expected=h.actor and count or count-1}
        h.consumption=c;pickup.consuming_hand=h
        local seated=not h.actor and state.seated==true and state.furniture_pawn==pawn and not Core.at_station(state)
        c.serial=runtime:QueueVRConsumption(pawn,c.def,h.actor,count,montage,wheel_food,seated)
        assert(c.serial and c.serial>0,'Игра не приняла запрос употребления')
        if h.menu_id:match('^ItMi_Joint') then
            c.smoke_puffs=0;c.at_mouth=at_mouth==true
            if c.at_mouth then pickup.light_joint(h,c) end
        end
        pickup.consume_report(h,'queued',{serial=c.serial,before=count,world=c.world,duration=c.duration,play_rate=play_rate})
    end)
    if not ok then pickup.cancel_consumption(h);pickup.status=tostring(err);pickup.consume_report(h,'start_failed',tostring(err)) end
    return ok
end
function pickup.hide_native_item(h,pawn)
    h.native_hidden=h.native_hidden or {};h.native_components=h.native_components or {};h.native_visible=h.native_visible or {}
    local queue={};local seen={};local rows={}
    for _,source in pairs({stable_body.source,stable_body.obj,pawn.Mesh,pawn.RootComponent}) do
        if live(source) then for _,child in ipairs(source.AttachChildren or {}) do queue[#queue+1]={component=child,path=''} end end
    end
    local i=1
    while i<=#queue and i<=300 do
        local entry=queue[i];i=i+1
        local component=entry.component
        if live(component) and not seen[component] then
            seen[component]=true
            local actor=component:GetOwner()
            if actor~=h.menu_visual and not rig.owned[component] and not rig.actors[actor] then
                local path=entry.path..'/'..component.AttachSocketName:to_string():lower()
                local name=component:get_full_name():lower()
                local owner_name=live(actor) and actor:get_full_name():lower() or ''
                local matches=h.menu_id and (name:find(h.menu_id:lower(),1,true) or owner_name:find(h.menu_id:lower(),1,true))
                local in_hand=path:find('hand',1,true) or path:find('weapon',1,true)
                local stowed=path:find('back',1,true) or path:find('sheath',1,true)
                if not stowed and (matches or in_hand) then
                    pcall(function()
                        if h.native_visible[component]==nil then h.native_visible[component]=component.bVisible~=false end
                        component:SetVisibility(false,false)
                    end)
                    if live(actor) and actor~=pawn and actor~=h.menu_visual then
                        if h.native_hidden[actor]==nil then h.native_hidden[actor]=actor.bHidden end
                        actor:SetActorHiddenInGame(true)
                    elseif actor==pawn then
                        if h.native_components[component]==nil then h.native_components[component]=component.bHiddenInGame end
                        component:SetHiddenInGame(true,false)
                    end
                end
                if not h.native_tree_reported then rows[#rows+1]={name=name,owner=owner_name,path=path,matched=not stowed and (matches~=nil or in_hand~=nil)} end
            end
            if actor~=h.menu_visual then
                for _,child in ipairs(component.AttachChildren or {}) do queue[#queue+1]={component=child,path=entry.path..'/'..component.AttachSocketName:to_string():lower()} end
            end
        end
    end
    if not h.native_tree_reported and #rows>0 then
        h.native_tree_reported=true
        pcall(json.dump_file,'gothic_vr_consumption_attachments.json',{item=h.menu_id,components=rows},4)
    end
end
function pickup.step_consumption(pawn,h,held,driver,obj)
    local c=h.consumption
    if not c then return end
    if not held or pawn~=c.pawn then
        pickup.consume_report(h,'cancelled')
        pickup.clear_menu(h) -- Cancellation never drops/debits an extra inventory unit.
        return
    end
    local hidden_ok,hidden_err=pcall(pickup.hide_native_item,h,pawn)
    if not hidden_ok and h.hide_error~=tostring(hidden_err) then h.hide_error=tostring(hidden_err);pickup.consume_report(h,'hide_failed',h.hide_error) end
    c.elapsed=c.elapsed+math.max(0,state.grip_dt or 0)
    if c.smoke_puffs~=nil then
        local d=pickup.joint_distance(driver,obj)
        if d then
            local near,away=Core.mouth_zone(d,h.menu_id)
            if near then c.at_mouth=true;pickup.light_joint(h,c)
            elseif away and c.at_mouth then c.at_mouth=false;c.withdrawn=true end
        end
        if c.runtime.ConsumeSerial==c.serial and ((c.runtime.ConsumeStatus==0 and c.runtime.ConsumePlaying) or c.runtime.ConsumeStatus==1) then
            c.smoke_started=c.smoke_started or c.elapsed
            if c.withdrawn then
                c.withdrawn=false;c.smoke_puffs=c.smoke_puffs+1;pickup.breath(h,pawn)
            end
        end
    end
    if h.ember then
        local ember_ok,ember_err=pcall(pickup.step_ember,h)
        if not ember_ok then pickup.clear_ember(h);pickup.consume_report(h,'ember_failed',tostring(ember_err)) end
    end
    local ok,err=pcall(function()
        local status=c.runtime.ConsumeSerial==c.serial and c.runtime.ConsumeStatus or -1
        if not c.confirmed then
            if status==0 and c.elapsed<c.duration+7 then return end
            local now=pickup.consume_count(pawn,c.def)
            if status==1 then
                c.accepted_at=c.accepted_at or c.elapsed
                if now~=c.expected and c.elapsed-c.accepted_at<c.duration+2 then return end
            end
            if status~=1 or now~=c.expected then
                local available=c.before+(c.world and 1 or 0)
                local keep=status==-1 and c.runtime.ConsumeSerial==c.serial and c.smoke_puffs~=nil and
                    (not c.world or not live(h.actor)) and now==available and now>0 and live(h.menu_visual)
                pickup.consume_report(h,status==2 and 'native_debit_unverified' or 'rejected',
                    {serial=c.serial,status=status,before=c.before,now=now,world=c.world,kept_in_hand=keep,
                    native=tostring(c.runtime.ConsumeReason),elapsed=c.elapsed})
                if keep then pickup.cancel_consumption(h) else pickup.clear_menu(h) end
                return
            end
            c.confirmed=true
            local detail={serial=c.serial,before=c.before,now=now,world=c.world,native=tostring(c.runtime.ConsumeReason)}
            if c.smoke_puffs~=nil then
                detail.swampweed_before=c.runtime.ConsumeSwampweedBefore
                detail.swampweed_now=c.runtime.ConsumeSwampweedAfter
            end
            pickup.consume_report(h,'consumed',detail)
        end
        if c.elapsed-(c.smoke_started or 0)<c.duration or (live(pawn:GetCurrentMontage()) and c.elapsed-c.accepted_at<c.duration+2) then return end
        local refill=false
        if c.smoke_puffs~=nil and c.expected>0 and h.menu_origin and h.menu_origin>2 then
            local entries=wheel.native_entries(pawn)
            local slot=entries[h.menu_origin]
            refill=slot and slot.id==h.menu_id or false
        end
        if c.smoke_puffs~=nil then
            if c.at_mouth then h.last_draw=pawn end
            pickup.consume_report(h,'smoking_finished',{serial=c.serial,puffs=c.smoke_puffs,
                swampweed_before=c.runtime.ConsumeSwampweedBefore,swampweed_after=c.runtime.ConsumeSwampweedAfter,
                same_slot_refill=refill})
        end
        pickup.cancel_consumption(h)
        if not refill then pickup.clear_menu(h)
        else
            -- Same visual represents the NEXT inventory unit. No minting, no debit
            -- until its own use/drop, no automatic chain-smoking at the mouth.
            h.throw_motion=nil
            pickup.consume_report(h,'cigarette_ready')
        end
    end)
    if not ok then
        pickup.consume_report(h,'failed',tostring(err))
        pickup.status=tostring(err)
        pickup.clear_menu(h)
    end
end

function pickup.lute_mesh(actor)
    for _,comp in ipairs(actor:K2_GetComponentsByClass(uevr.api:find_uobject('Class /Script/Engine.StaticMeshComponent')) or {}) do
        if live(comp.StaticMesh) and comp.StaticMesh:get_full_name():lower():match('%.sm_itmi_lute$') then return comp end
    end
end
function pickup.fit_lute(pawn,actor,obj,driver,km)
    local mesh=assert(pickup.lute_mesh(actor),'Не найдена штатная модель SM_ItMi_Lute')
    local function quat(q) return {x=q.X,y=q.Y,z=q.Z,w=q.W} end
    -- Keep the ordinary tracked wrist. Solve the instrument around that wrist
    -- using the same wrist-to-fingerboard relation as the four playing poses.
    local neutral=driver.grip or (driver.lute_wrist and driver.lute_wrist.neutral) or obj:GetBoneRotationByName(driver.wrist,1)
    local wrist_q=quat(km:MakeTransform(engine_vec(0,0,0),neutral,engine_vec(1,1,1)).Rotation)
    local wrist_world=Core.quat_mul(quat(obj:K2_GetComponentToWorld().Rotation),wrist_q)
    local fit=pickup.lute_shape.wrist_in_mesh
    local q=Core.quat_mul(wrist_world,{x=-fit.x,y=-fit.y,z=-fit.z,w=fit.w})
    local m=quat(mesh:K2_GetComponentToWorld().Rotation)
    local ar=actor.RootComponent:K2_GetComponentToWorld().Rotation
    local desired=Core.quat_mul(Core.quat_mul(q,{x=-m.x,y=-m.y,z=-m.z,w=m.w}),quat(ar))
    ar.X,ar.Y,ar.Z,ar.W=desired.x,desired.y,desired.z,desired.w
    actor:K2_SetActorRotation(km:Quat_Rotator(ar),true)
    local g=pickup.lute_shape.grip
    local at=km:TransformLocation(mesh:K2_GetComponentToWorld(),engine_vec(g.x,g.y,g.z))
    local w=obj:GetSocketLocation(driver.wrist)
    local origin=actor:K2_GetActorLocation()
    local loc=engine_vec(origin.X-at.X+w.X,origin.Y-at.Y+w.Y,origin.Z-at.Z+w.Z)
    local hit=StructObject.new(uevr.api:find_uobject('ScriptStruct /Script/Engine.HitResult'))
    actor:K2_SetActorLocation(loc,false,hit,true)
    local carrier=StructObject.new(uevr.api:find_uobject('ScriptStruct /Script/CoreUObject.Quat'))
    return {mesh=mesh,km=km,music=pickup.new_lute_music(),wrist_q=wrist_q,carrier=carrier,
        wrist_rotation=neutral,shape=pickup.lute_shape,chord=1}
end
function pickup.hold_lute(pawn,h,actor,obj,driver,km)
    local session=pickup.fit_lute(pawn,actor,obj,driver,km)
    h.lute=session
    state.lute_held=session
end
function pickup.undo_world_lute(h,original,error_message)
    local actor,root=h.actor,h.root
    pickup.release(h,false)
    if live(actor) and live(root) then
        if original.physics then root:SetSimulatePhysics(false) end
        actor:K2_SetActorTransform(original.transform,false,original.hit,true)
        if root.Mobility~=original.mobility then root:SetMobility(original.mobility) end
        if original.physics then root:SetSimulatePhysics(true) end
    end
    pickup.status=tostring(error_message)
end

function pickup.attach_menu_visual(pawn,h,side,driver,obj,id,cls,nearest)
    local cdo=cls:get_class_default_object()
    local torch=id:lower()=='itmw_1h_torch'
    local visual
    if torch then
        pickup.torch_stage('resolve_held_class')
        visual=pickup.torch_class(pawn,id,cdo,false)
    else
        local ok_visual
        ok_visual,visual=pcall(pickup.menu_class,id,cdo,false)
        if not ok_visual or not live(visual) then visual=pickup.menu_class(id,cdo,true) end
    end
    local wrist=obj:GetSocketLocation(driver.wrist)
    local km=uevr.api:find_uobject('Class /Script/Engine.KismetMathLibrary'):get_class_default_object()
    local tr=km:MakeTransform(wrist,obj:K2_GetComponentRotation(),engine_vec(1,1,1))
    local statics=uevr.api:find_uobject('Class /Script/Engine.GameplayStatics'):get_class_default_object()
    if torch then pickup.torch_stage('spawn_held') end
    local actor=assert(statics:BeginDeferredActorSpawnFromClass(pawn,visual,tr,1,nil),'Не создана модель')
    h.menu_visual=actor
    rig.actors[actor]=true
    if torch then pickup.torch_stage('finish_held_spawn') end
    statics:FinishSpawningActor(actor,tr)
    if torch then pickup.torch_stage('attach_held') end
    actor:SetActorEnableCollision(false);actor:SetActorHiddenInGame(false)
    local strings=uevr.api:find_uobject('Class /Script/Engine.KismetStringLibrary'):get_class_default_object()
    local anchor=assert(rig.anchors[obj])
    actor:K2_AttachToComponent(anchor,strings:Conv_StringToName('None'),1,1,1,false)
    assert(actor.RootComponent.AttachParent==anchor,'Модель не закрепилась на кисти')
    actor:SetActorScale3D(engine_vec(1,1,1))
    pcall(function()
        local meshes={}
        local kind=uevr.api:find_uobject('Class /Script/Engine.StaticMeshComponent')
        for _,component in ipairs(actor:K2_GetComponentsByClass(kind) or {}) do
            if live(component.StaticMesh) then
                meshes[#meshes+1]={asset=component.StaticMesh:get_full_name(),scale=diagnostic_vec(component:K2_GetComponentScale()),extent=diagnostic_vec(component.StaticMesh:GetBounds().BoxExtent)}
            end
        end
        json.dump_file('gothic_vr_wheel_item_size.json',{version='0.3.297',id=id,slot=nearest,actor=actor:get_full_name(),meshes=meshes},0)
    end)
    if id=='ItMi_Lute' then
        pickup.hold_lute(pawn,h,actor,obj,driver,km)
        return
    end
    if torch then
        pickup.torch_stage('fit_held')
        pickup.torch(actor,true)
        if not pickup.apply_item_grip(actor,obj,driver,side) then
            pcall(pickup.orient_torch,actor,obj,driver)
            pickup.try_fit(actor,obj,driver,side,false)
        end
        pickup.torch_stage('held_ready')
        return
    end
    pickup.try_fit(actor,obj,driver,side,id:find('Potion',1,true)~=nil)
    pickup.apply_item_grip(actor,obj,driver,side,id,'inventory')
    if id:match('^ItMi_Joint') then pcall(pickup.smoke,actor,false) end
end
function pickup.fit_colony_map(paper,obj,driver,pawn)
    local km=uevr.api:find_uobject('Class /Script/Engine.KismetMathLibrary'):get_class_default_object()
    state.item_grip_l=Core.colony_map_fingers
    curl_fingers(obj,driver,driver.source,'l')
    local function joint(name) return diagnostic_vec(obj:GetSocketLocation(name)) end
    local wrist,index,pinky=joint(driver.wrist),joint(driver.palm_index),joint(driver.palm_pinky)
    local knuckles={x=(index.x+pinky.x)*.5,y=(index.y+pinky.y)*.5,z=(index.z+pinky.z)*.5}
    local arm=pickup.l.forearm
    local along=arm and arm.active and arm.obj==obj and state.ticks-arm.tick<=1 and Core.relative(arm.b,arm.a)
    local north=assert(Core.surface_normal(along,Core.relative(knuckles,wrist)),'Не определена ось кисти для карты')
    -- The printed half of UV0 is on +Z. Its east is mesh +X, south is +Y.
    -- Lay the north edge away along the arm. Near vertical use the viewer's right
    -- to resolve roll. Only fit once; later hand rolls carry the entire sheet.
    local view=live(stable_body.tracker) and stable_body.tracker:K2_GetComponentRotation() or pawn:K2_GetActorRotation()
    local yaw=math.rad(view.Yaw)
    local horizontal=math.sqrt(north.x*north.x+north.y*north.y)
    local bias=math.max(0,1-horizontal/.4)
    local ex,ey=-north.y-bias*math.sin(yaw),north.x+bias*math.cos(yaw)
    local d=ex*north.x+ey*north.y
    local east=Core.surface_normal({x=ex-d*north.x,y=ey-d*north.y,z=-d*north.z},
        {x=-math.sin(yaw),y=math.cos(yaw),z=0})
    -- Tip the far edge away from the printed face around the held edge.
    local c,s=math.cos(math.rad(10)),math.sin(math.rad(10))
    local nx,ny,nz=north.y*east.z-north.z*east.y,north.z*east.x-north.x*east.z,north.x*east.y-north.y*east.x
    local rotation=km:MakeRotFromXY(engine_vec(east.x,east.y,east.z),
        engine_vec(-north.x*c+nx*s,-north.y*c+ny*s,-north.z*c+nz*s))
    local thumb=joint(assert(bone_named(obj,'thumb_03_l')))
    local finger=joint(assert(bone_named(obj,'index_03_l')))
    local pinch=engine_vec((thumb.x+finger.x)*.5,(thumb.y+finger.y)*.5,(thumb.z+finger.z)*.5)
    local transform=km:MakeTransform(pinch,rotation,engine_vec(2,2,2))
    -- Inset from the mesh's curved lower-left edge (asset coordinates in cm).
    local edge=km:TransformLocation(transform,engine_vec(-13.5,7.59,.80))
    local origin=engine_vec(2*pinch.X-edge.X,2*pinch.Y-edge.Y,2*pinch.Z-edge.Z)
    local hit=StructObject.new(uevr.api:find_uobject('ScriptStruct /Script/Engine.HitResult'))
    paper:K2_SetWorldTransform(km:MakeTransform(origin,rotation,engine_vec(2,2,2)),false,hit,true)
end
function pickup.open_colony_map(pawn)
    local h,obj,driver=pickup.l,rig.clone,rig.hand_driver
    if not live(obj) or not driver or not driver.wrist or not driver.palm_index or not driver.palm_pinky or
        not live(rig.anchors[obj]) or h.colony_map or h.actor or h.menu_visual or h.npc or h.purse or h.climb or
        h.self_grab or rig.support_hold or state.bow_active or (state.native_hands and not state.seated) or dialogue_input.active then
        pickup.status='Для карты нужна свободная левая рука';return
    end
    wheel.close(true)
    local map={pawn=pawn,grip_down=state.grip_l==true,right_down=state.grip_r==true,rt_down=state.control_rt==true,started=os.clock()}
    h.colony_map=map
    local ok,err=pcall(function()
        local mesh=assert(pickup.ember_asset('StaticMesh','/Game/Assets/Items/Writing/SM_ItWr_Read_Map_Anim_World.SM_ItWr_Read_Map_Anim_World'))
        local paper=new_visual(pawn,'StaticMeshComponent',mesh,0,true,obj:GetSocketLocation(driver.wrist))
        map.paper=paper
        assert(paper:K2_AttachToComponent(rig.anchors[obj],'None',1,1,1,false))
        pickup.fit_colony_map(paper,obj,driver,pawn)
        paper:SetHiddenInGame(false,false);paper:SetVisibility(true,false)
    end)
    if not ok then pickup.clear_menu(h);pickup.status=tostring(err) end
    pcall(json.dump_file,'gothic_vr_colony_map.json',{stage=ok and 'paper_held' or 'error',error=not ok and tostring(err) or nil},0)
end
function pickup.paper_error(err)
    local message=tostring(err)
    return debug and debug.traceback and debug.traceback(message,2) or message
end
function pickup.update_colony_map()
    local h=pickup.l
    local map=h.colony_map
    if not map then return end
    local pressed=state.grip_l and not map.grip_down
    local mark=state.grip_r and not map.right_down
    map.grip_down=state.grip_l==true;map.right_down=state.grip_r==true
    if pressed or not cfg.enabled or state.loading or state.death_menu or (state.native_hands and not state.seated) or dialogue_input.active
        or (state.session_pawn and state.session_pawn~=map.pawn)
        or menu_pointer.widget_menu or Core.at_station(state) or not live(map.paper) then pickup.clear_menu(h);return end
    local now=os.clock()
    if now<(map.retry_at or 0) then return end
    if not map.ink then
        local ok,err=xpcall(function()
            local bridge=pickup.inventory_bridge()
            pickup.paper_ink.open(map,pickup.ember_asset,function(hero,def)return bridge:CountVRItem(hero,def) end)
        end,pickup.paper_error)
        if not ok then
            -- Release a partially initialized renderer before its next attempt.
            local ink=map.ink
            pickup.close_colony_ink(map);map.retry_at=now+5
            if map.last_error~=tostring(err) then
                map.last_error=tostring(err)
                pcall(json.dump_file,'gothic_vr_colony_map.json',{stage='paper_fallback',error=map.last_error,
                    operation=ink and ink.operation,line=ink and ink.line},0)
            end
            return
        end
    end
    local ok,result=xpcall(pickup.paper_ink.update,pickup.paper_error,map,now)
    if not ok then
        map.retry_at=now+2
        if map.last_error~=tostring(result) then
            map.last_error=tostring(result)
            pcall(json.dump_file,'gothic_vr_colony_map.json',{stage='print_retry',error=map.last_error,sheet=map.ink.id,
                operation=map.ink.operation,line=map.ink.line,widget_error=map.ink.widget_failure},0)
        end
        return
    end
    if result then
        map.printed=result.stage=='printed' or result.stage=='canvas_print';map.last_error=nil;map.wait_stage=result.stage
        pcall(json.dump_file,'gothic_vr_colony_map.json',result,0)
    elseif not map.printed and now-map.started>=1 then
        local stage=map.ink.sheet and 'waiting_render_target' or 'waiting_texture'
        if map.wait_stage~=stage then
            map.wait_stage=stage
            pcall(json.dump_file,'gothic_vr_colony_map.json',{stage=stage,sheet=map.ink.id,source=map.ink.source},0)
        end
    end
    local right=rig.right_driver
    if map.printed and right and live(right.obj) and pickup.paper_ink.pencil then
        local free=not (pickup.r.actor or pickup.r.menu_visual or pickup.r.npc or pickup.r.purse or pickup.r.climb or state.melee_drawn or state.magic_ready)
        local ok,err=pcall(pickup.paper_ink.pencil,map,right,free,now)
        state.pencil_pose=ok and free and map.pen_on and map.ink and map.ink.pen_visible or nil
        if not ok and map.pen_error~=tostring(err) then
            map.pen_error=tostring(err);pcall(json.dump_file,'gothic_vr_pencil.json',{error=map.pen_error},0)
        end
    end
    if map.printed and not map.pen_on and mark and right and live(right.obj) then
        local tip=bone_named(right.obj,'index_03_r')
        if tip then
            local placed,added=pcall(pickup.paper_ink.mark,map,right.obj:GetSocketLocation(tip))
            if placed and added then pickup.r.down=true;pickup.r.grip_start=nil end
        end
    end
end
function pickup.menu_step(pawn,h,side,driver,obj,down,pressed)
    local inv=pawn:GetInventory()
    if not h.menu_def then
        if not wheel.open or not pressed then return false end
        local function trace(stage,slot,detail)
            json.dump_file('gothic_vr_wheel_grip.json',{version='0.3.297',hand=side,stage=stage,slot=slot,detail=detail},4)
        end
        trace('grip')
        if not live(wheel.tracker) or wheel.tracker~=stable_body.tracker then wheel.close();return true end
        local pos=wheel.hand_point(obj,driver.wrist)
        local nearest=wheel.target(pos,10)
        if not nearest then trace('miss');return true end
        if nearest==11 then pickup.open_colony_map(pawn);return true end
        wheel.slot=nearest
        trace('selected',nearest,wheel.icons and wheel.icons[nearest])
        local id=wheel.ids and wheel.ids[wheel.slot]
        if not id or not id:match('^It%w+_') then pickup.status='В этой ячейке нет переносимого предмета';return true end
        local cls=(wheel.classes and wheel.classes[nearest]) or uevr.api:find_uobject('ASClass /Script/Angelscript.'..id) or uevr.api:find_uobject('Class /Script/Angelscript.'..id)
        assert(cls,'Нет определения предмета '..id)
        local selection_side=side
        if id=='ItMi_Lute' then
            h,side,driver,obj=pickup.l,'l',rig.hand_driver,rig.clone
            if not driver or not driver.palm_index or not driver.palm_pinky or not live(obj) or h.actor or h.menu_visual or
               h.purse or h.npc or h.climb or h.self_grab or state.melee_drawn or state.bow_active then
                pickup.status='Для лютни нужна свободная левая рука';return true
            end
            local slot=wheel.native_entries(pawn)[nearest]
            if not slot or slot.id~=id then pickup.status='Лютни больше нет в этой ячейке';return true end
        elseif wheel.is_weapon(id,cls) then
            local context=Core.social_hands(state,menu_pointer,dialogue_input.active)
            if context then
                pickup.status='Доставание оружия доступно после взаимодействия';return true
            end
            local equipped=wheel.draw_weapon(pawn,nearest,id)
            pickup.status=equipped and ('Оружие: '..id) or ('Игра отклонила доставание '..id)
            return true
        end
        local torch=id=='ItMw_1H_Torch'
        if torch then
            local bridge=pickup.inventory_bridge()
            local kind=nearest==1 and 3 or nearest==2 and 4 or 5
            -- GetSlotItem only returns the definition for a positive native stack.
            if bridge:GetSlotItem(pawn,kind,math.max(0,nearest-3))~=cls then
                trace('torch_slot_changed',nearest,id)
                wheel.refresh_at=0
                pickup.status='Факела больше нет в этой ячейке'
                return true
            end
        else wheel.close(true) end
        local edible=pickup.consumable_data().items[id]~=nil
        if id=='ItMi_Lute' then
            local ok,err=pcall(pickup.attach_menu_visual,pawn,h,side,driver,obj,id,cls,nearest)
            if not ok then pickup.clear_menu(h);trace('lute_error',nearest,tostring(err));pickup.status=tostring(err);return true end
            h.lute.wait_grip=selection_side=='r' and not state.grip_l
        elseif torch then
            local ok,err=pcall(pickup.attach_menu_visual,pawn,h,side,driver,obj,id,cls,nearest)
            if not ok then
                pickup.clear_menu(h)
                pickup.torch_classes=nil
                trace('torch_attach_error',nearest,tostring(err))
                pickup.status=tostring(err)
                return true
            end
            wheel.close(true)
        else pickup.attach_menu_visual(pawn,h,side,driver,obj,id,cls,nearest) end
        trace('attached',nearest,id)
        h.magic_equipped=nil;h.magic_attempted=nil;h.menu_id=id;h.menu_def=cls;h.menu_origin=nearest;h.consume_rearm=false;h.menu_edible=edible;h.throw_motion=nil;h.mouth_ready=false
        return true
    end
    local def=h.menu_def
    if h.lute and h.lute.wait_grip then
        if down then h.lute.wait_grip=false else down=true end
    end
    local social=Core.social_hands(state,menu_pointer,dialogue_input.active)
    if h.consumption then
        pickup.step_consumption(pawn,h,(down or h.consumption.wheel_food) and cfg.enabled and live(h.menu_visual),driver,obj)
        return true
    end
    if not down or not cfg.enabled or not live(h.menu_visual) then
        if not down and cfg.enabled and live(h.menu_visual) and not pickup.at_shoulder(obj,driver,side) then
            local item=def:get_full_name()
            local torch=h.menu_id and h.menu_id:lower()=='itmw_1h_torch'
            if torch then pickup.torch_stage('resolve_drop_class') end
            local world=torch and pickup.torch_class(pawn,h.menu_id,def:get_class_default_object(),true)
                or pickup.menu_class(h.menu_id,def:get_class_default_object(),true)
            local statics=uevr.api:find_uobject('Class /Script/Engine.GameplayStatics'):get_class_default_object()
            local tr=h.menu_visual.RootComponent:K2_GetComponentToWorld()
            local actor=assert(statics:BeginDeferredActorSpawnFromClass(pawn,world,tr,1,nil))
            rig.actors[actor]=true
            local was_lit=false
            if torch then
                was_lit=pickup.transfer_torch_flame(h.menu_visual,actor)
            end
            if torch then pickup.torch_stage('finish_world_spawn') end
            statics:FinishSpawningActor(actor,tr)
            local counts={};local chosen=nil
            local ok,removed=pcall(function()
                assert(actor:get_class():find_function('SetDrop'))
                -- EInventorySlotKind: None=0, Weapons=1, Equipment=2, Quickslots=3,
                -- BasicInventory=4, BasicInventoryAndPouch=5. Debit only one confirmed stack.
                local actual=actor:GetItemDefinition()
                local kinds={def}
                if live(actual) and actual:get_class()~=def then kinds[#kinds+1]=actual:get_class() end
                for _,kind in ipairs(kinds) do
                    for _,slot in ipairs({4,5,1,2,3}) do
                        local count=inv:CountItemsOfClass(kind,slot)
                        counts[#counts+1]={class=kind:get_full_name(),slot=slot,count=count}
                        if count>0 then
                            chosen=slot
                            return inv:RemoveItemOfClass(kind,1,slot)
                        end
                    end
                end
                return 0
            end)
            rig.actors[actor]=nil
            local launch
            if ok and removed==1 then
                actor:SetActorHiddenInGame(false);actor:SetActorEnableCollision(true)
                launch=select(2,pickup.drop_item(actor,h.throw_motion and h.throw_motion.velocity))
                if torch then
                    pickup.torch(actor,false,was_lit)
                    pickup.torch_stage('released')
                    pickup.torch_waiting_for_wheel=true
                end
            else actor:K2_DestroyActor() end
            pcall(json.dump_file,'gothic_vr_throw.json',{version='0.3.359',item=item,removed=removed,counts=counts,slot=chosen,launch=launch,reading=h.throw_motion and h.throw_motion.reading},4)
        end
        pickup.clear_menu(h)
        return true
    end
    if (social and not (social=='furniture' and state.seated)) or not driver or not driver.wrist or not live(obj) or not live(stable_body.tracker) then return true end
    local head=diagnostic_vec(stable_body.tracker:K2_GetComponentLocation())
    local wrist=diagnostic_vec(obj:GetSocketLocation(driver.wrist))
    if not h.menu_edible then return true end
    head.z=head.z-9
    local distance=Core.distance(head,wrist)
    local near,away=Core.mouth_zone(distance,h.menu_id)
    if away then h.mouth_ready=true;h.consume_rearm=false end
    if near and h.mouth_ready then
        h.mouth_ready=false
        pickup.begin_consumption(pawn,h,true)
    end
    return true
end
pickup.settling={}
function pickup.settle(force)
    for actor,tick in pairs(pickup.settling) do
        if force or state.ticks-tick>=2 then
            pickup.settling[actor]=nil
            if live(actor) and actor~=pickup.l.actor and actor~=pickup.r.actor and not actor.bHidden and not pickup.is_pouch(actor) then
                pcall(function() actor:SetDrop(0,false,engine_vec(0,0,0)) end)
            end
        end
    end
end

-- Short capsules follow the animated limbs. Only replace the broad character
-- capsule when this mesh has a recognised skeleton.
pickup.segments={{'pelvis','spine_03',16},{'neck_01','head',8}}
for _,suffix in ipairs({'_l','_r'}) do
    for _,part in ipairs({{'upperarm','lowerarm',5},{'lowerarm','hand',4},{'thigh','calf',7},{'calf','foot',5}}) do
        table.insert(pickup.segments,{part[1]..suffix,part[2]..suffix,part[3]})
    end
end
-- Use the engine's world actor iterator. UEVR's object list also contains
-- actors that have left the level but are still waiting for garbage collection.
function pickup.world_actors(pawn,cls)
    local actors={}
    if not live(cls) then return actors end
    if not live(pickup.actor_statics) then
        local lib=uevr.api:find_uobject('Class /Script/Engine.GameplayStatics')
        if not live(lib) then return actors end
        pickup.actor_statics=lib:get_class_default_object()
    end
    if live(pickup.actor_statics) then pickup.actor_statics:GetAllActorsOfClass(pawn,cls,actors) end
    return actors.result or actors
end

function pickup.near_bodies(pawn)
    local cache=pickup.body_cache
    local level=live(pawn) and pawn:get_outer()
    local world=live(level) and level:get_outer()
    if not live(world) then pickup.body_cache=nil;return {} end
    if cache and cache.pawn==pawn and cache.world==world and state.ticks-cache.tick<12 then
        if cache.checked~=state.ticks then
            for i=#cache.list,1,-1 do
                local body=cache.list[i]
                if not live(body.actor) or not live(body.actor.RootComponent) or not live(body.mesh)
                    or body.actor.Mesh~=body.mesh or body.actor.bHidden then table.remove(cache.list,i) end
            end
            cache.checked=state.ticks
        end
        return cache.list
    end
    local list={}
    -- Skeleton membership belongs to the asset; animated socket positions and
    -- gameplay state belong to each actor. Retain only assets seen in this world.
    local previous=cache and cache.world==world and cache.topology or {}
    local topology={}
    local center=diagnostic_vec(pawn:K2_GetActorLocation())
    local cls=uevr.api:find_uobject('Class /Script/G1R.GothicCharacter')
    if not live(pickup.body_bounds_lib) then
        local lib=uevr.api:find_uobject('Class /Script/Engine.KismetSystemLibrary')
        pickup.body_bounds_lib=live(lib) and lib:get_class_default_object()
    end
    for _,actor in ipairs(pickup.world_actors(pawn,cls)) do
        if live(actor) and actor~=pawn and not actor.bHidden and live(actor.RootComponent) then
            local mesh=actor.Mesh
            -- Ragdolls and large creatures can extend away from their root;
            -- preserve contacts inside their bounds without reading distant bones.
            local near=live(mesh) and Core.distance(center,diagnostic_vec(actor:K2_GetActorLocation()))<450
            if not near and live(mesh) and live(pickup.body_bounds_lib) then
                local o,e={},{}
                pickup.body_bounds_lib:GetComponentBounds(mesh,o,e,{})
                local c,extent=diagnostic_vec(o.result or o),diagnostic_vec(e.result or e)
                near=math.abs(center.x-c.x)<=extent.x+300 and math.abs(center.y-c.y)<=extent.y+300
                    and math.abs(center.z-c.z)<=extent.z+300
            end
            if near then
                local asset=mesh.SkeletalMesh
                local skeleton=asset and (topology[asset] or previous[asset])
                local count=mesh:GetNumBones()
                if skeleton and (skeleton.count~=count or (skeleton.review and state.ticks>=skeleton.review)) then skeleton=nil end
                if not skeleton then
                    if count>0 then
                        local pelvis=mesh:GetBoneIndex('pelvis')>=0
                        skeleton={count=count,center=pelvis and 'pelvis' or mesh:GetBoneName(math.min(1,count-1)):to_string(),
                            nonhuman=not (pelvis and mesh:GetBoneIndex('hand_l')>=0 and mesh:GetBoneIndex('hand_r')>=0)}
                        -- Orcs and goblins can use humanoid joint names while
                        -- their visible body still needs the creature PhysicsAsset trace.
                        skeleton.creature_blade=not skeleton.nonhuman and live(pickup.runtime) and
                            pickup.runtime:UsesCreatureBladeCollision(actor)
                    end
                end
                if asset and skeleton then topology[asset]=skeleton end
                local loose=skeleton and live(pickup.runtime) and pickup.runtime:UsesLooseBodyCollision(actor)
                local nearby=skeleton and Core.distance(center,diagnostic_vec(mesh:GetSocketLocation(skeleton.center)))<300
                if skeleton and (skeleton.nonhuman or loose) and not nearby then
                    local broad={actor=actor}
                    nearby=pickup.animal_sweep_bounds(broad,center,center,240)
                end
                if nearby then
                    if not skeleton.parts then
                        skeleton.parts={}
                        local bones={}
                        local function has_bone(name)
                            if bones[name]==nil then bones[name]=mesh:GetBoneIndex(name)>=0 end
                            return bones[name]
                        end
                        for _,part in ipairs(pickup.segments) do
                            if has_bone(part[1]) and has_bone(part[2]) then skeleton.parts[#skeleton.parts+1]=part end
                        end
                        -- Streaming can expose the final bone count before every
                        -- name is queryable. Revisit incomplete topologies sparingly.
                        if #skeleton.parts<#pickup.segments then skeleton.review=state.ticks+120 end
                    end
                    list[#list+1]={actor=actor,mesh=mesh,parts=skeleton.parts,nonhuman=skeleton.nonhuman,
                        creature_blade=skeleton.creature_blade,
                        loose=loose,
                        recovering=state.melee_drawn and not loose and not skeleton.nonhuman and live(pickup.runtime)
                            and pickup.runtime:IsVRRecoveringForBlade(actor),
                        interaction=live(pickup.runtime) and pickup.runtime:IsInteractionContact(actor),corpse=live(pickup.runtime) and pickup.runtime:IsCorpse(actor) or false}
                end
            end
        end
    end
    pickup.body_cache={pawn=pawn,world=world,topology=topology,list=list,tick=state.ticks,checked=state.ticks}
    return list
end
function pickup.body_socket(body,name)
    if body.socket_tick~=state.ticks then body.socket_tick=state.ticks;body.sockets={} end
    local value=body.sockets[name]
    if not value then value=diagnostic_vec(body.mesh:GetSocketLocation(name));body.sockets[name]=value end
    return value
end
-- The same moving skeleton is tested by both hands and several blade samples.
-- Its expanded world-space envelope only rejects queries outside every bone capsule.
function pickup.body_in_sweep(body,last,goal,radius)
    if #body.parts==0 then return true end
    -- A single query already visits the skeleton. Build a box only if reused.
    if body.sweep_first_tick~=state.ticks then
        body.sweep_first_tick=state.ticks
        return true
    end
    local box=body.sweep_bounds
    if not box or box.tick~=state.ticks or box.parts~=body.parts then
        box=box or {}
        local minx,miny,minz=math.huge,math.huge,math.huge
        local maxx,maxy,maxz=-math.huge,-math.huge,-math.huge
        for _,part in ipairs(body.parts) do
            local a,b=pickup.body_socket(body,part[1]),pickup.body_socket(body,part[2])
            local pad=part[3]+5
            minx=math.min(minx,math.min(a.x,b.x)-pad);maxx=math.max(maxx,math.max(a.x,b.x)+pad)
            miny=math.min(miny,math.min(a.y,b.y)-pad);maxy=math.max(maxy,math.max(a.y,b.y)+pad)
            minz=math.min(minz,math.min(a.z,b.z)-pad);maxz=math.max(maxz,math.max(a.z,b.z)+pad)
        end
        box.minx,box.miny,box.minz=minx,miny,minz
        box.maxx,box.maxy,box.maxz=maxx,maxy,maxz
        box.tick,box.parts=state.ticks,body.parts
        body.sweep_bounds=box
    end
    return math.max(last.x,goal.x)+radius>=box.minx and math.min(last.x,goal.x)-radius<=box.maxx
        and math.max(last.y,goal.y)+radius>=box.miny and math.min(last.y,goal.y)-radius<=box.maxy
        and math.max(last.z,goal.z)+radius>=box.minz and math.min(last.z,goal.z)-radius<=box.maxz
end
-- Full actor bounds are a rejection test only. A tail, horn or wing can lie
-- outside every shared humanoid bone without registering a torso contact.
function pickup.animal_sweep_bounds(body,a,b,r)
    if body.animal_bounds_tick~=state.ticks then
        local origin,extent={},{}
        body.actor:GetActorBounds(false,origin,extent,false)
        body.animal_center=diagnostic_vec(origin.result or origin)
        body.animal_extent=diagnostic_vec(extent.result or extent)
        body.animal_bounds_tick=state.ticks
    end
    local c,e=body.animal_center,body.animal_extent
    if e.x+e.y+e.z<=1 then return true end
    return math.max(a.x,b.x)+r>=c.x-e.x and math.min(a.x,b.x)-r<=c.x+e.x
       and math.max(a.y,b.y)+r>=c.y-e.y and math.min(a.y,b.y)-r<=c.y+e.y
       and math.max(a.z,b.z)+r>=c.z-e.z and math.min(a.z,b.z)-r<=c.z+e.z
end
function pickup.body_hit(bodies,last,goal,limit,radius,hand_contact,weapon_damage,grip_probe,held_target)
    radius=radius or 2
    local earliest,contact
    for _,body in ipairs(bodies) do
        local animal_weapon=(body.nonhuman and (weapon_damage or hand_contact)) or (body.creature_blade and weapon_damage)
        -- A recovering mesh may stop answering complex traces while its simple
        -- PhysicsAsset bodies keep moving with the animation.
        local recovering_weapon=weapon_damage and (body.loose or body.recovering)
        local use_bounds=recovering_weapon or animal_weapon or (hand_contact and (body.loose or grip_probe)) or
            (weapon_damage and body.actor==held_target)
        if live(body.actor) and live(body.mesh) and ((use_bounds and pickup.animal_sweep_bounds(body,last,goal,radius+1))
            or (not use_bounds and pickup.body_in_sweep(body,last,goal,radius))) then
            local coarse,coarse_n,coarse_bone
            for _,part in ipairs(body.parts) do
                local a=pickup.body_socket(body,part[1]);local b=pickup.body_socket(body,part[2])
                -- Small bone volumes are a broad phase; the animated mesh decides contact.
                local t,n,u=Core.capsule_sweep(last,goal,a,b,part[3]+radius+5,limit)
                if t and (not coarse or t<coarse) then coarse=t;coarse_n=n;coarse_bone=u>.5 and part[2] or part[1] end
            end
            if use_bounds or coarse or #body.parts==0 then
                local exact,resolved=false,false
                -- Frozen corpses can retain QueryAndPhysics while their trace
                -- geometry no longer answers. Query the ragdoll's simple bodies,
                -- then use tight bone volumes on a corpse miss to request wake.
                -- A precise miss on a live NPC remains a miss.
                if not body.trace_error then
                    local ok,err=pcall(function()
                        if body.trace_supported==nil then
                            body.trace_supported=body.mesh:get_class():find_function('K2_SphereTraceComponent')~=nil
                        end
                        if not body.trace_supported then return end
                        local hit=StructObject.new(uevr.api:find_uobject('ScriptStruct /Script/Engine.HitResult'))
                        local location,normal,bone=engine_vec(0,0,0),engine_vec(0,0,0),{}
                        local to=engine_vec(last.x+(goal.x-last.x)*limit,last.y+(goal.y-last.y)*limit,last.z+(goal.z-last.z)*limit)
                        local complex=not body.corpse
                        local found=body.mesh:K2_SphereTraceComponent(engine_vec(last.x,last.y,last.z),to,radius+1.0,complex,false,false,location,normal,bone,hit)
                        if not found and complex and use_bounds then
                            complex=false
                            found=body.mesh:K2_SphereTraceComponent(engine_vec(last.x,last.y,last.z),to,radius+1.0,false,false,false,location,normal,bone,hit)
                            pickup.body_mesh_queries=(pickup.body_mesh_queries or 0)+1
                        end
                        exact=true
                        pickup.body_mesh_queries=(pickup.body_mesh_queries or 0)+1
                        local when=found and hit.Time*limit
                        local n=found and Core.surface_normal(diagnostic_vec(hit.ImpactNormal or hit.Normal),diagnostic_vec(hit.Normal))
                        if found and not n then n=Core.surface_normal(coarse_n) end
                        if found and (hit.bStartPenetrating or hit.Time<.001) and coarse_n then
                            -- Initial overlap can report the sweep origin as ImpactPoint,
                            -- with a zero normal. Recover from outside this bone region.
                            local outward=Core.surface_normal(coarse_n,n)
                            if outward then
                                local probe=StructObject.new(uevr.api:find_uobject('ScriptStruct /Script/Engine.HitResult'))
                                local start=engine_vec(last.x+outward.x*45,last.y+outward.y*45,last.z+outward.z*45)
                                local recovered=body.mesh:K2_SphereTraceComponent(start,to,radius+1.0,complex,false,false,location,normal,bone,probe)
                                pickup.body_mesh_queries=pickup.body_mesh_queries+1
                                if recovered and not probe.bStartPenetrating then
                                    hit=probe;n=Core.surface_normal(diagnostic_vec(hit.ImpactNormal or hit.Normal),outward)
                                end
                            end
                        end
                        resolved=found and n~=nil
                        if resolved and (not earliest or when<earliest) then
                            earliest=when
                            local bone_name=hit.BoneName
                            if not bone_name or bone_name:to_string()=='None' then
                                bone_name=grip_probe and 'None' or coarse_bone or (body.nonhuman and hand_contact and 'None' or 'pelvis')
                            end
                            contact={actor=body.actor,mesh=body.mesh,bone=bone_name,normal=n,point=diagnostic_vec(hit.ImpactPoint),hit=hit,exact=true,body=body,corpse=body.corpse}
                            pickup.body_mesh_hits=(pickup.body_mesh_hits or 0)+1
                        end
                    end)
                    if not ok then
                        body.trace_error=tostring(err)
                        pcall(json.dump_file,'gothic_vr_body_collision_error.json',{version='0.3.297',error=tostring(err)},0)
                    end
                end
                if not exact or ((body.corpse or (hand_contact and body.interaction) or (weapon_damage and coarse==0)) and not resolved) then
                    -- Compatibility fallback follows bones, never the movement capsule.
                    for _,part in ipairs(body.parts) do
                        local a=pickup.body_socket(body,part[1]);local b=pickup.body_socket(body,part[2])
                        local t,n,u=Core.capsule_sweep(last,goal,a,b,part[3]+radius,limit)
                        if t and (not earliest or t<earliest) then
                            earliest=t
                            contact={actor=body.actor,mesh=body.mesh,bone=u>.5 and part[2] or part[1],normal=n,point={x=last.x+(goal.x-last.x)*t-n.x*radius,y=last.y+(goal.y-last.y)*t-n.y*radius,z=last.z+(goal.z-last.z)*t-n.z*radius},body=body,corpse=body.corpse}
                            if body.corpse then pickup.corpse_proxy_hits=(pickup.corpse_proxy_hits or 0)+1 end
                        end
                    end
                end
            end
        end
    end
    if contact and (not pickup.body_report_tick or state.ticks-pickup.body_report_tick>180) then
        pickup.body_report_tick=state.ticks
        pcall(json.dump_file,'gothic_vr_body_collision.json',{version='0.3.297',actor=contact.actor:get_full_name(),exact=contact.exact or false,
            point=contact.point,from=last,to=goal,time=earliest,radius=radius,queries=pickup.body_mesh_queries,hits=pickup.body_mesh_hits,corpse=contact.corpse,corpse_proxy_hits=pickup.corpse_proxy_hits},0)
    end
    return contact,earliest
end
function pickup.held_torch(side)
    local h=pickup[side]
    if h.menu_visual and (h.menu_id or ''):lower():find('itmw_1h_torch',1,true) and live(h.menu_visual) then return h.menu_visual end
    if h.actor~=h.torch_checked then
        h.torch_checked=h.actor
        h.world_torch=live(h.actor) and h.actor:get_full_name():lower():find('itmw_1h_torch',1,true)~=nil
    end
    if h.world_torch and h.attached and live(h.actor) then return h.actor end
    if rig.equipped_torch and side==(cfg.weapon_left and 'l' or 'r') and live(rig.weapon) then return rig.equipped_torch,rig.weapon end
end

-- Sweep three stations along the rigid shaft. The trace normal removes only
-- inward travel, so lateral movement and lifting off need no separate mode.
function Core.resolve_torch(c,base,tip,hero,dt,trace)
    local shift={x=0,y=0,z=0}
    local function add(a,b,k) return {x=a.x+b.x*k,y=a.y+b.y*k,z=a.z+b.z*k} end
    local function mix(a,b,k) return add(a,Core.relative(b,a),k) end
    local valid=c.raw_tip and dt>.001 and dt<.12 and Core.distance(c.hero,hero)<45 and
        Core.distance(c.raw_tip,tip)<75 and Core.distance(c.raw_base,base)<75
    local hit_actor,impact,velocity
    if valid then
        local movement=Core.relative(hero,c.hero)
        for _,station in ipairs({1,.5,.05}) do
            local from=mix(c.base,c.tip,station)
            local raw=mix(base,tip,station)
            local goal=add(raw,shift,1)
            if Core.distance(from,goal)>.035 then
                local t,n,npc=trace(from,goal)
                if t and n then
                    local d=Core.relative(goal,from)
                    local inward=-(d.x*n.x+d.y*n.y+d.z*n.z)
                    if inward>.001 then
                        shift=add(shift,n,inward*(1-math.max(0,math.min(1,t)))+.08)
                        if npc and not npc.corpse then
                            hit_actor=npc.actor
                            local previous=mix(c.raw_base,c.raw_tip,station)
                            local v=Core.relative(Core.relative(raw,previous),movement)
                            local speed=-(v.x*n.x+v.y*n.y+v.z*n.z)/dt
                            if c.contact~=npc.actor and speed>=210 and speed>(impact and impact.speed or 0) then
                                impact={actor=npc.actor,point=npc.point,speed=speed}
                                velocity={x=v.x/dt,y=v.y/dt,z=v.z/dt}
                            end
                        end
                    end
                end
            end
        end
    end
    if not valid then c.contact=nil;c.clear=0
    elseif hit_actor then c.contact=impact and impact.actor or hit_actor;c.clear=0
    else
        c.clear=(c.clear or 0)+dt
        if c.clear>.09 then c.contact=nil end
    end
    c.raw_base,c.raw_tip,c.hero=base,tip,hero
    c.base,c.tip=add(base,shift,1),add(tip,shift,1)
    return shift,impact,velocity
end

function pickup.torch_physics(pawn,side,dt,damage_enabled,hand)
    local h=pickup[side]
    h.torch_phase='held_actor'
    local actor,visual=pickup.held_torch(side)
    local root=live(actor) and (visual or actor.RootComponent)
    local parent=live(root) and root.AttachParent
    local c=h.torch_physics
    if c and c.root==root and live(parent) and c.parent==parent and c.applied then
        if Core.distance(c.applied,diagnostic_vec(root.RelativeLocation))<.025 then
            root:K2_SetRelativeLocation(c.original,false,c.hit,true)
        end
        c.applied=nil
    end
    if not cfg.enabled or state.native_hands or state.furniture_pawn or state.menu_active or dialogue_input.active or wheel.open or not live(parent) then
        h.torch_physics=nil
        if h.torch_touch then pickup.torch_fire_contact(pawn,side,nil,nil,false) end
        return
    end
    h.torch_phase='burning_end'
    local base,tip,lit=pickup.torch_segment(actor,visual)
    if not tip then h.torch_physics=nil;pickup.torch_fire_contact(pawn,side,nil,nil,false);return end
    base=Core.rebase_point(base,sampled_base,snapshot)
    tip=Core.rebase_point(tip,sampled_base,snapshot)
    if not c or c.actor~=actor or c.parent~=parent or c.root~=root or c.pawn~=pawn then
        c={actor=actor,parent=parent,root=root,pawn=pawn,
            sys=uevr.api:find_uobject('Class /Script/Engine.KismetSystemLibrary'):get_class_default_object(),
            km=uevr.api:find_uobject('Class /Script/Engine.KismetMathLibrary'):get_class_default_object(),
            hit=StructObject.new(uevr.api:find_uobject('ScriptStruct /Script/Engine.HitResult')),
            color=StructObject.new(uevr.api:find_uobject('ScriptStruct /Script/CoreUObject.LinearColor'))}
        h.torch_physics=c
    end
    local bodies,ignore
    local function trace(a,b)
        if not bodies then
            bodies=pickup.near_bodies(pawn) or {}
            ignore={pawn,actor}
            for owner in pairs(rig.actors) do ignore[#ignore+1]=owner end
            for _,other in ipairs({pickup.l,pickup.r}) do if live(other.actor) then ignore[#ignore+1]=other.actor end end
            for _,body in ipairs(bodies) do if live(body.actor) then ignore[#ignore+1]=body.actor end end
        end
        local found,hit=pickup.world_sweep(pawn,c.sys,engine_vec(a.x,a.y,a.z),engine_vec(b.x,b.y,b.z),2.3,ignore,c.hit,c.color)
        local limit=found and hit.Time or 1
        local touch,t=pickup.body_hit(bodies,a,b,limit,2.3,true,false)
        if touch then return t,touch.normal,touch end
        if found then return limit,Core.surface_normal(diagnostic_vec(hit.ImpactNormal),diagnostic_vec(hit.Normal)) end
    end
    h.torch_phase='mechanical_contact'
    local delta,impact,velocity=Core.resolve_torch(c,base,tip,diagnostic_vec(pawn:K2_GetActorLocation()),dt,trace)
    if math.abs(delta.x)+math.abs(delta.y)+math.abs(delta.z)>.001 then
        local before=Core.rebase_point(tip,snapshot,sampled_base)
        local after=Core.rebase_point(c.tip,snapshot,sampled_base)
        delta=Core.relative(after,before)
        local p=root.RelativeLocation
        c.original=engine_vec(p.X,p.Y,p.Z)
        local w=root:K2_GetComponentLocation()
        local tr=parent:K2_GetComponentToWorld()
        local a=c.km:InverseTransformLocation(tr,w)
        local b=c.km:InverseTransformLocation(tr,engine_vec(w.X+delta.x,w.Y+delta.y,w.Z+delta.z))
        local v=engine_vec(p.X+b.X-a.X,p.Y+b.Y-a.Y,p.Z+b.Z-a.Z)
        root:K2_SetRelativeLocation(v,false,c.hit,true)
        c.applied=diagnostic_vec(v)
        -- Held visuals and hands have independent tracked anchors. The arm IK
        -- samples this constrained wrist later in the same tick. contact_hand
        -- restores the hand base at the start of the following tick.
        if live(hand) and h.contact and h.contact.obj==hand and live(rig.anchors[hand]) then
            local tr_hand=rig.anchors[hand]:K2_GetComponentToWorld()
            local old=hand:K2_GetComponentLocation()
            local local_old=c.km:InverseTransformLocation(tr_hand,old)
            local local_new=c.km:InverseTransformLocation(tr_hand,engine_vec(old.X+delta.x,old.Y+delta.y,old.Z+delta.z))
            local rel=hand.RelativeLocation
            hand:K2_SetRelativeLocation(engine_vec(rel.X+local_new.X-local_old.X,rel.Y+local_new.Y-local_old.Y,rel.Z+local_new.Z-local_old.Z),false,c.hit,true)
            h.contact.shift=true
        end
    end
    if impact and damage_enabled and live(pickup.runtime) then
        local p=impact.point
        pickup.runtime:QueueTorchHit(side=='l' and 0 or 1,impact.actor,engine_vec(p.x,p.y,p.z),engine_vec(velocity.x,velocity.y,velocity.z))
    end
    pickup.torch_fire_contact(pawn,side,actor,c.tip,lit,c.base)
end

function pickup.remember_body_surface(contact,touch)
    local km=uevr.api:find_uobject('Class /Script/Engine.KismetMathLibrary'):get_class_default_object()
    local tr=touch.mesh:GetSocketTransform(touch.bone,0)
    local p,n=touch.point,touch.normal
    contact.body_surface={actor=touch.actor,mesh=touch.mesh,bone=touch.bone,body=touch.body,
        point=diagnostic_vec(km:InverseTransformLocation(tr,engine_vec(p.x,p.y,p.z))),
        normal=diagnostic_vec(km:InverseTransformDirection(tr,engine_vec(n.x,n.y,n.z)))}
end
function pickup.recall_body_surface(contact,goal,clearance)
    local saved=contact.body_surface
    if not saved or not live(saved.actor) or not live(saved.mesh) then contact.body_surface=nil;return end
    local km=uevr.api:find_uobject('Class /Script/Engine.KismetMathLibrary'):get_class_default_object()
    local tr=saved.mesh:GetSocketTransform(saved.bone,0)
    local p,n=saved.point,saved.normal
    local point=diagnostic_vec(km:TransformLocation(tr,engine_vec(p.x,p.y,p.z)))
    local normal=Core.surface_normal(diagnostic_vec(km:TransformDirection(tr,engine_vec(n.x,n.y,n.z))))
    if not normal or not Core.retain_body_surface(goal,point,normal,clearance) then contact.body_surface=nil;return end
    return {actor=saved.actor,mesh=saved.mesh,bone=saved.bone,point=point,normal=normal,body=saved.body,corpse=saved.body and saved.body.corpse,persistent=true}
end
function pickup.body_input(side,touch,goal,velocity,grip,open_palm_push)
    local runtime=pickup.runtime
    if not live(runtime) or not touch or not live(touch.actor) then return end
    local bone=touch.bone
    if type(bone)=='string' then bone=uevr.api:find_uobject('Class /Script/Engine.KismetStringLibrary'):get_class_default_object():Conv_StringToName(bone) end
    local p=touch.point or goal
    local v=velocity or {x=0,y=0,z=0}
    local n=touch.normal or {x=0,y=0,z=1}
    runtime:SubmitBody(side=='l' and 0 or side=='r' and 1 or 2,touch.actor,bone,
        engine_vec(p.x,p.y,p.z),engine_vec(goal.x,goal.y,goal.z),engine_vec(v.x,v.y,v.z),grip==true,engine_vec(n.x,n.y,n.z),grip and touch.grip_serial or 0,open_palm_push==true)
end
function pickup.tracked_body_rotation(anchor)
    local rotation=anchor:K2_GetComponentRotation()
    if sampled_base and snapshot then
        rotation.Yaw=Core.wrap_angle(rotation.Yaw+snapshot.yaw-sampled_base.yaw)
    end
    return rotation
end
function pickup.tracked_body_goal(grab,anchor,km,fallback)
    local p=grab.controller_point
    if not p then return fallback end
    local tracked=km:TransformLocation(anchor:K2_GetComponentToWorld(),engine_vec(p.x,p.y,p.z))
    return Core.rebase_point(diagnostic_vec(tracked),sampled_base,snapshot)
end
function pickup.pull(h,goal,dt,side)
    local g=h.npc
    if not live(g.actor) then h.npc=nil;return end
    local mode=g.body and live(pickup.runtime) and pickup.runtime:VRGripDisposition(g.actor)
    if mode and (mode<0 or (g.was_downed and mode==1)) then h.npc=nil;h.npc_touch=nil;return end
    if mode==0 and g.was_downed then
        local corpse_mesh=g.actor.Mesh
        if live(corpse_mesh) and corpse_mesh~=g.mesh and corpse_mesh:DoesSocketExist(g.bone) then
            g.mesh=corpse_mesh;g.skin=nil
            if g.point then
                local km=uevr.api:find_uobject('Class /Script/Engine.KismetMathLibrary'):get_class_default_object()
                g.local_point=diagnostic_vec(km:InverseTransformLocation(corpse_mesh:GetSocketTransform(g.bone,0),
                    engine_vec(g.point.x,g.point.y,g.point.z)))
            end
        end
    end
    if not live(g.mesh) then h.npc=nil;return end
    local point=diagnostic_vec(g.mesh:GetSocketLocation(g.bone))
    local anchor={x=point.x+g.offset.x,y=point.y+g.offset.y,z=point.z+g.offset.z}
    if g.local_point then
        local km=uevr.api:find_uobject('Class /Script/Engine.KismetMathLibrary'):get_class_default_object()
        local p=g.local_point
        anchor=diagnostic_vec(km:TransformLocation(g.mesh:GetSocketTransform(g.bone,0),engine_vec(p.x,p.y,p.z)))
    end
    if g.body and live(pickup.runtime) then
        local tracked=diagnostic_vec(pickup.runtime:GetVRGripPoint(side=='l' and 0 or 1,g.actor,engine_vec(anchor.x,anchor.y,anchor.z)))
        g.physical_delta=Core.relative(tracked,anchor)
        anchor=tracked
    end
    if Core.distance(goal,anchor)>100 then h.npc=nil;return end
    if g.body and live(pickup.runtime) then
        if mode==2 then g.was_downed=true end
        if mode==1 then
            g.held_seconds=(g.held_seconds or 0)+math.max(0,dt)
            if g.held_seconds>=30 then h.npc=nil;h.npc_touch=nil;return end
        end
    end
    g.point=anchor
    pickup.body_input(side,g,goal,h.contact and h.contact.velocity,true)
end

-- A pouch is a meta-item with a dedicated belt interaction. Ordinary hand
-- pushes would move its actor and queue SetDrop, which detaches it from the NPC.
function pickup.is_pouch(actor)
    if not live(actor) then return false end
    local cls=pickup.pouch_class
    if not live(cls) then
        cls=uevr.api:find_uobject('Class /Script/G1R.PouchActor')
        pickup.pouch_class=cls
    end
    return cls~=nil and actor:is_a(cls)
end
function pickup.near_items(pawn)
    local level=live(pawn) and pawn:get_outer()
    local world=live(level) and level:get_outer()
    if not live(world) then pickup.push_cache=nil;return {} end
    local cache=pickup.push_cache
    if not cache or cache.world~=world or cache.pawn~=pawn or state.ticks-cache.tick>=20 then
        local items=uevr.api:find_uobject('Class /Script/G1R.ItemVisualWorld')
        if not items then return end
        cache={world=world,pawn=pawn,tick=state.ticks,list={}}
        pickup.push_cache=cache
        local center=diagnostic_vec(pawn:K2_GetActorLocation())
        for _,a in ipairs(pickup.world_actors(pawn,items)) do
            if live(a) and live(a.RootComponent) and not a.bHidden and Core.distance(center,diagnostic_vec(a:K2_GetActorLocation()))<250 and not pickup.is_pouch(a) then cache.list[#cache.list+1]=a end
        end
    end
    return cache.list
end
function pickup.push_near(pawn,from,to,dt,direct,only_direct,side)
    if direct and pickup.is_pouch(direct) then return end
    local delta=Core.relative(to,from)
    local len=Core.distance(to,from)
    if len<.03 then return end
    local candidates=only_direct and {direct} or pickup.near_items(pawn)
    local best,dist=nil,4
    for _,a in ipairs(candidates or {}) do
        local receiving=side and pickup.air and pickup.air.receiving(a,side,state['grip_'..side],not pickup[side].down)
        if not receiving and live(a) and not a.bHidden and not rig.actors[a] and a~=pickup.l.actor and a~=pickup.r.actor and live(a.RootComponent) and a.RootComponent.Mobility==2 then
            if a==direct then best=a;break end
            local loc=diagnostic_vec(a:K2_GetActorLocation())
            if Core.distance(to,loc)<50 then
                local c=a:GetCollisionComponent()
                if live(c) and c:GetOwner()==a and c:GetCollisionEnabled()~=0 then
                    local out={}
                    local gap=c:GetClosestPointOnCollision(engine_vec(to.x,to.y,to.z),out,'None')
                    if gap==0 and Core.distance(to,loc)>12 then gap=-1 end
                    local q=gap and gap>0 and diagnostic_vec(out.result or out) or loc
                    local toward=Core.relative(q,from)
                    if gap and gap>=0 and gap<dist and toward.x*delta.x+toward.y*delta.y+toward.z*delta.z>0 then best,dist=a,gap end
                end
            end
        end
    end
    if not best then return end
    if not pickup.pushed or pickup.pushed_tick~=state.ticks then pickup.pushed={};pickup.pushed_tick=state.ticks end
    if pickup.pushed[best] then return end
    pickup.pushed[best]=true
    local c=best:GetCollisionComponent()
    if not live(c) or c:GetOwner()~=best or c:GetCollisionEnabled()==0 then return end
    local k=math.min(1,4/len)
    if c:IsSimulatingPhysics('None') then
        k=math.min(120/len,1/math.max(.01,dt))
        c:AddImpulse(engine_vec(delta.x*k,delta.y*k,delta.z*k),'None',true)
    else
        local pos=diagnostic_vec(best:K2_GetActorLocation())
        local hit=StructObject.new(uevr.api:find_uobject('ScriptStruct /Script/Engine.HitResult'))
        best:K2_SetActorLocation(engine_vec(pos.x+delta.x*k,pos.y+delta.y*k,pos.z+math.max(0,delta.z*k)),true,hit,false)
        pickup.settling[best]=state.ticks
    end
end

function pickup.push_arm(pawn,side,preview,dt)
    local h=pickup[side]
    local pose=preview.contact_pose
    local previous=h.arm_pose
    h.arm_pose=nil
    if not cfg.enabled or state.furniture_pawn or state.menu_active or dialogue_input.active or wheel.open or not pose or pose.tick~=state.ticks then return end
    h.arm_pose=pose
    if not previous or previous.tick~=pose.tick-1 or previous.source~=pose.source then return end
    local candidates
    local function mix(a,b,t)
        return {x=a.x+(b.x-a.x)*t,y=a.y+(b.y-a.y)*t,z=a.z+(b.z-a.z)*t}
    end
    for segment=1,2 do
        local a,b=pose.points[segment],pose.points[segment+1]
        local old_a,old_b=previous.points[segment],previous.points[segment+1]
        local travel=math.max(Core.distance(a,old_a),Core.distance(b,old_b))
        if travel>.03 and travel<45 then
            candidates=candidates or pickup.near_items(pawn) or {}
            local radius=segment==1 and 5 or 4
            local length=Core.distance(a,b)
            local steps=math.ceil(travel/radius)
            for _,actor in ipairs(candidates) do
                local already_pushed=pickup.pushed_tick==state.ticks and pickup.pushed[actor]
                if not already_pushed and live(actor) and not actor.bHidden and not rig.actors[actor] and actor~=pickup.l.actor and actor~=pickup.r.actor and live(actor.RootComponent) and actor.RootComponent.Mobility==2 then
                    local origin=diagnostic_vec(actor:K2_GetActorLocation())
                    if Core.distance(origin,a)<length+travel+55 then
                        local comp=actor:GetCollisionComponent()
                        local done=false
                        for step=1,steps do
                            if done or not live(comp) or comp:GetOwner()~=actor or comp:GetCollisionEnabled()==0 then break end
                            local time=step/steps
                            local start,finish=mix(old_a,a,time),mix(old_b,b,time)
                            local axis=Core.relative(finish,start)
                            local rel=Core.relative(origin,start)
                            local u=math.max(0,math.min(1,(axis.x*rel.x+axis.y*rel.y+axis.z*rel.z)/math.max(.01,axis.x^2+axis.y^2+axis.z^2)))
                            local p=mix(start,finish,u)
                            local out={}
                            local dist=comp:GetClosestPointOnCollision(engine_vec(p.x,p.y,p.z),out,'None')
                            if dist and dist>=0 and dist<=radius and (dist>0 or Core.distance(p,origin)<14) then
                                local near=dist>0 and diagnostic_vec(out.result or out) or origin
                                local before,after=mix(old_a,old_b,u),mix(a,b,u)
                                local d,n=Core.relative(after,before),Core.relative(near,before)
                                if d.x*n.x+d.y*n.y+d.z*n.z>0 then
                                    pickup.push_near(pawn,before,after,dt,actor,true,side)
                                    done=true
                                end
                            end
                        end
                    end
                end
            end
        end
    end
end

function pickup.finger_contacts(pawn,driver,obj,dt,side)
    if not driver or not driver.fingers or not live(obj) then return end
    local h=pickup[side]
    local previous_push=driver.tip_push
    driver.tip_push=nil
    if h.actor or h.menu_visual or h.npc or h.climb or h.crossbow_hold or (rig.support_hold and side==rig.support_hold.side) or (state.melee_drawn and side==(cfg.weapon_left and 'l' or 'r')) then driver.surface_bend=nil;driver.finger_memory=nil;return end
    driver.finger_sys=driver.finger_sys or uevr.api:find_uobject('Class /Script/Engine.KismetSystemLibrary'):get_class_default_object()
    driver.finger_color=driver.finger_color or StructObject.new(uevr.api:find_uobject('ScriptStruct /Script/CoreUObject.LinearColor'))
    driver.finger_hit=driver.finger_hit or StructObject.new(uevr.api:find_uobject('ScriptStruct /Script/Engine.HitResult'))
    local sys,color=driver.finger_sys,driver.finger_color
    local ignore={pawn}
    for actor in pairs(rig.actors) do if live(actor) then ignore[#ignore+1]=actor end end
    local bodies=pickup.near_bodies(pawn) or {}
    for _,body in ipairs(bodies) do if live(body.actor) then ignore[#ignore+1]=body.actor end end
    local function world(bone) return Core.rebase_point(diagnostic_vec(obj:GetSocketLocation(bone)),sampled_base,snapshot) end
    local index,pinky=world(driver.palm_index),world(driver.palm_pinky)
    local axis=Core.relative(pinky,index)
    local thumb_axis=Core.relative(index,world(driver.wrist))
    driver.surface_bend=driver.surface_bend or {}
    driver.finger_memory=driver.finger_memory or {}
    local contacts={}
    local body_finger,body_goal,body_depth=nil,nil,-1
    for _,j in ipairs(driver.fingers) do
        if j.segment==3 then
            local to=world(j.bone)
            j.parent=j.parent or obj:GetParentBone(j.bone)
            local base=world(j.parent)
            local d=Core.relative(to,base)
            -- Sweep the whole finger from its knuckle, not only the last joint
            -- which can already be completely inside the NPC.
            j.surface_root=j.surface_root or bone_named(obj,j.finger..'_01_'..side) or j.parent
            local root=j.surface_root==driver.palm_index and index or j.surface_root==driver.palm_pinky and pinky or world(j.surface_root)
            local memory=driver.finger_memory[j.finger] or {age=1,goal=0}
            driver.finger_memory[j.finger]=memory
            local pad={x=to.x+.8*d.x,y=to.y+.8*d.y,z=to.z+.8*d.z}
            local start=root
            local old=memory.last_pad
            if old then
                local dx,dy,dz=pad.x-old.x,pad.y-old.y,pad.z-old.z
                local step=dx*dx+dy*dy+dz*dz
                local lx,ly,lz=pad.x-root.x,pad.y-root.y,pad.z-root.z
                local n=memory.normal
                local buried=n and memory.age<.09 and root.x*n.x+root.y*n.y+root.z*n.z<memory.plane+.9
                if step<35*35 and (buried or (step>16 and step>lx*lx+ly*ly+lz*lz)) then start=old end
            end
            local from=engine_vec(start.x,start.y,start.z)
            local tip=engine_vec(pad.x,pad.y,pad.z)
            local blocked,hit=pickup.world_sweep(pawn,sys,from,tip,1,ignore,driver.finger_hit,color)
            local touch,t=pickup.body_hit(bodies,start,pad,blocked and hit.Time or 1,1,true,false,Core.npc_grip_search(h,state['grip_'..side]))
            -- FHitResult.Normal is Vector_NetQuantizeNormal, not FVector.
            -- Never assign a plain Vector to it through UEVR reflection.
            local hit_normal=touch and Core.surface_normal(touch.normal) or
                (blocked and Core.surface_normal(hit.ImpactNormal and diagnostic_vec(hit.ImpactNormal),diagnostic_vec(hit.Normal)))
            local hit_time=touch and t or (blocked and hit.Time) or 1
            if touch then blocked=true end
            local goal=0
            memory.last_pad=pad
            if blocked and hit_normal then
                local n=hit_normal
                local impact=touch and touch.exact and touch.point or (not touch and hit.ImpactPoint and diagnostic_vec(hit.ImpactPoint))
                local penetration=not touch and hit.bStartPenetrating and hit.PenetrationDepth
                local need,plane=Core.finger_clearance(start,pad,base,to,hit_time,n,impact,1,penetration)
                memory.normal=n;memory.plane=plane
                contacts[#contacts+1]={normal=n,need=need}
                -- Save an exterior start for the next sweep even when the controller
                -- continues to drive the entire finger behind the same plane.
                local lift=math.max(0,plane+1.24-pad.x*n.x-pad.y*n.y-pad.z*n.z)
                memory.last_pad={x=pad.x+lift*n.x,y=pad.y+lift*n.y,z=pad.z+lift*n.z}
                local a=j.finger=='thumb' and thumb_axis or axis
                local toward=((a.y*d.z-a.z*d.y)*n.x+(a.z*d.x-a.x*d.z)*n.y+(a.x*d.y-a.y*d.x)*n.z)*(side=='r' and 1 or -1)
                local depth=math.max(0,math.min(1,1-hit_time))
                if touch and depth>body_depth then body_finger=touch;body_goal=diagnostic_vec(tip);body_depth=depth end
                goal=(toward>=0 and 46 or -32)*(.5+.5*depth)
                if memory.age<.12 and math.abs(toward)<4 then goal=memory.goal end
                memory.goal=goal;memory.age=0
            end
            if not blocked or not hit_normal then
                memory.age=memory.age+dt
                if memory.age<.12 then goal=memory.goal end
            end
            local current=driver.surface_bend[j.finger] or 0
            driver.surface_bend[j.finger]=current+(goal-current)*(1-math.exp(-math.min(dt,.05)*(blocked and 14 or 9)))
        end
    end
    driver.tip_push=Core.finger_support(contacts,previous_push,dt)
    if body_finger and h.contact and not h.contact.touching then
        local pressure_goal=Core.palm_pressure_goal(body_goal,body_finger.normal,2.2)
        pickup.body_input(side,body_finger,pressure_goal,h.contact.velocity,false)
        h.npc_touch=body_finger
    end
    if #bodies>0 and (not driver.finger_report_tick or state.ticks-driver.finger_report_tick>90) then
        driver.finger_report_tick=state.ticks
        pcall(json.dump_file,'gothic_vr_finger_surface_'..side..'.json',{version='0.3.297',bodies=#bodies,
            touching=body_finger and body_finger.actor:get_full_name() or nil,bend=driver.surface_bend,push=driver.tip_push},0)
    end
end
function pickup.grip_surface(touch,km,tr)
    local p,n=touch.point,Core.surface_normal(touch.normal)
    if not p or not n then return end
    local function loc(v) return diagnostic_vec(km:InverseTransformLocation(tr,engine_vec(v.x,v.y,v.z))) end
    local function dir(v) return diagnostic_vec(km:InverseTransformDirection(tr,engine_vec(v.x,v.y,v.z))) end
    local skin={point=loc(p),normal=dir(n)}
    local bone=type(touch.bone)=='string' and touch.bone or touch.bone:to_string()
    local function fit(a,b,min_radius,max_radius)
        local axis=Core.surface_normal(Core.relative(b,a))
        if not axis then return false end
        local v=Core.relative(p,a)
        local u=v.x*axis.x+v.y*axis.y+v.z*axis.z
        if u< -1 or u>Core.distance(a,b)+1 then return false end
        local center={x=a.x+axis.x*u,y=a.y+axis.y*u,z=a.z+axis.z*u}
        local radius=Core.distance(p,center)
        local radial=Core.surface_normal(Core.relative(p,center))
        if not radial or radius<min_radius or radius>max_radius or radial.x*n.x+radial.y*n.y+radial.z*n.z<=.65 then return false end
        skin.center=loc(center);skin.axis=dir(axis);skin.radius=radius
        return true
    end
    for _,part in ipairs(touch.body and touch.body.parts or {}) do
        if part[3]<=7 and (part[1]==bone or part[2]==bone) then
            local a,b=pickup.body_socket(touch.body,part[1]),pickup.body_socket(touch.body,part[2])
            if fit(a,b,part[3]*.48,part[3]+3) then
                skin.forearm=part[1]:match('^lowerarm_')~=nil
                break
            end
        end
    end
    if not skin.radius and touch.exact and bone~='None' then
        local parent=touch.mesh:GetParentBone(touch.bone)
        if parent and parent:to_string()~='None' then
            local a=diagnostic_vec(touch.mesh:GetSocketLocation(parent))
            local b=diagnostic_vec(touch.mesh:GetSocketLocation(touch.bone))
            if Core.distance(a,b)<=55 then fit(a,b,1.4,11) end
        end
    end
    return skin
end

function pickup.end_npc_pose(driver,obj)
    if driver.npc_wrap then
        driver.npc_wrap=nil
        if live(obj) and live(driver.source) and driver.fingers then copy_hand_pose(obj,driver,driver.source) end
    end
end

function pickup.pose_npc_grip(g,driver,obj,anchor,base,hit,side,contact,dt)
    local skin=g.skin
    local km=driver.finger_math
    if not skin or not km then return end
    local tr=g.mesh:GetSocketTransform(g.bone,0)
    local function point(v)
        local pos=diagnostic_vec(km:TransformLocation(tr,engine_vec(v.x,v.y,v.z)))
        local offset=g.physical_delta
        if offset then pos.x=pos.x+offset.x;pos.y=pos.y+offset.y;pos.z=pos.z+offset.z end
        return Core.rebase_point(pos,snapshot,sampled_base)
    end
    local yaw=snapshot and sampled_base and math.rad(sampled_base.yaw-snapshot.yaw) or 0
    local co,si=math.cos(yaw),math.sin(yaw)
    local function direction(v)
        local d=diagnostic_vec(km:TransformDirection(tr,engine_vec(v.x,v.y,v.z)))
        return Core.surface_normal({x=d.x*co-d.y*si,y=d.x*si+d.y*co,z=d.z})
    end
    local p,n=point(skin.point),direction(skin.normal)
    if not n then return end
    local function socket(bone) return diagnostic_vec(obj:GetSocketLocation(bone)) end
    local w,i,k=socket(driver.wrist),socket(driver.palm_index),socket(driver.palm_pinky)
    local u=Core.relative(i,w);local v=Core.relative(k,i)
    local sign=side=='r' and 1 or -1
    local normal={x=sign*(v.y*u.z-v.z*u.y),y=sign*(v.z*u.x-v.x*u.z),z=sign*(v.x*u.y-v.y*u.x)}
    local q=Core.turn_quat(normal,{x=-n.x,y=-n.y,z=-n.z})
    if not q then return end
    local along=Core.surface_normal(Core.rotate_by_quat(q,u))
    if not along then return end
    if skin.tangent then
        local tangent=direction(skin.tangent)
        if tangent then
            local sine=n.x*(along.y*tangent.z-along.z*tangent.y)+n.y*(along.z*tangent.x-along.x*tangent.z)+n.z*(along.x*tangent.y-along.y*tangent.x)
            local cosine=along.x*tangent.x+along.y*tangent.y+along.z*tangent.z
            local half=.5*math.atan(sine,cosine)
            local s=math.sin(half)
            q=Core.quat_mul({x=n.x*s,y=n.y*s,z=n.z*s,w=math.cos(half)},q)
            along=tangent
        end
    else
        skin.tangent=diagnostic_vec(km:InverseTransformDirection(tr,engine_vec(along.x*co+along.y*si,along.y*co-along.x*si,along.z)))
    end
    local rot=obj:K2_GetComponentRotation()
    local component=km:MakeTransform(engine_vec(0,0,0),rot,engine_vec(1,1,1)).Rotation
    local r=Core.quat_mul(q,{x=component.X,y=component.Y,z=component.Z,w=component.W})
    component.X,component.Y,component.Z,component.W=r.x,r.y,r.z,r.w
    local initial=obj.RelativeRotation
    contact.npc_rotation=km:MakeRotator(initial.Roll,initial.Pitch,initial.Yaw)
    obj:K2_SetWorldRotation(km:Quat_Rotator(component),false,hit,true)
    local axis=skin.axis and direction(skin.axis)
    local center=axis and point(skin.center)
    local alignment=axis and math.min(1,math.abs(along.x*axis.x+along.y*axis.y+along.z*axis.z)) or 0
    if driver.npc_wrap~=skin then
        skin.along=alignment;skin.thumb=math.sqrt(1-alignment*alignment)
        driver.npc_wrap=skin;driver.surface_bend=nil;driver.finger_memory=nil
        curl_fingers(obj,driver,driver.source,side)
    end
    w,i,k=socket(driver.wrist),socket(driver.palm_index),socket(driver.palm_pinky)
    local palm={x=.32*w.x+.34*(i.x+k.x),y=.32*w.y+.34*(i.y+k.y),z=.32*w.z+.34*(i.z+k.z)}
    local lift=skin.forearm and 1.04 or 1.65
    for _,j in ipairs(driver.fingers or {}) do
        if j.segment==3 then
            local endp=socket(j.bone);local mid=socket(j.parent)
            local function clearance(f)
                local sample={x=p.x+endp.x-palm.x+f*(endp.x-mid.x),
                    y=p.y+endp.y-palm.y+f*(endp.y-mid.y),z=p.z+endp.z-palm.z+f*(endp.z-mid.z)}
                return Core.npc_pad_lift(sample,n,p,center,axis,axis and skin.radius,skin.forearm and .65 or .85)
            end
            lift=math.max(lift,clearance(-1),clearance(0),clearance(.8))
        end
    end
    lift=math.min(7,lift)
    local display={x=p.x+n.x*lift,y=p.y+n.y*lift,z=p.z+n.z*lift}
    if dt and dt>0 then
        local current=Core.rebase_point(display,sampled_base,snapshot)
        local surface=Core.rebase_point(p,sampled_base,snapshot)
        local physical_normal=Core.surface_normal(Core.relative(current,surface))
        local origin=diagnostic_vec(g.actor:K2_GetActorLocation())
        if physical_normal then
            current,g.display_local=Core.contact_display(current,physical_normal,origin,
                g.display_tick==state.ticks-1 and g.display_local,dt)
            g.display_tick=state.ticks
            display=Core.rebase_point(current,snapshot,sampled_base)
        end
    end
    local target=engine_vec(display.x,display.y,display.z)
    local at=anchor:K2_GetComponentToWorld()
    local a=km:InverseTransformLocation(at,engine_vec(palm.x,palm.y,palm.z))
    local b=km:InverseTransformLocation(at,target)
    obj:K2_SetRelativeLocation(engine_vec(base.x+b.X-a.X,base.y+b.Y-a.Y,base.z+b.Z-a.Z),false,hit,true)
    contact.shift=true;contact.solved_goal=Core.rebase_point(diagnostic_vec(target),sampled_base,snapshot)
    return true
end
function pickup.weapon_hand(side,driver,obj)
    local hold=rig.support_hold
    if hold and hold.primary_side==side and hold.primary_hand==obj then
        local contact=pickup[side].contact
        local anchor=rig.anchors[obj]
        if contact and contact.obj==obj and live(anchor) then
            local km=hold.km
            local pose=rig.wall_active and rig.wall_pose or rig.weapon:K2_GetComponentToWorld()
            local tr=anchor:K2_GetComponentToWorld()
            local desired=km:InverseTransformLocation(tr,km:TransformLocation(pose,hold.pivot))
            local raw=km:InverseTransformLocation(tr,pickup.raw_palm(driver,obj,contact,km))
            local base=contact.base
            obj:K2_SetRelativeLocation(engine_vec(base.x+desired.X-raw.X,base.y+desired.Y-raw.Y,
                base.z+desired.Z-raw.Z),false,hold.hit,true)
            contact.shift=true
            return
        end
    end
    if not rig.wall_active or not state.melee_drawn or not cfg.weapon or not cfg.blade_contact or state.menu_active or dialogue_input.active then return end
    if side~=(cfg.weapon_left and 'l' or 'r') or not driver or not live(obj) or not live(rig.weapon) or not rig.wall_pose then return end
    local contact=pickup[side].contact
    local anchor=rig.anchors[obj]
    if not contact or contact.obj~=obj or not live(anchor) then return end
    local km=uevr.api:find_uobject('Class /Script/Engine.KismetMathLibrary'):get_class_default_object()
    local wrist=obj:GetSocketLocation(driver.wrist)
    local local_grip=km:InverseTransformLocation(rig.weapon:K2_GetComponentToWorld(),wrist)
    local target=km:TransformLocation(rig.wall_pose,local_grip)
    local delta=Core.relative(diagnostic_vec(target),diagnostic_vec(wrist))
    if Core.distance(delta,{x=0,y=0,z=0})>150 then return end
    local tr=anchor:K2_GetComponentToWorld()
    local local_wrist=km:InverseTransformLocation(tr,wrist)
    local local_target=km:InverseTransformLocation(tr,target)
    local p=obj.RelativeLocation
    local hit=StructObject.new(uevr.api:find_uobject('ScriptStruct /Script/Engine.HitResult'))
    obj:K2_SetRelativeLocation(engine_vec(p.X+local_target.X-local_wrist.X,p.Y+local_target.Y-local_wrist.Y,
        p.Z+local_target.Z-local_wrist.Z),false,hit,true)
    contact.shift=true -- contact_hand restores the base each frame, including after release.
end

function pickup.tip_support(side,driver,obj)
    if pickup[side].climb or pickup[side].crossbow_hold or (rig.support_hold and side==rig.support_hold.side) then return end
    local contact=pickup[side].contact
    local push=driver and driver.tip_push
    if not push or not contact or contact.obj~=obj or not live(obj) then return end
    local anchor=rig.anchors[obj]
    if not live(anchor) then return end
    driver.tip_math=driver.tip_math or uevr.api:find_uobject('Class /Script/Engine.KismetMathLibrary'):get_class_default_object()
    local km=driver.tip_math
    local tr=anchor:K2_GetComponentToWorld()
    local yaw=snapshot and sampled_base and math.rad(sampled_base.yaw-snapshot.yaw) or 0
    local c,s=math.cos(yaw),math.sin(yaw)
    local origin=tr.Translation
    local tip=km:InverseTransformLocation(tr,engine_vec(origin.X+push.x*c-push.y*s,origin.Y+push.x*s+push.y*c,origin.Z+push.z))
    local p=obj.RelativeLocation
    obj:K2_SetRelativeLocation(engine_vec(p.X+tip.X,p.Y+tip.Y,p.Z+tip.Z),false,driver.finger_hit,true)
    contact.shift=true
end
-- A kinematic palm belongs to the VR hand actor, so rig teardown also removes
-- the Chaos body. Absolute world pose avoids inheriting the miniature mesh scale.
function pickup.update_palm_box(side,driver,obj)
    local h=pickup[side]
    local box=h.palm_box
    local active=cfg.enabled and not state.native_hands and not state.furniture_pawn and not state.menu_active and not wheel.open and not dialogue_input.active
        and live(obj) and driver and driver.wrist and driver.palm_index and driver.palm_pinky
        and not h.actor and not h.menu_visual and not h.climb and not h.npc
        and not (state.melee_drawn and side==(cfg.weapon_left and 'l' or 'r'))
    if not active then
        if live(box) and h.box_active then box:SetCollisionEnabled(0) end
        h.box_active=false;h.box_center=nil
        return
    end
    local function point(name)
        return Core.rebase_point(diagnostic_vec(obj:GetSocketLocation(name)),sampled_base,snapshot)
    end
    local w,i,p=point(driver.wrist),point(driver.palm_index),point(driver.palm_pinky)
    local mid={x=(i.x+p.x)*.5,y=(i.y+p.y)*.5,z=(i.z+p.z)*.5}
    local length,width=Core.distance(w,mid),Core.distance(i,p)
    if length<2 or length>18 or width<2 or width>15 then
        if live(box) and h.box_active then box:SetCollisionEnabled(0) end
        h.box_active=false;h.box_center=nil;return
    end
    if not live(box) or h.box_hand~=obj then
        if live(box) then box:SetCollisionEnabled(0) end
        local owner=rig.owned[obj]
        if not live(owner) then return end
        box=uevr.api:add_component_by_class(owner,uevr.api:find_uobject('Class /Script/Engine.BoxComponent'))
        assert(live(box),'missing palm BoxComponent')
        h.palm_box=box;h.box_hand=obj;h.box_active=false;h.box_math=nil
        box:SetCollisionEnabled(0);box:SetMobility(2);box:SetAbsolute(true,true,true)
        box:SetGenerateOverlapEvents(false);box:SetCollisionObjectType(1)
        box:SetCollisionResponseToAllChannels(0)
        box:SetCollisionResponseToChannel(1,2);box:SetCollisionResponseToChannel(5,2)
        box:SetBoxExtent(engine_vec(length*.57,width*.62,1.35),false)
        owner:SetActorEnableCollision(true)
    end
    local center={x=(w.x+mid.x)*.5,y=(w.y+mid.y)*.5,z=(w.z+mid.z)*.5}
    h.box_math=h.box_math or uevr.api:find_uobject('Class /Script/Engine.KismetMathLibrary'):get_class_default_object()
    local km=h.box_math
    local rot=km:MakeRotFromXY(engine_vec(mid.x-w.x,mid.y-w.y,mid.z-w.z),engine_vec(p.x-i.x,p.y-i.y,p.z-i.z))
    local transform=km:MakeTransform(engine_vec(center.x,center.y,center.z),rot,engine_vec(1,1,1))
    h.box_hit=h.box_hit or StructObject.new(uevr.api:find_uobject('ScriptStruct /Script/Engine.HitResult'))
    local jump=not h.box_active or Core.distance(center,h.box_center)>35
    if jump and h.box_active then box:SetCollisionEnabled(0) end
    box:K2_SetWorldTransform(transform,false,h.box_hit,jump)
    if jump then box:SetCollisionEnabled(3) end
    h.box_center=center;h.box_wrist=w;h.box_index=i;h.box_pinky=p;h.box_active=true;h.box_tick=state.ticks
end

-- A moving visual palm uses a sweep against the opposite resolved palm.
-- Other VR visuals remain excluded from world traces.
-- Kinematic forearms support small physics objects; the blade proxy is query-only.
function pickup.forearm_guard(pawn)
    if not live(pickup.runtime) or pickup.runtime_pawn~=pawn then return end
    local enabled=cfg.enabled and not state.native_hands and not state.furniture_pawn and not state.menu_active and not dialogue_input.active and not wheel.open
    local function current(h)
        local part=h.forearm
        if enabled and part and part.active and part.tick==state.ticks then return part end
        local pose=h.arm_pose
        if enabled and pose and pose.tick==state.ticks then return {a=pose.points[2],b=pose.points[3]} end
    end
    local l,r=current(pickup.l),current(pickup.r)
    local function palm(h,grip)
        if not enabled or not h.box_active or h.box_tick~=state.ticks then return end
        local w=h.box_wrist
        local mid=h.box_center
        local reach=2
        return {x=w.x+(mid.x-w.x)*reach,y=w.y+(mid.y-w.y)*reach,z=w.z+(mid.z-w.z)*reach}
    end
    local lp,rp=palm(pickup.l,state.grip_l),palm(pickup.r,state.grip_r)
    if not l and not r and not lp and not rp and not pickup.sent_arm_guard then return end
    local function v(p) return p and engine_vec(p.x,p.y,p.z) or engine_vec(0,0,0) end
    pickup.runtime:SubmitVRForearmGuard(l~=nil,v(l and l.a),v(l and l.b),r~=nil,v(r and r.a),v(r and r.b),
        lp~=nil,v(lp and pickup.l.box_wrist),v(lp),rp~=nil,v(rp and pickup.r.box_wrist),v(rp),lp and pickup.l.box_hand or nil,rp and pickup.r.box_hand or nil,
        sampled_base and snapshot and Core.wrap_angle(snapshot.yaw-sampled_base.yaw) or 0)
    pickup.sent_arm_guard=l~=nil or r~=nil or lp~=nil or rp~=nil
    local cache=pickup.body_cache
    if not pickup.sent_arm_guard or not cache or cache.pawn~=pawn or state.ticks-cache.tick>14 then return end
    for _,body in ipairs(cache.list) do
        if not body.nonhuman and not body.corpse and live(body.actor) and live(body.mesh) then
            if body.guard_stance_tick~=state.ticks then
                body.guard_stance_tick=state.ticks
                body.track_fists=body.actor:HasDrawnFists()
            end
            if body.track_fists and body.guard_hand_bones==nil then
                body.guard_hand_bones=body.mesh:GetBoneIndex('middle_01_l')>=0 and body.mesh:GetBoneIndex('middle_01_r')>=0
            end
            if body.track_fists and body.guard_hand_bones then
                pickup.runtime:SampleVRIncomingFists(body.actor,v(pickup.body_socket(body,'middle_01_l')),v(pickup.body_socket(body,'middle_01_r')))
            end
        end
    end
end

function pickup.segment_collider(h,key,obj,a,b,radius,physics)
    local part=h[key]
    local length=a and b and Core.distance(a,b) or 0
    if not live(obj) or length<2 or length>160 then
        if part and part.active and live(part.comp) then part.comp:SetCollisionEnabled(0) end
        if part then part.active=false end
        return
    end
    if not part or part.obj~=obj or not live(part.comp) then
        if part and live(part.comp) then part.comp:SetCollisionEnabled(0) end
        local owner=rig.owned[obj]
        if not live(owner) then return end
        local comp=uevr.api:add_component_by_class(owner,uevr.api:find_uobject('Class /Script/Engine.CapsuleComponent'))
        if not live(comp) then return end
        comp:SetCollisionEnabled(0);comp:SetMobility(2);comp:SetAbsolute(true,true,true)
        comp:SetGenerateOverlapEvents(false);comp:SetCollisionObjectType(1);comp:SetCollisionResponseToAllChannels(0)
        if physics then comp:SetCollisionResponseToChannel(1,2);comp:SetCollisionResponseToChannel(5,2) end
        owner:SetActorEnableCollision(true)
        part={obj=obj,comp=comp,hit=StructObject.new(uevr.api:find_uobject('ScriptStruct /Script/Engine.HitResult'))};h[key]=part
    end
    part.math=part.math or uevr.api:find_uobject('Class /Script/Engine.KismetMathLibrary'):get_class_default_object()
    local km=part.math
    local mid={x=(a.x+b.x)*.5,y=(a.y+b.y)*.5,z=(a.z+b.z)*.5}
    local jump=not part.active or Core.distance(mid,part.mid)>35
    if jump and part.active then part.comp:SetCollisionEnabled(0) end
    if not part.length or math.abs(length-part.length)>.5 then
        part.comp:SetCapsuleSize(radius,length*.5+radius,false);part.length=length
    end
    local rot=km:MakeRotFromZ(engine_vec(b.x-a.x,b.y-a.y,b.z-a.z))
    part.comp:K2_SetWorldTransform(km:MakeTransform(engine_vec(mid.x,mid.y,mid.z),rot,engine_vec(1,1,1)),false,part.hit,jump)
    if jump then part.comp:SetCollisionEnabled(physics and 3 or 1) end
    part.active=true;part.mid=mid;part.tick=state.ticks;part.a=a;part.b=b
end

function pickup.other_palm(side,last,goal,limit)
    local other=pickup[side=='l' and 'r' or 'l']
    if other.self_grab then return end
    local best,owner,kind
    local function trace(comp,center,reach,id)
        if not live(comp) or Core.distance(last,center)>Core.distance(last,goal)+reach then return end
        local hit=StructObject.new(uevr.api:find_uobject('ScriptStruct /Script/Engine.HitResult'))
        if comp:K2_SphereTraceComponent(engine_vec(last.x,last.y,last.z),engine_vec(goal.x,goal.y,goal.z),2.4,false,false,false,engine_vec(0,0,0),engine_vec(0,0,0),{},hit) and hit.Time<limit then
            local n=Core.surface_normal(diagnostic_vec(hit.ImpactNormal),Core.relative(last,center))
            local d=Core.relative(goal,last)
            if n and d.x*n.x+d.y*n.y+d.z*n.z<0 then best=hit;owner=comp;kind=id;limit=hit.Time end
        end
    end
    if other.box_active and state.ticks-other.box_tick<=1 then trace(other.palm_box,other.box_center,18,'palm') end
    for _,key in ipairs({'forearm','blade_proxy'}) do
        local part=other[key]
        if part and part.active and state.ticks-part.tick<=1 then trace(part.comp,part.mid,part.length*.5+8,key) end
    end
    return best,owner,kind
end

function pickup.sync_appearance(source,copy)
    if not live(source) or not live(copy) then return end
    local count=source:GetNumMaterials()
    local current,target
    if count>4 and source:get_class():find_function('GetMaterials') and copy:get_class():find_function('GetMaterials') then
        local ok,a,b=pcall(function() return source:GetMaterials(),copy:GetMaterials() end)
        if ok and type(a)=='table' and type(b)=='table' and #a==count and #b==count and a[0]==nil and b[0]==nil
            and a[1]==source:GetMaterial(0) and b[1]==copy:GetMaterial(0) then
            current,target=a,b
        end
    end
    if count>=64 and json then
        local path=current and 'array' or 'slots'
        if path~=pickup.material_batch_mode then
            pickup.material_batch_mode=path
            pcall(json.dump_file,'gothic_vr_hero_material_reads.json',{path=path,slots=count},0)
        end
    end
    for slot=0,count-1 do
        if current then
            local mat=current[slot+1]
            if mat~=target[slot+1] then
                copy:SetMaterial(slot,mat)
                if pickup.hero_model then pickup.hero_model.material_changed(source) end
            end
        else
            local mat=source:GetMaterial(slot)
            if mat~=copy:GetMaterial(slot) then
                copy:SetMaterial(slot,mat)
                if pickup.hero_model then pickup.hero_model.material_changed(source) end
            end
        end
    end
    if source:get_class():find_function('GetOverlayMaterial') and copy:get_class():find_function('SetOverlayMaterial') then
        local overlay=source:GetOverlayMaterial()
        if overlay~=copy:GetOverlayMaterial() then copy:SetOverlayMaterial(overlay) end
    end
    local primitive=source.CustomPrimitiveData
    local values=primitive and primitive.Data
    if values then
        local target=copy.CustomPrimitiveData
        local existing=target and target.Data
        for i,value in ipairs(values) do
            if type(value)=='number' and (not existing or existing[i]~=value) then
                copy:SetCustomPrimitiveDataFloat(i-1,value)
            end
        end
    end
end

-- Each copy still refreshes once every 12 ticks. Spread the material queries
-- across those ticks so body, sleeves, hands and weapons never poll together.
function pickup.sync_next_appearance(pawn)
    local slot=state.ticks%12
    local copy
    if slot==0 then copy=rig.weapon
    elseif slot==2 then copy=rig.stopped_weapon
    elseif slot==4 then copy=stable_body.obj
    elseif slot==6 then copy=arm_preview.model
    elseif slot==8 then copy=right_arm_preview.model
    elseif slot==10 then copy=rig.clone
    elseif slot==11 then copy=rig.right_driver and rig.right_driver.obj
    end
    if not copy then return end
    local source=rig.source
    if slot>=4 then source=stable_body.source or character_mesh(pawn) end
    pickup.sync_appearance(source,copy)
end

-- Sweep in the stock's moving reference frame so a moving crossbow can
-- reach a stationary hand. Feed the result into the ordinary palm solver.
function pickup.crossbow_hand_surface(contact,driver,last,goal,limit,pressed)
    local weapon=rig.weapon
    local km=driver.finger_math
    if not km then return end
    local tr=weapon:K2_GetComponentToWorld()
    local function local_point(p)
        local q=Core.rebase_point(p,snapshot,sampled_base)
        return diagnostic_vec(km:InverseTransformLocation(tr,engine_vec(q.x,q.y,q.z)))
    end
    local current=local_point(goal)
    local previous=(contact.crossbow_mesh==weapon and contact.crossbow_local) or local_point(last)
    contact.crossbow_mesh=weapon
    contact.crossbow_local=current
    local scale=math.abs(tr.Scale3D.X)
    if scale<.001 then return end
    local p,n,u=Core.crossbow_surface(rig.crossbow_fitted,previous,current,(pressed and 3.5 or 2.2)/scale,limit)
    if not p then return end
    local wp=diagnostic_vec(km:TransformLocation(tr,engine_vec(p.x,p.y,p.z)))
    local wn=diagnostic_vec(km:TransformDirection(tr,engine_vec(n.x,n.y,n.z)))
    local point=Core.rebase_point(wp,sampled_base,snapshot)
    local tip=Core.rebase_point({x=wp.x+wn.x,y=wp.y+wn.y,z=wp.z+wn.z},sampled_base,snapshot)
    return point,Core.surface_normal(Core.relative(tip,point)),u
end

function pickup.lute_contact(s,last,goal)
    local km=s.km
    local tr=s.mesh:K2_GetComponentToWorld()
    local function local_point(p)
        local raw=Core.rebase_point(p,snapshot,sampled_base)
        return diagnostic_vec(km:InverseTransformLocation(tr,engine_vec(raw.x,raw.y,raw.z)))
    end
    local p,n,t=pickup.lute_shape.contact(local_point(last),local_point(goal))
    if not p then return end
    local world=diagnostic_vec(km:TransformLocation(tr,engine_vec(p.x,p.y,p.z)))
    local end_normal=diagnostic_vec(km:TransformDirection(tr,engine_vec(n.x,n.y,n.z)))
    local point=Core.rebase_point(world,sampled_base,snapshot)
    local tip=Core.rebase_point({x=world.x+end_normal.x,y=world.y+end_normal.y,z=world.z+end_normal.z},sampled_base,snapshot)
    return point,Core.surface_normal(Core.relative(tip,point)),t
end

function pickup.lute_totals(runtime)
    return {invited=runtime:GetVRLuteJoinedTotal(),clap_starts=runtime:GetVRLuteClapStartTotal(),
        voice_attempts=runtime:GetVRLuteVoiceAttempts(),missing_voice=runtime:GetVRLuteVoiceMissing(),
        rejected_voice=runtime:GetVRLuteVoiceRejected(),accepted_voice=runtime:GetVRLuteVoiceSpoken()}
end

function pickup.lute_audience(pawn,s,playing,dt,keep_group)
    if not playing and not s.audience_runtime then return end
    local runtime=pickup.runtime
    if state.loading or pickup.runtime_pawn~=pawn or not live(runtime) then
        s.audience_runtime=nil;s.audience_grace=0
        return
    end
    s.audience_grace=playing and .55 or (keep_group and math.max(0,(s.audience_grace or 0)-dt) or 0)
    local hold=not playing and s.audience_grace>0
    local active=playing or hold
    if active then
        if s.audience_runtime~=runtime then
            local ok,totals=pcall(pickup.lute_totals,runtime)
            s.audience_start=ok and totals or nil
        end
        pickup.lute_release_sample=nil
        s.audience_sample=(s.audience_sample or 2.5)-dt
        if s.audience_sample<=0 then
            s.audience_sample=2.5
            pcall(function()
                local nearby=runtime:GetVRLuteNearbyCount()
                local listeners=runtime:GetVRLuteListenerCount()
                local claps=runtime:GetVRLuteClapCount()
                local cheers=runtime:GetVRLuteCheerCount()
                s.audience_peak=math.max(s.audience_peak or 0,claps)
                if nearby==s.last_nearby and listeners==s.last_listeners and claps==s.last_claps and cheers==s.last_cheers then return end
                json.dump_file('gothic_vr_lute_audience.json',{version='0.3.297',phase='performance',nearby=nearby,listeners=listeners,
                    clapping=claps,peak_clapping=s.audience_peak,cheers=cheers,released_total=runtime:GetVRLuteReleasedCount(),
                    track=s.music and s.music.track},0)
                s.last_nearby=nearby
                s.last_listeners,s.last_claps,s.last_cheers=listeners,claps,cheers
            end)
        end
    end
    s.audience_due=(s.audience_due or 0)-dt
    if active and s.audience_runtime==runtime and s.audience_playing==playing and s.audience_due>0 then return end
    runtime:SetVRLuteAudience(pawn,playing,hold)
    if not active then
        pickup.lute_release_sample={runtime=runtime,elapsed=0,next_sample=.35,peak=s.audience_peak,
            baseline=s.audience_start,cheers=s.last_cheers}
        s.audience_peak=nil;s.last_nearby=nil
    end
    s.audience_runtime=active and runtime or nil
    s.audience_playing=playing
    s.audience_due=.45
end

function pickup.check_lute_release(pawn,dt)
    local pending=pickup.lute_release_sample
    if not pending then return end
    if state.loading or pickup.runtime_pawn~=pawn or pickup.runtime~=pending.runtime or not live(pickup.runtime) then
        pickup.lute_release_sample=nil
        return
    end
    pending.elapsed=pending.elapsed+dt
    if pending.elapsed<pending.next_sample then return end
    pending.next_sample=pending.elapsed+.5
    local runtime=pickup.runtime
    local listeners=runtime:GetVRLuteListenerCount()
    if listeners>0 and pending.elapsed<5 then return end
    pickup.lute_release_sample=nil
    local totals
    if pending.baseline then
        totals=pickup.lute_totals(runtime)
        for key,value in pairs(totals) do totals[key]=value-pending.baseline[key] end
    end
    pcall(json.dump_file,'gothic_vr_lute_audience.json',{version='0.3.297',phase=listeners==0 and 'stopped' or 'release_pending',
        listeners=listeners,clapping=runtime:GetVRLuteClapCount(),peak_clapping=pending.peak,cheers_during_play=pending.cheers,
        outcome=totals,released_total=runtime:GetVRLuteReleasedCount()},0)
end

function pickup.lute_tick(pawn,dt)
    local s=pickup.l.lute
    if not s then return end
    local hand=rig.right_driver
    local mesh=live(s.mesh) and s.mesh
    local ready=mesh and hand and live(hand.obj) and cfg.enabled and not state.native_hands and not state.menu_active and
        not dialogue_input.active and not wheel.open and not pickup.r.menu_visual and not pickup.r.actor and
        not pickup.r.npc and not pickup.r.climb and not state.melee_drawn
    if not ready then
        pickup.lute_audience(pawn,s,false,dt)
        s.music:update(nil,false,dt)
        s.tip=nil;s.hand_pos=nil;s.armed=nil;s.since_strum=nil
        return
    end
    -- Sample the visible picking finger after hand contacts, in instrument space.
    -- Relative hand travel also rejects a moving lute sweeping past a still hand.
    s.pick_bone=s.pick_bone or bone_named(hand.obj,'index_03_r') or hand.palm_index or hand.wrist
    local tip=hand.obj:GetSocketLocation(s.pick_bone)
    local local_tip=diagnostic_vec(s.km:InverseTransformLocation(mesh:K2_GetComponentToWorld(),tip))
    local hand_pos=Core.relative(diagnostic_vec(hand.obj:GetSocketLocation(hand.wrist)),diagnostic_vec(pawn:K2_GetActorLocation()))
    local travel=s.hand_pos and Core.distance(s.hand_pos,hand_pos) or 0
    s.hand_pos=hand_pos
    local stroke=pickup.lute_shape.strum(s,local_tip,travel,dt)
    s.music:update(mesh,stroke,dt)
    -- Only a new hand stroke renews the audience; FMOD can report a live paused event.
    s.since_strum=stroke and 0 or (s.since_strum or 2)+dt
    pickup.lute_audience(pawn,s,s.music.audible==true and s.since_strum<=.95,dt,s.music.track~=nil and s.since_strum<1.5)
    pickup.lute_shape.advance_chord(s,stroke,dt)
    if stroke then
        s.strokes=(s.strokes or 0)+1
        if s.strokes==1 or s.strokes==3 or s.reported_error~=s.music.error then
            s.reported_error=s.music.error
            pcall(json.dump_file,'gothic_vr_lute.json',{strokes=s.strokes,finger=local_tip,
                source=mesh.StaticMesh:get_full_name(),playback=s.music.source,track=s.music.track,audio_error=s.music.error,
                music_gain=pickup.lute_audio and pickup.lute_audio.mix.gain,music_target=pickup.lute_audio and pickup.lute_audio.mix.target,
                music_mix_error=s.music.mix_error},0)
        end
    end
end

function pickup.support_ready()
    local side=cfg.weapon_left and 'r' or 'l'
    local h=pickup[side]
    return rig.support_handle and cfg.enabled and state.melee_drawn and state.hmd_active
        and (not vr or vr.is_using_controllers())
        and state['grip_'..side] and not (state.native_hands or state.loading or state.interacting or state.ui_blocked
            or state.menu_active or dialogue_input.active or wheel.open or menu_pointer.overlay or menu_pointer.blocking
            or h.actor or h.menu_def or h.menu_visual or h.climb or h.npc or h.purse or h.self_grab)
        and rig.weapon_grip_fit and live(rig.weapon) and live(rig.clone) and rig.hand_driver and rig.hand_driver.wrist
        and rig.right_driver and live(rig.right_driver.obj)
end
function pickup.raw_palm(driver,obj,contact,km)
    local wrist=obj:GetSocketLocation(driver.wrist)
    local index=obj:GetSocketLocation(driver.palm_index or driver.wrist)
    local pinky=obj:GetSocketLocation(driver.palm_pinky or driver.wrist)
    local palm=engine_vec(.32*wrist.X+.34*(index.X+pinky.X),.32*wrist.Y+.34*(index.Y+pinky.Y),.32*wrist.Z+.34*(index.Z+pinky.Z))
    if contact and contact.obj==obj and contact.shift then
        local basis=rig.anchors[obj]:K2_GetComponentToWorld()
        local raw=Core.raw_grip_position(km:InverseTransformLocation(basis,palm),obj.RelativeLocation,contact.base)
        palm=km:TransformLocation(basis,engine_vec(raw.X,raw.Y,raw.Z))
    end
    return palm
end
function pickup.fit_support()
    local hold=rig.support_hold
    if not hold then return end
    if not pickup.support_ready() or hold.side~=(cfg.weapon_left and 'r' or 'l') or
        hold.hand~=(cfg.weapon_left and rig.right_driver.obj or rig.clone) or
        hold.primary_hand~=(cfg.weapon_left and rig.clone or rig.right_driver.obj) then rig.support_hold=nil;return end
    local km=hold.km
    -- update_weapon has just restored the primary wrist's native grip.
    local tr=rig.weapon:K2_GetComponentToWorld()
    local q=tr.Rotation
    local point,rot=Core.support_pose(diagnostic_vec(tr.Translation),{x=q.X,y=q.Y,z=q.Z,w=q.W},
        diagnostic_vec(km:TransformLocation(tr,hold.pivot)),diagnostic_vec(km:TransformLocation(tr,hold.offset)),
        diagnostic_vec(pickup.raw_palm(hold.driver,hold.hand,pickup[hold.side].contact,km)),
        diagnostic_vec(pickup.raw_palm(hold.primary,hold.primary_hand,pickup[hold.primary_side].contact,km)))
    if not point then rig.support_hold=nil;return end
    local out=hold.quat
    out.X,out.Y,out.Z,out.W=rot.x,rot.y,rot.z,rot.w
    rig.weapon:K2_SetWorldLocationAndRotation(engine_vec(point.x,point.y,point.z),km:Quat_Rotator(out),false,hold.hit,true)
end
function pickup.support_hand(contact,base,anchor,obj,socket,hit)
    if not pickup.support_ready() then rig.support_hold=nil;return end
    local hold=rig.support_hold
    local side=cfg.weapon_left and 'r' or 'l'
    local primary_side=cfg.weapon_left and 'l' or 'r'
    if not hold and pickup[side].down then return end
    local support=cfg.weapon_left and rig.right_driver or rig.hand_driver
    local primary_driver=cfg.weapon_left and rig.hand_driver or rig.right_driver
    local primary_hand=cfg.weapon_left and rig.clone or (primary_driver and primary_driver.obj)
    if not support or not primary_driver or not live(primary_hand) then return end
    local km=support.finger_math
    if not km or not rig.right_driver or not live(rig.right_driver.obj) then return end
    local tr=rig.wall_active and rig.wall_pose or rig.weapon:K2_GetComponentToWorld()
    if not hold then
        local primary=pickup.raw_palm(primary_driver,primary_hand,pickup[primary_side].contact,km)
        -- The wall solver already corrected the displayed weapon; locate the physical
        -- pivot in the free weapon's coordinate system before fitting to that surface.
        local pivot=km:InverseTransformLocation(rig.weapon:K2_GetComponentToWorld(),primary)
        local span=rig.support_handle
        pivot=engine_vec(span[3] or 0,span[4] or 0,math.max(span[1],math.min(span[2],pivot.Z)))
        local palm=km:InverseTransformLocation(tr,socket)
        local offset=Core.support_point(rig.support_handle,diagnostic_vec(palm),diagnostic_vec(pivot))
        if not offset then return end
        hold={side=side,driver=support,primary=primary_driver,primary_hand=primary_hand,primary_side=primary_side,hand=obj,km=km,pivot=engine_vec(pivot.X,pivot.Y,pivot.Z),offset=engine_vec(offset.x,offset.y,offset.z),
            hit=hit,quat=StructObject.new(uevr.api:find_uobject('ScriptStruct /Script/CoreUObject.Quat'))}
        rig.support_hold=hold
    end
    local target=km:TransformLocation(tr,hold.offset)
    local correction=Core.distance(diagnostic_vec(target),diagnostic_vec(socket))
    if not (correction>=0 and correction<math.huge) then rig.support_hold=nil;return end
    local basis=anchor:K2_GetComponentToWorld()
    local a=km:InverseTransformLocation(basis,socket)
    local b=km:InverseTransformLocation(basis,target)
    obj:K2_SetRelativeLocation(engine_vec(base.x+b.X-a.X,base.y+b.Y-a.Y,base.z+b.Z-a.Z),false,hit,true)
    contact.shift=true;contact.solved_goal=Core.rebase_point(diagnostic_vec(target),sampled_base,snapshot)
    contact.last=contact.solved_goal;contact.blade_plane=nil;contact.touching=nil;contact.body_surface=nil
    return true
end
-- Tracked roots remain independent input sources. During presentation both
-- hand meshes inherit the same visible weapon, including its late update.
function pickup.restore_grip_display()
    local mounted=rig.grip_display
    if not mounted then return end
    rig.grip_display=nil
    for _,v in ipairs(mounted) do
        local ok,restored=pcall(function()
            if not live(v.obj) or not live(v.anchor) or rig.anchors[v.obj]~=v.anchor then return true end
            local parent=v.obj.AttachParent
            if parent==v.anchor and not v.returned then return true end
            if parent~=v.anchor then
                if live(parent) and parent~=v.parent then return true end
                if not v.obj:K2_AttachToComponent(v.anchor,'None',1,1,1,false) then return false end
                v.returned=true
            end
            v.obj:K2_SetRelativeTransform(v.raw,false,v.hit,true)
            return true
        end)
        if not ok or not restored then
            rig.grip_display=rig.grip_display or {}
            table.insert(rig.grip_display,v)
        end
    end
end
function pickup.grip_center(obj,driver,side,km,inv)
    local palm=km:TransformLocation(inv,pickup.raw_palm(driver,obj,nil,km))
    local x,y,n=0,0,0
    for _,joint in ipairs(driver.fingers or {}) do
        if joint.segment==3 and (joint.finger=='middle' or joint.finger=='ring') then
            local tip=km:TransformLocation(inv,obj:GetSocketLocation(joint.bone))
            x=x+tip.X-palm.X;y=y+tip.Y-palm.Y;n=n+1
        end
    end
    if n>0 then x=x/(2*n);y=y/(2*n) end
    local radius=math.sqrt(x*x+y*y)
    if radius>=1 and radius<=5 then return engine_vec(palm.X+x,palm.Y+y,palm.Z) end
    if not driver.palm_index or not driver.palm_pinky then return end
    local w=km:TransformLocation(inv,obj:GetSocketLocation(driver.wrist))
    local i=km:TransformLocation(inv,obj:GetSocketLocation(driver.palm_index))
    local p=km:TransformLocation(inv,obj:GetSocketLocation(driver.palm_pinky))
    local ax,ay,az=i.X-w.X,i.Y-w.Y,i.Z-w.Z
    local bx,by,bz=p.X-w.X,p.Y-w.Y,p.Z-w.Z
    x,y=ay*bz-az*by,az*bx-ax*bz
    local norm=math.sqrt(x*x+y*y)
    if norm<0.001 then return end
    local depth=(side=='r' and -2.2 or 2.2)/norm
    return engine_vec(palm.X+x*depth,palm.Y+y*depth,palm.Z)
end
function pickup.present_grip()
    local h=rig.support_hold
    if rig.grip_display or not h or not pickup.support_ready() then return end
    local parent=rig.wall_active and rig.stopped_weapon or rig.weapon
    if not live(parent) then return end
    local km=h.km
    h.display=h.display or {}
    rig.grip_display={}
    for _,side in ipairs({'l','r'}) do
        local support=side==h.side
        local obj=support and h.hand or h.primary_hand
        local driver=support and h.driver or h.primary
        local anchor=rig.anchors[obj]
        if not live(anchor) or obj.AttachParent~=anchor then
            pickup.restore_grip_display()
            return
        end
        local v=h.display[side]
        local native=rig.weapon_grip and rig.weapon_grip.support
        if v and support and side=='l' and native and native.wrist_rotation and v.native~=native then
            h.display[side]=nil;v=nil
        end
        if not v then
            copy_hand_pose(obj,driver,driver.source)
            local inv=km:InvertTransform(parent:K2_GetComponentToWorld())
            local relative=km:ComposeTransforms(obj:K2_GetComponentToWorld(),inv)
            if support and side=='l' and native and native.wrist_rotation then
                -- Match hand_l in weapon space, preserving the chosen grip centre and scale.
                local wrist=obj:GetSocketTransform(driver.wrist,1)
                local r=native.wrist_rotation
                local angles=km:Quat_Rotator(wrist.Rotation)
                angles.Pitch,angles.Yaw,angles.Roll=r.pitch,r.yaw,r.roll
                local frame=km:MakeTransform(relative.Translation,angles,relative.Scale3D)
                local solved=km:ComposeTransforms(km:InvertTransform(wrist),frame)
                relative=km:MakeTransform(relative.Translation,km:Quat_Rotator(solved.Rotation),relative.Scale3D)
                inv=km:ComposeTransforms(km:InvertTransform(obj:K2_GetComponentToWorld()),relative)
            end
            local palm=pickup.grip_center(obj,driver,side,km,inv)
            if not palm then pickup.restore_grip_display();return end
            local grip=support and h.offset or h.pivot
            local p=relative.Translation
            v={obj=obj,anchor=anchor,hit=h.hit,native=native,
                pose=km:MakeTransform(engine_vec(p.X+grip.X-palm.X,p.Y+grip.Y-palm.Y,p.Z+grip.Z-palm.Z),
                    km:Quat_Rotator(relative.Rotation),relative.Scale3D)}
            h.display[side]=v
        end
        v.raw=obj:GetRelativeTransform();v.parent=parent;v.returned=nil
        if not obj:K2_AttachToComponent(parent,'None',1,1,1,false) then
            pickup.restore_grip_display()
            return
        end
        table.insert(rig.grip_display,v)
        obj:K2_SetRelativeTransform(v.pose,false,h.hit,true)
    end
end
function pickup.contact_hand(pawn,side,driver,obj,dt)
    local h=pickup[side]
    if rig.support_hold and side==rig.support_hold.side and not pickup.support_ready() then rig.support_hold=nil end
    local input=state.crossbow_input
    local support_press=side=='l' and input.support_press
    if side=='l' then input.support_press=nil end
    local crossbow=side=='l' and state.crossbow_active and state.hmd_active and input.enabled and
        rig.crossbow_fitted and rig.crossbow_fitted==rig.crossbow_model and live(rig.weapon) and
        not state.loading and not state.ui_blocked and not state.interacting and not menu_pointer.blocking and
        not menu_pointer.overlay and not wheel.open and not h.purse and not h.climb and not h.npc and not h.self_grab and
        not h.menu_def and state.crossbow_bolt_phase~='held' and state.crossbow_bolt_phase~='drawing'
    if side=='l' and (not crossbow or not input.grip or not cfg.enabled or state.native_hands or
        state.menu_active or dialogue_input.active or h.actor or not driver or not live(obj)) then
        state.crossbow_support=false;h.crossbow_hold=nil
    end
    state['climb_hand_'..side]=h.climb~=nil
    if live(pickup.runtime) then pickup.runtime:ClearBody(side=='l' and 0 or 1) end
    if not live(obj) or not driver or not driver.wrist then h.contact=nil;return end
    local anchor=rig.anchors[obj]
    if not live(anchor) then return end
    local contact=h.contact
    if not contact or contact.obj~=obj then
        contact={obj=obj,base=diagnostic_vec(obj.RelativeLocation),
            hit=StructObject.new(uevr.api:find_uobject('ScriptStruct /Script/Engine.HitResult'))}
        h.contact=contact
    end
    local hit=contact.hit
    if not crossbow then contact.crossbow_mesh=nil;contact.crossbow_local=nil end
    local base=contact.base
    contact.solved_goal=nil
    if contact.npc_rotation then
        obj:K2_SetRelativeRotation(contact.npc_rotation,false,hit,true)
        contact.npc_rotation=nil
    end
    if driver.npc_wrap and (not h.npc or not state['grip_'..side] or not cfg.enabled or state.native_hands or
        state.menu_active or dialogue_input.active or wheel.open or h.actor or h.menu_visual or
        (state.melee_drawn and side==(cfg.weapon_left and 'l' or 'r'))) then
        pickup.end_npc_pose(driver,obj)
    end
    local pinned=h.climb and h.climb.visual
    if pinned and pinned.obj==obj then
        -- Absolute component transform excludes the tracked parent's render late update.
        obj:K2_SetWorldTransform(pinned.world,false,hit,true)
        obj:SetBoneTransformByName(driver.wrist,pinned.wrist,0)
        state['climb_wrist_'..side]=diagnostic_vec(obj:GetSocketLocation(driver.wrist))
        return
    end
    if contact.shift then
        obj:K2_SetRelativeLocation(engine_vec(base.x,base.y,base.z),false,hit,true)
        contact.shift=nil
    end
    if state.station_work then
        contact.last=nil;contact.raw=nil;contact.body_surface=nil;contact.touching=nil
        local delta=state.station_bound and pickup.station_tools.correction(side)
        if delta and (delta.x~=0 or delta.y~=0 or delta.z~=0) then
            local km=driver.finger_math or uevr.api:find_uobject('Class /Script/Engine.KismetMathLibrary'):get_class_default_object()
            local tr=anchor:K2_GetComponentToWorld()
            local o=tr.Translation
            local dp=km:InverseTransformLocation(tr,engine_vec(o.X+delta.x,o.Y+delta.y,o.Z+delta.z))
            obj:K2_SetRelativeLocation(engine_vec(base.x+dp.X,base.y+dp.Y,base.z+dp.Z),false,hit,true)
            contact.shift=true
        end
        return
    end
    local weapon_hand=not Core.melee_hand_free(side,state.melee_drawn,cfg.weapon_left,false)
    if not cfg.enabled or state.native_hands or state.furniture_pawn or state.menu_active or dialogue_input.active or weapon_hand or h.actor or h.menu_visual or wheel.open then contact.last=nil;contact.blade_plane=nil;contact.raw=nil;contact.touching=nil;contact.body_surface=nil;h.self_grab=nil;h.self_touch=nil;h.npc=nil;h.npc_touch=nil;return end
    local wrist=obj:GetSocketLocation(driver.wrist)
    local index=obj:GetSocketLocation(driver.palm_index or driver.wrist)
    local pinky=obj:GetSocketLocation(driver.palm_pinky or driver.wrist)
    local socket=engine_vec(.32*wrist.X+.34*(index.X+pinky.X),.32*wrist.Y+.34*(index.Y+pinky.Y),.32*wrist.Z+.34*(index.Z+pinky.Z))
    local goal=Core.rebase_point(diagnostic_vec(socket),sampled_base,snapshot)
    local palm_points={Core.rebase_point(diagnostic_vec(wrist),sampled_base,snapshot),
        Core.rebase_point(diagnostic_vec(index),sampled_base,snapshot),Core.rebase_point(diagnostic_vec(pinky),sampled_base,snapshot)}
    if pickup.swim and pickup.swim.active then
        local u=Core.relative(palm_points[2],palm_points[1])
        local v=Core.relative(palm_points[3],palm_points[1])
        contact.palm_normal=Core.surface_normal({x=u.y*v.z-u.z*v.y,y=u.z*v.x-u.x*v.z,z=u.x*v.y-u.y*v.x})
    end
    contact.goal=goal;contact.tick=state.ticks
    if side==(cfg.weapon_left and 'r' or 'l') and rig.support_handle and pickup.support_hand(contact,base,anchor,obj,socket,hit) then return end
    if h.crossbow_hold then
        local hold=h.crossbow_hold
        local km=driver.finger_math
        if hold.mesh==rig.weapon and hold.hand==obj and km then
            local target=km:TransformLocation(rig.weapon:K2_GetComponentToWorld(),hold.offset)
            if Core.distance(diagnostic_vec(socket),diagnostic_vec(target))<=32 then
                local tr=anchor:K2_GetComponentToWorld()
                local a=km:InverseTransformLocation(tr,socket)
                local b=km:InverseTransformLocation(tr,target)
                obj:K2_SetRelativeLocation(engine_vec(base.x+b.X-a.X,base.y+b.Y-a.Y,base.z+b.Z-a.Z),false,hit,true)
                contact.solved_goal=Core.rebase_point(diagnostic_vec(target),sampled_base,snapshot)
                contact.last=contact.solved_goal;contact.shift=true
                return
            end
        end
        h.crossbow_hold=nil;state.crossbow_support=false
        contact.crossbow_local=nil
    end
    local grab=h.self_grab
    if grab then
        local other=pickup[side=='l' and 'r' or 'l']
        local part=other.forearm
        local valid=(grab.comp==other.palm_box and other.box_active) or (part and part.comp==grab.comp and part.active)
        if valid and live(grab.comp) and state['grip_'..side] then
            local km_self=uevr.api:find_uobject('Class /Script/Engine.KismetMathLibrary'):get_class_default_object()
            local world=km_self:TransformLocation(grab.comp:K2_GetComponentToWorld(),grab.offset)
            if Core.distance(goal,diagnostic_vec(world))<45 then
                local target=Core.rebase_point(diagnostic_vec(world),snapshot,sampled_base)
                local tr=anchor:K2_GetComponentToWorld()
                local a=km_self:InverseTransformLocation(tr,socket)
                local b=km_self:InverseTransformLocation(tr,engine_vec(target.x,target.y,target.z))
                obj:K2_SetRelativeLocation(engine_vec(base.x+b.X-a.X,base.y+b.Y-a.Y,base.z+b.Z-a.Z),false,hit,true)
                contact.shift=true;contact.last=diagnostic_vec(world);contact.solved_goal=contact.last
                return
            end
        end
        h.self_grab=nil
    end
    if h.self_touch and (state.ticks-h.self_touch.tick>5 or Core.distance(goal,h.self_touch.goal)>4) then h.self_touch=nil end
    if h.climb then
        local saved={obj=obj,side=side,relative=obj:GetRelativeTransform(),
            location=obj.bAbsoluteLocation,rotation=obj.bAbsoluteRotation,scale=obj.bAbsoluteScale}
        local km=uevr.api:find_uobject('Class /Script/Engine.KismetMathLibrary'):get_class_default_object()
        local n=h.climb.normal
        if n then
            -- Rotate the palm surface onto the wall; leave fingers free to hook the edge.
            local along=Core.relative(diagnostic_vec(index),diagnostic_vec(wrist))
            local across=Core.relative(diagnostic_vec(pinky),diagnostic_vec(index))
            local sign=side=='r' and 1 or -1
            local normal={x=(across.y*along.z-across.z*along.y)*sign,
                y=(across.z*along.x-across.x*along.z)*sign,z=(across.x*along.y-across.y*along.x)*sign}
            local q=Core.turn_quat(normal,{x=-n.x,y=-n.y,z=-n.z})
            if q then
                local rot=obj:GetBoneRotationByName(driver.wrist,0)
                local current=km:MakeTransform(engine_vec(0,0,0),rot,engine_vec(1,1,1)).Rotation
                local result=Core.quat_mul(q,{x=current.X,y=current.Y,z=current.Z,w=current.W})
                current.X,current.Y,current.Z,current.W=result.x,result.y,result.z,result.w
                obj:SetBoneRotationByName(driver.wrist,km:Quat_Rotator(current),0)
                local w=obj:GetSocketLocation(driver.wrist);local i=obj:GetSocketLocation(driver.palm_index);local p=obj:GetSocketLocation(driver.palm_pinky)
                socket=engine_vec(.32*w.X+.34*(i.X+p.X),.32*w.Y+.34*(i.Y+p.Y),.32*w.Z+.34*(i.Z+p.Z))
            end
        end
        local point=h.climb.visual_point or h.climb.point
        local visual={x=point.x+(n and n.x or 0)*2.4,y=point.y+(n and n.y or 0)*2.4,z=point.z+(n and n.z or 0)*2.4}
        local target=visual -- World-fixed contact, no tracked-camera rebase.
        local tr=anchor:K2_GetComponentToWorld()
        local a=km:InverseTransformLocation(tr,socket)
        local b=km:InverseTransformLocation(tr,engine_vec(target.x,target.y,target.z))
        obj:K2_SetRelativeLocation(engine_vec(base.x+b.X-a.X,base.y+b.Y-a.Y,base.z+b.Z-a.Z),false,hit,true)
        saved.world=obj:K2_GetComponentToWorld()
        saved.wrist=obj:GetSocketTransform(driver.wrist,0)
        obj:SetAbsolute(true,true,true)
        obj:K2_SetWorldTransform(saved.world,false,hit,true)
        h.climb.visual=saved
        state['climb_wrist_'..side]=diagnostic_vec(obj:GetSocketLocation(driver.wrist))
        contact.shift=nil
        return
    end
    local raw=Core.relative(goal,diagnostic_vec(pawn:K2_GetActorLocation()))
    local motion=contact.raw and Core.relative(raw,contact.raw)
    contact.raw=raw
    contact.velocity=motion and dt>.001 and dt<.1 and {x=motion.x/dt,y=motion.y/dt,z=motion.z/dt} or nil
    if h.npc then
        local grab=h.npc
        if grab.grip_serial and pickup.runtime_pawn==pawn and live(pickup.runtime) and live(grab.actor) and
            pickup.runtime:WasAirPunchRelease(side=='l' and 0 or 1,grab.actor,grab.grip_serial) then
            h.npc=nil;h.npc_touch=nil;h.grip_start=nil
            contact.touching=nil;contact.body_surface=nil;contact.raw=nil
            pickup.end_npc_pose(driver,obj)
            local parts=pickup.runtime.LooseParts
            if live(parts) then
                local hand=side=='l' and 0 or 1
                local part=parts:HeldPiece(hand)
                if live(part) then pickup.adopt_part(h,side,part) end
            end
            contact.last=goal;return
        end
        local held=state['control_grip_'..side]
        if held==nil then held=state['grip_'..side] end
        local consecutive=grab.motion_tick and grab.motion_tick+1==state.ticks
        local tracked=state.hmd_active and not state.loading and not state.ui_blocked and
            not state.interacting and not menu_pointer.blocking and not menu_pointer.overlay and
            dt>.001 and dt<=.10 and vr.is_using_controllers()
        if tracked and (held or consecutive) then
            -- A rendered hand can be pinned to an animated bone. The unpinned
            -- tracking anchor retains the player's actual release gesture.
            if not consecutive then grab.motion={steps={}} end
            local point=diagnostic_vec(anchor:K2_GetComponentLocation())
            local velocity=Core.throw_sample(grab.motion,point,sampled_base or snapshot,dt)
            local frame=sampled_base or snapshot
            local release=Core.item_release_motion(grab.motion,velocity,dt,frame and frame.yaw or 0,false)
            if velocity then contact.velocity=velocity end
            grab.motion_tick=state.ticks
            if not held and state['control_grip_'..side]==false and live(grab.actor) and
                pickup.runtime_pawn==pawn and live(pickup.runtime) then
                local v=release or {x=0,y=0,z=0}
                pickup.runtime:ReleaseStrongBody(side=='l' and 0 or 1,grab.actor,engine_vec(v.x,v.y,v.z))
            end
        else grab.motion_tick=nil;grab.motion=nil end
        if held then
            local km=driver.finger_math or uevr.api:find_uobject('Class /Script/Engine.KismetMathLibrary'):get_class_default_object()
            local tracked_goal=pickup.tracked_body_goal(grab,anchor,km,goal)
            pickup.pull(h,tracked_goal,dt,side)
            if tracked and h.npc==grab and pickup.runtime_pawn==pawn and live(pickup.runtime) then
                pickup.runtime:SubmitCarryRotation(side=='l' and 0 or 1,grab.actor,grab.grip_serial,pickup.tracked_body_rotation(anchor))
            end
            if h.npc and h.npc.point and live(pickup.runtime) and pickup.runtime:IsBodyGripActive(side=='l' and 0 or 1,h.npc.actor) then
                if pickup.pose_npc_grip(h.npc,driver,obj,anchor,base,hit,side,contact,dt) then contact.last=goal;return end
                pickup.end_npc_pose(driver,obj)
                local km=uevr.api:find_uobject('Class /Script/Engine.KismetMathLibrary'):get_class_default_object()
                local target=Core.rebase_point(h.npc.point,snapshot,sampled_base)
                local tr=anchor:K2_GetComponentToWorld()
                local a=km:InverseTransformLocation(tr,socket)
                local b=km:InverseTransformLocation(tr,engine_vec(target.x,target.y,target.z))
                obj:K2_SetRelativeLocation(engine_vec(base.x+b.X-a.X,base.y+b.Y-a.Y,base.z+b.Z-a.Z),false,hit,true)
                contact.shift=true
            else
                pickup.end_npc_pose(driver,obj)
            end
            contact.last=goal;return
        end
        h.npc=nil
    end
    contact.cooldown=math.max(0,(contact.cooldown or 0)-dt)
    local last=contact.last
    local prior_points,prior_goal
    if last and contact.site_tick==state.ticks-1 then
        prior_goal=contact.site_goal
        if dt<.1 then prior_points=contact.site_points end
    end
    contact.site_points,contact.site_goal,contact.site_tick=palm_points,goal,state.ticks
    contact.last=goal
    if not last then return end
    local distance=Core.distance(goal,last)
    -- A held contact can be far from the controller for many consecutive frames.
    -- Detect a tracking discontinuity from successive *tracked* palm positions.
    if Core.distance(goal,prior_goal or last)>65 then
        contact.blade_plane=nil;h.npc_touch=nil;contact.body_surface=nil;contact.surface=nil
        return
    end
    if not contact.trace_sys then
        contact.trace_sys=uevr.api:find_uobject('Class /Script/Engine.KismetSystemLibrary'):get_class_default_object()
        contact.trace_color=StructObject.new(uevr.api:find_uobject('ScriptStruct /Script/CoreUObject.LinearColor'))
    end
    local sys,color=contact.trace_sys,contact.trace_color
    local ignored={pawn}
    for actor in pairs(rig.actors) do if live(actor) then ignored[#ignored+1]=actor end end
    for _,hand in ipairs({pickup.l,pickup.r}) do if live(hand.actor) then ignored[#ignored+1]=hand.actor end end
    local ok_bodies,bodies=pcall(pickup.near_bodies,pawn)
    if not ok_bodies then bodies={} end
    for _,body in ipairs(bodies) do if live(body.actor) then ignored[#ignored+1]=body.actor end end
    local from,to=engine_vec(last.x,last.y,last.z),engine_vec(goal.x,goal.y,goal.z)
    local found
    found,hit=pickup.world_sweep(pawn,sys,from,to,2,ignored,hit,color)
    if found and pickup.swim and pickup.swim.active then
        local water=hit_actor(hit)
        if live(water) then
            local class=water:get_class():get_full_name():lower()
            if class:find('waterbody',1,true) or class:find('watervolume',1,true) then
                ignored[#ignored+1]=water
                found,hit=pickup.world_sweep(pawn,sys,from,to,2,ignored,hit,color)
            end
        end
    end
    local edge_hit=false
    if not found and prior_points then
        local start,tip,site,rotating=Core.leading_palm_site(last,goal,palm_points,prior_goal,prior_points)
        for probe=1,2 do
            if not start then break end
            local ok,hull=pickup.world_sweep(pawn,sys,engine_vec(start.x,start.y,start.z),
                engine_vec(tip.x,tip.y,tip.z),2,ignored,hit,color)
            if ok then
                local actor=hit_actor(hull)
                local item_class=uevr.api:find_uobject('Class /Script/G1R.ItemVisualWorld')
                local water=false
                if live(actor) and pickup.swim and pickup.swim.active then
                    local name=actor:get_class():get_full_name():lower()
                    water=name:find('waterbody',1,true) or name:find('watervolume',1,true)
                end
                if not water and not (live(actor) and item_class and actor:is_a(item_class)) then
                    found,hit,edge_hit=true,hull,true
                    break
                end
            end
            if probe==2 or not rotating then break end
            start,tip=Core.leading_palm_site(last,goal,palm_points,prior_goal,prior_points,site)
        end
    end
    local d=Core.relative(goal,last)
    local t=found and math.max(0,math.min(1,hit.Time)) or 1
    local other_hit,self_comp,self_kind
    if pickup.other_palm then other_hit,self_comp,self_kind=pickup.other_palm(side,last,goal,t) end
    if other_hit then hit=other_hit;found=true;t=other_hit.Time end
    local blade=pickup[side=='l' and 'r' or 'l'].blade_proxy
    local plane=contact.blade_plane
    local blade_point,blade_normal
    if blade and blade.active and state.ticks-blade.tick<=1 and live(blade.comp) then
        local km=uevr.api:find_uobject('Class /Script/Engine.KismetMathLibrary'):get_class_default_object()
        local tr=blade.comp:K2_GetComponentToWorld()
        if self_kind=='blade_proxy' and not plane then
            local p=hit.ImpactPoint;local n=hit.ImpactNormal
            plane={comp=blade.comp,p=km:InverseTransformLocation(tr,engine_vec(p.X,p.Y,p.Z)),
                tip=km:InverseTransformLocation(tr,engine_vec(p.X+n.X,p.Y+n.Y,p.Z+n.Z))}
        end
        if plane and blade.comp==plane.comp then
            local p=diagnostic_vec(km:TransformLocation(tr,plane.p))
            local n=Core.surface_normal(Core.relative(diagnostic_vec(km:TransformLocation(tr,plane.tip)),p))
            if n then
                local d=Core.relative(goal,p)
                local gap=d.x*n.x+d.y*n.y+d.z*n.z
                local projected={x=goal.x-gap*n.x,y=goal.y-gap*n.y,z=goal.z-gap*n.z}
                local overlap=Core.capsule_sweep(projected,projected,blade.a,blade.b,6,1)
                if overlap and gap<8 then blade_point=p;blade_normal=n end
            end
        end
    end
    contact.blade_plane=blade_point and plane or nil
    if found and self_kind~='blade_proxy' then blade_point=nil;blade_normal=nil end
    if blade_point and not found then found=true;t=0 end
    local stock_hit=false
    if crossbow then
        -- At the shoulder the same button takes a bolt, even if the stock is raised.
        if support_press and input.seeking and pickup.at_quiver(driver,'l') then support_press=false end
        local p,n,u=pickup.crossbow_hand_surface(contact,driver,last,goal,t,support_press)
        if p and n and (not found or u<t) then
            found=true;t=u;blade_point=p;blade_normal=n;stock_hit=true
            other_hit=nil;self_kind=nil;contact.blade_plane=nil
        end
    end
    if side=='r' and pickup.l.lute and live(pickup.l.lute.mesh) then
        local p,n,u=pickup.lute_contact(pickup.l.lute,last,goal)
        if p and n and (not found or u<t) then
            found=true;t=u;blade_point=p;blade_normal=n
            other_hit=nil;self_kind=nil;contact.blade_plane=nil
        end
    end
    local grip_probe=Core.npc_grip_search(h,state['grip_'..side])
    local touch,body_time=pickup.body_hit(bodies,last,goal,t,2,true,false,grip_probe)
    if not touch then
        local retained=pickup.recall_body_surface(contact,goal,contact.body_clearance or 2.2)
        if retained and (not found or Core.distance(last,retained.point)<=distance*t+3) then
            touch=retained;body_time=0
        end
    end
    local recovering
    -- After a wall ends, limit the accumulated offset the hand can recover
    -- this frame. Actors beyond that visible motion must not react early.
    if contact.world_stop_tick==state.ticks-1 and prior_goal and dt>0 then
        local budget=Core.distance(goal,prior_goal)+350*math.min(dt,.05)
        if distance*(touch and body_time or t)>budget then
            t=budget/distance
            found,touch,other_hit,blade_point=false,nil,nil,nil
            recovering=true
        end
    end
    h.npc_touch=touch
    if other_hit and not touch and self_kind~='blade_proxy' then
        h.self_touch={comp=self_comp,tick=state.ticks,goal=goal}
    end
    if touch then
        t=body_time
        contact.body_clearance=Core.npc_clearance(goal,palm_points,touch.normal)
        if not touch.persistent then pickup.remember_body_surface(contact,touch) end
        local velocity=contact.velocity
        -- Pressure starts at the palm surface. Native Point remains the real
        -- impact point for force/torque; only the open-hand pressure goal shifts.
        local pressure_goal=Core.palm_pressure_goal(goal,touch.normal,contact.body_clearance)
        local push=false
        if prior_goal and dt>.001 and dt<.08 and state.hmd_active and not touch.corpse and
            not (touch.body and touch.body.nonhuman) and state['grip_'..side]==false and
            not state['control_grip_'..side] and not state.loading and not state.ui_blocked and
            not state.interacting and not menu_pointer.blocking and not menu_pointer.overlay and
            not state.bow_active and not state.crossbow_active and not state.magic_ready and
            not h.colony_map and not state.pencil_pose and not h.menu_def and not h.consumption and
            not h.purse and not h.npc and not h.climb and not h.crossbow_hold and not h.self_grab and
            not (rig.support_hold and side==rig.support_hold.side) and not pickup.held_torch(side) then
            local curls=state.read_fingers and state.read_fingers(side)
            local fresh=state.palm_input_tick and state.ticks-state.palm_input_tick<=2
            local trigger=fresh and state['finger_trigger_'..side] or nil
            push=Core.open_palm_push(side,palm_points,velocity,touch.normal,curls,trigger)
        end
        pickup.body_input(side,touch,pressure_goal,velocity,false,push)
        contact.pressure=math.max(0,-((pressure_goal.x-touch.point.x)*touch.normal.x+(pressure_goal.y-touch.point.y)*touch.normal.y+(pressure_goal.z-touch.point.z)*touch.normal.z))
        local rearmed=Core.hand_strike_rearmed(contact,touch.actor,motion,touch.normal)
        local near_patch=Core.distance(goal,touch.point)<=contact.body_clearance+3
        if prior_goal and motion and dt>.001 and dt<.08 and contact.cooldown==0
            and ((not touch.persistent and contact.touching~=touch.actor) or (rearmed and near_patch))
            and not h.purse and not h.npc and not h.climb and not h.crossbow_hold and not h.self_grab
            and not state.bow_active and not state.crossbow_active and not pickup.held_torch(side) then
            local gesture=Core.hand_strike(state['grip_'..side],velocity,touch.normal,palm_points)
            if gesture and live(pickup.runtime) then
                local hand=side=='l' and 0 or 1
                local point=engine_vec(touch.point.x,touch.point.y,touch.point.z)
                local speed=engine_vec(velocity.x,velocity.y,velocity.z)
                if gesture=='fist' then
                    if pickup.runtime:QueueFistHit(hand,touch.actor,point,speed) then
                        contact.cooldown=.35
                        contact.stroke_gap=0;contact.stroke_ready=false
                        h.npc_touch=nil
                    end
                elseif pickup.runtime:QueueRestingSlap(hand,touch.actor,point,speed) then
                    contact.cooldown=.35
                    contact.stroke_gap=0;contact.stroke_ready=false
                end
            end
        end
    end
    if not touch then contact.stroke_actor=nil end
    contact.touching=touch and touch.actor or nil
    local reachable={x=last.x+d.x*t,y=last.y+d.y*t,z=last.z+d.z*t}
    local direct=not touch and not blade_point and found and hit_actor(hit)
    local items=uevr.api:find_uobject('Class /Script/G1R.ItemVisualWorld')
    local touching_item=live(direct) and items and direct:is_a(items)
    if found and not edge_hit and not other_hit and not touch and live(direct) and not touching_item then
        local n=diagnostic_vec(hit.Normal)
        contact.surface={actor=direct,point={x=reachable.x+n.x*.5,y=reachable.y+n.y*.5,z=reachable.z+n.z*.5},normal=n,visual_point=diagnostic_vec(hit.ImpactPoint),tick=state.ticks}
    end
    local pushed,reason=pcall(pickup.push_near,pawn,last,touching_item and goal or reachable,dt,direct,false,side)
    if not pushed and h.push_error~=tostring(reason) then
        h.push_error=tostring(reason);pcall(json.dump_file,'gothic_vr_push_'..side..'.json',{error=h.push_error},4)
    end
    if not found and not touch then
        if recovering then
            pickup.display_palm_offset(contact,obj,anchor,socket,reachable,reachable,hit)
            contact.world_stop_tick=state.ticks
        end
        return
    end
    local plane,normal
    if touch then plane,normal=touch.point,touch.normal
    elseif blade_point then plane,normal=blade_point,blade_normal
    else plane,normal=Core.palm_hit_plane(hit,2) end
    if not plane or not normal then return end
    local fraction=math.max(0,math.min(1,t)-.03/math.max(.01,distance))
    local stop={x=last.x+d.x*fraction,y=last.y+d.y*fraction,z=last.z+d.z*fraction}
    local clearance=touch and Core.npc_clearance(goal,palm_points,normal) or Core.palm_clearance(goal,palm_points,normal)
    local gap=(stop.x-plane.x)*normal.x+(stop.y-plane.y)*normal.y+(stop.z-plane.z)*normal.z
    local shift=math.max(0,math.min(touch and 45 or 32,clearance-gap))
    stop.x=stop.x+shift*normal.x;stop.y=stop.y+shift*normal.y;stop.z=stop.z+shift*normal.z
    if (touch and touch.persistent) or (blade_point and not touch) then
        local separation=(goal.x-plane.x)*normal.x+(goal.y-plane.y)*normal.y+(goal.z-plane.z)*normal.z
        local correction=math.max(0,clearance-separation)
        stop={x=goal.x+normal.x*correction,y=goal.y+normal.y*correction,z=goal.z+normal.z*correction}
    end
    local remaining=Core.weapon_slide(Core.relative(goal,stop),normal)
    local constrained_by_corner=false
    -- Two bounded secondary sweeps follow the changing normal around shoulders/heads.
    for iteration=1,2 do
        if Core.distance(remaining,{x=0,y=0,z=0})<.02 then break end
        local slide={x=stop.x+remaining.x,y=stop.y+remaining.y,z=stop.z+remaining.z}
        local start=engine_vec(stop.x,stop.y,stop.z)
        local finish=engine_vec(slide.x,slide.y,slide.z)
        local blocked
        -- Retain the 0.2 cm skin on tangential sweeps. A radius equal to
        -- clearance can immediately re-hit the face the palm is sliding along.
        blocked,hit=pickup.world_sweep(pawn,sys,start,finish,2,ignored,hit,color)
        local corner,ct=pickup.body_hit(bodies,stop,slide,blocked and hit.Time or 1,2.2,true)
        local u=corner and ct or blocked and hit.Time or 1
        u=math.max(0,math.min(1,u))
        stop={x=stop.x+remaining.x*u,y=stop.y+remaining.y*u,z=stop.z+remaining.z*u}
        if not corner and not blocked then break end
        constrained_by_corner=true
        local first_normal=normal
        local p
        if corner then p,normal=corner.point,corner.normal
        else p,normal=Core.palm_hit_plane(hit,2) end
        if not p or not normal then break end
        local skin=corner and Core.npc_clearance(goal,palm_points,normal) or Core.palm_clearance(goal,palm_points,normal)
        local padding=math.max(0,math.min(32,skin-((stop.x-p.x)*normal.x+(stop.y-p.y)*normal.y+(stop.z-p.z)*normal.z)))
        stop.x=stop.x+normal.x*padding;stop.y=stop.y+normal.y*padding;stop.z=stop.z+normal.z*padding
        remaining=Core.weapon_edge_slide(Core.weapon_slide(Core.relative(goal,stop),first_normal),first_normal,normal)
    end
    local display=stop
    if touch and not constrained_by_corner then
        local origin=diagnostic_vec(touch.actor:K2_GetActorLocation())
        local old=contact.display_actor==touch.actor and contact.display_tick==state.ticks-1 and contact.display_local
        display,contact.display_local=Core.contact_display(stop,normal,origin,old,dt)
        contact.display_actor=touch.actor;contact.display_tick=state.ticks
    end
    if not touch and not other_hit and not blade_point and not touching_item then contact.world_stop_tick=state.ticks end
    local km,corrected=pickup.display_palm_offset(contact,obj,anchor,socket,display,stop,hit)
    if stock_hit and not touch then
        local tr_weapon=rig.weapon:K2_GetComponentToWorld()
        local local_stop=km:InverseTransformLocation(tr_weapon,engine_vec(corrected.x,corrected.y,corrected.z))
        contact.crossbow_local=diagnostic_vec(local_stop)
        if support_press and input.grip and input.enabled and Core.distance(goal,stop)<14 then
            h.crossbow_hold={mesh=rig.weapon,hand=obj,offset=local_stop}
            state.crossbow_support=true;input.seeking=nil
        end
    end
    if touch and (not contact.report_tick or state.ticks-contact.report_tick>90) then
        contact.report_tick=state.ticks
        pcall(json.dump_file,'gothic_vr_palm_'..side..'.json',{version='0.3.297',target=touch.actor:get_full_name(),
            raw=goal,corrected=stop,point=touch.point,normal=touch.normal,clearance=clearance,pressure=contact.pressure,
            retained=touch.persistent or false,correction=Core.distance(goal,stop)},0)
    end
end

function pickup.display_palm_offset(contact,obj,anchor,socket,display,stop,hit)
    local km=uevr.api:find_uobject('Class /Script/Engine.KismetMathLibrary'):get_class_default_object()
    local corrected=Core.rebase_point(display,snapshot,sampled_base)
    local tr=anchor:K2_GetComponentToWorld()
    local a=km:InverseTransformLocation(tr,socket)
    local b=km:InverseTransformLocation(tr,engine_vec(corrected.x,corrected.y,corrected.z))
    local base=contact.base
    obj:K2_SetRelativeLocation(engine_vec(base.x+b.X-a.X,base.y+b.Y-a.Y,base.z+b.Z-a.Z),false,hit,true)
    contact.shift=true;contact.last=stop;contact.solved_goal=display
    return km,corrected
end

function pickup.end_pouch(h,stash)
    local purse=h.purse
    if not purse then return end
    h.purse=nil
    if purse.side then state['item_grip_'..purse.side]=nil end
    if live(purse.runtime) then pcall(function() purse.runtime:ReleaseBeltPouch(purse.serial,stash==true) end) end
    if live(purse.copy) then pcall(destroy_visual,purse.copy) end
end

function pickup.pouch_step(pawn,side,h,driver,obj,down,pressed)
    local weapon_hand=state.melee_drawn and side==(cfg.weapon_left and 'l' or 'r')
    if not driver or not live(obj) or not cfg.enabled or wheel.open or weapon_hand then
        if h.purse then pickup.end_pouch(h,false);return true end
        return false
    end
    local purse=h.purse
    if purse then
        if not live(purse.runtime) or purse.runtime.PouchSerial~=purse.serial or purse.runtime.PouchPhase==0
            or not live(purse.actor) then pickup.end_pouch(h,false);return true end
        if purse.runtime.PouchPhase==2 and pickup.at_shoulder(obj,driver,side,true) then purse.zone_tick=state.ticks end
        if not down then
            -- Grip-up can land one sample after the hand leaves the recognised pocket.
            local stow=purse.zone_tick~=nil and state.ticks-purse.zone_tick<=2
            if json then pcall(json.dump_file,'gothic_vr_pouch_release.json',{serial=purse.serial,side=side,stow=stow,zone=pickup.stow_position},0) end
            pickup.end_pouch(h,stow);return true
        end
        if purse.runtime.PouchPhase==2 then
            if not live(purse.copy) then
                local mesh=purse.mesh
                if not live(mesh) or not live(mesh.StaticMesh) then pickup.end_pouch(h,false);return true end
                local copy=new_visual(pawn,'StaticMeshComponent',mesh.StaticMesh,side=='l' and 0 or 1,true)
                purse.copy=copy
                copy:SetWorldScale3D(mesh:K2_GetComponentScale())
                for i=0,mesh:GetNumMaterials()-1 do copy:SetMaterial(i,mesh:GetMaterial(i)) end
                local ok,attached=pcall(function()
                    local owner=rig.owned[copy]
                    if not live(owner) or not pickup.item_grip(owner,obj,driver,side,mesh) then return false end
                    -- Same unit-scale hand anchor as world pickups and bottles.
                    -- Keep world transform after fitting the neck into the palm.
                    local anchor=rig.anchors[obj]
                    if not live(anchor) then return false end
                    local strings=uevr.api:find_uobject('Class /Script/Engine.KismetStringLibrary'):get_class_default_object()
                    local result=owner:K2_AttachToComponent(anchor,strings:Conv_StringToName('None'),1,1,1,false)
                    return result==true or copy.AttachParent==anchor
                end)
                if not ok or not attached then pickup.end_pouch(h,false);return true end
                copy:SetHiddenInGame(false,false);copy:SetVisibility(true,false)
            end
        end
        return true
    end
    if not pressed or h.actor or h.menu_def or h.climb or h.npc or h.self_grab or
        not live(pickup.runtime) or pickup.runtime.PouchPhase~=0 then return false end
    local cls=uevr.api:find_uobject('Class /Script/G1R.PouchActor')
    if not cls then return false end
    local palm=obj:GetSocketLocation(driver.palm_index or driver.wrist)
    local point=diagnostic_vec(palm)
    local world=pawn:get_outer():get_outer()
    local candidates={}
    for _,actor in ipairs(cls:get_objects_matching(false)) do
        if live(actor) and not actor.bHidden and live(actor.RootComponent) and actor:get_outer() and actor:get_outer():get_outer()==world then
            local parent=actor:GetAttachParentActor()
            if live(parent) then
                local m=actor.m_MeshComponent
                if live(m) and live(m.StaticMesh) and m.bVisible and not m.bHiddenInGame then
                    local dist=Core.distance(point,diagnostic_vec(m:K2_GetComponentLocation()))
                    if dist<215 then
                        local ok,gap=pcall(function() return m:GetClosestPointOnCollision(palm,{},'None') end)
                        if ok and type(gap)=='number' and gap>=0 then dist=gap
                        else
                            -- Sleeping ragdolls can leave the belt with query collision off.
                            -- Measure from the rendered mesh, including its offset pivot and scale.
                            local bounded,d=pcall(function()
                                local km=uevr.api:find_uobject('Class /Script/Engine.KismetMathLibrary'):get_class_default_object()
                                local tr=m:K2_GetComponentToWorld()
                                local pos=km:InverseTransformLocation(tr,palm)
                                local b=m.StaticMesh:GetBounds();local c,e=b.Origin,b.BoxExtent
                                local nearest=engine_vec(math.max(c.X-e.X,math.min(c.X+e.X,pos.X)),
                                    math.max(c.Y-e.Y,math.min(c.Y+e.Y,pos.Y)),math.max(c.Z-e.Z,math.min(c.Z+e.Z,pos.Z)))
                                return Core.distance(point,diagnostic_vec(km:TransformLocation(tr,nearest)))
                            end)
                            if bounded then dist=d end
                        end
                        if dist<13 then candidates[#candidates+1]={actor=actor,mesh=m,gap=dist} end
                    end
                end
            end
        end
    end
    table.sort(candidates,function(a,b) return a.gap<b.gap end)
    for _,candidate in ipairs(candidates) do
        local serial=pickup.runtime:RequestBeltPouch(candidate.actor)
        if serial and serial>0 then
            h.purse={runtime=pickup.runtime,serial=serial,actor=candidate.actor,mesh=candidate.mesh,side=side}
            h.grip_start=nil
            return true
        end
    end
    return false
end
-- Sample the visible shaft in actor-local space once. A child mesh can have
-- its own rotated pivot (as on the NPC weapon meshes in the blade solver).
function pickup.long_grip_axis(actor,root,km)
    local cls=uevr.api:find_uobject('Class /Script/Engine.StaticMeshComponent')
    local chosen,bounds,volume
    for _,mesh in ipairs(actor:K2_GetComponentsByClass(cls) or {}) do
        if live(mesh.StaticMesh) and mesh.bVisible and not mesh.bHiddenInGame then
            local b=mesh.StaticMesh:GetBounds()
            local e=b.BoxExtent
            local size=e.X*e.Y*e.Z
            if not volume or size>volume then chosen,bounds,volume=mesh,b,size end
        end
    end
    if not chosen then return end
    local pose=chosen:K2_GetComponentToWorld()
    local e,o,scale=bounds.BoxExtent,bounds.Origin,pose.Scale3D
    local half={e.X*math.abs(scale.X),e.Y*math.abs(scale.Y),e.Z*math.abs(scale.Z)}
    local axis=half[1]>=half[2] and half[1]>=half[3] and 1 or half[2]>=half[3] and 2 or 3
    local cross1,cross2=half[axis%3+1],half[(axis+1)%3+1]
    if half[axis]<9 or half[axis]<2.5*math.max(cross1,cross2) then return end
    local radius=math.max(.35,math.min(cross1,cross2,4))
    local inset=1-radius/half[axis]
    local x,y,z=axis==1 and e.X*inset or 0,axis==2 and e.Y*inset or 0,axis==3 and e.Z*inset or 0
    local root_pose=root:K2_GetComponentToWorld()
    local function endpoint(sign)
        local p=km:TransformLocation(pose,engine_vec(o.X+sign*x,o.Y+sign*y,o.Z+sign*z))
        return km:InverseTransformLocation(root_pose,p)
    end
    return {a=endpoint(-1),b=endpoint(1),radius=radius,steps=math.min(8,math.max(2,math.ceil(half[axis]/math.max(2,radius)))),
        system=uevr.api:find_uobject('Class /Script/Engine.KismetSystemLibrary'):get_class_default_object(),
        color=StructObject.new(uevr.api:find_uobject('ScriptStruct /Script/CoreUObject.LinearColor'))}
end
function pickup.grip_rotation_target(g,old,target,pawn)
    local shaft=g.shaft
    local q,r=old.Rotation,target.Rotation
    local sign=q.X*r.X+q.Y*r.Y+q.Z*r.Z+q.W*r.W<0 and -1 or 1
    local diff=(q.X-sign*r.X)^2+(q.Y-sign*r.Y)^2+(q.Z-sign*r.Z)^2+(q.W-sign*r.W)^2
    if diff<1e-12 then return target end
    local angle=4*math.asin(math.min(1,.5*math.sqrt(diff)))
    local a,b=g.km:TransformLocation(old,shaft.a),g.km:TransformLocation(old,shaft.b)
    local c,d=g.km:TransformLocation(target,shaft.a),g.km:TransformLocation(target,shaft.b)
    local function gap(u,v)
        return math.sqrt((u.X-v.X)^2+(u.Y-v.Y)^2+(u.Z-v.Z)^2)
    end
    local travel=math.max(gap(a,c),gap(b,d))
    if travel<.0001 then return target end
    local arc=math.max(gap(a,old.Translation),gap(b,old.Translation))*(1-math.cos(.5*angle))
    local ignore={pawn,g.actor}
    for actor in pairs(rig.actors) do if live(actor) then ignore[#ignore+1]=actor end end
    local function blocked(from,to,radius)
        return shaft.system:SphereTraceSingle(pawn,from,to,radius,0,true,ignore,0,g.hit,true,shaft.color,shaft.color,0)
    end
    -- One broad sweep in free space; only near scenery trace moving sections.
    if not blocked(a,b,shaft.radius+travel+arc) then return target end
    -- Bound chord error near geometry. In open space the preceding clearance
    -- check accepted the entire turn, including a fast wrist flick.
    if angle>math.rad(22) then
        target=g.km:TLerp(old,target,math.rad(22)/angle,0)
        c,d=g.km:TransformLocation(target,shaft.a),g.km:TransformLocation(target,shaft.b)
        arc=math.max(gap(a,old.Translation),gap(b,old.Translation))*(1-math.cos(math.rad(11)))
    end
    local fraction=1
    for i=0,shaft.steps do
        local t=i/shaft.steps
        local from=engine_vec(a.X+(b.X-a.X)*t,a.Y+(b.Y-a.Y)*t,a.Z+(b.Z-a.Z)*t)
        local to=engine_vec(c.X+(d.X-c.X)*t,c.Y+(d.Y-c.Y)*t,c.Z+(d.Z-c.Z)*t)
        if blocked(from,to,shaft.radius+arc) then
            local n=g.hit.ImpactNormal
            if n.X==0 and n.Y==0 and n.Z==0 then n=g.hit.Normal end
            local inward=(to.X-from.X)*n.X+(to.Y-from.Y)*n.Y+(to.Z-from.Z)*n.Z
            if g.hit.Time>.0001 or inward<-.0001 then
                fraction=math.min(fraction,math.max(0,g.hit.Time-.001))
                if fraction==0 then break end
            end
        end
    end
    return fraction<1 and g.km:TLerp(old,target,fraction,0) or target
end
function pickup.start_swept_grip(h,anchor,initial,hit,pawn)
    local root=h.root
    if not root:get_class():find_function('GetCollisionEnabled') then return end
    local mode=root:GetCollisionEnabled()
    if mode~=1 and mode~=3 then return end
    if root:GetCollisionResponseToChannel(0)~=2 and root:GetCollisionResponseToChannel(1)~=2 then return end
    local km=uevr.api:find_uobject('Class /Script/Engine.KismetMathLibrary'):get_class_default_object()
    local relative=km:ComposeTransforms(root:K2_GetComponentToWorld(),km:InvertTransform(anchor:K2_GetComponentToWorld()))
    local shaft=pawn and pickup.long_grip_axis(h.actor,root,km)
    h.actor:K2_DetachFromActor(1,1,1)
    h.attached=nil
    h.swept_grip={actor=h.actor,anchor=anchor,relative=relative,km=km,hit=hit,initial=initial,elapsed=0,shaft=shaft}
    h.actor:K2_SetActorTransform(initial,false,hit,true)
end
function pickup.move_swept_grip(h,dt,pawn)
    local g=h.swept_grip
    if not live(g.anchor) then h.swept_grip=nil;return end
    local target=g.km:ComposeTransforms(g.relative,g.anchor:K2_GetComponentToWorld())
    if g.initial then
        g.elapsed=g.elapsed+math.max(0,dt)
        local alpha=math.min(1,g.elapsed/.09)
        target=g.km:TLerp(g.initial,target,alpha,0)
        if alpha==1 then g.initial=nil end
    end
    if g.shaft then target=pickup.grip_rotation_target(g,h.root:K2_GetComponentToWorld(),target,pawn) end
    h.actor:K2_SetActorTransform(target,true,g.hit,false)
end
function pickup.adopt_part(h,side,part)
    h.loose_part=part;h.loose_hand=side=='l' and 0 or 1;h.actor=part;h.root=part.RootComponent
    h.grip_start=nil;h.npc_touch=nil
    state['item_grip_'..side]=pickup.grips.unclassified
end
function pickup.loose_pose(obj,driver,side)
    if not driver or not driver.wrist or not live(obj) then return end
    local anchor=rig.anchors[obj]
    if not live(anchor) then return end
    local a=obj:GetSocketLocation(bone_named(obj,'thumb_02_'..side) or driver.wrist)
    local b=obj:GetSocketLocation(driver.palm_index or driver.wrist)
    return engine_vec(.55*a.X+.45*b.X,.55*a.Y+.45*b.Y,.55*a.Z+.45*b.Z),obj:GetSocketRotation(driver.wrist)
end
function pickup.grab_part(pawn,h,side,driver,obj,limit,point)
    if not cfg.enabled or not state.hmd_active or state.loading or state.ui_blocked or state.interacting or
        h.actor or h.menu_visual or h.menu_def or h.colony_map or h.crossbow_hold or menu_pointer.blocking or menu_pointer.overlay or
        wheel.open or dialogue_input.active or not Core.melee_hand_free(side,state.melee_drawn,cfg.weapon_left,rig.support_hold) or
        not live(pickup.runtime) or pickup.runtime_pawn~=pawn then return false end
    local parts=pickup.runtime.LooseParts
    if not live(parts) then return false end
    local pos,angle=pickup.loose_pose(obj,driver,side)
    if not pos then return false end
    if point then limit=math.min(limit,Core.distance(diagnostic_vec(pos),point)) end
    local hand=side=='l' and 0 or 1
    local part=parts:GrabNear(hand,pos,limit)
    if not live(part) then return false end
    part:BindLoosePalm(hand,obj,driver.wrist)
    if not part:MoveLooseGrip(hand,pos,angle) then part:ReleaseLooseGrip(hand);return false end
    pickup.adopt_part(h,side,part);h.loose_source=obj;return true
end
function pickup.step(pawn,side,driver,obj)
    local h=pickup[side]
    if h.loose_part then
        local down=state['control_grip_'..side]
        if down==nil then down=state['grip_'..side] end
        local permitted=down and cfg.enabled and state.hmd_active and not state.loading and not state.ui_blocked and
            not state.interacting and not state.menu_active and not state.native_hands and not state.station_candidate and
            not menu_pointer.blocking and not menu_pointer.overlay and not wheel.open and not dialogue_input.active and
            Core.melee_hand_free(side,state.melee_drawn,cfg.weapon_left,rig.support_hold)
        local pos,angle
        if permitted then pos,angle=pickup.loose_pose(obj,driver,side) end
        if pos and live(h.loose_part) and h.loose_source~=obj then
            h.loose_part:BindLoosePalm(h.loose_hand,obj,driver.wrist);h.loose_source=obj
        end
        if not pos or not live(h.loose_part) or not h.loose_part:MoveLooseGrip(h.loose_hand,pos,angle) then
            pickup.release(h,false)
        end
        h.down=down==true;return
    end
    if h.swept_grip and h.swept_grip.actor~=h.actor then h.swept_grip=nil end
    if h.breath_time then
        h.breath_time=h.breath_time-math.max(0,state.grip_dt or 0)
        if h.breath_time<=0 then pickup.stop_breath(h) end
    end
    if h.last_draw then pickup.finish_draw(h,pawn,driver,obj) end
    if h.colony_map then h.down=true;return end
    local social=Core.social_hands(state,menu_pointer,dialogue_input.active)
    if social=='station' or Core.at_station(state) then
        -- A wheel visual represents an item still in the inventory. A world
        -- pickup retains its own actor and can be released with its native drop.
        if h.actor then pickup.release(h,true)
        elseif h.menu_def or h.menu_visual or h.consumption then pickup.clear_menu(h) end
        if h.purse then pickup.end_pouch(h,false) end
        if h.climb then pickup.release_climb_hand(h) end
        h.npc=nil;h.self_grab=nil;h.grip_start=nil;h.throw_motion=nil;h.down=true
        return
    end
    local hidden=state.station_candidate or state.menu_active or (state.native_hands~=nil or dialogue_input.active) and not social
    if live(h.menu_visual) then
        local pick_with_torch=state.native_hands=='pickup' and (h.menu_id or ''):lower()=='itmw_1h_torch'
            and not state.menu_active and not state.station_candidate
        if pick_with_torch then h.menu_visual:SetActorHiddenInGame(false)
        else h.menu_visual:SetActorHiddenInGame(hidden or (h.consumption and h.consumption.world and live(h.actor)) or false) end
    end
    if h.actor and not live(h.actor) then
        if h.lute then pickup.clear_menu(h) end
        h.actor=nil;h.root=nil;h.attached=nil;h.physics=nil;h.loose_id=nil;h.loose_def=nil
    end
    if h.lute and live(h.actor) and (h.lute.hidden==true)~=(hidden==true) then
        h.actor:SetActorHiddenInGame(hidden==true)
        h.lute.hidden=hidden==true
    end
    if h.swept_grip and live(h.actor) then pickup.move_swept_grip(h,state.grip_dt or 0,pawn) end
    if hidden then h.throw_motion=nil;if h.purse then pickup.end_pouch(h,false) end;h.down=true;return end
    if state.grip_dt and (h.actor or h.menu_visual or h.throw_motion) then
        pickup.track_throw(h,driver,obj,state.grip_dt)
    end
    local down=state['grip_'..side]==true
    -- UI and interaction contexts strip grip from the forwarded XInput
    -- packet. An object already in this hand belongs to the physical grip.
    if (h.actor or h.menu_def or h.npc) and state['control_grip_'..side]~=nil then
        down=state['control_grip_'..side]==true
    end
    local pressed=down and not h.down
    h.down=down
    if social then
        h.npc=nil;h.grip_start=nil;h.self_grab=nil
        if h.climb then pickup.release_climb_hand(h) end
        if h.purse then pickup.end_pouch(h,false) end
    end
    if rig.support_hold and side==rig.support_hold.side and down then h.grip_start=nil;return end
    if h.lute and h.menu_def then pickup.menu_step(pawn,h,side,driver,obj,down,pressed);return end
    if h.lute and h.lute.wait_grip then
        if down then h.lute.wait_grip=false else down=true end
    end
    if not social and (pressed or h.purse) and pickup.pouch_step(pawn,side,h,driver,obj,down,pressed) then return end
    if pressed and not social then
        h.grip_start=state.ticks;h.npc_grip_age=0
    elseif h.grip_start then
        h.npc_grip_age=(h.npc_grip_age or 0)+math.max(0,state.grip_dt or 1/60)
    end
    if not down or h.npc or h.climb or h.actor or h.menu_def or wheel.open then h.grip_start=nil end
    if h.consumption and h.consumption.world then
        pickup.step_consumption(pawn,h,down and cfg.enabled,driver,obj)
        if not down and h.actor then pickup.release(h,true) end
        return
    end
    if h.self_grab or h.npc or h.climb then return end
    local self_touch=h.self_touch
    if not social and pressed and not self_touch and not state.melee_drawn and h.contact and h.contact.tick==state.ticks and not h.npc_touch and not h.actor and not wheel.open then
        local other=pickup[side=='l' and 'r' or 'l']
        local pos=h.contact.solved_goal or h.contact.goal
        for _,key in ipairs({'palm','forearm'}) do
            local part=other.forearm
            local comp,near
            if key=='palm' and other.box_active then comp=other.palm_box;near=Core.distance(pos,other.box_center)<13
            elseif key=='forearm' and part and part.active then comp=part.comp;near=Core.distance(pos,part.mid)<part.length*.5+7 end
            if near and live(comp) then
                local gap=comp:GetClosestPointOnCollision(engine_vec(pos.x,pos.y,pos.z),{},'None')
                if gap and gap>=0 and gap<=3.2 then self_touch={comp=comp,tick=state.ticks,goal=pos};break end
            end
        end
    end
    if self_touch and state.ticks-self_touch.tick<=5 and down and h.grip_start and state.ticks-h.grip_start<=6 and
        not pickup[side=='l' and 'r' or 'l'].self_grab and not state.melee_drawn and not h.actor and not wheel.open and live(self_touch.comp) then
        local pos=h.contact.solved_goal or h.contact.goal
        local km=uevr.api:find_uobject('Class /Script/Engine.KismetMathLibrary'):get_class_default_object()
        h.self_grab={comp=self_touch.comp,offset=km:InverseTransformLocation(self_touch.comp:K2_GetComponentToWorld(),engine_vec(pos.x,pos.y,pos.z))}
        h.grip_start=nil;return
    end
    local surface=h.contact and h.contact.surface
    if not social and pickup.climb_enabled and pressed and not h.npc_touch and surface and surface.tick==state.ticks and cfg.enabled and not wheel.open and not dialogue_input.active and not state.melee_drawn and not h.actor and not h.menu_def then
        local tracking=pickup.climb_capture(pawn,side)
        if tracking then h.climb={actor=surface.actor,point=surface.point,normal=surface.normal,visual_point=surface.visual_point,tracking=tracking} end
        return
    end
    local touch=h.npc_touch
    local grip_window=h.grip_start and Core.npc_grip_search(h,down)
    local grip_hand_free=Core.melee_hand_free(side,state.melee_drawn,cfg.weapon_left,rig.support_hold)
    if pressed and not social and (touch or state.melee_drawn) and
        live(pickup.runtime) and live(pickup.runtime.LooseParts) and pickup.grab_part(pawn,h,side,driver,obj,5,touch and (touch.point or h.contact and h.contact.goal)) then return end
    if grip_window and touch and not (h.contact and (h.contact.cooldown or 0)>0) and cfg.enabled and not wheel.open and grip_hand_free and not dialogue_input.active and not h.actor and not h.menu_def and live(touch.mesh) and live(obj) then
        local pos=touch.point or (h.contact and (h.contact.solved_goal or h.contact.goal)) or Core.rebase_point(diagnostic_vec(obj:GetSocketLocation(driver.palm_index or driver.wrist)),sampled_base,snapshot)
        h.grip_start=nil
        if not touch.exact and not touch.corpse and touch.body and touch.point then
            -- A clothing hit near the forearm can report a torso bone. Only
            -- remap when the contact is inside the animated arm's narrow volume.
            local best=math.huge
            for _,part in ipairs(touch.body.parts) do
                if part[1]:match('^upperarm') or part[1]:match('^lowerarm') then
                    local a,b=pickup.body_socket(touch.body,part[1]),pickup.body_socket(touch.body,part[2])
                    local axis,v=Core.relative(b,a),Core.relative(touch.point,a)
                    local den=math.max(.001,axis.x*axis.x+axis.y*axis.y+axis.z*axis.z)
                    local u=math.max(0,math.min(1,(axis.x*v.x+axis.y*v.y+axis.z*v.z)/den))
                    local gap=Core.distance(touch.point,{x=a.x+u*axis.x,y=a.y+u*axis.y,z=a.z+u*axis.z})
                    if gap<=part[3]+1 and gap<best then best=gap;touch.bone=u>.9 and part[2] or part[1] end
                end
            end
        end
        touch.offset=Core.relative(pos,diagnostic_vec(touch.mesh:GetSocketLocation(touch.bone)))
        local km=uevr.api:find_uobject('Class /Script/Engine.KismetMathLibrary'):get_class_default_object()
        local frame=touch.mesh:GetSocketTransform(touch.bone,0)
        touch.local_point=diagnostic_vec(km:InverseTransformLocation(frame,engine_vec(pos.x,pos.y,pos.z)))
        local controller=rig.anchors[obj]
        if live(controller) then
            local p=Core.rebase_point(pos,snapshot,sampled_base)
            touch.controller_point=diagnostic_vec(km:InverseTransformLocation(controller:K2_GetComponentToWorld(),engine_vec(p.x,p.y,p.z)))
        end
        touch.skin=pickup.grip_surface(touch,km,frame)
        pickup.npc_grip_serial=(pickup.npc_grip_serial or 0)%1000000000+1
        touch.grip_serial=pickup.npc_grip_serial;touch.held_seconds=0
        h.npc=touch;return
    end
    if not h.actor and (h.menu_def or (wheel.open and pressed and not pickup.l.menu_def and not pickup.r.menu_def)) then
        pickup.menu_step(pawn,h,side,driver,obj,down,pressed);return
    end
    if wheel.open and not h.actor then return end
    local air_actor,air_point,air_gap
    if pickup.air and pickup.air.active() then
        if not h.actor and not social and cfg.enabled and not state.melee_drawn and not dialogue_input.active
            and driver and driver.wrist and live(obj) then
            local palm=obj:GetSocketLocation(driver.palm_index or driver.wrist)
            local point=Core.rebase_point(diagnostic_vec(palm),sampled_base,snapshot)
            local ok
            ok,air_actor,air_point,air_gap=pcall(pickup.air.hand,side,point,pressed,down,state.grip_dt or 0,state.ticks)
            if not ok then pickup.air.reset();air_actor=nil end
        else pickup.air.cancel(side) end
    end
    if not down or not cfg.enabled or (dialogue_input.active or state.melee_drawn) and not social or not driver or not driver.wrist or not live(obj) then
        if h.actor then
            local actor=h.actor
            local eligible=live(actor) and pickup.can_stow(actor)
            local in_zone=pickup.at_shoulder(obj,driver,side)
            local stash=not down and cfg.enabled and not dialogue_input.active and not state.melee_drawn and live(actor)
                and eligible and in_zone
            pcall(json.dump_file,'gothic_vr_stow_attempt.json',{version='0.3.297',eligible=eligible,position=pickup.stow_position,stash=stash,item=live(actor) and actor:get_full_name() or nil},4)
            if stash then
                pickup.release(h,false)
                local ok,before,after=pcall(pickup.stow,pawn,actor)
                pickup.status=ok and 'Предмет в инвентаре' or tostring(before)
                pcall(function() json.dump_file('gothic_vr_stow.json',{ok=ok,status=pickup.status,item=ok and before or nil,cleanup=after},4) end)
                if not ok and live(actor) and not (pickup.pending and pickup.pending.actor==actor) then actor:SetDrop(0,false,engine_vec(0,0,0))
            if actor:get_full_name():lower():find('torch',1,true) then pickup.torch(actor,false) end end
            else pickup.release(h,not down and cfg.enabled,h.throw_motion and h.throw_motion.velocity) end
        end
        return
    end
    if not social and h.loose_id and live(h.actor) and live(stable_body.tracker) then
        local head=diagnostic_vec(stable_body.tracker:K2_GetComponentLocation())
        head.z=head.z-9
        local wrist=diagnostic_vec(obj:GetSocketLocation(driver.wrist))
        local distance=Core.distance(head,wrist)
        local near,away=Core.mouth_zone(distance,h.loose_id)
        if away then h.consume_rearm=false end
        if near and not h.consume_rearm and not pickup.consuming_hand then
            pickup.attach_menu_visual(pawn,h,side,driver,obj,h.loose_id,h.loose_def,nil)
            h.menu_id=h.loose_id;h.menu_def=h.loose_def;h.menu_origin=nil;h.menu_edible=true
            h.menu_visual:SetActorHiddenInGame(true)
            if not pickup.begin_consumption(pawn,h,true) then pickup.clear_menu(h) end
            return
        end
    end
    if h.swept_grip and live(h.actor) then return end
    if h.attached and live(h.actor) then return end
    if not h.actor and not pressed and not air_actor then return end
    local wrist=Core.rebase_point(diagnostic_vec(obj:GetSocketLocation(driver.wrist)),sampled_base,snapshot)
    local hit=StructObject.new(uevr.api:find_uobject('ScriptStruct /Script/Engine.HitResult'))
    if (pressed or air_actor) and not h.actor then
        local cls=assert(uevr.api:find_uobject('Class /Script/G1R.ItemVisualWorld'),'Нет ItemVisualWorld')
        local best,contact_point,limit,center_gap=nil,nil,5,math.huge
        local km
        local function sample(name)
            local bone=bone_named(obj,name..'_'..side)
            return bone and Core.rebase_point(diagnostic_vec(obj:GetSocketLocation(bone)),sampled_base,snapshot) or wrist
        end
        local thumb,index=sample('thumb_02'),sample('index_01')
        local grip={x=.55*thumb.x+.45*index.x,y=.55*thumb.y+.45*index.y,z=.55*thumb.z+.45*index.z}
        local query=engine_vec(grip.x,grip.y,grip.z)
        local none=uevr.api:find_uobject('Class /Script/Engine.KismetStringLibrary'):get_class_default_object():Conv_StringToName('None')
        local world=pawn:get_outer():get_outer()
        -- A buffered catch only tests tracked airborne items. Nearby resting
        -- props can still be selected exclusively on the original grip edge.
        local buffered=air_actor and not pressed
        for _,actor in ipairs(not buffered and pickup.near_items(pawn) or {}) do
            if live(actor) and not rig.actors[actor] and actor:get_outer() and actor:get_outer():get_outer()==world and live(actor.RootComponent) and not actor.bHidden and actor~=pickup[side=='l' and 'r' or 'l'].actor and (not social or actor:is_a(cls) and not live(actor.RootComponent.AttachParent)) then
                local near=diagnostic_vec(actor:K2_GetActorLocation())
                local dist=Core.distance(grip,near)
                local center=dist
                local named_lute=dist<96 and actor:get_full_name():lower():find('itmi_lute',1,true)
                if named_lute then
                    local mesh=pickup.lute_mesh(actor)
                    if mesh then
                        km=km or uevr.api:find_uobject('Class /Script/Engine.KismetMathLibrary'):get_class_default_object()
                        local p=diagnostic_vec(km:InverseTransformLocation(mesh:K2_GetComponentToWorld(),query))
                        dist=pickup.lute_shape.grasp_gap(p)
                    end
                elseif actor.RootComponent.Mobility~=2 then dist=math.huge
                elseif dist<70 then
                    local ok,d,q=pcall(function()
                        local comp=actor:GetCollisionComponent()
                        local out={}
                        local value=comp:GetClosestPointOnCollision(query,out,none)
                        return value,out.result or out
                    end)
                    if ok and type(d)=='number' and d>=0 then
                        if d==0 and dist<18 then dist=0;near=grip
                        elseif d>0 and (q.X or q.x) then near=diagnostic_vec(q);dist=Core.distance(grip,near) end
                    end
                end
                if dist<limit or best and dist==limit and
                    (center<center_gap or center==center_gap and actor:get_full_name()<best:get_full_name()) then
                    best,limit,center_gap,contact_point=actor,dist,center,near
                end
            end
        end
        if air_actor and (not best or air_actor==best or air_gap<limit) then
            best,contact_point=air_actor,air_point
        end
        if pressed and not social and live(pickup.runtime) and live(pickup.runtime.LooseParts) and pickup.grab_part(pawn,h,side,driver,obj,
            air_actor==best and air_gap and math.min(limit,air_gap) or limit) then return end
        if not best then pickup.status='Подведите большой и указательный пальцы к предмету';pcall(function() json.dump_file('gothic_vr_pickup.json',{version='0.3.297',hand=side,status=pickup.status},4) end);return end
        local root=best.RootComponent
        local def,id
        if pickup.can_stow(best) then
            def=best:GetItemDefinition():get_class()
            id=def:get_full_name():match('%.(It[%w_]+)$')
        end
        local is_lute=id=='ItMi_Lute' or best:get_full_name():lower():find('itmi_lute',1,true)~=nil
        local transfer=is_lute and side=='r'
        local original
        if is_lute then
            local left=pickup.l
            if not rig.hand_driver or not live(rig.clone) or not live(rig.anchors[rig.clone]) or left.actor or left.menu_visual or
                left.purse or left.npc or left.climb or left.self_grab or state.bow_active then
                pickup.status='Для лютни нужна свободная левая рука';return
            end
            h,side,driver,obj=left,'l',rig.hand_driver,rig.clone
            wrist=Core.rebase_point(diagnostic_vec(obj:GetSocketLocation(driver.wrist)),sampled_base,snapshot)
            original={mobility=root.Mobility,transform=root:K2_GetComponentToWorld(),hit=hit}
            if root.Mobility~=2 then root:SetMobility(2) end
        end
        local loc=diagnostic_vec(best:K2_GetActorLocation())
        h.offset=Core.relative(loc,wrist);h.root=root;h.actor=best
        if pickup.air and pickup.air.active() then pickup.air.remove(best);pickup.air.cancel(side) end
        h.loose_id=nil;h.loose_def=nil;h.consume_rearm=false
        if id and not is_lute and pickup.consumable_data().items[id] then h.loose_id=id;h.loose_def=def end
        h.stage='проверка физики'
        local strings=uevr.api:find_uobject('Class /Script/Engine.KismetStringLibrary'):get_class_default_object()
        local no_bone=strings:Conv_StringToName('None')
        h.physics=root:get_class():find_function('IsSimulatingPhysics') and root:IsSimulatingPhysics(no_bone) or false
        if original then original.physics=h.physics end
        if h.physics then root:SetSimulatePhysics(false) end
        local anchor=rig.anchors[obj]
        if live(anchor) and best:get_class():find_function('K2_AttachToComponent') and best:get_class():find_function('K2_DetachFromActor') then
            -- Unit-scale controller anchor. Keep the object's world pose at the instant of grip.
            local ok,attached=pcall(function() return best:K2_AttachToComponent(anchor,no_bone,1,1,1,false) end)
            h.attached=ok and (attached==true or root.AttachParent==anchor)
            if h.attached then
                if is_lute then
                    km=km or uevr.api:find_uobject('Class /Script/Engine.KismetMathLibrary'):get_class_default_object()
                    local fitted,err=pcall(pickup.hold_lute,pawn,h,best,obj,driver,km)
                    if fitted then
                        h.lute.wait_grip=transfer and not state.grip_l
                        pickup.status='Лютня в левой руке'
                    else
                        pickup.undo_world_lute(h,original,err)
                    end
                    pcall(json.dump_file,'gothic_vr_pickup.json',{hand=side,status=pickup.status,item='ItMi_Lute'},4)
                    return
                end
                local initial=root:K2_GetComponentToWorld()
                if best:get_full_name():lower():find('torch',1,true) then pcall(pickup.orient_torch,best,obj,driver);pickup.torch(best,true) end
                -- Move the actual touched surface to the palm. Actor bounds can include
                -- distant interaction volumes on placed world items.
                local target=diagnostic_vec(obj:GetSocketLocation(driver.palm_index or driver.wrist))
                local p=diagnostic_vec(obj:GetSocketLocation(driver.palm_pinky or driver.wrist))
                local w=diagnostic_vec(obj:GetSocketLocation(driver.wrist))
                local q=contact_point or loc
                if not best:get_full_name():lower():find('torch',1,true) then
                    best:K2_SetActorLocation(engine_vec(loc.x-q.x+.35*w.x+.4*target.x+.25*p.x,loc.y-q.y+.35*w.y+.4*target.y+.25*p.y,loc.z-q.z+.35*w.z+.4*target.z+.25*p.z),false,hit,true)
                else pickup.try_fit(best,obj,driver,side,false) end
                local grip_id=id or def and def:get_full_name():match('%.([%w_]+)$')
                pickup.apply_item_grip(best,obj,driver,side,grip_id,'world')
                -- Special instruments and burning torches have dedicated moving
                -- geometry and effects. Keep their established attachment rules.
                if not best:get_full_name():lower():find('torch',1,true) then
                    pickup.start_swept_grip(h,anchor,initial,hit,pawn)
                end
                if state.grip_dt then pickup.track_throw(h,driver,obj,state.grip_dt) end
            end
        end
        if is_lute then
            pickup.undo_world_lute(h,original,'Лютня осталась на месте: не удалось закрепить к левой руке')
            return
        end
        pickup.status=(h.swept_grip and 'Хват с коллизией: ' or h.attached and 'Привязан к контроллеру: ' or 'Перенос по кадрам: ')..best:get_full_name()
        pcall(function() json.dump_file('gothic_vr_pickup.json',{version='0.3.297',hand=side,status=pickup.status},4) end)
    end
    if not live(h.actor) then pickup.release(h);return end
    if h.attached or h.swept_grip then return end
    local offset=h.offset
    h.stage='перенос предмета'
    h.actor:K2_SetActorLocation(engine_vec(wrist.x+offset.x,wrist.y+offset.y,wrist.z+offset.z),true,hit,false)
end
-- Identify the input actually bound to the player's ordinary sword attack.
local attack_probe={status=''}
local function write_attack_sample(phase)
    local report=attack_probe.report
    report.phase=phase
    report.tick=state.ticks
    local ok,result=pcall(function() return json.dump_file('gothic_vr_attack_input.json',report,4) end)
    if not ok or result~=true then
        attack_probe.status='Ошибка записи отчёта: '..tostring(result)
        print('[GothicVR] '..attack_probe.status)
        return false
    end
    return true
end
local function sample_attack_input(pawn,dt)
    if not attack_probe.remaining then return end
    local ok,err=pcall(function()
        local report=attack_probe.report
        if not attack_probe.actions then
            local cls=assert(uevr.api:find_uobject('Class /Script/EnhancedInput.InputAction'),'Нет класса InputAction')
            attack_probe.library=assert(uevr.api:find_uobject('Class /Script/EnhancedInput.EnhancedInputLibrary'),'Нет EnhancedInputLibrary'):get_class_default_object()
            attack_probe.actions={}
            for _,action in ipairs(cls:get_objects_matching(false)) do
                local name=action:get_full_name()
                report.loaded[#report.loaded+1]=name
                if name:find('/Game/Inputs/Actions/',1,true) then
                    attack_probe.actions[#attack_probe.actions+1]={action=action,name=name}
                end
            end
            local c=uevr.api:get_player_controller(0)
            local enhanced=assert(uevr.api:find_uobject('Class /Script/EnhancedInput.EnhancedInputComponent'))
            attack_probe.inputs={}
            for _,owner in ipairs({pawn,c}) do
                local input=owner.InputComponent
                if input and input:is_a(enhanced) then attack_probe.inputs[#attack_probe.inputs+1]=input end
            end
            report.components=#attack_probe.inputs
        end
        for _,input in ipairs(attack_probe.inputs) do
            if live(input) then
                for _,entry in ipairs(attack_probe.actions) do
                    if not entry.failed and live(entry.action) then
                        local success,v=pcall(function() return attack_probe.library:Conv_InputActionValueToAxis3D(input:GetBoundActionValue(entry.action)) end)
                        if not success or not v then
                            report.read_errors=report.read_errors or {}
                            report.read_errors[entry.name]=tostring(v)
                            entry.failed=true
                        elseif math.abs(v.X)+math.abs(v.Y)+math.abs(v.Z)>0.01 then
                            report.active[entry.name]=(report.active[entry.name] or 0)+1
                        end
                    end
                end
            end
        end
    end)
    attack_probe.remaining=attack_probe.remaining-dt
    if not ok or attack_probe.remaining<=0 then
        local report=attack_probe.report
        if not ok then report.error=tostring(err) end
        if write_attack_sample(ok and 'finished' or 'error') then attack_probe.status='Отчёт о кнопке атаки записан' end
        attack_probe.remaining=nil;attack_probe.actions=nil;attack_probe.inputs=nil
    elseif not attack_probe.next_save or attack_probe.remaining<=attack_probe.next_save then
        write_attack_sample('recording')
        attack_probe.next_save=attack_probe.remaining-1
    end
end
local quest_capture
local function save_quest_capture()
    local r=quest_capture
    pcall(json.dump_file,'gothic_vr_quest_b.json',{
        version='0.3.297',phase=r.phase,truncated=r.truncated,polls=r.polls,events=r.events,error=r.error,mappings=r.mappings,contexts=r.contexts,key_events=r.key_events,key_error=r.key_error,map_error=r.map_error,callbacks=r.callbacks},4)
end
local attack_trial={status='',offset=0}
local function trial_log(status)
    attack_trial.status=status
    pcall(json.dump_file,'gothic_vr_attack_trial.json',{
        version='0.3.297',status=status,mask=attack_trial.mask or 16384,direction=attack_trial.direction,index=0,
        pressed_polls=attack_trial.polls,released=attack_trial.released,
        error=attack_trial.error},4)
end
local function trial_packet(index,packet)
    local t=attack_trial
    if index~=0 or not packet or not (t.hold or t.wait_release or t.offset~=0) then return end
    local g=packet.Gamepad or packet.gamepad
    if t.hold then
        if t.polls==0 then t.offset=t.offset+1 end
        -- Preserve every other button and both sticks. Add only the observed bit.
        local mask=t.mask or 16384
        if math.floor(g.wButtons/mask)%2==0 then g.wButtons=g.wButtons+mask end
        t.polls=t.polls+1
    elseif t.wait_release then
        -- The new physical packet supplies the released state, even if B is held manually.
        t.wait_release=nil;t.offset=t.offset+1;t.released=true;t.pending_log=true
    end
    if t.offset~=0 then packet.dwPacketNumber=(packet.dwPacketNumber+t.offset)%4294967296 end
end
local function release_attack_key(dt)
    local t=attack_trial
    if not dt then t.delay=nil end
    if t.hold then
        t.hold=t.hold-(dt or t.hold)
        if t.hold<=0 then
            t.hold=nil
            if t.polls>0 then t.wait_release=true
            else trial_log('За время нажатия нет опросов контроллера 0') end
        end
    end
    if t.pending_log then
        t.pending_log=nil;trial_log(t.error or 'Тест XInput завершён')
    end
end
local function begin_attack_press(direction)
    if dialogue_input.active then return false end
    local t=attack_trial
    if t.hold or t.wait_release then return false end
    local mask=direction and Core.attack_mask(direction) or 16384
    if direction and not Core.attack_mask(direction) then return false end
    t.mask=mask;t.direction=direction
    t.polls=0;t.released=false;t.error=nil;t.hold=0.15
    trial_log('Ожидание опроса контроллера 0')
    return true
end
local function run_attack_trial(pawn,dt)
    local t=attack_trial
    if not t.delay then return end
    if pawn~=t.pawn or not cfg.weapon or not live(rig.weapon) then
        t.delay=nil;trial_log('Тест отменён: нужен меч в руке');return
    end
    t.delay=t.delay-dt
    if t.delay>0 then return end
    t.delay=nil
    begin_attack_press()
end
if cb.on_xinput_get_state then
    cb.on_xinput_get_state(function(ret,index,packet)
        if state.cinema then return end -- Gothic owns cinematic skip/hold input.
        if index==0 and packet then
            local world=not state.loading and not state.menu_active and not state.ui_blocked and not state.interacting and
                not state.native_hands and not state.downed_pawn and not state.furniture_pawn and
                not menu_pointer.blocking and not menu_pointer.overlay and
                not dialogue_input.active and not wheel.open and (menu_pointer.close_grace or 0)<=0
            local g=packet.Gamepad or packet.gamepad
            local enabled=cfg.enabled and state.hmd_active
            state.palm_input_tick=world and enabled and state.ticks or nil
            state.finger_trigger_l=enabled and g.bLeftTrigger and g.bLeftTrigger/255 or nil
            local settings=menu_pointer.vr_settings
            if settings and settings.input(g,enabled and not state.loading and not menu_pointer.overlay
                and menu_pointer.menu_kind=='pause' and menu_pointer.widget_kind=='pause' and menu_pointer.widget or nil) then return end
            state.finger_trigger_r=enabled and (g.bRightTrigger or 0)/255 or nil
            local held_map=pickup.l.colony_map
            Core.map_pencil_input(g,state,held_map,enabled and not state.menu_active and not menu_pointer.blocking and not dialogue_input.active)
            menu_pointer.gameover_input(g,state.loading and (state.death_menu or state.frontend_menu))
            if menu_pointer.save_buttons or menu_pointer.save_lt or menu_pointer.save_rt then menu_pointer.release_save_input(g) end
            local social=Core.social_hands(state,menu_pointer,dialogue_input.active)
            if enabled and social=='station' and state.station_session and state.station_session.kind=='waterpipe' then
                -- Native sitting/cancel actions keep their normal buttons and stick.
                state.control_grip_l=math.floor(g.wButtons/256)%2==1
                state.control_grip_r=math.floor(g.wButtons/512)%2==1
                state.social_input='station';state.wheel_toggle=false
                walk_input.x=0;walk_input.y=0;walk_input.age=1;smooth_turn.axis=0
                return
            end
            if social=='station' then world=false end
            local speaking=dialogue_input.active and not state.loading and not state.downed_pawn and
                not menu_pointer.blocking and not menu_pointer.trading and not menu_pointer.overlay and (menu_pointer.close_grace or 0)<=0
            local context=speaking and 'dialogue' or social or (world and 'world') or (wheel.open and not state.loading and 'wheel') or 'blocked'
            if social=='furniture' and wheel.open then context='wheel' end
            local weapon=state.crossbow_active and 'crossbow' or state.bow_active and 'bow' or
                state.magic_holding and 'magic' or (state.melee_drawn or state.fists_drawn) and 'melee'
            local held_item=(pickup.l.menu_edible and pickup.l.menu_def) or (pickup.r.menu_edible and pickup.r.menu_def)
            Core.play_controls(g,state,enabled,context,weapon,held_item,pickup)
            Core.weapon_click(g,state,enabled,world)
            if state.crossbow_active or pickup.crossbow_load then
                Core.crossbow_input(state.crossbow_input,g,world and enabled and state.crossbow_active,
                    pickup.crossbow_load and pickup.crossbow_load.phase)
            end
            state.social_input=enabled and social or false
            -- The wheel is a world-space VR menu. Suppress vanilla lock-on here too.
            if wheel.open and cfg.enabled and state.hmd_active and math.floor(g.wButtons/128)%2==1 then g.wButtons=g.wButtons-128 end
        end
        if index==0 and packet and packet.dwPacketNumber then
            -- Force an XInput release when a menu closes with a stationary held stick.
            if menu_pointer.input_serial then packet.dwPacketNumber=(packet.dwPacketNumber+menu_pointer.input_serial)%4294967296 end
            local key=state.swim_key
            if state.loading or not cfg.enabled or not state.hmd_active or state.menu_active or menu_pointer.active or wheel.open or dialogue_input.active
                or (key and Core.profile_clock()>(state.swim_deadline or 0)) then key=nil end
            if key~=state.swim_polled_key then
                state.swim_serial=(state.swim_serial or 0)+1;state.swim_polled_key=key
            end
            if state.swim_serial then packet.dwPacketNumber=(packet.dwPacketNumber+state.swim_serial)%4294967296 end
        end
        if state.loading then
            if (state.death_menu or state.frontend_menu) and menu_pointer.blocking and index==0 and packet then
                local g=packet.Gamepad or packet.gamepad
                menu_pointer.input_age=0;menu_pointer.click_input(g)
                menu_pointer.back(g)
                menu_pointer.route_sticks(g,menu_pointer.overlay and 'blocked' or menu_pointer.menu_kind)
                if menu_pointer.active then g.bRightTrigger=0;g.bLeftTrigger=0 end
            end
            return
        end
        if index==0 and packet then
            menu_pointer.input_age=0
            local g=packet.Gamepad or packet.gamepad
            menu_pointer.recipe_buttons(g,cfg.enabled and state.hmd_active and not dialogue_input.active)
            local raw_a=math.floor(g.wButtons/4096)%2==1
            local a=raw_a
            -- The same physical button opens a corpse in the world and takes
            -- a row in DT_Input_Chests. Keep a held press with its first owner.
            local loot=not not (cfg.enabled and state.hmd_active and menu_pointer.blocking and menu_pointer.menu_kind=='loot')
            if not raw_a or not cfg.enabled or not state.hmd_active then state.loot_hold_a=nil
            elseif loot~=(state.loot_input or false) and state.trace_a_down then state.loot_hold_a=true end
            state.loot_input=loot
            if state.loot_hold_a then g.wButtons=g.wButtons-4096;a=false end
            local flow=menu_pointer.conversation
            if flow and flow.can_skip and dialogue_input.active and a and not state.trace_a_down and
                not state.menu_active and not menu_pointer.overlay and not menu_pointer.blocking and not wheel.open then
                flow.skip=flow.widget;state.skip_a_held=true
            end
            if state.skip_a_held and a then g.wButtons=g.wButtons-4096
            elseif not a then state.skip_a_held=nil end
            if a and not state.trace_a_down and cfg.enabled and state.hmd_active and not state.menu_active
                and not menu_pointer.active and not menu_pointer.blocking and state.social_input~='station' and not state.seated and not dialogue_input.active and not wheel.open and not state.melee_drawn then state.trace_interact=true end
            state.trace_a_down=raw_a
            local dialogue=dialogue_input.active and not menu_pointer.blocking and not menu_pointer.trading
            menu_pointer.input(g,cfg.enabled and state.hmd_active,dialogue,state.social_input=='station')
            menu_pointer.slot_input(packet.Gamepad or packet.gamepad)
            local vr_input=cfg.enabled and state.hmd_active
            if vr_input and state.social_input=='station' then
                local x=math.floor(g.wButtons/8192)%2==1
                state.wheel_toggle=false;state.wheel_b=state.control_b
                state.grip_l=math.floor(g.wButtons/256)%2==1
                state.grip_r=math.floor(g.wButtons/512)%2==1
                state.use_held=nil;state.use_trigger_down=state.control_rt
                local cook=not x and math.floor(g.wButtons/4096)%2==1
                g.wButtons=(x and 8192 or 0)+(cook and 4096 or 0)
                menu_pointer.route_sticks(g,x and 'blocked' or 'crafting')
                g.bRightTrigger=0;g.bLeftTrigger=0
                walk_input.x=0;walk_input.y=0;walk_input.age=1;smooth_turn.axis=0;smooth_turn.age=1
                state.vertical_action=nil;state.vertical_zone=0
                return
            end
            if vr_input and state.social_input and not menu_pointer.blocking then
                local g=packet.Gamepad or packet.gamepad
                local buttons=g.wButtons
                local b=math.floor(buttons/16384)%2==1
                if b and not state.wheel_b then state.wheel_toggle=true;state.wheel_pressed_at=Core.profile_clock() end
                state.wheel_b=b
                state.grip_l=math.floor(buttons/256)%2==1;state.grip_r=math.floor(buttons/512)%2==1
                g.wButtons=buttons-(b and 16384 or 0)-(state.grip_l and 256 or 0)-(state.grip_r and 512 or 0)
                walk_input.x=0;walk_input.y=0;walk_input.age=1;smooth_turn.axis=0;smooth_turn.age=1
                state.vertical_zone=0;state.vertical_action=nil
                if state.social_input=='furniture' and state.seated then
                    local trigger=state.control_rt==true
                    if trigger and not state.use_trigger_down and not state.mute_rt and not wheel.open
                        and pickup.r.menu_edible and not pickup.l.colony_map then state.use_held=true end
                    state.use_trigger_down=trigger
                end
                if not dialogue then menu_pointer.route_sticks(g,'blocked');return end
            end
            if vr_input and not dialogue and (menu_pointer.blocking or state.interacting or state.ui_blocked or (menu_pointer.close_grace or 0)>0) then
                local g=packet.Gamepad or packet.gamepad
                state.wheel_b=menu_pointer.back(g)
                state.wheel_toggle=false
                menu_pointer.click_input(g)
                local kind=menu_pointer.blocking and menu_pointer.menu_kind
                if not kind or (not menu_pointer.widget_menu and not menu_pointer.inventory_transition) or
                    (menu_pointer.close_grace or 0)>0 or menu_pointer.overlay then kind='blocked' end
                menu_pointer.route_sticks(g,kind)
                if menu_pointer.active then g.bRightTrigger=0;g.bLeftTrigger=0 end
                walk_input.x=0;walk_input.y=0;walk_input.age=1;smooth_turn.axis=0;smooth_turn.age=1
                state.vertical_action=nil;state.vertical_zone=0;state.grip_l=false;state.grip_r=false
                return
            end
            if vr_input and not dialogue then menu_pointer.route_sticks(packet.Gamepad or packet.gamepad,nil) end
            if cfg.enabled and state.hmd_active and not dialogue_input.active then
                local g=packet.Gamepad or packet.gamepad
                local zone,action=Core.vertical_stick(g.sThumbRY,state.vertical_zone or 0)
                state.vertical_zone=zone
                if action then state.vertical_action=action end
                g.sThumbRY=0
            else state.vertical_zone=0;state.vertical_action=nil end
        end
        if index==0 and packet and cfg.enabled and state.hmd_active and dialogue_input.active then
            local g=packet.Gamepad or packet.gamepad
            menu_pointer.hold_right=math.max(math.abs(g.sThumbRX),math.abs(g.sThumbRY))>8500
            menu_pointer.hold_left=math.max(math.abs(g.sThumbLX),math.abs(g.sThumbLY))>8500
            local signature=tostring(g.sThumbRY)..':'..tostring(g.wButtons)
            if signature~=dialogue_input.input_signature then
                dialogue_input.input_signature=signature
                dialogue_input.last_y=g.sThumbRY;dialogue_input.last_buttons=g.wButtons
                dialogue_input.dirty=true
            end
            Core.dialogue_packet(g,dialogue_input)
            walk_input.x=0;walk_input.y=0;walk_input.age=1
            smooth_turn.axis=0;smooth_turn.age=1
            return
        end
        if index==0 and packet and cfg.vr_walk and cfg.enabled and state.hmd_active and walk_input.active then
            local g=packet.Gamepad or packet.gamepad
            walk_input.x=g.sThumbLX;walk_input.y=g.sThumbLY;walk_input.age=0
            g.sThumbLX=0;g.sThumbLY=0
        end
        if index==0 and packet and cfg.smooth_turn and cfg.enabled and state.hmd_active then
            local g=packet.Gamepad or packet.gamepad
            smooth_turn.axis=Core.turn_input(g.sThumbRX);smooth_turn.age=0
            g.sThumbRX=0 -- avoid applying both Gothic's camera orbit and our VR turn
        end
        if index==0 and packet and cfg.enabled and state.hmd_active then
            local g=packet.Gamepad or packet.gamepad
            state.grip_l=math.floor(g.wButtons/256)%2==1
            state.grip_r=math.floor(g.wButtons/512)%2==1
            g.wButtons=g.wButtons-(state.grip_l and 256 or 0)-(state.grip_r and 512 or 0)
        end
        if index==0 and packet and cfg.enabled and state.hmd_active then
            local g=packet.Gamepad or packet.gamepad
            local down=math.floor(g.wButtons/16384)%2==1
            if down and not state.wheel_b and not state.native_hands then state.wheel_toggle=true;state.wheel_pressed_at=Core.profile_clock() end
            state.wheel_b=down
            if down then g.wButtons=g.wButtons-16384 end
        end
        if index==0 and packet and cfg.enabled and state.hmd_active and not dialogue_input.active then
            local g=packet.Gamepad or packet.gamepad
            state.bow_trigger=g.bRightTrigger>90
            if state.bow_active then g.bRightTrigger=Core.bow_trigger_packet(pickup.bow,state.ticks) end
            local trigger=g.bRightTrigger>90
            if trigger and not state.use_trigger_down then state.use_held=true end
            state.use_trigger_down=trigger
        end
        local ok_trial,err_trial=pcall(trial_packet,index,packet)
        if not ok_trial then
            attack_trial.error=tostring(err_trial);attack_trial.hold=nil;attack_trial.wait_release=nil
            attack_trial.offset=0;attack_trial.pending_log=true
        end
        if index==0 and packet and cfg.enabled and state.hmd_active and state.melee_drawn then
            local g=packet.Gamepad or packet.gamepad
            g.wButtons=g.wButtons%4096
        end
        if index==0 and packet and cfg.enabled and state.hmd_active and not dialogue_input.active then
            local g=packet.Gamepad or packet.gamepad
            if state.magic_holding then
                Core.magic_packet(g,state.magic_fire_key,state.magic_ready)
            elseif (pickup.r.menu_edible and pickup.r.menu_def) or (pickup.l.menu_edible and pickup.l.menu_def) then
                g.bRightTrigger=0
            end
        end
        if index==0 and packet and state.swim_polled_key then Core.apply_swim_key(packet.Gamepad or packet.gamepad,state.swim_polled_key) end
        local r=quest_capture
        if not r or r.phase~='recording' then return end
        r.callbacks=(r.callbacks or 0)+1
        if not packet or r.error then return end
        r.polls=r.polls+1
        local ok,err=pcall(function()
            local g=packet.Gamepad or packet.gamepad
            local buttons=assert(g.wButtons,'Нет маски кнопок XInput')
            local lt,rt=g.bLeftTrigger,g.bRightTrigger
            local signature=Core.input_signature(g)
            if r.last[index]~=signature then
                r.last[index]=signature
                if #r.events<1200 then
                    r.events[#r.events+1]={t=r.elapsed,index=index,buttons=buttons,lt=lt,rt=rt,
                        lx=g.sThumbLX,ly=g.sThumbLY,rx=g.sThumbRX,ry=g.sThumbRY}
                else r.truncated=true
                end
            end
        end)
        if not ok then r.error=tostring(err) end
    end)
end
local function sample_game_keys(r)
    local api=uevr.api
    local pc=assert(api:get_player_controller(0))
    if not r.keys then
        r.keys={};r.key_events={};r.contexts={};r.mappings={}
        local function add(name,key)
            if name and name~='None' then r.keys[name]=key end
        end
        local ok,err=pcall(function()
            local cls=assert(api:find_uobject('Class /Script/EnhancedInput.InputMappingContext'))
            for _,ctx in ipairs(cls:get_objects_matching(false)) do
                local path=ctx:get_full_name()
                r.contexts[#r.contexts+1]=path
                local success,why=pcall(function()
                    for _,m in ipairs(ctx.Mappings or {}) do
                        local action=m.Action and m.Action:get_full_name()
                        if action and action:find('/Inputs/Actions/Attacks/',1,true) then
                            local key=m.Key
                            local name=key.KeyName:to_string()
                            r.mappings[#r.mappings+1]={context=path,action=action,key=name}
                            add(name,key)
                        end
                    end
                end)
                if not success then r.map_error=tostring(why) end
            end
        end)
        if not ok then r.map_error=tostring(err) end
        local kind=assert(api:find_uobject('ScriptStruct /Script/InputCore.Key'))
        local lib=api:find_uobject('Class /Script/Engine.KismetStringLibrary'):get_class_default_object()
        for _,name in ipairs({'Gamepad_FaceButton_Right','Gamepad_FaceButton_Left','Gamepad_FaceButton_Top','Gamepad_FaceButton_Bottom',
            'Gamepad_RightTrigger','Gamepad_LeftTrigger','Gamepad_RightShoulder','Gamepad_LeftShoulder','LeftMouseButton','RightMouseButton'}) do
            if not r.keys[name] then
                local k=StructObject.new(kind)
                k.KeyName=lib:Conv_StringToName(name)
                add(name,k)
            end
        end
        r.down={}
    end
    for name,key in pairs(r.keys) do
        local down=pc:IsInputKeyDown(key)
        if down~=r.down[name] and (down or r.down[name]) and #r.key_events<160 then
            r.key_events[#r.key_events+1]={key=name,pressed=down,t=r.elapsed}
        end
        r.down[name]=down
    end
end
local function update_quest_capture(dt)
    local r=quest_capture
    if not r or r.phase=='finished' then return end
    r.elapsed=r.elapsed+dt
    if r.phase=='recording' and not r.key_error then
        local ok,err=pcall(sample_game_keys,r)
        if not ok then r.key_error=tostring(err) end
    end
    if r.elapsed>=11 then r.phase='finished';save_quest_capture()
    elseif r.elapsed>=2 and r.phase=='armed' then r.phase='recording';save_quest_capture()
    elseif r.elapsed>=r.next_save then r.next_save=r.elapsed+1;save_quest_capture() end
end
-- Manual, bounded lookup only. Never enumerate all UFunctions/ScriptStructs.
local damage_api_probe={pending=false,status='API урона: проверка ещё не запускалась'}
local function probe_damage_api()
    damage_api_probe.pending=false
    local report={version='0.3.297',mode='exact_lookup_only',entries={}}
    local function save()
        local ok,result=pcall(json.dump_file,'gothic_vr_damage_api.json',report,4)
        return ok and result~=false
    end
    local function inspect(path,method)
        report.stage=path..(method and (':'..method) or '')
        if not save() then error('Не удалось записать этап диагностики') end
        local row={path=path,method=method}
        report.entries[#report.entries+1]=row
        local ok,err=pcall(function()
            local obj=uevr.api:find_uobject(path)
            row.found=obj~=nil
            if not obj then return end
            if method then
                obj=obj:find_function(method)
                row.method_found=obj~=nil
                if not obj then return end
            end
            row.resolved=obj:get_full_name()
            if not method then row.note='Structure found; field enumeration not supported';return end
            row.properties={}
            local prop=obj:get_child_properties()
            local seen={}
            while prop and #row.properties<40 and not seen[prop] do
                seen[prop]=true
                row.properties[#row.properties+1]={name=prop:get_fname():to_string(),type=prop:get_class():get_name()}
                prop=prop:get_next()
            end
            row.truncated=prop~=nil
        end)
        if not ok then row.error=tostring(err) end
        save()
    end
    local ok,err=pcall(function()
        -- Candidate native library names; absent candidates are reported, never scanned for.
        for _,name in ipairs({'GothicGAS','GothicGASLibrary','GothicGASFunctionLibrary','GothicAbilitySystemLibrary'}) do
            inspect('Class /Script/G1R.'..name,'ApplyDamageTo')
        end
        inspect('ScriptStruct /Script/G1R.GameplayEffectContext_HitResponse')
        inspect('Class /Script/G1R.CarryComponent','GetEquippedItemDefinition')
    end)
    report.stage='finished';report.error=not ok and tostring(err) or nil
    damage_api_probe.status=save() and (ok and 'Отчёт API урона записан' or 'Ошибка проверки API урона') or 'Не удалось сохранить отчёт API урона'
end

local damage_prepare={pending=false,status='Данные удара: проверка ещё не запускалась'}
local function probe_damage_payload()
    damage_prepare.pending=false
    local report={version='0.3.297',damage_called=false}
    local function stage(name)
        report.stage=name
        local ok,result=pcall(json.dump_file,'gothic_vr_damage_payload.json',report,4)
        assert(ok and result~=false,'Не удалось сохранить этап проверки')
    end
    local ok,err=pcall(function()
        stage('pawn_and_weapon')
        local pawn=assert(uevr.api:get_local_pawn(0),'Загрузите сохранение')
        local carry=assert(pawn:GetCarryComponent(),'Нет CarryComponent')
        local visual=assert(carry:GetItemVisual(),'Достаньте меч')
        local definition=assert(carry:GetEquippedItemDefinition(),'Нет определения оружия')
        local melee=assert(uevr.api:find_uobject('Class /Script/G1R.WeaponMeleeDefinition'),'Нет класса холодного оружия')
        assert(definition:is_a(melee),'Достаньте холодное оружие')
        report.weapon=visual:get_full_name();report.definition=definition:get_full_name()
        stage('get_ability_system_signature')
        local library=assert(uevr.api:find_uobject('Class /Script/G1R.GothicGASLibrary'),'Нет GothicGASLibrary')
        local fn=assert(library:find_function('GetAbilitySystemComponent'),'Нет GetAbilitySystemComponent')
        local prop=fn:get_child_properties()
        local params={}
        while prop and #params<10 do
            params[#params+1]={name=prop:get_fname():to_string(),type=prop:get_class():get_name()}
            prop=prop:get_next()
        end
        report.ability_getter_parameters=params
        assert(not prop and #params==2 and params[1].name=='Actor' and params[1].type=='ObjectProperty'
            and params[2].name=='ReturnValue' and params[2].type=='ObjectProperty','Неожиданная сигнатура GetAbilitySystemComponent')
        stage('get_ability_system')
        local ability=assert(library:get_class_default_object():GetAbilitySystemComponent(pawn),'GetAbilitySystemComponent вернул пустой результат')
        report.ability=ability:get_full_name()
        stage('create_hit_data')
        local kind=assert(uevr.api:find_uobject('ScriptStruct /Script/G1R.GameplayEffectContext_HitResponse'))
        local data=assert(StructObject.new(kind),'Не создан HitResponse')
        stage('assign_weapon_and_flags')
        data.WeaponUsed=definition:get_class()
        data.CanBeParried=true;data.CanBeDeflected=true
        data.MultiplierSuperArmor=1
        assert(data.WeaponUsed==definition:get_class(),'WeaponUsed не сохранился')
        assert(data.CanBeParried==true and data.CanBeDeflected==true,'Флаги не сохранились')
        report.weapon_roundtrip=true
        stage('assign_impact_tag')
        local tag=StructObject.new(assert(uevr.api:find_uobject('ScriptStruct /Script/GameplayTags.GameplayTag')))
        local strings=assert(uevr.api:find_uobject('Class /Script/Engine.KismetStringLibrary')):get_class_default_object()
        tag.TagName=strings:Conv_StringToName('Combat.HitType.Standard')
        data.Impact=tag
        report.impact=data.Impact.TagName:to_string()
        assert(report.impact=='Combat.HitType.Standard','Impact не сохранился')
        report.ready=true
        stage('finished')
    end)
    if not ok then report.error=tostring(err) end
    local saved,result=pcall(json.dump_file,'gothic_vr_damage_payload.json',report,4)
    damage_prepare.status=ok and saved and result~=false and 'Данные удара подготовлены; урон не вызывался' or ('Ошибка данных удара: '..tostring(report.error or 'запись отчёта'))
end

-- Dummy-only direct damage. Keep vanilla attacks blocked throughout the test, including faults.
local direct_trial={enabled=false,armed=false,series=false,ordinary=false,count=0,status='Прямой урон: тест выключен'}
local function try_direct_trial(pawn,actor,hit,event,body,thrust,from,to,edge_speed,mark_from,mark_to)
    if dialogue_input.active then return true end
    if not direct_trial.enabled then return false end
    if direct_trial.fault or (not direct_trial.series and not direct_trial.armed) or not live(actor) or actor==pawn then return true end
    if not contact.swing.active or not event or event.swing~=contact.swing.number or event.direct_attempted or event.attack_requested then return true end
    if direct_trial.ordinary then
        local character=uevr.api:find_uobject('Class /Script/G1R.GothicCharacter')
        if not character or not actor:is_a(character) then
            local interactive=uevr.api:find_uobject('Class /Script/G1R.InteractiveGasObjectActor')
            if not interactive or not actor:is_a(interactive) then return true end
        end
    elseif not actor:get_full_name():find('Character_AITestDummy-GothicVR_Training',1,true) then return true end
    local motion=contact.motion
    local direction=motion and motion.row.swing==contact.swing.number and motion.row.direction
    local speed=contact.hand_motion and contact.hand_motion.speed or 0
    local strong=Core.finisher_ready(contact.swing,speed,direction,motion and motion.right)
    local ready=Core.melee_contact_ready(contact.swing,speed)
    if not ready and not strong then
        if not event.gate_sample then
            event.gate_sample={elapsed=contact.swing.elapsed,speed=contact.hand_motion and contact.hand_motion.speed,peak=contact.swing.peak_speed}
        end
        event.damage_gate="swing_speed_or_age";return true
    end
    if rig.clash_actor==actor or (contact.parried and contact.parried[actor]==event.swing) then
        event.attack_requested=true;event.damage_gate="weapon_clash";return true
    end
    if live(pickup.runtime) and pickup.runtime:IsCorpse(actor) then
        if body and ready and mark_from and mark_to and not event.mark_attempted and
            (Core.direct_attack_tag(direction) or thrust or strong) then
            pickup.runtime:QueueVRBladeMark(pawn,actor,hit,event.swing,thrust==true,speed,mark_from,mark_to)
            event.mark_attempted=true
        end
        if not (body and from and to and strong and not thrust) then return true end
        event.direct_attempted=true
        event.attack_requested=true
        event.corpse_cut=pickup.runtime:QueueVRCorpseBladeCut(pawn,actor,hit,event.swing,math.max(speed,edge_speed or 0),from,to)
        return true
    end
    if direct_trial.pawn~=pawn then direct_trial.pawn=pawn;direct_trial.targets={};direct_trial.target_count=0 end
    local key=actor:get_full_name()
    local now=contact.clock or 0
    local memory=direct_trial.targets[key]
    if not memory then
        if direct_trial.target_count>=128 then direct_trial.targets={};direct_trial.target_count=0 end
        memory={};direct_trial.targets[key]=memory;direct_trial.target_count=direct_trial.target_count+1
    end
    local attack_tag=Core.direct_attack_tag(direction)
    if not attack_tag and thrust and body then attack_tag='Combat.Attack.Top' end
    if not attack_tag and not strong then event.damage_gate="unclassified_direction";return true end
    local runtime=pickup.runtime
    if not live(runtime) then event.damage_gate="runtime_unavailable";return true end
    local bridge=pickup.inventory_bridge()
    local down=bridge:IsVRFinishingTarget(actor)
    local recovering=not down and body and body.body and (body.body.loose or body.body.recovering)
    if not down and not ready and not (recovering and strong) then event.damage_gate="swing_speed_or_age";return true end
    if not down and memory.last_hit and now-memory.last_hit<.65 then event.damage_gate="target_cooldown";return true end
    local held_finish=false
    if down and ready and not strong and not contact.swing.finish_reversing then
        local offside=cfg.weapon_left and 'r' or 'l'
        local grip=pickup[offside].npc
        held_finish=grip and grip.actor==actor and runtime:IsBodyGripActive(offside=='l' and 0 or 1,actor)
    end
    if down and ((not strong and not held_finish) or key:find('GothicVR_Training',1,true)) then
        event.damage_gate="defeated_requires_strong_hit";return true
    end
    if body and mark_from and mark_to then
        runtime:QueueVRBladeMark(pawn,actor,hit,event.swing,thrust==true,speed,mark_from,mark_to)
    end
    event.damage_gate=nil
    event.direct_attempted=true
    direct_trial.armed=false
    local lodge
    if body and not rig.lodge and (from and to or thrust or down or strong or
        attack_tag=='Combat.Attack.Left' or attack_tag=='Combat.Attack.Right') then
        local impact_speed=strong and math.max(speed,edge_speed or 0) or speed
        local made,candidate=pcall(pickup.prepare_blade_lodge,pawn,actor,body,hit,event.swing,impact_speed,thrust==true,from,to,strong)
        if made then lodge=candidate else event.blade_error=tostring(candidate) end
    end
    local ok,result=pcall(function()
        if down then
            event.finisher_result=bridge:TryVRFinishingHit(pawn,actor)
            return event.finisher_result==1
        end
        local tag=StructObject.new(uevr.api:find_uobject('ScriptStruct /Script/GameplayTags.GameplayTag'))
        local strings=uevr.api:find_uobject('Class /Script/Engine.KismetStringLibrary'):get_class_default_object()
        tag.TagName=strings:Conv_StringToName(attack_tag or 'Combat.Attack.Top')
        return runtime:QueueVRMeleeHit(pawn,actor,hit,tag)
    end)
    event.direct_called=ok and result or false
    if event.direct_called then
        if lodge and not rig.wall_active then rig.lodge=lodge end
        memory.last_hit=now;direct_trial.count=direct_trial.count+1
    elseif not ok then
        event.direct_error=tostring(result)
        direct_trial.status=event.direct_error
    end
    if json then pcall(json.dump_file,'gothic_vr_direct_trial.json',{version='0.3.359',target=key,bone=event.bone,swept=event.blade_swept,prepared=lodge~=nil,
        swing=contact.swing.number,queued=event.direct_called,finisher=event.finisher_result,
        error=event.direct_error,blade_error=event.blade_error,strong=strong,down=down,thrust=thrust,
        completed=direct_trial.count},0) end
    return true
end

local function request_contact_attack(pawn,actor)
    if direct_trial.enabled then return false end
    if not cfg.attack_on_contact or actor==pawn or not live(actor) then return false end
    if rig.clash_actor==actor or (contact.parried and contact.parried[actor]==contact.swing.number) then return false end
    if contact.last_attack_swing==contact.swing.number or attack_trial.delay then return false end
    local character=uevr.api:find_uobject('Class /Script/Engine.Character')
    if not character or not actor:is_a(character) then return false end
    local motion=contact.motion
    local direction=motion and motion.row.swing==contact.swing.number and motion.row.direction
    if not Core.attack_mask(direction) then return false end
    if begin_attack_press(direction) then
        contact.last_attack_swing=contact.swing.number
        return true
    end
    return false
end
-- Unarmed contact is resolved by the game-owned runtime Tick.
local function tracked_hand_view()
    local hand,hq=UEVR_Vector3f.new(),UEVR_Quaternionf.new()
    local head,q=UEVR_Vector3f.new(),UEVR_Quaternionf.new()
    local index=cfg.weapon_left and vr.get_left_controller_index() or vr.get_right_controller_index()
    local hi=vr.get_hmd_index()
    assert(index and index>=0 and hi and hi>=0,'Нет позы руки или шлема')
    vr.get_pose(index,hand,hq);vr.get_pose(hi,head,q)
    for _,v in ipairs({hand.x,hand.y,hand.z,head.x,head.y,head.z,q.x,q.y,q.z,q.w}) do
        assert(v==v and math.abs(v)<1e6,'Некорректная поза VR')
    end
    return {relative=Core.relative(hand,head),right=Core.view_right(q),head=diagnostic_vec(head),
        rotation={x=q.x,y=q.y,z=q.z,w=q.w}}
end
local trajectory_capture=nil
local function capture_trajectory(pawn,dt,a,b,player,speed,valid)
    local c=trajectory_capture
    if not c or c.done then return end
    c.elapsed=c.elapsed+math.max(0,dt)
    if c.elapsed<3 then c.status='Подготовка: '..math.ceil(3-c.elapsed)..' с';return end
    c.status='Запись движения: '..math.max(0,math.ceil(11-c.elapsed))..' с'
    local sample={tick=state.ticks,time=c.elapsed,dt=dt,base=a,tip=b,player=player,
        speed=speed,valid=not not valid,active=contact.swing.active or false,swing=contact.swing.number or 0,
        yaw=pawn:K2_GetActorRotation().Yaw}
    local ok,err=pcall(function()
        local p,q=UEVR_Vector3f.new(),UEVR_Quaternionf.new()
        local index=cfg.weapon_left and vr.get_left_controller_index() or vr.get_right_controller_index()
        vr.get_pose(index,p,q)
        sample.controller={x=p.x,y=p.y,z=p.z}
        sample.rotation={x=q.x,y=q.y,z=q.z,w=q.w}
        sample.view=tracked_hand_view()
    end)
    if not ok then sample.pose_error=tostring(err) end
    if #c.samples<2400 then c.samples[#c.samples+1]=sample end
    if c.elapsed>=11 or #c.samples>=2400 then
        c.done=true
        local saved,err=pcall(function()
            assert(json,'JSON API unavailable')
            local result=json.dump_file('gothic_vr_trajectory.json',{
                version='0.3.297',samples=c.samples,elapsed=c.elapsed,truncated=#c.samples>=2400},4)
            assert(result~=false,'JSON write failed')
        end)
        c.status=saved and 'Траектория сохранена' or ('Ошибка записи: '..tostring(err))
    end
end
function pickup.suspend_blade()
    rig.lodge=nil
    rig.enemy_blades=nil;contact.parried=nil
    if rig.wall_active or rig.wall_pose then
        if live(rig.stopped_weapon) then rig.stopped_weapon:SetVisibility(false,false) end
        if live(rig.weapon) then rig.weapon:SetVisibility(true,false) end
    end
    rig.wall_pose=nil;rig.wall_points=nil;rig.wall_desired=nil;rig.wall_hand=nil
    rig.wall_active=false;rig.clash_actor=nil;pickup.blade=nil
    contact.previous=nil;contact.hand_motion=nil;contact.active=false
    Core.swing_step(contact.swing,0,0,false)
end
function pickup.forget_blade_session()
    rig.lodge=nil
    if contact.guard_log then contact.guard_log.runtime=nil;contact.guard_log.previous=nil end
    rig.enemy_blades=nil;contact.parried=nil
    pickup.trunks=nil;pickup.trunk_retry=nil;pickup.trunk_error=nil
    -- This can run after level teardown. Never resolve UObjects here.
    rig.wall_pose=nil;rig.wall_points=nil;rig.wall_hand=nil;rig.wall_desired=nil
    rig.clash_actor=nil;rig.wall_active=false
    pickup.blade=nil;pickup.grass=nil;pickup.grass_swing=nil
    contact.previous=nil;contact.hand_motion=nil;contact.swing={}
    contact.motion=nil;contact.swing_events=nil;contact.last_attack_swing=nil
    contact.active=false;contact.retry_at=nil;contact.error=nil
    direct_trial.pawn=nil;direct_trial.targets={};direct_trial.target_count=0
end
-- BP_AnimNotifyGrassCut calls the world's wind controller, using the CutGrass
-- interactor asset. BP_Grass_Cutter only captures colours for the particles.
function pickup.grass_resources(pawn)
    local cache=pickup.grass
    if not cache or cache.pawn~=pawn then cache={pawn=pawn};pickup.grass=cache end
    if cache.runtime==pickup.runtime and live(cache.controller) and live(cache.data) then return cache end
    if (cache.retry or 0)>(contact.clock or 0) then return end
    cache.retry=(contact.clock or 0)+3
    cache.status='waiting for game tick marker'
    if not live(pickup.runtime) then return end
    local signal=pickup.runtime.GrassDispatchSignal
    if not live(signal) then return end
    local marker=signal:get_class():find_function('Stop')
    if not marker then return end
    if marker~=pickup.grass_marker then
        marker:hook_ptr(nil,pickup.dispatch_grass)
        pickup.grass_marker=marker
    end
    cache.status='controller unavailable'
    local cls=uevr.api:find_uobject('BlueprintGeneratedClass /Game/WeatherPlugins/GothicNinjaLive/BP_Gothic_Ninja_Controller.BP_Gothic_Ninja_Controller_C')
    if not live(cls) then return end
    local statics=uevr.api:find_uobject('Class /Script/Engine.GameplayStatics'):get_class_default_object()
    local actor=statics:GetActorOfClass(pawn,cls)
    if not live(actor) then return end
    cache.status='unexpected grass function signature'
    local fn=cls:find_function('Launch Slice Grass Attack Raw')
    local prop=fn and fn:get_child_properties()
    local index=1
    local names={'Data','Origin','Forward'}
    local kinds={'ObjectProperty','StructProperty','StructProperty'}
    while prop do
        local name=prop:get_fname():to_string()
        local field=fn:find_property(name)
        if not field then return end
        if field:is_param() then
            if name~=names[index] or field:get_class():get_name()~=kinds[index] then return end
            index=index+1
        end
        prop=prop:get_next()
    end
    if index~=4 then return end
    cache.status='interactor asset unavailable'
    local path='/Game/Blueprints/CutGrass/Interactors/DA_MeleeWeaponInteractor.DA_MeleeWeaponInteractor'
    local data=pickup.ember_asset('BP_CircularCustomWindInteractor_C',path)
    local expected=uevr.api:find_uobject('BlueprintGeneratedClass /Game/Blueprints/WindInteractors/Implementation/BP_CustomWindInteractor.BP_CustomWindInteractor_C')
    if not live(data) or not live(expected) or not data:is_a(expected) then return end
    cache.controller=actor;cache.data=data;cache.runtime=pickup.runtime;cache.signal=signal;cache.last_request=nil;cache.status='ready'
    cache.cuts={};cache.cut_slot=1
    return cache
end

-- Sample the same point of the visible cutting edge at both ends of the frame.
-- Ignore translation of the player when deciding whether the blade is swinging.
function pickup.grass_edge_sample(old,a,b,player,dt)
    local fraction=b.z<=a.z and .82 or .45
    local function edge(base,tip)
        return {x=base.x+(tip.x-base.x)*fraction,y=base.y+(tip.y-base.y)*fraction,z=base.z+(tip.z-base.z)*fraction}
    end
    local prev,cur=edge(old.a,old.b),edge(a,b)
    local motion=Core.relative(Core.relative(cur,player),Core.relative(prev,old.player))
    local travel2=motion.x^2+motion.y^2+motion.z^2
    if dt<=0 or travel2<math.max(1,(160*dt)^2) then return end
    local midpoint={x=(prev.x+cur.x)*.5,y=(prev.y+cur.y)*.5,z=(prev.z+cur.z)*.5}
    if midpoint.z>player.z+5 then return end
    return midpoint,motion
end

function pickup.recent_grass_cut(cache,point,motion)
    local now=contact.clock
    local length=math.sqrt(motion.x^2+motion.y^2+motion.z^2)
    for _,cut in ipairs(cache.cuts) do
        if now-cut.time<.35 and math.abs(point.Z-cut.z)<20 and
            (point.X-cut.x)^2+(point.Y-cut.y)^2<22^2 and
            cut.dx*motion.x+cut.dy*motion.y+cut.dz*motion.z>.8*length then return true end
    end
    return false
end

function pickup.dispatch_grass(_,signal)
    local cache=pickup.grass
    if not cache or signal~=cache.signal or state.loading then return end
    local runtime=pickup.runtime
    if runtime~=cache.runtime or not live(runtime) or not runtime.GrassDispatchWindow then return end
    runtime.GrassSignalReceipts=runtime.GrassSignalReceipts+1
    if cache.pawn~=runtime.Hero then cache.status='hero changed before cut';return end
    local serial=runtime.GrassRequests
    if serial==cache.last_request or serial<=0 then return end
    cache.last_request=serial
    if cache.controller~=runtime.GrassController or cache.data~=runtime.GrassData or
        not live(cache.controller) or not live(cache.data) then cache.status='stale grass request';return end
    local ok,err=pcall(function()
        local started=Core.profile_clock()
        cache.controller:call('Launch Slice Grass Attack Raw',cache.data,runtime.CutLocation,runtime.CutDirection)
        runtime.GrassAcknowledged=serial
        cache.call_ms=(Core.profile_clock()-started)*1000
        local p,d=runtime.CutLocation,runtime.CutDirection
        cache.cuts[cache.cut_slot]={x=p.X,y=p.Y,z=p.Z,dx=d.X,dy=d.Y,dz=d.Z,time=contact.clock}
        cache.cut_slot=cache.cut_slot%4+1
    end)
    cache.status=ok and 'delivered' or tostring(err)
end

-- Native /Script classes, struct descriptors and library CDOs live for the
-- script session. Mutable hit results stay local to their individual queries.
function pickup.blade_trace_types()
    local t=contact.trace_types
    if t then return t end
    local api=uevr.api
    t={km=api:find_uobject('Class /Script/Engine.KismetMathLibrary'):get_class_default_object(),
        sys=api:find_uobject('Class /Script/Engine.KismetSystemLibrary'):get_class_default_object(),
        hit=api:find_uobject('ScriptStruct /Script/Engine.HitResult'),
        color=api:find_uobject('ScriptStruct /Script/CoreUObject.LinearColor'),
        character=api:find_uobject('Class /Script/G1R.GothicCharacter')}
    if t.km and t.sys and t.hit and t.color and t.character then contact.trace_types=t end
    return t
end

function pickup.prepare_blade_lodge(pawn,actor,body,hit,swing,speed,thrust,from,to,strong)
    if not live(body.mesh) or body.actor~=actor or body.corpse or not live(rig.weapon) then return end
    local carry=pawn:GetCarryComponent()
    local def=carry and carry:GetEquippedItemDefinition()
    if not live(def) then return end
    local km=pickup.blade_trace_types().km
    local tr=rig.weapon:K2_GetComponentToWorld()
    -- FHitResult exposes FVector_NetQuantize. UEVR checks the reflected
    -- struct identity on Kismet calls even when the coordinates are identical.
    local impact=hit.ImpactPoint
    local point=km:InverseTransformLocation(tr,engine_vec(impact.X,impact.Y,impact.Z))
    if from and to then
        if not pickup.runtime:PrepareVRBladeSegment(pawn,actor,def,hit,swing,speed,thrust,from,to,strong==true) then return end
    elseif not pickup.runtime:PrepareVRBladeLodge(pawn,actor,def,hit,swing,speed,thrust) then return end
    local profile=rig.guard_profile
    if not profile then return end
    local base,tip=profile.points[0],profile.points[10]
    local x,y,z=tip.X-base.X,tip.Y-base.Y,tip.Z-base.Z
    local u=((point.X-base.X)*x+(point.Y-base.Y)*y+(point.Z-base.Z)*z)/math.max(1,x*x+y*y+z*z)
    if u<(thrust and .78 or .12) or u>1.12 then return end
    return {pawn=pawn,actor=actor,mesh=body.mesh,weapon=rig.weapon,asset=rig.asset,def=def,
        side=cfg.weapon_left,swing=swing,point=point,thrust=thrust,requested=contact.clock}
end
function pickup.lodged_pose(l,pawn,km,desired)
    if pawn~=l.pawn or rig.weapon~=l.weapon or rig.asset~=l.asset or cfg.weapon_left~=l.side or
        not live(l.actor) or not live(l.mesh) or l.actor.Mesh~=l.mesh or not live(pickup.runtime) then return nil,false end
    local carry=pawn:GetCarryComponent()
    if not live(carry) or carry:GetEquippedItemDefinition()~=l.def or not live(carry:GetItemVisual()) then return nil,false end
    if not pickup.runtime:IsVRBladeLodgeConfirmed(l.actor,l.swing) then
        return nil,not l.started and contact.clock-l.requested<=.25
    end
    local bone=pickup.runtime.BladeLodgeBone
    if not bone or l.mesh:GetBoneIndex(bone)<0 then return nil,false end
    local socket=l.mesh:GetSocketTransform(bone,0)
    local t=contact.clock
    l.started=l.started or t
    local anchor=km:TransformLocation(socket,pickup.runtime.BladeLodgeLocalPoint)
    local normal=km:TransformDirection(socket,pickup.runtime.BladeLodgeLocalNormal)
    local tip=km:TransformLocation(desired,l.point)
    local x,y,z=tip.X-anchor.X,tip.Y-anchor.Y,tip.Z-anchor.Z
    local distance=math.sqrt(x*x+y*y+z*z)
    if distance>60 then return nil,false end
    local outward=x*normal.X+y*normal.Y+z*normal.Z
    if not l.release_at and (outward>3 or distance>12 or t-l.started>=(l.thrust and .38 or .26)) then
        l.release_at=t
    end
    local fade=l.release_at and math.min(1,(t-l.release_at)/.14) or 0
    if fade>=1 then return nil,false end
    -- Let the blade pivot around its contact and slide along the surface. Only
    -- the normal component has appreciable resistance; never lock the wrist.
    local gain=(1-fade*fade*(3-2*fade))*math.min(1,(t-l.started)/.045)
    local along=outward*(l.thrust and .63 or .45)
    x,y,z=.18*x+along*normal.X,.18*y+along*normal.Y,.18*z+along*normal.Z
    local k=gain*math.min(1,5/math.max(.001,math.sqrt(x*x+y*y+z*z)))
    local p=desired.Translation
    return km:MakeTransform(engine_vec(p.X-k*x,p.Y-k*y,p.Z-k*z),
        km:Quat_Rotator(desired.Rotation),desired.Scale3D),true
end
local function update_contact(pawn,dt)
    contact.clock=(contact.clock or 0)+math.max(0,dt or 0)
    local was_blocked=rig.wall_active
    if not was_blocked then rig.wall_edge=nil end
    rig.wall_active=false;rig.clash_actor=nil
    if rig.lodge and not state.melee_drawn then pickup.suspend_blade();return end
    if contact.retry_at and contact.clock<contact.retry_at then return end
    if not cfg.blade_contact or rig.bow_pose or rig.crossbow_model or rig.equipped_torch or not live(rig.weapon) or not vr.is_using_controllers() then
        pickup.suspend_blade()
        contact.status=cfg.blade_contact and 'Ожидание меча и контроллеров' or 'Контакты выключены'
        return
    end
    local ok,err=pcall(function()
        contact.stage='blade profile'
        local types=pickup.blade_trace_types()
        local km,sys=types.km,types.sys
        local transform=rig.weapon:K2_GetComponentToWorld()
        local profile=weapon_profile()
        local scale=transform.Scale3D
        local guard_radius=profile.radius*math.max(.1,math.min(math.abs(scale.X),math.abs(scale.Y),math.abs(scale.Z)))
        local start=km:TransformLocation(transform,profile.points[0])
        local finish=km:TransformLocation(transform,profile.points[10])
        contact.stage='blade sweep'
        -- Resolve a rigid weapon against surfaces; retain tangential motion instead of pinning it.
        local hero_pos=diagnostic_vec(pawn:K2_GetActorLocation())
        if Core.distance(diagnostic_vec(start),hero_pos)>300 or
            (rig.wall_points and Core.distance(diagnostic_vec(rig.wall_points[0]),hero_pos)>300) then
            rig.wall_points=nil;rig.wall_pose=nil;contact.previous=nil
            rig.lodge=nil
            rig.weapon:SetVisibility(true,false)
            if live(rig.stopped_weapon) then rig.stopped_weapon:SetVisibility(false,false) end
            return
        end
        local pose_ok,view
        if state.melee_drawn then
            local points={}
            local a,b=diagnostic_vec(start),diagnostic_vec(finish)
            local ignored={pawn}
            for owner in pairs(rig.actors) do ignored[#ignored+1]=owner end
            if live(rig.source) then ignored[#ignored+1]=rig.source:GetOwner() end
            local hit=StructObject.new(types.hit)
            local color=StructObject.new(types.color)
            local character=types.character
            local bodies=pickup.near_bodies(pawn) or {}
            for _,body in ipairs(bodies) do if live(body.actor) then ignored[#ignored+1]=body.actor end end
            local lodged
            if rig.lodge then
                local good,pose,keep=pcall(pickup.lodged_pose,rig.lodge,pawn,km,transform)
                if good and keep then lodged=pose else rig.lodge=nil end
                if lodged then
                    local others={}
                    for _,body in ipairs(bodies) do if body.actor~=rig.lodge.actor then others[#others+1]=body end end
                    bodies=others
                end
            end
            pose_ok,view=pcall(tracked_hand_view)
            local hand=pose_ok and view.relative or nil
            local fast=false
            if hand and rig.wall_hand and dt>=.001 and dt<=.1 then
                local distance=Core.distance(hand,rig.wall_hand)
                fast=distance<.5 and distance/dt>=cfg.swing_min_speed
            end
            rig.wall_hand=hand
            if live(pickup.runtime) then pickup.runtime:ClearBody(2) end
            local corpse_bodies={}
            if fast then for _,body in ipairs(bodies) do if body.corpse then corpse_bodies[#corpse_bodies+1]=body end end end
            local weapons={}
            local previous=rig.enemy_blades or {}
            rig.enemy_blades={}
            for _,body in ipairs(bodies) do
                if not body.corpse and live(pickup.runtime) then
                    if body.weapon_checked==nil then
                        body.weapon_checked=true
                        if pickup.runtime:HasContactWeapon(body.actor) then
                            local visual=body.actor:GetCarryComponent():GetItemVisual()
                            local cls=uevr.api:find_uobject('Class /Script/Engine.StaticMeshComponent')
                            if live(visual) and cls then
                                local longest=0
                                for _,comp in ipairs(visual:K2_GetComponentsByClass(cls) or {}) do
                                    if live(comp) and live(comp.StaticMesh) and comp.bVisible and not comp.bHiddenInGame then
                                        local bounds=comp.StaticMesh:GetBounds()
                                        local o,e=bounds.Origin,bounds.BoxExtent
                                        local span=math.max(e.X,e.Y,e.Z)
                                        if span>longest then
                                            local p,q,r=Core.weapon_axis(diagnostic_vec(o),diagnostic_vec(e))
                                            if p then
                                                body.blade={comp=comp,owner=visual,actor=body.actor,p=engine_vec(p.x,p.y,p.z),q=engine_vec(q.x,q.y,q.z),radius=r}
                                                longest=span
                                            end
                                        end
                                    end
                                end
                            end
                        end
                    end
                    local blade=body.blade
                    if blade and live(blade.comp) and live(blade.owner) and blade.comp.bVisible and not blade.comp.bHiddenInGame and
                        body.actor:GetCarryComponent():GetItemVisual()==blade.owner and pickup.runtime:HasContactWeapon(body.actor) then
                        local tr=blade.comp:K2_GetComponentToWorld()
                        local old=previous[body.actor]
                        local pa,pb=old and old.a,old and old.b
                        blade.a=diagnostic_vec(km:TransformLocation(tr,blade.p))
                        blade.b=diagnostic_vec(km:TransformLocation(tr,blade.q))
                        local size=tr.Scale3D
                        blade.world_radius=blade.radius*math.max(.1,math.min(math.abs(size.X),math.abs(size.Y),math.abs(size.Z)))
                        local consecutive=old and old.comp==blade.comp and old.tick==state.ticks-1 and dt>0 and dt<=.10 and
                            Core.distance(pa,blade.a)<100 and Core.distance(pb,blade.b)<100
                        blade.old_a=consecutive and pa or nil;blade.old_b=consecutive and pb or nil
                        blade.tick=state.ticks;rig.enemy_blades[body.actor]=blade
                        if Core.distance(blade.a,blade.b)>12 then weapons[#weapons+1]=blade end
                    end
                end
            end
            rig.impact_sent=false
            local submitted_body=false

            local function obstruction(from,to,swept)
                local found
                found,hit=pickup.world_sweep(pawn,sys,from,to,.65,ignored,hit,color)
                local last,goal=diagnostic_vec(from),diagnostic_vec(to)
                local result=nil
                if found then
                    local actor=hit_actor(hit)
                    if not (live(actor) and character and actor:is_a(character)) then
                        local normal=diagnostic_vec(hit.ImpactNormal)
                        -- Initial overlaps can report a zero triangle normal;
                        -- the sweep's depenetration normal is still usable.
                        if normal.x==0 and normal.y==0 and normal.z==0 and hit.Normal then normal=diagnostic_vec(hit.Normal) end
                        if normal.x~=0 or normal.y~=0 or normal.z~=0 then
                            result={time=hit.Time,normal=normal,point=diagnostic_vec(hit.ImpactPoint)}
                        end
                        if result and swept and fast and not was_blocked and not rig.impact_sent and live(actor) and live(pickup.runtime) and dt>.001 and dt<.1 then
                            local n=result.normal
                            if (last.x-goal.x)*n.x+(last.y-goal.y)*n.y+(last.z-goal.z)*n.z>245*dt then
                                rig.impact_sent=pickup.runtime:QueueEnvironmentImpact(hit)
                            end
                        end
                    end
                end
                do
                    local touch,t=pickup.body_hit(fast and corpse_bodies or bodies,last,goal,result and result.time or 1,.65,false,not fast)
                    if touch then
                        if swept and not submitted_body and dt>.001 and dt<.1 then
                            local delta=Core.relative(goal,last)
                            pickup.body_input('weapon',touch,touch.point,{x=delta.x/dt,y=delta.y/dt,z=delta.z/dt},false)
                            submitted_body=true
                        end
                        if not fast then result={time=t,normal=touch.normal,point=touch.point} end
                    end
                end
                local sh=cfg.weapon_left and pickup.r or pickup.l
                local function block_segment(a,b,radius,opponent)
                    -- Reject the disjoint bounding boxes before the detailed sweep.
                    local pad=radius+.65
                    if math.min(last.x,goal.x)>math.max(a.x,b.x)+pad or math.max(last.x,goal.x)<math.min(a.x,b.x)-pad or
                        math.min(last.y,goal.y)>math.max(a.y,b.y)+pad or math.max(last.y,goal.y)<math.min(a.y,b.y)-pad or
                        math.min(last.z,goal.z)>math.max(a.z,b.z)+pad or math.max(last.z,goal.z)<math.min(a.z,b.z)-pad then return end
                    local t,n=Core.capsule_sweep(last,goal,a,b,pad,result and result.time or 1)
                    if t and Core.surface_normal(n) then
                        result={opponent=opponent,time=t,normal=n,point={x=last.x+(goal.x-last.x)*t-n.x*.65,y=last.y+(goal.y-last.y)*t-n.y*.65,z=last.z+(goal.z-last.z)*t-n.z*.65}}
                    end
                end
                for _,blade in ipairs(weapons) do
                    if not swept or not blade.old_a then
                        block_segment(blade.a,blade.b,(blade.world_radius or 2.1)+(guard_radius or .65)-.65,blade.actor)
                    end
                end
                if not rig.support_hold and sh.forearm and sh.forearm.active and state.ticks-sh.forearm.tick<=1 then block_segment(sh.forearm.a,sh.forearm.b,3.8) end
                if not rig.support_hold and sh.box_active and state.ticks-sh.box_tick<=1 then
                    block_segment(sh.box_wrist,sh.box_center,3.4)
                    block_segment(sh.box_index,sh.box_pinky,2.5)
                    block_segment(sh.box_center,sh.box_center,4)
                end
                if result then
                    if result.time<=.02 and Core.blade_leaves_surface(last,goal,result.point,result.normal,.65) then return nil end
                end
                return result
            end
            local span=obstruction(start,finish)
            local blocked=nil
            local raw_delta=rig.wall_desired and Core.relative(a,rig.wall_desired) or {x=0,y=0,z=0}
            for i=0,10 do
                local t=i/10
                local point=engine_vec(a.x+(b.x-a.x)*t,a.y+(b.y-a.y)*t,a.z+(b.z-a.z)*t)
                points[i]=point
                if rig.wall_points then
                    local candidate=obstruction(rig.wall_points[i],point,true)
                    if candidate and (not blocked or candidate.time<blocked.time) then
                        candidate.swept=true;candidate.sample=i;blocked=candidate
                    end
                end
            end
            rig.wall_desired=a
            if rig.wall_points then
                local a0,b0=diagnostic_vec(rig.wall_points[0]),diagnostic_vec(rig.wall_points[10])
                for _,blade in ipairs(weapons) do
                    if blade.old_a then
                        local t,n,p,u=Core.blade_crossing(a0,b0,a,b,blade.old_a,blade.old_b,blade.a,blade.b,guard_radius+blade.world_radius)
                        if t and (not blocked or t<blocked.time) then
                            blocked={opponent=blade.actor,swept=true,moving_blade=true,time=t,normal=n,
                                point={x=p.x-n.x*guard_radius,y=p.y-n.y*guard_radius,z=p.z-n.z*guard_radius},sample=math.floor(u*10+.5)}
                        end
                    end
                end
            end
            blocked=blocked or span
            if blocked and not blocked.moving_blade and not span and was_blocked and rig.wall_points and blocked.swept then
                local gap=Core.distance(a,diagnostic_vec(rig.wall_points[0]))
                -- Sweeping out of a shallow overlap can keep reporting time zero
                -- at the old tip. Trace back from the unobstructed desired pose:
                -- a hit confined to the old endpoint is safe to withdraw from.
                local requested=points[blocked.sample]
                local face,n=blocked.point,blocked.normal
                -- A reverse query started behind a thin wall can miss its
                -- one-sided triangles. Only use it to release on the near side.
                local requested_gap=(requested.X-face.x)*n.x+(requested.Y-face.y)*n.y+(requested.Z-face.z)*n.z
                if blocked.time<=.025 and gap>.8 and requested_gap>=-.06 then
                    local clear=true
                    for i=0,10 do
                        local goal,old=points[i],rig.wall_points[i]
                        local reverse=obstruction(goal,old)
                        if reverse then
                            local travel=Core.distance(diagnostic_vec(goal),diagnostic_vec(old))
                            if reverse.time<.5 or travel*(1-reverse.time)>1.1 then clear=false;break end
                        end
                    end
                    if clear then blocked=nil end
                end
                -- After locomotion an old proxy can be beyond arm's reach. Only
                -- reacquire the controller if the entire new blade is visible
                -- from the hero and the desired span itself is unobstructed.
                if blocked and gap>55 then
                    local origin=engine_vec(hero_pos.x,hero_pos.y,hero_pos.z+30)
                    local accessible=true
                    for i=0,10 do
                        if obstruction(origin,points[i]) then accessible=false;break end
                    end
                    if accessible then
                        blocked=nil;contact.previous=nil;contact.hand_motion=nil
                        Core.swing_step(contact.swing,0,0,false)
                    end
                end
            end
            rig.clash_actor=blocked and blocked.opponent
            if lodged and not blocked then
                local fixed={}
                for i=0,10 do fixed[i]=km:TransformLocation(lodged,profile.points[i]) end
                local collision=Core.distance(diagnostic_vec(fixed[10]),diagnostic_vec(finish))>90
                    or obstruction(fixed[0],fixed[10])
                if not collision and rig.wall_points then
                    for i=0,10 do
                        collision=obstruction(rig.wall_points[i],fixed[i])
                        if collision then break end
                    end
                end
                if collision then lodged=nil;rig.lodge=nil
                else rig.wall_pose=lodged;rig.wall_points=fixed;rig.wall_active=true end
            elseif blocked and lodged then rig.lodge=nil;lodged=nil end
            if blocked and not rig.wall_pose and blocked.point then
                -- Drawing against a surface has no previous pose to sweep from.
                -- Seed once on the grip-facing contact plane. Translation is
                -- shared by the grip and all eleven blade samples.
                local n=Core.surface_normal(blocked.normal)
                if n then
                    local push=Core.blade_clearance({a,b},blocked.point,n,.75)
                    local dx,dy,dz=n.x*push,n.y*push,n.z*push
                    local pos=transform.Translation
                    rig.wall_pose=km:MakeTransform(engine_vec(pos.X+dx,pos.Y+dy,pos.Z+dz),km:Quat_Rotator(transform.Rotation),transform.Scale3D)
                    for i=0,10 do
                        local p=points[i]
                        points[i]=engine_vec(p.X+dx,p.Y+dy,p.Z+dz)
                    end
                    rig.wall_points=points
                end
            end
            if blocked and rig.wall_pose then
                rig.wall_active=true
                if blocked.swept and blocked.time>.005 then
                    local t=math.max(0,math.min(1,blocked.time)-.003)
                    local a0,a1=rig.wall_pose.Translation,transform.Translation
                    local q0,q1=rig.wall_pose.Rotation,transform.Rotation
                    local sign=q0.X*q1.X+q0.Y*q1.Y+q0.Z*q1.Z+q0.W*q1.W<0 and -1 or 1
                    local q=StructObject.new(uevr.api:find_uobject('ScriptStruct /Script/CoreUObject.Quat'))
                    q.X=q0.X*(1-t)+q1.X*sign*t;q.Y=q0.Y*(1-t)+q1.Y*sign*t
                    q.Z=q0.Z*(1-t)+q1.Z*sign*t;q.W=q0.W*(1-t)+q1.W*sign*t
                    local length=math.sqrt(q.X^2+q.Y^2+q.Z^2+q.W^2)
                    q.X,q.Y,q.Z,q.W=q.X/length,q.Y/length,q.Z/length,q.W/length
                    rig.wall_pose=km:MakeTransform(engine_vec(a0.X+(a1.X-a0.X)*t,a0.Y+(a1.Y-a0.Y)*t,a0.Z+(a1.Z-a0.Z)*t),km:Quat_Rotator(q),rig.wall_pose.Scale3D)
                    for i=0,10 do
                        rig.wall_points[i]=km:TransformLocation(rig.wall_pose,profile.points[i])
                    end
                end
                local delta=Core.relative(a,diagnostic_vec(rig.wall_points[0]))
                local slide=Core.weapon_slide(delta,blocked.normal)
                -- Use the previous sweep's second face for the next movement.
                -- The normal eleven blade sweeps still verify the whole path.
                local edge=rig.wall_edge
                local location=rig.wall_pose.Translation
                if edge and edge.until_clock>=contact.clock and
                    (location.X-edge.x)^2+(location.Y-edge.y)^2+(location.Z-edge.z)^2<100 and
                    blocked.normal.x*edge.face.x+blocked.normal.y*edge.face.y+blocked.normal.z*edge.face.z>.92 then
                    local inward=slide.x*edge.normal.x+slide.y*edge.normal.y+slide.z*edge.normal.z
                    if inward<0 then slide=Core.weapon_edge_slide(slide,blocked.normal,edge.normal) else rig.wall_edge=nil end
                else rig.wall_edge=nil end
                local glide=Core.weapon_glide(raw_delta,blocked.normal)
                local ease=(1-math.exp(-math.min(math.max(dt,0),.05)*75))*(.82+.18*glide)
                slide.x=slide.x*ease;slide.y=slide.y*ease;slide.z=slide.z*ease
                local travel=math.sqrt(slide.x^2+slide.y^2+slide.z^2)
                if travel>35 then
                    local scale=35/travel
                    slide={x=slide.x*scale,y=slide.y*scale,z=slide.z*scale}
                end
                local fraction=1
                local edge_normal
                -- Sweep every sampled section again: sliding must not cross a second wall.
                for i=0,10 do
                    local p=rig.wall_points[i]
                    local q=engine_vec(p.X+slide.x,p.Y+slide.y,p.Z+slide.z)
                    local padding=blocked.normal
                    local from=engine_vec(p.X+padding.x*.15,p.Y+padding.y*.15,p.Z+padding.z*.15)
                    local to=engine_vec(q.X+padding.x*.15,q.Y+padding.y*.15,q.Z+padding.z*.15)
                    local corner=obstruction(from,to)
                    if corner then
                        local t=math.max(0,corner.time-.001)
                        if t<fraction then fraction=t;edge_normal=corner.normal end
                        if fraction==0 then break end
                    end
                end
                slide.x=slide.x*fraction;slide.y=slide.y*fraction;slide.z=slide.z*fraction
                if edge_normal then
                    rig.wall_edge={normal=edge_normal,face=blocked.normal,until_clock=contact.clock+.12,
                        x=location.X+slide.x,y=location.Y+slide.y,z=location.Z+slide.z}
                end
                local old_location=rig.wall_pose.Translation
                rig.wall_pose=km:MakeTransform(engine_vec(old_location.X+slide.x,old_location.Y+slide.y,old_location.Z+slide.z),
                    km:Quat_Rotator(rig.wall_pose.Rotation),rig.wall_pose.Scale3D)
                for i=0,10 do
                    local p=rig.wall_points[i]
                    rig.wall_points[i]=engine_vec(p.X+slide.x,p.Y+slide.y,p.Z+slide.z)
                end
                if glide>.2 and blocked.point then
                    local q0,q1=rig.wall_pose.Rotation,transform.Rotation
                    local dot=q0.X*q1.X+q0.Y*q1.Y+q0.Z*q1.Z+q0.W*q1.W
                    local sign=dot<0 and -1 or 1
                    local q=StructObject.new(uevr.api:find_uobject('ScriptStruct /Script/CoreUObject.Quat'))
                    local k=math.min(.85,ease)
                    q.X=q0.X*(1-k)+q1.X*sign*k;q.Y=q0.Y*(1-k)+q1.Y*sign*k
                    q.Z=q0.Z*(1-k)+q1.Z*sign*k;q.W=q0.W*(1-k)+q1.W*sign*k
                    local len=math.sqrt(q.X^2+q.Y^2+q.Z^2+q.W^2)
                    q.X,q.Y,q.Z,q.W=q.X/len,q.Y/len,q.Z/len,q.W/len
                    local location=rig.wall_pose.Translation
                    local proposed=km:MakeTransform(location,km:Quat_Rotator(q),rig.wall_pose.Scale3D)
                    local candidates={};local plain={}
                    for i=0,10 do
                        local point=km:TransformLocation(proposed,profile.points[i])
                        candidates[i]=point;plain[i]=diagnostic_vec(point)
                    end
                    local shift=Core.blade_clearance(plain,blocked.point,blocked.normal,.75)
                    local n=blocked.normal;local clear=shift<12
                    if clear then
                        for i=0,10 do
                            local p=candidates[i];candidates[i]=engine_vec(p.X+n.x*shift,p.Y+n.y*shift,p.Z+n.z*shift)
                            if obstruction(rig.wall_points[i],candidates[i]) then clear=false;break end
                        end
                    end
                    if clear then
                        rig.wall_pose=km:MakeTransform(engine_vec(location.X+n.x*shift,location.Y+n.y*shift,location.Z+n.z*shift),km:Quat_Rotator(q),rig.wall_pose.Scale3D)
                        rig.wall_points=candidates
                    end
                end
            end
            if (blocked and rig.wall_pose) or lodged then
                if not live(rig.stopped_weapon) then
                    local kind=rig.source.StaticMesh and 'StaticMeshComponent' or 'SkeletalMeshComponent'
                    local proxy=new_visual(pawn,kind,rig.asset,0,true,start)
                    rig.stopped_weapon=proxy
                    for i=0,rig.source:GetNumMaterials()-1 do proxy:SetMaterial(i,rig.source:GetMaterial(i)) end
                end
                rig.stopped_weapon:K2_SetWorldTransform(rig.wall_pose,false,hit,true)
                rig.stopped_weapon:SetHiddenInGame(false,false);rig.stopped_weapon:SetVisibility(true,false)
                rig.weapon:SetVisibility(false,false)
                start,finish=rig.wall_points[0],rig.wall_points[10]
            else
                rig.weapon:SetVisibility(true,false)
                if live(rig.stopped_weapon) then rig.stopped_weapon:SetVisibility(false,false) end
                if not blocked then rig.wall_pose=transform;rig.wall_points=points end
            end
            if live(pickup.runtime) then
                pickup.runtime:SubmitBlade(start,finish,guard_radius or 3)
                if rig.clash_actor then pickup.runtime:ResolveVRBladeClash(rig.clash_actor) end
            end
            pickup.blade={a=diagnostic_vec(start),b=diagnostic_vec(finish),tick=state.ticks}
            if lodged then
                contact.previous=nil;contact.hand_motion=nil;contact.active=false
                return
            end
        end
        local a,b=diagnostic_vec(start),diagnostic_vec(finish)
        local player=diagnostic_vec(pawn:K2_GetActorLocation())
        local old=contact.previous
        local valid=old and old.weapon==rig.weapon and old.base==cfg.blade_base and old.tip==cfg.blade_tip
            and dt>=0.001 and dt<=0.1
        local speed=0
        if valid then
            local distance=math.max(Core.distance(a,old.a),Core.distance(b,old.b))
            valid=distance<=100 and Core.distance(player,old.player)<=50
            if valid then
                speed=math.max(Core.distance(Core.relative(a,player),Core.relative(old.a,old.player)),
                    Core.distance(Core.relative(b,player),Core.relative(old.b,old.player)))/(100*dt)
            end
        end
        if pose_ok==nil then pose_ok,view=pcall(tracked_hand_view) end
        contact.direction_error=not pose_ok and tostring(view) or nil
        contact.hand_motion=contact.hand_motion or {}
        local before=contact.swing.number
        Core.hand_swing_step(contact.swing,contact.hand_motion,pose_ok and view.relative or nil,dt,
            valid and pose_ok,cfg.swing_min_speed)
        -- Resolve the controller, signature and asset once with the sword at rest,
        -- so that a first low swing need not also load the interactor.
        if valid and state.melee_drawn and speed<.35 and not contact.swing.active and not pickup.grass and live(pickup.runtime) then
            pcall(pickup.grass_resources,pawn)
        end
        if contact.swing.active then
            if contact.swing.number~=before then
                contact.parried={}
                contact.warned_defender=nil
                contact.swing_events={}
                local row={swing=contact.swing.number,direction='не определено',tick=state.ticks,source='controller_relative_to_hmd'}
                local seed=contact.swing.start_delta
                local origin=Core.relative(view.relative,{x=seed.x/100,y=seed.y/100,z=seed.z/100})
                contact.motion={origin=origin,right=view.right,row=row}
                contact.directions=contact.directions or {}
                if #contact.directions>=32 then table.remove(contact.directions,1) end
                contact.directions[#contact.directions+1]=row;contact.dirty=true
            end
            if rig.clash_actor and live(pickup.runtime) then
                contact.parried=contact.parried or {}
                if contact.parried[rig.clash_actor]~=contact.swing.number then
                    contact.parried[rig.clash_actor]=contact.swing.number
                    pickup.runtime:QueueVRBladeRecoil(rig.clash_actor,contact.swing.number)
                end
            end
            if valid and not rig.wall_active and not contact.warned_defender and live(pickup.runtime) then
                local winner,soonest
                for actor,blade in pairs(rig.enemy_blades or {}) do
                    if live(actor) and blade.tick==state.ticks then
                        local center=diagnostic_vec(actor:K2_GetActorLocation())
                        local low={x=center.x,y=center.y,z=center.z-30}
                        local high={x=center.x,y=center.y,z=center.z+42}
                        -- Extrapolate the cutting half for at most 140 ms. Test the
                        -- defender's torso in relative space, excluding locomotion.
                        for _,u in ipairs({.55,.93}) do
                            local p={x=a.x+(b.x-a.x)*u,y=a.y+(b.y-a.y)*u,z=a.z+(b.z-a.z)*u}
                            local dx=p.x-old.a.x-(old.b.x-old.a.x)*u-(player.x-old.player.x)
                            local dy=p.y-old.a.y-(old.b.y-old.a.y)*u-(player.y-old.player.y)
                            local dz=p.z-old.a.z-(old.b.z-old.a.z)*u-(player.z-old.player.z)
                            local lead=math.min(.14/dt,70/math.max(.01,math.sqrt(dx*dx+dy*dy+dz*dz)))
                            local to={x=p.x+dx*lead,y=p.y+dy*lead,z=p.z+dz*lead}
                            local t=Core.capsule_sweep(p,to,low,high,23,1)
                            if t and t>0 and (not soonest or t<soonest) then winner,soonest=actor,t end
                        end
                    end
                end
                if winner then
                    contact.warned_defender=winner
                    pickup.runtime:QueueVRGuardThreat(winner)
                end
            end
            local m=contact.motion
            if m and m.row.direction=='не определено' and pose_ok and m.origin then
                local delta=Core.relative(view.relative,m.origin)
                if Core.distance(view.relative,m.origin)>1.5 then
                    m.origin=nil;contact.direction_error='Скачок позы руки'
                else
                    local label=Core.hand_direction(delta,m.right)
                    if label then m.row.direction=label;m.row.hand_delta=delta;contact.dirty=true end
                end
            end
        end
        if valid and state.melee_drawn and contact.swing.active and speed>=2.2 and
            live(pickup.runtime) and math.min(a.z,b.z)<player.z+5 then
            local now=contact.clock
            local res=pickup.grass
            if not res or now>=(res.next_sample or 0) then
                local ok,ready=pcall(pickup.grass_resources,pawn)
                if ok and ready then
                    res=ready
                    if res.swing~=contact.swing.number then
                        res.swing=contact.swing.number;res.samples=0;res.previous_sample=nil
                    end
                    if res.samples<3 then
                        local point,motion=pickup.grass_edge_sample(old,a,b,player,dt)
                        local last=res.previous_sample
                        if point and (not last or Core.distance(last,point)>=28) then
                            local position=engine_vec(point.x,point.y,point.z)
                            if not pickup.recent_grass_cut(res,position,motion) then
                                local sent,queued=pcall(function()
                                    return pickup.runtime:QueueGrassCut(res.controller,res.data,position,engine_vec(motion.x,motion.y,motion.z))
                                end)
                                res.next_sample=now+.09
                                if sent and queued then
                                    res.samples=res.samples+1;res.previous_sample=point
                                else res.status=sent and 'request rejected' or tostring(queued) end
                            end
                        end
                    end
                elseif not ok and res then res.status=tostring(ready) end
            end
        end
        local captured,capture_error=pcall(capture_trajectory,pawn,dt,a,b,player,speed,valid)
        if not captured and trajectory_capture then
            trajectory_capture.done=true;trajectory_capture.status='Ошибка траектории: '..tostring(capture_error)
        end
        local ignore={pawn}
        for actor in pairs(rig.actors) do ignore[#ignore+1]=actor end
        if live(rig.source) then ignore[#ignore+1]=rig.source:GetOwner() end
        local damage_bodies=pickup.near_bodies(pawn) or {}
        for _,body in ipairs(damage_bodies) do if live(body.actor) then ignore[#ignore+1]=body.actor end end
        local color=StructObject.new(types.color)
        color.R,color.G,color.B,color.A=0,1,0,1
        local function report(hit,body,channel,p,q,swept)
            contact.channel=channel
            contact.point=diagnostic_vec(hit.ImpactPoint)
            contact.stage='BreakHitResult'
            local actor=body and body.actor or hit_actor(hit)
            local key=actor and actor:get_full_name()
            contact.target=key or 'Цель не определена'
            contact.target_kind=channel
            if Core.swing_hit(contact.swing,key) then
                contact.hits=contact.hits+1
                if #contact.events>=64 then table.remove(contact.events,1) end
                local event={hit=contact.hits,swing=contact.swing.number,
                    target=key,channel=channel,tick=state.ticks,point=contact.point,
                    direction=contact.motion and contact.motion.row.direction,
                    attack_requested=false}
                contact.events[#contact.events+1]=event
                contact.swing_events=contact.swing_events or {}
                contact.swing_events[key]=event
                contact.dirty=true
            end
            -- Retry only on a fresh trace contact in the same active swing.
            local event=key and contact.swing_events and contact.swing_events[key]
            if contact.swing.active and event and event.swing==contact.swing.number and not event.attack_requested and not event.direct_attempted then
                local edge_speed
                if body then
                    event.bone=type(body.bone)=='string' and body.bone or (body.bone and body.bone:to_string())
                    event.blade_swept=swept==true
                    if swept and valid then
                        local delta=Core.relative(diagnostic_vec(q),diagnostic_vec(p))
                        edge_speed=Core.distance(delta,Core.relative(player,old.player))/(100*dt)
                        event.edge_speed=edge_speed
                    end
                end
                local thrust=body and valid and Core.blade_thrust(a,b,old,player,dt) or false
                -- A base-to-tip ray describes the occupied space, not the
                -- direction or speed of a cut between two tracked poses.
                if try_direct_trial(pawn,actor,hit,event,body,thrust,swept and p,swept and q,edge_speed,p,q) then
                    event.direct_trial=true;contact.dirty=true
                elseif not (body and body.corpse) and request_contact_attack(pawn,actor) then
                    event.attack_requested=true;event.attack_tick=state.ticks
                    event.direction=contact.motion.row.direction
                    contact.dirty=true
                end
            end
        end
        local samples,targets
        local function trace(p,q,radius,swept)
            local hit=StructObject.new(types.hit)
            local found
            found,hit=pickup.world_sweep(pawn,sys,p,q,radius,ignore,hit,color)
            local channel='поверхность'
            local world_limit=found and hit.Time or 1
            local offhand=pickup[cfg.weapon_left and 'r' or 'l'].npc
            local body,body_time=pickup.body_hit(damage_bodies,diagnostic_vec(p),diagnostic_vec(q),found and hit.Time or 1,radius or .65,false,contact.swing.active,nil,offhand and offhand.actor)
            if body then
                found=true;channel=body.exact and 'модель NPC' or 'кости NPC'
                if body.hit then hit=body.hit
                else
                    -- The world trace can contain a wall behind the NPC. Start
                    -- with a clean result so its component/material cannot leak.
                    hit=StructObject.new(types.hit)
                    Core.fill_body_hit(hit,body,body_time,p,q)
                end
            end
            if found then
                if body and contact.swing.active then
                    -- The current base-to-tip ray describes the end pose. A sweep
                    -- through a limb earlier in this frame owns the physical impact.
                    samples=samples or {};targets=targets or {}
                    local last=samples[body.actor]
                    if not last then targets[#targets+1]=body.actor end
                    if not last or (swept and (not last.swept or body_time<last.time)) then
                        local endp=q
                        if world_limit<1 then
                            endp=engine_vec(p.X+(q.X-p.X)*world_limit,p.Y+(q.Y-p.Y)*world_limit,p.Z+(q.Z-p.Z)*world_limit)
                        end
                        samples[body.actor]={hit=hit,body=body,channel=channel,p=p,q=endp,time=body_time,swept=swept}
                    end
                else report(hit,body,channel,p,q,swept) end
            end
            return not not found
        end
        local found=trace(start,finish)
        if valid and contact.swing.active then
            -- Overlapping swept spheres cover the interpolated blade length.
            -- Radius is diagnostic tolerance, not a damage volume.
            local steps=math.max(1,math.ceil(Core.distance(a,b)/5))
            for i=0,steps do
                local t=i/steps
                local function point(x,y)
                    return engine_vec(x.x+(y.x-x.x)*t,x.y+(y.y-x.y)*t,x.z+(y.z-x.z)*t)
                end
                found=trace(point(old.a,old.b),point(a,b),2.5,true) or found
            end
        end
        if targets then
            for _,actor in ipairs(targets) do
                local s=samples[actor]
                report(s.hit,s.body,s.channel,s.p,s.q,s.swept)
            end
        end
        if found and not contact.active then contact.count=contact.count+1 end
        contact.active=found
        contact.speed=speed
        contact.previous={a=a,b=b,player=player,weapon=rig.weapon,base=cfg.blade_base,tip=cfg.blade_tip}
        contact.status=string.format('Касаний: %d; взмахов: %d; попаданий всего: %d; скорость %.1f м/с',
            contact.count,contact.swing.number or 0,contact.hits,speed)
        contact.start=a;contact.finish=b;contact.tick=state.ticks
    end)
    if not ok then
        local reason=tostring(contact.stage)..': '..tostring(err)
        contact.trace_types=nil
        local changed=contact.error~=reason
        contact.error=reason;contact.retry_at=contact.clock+.35
        contact.previous=nil;contact.hand_motion=nil;contact.active=false
        rig.lodge=nil
        Core.swing_step(contact.swing,0,0,false)
        rig.wall_points=nil;rig.wall_pose=nil;rig.wall_active=false;rig.wall_desired=nil
        if live(rig.stopped_weapon) then pcall(function() rig.stopped_weapon:SetVisibility(false,false) end) end
        if live(rig.weapon) then pcall(function() rig.weapon:SetVisibility(true,false) end) end
        contact.status='Ошибка контактов: '..contact.error
        if changed and json then pcall(json.dump_file,'gothic_vr_contact.json',{
            version='0.3.359',events=contact.events,error=contact.error,tick=state.ticks,status=contact.status},4) end
        if changed then print('[GothicVR] '..contact.status) end
        return
    end
    contact.error=nil;contact.retry_at=nil
    if (contact.dirty or state.ticks%120==0) and json then
        contact.dirty=false
        pcall(json.dump_file,'gothic_vr_contact.json',{
            version='0.3.359',events=contact.events,direction_error=contact.direction_error,directions=contact.directions,count=contact.count,active=contact.active,status=contact.status,
            swing_source='hand',hand_speed=contact.hand_motion and contact.hand_motion.speed,min_speed=cfg.swing_min_speed,swings=contact.swing.number or 0,hits=contact.hits,target=contact.target,target_kind=contact.target_kind,profile_error=contact.profile_error,speed=contact.speed,
            point=contact.point,start=contact.start,finish=contact.finish,tick=contact.tick,error=contact.error},4)
    end
end
function pickup.native_weapon_grip(pawn,source,item,bow)
    local side=bow and 'l' or 'r'
    local driver=bow and rig.hand_driver or rig.right_driver
    local hand=bow and rig.clone or (driver and driver.obj)
    if not driver or not driver.fingers or not live(hand) or not live(driver.source) then return end
    local key=item..'|'..side..'|'..driver.source.SkeletalMesh:get_full_name()
    pickup.weapon_grip_cache=pickup.weapon_grip_cache or {}
    local grip=pickup.weapon_grip_cache[key]
    local km=uevr.api:find_uobject('Class /Script/Engine.KismetMathLibrary'):get_class_default_object()
    if not grip then
        rig.weapon_grip_due=rig.weapon_grip_due or state.ticks+15
        if state.ticks<rig.weapon_grip_due then return end
        local anim=driver.source:GetAnimInstance()
        if live(anim) and live(anim:GetCurrentActiveMontage()) then return end
        local native=driver.source:GetSocketTransform(driver.wrist,0)
        local weapon=source:K2_GetComponentToWorld()
        local position=km:InverseTransformLocation(native,weapon.Translation)
        if position.X^2+position.Y^2+position.Z^2>(bow and 32 or 80)^2 then return end -- still on the back, not an equipped grip
        local rotation=km:InverseTransformRotation(native,km:Quat_Rotator(weapon.Rotation))
        grip={side=side,item=item,fingers={},position={x=position.X,y=position.Y,z=position.Z},
            rotation={pitch=rotation.Pitch,yaw=rotation.Yaw,roll=rotation.Roll}}
        for _,joint in ipairs(driver.fingers) do
            local q=driver.source:GetSocketTransform(joint.bone,3).Rotation
            grip.fingers[joint.bone:to_string()]={x=q.X,y=q.Y,z=q.Z,w=q.W}
        end
        pickup.weapon_grip_cache[key]=grip
        pcall(json.dump_file,'gothic_vr_weapon_grip.json',{version='0.3.297',status='native idle grip captured',item=item,side=side,pose=grip},4)
    end
    local left=rig.hand_driver
    if not bow and rig.support_handle and not grip.support and left and left.wrist and left.palm_index and
        left.palm_pinky and left.fingers and #left.fingers>=12 and left.source==driver.source and
        state.ticks>=(grip.support_due or 0) then
        grip.support_due=state.ticks+15
        local anim=left.source:GetAnimInstance()
        if not (live(anim) and live(anim:GetCurrentActiveMontage())) then
            local weapon=source:K2_GetComponentToWorld()
            local p=km:InverseTransformLocation(weapon,pickup.raw_palm(left,left.source,nil,km))
            local span=rig.support_handle
            local dx,dy=p.X-(span[3] or 0),p.Y-(span[4] or 0)
            if dx*dx+dy*dy<=64 and p.Z>=span[1]-5 and p.Z<=span[2]+5 then
                local wrist=left.source:GetSocketTransform(left.wrist,0)
                local r=km:InverseTransformRotation(weapon,km:Quat_Rotator(wrist.Rotation))
                local captured={side='l',fingers={},wrist_rotation={pitch=r.Pitch,yaw=r.Yaw,roll=r.Roll},
                    palm_in_weapon={x=p.X,y=p.Y,z=p.Z}}
                for _,joint in ipairs(left.fingers) do
                    local q=left.source:GetSocketTransform(joint.bone,3).Rotation
                    captured.fingers[joint.bone:to_string()]={x=q.X,y=q.Y,z=q.Z,w=q.W}
                end
                grip.support=captured
                pcall(json.dump_file,'gothic_vr_twohand_pose.json',{version='0.3.359',item=item,
                    source=left.source.SkeletalMesh:get_full_name(),support=captured},4)
            end
        end
    end
    rig.weapon_grip=grip
    -- Both anchors follow the same controller axes. Store the grip on the mesh,
    -- never on the component whose world transform UEVR replaces in late update.
    local anchor=rig.anchors[hand]
    if not live(anchor) or not live(rig.anchors[rig.weapon]) then return end
    local primary_left=bow or cfg.weapon_left
    if cfg.weapon_left and not bow then
        driver=rig.hand_driver;hand=rig.clone
        if not driver or not live(hand) then return end
        anchor=rig.anchors[hand]
        if not live(anchor) then return end
    end
    local motion=bind_visual(rig.weapon,primary_left and 0 or 1)
    motion:set_location_offset(vec(0,0,0))
    if primary_left then rotate_motion(motion,cfg.hx,cfg.hy,cfg.hz)
    else rotate_motion(motion,cfg.rhx,cfg.rhy,cfg.rhz,driver.tilt or 0) end
    local tracked=hand:GetSocketTransform(driver.wrist,0)
    local basis=anchor:K2_GetComponentToWorld()
    local p=grip.position;local r=grip.rotation
    local rotation=StructObject.new(uevr.api:find_uobject('ScriptStruct /Script/CoreUObject.Rotator'))
    rotation.Pitch,rotation.Yaw,rotation.Roll=r.pitch,r.yaw,r.roll
    local hit=StructObject.new(uevr.api:find_uobject('ScriptStruct /Script/Engine.HitResult'))
    local target=km:TransformLocation(tracked,engine_vec(p.x,p.y,p.z))
    if bow and driver.palm_index and driver.palm_pinky then
        local index=hand:GetSocketLocation(driver.palm_index)
        local pinky=hand:GetSocketLocation(driver.palm_pinky)
        local x,y,z=index.X-pinky.X,index.Y-pinky.Y,index.Z-pinky.Z
        local length=math.sqrt(x*x+y*y+z*z)
        if length>1 then target=engine_vec(target.X+5.5*x/length,target.Y+5.5*y/length,target.Z+5.5*z/length) end
    end
    local position=km:InverseTransformLocation(basis,target)
    local facing=km:InverseTransformRotation(basis,km:TransformRotation(tracked,rotation))
    local slot=primary_left and pickup.l or pickup.r
    local hand_contact=slot and slot.contact
    if hand_contact and hand_contact.obj==hand and hand_contact.shift then
        local raw=Core.raw_grip_position(position,hand.RelativeLocation,hand_contact.base)
        position=engine_vec(raw.X,raw.Y,raw.Z)
    end
    rig.weapon:K2_SetRelativeLocation(position,false,hit,true)
    rig.weapon:K2_SetRelativeRotation(facing,false,hit,true)
    rig.weapon_grip_fit=grip

end

-- Fit the cooked lower lever beside the aiming index finger. Model +Z must
-- follow wrist -> knuckles. The upper face of these assets is local -X.
function pickup.fit_crossbow(model)
    local driver=rig.right_driver
    local hand=driver and driver.obj
    if not live(hand) or not driver.wrist or not driver.palm_index or not driver.palm_pinky then return end
    local anchor=rig.anchors[hand]
    if not live(anchor) then return end
    local km=driver.finger_math
    if not km then return end
    local basis=anchor:K2_GetComponentToWorld()
    local function local_bone(bone) return km:InverseTransformLocation(basis,hand:GetSocketLocation(bone)) end
    local w,i,p=local_bone(driver.wrist),local_bone(driver.palm_index),local_bone(driver.palm_pinky)
    local f=engine_vec((i.X+p.X)*.5-w.X,(i.Y+p.Y)*.5-w.Y,(i.Z+p.Z)*.5-w.Z)
    local u=engine_vec(p.X-i.X,p.Y-i.Y,p.Z-i.Z)
    if f.X^2+f.Y^2+f.Z^2<4 or u.X^2+u.Y^2+u.Z^2<4 then return end
    local facing=km:MakeRotFromZX(f,u)
    local scale=rig.weapon:K2_GetComponentScale()
    local trigger=Core.crossbow_trigger[model]
    -- Match the pre-shot distal index joint using only knuckle bases. Local +X
    -- points toward the pinky, +Y away from the curl. Clamp hand-size correction.
    local size=math.max(.85,math.min(1.12,math.sqrt(f.X^2+f.Y^2+f.Z^2)/9.06))
    local pad=km:TransformDirection(km:MakeTransform(engine_vec(0,0,0),facing,engine_vec(1,1,1)),
        engine_vec(2.40*size,-3.83*size,3.06*size))
    local offset=km:TransformLocation(km:MakeTransform(engine_vec(0,0,0),facing,scale),
        engine_vec(trigger[1],trigger[2]+.75,trigger[3]))
    local motion=bind_visual(rig.weapon,1)
    motion:set_location_offset(vec(0,0,0))
    rotate_motion(motion,cfg.rhx,cfg.rhy,cfg.rhz,driver.tilt or 0)
    rig.crossbow_hit=rig.crossbow_hit or StructObject.new(uevr.api:find_uobject('ScriptStruct /Script/Engine.HitResult'))
    local target=engine_vec(i.X+pad.X-offset.X,i.Y+pad.Y-offset.Y,i.Z+pad.Z-offset.Z)
    rig.weapon:K2_SetRelativeLocation(target,false,rig.crossbow_hit,true)
    rig.weapon:K2_SetRelativeRotation(facing,false,rig.crossbow_hit,true)
    rig.crossbow_fitted=model
end
function pickup.crossbow_rail()
    local model=rig.crossbow_fitted
    if not state.crossbow_active or model~=rig.crossbow_model or not model or not live(rig.weapon) then return end
    local km=rig.right_driver and rig.right_driver.finger_math
    if not km then return end
    local tr=rig.weapon:K2_GetComponentToWorld()
    local n=Core.crossbow_nocks[model]
    local front=km:TransformLocation(tr,engine_vec(n[1],n[2],n[3]))
    local rear=km:TransformLocation(tr,engine_vec(n[1]+n[4],n[2]+n[5],n[3]+n[6]))
    return front,rear,km:TransformDirection(tr,engine_vec(-1,0,0)),km:TransformDirection(tr,engine_vec(0,0,1))
end
function pickup.crossbow_string(phase,progress)
    if not rig.crossbow_model or not live(rig.weapon) then return end
    local weight=phase=='loaded' and 1 or phase=='drawing' and math.max(0,math.min(1,progress or 0)) or 0
    if weight~=rig.crossbow_string_weight then
        -- The cooked stretch channels displace toward -Z by 19.94..20.26 cm.
        rig.weapon:SetMorphTarget('Crossbow_stretch',weight,true)
        rig.crossbow_string_weight=weight
    end
end
function pickup.weapon_mesh(actor,bow,crossbow)
    local classes=pickup.weapon_mesh_classes
    if not classes then
        classes={
            mesh=assert(uevr.api:find_uobject('Class /Script/Engine.MeshComponent')),
            static=assert(uevr.api:find_uobject('Class /Script/Engine.StaticMeshComponent')),
            skeletal=assert(uevr.api:find_uobject('Class /Script/Engine.SkeletalMeshComponent'))}
        pickup.weapon_mesh_classes=classes
    end
    if bow or crossbow then
        local ok,mesh=pcall(function() return actor.m_MeshComp end)
        if ok and live(mesh) and mesh:is_a(classes.skeletal) and live(mesh.SkeletalMesh) and
            (not crossbow or Core.crossbow_model(mesh.SkeletalMesh:get_full_name())==crossbow) then
            return {obj=mesh,kind='SkeletalMeshComponent',asset=mesh.SkeletalMesh},1
        end
    end
    local source,count=nil,0
    for _,obj in ipairs(actor:K2_GetComponentsByClass(classes.mesh) or {}) do
        if obj.bVisible~=false and (not obj.bHiddenInGame or rig.originals[obj]~=nil) then
            local kind,asset
            if obj:is_a(classes.static) then kind='StaticMeshComponent';asset=obj.StaticMesh
            elseif obj:is_a(classes.skeletal) then kind='SkeletalMeshComponent';asset=obj.SkeletalMesh end
            if asset and (not crossbow or (kind=='SkeletalMeshComponent' and Core.crossbow_model(asset:get_full_name())==crossbow)) then
                count=count+1
                if count==1 then source={obj=obj,kind=kind,asset=asset} end
            end
        end
    end
    return source,count
end
local function update_weapon(pawn)
    rig.weapon_stage='получение предмета'
    local carry=pawn:GetCarryComponent()
    local actor=carry and carry:GetItemVisual()
    if not live(actor) then clear_weapon();rig.status='Достаньте предмет из инвентаря в руки';return end
    -- Только визуальный актор текущего предмета, без обхода NPC или оружия на земле.
    local item_name=''
    local is_bow=false
    pcall(function()
        local def=carry:GetEquippedItemDefinition()
        if def~=rig.named_definition then
            rig.definition_name=def and (def==rig.drawn_definition and rig.drawn_name or def:get_full_name()) or ''
            rig.definition_bow=Core.is_hand_bow(def,rig.definition_name)
            rig.named_definition=def
        end
        item_name=rig.definition_name or ''
        is_bow=rig.definition_bow==true
    end)
    rig.weapon_stage='компоненты предмета'
    local crossbow=Core.crossbow_model(item_name)
    local source,count=pickup.weapon_mesh(actor,is_bow,crossbow)
    if count~=1 then
        clear_weapon();rig.status='У предмета моделей: '..count..'; нужна проверка компонентов';return
    end
    local scroll=item_name:lower():find('_scroll_',1,true)~=nil
    local rune=item_name:lower():find('_rune_',1,true)~=nil
    local bow=is_bow and source.kind=='SkeletalMeshComponent'
    if rig.source~=source.obj or rig.asset~=source.asset or bow~=(rig.bow_pose==true) or not live(rig.weapon) then
        clear_weapon()
        rig.weapon_stage='создание копии '..source.kind
        local left=not crossbow and (bow or cfg.weapon_left)
        local driver=left and rig.hand_driver or rig.right_driver
        local hand=left and rig.clone or (driver and driver.obj)
        local spawn_at=nil
        if driver and driver.wrist and live(hand) then spawn_at=hand:GetSocketLocation(driver.wrist) end
        if bow then
            pcall(function() rig.bow_string_socket=actor.m_StringSocketName end)
            pcall(function()
                local channels={}
                for _,m in ipairs(source.asset.MorphTargets) do
                    local name=m:get_full_name():match('%.([^%.]+)$')
                    if name then channels[name]=true end
                end
                if channels.Bow_stretch then rig.bow_morph='Bow_stretch' end
                if channels.Bow_stretch and channels.Bow_squash and channels.Bow_R and channels.Bow_L and channels.Bow_Up and channels.Bow_Dwn then
                    local model=source.asset:get_full_name():lower():match('%.sk_itrw_bow_(.+)$')
                    rig.bow_nock=Core.bow_nocks[model]
                end
            end)
        end
        local kind=bow and not rig.bow_morph and 'PoseableMeshComponent' or source.kind
        rig.weapon=new_visual(pawn,kind,source.asset,left and 0 or 1,nil,spawn_at,(bow or crossbow) and 'bow' or (scroll or rune) and 'scroll' or (item_name:lower():find('itmw_',1,true) and 'melee' or true))
        rig.crossbow_model=crossbow
        rig.source,rig.asset=source.obj,source.asset
        if item_name:lower():find('itmw_1h_torch',1,true) then rig.equipped_torch=actor end
        if scroll or rune then rig.scroll_due=state.ticks+3 end
        if bow then
            -- Match the independently animated hand rig initialization.
            if not rig.bow_morph then
                rig.weapon:SetLeaderPoseComponent(source.obj,true,false)
                rig.weapon:SetLeaderPoseComponent(nil,false,false)
                rig.weapon:CopyPoseFromSkeletalComponent(source.obj)
            end
            rig.weapon:SetComponentTickEnabled(true)
            rig.weapon.BoundsScale=2
            pcall(function() rig.weapon.VisibilityBasedAnimTickOption=0 end)
            pcall(function() rig.weapon.bEnableUpdateRateOptimizations=false end)
            -- Force the full mesh so a reduced LOD cannot remove the string's deformation.
            pcall(function() rig.weapon:SetForcedLOD(1) end)
            rig.bow_pose=true
            pcall(pickup.inspect_bow_render,source.obj,rig.weapon,actor)
        elseif source.kind=='SkeletalMeshComponent' then
            rig.weapon:SetLeaderPoseComponent(source.obj,true,false)
            pcall(function()
                rig.weapon_anim_tick=source.obj.VisibilityBasedAnimTickOption
                rig.weapon_anim_source=source.obj;source.obj.VisibilityBasedAnimTickOption=0
            end)
        end
        rig.weapon:SetWorldScale3D(source.obj:K2_GetComponentScale())
        for i=0,source.obj:GetNumMaterials()-1 do rig.weapon:SetMaterial(i,source.obj:GetMaterial(i)) end
        rig.originals[source.obj]=source.obj.bHiddenInGame
    end
    rig.weapon_stage='привязка копии'
    if item_name=='' then pcall(function() item_name=actor:get_full_name() end) end
    if rig.support_item~=item_name then
        rig.support_item=item_name;rig.support_handle=nil;rig.support_hold=nil
        local family=item_name:lower():match('itmw_2h_(%a+)')
        if family then
            local mesh_name=source.asset:get_full_name():lower():match('%.([^%.]+)$')
            rig.support_handle=pickup.handle_spans[mesh_name]
            if not rig.support_handle then
                -- A conservative handle around the equipment socket for other models.
                -- Exclude tall crossguards, blades and metal heads from this fallback.
                local ok,bounds=pcall(function() return source.asset:GetBounds() end)
                if ok and bounds then
                    local o,e=bounds.Origin,bounds.BoxExtent
                    local lo,hi=o.Z-e.Z,o.Z+e.Z
                    local top=family=='sword' and math.min(hi-3,7) or hi-math.max(12,.22*(hi-lo))
                    if lo+3<top then rig.support_handle={lo+3,top} end
                end
            end
        end
    end
    if crossbow then pickup.fit_crossbow(crossbow) else weapon_offset(rig.weapon,item_name,bow) end
    if bow or item_name:lower():find('itmw_',1,true) then
        local ok,err=pcall(pickup.native_weapon_grip,pawn,source.obj,item_name,bow)
        if not ok and rig.weapon_grip_error~=tostring(err) then
            rig.weapon_grip_error=tostring(err)
            pcall(json.dump_file,'gothic_vr_weapon_grip.json',{version='0.3.297',error=tostring(err),item=item_name},4)
        end
    end
    if rig.support_hold then pickup.fit_support() end
    if (scroll or rune) and state.ticks>=(rig.scroll_due or 0) then
        local driver=cfg.weapon_left and rig.hand_driver or rig.right_driver
        local hand=cfg.weapon_left and rig.clone or (driver and driver.obj)
        if driver and live(hand) and live(driver.source) then
            local km=uevr.api:find_uobject('Class /Script/Engine.KismetMathLibrary'):get_class_default_object()
            local native=driver.source:GetSocketTransform(driver.wrist,0)
            local tracked=hand:GetSocketTransform(driver.wrist,0)
            local relative=km:InverseTransformLocation(native,source.obj:K2_GetComponentLocation())
            local rotation=km:InverseTransformRotation(native,source.obj:K2_GetComponentRotation())
            local hit=StructObject.new(uevr.api:find_uobject('ScriptStruct /Script/Engine.HitResult'))
            local position=km:TransformLocation(tracked,relative)
            state.magic_float_time=(state.magic_float_time or 0)+(state.grip_dt or 0)
            local shift=Core.magic_float(diagnostic_vec(hand:GetSocketLocation(driver.wrist)),
                diagnostic_vec(hand:GetSocketLocation(driver.palm_index or driver.wrist)),
                diagnostic_vec(hand:GetSocketLocation(driver.palm_pinky or driver.wrist)),
                cfg.weapon_left and 'l' or 'r',state.magic_float_time)
            rig.weapon:K2_SetWorldLocation(engine_vec(position.X+shift.x,position.Y+shift.y,position.Z+shift.z),false,hit,true)
            rig.weapon:K2_SetWorldRotation(km:TransformRotation(tracked,rotation),false,hit,true)
        end
    end
    if not source.obj.bHiddenInGame then source.obj:SetHiddenInGame(true,false) end
    rig.weapon_stage='маркеры клинка'
    if not bow and not crossbow then update_blade_markers(pawn) end
    rig.status='Визуальная копия предмета привязана к контроллеру; бой остаётся штатным'
end
local function try_weapon(pawn)
    if state.swim_pose then
        if rig.weapon or rig.source then clear_weapon() end
        return
    end
    if rig.weapon_error then
        if state.ticks<(rig.weapon_retry or 0) then rig.status=rig.weapon_error;return end
        rig.weapon_error=nil
    end
    local ok,err=xpcall(function() update_weapon(pawn) end,error_trace)
    if not ok then
        local cleaned,cleanup_err=pcall(clear_weapon)
        rig.weapon_retry=state.ticks+90
        rig.weapon_error='Оружие: '..tostring(rig.weapon_stage)..': '..tostring(err)
        if not cleaned then rig.weapon_error=rig.weapon_error..' / '..tostring(cleanup_err) end
        rig.status=rig.weapon_error
        if json then pcall(json.dump_file,'gothic_vr_weapon_error.json',{error=rig.weapon_error},4) end
    end
end
local function update_rig(pawn)
    if not cfg.enabled or (not cfg.hands and not cfg.real_hands and not cfg.weapon and not cfg.clone_test) then clear_rig();return end
    if rig.blocked then return end
    if cfg.clone_test then
        local kind=cfg.clone_poseable and 'PoseableMeshComponent' or 'SkeletalMeshComponent'
        local copy_pose=cfg.clone_poseable and cfg.clone_follow and cfg.clone_pose
        local wrist_test=copy_pose and cfg.wrist_test
        local align_wrist=copy_pose and cfg.align_wrist
        local full_size=align_wrist and cfg.full_size
        local hand_only=full_size and cfg.hand_only
        if rig.hand_only~=hand_only or rig.full_size~=full_size or rig.align_wrist~=align_wrist or rig.wrist_test~=wrist_test or rig.copy_pose~=copy_pose or rig.pawn~=pawn or not live(rig.clone) or rig.clone_kind~=kind or rig.clone_follow~=cfg.clone_follow then
            clear_rig();rig.pawn=pawn
            local source=character_mesh(pawn)
            local pos=pawn:K2_GetActorLocation()
            local yaw=math.rad(pawn:K2_GetActorRotation().Yaw)
            local location=engine_vec(pos.x+120*math.cos(yaw)-90*math.sin(yaw),
                pos.y+120*math.sin(yaw)+90*math.cos(yaw),pos.z)
            local obj=new_visual(pawn,kind,source.SkeletalMesh,0,true,location)
            rig.hand_only=hand_only
            rig.full_size=full_size
            rig.align_wrist=align_wrist
            rig.wrist_test=wrist_test
            rig.copy_pose=copy_pose
            rig.clone=obj;rig.clone_kind=kind;rig.clone_follow=cfg.clone_follow
            local measure=cfg.clone_poseable and cfg.clone_follow
            obj:SetComponentTickEnabled(measure)
            for i=0,source:GetNumMaterials()-1 do obj:SetMaterial(i,source:GetMaterial(i)) end
            if measure then
                local function sample(mesh)
                    local hands={}
                    for _,name in ipairs({'hand_l','hand_r'}) do
                        hands[name]=diagnostic_read(function()
                            local bone=assert(bone_named(source,name))
                            -- RTS_Component: compare in model space before controller scale/placement.
                            local transform=mesh:GetSocketTransform(bone,1)
                            return diagnostic_vec(transform.Translation)
                        end)
                    end
                    return hands
                end
                local pose={source=sample(source),before=sample(obj)}
                pose.copy_enabled=copy_pose
                if copy_pose then obj:CopyPoseFromSkeletalComponent(source) end
                pose.after=sample(obj)
                rig.pose_sample=pose
                rig.sample_due=state.ticks+30
                rig.read_pose=sample
            else rig.pose_sample=nil;rig.read_pose=nil end
            local scale=source:K2_GetComponentScale()
            if cfg.clone_follow then
                local factor=hand_only and 0.001 or full_size and 1 or 0.25
                obj:SetWorldScale3D(engine_vec((scale.X or scale.x)*factor,(scale.Y or scale.y)*factor,(scale.Z or scale.z)*factor))
                if hand_only then obj.BoundsScale=1000 end
                local motion=bind_visual(obj,0)
                if hand_only then
                    rig.hand_driver={obj=obj,source=source,motion=motion,frames=0}
                end
            else obj:SetWorldScale3D(scale) end
            obj:SetHiddenInGame(false,false)
            obj:SetVisibility(true,false)
        end
        if rig.read_pose and state.ticks>=rig.sample_due then
            rig.pose_sample.later=rig.read_pose(rig.clone)
            rig.read_pose=nil
            if wrist_test or hand_only then
                local wrist=assert(bone_named(rig.clone,'hand_l'),'Кость hand_l не найдена')
                local scale=rig.clone:GetBoneScaleByName(wrist,1)
                local factor=hand_only and 1000 or 2
                local compensated=engine_vec(scale.X*factor,scale.Y*factor,scale.Z*factor)
                rig.clone:SetBoneScaleByName(wrist,compensated,1)
                if hand_only then
                    rig.hand_driver.wrist=wrist
                    rig.hand_driver.scale=compensated
                end
                rig.pose_sample.wrist_scale_requested=true
            end
        end
        if align_wrist and not rig.read_pose and not rig.pose_sample.wrist_offset then
            local obj=rig.clone
            local wrist=assert(bone_named(obj,'hand_l'),'Кость hand_l не найдена')
            align_clone_wrist(obj,wrist,rig.pose_sample,hand_only and 'middle_01_l' or nil)
        end
        local driver=rig.hand_driver
        if hand_only and driver then
            if driver.rx~=cfg.hx or driver.ry~=cfg.hy or driver.rz~=cfg.hz then
                rotate_motion(driver.motion,cfg.hx,cfg.hy,cfg.hz)
                driver.rx,driver.ry,driver.rz=cfg.hx,cfg.hy,cfg.hz
            end
            if (cfg.live_pose or state.crossbow_active or driver.crossbow_pose_last or state.station_work or driver.station_pose_last) and driver.wrist then
                if not live(driver.source) or driver.source.SkeletalMesh~=rig.clone.SkeletalMesh then
                    clear_rig()
                    return
                end
                copy_hand_pose(rig.clone,driver,driver.source)
                driver.station_pose_last=state.station_work
                driver.crossbow_pose_last=state.crossbow_active
                driver.frames=driver.frames+1
                rig.pose_sample.live_frames=driver.frames
            elseif driver.wrist and (state.lute_held or driver.lute_wrist) then
                local rotation=Core.lute_wrist_visual(rig.clone,driver,state.lute_held)
                if rotation then rig.clone:SetBoneRotationByName(driver.wrist,rotation,1) end
                if state.lute_held then Core.lute_chord(rig.clone,driver,state.lute_held) end
            end
        end
        if hand_only and driver then
            if not live(driver.source) or driver.source.SkeletalMesh~=rig.clone.SkeletalMesh then clear_rig();return end
            update_right_hand(pawn,driver.source)
        end
        rig.status=rig.right_driver and 'Две кисти 1:1' or hand_only and 'Тест: левая кисть 1:1' or copy_pose and 'Тест: поза скопирована один раз на фигурку.' or cfg.clone_follow and 'Тест: уменьшенная копия на левом контроллере. Кости не меняем.'
            or 'Тест: неподвижная '..kind..'-копия. Позу и кости не меняем; VR-привязки нет.'
        if hand_only and cfg.weapon then try_weapon(pawn) elseif rig.weapon then clear_weapon() end
        return
    end
    if rig.clone then clear_rig() end
    local left,right=vr.get_left_controller_index(),vr.get_right_controller_index()
    if not left or not right or left<0 or right<0 then
        clear_rig();rig.status='Ожидание двух контроллеров';return
    end
    if rig.pawn~=pawn then clear_rig();rig.pawn=pawn end
    local source=cfg.real_hands and character_mesh(pawn) or nil
    local mode=cfg.real_hands and source.SkeletalMesh or 'cubes'
    if rig.hand_mode~=mode then
        for hand,obj in pairs(rig.hands) do destroy_visual(obj);rig.hands[hand]=nil end
        rig.hand_mode=mode
    end
    if cfg.hands or cfg.real_hands then
        for hand=0,1 do
            if not live(rig.hands[hand]) then
                if cfg.real_hands then rig.hands[hand]=create_real_hand(pawn,source,hand)
                else
                local asset=uevr.api:find_uobject('StaticMesh /Engine/BasicShapes/Cube.Cube')
                if not asset then error('Куб Engine/BasicShapes не загружен; проверочные кисти недоступны') end
                local obj=new_visual(pawn,'StaticMeshComponent',asset,hand)
                rig.hands[hand]=obj
                obj:SetWorldScale3D(engine_vec(0.10,0.065,0.025))
                end
            end
        end
    else
        for hand,obj in pairs(rig.hands) do destroy_visual(obj);rig.hands[hand]=nil end
    end
    if not cfg.weapon then clear_weapon();rig.status=cfg.real_hands and 'Кисти героя: статическая поза; требуется калибровка' or 'Проверочные кисти: две прямоугольные модели';return end
    try_weapon(pawn)
end
local function safe_update_rig(pawn)
    if rig.blocked and state.ticks>=(rig.retry_tick or math.huge) then rig.blocked=false end
    local ok,err=xpcall(function() update_rig(pawn) end,error_trace)
    if not ok then
        rig.blocked=true;rig.retry_tick=state.ticks+90
        pcall(clear_rig)
        rig.status='VR-объекты остановлены: '..tostring(err)
        if json then pcall(json.dump_file,'gothic_vr_error.json',{error=tostring(err)},4) end
        print('[GothicVR] '..rig.status)
    end
end

local view_restore=nil
local function restore_view()
    if not view_restore then return end
    local entry=view_restore
    if UEVR_UObjectHook.exists(entry.controller) and UEVR_UObjectHook.exists(entry.target) then
        entry.controller:SetViewTargetWithBlend(entry.target,0,0,0,false)
    end
    view_restore=nil
end
local function update_view(controller,pawn)
    if not cfg.enabled or not cfg.player_view then restore_view();return end
    local target=controller:GetViewTarget()
    -- V2 drives speaker/shot transitions with its own camera. The stereo
    -- callback already positions both eyes at the hero regardless of this target.
    if dialogue_input.active or dialogue_input.confirmed or
        (target~=pawn and menu_pointer.stock_conversation_camera(controller)) then
        view_restore=nil;return
    end
    if target and target~=pawn then
        if view_restore and view_restore.controller~=controller then restore_view() end
        view_restore={controller=controller,target=target}
        controller:SetViewTargetWithBlend(pawn,0,0,0,false)
    end
end

local dialogue_originals={}
local dialogue_scan=nil
local dialogue_status='Исправление прозрачности NPC не включено'
local function restore_dialogue()
    local flow=menu_pointer.conversation
    if flow and flow.shot_world then flow.restore_shots() end
    for camera,original in pairs(dialogue_originals) do
        if UEVR_UObjectHook.exists(camera) then
            local ok=pcall(function()
                camera.AlphaFadePercentage=original.fade
                camera.AlphaFadeRadius=original.radius
                local extent=camera.HideCharacterAroundCameraExtent
                extent.x,extent.y,extent.z=original.x,original.y,original.z
            end)
            if ok then dialogue_originals[camera]=nil end
        else dialogue_originals[camera]=nil end
    end
end
local function update_dialogue()
    if not cfg.enabled then restore_dialogue();return end
    local flow=menu_pointer.conversation
    if flow and cfg.player_view and state.session_world then
        pcall(flow.prepare_shots,state.session_world,dialogue_input.active or dialogue_input.confirmed or false)
    elseif flow and flow.shot_world then flow.restore_shots() end
    if not dialogue_scan then return end
    local arr=uevr.types.FUObjectArray.get()
    local limit=math.min(dialogue_scan.index+250,dialogue_scan.total)
    for i=dialogue_scan.index,limit-1 do
        local obj=arr:get_object(i)
        if obj then
            local name=obj:get_full_name()
            if name:find('ConversationCameraConfigured ',1,true)
                and not name:find('Default__',1,true) and not name:match('^Class ') then
                local ok,err=pcall(function()
                    local fade,radius=obj.AlphaFadePercentage,obj.AlphaFadeRadius
                    local extent=obj.HideCharacterAroundCameraExtent
                    if type(fade)~='number' or type(radius)~='number' or not extent then
                        error('Не найдены параметры прозрачности камеры')
                    end
                    if not dialogue_originals[obj] then
                        dialogue_originals[obj]={fade=fade,radius=radius,x=extent.x,y=extent.y,z=extent.z}
                    end
                    obj.AlphaFadePercentage=0
                    obj.AlphaFadeRadius=0
                    extent.x,extent.y,extent.z=0,0,0
                    dialogue_scan.found=dialogue_scan.found+1
                end)
                if not ok then dialogue_status='Параметры камеры недоступны: '..tostring(err) end
            end
        end
    end
    dialogue_scan.index=limit
    if limit>=dialogue_scan.total then
        dialogue_status='Камер с отключённым затуханием: '..dialogue_scan.found
        dialogue_scan=nil
    end
end

local hidden_meshes={}
local mesh_class=nil
local mesh_scan_time=0
local function restore_meshes(only_pawn)
    for mesh,original in pairs(hidden_meshes) do
        if not only_pawn or original.pawn==only_pawn then
            if UEVR_UObjectHook.exists(mesh) then
                local ok=pcall(function()
                    if original.shadow_applied then mesh.bCastHiddenShadow=original.hidden_shadow;mesh:SetCastShadow(original.cast_shadow) end
                    mesh:SetOwnerNoSee(original.owner)
                    mesh:SetHiddenInGame(original.hidden,false)
                    if original.head and not original.head_hidden then mesh:UnHideBoneByName(original.head) end
                end)
                if ok then hidden_meshes[mesh]=nil end
            else hidden_meshes[mesh]=nil end
        end
    end
end
-- IntroPt2Cinematic sets this collection parameter to 1 before teleporting the
-- hero to the court and clears it after the sequence. It also bridges black cuts
-- where GetViewTarget temporarily reports the pawn rather than a camera.
function Core.cinema_shot(player,pc,world,dt)
    local p=state.cinema_probe
    if not p or p.world~=world then p={world=world,due=0};state.cinema_probe=p end
    p.due=p.due-(dt or 0)
    if p.due<=0 then
        p.due=.15
        if live(p.collection) or not p.retry or p.retry<=0 then
            p.retry=4
            local ok,on=pcall(function()
                if not live(p.collection) then
                    p.collection=uevr.api:find_uobject('MaterialParameterCollection /Game/Materials/ParameterCollections/MPC_Gothic_Global_Parameters.MPC_Gothic_Global_Parameters')
                end
                if not live(p.collection) then return false end
                if not p.name then
                    local strings=uevr.api:find_uobject('Class /Script/Engine.KismetStringLibrary'):get_class_default_object()
                    p.name=strings:Conv_StringToName('Cinematic Data (Is In Cinematic, x, x)')
                    p.lib=uevr.api:find_uobject('Class /Script/Engine.KismetMaterialLibrary'):get_class_default_object()
                end
                return p.lib:GetVectorParameterValue(player,p.collection,p.name).R>.5
            end)
            p.intro=ok and on
        else p.retry=p.retry-.15 end
    end
    if p.intro then return 'intro' end
    local target=pc:GetViewTarget()
    if target==player or not live(target) then p.target=nil;return end
    if p.target~=target then
        p.target=target
        local class=target:get_full_name():match('^(%S+)') or ''
        -- Ordinary ConversationCamera is deliberately independent of Sequencer.
        p.shot=class=='CineCameraActor' or class:lower():find('cinecameraactor',1,true)
            and not class:lower():find('conversation',1,true)
    end
    if p.shot then return 'camera-cut' end
end
function Core.note_cinema(phase)
    if phase==state.cinema_phase then return end
    state.cinema_phase=phase
    local events=state.cinema_events or {}
    state.cinema_events=events
    if #events>=16 then table.remove(events,1) end
    events[#events+1]={phase=phase,time=os and os.time and os.time() or nil}
    if json then pcall(json.dump_file,'gothic_vr_cinematic.json',{version='0.3.311',events=events},2) end
end
function Core.end_cinema(reason)
    if not state.cinema then return end
    state.cinema=nil
    Core.note_cinema(reason or 'gameplay')
end
function Core.enter_cinema(player,reason)
    snapshot=nil;rendered_base=nil;sampled_base=nil;previous=nil;view_restore=nil
    if state.cinema then state.cinema.gap=0;return end
    state.cinema={reason=reason,gap=0}
    Core.note_cinema(reason)
    if state.session_pawn==player then
        pcall(clear_arm_preview);pcall(clear_right_arm_preview);pcall(clear_stable_body);pcall(clear_rig)
        pcall(restore_meshes,player);pcall(restore_walk)
    end
    smooth_turn.yaw=nil;smooth_turn.axis=0
    state.refresh_body=true
end
-- A cut can briefly return the view target to the hero. Give Sequencer time to
-- take the next shot before creating VR hands or consuming the skip button again.
function Core.cinema_between_shots(dt)
    local play=state.cinema
    if not play then return false end
    play.gap=play.gap+math.max(0,dt or 0)
    return play.gap<.25
end
function Core.begin_death_view(d,pawn,pc,world)
    -- Restore exactly the game meshes this session hid. Keep helper actors
    -- hidden; the ragdoll stays on its original skeleton and physics asset.
    local mesh=pawn.Mesh
    local original=hidden_meshes[mesh]
    pcall(restore_meshes,pawn)
    if stable_body.source==mesh then pcall(restore_body_attachments) end
    if original and original.pawn==pawn and live(mesh) and not pawn.bHidden then
        local flags={mesh=mesh,owner=mesh.bOwnerNoSee,hidden=mesh.bHiddenInGame,visible=mesh.bVisible}
        d.body=flags
        if flags.owner==true then mesh:SetOwnerNoSee(false) end
        if flags.hidden==true then mesh:SetHiddenInGame(false,false) end
        if flags.visible==false then mesh:SetVisibility(true,false) end
    end
    if view_restore then
        local entry=view_restore
        view_restore=nil
        pcall(function()
            -- Gothic may already have selected its own death camera.
            if entry.controller==pc and pc:GetViewTarget()==pawn and live(entry.target) then
                local level=entry.target:get_outer()
                if live(level) and level:get_outer()==world then pc:SetViewTargetWithBlend(entry.target,.6,2,2,false) end
            end
        end)
    end
    local start=d.last_view
    if not start or not cfg.player_view then return end
    local ok_native,native=pcall(function() return diagnostic_vec(pc.PlayerCameraManager:GetCameraLocation()) end)
    local ok_heading,heading=pcall(function() return stable_body.tracker:K2_GetComponentRotation().Yaw end)
    -- The base is from the immediately preceding valid gameplay frame. A
    -- teleported/replaced pawn must use its current game camera immediately.
    local origin=diagnostic_vec(pawn:K2_GetActorLocation())
    if Core.distance(start,origin)>260 then return end
    local goal=Core.death_camera_goal(start,ok_native and native,ok_heading and heading or start.yaw)
    local sys=uevr.api:find_uobject('Class /Script/Engine.KismetSystemLibrary'):get_class_default_object()
    local hit=StructObject.new(uevr.api:find_uobject('ScriptStruct /Script/Engine.HitResult'))
    local color=StructObject.new(uevr.api:find_uobject('ScriptStruct /Script/CoreUObject.LinearColor'))
    local ignore={pawn}
    for actor in pairs(rig.actors) do if live(actor) then ignore[#ignore+1]=actor end end
    local blocked=sys:SphereTraceSingle(pawn,engine_vec(start.x,start.y,start.z),engine_vec(goal.x,goal.y,goal.z),
        9,0,true,ignore,0,hit,true,color,color,0)
    if blocked then
        local f=math.max(0,math.min(1,hit.Time)-.04)
        d.wall_fraction=f
        for _,axis in ipairs({'x','y','z'}) do goal[axis]=start[axis]+(goal[axis]-start[axis])*f end
    end
    d.camera={start=start,goal=goal,elapsed=0}
end
function Core.end_death_body(d,pawn)
    local f=d.body
    if f and d.pawn==pawn and pawn.Mesh==f.mesh and live(f.mesh) then
        if f.owner==true then f.mesh:SetOwnerNoSee(true) end
        if f.hidden==true then f.mesh:SetHiddenInGame(true,false) end
        if f.visible==false then f.mesh:SetVisibility(false,false) end
    end
end
local function apply_mesh_visibility(mesh,original,allow_original)
    local show_original=allow_original and original.head~=nil
    local hidden=not show_original
    if mesh.bOwnerNoSee~=hidden then mesh:SetOwnerNoSee(hidden) end
    if mesh.bHiddenInGame~=hidden then mesh:SetHiddenInGame(hidden,false) end
    if show_original and not mesh:IsBoneHiddenByName(original.head) then
        mesh:HideBoneByName(original.head,0) -- PBO_None: физические тела не уничтожаем
    end
end
local function update_meshes(pawn,dt)
    if not cfg.enabled or not cfg.hide_body then restore_meshes();return end
    -- Use one body state for the tick. Keep checking for engine visibility
    -- resets every frame, including the frame of a component-list refresh.
    local allow_original=cfg.show_body and not (stable_body.ready and live(stable_body.obj))
    mesh_scan_time=mesh_scan_time-dt
    if mesh_scan_time<=0 then
        mesh_class=mesh_class or uevr.api:find_uobject('Class /Script/Engine.MeshComponent')
    end
    if mesh_scan_time>0 or not mesh_class then
        for mesh,original in pairs(hidden_meshes) do
            if UEVR_UObjectHook.exists(mesh) then apply_mesh_visibility(mesh,original,allow_original)
            else hidden_meshes[mesh]=nil end
        end
        if mesh_scan_time<=0 then mesh_scan_time=.5 end
        return
    end
    mesh_scan_time=.5
    local current={}
    for _,mesh in ipairs(pawn:K2_GetComponentsByClass(mesh_class)) do
        if not rig.owned[mesh] then
        current[mesh]=true
        if hidden_meshes[mesh]==nil then
            hidden_meshes[mesh]={pawn=pawn,owner=mesh.bOwnerNoSee,hidden=mesh.bHiddenInGame}
            if cfg.show_body and mesh.GetNumBones then
                local head=bone_named(mesh,'Head')
                if head then
                    hidden_meshes[mesh].head_hidden=mesh:IsBoneHiddenByName(head)
                    hidden_meshes[mesh].head=head
                end
            end
        end
        apply_mesh_visibility(mesh,hidden_meshes[mesh],allow_original)
        end
    end
    for mesh,original in pairs(hidden_meshes) do
        if not current[mesh] then
            if UEVR_UObjectHook.exists(mesh) then
                if original.shadow_applied then mesh.bCastHiddenShadow=original.hidden_shadow;mesh:SetCastShadow(original.cast_shadow) end
                mesh:SetOwnerNoSee(original.owner)
                mesh:SetHiddenInGame(original.hidden,false)
                if original.head and not original.head_hidden then mesh:UnHideBoneByName(original.head) end
            end
            hidden_meshes[mesh]=nil
        end
    end
end

local function fault(err)
    pcall(restore_walk)
    snapshot=nil
    previous=nil
    state.message='Ошибка совместимости: '..tostring(err)
    if last_error~=state.message then
        print('[GothicVR] '..state.message)
        if json then pcall(json.dump_file,'gothic_vr_camera_error.json',{error=tostring(err)},4) end
        last_error=state.message
    end
    pcall(clear_rig)
    pcall(restore_view)
    pcall(restore_dialogue)
    pcall(restore_meshes)
end
local function pose(side)
    state.tracking_points=state.tracking_points or {}
    return Core.tracking_position(state.tracking_points,side,state.ticks,vr,UEVR_Vector3f,UEVR_Quaternionf)
end
function pickup.bow_performance(dt,logic,meshes,visual)
    local b=pickup.bow
    if state.bow_active then b.perf_tail=3 end
    if not b.perf_tail or b.perf_tail<=0 then return end
    local final=not state.bow_active and b.perf_tail<=dt
    if not state.bow_active then b.perf_tail=b.perf_tail-dt end
    if b.perf_shot_age then b.perf_shot_age=b.perf_shot_age+dt end
    local phase=not state.bow_active and 'holstered' or b.active and 'drawing' or
        (b.perf_shot_age and b.perf_shot_age<3) and 'after_shot' or 'ready'
    b.perf=b.perf or {};local v=b.perf[phase] or {frames=0,seconds=0,logic=0,meshes=0,visual=0}
    b.perf[phase]=v;v.frames=v.frames+1;v.seconds=v.seconds+dt
    v.logic=v.logic+logic;v.meshes=v.meshes+meshes;v.visual=v.visual+visual
    v.parts=v.parts or {}
    for name,time in pairs(b.cost or {}) do v.parts[name]=(v.parts[name] or 0)+time end
    if final or state.ticks>=(b.perf_due or 0) or b.perf_phase~=phase then
        b.perf_phase=phase
        b.perf_due=state.ticks+120
        local rows={}
        for name,t in pairs(b.perf) do
            local parts={};for key,time in pairs(t.parts or {}) do parts[key]=time*1000/t.frames end
            rows[name]={logic_parts_ms=parts,frames=t.frames,fps=t.seconds>0 and t.frames/t.seconds or 0,
                bow_logic_ms=t.logic*1000/t.frames,all_mesh_update_ms=t.meshes*1000/t.frames,bow_visual_ms=t.visual*1000/t.frames}
        end
        pcall(json.dump_file,'gothic_vr_bow_performance.json',{version='0.3.297',phases=rows,
            arrow_in_hand=b.carried==true,preview_visible=rig.quiver_arrow~=nil and rig.quiver_arrow.visible==true,
            note='os.clock call intervals; engine tick FPS; not GPU time or headset latency'},4)
    end
end
-- Native quick-release montages also contain FMOD shoot and reload/pull notifies.
-- Replace only these two cosmetic notifications on the current VR player's mesh.
-- Never intercept ReleaseBowString, which owns native ammunition and flight.
function pickup.prepare_bow_audio(pawn)
    local audio=pickup.bow_audio
    if not audio then audio={};pickup.bow_audio=audio end
    if audio.disabled then return end
    if not audio.hooked then
        local api=uevr.api
        local cls=api:find_uobject('BlueprintGeneratedClass /FMODStudio/AnimNotify_FMODPlayEvent.AnimNotify_FMODPlayEvent_C')
        local fn=live(cls) and cls:find_function('Received_Notify')
        local lib=api:find_uobject('Class /Script/FMODStudio.FMODBlueprintStatics')
        if not fn or not lib or fn:get_outer()~=cls then return end
        audio.lib=lib:get_class_default_object()
        for _,key in ipairs({'Pull','Shoot'}) do
            local n='SFX_COMBAT_Ranged_Bow_'..key
            local path='SFX/Combat/Ranged/'..n
            audio[key]=api:find_uobject('FMODEvent /Game/FMOD/Events/'..path..'.'..n)
            if not live(audio[key]) then audio[key]=audio.lib:FindEventByName('event:/'..path) end
            if not live(audio[key]) then return end
        end
        fn:hook_ptr(function(_,notify,args)
            if not audio.mesh or not state.bow_active or state.crossbow_active or state.loading then return end
            local ok,replace=pcall(function()
                if args.MeshComp~=audio.mesh then return false end
                local event=notify.Event
                return event==audio.Pull or event==audio.Shoot
            end)
            if ok and replace then audio.skipped=(audio.skipped or 0)+1;return false end
        end,nil)
        audio.hooked=true
    end
    audio.mesh=pawn.Mesh
    return live(audio.mesh) and audio or nil
end
function pickup.bow_note(key,pawn,point)
    local audio=pickup.bow_audio
    if not point or not audio or audio.disabled or not live(audio.mesh) or pawn.Mesh~=audio.mesh or
        not state.bow_active or state.crossbow_active or not live(rig.weapon) then return end
    -- KeepWorldPosition (1). The source starts at the solved string, even
    -- when the weapon mesh pivot is at the opposite end of the grip.
    local ok,source=pcall(function()
        return audio.lib:PlayEventAttached(audio[key],rig.weapon,'None',point,1,true,true,true)
    end)
    if not ok or not live(source) then
        audio.mesh=nil;audio.disabled=true
        audio.error=ok and 'No FMOD emitter' or tostring(source)
    else
        local k=key=='Pull' and 'pulls' or 'shots'
        audio[k]=(audio[k] or 0)+1
    end
end
function pickup.end_bow(controller,pawn)
    local b=pickup.bow
    if pickup.bow_audio then pickup.bow_audio.mesh=nil end
    b.pull_note=nil;b.audio_checked=nil
    if b.shot and b.shot.lease and live(b.shot.runtime) then pcall(function() b.shot.runtime:FinishVRBowRelease(b.shot.lease) end) end
    if rig.parked_arrow then pickup.restore_idle_arrow() end
    local cleanup=pawn~=nil
    if not cleanup and not state.loading and (b.parked_aim or b.flights or (b.shot and b.shot.move)) then
        local current=uevr.api:get_local_pawn(0)
        local level=live(current) and current:get_outer()
        cleanup=live(level) and level:get_outer()==state.session_world
        if cleanup and b.flights then pickup.bow_monitor_flights(0,true) end
    end
    if cleanup and b.shot and b.shot.move then pickup.restore_bow_flight(b.shot) end
    if cleanup and b.parked_aim then pickup.restore_bow_flight(b.parked_aim) end
    b.parked_aim=nil;b.park_poll=0
    b.carried=false;b.active=false;b.down=false;b.blocked=false;b.last=nil;b.draw=0
    state.bow_arrow_held=false;state.bow_arrow_nocked=false
    b.trigger_latch=state.bow_trigger==true;b.quiver_pawn=nil;b.quiver_item=nil;b.phase=nil
    if rig.quiver_arrow and rig.quiver_arrow.visible then
        if live(rig.quiver_arrow.node) then rig.quiver_arrow.node:SetVisibility(false,false) end
        rig.quiver_arrow.visible=false
    end
    state.bow_active=false;pickup.bow.pulse=0;pickup.bow.shot=nil;pickup.bow.last_fired_arrow=nil
    if pickup.bow.aim then
        pickup.release_aim_heading(pickup.bow.aim,pawn,controller)
        pcall(function() vr.set_aim_method(pickup.bow.aim.method);vr.set_mod_value('VR_AimModifyPlayerControlRotation',pickup.bow.aim.modify) end)
        pickup.bow.aim=nil
    end
end
-- The native owner's SuspendOwner/EndPlay clears its release and projectiles.
-- On death or travel only release our process-wide aim options and Lua references.
function pickup.forget_bow_session()
    local aim=pickup.bow.aim
    if aim then
        pcall(vr.set_aim_method,aim.method)
        pcall(vr.set_mod_value,'VR_AimModifyPlayerControlRotation',aim.modify)
    end
    if pickup.bow_audio then pickup.bow_audio.mesh=nil end
    pickup.bow={trigger_latch=state.bow_trigger==true}
    state.bow_arrow_held=false;state.bow_arrow_nocked=false;state.bow_active=false
end
-- Read-only, once per script load with a bow equipped. No RPC/state changes.
function pickup.inspect_bow(pawn,carry)
    local out={version='0.3.297',objects={}}
    local function inspect(obj)
        if not live(obj) or #out.objects>=24 then return end
        local row={name=obj:get_full_name(),fields={},bones={}};out.objects[#out.objects+1]=row
        local ok,err=pcall(function()
            local cls=obj:get_class();local depth=0
            while cls and depth<4 do
                local prop=cls:get_child_properties();local count=0
                while prop and count<160 do
                    row.fields[#row.fields+1]={name=prop:get_fname():to_string(),type=prop:get_class():get_name()}
                    prop=prop:get_next();count=count+1
                end
                cls=cls:get_super_struct();depth=depth+1
            end
        end)
        if not ok then row.error=tostring(err) end
        pcall(function() for i=0,math.min(obj:GetNumBones(),128)-1 do row.bones[#row.bones+1]=obj:GetBoneName(i):to_string() end end)
    end
    local cls=uevr.api:find_uobject('Class /Script/Engine.ActorComponent')
    for _,obj in ipairs(pawn:K2_GetComponentsByClass(cls)) do
        if obj:get_full_name():lower():find('archery',1,true) or obj:get_full_name():lower():find('bow',1,true) then inspect(obj) end
    end
    local actor=carry:GetItemVisual();inspect(actor)
    if live(actor) then
        for _,obj in ipairs(actor:K2_GetComponentsByClass(cls)) do
            inspect(obj)
            pcall(function() inspect(obj:GetAnimInstance()) end)
        end
    end
    pcall(json.dump_file,'gothic_vr_bow_structure.json',out,4)
end

-- The gesture supplies its own physical trigger edge. Only the native
-- crossbow ability loads ammunition and commits the eventual release.
function pickup.cancel_crossbow_shot(pawn)
    local s=pickup.crossbow_shot
    if not s or not (s.pending or s.priming) then return end
    if pawn~=s.pawn or not live(s.runtime) then pickup.crossbow_shot=nil;return end
    s.runtime:CancelVRCrossbowShot(pawn,s.serial)
    local phase=s.runtime:GetVRCrossbowPhase(s.serial)
    s.pending=phase==1 or phase==2;s.priming=phase==3
    if s.pressed and (phase==0 or phase==2) then
        s.issued=phase==2 or s.runtime:WasVRCrossbowReleaseIssued(s.serial)
        s.retry_loaded=not s.issued
    end
end

function pickup.crossbow_component(pawn)
    if not live(pawn) then return end
    local carry=pawn:GetCarryComponent()
    local visual=live(carry) and carry:GetItemVisual()
    if not live(visual) then pickup.crossbow_component_cache=nil;return end
    local cache=pickup.crossbow_component_cache
    if cache and cache.pawn==pawn and cache.visual==visual and live(cache.component)
        and cache.component:GetBowOrCrossbowWeapon()==visual then return cache.component,visual end
    local cls=uevr.api:find_uobject('Class /Script/G1R.CrossbowComponent')
    if cls then
        for _,component in ipairs(pawn:K2_GetComponentsByClass(cls) or {}) do
            if live(component) and component:GetBowOrCrossbowWeapon()==visual then
                pickup.crossbow_component_cache={pawn=pawn,visual=visual,component=component}
                return component,visual
            end
        end
    end
    pickup.crossbow_component_cache=nil
end

function pickup.crossbow_input_blocked(pawn)
    return not cfg.enabled or state.loading or not state.hmd_active or state.menu_active or state.ui_blocked
        or state.interacting or state.native_interaction_pawn==pawn or dialogue_input.active or wheel.open
end

function pickup.prime_crossbow(pawn)
    local old=pickup.crossbow_shot
    if (old and (old.pending or old.priming)) or not live(pickup.runtime) or pickup.crossbow_input_blocked(pawn) then return false end
    local component,visual=pickup.crossbow_component(pawn)
    if not component then return false end
    local serial=pickup.runtime:PrimeVRCrossbow(pawn,component)
    if not serial or serial<=0 then return false end
    pickup.crossbow_shot={pawn=pawn,runtime=pickup.runtime,serial=serial,visual=visual,pending=false,priming=true}
    return true
end

function pickup.fire_crossbow(pawn,controller,origin,forward)
    local old=pickup.crossbow_shot
    if old and old.pending then return false,'busy' end
    if not live(pawn) or not live(pickup.runtime) or not origin or not forward then return false,'unavailable' end
    if pickup.crossbow_input_blocked(pawn) then return false,'input_blocked' end
    local component,visual=pickup.crossbow_component(pawn)
    if not component then return false,'no_equipped_crossbow' end
    local muzzle=engine_vec(origin.X or origin.x,origin.Y or origin.y,origin.Z or origin.z)
    local axis=engine_vec(forward.X or forward.x,forward.Y or forward.y,forward.Z or forward.z)
    local n=Core.crossbow_nocks[rig.crossbow_fitted]
    if not live(rig.weapon) or not n then return false,'no_presented_rail' end
    local local_nock=engine_vec(n[1]+n[4],n[2]+n[5],n[3]+n[6])
    local read_state,archery_state=pcall(function() return tonumber(tostring(component.m_CurrentArcheryState)) end)
    local serial=pickup.runtime:QueueVRCrossbowShot(pawn,component,muzzle,axis,rig.weapon,local_nock,read_state and archery_state or -1)
    if not serial or serial<=0 then return false,'native_rejected' end
    pickup.crossbow_shot={pawn=pawn,runtime=pickup.runtime,serial=serial,visual=visual,pending=true,pressed=true,issued=false}
    if pickup.crossbow_preview then pickup.crossbow_preview(pawn,'handoff') end
    return true
end

function pickup.crossbow_flight_tick(pawn,controller,dt)
    local s=pickup.crossbow_shot
    if not s or not (s.pending or s.priming) then return end
    if not live(pawn) or pawn~=s.pawn or pickup.runtime~=s.runtime or not live(s.runtime) then
        pickup.crossbow_shot=nil;return
    end
    local phase=s.runtime:GetVRCrossbowPhase(s.serial)
    if phase==2 then s.issued=true end
    if phase==1 or phase==3 then
        local carry=pawn:GetCarryComponent()
        if pickup.crossbow_input_blocked(pawn) or not live(carry) or carry:GetItemVisual()~=s.visual then
            pickup.cancel_crossbow_shot(pawn);return
        end
    end
    if phase==0 then
        s.pending=false;s.priming=false
        if s.pressed then
            s.issued=s.issued or s.runtime:WasVRCrossbowReleaseIssued(s.serial)
            s.retry_loaded=not s.issued
        end
        if json then pcall(function()
            local result=s.runtime.VRCrossbow
            local row={serial=s.serial,status=tostring(result.Status):gsub('%z',''),pressed=s.pressed==true,
                issued=s.pressed==true and not s.retry_loaded,release_delay_ms=result.ReleaseDelayMs,
                shoot_clip_ms=result.ShootClipMs,flight_delay_ms=result.FlightDelayMs,
                ready_quick_state=result.UsedReadyQuickState==true,state_at_trigger=result.StateAtTrigger,
                nock_error_cm=result.LaunchNockErrorCm,
                rail_drift_deg=result.MaxRailAngleDeg,stock_angle_deg=result.StockLaunchAngleDeg,
                applied_angle_deg=result.AppliedLaunchAngleDeg,
                redirect_rebound=result.ReboundSerial==s.serial,timeout_phase=result.TimedOutPhase,
                timeout_flags=result.StateAtClose,stock_releases=result.Releases,flights_started=result.FlightsStarted,
                montage_boosts=result.ClipBoosts,speed_cm_s=result.SpeedSerial==s.serial and result.LastSpeed or nil}
            local history=pickup.crossbow_flight_history or {}
            if #history>=12 then table.remove(history,1) end
            history[#history+1]=row;pickup.crossbow_flight_history=history
            json.dump_file('gothic_vr_crossbow_flight.json',{latest=row,requests=history},0)
        end) end
    end
end

-- Only the player's current native arrow is eligible. Never enumerate projectiles.
function pickup.bow_component(pawn)
    local b=pickup.bow
    local carry=pawn:GetCarryComponent()
    local visual=carry and carry:GetItemVisual()
    if not live(visual) then b.component=nil;b.component_visual=nil;return nil end
    if b.component_pawn==pawn and b.component_visual==visual and live(b.component) then
        local ok,weapon=pcall(function() return b.component:GetBowOrCrossbowWeapon() end)
        if ok and weapon==visual then return b.component end
    end
    b.component=nil;b.component_visual=nil
    local cls=uevr.api:find_uobject('Class /Script/G1R.BowComponent')
    if not cls then return nil end
    for _,component in ipairs(pawn:K2_GetComponentsByClass(cls) or {}) do
        local ok,weapon=pcall(function() return component:GetBowOrCrossbowWeapon() end)
        if ok and weapon==visual then
            b.component_pawn=pawn;b.component_visual=visual;b.component=component
            return component
        end
    end
    return nil -- an old, unequipped component must never receive VR commands
end
-- Once per bow copy; bounded inspection of this asset only, no world/object scan.
function pickup.inspect_bow_render(source,copy,actor)
    local out={version='0.3.297',source=source:get_full_name(),copy=copy:get_full_name(),bones={},morphs={}}
    local function read(key,fn)
        local ok,value=pcall(fn)
        if ok then out[key]=value else out[key..'_error']=tostring(value) end
    end
    read('string_socket',function() return actor.m_StringSocketName:to_string() end)
    read('asset',function() return source.SkeletalMesh:get_full_name() end)
    read('leader',function() local v=copy.LeaderPoseComponent;return live(v) and v:get_full_name() or 'none' end)
    read('tick_enabled',function() return copy:IsComponentTickEnabled() end)
    read('forced_lod',function() return copy.ForcedLodModel end)
    read('anim_instance',function() local v=source:GetAnimInstance();return live(v) and v:get_full_name() or 'none' end)
    read('postprocess',function() local v=source.PostProcessAnimInstance;return live(v) and v:get_full_name() or 'none' end)
    read('morph_count',function()
        local morphs=source.SkeletalMesh.MorphTargets
        if morphs==nil then return 'not exposed' end
        local count=0
        for _,m in ipairs(morphs) do
            count=count+1;if count>32 then break end
            out.morphs[#out.morphs+1]=m:get_full_name()
        end
        return count
    end)
    for i=0,math.min(copy:GetNumBones(),16)-1 do
        local bone=copy:GetBoneName(i)
        out.bones[#out.bones+1]={name=bone:to_string(),parent=copy:GetParentBone(bone):to_string()}
    end
    pcall(json.dump_file,'gothic_vr_bow_render.json',out,4)
end
function pickup.at_quiver(d,side)
    if not d or not live(d.obj) or not stable_body.ready or not stable_body.body_yaw
        or not live(stable_body.tracker) then return false,'tracker_unavailable' end
    local anchor=rig.anchors[d.obj]
    if not live(anchor) and not d.wrist then return false,'wrist_unavailable' end
    local hand=live(anchor) and anchor:K2_GetComponentLocation() or d.obj:GetSocketLocation(d.wrist)
    local head=stable_body.tracker:K2_GetComponentLocation()
    local dx,dy=hand.X-head.X,hand.Y-head.Y
    local yaw=math.rad(stable_body.body_yaw)
    local forward=dx*math.cos(yaw)+dy*math.sin(yaw)
    local lateral=-dx*math.sin(yaw)+dy*math.cos(yaw)
    if side=='l' then lateral=-lateral end
    if Core.quiver_zone(forward,lateral,hand.Z-head.Z) then return true end
    return false,'outside_quiver'
end
function pickup.take_quiver_arrow(pawn)
    if not pickup.at_quiver(rig.right_driver,'r') then return false end
    local ammo=uevr.api:find_uobject('ASClass /Script/Angelscript.ItAm_Arrow') or uevr.api:find_uobject('Class /Script/Angelscript.ItAm_Arrow')
    return live(ammo) and pickup.consume_count(pawn,ammo)>0
end

function pickup.bow_aim_point(driver)
    local b=pickup.bow
    if rig.bow_pose and b.visual==rig.weapon and b.guide_rest and live(rig.weapon) then
        local km=Core.bow_math(b,uevr.api)
        local p=b.guide_rest
        return km:TransformLocation(rig.weapon:K2_GetComponentToWorld(),engine_vec(p.x,p.y,p.z))
    end
    return rig.clone:GetSocketLocation(driver.palm_index or driver.wrist)
end

function pickup.bow_pinch(driver)
    -- The distal joints move with the posed hand. The wrist and the base of the
    -- index finger are several cm behind the nock when the fingers are curled.
    if driver.fingers and not driver.bow_pinch_bones then
        local bones={}
        for _,joint in ipairs(driver.fingers) do
            if joint.segment==3 then bones[joint.finger]=joint.bone end
        end
        driver.bow_pinch_bones=bones
    end
    local bones=driver.bow_pinch_bones
    if bones and bones.thumb and bones.index then
        local thumb=driver.obj:GetSocketLocation(bones.thumb)
        local index=driver.obj:GetSocketLocation(bones.index)
        return engine_vec((thumb.X+index.X)*.5,(thumb.Y+index.Y)*.5,(thumb.Z+index.Z)*.5)
    end
    return driver.obj:GetSocketLocation(driver.palm_index or driver.wrist)
end

function pickup.has_quiver_bolt(pawn,inventory_only)
    local ammo=uevr.api:find_uobject('ASClass /Script/Angelscript.ItAm_Bolt') or uevr.api:find_uobject('Class /Script/Angelscript.ItAm_Bolt')
    if live(ammo) and pickup.consume_count(pawn,ammo)>0 then return true end
    if inventory_only then return false,'no_spare_bolt' end
    -- Gothic may already have moved the last bolt from inventory to its weapon.
    local component,visual=pickup.crossbow_component(pawn)
    if live(visual) and visual:get_class():find_function('HasArrowNotched') and visual:HasArrowNotched() then return true end
    if live(component) and component:get_class():find_function('IsNotchingArrowOntoBow') and component:IsNotchingArrowOntoBow() then return true end
    if not live(ammo) then return false,'bolt_definition_unavailable' end
    return false,'no_bolts'
end

function pickup.clear_crossbow(pawn,forget)
    local loadout=pickup.crossbow_load
    pickup.crossbow_load=nil
    state.crossbow_support=false;pickup.l.crossbow_hold=nil
    state.crossbow_bolt_phase=nil
    local input=state.crossbow_input
    input.enabled=false;input.grip=false;input.support_press=nil;input.seeking=nil;input.fire=nil;input.dropped=nil
    if forget then
        pickup.crossbow_shot=nil
        pickup.crossbow_component_cache=nil
    elseif loadout then
        pickup.cancel_crossbow_shot(loadout.pawn)
        pickup.crossbow_string('empty',0)
        pickup.crossbow_preview(pawn,'empty',nil,nil,nil,0)
    end
end

function pickup.crossbow_tick(pawn,controller,dt)
    local input=state.crossbow_input
    local active=state.crossbow_active and cfg.enabled and state.hmd_active and not state.loading and
        not state.menu_active and not state.interacting and not state.ui_blocked and not state.native_hands and
        not dialogue_input.active and not menu_pointer.blocking and not menu_pointer.overlay and
        (menu_pointer.close_grace or 0)<=0 and not wheel.open
    local loadout=pickup.crossbow_load
    if loadout and (not active or loadout.pawn~=pawn or loadout.weapon~=rig.weapon) then
        pickup.clear_crossbow(pawn,false)
        loadout=nil
    end
    pickup.crossbow_flight_tick(pawn,controller,dt)
    if not active then return end
    if not loadout then
        loadout={phase='empty',progress=0,pawn=pawn,weapon=rig.weapon}
        pickup.crossbow_load=loadout
    end
    local fire,dropped=input.fire,input.dropped
    input.fire=nil;input.dropped=nil
    local request=loadout.request
    if request and not request.pending then
        if request.retry_loaded and loadout.phase=='empty' then
            loadout.phase='loaded'
            loadout.progress=1
            loadout.reason='release_not_issued'
            fire=false
            input.seeking=nil
        end
        loadout.request=nil
    end
    local front,rear,up,forward=pickup.crossbow_rail()
    local driver=rig.hand_driver
    local left_ok=driver and live(driver.obj) and not live(pickup.l.actor) and not pickup.l.menu_def
    local held=input.enabled and input.left and left_ok
    local hand
    local previous=loadout.phase
    if dropped and (previous=='held' or previous=='drawing') then
        loadout.phase='empty'
        loadout.progress=0
    end
    if previous=='empty' and input.seeking then
        local inside,reason=pickup.at_quiver(driver,'l')
        if inside then
            if not held then reason='left_hand_busy'
            elseif not front or not rear or not up then reason='waiting_for_rail'
            elseif not pose('l') then reason='tracking_unavailable'
            elseif pickup.crossbow_shot and pickup.crossbow_shot.pending and not pickup.crossbow_shot.issued then reason='release_pending'
            else
                local available,why=pickup.has_quiver_bolt(pawn,pickup.crossbow_shot and pickup.crossbow_shot.pending)
                input.seeking=nil
                if available then
                    hand=pickup.bow_pinch(driver)
                    loadout.phase='held'
                else reason=why end
            end
        end
        loadout.reason=reason
    else
        if (loadout.phase=='held' or loadout.phase=='drawing') and held and pose('l') then hand=pickup.bow_pinch(driver) end
        Core.crossbow_slide(loadout,hand,front,rear,up,held,dt)
    end
    if previous~=loadout.phase then
        if loadout.phase=='empty' and loadout.primed then
            pickup.cancel_crossbow_shot(pawn)
            loadout.primed=nil
        elseif (loadout.phase=='drawing' or loadout.phase=='loaded') and not loadout.primed then
            loadout.primed=pickup.prime_crossbow(pawn)
        end
    end
    if fire or loadout.trigger_wait then
        pickup.crossbow_trigger(loadout,pawn,controller,dt,fire,front,rear,forward)
    end
    pickup.crossbow_string(loadout.phase,loadout.progress)
    state.crossbow_bolt_phase=loadout.phase
    pickup.crossbow_preview(pawn,loadout.phase,hand,front,rear,loadout.progress,up,forward)
    if loadout.reported~=loadout.phase or loadout.report_reason~=loadout.reason then
        loadout.reported=loadout.phase
        loadout.report_reason=loadout.reason
        if json then pcall(json.dump_file,'gothic_vr_crossbow_load.json',{version='0.3.297',
            phase=loadout.phase,rail_ready=front~=nil,reason=loadout.reason},2) end
    end
end

function pickup.crossbow_trigger(loadout,pawn,controller,dt,fire,front,rear,forward)
    local wait=loadout.trigger_wait
    loadout.trigger_wait=nil
    if loadout.phase~='loaded' or not front or not rear or not pose('r') then return end
    local x,y,z=front.X-rear.X,front.Y-rear.Y,front.Z-rear.Z
    if forward then x,y,z=forward.X,forward.Y,forward.Z end
    local length=math.sqrt(x*x+y*y+z*z)
    if length<=0 then return end
    x,y,z=x/length,y/length,z/length
    local origin,axis=rear,engine_vec(x,y,z)
    if wait and not fire then
        wait.remaining=wait.remaining-dt
        local p,v=wait.origin,wait.axis
        if dt<=0 or wait.remaining<=0 or (p.X-rear.X)^2+(p.Y-rear.Y)^2+(p.Z-rear.Z)^2>25
            or v.X*x+v.Y*y+v.Z*z<.985 then return end
        origin,axis=p,v
    end
    local prior=pickup.crossbow_shot
    if prior and prior.pending then
        if prior.issued then
            loadout.trigger_wait=(not fire and wait) or {remaining=.16,origin=engine_vec(rear.X,rear.Y,rear.Z),axis=axis}
        end
        return
    end
    local accepted,reason=pickup.fire_crossbow(pawn,controller,origin,axis)
    loadout.reason=reason
    if accepted then
        loadout.phase='empty'
        loadout.progress=0
        loadout.primed=nil
        loadout.request=pickup.crossbow_shot
    end
end

function pickup.capture_arrow_fingers(arrow,driver,pawn)
    if rig.arrow_carry_grip or not live(arrow) or not driver.fingers or
        not live(driver.source) or arrow:GetAttachParentActor()~=pawn then return end
    local socket=arrow:GetAttachParentSocketName()
    if not socket then return end
    local name=socket:to_string():lower()
    if not (name:find('arrow',1,true) or name:find('hand_r',1,true) or name:find('righthand',1,true)) then return end
    local p=driver.source:GetSocketLocation(socket)
    local wrist=driver.source:GetSocketLocation(driver.wrist)
    if (p.X-wrist.X)^2+(p.Y-wrist.Y)^2+(p.Z-wrist.Z)^2>18^2 then return end
    local fingers={}
    for _,joint in ipairs(driver.fingers) do
        local q=driver.source:GetSocketTransform(joint.bone,3).Rotation
        fingers[joint.bone:to_string()]={x=q.X,y=q.Y,z=q.Z,w=q.W}
    end
    rig.arrow_carry_grip={side='r',source=driver.source,fingers=fingers}
end

function pickup.bow_tail(driver,nocked)
    local pinch=pickup.bow_pinch(driver)
    if not nocked or not rig.bow_nock or not live(rig.weapon) then return pinch end
    local b=pickup.bow
    local km=Core.bow_math(b,uevr.api)
    local basis=rig.weapon:K2_GetComponentToWorld()
    local target=km:InverseTransformLocation(basis,pinch)
    b.nock_weights=b.nock_weights or {}
    local x,y,z=Core.solve_bow_nock(rig.bow_nock,target,b.nock_weights)
    b.nock_gap=math.sqrt((target.X-x)^2+(target.Y-y)^2+(target.Z-z)^2)
    return km:TransformLocation(basis,engine_vec(x,y,z))
end

-- A cosmetic component owned by the VR hand actor.
function pickup.quiver_preview(tail)
    local b,preview=pickup.bow,rig.quiver_arrow
    if not b.carried or not state.bow_active then
        if preview and preview.visible then
            if live(preview.node) then preview.node:SetVisibility(false,false) end
            preview.visible=false
        end
        return
    end
    local rd,ld=rig.right_driver,rig.hand_driver
    if not rd or not ld or not live(rd.obj) or not live(rig.clone) then return end
    local km=Core.bow_math(b,uevr.api)
    if not preview or not live(preview.node) then
        if b.preview_attempted then return end
        b.preview_attempted=true
        local comp=pickup.bow_component(b.quiver_pawn)
        local arrow=live(comp) and comp:GetCurrentArrow() or nil
        if live(arrow) then pcall(pickup.capture_arrow_fingers,arrow,rd,b.quiver_pawn) end
        local original=live(arrow) and arrow.m_MeshComp or nil
        if not live(original) or not live(original.StaticMesh) then
            local cls=uevr.api:find_uobject('BlueprintGeneratedClass /Game/Items/Misc/BP_ItAm_Arrow_Visual.BP_ItAm_Arrow_Visual_C')
            local template=live(cls) and cls:get_class_default_object() or nil
            original=live(template) and template.m_MeshComp or nil
        end
        local has_source=live(original) and live(original.StaticMesh)
        -- The cooked loose-arrow mesh is present even before Gothic allocates a flight actor.
        local asset=has_source and original.StaticMesh or pickup.ember_asset('StaticMesh','/Game/Assets/Items/Misc/SM_itAm_Arrow_02.SM_itAm_Arrow_02')
        assert(live(asset),'Нет модели стрелы ItAm_Arrow')
        local box=asset:GetBounds()
        local ext={box.BoxExtent.X,box.BoxExtent.Y,box.BoxExtent.Z}
        local axis=1
        for j=2,3 do if ext[j]>ext[axis] then axis=j end end
        -- The actor's forward vector is the projectile axis. On the class
        -- template only the relative component rotation is meaningful.
        local sign=1
        if has_source then
            local relative=original.RelativeRotation
            local forward=km:InverseTransformDirection(km:MakeTransform(engine_vec(0,0,0),relative,engine_vec(1,1,1)),engine_vec(1,0,0))
            sign=({forward.X,forward.Y,forward.Z})[axis]<0 and -1 or 1
        end
        local axisvec={x=axis==1 and sign or 0,y=axis==2 and sign or 0,z=axis==3 and sign or 0}
        local origin=box.Origin
        local scale=has_source and original.RelativeScale3D or engine_vec(1,1,1)
        local owner=rig.owned[rd.obj]
        if not live(owner) then return end
        local node=assert(uevr.api:add_component_by_class(owner,uevr.api:find_uobject('Class /Script/Engine.StaticMeshComponent')))
        preview={node=node,owner=owner,visible=false,scale=engine_vec(scale.X,scale.Y,scale.Z),
            tail=engine_vec(origin.X-axisvec.x*ext[axis],origin.Y-axisvec.y*ext[axis],origin.Z-axisvec.z*ext[axis]),
            align=Core.turn_quat(axisvec,{x=1,y=0,z=0}),hit=StructObject.new(uevr.api:find_uobject('ScriptStruct /Script/Engine.HitResult'))}
        rig.quiver_arrow=preview
        node:SetVisibility(false,false);node:SetMobility(2);node:SetCollisionEnabled(0)
        node:SetGenerateOverlapEvents(false);node.bCastHiddenShadow=false
        node:SetCastShadow(true);node:SetOwnerNoSee(false)
        assert(node:SetStaticMesh(asset))
        node:K2_AttachToComponent(rd.obj,'None',1,1,1,false)
        if has_source then
            for i=0,original:GetNumMaterials()-1 do node:SetMaterial(i,original:GetMaterial(i)) end
        end
        node:SetHiddenInGame(false,false)
    end
    local start=tail or pickup.bow_tail(rd,b.active)
    local aim
    if b.active then aim=(b.frame_weapon==rig.weapon and b.frame_guide) or pickup.bow_aim_point(ld)
    else
        local w=rd.obj:GetSocketLocation(rd.wrist)
        aim=engine_vec(2*start.X-w.X,2*start.Y-w.Y,2*start.Z-w.Z)
    end
    if Core.distance(diagnostic_vec(start),diagnostic_vec(aim))<.1 then return end
    local frame=km:MakeTransform(start,km:FindLookAtRotation(start,aim),preview.scale)
    local q=frame.Rotation
    local rot=Core.quat_mul({x=q.X,y=q.Y,z=q.Z,w=q.W},preview.align)
    q.X,q.Y,q.Z,q.W=rot.x,rot.y,rot.z,rot.w
    frame=km:MakeTransform(engine_vec(0,0,0),km:Quat_Rotator(q),preview.scale)
    local tail=km:TransformLocation(frame,preview.tail)
    frame.Translation=engine_vec(start.X-tail.X,start.Y-tail.Y,start.Z-tail.Z)
    preview.node:K2_SetWorldTransform(frame,false,preview.hit,true)
    if not preview.visible then preview.node:SetVisibility(true,false);preview.visible=true end
end

function pickup.bow_grab()
    local b=pickup.bow
    if not rig.bow_pose or not live(rig.weapon) or b.visual~=rig.weapon or not b.string_rest then return false end
    local d=rig.right_driver
    if not d or not live(d.obj) then return false end
    local km=Core.bow_math(b,uevr.api)
    local p=b.string_rest.p
    local centre=km:TransformLocation(rig.weapon:K2_GetComponentToWorld(),engine_vec(p.x,p.y,p.z))
    local hand=pickup.bow_pinch(d)
    b.grab_gap=Core.distance(diagnostic_vec(centre),diagnostic_vec(hand))
    return b.grab_gap<=28
end
function pickup.bow_visual()
    local b=pickup.bow
    if not rig.bow_pose or not live(rig.weapon) then return end
    local tail
    if b.active and rig.bow_nock and rig.right_driver and live(rig.right_driver.obj) then
        tail=(b.frame_weapon==rig.weapon and b.frame_tail) or pickup.bow_tail(rig.right_driver,true)
    end
    if b.carried or rig.quiver_arrow then
        local ok,err=pcall(pickup.quiver_preview,tail)
        if not ok and b.preview_error~=tostring(err) then
            b.preview_error=tostring(err)
            pcall(json.dump_file,'gothic_vr_quiver.json',{status='preview failed',error=b.preview_error},4)
        end
    end
    local obj=rig.weapon
    if b.visual~=obj then
        b.restored=false;b.missing_string=nil;b.rest_source=nil;b.nock_gap=nil
        b.visual=obj;b.string=bone_named(obj,'string_01')
        b.guide_rest=nil
        local arrow_socket=bone_named(obj,'arrow')
        if arrow_socket then
            -- The arrow bone is a child of string_01 on SK_ItRw_Bow_Long_04.
            -- Save the unloaded rest position before deforming the string.
            local p=(rig.bow_morph and obj:GetSocketTransform(arrow_socket,2) or obj:GetBoneTransformByName(arrow_socket,1)).Translation
            b.guide_rest={x=p.X,y=p.Y,z=p.Z}
        end
        b.string_rest=nil
        if b.string then
            local t=rig.bow_morph and obj:GetSocketTransform(b.string,2) or obj:GetBoneTransformByName(b.string,1)
            -- Save numbers, not a borrowed engine struct that bone updates can overwrite.
            b.string_rest={p={x=t.Translation.X,y=t.Translation.Y,z=t.Translation.Z},
                q={x=t.Rotation.X,y=t.Rotation.Y,z=t.Rotation.Z,w=t.Rotation.W},
                scale={x=t.Scale3D.X,y=t.Scale3D.Y,z=t.Scale3D.Z}}
            b.rest_source='string bone'
        elseif rig.bow_morph and rig.bow_nock then
            -- Root-only bows deform the string entirely through morph targets.
            -- Acquire it at the unloaded ring measured on this very mesh.
            local p=rig.bow_nock
            b.string_rest={p={x=p[1],y=p[2],z=p[3]}}
            b.rest_source='mesh nock'
        elseif rig.bow_morph and rig.bow_string_socket and obj:DoesSocketExist(rig.bow_string_socket) then
            local p=obj:GetSocketTransform(rig.bow_string_socket,2).Translation
            b.string_rest={p={x=p.X,y=p.Y,z=p.Z}}
            b.rest_source='string socket'
        end
        if b.string_rest then
            local root=bone_named(obj,'rootbow')
            if b.guide_rest and root then
                local pivot=(rig.bow_morph and obj:GetSocketTransform(root,2) or obj:GetBoneTransformByName(root,1)).Translation
                local rest=b.string_rest.p
                local x,y,z=pivot.X-rest.x,pivot.Y-rest.y,pivot.Z-rest.z
                local brace=x*x+y*y+z*z
                if brace>=3^2 and brace<=50^2 then
                    -- Keep the arrow's rest offsets while projecting its guide
                    -- onto the handle plane. The guide stays ahead of the nock.
                    local g=b.guide_rest
                    local along=((pivot.X-g.x)*x+(pivot.Y-g.y)*y+(pivot.Z-g.z)*z)/brace
                    g.x,g.y,g.z=g.x+along*x,g.y+along*y,g.z+along*z
                end
            elseif root and rig.bow_morph then
                -- Stretch follows mesh X. Place the guide on the grip plane
                -- and retain the string ring's lateral and vertical offsets.
                local grip=obj:GetSocketTransform(root,2).Translation
                local p=b.string_rest.p
                b.guide_rest={x=grip.X,y=p.y,z=p.z}
            end
            if b.guide_rest then
                -- Bow-local X follows the shot. Seat the shaft on the left
                -- of the riser and just above the grip, even when the bow rolls.
                b.guide_rest.y=b.guide_rest.y-2.5
                b.guide_rest.z=b.guide_rest.z+3.5
            end
        end
    end
    if rig.bow_morph then
        -- This mesh owns its own morph buffer. It has no leader/follower and
        -- the original gameplay bow keeps its attachment and animation.
        local weight=b.active and (b.string_stretch or 0) or 0
        if rig.bow_nock then
            if b.nock_mesh~=obj then b.nock_written={};b.nock_mesh=obj end
            for _,name in ipairs(Core.bow_morph_names) do
                local value=tail and b.nock_weights[name] or 0
                if value~=b.nock_written[name] then
                    obj:SetMorphTarget(name,value,true)
                    b.nock_written[name]=value
                end
            end
        end
        if b.morph_obj~=obj or b.morph_weight~=weight then
            if not rig.bow_nock then obj:SetMorphTarget(rig.bow_morph,weight,true) end
            local previous=b.morph_weight or 0
            if b.morph_obj~=obj then b.morph_peak=0 end
            if weight>(b.morph_peak or 0) then b.morph_peak=weight end
            if (weight==0 and previous>0) or (weight>=.15 and previous<.15) or (weight>=.75 and previous<.75) then
                local ok,actual=pcall(function() return obj:GetMorphTarget(rig.bow_morph) end)
                if json then pcall(json.dump_file,'gothic_vr_bow_visual.json',{version='0.3.297',status='Bow_stretch',
                    requested_weight=rig.bow_nock and b.nock_written.Bow_stretch or weight,readback=ok and actual or nil,peak=b.morph_peak,nock_limit_gap_cm=b.nock_gap,nock_weights=b.nock_written},4) end
                if weight==0 then b.morph_peak=0 end
            end
            b.morph_weight=weight;b.morph_obj=obj
        end
        return
    end
    if not b.string_rest then
        if not b.missing_string then b.missing_string=true;pcall(json.dump_file,'gothic_vr_bow_visual.json',{version='0.3.297',status='missing string_01'},4) end
        return
    end
    if not b.active and b.restored then return end
    local km=Core.bow_math(b,uevr.api)
    if not b.active then
    local rest=b.string_rest
    local q=StructObject.new(uevr.api:find_uobject('ScriptStruct /Script/CoreUObject.Quat'))
    q.X,q.Y,q.Z,q.W=rest.q.x,rest.q.y,rest.q.z,rest.q.w
    obj:SetBoneTransformByName(b.string,km:MakeTransform(engine_vec(rest.p.x,rest.p.y,rest.p.z),km:Quat_Rotator(q),engine_vec(rest.scale.x,rest.scale.y,rest.scale.z)),1)
        b.restored=true
    end
    if not b.active then b.visual_report_phase=false end
    if b.active and rig.right_driver and live(rig.right_driver.obj) then
        b.restored=false
        local d=rig.right_driver
        local point=pickup.bow_pinch(d)
        local base=b.string_rest.p
        local rest=km:TransformLocation(obj:K2_GetComponentToWorld(),engine_vec(base.x,base.y,base.z))
        local dx,dy,dz=point.X-rest.X,point.Y-rest.Y,point.Z-rest.Z
        local distance=math.sqrt(dx*dx+dy*dy+dz*dz)
        -- Limit deformation even if tracking teleports or the model is miscalibrated.
        if distance<=90 then
            local local_point=km:InverseTransformLocation(obj:K2_GetComponentToWorld(),point)
            obj:SetBoneLocationByName(b.string,local_point,1)
        end
        if not b.visual_report_phase then
            b.visual_report_phase=true
            pcall(json.dump_file,'gothic_vr_bow_visual.json',{version='0.3.297',status=distance<=90 and 'string bone moved' or 'string distance rejected',gap_cm=distance,draw=b.draw,requested=diagnostic_vec(point),actual=diagnostic_vec(obj:GetSocketLocation(b.string))},4)
        end
    end
end

function pickup.bow_register_arrow(shot)
    local b=pickup.bow
    pickup.retire_bow_flight(shot.arrow)
    local parked=b.parked_aim
    if parked then
        b.parked_aim=nil
        if parked.arrow==shot.arrow and live(shot.arrow) and parked.move==shot.arrow.m_MovementComp then
            shot.assisted,shot.homing=parked.assisted,parked.homing
            shot.move=parked.move
            shot.prearmed=true
        else
            pickup.restore_bow_flight(parked)
        end
    end
    if live(shot.arrow) and live(shot.arrow.m_MovementComp) then
        pickup.unassist_bow_arrow(shot,shot.arrow,shot.arrow.m_MovementComp)
    end
    if shot.damage_registered~=nil or not live(pickup.runtime) then return end
    local called,registered=pcall(function()
        return pickup.runtime:RememberBowFlight(shot.pawn,shot.arrow,shot.def,shot.velocity.draw)
    end)
    shot.damage_registered=called and registered or false
end

function pickup.retire_bow_flight(arrow)
    local flights=pickup.bow.flights
    if not flights then return end
    for i=#flights,1,-1 do
        if flights[i].arrow==arrow then
            pickup.restore_bow_flight(flights[i])
            table.remove(flights,i)
        end
    end
end

function pickup.bow_is_current_arrow(arrow,previous,component,pawn)
    if not live(arrow) then return false end
    if arrow~=previous then
        local parent=arrow:GetAttachParentActor()
        return not live(parent) or parent==pawn or (live(component) and parent==component:GetBowOrCrossbowWeapon())
    end
    -- A reused arrow is eligible again only once Gothic actually nocks it on this shooter.
    local ok,nocked=pcall(function()
        local parent=arrow:GetAttachParentActor()
        if not live(parent) or (parent~=pawn and parent~=component:GetBowOrCrossbowWeapon()) then return false end
        local v=arrow.m_MovementComp.Velocity
        return v.X*v.X+v.Y*v.Y+v.Z*v.Z<100
    end)
    return ok and nocked
end

function pickup.restore_idle_arrow()
    local parked=rig.parked_arrow
    rig.parked_arrow=nil
    if parked and live(parked.mesh) then parked.mesh:SetHiddenInGame(parked.hidden,false) end
end

function pickup.bow_parked_visual(pawn,dt,release)
    local b=pickup.bow
    if release or b.shot or b.pulse>0 then
        if rig.parked_arrow then pickup.restore_idle_arrow() end
        b.park_poll=.15
        return
    end
    b.park_poll=(b.park_poll or 0)-dt
    if b.park_poll>0 then return end
    b.park_poll=.12
    local comp=pickup.bow_component(pawn)
    local arrow=live(comp) and comp:GetCurrentArrow() or nil
    local parent=live(arrow) and arrow:GetAttachParentActor() or nil
    local visual=live(comp) and comp:GetBowOrCrossbowWeapon()
    local mine=live(parent) and (parent==pawn or parent==visual)
    if not mine and live(arrow) and not live(parent) and arrow~=b.last_fired_arrow then
        local owner=arrow:GetOwner()
        if (owner==pawn or (live(visual) and owner==visual)) and live(visual) then
            local a,p=arrow:K2_GetActorLocation(),visual:K2_GetActorLocation()
            mine=(a.X-p.X)^2+(a.Y-p.Y)^2+(a.Z-p.Z)^2<=100^2
        end
    end
    local movement=mine and arrow.m_MovementComp
    local stopped=false
    if live(movement) then
        local v=movement.Velocity
        stopped=v.X*v.X+v.Y*v.Y+v.Z*v.Z<100
    end
    if b.parked_aim and (not stopped or b.parked_aim.arrow~=arrow or b.parked_aim.move~=movement) then
        pickup.restore_bow_flight(b.parked_aim)
        b.parked_aim=nil
    end
    if stopped then
        if b.flights then pickup.retire_bow_flight(arrow) end
        b.parked_aim=b.parked_aim or {arrow=arrow}
        pickup.unassist_bow_arrow(b.parked_aim,arrow,movement)
    end
    if rig.parked_arrow and (not stopped or rig.parked_arrow.arrow~=arrow) then pickup.restore_idle_arrow() end
    if stopped and not rig.parked_arrow then
        local mesh=arrow.m_MeshComp
        if live(mesh) and not mesh.bHiddenInGame then
            rig.parked_arrow={arrow=arrow,mesh=mesh,hidden=false}
            mesh:SetHiddenInGame(true,false)
        end
    end
end

function pickup.unassist_bow_arrow(f,arrow,movement)
    if not live(arrow) or not live(movement) or arrow.m_MovementComp~=movement or (f.move and f.move~=movement) then return end
    if live(pickup.runtime) and pickup.runtime:SetVRBowAimAssist(arrow,false) then f.assisted=true end
    if movement.bIsHomingProjectile==true then
        movement.bIsHomingProjectile=false
        f.homing=true
    end
    f.move=movement
end
function pickup.restore_bow_flight(f)
    if not live(f.move) or not live(f.arrow) or f.arrow.m_MovementComp~=f.move then return end
    if f.cap and f.move.MaxSpeed==f.applied then f.move.MaxSpeed=f.cap end
    if f.assisted and live(pickup.runtime) then pickup.runtime:SetVRBowAimAssist(f.arrow,true) end
    if f.homing and f.move.bIsHomingProjectile==false then f.move.bIsHomingProjectile=true end
end
function pickup.bow_still_flying(shot)
    if not live(shot.arrow) or not live(shot.move) or shot.arrow.m_MovementComp~=shot.move then return false end
    if shot.move:IsActive() and not live(shot.arrow:GetAttachParentActor()) then return true end
    pickup.restore_bow_flight(shot)
    return false
end
function pickup.bow_monitor_flights(dt,stop)
    local b=pickup.bow
    local flights=b.flights
    if not flights then return end
    for i=#flights,1,-1 do
        local f=flights[i]
        f.age=f.age+dt
        local due=f.age>=f.next_sample
        if due or stop then
            local valid=live(f.arrow) and live(f.move) and f.arrow.m_MovementComp==f.move
            local flying=valid and not stop and f.move:IsActive()
            local speed,heading_error=0,nil
            if flying then
                local v=f.move.Velocity
                speed=math.sqrt(v.X*v.X+v.Y*v.Y+v.Z*v.Z)
                if #f.row.samples<3 and v.X*v.X+v.Y*v.Y>1 and f.v.x*f.v.x+f.v.y*f.v.y>1 then
                    heading_error=math.deg(math.atan(v.Y*f.v.x-v.X*f.v.y,v.X*f.v.x+v.Y*f.v.y))
                end
                flying=speed>=100 and not live(f.arrow:GetAttachParentActor())
                if flying and f.age<.10 and not f.corrected and
                    math.abs(speed-f.row.speed)>f.row.speed*.10 and
                    math.abs(speed-f.row.native_speed)<math.max(90,speed*.04) then
                    -- Native startup can write the launch velocity one tick later.
                    -- Never reaccelerate a deflected, attached or stopped arrow.
                    local dot=(v.X*f.v.x+v.Y*f.v.y+v.Z*f.v.z)/(speed*f.row.speed)
                    if dot>.985 then
                        f.move.Velocity=engine_vec(v.X*f.row.speed/speed,v.Y*f.row.speed/speed,v.Z*f.row.speed/speed)
                        f.corrected=true;f.row.native_rewrite=true
                    end
                end
            end
            if #f.row.samples<3 then
                f.row.samples[#f.row.samples+1]={after_s=f.age,measured_speed=speed,flying=flying==true,horizontal_error_deg=heading_error}
                if #f.row.samples==3 or not flying then
                    pcall(json.dump_file,'gothic_vr_bow_flights.json',{version='0.3.297',shots=b.flight_history,first_releases=b.first_releases},4)
                end
            end
            if not flying or f.age>12 or (#f.row.samples>=3 and not (f.cap or f.assisted or f.homing)) then
                if valid then pickup.restore_bow_flight(f) end
                table.remove(flights,i)
            else
                f.next_sample=f.age+(#f.row.samples<3 and .03 or .18)
            end
        end
    end
    if #flights==0 then b.flights=nil end
end

function pickup.bow_projectile(dt)
    local b=pickup.bow;local shot=b.shot
    if b.flights then pickup.bow_monitor_flights(dt,false) end
    if not shot then return end
    shot.time=shot.time+dt
    if shot.time>2 then
        if shot.move then pickup.restore_bow_flight(shot) end
        if shot.direct or shot.uncertain then b.direct_failed_item=shot.item end
        local command_s,montage_s
        if shot.lease and live(shot.runtime) then pcall(function()
            if shot.runtime.BowReleaseSerial==shot.lease then
                if shot.direct then command_s=shot.runtime.BowCommandAfterRelease end
                montage_s=shot.runtime.BowMontageAfterRelease
            end
            shot.runtime:FinishVRBowRelease(shot.lease)
        end) end
        b.shot=nil
        pcall(json.dump_file,'gothic_vr_bow_projectile.json',{version='0.3.297',status='timeout: native arrow did not start flying',
            release_path=shot.path,native_command_s=command_s,montage_accelerated_s=montage_s,
            arrow_available_s=shot.arrow_seen_s,input_down_s=shot.press_s,input_up_s=shot.up_s},4)
        return
    end
    local arrow=shot.arrow
    if not live(arrow) then
        -- Once identified, a destroyed projectile cannot be replaced by the
        -- next CurrentArrow loaded on the same bow.
        if arrow~=nil then
            b.shot=nil
            if shot.lease and live(shot.runtime) then shot.runtime:FinishVRBowRelease(shot.lease) end
            return
        end
        if shot.time<(shot.next_lookup or 0) then return end
        shot.next_lookup=shot.time+.035
        if not live(shot.component) then
            shot.next_lookup=shot.time+.1
            if not live(shot.pawn) then return end
            shot.component=pickup.bow_component(shot.pawn)
            if not live(shot.component) then return end
        end
        arrow=shot.component:GetCurrentArrow()
        if not pickup.bow_is_current_arrow(arrow,b.last_fired_arrow,shot.component,shot.pawn) then return end
        shot.arrow=arrow
        shot.arrow_seen_s=shot.time
        pickup.bow_register_arrow(shot)
    end
    local movement=arrow.m_MovementComp
    if not live(movement) then return end
    if shot.move and shot.move~=movement then
        b.shot=nil
        if shot.lease and live(shot.runtime) then shot.runtime:FinishVRBowRelease(shot.lease) end
        return
    end
    local parent=arrow:GetAttachParentActor()
    if live(parent) and parent~=shot.pawn and (not live(shot.component) or parent~=shot.component:GetBowOrCrossbowWeapon()) then
        b.shot=nil
        if shot.move then pickup.restore_bow_flight(shot) end
        if shot.lease and live(shot.runtime) then shot.runtime:FinishVRBowRelease(shot.lease) end
        return
    end
    -- The quick-release montage can initialize the real projectile between
    -- input and its first movement tick. Suppress any copy of its stock profile.
    pickup.unassist_bow_arrow(shot,arrow,movement)
    if not movement:IsActive() then return end
    if live(parent) then return end
    local velocity=movement.Velocity
    if velocity.X*velocity.X+velocity.Y*velocity.Y+velocity.Z*velocity.Z<10000 then return end
    -- Consume before mutation: at most one correction, never re-launch a stopped arrow.
    b.shot=nil
    b.last_fired_arrow=arrow
    if shot.audio then pickup.bow_note('Shoot',shot.pawn,shot.origin) end
    local hit=StructObject.new(uevr.api:find_uobject('ScriptStruct /Script/Engine.HitResult'))
    local v=shot.velocity
    local native_speed=math.sqrt(velocity.X*velocity.X+velocity.Y*velocity.Y+velocity.Z*velocity.Z)
    local native_heading=(v.x*v.x+v.y*v.y>1 and velocity.X*velocity.X+velocity.Y*velocity.Y>1)
        and math.deg(math.atan(velocity.Y*v.x-velocity.X*v.y,velocity.X*v.x+velocity.Y*v.y)) or nil
    local montage_s,command_s
    if shot.lease and live(shot.runtime) then
        pcall(function()
            if shot.runtime.BowReleaseSerial==shot.lease then
                montage_s=shot.runtime.BowMontageAfterRelease
                if shot.direct then command_s=shot.runtime.BowCommandAfterRelease end
                shot.runtime:FinishVRBowRelease(shot.lease)
            end
        end)
    end
    local cap=movement.MaxSpeed
    local applied=v.speed_max or v.speed
    if cap and cap>0 and cap<v.speed then
        shot.cap,shot.applied=cap,applied
        movement.MaxSpeed=applied
    end
    -- Stock Initialize can copy the definition after notching. Recheck this
    -- confirmed player projectile when it transitions to actual flight.
    pickup.unassist_bow_arrow(shot,arrow,movement)
    arrow:K2_SetActorLocation(shot.origin,false,hit,true)
    if not pickup.bow_still_flying(shot) then return end
    arrow:SetVelocity(engine_vec(v.x,v.y,v.z))
    if not pickup.bow_still_flying(shot) then return end
    movement.Velocity=engine_vec(v.x,v.y,v.z)
    local row={draw=v.draw,travel_cm=shot.travel_cm,speed=v.speed,native_speed=native_speed,
        equip=shot.equip,release_number=shot.number,prearmed=shot.prearmed==true,
        native_heading_error_deg=native_heading,
        max_speed_before=cap,max_speed_after=movement.MaxSpeed,initial_speed=movement.InitialSpeed,
        item=shot.item,delay=shot.time,input_down_s=shot.press_s,input_up_s=shot.up_s,
        aim_assist_before=shot.assisted==true,aim_assist_after=live(pickup.runtime) and pickup.runtime:GetVRBowAimAssist(arrow),
        homing_before=shot.homing==true,homing_after=movement.bIsHomingProjectile==true,
        arrow_available_s=shot.arrow_seen_s,montage_accelerated_s=montage_s,native_flying_s=shot.time,
        release_path=shot.path,native_command_s=command_s,samples={}}
    b.flight_history=b.flight_history or {};if #b.flight_history>=8 then table.remove(b.flight_history,1) end
    b.flight_history[#b.flight_history+1]=row
    if shot.number==1 then
        b.first_releases=b.first_releases or {}
        if #b.first_releases>=4 then table.remove(b.first_releases,1) end
        b.first_releases[#b.first_releases+1]=row
    end
    b.flights=b.flights or {}
    b.flights[#b.flights+1]={arrow=arrow,move=movement,v=v,row=row,age=0,next_sample=.015,
        cap=shot.cap,applied=shot.applied,assisted=shot.assisted,homing=shot.homing}
    pcall(json.dump_file,'gothic_vr_bow_projectile.json',{version='0.3.297',status='native arrow redirected',
        draw=v.draw,speed=v.speed,speed_min=v.speed_min,speed_max=v.speed_max,profile=v.profile,
        damage_registered=shot.damage_registered,delay=shot.time,arrow=arrow:get_full_name()},4)
end

function pickup.bow_tick(pawn,controller,dt)
    local cost_start=Core.profile_clock()
    local b=pickup.bow
    b.cost=b.cost or {}
    b.cost.arrow,b.cost.aim_and_report=0,0
    b.frame_tail,b.frame_guide,b.frame_weapon=nil,nil,nil
    local carry=pawn:GetCarryComponent()
    local def=carry and carry:GetEquippedItemDefinition()
    if b.item_def~=def or b.item_pawn~=pawn then
        b.item_def,b.item_pawn=def,pawn
        b.item_name=live(def) and def:get_full_name():lower() or ''
        b.item_bow=Core.is_hand_bow(def,b.item_name)
    end
    local id=b.item_name or ''
    local active=cfg.enabled and state.hmd_active and not state.menu_active and state.native_interaction_pawn~=pawn and not state.interacting and not state.ui_blocked and not dialogue_input.active and not wheel.open and b.item_bow
    state.bow_active=active
    b.pulse=math.max(0,(b.pulse or 0)-dt)
    local input_start=Core.profile_clock();b.cost.item=input_start-cost_start
    local left,right;local fire=false
    local down=state.bow_trigger==true
    if active and b.quiver_pawn and (b.quiver_pawn~=pawn or b.quiver_item~=id) then
        pickup.end_bow(controller,pawn);state.bow_active=true
    end
    if active and not b.quiver_pawn then
        b.quiver_pawn=pawn;b.quiver_item=id;b.equip=(b.equip or 0)+1;b.release_number=0
    end
    local just_taken=false
    if active and down and not b.trigger_latch and not b.shot and b.pulse<=0 then
        b.carried=pickup.take_quiver_arrow(pawn)
        b.preview_attempted=false
        just_taken=b.carried
    end
    b.trigger_latch=down
    if active and b.carried then
        left=pose('l');right=pose('r')
        if b.active then
            fire=Core.bow_step(b,left,right,down,dt,true,false)
        elseif down and not just_taken and left and right and pickup.bow_grab() then
            b.down=false
            Core.bow_step(b,left,right,true,dt,true,true)
        end
        if not down or b.blocked or not left or not right or dt<=0 or dt>.15 then
            b.carried=false;b.active=false;b.last=nil;b.blocked=false;b.down=false;b.draw=0
        end
    else
        b.active=false;b.down=false;b.blocked=false;b.last=nil;b.draw=0
    end
    state.bow_arrow_held=active and b.carried;state.bow_arrow_nocked=active and b.active
    if not b.active then b.pull_note=nil end
    local arrow_start=Core.profile_clock();b.cost.input=arrow_start-input_start
    if not active then
        if b.flights then pickup.bow_monitor_flights(dt,false) end
        pickup.end_bow(controller,pawn);return
    end
    pickup.bow_projectile(dt)
    pickup.bow_parked_visual(pawn,dt,fire)
    if b.shot then fire=false end
    local aim_start=Core.profile_clock();b.cost.arrow=aim_start-arrow_start
    if not b.inspected then b.inspected=true;pcall(pickup.inspect_bow,pawn,carry) end
    if not b.aim then
        b.aim={pawn=pawn,controller=controller,method=vr.get_aim_method(),modify=tostring(menu_pointer.setting('VR_AimModifyPlayerControlRotation','false'))}
        vr.set_aim_method(0);vr.set_mod_value('VR_AimModifyPlayerControlRotation','false')
    end
    if b.active or fire or b.pulse>0 then
        local ld,rd=rig.hand_driver,rig.right_driver
        if ld and rd and live(rig.clone) and live(rd.obj) then
            local a=pickup.bow_tail(rd,b.active or fire)
            local z=pickup.bow_aim_point(ld)
            if b.active and not b.audio_checked then
                b.audio_checked=true
                pcall(pickup.prepare_bow_audio,pawn)
            end
            if b.active and not b.pull_note and pickup.bow_audio and pickup.bow_audio.mesh and
                (b.string_stretch or 0)>=.05 then
                b.pull_note=true
                pickup.bow_note('Pull',pawn,a)
            end
            if b.active and rig.weapon and b.visual==rig.weapon and b.guide_rest then
                b.frame_weapon,b.frame_tail,b.frame_guide=rig.weapon,a,z
            end
            local km=Core.bow_math(b,uevr.api)
            if b.aim.last_aim==nil then b.aim.base_yaw=snapshot and snapshot.yaw or controller:GetControlRotation().Yaw end
            local aim=km:FindLookAtRotation(a,z)
            controller:SetControlRotation(aim)
            b.aim.last_aim=aim.Yaw
            if fire then
                local ok,speed_min,speed_max=pcall(function()
                    local params=def.m_AimingAccuracyParams
                    return params.m_SpeedWhenMinStretch,params.m_SpeedWhenMaxStretch
                end)
                local velocity=Core.bow_release({x=z.X,y=z.Y,z=z.Z},{x=a.X,y=a.Y,z=a.Z},b.start,
                    Core.distance(left,right),ok and speed_min,speed_max)
                if velocity then
                    b.last_release_draw=velocity.draw
                    b.release_mode='sampled_quick_release'
                    b.pulse=0
                    local origin=engine_vec(a.X,a.Y,a.Z)
                    local component=pickup.bow_component(pawn)
                    local arrow=live(component) and component:GetCurrentArrow() or nil
                    if live(arrow) and not rig.arrow_carry_grip then pcall(pickup.capture_arrow_fingers,arrow,rd,pawn) end
                    -- Some bows create their arrow only when the native release montage starts.
                    if not pickup.bow_is_current_arrow(arrow,b.last_fired_arrow,component,pawn) then arrow=nil end
                    b.shot={arrow=arrow,component=component,pawn=pawn,def=def,velocity=velocity,origin=origin,time=0,
                        audio=pickup.bow_audio and pickup.bow_audio.mesh and pickup.bow_audio.mesh==pawn.Mesh,
                        arrow_seen_s=live(arrow) and 0 or nil,travel_cm=(Core.distance(left,right)-b.start)*100,item=id}
                    b.release_number=(b.release_number or 0)+1
                    b.shot.equip,b.shot.number=b.equip,b.release_number
                    if live(pickup.runtime) then
                        local ok_lease,serial=pcall(function() return pickup.runtime:ArmVRBowRelease(pawn,def) end)
                        if ok_lease and serial and serial>0 then
                            b.shot.runtime=pickup.runtime;b.shot.lease=serial
                            local ok_ready,ready=pcall(function()
                                -- EArcheryState::BowInHandNotchedRelaxed (the observed parked state).
                                return b.direct_failed_item~=id and live(arrow) and tonumber(tostring(component.m_CurrentArcheryState))==6 and
                                    pickup.runtime:get_class():find_function('QueueVRNockedRelease')~=nil
                            end)
                            if ok_ready and ready then
                                local ok,accepted=pcall(function() return pickup.runtime:QueueVRNockedRelease(serial,component,arrow) end)
                                if ok and accepted then
                                    b.shot.direct=true;b.release_mode='native_nocked_quick'
                                elseif not ok then
                                    -- An interrupted call has unknown delivery status. Never send a second command.
                                    b.shot.uncertain=true;b.release_mode='native_command_error'
                                end
                            end
                        end
                    end
                    if not b.shot.direct and not b.shot.uncertain then b.pulse=.10 end
                    b.shot.path=b.release_mode
                    if live(arrow) then pickup.bow_register_arrow(b.shot) end
                end
            end
        end
    end
    if not b.active and not fire and b.pulse<=0 then pickup.release_aim_heading(b.aim,pawn,controller) end
    if fire then b.perf_shot_age=0 end
    if fire then pcall(json.dump_file,'gothic_vr_bow_release.json',{distance=Core.distance(left,right),start=b.start,item=id},4) end
    local phase=fire and 'release' or b.active and 'drawing' or b.carried and 'quiver' or 'ready'
    if b.phase~=phase then
        b.phase=phase
        local report={version='0.3.297',phase=phase,draw=fire and b.last_release_draw or b.draw,item=id,mode=b.release_mode or 'ready',grab_gap_cm=b.grab_gap,grab_radius_cm=28,component_matched=false,string_source=b.rest_source}
        local sound=pickup.bow_audio
        if sound then report.audio={hooked=sound.hooked or false,pulls=sound.pulls or 0,shots=sound.shots or 0,
            skipped_notifies=sound.skipped or 0,error=sound.error} end
        pcall(function()
            local component=pickup.bow_component(pawn)
            if live(component) then
                report.component_matched=true;report.component=component:get_full_name()
                report.aiming=component:IsAiming();report.can_aim=component:CanDoAiming()
                report.secure=component:IsSecureToFire();report.notching=component:IsNotchingArrowOntoBow()
                report.native_state=tostring(component.m_CurrentArcheryState)
            end
        end)
        pcall(json.dump_file,'gothic_vr_bow_'..phase..'.json',report,4)
        pcall(json.dump_file,'gothic_vr_bow.json',report,4)
    end
    b.cost.aim_and_report=Core.profile_clock()-aim_start
end
local function report(pawn,controller)
    print('[GothicVR] Игрок: '..pawn:get_full_name())
    print('[GothicVR] Контроллер: '..controller:get_full_name())
    local cls=uevr.api:find_uobject('Class /Script/Engine.ActorComponent')
    if cls then
        for _,component in ipairs(pawn:K2_GetComponentsByClass(cls)) do
            print('[GothicVR] Компонент: '..component:get_full_name())
        end
    end
    local ok,err=pcall(function()
        local cls=uevr.api:find_uobject('Class /Script/Engine.SkeletalMeshComponent')
        if cls then
            for _,mesh in ipairs(pawn:K2_GetComponentsByClass(cls)) do
                if not rig.owned[mesh] then
                    print('[GothicVR] Скелет: '..mesh:get_full_name())
                    for i=0,math.min(mesh:GetNumBones(),512)-1 do
                        print('[GothicVR] Кость '..i..': '..mesh:GetBoneName(i):to_string())
                    end
                end
            end
        end
        rig.weapon_stage='получение предмета'
    local carry=pawn:GetCarryComponent()
        local actor=carry and carry:GetItemVisual()
        if actor then
            print('[GothicVR] Предмет в руках: '..actor:get_full_name())
            local mesh_cls=uevr.api:find_uobject('Class /Script/Engine.MeshComponent')
            if mesh_cls then
                for _,mesh in ipairs(actor:K2_GetComponentsByClass(mesh_cls)) do
                    print('[GothicVR] Модель предмета: '..mesh:get_full_name())
                end
            end
        end
    end)
    if not ok then print('[GothicVR] Неполный отчёт о руках/оружии: '..tostring(err)) end
end

function menu_pointer.inspect_dialogue()
    local cls=uevr.api:find_uobject('Class /Script/UMG.UserWidget')
    local rows={};local signature={}
    for _,root in ipairs(cls:get_objects_matching(false)) do
        pcall(function()
            local name=root:get_full_name()
            if name:lower():find('default__',1,true) or not root:IsVisible() then return end
            if #rows>=160 then return end
            local row={name=name,children={}};rows[#rows+1]=row;signature[#signature+1]=name
            pcall(function() row.focus=root:GetDesiredFocusTarget():get_full_name() end)
            pcall(function() row.activated=root:IsActivated() end)
            local queue={root.WidgetTree.RootWidget};local i=1
            while i<=#queue and i<=100 do
                local child=queue[i];i=i+1
                if live(child) then
                    row.children[#row.children+1]={name=child:get_full_name(),visible=child:IsVisible()}
                    pcall(function() for j=0,child:GetChildrenCount()-1 do queue[#queue+1]=child:GetChildAt(j) end end)
                end
            end
        end)
    end
    table.sort(signature);local key=table.concat(signature,'|')
    if key~=menu_pointer.inspect_signature then
        menu_pointer.inspect_signature=key
        pcall(json.dump_file,'gothic_vr_dialogue_widgets.json',{version='0.3.297',widgets=rows},4)
    end
end

function menu_pointer.visible_in_tree(widget,root)
    for depth=1,24 do
        if not live(widget) then return false end
        if not widget:IsVisible() then return false end
        if widget==root then return true end
        widget=widget:GetParent()
    end
    return false
end
function menu_pointer.answer_target(root)
    local canvas=root.WidgetTree.RootWidget
    local report={}
    local found={}
    -- Follow the same child links as the actual cooked HUD. In particular a
    -- list under a collapsed Border still returns true from its own IsVisible.
    local function walk(widget,visible,depth)
        if not live(widget) or depth>9 then return end
        local key=widget:get_full_name():lower():match('([^%.%s]+)$')
        visible=visible and widget:IsVisible()
        if key=='subtopiclist' or key=='topiclist' then
            local ok,n=pcall(function() return widget:GetNumItems() end)
            n=ok and tonumber(n) or -1
            report[key]={visible=visible,count=n}
            if visible then found[key]=widget end
            return
        end
        local ok,n=pcall(function()return widget:GetChildrenCount()end)
        if ok and n then for i=0,math.min(n,24)-1 do walk(widget:GetChildAt(i),visible,depth+1) end end
    end
    walk(canvas,true,0)
    for _,names in ipairs({{'subtopiclist','SubTopicList','SubTopicListContainer'},{'topiclist','TopicList','TopicListContainer'}}) do
        if not report[names[1]] then pcall(function()
            local list,border=root[names[2]],root[names[3]]
            if live(list) and live(border) then walk(list,canvas:IsVisible() and border:IsVisible(),1) end
        end) end
    end
    if found.topiclist and found.subtopiclist then
        local flow=menu_pointer.conversation
        local offer=flow and flow.widget==root and (flow.offer or flow.displayed)
        if offer then
            local key=offer.sub and 'subtopiclist' or 'topiclist'
            if report[key].count>0 then return found[key],report end
        end
    end
    for _,key in ipairs({'subtopiclist','topiclist'}) do
        local list=found[key]
        if list and report[key].count~=0 then return list,report end
        if list then
            -- CommonUI may install its new entries while the model reports zero.
            local ok,entries=pcall(function()return pickup.inventory_bridge():GetVRInventoryEntries(list)end)
            if ok and entries and #entries>0 then report[key].painted=#entries;return list,report end
        end
    end
    return nil,report
end
function menu_pointer.stock_conversation_camera(pc)
    local camera=pc and pc:GetViewTarget()
    if not live(camera) then return false end
    local ok,name=pcall(function()return camera:get_full_name() end)
    return ok and name:lower():match('^%S*conversationcamera')~=nil
end
function menu_pointer.conversation_shown(voice)
    if menu_pointer.blocking or menu_pointer.trading or menu_pointer.overlay then return false end
    local pc=uevr.api:get_player_controller(0)
    local camera=menu_pointer.stock_conversation_camera(pc)
    if voice and camera then return true end
    local root=menu_pointer.dialogue_root
    return (camera or voice) and live(root) and menu_pointer.mounted(root,pc) and
        root:IsActivated() and menu_pointer.answer_target(root)~=nil or false
end

function menu_pointer.answer_ink(widget,extent)
    local desired=widget:GetDesiredSize()
    if extent.X<1 or extent.Y<1 or desired.X<=0 or desired.Y<=0 then return end
    local width=math.min(extent.X,desired.X)
    local ok,justify=pcall(function() return widget.Justification end)
    if ok and justify==1 then return (extent.X-width)*.5,width end
    if ok and justify==2 then return extent.X-width,width end
    return 0,width
end

-- Return a translation in the holder's canvas units. Compare the actual
-- drawn labels (including short, left-aligned text in a full-width row)
-- with the player's viewport, not the dimensions of TopicListPanel.
function menu_pointer.answer_geometry(pc,canvas,target,vec)
    local slate=uevr.api:find_uobject('Class /Script/UMG.SlateBlueprintLibrary'):get_class_default_object()
    local layout=uevr.api:find_uobject('Class /Script/UMG.WidgetLayoutLibrary'):get_class_default_object()
    local viewport=layout:GetPlayerScreenWidgetGeometry(pc)
    local size=slate:GetLocalSize(viewport)
    if size.X<32 then viewport=layout:GetViewportWidgetGeometry(pc);size=slate:GetLocalSize(viewport) end
    if size.X<32 or size.Y<32 then return end
    local lo,hi,top,bottom
    local function include(widget)
        local geometry=widget:GetCachedGeometry()
        local extent=slate:GetLocalSize(geometry)
        local x,width=menu_pointer.answer_ink(widget,extent)
        if not x then return end
        local a=slate:AbsoluteToLocal(viewport,slate:LocalToAbsolute(geometry,vec(x,0)))
        local b=slate:AbsoluteToLocal(viewport,slate:LocalToAbsolute(geometry,vec(x+width,extent.Y)))
        lo=math.min(lo or a.X,a.X,b.X);hi=math.max(hi or b.X,a.X,b.X)
        top=math.min(top or a.Y,a.Y,b.Y);bottom=math.max(bottom or b.Y,a.Y,b.Y)
    end
    local displayed
    local read,entries=pcall(function() return pickup.inventory_bridge():GetVRInventoryEntries(target) end)
    if read and type(entries)=='table' then
        displayed=#entries
        for i,entry in ipairs(entries) do
            if i>24 then break end
            -- The stock entry binds the caption to this game-specific rich text
            -- field. Other text in the entry can be a price or a skill tooltip.
            pcall(function()
                local label=entry.AlkRichTextBlock_Choice
                if not live(label) or not entry:IsVisible() or entry:GetRenderOpacity()<=.01 or not live(entry.Topic)
                    or target:GetIndexForItem(entry.Topic)<0 then return end
                local node=label
                for depth=1,12 do
                    if not node:IsVisible() or node:GetRenderOpacity()<=.01 then return end
                    node=node:GetParent()
                    if not live(node) then include(label);return end
                end
            end)
        end
    end
    if not lo then return nil,{source='list',entries=displayed} end
    if hi<=lo then return end
    local left,right=0,size.X
    -- The panel is head-locked with zero offsets while answers are shown.
    -- Intersect the stock player viewport with both eye frusta when the
    -- runtime exposes readable UE projection rows.
    pcall(function()
        local width=tonumber(menu_pointer.setting('UI_Size','2'))*vr.get_ui_width()/vr.get_ui_height()
        local distance=tonumber(menu_pointer.setting('UI_Distance','2'))
        if width<=0 or distance<=0 then return end
        local l,r=0,1
        for eye=0,1 do
            local p=UEVR_Matrix4x4f.new();vr.get_ue_projection_matrix(eye,p)
            local scale,offset=p[0][1],p[2][1]
            if type(scale)~='number' or scale<.25 or scale>8 or type(offset)~='number' or math.abs(offset)>.98 then return end
            l=math.max(l,.5+(-1-offset)*distance/(scale*width))
            r=math.min(r,.5+(1-offset)*distance/(scale*width))
        end
        if l<.5 and r>.5 and r-l>.2 then left,right=l*size.X,r*size.X end
    end)
    local actual=(lo+hi)*.5
    local center=size.X*.5
    local half=(hi-lo)*.5
    local pad=(right-left)*.015
    local goal=math.max(actual,left+(center-left)*.75,left+pad+half)
    goal=math.min(goal,right-pad-half)
    if hi-lo+2*pad>right-left then goal=(left+right)*.5 end
    local parent=canvas:GetCachedGeometry()
    local function local_point(x,y)
        return slate:AbsoluteToLocal(parent,slate:LocalToAbsolute(viewport,vec(x,y)))
    end
    local middle_y=(top+bottom)*.5
    local start,finish=local_point(actual,middle_y),local_point(goal,size.Y*.5)
    return finish.X-start.X,{source='rows',entries=displayed,width=size.X,height=size.Y,
        visible_left=left,visible_right=right,label_left=lo,label_right=hi,goal=goal,
        label_top=top,label_bottom=bottom,shift_y=finish.Y-start.Y}
end
function menu_pointer.clear_answer_marker()
    local mark=menu_pointer.answer_marker
    menu_pointer.answer_marker=nil
    if mark and live(mark.image) then mark.image:RemoveFromParent() end
end

function menu_pointer.selected_answer(root,list,pc)
    local selected=list:BP_GetSelectedItem()
    local native_index=live(selected) and list:GetIndexForItem(selected) or -1
    local flow=menu_pointer.conversation
    local offer=flow and flow.widget==root and flow.displayed
    local current=offer and not flow.speaking and list==(offer.sub and root.SubTopicList or root.TopicList)
    local selected_row,first
    local first_item=native_index<0 and list:GetItemAt(0)
    local rows=pickup.inventory_bridge():GetVRInventoryEntries(list) or {}
    for _,row in ipairs(rows) do
        if live(row) and row:IsVisible() and live(row.Topic) then
            local focused=row:HasUserFocus(pc) or row:HasUserFocusedDescendants(pc)
            if focused then
                local i=list:GetIndexForItem(row.Topic)
                if i>=0 then
                    if current then offer.scroll_topic=nil end
                    return row,i,'focus'
                end
            end
            if native_index>=0 and selected==row.Topic then selected_row=row
            elseif row.Topic==first_item and row:GetIsEnabled() then first=row.Topic end
        end
    end
    if native_index>=0 then
        if current then
            if selected_row then offer.scroll_topic=nil
            elseif #rows>0 and offer.scroll_topic~=selected then
                offer.scroll_topic=selected
                list:ScrollIndexIntoView(native_index)
            end
        end
        return selected_row,native_index,selected_row and 'selection' or 'offscreen'
    end
    -- OnListEntryGenerated in the stock widget passes the entry widget as an
    -- item, even though the list stores ConversationTopic objects. Give Slate
    -- one update to settle, then initialise only a genuinely empty selection.
    if first and current and not state.trace_a_down and (dialogue_input.direction or 0)==0 then
        offer.focus_since=offer.focus_since or state.ticks
        if not offer.focus_requested and state.ticks-offer.focus_since>=6 then
            offer.focus_requested=true
            list:BP_SetSelectedItem(first)
            return nil,nil,'requested'
        end
    end
    return nil,nil,'no_selection'
end

function menu_pointer.highlight_answer(root,list,pc,vec)
    local mark=menu_pointer.answer_marker
    if mark and (mark.root~=root or not live(mark.image) or not live(mark.slot)) then
        menu_pointer.clear_answer_marker();mark=nil
    end
    local row,index,source
    if root and list then row,index,source=menu_pointer.selected_answer(root,list,pc) end
    local label=row and row.AlkRichTextBlock_Choice
    if live(label) and label:IsVisible() then
        local canvas=root.WidgetTree.RootWidget
        local slate=uevr.api:find_uobject('Class /Script/UMG.SlateBlueprintLibrary'):get_class_default_object()
        local text=label:GetCachedGeometry()
        local size=slate:GetLocalSize(text)
        local ink=menu_pointer.answer_ink(label,size)
        if ink then
            local frame=canvas:GetCachedGeometry()
            local a=slate:AbsoluteToLocal(frame,slate:LocalToAbsolute(text,vec(ink,0)))
            local b=slate:AbsoluteToLocal(frame,slate:LocalToAbsolute(text,vec(ink,size.Y)))
            local height=math.min(32,math.max(12,(b.Y-a.Y)*.8))
            local width=math.max(7,height*.33)
            local x,y=math.max(0,a.X-width-6),(a.Y+b.Y-height)*.5
            if not mark then
                local api=uevr.api
                local white=assert(pickup.ember_asset('Texture2D','/Engine/EngineResources/WhiteSquareTexture.WhiteSquareTexture'))
                local statics=api:find_uobject('Class /Script/Engine.GameplayStatics'):get_class_default_object()
                local image=assert(statics:SpawnObject(api:find_uobject('Class /Script/UMG.Image'),root.WidgetTree))
                image:SetVisibility(1) -- collapsed until its slot has the actual label geometry
                image:SetBrushFromTexture(white,false)
                local color=StructObject.new(api:find_uobject('ScriptStruct /Script/CoreUObject.LinearColor'))
                color.R=1;color.G=.67;color.B=.10;color.A=1
                image:SetColorAndOpacity(color)
                mark={root=root,image=image,slot=assert(canvas:AddChildToCanvas(image))}
                menu_pointer.answer_marker=mark
                mark.slot:SetZOrder(100)
            end
            if height~=mark.height then mark.slot:SetSize(vec(width,height));mark.height=height end
            if not mark.x or math.abs(mark.x-x)>.25 or math.abs(mark.y-y)>.25 then
                mark.slot:SetPosition(vec(x,y));mark.x=x;mark.y=y
            end
            if not mark.shown then mark.image:SetVisibility(3);mark.shown=true end -- HitTestInvisible
            return index,source
        end
        source='waiting_geometry'
    end
    if mark and mark.shown then mark.image:SetVisibility(1);mark.shown=false end
    return nil,source or 'waiting_list'
end

function menu_pointer.center_answers(active)
    if not active and not menu_pointer.answer_saved and not menu_pointer.dialogue_root and not menu_pointer.answer_marker then return end
    if active and state.ticks<(menu_pointer.answer_due or 0) then return end
    local function vec(x,y)
        menu_pointer.answer_vector=menu_pointer.answer_vector or uevr.api:find_uobject('ScriptStruct /Script/CoreUObject.Vector2D')
        local point=StructObject.new(menu_pointer.answer_vector);point.X=x;point.Y=y;return point
    end
    local function translation(widget)
        local t=widget.RenderTransform.Translation
        return t.X,t.Y
    end
    local function release()
        local s=menu_pointer.answer_saved
        menu_pointer.answer_saved=nil;menu_pointer.answer_measure=nil;menu_pointer.answer_focus=nil
        if s and live(s.holder) then pcall(function()
            local x,y=translation(s.holder)
            if math.abs(x-s.x)<.25 and math.abs(y-s.y)<.25 then
                s.holder:SetRenderTranslation(vec(s.original_x,s.original_y))
            end
        end) end
    end
    if not active then
        pcall(menu_pointer.clear_answer_marker)
        release();menu_pointer.dialogue_root=nil;menu_pointer.answer_due=nil
        menu_pointer.answer_report_key=nil;menu_pointer.dialogue_search=nil
        return
    end
    menu_pointer.answer_due=state.ticks+6
    if state.verbose_diagnostics and state.ticks>=(menu_pointer.inspect_due or 0) then
        menu_pointer.inspect_due=state.ticks+90;pcall(menu_pointer.inspect_dialogue)
    end
    local pc=uevr.api:get_player_controller(0)
    local function examine(w)
        if not live(w) or not w:IsVisible() or not w:IsActivated() then return end
        local owner=w:GetOwningPlayer()
        if live(owner) and owner~=pc then return end
        local rank=0
        if menu_pointer.mounted(w,pc) then rank=30
        else
            local ok,focused=pcall(function() return w:HasUserFocusedDescendants(pc) or w:HasUserFocus(pc) end)
            if ok and focused then rank=20
            elseif dialogue_input.confirmed and w:get_full_name():find('.Player_UI.',1,true) then rank=10 end
        end
        if rank==0 then return end
        local target,branches=menu_pointer.answer_target(w)
        return {root=w,target=target,branches=branches,rank=rank+(target and 1 or 0)}
    end
    local old=menu_pointer.dialogue_root
    local bound=menu_pointer.conversation and menu_pointer.conversation.widget
    local best
    if live(bound) then
        local target,branches=menu_pointer.answer_target(bound)
        best={root=bound,target=target,branches=branches,rank=50}
    else
        local ok,result=pcall(examine,old)
        if ok then best=result end
    end
    if not live(bound) and (not best or not best.target or best.rank<30) and state.ticks>=(menu_pointer.dialogue_search or 0) then
        menu_pointer.dialogue_search=state.ticks+18
        local cls=uevr.api:find_uobject('WidgetBlueprintGeneratedClass /Game/UI/Conversation/V2/W_ConversationMain.W_ConversationMain_C')
        local ambiguous=false
        for _,candidate in ipairs(cls and cls:get_objects_matching(false) or {}) do
            if candidate~=old then
                local tested,v=pcall(examine,candidate)
                if tested and v then
                    if not best or v.rank>best.rank then best=v;ambiguous=false
                    elseif v.rank==best.rank and v.rank<20 then ambiguous=true end
                end
            end
        end
        if ambiguous then best=nil end
    end
    local root=best and best.root
    local target=best and best.target
    if root~=old or target~=menu_pointer.answer_focus then
        release();menu_pointer.dialogue_root=root;menu_pointer.answer_focus=target
        menu_pointer.answer_geometry_due=state.ticks+6
        if target then
            local has,focused=pcall(function() return target:HasUserFocusedDescendants(pc) or target:HasUserFocus(pc) end)
            if not has or not focused then pcall(function() target:SetUserFocus(pc) end) end
        end
    end
    local highlighted,index,selection=pcall(menu_pointer.highlight_answer,root,target,pc,vec)
    if not highlighted then pcall(menu_pointer.clear_answer_marker) end
    local function report(stage,measurement,detail,holder)
        local branches=best and best.branches or {}
        local m,sub=branches.topiclist or {},branches.subtopiclist or {}
        local root_name=root and root:get_full_name()
        local name=target and target:get_full_name() or 'waiting'
        local key=table.concat({stage,root_name or '',name,tostring(m.count),tostring(m.visible),
            tostring(sub.count),tostring(sub.visible),tostring(measurement and measurement.source),
            tostring(measurement and measurement.entries),detail or '',tostring(index),selection or ''},'|')
        if key==menu_pointer.answer_report_key then return end
        menu_pointer.answer_report_key=key
        local stock
        if holder then pcall(function()
            local s=holder.Slot;local a,o=s:GetAnchors(),s:GetOffsets()
            stock={anchors={a.Minimum.X,a.Minimum.Y,a.Maximum.X,a.Maximum.Y},
                margins={o.Left,o.Top,o.Right,o.Bottom}}
        end) end
        pcall(json.dump_file,'gothic_vr_dialogue_layout.json',{
            version='0.3.301',stage=stage,target=name,root=root_name,main=m,sub=sub,geometry=measurement,
            stock=stock,detail=detail,selected_row=highlighted and index or nil,selection=selection,
            selection_error=not highlighted and tostring(index) or nil},0)
    end
    -- The game generates rows from the stock stretched Canvas slot. Changing
    -- the anchors while the list is empty turns its margins into its size.
    -- Never touch the layout or focus of a dialogue that has no choices yet.
    if not target then report(root and 'waiting_rows' or 'waiting_root');return end
    if state.ticks<(menu_pointer.answer_geometry_due or 0) then return end
    local canvas=root.WidgetTree.RootWidget
    local holder
    for i=0,canvas:GetChildrenCount()-1 do
        local group=canvas:GetChildAt(i)
        local counted,count=pcall(function() return group:GetChildrenCount() end)
        if counted and count then
            for j=0,count-1 do
                local child=group:GetChildAt(j)
                if live(child) and child:get_full_name():lower():match('%.topiclistcontainer$') then holder=group;break end
            end
        end
        if holder then break end
    end
    if not live(holder) then report('waiting_holder');return end
    local measured,dx,m=pcall(menu_pointer.answer_geometry,pc,canvas,target,vec)
    if measured and m and m.source=='list' then
        -- CommonUI may expose populated models before (or without) generating
        -- any visible rows. Leave its original slot in place until labels exist.
        local flow=menu_pointer.conversation
        local offer=flow and flow.widget==root and flow.displayed
        local pending=offer and not flow.speaking and
            target==(offer.sub and root.SubTopicList or root.TopicList) and m.entries~=nil
        if pending then
            offer.empty_since=offer.empty_since or state.ticks
            if state.ticks-offer.empty_since>=36 and not offer.refreshed then
                offer.refreshed=true
                if menu_pointer.answer_saved then
                    release()
                    menu_pointer.answer_focus=target
                end
                local ok,err=pcall(function() target:RegenerateAllEntries() end)
                if not ok then offer.refresh_error=tostring(err) end
            end
        end
        menu_pointer.answer_geometry_due=state.ticks+12
        report('waiting_labels',m,offer and (offer.refresh_error or (offer.refreshed and 'regenerated' or nil)) or nil,holder)
        return
    end
    if not measured or not dx or not m then
        menu_pointer.answer_geometry_due=state.ticks+12
        report('waiting_geometry',nil,not measured and tostring(dx) or nil,holder);return
    end
    local dy=m.shift_y
    local flow=menu_pointer.conversation
    if flow and flow.displayed then flow.displayed.empty_since=nil end
    if dx~=dx or not dy or dy~=dy or math.abs(dx)>10000 or math.abs(dy)>10000 then
        report('invalid_geometry',m);return
    end
    -- Translate the stock answer group together with its borders and hit
    -- geometry. Anchors, alignment, all four margins and desired size stay
    -- under CommonUI's ownership while it repopulates the virtualized lists.
    local arrived=math.abs(dx)<=.75 and math.abs(dy)<=.75
    local x,y=translation(holder)
    local saved=menu_pointer.answer_saved
    if not saved or saved.holder~=holder or math.abs(x-saved.x)>.25 or math.abs(y-saved.y)>.25 then
        saved={holder=holder,original_x=x,original_y=y,x=x,y=y}
        menu_pointer.answer_saved=saved
    elseif menu_pointer.answer_measure then
        -- A cached Slate geometry may still be from the frame before the
        -- render translation. Never keep adding a correction to that sample.
        local prev=menu_pointer.answer_measure
        if prev.source==m.source and prev.width==m.width and prev.height==m.height then
            if math.abs(prev.label_left-m.label_left)<.75 and math.abs(prev.label_right-m.label_right)<.75 and
                math.abs(prev.goal-m.goal)<.75 then dx=0 end
            if math.abs(prev.label_top-m.label_top)<.75 and math.abs(prev.label_bottom-m.label_bottom)<.75 then dy=0 end
        end
    end
    local moved=math.abs(dx)>.75 or math.abs(dy)>.75
    if moved then
        holder:SetRenderTranslation(vec(x+dx,y+dy))
        saved.x=x+dx;saved.y=y+dy
    end
    menu_pointer.answer_geometry_due=state.ticks+(arrived and 36 or 12)
    menu_pointer.answer_measure=m
    report('positioned',m,arrived and 'settled' or moved and 'translated' or 'waiting_for_slate',holder)
end

function menu_pointer.dialogue_center(active)
    active=active and not menu_pointer.blocking and not menu_pointer.active and not menu_pointer.trading
    if not active and not dialogue_input.confirmed and menu_pointer.conversation and menu_pointer.conversation.session then
        menu_pointer.conversation.finish()
    end
    local layout_ok,layout_err=pcall(menu_pointer.center_answers,active)
    if not layout_ok and menu_pointer.layout_error~=tostring(layout_err) then menu_pointer.layout_error=tostring(layout_err);pcall(json.dump_file,'gothic_vr_dialogue_layout.json',{error=tostring(layout_err)},4) end
    if active and not menu_pointer.dialogue_saved then
        menu_pointer.placement.close();menu_pointer.restore_overlay()
        local saved={}
        for _,key in ipairs({'UI_FollowView','UI_X_Offset','UI_Y_Offset'}) do saved[key]=tostring(menu_pointer.setting(key,key=='UI_FollowView' and 'false' or '0')) end
        menu_pointer.dialogue_saved=saved
        vr.set_mod_value('UI_FollowView','true');vr.set_mod_value('UI_X_Offset','0');vr.set_mod_value('UI_Y_Offset','0')
    elseif not active and menu_pointer.dialogue_saved then
        for key,value in pairs(menu_pointer.dialogue_saved) do vr.set_mod_value(key,value) end
        menu_pointer.dialogue_saved=nil
    end
end
-- Read the same local ASC as State.Conversation. Action tags remain usable
-- between montage sections, or when the animated source has no primary montage.
function Core.sample_hand_action(cache,asc)
    if not cache.tags then
        local cls=assert(uevr.api:find_uobject('ScriptStruct /Script/GameplayTags.GameplayTag'))
        local strings=uevr.api:find_uobject('Class /Script/Engine.KismetStringLibrary'):get_class_default_object()
        local tags={}
        for _,pair in ipairs({{'pickup','Action.Pick.ToInventory'},{'pickup','Action.Pick.ToEquip'},
            {'pickup','Action.Pick.ToCarry'},{'chest','Action.Open.Container'},
            {'cooking','Action.Crafting.Cook.Pan','pan'},{'cooking','Action.Crafting.Cook.Cauldron','pot'},
            {'cooking','Action.Crafting.Cook'},{false,'Action.Crafting.Alchemy','alchemy'},
            {false,'Action.Crafting',nil,true},{false,'Action.EffectStation.Rostisserie',nil,true},
            {'waterpipe','Action.Ambient.SmokeWeed.Ground','waterpipe'}}) do
            local t=StructObject.new(cls);t.TagName=strings:Conv_StringToName(pair[2])
            tags[#tags+1]={name=pair[1],tag=t,station=pair[3],station_input=pair[3]~='waterpipe' and (pair[4] or pair[3]~=nil or pair[1]=='cooking')}
        end
        cache.tags=tags
    end
    for _,row in ipairs(cache.tags) do if asc:HasGameplayTag(row.tag) then return row.name or nil,row.station,row.station_input end end
    -- An item may grant UGA_Human_Pick without an owned Action.Pick tag.
    -- Only consult the spec on builds that expose its reflected active count.
    if cache.asc_class~=asc:get_class() then
        cache.asc_class=asc:get_class()
        cache.gas_montage=cache.asc_class:find_function('GetCurrentMontage')~=nil
        local spec=uevr.api:find_uobject('ScriptStruct /Script/GameplayAbilities.GameplayAbilitySpec')
        cache.pick_ability=nil
        if spec and spec:find_property('ActiveCount') and cache.asc_class:find_function('FindAbilitySpecFromClass') then
            cache.pick_ability=uevr.api:find_uobject('ASClass /Script/Angelscript.GA_Human_Pick')
        end
    end
    if cache.gas_montage then
        local m=asc:GetCurrentMontage()
        if live(m) then
            local action=Core.montage_hand_action(m:get_full_name():lower())
            if action=='waterpipe' then return action,'waterpipe',false end
            if action then return action end
        end
    end
    if cache.pick_ability then
        local spec={}
        local ok,count=pcall(function()
            if not asc:FindAbilitySpecFromClass(cache.pick_ability,spec) then return 0 end
            return (spec.result or spec).ActiveCount
        end)
        if not ok or type(count)~='number' then cache.pick_ability=nil
        elseif count>0 then return 'pickup' end
    end
end
function menu_pointer.native_dialogue(pawn,cache,asc)
    if not asc then
        local gas=assert(uevr.api:find_uobject('Class /Script/G1R.GothicGASLibrary')):get_class_default_object()
        asc=assert(gas:GetAbilitySystemComponent(pawn))
    end
    if not cache.conversation_tag then
        local tag=StructObject.new(assert(uevr.api:find_uobject('ScriptStruct /Script/GameplayTags.GameplayTag')))
        tag.TagName=uevr.api:find_uobject('Class /Script/Engine.KismetStringLibrary'):get_class_default_object():Conv_StringToName('State.Conversation')
        cache.conversation_tag=tag
    end
    return asc:HasGameplayTag(cache.conversation_tag)==true
end
local function update_dialogue_input(pawn,dt)
    local d=dialogue_input
    local now=os.clock()
    local blocked=menu_pointer.blocking or menu_pointer.overlay or menu_pointer.trading
    if blocked~=d.was_blocked then d.elapsed=.1;d.was_blocked=blocked end
    if blocked or not cfg.enabled then
        d.active=false;d.confirmed=false;d.direction=0;state.understood_pending=nil
        if menu_pointer.conversation and menu_pointer.conversation.prepared then menu_pointer.conversation.close() end
        pcall(menu_pointer.dialogue_center,false)
        if not cfg.enabled then state.action_pawn=nil;state.hand_action=nil;d.status='Диалог: VR выключен';return end
    end
    d.elapsed=d.elapsed+math.max(0,dt or 0)
    if d.pawn==pawn and d.elapsed<.1 and now<(d.next_check or 0) then
        pcall(menu_pointer.dialogue_center,d.active);return
    end
    local sample_dt=math.min(.35,math.max(d.elapsed,now-(d.sample_time or now)))
    d.sample_time=now;d.next_check=now+.1
    d.elapsed=0
    if d.pawn~=pawn then pcall(menu_pointer.dialogue_center,false);d.active=false;d.confirmed=false;d.direction=0;d.pawn=pawn end
    if not blocked and menu_pointer.conversation then menu_pointer.conversation.prepare(pawn,sample_dt) end
    state.action_pawn=nil;state.hand_action=nil
    local ok,value=pcall(function()
        local gas=assert(uevr.api:find_uobject('Class /Script/G1R.GothicGASLibrary')):get_class_default_object()
        local asc=assert(gas:GetAbilitySystemComponent(pawn),'Нет ASC героя')
        assert(asc:get_class():find_function('HasGameplayTag'),'Нет HasGameplayTag')
        d.hand_actions=d.hand_actions or {}
        local sampled,action,station,station_input=pcall(Core.sample_hand_action,d.hand_actions,asc)
        if sampled then state.action_pawn=pawn;state.hand_action=action;state.station_action=station;state.station_input_tag=station_input end
        if blocked then return false end
        d.confirmed=menu_pointer.native_dialogue(pawn,d,asc)
        if d.confirmed then
            if menu_pointer.conversation then
                local observed,why=pcall(function()
                    if not d.acting_tag then
                        local cls=uevr.api:find_uobject('ScriptStruct /Script/GameplayTags.GameplayTag')
                        local strings=uevr.api:find_uobject('Class /Script/Engine.KismetStringLibrary'):get_class_default_object()
                        d.acting_tag=StructObject.new(cls);d.acting_tag.TagName=strings:Conv_StringToName('State.Conversation.Acting')
                        d.menu_tag=StructObject.new(cls);d.menu_tag.TagName=strings:Conv_StringToName('State.Menu.Conversation')
                    end
                    menu_pointer.conversation.tick(pawn,uevr.api:get_player_controller(0),sample_dt,
                        asc:HasGameplayTag(d.acting_tag),asc:HasGameplayTag(d.menu_tag))
                end)
                if not observed and d.flow_error~=tostring(why) then
                    d.flow_error=tostring(why);pcall(json.dump_file,'gothic_vr_conversation_error.json',{error=d.flow_error},0)
                end
            end
            return true
        end
        local shown_ok,shown=pcall(menu_pointer.conversation_shown)
        return shown_ok and shown==true
    end)
    if ok then
        if value~=d.active then
            d.direction=0;walk_input.x=0;walk_input.y=0;walk_input.age=1
            smooth_turn.axis=0;smooth_turn.age=1;smooth_turn.yaw=nil
            release_attack_key()
        end
        d.active=value and not menu_pointer.trading
        d.status=value and 'Диалог: правый стик вверх/вниз, A — ответ' or 'Диалог: не активен'
    else d.active=false;d.confirmed=false;d.direction=0;state.understood_pending=nil;d.status='Диалог: ошибка определения: '..tostring(value) end
    pcall(menu_pointer.dialogue_center,d.active)
    if d.last_status~=d.status or d.dirty then
        d.dirty=false
        d.last_status=d.status
        pcall(function() json.dump_file('gothic_vr_dialogue_input.json',{version='0.3.301',active=d.active,status=d.status,right_y=d.last_y,buttons=d.last_buttons},4) end)
    end
end

-- UEVR temporarily extends package.path only while executing the profile script.
do
    package.loaded['gothic_recipe_cards']=nil
    local ok,panel=pcall(function()
        return require('gothic_recipe_cards').new(uevr.api,live,pickup.ember_asset)
    end)
    if ok then pickup.recipe_cards=panel;menu_pointer.recipe_cards=panel
    elseif json then pcall(json.dump_file,'gothic_vr_recipe_cards.json',{status='module_error',error=tostring(panel)},0) end
end
do
    package.loaded['gothic_conversation']=nil
    local flow_ok,flow=pcall(function()
        return require('gothic_conversation').new(uevr.api,live,function()return state.session_pawn end,
            function()return cfg.enabled and state.hmd_active and not state.loading end,
            function(row)json.dump_file('gothic_vr_conversation_flow.json',row,0)end)
    end)
    if flow_ok then menu_pointer.conversation=flow;pcall(flow.install)
    else pcall(json.dump_file,'gothic_vr_conversation_error.json',{error=tostring(flow)},0) end
    package.loaded['gothic_understood']=nil
    package.loaded['gothic_inventory_icons']=nil
    local ok,voice=pcall(function() return require('gothic_understood').new(uevr.api,live,engine_vec) end)
    if ok then pickup.dialogue_voice=voice
    else pcall(json.dump_file,'gothic_vr_understood_playback.json',{stage='module_load',error=tostring(voice)},0) end
    local loaded,icons=pcall(function()
        local module=require('gothic_inventory_icons')
        local list_class
        local function is_list(grid)
            if not live(list_class) then list_class=uevr.api:find_uobject('Class /Script/UMG.ListView') end
            return live(list_class) and grid:is_a(list_class)
        end
        if menu_pointer.placement then
            local loot_tag,gas,label_bridge,list_base
            menu_pointer.loot_context=function()
                if state.loading or not live(state.session_pawn) then return false end
                if not loot_tag then
                    loot_tag=StructObject.new(uevr.api:find_uobject('ScriptStruct /Script/GameplayTags.GameplayTag'))
                    local strings=uevr.api:find_uobject('Class /Script/Engine.KismetStringLibrary'):get_class_default_object()
                    loot_tag.TagName=strings:Conv_StringToName('State.Menu.Loot')
                end
                if not live(gas) then gas=uevr.api:find_uobject('Class /Script/G1R.GothicGASLibrary'):get_class_default_object() end
                local asc=gas:GetAbilitySystemComponent(state.session_pawn)
                return live(asc) and asc:HasGameplayTag(loot_tag)
            end
            -- Overrides from W_LootContainer_Chest and its DT_Input_Generic action rows.
            local captions={Button_TakeSingle='text_loottake',Button_TakeAll='text_lootall',
                Button_Close='text_close',Button_OpenInventory='text_lootinventory'}
            menu_pointer.placement.loot_captions=function(root)
                local result={checked=0,restored=0,actions={}}
                if not live(label_bridge) then
                    local c=uevr.api:find_uobject('ASClass /Script/Angelscript.GothicVRDeathUI')
                    if live(c) then label_bridge=c:get_class_default_object() end
                end
                for field,key in pairs(captions) do
                    local ok,status=pcall(function()
                        local button=root[field]
                        if not live(button) or not button:IsVisible() then return 'hidden' end
                        local text=button.TextBlock_Label
                        if not live(text) or not live(label_bridge) then return 'unavailable' end
                        return label_bridge:RestoreGameOverLabel(text,key)
                    end)
                    result.actions[field]=ok and status or 'read_failed'
                    if ok and type(status)=='number' and status>=0 then
                        result.checked=result.checked+1;result.restored=result.restored+status
                    end
                end
                return result
            end
            menu_pointer.placement.loot_entries=function(view)
                local grid=view.TileView_Grid
                if not live(grid) then return nil,nil,'no_stock_grid' end
                if not live(list_base) then list_base=uevr.api:find_uobject('Class /Script/UMG.ListViewBase') end
                if live(list_base) and grid:is_a(list_base) then
                    local success,rows=pcall(function()return pickup.inventory_bridge():GetVRInventoryEntries(grid)end)
                    if success and type(rows)=='table' then return grid,rows end
                end
                local success,rows=pcall(function()return grid:BP_GetDisplayedEntryWidgets()end)
                if success and type(rows)=='table' then return grid,rows end
                return grid,nil,'displayed_entries_unavailable'
            end
        end
        local function get_source(panel,view,grid,data)
            local cls,native_pos,inventory_type
            local bridge=pickup.inventory_bridge()
            if live(state.session_pawn) then
                local address=bridge:GetVRLuteSource(state.session_pawn,data)
                if address and address.X>=0 and address.Y>=0 then
                    return 'ASClass /Script/Angelscript.ItMi_Lute',address.Y,address.X,true
                end
            end
            if not data.m_CanBeClicked then return end
            -- The cooked row can display another tile's pooled Brush. Read
            -- its inventory data instead. The lute has one unique icon in the
            -- stock item library and can already occupy a different quick slot.
            local lute
            pcall(function()
                local resident=bridge:GetVRResidentInventoryIcon(data)
                if live(resident) and resident:get_full_name():match('%.T_ItemIcon_ItMi_Lute$') then
                    lute=uevr.api:find_uobject('ASClass /Script/Angelscript.ItMi_Lute')
                end
            end)
            local found,row=pcall(function() return panel:GetItemVirtualDataByPos_Implementation(data.m_Pos) end)
            if found and row then
                pcall(function()
                    if row.m_InventoryType==data.m_InventoryType and live(row.m_SlotData.m_ItemDefinition) and
                        (not lute or row.m_SlotData.m_ItemDefinition==lute) then
                        cls=row.m_SlotData.m_ItemDefinition;native_pos=row.m_Id;inventory_type=row.m_InventoryType
                    end
                end)
            end
            if live(lute) and not live(cls) then return end
            if not live(cls) and grid then
                local entries=pickup.inventory_bridge():GetVRInventoryEntries(grid)
                for _,entry in ipairs(entries or {}) do
                    if live(entry) and entry['Inventory Slot Data']==data then
                        local ok,id,definition=pcall(wheel.definition,entry)
                        if ok and id then cls=definition end
                        break
                    end
                end
            end
            if not live(cls) then return end
            if native_pos==nil and live(state.session_pawn) then
                local address=bridge:GetVRItemAddress(state.session_pawn,data,cls)
                if address and address.X>=0 and address.Y>=0 then native_pos,inventory_type=address.Y,address.X end
            end
            local def=cls:get_class_default_object()
            local tag=StructObject.new(uevr.api:find_uobject('ScriptStruct /Script/GameplayTags.GameplayTag'))
            tag.TagName=uevr.api:find_uobject('Class /Script/Engine.KismetStringLibrary'):get_class_default_object():Conv_StringToName('Item.Property.QuickConsumable')
            local auto=def:HasItemSpec(tag) or def:is_a(uevr.api:find_uobject('Class /Script/G1R.WeaponDefinition'))
            if not auto then
                local spell=uevr.api:find_uobject('Class /Script/G1R.RuneSpellContainer')
                auto=live(spell) and def:is_a(spell)
            end
            -- Explicit LT goes through the stock editor for every filled item. Only
            -- known quickslot categories can request that editor after a plain click.
            return cls:get_full_name(),native_pos,inventory_type,auto
        end
        local projected,mouse,slate
        local function point(widget,packet,pc,margin)
            if not packet.active then return false end
            if packet~=projected then
                projected=packet;mouse=nil
                pcall(function()
                    slate=uevr.api:find_uobject('Class /Script/UMG.SlateBlueprintLibrary'):get_class_default_object()
                    local layout=uevr.api:find_uobject('Class /Script/UMG.WidgetLayoutLibrary'):get_class_default_object()
                    local viewport=layout:GetPlayerScreenWidgetGeometry(pc)
                    local size=slate:GetLocalSize(viewport)
                    if size.X<=1 or size.Y<=1 then return end
                    local v=StructObject.new(uevr.api:find_uobject('ScriptStruct /Script/CoreUObject.Vector2D'))
                    v.X=packet.u*size.X;v.Y=packet.v*size.Y
                    mouse=slate:LocalToAbsolute(viewport,v)
                end)
            end
            if not mouse then return end
            local ok,inside=pcall(function()
                local geometry=widget:GetCachedGeometry()
                local size=slate:GetLocalSize(geometry)
                if size.X<=0 or size.Y<=0 then return false end
                local at=slate:AbsoluteToLocal(geometry,mouse)
                margin=margin or 0
                return at.X>=-margin and at.Y>=-margin and at.X<size.X+margin and at.Y<size.Y+margin
            end)
            if ok then return inside end
        end
        local function read_slot(kind,slot)
            if not live(state.session_pawn) then return end
            local cls=pickup.inventory_bridge():GetSlotItem(state.session_pawn,kind,slot)
            if live(cls) then return cls:get_full_name() end
        end
        local next_load=0
        local function quick_texture(cls)
            local id=cls:get_full_name():match('%.(It[%w_]+)$')
            if not id then return end
            local texture=wheel.icon(id,cls,true)
            if live(texture) then return texture end
            local now=os.clock()
            if now<next_load or (wheel.icon_retry and (wheel.icon_retry[id] or 0)>state.ticks) then return end
            next_load=now+.12
            return wheel.icon(id,cls)
        end
        local last_bar
        menu_pointer.quick_icons=module.quickbar(live,function(kind,slot)
            if live(state.session_pawn) then return pickup.inventory_bridge():GetSlotItem(state.session_pawn,kind,slot) end
        end,quick_texture,function(ids,count,failure,queried)
            local signature=queried..'|'..count..'|'..table.concat(ids,'|')..'|'..(failure or '')
            if last_bar~=signature then
                last_bar=signature
                json.dump_file('gothic_vr_quickbar_display.json',{version='0.3.328',slots=ids,queried_slots=queried,painted=count,error=failure},0)
            end
        end)
        menu_pointer.lute_picker_owned=function(widget)
            return live(widget) and live(pickup.runtime) and pickup.runtime.VRLutePicker==widget
        end
        menu_pointer.inventory_assignment=module.assignment(live,is_list,get_source,read_slot,
            function(r)
                json.dump_file('gothic_vr_inventory_assignment.json',r,0)
                if (r.expected or r.source or ''):match('ItMi_Lute$') then
                    json.dump_file('gothic_vr_lute_assignment.json',r,0)
                end
            end,point,
            function(grid) return pickup.inventory_bridge():GetVRInventoryEntries(grid) end,
            function(kind,pos)
                if not live(state.session_pawn) or kind==nil or pos==nil then return end
                local address=pickup.inventory_bridge():GetVRCurrentLuteAddress(state.session_pawn,kind,pos)
                if address and address.X>=0 and address.Y>=0 then return address.Y,address.X end
            end,function(bar,kind,pos,slot,editor_pos)
                if not live(pickup.runtime) or pickup.runtime_pawn~=state.session_pawn then return false end
                return pickup.runtime:QueueVRLuteSlot(bar,kind,pos,slot,editor_pos)==true
            end,function()
                if live(pickup.runtime) then pickup.runtime:CancelVRLuteSlot() end
            end,{
                request=function(page,kind,pos)
                    return live(pickup.runtime) and pickup.runtime_pawn==state.session_pawn and
                        pickup.runtime:RequestVRLutePicker(page,kind,pos)==true
                end,
                matches=menu_pointer.lute_picker_owned,
                ready=function()
                    return live(pickup.runtime) and live(pickup.runtime.VRLutePicker)
                end,
                close=function()
                    if live(pickup.runtime) then pickup.runtime:DismissVRLutePicker() end
                end})
        menu_pointer.icon_screen=function()return module.screen(menu_pointer,live,is_list)end
        return module.new(live,pickup.inventory_bridge,
            function(r) json.dump_file(r.page=='loot' and 'gothic_vr_loot_icons.json' or 'gothic_vr_inventory_icons.json',r,0) end,is_list)
    end)
    if loaded then menu_pointer.stock_icons=icons
    else pcall(json.dump_file,'gothic_vr_inventory_icons.json',{stage='module_load',error=tostring(icons)},0) end
end
function pickup.say_understood(pawn)
    local result='outside_dialogue'
    local ok,tag=pcall(menu_pointer.native_dialogue,pawn,dialogue_input)
    -- The native IsInConversation implementation reads this exact ASC tag.
    -- Camera and list geometry may legitimately change while an NPC is talking.
    local ui=false
    if not (ok and tag) and dialogue_input.active then
        local shown,value=pcall(menu_pointer.conversation_shown)
        ui=shown and value==true
    end
    if cfg.enabled and state.hmd_active and not state.loading and not menu_pointer.blocking and
        not menu_pointer.overlay and not menu_pointer.trading and (ok and tag or ui) then
        local voice=pickup.dialogue_voice
        result='module_unavailable'
        if voice then
            local played,reason=pcall(voice.press,voice,pawn)
            result=played and tostring(reason) or ('audio_error: '..tostring(reason))
        end
    end
    local player=pickup.dialogue_voice
    pcall(json.dump_file,'gothic_vr_understood_playback.json',{tick=state.ticks,stage=result,
        native=ok and tag==true,ui=ui,file=player and player.last,event=player and player.event,
        seconds=player and player.duration,count=player and player.count},0)
end

-- Native counters belong to a world. Keep observed deltas across loads, without
-- letting an idle or newly spawned character overwrite the last combat sample.
function pickup.record_guard_sample(r,report)
    local log=contact.guard_log
    if not log then log={total={}};contact.guard_log=log end
    local current={incoming=report.guard_incoming_melee,blocks=report.guard_contacts,parries=report.parry_contacts,
        forearm=report.forearm_blocks,hand=report.palm_blocks,blade_recoils=report.blade_recoils,npc_guards=report.npc_guards,
        human_fist=report.guard_human_fist_incoming,human_fist_forearm=report.guard_human_fist_forearm,
        human_fist_palm=report.guard_human_fist_palm,human_fist_fingers=report.guard_human_fist_fingers}
    local previous=log.runtime==r and log.previous or nil
    for key,count in pairs(current) do
        local before=previous and previous[key] or 0
        local delta=count>=before and count-before or count
        log.total[key]=(log.total[key] or 0)+delta
        if delta>0 then log.dirty=true end
    end
    if (current.human_fist or 0)>0 then
        log.fist_reason=report.guard_last_fist_reason
        log.fist_geometry=report.guard_last_fist_geometry
    end
    log.runtime=r;log.previous=current
    if log.dirty then
        local ok,written=pcall(json.dump_file,'gothic_vr_guard_session.json',{version='0.3.359',tick=state.ticks,
            sampled_at=os and os.time and os.time() or nil,observed=log.total,
            last_sampled_source=report.guard_last_source:gsub('%z+$',''),last_sampled_part=report.guard_last_part,
            last_weapon=report.guard_last_weapon,last_reason=report.guard_last_reason,
            last_fist_geometry=log.fist_geometry,last_fist_reason=log.fist_reason,
            blade_age_s=report.guard_damage_blade_age,arm_age_s=report.guard_damage_arm_age},0)
        if ok and written~=false then log.dirty=false end
    end
end
function pickup.voice_diagnostic(pawn,r)
    local requests,failures=r.ProvocationVoices,r.ProvocationVoiceFailures
    local status=tostring(r.ProvocationVoiceStatus)
    local prev=pickup.voice_sample
    if not prev or prev.pawn~=pawn then pickup.voice_history={} end
    local observations=r.VoiceObservations
    local changed=prev and prev.pawn==pawn and (prev.requests~=requests or prev.failures~=failures or prev.status~=status or prev.observations~=observations)
    pickup.voice_sample={pawn=pawn,requests=requests,failures=failures,status=status,observations=observations}
    if not changed and not r.CombatVoiceWindow and not dialogue_input.active and not state.verbose_diagnostics then return end
    local pc=uevr.api:get_player_controller(0)
    local hero=pawn:K2_GetActorLocation()
    local sample={tick=state.ticks,dialogue=dialogue_input.active,hero=diagnostic_vec(hero),
        camera_base=snapshot,voice_requests=requests,voice_failures=failures,status=status,target=tostring(r.ProvocationVoiceTarget),
        selected_voice_tag=tostring(r.ProvocationVoiceTag),combat_or_contact=r.CombatVoiceWindow,
        speaking_on_last_probe=r.NearbySpeaking,speaking_observations=observations,last_nearby_speaker=tostring(r.LastNearbySpeaker)}
    if observations and observations>0 then sample.last_speaker_position=diagnostic_vec(r.LastSpeakerPosition) end
    sample.stock_camera=diagnostic_read(function() return diagnostic_vec(pc.PlayerCameraManager:GetCameraLocation()) end)
    sample.head=diagnostic_read(function() return diagnostic_vec(stable_body.tracker:K2_GetComponentLocation()) end)
    sample.view_target=diagnostic_read(function() return pc:GetViewTarget():get_full_name() end)
    -- UE's spatial audio listener and attenuation override can occupy different positions.
    -- Neither measures decoded FMOD speech or the headset's selected audio device.
    local statics=uevr.api:find_uobject('Class /Script/Engine.GameplayStatics'):get_class_default_object()
    for _,key in ipairs({'ue_listener','ue_attenuation_listener'}) do
        sample[key]=diagnostic_read(function()
            local out=engine_vec(0,0,0)
            if not statics:GetClosestListenerLocation(pawn,hero,100000,key=='ue_attenuation_listener',out) then return 'out_of_range_or_unavailable' end
            return diagnostic_vec(out)
        end)
    end
    local history=pickup.voice_history
    history[#history+1]=sample
    if #history>16 then table.remove(history,1) end
    json.dump_file('gothic_vr_voice.json',{samples=history},0)
end

function pickup.finishing_tick(dt)
    state.seated=nil;state.furniture_pawn=nil
    state.native_interaction_pawn=nil;state.downed_pawn=nil
    local pawn=uevr.api:get_local_pawn(0)
    local bridge=pickup.finishing_bridge
    if not live(bridge) then
        pickup.finishing_probe=(pickup.finishing_probe or 0)+(dt or 0)
        if not cfg.enabled or pickup.finishing_probe<1 then return end
        pickup.finishing_probe=0
        local c=uevr.api:find_uobject('ASClass /Script/Angelscript.GothicVRInventoryBridge')
        if not c or not c:find_function('SetVRRuntime') then return end
        bridge=c:get_class_default_object();pickup.finishing_bridge=bridge
    end
    if cfg.enabled and not pickup.runtime_version_checked then
        if bridge:GetVRBridgeVersion()<285 then
            pickup.status='Нужен полный перезапуск Gothic для Bridge 285'
            if live(pickup.runtime) then pickup.runtime:SubmitHeartbeat(pawn,false) end
            return
        end
        pickup.runtime_version_checked=true
    end
    if cfg.enabled and not wheel.bowls_enabled then bridge:EnableVRBowls();wheel.bowls_enabled=true end
    if live(pickup.runtime) and pickup.runtime_pawn~=pawn then
        pickup.runtime:SubmitHeartbeat(nil,false);pickup.runtime:K2_DestroyActor();pickup.runtime=nil
    end
    if cfg.enabled and live(pawn) and not live(pickup.runtime) then
        local cls=assert(uevr.api:find_uobject('ASClass /Script/Angelscript.GothicVRRuntime'),'Перезапусти игру для Bridge 263')
        local km=uevr.api:find_uobject('Class /Script/Engine.KismetMathLibrary'):get_class_default_object()
        local statics=uevr.api:find_uobject('Class /Script/Engine.GameplayStatics'):get_class_default_object()
        local tr=km:MakeTransform(pawn:K2_GetActorLocation(),km:MakeRotator(0,0,0),engine_vec(1,1,1))
        pickup.runtime=assert(statics:BeginDeferredActorSpawnFromClass(pawn,cls,tr,1,nil))
        pickup.runtime_pawn=pawn
        statics:FinishSpawningActor(pickup.runtime,tr)
        bridge:SetVRRuntime(pickup.runtime)
        local foliage=uevr.api:find_uobject('Class /Script/Foliage.InstancedFoliageActor')
        if foliage then pickup.runtime:SetVRFoliageOwnerClass(foliage) end
    end
    if live(pickup.runtime) then
        pickup.runtime:SubmitHeartbeat(pawn,cfg.enabled and not state.menu_active and not dialogue_input.active and not wheel.open)
        local use_fire_lights=cfg.enabled and state.hmd_active==true and cfg.distant_fires
        if pickup.fire_runtime~=pickup.runtime or pickup.fire_setting~=use_fire_lights then
            pickup.runtime.VRDistantFireLights=use_fire_lights
            pickup.fire_runtime=pickup.runtime;pickup.fire_setting=use_fire_lights
        end
        if pickup.torch_landing_watch then pcall(pickup.clear_pending_torch_fades,pickup.runtime,dt or 0) end
        state.fists_drawn=pickup.runtime.VRFistsDrawn==true
        if pickup.runtime.FurniturePose and pickup.runtime_pawn==pawn then state.furniture_pawn=pawn;state.seated=pickup.runtime.VRSeated==true end
        if pickup.runtime.InteractionOwnsMovement and pickup.runtime_pawn==pawn then state.native_interaction_pawn=pawn end
        if pickup.runtime.DownedPose and pickup.runtime_pawn==pawn then state.downed_pawn=pawn end
    end
    pickup.finishing_warm=(pickup.finishing_warm or 0)+(dt or 0)
    if cfg.enabled and pickup.finishing_warm>1 then
        pickup.finishing_warm=0
        if live(pickup.runtime) then
            local r=pickup.runtime
            if pickup.torch_landing_watch==r and r.VRGroundTorchSerial>0 and r.VRGroundTorchSerial~=pickup.torch_drop_serial then
                pickup.torch_drop_serial=r.VRGroundTorchSerial
                pcall(json.dump_file,'gothic_vr_torch_landing.json',{serial=r.VRGroundTorchSerial,
                    surface_result=tostring(r.VRGroundTorchResult):gsub('%z+$',''),
                    flame_visible=r.VRGroundFlameVisible,light_intensity=r.VRGroundLightIntensity,
                    fade_cleared=r.VRGroundFadeCleared,tick=state.ticks},0)
            end
            pcall(pickup.wood_diagnostic)
            pcall(pickup.voice_diagnostic,pawn,r)
            local report={version='0.3.359',grabs=r.Grabs,push_frames=r.PushFrames,
                palm_pushes=r.PalmPushes,palm_falls=r.PalmFalls,palm_damage_calls=r.PalmDamageCalls,palm_launches=r.PalmLaunches,
                palm_step_cm=r.PalmStepCm,palm_speed=r.PalmSpeed,palm_status=r.PalmStatus,
                finger_curls_left=state.read_fingers and state.read_fingers('l'),
                finger_curls_right=state.read_fingers and state.read_fingers('r'),
                body_status=r.BodyStatus,body_target=r.BodyTarget,body_bone=r.BodyBone:to_string(),body_requests=r.BodyRequests,body_rejected=r.BodyRejected,physical_grabs=r.PhysicalGrabs,
                strength_throws=r.StrongBodyThrows,air_punches=r.AirPunchCount,air_punch_grip_releases=r.AirPunchReleases,throw_impacts=r.ThrowImpactCalls,impact_speed_cm_s=r.LastThrowImpactSpeed,impact_hp=r.LastThrowImpactLoss,face_launches=r.FaceLaunchCount,
                bow_damage_matches=r.BowDamageMatches,bow_damage_match=r.BowDamageMatch,bow_damage_draw=r.BowDamageDraw,
                bow_contact_arrow=r.LastBowContactArrow:to_string(),bow_contact_actor=r.LastBowContactActor:to_string(),bow_contact_time=r.LastBowContactTime,
                bow_damage_arrow=r.LastBowDamageArrow:to_string(),bow_damage_actor=r.LastBowDamageActor:to_string(),
                bow_finish_requests=r.BowFinishRequests,
                bolt_contact_serial=r.VRCrossbow.LastContactSerial,bolt_contact_actor=r.VRCrossbow.LastContactActor:to_string(),
                bolt_contact_time=r.VRCrossbow.LastContactTime,bolt_damage_serial=r.VRCrossbow.LastDamageSerial,
                bolt_damage_matches=r.VRCrossbow.DamageMatches,
                moved_cm=r.BodyMovedCm,move_frames=r.BodyMoveFrames,blocked_frames=r.BodyBlockedFrames,
                body_root_motion_skips=r.BodyRootMotionSkips,body_unsafe_steps=r.BodyUnsafeSteps,body_floor_recoveries=r.BodyFloorRecoveries,
                body_getup_watches=r.BodyGetupWatches,body_getup_moves=r.BodyGetupMoves,last_body_getup=tostring(r.LastBodyGetup),
                landings=r.BodyLandingObserved,landing_releases=r.BodyLandingReleased,last_landing=tostring(r.LastBodyLanding),
                last_landing_bone=r.LastBodyLandingBone and r.LastBodyLandingBone:to_string(),
                body_getup_alignments=r.BodyGetupAlignments,last_getup_foot_gap=r.LastGetupFootGap,
                last_getup_mesh_offset=r.LastGetupMeshOffset,
                last_getup_target=tostring(r.LastBodyGetupTarget),last_getup_anchor=diagnostic_vec(r.LastBodyGetupAnchor),
                last_getup_root=diagnostic_vec(r.LastBodyGetupRoot),last_getup_hip=diagnostic_vec(r.LastBodyGetupHip),
                dialogue_reply=pickup.dialogue_voice and pickup.dialogue_voice.last,
                guard_fist_sweeps=r.GuardFistSweeps,guard_velocity_sweeps=r.GuardVelocitySweeps,
                guard_last_source=tostring(r.LastGuardSource),guard_last_part=r.LastGuardPart,
                guard_last_weapon=tostring(r.GuardLastWeapon):gsub('%z+$',''),guard_last_reason=tostring(r.GuardLastReason):gsub('%z+$',''),
                guard_damage_blade_age=r.GuardDamageBladeAge,guard_damage_arm_age=r.GuardDamageArmAge,
                guard_last_fist_geometry=tostring(r.GuardLastFistGeometry):gsub('%z+$',''),
                guard_last_fist_reason=tostring(r.GuardLastFistReason):gsub('%z+$',''),
                guard_human_fist_incoming=r.GuardHumanFistIncoming,guard_human_fist_forearm=r.GuardHumanFistForearm,
                guard_human_fist_palm=r.GuardHumanFistPalm,guard_human_fist_fingers=r.GuardHumanFistFingers,
                blade_recoils=r.BladeRecoilCount,npc_guards=r.VRReactiveGuards,
                wood_near=pickup.trunks and pickup.trunks.count,wood_contacts=pickup.trunks and pickup.trunks.hits,
                hud_follows_head=menu_pointer.placement.play_saved~=nil,
                hud_notification_areas=menu_pointer.placement.areas and #menu_pointer.placement.areas or 0,
                torch_lit_attempts=r.TorchLitAttempts,torch_lit_confirmed=r.TorchLitCount,
                torch_contacts_queued=r.TorchContactsQueued,torch_contact_result=tostring(r.TorchContactResult),
                torch_probes=r.TorchProbeCount,torch_spots=r.TorchSpotCount,torch_burners=r.TorchBurnerCount,
                torch_min_gap=r.TorchMinGap,torch_nearest=tostring(r.TorchNearestBurner),
                pouch_status=tostring(r.PouchStatus),pouch_phase=r.PouchPhase,pouch_requested=r.PouchRequestedItems,pouch_credited=r.PouchCreditedItems,pouch_returned=r.PouchReturnedItems,world_impact_calls=r.WorldImpactCalls,grass_requests=r.GrassRequests,grass_markers=r.GrassMarkerRuns,grass_signal_receipts=r.GrassSignalReceipts,grass_dispatches=r.GrassDispatches,grass_status=pickup.grass and pickup.grass.status,
                grass_repeated_swings=pickup.grass and pickup.grass.skipped,grass_last_bp_call_ms=pickup.grass and pickup.grass.call_ms,
                requested_step=diagnostic_vec(r.BodyRequestedStep),actual_step=diagnostic_vec(r.BodyActualStep),between_ticks=diagnostic_vec(r.BodyBetweenTicks),
                movement_mode=r.BodyMovementMode,custom_mode=r.BodyCustomMode,movement_eligibility=r.BodyEligibility,floor_distance=r.BodyFloorDistance,body_pose=r.BodyPose,
                movement_tick=r.BodyMovementTick,root_motion=r.BodyRootMotion,blocker=r.BodyBlocker,
                body_dead=r.BodyDead,body_defeated=r.BodyDefeated,body_input_bone=r.BodyInputBone:to_string(),corpse_proxy_hits=pickup.corpse_proxy_hits,
                live_ragdoll_requests=r.LiveRagdollRequests,live_ragdoll_resumes=r.LiveRagdollResumes,live_ragdoll_status=r.LiveRagdollStatus,live_ragdoll_target=r.LiveRagdollTarget,
                arm_grip_status=tostring(r.ArmGripStatus),arm_grip_bone=r.ArmGripBone:to_string(),arm_grip_starts=r.ArmGripStarts,fist_damage_calls=r.FistDamageCalls,resting_slap_sounds=r.RestingSlapSounds,
                standing_slap_sounds=r.StandingSlapSounds,slap_variants=r.SlapVariantMask,slap_file_sounds=r.PalmFileSounds,finish_cry=r.FinishCrySounds,death_breath=r.DeathBreathSounds,
                downed_support_misses=r.DownedSupportMisses,downed_plane_corrections=r.DownedPlaneCorrections,downed_grip_remaps=r.DownedGripRemaps,downed_rest_releases=r.DownedRestReleases,hand_body_impulses=r.HandBodyImpulses,last_downed_hit_count=r.LastDownedHitCount,fist_defeat_xp_added=r.FistDefeatXP,body_reactions=r.BodyReactionCount,body_reaction_ready=r.BodyReactionReady,body_reaction_status=r.BodyReactionStatus,body_contact_left=r.BodyContactLeft,body_contact_right=r.BodyContactRight,body_reaction_montage=r.BodyReactionMontage,corpse_wakes=r.CorpseWakeRequests,corpse_ragdoll_requests=r.CorpseRagdollRequests,corpse_resumes=r.CorpseResumeCount,corpse_status=r.CorpseStatus,corpse_target=r.CorpseTarget,corpse_simulating=r.CorpseSimulating,corpse_any_simulation=r.CorpseAnySimulation,corpse_awake=r.CorpseAwake,corpse_collision=r.CorpseCollision,corpse_ragdoll_tag=r.CorpseRagdollTag,warnings=r.Warnings,fights=r.Fights,voice_requests=r.ProvocationVoices,voice_failures=r.ProvocationVoiceFailures,voice_stage=r.ProvocationVoiceStage,voice_status=r.ProvocationVoiceStatus,voice_target=r.ProvocationVoiceTarget,guard_contacts=r.Blocks,forearm_blocks=r.ForearmBlocks,palm_blocks=r.PalmBlocks,guard_incoming_melee=r.GuardIncomingMelee,guard_native_traces=r.GuardMeasuredSweeps,guard_geometry_checks=r.GuardContactFallbacks,parry_contacts=r.Parries,swim_frames=r.SwimFrames}
            pcall(json.dump_file,'gothic_vr_interactions.json',report,0)
            pickup.record_guard_sample(r,report)
            if report.body_getup_watches>0 or report.guard_contacts>0 or (report.landings or 0)>0 or (report.palm_pushes or 0)>0 then
                local signature=table.concat({report.body_getup_watches,report.body_getup_moves,report.last_body_getup,
                    report.body_getup_alignments,report.guard_contacts,report.landings or 0,report.landing_releases or 0,report.last_landing,
                    report.palm_pushes or 0,report.palm_launches or 0,report.palm_damage_calls or 0},'|')
                if pickup.last_active_interaction~=signature then
                    pickup.last_active_interaction=signature
                    pcall(json.dump_file,'gothic_vr_interactions_last_active.json',report,0)
                end
            end
        end
        local status=bridge:GetVRFinishingStatus()
        local r=live(pickup.runtime) and pickup.runtime
        local revision=r and r.WitnessRevision
        if status~=pickup.finishing_status or revision~=pickup.witness_revision then
            pickup.finishing_status=status
            pickup.witness_revision=revision
            pcall(json.dump_file,'gothic_vr_finishing.json',{version='0.3.297',status=status,
                variants=bridge:GetVRFinishingVariantCount(),montage=bridge:GetVRFinishingMontage(),
                witness_revision=revision,witness_eligible=r and r.WitnessEligible,
                witness_delivered=r and r.WitnessDelivered,witness_outcome=r and r.WitnessOutcome,
                execution_xp=r and r.ExecutionXP,execution_xp_status=r and r.ExecutionXPStatus,
                hero_xp_before_payout=r and r.ExecutionXPBefore,hero_xp_after_payout=r and r.ExecutionXPAfter},0)
        end
    end
end
-- Read the game's existing asynchronous surface sample. Never issue a GPU
-- readback or tick a Blueprint from the injector.
function pickup.flux_surface(pawn,memory,dt)
    memory.surface_age=(memory.surface_age or 0)+dt
    if memory.surface_age<.09 then return memory.flux_z end
    memory.surface_age=0
    if not live(memory.flux) and not live(memory.swimmer) then
        memory.probe_in=(memory.probe_in or 0)-.09
        if memory.probe_in<=0 then
            memory.probe_in=1
            local function component(path)
                local cls=uevr.api:find_uobject('BlueprintGeneratedClass '..path)
                return cls and (pawn:K2_GetComponentsByClass(cls) or {})[1]
            end
            memory.flux=component('/Game/FluidFlux/Environment/Readback/BP_GothicFluxDataComponent.BP_GothicFluxDataComponent_C')
            memory.swimmer=component('/Game/FluidFlux/Environment/Swimming/BP_FluxSwimmingComponent.BP_FluxSwimmingComponent_C')
        end
    end
    local origin=pawn:K2_GetActorLocation()
    local function read(comp,is_readback)
        if not live(comp) then return end
        if is_readback and (not comp.IsAfterReadback or not live(comp.SurfaceActor)) then return end
        local point=comp.FluxSurfaceLocation
        if not point then return end
        if math.abs(point.X-origin.X)<220 and math.abs(point.Y-origin.Y)<220 and math.abs(point.Z-origin.Z)<2000 then return point.Z end
    end
    local ok,z=pcall(read,memory.flux,true)
    if (not ok or not z) and live(memory.swimmer) then
        ok,z=pcall(function()
            -- The swimming component can be present before a fresh readback.
            local data=memory.swimmer.FluxData
            if live(data) then return read(data,true) end
        end)
    end
    memory.flux_z=ok and z or nil
    return memory.flux_z
end

function pickup.forget_water_session()
    pickup.water=nil;pickup.swim=nil;pickup.water_probe_in=nil
    state.swim_key=nil;state.swim_deadline=nil;state.swim_pose=false;state.swim_diving=false
    state.swim_surface_z=nil;state.swim_eye_z=nil
    -- The input callback owns swim_polled_key and the serial. Its next poll
    -- must publish the release transition when the source command vanishes.
end

function pickup.water_pose(pawn,dt)
    state.swim_floor=nil;state.swim_floor_normal=nil
    state.swim_pose=false;state.swim_diving=false;state.swim_surface_z=nil;state.swim_eye_z=nil
    if not cfg.enabled or state.menu_active or wheel.open or dialogue_input.active then pickup.water=nil;return end
    if not pickup.water and (pickup.water_probe_in or 0)>0 then
        pickup.water_probe_in=pickup.water_probe_in-dt
        return
    end
    if not live(pickup.runtime) or not pickup.runtime:CanSampleWater() then
        pickup.water=nil;pickup.water_probe_in=.18
        return
    end
    local water=pickup.water
    if not water or water.pawn~=pawn then water={pawn=pawn};pickup.water=water end
    state.swim_pose=pickup.runtime:CanSwim()
    if state.swim_pose and pickup.runtime.HasSwimFloor then
        state.swim_floor=diagnostic_vec(pickup.runtime.SwimFloorPoint)
        state.swim_floor_normal=diagnostic_vec(pickup.runtime.SwimFloorNormal)
    end
    state.swim_diving=state.swim_pose and pickup.runtime.WaterDiving
    local origin=pawn:K2_GetActorLocation()
    if water.last_x and ((origin.X-water.last_x)^2+(origin.Y-water.last_y)^2>400^2 or math.abs(origin.Z-water.last_z)>400) then
        water.line=nil;water.estimated=nil;water.eye_offset=nil;water.stereo_tick=nil
        water.flux_z=nil;water.surface_age=.09
    end
    water.last_x,water.last_y,water.last_z=origin.X,origin.Y,origin.Z
    state.swim_surface_z=pickup.flux_surface(pawn,water,dt)
    if state.swim_surface_z then
        water.line=state.swim_surface_z;water.line_source='fluid_flux'
    elseif not state.swim_pose and pickup.runtime.HasWadingSurface then
        water.line=pickup.runtime.WadingSurfaceZ;water.line_source='wading_depth'
    end
    state.swim_surface_z=state.swim_surface_z or water.line
    if not state.swim_pose then
        water.kick_until=nil;water.kick_ready=nil
        water.estimated=nil;water.eye_offset=nil
    elseif not state.swim_surface_z then
        -- A save loaded directly in water may have no shore or Flux sample yet.
        if not water.estimated and not state.swim_diving and stable_body.head_bone and live(stable_body.source) then
            water.estimated=stable_body.source:GetSocketLocation(stable_body.head_bone).Z
        end
        state.swim_surface_z=water.estimated
        water.line_source=water.estimated and 'swim_entry_estimate' or 'diving_state'
    end
    if state.swim_pose then
        local z=origin.Z
        local surface=state.swim_surface_z
        if not water.eye_offset then
            water.eye_offset=not state.swim_diving and surface and math.max(-85,math.min(125,surface+9-z))
                or (stable_body.head_offset and stable_body.head_offset.z) or 55
        end
        local eye=z+water.eye_offset
        state.swim_eye_z=surface and not state.swim_diving and math.min(surface+9,eye) or eye
    end
end

function pickup.swim_keys()
    local keys={}
    local context=uevr.api:find_uobject('InputMappingContext /Game/Inputs/Mappings/IMC_Swimming_Xbox.IMC_Swimming_Xbox')
    if not live(context) then return keys end
    for _,m in ipairs(context.Mappings or {}) do
        if live(m.Action) then
            local action=m.Action:get_full_name()
            local kind=action:find('IA_Action_Swim_Up',1,true) and 'up' or action:find('IA_Action_Swim_Down',1,true) and 'down'
            if kind then
                local key=m.Key.KeyName:to_string()
                if Core.swim_buttons[key] or key=='Gamepad_LeftTrigger' or key=='Gamepad_RightTrigger' then keys[kind]=key end
            end
        end
    end
    return keys
end

function pickup.swim_tick(dt,pawn_position)
    state.swim_key=nil
    if not pickup.water then pickup.swim=nil;return end
    local runtime=pickup.runtime
    pickup.swim=pickup.swim or {l={},r={}}
    local active=live(runtime) and cfg.enabled and state.hmd_active and not state.native_hands and not state.menu_active and not dialogue_input.active
        and not wheel.open and not state.climbing and live(stable_body.tracker) and state.swim_pose
    local sum={x=0,y=0,z=0}
    local yaw=active and math.rad(stable_body.body_yaw or snapshot and snapshot.yaw or 0)
    local forward_work=0
    local forward=yaw and {x=math.cos(yaw),y=math.sin(yaw)}
    local base_yaw=active and snapshot and snapshot.yaw
    local base_delta=base_yaw and pickup.swim.base_yaw and math.rad(Core.wrap_angle(base_yaw-pickup.swim.base_yaw))
    pickup.swim.base_yaw=base_yaw
    local turn_cos,turn_sin
    if base_delta and math.abs(base_delta)>.00001 then turn_cos,turn_sin=math.cos(base_delta),math.sin(base_delta) end
    local head=active and Core.rebase_point(diagnostic_vec(stable_body.tracker:K2_GetComponentLocation()),sampled_base,snapshot)
    if pickup.water and live(runtime) and live(stable_body.tracker) and snapshot and not state.menu_active and not wheel.open and not dialogue_input.active then
        local eyes=head or Core.rebase_point(diagnostic_vec(stable_body.tracker:K2_GetComponentLocation()),sampled_base,snapshot)
        local water=pickup.water
        water.eye_z=Core.swim_stereo_height(water,state.ticks,snapshot) or eyes.z
        if state.swim_surface_z then runtime:SubmitSwimView(state.swim_surface_z-water.eye_z)
        elseif state.swim_diving then runtime:SubmitSwimView(20) end
    end
    for _,side in ipairs({'l','r'}) do
        local h=pickup[side]
        local point=active and h.contact and h.contact.tick==state.ticks and h.contact.goal
        local relative=point and Core.relative(point,head)
        if relative then relative.z=relative.z+25 end -- chest, below the eyes
        local grip=state['grip_'..side]
        local memory=pickup.swim[side]
        -- Re-express the previous tracking sample in the new game's
        -- origin. Turning on the stick rotates both tracked hands even
        -- when they are motionless in the room. Momentum stays in world XY.
        if turn_cos and memory.last then
            local last=memory.last
            last.x,last.y=last.x*turn_cos-last.y*turn_sin,last.x*turn_sin+last.y*turn_cos
        end
        local power=active and not h.climb and not h.npc and not h.self_grab
        local normal=h.contact and h.contact.palm_normal
        local force=Core.swim_stroke(memory,relative,dt,power,grip,normal,forward,side)
        local water_weight=1
        if point and state.swim_surface_z and not state.swim_diving and
            (pickup.water.line_source=='fluid_flux' or pickup.water.line_source=='wading_depth') then
            water_weight=math.max(0,math.min(1,(state.swim_surface_z+5-point.z)/10))
            if water_weight<.2 then memory.push_window=0;memory.solo_push=false end
        end
        -- The wrist/index/pinky cross product points towards the palm on
        -- the left hand and away on the right. A palms-down recovery cannot dive.
        local vertical_force=force.z
        if vertical_force<0 and (not normal or normal.z*(side=='l' and 1 or -1)<.18) then vertical_force=0 end
        sum.x=sum.x+force.x*water_weight;sum.y=sum.y+force.y*water_weight;sum.z=sum.z+vertical_force
        forward_work=forward_work+memory.forward_work*water_weight
    end
    if active then
        local swim=pickup.swim
        local both=(swim.l.push_window or 0)>0 and (swim.r.push_window or 0)>0
        local single=(swim.l.last and swim.l.solo_push and (not swim.r.last or (swim.r.rest or 0)>.18)) or
            (swim.r.last and swim.r.solo_push and (not swim.l.last or (swim.l.rest or 0)>.18))
        if (both or single) and
            (swim.l.stroke_mode~='back' or swim.r.stroke_mode~='back') then
            swim.l.stroke_mode='back';swim.r.stroke_mode='back'
            swim.l.push_window=0;swim.r.push_window=0
            swim.reverse_switches=(swim.reverse_switches or 0)+1
        end
        swim.vertical_speed=Core.swim_vertical_speed(swim.vertical_speed,sum.z,dt)
        local commanded=swim.vertical_speed
        if pickup.water and pickup.water.kick_until then
            local remaining=pickup.water.kick_until-Core.profile_clock()
            if remaining>0 then commanded=math.max(commanded,115*math.min(1,remaining/.12))
            else pickup.water.kick_until=nil end
        end
        if sum.x*forward.x+sum.y*forward.y<=0 then forward_work=0 end
        local glide_x,glide_y=Core.swim_glide(swim,sum,dt,forward_work)
        runtime:SubmitSwim(engine_vec(sum.x,sum.y,sum.z),commanded,engine_vec(glide_x,glide_y,0))
        -- Use the capsule position already read this tick. Ignore frame gaps and teleports.
        if pawn_position and dt>0 and dt<=.1 and swim.pos_x then
            local dx,dy=pawn_position.X-swim.pos_x,pawn_position.Y-swim.pos_y
            if dx*dx+dy*dy<=35^2 then
                swim.sample_time=(swim.sample_time or 0)+dt
                local travel=dx*forward.x+dy*forward.y
                local sideways=dy*forward.x-dx*forward.y
                swim.peak_work=math.max(swim.peak_work or 0,swim.work_rate)
                swim.peak_goal=math.max(swim.peak_goal or 0,glide_x*forward.x+glide_y*forward.y)
                swim.forward_travel=(swim.forward_travel or 0)+travel
                swim.side_travel=(swim.side_travel or 0)+sideways
                swim.reverse_travel=(swim.reverse_travel or 0)+math.max(0,-travel)
                local command=sum.x*forward.x+sum.y*forward.y
                swim.forward_command=(swim.forward_command or 0)+command*dt
                if command< -15 then swim.reverse_time=(swim.reverse_time or 0)+dt end
                swim.glide_distance=(swim.glide_distance or 0)+(glide_x*forward.x+glide_y*forward.y)*dt
            end
        end
        if pawn_position then swim.pos_x,swim.pos_y=pawn_position.X,pawn_position.Y end
        if not swim.keys or swim.binding_source~='live' and (swim.key_retry or 0)<=0 then
            local ok,keys=pcall(pickup.swim_keys)
            swim.keys=ok and keys or {}
            swim.binding_source=swim.keys.up and swim.keys.down and 'live' or 'packaged IMC_Swimming_Xbox'
            -- Verified in the cooked mapping via each record's action import
            -- and EKeys name, not inferred from the controller face labels.
            swim.keys.up=swim.keys.up or 'Gamepad_FaceButton_Right'
            swim.keys.down=swim.keys.down or 'Gamepad_FaceButton_Left'
            swim.key_retry=5
        end
        swim.key_retry=math.max(0,(swim.key_retry or 0)-dt)
        local vertical=Core.swim_vertical(swim,sum,dt)
        state.swim_key=vertical and swim.keys[vertical]
        if state.swim_key then state.swim_deadline=Core.profile_clock()+.18 end
        swim.report_in=(swim.report_in or 0)-dt
        if swim.report_in<=0 and json then
            swim.report_in=2
            local seconds=swim.sample_time or 0
            local measured=seconds>0 and swim.forward_travel/seconds or nil
            local thrust=seconds>0 and swim.forward_command/seconds or nil
            swim.windows=swim.windows or {}
            if seconds>0 then
                if #swim.windows>=8 then table.remove(swim.windows,1) end
                swim.windows[#swim.windows+1]={seconds=seconds,command_cm_s2=thrust,speed_cm_s=measured,
                    reverse_switches=swim.reverse_switches or 0,reverse_command_seconds=swim.reverse_time or 0,
                    peak_forward_work_cm_s=swim.peak_work or 0,peak_forward_target_cm_s=swim.peak_goal or 0,
                    actual_reverse_cm=swim.reverse_travel or 0,side_speed_cm_s=(swim.side_travel or 0)/seconds,
                    target_speed_cm_s=(swim.glide_distance or 0)/seconds}
            end
            pcall(json.dump_file,'gothic_vr_swim.json',{eye_z=pickup.water.eye_z or head.z,surface_z=state.swim_surface_z,
                shoulder_target=stable_body.swim_shoulders,
                surface_source=pickup.water.line_source,stereo_tick=pickup.water.stereo_tick,
                flux_z=pickup.water and pickup.water.flux_z,diving=state.swim_diving,force=sum,vertical=vertical,
                bindings=swim.keys,binding_source=swim.binding_source,eye_base=state.swim_eye_z,
                dispatched=state.swim_polled_key,speed_cm_s=runtime.SwimSpeed,
                requested_z_cm_s=commanded,measured_z_cm_s=runtime.SwimObservedZ,
                measured_forward_cm_s=measured,forward_command_cm_s2=thrust,forward_history=swim.windows,
                sample_seconds=swim.sample_time,bottom=state.swim_floor~=nil,foot_error=stable_body.swim_leg_error,
                push_off=pickup.water and pickup.water.kick_until~=nil},0)
            swim.sample_time,swim.forward_travel,swim.forward_command=0,0,0
            swim.reverse_switches=0;swim.reverse_time=0;swim.glide_distance=0
            swim.side_travel=0;swim.reverse_travel=0
            swim.peak_work=0;swim.peak_goal=0
        end
    else
        pickup.swim.vertical=nil;pickup.swim.hold=0;pickup.swim.vertical_speed=nil
        pickup.swim.glide_x=0;pickup.swim.glide_y=0;pickup.swim.work_rate=0
        pickup.swim.pos_x=nil;pickup.swim.sample_time=0;pickup.swim.forward_travel=0;pickup.swim.forward_command=0
        pickup.swim.reverse_switches=0;pickup.swim.reverse_time=0;pickup.swim.glide_distance=0
        pickup.swim.side_travel=0;pickup.swim.reverse_travel=0
        pickup.swim.peak_work=0;pickup.swim.peak_goal=0
    end
    pickup.swim.active=active==true
end
cb.on_post_engine_tick(function(_,dt)
    if rig.grip_display then pickup.restore_grip_display() end
    if _G.GothicVR_shadow_trial_tick then pcall(_G.GothicVR_shadow_trial_tick,dt) end
    state.crossbow_active=false
    local recorder=_G.GothicVR_record_tick_phases
    local phases=recorder and cfg.enabled and state.hmd_active and (state.ticks or 0)%7==0 and {}
    local phase_start=phases and Core.profile_clock()
    local phase_time=phase_start
    local mark
    if phases then
        mark=function(name)
            local now=Core.profile_clock()
            phases[name]=(now-phase_time)*1000
            phase_time=now
        end
    end
    local player=uevr.api:get_local_pawn(0)
    local controller_now=uevr.api:get_player_controller(0)
    local level=live(player) and player:get_outer()
    local world=live(level) and level:get_outer()
    pcall(pickup.torch_shadows.update_stereo,dt,cfg.enabled and live(world))
    local frontend=cfg.enabled and not live(world) and live(controller_now)
    if not live(world) or not live(controller_now) or (state.session_world and state.session_world~=world) then
        if state.cinema then Core.end_cinema('world-transition') end
        state.cinema_probe=nil
        menu_pointer.placement.clear_surface(false)
        if menu_pointer.had_quick_icons then
            pcall(menu_pointer.quick_icons,nil,0,true);menu_pointer.had_quick_icons=false
        end
        if state.station_session then Core.stop_station_tools(true) end
        if menu_pointer.conversation and (menu_pointer.conversation.prepared or menu_pointer.conversation.ability) then
            menu_pointer.conversation.close()
        end
        dialogue_input.active=false;dialogue_input.confirmed=false;dialogue_input.direction=0
        dialogue_input.pawn=nil;dialogue_input.elapsed=.1;state.understood_pending=nil
        menu_pointer.dialogue_root=nil;menu_pointer.answer_saved=nil;menu_pointer.answer_focus=nil
        menu_pointer.dialogue_search=nil;menu_pointer.answer_due=nil;menu_pointer.layout_target=nil
        pickup.clear_crossbow(nil,true)
        if not frontend then menu_pointer.placement.close() end
        pcall(menu_pointer.restore_overlay)
        menu_pointer.placement.clear_hud(false)
        pickup.target_label.clear(false,true)
    end
    local reply=pickup.dialogue_voice
    if reply and reply.owner and (not cfg.enabled or not dialogue_input.active or menu_pointer.blocking or
        not state.hmd_active or state.loading or player~=reply.owner) then
        local same_world=not state.loading and state.session_world and state.session_world==world
        reply:leave(same_world and player or nil)
    end
    local audio=pickup.lute_audio
    if audio and audio.mix.active then
        audio.tick_mix(dt,state.loading or not cfg.enabled or not state.hmd_active or not live(world)
            or not live(controller_now) or (state.session_world and state.session_world~=world))
    end
    state.death_menu=false;state.frontend_menu=false
    if not live(world) or not live(controller_now) then
        if not state.loading then pickup.forget_water_session();pickup.forget_bow_session() end
        if frontend then
            local ok,err=pcall(menu_pointer.update,dt,true,false,true,controller_now)
            if not ok then pcall(menu_pointer.fail,err) end
            state.frontend_menu=ok and menu_pointer.blocking
            if ok and menu_pointer.menu_kind=='difficulty' then
                state.cinema_frontend=true
                Core.note_cinema('difficulty')
            elseif ok and menu_pointer.menu_kind=='main' then
                state.cinema_frontend=nil
                Core.note_cinema('main-menu')
            end
        elseif menu_pointer.active or menu_pointer.blocking then
            menu_pointer.cursor_pc=nil;menu_pointer.frontend=true;menu_pointer.blocking=false
            pcall(menu_pointer.stop)
        end
        state.loading=true;snapshot=nil;sampled_base=nil;rendered_base=nil;previous=nil
        return
    end
    if state.session_world and state.session_world~=world then
        pickup.gaze:clear(false)
        pickup.air.reset()
        state.pencil_pose=nil
        pickup.paper_ink.forget_world()
        pickup.forget_water_session()
        pickup.forget_blade_session()
        Core.note_death_phase(state.death_hidden,'world_changed',state.ticks)
        state.death_hidden=nil
        -- The outgoing world owns these objects. Drop references without issuing
        -- visibility, physics, release or destruction calls into that world.
        rig={owned={},actors={},anchors={},hands={},originals={},blocked=false,status=""}
        stable_body={attachments={},status="",climb_pose=stable_body.climb_pose}
        arm_preview={markers={},status=""};right_arm_preview={markers={},status=""}
        hidden_meshes={};view_restore=nil;dialogue_originals={};dialogue_scan=nil
        walk_input.movement=nil;walk_input.pawn=nil;walk_input.original=nil
        pickup.runtime=nil;pickup.runtime_pawn=nil;pickup.swim=nil
        -- Restore process-wide VR options without touching outgoing world objects.
        pickup.forget_bow_session()
        if pickup.magic_aim then pickup.magic_fx={};pickup.end_magic() end
        pickup.l={};pickup.r={};pickup.settling={};pickup.climb={};pickup.leg_animation={}
        state.lute_held=nil;state.item_grip_l=nil
        pickup.pending=nil;pickup.body_cache=nil;pickup.push_cache=nil
        wheel.models={};wheel.nodes={};wheel.icons=nil;wheel.ids=nil;wheel.open=false
        wheel.pool=nil;wheel.prime_at=nil;wheel.texture_cache=nil;wheel.icon_retry=nil;wheel.pending_icons=nil;wheel.open_measure=nil
        wheel.native_slots=nil;wheel.classes=nil;state.wheel_pressed_at=nil
        wheel.tracker=nil;wheel.math=nil;wheel.points=nil;wheel.slot=nil;wheel.side=nil
        state.weapon_toggle=nil;state.understood_pending=nil;state.fists_drawn=false;state.social_hand_work=nil
        state.session_pawn=nil;state.climbing=false;state.climb_exit_pawn=nil;state.use_held=nil
        state.melee_drawn=false;training.actor=nil;snapshot=nil;sampled_base=nil;rendered_base=nil
    end
    state.session_world=world
    if state.cinema_frontend then
        state.cinema_frontend=nil
        Core.note_cinema('world-ready')
    end
    if cfg.enabled and pickup.runtime_version_checked and live(pickup.finishing_bridge) then
        local ok,status=pcall(function() return pickup.finishing_bridge:GetVRHeroStatus(player) end)
        if not ok or status~=1 then
            if state.cinema then Core.end_cinema('hero-unavailable') end
            if state.station_session then Core.stop_station_tools(not ok or state.session_pawn~=player) end
            if not state.death_hidden or state.death_hidden.pawn~=player then
                if pickup.crossbow_load or pickup.crossbow_shot then pickup.clear_crossbow(nil,true) end
                pickup.forget_bow_session()
                pickup.forget_water_session()
                rig.lodge=nil
                state.death_hidden={pawn=player,actors={},wall=rig.wall_active,last_view=snapshot or rendered_base}
                pickup.forget_blade_session()
                pickup.swim=nil;pickup.body_cache=nil;pickup.push_cache=nil
                state.climbing=false;state.use_held=nil;state.wheel_toggle=false
            end
            if ok and status==2 and state.session_pawn==player and not state.death_hidden.confirmed then
                    state.death_hidden.confirmed=true
                    menu_pointer.note_death(controller_now,function(phase)
                        Core.note_death_phase(state.death_hidden,phase,state.ticks)
                    end,world)
                    local report={version='0.3.309',phase='confirmed',tick=state.ticks,hidden_helpers=0}
                    report.menu_scan_delay=menu_pointer.death_discovery and menu_pointer.death_discovery.delay
                    if json then pcall(json.dump_file,'gothic_vr_death_view.json',report,2) end
                    pickup.target_label.clear(true,false)
                    pickup.gaze:clear(true)
                    if pickup.l.colony_map then pcall(pickup.clear_menu,pickup.l) end
                    if pickup.l.lute then pcall(pickup.release,pickup.l,pickup.l.actor~=nil) end
                    for actor in pairs(rig.actors) do
                        if live(actor) and not actor.bHidden then
                            if pcall(function() actor:SetActorHiddenInGame(true) end) then
                                state.death_hidden.actors[actor]=true;report.hidden_helpers=report.hidden_helpers+1
                            end
                        end
                    end
                    local prepared,why=pcall(Core.begin_death_view,state.death_hidden,player,controller_now,world)
                    report.phase=prepared and 'prepared' or 'failed'
                    if not prepared then report.error=tostring(why) end
                    report.camera=state.death_hidden.camera or false
                    report.wall_fraction=state.death_hidden.wall_fraction
                    report.original_mesh=state.death_hidden.body~=nil
                    if json then pcall(json.dump_file,'gothic_vr_death_view.json',report,2) end
                    Core.note_death_phase(state.death_hidden,report.phase,state.ticks)
                end
            if ok and status==2 then
                state.death_menu=true;menu_pointer.context_menu=false;menu_pointer.requested=false
                local menu_ok,err=pcall(menu_pointer.update,dt,true,false,true,controller_now,'death')
                if not menu_ok then pcall(menu_pointer.fail,err) end
            end
            if menu_pointer.conversation and (menu_pointer.conversation.prepared or menu_pointer.conversation.ability) then menu_pointer.conversation.close() end
            local death_camera=ok and status==2 and state.death_hidden.confirmed and state.death_hidden.camera
            snapshot=death_camera and Core.death_camera_step(death_camera,dt) or nil
            Core.note_death_phase(state.death_hidden,'first_tick_complete',state.ticks)
            if menu_pointer.widget_menu and menu_pointer.menu_kind=='death' then
                Core.note_death_phase(state.death_hidden,'death_menu_detected',state.ticks)
            end
            state.loading=true;sampled_base=nil;rendered_base=nil;previous=nil
            return
        end
    end
    if not live(player.Mesh) then
        if state.station_session then Core.stop_station_tools(true) end
        if pickup.crossbow_load or pickup.crossbow_shot then pickup.clear_crossbow(nil,true) end
        if not state.loading then pickup.forget_water_session() end
        state.loading=true;snapshot=nil;sampled_base=nil;rendered_base=nil;previous=nil
        return
    end
    if state.death_hidden then
        pcall(Core.end_death_body,state.death_hidden,player)
        for actor in pairs(state.death_hidden.actors) do
            if state.death_hidden.pawn==player and live(actor) then pcall(function() actor:SetActorHiddenInGame(false) end) end
        end
        if state.death_hidden.pawn==player and state.death_hidden.wall then
            if live(rig.stopped_weapon) then pcall(function() rig.stopped_weapon:SetVisibility(false,false) end) end
            if live(rig.weapon) then pcall(function() rig.weapon:SetVisibility(true,false) end) end
        end
        Core.note_death_phase(state.death_hidden,'gameplay_resumed',state.ticks)
        state.death_hidden=nil;state.refresh_body=true
    end
    state.loading=false
    local finish_ok,finish_error=pcall(pickup.finishing_tick,dt)
    if cfg.enabled and cfg.player_view and vr.is_hmd_active() then
        local valid,shot=pcall(Core.cinema_shot,player,controller_now,world,dt)
        if valid and shot then Core.enter_cinema(player,shot);return end
        if Core.cinema_between_shots(dt) then return end
    end
    if state.cinema then Core.end_cinema() end
    if not finish_ok and pickup.finishing_error~=tostring(finish_error) then pickup.finishing_error=tostring(finish_error);if json then pcall(json.dump_file,'gothic_vr_finishing.json',{version='0.3.297',error=tostring(finish_error)},0) end end
    -- A crafting montage can continue while the selection screen is closed.
    -- On actual furniture the stock widget owns Back only while visible.
    menu_pointer.bind_station(cfg.enabled and not state.loading and state.station_session and
        state.station_session.kind~='waterpipe' and state.station_session or nil,controller_now)
    menu_pointer.context_menu=state.crafting_menu and (state.station_session~=nil or not state.furniture_pawn)
    pcall(pickup.target_label.resume,controller_now)
    -- A newly created interaction screen may not be in the cached widget list yet.
    if state.ui_blocked and not menu_pointer.was_ui_blocked then menu_pointer.candidates=nil;menu_pointer.scan_time=.21 end
    menu_pointer.was_ui_blocked=state.ui_blocked
    local menu_ok,menu_error=pcall(menu_pointer.update,dt,cfg.enabled,dialogue_input.active)
    local settings=menu_pointer.vr_settings
    if settings and (settings.root or menu_pointer.menu_kind=='pause') then
        local page=menu_ok and cfg.enabled and state.hmd_active and not menu_pointer.overlay and not dialogue_input.active
            and menu_pointer.menu_kind=='pause' and menu_pointer.widget_kind=='pause' and menu_pointer.widget or nil
        local ok,err=pcall(settings.tick,page,dt)
        if not ok then
            settings.failed(page)
            if state.vr_settings_error~=tostring(err) then
                state.vr_settings_error=tostring(err);pcall(json.dump_file,'gothic_vr_pause_error.json',{error=tostring(err)},0)
            end
        end
    end
    if pickup.recipe_cards and (pickup.recipe_cards.root or pickup.recipe_cards.widget_root or menu_pointer.widget_kind=='crafting') then
        local recipe_root=menu_ok and cfg.enabled and not dialogue_input.active and not menu_pointer.overlay and menu_pointer.widget_kind=='crafting'
            and menu_pointer.menu_kind=='crafting' and menu_pointer.widget
        local ok,err=pcall(pickup.recipe_cards.tick,recipe_root or nil,controller_now,state.station_session,dt,menu_pointer.nav_direction)
        if not ok then
            pcall(pickup.recipe_cards.close,false)
            if state.recipe_ui_error~=tostring(err) then
                state.recipe_ui_error=tostring(err)
                pcall(json.dump_file,'gothic_vr_recipe_cards.json',{status='native_fallback',error=state.recipe_ui_error},0)
            end
        end
    end
    if not menu_ok then pcall(menu_pointer.fail,menu_error) end
    if menu_pointer.quick_icons then
        local bar=menu_ok and cfg.enabled and menu_pointer.blocking and
            (menu_pointer.menu_kind=='inventory' or menu_pointer.menu_kind=='quickslot')
        if bar or menu_pointer.had_quick_icons then
            local ok,err=pcall(menu_pointer.quick_icons,bar and menu_pointer or nil,os.clock())
            if not ok and err~=menu_pointer.quick_icon_error then
                menu_pointer.quick_icon_error=err
                pcall(json.dump_file,'gothic_vr_quickbar_display.json',{error=tostring(err)},0)
            end
        end
        menu_pointer.had_quick_icons=bar
    end
    local icon_screen,loot_icons
    if menu_pointer.stock_icons and menu_ok and cfg.enabled and menu_pointer.blocking and
        (menu_pointer.menu_kind=='inventory' or menu_pointer.menu_kind=='loot') then
        local ok,target,loot=pcall(menu_pointer.icon_screen)
        if ok then icon_screen,loot_icons=target,loot end
    end
    if icon_screen then
        menu_pointer.icon_open=true
        local loot=loot_icons
        local busy=not loot and (menu_pointer.slot_held or (menu_pointer.armed and (menu_pointer.trigger or 0)>90) or math.abs(menu_pointer.scroll_y or 0)>11000)
        local ok,err=pcall(menu_pointer.stock_icons,icon_screen,os.clock(),busy,loot,
            loot and menu_pointer.placement.loot_entries)
        if not ok and err~=menu_pointer.stock_icon_error then
            menu_pointer.stock_icon_error=err
            pcall(json.dump_file,'gothic_vr_inventory_icons.json',{error=tostring(err)},0)
        end
    elseif menu_pointer.stock_icons and menu_pointer.icon_open then
        menu_pointer.icon_open=false;menu_pointer.stock_icon_error=nil
        pcall(menu_pointer.stock_icons,nil,os.clock(),false)
    end
    state.menu_active=menu_pointer.blocking
    if pickup.l.colony_map then pickup.update_colony_map() end
    local play_hud=cfg.enabled and state.hmd_active and not state.menu_active and not state.ui_blocked
        and not dialogue_input.active and not menu_pointer.dialogue_saved and not pickup.magic_view and not menu_pointer.overlay
    menu_pointer.placement.play_view(play_hud)
    pcall(menu_pointer.placement.hud,controller_now,play_hud)
    if pickup.target_label.target and (not cfg.enabled or not state.hmd_active or state.menu_active or state.ui_blocked or dialogue_input.active) then
        pickup.target_label.clear(true,false)
    end
    if state.menu_active or Core.at_station(state) then
        state.wheel_toggle=false;state.use_held=nil;state.use_trigger_down=true
        if state.climbing then pcall(pickup.end_climb) end
        if wheel.open then pcall(wheel.close,true) end
    end
    pcall(wheel.perf_tick,dt)
    if damage_api_probe.pending then probe_damage_api() end
    if damage_prepare.pending then probe_damage_payload() end
    pcall(check_training_removal)
    if training.probe then training.probe=nil;pcall(probe_training) end
    if training.pending then
        local action=training.pending;training.pending=nil
        local ok,err=pcall(function()
            if action=='remove' then remove_training()
            elseif action=='reactions' then enable_training_reactions()
            elseif action=='inspect_reactions' then enable_training_reactions(true)
            else create_training(assert(uevr.api:get_local_pawn(0),'Загрузите сохранение')) end
        end)
        if not ok then training_report(err) end
    end
    release_attack_key(dt)
    update_quest_capture(dt)
    state.ticks=(state.ticks or 0)+1
    pickup.settle(false)
    state.melee_drawn=false
    snapshot=nil -- не сохранять старую позицию при загрузке или смене мира
    local ok,err=xpcall(function()
        state.runtime_ready=vr.is_runtime_ready()
        state.hmd_active=vr.is_hmd_active()
        if not state.runtime_ready or not state.hmd_active then
            if menu_pointer.conversation and (menu_pointer.conversation.prepared or menu_pointer.conversation.ability) then
                menu_pointer.conversation.close()
            end
            dialogue_input.active=false;dialogue_input.confirmed=false;dialogue_input.direction=0
            dialogue_input.elapsed=.1;state.understood_pending=nil
            if menu_pointer.answer_saved or menu_pointer.dialogue_saved then pcall(menu_pointer.dialogue_center,false) end
            pickup.gaze:clear(true)
            if pickup.bow.aim then pcall(pickup.end_bow,controller_now,player) end
            pcall(pickup.reset,controller_now,player);pcall(restore_walk)

            pcall(clear_rig)
            restore_view()
            restore_dialogue();dialogue_scan=nil
            restore_meshes()
            previous=nil;state.message='Ожидание активного шлема';return
        end
        local controller=controller_now
        local pawn=player
        local body_mesh=pawn.Mesh
        local asset=live(body_mesh) and body_mesh.SkeletalMesh or nil
        if state.session_pawn~=pawn or state.session_mesh~=body_mesh or state.session_asset~=asset then
            if state.session_pawn then
                pcall(wheel.close);pcall(pickup.end_bow,controller,pawn);pcall(pickup.reset,controller,pawn)
                pcall(clear_arm_preview);pcall(clear_right_arm_preview);pcall(clear_stable_body)
                pcall(clear_rig);pcall(restore_walk);pcall(restore_meshes)
            end
            pickup.forget_blade_session()
            state.session_pawn=pawn;state.session_mesh=body_mesh;state.session_asset=asset
            rig.blocked=false;rig.weapon_error=nil;state.refresh_body=true
            smooth_turn.yaw=nil;smooth_turn.pawn=nil;smooth_turn.axis=0
            rendered_base=nil;sampled_base=nil;previous=nil
            contact.previous=nil;contact.hand_motion=nil;contact.swing={}
            pickup.body_cache=nil;pickup.push_cache=nil
            for _,h in ipairs({pickup.l,pickup.r}) do
                h.contact=nil;h.arm_pose=nil;h.npc_touch=nil;h.box_active=false;h.box_center=nil
            end
        end
        update_dialogue_input(pawn,dt)
        if state.understood_pending then
            state.understood_pending=nil
            pickup.say_understood(pawn)
        end
        local blocked_ok,blocked=pcall(function() return controller:IsMoveInputIgnored() end)
        state.ui_blocked=blocked_ok and blocked==true

        if cfg.enabled and not dialogue_input.active then
            local ok,drawn,crossbow=pcall(function()
                local carry=pawn:GetCarryComponent()
                if not live(carry) or not live(carry:GetItemVisual()) then return false end
                local def=carry:GetEquippedItemDefinition()
                if not live(def) then return false end
                if def~=rig.drawn_definition then
                    local name=def:get_full_name()
                    rig.drawn_crossbow=Core.crossbow_model(name)
                    rig.drawn_definition=def;rig.drawn_name=name;rig.drawn_melee=nil
                end
                if rig.drawn_crossbow then return false,rig.drawn_crossbow end
                if rig.drawn_melee==nil then
                    local cls=rig.drawn_melee_class or uevr.api:find_uobject('Class /Script/G1R.WeaponMeleeDefinition')
                    if not cls then return nil end
                    rig.drawn_melee=def:is_a(cls)
                    rig.drawn_melee_class=cls
                end
                return rig.drawn_melee
            end)
            state.melee_drawn=ok and drawn
            state.crossbow_active=ok and crossbow~=nil
        end
        pickup.update_camera_turn(pawn,controller,dt)
        local location=pawn:K2_GetActorLocation()
        probe_mesh_api(pawn)
        if state.refresh_body then restore_meshes();mesh_scan_time=0;state.refresh_body=false end
        local water_ok,water_error=pcall(pickup.water_pose,pawn,dt)
        if not water_ok then state.swim_pose=false;state.swim_surface_z=nil;pickup.water_error=tostring(water_error) end
        if mark then mark('input_ui_world') end
        safe_update_rig(pawn)
        if mark then mark('rig_hand_pose_equipment') end
        local rotation=controller:GetControlRotation()
        local eye=pawn.BaseEyeHeight
        if type(eye)~='number' then error('Не найдена высота глаз персонажа') end
        state.eye=eye
        local yaw=smooth_turn.yaw or rotation.Yaw
        local angle=math.rad(yaw)
        snapshot={x=location.x+math.cos(angle)*cfg.forward,
            y=location.y+math.sin(angle)*cfg.forward,z=location.z+eye+cfg.height,yaw=yaw}
        if cfg.stable_body and stable_body.ready and live(stable_body.obj) and stable_body.head_offset then
            -- Only the neutral head offset enters the base camera; UEVR applies HMD tracking afterward.
            local body_angle=angle
            local h=stable_body.head_offset
            local posture=0
            if stable_body.capsule_half and not pawn.bIsCrouched and not state.swim_pose then
                posture=stable_body.capsule_half-pawn.CapsuleComponent:GetScaledCapsuleHalfHeight()
            end
            snapshot={x=location.x+h.x*math.cos(body_angle)-h.y*math.sin(body_angle),
                y=location.y+h.x*math.sin(body_angle)+h.y*math.cos(body_angle),z=location.z+posture+h.z+cfg.height-(stable_body.calibration_height or cfg.height),yaw=yaw}
        end
        local social=Core.social_hands(state,menu_pointer,dialogue_input.active)
        state.social_hand_work=social and social~='station' and
            (wheel.open or state.wheel_toggle or state.grip_l or state.grip_r or
            pickup.l.colony_map or pickup.l.menu_def or pickup.r.menu_def or pickup.l.actor or pickup.r.actor)
        state.station_montage=nil;state.frame_anim=nil;state.frame_montage=nil
        local context_ok,context_error=pcall(update_context_camera,pawn,controller,dt)
        if not context_ok then pcall(function() json.dump_file('gothic_vr_context_camera_error.json',{error=tostring(context_error)},0) end) end
        if context_ok then
            local station_ok,station_err=pcall(pickup.station_tick,pawn,dt,controller)
            if not station_ok then
                if state.station_work then
                    state.station_bound=false;state.station_grip_l=nil;state.station_grip_r=nil
                    pcall(pickup.station_tools.reset)
                else Core.stop_station_tools(false) end
                if state.station_error~=tostring(station_err) then
                    state.station_error=tostring(station_err)
                    pcall(json.dump_file,'gothic_vr_station_error.json',{error=state.station_error},0)
                end
            end
        elseif state.station_session then Core.stop_station_tools(false) end
        if state.station_candidate and state.station_session and state.station_session.kind~='waterpipe' and cfg.enabled and not dialogue_input.active then
            local ui_ok,ui_err=pcall(menu_pointer.recover_station,state.station_session,dt,pawn,state.frame_montage,state.frame_anim,pickup.runtime)
            if not ui_ok and state.station_session.screen_error~=tostring(ui_err) then
                state.station_session.screen_error=tostring(ui_err)
                pcall(json.dump_file,'gothic_vr_recipe_error.json',{error=tostring(ui_err),station=state.station_session.kind},0)
            end
        end
        state.frame_anim=nil;state.frame_montage=nil
        sampled_base=rendered_base
        if state.jump_release then pcall(function() pawn:StopJumping() end);state.jump_release=nil end
        local vertical_ok,vertical_error=pcall(pickup.vertical_tick,pawn)
        if not vertical_ok then pickup.status='Прыжок/присед: '..tostring(vertical_error) end
        -- Finish the swept capsule move and correct the view before placing
        -- the torso and wrists in this frame's tracking space.
        local climb_ok,climb_error=pcall(pickup.climb_tick,pawn,dt)
        if not climb_ok then pcall(pickup.end_climb);pickup.status='Лазание: '..tostring(climb_error);pcall(json.dump_file,'gothic_vr_climb.json',{error=tostring(climb_error)},4) end
        update_walk(pawn,controller,dt)
        state.swim_render_eye_z=state.swim_pose and Core.swim_stereo_height(pickup.water,state.ticks,snapshot) or nil
        update_stable_body(pawn,dt)
        if live(pickup.runtime) and pickup.runtime_pawn==pawn then
            local r=pickup.runtime
            local body=stable_body.ready and stable_body.obj or nil
            local hand=rig.right_driver and rig.right_driver.obj or nil
            if stable_body.embedded_runtime~=r or stable_body.embedded_body~=body or
                stable_body.embedded_la~=arm_preview.model or stable_body.embedded_ra~=right_arm_preview.model or
                stable_body.embedded_lh~=rig.clone or stable_body.embedded_rh~=hand then
                r.EmbeddedBody=body; r.EmbeddedLeftArm=arm_preview.model; r.EmbeddedRightArm=right_arm_preview.model
                r.EmbeddedLeftHand=rig.clone; r.EmbeddedRightHand=hand
                stable_body.embedded_runtime=r; stable_body.embedded_body=body
                stable_body.embedded_la=arm_preview.model; stable_body.embedded_ra=right_arm_preview.model
                stable_body.embedded_lh=rig.clone; stable_body.embedded_rh=hand
            end
        end
        if mark then mark('camera_walk_body') end
        if not state.native_hands and not state.menu_active and not state.interacting and not dialogue_input.active then update_contact(pawn,dt) else pickup.suspend_blade() end
        if mark then mark('weapon_contact') end
        for _,side in ipairs({'l','r'}) do
            local driver=side=='l' and rig.hand_driver or rig.right_driver
            local mesh=side=='l' and rig.clone or (rig.right_driver and rig.right_driver.obj)
            local ok,err=pcall(pickup.contact_hand,pawn,side,driver,mesh,dt)
            if ok and cfg.enabled and not state.station_candidate and not state.native_hands and not state.menu_active and not dialogue_input.active and not wheel.open then
                local fingers_ok,fingers_error=pcall(pickup.finger_contacts,pawn,driver,mesh,dt,side)
                if not fingers_ok and driver and driver.finger_surface_error~=tostring(fingers_error) then
                    driver.finger_surface_error=tostring(fingers_error)
                    pcall(json.dump_file,'gothic_vr_finger_contact_'..side..'.json',{error=tostring(fingers_error),version='0.3.297'},0)
                end
            elseif driver then driver.surface_bend=nil;driver.tip_push=nil;driver.finger_memory=nil end
            if ok and cfg.enabled and not state.station_candidate and not state.native_hands and not wheel.open then
                if not (state.melee_drawn and cfg.weapon and side==(cfg.weapon_left and 'l' or 'r')) then pcall(pickup.tip_support,side,driver,mesh) end
                pcall(pickup.weapon_hand,side,driver,mesh)
            end
            local torch_ok,torch_error=pcall(pickup.torch_physics,pawn,side,dt,direct_trial.enabled and direct_trial.ordinary,mesh)
            if not torch_ok and pickup[side].torch_error~=tostring(torch_error) then
                pickup[side].torch_error=tostring(torch_error)
                pcall(json.dump_file,'gothic_vr_torch_physics_'..side..'.json',{error=tostring(torch_error),stage=pickup[side].torch_phase,tick=state.ticks},0)
            end
            if not ok and pickup[side].contact_error~=tostring(err) then
                pickup[side].contact_error=tostring(err)
                pcall(json.dump_file,'gothic_vr_hand_contact_'..side..'.json',{error=tostring(err)},4)
            end
        end
        for _,side in ipairs({'l','r'}) do
            local driver=side=='l' and rig.hand_driver or rig.right_driver
            local obj=side=='l' and rig.clone or (rig.right_driver and rig.right_driver.obj)
            local ok,err=pcall(pickup.update_palm_box,side,driver,obj)
            if not ok then
                local h=pickup[side]
                if live(h.palm_box) then pcall(function() h.palm_box:SetCollisionEnabled(0) end) end
                h.box_active=false
                if tostring(err)~=h.box_error then h.box_error=tostring(err);pcall(json.dump_file,'gothic_vr_palm_box_'..side..'.json',{error=h.box_error},0) end
            end
        end
        if mark then mark('hands_fingers_colliders') end
        if cfg.enabled then
            local ok,err=pcall(pickup.sync_next_appearance,pawn)
            if not ok and rig.appearance_error~=tostring(err) then
                rig.appearance_error=tostring(err)
                if json then pcall(json.dump_file,'gothic_vr_appearance.json',{error=rig.appearance_error},0) end
            end
        end
        if mark then mark('material_sync') end
        local swim_ok,swim_error=pcall(pickup.swim_tick,dt,location)
        if not swim_ok and pickup.swim_error~=tostring(swim_error) then pickup.swim_error=tostring(swim_error);pcall(json.dump_file,'gothic_vr_swim.json',{error=tostring(swim_error)},0) end
        if rig.support_hold then pickup.present_grip() end
        update_arm_preview(pawn)
        update_right_arm_preview(pawn)
        for _,side in ipairs({'l','r'}) do
            local ok,err=pcall(pickup.push_arm,pawn,side,side=='l' and arm_preview or right_arm_preview,dt)
            local h=pickup[side]
            local obj=side=='l' and rig.clone or (rig.right_driver and rig.right_driver.obj)
            local pose=h.arm_pose
            local blade=cfg.enabled and state.melee_drawn and not state.menu_active and not dialogue_input.active and not wheel.open and
                side==(cfg.weapon_left and 'l' or 'r') and pickup.blade
            if blade and state.ticks-blade.tick>1 then blade=nil end
            local good,msg=pcall(function()
                pickup.segment_collider(h,'forearm',obj,pose and pose.points[2],pose and pose.points[3],3.8,true)
                pickup.segment_collider(h,'blade_proxy',obj,blade and blade.a,blade and blade.b,1.0,false)
            end)
            if not good then
                for _,key in ipairs({'forearm','blade_proxy'}) do local part=h[key];if part then part.active=false;if live(part.comp) then pcall(function() part.comp:SetCollisionEnabled(0) end) end end end
                if h.collider_error~=tostring(msg) then h.collider_error=tostring(msg);pcall(json.dump_file,'gothic_vr_arm_collider_error.json',{error=tostring(msg)},0) end
            end
            if not ok and pickup[side].arm_error~=tostring(err) then
                pickup[side].arm_error=tostring(err)
                pcall(json.dump_file,'gothic_vr_arm_push_'..side..'.json',{error=tostring(err)},4)
            end
        end
        pcall(pickup.forearm_guard,pawn)
        if pickup.air.active() then
            local ok=pcall(pickup.air.tick,world,dt)
            if not ok then pickup.air.reset() end
        end
        for _,side in ipairs({'l','r'}) do
            local driver=side=='l' and rig.hand_driver or rig.right_driver
            local mesh=side=='l' and rig.clone or (rig.right_driver and rig.right_driver.obj)
            state.grip_dt=dt
            local ok_pick,err_pick=pcall(pickup.step,pawn,side,driver,mesh)
            local torch=pickup[side].torch_physics
            if torch and pickup.held_torch(side)~=torch.actor then
                pickup[side].torch_physics=nil
                pcall(pickup.torch_fire_contact,pawn,side,nil,nil,false)
            end
            if not ok_pick then
                if pickup[side].purse then pcall(pickup.end_pouch,pickup[side],false) end
                pcall(pickup.release,pickup[side])
                if wheel.open then pcall(json.dump_file,'gothic_vr_wheel_grip.json',{version='0.3.297',hand=side,slot=wheel.slot,error=tostring(err_pick)},4) end
                pickup.status=(pickup[side].stage or side)..': '..tostring(err_pick)
                pcall(function() json.dump_file('gothic_vr_pickup.json',{error=pickup.status},4) end)
            end
        end

        if pickup.lute_release_sample then pcall(pickup.check_lute_release,pawn,dt) end
        if pickup.l.lute then
            local ok,err=pcall(pickup.lute_tick,pawn,dt)
            if not ok and pickup.l.lute.error~=tostring(err) then
                pickup.l.lute.error=tostring(err)
                pcall(json.dump_file,'gothic_vr_lute_error.json',{error=tostring(err)},0)
            end
        end
        if mark then mark('appearance_arms_items') end
        local wheel_phase_start,wheel_phase
        if mark then
            wheel_phase_start=phase_time
            if state.wheel_toggle then wheel_phase=wheel.open and 'wheel_b_close_requested' or 'wheel_b_open_requested'
            elseif wheel.open then wheel_phase='wheel_b_open_tick'
            else wheel_phase='wheel_b_closed_tick' end
        end
        if cfg.enabled and (not dialogue_input.active or Core.social_hands(state,menu_pointer,true)) then
            local ok,reason=pcall(wheel.step,pawn)
            if not ok then pcall(wheel.close);pickup.status=tostring(reason) end
        elseif wheel.open then wheel.close() end
        if mark then mark(wheel_phase) end
        sample_attack_input(pawn,dt)
        if not dialogue_input.active and not state.menu_active then run_attack_trial(pawn,dt) end
        if mark then mark('wheel_attack_input') end

        local magic_ok,magic_error=pcall(pickup.magic_tick,pawn,controller,dt)
        if not magic_ok then state.magic_ready=false;pcall(json.dump_file,'gothic_vr_magic.json',{version='0.3.297',error=tostring(magic_error)},0) end
        if mark then mark('wheel_magic_tick') end
        if state.use_held then
            state.use_held=nil
            if not state.menu_active and not dialogue_input.active and not Core.at_station(state) then
                local h=pickup.r.menu_def and pickup.r or pickup.l
                if h.menu_def and h.menu_edible then
                    pickup.begin_consumption(pawn,h)
                end
            end
        end
        if mark then
            mark('wheel_consume_input')
            phases.wheel_magic_input=(phase_time-wheel_phase_start)*1000
        end
        local bow_time=Core.profile_clock()
        if state.crossbow_active or pickup.crossbow_load or
            (pickup.crossbow_shot and (pickup.crossbow_shot.pending or pickup.crossbow_shot.priming)) then
            local ok,why=pcall(pickup.crossbow_tick,pawn,controller,dt)
            if not ok and pickup.crossbow_error~=tostring(why) then
                pickup.crossbow_error=tostring(why)
                if json then pcall(json.dump_file,'gothic_vr_crossbow_error.json',{error=pickup.crossbow_error},2) end
            end
        end
        local bow_ok,bow_err=pcall(pickup.bow_tick,pawn,controller,dt)
        if not bow_ok then state.bow_active=false;pickup.bow.pulse=0;if json and pickup.bow.tick_error~=tostring(bow_err) then pickup.bow.tick_error=tostring(bow_err);pcall(json.dump_file,'gothic_vr_bow.json',{error=tostring(bow_err)},4) end end
        local mesh_time=Core.profile_clock()
        update_meshes(pawn,dt)
        pickup.present_magic(pawn)
        local visual_time=Core.profile_clock()
        local visual_ok,visual_err=pcall(pickup.bow_visual)
        if not visual_ok and pickup.bow.visual_error~=tostring(visual_err) then
            pickup.bow.visual_error=tostring(visual_err)
            pcall(json.dump_file,'gothic_vr_bow_visual.json',{version='0.3.297',error=tostring(visual_err)},4)
        end
        pickup.bow_performance(dt,mesh_time-bow_time,visual_time-mesh_time,Core.profile_clock()-visual_time)
        if mark then mark('bow_meshes_spell_visuals') end
        if state.native_interaction_pawn~=pawn and not state.interacting then update_view(controller,pawn) end
        local explore=cfg.enabled and cfg.player_view and stable_body.ready and not stable_body.context_active
            and not (state.menu_active or state.ui_blocked or dialogue_input.active or wheel.open or state.melee_drawn
                or state.magic_ready or state.bow_active or state.crossbow_active or state.interacting or state.native_interaction_pawn==pawn)
        local gaze_ok,gaze_error=pcall(pickup.gaze.update,pickup.gaze,pawn,controller,stable_body.tracker,
            sampled_base,snapshot,explore,dt)
        if not gaze_ok then
            pickup.gaze:failed()
            if pickup.gaze_error~=tostring(gaze_error) then
                pickup.gaze_error=tostring(gaze_error)
                pcall(json.dump_file,'gothic_vr_gaze_error.json',{version='0.3.297',error=pickup.gaze_error},0)
            end
        end
        if explore and gaze_ok then
            local label_ok,label_error=pcall(pickup.target_label.tick,pawn,controller,pickup.runtime,pickup.gaze,dt)
            if not label_ok then
                pickup.target_label.clear(true,false)
                if pickup.target_label.error~=tostring(label_error) then
                    pickup.target_label.error=tostring(label_error)
                    pcall(json.dump_file,'gothic_vr_target_label_error.json',{error=tostring(label_error)},0)
                end
            end
        elseif pickup.target_label.target then pickup.target_label.clear(true,false) end
        update_dialogue()
        if mark then mark('view_dialogue') end
        state.message=cfg.enabled and 'Камера от первого лица включена' or 'Диагностика: камера выключена'
        if state.magic_holding and state.magic_native_status then state.message=state.message..'; '..state.magic_native_status end
        -- These three reads feed the advanced settings' swing counters only.
        -- The bow and contact solvers sample their own input on the gameplay path.
        local measure_hands=state.advanced_ui or state.verbose_diagnostics
        local head=measure_hands and pose('h')
        local left=measure_hands and pose('l')
        local right=measure_hands and pose('r')
        if head and left and right then
            -- Скорость относительно головы: перемещение игрока не считается взмахом.
            local relative=Core.relative(right,head)
            state.right=Core.speed(relative,previous,dt)
            previous=relative
            state.left=Core.distance(left,head)
            state.draw=math.max(0,math.min(1,(Core.distance(left,right)-0.12)/0.58))
            cooldown=math.max(0,cooldown-dt)
            if state.right>=cfg.threshold and cooldown==0 then
                state.swings=state.swings+1;cooldown=0.4
            end
        else
            previous=nil;state.right=0;state.draw=0
        end
        if report_requested then report_requested=false;report(pawn,controller) end
        save_rig_diagnostic()
        if pickup.hero_model and cfg.enabled then
            local checked,err=pcall(pickup.hero_model.tick,dt)
            if not checked and pickup.hero_model_error~=tostring(err) then
                pickup.hero_model_error=tostring(err)
                if json then pcall(json.dump_file,'gothic_vr_hero_error.json',{error=tostring(err)},0) end
            end
        end
        if rig.grip_display and (not rig.support_hold or not pickup.support_ready()) then pickup.restore_grip_display() end
        if mark then
            mark('tracking_diagnostics')
            phases.total=(phase_time-phase_start)*1000
            recorder(phases)
        end
    end,error_trace)
    if not ok then fault(err) end
end)

-- Меняем базовый вид ДО применения UEVR-трекинга и смещения каждого глаза.
-- В render callback передаются только числа, обращения к UObject здесь нет.
-- EARLY: базовая камера должна быть перенесена до вычисления UObjectHook attachments.
cb.on_early_calculate_stereo_view_offset(function(_,_,_,position,rotation)
    local view=snapshot
    if not cfg.enabled or not view then
        if menu_pointer.placement.owned then menu_pointer.placement.release_heading() end
        return
    end
    rendered_base={x=view.x,y=view.y,z=view.z,yaw=view.yaw}
    position.x,position.y,position.z=view.x,view.y,view.z
    rotation.Pitch,rotation.Yaw,rotation.Roll=0,view.yaw+(menu_pointer.placement.camera_yaw or 0),0
end)

-- Read only the final stereo positions. The native water effect remains on the game tick.
if cb.on_post_calculate_stereo_view_offset then
    cb.on_post_calculate_stereo_view_offset(function(_,_,_,position)
        local water=pickup.water
        if not water or not rendered_base or not cfg.enabled or not state.hmd_active then return end
        local dz=position.z-rendered_base.z
        if dz~=dz or math.abs(dz)>200 then return end
        if water.stereo_tick~=state.ticks then
            water.stereo_tick=state.ticks;water.stereo_min=dz;water.stereo_max=dz
        else
            water.stereo_min=math.min(water.stereo_min,dz);water.stereo_max=math.max(water.stereo_max,dz)
        end
    end)
end

-- One-click known-working configuration. Numeric calibration stays untouched.
local working_vr_flags={enabled=true,hide_body=true,player_view=true,show_body=true,
    stable_body=true,vr_walk=true,smooth_turn=true,
    clone_test=true,clone_poseable=true,clone_follow=true,clone_pose=true,
    align_wrist=true,full_size=true,hand_only=true,right_hand=true,live_pose=true,lock_grip=true,
    arm_preview=true,arm_model=true,right_arm_preview=true,right_arm_model=true,
    weapon=true,blade_contact=true,hands=false,real_hands=false,wrist_test=false,weapon_left=false}
local function working_vr_enabled()
    if not pickup.climb_enabled or not direct_trial.enabled or not direct_trial.series or not direct_trial.ordinary then return false end
    for key,value in pairs(working_vr_flags) do if cfg[key]~=value then return false end end
    return true
end
-- Optional independent optimizer reads this; no hard dependency or loading-order requirement.
_G.GothicVR_optimizer_vr_enabled=function() return cfg.enabled==true end
_G.GothicVR_performance_context=function()
    if state.loading then return 'loading' end
    if not state.hmd_active then return 'hmd_inactive' end
    if state.menu_active or dialogue_input.active or wheel.open then return 'menu' end
    return 'hmd_gameplay'
end
function pickup.hero_components()
    if state.loading or state.death_hidden or not live(state.session_world) or not live(state.session_pawn) then return end
    local pawn=uevr.api:get_local_pawn(0)
    if pawn~=state.session_pawn or not live(stable_body.source) then return end
    local level=pawn:get_outer()
    if not live(level) or level:get_outer()~=state.session_world then return end
    local function owned(c) return live(c) and rig.owned[c] and c or nil end
    return {pawn=pawn,world=state.session_world,asset=stable_body.source.SkeletalMesh,source=stable_body.source,
        body=owned(stable_body.obj),left_hand=owned(rig.clone),right_hand=owned(rig.right_driver and rig.right_driver.obj),
        left_sleeve=owned(arm_preview.model),right_sleeve=owned(right_arm_preview.model),head_shadow=owned(stable_body.shadow_head)}
end
do
    local loaded,sections=pcall(require,'gothic_hero_sections')
    pickup.hero_model=require('gothic_hero_model').new(pickup.hero_components,function()
        if not cfg.enabled or not stable_body.ready or state.death_hidden then return 'waiting' end
        if uevr.params.functions.is_drawing_ui() then return 'menu' end
        if not (live(rig.clone) and rig.right_driver and live(rig.right_driver.obj)
            and live(arm_preview.model) and live(right_arm_preview.model)) then return 'waiting' end
        return _G.GothicVR_performance_context()
    end,function()
        if not live(stable_body.tracker) then return end
        local p=stable_body.tracker:K2_GetComponentLocation()
        local r=stable_body.tracker:K2_GetComponentRotation()
        return {x=p.X,y=p.Y,z=p.Z,yaw=r.Yaw,pitch=r.Pitch}
    end,loaded and sections or nil,require('gothic_hero_material_trial').new())
    _G.GothicVR_hero_bench_adapter=pickup.hero_model
end
local function set_working_vr(value)
    pickup.climb_enabled=value
    if not value then pcall(pickup.end_climb) end
    if value then
        for key,setting in pairs(working_vr_flags) do cfg[key]=setting end
        cfg.attack_on_contact=false
        direct_trial.enabled=true;direct_trial.series=true;direct_trial.ordinary=true;direct_trial.armed=false
        direct_trial.fault=nil
        direct_trial.status='Обычные NPC: прямые удары включены'
        rig.blocked=false
    else
        for _,key in ipairs({'enabled','stable_body','vr_walk','smooth_turn','clone_test','right_hand',
            'arm_preview','arm_model','right_arm_preview','right_arm_model','weapon','blade_contact','hands','real_hands'}) do cfg[key]=false end
        cfg.attack_on_contact=false
        direct_trial.enabled=false;direct_trial.armed=false;direct_trial.series=false
        direct_trial.status='Прямой урон: тест выключен'
    end
    state.refresh_body=true
    walk_input.x=0;walk_input.y=0;walk_input.age=1
    smooth_turn.yaw=nil;smooth_turn.axis=0;smooth_turn.age=1
end

cfg.public_show_fps=wheel.perf.enabled
package.loaded['gothic_vr_settings']=nil
pickup.vr_controls=require('gothic_vr_settings').new(cfg,wheel.perf,function()return _G.GothicVR_graphics_profiles end,
    function()if pickup.player_settings then pickup.player_settings(true) end end,
    function()if state.runtime_ready and state.hmd_active then vr.recenter_view() end end,
    function()state.refresh_body=true end,
    function()
        if not stable_body.head_offset or not stable_body.capsule_half or not stable_body.calibration_height then return end
        local base=stable_body.head_offset.z-stable_body.calibration_height+stable_body.capsule_half
        if base>=80 and base<=230 then return base end
    end)
package.loaded['gothic_pause_vr']=nil
menu_pointer.vr_settings=require('gothic_pause_vr').new(uevr.api,live,function()return pickup.vr_controls end)

cb.on_draw_ui(function()

    if not font_attempted then
        font_attempted=true
        local ok,result=pcall(imgui.load_font,'gothicvr-arial.ttf',20,{0x20,0xFF,0x400,0x52F,0})
        if ok then font=result end
    end
    if font then imgui.push_font(font) end
    pickup.vr_controls.draw(font~=nil and font~=false,state.runtime_ready and state.hmd_active)
    imgui.text('GothicVR — прототип 0.3.359')
    local compact_changed,compact_value=false,false -- Shared arms suspended after locomotion seam regression
    cfg.compact_arms=false
    imgui.text('Руки: отдельные модели — стабильный режим')

    local preset_changed,preset_value=imgui.checkbox('Рабочий VR: тело, руки, оружие, лазание и урон',working_vr_enabled())
    if preset_changed then set_working_vr(preset_value) end
    imgui.text('Включает камеру, ходьбу, поворот, контакты клинка и лазание.')
    if imgui.button('Дополнительные настройки и диагностика') then state.advanced_ui=not state.advanced_ui end
    if not state.advanced_ui then
        if font then imgui.pop_font() end
        return
    end
    if pickup.torch_shadows.draw then pcall(pickup.torch_shadows.draw) end
    local log_changed,log_value=imgui.checkbox('Подробные периодические отчёты (для диагностики)',state.verbose_diagnostics==true)
    if log_changed then state.verbose_diagnostics=log_value end
    local pointer_changed,pointer_value=imgui.checkbox('Меню: луч правой руки и курок = ЛКМ',menu_pointer.enabled)
    if pointer_changed then menu_pointer.enabled=pointer_value;if not pointer_value then pcall(menu_pointer.stop,menu_pointer.blocking) end end
    local climb_changed,climb_value=imgui.checkbox('Лазание: хват свободной рукой за поверхность',pickup.climb_enabled)
    if climb_changed then pickup.climb_enabled=climb_value;if not climb_value then pcall(pickup.end_climb) end end
    if state.climbing then imgui.text('Лазание: держим поверхность') end
    local walk_changed,walk_value=imgui.checkbox('Тест: левый стик — ходьба, стрейф и назад',cfg.vr_walk)
    if walk_changed then cfg.vr_walk=walk_value;walk_input.x=0;walk_input.y=0;walk_input.age=1 end
    imgui.text(walk_input.status)

    local turn_changed,turn_value=imgui.checkbox('Плавный поворот правым стиком 360',cfg.smooth_turn)
    if turn_changed then cfg.smooth_turn=turn_value;smooth_turn.yaw=nil;smooth_turn.axis=0;smooth_turn.age=1 end
    local limit_changed,limit_value=imgui.slider_float('Порог доворота корпуса, градусы',cfg.body_turn_limit,35,85)
    if limit_changed then cfg.body_turn_limit=limit_value end

    local body_changed,body_value=imgui.checkbox('Тест: тело под шлемом, стабильный корпус',cfg.stable_body)
    if body_changed then cfg.stable_body=body_value;state.refresh_body=true end
    imgui.text(stable_body.status)

    local arm_changed,arm_value=imgui.checkbox('Тест: плечо и локоть левой руки',cfg.arm_preview)
    if arm_changed then cfg.arm_preview=arm_value end
    local model_changed,model_value=imgui.checkbox('Тест: видимое плечо и предплечье слева',cfg.arm_model)
    if model_changed then cfg.arm_model=model_value;if model_value then cfg.arm_preview=true end end
    imgui.text(arm_preview.status)
    local right_model_changed,right_model_value=imgui.checkbox('Тест: видимое плечо и предплечье справа',cfg.right_arm_model)
    if right_model_changed then cfg.right_arm_model=right_model_value;cfg.right_arm_preview=right_model_value end
    imgui.text(right_arm_preview.status)

    if imgui.button('Точечная проверка API урона') then damage_api_probe.pending=true end
    imgui.text(damage_api_probe.status)
    if imgui.button('Проверить данные удара без урона') then damage_prepare.pending=true end
    imgui.text(damage_prepare.status)
    if imgui.button('Тест: один прямой удар по тренировочному NPC') then
        direct_trial.enabled=true;direct_trial.armed=true;direct_trial.series=false;direct_trial.ordinary=false;direct_trial.fault=nil;direct_trial.count=0;cfg.attack_on_contact=false
        direct_trial.status='Ожидание одного взмаха по тренировочному NPC'
    end
    if imgui.button('Тест: серия прямых ударов по тренировочному NPC') then
        direct_trial.enabled=true;direct_trial.armed=false;direct_trial.series=true;direct_trial.ordinary=false;direct_trial.fault=nil;direct_trial.count=0;cfg.attack_on_contact=false
        direct_trial.status='Серия включена: один удар по цели за взмах'
    end
    if imgui.button('Тест: прямые удары по обычным NPC') then
        direct_trial.enabled=true;direct_trial.armed=false;direct_trial.series=true;direct_trial.ordinary=true
        direct_trial.fault=nil;direct_trial.count=0;cfg.attack_on_contact=false
        direct_trial.status='Обычные NPC: прямые удары включены'
    end
    if direct_trial.enabled and direct_trial.ordinary then imgui.text('Режим обычных NPC: попадания наносят реальный игровой урон.') end
    if imgui.button('Выключить тест прямого урона') then direct_trial.enabled=false;direct_trial.armed=false;direct_trial.status='Прямой урон: тест выключен' end
    imgui.text(direct_trial.status)

    if imgui.button('Создать тренировочного NPC перед героем') then
        training.pending='create'
    end
    if imgui.button('Проверить устойчивость NPC без изменений') then training.pending='inspect_reactions' end
    if imgui.button('Включить реакции тренировочного NPC на удары') then training.pending='reactions' end
    if imgui.button('Удалить тренировочного NPC') then
        training.pending='remove'
    end
    imgui.text(training.status)

    imgui.text(state.api_probe or 'Ожидание чтения методов скелета')
    imgui.text(string.format('Обновлений: %d; VR готов: %s; шлем активен: %s',
        state.ticks or 0,tostring(state.runtime_ready),tostring(state.hmd_active)))
    imgui.text('Ошибка камеры: data/gothic_vr_camera_error.json')
    imgui.text('Сборка игры: Build102_CL175960. Испытания в игре ещё не выполнены.')
    local changed,value=imgui.checkbox('Вид от первого лица (экспериментальный)',cfg.enabled)
    if changed then cfg.enabled=value end
    changed,value=imgui.checkbox('Скрывать модель героя в собственном виде',cfg.hide_body)
    if changed then cfg.hide_body=value;mesh_scan_time=0 end
    changed,value=imgui.checkbox('Показывать тело, скрывать только голову',cfg.show_body)
    if changed then
        -- UObject меняются в игровом тике, а не в UI callback.
        cfg.show_body=value;state.refresh_body=true
    end
    imgui.text('Временно скрывается вся модель, включая обычные руки и броню.')
    changed,value=imgui.slider_float('Высота камеры: поправка вверх, см',cfg.height,-150,200)
    if changed then cfg.height=value end
    if imgui.button('Поднять камеру на 10 см') then cfg.height=math.min(200,cfg.height+10) end
    if imgui.button('Опустить камеру на 10 см') then cfg.height=math.max(-150,cfg.height-10) end
    imgui.text('Высота камеры регулируется здесь; центрирование VR меняет отсчёт шлема.')
    imgui.text(string.format('Высота глаз от игры: %.1f см; поправка: %+.1f см',state.eye or 0,cfg.height))
    changed,value=imgui.slider_float('Смещение камеры вперёд, см',cfg.forward,-20,35)
    if changed then cfg.forward=value end
    changed,value=imgui.slider_float('Порог взмаха, м/с',cfg.threshold,0.5,4)
    if changed then cfg.threshold=value end
    imgui.text(state.message)
    changed,value=imgui.checkbox('Источник обзора — герой',cfg.player_view)
    if changed then cfg.player_view=value end
    if imgui.button('Проверить отключение прозрачности NPC (во время диалога)') then
        dialogue_scan={index=0,total=uevr.types.FUObjectArray.get():get_object_count(),found=0}
        dialogue_status='Идёт поиск диалоговой камеры...'
    end
    if imgui.button('Вернуть эффекты диалоговой камеры') then
        restore_dialogue();dialogue_scan=nil;dialogue_status='Эффекты камеры восстановлены'
    end
    imgui.text(dialogue_status)
    imgui.text(dialogue_input.status)
    if pickup.status then imgui.text(pickup.status) end

    imgui.text(string.format('Скорость правой руки: %.2f м/с; взмахов: %d',state.right,state.swings))
    imgui.text(string.format('Расстояние между руками: условное натяжение %.0f%%',state.draw*100))
    imgui.text('Это диагностика жестов: урон и выстрелы пока не подключены.')
    changed,value=imgui.checkbox('Проверочные кисти на контроллерах',cfg.hands)
    if changed then cfg.hands=value;rig.blocked=false end
    imgui.text('Poseable-кисти временно отключены из-за повторяемого нативного вылета.')
    changed,value=imgui.checkbox('Тест: обычная копия скелета без VR-привязки',cfg.clone_test)
    if changed then cfg.clone_test=value;rig.blocked=false end
    changed,value=imgui.checkbox('Тестовая копия: Poseable без обработки костей',cfg.clone_poseable)
    if changed then cfg.clone_poseable=value;rig.blocked=false end
    changed,value=imgui.checkbox('Тестовая копия: следовать за левой рукой (масштаб 25%)',cfg.clone_follow)
    if changed then cfg.clone_follow=value;rig.blocked=false end
    changed,value=imgui.checkbox('Тест: скопировать позу на движущуюся фигурку',cfg.clone_pose)
    if changed then cfg.clone_pose=value;rig.blocked=false end
    changed,value=imgui.checkbox('Тест: увеличить левую кисть фигурки',cfg.wrist_test)
    if changed then cfg.wrist_test=value;rig.blocked=false end
    changed,value=imgui.checkbox('Тест: совместить левое запястье с контроллером',cfg.align_wrist)
    if changed then cfg.align_wrist=value;rig.blocked=false end
    changed,value=imgui.checkbox('Тест: масштаб героя 1:1 при совмещении запястья',cfg.full_size)
    if changed then cfg.full_size=value;rig.blocked=false end
    changed,value=imgui.checkbox('Тест: оставить только левую кисть 1:1',cfg.hand_only)
    if changed then cfg.hand_only=value;rig.blocked=false end
    if cfg.hand_only then
        changed,value=imgui.checkbox('Правая кисть 1:1',cfg.right_hand)
        if changed then cfg.right_hand=value;rig.blocked=false end
        if cfg.right_hand then
            for _,axis in ipairs({{'rhx','Правая кисть X'},{'rhy','Правая кисть Y'},{'rhz','Правая кисть Z'}}) do
                changed,value=imgui.slider_float(axis[2],cfg[axis[1]],-180,180)
                if changed then cfg[axis[1]]=value end
            end
        end
        changed,value=imgui.checkbox('Обновлять позу кистей каждый кадр',cfg.live_pose)
        if changed then cfg.live_pose=value end
        changed,value=imgui.checkbox('Фиксировать угол кистей при смене стойки',cfg.lock_grip)
        if changed then
            rig.neutral_grips=nil
            cfg.lock_grip=value
            if rig.hand_driver then rig.hand_driver.grip=nil end
            if rig.right_driver then rig.right_driver.grip=nil end
        end
        for _,axis in ipairs({{'hx','Наклон кисти X'},{'hy','Разворот кисти Y'},{'hz','Поворот ладони Z'}}) do
            changed,value=imgui.slider_float(axis[2],cfg[axis[1]],-180,180)
            if changed then cfg[axis[1]]=value end
        end
    end
    changed,value=imgui.checkbox('Визуальная привязка предмета к VR-руке',cfg.weapon)
    if changed then cfg.weapon=value;rig.weapon_error=nil;rig.blocked=false end
    if imgui.button('Тест: удар через XInput через 3 секунды') then
        attack_trial.pawn=uevr.api:get_local_pawn(0)
        attack_trial.delay=3;attack_trial.status='Закрой меню; тест через 3 секунды'
    end
    if attack_trial.status~='' then imgui.text(attack_trial.status) end
    if imgui.button('Записать кнопки и стики атаки (9 секунд)') then
        quest_capture={phase='armed',elapsed=0,next_save=1,polls=0,events={},last={}}
        if not cb.on_xinput_get_state then quest_capture.error='Нет callback XInput' end
        save_quest_capture()
    end
    if quest_capture then imgui.text('Запись B: '..quest_capture.phase) end
    if imgui.button('Записать обычную кнопку атаки (8 секунд)') then
        attack_probe={remaining=8,status='Идёт запись кнопки атаки',report={version='0.3.297',loaded={},active={}}}
        write_attack_sample('started')
    end
    if attack_probe.status~='' then imgui.text(attack_probe.status) end
    changed,value=imgui.checkbox('Проверять касание клинка',cfg.blade_contact)
    if changed then
        cfg.blade_contact=value;cfg.attack_on_contact=false;contact.last_attack_swing=nil
        contact.error=nil;contact.profile_error=nil;contact.target=nil;contact.target_kind=nil;contact.active=false;contact.count=0;contact.hits=0;contact.events={};contact.directions={};contact.motion=nil;contact.dirty=true;contact.swing={};contact.previous=nil;contact.hand_motion=nil
    end
    if cfg.blade_contact then
        imgui.text(contact.status)
        changed,value=imgui.slider_float('Минимальная скорость руки, м/с',cfg.swing_min_speed,0.6,3.0)
        if changed then cfg.swing_min_speed=value;contact.swing.candidate=nil end
        if imgui.button('Записать траекторию одного удара (8 секунд)') then
            trajectory_capture={elapsed=0,samples={},status='Подготовка: 3 с'}
        end
        if trajectory_capture then imgui.text(trajectory_capture.status) end
        if contact.motion then imgui.text('Последний взмах: '..contact.motion.row.direction) end
        changed,value=imgui.checkbox('Штатная атака при взмахе по персонажу',cfg.attack_on_contact)
        if changed then cfg.attack_on_contact=value end
    end
    changed,value=imgui.checkbox('Показать две точки клинка',cfg.blade_markers)
    if changed then cfg.blade_markers=value;rig.weapon_error=nil end
    if cfg.blade_markers then
        changed,value=imgui.slider_float('Начало лезвия, см',cfg.blade_base,0,40)
        if changed then cfg.blade_base=value end
        changed,value=imgui.slider_float('Острие, см',cfg.blade_tip,40,130)
        if changed then cfg.blade_tip=value end
    end
    changed,value=imgui.checkbox('Предмет в левой руке',cfg.weapon_left)
    if changed then cfg.weapon_left=value end
    for _,entry in ipairs({{'wx','Сдвиг предмета X',-50,50},{'wy','Сдвиг предмета Y',-50,50},
        {'wz','Сдвиг предмета Z',-50,50},{'rx','Поворот предмета X, град.',-180,180},
        {'ry','Поворот предмета Y, град.',-180,180},{'rz','Поворот предмета Z, град.',-180,180}}) do
        changed,value=imgui.slider_float(entry[2],cfg[entry[1]],entry[3],entry[4])
        if changed then cfg[entry[1]]=value end
    end
    if imgui.button('Повторить создание VR-объектов') then rig.blocked=false end
    imgui.text(rig.status)
    imgui.text(state.diagnostic or 'Ожидание снимка VR-объектов')
    imgui.text('Подробная ошибка VR: data/gothic_vr_error.json')
    imgui.text('Настоящие кисти пока без IK локтей и анимации пальцев.')
    imgui.text('Кисти — проверочные прямоугольники, без пальцев и скелета. Коллизии копии выключены.')
    imgui.text('Сдвиги заданы в локальных осях UEVR; калибровка пока не сохраняется.')
    if imgui.button('Записать классы игрока и компонентов в журнал UEVR') then report_requested=true end
    if imgui.button('Центрировать VR-вид') then vr.recenter_view() end
    if not font then imgui.text('Шрифт Arial не загружен; проверьте отображение кириллицы.') end
    if font then imgui.pop_font() end
    pcall(pickup.player_settings,true)
end)

pickup.settings_file='gothic_vr_player_settings.json'
pickup.settings_keys={'public_show_fps','enabled','distant_fires','hide_body','player_view','show_body','vr_walk','smooth_turn','stable_body','arm_preview','arm_model','right_arm_preview','right_arm_model','hands','real_hands','clone_test','clone_poseable','clone_follow','clone_pose','align_wrist','full_size','hand_only','right_hand','live_pose','lock_grip','weapon','weapon_left','blade_contact','hx','hy','hz','rhx','rhy','rhz','wx','wy','wz','rx','ry','rz','height','forward','body_turn_limit','blade_base','blade_tip','swing_min_speed'}
function pickup.player_settings(write)
    if not json then return end
    if write then
        local data={version=1,climb=pickup.climb_enabled==true,
            ordinary=direct_trial.enabled==true and direct_trial.series==true and direct_trial.ordinary==true}
        local signature={tostring(data.climb),tostring(data.ordinary)}
        for _,key in ipairs(pickup.settings_keys) do
            data[key]=cfg[key];signature[#signature+1]=tostring(cfg[key])
        end
        local current=table.concat(signature,'|')
        if current~=pickup.settings_signature and json.dump_file(pickup.settings_file,data,0)~=false then
            pickup.settings_signature=current
        end
    else
        local data=json.load_file(pickup.settings_file)
        if type(data)~='table' or data.version~=1 then return end
        for _,key in ipairs(pickup.settings_keys) do
            local v=data[key]
            if type(v)==type(cfg[key]) and (type(v)=='boolean' or (type(v)=='number' and math.abs(v)<=1000)) then cfg[key]=v end
        end
        pickup.climb_enabled=data.climb==true
        if cfg.enabled and data.ordinary==true then
            direct_trial.enabled=true;direct_trial.series=true;direct_trial.ordinary=true;direct_trial.armed=false
        end
    end
end
pcall(pickup.player_settings,false)
wheel.perf.enabled=cfg.public_show_fps

cb.on_script_reset(function()
    if menu_pointer.vr_settings then pcall(menu_pointer.vr_settings.close) end
    if rig.grip_display then pcall(pickup.restore_grip_display) end
    if state.cinema then Core.end_cinema('scripts-reset') end
    if menu_pointer.conversation then pcall(menu_pointer.conversation.restore_shots) end
    if state.loading then menu_pointer.placement.clear_surface(false) end
    if menu_pointer.quick_icons then pcall(menu_pointer.quick_icons,nil,0,state.loading) end
    if menu_pointer.conversation then menu_pointer.conversation.close() end
    if state.station_session then Core.stop_station_tools(state.loading) end
    if pickup.dialogue_voice then pickup.dialogue_voice:leave(not state.loading and state.session_pawn or nil) end
    pickup.target_label.clear(not state.loading,true)
    if not state.loading then pcall(menu_pointer.center_answers,false) end
    menu_pointer.placement.close();pcall(menu_pointer.restore_overlay)
    menu_pointer.placement.clear_hud(not state.loading)
    pickup.gaze:clear(not state.loading)
    if pickup.lute_audio then pickup.lute_audio.reset_mix() end
    if pickup.hero_model then pcall(pickup.hero_model.restore) end
    pcall(pickup.player_settings,true)
    if state.loading then return end
    pcall(function()
        if pickup.l.lute then pickup.lute_audience(pickup.runtime_pawn,pickup.l.lute,false,0) end
        local aim=pickup.magic_aim or pickup.bow.aim
        if aim and aim.last_aim then
            local pawn=uevr.api:get_local_pawn(0)
            local controller=uevr.api:get_player_controller(0)
            if live(pawn) and live(controller) then pickup.release_aim_heading(aim,pawn,controller) end
        end
    end)
    if live(pickup.runtime) then pickup.runtime:K2_DestroyActor();pickup.runtime=nil end
    pcall(function() pickup.inventory_bridge():SetVRMagicPose(nil,engine_vec(0,0,0),engine_vec(0,0,0)) end); pcall(pickup.end_bow); pcall(menu_pointer.dialogue_center,false);pcall(menu_pointer.stop);pcall(wheel.close);pcall(pickup.reset);pcall(restore_walk); rendered_base=nil;sampled_base=nil; pcall(clear_stable_body); pcall(clear_arm_preview);pcall(clear_right_arm_preview); if live(training.actor) then pcall(remove_training) end;release_attack_key();pcall(clear_rig);pcall(restore_view);restore_dialogue();restore_meshes();cfg.enabled=false;snapshot=nil;previous=nil end)
print('[GothicVR] Прототип загружен. Включите камеру вручную в меню UEVR (Insert).')
return Core











