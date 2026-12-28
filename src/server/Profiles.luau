-- A single atomic envelope per player. A server may write only while owning a valid lease.
local Profiles = {}
function Profiles.memory()
    local entries = {}
    return {
        UpdateAsync = function(_, key, edit)
            local value = edit(entries[key])
            if value ~= nil then
                entries[key] = value
            end
            return value
        end,
    }
end
function Profiles.create(C, M, store, clock, delay, legacy, winter)
    local S = {}
    local function update(key, edit)
        for i = 1, 3 do
            local ok, value = pcall(store.UpdateAsync, store, key, edit)
            if ok then
                if value ~= nil then
                    return value, nil
                end
                return nil, "blocked"
            end
            if i < 3 then
                delay(i)
            end
        end
        return nil, "unavailable"
    end
    local function owns(v, ticket)
        return type(v) == "table" and v.lock == ticket and type(v.expires) == "number" and v.expires > clock()
    end
    function S.open(owner, seed, ticket)
        local key = "glade/" .. tostring(owner)
        -- A different store leaves Moon #7 fully usable as a rollback.
        -- Solstice first tries Winter, then Moon. Neither previous store has a write path.
        local imported = nil
        if legacy or winter then
            local ok, existing = pcall(store.GetAsync, store, key)
            if not ok then
                return nil, "unavailable"
            end
            if not existing then
                local prior = nil
                for _, source in { winter or false, legacy or false } do
                    if source then
                        local loaded, value = pcall(source.GetAsync, source, key)
                        if not loaded then
                            return nil, "unavailable"
                        end
                        if value ~= nil then
                            prior = value
                            break
                        end
                    end
                end
                if prior ~= nil then
                    if
                        type(prior) ~= "table"
                        or type(prior.expires) ~= "number"
                        or (prior.lock and prior.expires > clock())
                    then
                        return nil, "blocked"
                    end
                    imported = M.restore(prior.state, owner)
                    if not imported then
                        return nil, "blocked"
                    end
                end
            end
        end
        local value, why = update(key, function(old)
            local data
            if old == nil then
                data = imported or M.new(owner, seed)
            else
                if type(old) ~= "table" or type(old.expires) ~= "number" then
                    return nil
                end
                if old.lock and old.lock ~= ticket and old.expires > clock() then
                    return nil
                end
                data = M.restore(old.state, owner)
                if not data then
                    return nil
                end
            end
            return { state = data, lock = ticket, expires = clock() + C.LeaseSeconds }
        end)
        if not owns(value, ticket) then
            return nil, why or "blocked"
        end
        return {
            key = key,
            token = ticket,
            data = M.copy(value.state),
            expires = value.expires,
            saved = value.state.revision,
            busy = false,
            closed = false,
        },
            nil
    end
    function S.write(session, release)
        if not session or session.closed or session.busy then
            return false, "busy"
        end
        if session.expires <= clock() or not M.valid(session.data, session.data.owner) then
            return false, "blocked"
        end
        local snapshot = M.copy(session.data)
        session.busy = true
        local value, why = update(session.key, function(old)
            if not owns(old, session.token) then
                return nil
            end
            local before = M.restore(old.state, snapshot.owner)
            if not before or before.revision > snapshot.revision or before.seed ~= snapshot.seed then
                return nil
            end
            if release then
                return { state = snapshot, expires = 0 }
            end
            return { state = snapshot, lock = session.token, expires = clock() + C.LeaseSeconds }
        end)
        session.busy = false
        if not value then
            return false, why
        end
        session.saved = snapshot.revision
        session.expires = value.expires
        session.closed = release == true
        return true, nil
    end
    return S
end
return Profiles
