-- All-time Shops: Nook's Cranny and the Able Sisters never close, at any hour.
--
-- FUN_7100fafca8 (is a facility closed: hour < opens or hour >= closes) and 14 other functions read the hours from one
-- table. An entry whose first byte has bit 0 set is never closed; a first byte of 0 also lets the event flags
-- RegulationType2 (open an hour earlier) and RegulationType3 (close an hour later) move its hours.
local acnh = require("@acnh")

assert(game.version == "3.0.3", "the shops' hours are only known for 3.0.3")

local types = acnh.define({
    ShopHours = {
        size = 3,
        fields = { alwaysOpen = "0x0 bit0", opens = "0x1 s8", closes = "0x2 s8" },
        -- the table is main's read-only data, which a view's writes refuse: the game's memcpy (its PLT stub) writes it
        functions = { memcpy = "0x3f04470 void(ShopHours* to, ShopHours* from, u64 size)" },
    },
    ShopHoursTable = { fields = { shops = "0x0 ShopHours[16]" } },
})

local hours = types.ShopHoursTable(game.base + 0x407fb5a)
local SHOPS = { nooksCranny = 0, ableSisters = 5 } -- 8 to 22, 9 to 21
local original = game.keep("original", {}) -- as they were before the first load

local function setAlwaysOpen(shop, on)
    local entry, copy = hours.shops[shop], types.ShopHours.temp()
    types.ShopHours.memcpy(copy, entry, 3)
    copy.alwaysOpen = on -- only bit 0 changes
    types.ShopHours.memcpy(entry, copy, 3)
    assert(entry.alwaysOpen == on, "the shops' hours did not change")
end

for _, shop in SHOPS do
    if original[shop] == nil then
        original[shop] = hours.shops[shop].alwaysOpen
    end
    setAlwaysOpen(shop, true)
end

game.onUnload(function()
    for shop, wasOpen in original do
        setAlwaysOpen(shop, wasOpen)
    end
end)
