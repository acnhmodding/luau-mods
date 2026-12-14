-- Save Editor: a NookPhone app that changes the save while you play: your money, pockets, storage, recipes, villagers'
-- friendship and the turnip prices. What it changes is there at once, and saved when the game saves.
local acnh = require("@acnh")
local phone = require("@acnh/phone")
local screen = require("@acnh/screen")
local tables = require("@acnh/tables")
local ui = require("@acnh/ui")
local types = acnh.types

local PAPER, INK = { 247, 241, 216 }, { 118, 105, 85 }
local COLOR = { 237, 154, 33 }

-- The storage's (LStorageBtn, in LBtnListStorage): its picture 128 at 1.2, its count's place and ink
local SHELF, SHELF_COLUMNS, SHELF_ROW, SHELF_ICON = "LStorageBtn", 8, { 198, 190 }, 128 * 1.2
local SHELF_COUNT, SHELF_INK = { 34, -38 }, { 49, 42, 31 }
local SHELF_HIDDEN = { "P_Icon_00", "L_LoadingIcon_00", "N_Equip_00", "N_EfEmpty_00" } -- ours is over it

-- The DIY app's cards (LRecipeBtn, in LRecipeBtnList): N_Btn_00 at 0.85, its picture 256 at 0.7 in N_Icon_00 at y 8
local CARD, CARD_COLUMNS, CARD_ROW, CARD_SCALE = "LRecipeBtn", 5, { 206, 316 }, 0.85
local CARD_ICON, CARD_ICON_UP = 256 * 0.7 * CARD_SCALE, 8 * CARD_SCALE
local CARD_HIDDEN = {
    "N_FavInv_00", "N_DateInv_00", "N_Fav_00", "N_RemakeOK_00", "N_Align_01", "N_Ef_00", "N_CaptureSh_00",
    "P_CaptureSh_00", "L_LoadingIcon_00", "P_Icon_00",
}
-- The pocket menu (PocketMenu), of which only its bag shows: N_Size_01 (y -40, at 1.13) and N_InOut_00 and N_Null_00
-- (120 and -119.4) over N_ModeBag_00, which has the slots
local POCKET = "PocketMenu"
local POCKET_HIDDEN = {
    "N_Bag40_05", "N_Normal20_01", "N_Normal30_00", "N_InOutEtc_00", "N_InOutEtc_01",
    "N_Bag_06", "L_DragBtn_00", "L_ExchangeBtn_00", "N_In_02", "N_Loop_02", "N_InOut_01", "L_ReleasedInsectNum_00",
}
local POCKET_SCALE, POCKET_Y, POCKET_SLOTS = 1.13, -40, 120 - 119.4
-- The bag is drawn by P_Capture_00, with what N_Capture_00 captures (DynamicCaptureUseName, DynamicCaptureOn), as large:
-- under N_Size_00 (as N_Size_01), N_InOutBG_00 at 120, N_Bag_04 at -99.5 (-109.5 for 40, PocketMenu_ModeBag's), it at
-- 212. The largest bag in it, P_Base40_00 (492 high): N_ChgScale_00 at -18 and 1.02, N_40_00 at 18, N_BaseIn_02 at -18,
-- it at 18
local BAG_04_Y = { [20] = -99.5, [30] = -99.5, [40] = -109.5 }
local BAG_MIDDLE = POCKET_Y + POCKET_SCALE * (120 + BAG_04_Y[40] + 212 - 18 + 1.02 * (18 - 18 + 18))
local BAG_HEIGHT = POCKET_SCALE * 1.02 * 492
-- A slot (LPocketBtn), B_Btn_00 70 wide. The pocket menu shows an item's icon in P_Icon_00 and its count in T_Num_00
-- with LPocketBtn_Num (0x30855b4), which shows T_Num_01 too. An empty one is as LPocketBtn_Invalid, its button's invalid
-- look: N_Invalid_00's circle instead of N_Valid_00
local SLOT = 70
-- A text box's SetString (its vtable, 0x4a734b0, at 0x100): the slots' have no control to say it
local TextPane = acnh.define({
    TextPane = { base = "Pane", virtuals = { say = "0x100 void(ptr text, u16 at)" } },
}).TextPane
-- PocketMenu_ModeBag at frames 0, 1, 2: N_ModeBag_00's y, and the slots' lines (L_Btn_00 to 19, then L_BtnBag_00 to 19),
-- at a scale, each at x and y
local X20 = { -400, -312, -223, -134, -45, 45, 134, 223, 312, 400 }
local X30 = { -396, -308, -220.5, -132.5, -44.5, 44.5, 132.5, 220.5, 308, 396 }
local X40 = { -392, -304, -218, -131, -44, 44, 131, 218, 304, 392 }
local X40_BAG = { -392, -304, -218, -131, -44, 44, 131, 218, 305, 392 }
local BAGS = {
    [20] = { y = 10, lines = {
        { 0.95, X20, { 237, 258, 276, 284, 290, 290, 284, 276, 258, 237 } },
        { 0.95, X20, { 133, 154, 171, 180, 185, 185, 180, 171, 154, 133 } },
    } },
    [30] = { y = 30, lines = {
        { 0.93, X30, { 273, 294, 312, 320, 326, 326, 320, 312, 294, 273 } },
        { 0.93, X30, { 179, 200, 217, 226, 231, 231, 226, 217, 200, 179 } },
        { 0.9, X30, { 85, 106, 124, 132, 138, 138, 132, 124, 106, 85 } },
    } },
    [40] = { y = 10, lines = {
        { 0.9, X40, { 302, 324, 343, 351, 357, 357, 351, 343, 324, 302 } },
        { 0.9, X40, { 222, 245, 259, 268, 273, 273, 268, 259, 245, 222 } },
        { 0.9, X40_BAG, { 136, 162, 176, 186, 191, 191, 186, 176, 162, 136 } },
        { 0.9, X40_BAG, { 53, 78, 93, 102, 108, 108, 102, 93, 78, 53 } },
    } },
}

local NOT_LEARNED = 0.35
local FORM = 1100 -- as wide as the bank app's window (1000), with the cursor's room

-- A recipe's card, as LRecipeBtn_BoardColor at the frame of its BoardColorID: the face it shows, and that face's black and
-- white (the animation's values, raw); none for the Nook card's, which has its own
local CARD_FACES = { "DIY", "Cook", "Tapa", "Nook" }
local BOARD = {
    [12] = { "DIY", { 185, 27, 27 }, { 177, 21, 21 } },
    [13] = { "DIY", { 215, 187, 49 }, { 212, 170, 34 } },
    [14] = { "DIY", { 81, 178, 54 }, { 69, 166, 37 } },
    [15] = { "DIY", { 133, 176, 219 }, { 113, 161, 209 } },
    [16] = { "DIY", { 135, 91, 41 }, { 120, 76, 26 } },
    [17] = { "DIY", { 132, 132, 136 }, { 117, 117, 123 } },
    [40] = { "DIY", { 255, 129, 129 }, { 251, 113, 113 } },
    [41] = { "DIY", { 212, 186, 110 }, { 198, 168, 80 } },
    [42] = { "DIY", { 81, 38, 12 }, { 71, 31, 10 } },
    [43] = { "DIY", { 248, 149, 36 }, { 247, 131, 30 } },
    [44] = { "DIY", { 184, 137, 210 }, { 177, 116, 211 } },
    [45] = { "DIY", { 39, 39, 42 }, { 34, 34, 38 } },
    [46] = { "DIY", { 217, 216, 211 }, { 193, 193, 191 } },
    [47] = { "DIY", { 181, 149, 46 }, { 165, 127, 34 } },
    [48] = { "DIY", { 92, 92, 97 }, { 109, 110, 116 } },
    [49] = { "Nook" },
    [50] = { "DIY", { 254, 237, 131 }, { 254, 219, 107 } },
    [51] = { "Tapa", { 132, 132, 136 }, { 117, 117, 123 } },
    [52] = { "Tapa", { 81, 38, 12 }, { 71, 31, 10 } },
    [53] = { "Tapa", { 39, 39, 42 }, { 34, 34, 38 } },
    [54] = { "Tapa", { 181, 149, 46 }, { 165, 127, 34 } },
    [55] = { "Tapa", { 135, 91, 41 }, { 120, 76, 26 } },
    [56] = { "DIY", { 21, 51, 11 }, { 18, 46, 9 } },
    [60] = { "Cook", { 27, 107, 205 }, { 91, 164, 255 } },
    [61] = { "Cook", { 176, 184, 159 }, { 203, 210, 189 } },
    [62] = { "Cook", { 57, 23, 18 }, { 75, 33, 27 } },
    [63] = { "Cook", { 96, 31, 5 }, { 120, 45, 15 } },
    [64] = { "Cook", { 163, 128, 72 }, { 190, 156, 101 } },
    [65] = { "Cook", { 28, 30, 31 }, { 40, 43, 42 } },
    [66] = { "Cook", { 124, 180, 57 }, { 160, 210, 100 } },
    [67] = { "Cook", { 9, 21, 8 }, { 16, 33, 13 } },
    [68] = { "Cook", { 71, 179, 164 }, { 101, 200, 175 } },
    [69] = { "Cook", { 13, 14, 43 }, { 22, 27, 57 } },
    [70] = { "Cook", { 255, 193, 156 }, { 255, 220, 180 } },
    [71] = { "Cook", { 110, 14, 14 }, { 132, 23, 23 } },
    [72] = { "Cook", { 223, 211, 83 }, { 255, 230, 134 } },
    [73] = { "Cook", { 243, 157, 46 }, { 255, 181, 85 } },
    [74] = { "Cook", { 31, 16, 37 }, { 45, 22, 53 } },
    [75] = { "Cook", { 100, 72, 22 }, { 125, 97, 33 } },
    [76] = { "Cook", { 115, 189, 231 }, { 178, 223, 244 } },
    [77] = { "Cook", { 91, 80, 72 }, { 115, 108, 101 } },
}
local NO_ITEM = 0xfffe
local SEARCH_PER_FRAME = 400 -- names asked a frame: all of them take a second


-- ---- items ---------------------------------------------------------------------------------------------------------

local names = {} -- by UniqueID

local function nameOf(id)
    local name = names[id]
    if not name then
        local item = acnh.item(id)
        name = item and item:name() or ""
        names[id] = name
    end
    return name
end

local function hide(names)
    return function(control)
        for _, name in names do
            local pane = control:find(name)
            if pane then
                pane.visible = false
            end
        end
    end
end

-- The menus' background: the dots over paper
local function background(root)
    root:rect({ width = 1920, height = 1080, color = PAPER })
    root:part("LCmnBg")
end

-- As the storage's header (Storage's P_Header_00): 1920 by 290 down from 550, its texture again across, a texel 1/0.97
-- (its transform's scale) from where its pane is, its first 7% (its transform's -0.43) above. Ours, 512 by 512, has
-- purple stripes in its first 300 rows, to a soft wave HEADER_DROP lower than the storage's
local HEADER, HEADER_TEXTURE, TEXEL = { width = 1920, height = 290, top = 550 }, 512, 0.97
local HEADER_DROP = 27 -- how much lower its wave is than the storage's, over the first line's icons
local HEADER_UV = {
    x = 0.5 - HEADER.width / 2 * TEXEL / HEADER_TEXTURE, y = 0.07 * 256 / HEADER_TEXTURE,
    width = HEADER.width * TEXEL / HEADER_TEXTURE, height = HEADER.height * TEXEL / HEADER_TEXTURE,
}

-- A grid as the storage's, of count() slots: icon(index) and count(index) of each, the name of the one the cursor is on
-- below it
local function shelf(body, props)
    local width = SHELF_COLUMNS * SHELF_ROW[1]
    local grid
    grid = body:list({
        width = width, height = props.rows * SHELF_ROW[2], columns = SHELF_COLUMNS, rowHeight = SHELF_ROW[2], gap = 0,
        count = props.count, onPress = props.onPress, around = props.around,
        cell = function(cell, index)
            cell:part(SHELF, { onFrame = hide(SHELF_HIDDEN) })
            cell:image({ width = SHELF_ICON, height = SHELF_ICON, texture = function()
                return props.icon(index())
            end })
            cell:text(function()
                local count = props.number and props.number(index()) or 1
                return if count > 1 then tostring(count) else ""
            end, { x = SHELF_COUNT[1], y = SHELF_COUNT[2], size = 30, color = SHELF_INK, room = 4 })
        end,
    })
    body:text(function()
        local focused = grid.owner.focused
        return focused and focused.of == grid and props.name(focused.index) or ""
    end, { size = 36, color = INK, room = 48 })
    return grid
end

local pictures = {} -- by UniqueID: the item's own (item:picture()), or its icon when it has none

local function pictureOf(id)
    local picture = pictures[id]
    if not picture then
        local item = acnh.item(id)
        picture = item and (if item:picture() ~= "" then item:picture() else item:icon()) or ""
        pictures[id] = picture
    end
    return if picture ~= "" then picture else nil
end

local function isThere(slot)
    return slot ~= nil and not slot:isEmpty()
end

local function put(slot, item)
    slot.UniqueID, slot.SystemParam, slot.AdditionalParam, slot.FreeParam =
        item.UniqueID, item.SystemParam, item.AdditionalParam, item.FreeParam
end

local function empty(slot)
    local none = types.SaveItemName.temp()
    none.UniqueID = NO_ITEM
    put(slot, none)
end

local function countOf(slot)
    local accessor = slot:accessor()
    return if accessor:isStackable() then accessor:quantity() else 1
end

local function setCount(slot, count)
    local accessor = slot:accessor()
    if accessor:isStackable() and accessor:setQuantity(math.clamp(count, 1, accessor:stackLimit())) then
        slot.FreeParam = accessor.item.FreeParam
    end
end

-- The items there are, to pick one of: those with a name, of all of ItemParam or of a search
local picker = { ids = {}, found = nil, search = nil, searched = 0, done = nil }

local function allIds()
    if #picker.ids == 0 then
        for i = 0, #tables.ItemParam - 1 do
            table.insert(picker.ids, tables.ItemParam[i].UniqueID)
        end
    end
    return picker.ids
end

local function shownIds()
    return picker.found or allIds()
end

local pick
pick = screen.new({
    color = COLOR,
    build = function(root)
        background(root)
        local column = root:column({ width = 1660, gap = 16 })
        column:text(function()
            if picker.search and picker.searched < #allIds() then
                return `Looking for "{picker.search}"... {picker.searched * 100 // #allIds()}%`
            end
            return if picker.search then `{#shownIds()} with "{picker.search}"` else "Pick an item"
        end, { size = 40, room = 64 })
        local list = shelf(column, {
            -- 8 lines of 8 cells (2 around) ran the screen's heap out making their animations (0x3b9bd90's new gives
            -- nil, 0x3b9c5d0 reads it); 6 lines are fewer than the 7 of the pockets' grid, which builds
            rows = 4, around = 1,
            count = function()
                return #shownIds()
            end,
            icon = function(index)
                local id = shownIds()[index]
                return id and pictureOf(id)
            end,
            name = function(index)
                local id = shownIds()[index]
                return id and nameOf(id)
            end,
            onPress = function(index)
                local id, done = shownIds()[index], picker.done
                picker.done = nil
                pick:close()
                if done and id then
                    done(id)
                end
            end,
        })
        pick:key("x", "Search", function()
            screen.prompt({ text = picker.search or "" }, function(typed)
                if typed == nil then
                    return
                end
                picker.search = if typed == "" then nil else string.lower(typed)
                picker.found, picker.searched = if picker.search then {} else nil, 0
                pick:focus(list, 1)
            end)
        end)
    end,
    onUpdate = function()
        if not picker.search then
            return
        end
        local ids = allIds()
        for _ = 1, SEARCH_PER_FRAME do
            if picker.searched >= #ids then
                return
            end
            picker.searched += 1
            local id = ids[picker.searched]
            if string.find(string.lower(nameOf(id)), picker.search, 1, true) then
                table.insert(picker.found, id)
            end
        end
    end,
})

local function pickItem(done)
    picker.done = done
    pick:open()
end

-- ---- the pages -----------------------------------------------------------------------------------------------------

local pages = {}

-- Asked once a frame: texts and pictures ask each frame
local frame = 0
game.onFrame(function()
    frame += 1
end)

local function perFrame(f)
    local at, value = -1, nil
    return function()
        if at ~= frame then
            at, value = frame, f()
        end
        return value
    end
end

local me = perFrame(acnh.me)

local function amount(body, text, get, add, most, unit)
    body:input(text, function()
        local player = me()
        return player and get(player)
    end, function(wanted)
        local player = me()
        if player then
            add(player, wanted - get(player))
        end
    end, { max = most, unit = unit })
end

function pages.Player(body)
    body:text(function()
        local player = me()
        return if player then player.name else ""
    end, { size = 44, room = 24 })
    body = body:column({ width = FORM, gap = 16 })
    amount(body, "Bells in the pockets", function(p) return p:bells() end, function(p, by) p:addBells(by) end, 999999999, "Bells")
    amount(body, "Bells in the bank", function(p) return p:savings() end, function(p, by) p:addSavings(by) end, 999999999, "Bells")
    amount(body, "Nook Miles", function(p) return p:miles() end, function(p, by) p:addMiles(by) end, 9999999, "Miles")
    amount(body, "Hotel tickets", function(p) return p:tickets() end, function(p, by) p:addTickets(by) end, 999999)
    amount(body, "Poki", function() return acnh.poki() end, function(_, by) acnh.addPoki(by) end, 999999, "Poki")
end

-- What A does on a slot, slotAt(index) from 1: an item for an empty one, else another, how many, or none
local function editSlot(slotAt, index)
    local slot = slotAt(index)
    if not isThere(slot) then
        pickItem(function(id)
            local item, now = acnh.item(id), slotAt(index)
            if item and now then
                put(now, item)
            end
        end)
        return
    end
    screen.choose({ text = nameOf(slot.UniqueID), choices = { "Another item", "How many", "Take it away" } }, function(choice)
        slot = slotAt(index)
        if not slot then
            return
        elseif choice == 1 then
            pickItem(function(id)
                local item, now = acnh.item(id), slotAt(index)
                if item and now then
                    put(now, item)
                end
            end)
        elseif choice == 2 then
            screen.prompt({ max = 999, title = "How many" }, function(count)
                local now = slotAt(index)
                if count and isThere(now) then
                    setCount(now, count)
                end
            end)
        elseif choice == 3 then
            empty(slot)
        end
    end)
end

-- A grid of slots: count() of them, slotAt(index) from 1
local function slotGrid(body, count, slotAt)
    shelf(body, {
        rows = 3, count = count,
        icon = function(index)
            local slot = slotAt(index)
            return if isThere(slot) then slot:icon() else nil
        end,
        number = function(index)
            local slot = slotAt(index)
            return if isThere(slot) then countOf(slot) else 1
        end,
        name = function(index)
            local slot = slotAt(index)
            return if isThere(slot) then nameOf(slot.UniqueID) else nil
        end,
        onPress = function(index)
            editSlot(slotAt, index)
        end,
    })
end

-- The pocket menu's slots, in the order of the save's (0x3084880): L_Btn_00 to 19, then L_BtnBag_00 to 19
local function slotName(index)
    return if index <= 20 then string.format("L_Btn_%02d", index - 1) else string.format("L_BtnBag_%02d", index - 21)
end

-- shortcut: an icon stays borrowed until its slot shows another, so the last ones stay loaded after the screen closes
local slotIcons = {} -- by slot (a pocket's index, a storage cell): { name, borrowed }
local balloon -- the name of what the cursor is on, as the pocket menu's: the screen's, over all

-- What tells one item from another, as a key: its id and its four bytes of parameters (a SaveItemName is 8)
local function itemKey(item)
    return `{item.UniqueID} {mem.read("u32", item._address + 4)}`
end
local countText = mem.alloc(8)

-- LPocketBtn_Select at its end, on the slot the cursor is on: at its start it is as the layout has it
local SELECT_SCALES = {
    N_Select_01 = { 0.85, 1.1 }, N_Select_02 = { 0.9, 1 }, N_Select_03 = { 0.9, 1 }, N_Select_04 = { 0.9, 1 },
    N_Btn_00 = { 0.7, 1 }, N_Btn_01 = { 0.7, 0.88 }, N_SelectFavo_00 = { 0.75, 0.95 }, N_SelectFavo_01 = { 0.75, 0.95 },
    N_SelectRemake_00 = { 0.75, 0.95 }, N_SelectRemake_01 = { 0.75, 0.95 }, N_SelectFeatherRainbow_0 = { 0.75, 0.95 },
    N_SelectAlpIcon_00 = { 0.75, 0.95 }, N_SelectEquip_00 = { 0.75, 0.95 }, N_SelectEquip_01 = { 0.75, 0.95 },
}
local SELECT_ALPHAS = { P_Base_00 = { 0, 255 }, N_SelectEquip_01 = { 0, 255 } }
local SELECT_INK = { { 217, 192, 149 }, { 0, 119, 101 } } -- P_BaseInvBlue_00's white

local function selectSlot(slot, isOn)
    local at = if isOn then 2 else 1
    for name, scales in SELECT_SCALES do
        slot:find(name):resize(scales[at])
    end
    for name, alphas in SELECT_ALPHAS do
        slot:find(name).alpha = alphas[at]
    end
    local white = slot:find("P_BaseInvBlue_00"):material(0).white
    for i = 1, 3 do
        white[i - 1] = SELECT_INK[at][i] -- as the animation does: the value as it is in the material
    end
end

-- As LPocketBtn_Invalid (empty) or not, with the icon and, with LPocketBtn_Num, the count (LStorageBtn's are as those,
-- but its Invalid shows and hides, where the pocket's turns alpha: byVisible). What is the same is not set
local function showSlot(panes, index, slot)
    local name = if isThere(slot) then slot:icon() else nil
    local count = if name then countOf(slot) else 1
    local held = slotIcons[index]
    if (held and held.name) ~= name then
        if held then
            held.borrowed:drop()
        end
        held = name and { name = name, borrowed = ui.borrow(name) }
        slotIcons[index] = held
    end
    if panes.shown ~= name then
        local info = held and held.borrowed:info()
        if info or not name then
            panes.shown = name
            panes.icon.visible = info ~= nil and panes.icon:show(info)
            if panes.byVisible then
                panes.valid.visible, panes.invalid.visible = name ~= nil, name == nil
            else
                panes.valid.alpha, panes.invalid.alpha = if name then 255 else 0, if name then 0 else 255
            end
        end
    end
    local said = if count > 1 then tostring(count) else ""
    if panes.said ~= said then
        panes.said = said
        mem.setutf16(countText, 4, said)
        for _, text in panes.counts do
            text.visible = said ~= ""
            TextPane(text._address):say(countText, 0)
        end
    end
end

-- As the pocket menu: its bag, of as many as the player has, with the slots where it has them
function pages.Pockets(body)
    local pockets = perFrame(function()
        local player = me()
        return if player then player:pockets() else {}
    end)
    local function slotAt(index)
        return pockets()[index]
    end
    if game.api < 2 then -- its screens take no part without a control, as PocketMenu is
        slotGrid(body, function()
            return #pockets()
        end, slotAt)
        return
    end
    local size = if BAGS[#pockets()] then #pockets() else 20
    local places = {} -- of the slots: x, y and scale in the bag's group
    for _, line in BAGS[size].lines do
        for i, x in line[2] do
            local y = POCKET_Y + POCKET_SCALE * (POCKET_SLOTS + BAGS[size].y + line[3][i]) - BAG_MIDDLE
            table.insert(places, { x = POCKET_SCALE * x, y = y, scale = POCKET_SCALE * line[1] })
        end
    end
    -- The buttons, then the bag (a part with no control is the last part), whose slots show what is in them
    local bag = body:group({ height = BAG_HEIGHT })
    local slots = {}
    for index, at in places do
        table.insert(slots, bag:button({
            x = at.x, y = at.y, width = SLOT * at.scale, height = SLOT * at.scale, sideways = false,
            onPress = function()
                editSlot(slotAt, index)
            end,
        }))
    end
    local panes -- of the slots, found once: the bag's are many
    local selected, named -- the slot the cursor is on, and the item whose name shows
    bag:part(POCKET, {
        y = -BAG_MIDDLE,
        onFrame = function(control)
            if not panes then
                panes = {}
                hide(POCKET_HIDDEN)(control)
                -- PocketMenu_ModeBag's
                for each in BAGS do
                    control:find(`N_{each}_00`).visible = each == size
                end
                control:find("N_ChgScale_00"):resize(if size == 40 then 1.02 else 1)
                control:find("N_Bag_04"):moveTo(0, BAG_04_Y[size])
                control:find("N_ModeBag_00"):moveTo(0, BAGS[size].y)
                control:find("N_Bag_00").alpha = if size > 20 then 255 else 0
                for index = 1, 40 do
                    local slot = control:find(slotName(index))
                    slot.visible = index <= size
                    panes[index] = {
                        shown = false, -- not yet as it is, also when it is empty (nil)
                        slot = slot, valid = slot:find("N_Valid_00"), invalid = slot:find("N_Invalid_00"),
                        icon = slot:find("P_Icon_00"),
                        counts = { slot:find("T_Num_00"), slot:find("T_Num_01") },
                    }
                end
                local index = 0
                for _, line in BAGS[size].lines do
                    for i, x in line[2] do
                        index += 1
                        panes[index].slot:moveTo(x, line[3][i])
                        panes[index].slot:resize(line[1])
                    end
                end
            end
            for index in places do
                showSlot(panes[index], index, slotAt(index))
            end
            local focused = body.owner.focused
            local now = focused and table.find(slots, focused)
            if now ~= selected then
                if selected then
                    selectSlot(panes[selected].slot, false)
                end
                if now then
                    selectSlot(panes[now].slot, true)
                end
                selected = now
            end
            local item = now and slotAt(now)
            local id = item and itemKey(item)
            if id ~= named then
                named = id
                if item then
                    balloon:showName(slots[now], item)
                end
            end
        end,
    })
end

-- The house's storage (Storage): its list, L_BtnList_00 (LBtnListStorage), of LStorageBtn, 198 wide and 190 apart,
-- the first line's middle at y 219 (L_Btn_00 at 285, the list at -68, N_InOut_00 at 2 as it is in) and on past the
-- bottom of the screen, with a page of 4 lines; its scroll bar, L_ScrollBar_00 (LCmnScrollBar) at 882, -48
local STORAGE_TOP, STORAGE_BAR, SCREEN_BOTTOM = 219 + 190 / 2, { 882, -48 }, -540
local STORAGE_HEIGHT = STORAGE_TOP - SCREEN_BOTTOM
local STORAGE_HIDDEN = { "L_LoadingIcon_00", "N_Equip_00", "N_EfEmpty_00" }
local STORAGE_INK = { { 232, 200, 125 }, { 0, 119, 101 } } -- P_BaseInv_00's white, as LStorageBtn_Select has it
-- Its art, N_BtnScale_00, at -28, 28, or -22, 22 with a count (LStorageBtn_Num); its button, B_Btn_00, where the cursor
-- goes, as big as the icon in it, 128, or the empty circle, 50 at 22, -22 in it (LStorageBtn_Invalid)
local STORAGE_ART, STORAGE_COUNTED = { -28, 28 }, { -22, 22 }
local STORAGE_HITS = {
    full = { x = STORAGE_ART[1], y = STORAGE_ART[2], width = 128, height = 128 },
    counted = { x = STORAGE_COUNTED[1], y = STORAGE_COUNTED[2], width = 128, height = 128 },
    empty = { x = STORAGE_ART[1] + 22, y = STORAGE_ART[2] - 22, width = 50, height = 50 },
}
local BODY_Y = -60 -- the middle of what the pages are in
local ScrollBar = acnh.define({
    -- Where the knob is, 0 to 1 from the bottom, put there by place (0x3c759c4); size: how long the knob is, of the bar
    ScrollBar = {
        base = "ScrollBarCtrl",
        fields = { position = "0x2e0 f32" },
        -- fit: where the knob goes from and to, N_ScrollArea_00's middle and size less the knob's (0x3c75be4)
        methods = { place = "0x3c759c4 void()", size = "0x3c75d14 void(f32 part)", fit = "0x3c75be4 void()" },
    },
}).ScrollBar
local nothing = types.SaveItemName.new() -- what hides the name, as an empty slot does
nothing.UniqueID = 0xfffe

function pages.Storage(body)
    local function holder()
        local player = me()
        return player and player.other.ItemChest.ItemHolder
    end
    local function count()
        local all = holder()
        return if all then all.CurrentUseSize else 0
    end
    local function slotAt(index)
        local all = holder()
        return if all and index <= all.CurrentUseSize then all.Item[index - 1] else nil
    end
    if game.api < 2 then -- its screens have no name balloons, page turns or scroll bars
        slotGrid(body, count, slotAt)
        return
    end
    local shelf = body:group({ height = STORAGE_HEIGHT })
    local panes = {} -- of the cells' slots, by their control
    -- Of each cell, its LStorageBtn: the name is over its middle, the icon's, not the cursor's (B_Btn_00's), as the
    -- balloon (0x3012438) is over the middle of what it is given
    local arts = {}
    local list = shelf:list({
        y = STORAGE_TOP - STORAGE_HEIGHT / 2 - BODY_Y, width = SHELF_COLUMNS * SHELF_ROW[1], height = STORAGE_HEIGHT,
        columns = SHELF_COLUMNS, rowHeight = SHELF_ROW[2], gap = 0, count = count, sideways = false,
        hit = function(index)
            local slot = slotAt(index)
            return if not isThere(slot) then STORAGE_HITS.empty
                elseif countOf(slot) > 1 then STORAGE_HITS.counted
                else STORAGE_HITS.full
        end,
        around = 1, -- its cells' controls are made in the screen's heap, which has room for no more of them
        onPress = function(index)
            editSlot(slotAt, index)
        end,
        cell = function(cell)
            arts[cell] = cell:part(SHELF, {
                onFrame = function(control, node)
                    local these = panes[control._address]
                    if not these then
                        hide(STORAGE_HIDDEN)(control)
                        these = {
                            shown = false, byVisible = true, lit = false,
                            valid = control:find("N_Valid_00"), invalid = control:find("N_Invalid_00"),
                            icon = control:find("P_Icon_00"), circle = control:find("P_BaseInv_00"),
                            art = control:find("N_BtnScale_00"),
                            counts = { control:find("T_Num_00"), control:find("T_Num_01") },
                        }
                        panes[control._address] = these
                    end
                    local slot = slotAt(node.cell.index)
                    showSlot(these, node.cell, slot)
                    local at = if isThere(slot) and countOf(slot) > 1 then STORAGE_COUNTED else STORAGE_ART
                    if these.art.translate.x ~= at[1] then
                        these.art:moveTo(at[1], at[2])
                    end
                    local lit = body.owner.focused == node.cell
                    if these.lit ~= lit then
                        these.lit = lit
                        local white = these.circle:material(0).white
                        for i = 1, 3 do
                            white[i - 1] = STORAGE_INK[if lit then 2 else 1][i]
                        end
                    end
                end,
            })
        end,
    })
    local named -- what the name is of: the slot and its item
    local sized -- the lines the knob is sized for
    local shortened -- the bar's control, once shorter
    shelf:part("LCmnScrollBar", {
        x = STORAGE_BAR[1], y = STORAGE_BAR[2] - BODY_Y - HEADER_DROP / 2,
        onFrame = function(control)
            local bar = ScrollBar(control._address)
            if shortened ~= control then -- as much shorter at its top as our header is lower than the storage's
                shortened, sized = control, nil
                local area, track = control:find("N_ScrollArea_00"), control:find("W_ScrollBar_00")
                area.size, area.moved = vector.create(area.size.x, area.size.y - HEADER_DROP), true
                track.size, track.moved = vector.create(track.size.x - HEADER_DROP, track.size.y), true -- turned up
                bar:fit()
            end
            -- as the game's lists put theirs (0x3763480): at 1 at the top, as long as the lines seen are of all
            bar.position = 1 - list:scrolled()
            bar:place()
            local lines, seen = math.ceil(count() / SHELF_COLUMNS), STORAGE_HEIGHT // SHELF_ROW[2]
            if lines ~= sized and seen < lines then
                sized = lines
                bar:size(seen / lines)
            end
            local focused = body.owner.focused
            local index = focused and focused.of == list and not list.pageIndex and focused.index
            local item = index and slotAt(index) or nothing
            local id = if index then `{index} {itemKey(item)}` else nil
            if id ~= named then
                named = id
                balloon:showName(arts[if index then focused else list.ring.cells[1]], item)
            end
        end,
    })
end

function pages.Recipes(body)
    local recipes = tables.RecipeCraftParam
    local function learned(index)
        local player = me()
        return player ~= nil and player.other:hasLearned(recipes[index - 1].UniqueID)
    end
    local function learn(index, on)
        local player = me()
        if player then
            player.other.CraftingRecipeCollect.RecipeCollectBit[recipes[index - 1].UniqueID] = on
        end
    end
    body:text(perFrame(function()
        local count = 0
        for i = 1, #recipes do
            if learned(i) then
                count += 1
            end
        end
        return `{count} of {#recipes} learned`
    end), { size = 36, color = INK, room = 32 })
    local hideCard = hide(CARD_HIDDEN)
    local cards = body:list({
        width = CARD_COLUMNS * CARD_ROW[1], height = 2 * CARD_ROW[2], columns = CARD_COLUMNS, rowHeight = CARD_ROW[2], gap = 0, around = 1, -- a card takes some 200 KB of the screen's 8 MB
        count = #recipes,
        cell = function(cell, index)
            local function alpha()
                return if learned(index()) then 1 else NOT_LEARNED
            end
            cell:part(CARD, {
                alpha = alpha,
                onFrame = function(control)
                    hideCard(control)
                    local board = BOARD[recipes[index() - 1].BoardColorID]
                    local face, black, white = if board then board[1] else "DIY", board and board[2], board and board[3]
                    for _, each in CARD_FACES do
                        control:find(`N_Card{each}_00`).visible = each == face
                    end
                    if black then
                        local material = control:find(`P_Card{face}_00`):material(0)
                        for i = 1, 3 do
                            material.black[i - 1], material.white[i - 1] = black[i], white[i]
                        end
                    end
                end,
            })
            cell:image({
                y = CARD_ICON_UP, width = CARD_ICON, height = CARD_ICON, alpha = alpha,
                texture = function()
                    return pictureOf(recipes[index() - 1].Item)
                end,
            })
        end,
        onPress = function(index)
            learn(index, not learned(index))
        end,
    })
    body:text(function()
        local focused = cards.owner.focused
        if not (focused and focused.of == cards) then
            return ""
        end
        local name = nameOf(recipes[focused.index - 1].Item)
        return if learned(focused.index) then name else `{name} (not learned)`
    end, { size = 36, color = INK, room = 64 })
    body.owner:key("x", "Learn all", function()
        for i = 1, #recipes do
            learn(i, true)
        end
        screen.toast("All recipes learned")
    end)
end

function pages.Villagers(body)
    local villagers = acnh.villagers()
    if #villagers == 0 then
        body:text("Nobody lives here yet", { size = 36, color = INK })
        return
    end
    local list = body:scroll({ width = FORM, height = 640, gap = 14 })
    for _, villager in villagers do
        list:slider(villager.name or villager.id, function()
            local player = me()
            return if player then villager:friendship(player) else 0
        end, function(value)
            local player = me()
            if player then
                villager:addFriendship(player, value - villager:friendship(player))
            end
        end, { min = 0, max = 255, icon = `Layout_NpcIcon_{villager.id}` })
    end
end

local DAYS = { "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday" }
local SUNDAY = 2 -- ShopKabuka's first two are Sunday's, which has none

function pages.Island(body)
    local function turnips()
        local land = acnh.land()
        return land and land.Shop.ShopKabu
    end
    local function price(text, get, set)
        body:input(text, function()
            local kabu = turnips()
            return kabu and get(kabu)
        end, function(wanted)
            local kabu = turnips()
            if kabu then
                set(kabu, math.max(wanted, 1))
            end
        end, { max = 999, unit = "Bells" })
    end
    local grid = body:scroll({ width = FORM, height = 640, gap = 12 })
    body = grid
    price("Daisy Mae sells at", function(k) return k.KaburibaKabuka end, function(k, v) k.KaburibaKabuka = v end)
    for day, name in DAYS do
        for half, when in { "morning", "afternoon" } do
            local at = SUNDAY + (day - 1) * 2 + half - 1
            price(`{name} {when}`, function(k) return k.ShopKabuka[at] end, function(k, v) k.ShopKabuka[at] = v end)
        end
    end
end

-- ---- the app -------------------------------------------------------------------------------------------------------

local TABS = {
    { name = "Player", icon = "Layout_MenuIcon_MoneyBag069" },
    { name = "Pockets", icon = "Layout_MenuIcon_Bag" },
    { name = "Storage", icon = "Layout_MenuIcon_Cardboard" },
    { name = "Recipes", icon = "Layout_MenuIcon_DIYRecipeFtr" },
    { name = "Villagers", icon = "Layout_NpcIcon_Villager" },
    { name = "Island", icon = "Layout_MenuIcon_Kabu" },
}
local TABS_Y = 438 -- MenuRecipe's W_CategoryBase_00
local TAB_INK = { 104, 58, 160 } -- the shown tab's icon: a darker purple than the header's

local shown = "Player"
local body

local editor
editor = screen.new({
    color = COLOR,
    build = function(root)
        background(root)
        -- Over the pages, as these are drawn after what is made after them: the header, then the tabs, then the name
        -- of what the cursor is on (made before the pockets' bag, whose layout has no control so it is the last part)
        if game.api >= 2 then -- before, images showed all of their texture
            root:image({
                y = HEADER.top - HEADER.height / 2, width = HEADER.width, height = HEADER.height, uv = HEADER_UV,
                texture = "Layout_SaveEditorHeader", onTop = true,
            })
        end
        local tabs = root:tabs(TABS, function()
            return shown
        end, function(name)
            shown = name
            editor:key("x", nil)
            body:clear()
            pages[name](body)
        end, { ink = TAB_INK })
        tabs.props.y, tabs.props.onTop = TABS_Y, true
        balloon = if game.api >= 2 then root:part("LPocketBalloon", { onTop = true }) else nil
        body = root:column({ y = -60, width = 1660, gap = 16 })
        pages[shown](body)
    end,
})

phone.app({
    name = "Save Editor",
    icon = "Layout_SaveEditor",
    open = function(page)
        editor:open(page)
    end,
})
