-- Compare the independent snapshot from catalog.roblox.com against all IDs used at runtime.
local fs = require("@lune/fs")
local A = require("../src/server/Appearance")
local tableText = fs.readFile("notes/Catalog.md")
local inventory = A.inventory()
local count = 0
local seen = {}
for line in string.gmatch(tableText, "[^\n]+") do
    local kind, id = string.match(line, "^(%d+) | %[(%d+)%]")
    if id then
        local n = assert(tonumber(id))
        assert(string.format("%.0f", n) == id and inventory[n] == tonumber(kind), id)
        assert(line:find("https://www.roblox.com/catalog/" .. id .. "/", 1, true))
        assert(
            line:find(
                "https://catalog.roblox.com/v1/catalog/items/" .. id .. "/details?itemType=Asset",
                1,
                true
            )
        )
        assert(not seen[n], id)
        seen[n] = true
        count += 1
    end
end
for n in inventory do
    assert(seen[n], string.format("missing %.0f", n))
end
assert(count == 70)
print(
    "PASS: 70 typed Roblox catalog records match source including legacy outfits. No fit or permissions inferred."
)
