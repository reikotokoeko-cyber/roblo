local A = require("../src/shared/Animate")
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
