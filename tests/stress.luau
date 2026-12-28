local testSites = require("./sites")
-- Reproducible property tests for conservation across cancellation, retries and reload.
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
local now = 1
local function clock()
    return now
end
local db = Profiles.memory()
local s = Profiles.create(C, M, db, clock, function() end)
math.randomseed(89912)
local built, verified, interrupts, actions = 0, 0, 0, 0
for person = 1, 400 do
    local function enter(ticket)
        return assert(s.open(person, 103 * person, "ticket" .. person .. "." .. ticket))
    end
    local live = enter(0)
    local ctx = {
        owner = person,
        pos = { 0, 14 },
        atBook = true,
        treeAvailable = function()
            return true
        end,
        ground = function()
            return nil
        end,
    }
    local p = live.data
    local function command(req)
        req.seq = p.seq + 1
        local ok = M.command(p, ctx, req)
        if ok then
            actions += 1
            assert(not M.command(p, ctx, req))
        end
    end
    for i = 1, C.MaxResidents do
        command({ op = "summon" })
    end
    assert(#p.residents == C.MaxResidents)
    command({ op = "summon" })
    assert(#p.residents == C.MaxResidents)
    for j = 1, 60 do
        local r = p.residents[math.random(1, C.MaxResidents)]
        local job = r.job
        if job then
            if math.random(1, 10) == 1 then
                command({ op = "cancel", id = r.id, token = job.token })
                interrupts += 1
            else
                local before = job.step
                local success = math.random(1, 20) > 1
                assert(M.advance(p, r.id, job.token, before, success))
                if before == "frame" and success then
                    built += 1
                end
                if not success then
                    interrupts += 1
                end
                assert(not M.advance(p, r.id, job.token, before, success))
            end
        elseif p.wood >= C.TentCost and #p.tents < C.MaxTents then
            local plot = testSites[math.random(1, #testSites)]
            command({ id = r.id, op = "build", x = plot[1], z = plot[2], turn = math.random(0, 3) })
        else
            command({ id = r.id, op = "log", tree = math.random(1, #C.Trees) })
        end
        assert(M.valid(p, person))
        if j % 5 == 0 then
            local before = p.revision
            assert(s.write(live, true))
            live = enter(j)
            p = live.data
            assert(p.revision == before)
            verified += 1
        end
    end
    assert(s.write(live, true))
end
assert(verified == 4800 and built > 300 and interrupts > 900)
print(
    "PASS: 400 camps / 24000 transitions attempted,",
    actions,
    "orders,",
    verified,
    "rejoins,",
    built,
    "finished,",
    interrupts,
    "cancels/interruptions"
)
local entry
local fault = false
local drops = 0
local store = {
    UpdateAsync = function(_, key, fn)
        if fault then
            drops += 1
            error("simulated connection loss before commit")
        end
        local updated = fn(entry)
        if updated ~= nil then
            entry = updated
        end
        return updated
    end,
}
local ds = Profiles.create(C, M, store, clock, function() end)
local s1 = assert(ds.open(1, 3, "first"))
assert(M.command(s1.data, { owner = 1, pos = { 0, 5 }, atBook = true }, { op = "summon", seq = 1 }))
fault = true
assert(not ds.write(s1, false) and drops == 3 and #entry.state.residents == 0)
fault = false
assert(ds.write(s1, false) and #entry.state.residents == 1)
assert(not ds.open(1, 3, "second"))
now += C.LeaseSeconds + 5
local s2 = assert(ds.open(1, 999, "second"))
assert(not ds.write(s1, true) and s2.data.seed == 3)
assert(ds.write(s2, true))
print("PASS: write retries, save recovery, conflicting login, expired writer")
