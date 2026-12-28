local H = require("../src/shared/Hud")
local C = require("../src/shared/Config")
local P = require("../src/shared/Placement")
local d = { wood = 0, residents = {}, trees = table.create(#C.Trees, 0), tents = {} }
local pos = { 0, 14 }
assert(H.focus(C, P, d, pos) == "book")
d.residents = { { id = "x" } }
assert(H.focus(C, P, d, pos) == "card")
assert(H.focus(C, P, d, { 0, 6 }) == "book")
d.residents[1].job = { tree = 2 }
assert(not H.canWork(d, "x"))
for _, v in H.orderedTrees(C, P, d, pos) do
    assert(v.i ~= 2)
end
d.residents[1].job = nil
d.wood = C.TentCost
assert(H.focus(C, P, d, pos) == "place")
local samples = {
    { 300, 530 },
    { 320, 510 },
    { 360, 688 },
    { 393, 764 },
    { 412, 800 },
    { 480, 261 },
    { 580, 285 },
    {
        712,
        314,
    },
    {
        852,
        357,
    },
    {
        1280,
        660,
    },
}
for _, xy in samples do
    local w, h = table.unpack(xy)
    local l = H.layout(w, h, 5)
    assert(l.sheetW < w and l.sheetH < h and l.sheetH >= 162)
    assert(l.controlW >= 64 and l.controlW * 4 + 18 <= l.rowW and l.rowW <= w)
    assert(h - l.actionY - 52 >= 76 and l.panelW < w and l.bottomW < w)
end
print("PASS: 10 safe-area sizes, input focus, free tree selection")

local function bearing(a, b, d, x, z)
    return H.bearing(C, { x or 0, z or 0 }, 0, -1, a, b) == d
end
assert(
    bearing(0, -10, "Прямо")
        and bearing(18, 0, "Правее")
        and bearing(-9, 0, "Левее")
        and bearing(0, 11, "Назад")
)
assert(bearing(3, 1, "На месте"))
for _, z in C.BridgeZ do
    for _, s in { -1, 1 } do
        for dx = -18, 3 do
            local direction, _, bridge = H.bearing(C, { 34 + s * dx, z }, s, 0, 34 + 26 * s, z)
            assert(direction == "Прямо" and bridge)
        end
        local _, _, bridge = H.bearing(C, { 34 + s * 8, z }, s, 0, 34 + 26 * s, z)
        assert(not bridge)
    end
end
print("PASS: relative route directions, approach, both directions on three bridges and arrival")
