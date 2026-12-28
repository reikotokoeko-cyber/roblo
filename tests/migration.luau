-- All data, stores and clocks are isolated local doubles.
local C = require("../src/shared/Config")
local A = require("../src/server/Appearance")
local P = require("../src/shared/Placement")
local M = require("../src/server/Core").create(
    C,
    A,
    P,
    require("../src/shared/Town"),
    require("../src/server/Economy")
)
local Profiles = require("../src/server/Profiles")
local fixture = require("./moon7")
assert(C.Schema == 3 and C.Version == "0.1.3")
assert(
    C.SaveName == "Geroi_Camp_Solstice_03"
        and C.WinterName == "Geroi_Camp_Winter_02"
        and C.LegacyName == "Geroi_Camp_Playtest_01"
        and C.SaveName ~= C.LegacyName
)
local function equal(a, b)
    if type(a) ~= "table" or type(b) ~= "table" then
        return a == b
    end
    for k, v in a do
        if not equal(v, b[k]) then
            return false
        end
    end
    for k in b do
        if a[k] == nil then
            return false
        end
    end
    return true
end
local owner, now = 789, 5000
local function isolated(old)
    local current = nil
    local reads = 0
    local legacy = {
        GetAsync = function(_, key)
            assert(key == "glade/789")
            reads += 1
            return old
        end,
        UpdateAsync = function()
            error("write to Moon")
        end,
    }
    local db = {
        GetAsync = function(_, key)
            assert(key == "glade/789")
            return M.copy(current)
        end,
        UpdateAsync = function(_, key, fn)
            assert(key == "glade/789")
            local draft = fn(M.copy(current))
            local nextValue = fn(M.copy(current)) -- retries may run the callback more than once
            assert(equal(draft, nextValue))
            if nextValue then
                current = M.copy(nextValue)
            end
            return nextValue
        end,
    }
    return Profiles.create(C, M, db, function()
        return now
    end, function() end, legacy),
        function()
            return reads, current
        end
end
for i = 1, 4 do
    for _, action in { "complete", "cancel", "blocked" } do
        local old = fixture(i)
        local S, observe = isolated(old)
        local handle = assert(S.open(owner, 923, "first"))
        local p = handle.data
        assert(p.schema == 3 and p.wood == 4 and p.harvests == 2 and p.tents[1].id == "T6")
        assert(equal(p.residents, old.state.residents) and equal(p.tents, old.state.tents))
        assert(not S.open(owner, 998, "overlap"))
        assert(M.recover(p, now, function()
            return true
        end))
        local iteration = 0
        local function rejoin()
            iteration += 1
            local last = M.copy(p)
            assert(S.write(handle, true))
            assert(not S.write(handle, false))
            handle = assert(S.open(owner, 29, "rejoin" .. iteration))
            p = handle.data
            assert(equal(p, last) and M.valid(p, owner) and not M.recover(p, now, function()
                return true
            end))
            for idx, r in p.residents do
                local prior = old.state.residents[idx]
                assert(
                    r.id == prior.id
                        and r.kind == prior.kind
                        and r.age == prior.age
                        and equal(r.look, prior.look)
                )
            end
            assert(observe() == 1 and equal(old, fixture(i)))
        end
        rejoin()
        local function advance(index, success)
            local r = p.residents[index]
            local j = assert(r.job)
            local step = j.step
            assert(M.advance(p, r.id, j.token, step, success, now))
            local before = M.copy(p)
            assert(not M.advance(p, r.id, j.token, step, success, now))
            assert(equal(p, before))
            rejoin()
        end
        if action == "complete" then
            repeat
                advance(1, true)
                assert(p.wood == 4)
            until not p.residents[1].job
            assert(#p.tents == 1 and p.tents[1].stage == 3)
        elseif action == "cancel" then
            local ctx = { owner = owner, pos = { 0, 14 } }
            local cancel = { op = "cancel", seq = p.seq + 1, id = p.residents[1].id, token = 6 }
            assert(M.command(p, ctx, cancel))
            rejoin()
            assert(not M.command(p, ctx, cancel))
            cancel.seq += 1
            assert(not M.command(p, ctx, cancel))
            assert(p.wood == 8 and #p.tents == 0)
        else
            advance(1, false)
            assert(p.wood == 8 and #p.tents == 0 and #p.orders == 0)
        end
        local wood = p.wood
        assert(not M.advance(p, p.residents[1].id, 6, "frame", true, now))
        advance(2, true)
        assert(p.wood == wood)
        advance(2, true)
        assert(p.wood == wood + 4 and p.harvests == 3 and not p.residents[2].job)
        rejoin()
        assert(S.write(handle, true))
        assert(observe() == 1 and equal(old, fixture(i)))
    end
end
for _, fault in { "overpaid", "unpaid", "missingBuilder", "duplicate", "crossed" } do
    local old = fixture(4)
    local p = old.state
    if fault == "overpaid" then
        p.wood = 0
    elseif fault == "unpaid" then
        p.wood = 8
    elseif fault == "missingBuilder" then
        p.residents[1].job = nil
    elseif fault == "duplicate" then
        table.insert(p.tents, M.copy(p.tents[1]))
    elseif fault == "crossed" then
        p.tents[1].stage = 1
    end
    local S, observe = isolated(old)
    assert(not S.open(owner, 11, "blocked"))
    local _, new = observe()
    assert(new == nil)
end
print(
    "PASS: Moon #7 synthetic partial build at 4 stages x completion/cancellation/obstruction. Simultaneous timber in transit. Rejoin every step. No second debit, refund or delivery. Five invalid profiles blocked."
)
