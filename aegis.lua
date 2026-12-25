local ok, Library = pcall(function()
    loadstring(game:HttpGet("https://raw.githubusercontent.com/Interception-m/Matcha-UI-Shit/refs/heads/main/gamesense_lib.lua"))()
    return _G.Library
end)
if not ok or type(Library) ~= "table" then
    warn("gamesense_lib.lua failed to load: " .. tostring(Library))
    return
end

local function Unpack(Value)
    local R = Value % 256
    local G = math.floor(Value / 256) % 256
    local B = math.floor(Value / 65536) % 256
    local A = math.floor(Value / 16777216) % 256
    return Color3.fromRGB(R, G, B), 1 - A / 255
end

local function Box(Tab, Name, Column, ColumnSpan, Row, RowSpan, Fixed)
    return Tab:Section({
        Name = Name,
        Grid = { Column, ColumnSpan, Row, RowSpan },
        Movable = not Fixed,
        Resizable = not Fixed,
    })
end

local Off, Tag = {}, {}
local function feed()
    if Off.ready then return true end
    local ok, text = pcall(function() return httpget("https://akumaoffsets.pages.dev/latest/Offsets.hpp") end)
    if not ok or type(text) ~= "string" or #text < 1000 then return false, "the offset feed could not be fetched" end
    local missing
    local function grab(ns, field)
        local block = string.match(text, "namespace " .. ns .. "%s*{(.-)}")
        local hex = block and string.match(block, "[^%w_]" .. field .. "%s*=%s*0x(%x+)")
        local value = hex and tonumber(hex, 16)
        if not value and not missing then missing = ns .. "::" .. field end
        return value
    end
    Off.prim = grab("BasePart", "Primitive")
    Off.rot = grab("Primitive", "Rotation")
    Off.pos = grab("Primitive", "Position")
    local att = grab("Attachment", "Position")
    Off.gc = grab("Luau", "GCHeaderTT")
    Off.slen, Off.sdat = grab("Luau", "TStringLen"), grab("Luau", "TStringData")
    Off.node, Off.lsz = grab("Luau", "TableNode"), grab("Luau", "TableLSizeNode")
    Off.arr, Off.cap = grab("Luau", "TableArray"), grab("Luau", "TableSizeArray")
    Off.vsize, Off.vtag = grab("Luau", "TValueSize"), grab("Luau", "TValueTT")
    Off.nsize, Off.nval = grab("Luau", "NodeSize"), grab("Luau", "NodeValue")
    local key, keyTag = grab("Luau", "NodeKey"), grab("Luau", "NodeKeyTT")
    Off.ups, Off.upv = grab("Luau", "ClosureUpvals"), grab("Luau", "UpvalPointer")
    Off.nups, Off.ud = grab("Luau", "ClosureNUpvalues"), grab("Luau", "UdataData")
    Off.global, Off.reg = grab("Luau", "StateGlobal"), grab("GlobalState", "Registry")
    Off.thread, Off.ref = grab("ModuleScript", "LuaThread"), grab("ModuleScript", "RegistryRef")
    Tag.none, Tag.bool, Tag.num = grab("Luau", "TagNil"), grab("Luau", "TagBoolean"), grab("Luau", "TagNumber")
    Tag.str, Tag.tab, Tag.fun = grab("Luau", "TagString"), grab("Luau", "TagTable"), grab("Luau", "TagFunction")
    Tag.user, Tag.thread, Tag.upval = grab("Luau", "TagUserdata"), grab("Luau", "TagThread"), grab("Luau", "TagUpval")
    if missing then return false, "the offset feed has no " .. missing end
    if Off.pos - Off.rot ~= 36 then return false, "the part layout changed" end
    Tag.vec = Tag.str - 1
    Off.nkey = key - Off.nval
    local gap, rest = Off.nkey - Off.vtag - 4, keyTag - key - 8
    if Off.vtag < 8 or gap < 0 or rest < 0 then return false, "the table layout changed" end
    Off.vform = "<I4I4" .. string.rep("x", Off.vtag - 8) .. "I4"
    Off.nform = Off.vform .. string.rep("x", gap) .. "I4I4" .. string.rep("x", rest) .. "I4"
    Off.bone = att + 0x70
    Off.att = att
    Off.maps = {
        grab("SurfaceAppearance", "ColorMap"), grab("SurfaceAppearance", "MetalnessMap"),
        grab("SurfaceAppearance", "NormalMap"), grab("SurfaceAppearance", "RoughnessMap"),
    }
    if #Off.maps == 4 then Off.maps[5] = Off.maps[4] + 0x30 else Off.maps = nil end
    Off.cam = grab("Camera", "CFrame")
    Off.kids, Off.kend, Off.kstep = grab("Instance", "ChildrenStart"), grab("Instance", "ChildrenEnd"), grab("Instance", "ChildrenStride")
    Off.class = grab("Instance", "ClassDescriptor")
    if not (Off.kids and Off.kend and Off.kstep and Off.kstep >= 8) then Off.kids = nil end
    Off.ready = true
    return true
end
pcall(feed)

Library.ConfigFolder = "gamesense/Aegis"
pcall(function()
    if not isfolder(Library.ConfigFolder) then makefolder(Library.ConfigFolder) end
end)

Library.UI.Name = "gamesneeze"
Library.UI.NameSplit = 4
Library.UI.WatermarkClock = false
local Window = Library:Window({ CloseBind = Enum.KeyCode.Insert })
local Combat = Window:CreateTab({ Icon = "rage", Name = "COMBAT" })
local Visuals = Window:CreateTab({ Icon = "visuals", Name = "VISUALS" })
local Camos = Window:CreateTab({ Icon = "skins", Name = "CAMOS" })
local Misc = Window:CreateTab({ Icon = "misc", Name = "SETTINGS" })
local Shared = {}

Window:SetTab(1)

local ALWAYS = "Always on"
local Cfg = { team = false, health = false, skeleton = false }

do
    local Section = Box(Visuals, "Player ESP", 0, 12, 0, 24)
    local Other = Box(Visuals, "Other ESP", 12, 12, 0, 24)
    do
        local Color, Alpha = Unpack(0xC8FFFFFF)
        Cfg.gun, Cfg.gun_text, Cfg.gun_distance = false, false, false
        Cfg.gun_color, Cfg.gun_alpha = Color, 1 - Alpha
        local Guns = Other:MultiBox({
            Name = "Dropped weapons", Flag = "esp_dropped_weapons", Content = { "Text", "Distance" },
            Callback = function(List)
                if type(List) ~= "table" then List = {} end
                local Text, Distance = false, false
                for _, Value in ipairs(List) do
                    if Value == "Text" then Text = true elseif Value == "Distance" then Distance = true end
                end
                Cfg.gun_text, Cfg.gun_distance = Text, Distance
                Cfg.gun = Text or Distance
            end,
        })
        Guns:ColorPicker({ Flag = "esp_dropped_weapon_color", Default = Color, Alpha = Alpha, ShowAlpha = true, Callback = function(Picked, Transparency)
            if Picked then Cfg.gun_color = Picked end
            Cfg.gun_alpha = 1 - (tonumber(Transparency) or 0)
        end })
        Cfg.ammo, Cfg.ammo_text, Cfg.ammo_distance = false, false, false
        Cfg.ammo_color, Cfg.ammo_alpha = Color, 1 - Alpha
        local Drops = Other:MultiBox({
            Name = "Ammo drops", Flag = "esp_ammo_drops", Content = { "Text", "Distance" },
            Callback = function(List)
                if type(List) ~= "table" then List = {} end
                local Text, Distance = false, false
                for _, Value in ipairs(List) do
                    if Value == "Text" then Text = true elseif Value == "Distance" then Distance = true end
                end
                Cfg.ammo_text, Cfg.ammo_distance = Text, Distance
                Cfg.ammo = Text or Distance
            end,
        })
        Drops:ColorPicker({ Flag = "esp_ammo_drop_color", Default = Color, Alpha = Alpha, ShowAlpha = true, Callback = function(Picked, Transparency)
            if Picked then Cfg.ammo_color = Picked end
            Cfg.ammo_alpha = 1 - (tonumber(Transparency) or 0)
        end })
        Cfg.nade, Cfg.nade_text, Cfg.nade_distance = false, false, false
        Other:MultiBox({
            Name = "Grenade warnings", Flag = "esp_grenade_warnings", Content = { "Text", "Distance" },
            Callback = function(List)
                if type(List) ~= "table" then List = {} end
                local Text, Distance = false, false
                for _, Value in ipairs(List) do
                    if Value == "Text" then Text = true elseif Value == "Distance" then Distance = true end
                end
                Cfg.nade_text, Cfg.nade_distance = Text, Distance
                Cfg.nade = Text or Distance
            end,
        })
    end

    local function Check(Name, Flag, Field, ColorFlag, Value)
        Cfg[Field] = false
        local Toggle = Section:Toggle({ Name = Name, Flag = Flag, Callback = function(State)
            Cfg[Field] = State == true
        end })
        if ColorFlag then
            local Color, Alpha = Unpack(Value)
            Cfg[Field .. "_color"] = Color
            Cfg[Field .. "_alpha"] = 1 - Alpha
            Toggle:ColorPicker({ Flag = ColorFlag, Default = Color, Alpha = Alpha, ShowAlpha = true, Callback = function(Picked, Transparency)
                if Picked then Cfg[Field .. "_color"] = Picked end
                Cfg[Field .. "_alpha"] = 1 - (tonumber(Transparency) or 0)
            end })
        end
        return Toggle
    end

    Shared.Key = Section:Label({ Message = "Activation type" }):Keybind({ Flag = "esp_activation", Mode = ALWAYS, Default = "LeftShift" })
    Check("Teammates", "esp_teammates", "team")
    Cfg.box_corners = false
    Check("Bounding box", "esp_bounding_box", "box", "esp_box_color", 0x82FFFFFF):Tie(
        Section:Dropdown({
            Name = "", Flag = "esp_box_style", Content = { "Full", "Corners" }, Default = "Full",
            Callback = function(Value)
                Cfg.box_corners = Value == "Corners"
            end,
        })
    )
    Check("Health bar", "esp_health_bar", "health", "esp_health_color", 0xFF50E178)
    Check("Name", "esp_name", "name", "esp_name_color", 0xC8FFFFFF)
    Check("Flags", "esp_flags", "flags")
    Check("Weapon text", "esp_weapon_text", "weapon")
    Check("Distance", "esp_distance", "distance")
    Check("Skeleton", "esp_skeleton", "skeleton", "esp_skeleton_color", 0xFFAAFFFF)
    Check("Visible color", "esp_visible", "vis", "esp_visible_color", 0xFF50E178)
end

do
    local Aim = Box(Combat, "Aimbot", 0, 12, 0, 24)
    local Trigger = Box(Combat, "Triggerbot", 12, 12, 0, 24)
    Cfg.aim, Cfg.aim_part, Cfg.aim_ring, Cfg.aim_fov, Cfg.aim_smooth, Cfg.aim_range, Cfg.aim_seen, Cfg.aim_lead = false, "Head", false, 120, 6, 150, true, true
    Cfg.trig, Cfg.trig_part, Cfg.trig_delay, Cfg.trig_range, Cfg.trig_seen = false, "Head and body", 60, 150, true

    local function Check(Where, Name, Flag, Field)
        return Where:Toggle({ Name = Name, Flag = Flag, Default = Cfg[Field], Callback = function(State)
            Cfg[Field] = State == true
        end })
    end
    local function Slide(Where, Name, Flag, Field, Min, Max, Ending)
        Where:Slider({ Name = Name, Flag = Flag, Min = Min, Max = Max, Default = Cfg[Field], Ending = Ending, Callback = function(Value)
            Cfg[Field] = tonumber(Value) or Cfg[Field]
        end })
    end
    local function Pick(Where, Name, Flag, Field, Content)
        Where:Dropdown({ Name = Name, Flag = Flag, Content = Content, Default = Cfg[Field], Callback = function(Value)
            Cfg[Field] = Value
        end })
    end

    Check(Aim, "Enabled", "aim_enabled", "aim")
    Shared.AimKey = Aim:Label({ Message = "Activation type" }):Keybind({ Flag = "aim_key", Mode = "On hotkey", Default = "MouseButton2" })
    Pick(Aim, "Target hitbox", "aim_hitbox", "aim_part", { "Head", "Neck", "Chest", "Closest" })
    do
        local Color, Alpha = Unpack(0x82FFFFFF)
        Cfg.aim_ring_color, Cfg.aim_ring_alpha = Color, 1 - Alpha
        Check(Aim, "Show FOV", "aim_show_fov", "aim_ring"):ColorPicker({ Flag = "aim_fov_color", Default = Color, Alpha = Alpha, ShowAlpha = true, Callback = function(Picked, Transparency)
            if Picked then Cfg.aim_ring_color = Picked end
            Cfg.aim_ring_alpha = 1 - (tonumber(Transparency) or 0)
        end })
    end
    Slide(Aim, "FOV", "aim_fov", "aim_fov", 10, 600, "px")
    Slide(Aim, "Smoothing", "aim_smoothing", "aim_smooth", 0, 30, "")
    Slide(Aim, "Max distance", "aim_distance", "aim_range", 5, 150, "m")
    Check(Aim, "Visible only", "aim_visible", "aim_seen")
    Cfg.aim_near = false
    Check(Aim, "Ignore past 50m", "aim_ignore_far", "aim_near")
    Aim:Label({ Message = "Uses the game's vis check," })
    Aim:Label({ Message = "not a custom one, and it" })
    Aim:Label({ Message = "doesn't work past 50m" })
    Check(Aim, "Predict movement", "aim_predict", "aim_lead")

    Check(Trigger, "Enabled", "trigger_enabled", "trig")
    Shared.TrigKey = Trigger:Label({ Message = "Activation type" }):Keybind({ Flag = "trigger_key", Mode = "On hotkey", Default = "MouseButton5" })
    Pick(Trigger, "Target hitbox", "trigger_hitbox", "trig_part", { "Head", "Head and body" })
    Slide(Trigger, "Reaction time", "trigger_delay", "trig_delay", 0, 400, "ms")
    Slide(Trigger, "Max distance", "trigger_distance", "trig_range", 5, 150, "m")
    Check(Trigger, "Visible only", "trigger_visible", "trig_seen")
end

local StartCamos
do
    local up, clock, floor = string.unpack, os.clock, math.floor
    local RS = game:GetService("ReplicatedStorage")
    local PREFIX = "rbxassetid://"
    local MAPS = Off.maps or {}
    local NONE = "Default"
    local M = {}
    Shared.Core = M

    function M.block(a, n)
        local ok, b = pcall(memory_read, "buffer", a, n)
        if ok and type(b) == "string" and #b == n then return b end
        return nil
    end

    function M.ptr(p)
        return type(p) == "number" and p > 0x100000 and p < 0x7FFFFFFFFFFF and p % 8 == 0
    end

    function M.str(ts)
        local b = M.ptr(ts) and M.block(ts + Off.slen, 4)
        local n = b and up("<I4", b) or 0
        if n < 1 or n > 160 then return nil end
        return M.block(ts + Off.sdat, n)
    end

    function M.is(at, tag)
        local b = M.ptr(at) and M.block(at + Off.gc, 1)
        return b and string.byte(b) == tag or false
    end

    function M.value(b, o)
        local lo, hi, tt = up(Off.vform, b, o)
        return hi * 4294967296 + lo, tt, tt == Tag.num and up("<d", b, o) or nil
    end

    function M.word(at)
        local b = M.ptr(at) and M.block(at, 8)
        return b and up("<I8", b) or nil
    end

    function M.rows(tbl)
        local list, hash = {}, {}
        local head = M.is(tbl, Tag.tab) and M.block(tbl, 48)
        if not head then return list, hash end
        local cap, arr = up("<I4", head, Off.cap + 1), up("<I8", head, Off.arr + 1)
        if cap > 0 and cap <= 4096 and M.ptr(arr) then
            local size = Off.vsize
            local b = M.block(arr, cap * size)
            for i = 0, (b and cap or 0) - 1 do
                local v, tt, num = M.value(b, i * size + 1)
                if tt ~= Tag.none then
                    local row = { v = v, tt = tt, num = num, at = arr + i * size }
                    list[#list + 1] = row
                    hash[i + 1] = row
                end
            end
        end
        local lsz, node = string.byte(head, Off.lsz + 1), up("<I8", head, Off.node + 1)
        local size, first = Off.nsize, Off.nval
        local b = lsz <= 12 and M.ptr(node) and M.block(node, size * 2 ^ lsz)
        if b then
            for i = 0, 2 ^ lsz - 1 do
                local o = i * size + first + 1
                local lo, hi, tt, klo, khi, kx = up(Off.nform, b, o)
                local kt = kx % 16
                if kt ~= Tag.none and tt ~= Tag.none then
                    local key = khi * 4294967296 + klo
                    local row = { v = hi * 4294967296 + lo, tt = tt, num = tt == Tag.num and up("<d", b, o) or nil, at = node + i * size + first, key = key }
                    list[#list + 1] = row
                    if kt == Tag.str then
                        local name = M.str(key)
                        if name then hash[name] = row end
                    elseif kt == Tag.num then
                        hash[up("<d", b, o + Off.nkey)] = row
                    end
                end
            end
        end
        return list, hash
    end

    function M.result(inst)
        if not inst then return nil end
        local thread, id = M.word(inst.Address + Off.thread), memory_read("int", inst.Address + Off.ref)
        if type(id) ~= "number" or id < 1 or not M.is(thread, Tag.thread) then return nil end
        local global = M.word(thread + Off.global)
        local reg = M.ptr(global) and M.word(global + Off.reg)
        if not reg or not M.is(reg, Tag.tab) or id > memory_read("int", reg + Off.cap) then return nil end
        local arr = M.word(reg + Off.arr)
        local cell = M.ptr(arr) and M.block(arr + (id - 1) * Off.vsize, Off.vsize)
        if not cell then return nil end
        local v, tt = M.value(cell, 1)
        return tt == Tag.tab and v or nil
    end

    function M.cell(fn, index)
        local at = fn and fn.tt == Tag.fun and fn.v + Off.ups + (index - 1) * Off.vsize
        local b = at and M.block(at, Off.vsize)
        if not b then return nil end
        local v, tt = M.value(b, 1)
        if tt == Tag.upval then
            at = M.word(v + Off.upv)
            b = M.ptr(at) and M.block(at, Off.vsize)
        end
        return b or nil, at
    end

    function M.upval(fn, index)
        local b = M.cell(fn, index)
        if not b then return nil end
        local v, tt = M.value(b, 1)
        return tt == Tag.tab and v or nil
    end

    function M.path(text)
        local inst = RS
        for name in string.gmatch(text, "[^.]+") do
            inst = inst and inst:FindFirstChild(name)
        end
        return inst
    end

    function M.read(at)
        local b = M.block(at, 32)
        if not b then return nil end
        local p, len, cap = up("<I8", b, 1), up("<I8", b, 17), up("<I8", b, 25)
        if len < 14 or len > 31 or cap < 31 or cap > 400 or p < 0x10000 then return nil end
        local s = M.block(p, len)
        if not s or string.sub(s, 1, 13) ~= PREFIX or not string.match(string.sub(s, 14), "^%d+$") then return nil end
        return s, p
    end

    function M.write(at, text)
        local old, p = M.read(at)
        if not old or type(text) ~= "string" or #text > 31 or #text < 14 or string.sub(text, 1, 13) ~= PREFIX then return false end
        if old == text then return true end
        local full = text .. string.rep("\0", 32 - #text)
        if #text < #old then memory_write("uintptr", at + 0x10, #text) end
        for o = 12, 28, 4 do memory_write("int", p + o, (up("<i4", full, o + 1))) end
        if #text > #old then memory_write("uintptr", at + 0x10, #text) end
        return M.read(at) == text
    end

    function M.maps(sa)
        local out, base = {}, sa.Address
        for i = 1, #MAPS do out[i] = M.read(base + MAPS[i]) end
        return out
    end

    local Catalog, ByKey, ByTitle = {}, {}, {}
    local SkinCamo = {}

    function M.flows()
        local _, f = M.rows(M.result(M.path("Config.weapon_flows")))
        if not (f.guns and f.guns.tt == Tag.tab and f.styles and f.styles.tt == Tag.tab and f.colors and f.colors.tt == Tag.tab) then return nil end
        local out = { guns = {}, styles = {}, colors = {}, tint = {} }
        for _, row in ipairs((M.rows(f.guns.v))) do
            if row.num then out.guns[#out.guns + 1] = row.num end
        end
        for i, row in ipairs((M.rows(f.colors.v))) do
            local _, d = M.rows(row.v)
            local name = d[1] and d[1].tt == Tag.str and M.str(d[1].v)
            if not name then return nil end
            out.colors[i] = name
        end
        for i, row in ipairs((M.rows(f.styles.v))) do
            local _, d = M.rows(row.v)
            local name = d[1] and d[1].tt == Tag.str and M.str(d[1].v)
            if not name or not d[2] or not d[2].num then return nil end
            out.styles[i], out.tint[i] = name, d[2]
        end
        if #out.styles == 0 or #out.colors == 0 then return nil end
        return out
    end

    function M.forced()
        local _, api = M.rows(M.result(M.path("Client.System.Gun.FlowCamo")))
        local fn = api.ForcedName
        local cell, at = M.cell(fn, 1)
        if not cell then return nil end
        local _, _, num = M.value(cell, 1)
        if not num or num < 0 or num > 32 or num % 1 ~= 0 then return nil end
        return at, num
    end

    local Tint = {}
    function M.animate(style, color)
        local at, now = M.forced()
        if not at then return false end
        if style == 0 then
            if now ~= 0 then memory_write("double", at, 0) end
            return true
        end
        local flows = M.flows()
        local row = flows and flows.tint[style]
        if not row then return false end
        if Tint[style] == nil or Tint[style].at ~= row.at then Tint[style] = { at = row.at, num = row.num } end
        local want = color or Tint[style].num
        if want < 1 or want > #flows.colors then return false end
        if row.num ~= want then memory_write("double", row.at, want) end
        if now ~= style then memory_write("double", at, style) end
        return true
    end

    function M.calm()
        M.animate(0)
        local flows = M.flows()
        for i, old in pairs(Tint) do
            local row = flows and flows.tint[i]
            if row and row.at == old.at and row.num ~= old.num then memory_write("double", row.at, old.num) end
        end
    end

    function M.catalog()
        local guns = M.path("Assets.Gun")
        local skins = M.result(M.path("Config.weapon_skins"))
        local columns = M.result(M.path("Config.weapon_skin_columns"))
        local items = M.result(M.path("Config.item_gun"))
        if #MAPS == 0 or not guns or not skins or not columns or not items then return false end
        local _, col = M.rows(columns)
        local cItem, cCamo, cRare, cName = col.ItemId, col.CamoLootId, col.Rarity, col.Name
        if not (cItem and cCamo and cRare and cName) then return false end
        local _, itemRows = M.rows(items)
        local found = {}
        local _, skinRows = M.rows(skins)
        for id, row in pairs(skinRows) do
            if row.tt == Tag.tab and type(id) == "number" then
                local _, f = M.rows(row.v)
                local item, camo, rare, name = f[cItem.num], f[cCamo.num], f[cRare.num], f[cName.num]
                if item and item.num and camo and camo.num then
                    SkinCamo[id] = floor(camo.num)
                    local W = found[item.num]
                    if W == nil then
                        W = false
                        local def = itemRows[item.num]
                        if def and def.tt == Tag.tab then
                            local _, d = M.rows(def.v)
                            local key = d.name and d.name.tt == Tag.str and M.str(d.name.v)
                            local folder = key and guns:FindFirstChild(key)
                            if folder and folder:FindFirstChild("Skins") and folder:FindFirstChild("ViewModel") then
                                local title = d.displayName and d.displayName.tt == Tag.str and M.str(d.displayName.v) or key
                                W = { key = key, title = title, item = item.num, folder = folder, list = {} }
                            end
                        end
                        found[item.num] = W
                    end
                    local text = name and name.tt == Tag.str and M.str(name.v)
                    local dir = W and W.folder.Skins:FindFirstChild(tostring(floor(camo.num)))
                    if W and text and dir and dir:FindFirstChild("FirstPerson") then
                        W.list[#W.list + 1] = { name = text, camo = tostring(floor(camo.num)), rare = rare and rare.num or 0 }
                    end
                end
            end
        end
        local flows = M.flows()
        for _, item in ipairs(flows and flows.guns or {}) do
            local def = not found[item] and itemRows[item]
            if def and def.tt == Tag.tab then
                local _, d = M.rows(def.v)
                local key = d.name and d.name.tt == Tag.str and M.str(d.name.v)
                local folder = key and guns:FindFirstChild(key)
                if folder and folder:FindFirstChild("ViewModel") then
                    local title = d.displayName and d.displayName.tt == Tag.str and M.str(d.displayName.v) or key
                    found[item] = { key = key, title = title, item = item, folder = folder, list = {}, flow = true }
                end
            end
        end
        for _, W in pairs(found) do
            if W and (#W.list > 0 or W.flow) then
                table.sort(W.list, function(a, b)
                    if a.rare ~= b.rare then return a.rare > b.rare end
                    if a.name ~= b.name then return a.name < b.name end
                    return a.camo < b.camo
                end)
                W.names, W.camos = { NONE }, {}
                for _, s in ipairs(W.list) do
                    local name, n = s.name, 2
                    while W.camos[name] or name == NONE do
                        name = s.name .. " " .. n
                        n = n + 1
                    end
                    W.camos[name] = s.camo
                    W.names[#W.names + 1] = name
                end
                if ByTitle[W.title] then W.title = W.title .. " (" .. W.key .. ")" end
                Catalog[#Catalog + 1] = W
                ByKey[W.key], ByTitle[W.title] = W, W
            end
        end
        table.sort(Catalog, function(a, b) return a.title < b.title end)
        return #Catalog > 0
    end

    local JOURNAL = "aegis_skins_journal.txt"
    local Journal = { list = {}, seen = {} }

    function M.recover()
        local ok, text = pcall(readfile, JOURNAL)
        if not ok or type(text) ~= "string" then return end
        local job, body = string.match(text, "^([^\n]*)\n(.*)$")
        if job ~= tostring(game.JobId) then return end
        for at, value in string.gmatch(body, "(%d+) ([^\n]+)") do
            M.write(tonumber(at), value)
        end
    end

    function M.note(at, value)
        if Journal.seen[at] then return end
        Journal.seen[at] = true
        Journal.list[#Journal.list + 1] = string.format("%d %s", at, value)
        Journal.dirty = true
    end

    function M.save()
        if not Journal.dirty then return end
        Journal.dirty = false
        pcall(writefile, JOURNAL, tostring(game.JobId) .. "\n" .. table.concat(Journal.list, "\n") .. "\n")
    end

    local Extra = { owner = {}, spots = {}, ready = false }

    function M.prepare(W)
        if W.sets then return true end
        local model = W.folder.ViewModel:FindFirstChild(W.key)
        if not model then return false end
        local spots, have = {}, {}
        for _, mesh in ipairs(model:GetChildren()) do
            if mesh.ClassName == "MeshPart" and not mesh:GetAttribute("GunsmithIronSight") then
                local sa = mesh:FindFirstChildOfClass("SurfaceAppearance")
                local name = mesh:GetAttribute("SourceMaterial")
                local other = mesh:GetAttribute("SourceMaterialResolved")
                if name then have[name] = true end
                if other then have[other] = true end
                if sa and name then
                    spots[#spots + 1] = { at = sa.Address, name = name, other = other, stock = M.maps(sa) }
                end
            end
        end
        local sets = {}
        local skins = W.folder:FindFirstChild("Skins")
        for _, dir in ipairs(skins and skins:GetChildren() or {}) do
            local set, own = { maps = {}, split = {}, extra = {} }, {}
            local first = dir:FindFirstChild("FirstPerson")
            for _, sa in ipairs(first and first:GetChildren() or {}) do
                if sa.ClassName == "SurfaceAppearance" then
                    local name = sa.Name
                    local maps = M.maps(sa)
                    set.maps[name] = maps
                    own[#own + 1] = { at = sa.Address, name = name, stock = maps }
                    local base = string.match(name, "^(.+)#%d+$")
                    if base then set.split[base] = true end
                    if not have[name] then
                        set.extra[#set.extra + 1] = name
                    end
                end
            end
            set.own = own
            sets[dir.Name] = set
        end
        W.spots, W.sets = spots, sets
        return #spots > 0
    end

    function M.index()
        local slice = clock()
        local function breathe()
            if clock() - slice > 0.006 then
                task.wait(0.004)
                slice = clock()
            end
        end
        for _, W in ipairs(Catalog) do
            M.prepare(W)
            for _, set in pairs(W.sets or {}) do
                for _, name in ipairs(set.extra) do
                    if Extra.owner[name] == nil then
                        Extra.owner[name] = W.key
                    elseif Extra.owner[name] ~= W.key then
                        Extra.owner[name] = false
                    end
                end
            end
            breathe()
        end
        local parts = M.path("Assets.Models.WeaponParts.FirstPerson")
        for _, part in ipairs(parts and parts:GetChildren() or {}) do
            for _, mesh in ipairs(part:GetDescendants()) do
                if mesh.ClassName == "MeshPart" then
                    local name = mesh:GetAttribute("SourceMaterial")
                    if name and Extra.owner[name] and not mesh:GetAttribute("GunsmithIronSight") then
                        local sa = mesh:FindFirstChildOfClass("SurfaceAppearance")
                        if sa then
                            local list = Extra.spots[name] or {}
                            Extra.spots[name] = list
                            list[#list + 1] = { at = sa.Address, name = name, stock = M.maps(sa) }
                        end
                    end
                end
            end
            breathe()
        end
        Extra.ready = true
    end

    function M.paint(spot, maps)
        local fine = true
        for i = 1, #MAPS do
            local stock = spot.stock[i]
            if stock then
                local text = maps and maps[i] or stock
                if text ~= stock then M.note(spot.at + MAPS[i], stock) end
            end
        end
        M.save()
        for i = 1, #MAPS do
            local stock = spot.stock[i]
            if stock and not M.write(spot.at + MAPS[i], maps and maps[i] or stock) then fine = false end
        end
        return fine
    end

    function M.owned(W)
        local _, f = M.rows(M.result(M.path("Client.Core.WeaponInventoryState")))
        local snap = M.upval(f.SkinOf, 1)
        if not snap then return nil end
        local _, s = M.rows(snap)
        for _, row in ipairs(s.weapons and (M.rows(s.weapons.v)) or {}) do
            local _, g = M.rows(row.v)
            if g.itemId and g.itemId.num == W.item then
                return g.skinId and SkinCamo[g.skinId.num] and tostring(SkinCamo[g.skinId.num]) or nil
            end
        end
        return nil
    end

    function M.dress(W, camo)
        if not M.prepare(W) then return false end
        local set = camo and W.sets[camo]
        if camo and not set then return false end
        local fine = true
        for _, spot in ipairs(W.spots) do
            local maps = nil
            if set then
                maps = set.maps[spot.name]
                if not maps and set.split[spot.name] and spot.other then maps = set.maps[spot.other] end
            end
            if not M.paint(spot, maps) then fine = false end
        end
        for name, list in pairs(Extra.spots) do
            if Extra.owner[name] == W.key then
                for _, spot in ipairs(list) do
                    if not M.paint(spot, set and set.maps[name]) then fine = false end
                end
            end
        end
        local own = M.owned(W)
        if W.over and W.over ~= own and W.sets[W.over] then
            for _, spot in ipairs(W.sets[W.over].own) do M.paint(spot, nil) end
        end
        W.over = own
        if own and W.sets[own] then
            for _, spot in ipairs(W.sets[own].own) do M.paint(spot, set and own ~= camo and set.maps[spot.name] or nil) end
        end
        return fine
    end

    function M.view()
        local V = M.viewer
        if not V or not M.is(V.release.v, Tag.fun) or not M.is(V.stats.v, Tag.fun) then
            M.viewer = nil
            local module = M.path("Client.System.Gun.ViewModel")
            local pool = module and module:FindFirstChild("ModelPool")
            local _, view = M.rows(M.result(module))
            local _, api = M.rows(M.result(pool))
            if not view.Release or not api.Stats then return nil end
            V = { release = view.Release, stats = api.Stats }
            M.viewer = V
        end
        local map = M.upval(V.release, 3)
        local _, info = M.rows(M.upval(V.stats, 5))
        if not map or not info.idle or info.idle.tt ~= Tag.tab or not info.epoch or info.epoch.tt ~= Tag.num then return nil end
        return map, info, M.upval(V.release, 1)
    end

    function M.keyOf(cfg)
        if not cfg or cfg.tt ~= Tag.tab then return nil end
        local _, f = M.rows(cfg.v)
        return f.vmKey and f.vmKey.tt == Tag.str and M.str(f.vmKey.v) or nil
    end

    function M.held()
        local map, _, tool = M.view()
        if not map or not tool then return nil end
        for _, row in ipairs((M.rows(map))) do
            if row.key == tool and row.tt == Tag.tab then
                local _, f = M.rows(row.v)
                return M.keyOf(f.cfg), tool
            end
        end
        return nil, tool
    end

    function M.swapText(row)
        if row and row.tt == Tag.str and row.key and M.word(row.at + Off.nkey) == row.key then
            memory_write("uintptr", row.at, row.key)
        end
    end

    function M.expire(W)
        local map, info = M.view()
        if not map then return end
        for _, row in ipairs((M.rows(info.idle.v))) do
            local _, f = M.rows(row.v)
            local _, id = M.rows(f.identity and f.identity.v)
            if M.keyOf(id.cfg) == W.key and id.muzzleStamp then
                if id.muzzleStamp.tt == Tag.str then
                    M.swapText(id.muzzleStamp)
                elseif id.muzzleStamp.tt == Tag.num then
                    memory_write("double", id.muzzleStamp.at, -1)
                end
            end
        end
        for _, row in ipairs((M.rows(map))) do
            if row.tt == Tag.tab then
                local _, f = M.rows(row.v)
                if M.keyOf(f.cfg) == W.key and f.lease and f.lease.tt == Tag.tab and f.characterId and f.characterId.tt == Tag.str then
                    local _, lease = M.rows(f.lease.v)
                    if lease.epoch and lease.epoch.tt == Tag.num then
                        memory_write("double", lease.epoch.at, -1)
                        M.swapText(f.characterId)
                    end
                end
            end
        end
    end

    do
        local Old = _G.AegisSkins
        if type(Old) == "table" and type(Old.stop) == "function" then pcall(Old.stop) end
    end
    local Ready = false
    if Off.ready then
        pcall(M.recover)
        local Ends = clock() + 5
        repeat
            local okc, res = pcall(M.catalog)
            Ready = okc and res == true
            if not Ready then task.wait(0.25) end
        until Ready or clock() > Ends
    end
    if Ready then
        local S = { alive = true, on = false, picks = {}, view = nil }
        local Store, Titles = {}, {}
        local StyleStore, ColorStore = {}, {}
        local STILL = "None"
        local Flow = M.flows()
        local StyleNames, StyleId, ColorNames, ColorId = { STILL }, {}, { NONE }, {}
        S.styles, S.colors = {}, {}
        for i, Name in ipairs(Flow and Flow.styles or {}) do
            StyleNames[i + 1], StyleId[Name] = Name, i
        end
        for i, Name in ipairs(Flow and Flow.colors or {}) do
            ColorNames[i + 1], ColorId[Name] = Name, i
        end
        for i, W in ipairs(Catalog) do
            Titles[i] = W.title
            S.picks[W.key], S.styles[W.key], S.colors[W.key] = NONE, STILL, NONE
        end

        local List, Weapon, Style, Color
        local function showWeapon(W)
            S.view = W
            if Style then Style:Set(S.styles[W.key]) end
            if Color then Color:Set(S.colors[W.key]) end
            if not List then return end
            List:Clear()
            for _, Name in ipairs(W.names) do List:AddValue(Name) end
            List:Select(S.picks[W.key])
        end

        do
            local Main = Box(Camos, "Camo changer", 0, 12, 0, 24)
            local Pick = Box(Camos, "Camos", 12, 12, 0, 24)

            Main:Toggle({ Name = "Enabled", Flag = "skins_enabled", Callback = function(State)
                S.on = State == true
            end })
            Main:Label({ Message = "Switch weapons to apply" })
            for _, W in ipairs(Catalog) do
                Store[W.key] = Main:Dropdown({
                    Name = W.title, Flag = "skin_" .. W.key, Content = W.names, Default = NONE, Hidden = true,
                    Callback = function(Value)
                        S.picks[W.key] = Value
                        if S.view == W and List and List:Get() ~= Value then List:Select(Value) end
                    end,
                })
                if Flow then
                    StyleStore[W.key] = Main:Dropdown({
                        Name = W.title .. " animated", Flag = "anim_" .. W.key, Content = StyleNames, Default = STILL, Hidden = true,
                        Callback = function(Value)
                            S.styles[W.key] = Value
                            if S.view == W and Style and Style:Get() ~= Value then Style:Set(Value) end
                        end,
                    })
                    ColorStore[W.key] = Main:Dropdown({
                        Name = W.title .. " color", Flag = "animcolor_" .. W.key, Content = ColorNames, Default = NONE, Hidden = true,
                        Callback = function(Value)
                            S.colors[W.key] = Value
                            if S.view == W and Color and Color:Get() ~= Value then Color:Set(Value) end
                        end,
                    })
                end
            end

            List = Pick:List({ Flag = "skins_list", Size = 330, Search = true, Callback = function(Value)
                local Name = type(Value) == "table" and Value.Name or Value
                if S.view and type(Name) == "string" and S.picks[S.view.key] ~= Name then
                    Store[S.view.key]:Set(Name)
                end
            end })
            List.NoConfig = true

            local okh, heldKey = pcall(M.held)
            local First = okh and heldKey and ByKey[heldKey] or Catalog[1]
            Weapon = Main:Dropdown({
                Name = "Weapon", Flag = "skins_weapon", Content = Titles, Default = First.title,
                Callback = function(Value)
                    if ByTitle[Value] then showWeapon(ByTitle[Value]) end
                end,
            })
            Weapon.NoConfig = true
            if Flow then
                Style = Main:Dropdown({
                    Name = "Animated camo", Flag = "skins_style", Content = StyleNames, Default = STILL,
                    Callback = function(Value)
                        if S.view and S.styles[S.view.key] ~= Value then StyleStore[S.view.key]:Set(Value) end
                    end,
                })
                Style.NoConfig = true
                Color = Main:Dropdown({
                    Name = "Animated color", Flag = "skins_color", Content = ColorNames, Default = NONE,
                    Callback = function(Value)
                        if S.view and S.colors[S.view.key] ~= Value then ColorStore[S.view.key]:Set(Value) end
                    end,
                })
                Color.NoConfig = true
            end
            showWeapon(ByTitle[Weapon:Get()] or First)
            local function reset(W)
                Store[W.key]:Set(NONE)
                if Flow then
                    StyleStore[W.key]:Set(STILL)
                    ColorStore[W.key]:Set(NONE)
                end
            end
            Main:Button({ Name = "Reset this weapon", Callback = function()
                if S.view then reset(S.view) end
            end })
            Main:Button({ Name = "Reset all weapons", Callback = function()
                for _, W in ipairs(Catalog) do reset(W) end
            end })
        end

        StartCamos = function()
            local Done, Tried = {}, {}

            local function step()
                local now = clock()
                for _, W in ipairs(Catalog) do
                    local pick = S.on and S.picks[W.key] or NONE
                    local camo = W.camos[pick]
                    local want = camo or false
                    local own = Done[W.key]
                    if own == nil then own = false end
                    if want ~= own and now - (Tried[W.key] or -10) >= 1 and (M.prepare(W) and (not camo or #W.sets[camo].extra == 0 or Extra.ready)) then
                        Tried[W.key] = now
                        if M.dress(W, camo) then
                            Done[W.key] = want
                            M.expire(W)
                        end
                        return
                    end
                end
                if now - (S.checked or 0) >= 3 then
                    S.checked = now
                    for _, W in ipairs(Catalog) do
                        if Done[W.key] and M.owned(W) ~= W.over then Done[W.key] = nil end
                    end
                end
            end

            local function animate(now)
                if not Flow or now - (S.animated or 0) < 0.1 then return end
                S.animated = now
                local any = false
                if S.on then
                    for _, W in ipairs(Catalog) do
                        if S.styles[W.key] ~= STILL then
                            any = true
                            break
                        end
                    end
                end
                if not any then
                    if S.style ~= 0 and M.animate(0) then S.style, S.color = 0, nil end
                    return
                end
                local key = M.held()
                if not key then return end
                local W = ByKey[key]
                local style = W and StyleId[S.styles[key]] or 0
                local color = style > 0 and ColorId[S.colors[key]] or nil
                if style ~= S.style or color ~= S.color or now - (S.confirmed or 0) >= 2 then
                    if M.animate(style, color) then S.style, S.color, S.confirmed = style, color, now end
                end
            end

            local API = { State = S, Core = M, Done = Done, Extra = Extra, Catalog = Catalog }
            function API.stop()
                if not S.alive then return end
                S.alive = false
                if Flow then pcall(M.calm) end
                for _, W in ipairs(Catalog) do
                    if Done[W.key] then
                        pcall(M.dress, W, nil)
                        pcall(M.expire, W)
                    end
                end
                if _G.AegisSkins == API then _G.AegisSkins = nil end
            end
            _G.AegisSkins = API

            local function index()
                if S.indexed then return end
                S.indexed = true
                task.spawn(function()
                    local oki, err = pcall(M.index)
                    if not oki then
                        Extra.ready = true
                        warn("Aegis camos: " .. tostring(err))
                    end
                end)
            end

            task.spawn(function()
                while S.alive do
                    if Library.Unloaded or not Library.Running then
                        API.stop()
                        break
                    end
                    if S.on then index() end
                    local oks, err = pcall(step)
                    if oks then oks, err = pcall(animate, clock()) end
                    if not oks and S.err ~= err then
                        S.err = err
                        warn("Aegis camos: " .. tostring(err))
                    end
                    task.wait((S.on or next(Done) ~= nil) and 0.05 or 0.25)
                end
            end)
        end
    else
        Box(Camos, "Camo changer", 0, 12, 0, 24):Label({ Message = "Camo list not found, reload in the lobby" })
    end
end

do
    local Settings = Box(Misc, "Settings", 12, 12, 0, 24)

    local function Local(Control)
        Control.NoConfig = true
        return Control
    end
    Settings:Label({ Message = "Menu key" }):Keybind({
        Flag = "settings_menu_key", Default = 0x2D, UseMode = false,
        Callback = function(Value) Library.UI.CloseBind = Value end,
    })
    Settings:Label({ Message = "Menu color" }):ColorPicker({
        Flag = "settings_menu_color", Default = Library.Theme.Default.Accent,
        Callback = function(Color) Library:UpdateColor("Accent", Color) end,
    })
    Settings:Toggle({ Name = "Watermark", Flag = "settings_watermark", Default = true, Callback = function(State)
        Library:ToggleWatermark(State)
    end })
    local Lock = { Ready = false }
    Lock.Toggle = Local(Settings:Toggle({ Name = "Lock menu layout", Flag = "settings_lock_layout", Default = true, Callback = function()
        if Lock.Ready then Library:SetLayoutLocked(Lock.Toggle:Get()) end
    end }))
    Lock.Ready = true
    Library:SetLayoutLocked(true)
    Settings:Button({ Name = "Reset menu layout", Callback = function() Library:ResetLayout() end })
end

do
    local Presets = Box(Misc, "Presets", 0, 12, 0, 24)
    if Presets.ConfigPanel then
        Presets:ConfigPanel({ Flag = "config" })
    else
        Presets:Label({ Message = "Update gamesense_lib for presets" })
    end
end

Library:Init()
if StartCamos then StartCamos() end

do
    local mr, up, clock, floor, match = memory_read, string.unpack, os.clock, math.floor, string.match
    local W2S, V3 = WorldToScreen, Vector3.new
    local LP = game:GetService("Players").LocalPlayer
    local MY = LP.UserId
    local BLACK, WHITE = Color3.new(0, 0, 0), Color3.new(1, 1, 1)
    local GOLD, GREY = Color3.fromRGB(255, 220, 80), Color3.fromRGB(200, 200, 200)
    local FONT = (Drawing.Fonts and Drawing.Fonts.UI) or 0
    local BONES = {
        "gf2_Head_M", "gf2_Neck_M", "gf2_Chest_M", "gf2_Root_M",
        "gf2_Shoulder_L", "gf2_Elbow_L", "gf2_Wrist_L",
        "gf2_Shoulder_R", "gf2_Elbow_R", "gf2_Wrist_R",
        "gf2_Hip_L", "gf2_Knee_L", "gf2_Ankle_L", "gf2_Toes_L",
        "gf2_Hip_R", "gf2_Knee_R", "gf2_Ankle_R", "gf2_Toes_R",
    }
    local LINKS = {
        { 1, 2 }, { 2, 3 }, { 3, 4 },
        { 2, 5 }, { 5, 6 }, { 6, 7 },
        { 2, 8 }, { 8, 9 }, { 9, 10 },
        { 4, 11 }, { 11, 12 }, { 12, 13 }, { 13, 14 },
        { 4, 15 }, { 15, 16 }, { 16, 17 }, { 17, 18 },
    }
    local NB, NL = #BONES, #LINKS
    local GATE, POSE = 1 / 240, 1 / 60
    local INDEX = {}
    for i = 1, NB do INDEX[BONES[i]] = i end

    local E = { alive = true, ready = false, failed = false, ents = {}, models = {}, hp = {}, team = {}, names = {}, inv = {}, stores = {} }
    local Str = {}
    local SX, SY, OK = {}, {}, {}
    local P = { x = 0, y = 0 }
    local Timer = { init = -100, tries = 0, ents = 0, team = 0, scan = 0, strings = 0, warn = 0 }

    local function report(text)
        local now = clock()
        if now - Timer.warn < 10 then return end
        Timer.warn = now
        warn("Aegis ESP: " .. tostring(text))
    end

    local function tell(text)
        warn("Aegis: " .. text)
        pcall(function() Library:Notify({ Message = text, Delay = 8 }) end)
    end

    local function str(ts)
        local s = Str[ts]
        if s ~= nil then return s end
        s = false
        local len = mr("int", ts + Off.slen)
        if type(len) == "number" and len > 0 and len <= 48 then
            local b = mr("buffer", ts + Off.sdat, len)
            if type(b) == "string" and #b == len then s = b end
        end
        Str[ts] = s
        return s
    end

    local function each(tbl, fn, ctx)
        local lsz = mr("byte", tbl + Off.lsz)
        if type(lsz) ~= "number" or lsz < 0 or lsz > 9 then return false end
        local node = mr("uintptr", tbl + Off.node)
        if type(node) ~= "number" or node < 65536 then return false end
        local count = 2 ^ lsz
        local step, kv, form = Off.nsize, Off.nval + 1, Off.nform
        local buf = mr("buffer", node, count * step)
        if type(buf) ~= "string" or #buf < count * step then return false end
        for i = 0, count - 1 do
            local o = i * step + kv
            local vlo, vhi, vtt, klo, khi, kx = up(form, buf, o)
            local ktt = kx % 16
            if ktt ~= Tag.none and vtt ~= Tag.none then
                fn(ctx, buf, o, vtt, vhi * 4294967296 + vlo, ktt, khi * 4294967296 + klo, node + i * step + Off.nval)
            end
        end
        return true
    end

    local function onUser(ctx, buf, o, vtt, v, ktt)
        if ktt == Tag.num and vtt == Tag.tab then ctx[up("<d", buf, o + Off.nkey)] = v end
    end

    local function onMark(ctx, buf, o, vtt, v, ktt)
        if ktt == Tag.num and vtt ~= Tag.none then ctx[up("<d", buf, o + Off.nkey)] = vtt .. ":" .. string.format("%.0f", v) end
    end

    local function onAny(ctx, buf, o, vtt, v)
        if vtt == Tag.tab then ctx[#ctx + 1] = v end
    end

    local function onThrow(t, buf, o, vtt, v, ktt, k)
        if ktt ~= Tag.str then return end
        local name = str(k)
        if name == "kind" then
            if vtt == Tag.str then t.kind = str(v) end
        elseif name == "itemId" then
            if vtt == Tag.num then t.item = up("<d", buf, o) end
        elseif name == "time" then
            if vtt == Tag.num then t.time = up("<d", buf, o) end
        elseif name == "deadline" then
            if vtt == Tag.num then t.deadline = up("<d", buf, o) end
        elseif name == "start" then
            if vtt == Tag.num then t.start = up("<d", buf, o) end
        elseif name == "id" then
            t.id = vtt .. ":" .. v
        end
    end

    local function onWorld(ctx, buf, o, vtt, v, ktt, k)
        if ktt == Tag.str and vtt == Tag.tab and str(k) == "entries" then ctx.entries = v end
    end

    local function onRecord(ent, buf, o, vtt, v, ktt, k, node)
        if ktt ~= Tag.str then return end
        local name = str(k)
        if name == "characterModel" then
            if vtt == Tag.tab then ent.cm = v end
        elseif name == "position" then
            if vtt == Tag.vec then ent.posAddr = node end
        end
    end

    local function onModel(ent, buf, o, vtt, v, ktt, k)
        if ktt ~= Tag.str then return end
        local name = str(k)
        if name == "model" then
            if vtt == Tag.user then ent.ud = v end
        elseif name == "ragdollLatched" then
            ent.rag = vtt == Tag.bool and v % 256 ~= 0
        elseif name == "origBodyPlayer" then
            if vtt == Tag.tab then ent.body = v end
        elseif name == "remoteWeaponModel" then
            if vtt == Tag.user then ent.gun = v end
        elseif name == "occAt" then
            if vtt == Tag.num then ent.occ = up("<d", buf, o) end
        end
    end

    local function onBody(ent, buf, o, vtt, v, ktt, k)
        if ktt == Tag.str and vtt == Tag.str and str(k) == "weaponKey" then ent.weapon = str(v) or nil end
    end

    local function onLife(h, buf, o, vtt, v, ktt, k)
        if ktt ~= Tag.str then return end
        local name = str(k)
        if name == "hitPoints" then
            if vtt == Tag.num then h.hp = up("<d", buf, o) end
        elseif name == "maxHitPoints" then
            if vtt == Tag.num then h.max = up("<d", buf, o) end
        elseif name == "phase" then
            if vtt == Tag.str then h.phase = str(v) end
        end
    end

    local function onGhost(ent, buf, o, vtt, v, ktt, k)
        if ktt == Tag.str and vtt == Tag.vec and str(k) == "pos" then ent.gx, ent.gy, ent.gz = up("<fff", buf, o) end
    end

    local function latest()
        local tbl = E.snaps
        if not tbl then return nil end
        local cap = mr("int", tbl + Off.cap)
        local arr = mr("uintptr", tbl + Off.arr)
        if type(cap) ~= "number" or cap < 1 or cap > 1024 or type(arr) ~= "number" or arr < 65536 then return nil end
        local buf = mr("buffer", arr, cap * Off.vsize)
        if type(buf) ~= "string" or #buf < cap * Off.vsize then return nil end
        for i = cap - 1, 0, -1 do
            local lo, hi, tt = up(Off.vform, buf, i * Off.vsize + 1)
            if tt == Tag.tab then return hi * 4294967296 + lo end
        end
        return nil
    end

    local function onSnap(ctx, buf, o, vtt, v, ktt, k)
        if ktt ~= Tag.str then return end
        local name = str(k)
        if name == "charData" then
            if vtt == Tag.tab then ctx.data = v end
        elseif name == "serverTime" then
            if vtt == Tag.num then ctx.time = up("<d", buf, o) end
        end
    end

    local function onTeam(ctx, buf, o, vtt, v, ktt, k)
        if ktt ~= Tag.str then return end
        local name = str(k)
        if name == "team" then
            ctx.team = vtt .. ":" .. v
        elseif name == "name" then
            if vtt == Tag.str then ctx.name = str(v) or nil end
        elseif name == "invincible" then
            ctx.inv = vtt == Tag.bool and v % 256 ~= 0
        end
    end

    local function ptr(v) return v > 0x10000 and v < 0x7FFFFFFFFFFF and v % 8 == 0 end
    local function block(a, n)
        local ok, b = pcall(mr, "buffer", a, n)
        if ok and type(b) == "string" and #b == n then return b end
        return nil
    end
    local function tagged(a, tag)
        local b = ptr(a) and block(a + Off.gc, 1)
        return b ~= nil and b ~= false and string.byte(b) == tag
    end
    local function kids(a)
        local out = {}
        local head = Off.kids and mr("uintptr", a + Off.kids)
        if type(head) ~= "number" then return nil end
        if not ptr(head) then return out end
        local first, last = mr("uintptr", head), mr("uintptr", head + Off.kend)
        if type(first) ~= "number" or type(last) ~= "number" then return nil end
        local step = Off.kstep
        local n = (last - first) / step
        if n == 0 then return out end
        if n < 0 or n > 8192 or n % 1 ~= 0 or not ptr(first) then return nil end
        local buf = block(first, n * step)
        if not buf then return nil end
        for i = 1, n do out[i] = up("<I8", buf, (i - 1) * step + 1) end
        return out
    end
    local function children(inst, a)
        local list = kids(a)
        if list then return list end
        list = {}
        for i, c in ipairs(inst:GetChildren()) do list[i] = c.Address end
        return list
    end
    local function pick(insts, i, a)
        local c = insts[i]
        if c and c.Address == a then return c end
        for _, k in ipairs(insts) do
            if k.Address == a then return k end
        end
        return nil
    end
    local function spot(part)
        local prim = mr("uintptr", part + Off.prim)
        if type(prim) ~= "number" or not ptr(prim) then return nil end
        local buf = mr("buffer", prim + Off.pos, 12)
        if type(buf) ~= "string" or #buf < 12 then return nil end
        local x, y, z = up("<fff", buf)
        if x ~= x or y ~= y or z ~= z then return nil end
        return x, y, z
    end
    local WS = workspace.Address
    local Eye = {}
    local function eye(now)
        if Eye.at == now then return Eye.x and Eye or nil end
        if not Eye.cam or now - Eye.found >= 0.5 then
            local cam = workspace.CurrentCamera
            Eye.inst, Eye.cam, Eye.found = cam, cam and cam.Address, now
        end
        Eye.at, Eye.x = now, nil
        if not Eye.inst then return nil end
        local buf = Off.cam and mr("buffer", Eye.cam + Off.cam, 48)
        if type(buf) == "string" and #buf >= 48 then
            local _, _, a, _, _, b, _, _, c, x, y, z = up("<ffffffffffff", buf)
            local len = a * a + b * b + c * c
            if len > 0.98 and len < 1.02 and x == x and y == y and z == z then
                Eye.x, Eye.y, Eye.z, Eye.lx, Eye.ly, Eye.lz = x, y, z, -a, -b, -c
                return Eye
            end
        end
        local cf = Eye.inst.CFrame
        if not cf then return nil end
        local at, look = cf.Position, cf.LookVector
        Eye.x, Eye.y, Eye.z, Eye.lx, Eye.ly, Eye.lz = at.X, at.Y, at.Z, look.X, look.Y, look.Z
        return Eye
    end
    local function onKeys(ctx, buf, o, vtt, v, ktt, k, node)
        if ktt ~= Tag.str then return end
        local name = str(k)
        if name then ctx[name] = { tt = vtt, v = v, node = node } end
    end
    local function fields(tbl)
        local out = {}
        if tagged(tbl, Tag.tab) then each(tbl, onKeys, out) end
        return out
    end

    local function moduleTable(path, key)
        local inst = game:GetService("ReplicatedStorage")
        for name in string.gmatch(path, "[^.]+") do
            inst = inst and inst:FindFirstChild(name)
        end
        if not inst then return nil end
        local thread, id = mr("uintptr", inst.Address + Off.thread), mr("int", inst.Address + Off.ref)
        if type(id) ~= "number" or id < 1 or type(thread) ~= "number" or not tagged(thread, Tag.thread) then return nil end
        local global = mr("uintptr", thread + Off.global)
        local reg = type(global) == "number" and ptr(global) and mr("uintptr", global + Off.reg)
        if not reg or not tagged(reg, Tag.tab) then return nil end
        local cap, arr = mr("int", reg + Off.cap), mr("uintptr", reg + Off.arr)
        if type(cap) ~= "number" or id > cap or type(arr) ~= "number" or not ptr(arr) then return nil end
        local cell = block(arr + (id - 1) * Off.vsize, Off.vsize)
        if not cell then return nil end
        local lo, hi, tt = up(Off.vform, cell)
        local tbl = hi * 4294967296 + lo
        if tt == Tag.tab and fields(tbl)[key] then return tbl end
        return nil
    end

    local function inner(fn)
        local out = {}
        if not fn or fn.tt ~= Tag.fun then return out end
        local n = mr("byte", fn.v + Off.nups)
        local buf = type(n) == "number" and n > 0 and block(fn.v + Off.ups, n * Off.vsize)
        for i = 0, buf and n - 1 or -1 do
            local lo, hi, tt = up(Off.vform, buf, i * Off.vsize + 1)
            local v = hi * 4294967296 + lo
            if tt == Tag.upval then
                local at = ptr(v) and mr("uintptr", v + Off.upv)
                local cell = type(at) == "number" and ptr(at) and block(at, Off.vsize)
                if cell then
                    lo, hi, tt = up(Off.vform, cell)
                    v = hi * 4294967296 + lo
                end
            end
            if tt == Tag.tab then out[v] = true end
        end
        return out
    end
    local function own(sets, i)
        local found
        for v in pairs(sets[i]) do
            local shared = false
            for j = 1, #sets do
                if j ~= i and sets[j][v] then shared = true end
            end
            if not shared then
                if found then return nil end
                found = v
            end
        end
        return found
    end

    local function relink()
        local f = fields(E.client)
        local time = f.estimatedServerTime
        local sets = { inner(f.GetCharacters), inner(f.GetPlayerDataByUserId), inner(f.GetSnapshots), inner(f.GetSideMark) }
        local chars, players = own(sets, 1), own(sets, 2)
        if not chars or not players then return false end
        E.chars, E.players, E.snaps, E.sides = chars, players, own(sets, 3), own(sets, 4)
        E.clockNode = time and time.tt == Tag.num and time.node or nil
        if E.nades then
            local world = fields(E.nades).World
            local entries = world and world.tt == Tag.tab and fields(world.v).entries
            E.throws = entries and entries.tt == Tag.tab and entries.v or nil
        end
        return true
    end

    local function extras()
        if not E.stores[1] then
            local life = moduleTable("Client.Core.CombatLifeState", "IsAlive")
            local fn = life and fields(life).IsAlive
            if fn and fn.tt == Tag.fun and mr("int", fn.v + Off.ups + Off.vtag) == Tag.upval then
                local cell = mr("uintptr", fn.v + Off.ups)
                if type(cell) == "number" and ptr(cell) then E.stores = { cell } end
            end
        end
        if not E.nades then E.nades = moduleTable("Client.System.Throwable.State", "Cancellations") end
    end

    local function locate()
        E.client = moduleTable("Client.System.Chickynoid.Core.ClientModule", "GetPlayerDataByUserId")
        if not E.client then return false end
        extras()
        return relink()
    end

    local function storeTable()
        if E.store then
            local v = mr("uintptr", E.store + Off.upv)
            if type(v) == "number" and v > 65536 and mr("int", v + Off.vtag) == Tag.tab then return mr("uintptr", v) end
            return nil
        end
        for _, cell in ipairs(E.stores) do
            local v = mr("uintptr", cell + Off.upv)
            if type(v) == "number" and v > 65536 and mr("int", v + Off.vtag) == Tag.tab then
                local tbl = mr("uintptr", v)
                local users = {}
                if each(tbl, onUser, users) then
                    for _, rec in pairs(users) do
                        local h = {}
                        each(rec, onLife, h)
                        if h.hp and h.max then
                            E.store = cell
                            return tbl
                        end
                        break
                    end
                end
            end
        end
        return nil
    end

    local function square(z)
        local o = Drawing.new("Square")
        o.Visible = false
        o.ZIndex = z
        o.Filled = true
        o.Thickness = 1
        o.Color = BLACK
        return { o = o, vis = false, c = BLACK }
    end
    local function outline(z, color)
        local o = Drawing.new("Square")
        o.Visible = false
        o.ZIndex = z
        o.Filled = false
        o.Thickness = 1
        o.Color = color
        return { o = o, vis = false, c = color }
    end
    local SHX = { -1, 1, 0, 0 }
    local SHY = { 0, 0, -1, 1 }
    local function shadowSync(d)
        local sh = d.sh
        local on = d.shOn and d.vis and true or false
        for i = 1, 4 do
            local o = sh[i]
            if sh.vis ~= on then o.Visible = on end
            if on then
                if sh.s ~= d.s then o.Text = d.s or "" end
                if sh.x ~= d.x or sh.y ~= d.y then
                    P.x, P.y = (d.x or 0) + SHX[i], (d.y or 0) + SHY[i]
                    o.Position = P
                end
                if sh.a ~= d.a then o.Transparency = d.a or 1 end
            end
        end
        sh.vis = on
        if on then sh.s, sh.x, sh.y, sh.a = d.s, d.x, d.y, d.a end
    end
    local function text(size, center, color)
        local sh = {}
        for i = 1, 4 do
            local o = Drawing.new("Text")
            o.Visible = false
            o.ZIndex = 13
            o.Size = size
            o.Center = center
            o.Outline = false
            o.Font = FONT
            o.Color = BLACK
            sh[i] = o
        end
        sh.vis = false
        local o = Drawing.new("Text")
        o.Visible = false
        o.ZIndex = 14
        o.Size = size
        o.Center = center
        o.Outline = true
        o.Font = FONT
        o.Color = color
        return { o = o, vis = false, c = color, ol = true, sh = sh }
    end
    local function txt(d, value)
        if d.s ~= value then
            d.s = value
            d.o.Text = value
            if d.shOn then shadowSync(d) end
        end
    end
    local function pos(d, x, y)
        if d.x ~= x or d.y ~= y then
            d.x, d.y = x, y
            P.x, P.y = x, y
            d.o.Position = P
            if d.shOn then shadowSync(d) end
        end
    end
    local hpCache = {}
    local function hpColor(frac)
        local full = Cfg.health_color or WHITE
        if hpCache.color ~= full then
            hpCache = { color = full }
        end
        local index = floor(frac * 20 + 0.5)
        local c = hpCache[index]
        if not c then
            local t = index / 20
            c = Color3.new(1 + (full.R - 1) * t, 0.2 + (full.G - 0.2) * t, 0.2 + (full.B - 0.2) * t)
            hpCache[index] = c
        end
        return c
    end
    local function line()
        local o = Drawing.new("Line")
        o.Visible = false
        o.ZIndex = 10
        o.Thickness = 1
        return { o = o, vis = false }
    end
    local function vis(d, on)
        if d.vis ~= on then
            d.vis = on
            d.o.Visible = on
            if d.sh then shadowSync(d) end
        end
    end
    local function col(d, c)
        if d.c ~= c then
            d.c = c
            d.o.Color = c
        end
    end
    local function alp(d, a)
        if d.a ~= a then
            d.a = a
            d.o.Transparency = a
            if d.sh then
                local solid = a >= 0.995
                if d.ol ~= solid then
                    d.ol = solid
                    d.o.Outline = solid
                    d.shOn = not solid
                end
                shadowSync(d)
            end
        end
    end
    local function seg(d, x1, y1, x2, y2)
        if d.x ~= x1 or d.y ~= y1 then
            d.x, d.y = x1, y1
            P.x, P.y = x1, y1
            d.o.From = P
        end
        if d.w ~= x2 or d.h ~= y2 then
            d.w, d.h = x2, y2
            P.x, P.y = x2, y2
            d.o.To = P
        end
    end
    local function rect(d, x, y, w, h)
        if d.x ~= x or d.y ~= y then
            d.x, d.y = x, y
            P.x, P.y = x, y
            d.o.Position = P
        end
        if d.w ~= w or d.h ~= h then
            d.w, d.h = w, h
            P.x, P.y = w, h
            d.o.Size = P
        end
    end

    local function hideLines(ent)
        local lines = ent.lines
        if lines and ent.linesOn then
            ent.linesOn = false
            for i = 1, NL do vis(lines[i], false) end
        end
    end
    local function hideBar(ent)
        local d = ent.d
        if d and ent.barOn then
            ent.barOn = false
            for i = 1, #d.all do vis(d.all[i], false) end
        end
    end
    local function info(ent)
        local d = ent.d
        if d then return d end
        d = {
            boxo = outline(11, BLACK), box = outline(12, WHITE), boxi = outline(11, BLACK),
            bg = square(11), fill = square(12),
            name = text(13, true, WHITE), weapon = text(13, true, WHITE), dist = text(13, true, WHITE),
            inv = text(12, false, GOLD), bot = text(12, false, GREY),
        }
        txt(d.inv, "INV")
        txt(d.bot, "BOT")
        d.all = { d.boxo, d.box, d.boxi, d.bg, d.fill, d.name, d.weapon, d.dist, d.inv, d.bot }
        ent.d = d
        return d
    end
    local function corners(d)
        if d.cb then return end
        d.cb, d.cf = {}, {}
        for i = 1, 8 do
            d.cb[i] = square(11)
            d.cf[i] = square(12)
            d.all[#d.all + 1] = d.cb[i]
            d.all[#d.all + 1] = d.cf[i]
        end
    end
    local Q = {}
    local function kill(o)
        pcall(function() o:Remove() end)
    end
    local Pool = {}
    local function wipe(kit)
        if kit.lines then
            for i = 1, NL do kill(kit.lines[i].o) end
        end
        if kit.d then
            for _, d in ipairs(kit.d.all) do
                kill(d.o)
                if d.sh then
                    for i = 1, 4 do kill(d.sh[i]) end
                end
            end
        end
    end
    local function drop(ent)
        if not ent.lines and not ent.d then return end
        if ent.lines then
            for i = 1, NL do vis(ent.lines[i], false) end
        end
        if ent.d then
            for _, d in ipairs(ent.d.all) do vis(d, false) end
        end
        Pool[#Pool + 1] = { lines = ent.lines, d = ent.d }
        ent.lines, ent.d, ent.linesOn, ent.barOn = nil, nil, false, false
    end
    local function spawn(uid)
        local ent = { uid = uid }
        local kit = table.remove(Pool)
        if kit then ent.lines, ent.d = kit.lines, kit.d end
        return ent
    end

    local function boneTree(inst, a, class)
        local node = { a = a, kids = {}, size = 1, depth = 0, len = 0, z = 0 }
        local buf = mr("buffer", a + Off.att, 12)
        if type(buf) == "string" and #buf >= 12 then
            local x, y, z = up("<fff", buf)
            if x == x and y == y and z == z then
                node.len = math.sqrt(x * x + y * y + z * z)
                node.z = z
            end
        end
        local function add(c)
            node.kids[#node.kids + 1] = c
            node.size = node.size + c.size
            if c.depth + 1 > node.depth then node.depth = c.depth + 1 end
        end
        local list = class and kids(a)
        if list then
            for i = 1, #list do
                if mr("uintptr", list[i] + Off.class) == class then add(boneTree(nil, list[i], class)) end
            end
        elseif inst then
            for _, k in ipairs(inst:GetChildren()) do
                if k.ClassName == "Bone" then add(boneTree(k, k.Address, class)) end
            end
        end
        return node
    end

    local function biggest(node)
        local best
        if node then
            for _, k in ipairs(node.kids) do
                if not best or k.size > best.size then best = k end
            end
        end
        return best
    end

    local function deepest(kids, skip)
        local first, second
        for _, k in ipairs(kids) do
            if k ~= skip then
                if not first or k.depth > first.depth or (k.depth == first.depth and k.size > first.size) then
                    first, second = k, first
                elseif not second or k.depth > second.depth or (k.depth == second.depth and k.size > second.size) then
                    second = k
                end
            end
        end
        return first, second
    end

    local function rig(rootBone)
        local base = rootBone.Address
        local class = Off.kids and Off.class and mr("uintptr", base + Off.class) or nil
        local tree = boneTree(rootBone, base, type(class) == "number" and ptr(class) and class or nil)
        local hips
        local queue, at = { tree }, 1
        while queue[at] do
            local b = queue[at]
            at = at + 1
            local deep = 0
            for _, k in ipairs(b.kids) do
                if k.depth >= 4 then deep = deep + 1 end
                queue[#queue + 1] = k
            end
            if deep >= 3 then
                hips = b
                break
            end
        end
        if not hips then return nil end
        local spine = biggest(hips)
        local legA, legB = deepest(hips.kids, spine)
        if not spine or not legA or not legB or legA.depth < 4 or legB.depth < 4 then return nil end
        local thighA, thighB = biggest(legA), biggest(legB)
        if not thighA or not thighB or thighA.len < 0.5 or thighB.len < 0.5 then return nil end
        local chest
        local walk = spine
        for _ = 1, 6 do
            if not walk then break end
            local long = 0
            for _, k in ipairs(walk.kids) do
                if (k.z <= -0.03 or k.z >= 0.03) and k.depth >= 8 then long = long + 1 end
            end
            if long >= 2 then
                chest = walk
                break
            end
            walk = biggest(walk)
        end
        if not chest then return nil end
        local neck
        local sides = {}
        for _, k in ipairs(chest.kids) do
            if k.z > -0.03 and k.z < 0.03 then
                if not neck or k.size > neck.size then neck = k end
            else
                sides[#sides + 1] = k
            end
        end
        local armA, armB = deepest(sides, nil)
        local head = biggest(neck)
        if not neck or not head or not armA or not armB then return nil end
        local bones = {}
        for i = 1, NB do bones[i] = false end
        bones[1], bones[2], bones[3], bones[4] = head.a, neck.a, chest.a, hips.a
        local function arm(top, base)
            local shoulder = biggest(top)
            local elbow = biggest(biggest(shoulder))
            if not elbow then return end
            local wrist = elbow
            local nxt = biggest(wrist)
            while nxt and nxt.len >= 0.2 do
                wrist = nxt
                nxt = biggest(wrist)
            end
            bones[base], bones[base + 1] = shoulder.a, elbow.a
            if wrist ~= elbow then bones[base + 2] = wrist.a end
        end
        local function leg(top, base)
            local knee = biggest(biggest(top))
            local ankle = biggest(biggest(knee))
            local toes = biggest(ankle)
            bones[base] = top.a
            if knee then bones[base + 1] = knee.a end
            if ankle then bones[base + 2] = ankle.a end
            if toes then bones[base + 3] = toes.a end
        end
        arm(armA, 5)
        arm(armB, 8)
        leg(legA, 11)
        leg(legB, 15)
        return bones
    end

    local Failed = {}
    local function bind(list, now)
        local want
        for i = 1, #list do
            local inst = list[i].inst
            if inst and not E.models[inst] and now - (Failed[inst] or -10) >= 5 then
                want = want or {}
                want[inst] = true
            end
        end
        if not want or now - Timer.scan < 0.15 then return end
        Timer.scan = now
        local insts
        for i, a in ipairs(children(workspace, WS)) do
            if want[a] then
                insts = insts or workspace:GetChildren()
                local child = pick(insts, i, a)
                if not child then return end
                local built = false
                for _, part in ipairs(child:GetChildren()) do
                    local first = part:FindFirstChildOfClass("Bone")
                    if first then
                        local prim = mr("uintptr", part.Address + Off.prim)
                        if type(prim) == "number" and prim > 65536 then
                            local bones = rig(first)
                            if bones then
                                E.models[a] = { prim = prim, b = bones, bad = 0 }
                                built = true
                            end
                        end
                        break
                    end
                end
                if not built then Failed[a] = now end
                return
            end
        end
    end

    local Held, Occ = {}, {}
    local pose, where
    local Fight = { k = 0.004, sign = 1, x = {}, y = {}, cx = 0, cy = 0, speed = 2100, drop = 35, auto = true, gap = 0.1, gunAt = -10, wait = 0 }
    do
        local STUD = 0.28
        local rad, sqrt, exp = math.rad, math.sqrt, math.exp
        local AIMS = { Head = { 1 }, Neck = { 2 }, Chest = { 3 }, Closest = { 1, 2, 3, 4 } }

        function Fight.key(kb, on)
            if not on or not kb then return false end
            if kb.Mode == ALWAYS then return true end
            return kb.Key ~= nil and kb.State == true
        end

        function Fight.wanted()
            return Cfg.aim or Cfg.trig or false
        end

        function Fight.gun()
            local core = Shared.Core
            if not core or not Off.ready then return end
            local map, _, tool = core.view()
            if not map or not tool then return end
            for _, row in ipairs((core.rows(map))) do
                if row.key == tool and row.tt == Tag.tab then
                    local _, f = core.rows(row.v)
                    if not f.cfg or f.cfg.tt ~= Tag.tab then return end
                    if f.cfg.v == Fight.cfg then return end
                    local _, c = core.rows(f.cfg.v)
                    local _, o = core.rows(c.orig and c.orig.tt == Tag.tab and c.orig.v)
                    local _, b = core.rows(o.ballistics and o.ballistics.tt == Tag.tab and o.ballistics.v)
                    local v = b.muzzleVelocity and b.muzzleVelocity.num
                    if not v or v < 50 or v > 5000 then return end
                    local s = b.muzzleVelocityScale and b.muzzleVelocityScale.num or 1
                    local g = b.gravityScale and b.gravityScale.num or 1
                    Fight.speed = v * 39.37 * s * 0.0907142857
                    Fight.drop = 386 * 0.0907142857 * g
                    Fight.auto = c.fireMode ~= nil and c.fireMode.tt == Tag.str and core.str(c.fireMode.v) == "Auto"
                    local gap = c.fireInterval and c.fireInterval.num or 0.1
                    Fight.gap = gap > 0.05 and gap < 3 and gap or 0.1
                    Fight.cfg = f.cfg.v
                    return
                end
            end
        end

        function Fight.up()
            if not Fight.down then return end
            Fight.down = false
            pcall(mouse1release)
        end

        function Fight.idle()
            Fight.up()
            Fight.lock, Fight.sent, Fight.on = nil, nil, nil
            Fight.cx, Fight.cy = 0, 0
        end

        function Fight.hide()
            if Fight.ring and Fight.ringOn then
                Fight.ringOn = false
                Fight.ring.Visible = false
            end
        end

        function Fight.stop()
            Fight.idle()
            if Fight.ring then
                kill(Fight.ring)
                Fight.ring = nil
            end
        end

        function Fight.circle(x, y)
            if not (Cfg.aim and Cfg.aim_ring) then
                Fight.hide()
                return
            end
            local r = Fight.ring
            if not r then
                r = Drawing.new("Circle")
                r.Filled = false
                r.Thickness = 1
                r.NumSides = 64
                Fight.ring = r
                Fight.rx, Fight.ry, Fight.rr, Fight.rc, Fight.ra = nil, nil, nil, nil, nil
            end
            x, y = floor(x + 0.5), floor(y + 0.5)
            if x ~= Fight.rx or y ~= Fight.ry then
                Fight.rx, Fight.ry = x, y
                r.Position = Vector2.new(x, y)
            end
            if Fight.rr ~= Cfg.aim_fov then
                Fight.rr = Cfg.aim_fov
                r.Radius = Cfg.aim_fov
            end
            if Fight.rc ~= Cfg.aim_ring_color then
                Fight.rc = Cfg.aim_ring_color
                r.Color = Cfg.aim_ring_color
            end
            if Fight.ra ~= Cfg.aim_ring_alpha then
                Fight.ra = Cfg.aim_ring_alpha
                r.Transparency = Cfg.aim_ring_alpha
            end
            if not Fight.ringOn then
                Fight.ringOn = true
                r.Visible = true
            end
        end

        function Fight.seen(ent, dist, now)
            if dist < 20 then return true end
            if not ent.strike or now - (ent.checkAt or -10) > 0.5 then return false end
            local buf = mr("buffer", ent.strike, Off.vsize)
            if type(buf) ~= "string" or #buf < Off.vsize then return false end
            local _, _, tt = up(Off.vform, buf)
            return tt == Tag.num and up("<d", buf) == 0
        end

        function Fight.far(ent, dist, now)
            return dist >= 170 and (not ent.strike or now - (ent.checkAt or -10) > 0.5)
        end

        function Fight.track(ent, x, y, z, now)
            local at = ent.velAt
            if not at or now - at > 0.3 then
                ent.velAt, ent.vx, ent.vy, ent.vz = now, 0, 0, 0
                ent.lx, ent.ly, ent.lz = x, y, z
                return
            end
            local dt = now - at
            if dt < 0.03 then return end
            local vx, vy, vz = (x - ent.lx) / dt, (y - ent.ly) / dt, (z - ent.lz) / dt
            ent.velAt, ent.lx, ent.ly, ent.lz = now, x, y, z
            if vx * vx + vy * vy + vz * vz > 14400 then
                ent.vx, ent.vy, ent.vz = 0, 0, 0
                return
            end
            local a = 1 - exp(-dt / 0.08)
            ent.vx = ent.vx + (vx - ent.vx) * a
            ent.vy = ent.vy + (vy - ent.vy) * a
            ent.vz = ent.vz + (vz - ent.vz) * a
        end

        function Fight.point(ent, i, cam, lead)
            local x = ent.bx[i]
            if not x then return nil end
            local y, z = ent.by[i], ent.bz[i]
            if i == 1 then y = y + 0.4 end
            if lead then
                local dx, dy, dz = x - cam.x, y - cam.y, z - cam.z
                local t = sqrt(dx * dx + dy * dy + dz * dz) / Fight.speed
                x = x + (ent.vx or 0) * t
                y = y + (ent.vy or 0) * t + 0.5 * Fight.drop * t * t
                z = z + (ent.vz or 0) * t
            end
            return x, y, z
        end

        function Fight.near(cam, ax, ay, az, bx, by, bz, r)
            ax, ay, az, bx, by, bz = ax - cam.x, ay - cam.y, az - cam.z, bx - cam.x, by - cam.y, bz - cam.z
            local ux, uy, uz = bx - ax, by - ay, bz - az
            local ad, ud = ax * cam.lx + ay * cam.ly + az * cam.lz, ux * cam.lx + uy * cam.ly + uz * cam.lz
            local px, py, pz = ax - ad * cam.lx, ay - ad * cam.ly, az - ad * cam.lz
            local qx, qy, qz = ux - ud * cam.lx, uy - ud * cam.ly, uz - ud * cam.lz
            local len = qx * qx + qy * qy + qz * qz
            local s = len > 1e-9 and -(px * qx + py * qy + pz * qz) / len or 0
            if s < 0 then s = 0 elseif s > 1 then s = 1 end
            if ad + ud * s <= 0 then return false end
            px, py, pz = px + qx * s, py + qy * s, pz + qz * s
            return px * px + py * py + pz * pz <= r * r
        end

        function Fight.touch(ent, cam)
            local lead = true
            local hx, hy, hz = Fight.point(ent, 1, cam, lead)
            if hx and Fight.near(cam, hx, hy, hz, hx, hy, hz, 0.55) then return true end
            if Cfg.trig_part == "Head" then return false end
            for i = 2, NL do
                local link = LINKS[i]
                local ax, ay, az = Fight.point(ent, link[1], cam, lead)
                local bx, by, bz = Fight.point(ent, link[2], cam, lead)
                if ax and bx and Fight.near(cam, ax, ay, az, bx, by, bz, i <= 3 and 0.65 or 0.28) then return true end
            end
            return false
        end

        function Fight.wrap(a)
            return (a + math.pi) % (2 * math.pi) - math.pi
        end

        function Fight.agree(list, value)
            list[#list + 1] = value
            if #list < 5 then return nil end
            local s = {}
            for i = 1, 5 do s[i] = list[i] end
            table.sort(s)
            local m = s[3]
            local slack = math.abs(m) * 0.12
            if s[4] - s[2] > slack or (s[5] - m > slack and m - s[1] > slack) then
                table.remove(list, 1)
                return nil
            end
            return m
        end

        function Fight.learn(sent, yaw, pitch)
            local ax, ay = math.abs(sent.x), math.abs(sent.y)
            if ax >= 1 and ax >= ay then
                local m = Fight.agree(Fight.x, Fight.wrap(yaw - sent.yaw) / sent.x)
                if m then
                    Fight.x = {}
                    if m > 0.00005 and m < 0.05 then Fight.k, Fight.known = m, true end
                end
            elseif ay >= 1 then
                local m = Fight.agree(Fight.y, (pitch - sent.pitch) / -sent.y)
                if m then
                    Fight.y = {}
                    if m < 0 then Fight.sign = -Fight.sign end
                    m = math.abs(m)
                    if m > 0.00005 and m < 0.05 then Fight.k, Fight.known = m, true end
                end
            end
        end

        function Fight.steer(cam, x, y, z, now)
            local yaw, pitch = math.atan2(cam.lx, -cam.lz), math.asin(math.clamp(cam.ly, -1, 1))
            local sent = Fight.sent
            if sent then
                local moved = math.abs(Fight.wrap(yaw - sent.yaw)) + math.abs(pitch - sent.pitch)
                local age = now - sent.at
                if moved < 1e-5 and age < 0.06 then return end
                Fight.sent = nil
                if moved >= 1e-5 and age < 0.1 and not ismouse1pressed() then Fight.learn(sent, yaw, pitch) end
            end
            local dx, dy, dz = x - cam.x, y - cam.y, z - cam.z
            local flat = sqrt(dx * dx + dz * dz)
            if flat < 0.01 then return end
            local dyaw = Fight.wrap(math.atan2(dx, -dz) - yaw)
            local dpitch = math.atan2(dy, flat) - pitch
            local dt = now - (Fight.last or 0)
            if dt > 0.05 then dt = 0.016 end
            Fight.last = now
            local smooth = Cfg.aim_smooth
            local gain = smooth <= 0 and 0.85 or math.min(1 - exp(-dt / (smooth * 0.015)), 0.85)
            if not Fight.known then gain = gain * 0.5 end
            local turn = sqrt(dyaw * dyaw + dpitch * dpitch) * gain
            local most = rad(12)
            if smooth > 0 then
                local ease = math.clamp((now - (Fight.lockAt or now)) / (smooth * 0.02), 0, 1)
                gain = gain * ease
                turn = turn * ease
                most = math.min(most, rad(900 / smooth) * dt)
            end
            if turn > most then gain = gain * most / turn end
            local sx = dyaw * gain / Fight.k + Fight.cx
            local sy = -dpitch * gain * Fight.sign / Fight.k + Fight.cy
            local ix, iy = floor(sx + 0.5), floor(sy + 0.5)
            Fight.cx, Fight.cy = sx - ix, sy - iy
            if ix == 0 and iy == 0 then return end
            mousemoverel(ix, iy)
            Fight.sent = { x = ix, y = iy * Fight.sign, yaw = yaw, pitch = pitch, k = Fight.k, at = now }
        end

        function Fight.fire(hit, now)
            if not hit then
                Fight.on = nil
                Fight.up()
                return
            end
            Fight.on = Fight.on or now
            if now - Fight.on < Cfg.trig_delay / 1000 then return end
            if Fight.down then
                if not Fight.auto and now - Fight.downAt >= 0.03 then
                    Fight.up()
                    Fight.wait = now + math.max(Fight.gap - 0.03, 0.03)
                end
            elseif now >= Fight.wait and not ismouse1pressed() then
                Fight.down, Fight.downAt = true, now
                mouse1press()
            end
        end

        function Fight.step(ents, now)
            local cam = eye(now)
            if not cam then
                Fight.idle()
                Fight.hide()
                return
            end
            local mid, front = W2S(V3(cam.x + cam.lx * 100, cam.y + cam.ly * 100, cam.z + cam.lz * 100))
            if not front then
                Fight.idle()
                Fight.hide()
                return
            end
            Fight.circle(mid.X, mid.Y)
            local free = isrbxactive() == true and Window.Visible ~= true
            local me = E.hp[MY]
            if me and me.phase and me.phase ~= "Alive" then free = false end
            local aim = free and Fight.key(Shared.AimKey, Cfg.aim)
            local trig = free and Fight.key(Shared.TrigKey, Cfg.trig)
            if not aim and not trig then
                Fight.idle()
                return
            end
            local mine = E.team[MY]
            local parts = AIMS[Cfg.aim_part] or AIMS.Head
            local best, bestAt, bx, by, bz, held, hx, hy, hz
            local spare, spareAt, fx, fy, fz
            local hit = false
            local range = math.max(aim and Cfg.aim_range or 0, trig and Cfg.trig_range or 0)
            local wide = aim and Cfg.aim_fov * 1.4 or 0
            local side = W2S(V3(cam.x + cam.lx * 100, cam.y + cam.ly * 100 + 10, cam.z + cam.lz * 100))
            local level = sqrt(math.max(1 - cam.ly * cam.ly, 0.05))
            local focal = math.abs(side.Y - mid.Y) * 10 / level * 1.3
            for uid, ent in pairs(ents) do
                local h = E.hp[uid]
                local ok = ent.inst ~= nil and not ent.rag and not E.inv[uid] and not (h and h.phase and h.phase ~= "Alive")
                if ok and mine ~= nil and E.team[uid] == mine then ok = false end
                if ok then
                    local wx, wy, wz = where(ent)
                    local dist, close = 0, false
                    if wx then
                        Fight.track(ent, wx, wy, wz, now)
                        local dx, dy, dz = wx - cam.x, wy - cam.y, wz - cam.z
                        dist = sqrt(dx * dx + dy * dy + dz * dz)
                        close = dist < 20
                        if not close and dist * STUD <= range and dx * cam.lx + dy * cam.ly + dz * cam.lz > 0 then
                            local s = W2S(V3(wx, wy, wz))
                            local ox, oy = s.X - mid.X, s.Y - mid.Y
                            local most = wide + focal * 9 / dist
                            close = ox * ox + oy * oy <= most * most
                        end
                    end
                    if close then wx = pose(ent) end
                    if close and wx and ent.posed then
                        local clear
                        if aim and dist * STUD <= (Cfg.aim_near and math.min(Cfg.aim_range, 50) or Cfg.aim_range) then
                            local px, py, pz, near
                            for i = 1, #parts do
                                local x, y, z = Fight.point(ent, parts[i], cam, Cfg.aim_lead)
                                if x then
                                    local s, on = W2S(V3(x, y, z))
                                    if on then
                                        local ox, oy = s.X - mid.X, s.Y - mid.Y
                                        local d = sqrt(ox * ox + oy * oy)
                                        if not near or d < near then near, px, py, pz = d, x, y, z end
                                    end
                                end
                            end
                            local reach = Cfg.aim_fov * (Fight.lock == uid and 1.4 or 1)
                            if near and near <= reach then
                                clear = Fight.seen(ent, dist, now)
                                if clear or not Cfg.aim_seen then
                                    if Fight.lock == uid then held, hx, hy, hz = uid, px, py, pz end
                                    if not bestAt or near < bestAt then best, bestAt, bx, by, bz = uid, near, px, py, pz end
                                elseif not Cfg.aim_near and Fight.far(ent, dist, now) then
                                    local rank = Fight.lock == uid and -1 or near
                                    if not spareAt or rank < spareAt then spare, spareAt, fx, fy, fz = uid, rank, px, py, pz end
                                end
                            end
                        end
                        if trig and not hit and dist * STUD <= Cfg.trig_range and Fight.touch(ent, cam) then
                            if clear == nil then clear = Fight.seen(ent, dist, now) end
                            hit = clear or not Cfg.trig_seen
                        end
                    end
                end
            end
            if held then best, bx, by, bz = held, hx, hy, hz end
            if not best and spare then best, bx, by, bz = spare, fx, fy, fz end
            if Fight.lock ~= best then
                Fight.lock, Fight.lockAt = best, now
                Fight.cx, Fight.cy = 0, 0
            end
            if aim and best then
                Fight.steer(cam, bx, by, bz, now)
            else
                Fight.sent = nil
            end
            Fight.fire(trig and hit, now)
        end
    end

    local function refresh(now)
        if now - (Timer.link or 0) >= 1 then
            Timer.link = now
            extras()
            relink()
        end
        local seen = {}
        if not each(E.chars, onUser, seen) then return end
        local list = {}
        local held = {}
        for uid, rec in pairs(seen) do
            if uid ~= MY then
                local item = { uid = uid, rag = false }
                each(rec, onRecord, item)
                if item.cm then
                    each(item.cm, onModel, item)
                    if Fight.wanted() or Cfg.vis then
                        local cap, arr = mr("int", item.cm + Off.cap), mr("uintptr", item.cm + Off.arr)
                        if type(cap) == "number" and cap >= 1 and cap < 64 and type(arr) == "number" and ptr(arr) then item.strike = arr end
                        local last = Occ[uid]
                        if not last then
                            last = { v = item.occ, at = -10 }
                            Occ[uid] = last
                        elseif last.v ~= item.occ then
                            last.v, last.at = item.occ, now
                        end
                        item.checkAt = last.at
                    end
                end
                item.inst = item.ud and mr("uintptr", item.ud + Off.ud) or nil
                local gun = item.gun and mr("uintptr", item.gun + Off.ud) or nil
                if gun then held[gun] = true end
                if not item.body then
                    Held[uid] = nil
                elseif Cfg.weapon then
                    local w = Held[uid]
                    if not w or now - w.at >= 0.5 then
                        local got = {}
                        each(item.body, onBody, got)
                        w = { at = now, name = got.weapon }
                        Held[uid] = w
                    end
                    item.weapon = w.name
                end
                list[#list + 1] = item
            end
        end
        local snap = latest()
        if snap then
            local ctx, ghosts = {}, {}
            each(snap, onSnap, ctx)
            if E.snapTime == nil then
                E.snapTime = ctx.time
            elseif ctx.time ~= E.snapTime then
                E.snapTime = ctx.time
                E.snapAt = now
            end
            if ctx.data and E.snapAt and now - E.snapAt < 1 then each(ctx.data, onUser, ghosts) end
            for uid, rec in pairs(ghosts) do
                if uid ~= MY and not seen[uid] then
                    local item = { uid = uid, rag = false }
                    each(rec, onGhost, item)
                    list[#list + 1] = item
                end
            end
        end
        bind(list, now)
        local tbl = storeTable()
        if tbl then
            local users, fresh = {}, {}
            if each(tbl, onUser, users) then
                for uid, rec in pairs(users) do
                    local h = {}
                    each(rec, onLife, h)
                    fresh[uid] = h
                end
                E.hp = fresh
            end
        end
        if now - Timer.team >= 1 then
            Timer.team = now
            local users, fresh, names, inv = {}, {}, {}, {}
            if each(E.players, onUser, users) then
                for uid, rec in pairs(users) do
                    local t = {}
                    each(rec, onTeam, t)
                    fresh[uid] = t.team
                    names[uid] = t.name
                    inv[uid] = t.inv
                end
                if E.sides then
                    fresh = {}
                    each(E.sides, onMark, fresh)
                end
                E.team, E.names, E.inv = fresh, names, inv
            end
        end
        if now - Timer.strings >= 30 then
            Timer.strings = now
            Str = {}
        end
        E.held = held
        E.pub = list
    end

    function where(ent)
        if ent.whereAt == E.now then return ent.wx, ent.wy, ent.wz end
        local wx, wy, wz
        if ent.posAddr then
            local pb = mr("buffer", ent.posAddr, 12)
            if type(pb) == "string" and #pb >= 12 then
                wx, wy, wz = up("<fff", pb)
                if wx ~= wx or wy < -300 then wx = nil end
            end
        elseif ent.gx then
            wx, wy, wz = ent.gx, ent.gy, ent.gz
            if wx ~= wx or wy < -300 then wx = nil end
        end
        ent.whereAt, ent.wx, ent.wy, ent.wz = E.now, wx, wy, wz
        return wx, wy, wz
    end

    function pose(ent)
        local M = ent.model
        if not M and ent.inst then
            M = E.models[ent.inst]
            ent.model = M
        end
        local wx, wy, wz = where(ent)
        if M and wx then
            local now = E.now
            if now - (ent.poseAt or 0) >= POSE then
                ent.poseAt = now
                ent.posed = false
                local bxs, bys, bzs = ent.bx, ent.by, ent.bz
                if not bxs then
                    bxs, bys, bzs = {}, {}, {}
                    ent.bx, ent.by, ent.bz = bxs, bys, bzs
                end
                local buf = mr("buffer", M.prim + Off.rot, 48)
                if type(buf) == "string" and #buf >= 48 then
                    local r00, r01, r02, r10, r11, r12, r20, r21, r22, px, py, pz = up("<ffffffffffff", buf)
                    local near = false
                    local hip = M.b[4]
                    if hip and py == py then
                        local hb = mr("buffer", hip + Off.bone, 12)
                        if type(hb) == "string" and #hb >= 12 then
                            local x, y, z = up("<fff", hb)
                            local dx = wx - (px + r00 * x + r01 * y + r02 * z)
                            local dy = wy + 1.2 - (py + r10 * x + r11 * y + r12 * z)
                            local dz = wz - (pz + r20 * x + r21 * y + r22 * z)
                            near = x == x and dx == dx and dy == dy and dz == dz
                            if near and (dx * dx + dz * dz > 9 or dy > 3 or dy < -3) then
                                px, py, pz = px + dx, py + dy, pz + dz
                            end
                        end
                    end
                    if near then
                        ent.posed = true
                        local good = 0
                        local bones = M.b
                        for i = 1, NB do
                            local a = bones[i]
                            local keep = false
                            if a then
                                local bb = mr("buffer", a + Off.bone, 12)
                                if type(bb) == "string" and #bb >= 12 then
                                    local x, y, z = up("<fff", bb)
                                    if x == x and x > -100000 and x < 100000 and y > -100000 and y < 100000 and z > -100000 and z < 100000 then
                                        good = good + 1
                                        local bx = px + r00 * x + r01 * y + r02 * z
                                        local by = py + r10 * x + r11 * y + r12 * z
                                        local bz = pz + r20 * x + r21 * y + r22 * z
                                        local ex, ey, ez = bx - wx, by - wy - 1.2, bz - wz
                                        if ex > -7 and ex < 7 and ey > -7 and ey < 7 and ez > -7 and ez < 7 then
                                            bxs[i], bys[i], bzs[i] = bx, by, bz
                                            keep = true
                                        end
                                    end
                                end
                            end
                            if not keep then bxs[i] = false end
                        end
                        if good == 0 then
                            M.bad = M.bad + 1
                            if M.bad > 60 then
                                E.models[ent.inst] = nil
                                ent.model = nil
                            end
                        else
                            M.bad = 0
                        end
                    end
                end
            end
        end
        return wx, wy, wz, M
    end

    local function draw(ent, h)
        local placed = false
        local minx, miny, maxx, maxy
        local wx, wy, wz = where(ent)
        if wx then
            local _, a = W2S(V3(wx, wy, wz))
            if not a then
                local _, b = W2S(V3(wx, wy + 3.7, wz))
                local _, c = W2S(V3(wx, wy - 2.5, wz))
                if not b and not c then
                    local cam = eye(E.now)
                    local dx, dy, dz = wx - (cam and cam.x or wx), wy - (cam and cam.y or wy), wz - (cam and cam.z or wz)
                    if dx * dx + dy * dy + dz * dz > 400 then
                        hideLines(ent)
                        hideBar(ent)
                        return
                    end
                end
            end
        end
        local M
        wx, wy, wz, M = pose(ent)
        local lit = false
        if Cfg.vis and wx and E.cx and ent.inst then
            if E.now - (ent.litAt or -1) >= 0.05 then
                ent.litAt = E.now
                local mine = E.team[MY]
                local dx, dy, dz = wx - E.cx, wy - E.cy, wz - E.cz
                ent.lit = not (mine ~= nil and E.team[ent.uid] == mine) and Fight.seen(ent, math.sqrt(dx * dx + dy * dy + dz * dz), E.now)
            end
            lit = ent.lit
        end
        if M and wx then
            if ent.posed then
                placed = true
                local bxs, bys, bzs = ent.bx, ent.by, ent.bz
                for i = 1, NB do
                    local bx = bxs[i]
                    local on = false
                    if bx then
                        local by, bz = bys[i], bzs[i]
                        local sv, vs = W2S(V3(bx, by, bz))
                        if vs then
                            on = true
                            local sx, sy = sv.X, sv.Y
                            SX[i], SY[i] = floor(sx + 0.5), floor(sy + 0.5)
                            if not minx then
                                minx, maxx, miny, maxy = sx, sx, sy, sy
                            else
                                if sx < minx then minx = sx elseif sx > maxx then maxx = sx end
                                if sy < miny then miny = sy elseif sy > maxy then maxy = sy end
                            end
                            if i == 1 then
                                local tv, ton = W2S(V3(bx, by + 0.9, bz))
                                if ton and tv.Y < miny then miny = tv.Y end
                            end
                        end
                    end
                    OK[i] = on
                end
            end
        end
        if Cfg.skeleton and placed and minx then
            local lines = ent.lines
            if not lines then
                lines = {}
                for i = 1, NL do lines[i] = line() end
                ent.lines = lines
            end
            ent.linesOn = true
            local color, alpha = lit and Cfg.vis_color or Cfg.skeleton_color, lit and Cfg.vis_alpha or Cfg.skeleton_alpha
            for i = 1, NL do
                local link = LINKS[i]
                local a, b = link[1], link[2]
                local d = lines[i]
                if OK[a] and OK[b] then
                    seg(d, SX[a], SY[a], SX[b], SY[b])
                    col(d, color)
                    alp(d, alpha)
                    vis(d, true)
                else
                    vis(d, false)
                end
            end
        else
            hideLines(ent)
        end
        local x0, y0, x1, y1
        if placed and minx and maxy - miny >= 6 then
            local tall = maxy - miny
            local pad = tall * 0.08
            local wide = maxx - minx + pad * 2
            if wide < tall * 0.4 then wide = tall * 0.4 end
            local mid = (minx + maxx) * 0.5
            x0, x1, y0, y1 = mid - wide * 0.5, mid + wide * 0.5, miny, maxy + pad * 0.5
        elseif not minx and wx then
            local fv, fon = W2S(V3(wx, wy - 2.5, wz))
            local tv, ton = W2S(V3(wx, wy + 3.7, wz))
            if fon and ton and fv.Y - tv.Y >= 6 then
                local tall = fv.Y - tv.Y
                x0, x1, y0, y1 = fv.X - tall * 0.22, fv.X + tall * 0.22, tv.Y, fv.Y
            end
        end
        if not x0 or not E.info then
            hideBar(ent)
            return
        end
        local bx, by = floor(x0 + 0.5), floor(y0 + 0.5)
        local bw, bh = floor(x1 - x0 + 0.5), floor(y1 - y0 + 0.5)
        if bw < 2 then bw = 2 end
        if bh < 3 then
            hideBar(ent)
            return
        end
        x0, y0 = bx, by
        local mid = bx + floor(bw / 2)
        local d = info(ent)
        ent.barOn = true
        local full = Cfg.box and not Cfg.box_corners
        local cut = Cfg.box and Cfg.box_corners
        if cut then
            corners(d)
            local a, c = lit and Cfg.vis_alpha or Cfg.box_alpha, lit and Cfg.vis_color or Cfg.box_color
            local lw, lh = floor(bw / 4), floor(bh / 4)
            if lw < 3 then lw = 3 end
            if lh < 3 then lh = 3 end
            local rx, ry = bx + bw - 1, by + bh - 1
            local q = Q
            q[1], q[2], q[3], q[4] = bx, by, lw, 1
            q[5], q[6], q[7], q[8] = bx, by, 1, lh
            q[9], q[10], q[11], q[12] = rx - lw + 1, by, lw, 1
            q[13], q[14], q[15], q[16] = rx, by, 1, lh
            q[17], q[18], q[19], q[20] = bx, ry, lw, 1
            q[21], q[22], q[23], q[24] = bx, ry - lh + 1, 1, lh
            q[25], q[26], q[27], q[28] = rx - lw + 1, ry, lw, 1
            q[29], q[30], q[31], q[32] = rx, ry - lh + 1, 1, lh
            for i = 1, 8 do
                local k = (i - 1) * 4
                local e = d.cb[i]
                rect(e, q[k + 1] - 1, q[k + 2] - 1, q[k + 3] + 2, q[k + 4] + 2)
                alp(e, a)
                vis(e, true)
                e = d.cf[i]
                rect(e, q[k + 1], q[k + 2], q[k + 3], q[k + 4])
                col(e, c)
                alp(e, a)
                vis(e, true)
            end
        elseif d.cb then
            for i = 1, 8 do
                vis(d.cb[i], false)
                vis(d.cf[i], false)
            end
        end
        if full then
            local a = lit and Cfg.vis_alpha or Cfg.box_alpha
            rect(d.box, bx, by, bw, bh)
            col(d.box, lit and Cfg.vis_color or Cfg.box_color)
            alp(d.box, a)
            vis(d.box, true)
            rect(d.boxo, bx - 1, by - 1, bw + 2, bh + 2)
            alp(d.boxo, a)
            vis(d.boxo, true)
            rect(d.boxi, bx + 1, by + 1, bw - 2, bh - 2)
            alp(d.boxi, a)
            vis(d.boxi, true)
        else
            vis(d.boxo, false)
            vis(d.box, false)
            vis(d.boxi, false)
        end
        if Cfg.health and h and h.hp and h.max and h.max > 0 then
            local frac = h.hp / h.max
            if frac < 0 then frac = 0 elseif frac > 1 then frac = 1 end
            local fh = floor(bh * frac + 0.5)
            local a = Cfg.health_alpha
            rect(d.bg, bx - 6, by - 1, 4, bh + 2)
            alp(d.bg, a)
            vis(d.bg, true)
            rect(d.fill, bx - 5, by + bh - fh, 2, fh)
            col(d.fill, hpColor(frac))
            alp(d.fill, a)
            vis(d.fill, true)
        else
            vis(d.bg, false)
            vis(d.fill, false)
        end
        local uid = ent.uid
        local label = Cfg.name and E.names[uid] or nil
        if label then
            txt(d.name, label)
            col(d.name, lit and Cfg.vis_color or Cfg.name_color)
            alp(d.name, lit and Cfg.vis_alpha or Cfg.name_alpha)
            pos(d.name, mid, y0 - 12)
            vis(d.name, true)
        else
            vis(d.name, false)
        end
        local yb = y0 + bh + 8
        if Cfg.distance and wx and E.cx then
            local dx, dy, dz = wx - E.cx, wy - E.cy, wz - E.cz
            local metres = floor(math.sqrt(dx * dx + dy * dy + dz * dz) * 0.28 + 0.5)
            if ent.metres ~= metres then
                ent.metres = metres
                txt(d.dist, metres .. "m")
            end
            pos(d.dist, mid, yb)
            vis(d.dist, true)
            yb = yb + 12
        else
            vis(d.dist, false)
        end
        local held = Cfg.weapon and ent.weapon or nil
        if held then
            txt(d.weapon, held)
            pos(d.weapon, mid, yb)
            vis(d.weapon, true)
        else
            vis(d.weapon, false)
        end
        local fy = y0 - 2
        if Cfg.flags and E.inv[uid] then
            pos(d.inv, x0 + bw + 5, fy)
            vis(d.inv, true)
            fy = fy + 11
        else
            vis(d.inv, false)
        end
        if Cfg.flags and uid < 0 then
            pos(d.bot, x0 + bw + 5, fy)
            vis(d.bot, true)
        else
            vis(d.bot, false)
        end
    end

    local Drops = { items = {}, pool = {}, at = 0, shown = false, stamp = 0 }
    Drops.names = {
        [51003] = "M4", [51004] = "X12", [51005] = "Vector", [51006] = "DesertEagle", [51007] = "AK",
        [51008] = "Bryson890", [51009] = "Icarus556", [51010] = "Signal50", [51011] = "EBR14", [51012] = "HCR56",
        [51013] = "MCPR300", [51014] = "Minibak", [51015] = "Basilisk", [51016] = "Lockwood300", [51017] = "Vel46",
        [51018] = "FTacSiege", [51020] = "M7", [51021] = "FnScarL", [51022] = "LAB330", [51023] = "BASP",
        [51024] = "SO14", [51025] = "LachmannSub", [51026] = "Kastov74u", [51027] = "P890", [51028] = "MXGuardian",
    }
    local function dropWipe(kit)
        kill(kit.label.o)
        kill(kit.dist.o)
        for i = 1, 4 do
            kill(kit.label.sh[i])
            kill(kit.dist.sh[i])
        end
    end
    local function dropScan()
        local list, kinds = {}, {}
        local names = Drops.names
        local old = Drops.kinds or kinds
        local dirs, wasDirs = {}, Drops.dirs or {}
        local insts
        for i, fa in ipairs(children(workspace, WS)) do
            local folder = wasDirs[fa]
            if folder == nil then
                insts = insts or workspace:GetChildren()
                local c = pick(insts, i, fa)
                if c then folder = c.ClassName == "Folder" and c or false end
            end
            dirs[fa] = folder
            if folder then
                local models
                for j, a in ipairs(children(folder, fa)) do
                    local d = old[a]
                    if not d then
                        models = models or folder:GetChildren()
                        local model = pick(models, j, a)
                        d = { kind = "none" }
                        if model and model.ClassName == "Model" then
                            local body = model:FindFirstChild("Body")
                            if body then
                                d.kind, d.part = "ammo", body.Address
                            else
                                local root = model:FindFirstChild("Root")
                                local id = root and model:GetAttribute("GunsmithItemId")
                                if id then d.kind, d.part, d.id = "gun", root.Address, id end
                            end
                        end
                    end
                    kinds[a] = d
                    if d.kind == "ammo" then
                        if Cfg.ammo then
                            local x, y, z = spot(d.part)
                            if x then list[#list + 1] = { a = a, x = x, y = y, z = z, gun = false, label = "Ammo" } end
                        end
                    elseif d.kind == "gun" and Cfg.gun then
                        local x, y, z = spot(d.part)
                        if x and y > -300 then
                            list[#list + 1] = { a = a, x = x, y = y, z = z, gun = true, label = names[d.id] or "Weapon" }
                        end
                    end
                end
            end
        end
        Drops.dirs = dirs
        Drops.kinds = kinds
        Drops.pub = list
    end
    local function dropHide(it)
        vis(it.label, false)
        vis(it.dist, false)
    end
    local function dropDraw()
        local items = Drops.items
        if not (Cfg.ammo or Cfg.gun) or clock() - E.beat >= 1 then
            if Drops.shown then
                Drops.shown = false
                for _, it in pairs(items) do dropHide(it) end
            end
            return
        end
        Drops.shown = true
        local list = Drops.pub
        if list and list ~= Drops.cur then
            Drops.cur = list
            local stamp = Drops.stamp + 1
            Drops.stamp = stamp
            for i = 1, #list do
                local src = list[i]
                local it = items[src.a]
                if not it then
                    it = table.remove(Drops.pool)
                    if it then
                        it.metres = nil
                    else
                        it = { label = text(13, true, WHITE), dist = text(13, true, WHITE) }
                    end
                    items[src.a] = it
                end
                it.x, it.y, it.z, it.stamp, it.gun = src.x, src.y, src.z, stamp, src.gun
                txt(it.label, src.label)
            end
            for a, it in pairs(items) do
                if it.stamp ~= stamp then
                    dropHide(it)
                    Drops.pool[#Drops.pool + 1] = it
                    items[a] = nil
                end
            end
        end
        local cx, cy, cz
        if Cfg.ammo_distance or Cfg.gun_distance then
            local cam = eye(E.now)
            if cam then cx, cy, cz = cam.x, cam.y, cam.z end
        end
        for _, it in pairs(items) do
            local gun = it.gun
            local enabled, named, ranged, color, alpha
            if gun then
                enabled, named, ranged, color, alpha = Cfg.gun, Cfg.gun_text, Cfg.gun_distance, Cfg.gun_color, Cfg.gun_alpha
            else
                enabled, named, ranged, color, alpha = Cfg.ammo, Cfg.ammo_text, Cfg.ammo_distance, Cfg.ammo_color, Cfg.ammo_alpha
            end
            local sv, on
            if enabled then sv, on = W2S(V3(it.x, it.y, it.z)) end
            if on then
                local x, y = floor(sv.X + 0.5), floor(sv.Y + 0.5)
                if named then
                    pos(it.label, x, y)
                    col(it.label, color)
                    alp(it.label, alpha)
                    vis(it.label, true)
                    y = y + 12
                else
                    vis(it.label, false)
                end
                if cx and ranged then
                    local dx, dy, dz = it.x - cx, it.y - cy, it.z - cz
                    local metres = floor(math.sqrt(dx * dx + dy * dy + dz * dz) * 0.28 + 0.5)
                    if it.metres ~= metres then
                        it.metres = metres
                        txt(it.dist, metres .. "m")
                    end
                    pos(it.dist, x, y)
                    col(it.dist, color)
                    alp(it.dist, alpha)
                    vis(it.dist, true)
                else
                    vis(it.dist, false)
                end
            else
                dropHide(it)
            end
        end
    end

    local SMOKE_LIFE = 21
    local SMOKE_COLOR, FLY_COLOR = Color3.fromRGB(200, 200, 200), Color3.fromRGB(255, 235, 120)
    local Nades = { items = {}, known = {}, fuses = {}, pool = {}, at = 0, shown = false, stamp = 0 }
    local function nadeWipe(kit)
        kill(kit.label.o)
        kill(kit.dist.o)
        kill(kit.bg.o)
        kill(kit.fill.o)
        for i = 1, 4 do
            kill(kit.label.sh[i])
            kill(kit.dist.sh[i])
        end
    end
    local SKIP = { kind = "skip", tries = 99 }
    local function nadeScan(now)
        local known, list, seen = Nades.known, {}, {}
        local heldNow = E.held
        local insts
        for i, a in ipairs(children(workspace, WS)) do
            seen[a] = true
            local k = known[a]
            if not k then
                insts = insts or workspace:GetChildren()
                local c = pick(insts, i, a)
                local class = c and c.ClassName
                if class == "Model" or class == "Part" then
                    k = { born = now, tries = 0, model = class == "Model", c = c }
                else
                    k = SKIP
                end
                known[a] = k
            end
            if not k.kind and k.tries < 12 then
                k.tries = k.tries + 1
                local c = k.c
                if k.model then
                    local kids = c:GetChildren()
                    if #kids > 4 then
                        k.kind = "skip"
                    elseif #kids > 0 then
                        local root, mesh
                        local meshes, human = 0, false
                        for _, kid in ipairs(kids) do
                            local class = kid.ClassName
                            if class == "Humanoid" then
                                human = true
                            elseif class == "MeshPart" then
                                mesh = kid
                                meshes = meshes + 1
                            elseif kid.Name == "Root" then
                                root = kid
                            end
                        end
                        if human or meshes ~= 1 or not root then
                            k.kind = "skip"
                        else
                            local name = mesh.Name
                            local label
                            if string.find(name, "Flash", 1, true) then
                                label = "Flash"
                            elseif string.find(name, "Smoke", 1, true) then
                                label = "Smoke"
                            end
                            if label then
                                k.kind, k.label, k.part = "fly", label, root.Address
                            else
                                k.kind = "skip"
                            end
                        end
                    end
                elseif c:FindFirstChildOfClass("UnionOperation") then
                    local p = c.Position
                    if p then k.kind, k.x, k.y, k.z = "smoke", p.X, p.Y, p.Z end
                end
            end
            local kind = k.kind
            if kind == "fly" then
                if not (heldNow and heldNow[a]) then
                    local x, y, z = spot(k.part)
                    if x then
                        list[#list + 1] = { id = a, label = k.label, color = FLY_COLOR, part = k.part, x = x, y = y, z = z, seen = k.born }
                    end
                end
            elseif kind == "smoke" then
                list[#list + 1] = { id = a, label = "Smoke", color = SMOKE_COLOR, x = k.x, y = k.y, z = k.z, born = k.born, life = SMOKE_LIFE }
            end
        end
        for a in pairs(known) do
            if not seen[a] then known[a] = nil end
        end
        if E.throws then
            local records, live = {}, {}
            if each(E.throws, onAny, records) then
                local gnow
                if E.clockNode then
                    local g = mr("double", E.clockNode)
                    if type(g) == "number" and g == g then gnow = g end
                end
                for i = 1, #records do
                    local t = {}
                    each(records[i], onThrow, t)
                    if t.kind == "Spawn" and t.item == 53001 and t.id and t.time and t.deadline then
                        live[t.id] = true
                        local f = Nades.fuses[t.id]
                        if not f then
                            f = { first = now }
                            Nades.fuses[t.id] = f
                        end
                        if f.rec ~= records[i] then
                            f.rec = records[i]
                            local guess = t.time - now
                            if not Nades.offset or guess > Nades.offset then Nades.offset = guess end
                        end
                        local left
                        if gnow and gnow - t.time > -1 and gnow - t.time < 4 then
                            left = t.deadline - gnow
                        else
                            left = t.deadline - (now + Nades.offset)
                        end
                        f.ends = now + left
                        f.total = t.deadline - (t.start or t.time)
                    end
                end
            end
            for id in pairs(Nades.fuses) do
                if not live[id] then Nades.fuses[id] = nil end
            end
            local flying, fuses = {}, {}
            for i = 1, #list do
                if list[i].label == "Flash" and list[i].part then flying[#flying + 1] = list[i] end
            end
            for _, f in pairs(Nades.fuses) do fuses[#fuses + 1] = f end
            if #flying > 0 and #fuses > 0 then
                table.sort(flying, function(a, b) return a.seen < b.seen end)
                table.sort(fuses, function(a, b) return a.first < b.first end)
                for i = 1, #flying do
                    local f = fuses[i]
                    if f and f.total > 0 then flying[i].ends, flying[i].total = f.ends, f.total end
                end
            end
        end
        Nades.pub = list
    end
    local function nadeHide(it)
        vis(it.label, false)
        vis(it.dist, false)
        vis(it.bg, false)
        vis(it.fill, false)
    end
    local function nadeDraw()
        local items = Nades.items
        if not Cfg.nade or clock() - E.beat >= 1 then
            if Nades.shown then
                Nades.shown = false
                for _, it in pairs(items) do nadeHide(it) end
            end
            return
        end
        Nades.shown = true
        local list = Nades.pub
        if list and list ~= Nades.cur then
            Nades.cur = list
            local stamp = Nades.stamp + 1
            Nades.stamp = stamp
            for i = 1, #list do
                local src = list[i]
                local it = items[src.id]
                if not it then
                    it = table.remove(Nades.pool)
                    if it then
                        it.metres = nil
                    else
                        it = { label = text(13, true, WHITE), dist = text(13, true, WHITE), bg = square(13), fill = square(14) }
                    end
                    items[src.id] = it
                end
                it.x, it.y, it.z, it.stamp = src.x, src.y, src.z, stamp
                it.part, it.born, it.life, it.color = src.part, src.born, src.life, src.color
                it.ends, it.total = src.ends, src.total
                txt(it.label, src.label)
            end
            for id, it in pairs(items) do
                if it.stamp ~= stamp then
                    nadeHide(it)
                    Nades.pool[#Nades.pool + 1] = it
                    items[id] = nil
                end
            end
        end
        local cx, cy, cz
        if Cfg.nade_distance then
            local cam = eye(E.now)
            if cam then cx, cy, cz = cam.x, cam.y, cam.z end
        end
        local now = E.now or clock()
        for _, it in pairs(items) do
            if it.part then
                local x, y, z = spot(it.part)
                if x then it.x, it.y, it.z = x, y, z end
            end
            local sv, on = W2S(V3(it.x, it.y, it.z))
            if on then
                local x, y = floor(sv.X + 0.5), floor(sv.Y + 0.5)
                local color = it.color
                if Cfg.nade_text then
                    pos(it.label, x, y)
                    col(it.label, color)
                    vis(it.label, true)
                    y = y + 9
                else
                    vis(it.label, false)
                end
                local frac
                if it.ends then
                    frac = (it.ends - now) / it.total
                elseif it.life then
                    frac = 1 - (now - it.born) / it.life
                end
                if frac then
                    if frac < 0 then frac = 0 elseif frac > 1 then frac = 1 end
                    local fw = floor(24 * frac + 0.5)
                    rect(it.bg, x - 13, y, 26, 4)
                    vis(it.bg, true)
                    if fw > 0 then
                        rect(it.fill, x - 12, y + 1, fw, 2)
                        col(it.fill, color)
                        vis(it.fill, true)
                    else
                        vis(it.fill, false)
                    end
                    y = y + 12
                else
                    vis(it.bg, false)
                    vis(it.fill, false)
                    if Cfg.nade_text then y = y + 3 end
                end
                if cx then
                    local dx, dy, dz = it.x - cx, it.y - cy, it.z - cz
                    local metres = floor(math.sqrt(dx * dx + dy * dy + dz * dz) * 0.28 + 0.5)
                    if it.metres ~= metres then
                        it.metres = metres
                        txt(it.dist, metres .. "m")
                    end
                    pos(it.dist, x, y)
                    vis(it.dist, true)
                else
                    vis(it.dist, false)
                end
            else
                nadeHide(it)
            end
        end
    end

    local function wanted()
        E.info = Cfg.box or Cfg.health or Cfg.name or Cfg.flags or Cfg.weapon or Cfg.distance or false
        return E.info or Cfg.skeleton
    end

    local function active()
        local key = Shared.Key
        if not key then return true end
        if key.Mode == ALWAYS or not key.Key then return true end
        return key.State == true
    end

    local function render()
        if not E.alive then return end
        dropDraw()
        nadeDraw()
        if not E.ready then return end
        local ents = E.ents
        local alive = clock() - E.beat < 1
        local esp = wanted() and active() and alive
        local fight = Fight.wanted() and alive
        if not fight then
            Fight.idle()
            Fight.hide()
        end
        if not esp then
            if E.shown then
                E.shown = false
                for _, ent in pairs(ents) do
                    hideLines(ent)
                    hideBar(ent)
                end
            end
            if not fight then return end
        else
            E.shown = true
        end
        local list = E.pub
        if list and list ~= E.cur then
            E.cur = list
            local stamp = (E.stamp or 0) + 1
            E.stamp = stamp
            for i = 1, #list do
                local item = list[i]
                local uid = item.uid
                local ent = ents[uid]
                if not ent then
                    ent = spawn(uid)
                    ents[uid] = ent
                end
                ent.posAddr, ent.gx, ent.gy, ent.gz = item.posAddr, item.gx, item.gy, item.gz
                ent.rag, ent.weapon, ent.stamp = item.rag, item.weapon, stamp
                ent.strike, ent.checkAt = item.strike, item.checkAt
                if item.inst ~= ent.inst then
                    ent.inst = item.inst
                    ent.model = nil
                    ent.posed, ent.poseAt = false, nil
                end
            end
            for uid, ent in pairs(ents) do
                if ent.stamp ~= stamp then
                    drop(ent)
                    ents[uid] = nil
                end
            end
        end
        if fight then Fight.step(ents, E.now) end
        if not esp then return end
        E.cx = nil
        if Cfg.distance or Cfg.vis then
            local cam = eye(E.now)
            if cam then E.cx, E.cy, E.cz = cam.x, cam.y, cam.z end
        end
        local mine = E.team[MY]
        local hp = E.hp
        for uid, ent in pairs(ents) do
            local h = hp[uid]
            local show = not ent.rag or (h ~= nil and h.phase == "Alive")
            if show and h and h.phase and h.phase ~= "Alive" then show = false end
            if show and not Cfg.team and mine ~= nil and E.team[uid] == mine then show = false end
            if show then
                draw(ent, h)
            else
                hideLines(ent)
                hideBar(ent)
            end
        end
    end

    local API = { state = E }
    function API.stop()
        if not E.alive then return end
        E.alive = false
        if E.conn then
            pcall(function() E.conn:Disconnect() end)
            E.conn = nil
        end
        Fight.stop()
        for _, ent in pairs(E.ents) do drop(ent) end
        E.ents = {}
        for _, kit in ipairs(Pool) do wipe(kit) end
        Pool = {}
        for _, it in pairs(Drops.items) do dropWipe(it) end
        Drops.items = {}
        for _, kit in ipairs(Drops.pool) do dropWipe(kit) end
        Drops.pool = {}
        for _, it in pairs(Nades.items) do nadeWipe(it) end
        Nades.items = {}
        for _, kit in ipairs(Nades.pool) do nadeWipe(kit) end
        Nades.pool = {}
        if _G.AegisESP == API then _G.AegisESP = nil end
    end

    local function start(now)
        if E.failed or now - Timer.init < 0.5 then return end
        Timer.init = now
        if not Off.ready then
            local ok, why = feed()
            if not ok then
                E.failed = true
                tell("ESP is off: " .. tostring(why) .. ". Reload the script to try again.")
                return
            end
        end
        Timer.tries = Timer.tries + 1
        local ok, found = pcall(locate)
        if ok and found then
            E.ready = true
        elseif Timer.tries == 40 then
            tell("Player ESP is waiting: the game's player list was not found yet.")
        end
    end

    local Old = _G.AegisESP
    if type(Old) == "table" and type(Old.stop) == "function" then pcall(Old.stop) end
    _G.AegisESP = API

    E.beat = clock()

    local okc, conn = pcall(function()
        return game:GetService("RunService").RenderStepped:Connect(function()
            if E.rendering then return end
            local now = clock()
            if now - (E.now or 0) < GATE then return end
            E.now = now
            E.rendering = true
            local ok, err = pcall(render)
            E.rendering = false
            if not ok then report(err) end
        end)
    end)
    if okc then E.conn = conn end

    task.spawn(function()
        while E.alive do
            if Library.Unloaded or not Library.Running then
                API.stop()
                break
            end
            local now = clock()
            E.beat = now
            local any = wanted() or Fight.wanted()
            if (Cfg.ammo or Cfg.gun) and now - Drops.at >= 0.5 then
                Drops.at = now
                local ok, err = pcall(dropScan)
                if not ok then report(err) end
            end
            if Cfg.nade and now - Nades.at >= 0.05 then
                Nades.at = now
                local ok, err = pcall(nadeScan, now)
                if not ok then report(err) end
            end
            if Fight.wanted() and now - Fight.gunAt >= 1 then
                Fight.gunAt = now
                pcall(Fight.gun)
            end
            if not E.ready then
                start(now)
            elseif any and now - Timer.ents >= 0.1 then
                Timer.ents = now
                local ok, err = pcall(refresh, now)
                if not ok then report(err) end
            end
            task.wait((any or Cfg.ammo or Cfg.gun or Cfg.nade) and 0.03 or 0.25)
        end
    end)
end
