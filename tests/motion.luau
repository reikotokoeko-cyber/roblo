local A = require("../src/shared/Animate")
for _, hz in { 15, 30, 60, 120 } do
    local s = A.new(2)
    for _ = 1, hz do
        A.motion(s, "dance", 1 / hz, 0, 4.8)
    end
    assert(s.dance > 0.99 and s.stride == 0 and s.holding == 0)
    for _ = 1, hz do
        A.motion(s, "carry", 1 / hz, 8 / hz, 4.8)
    end
    assert(s.dance < 0.01 and s.stride > 0.99 and s.holding > 0.99)
end
print("PASS: interruptible celebration to loaded walk at 15/30/60/120 Hz")
local function run(hz)
    local s = A.new(0)
    for i = 1, hz do
        A.motion(s, "walk", 1 / hz, 8 / hz, 5)
    end
    assert(s.stride > 0.99)
    local phase = s.gait
    for i = 1, hz do
        A.motion(s, "walk", 1 / hz, 0, 5)
    end
    assert(s.stride < 0.001 and s.gait == phase)
    for i = 1, hz do
        A.motion(s, "chop", 1 / hz, 0, 5)
    end
    assert(s.work > 0.99 and s.tool > 0.99)
    A.motion(s, "carry", 1 / hz, 0.1, 5)
    assert(s.holding > 0 and s.holding < 1 and s.work > 0.35)
    for i = 1, hz do
        A.motion(s, "carry", 1 / hz, 6 / hz, 5)
    end
    assert(s.holding > 0.99 and s.work < 0.01)
    for i = 1, hz do
        A.motion(s, "deposit", 1 / hz, 0, 5)
    end
    assert(s.unload > 0.99 and s.stride < 0.001)
    for i = 1, hz do
        A.motion(s, "idle", 1 / hz, 0, 5)
    end
    assert(s.unload < 0.001 and s.holding < 0.001)
    for _ = 1, hz do
        A.motion(s, "warm", 1 / hz, 0, 5)
    end
    assert(s.warm > 0.99 and s.work < 0.01 and s.unload < 0.01)
    for _ = 1, hz do
        A.motion(s, "walk", 1 / hz, 6 / hz, 5)
    end
    assert(s.warm < 0.01 and math.abs(s.stride - 6 / 6.25) < 0.001)
    return phase
end
local p = run(60)
for _, hz in { 15, 24, 30, 90, 120 } do
    assert(math.abs(run(hz) - p) < 0.0001)
end
print(
    "PASS: equal distance gait 15–120 Hz, stopped feet, smooth transitions for work, carry, unload and rest"
)

for _, rate in { 15, 30, 60, 90 } do
    for _, action in { "saw", "mix", "gather" } do
        local actor = A.new(0.3)
        for _ = 1, rate do
            A.motion(actor, action, 1 / rate, 0, 4.5)
        end
        assert(actor[action] > 0.99 and actor.work == 0 and actor.holding == 0)
        for _ = 1, rate do
            A.motion(actor, "basket", 1 / rate, 6 / rate, 4.5)
        end
        assert(actor[action] < 0.01 and actor.holding > 0.99)
        for _ = 1, rate do
            A.motion(actor, "shelve", 1 / rate, 0, 4.5)
        end
        assert(actor.stride < 0.01 and actor.unload > 0.99)
    end
end
print("PASS: craft pose transitions at four time steps, carrying, unloading and stopped feet")
