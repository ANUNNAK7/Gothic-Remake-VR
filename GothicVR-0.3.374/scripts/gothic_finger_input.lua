local M = {}
local digits = {'thumb', 'index', 'middle', 'ring', 'pinky'}
local levels = {['1']='unknown',['2']='estimated',['3']='partial',['4']='full'}

function M.new(callbacks, clock)
    local hands = {l = {}, r = {}}
    local function read(hand, data, start, now)
        local flag = data:sub(start, start)
        if flag=='0' then
            -- The runtime explicitly released this hand (focus, loss or reset).
            hand.time=nil
            hand.trigger_time=nil
            hand.trigger_pull=nil
            hand.trigger_touch=nil
            return
        end
        local level = levels[flag]
        if not level then return end
        hand.level = level
        for i, digit in ipairs(digits) do
            local pos = start + 2*i - 1
            hand[digit] = tonumber(data:sub(pos, pos+1), 16) / 255
        end
        hand.time = now
    end
    callbacks.on_lua_event(function(name, data)
        if name=='gothicvr_index_trigger' then
            if type(data)=='string' and data:match('^[012][%da-f][%da-f]$') then
                local flag=data:sub(1,1)
                hands.r.trigger_time=flag~='0' and clock() or nil
                hands.r.trigger_touch=flag=='2'
                hands.r.trigger_pull=tonumber(data:sub(2),16)/255
            end
            return
        end
        if name ~= 'gothicvr_finger_curls' or type(data) ~= 'string' or #data ~= 22
            or data:find('[^0-9a-f]') then return end
        local now = clock()
        read(hands.l, data, 1, now)
        read(hands.r, data, 12, now)
    end)
    return function(side)
        local hand = hands[side]
        if not hand.time then return end
        -- A static pose is refreshed by the plugin at least every 100 ms.
        local now=clock()
        local age = now - hand.time
        if not hand.trigger_time or now-hand.trigger_time>=.24 or now<hand.trigger_time then
            hand.trigger_pull=nil;hand.trigger_touch=nil
        end
        if age >= 0 and age < .24 then
            return hand, math.min(1, (.24-age)/.12)
        end
    end
end
return M
