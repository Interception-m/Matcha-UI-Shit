local FONT = "System"
local TEXT_SIZE = 13
local WIDE_SPACES = true
local DEFAULT_TOGGLE_KEY = "Insert"
local TEXT_BASELINE = 10
local SMALL_TEXT_SIZE = 11
local USE_IMAGES = true
local CONFIG_DIR = "insomnia/configs"

local ImGui = (function()
local Players = game:GetService("Players")

local floor, min, max, abs = math.floor, math.min, math.max, math.abs
local sub, fmt = string.sub, string.format
local now = os.clock
local band = bit32.band

local function clamp(v, a, b)
    if v < a then return a elseif v > b then return b end
    return v
end

local V2 = {}
V2.__index = V2

local function ImVec2(x, y)
    return setmetatable({ x = x or 0, y = y or 0 }, V2)
end

V2.__add = function(a, b)
    if type(a) == "number" then return ImVec2(a + b.x, a + b.y) end
    if type(b) == "number" then return ImVec2(a.x + b, a.y + b) end
    return ImVec2(a.x + b.x, a.y + b.y)
end
V2.__sub = function(a, b)
    if type(a) == "number" then return ImVec2(a - b.x, a - b.y) end
    if type(b) == "number" then return ImVec2(a.x - b, a.y - b) end
    return ImVec2(a.x - b.x, a.y - b.y)
end
V2.__mul = function(a, b)
    if type(a) == "number" then return ImVec2(a * b.x, a * b.y) end
    if type(b) == "number" then return ImVec2(a.x * b, a.y * b) end
    return ImVec2(a.x * b.x, a.y * b.y)
end
V2.__div = function(a, b)
    if type(b) == "number" then return ImVec2(a.x / b, a.y / b) end
    return ImVec2(a.x / b.x, a.y / b.y)
end
V2.__unm = function(a) return ImVec2(-a.x, -a.y) end
V2.__eq = function(a, b) return a.x == b.x and a.y == b.y end

local function ImVec4(x, y, z, w)
    return { x = x or 0, y = y or 0, z = z or 0, w = w or 0 }
end

local Rect = {}
Rect.__index = Rect

local function ImRect(a, b, c, d)
    if type(a) == "number" then
        return setmetatable({ Min = ImVec2(a, b), Max = ImVec2(c, d) }, Rect)
    end
    return setmetatable({ Min = ImVec2(a.x, a.y), Max = ImVec2(b.x, b.y) }, Rect)
end

function Rect:GetWidth() return self.Max.x - self.Min.x end
function Rect:GetHeight() return self.Max.y - self.Min.y end
function Rect:GetSize() return ImVec2(self.Max.x - self.Min.x, self.Max.y - self.Min.y) end
function Rect:GetCenter() return ImVec2((self.Min.x + self.Max.x) * 0.5, (self.Min.y + self.Max.y) * 0.5) end
function Rect:Contains(p) return p.x >= self.Min.x and p.y >= self.Min.y and p.x < self.Max.x and p.y < self.Max.y end

local colorMemo, colorMemoN = {}, 0

local function ImColor(r, g, b, a)
    if type(r) == "table" then
        if r.rgb then return r end
        return ImColor(floor(r.x * 255 + 0.5), floor(r.y * 255 + 0.5), floor(r.z * 255 + 0.5), floor(r.w * 255 + 0.5))
    end
    r, g, b = clamp(floor(r), 0, 255), clamp(floor(g), 0, 255), clamp(floor(b), 0, 255)
    a = clamp(floor(a or 255), 0, 255)
    local key = ((r * 256 + g) * 256 + b) * 256 + a
    local c = colorMemo[key]
    if not c then
        if colorMemoN > 8000 then colorMemo, colorMemoN = {}, 0 end
        c = { rgb = (r * 256 + g) * 256 + b, a = a / 255 }
        colorMemo[key] = c
        colorMemoN = colorMemoN + 1
    end
    return c
end

local function ImColorF(r, g, b, a)
    return ImColor(r * 255 + 0.5, g * 255 + 0.5, b * 255 + 0.5, (a or 1) * 255 + 0.5)
end

local Style

local function U(c)
    if c.rgb then return c.rgb, c.a end
    local r = clamp(floor(c.x * 255 + 0.5), 0, 255)
    local gg = clamp(floor(c.y * 255 + 0.5), 0, 255)
    local b = clamp(floor(c.z * 255 + 0.5), 0, 255)
    return (r * 256 + gg) * 256 + b, clamp(c.w * Style.Alpha, 0, 1)
end

local C3 = { n = 0, map = {} }
local function c3(c)
    local v = C3.map[c]
    if not v then
        if C3.n > 6000 then C3.map = {} C3.n = 0 end
        v = Color3.fromRGB(floor(c / 65536), floor(c / 256) % 256, c % 256)
        C3.map[c] = v
        C3.n = C3.n + 1
    end
    return v
end

local WHITE = 16777215
_G.ImGuiMatchaSlot = ((tonumber(_G.ImGuiMatchaSlot) or 0) + 1) % 40
local ZBASE = 3000 + _G.ImGuiMatchaSlot * 20000

local D = { sq = {}, tx = {}, ln = {}, tr = {}, ci = {}, tex = {}, nsq = 0, ntx = 0, nln = 0, ntr = 0, nci = 0, psq = 0, ptx = 0, pln = 0, ptr = 0, pci = 0, z = ZBASE, dead = false }

function D.begin()
    D.nsq, D.ntx, D.nln, D.ntr, D.nci = 0, 0, 0, 0, 0
    D.z = ZBASE
    for i = 1, #D.tex do D.tex[i].n = 0 end
end

local function zset(o, d)
    local z = D.z + 1
    D.z = z
    if o.z ~= z then d.ZIndex = z o.z = z end
    if not o.v then d.Visible = true o.v = true end
end

function D.rect(x, y, w, h, c, a, r, filled, th)
    if D.dead then return end
    x, y, w, h = floor(x + 0.5), floor(y + 0.5), floor(w + 0.5), floor(h + 0.5)
    if w <= 0 or h <= 0 or a <= 0 then return end
    r = floor(r or 0)
    th = max(1, floor(th or 1))
    local n = D.nsq + 1
    D.nsq = n
    local o = D.sq[n]
    if not o then
        local d = Drawing.new("Square")
        d.Visible = false
        d.Filled = true
        d.Thickness = 1
        o = { d = d, v = false, f = true, th = 1, r = 0 }
        D.sq[n] = o
    end
    local d = o.d
    if o.x ~= x or o.y ~= y then d.Position = Vector2.new(x, y) o.x, o.y = x, y end
    if o.w ~= w or o.h ~= h then d.Size = Vector2.new(w, h) o.w, o.h = w, h end
    if o.c ~= c then d.Color = c3(c) o.c = c end
    if o.a ~= a then d.Transparency = a o.a = a end
    if o.f ~= filled then d.Filled = filled o.f = filled end
    if o.th ~= th then d.Thickness = th o.th = th end
    if o.r ~= r then pcall(function() d.Corner = r end) o.r = r end
    zset(o, d)
end

function D.text(x, y, s, c, a, font, size)
    if D.dead or s == nil or s == "" or a <= 0 then return end
    x, y = floor(x + 0.5), floor(y + 0.5)
    size = floor(size + 0.5)
    local n = D.ntx + 1
    D.ntx = n
    local o = D.tx[n]
    if not o then
        local d = Drawing.new("Text")
        d.Visible = false
        d.Center = false
        d.Outline = false
        o = { d = d, v = false }
        D.tx[n] = o
    end
    local d = o.d
    if o.f ~= font then d.Font = font o.f = font end
    if o.sz ~= size then d.Size = size o.sz = size end
    if o.s ~= s then d.Text = s o.s = s end
    if o.x ~= x or o.y ~= y then d.Position = Vector2.new(x, y) o.x, o.y = x, y end
    if o.c ~= c then d.Color = c3(c) o.c = c end
    if o.a ~= a then d.Transparency = a o.a = a end
    zset(o, d)
end

function D.line(x1, y1, x2, y2, c, a, th)
    if D.dead or a <= 0 then return end
    th = max(1, floor(th + 0.5))
    local n = D.nln + 1
    D.nln = n
    local o = D.ln[n]
    if not o then
        local d = Drawing.new("Line")
        d.Visible = false
        d.Thickness = 1
        o = { d = d, v = false, th = 1 }
        D.ln[n] = o
    end
    local d = o.d
    if o.x1 ~= x1 or o.y1 ~= y1 then d.From = Vector2.new(x1, y1) o.x1, o.y1 = x1, y1 end
    if o.x2 ~= x2 or o.y2 ~= y2 then d.To = Vector2.new(x2, y2) o.x2, o.y2 = x2, y2 end
    if o.th ~= th then d.Thickness = th o.th = th end
    if o.c ~= c then d.Color = c3(c) o.c = c end
    if o.a ~= a then d.Transparency = a o.a = a end
    zset(o, d)
end

function D.tri(x1, y1, x2, y2, x3, y3, c, a)
    if D.dead or a <= 0 then return end
    local n = D.ntr + 1
    D.ntr = n
    local o = D.tr[n]
    if not o then
        local d = Drawing.new("Triangle")
        d.Visible = false
        d.Filled = true
        d.Thickness = 1
        o = { d = d, v = false }
        D.tr[n] = o
    end
    local d = o.d
    if o.x1 ~= x1 or o.y1 ~= y1 or o.x2 ~= x2 or o.y2 ~= y2 or o.x3 ~= x3 or o.y3 ~= y3 then
        d.PointA = Vector2.new(x1, y1)
        d.PointB = Vector2.new(x2, y2)
        d.PointC = Vector2.new(x3, y3)
        o.x1, o.y1, o.x2, o.y2, o.x3, o.y3 = x1, y1, x2, y2, x3, y3
    end
    if o.c ~= c then d.Color = c3(c) o.c = c end
    if o.a ~= a then d.Transparency = a o.a = a end
    zset(o, d)
end

function D.circle(x, y, r, c, a, filled, th, sides)
    if D.dead or a <= 0 or r <= 0 then return end
    th = max(1, floor(th or 1))
    sides = floor(sides or 0)
    if sides <= 0 then sides = clamp(floor(r * 1.2) + 10, 12, 64) end
    local n = D.nci + 1
    D.nci = n
    local o = D.ci[n]
    if not o then
        local d = Drawing.new("Circle")
        d.Visible = false
        d.Thickness = 1
        o = { d = d, v = false, th = 1 }
        D.ci[n] = o
    end
    local d = o.d
    if o.x ~= x or o.y ~= y then d.Position = Vector2.new(x, y) o.x, o.y = x, y end
    if o.r ~= r then d.Radius = r o.r = r end
    if o.s ~= sides then d.NumSides = sides o.s = sides end
    if o.f ~= filled then pcall(function() d.Filled = filled end) o.f = filled end
    if o.th ~= th then d.Thickness = th o.th = th end
    if o.c ~= c then d.Color = c3(c) o.c = c end
    if o.a ~= a then d.Transparency = a o.a = a end
    zset(o, d)
end

function D.image(tex, x, y, w, h, a, c)
    if D.dead or not tex or not tex.data or a <= 0 then return end
    x, y, w, h = floor(x + 0.5), floor(y + 0.5), floor(w + 0.5), floor(h + 0.5)
    if w <= 0 or h <= 0 then return end
    local n = tex.n + 1
    tex.n = n
    local o = tex.pool[n]
    if not o then
        local d = Drawing.new("Image")
        d.Visible = false
        local ok = pcall(function() d.Data = tex.data end)
        if not ok then
            pcall(function() d:Remove() end)
            tex.n = n - 1
            tex.data = nil
            return
        end
        o = { d = d, v = false, c = WHITE }
        tex.pool[n] = o
    end
    local d = o.d
    if o.x ~= x or o.y ~= y then d.Position = Vector2.new(x, y) o.x, o.y = x, y end
    if o.w ~= w or o.h ~= h then d.Size = Vector2.new(w, h) o.w, o.h = w, h end
    if o.c ~= c then pcall(function() d.Color = c3(c) end) o.c = c end
    if o.a ~= a then d.Transparency = a o.a = a end
    zset(o, d)
end

local function hideRest(list, n, p)
    for i = n + 1, p do
        local o = list[i]
        if o and o.v then o.d.Visible = false o.v = false end
    end
end

function D.finish()
    hideRest(D.sq, D.nsq, D.psq) D.psq = D.nsq
    hideRest(D.tx, D.ntx, D.ptx) D.ptx = D.ntx
    hideRest(D.ln, D.nln, D.pln) D.pln = D.nln
    hideRest(D.tr, D.ntr, D.ptr) D.ptr = D.ntr
    hideRest(D.ci, D.nci, D.pci) D.pci = D.nci
    for i = 1, #D.tex do
        local t = D.tex[i]
        hideRest(t.pool, t.n, t.p or 0)
        t.p = t.n
    end
end

function D.destroy()
    if D.dead then return end
    D.dead = true
    local function kill(list)
        for _, o in pairs(list) do
            pcall(function() o.d.Visible = false end)
            pcall(function() o.d:Remove() end)
        end
    end
    kill(D.sq) kill(D.tx) kill(D.ln) kill(D.tr) kill(D.ci)
    for i = 1, #D.tex do
        kill(D.tex[i].pool)
        D.tex[i].pool = {}
        D.tex[i].n, D.tex[i].p = 0, 0
    end
    D.sq, D.tx, D.ln, D.tr, D.ci = {}, {}, {}, {}, {}
    D.psq, D.ptx, D.pln, D.ptr, D.pci = 0, 0, 0, 0, 0
end

local ImGui = { ImVec2 = ImVec2, ImVec4 = ImVec4, ImRect = ImRect, ImColor = ImColor, ImColorF = ImColorF }

ImGui.WindowFlags = {
    None = 0, NoTitleBar = 1, NoResize = 2, NoMove = 4, NoScrollbar = 8, NoScrollWithMouse = 16, NoCollapse = 32,
    AlwaysAutoResize = 64, NoBackground = 128, NoSavedSettings = 256, NoMouseInputs = 512, MenuBar = 1024,
    NoFocusOnAppearing = 4096, NoBringToFrontOnFocus = 8192, AlwaysUseWindowPadding = 65536,
    NoDecoration = 43, NoInputs = 512,
}
ImGui.Cond = { Always = 1, Once = 2, FirstUseEver = 4, Appearing = 8 }
ImGui.Key = {
    Insert = 0x2D, Delete = 0x2E, Home = 0x24, End = 0x23, PageUp = 0x21, PageDown = 0x22,
    RightShift = 0xA1, RightControl = 0xA3, RightAlt = 0xA5, LeftAlt = 0xA4, Tab = 0x09, Escape = 0x1B,
    F1 = 0x70, F2 = 0x71, F3 = 0x72, F4 = 0x73, F5 = 0x74, F6 = 0x75, F7 = 0x76, F8 = 0x77, F9 = 0x78, F10 = 0x79,
}

local WF = ImGui.WindowFlags

function ImGui.Flags(...)
    return bit32.bor(...)
end

Style = {
    Alpha = 1,
    WindowPadding = ImVec2(8, 8),
    WindowRounding = 0,
    WindowBorderSize = 1,
    ChildRounding = 0,
    ChildBorderSize = 1,
    FramePadding = ImVec2(4, 3),
    FrameRounding = 0,
    FrameBorderSize = 0,
    ItemSpacing = ImVec2(8, 4),
    ItemInnerSpacing = ImVec2(4, 4),
    GrabMinSize = 10,
    GrabRounding = 0,
    Colors = {
        Text = ImVec4(1, 1, 1, 1),
        TextDisabled = ImVec4(0.5, 0.5, 0.5, 1),
        WindowBg = ImVec4(0.06, 0.06, 0.06, 0.94),
        ChildBg = ImVec4(0, 0, 0, 0),
        Border = ImVec4(0.43, 0.43, 0.5, 0.5),
        FrameBg = ImVec4(0.16, 0.29, 0.48, 0.54),
        FrameBgHovered = ImVec4(0.26, 0.59, 0.98, 0.4),
        FrameBgActive = ImVec4(0.26, 0.59, 0.98, 0.67),
        TitleBg = ImVec4(0.04, 0.04, 0.04, 1),
        TitleBgActive = ImVec4(0.16, 0.29, 0.48, 1),
        CheckMark = ImVec4(0.26, 0.59, 0.98, 1),
        SliderGrab = ImVec4(0.24, 0.52, 0.88, 1),
        SliderGrabActive = ImVec4(0.26, 0.59, 0.98, 1),
        Button = ImVec4(0.26, 0.59, 0.98, 0.4),
        ButtonHovered = ImVec4(0.26, 0.59, 0.98, 1),
        ButtonActive = ImVec4(0.06, 0.53, 0.98, 1),
        Separator = ImVec4(0.43, 0.43, 0.5, 0.5),
    },
}

local IO = {
    DeltaTime = 1 / 60,
    DisplaySize = ImVec2(1920, 1080),
    MousePos = ImVec2(0, 0),
    MouseDown = { false, false },
    MouseClicked = { false, false },
    MouseReleased = { false, false },
    Framerate = 60,
    MouseWheel = 0,
    KeyShift = false,
    KeyCtrl = false,
}

local g = {
    Frame = 0, Gen = 0, Running = false, Visible = true,
    Windows = {}, Order = {}, Stack = {}, Current = nil,
    ActiveId = nil, ActiveIdAlive = 0, HoveredId = nil, HoveredRoot = nil, Moving = nil,
    Fonts = {}, Font = nil, FontStack = {}, Next = {}, Last = {},
    Keys = {}, ColorStack = {}, VarStack = {}, Last2 = now(), MouseDownAt = {},
}

ImGui.Errors = {}
local seenErr = {}
local function report(err)
    err = tostring(err)
    if seenErr[err] then return end
    seenErr[err] = true
    if #ImGui.Errors < 50 then ImGui.Errors[#ImGui.Errors + 1] = err end
    pcall(warn, "[imgui_matcha] " .. err)
end

local DL = {}
DL.__index = DL

local function newDL()
    return setmetatable({ buf = {}, n = 0, path = {}, pn = 0, cs = {} }, DL)
end

local function push(dl, op, a, b, c, d, e, f, h, i, j)
    local buf, n = dl.buf, dl.n
    buf[n + 1] = op buf[n + 2] = a buf[n + 3] = b buf[n + 4] = c buf[n + 5] = d
    buf[n + 6] = e buf[n + 7] = f buf[n + 8] = h buf[n + 9] = i buf[n + 10] = j
    dl.n = n + 10
end

local function flush(dl)
    local buf = dl.buf
    for n = 0, dl.n - 10, 10 do
        local op = buf[n + 1]
        if op == 1 then
            D.rect(buf[n + 2], buf[n + 3], buf[n + 4], buf[n + 5], buf[n + 6], buf[n + 7], buf[n + 8], true, 1)
        elseif op == 2 then
            D.rect(buf[n + 2], buf[n + 3], buf[n + 4], buf[n + 5], buf[n + 6], buf[n + 7], buf[n + 8], false, buf[n + 9])
        elseif op == 3 then
            D.text(buf[n + 2], buf[n + 3], buf[n + 4], buf[n + 5], buf[n + 6], buf[n + 7], buf[n + 8])
        elseif op == 4 then
            D.line(buf[n + 2], buf[n + 3], buf[n + 4], buf[n + 5], buf[n + 6], buf[n + 7], buf[n + 8])
        elseif op == 5 then
            D.tri(buf[n + 2], buf[n + 3], buf[n + 4], buf[n + 5], buf[n + 6], buf[n + 7], buf[n + 8], buf[n + 9])
        elseif op == 6 then
            D.circle(buf[n + 2], buf[n + 3], buf[n + 4], buf[n + 5], buf[n + 6], buf[n + 7], buf[n + 8], buf[n + 9])
        elseif op == 7 then
            D.image(buf[n + 2], buf[n + 3], buf[n + 4], buf[n + 5], buf[n + 6], buf[n + 7], buf[n + 8])
        end
    end
end

local function measure(font, size, text)
    if font.Glyphs then return #text * font.Advance * size / font.Size end
    local W = font.Widths
    if not W then
        if font.WideSpaces then text = string.gsub(text, " ", "  ") end
        return floor(#text * font.Advance * size + 0.5)
    end
    local memo = font.Memo
    local key = (size == font.Size) and text or (text .. "\0" .. size)
    local hit = memo[key]
    if hit then return hit end
    local sp = (font.SpaceWidth or 2) * (font.WideSpaces and 2 or 1)
    local def = font.DefaultWidth or 6
    local w = 0
    for i = 1, #text do
        local ch = sub(text, i, i)
        if ch == " " then w = w + sp else w = w + (W[ch] or def) end
    end
    w = floor(w * size / (font.MetricSize or 13) + 0.5)
    font.MemoN = (font.MemoN or 0) + 1
    if font.MemoN > 4000 then
        memo = {}
        font.Memo = memo
        font.MemoN = 0
    end
    memo[key] = w
    return w
end

local function prect(dl, x, y, w, h, c, al, r)
    local cl = dl.clip
    if cl then
        local x2, y2 = x + w, y + h
        if x < cl[1] then x = cl[1] end
        if y < cl[2] then y = cl[2] end
        if x2 > cl[3] then x2 = cl[3] end
        if y2 > cl[4] then y2 = cl[4] end
        w, h = x2 - x, y2 - y
        if w <= 0 or h <= 0 then return end
        r = 0
    end
    push(dl, 1, x, y, w, h, c, al, r)
end

local function inClip(dl, x1, y1, x2, y2, tol)
    local cl = dl.clip
    if not cl then return true end
    return x1 >= cl[1] - tol and y1 >= cl[2] - tol and x2 <= cl[3] + tol and y2 <= cl[4] + tol
end

function DL:PushClipRect(a, b, intersect)
    local x1, y1, x2, y2 = a.x, a.y, b.x, b.y
    local cl = self.clip
    if intersect and cl then
        if x1 < cl[1] then x1 = cl[1] end
        if y1 < cl[2] then y1 = cl[2] end
        if x2 > cl[3] then x2 = cl[3] end
        if y2 > cl[4] then y2 = cl[4] end
    end
    local st = self.cs
    st[#st + 1] = cl or false
    self.clip = { x1, y1, x2, y2 }
end

function DL:PopClipRect()
    local st = self.cs
    local n = #st
    if n == 0 then
        self.clip = nil
        return
    end
    self.clip = st[n] or nil
    st[n] = nil
end

function DL:AddRectFilled(a, b, col, rounding)
    local c, al = U(col)
    prect(self, a.x, a.y, b.x - a.x, b.y - a.y, c, al, tonumber(rounding) or 0)
end

local function ring(dl, x, y, w, h, t, c, al)
    if w <= t * 2 or h <= t * 2 then
        prect(dl, x, y, w, h, c, al, 0)
        return
    end
    prect(dl, x, y, w, t, c, al, 0)
    prect(dl, x, y + h - t, w, t, c, al, 0)
    prect(dl, x, y + t, t, h - t * 2, c, al, 0)
    prect(dl, x + w - t, y + t, t, h - t * 2, c, al, 0)
end

function DL:AddRect(a, b, col, rounding, flags, thickness)
    local c, al = U(col)
    local t = max(1, floor((tonumber(thickness) or 1) + 0.5))
    local r = (rounding == true) and 1 or (tonumber(rounding) or 0)
    local x, y, w, h = a.x, a.y, b.x - a.x, b.y - a.y
    if r > 2 then
        if inClip(self, x, y, x + w, y + h, 1) then push(self, 2, x, y, w, h, c, al, r, t) end
        return
    end
    if t % 2 == 1 then
        local o = (t - 1) / 2
        ring(self, x - o, y - o, w + o * 2, h + o * 2, t, c, al)
        return
    end
    local o = t / 2
    ring(self, x - o, y - o, w + t, h + t, 1, c, al * 0.5)
    if t > 2 then ring(self, x - o + 1, y - o + 1, w + t - 2, h + t - 2, t - 1, c, al) end
    if t == 2 then ring(self, x, y, w, h, 1, c, al) end
    ring(self, x + o, y + o, w - t, h - t, 1, c, al * 0.5)
end

function DL:AddLine(a, b, col, thickness)
    local c, al = U(col)
    local x1, y1, x2, y2 = a.x, a.y, b.x, b.y
    local th = tonumber(thickness) or 1
    if th <= 1.5 then
        if y1 == y2 then
            if x2 < x1 then x1, x2 = x2, x1 end
            prect(self, floor(x1), floor(y1), max(1, floor(x2) - floor(x1)), 1, c, al, 0)
            return
        elseif x1 == x2 then
            if y2 < y1 then y1, y2 = y2, y1 end
            prect(self, floor(x1), floor(y1), 1, max(1, floor(y2) - floor(y1)), c, al, 0)
            return
        end
    end
    local cl = self.clip
    if cl then
        local dx, dy = x2 - x1, y2 - y1
        local t0, t1 = 0, 1
        local ps = { -dx, dx, -dy, dy }
        local qs = { x1 - cl[1], cl[3] - x1, y1 - cl[2], cl[4] - y1 }
        for i = 1, 4 do
            local p, q = ps[i], qs[i]
            if p == 0 then
                if q < 0 then return end
            else
                local r = q / p
                if p < 0 then
                    if r > t1 then return end
                    if r > t0 then t0 = r end
                else
                    if r < t0 then return end
                    if r < t1 then t1 = r end
                end
            end
        end
        x2, y2 = x1 + dx * t1, y1 + dy * t1
        x1, y1 = x1 + dx * t0, y1 + dy * t0
    end
    push(self, 4, x1, y1, x2, y2, c, al, th)
end

function DL:AddTriangleFilled(a, b, c2, col)
    local c, al = U(col)
    if self.clip then
        local x1, x2 = min(a.x, b.x, c2.x), max(a.x, b.x, c2.x)
        local y1, y2 = min(a.y, b.y, c2.y), max(a.y, b.y, c2.y)
        if not inClip(self, x1, y1, x2, y2, 0.5) then return end
    end
    push(self, 5, a.x, a.y, b.x, b.y, c2.x, c2.y, c, al)
end

function DL:AddConvexPolyFilled(points, count, col)
    count = count or #points
    for i = 2, count - 1 do
        self:AddTriangleFilled(points[1], points[i], points[i + 1], col)
    end
end

function DL:AddCircleFilled(center, radius, col, segments)
    local c, al = U(col)
    if not inClip(self, center.x - radius, center.y - radius, center.x + radius, center.y + radius, 1) then return end
    push(self, 6, center.x, center.y, radius, c, al, true, 1, segments or 0)
end

function DL:AddCircle(center, radius, col, segments, thickness)
    local c, al = U(col)
    if not inClip(self, center.x - radius, center.y - radius, center.x + radius, center.y + radius, 1) then return end
    push(self, 6, center.x, center.y, radius, c, al, false, thickness or 1, segments or 0)
end

function DL:AddImage(tex, a, b, uv0, uv1, col)
    local c, al = WHITE, 1
    if col then c, al = U(col) end
    if not inClip(self, a.x, a.y, b.x, b.y, 1) then return end
    push(self, 7, tex, a.x, a.y, b.x - a.x, b.y - a.y, al, c)
end

function DL:AddText(a, b, c, d, e)
    local font, size, pos, col, text
    if e ~= nil then
        font, size, pos, col, text = a, b, c, d, e
    else
        pos, col, text = a, b, c
    end
    font = font or g.Font
    size = size or font.Size
    text = tostring(text)
    local cut = string.find(text, "##", 1, true)
    if cut then text = sub(text, 1, cut - 1) end
    if text == "" then return end
    local rgb, al = U(col)
    local cl = self.clip
    if font.Glyphs then
        local scale = size / font.Size
        local x = pos.x
        for i = 1, #text do
            local tex = font.Glyphs[sub(text, i, i)]
            if tex and inClip(self, x, pos.y, x + font.GlyphSize.x * scale, pos.y + font.GlyphSize.y * scale, 1) then
                push(self, 7, tex, x, pos.y, font.GlyphSize.x * scale, font.GlyphSize.y * scale, al, rgb)
            end
            x = x + font.Advance * scale
        end
        return
    end
    if cl then
        if pos.y < cl[2] - 3 or pos.y + size > cl[4] + 3 or pos.x < cl[1] - 2 then return end
        if pos.x >= cl[3] then return end
        while #text > 0 and pos.x + measure(font, size, text) > cl[3] + 1 do
            text = sub(text, 1, #text - 1)
        end
        if text == "" then return end
    end
    local baked = font.Baked and font.Baked[size]
    baked = baked and baked[text]
    if baked and baked.tex.data then
        push(self, 7, baked.tex, floor(pos.x), floor(pos.y), baked.w, baked.h, al, rgb)
        return
    end
    if font.WideSpaces then text = string.gsub(text, " ", "  ") end
    push(self, 3, floor(pos.x), floor(pos.y + (font.OffsetY or 0)), text, rgb, al, font.Font, size)
end

function DL:PathClear() self.pn = 0 end

function DL:PathLineTo(p)
    local n = self.pn + 1
    self.pn = n
    self.path[n] = p
end

function DL:PathStroke(col, closed, thickness)
    local n = self.pn
    for i = 1, n - 1 do
        self:AddLine(self.path[i], self.path[i + 1], col, thickness)
    end
    if closed and closed ~= 0 and n > 2 then self:AddLine(self.path[n], self.path[1], col, thickness) end
    self.pn = 0
end

g.Fg = newDL()
g.Bg = newDL()

local function hexToBytes(hex)
    return (string.gsub(hex, "%x%x", function(h) return string.char(tonumber(h, 16)) end))
end
ImGui.FromHex = hexToBytes

function ImGui.CreateTexture(data)
    if type(data) ~= "string" or #data < 8 then return { pool = {}, n = 0, p = 0 } end
    local tex = { data = data, pool = {}, n = 0, p = 0 }
    D.tex[#D.tex + 1] = tex
    return tex
end

function ImGui.BakeText(font, size, text, data, w, h)
    font.Baked = font.Baked or {}
    font.Baked[size] = font.Baked[size] or {}
    font.Baked[size][text] = { tex = ImGui.CreateTexture(data), w = w, h = h }
end

function ImGui.AddFont(opts)
    opts = opts or {}
    local font = {
        Font = opts.Font or (Drawing.Fonts and Drawing.Fonts.UI) or 0,
        Size = opts.Size or 13,
        Advance = opts.Advance or 0.5,
        WideSpaces = opts.WideSpaces and true or false,
        OffsetY = opts.OffsetY or 0,
        Memo = {},
    }
    if opts.Metrics then
        font.Widths = opts.Metrics.Widths
        font.MetricSize = opts.Metrics.MetricSize
        font.SpaceWidth = opts.Metrics.SpaceWidth
        font.DefaultWidth = opts.Metrics.DefaultWidth
    end
    g.Fonts[#g.Fonts + 1] = font
    if not g.Font then g.Font = font g.DefaultFont = font end
    return font
end

function ImGui.AddIconFont(opts)
    local font = { Size = opts.Size or 16, Glyphs = {}, GlyphSize = opts.GlyphSize or ImVec2(opts.Size or 16, opts.Size or 16) }
    font.Advance = opts.Advance or font.Size
    for ch, data in pairs(opts.Glyphs or {}) do
        font.Glyphs[ch] = ImGui.CreateTexture(data)
    end
    g.Fonts[#g.Fonts + 1] = font
    if not g.Font then g.Font = font g.DefaultFont = font end
    return font
end

local function ensureFont()
    if not g.Font then
        ImGui.AddFont({ Font = (Drawing.Fonts and Drawing.Fonts.UI) or 0, Size = 13, Advance = 7 / 13 })
    end
end

function ImGui.PushFont(font)
    g.FontStack[#g.FontStack + 1] = g.Font
    g.Font = font or g.DefaultFont
end

function ImGui.PopFont()
    local n = #g.FontStack
    if n > 0 then
        g.Font = g.FontStack[n]
        g.FontStack[n] = nil
    end
end

function ImGui.GetFont() return g.Font end
function ImGui.GetFontSize() return g.Font.Size end
function ImGui.GetFrameHeight() return g.Font.Size + Style.FramePadding.y * 2 end

function ImGui.CalcTextSize(text, font, size)
    font = font or g.Font
    size = size or font.Size
    text = tostring(text)
    local cut = string.find(text, "##", 1, true)
    if cut then text = sub(text, 1, cut - 1) end
    return ImVec2(measure(font, size, text), size)
end

function ImGui.GetStyle() return Style end
function ImGui.GetIO() return IO end
function ImGui.GetTime() return g.Time or now() end
function ImGui.GetFrameCount() return g.Frame end

function ImGui.GetColor(name, alphaMul)
    local c = Style.Colors[name]
    return ImColor(floor(c.x * 255 + 0.5), floor(c.y * 255 + 0.5), floor(c.z * 255 + 0.5), floor(c.w * 255 * (alphaMul or 1) + 0.5))
end

function ImGui.PushStyleColor(name, col)
    g.ColorStack[#g.ColorStack + 1] = { name, Style.Colors[name] }
    if col.rgb then
        local c = col.rgb
        col = ImVec4(floor(c / 65536) / 255, (floor(c / 256) % 256) / 255, (c % 256) / 255, col.a)
    end
    Style.Colors[name] = col
end

function ImGui.PopStyleColor(count)
    for _ = 1, count or 1 do
        local e = table.remove(g.ColorStack)
        if e then Style.Colors[e[1]] = e[2] end
    end
end

function ImGui.PushStyleVar(name, value)
    g.VarStack[#g.VarStack + 1] = { name, Style[name] }
    Style[name] = value
end

function ImGui.PopStyleVar(count)
    for _ = 1, count or 1 do
        local e = table.remove(g.VarStack)
        if e then Style[e[1]] = e[2] end
    end
end

local function cur()
    local w = g.Current
    if not w then error("no current window: call ImGui.Begin first", 3) end
    return w
end

function ImGui.GetCurrentWindow() return cur() end
function ImGui.GetWindowDrawList() return cur().DrawList end
function ImGui.GetForegroundDrawList() return g.Fg end
function ImGui.GetBackgroundDrawList() return g.Bg end
function ImGui.GetWindowPos() local w = cur() return ImVec2(w.Pos.x, w.Pos.y) end
function ImGui.GetWindowSize() local w = cur() return ImVec2(w.Size.x, w.Size.y) end
function ImGui.GetWindowWidth() return cur().Size.x end
function ImGui.GetWindowHeight() return cur().Size.y end

function ImGui.GetCursorScreenPos() local dc = cur().DC return ImVec2(dc.x, dc.y) end
function ImGui.SetCursorScreenPos(p) local dc = cur().DC dc.x, dc.y = p.x, p.y end
function ImGui.GetCursorPos() local w = cur() return ImVec2(w.DC.x - w.Pos.x, w.DC.y - w.Pos.y) end
function ImGui.GetCursorPosX() local w = cur() return w.DC.x - w.Pos.x end
function ImGui.GetCursorPosY() local w = cur() return w.DC.y - w.Pos.y end
function ImGui.SetCursorPos(p) local w = cur() w.DC.x, w.DC.y = w.Pos.x + p.x, w.Pos.y + p.y end
function ImGui.SetCursorPosX(x) local w = cur() w.DC.x = w.Pos.x + x end
function ImGui.SetCursorPosY(y) local w = cur() w.DC.y = w.Pos.y + y end

function ImGui.GetContentRegionAvail()
    local w = cur()
    return ImVec2(w.Pos.x + w.Size.x - w.Padding.x - w.DC.x, w.Pos.y + w.Size.y - w.Padding.y - w.DC.y)
end

function ImGui.SetNextWindowPos(pos, cond)
    g.Next.Pos, g.Next.PosCond = pos, cond or 1
end

function ImGui.SetNextWindowSize(size, cond)
    g.Next.Size, g.Next.SizeCond = size, cond or 1
end

local function resetDC(w, titleH)
    local dc = w.DC
    dc.sx = w.Pos.x + w.Padding.x
    dc.sy = w.Pos.y + w.Padding.y + titleH
    dc.x, dc.y = dc.sx, dc.sy
    dc.px, dc.py = dc.x, dc.y
    dc.lineH, dc.prevLineH = 0, 0
    dc.indent = 0
end

local function getWindow(key, name)
    local w = g.Windows[key]
    local fresh = false
    if not w then
        w = {
            Key = key, Name = name, Pos = ImVec2(60, 60), Size = ImVec2(400, 400), Padding = ImVec2(0, 0),
            DrawList = newDL(), DC = {}, IDStack = {}, Flags = 0, Frame = -1, kids = {},
        }
        g.Windows[key] = w
        fresh = true
    end
    return w, fresh
end

function ImGui.Begin(name, open, flags)
    ensureFont()
    name = tostring(name)
    flags = flags or 0
    local w, fresh = getWindow(name, name)
    if fresh then g.Order[#g.Order + 1] = w end
    local nx = g.Next
    if nx.Pos and (nx.PosCond == 1 or fresh) then w.Pos = ImVec2(nx.Pos.x, nx.Pos.y) end
    if nx.Size and (nx.SizeCond == 1 or fresh) then w.Size = ImVec2(nx.Size.x, nx.Size.y) end
    g.Next = {}
    w.Flags = flags
    w.Parent = nil
    w.Root = w
    if w.Frame ~= g.Frame then
        w.Frame = g.Frame
        w.DrawList.n = 0
        w.kids = {}
    end
    w.Padding = ImVec2(Style.WindowPadding.x, Style.WindowPadding.y)
    w.IDStack = { name }
    g.Stack[#g.Stack + 1] = w
    g.Current = w
    local dl = w.DrawList
    local p1 = ImVec2(w.Pos.x, w.Pos.y)
    local p2 = ImVec2(w.Pos.x + w.Size.x, w.Pos.y + w.Size.y)
    local titleH = 0
    if band(flags, WF.NoBackground) == 0 and Style.Colors.WindowBg.w > 0 then
        dl:AddRectFilled(p1, p2, Style.Colors.WindowBg, Style.WindowRounding)
    end
    if band(flags, WF.NoTitleBar) == 0 then
        titleH = ImGui.GetFrameHeight()
        dl:AddRectFilled(p1, ImVec2(p2.x, p1.y + titleH), Style.Colors.TitleBgActive, Style.WindowRounding)
        dl:AddText(ImVec2(p1.x + Style.FramePadding.x, p1.y + Style.FramePadding.y), Style.Colors.Text, name)
    end
    if band(flags, WF.NoBackground) == 0 and Style.WindowBorderSize > 0 and Style.Colors.Border.w > 0 then
        dl:AddRect(p1, p2, Style.Colors.Border, Style.WindowRounding, 0, Style.WindowBorderSize)
    end
    w.TitleH = titleH
    resetDC(w, titleH)
    return true
end

function ImGui.End()
    local n = #g.Stack
    if n == 0 then return end
    g.Stack[n] = nil
    g.Current = g.Stack[n - 1]
end

function ImGui.BeginChild(name, size, border, flags)
    local parent = cur()
    name = tostring(name)
    flags = flags or 0
    size = size or ImVec2(0, 0)
    local avail = ImGui.GetContentRegionAvail()
    local sx, sy = floor(size.x), floor(size.y)
    if sx <= 0 then sx = max(avail.x + sx, 4) end
    if sy <= 0 then sy = max(avail.y + sy, 4) end
    local w = getWindow(parent.IDStack[#parent.IDStack] .. "/" .. name, name)
    w.Pos = ImVec2(parent.DC.x, parent.DC.y)
    w.Size = ImVec2(sx, sy)
    w.Flags = flags
    w.Parent = parent
    w.Root = parent.Root
    if w.Frame ~= g.Frame then
        w.Frame = g.Frame
        w.DrawList.n = 0
        w.kids = {}
        parent.kids[#parent.kids + 1] = w
    end
    if border or band(flags, WF.AlwaysUseWindowPadding) ~= 0 then
        w.Padding = ImVec2(Style.WindowPadding.x, Style.WindowPadding.y)
    else
        w.Padding = ImVec2(0, 0)
    end
    w.IDStack = { parent.IDStack[#parent.IDStack] .. "/" .. name }
    g.Stack[#g.Stack + 1] = w
    g.Current = w
    local p1 = ImVec2(w.Pos.x, w.Pos.y)
    local p2 = ImVec2(w.Pos.x + sx, w.Pos.y + sy)
    if band(flags, WF.NoBackground) == 0 and Style.Colors.ChildBg.w > 0 then
        w.DrawList:AddRectFilled(p1, p2, Style.Colors.ChildBg, Style.ChildRounding)
    end
    if border and Style.ChildBorderSize > 0 and Style.Colors.Border.w > 0 then
        w.DrawList:AddRect(p1, p2, Style.Colors.Border, Style.ChildRounding, 0, Style.ChildBorderSize)
    end
    resetDC(w, 0)
    return true
end

function ImGui.EndChild()
    local n = #g.Stack
    local w = g.Stack[n]
    if not w or not w.Parent then return end
    g.Stack[n] = nil
    g.Current = g.Stack[n - 1]
    ImGui.ItemSize(ImVec2(w.Size.x, w.Size.y))
end

function ImGui.GetID(label)
    local w = cur()
    label = tostring(label)
    local s, e = string.find(label, "###", 1, true)
    if s then return w.IDStack[1] .. "/" .. sub(label, e + 1) end
    return w.IDStack[#w.IDStack] .. "/" .. label
end

function ImGui.PushID(id)
    local w = cur()
    w.IDStack[#w.IDStack + 1] = w.IDStack[#w.IDStack] .. "/" .. tostring(id)
end

function ImGui.PopID()
    local w = cur()
    if #w.IDStack > 1 then w.IDStack[#w.IDStack] = nil end
end

function ImGui.ItemSize(a, b)
    local w = cur()
    local dc = w.DC
    local sx, sy
    if a.Min then
        sx, sy = a.Max.x - a.Min.x, a.Max.y - a.Min.y
    else
        sx, sy = a.x, a.y
    end
    local lineH = max(dc.lineH, sy)
    dc.px, dc.py = dc.x + sx, dc.y
    dc.x = floor(w.Pos.x + w.Padding.x + dc.indent)
    dc.y = floor(dc.y + lineH + Style.ItemSpacing.y)
    dc.prevLineH = lineH
    dc.lineH = 0
end

function ImGui.ItemAdd(bb, id)
    local l = g.Last
    l.id = id
    l.x1, l.y1, l.x2, l.y2 = bb.Min.x, bb.Min.y, bb.Max.x, bb.Max.y
    l.hovered = nil
    if id ~= nil and id == g.ActiveId then g.ActiveIdAlive = g.Frame end
    return true
end

function ImGui.SameLine(offset, spacing)
    local w = cur()
    local dc = w.DC
    offset = offset or 0
    if offset ~= 0 then
        dc.x = w.Pos.x + offset + max(0, spacing or 0)
    else
        dc.x = dc.px + ((spacing and spacing >= 0) and spacing or Style.ItemSpacing.x)
    end
    dc.y = dc.py
    dc.lineH = dc.prevLineH
end

function ImGui.Spacing() ImGui.ItemSize(ImVec2(0, 0)) end
function ImGui.Dummy(size) ImGui.ItemSize(size) end
function ImGui.NewLine() ImGui.ItemSize(ImVec2(0, g.Font.Size)) end
function ImGui.Indent(wd) local dc = cur().DC dc.indent = dc.indent + (wd or 21) dc.x = dc.x + (wd or 21) end
function ImGui.Unindent(wd) local dc = cur().DC dc.indent = dc.indent - (wd or 21) dc.x = dc.x - (wd or 21) end

function ImGui.SetActiveID(id)
    g.ActiveId = id
    g.ActiveIdAlive = g.Frame
end

function ImGui.ClearActiveID() g.ActiveId = nil end
function ImGui.GetActiveID() return g.ActiveId end
function ImGui.SetMouseCursor() end

local function mouseIn(bb)
    local mx, my = IO.MousePos.x, IO.MousePos.y
    return mx >= bb.Min.x and my >= bb.Min.y and mx < bb.Max.x and my < bb.Max.y
end

function ImGui.IsMouseHoveringRect(a, b)
    local mx, my = IO.MousePos.x, IO.MousePos.y
    return mx >= a.x and my >= a.y and mx < b.x and my < b.y
end

function ImGui.ItemHoverable(bb, id)
    if g.Moving then return false end
    if g.ActiveId and g.ActiveId ~= id then return false end
    if g.HoveredId and g.HoveredId ~= id then return false end
    local w = cur()
    if g.HoveredRoot ~= w.Root then return false end
    if band(w.Root.Flags, WF.NoMouseInputs) ~= 0 then return false end
    if not mouseIn(bb) then return false end
    g.HoveredId = id
    if g.Last.id == id then g.Last.hovered = true end
    return true
end

function ImGui.ButtonBehavior(bb, id)
    local hovered = ImGui.ItemHoverable(bb, id)
    local pressed, held = false, false
    if hovered and IO.MouseClicked[1] then ImGui.SetActiveID(id) end
    if g.ActiveId == id then
        g.ActiveIdAlive = g.Frame
        if IO.MouseDown[1] then
            held = true
        else
            if hovered then pressed = true end
            g.ActiveId = nil
        end
    end
    return pressed, hovered, held
end

local function precisionOf(format, isInt)
    if isInt then return 0 end
    local p = format and string.match(format, "%%%.(%d+)f")
    if p then return tonumber(p) end
    if format and string.find(format, "%%d") then return 0 end
    return 3
end

function ImGui.SliderBehavior(bb, id, v, vmin, vmax, format, isInt)
    local pad = 2
    local sliderSz = (bb.Max.x - bb.Min.x) - pad * 2
    local grabSz = Style.GrabMinSize
    if isInt and vmax - vmin >= 0 then grabSz = max(sliderSz / (vmax - vmin + 1), Style.GrabMinSize) end
    grabSz = min(grabSz, sliderSz)
    local usable = sliderSz - grabSz
    local usableMin = bb.Min.x + pad + grabSz * 0.5
    local changed = false
    v = tonumber(v) or vmin
    if g.ActiveId == id then
        g.ActiveIdAlive = g.Frame
        if not IO.MouseDown[1] then
            g.ActiveId = nil
        else
            local t = (usable > 0) and clamp((IO.MousePos.x - usableMin) / usable, 0, 1) or 0
            local nv = vmin + (vmax - vmin) * t
            local mul = 10 ^ precisionOf(format, isInt)
            nv = floor(nv * mul + 0.5) / mul
            nv = clamp(nv, min(vmin, vmax), max(vmin, vmax))
            if nv ~= v then v = nv changed = true end
        end
    end
    local range = vmax - vmin
    local gt = (range ~= 0) and clamp((v - vmin) / range, 0, 1) or 0
    local grabPos = usableMin + usable * gt
    local grab = ImRect(grabPos - grabSz * 0.5, bb.Min.y + pad, grabPos + grabSz * 0.5, bb.Max.y - pad)
    return changed, v, grab
end

function ImGui.IsItemHovered()
    local l = g.Last
    if l.x1 == nil or g.Moving then return false end
    if g.ActiveId and g.ActiveId ~= l.id then return false end
    if g.HoveredRoot ~= cur().Root then return false end
    local mx, my = IO.MousePos.x, IO.MousePos.y
    return mx >= l.x1 and my >= l.y1 and mx < l.x2 and my < l.y2
end

function ImGui.IsItemActive() return g.Last.id ~= nil and g.Last.id == g.ActiveId end
function ImGui.IsItemClicked() return IO.MouseClicked[1] and ImGui.IsItemHovered() end
function ImGui.GetItemRectMin() return ImVec2(g.Last.x1 or 0, g.Last.y1 or 0) end
function ImGui.GetItemRectMax() return ImVec2(g.Last.x2 or 0, g.Last.y2 or 0) end

function ImGui.IsKeyDown(vk) return g.Active and iskeypressed(vk) == true end

function ImGui.IsKeyPressed(vk)
    local k = g.Keys[vk]
    if not k then
        k = { down = ImGui.IsKeyDown(vk), frame = g.Frame, pressed = false }
        g.Keys[vk] = k
        return false
    end
    if k.frame ~= g.Frame then
        local d = ImGui.IsKeyDown(vk)
        k.pressed = d and not k.down
        k.down = d
        k.frame = g.Frame
    end
    return k.pressed
end

function ImGui.RenderFrame(a, b, col, border, rounding)
    local dl = cur().DrawList
    dl:AddRectFilled(a, b, col, rounding or Style.FrameRounding)
    if border and Style.FrameBorderSize > 0 and Style.Colors.Border.w > 0 then
        dl:AddRect(a, b, Style.Colors.Border, rounding or Style.FrameRounding, 0, Style.FrameBorderSize)
    end
end

function ImGui.RenderText(pos, text)
    cur().DrawList:AddText(pos, Style.Colors.Text, text)
end

function ImGui.RenderCheckMark(dl, pos, col, sz)
    local thickness = max(sz / 5, 1)
    sz = sz - thickness * 0.5
    local px, py = pos.x + thickness * 0.25, pos.y + thickness * 0.25
    local third = sz / 3
    local bx = px + third
    local by = py + sz - third * 0.5
    dl:PathLineTo(ImVec2(bx - third, by - third))
    dl:PathLineTo(ImVec2(bx, by))
    dl:PathLineTo(ImVec2(bx + third * 2, by - third * 2))
    dl:PathStroke(col, false, thickness)
end

function ImGui.Text(text)
    local w = cur()
    text = tostring(text)
    local pos = ImVec2(w.DC.x, w.DC.y)
    local size = ImGui.CalcTextSize(text)
    ImGui.ItemSize(size)
    ImGui.ItemAdd(ImRect(pos, pos + size), nil)
    w.DrawList:AddText(pos, Style.Colors.Text, text)
end

function ImGui.TextColored(col, text)
    local w = cur()
    text = tostring(text)
    local pos = ImVec2(w.DC.x, w.DC.y)
    local size = ImGui.CalcTextSize(text)
    ImGui.ItemSize(size)
    ImGui.ItemAdd(ImRect(pos, pos + size), nil)
    w.DrawList:AddText(pos, col, text)
end

function ImGui.Separator()
    local w = cur()
    local x1 = w.Pos.x + w.Padding.x
    local x2 = w.Pos.x + w.Size.x - w.Padding.x
    local y = w.DC.y
    w.DrawList:AddRectFilled(ImVec2(x1, y), ImVec2(x2, y + 1), Style.Colors.Separator)
    ImGui.ItemSize(ImVec2(0, 1))
end

function ImGui.Image(tex, size, uv0, uv1, tint)
    local w = cur()
    local pos = ImVec2(w.DC.x, w.DC.y)
    local bb = ImRect(pos, pos + size)
    ImGui.ItemSize(bb)
    ImGui.ItemAdd(bb, nil)
    w.DrawList:AddImage(tex, bb.Min, bb.Max, uv0, uv1, tint)
end

function ImGui.InvisibleButton(label, size)
    local w = cur()
    local id = ImGui.GetID(label)
    local pos = ImVec2(w.DC.x, w.DC.y)
    local bb = ImRect(pos, pos + size)
    ImGui.ItemSize(bb)
    ImGui.ItemAdd(bb, id)
    return ImGui.ButtonBehavior(bb, id)
end

function ImGui.Button(label, size)
    local w = cur()
    local id = ImGui.GetID(label)
    local ts = ImGui.CalcTextSize(label)
    local pos = ImVec2(w.DC.x, w.DC.y)
    local sx = (size and size.x ~= 0) and size.x or (ts.x + Style.FramePadding.x * 2)
    local sy = (size and size.y ~= 0) and size.y or (ts.y + Style.FramePadding.y * 2)
    local bb = ImRect(pos, ImVec2(pos.x + sx, pos.y + sy))
    ImGui.ItemSize(bb)
    ImGui.ItemAdd(bb, id)
    local pressed, hovered, held = ImGui.ButtonBehavior(bb, id)
    local col = (held and hovered) and Style.Colors.ButtonActive or (hovered and Style.Colors.ButtonHovered or Style.Colors.Button)
    ImGui.RenderFrame(bb.Min, bb.Max, col, true)
    w.DrawList:AddText(ImVec2(pos.x + (sx - ts.x) * 0.5, pos.y + (sy - ts.y) * 0.5), Style.Colors.Text, label)
    return pressed
end

function ImGui.Checkbox(label, a, b)
    local w = cur()
    local id = ImGui.GetID(label)
    local value
    if type(a) == "table" then value = a[b] else value = a end
    local sq = ImGui.GetFrameHeight()
    local ts = ImGui.CalcTextSize(label)
    local pos = ImVec2(w.DC.x, w.DC.y)
    local total = ImRect(pos, ImVec2(pos.x + sq + ((ts.x > 0) and (Style.ItemInnerSpacing.x + ts.x) or 0), pos.y + sq))
    ImGui.ItemSize(total)
    ImGui.ItemAdd(total, id)
    local pressed, hovered, held = ImGui.ButtonBehavior(total, id)
    if pressed then
        value = not value
        if type(a) == "table" then a[b] = value end
    end
    local col = (held and hovered) and Style.Colors.FrameBgActive or (hovered and Style.Colors.FrameBgHovered or Style.Colors.FrameBg)
    ImGui.RenderFrame(pos, ImVec2(pos.x + sq, pos.y + sq), col, true)
    if value then
        local padc = max(1, floor(sq / 6))
        ImGui.RenderCheckMark(w.DrawList, ImVec2(pos.x + padc, pos.y + padc), Style.Colors.CheckMark, sq - padc * 2)
    end
    w.DrawList:AddText(ImVec2(pos.x + sq + Style.ItemInnerSpacing.x, pos.y + Style.FramePadding.y), Style.Colors.Text, label)
    return pressed, value
end

local function sliderImpl(isInt, label, a, b, c, d, e)
    local w = cur()
    local t, k, v, vmin, vmax, format
    if type(a) == "table" then
        t, k, vmin, vmax, format = a, b, c, d, e
        v = t[k]
    else
        v, vmin, vmax, format = a, b, c, d
    end
    format = format or (isInt and "%d" or "%.3f")
    local id = ImGui.GetID(label)
    local ts = ImGui.CalcTextSize(label)
    local width = max(40, floor((w.Size.x - w.Padding.x * 2) * 0.65))
    local pos = ImVec2(w.DC.x, w.DC.y)
    local frame = ImRect(pos, ImVec2(pos.x + width, pos.y + ImGui.GetFrameHeight()))
    local total = ImRect(pos, ImVec2(frame.Max.x + ((ts.x > 0) and (Style.ItemInnerSpacing.x + ts.x) or 0), frame.Max.y))
    ImGui.ItemSize(total)
    ImGui.ItemAdd(total, id)
    local hovered = ImGui.ItemHoverable(frame, id)
    if hovered and IO.MouseClicked[1] then ImGui.SetActiveID(id) end
    local changed, nv, grab = ImGui.SliderBehavior(frame, id, v, vmin, vmax, format, isInt)
    if changed and t then t[k] = nv end
    local col = (g.ActiveId == id) and Style.Colors.FrameBgActive or (hovered and Style.Colors.FrameBgHovered or Style.Colors.FrameBg)
    ImGui.RenderFrame(frame.Min, frame.Max, col, true)
    w.DrawList:AddRectFilled(grab.Min, grab.Max, (g.ActiveId == id) and Style.Colors.SliderGrabActive or Style.Colors.SliderGrab, Style.GrabRounding)
    local okf, s = pcall(fmt, format, nv)
    if not okf then s = tostring(nv) end
    local vs = ImGui.CalcTextSize(s)
    w.DrawList:AddText(ImVec2(pos.x + (width - vs.x) * 0.5, pos.y + Style.FramePadding.y), Style.Colors.Text, s)
    w.DrawList:AddText(ImVec2(frame.Max.x + Style.ItemInnerSpacing.x, pos.y + Style.FramePadding.y), Style.Colors.Text, label)
    return changed, nv
end

function ImGui.SliderFloat(label, a, b, c, d, e) return sliderImpl(false, label, a, b, c, d, e) end
function ImGui.SliderInt(label, a, b, c, d, e) return sliderImpl(true, label, a, b, c, d, e) end

local mouseObj

local function newFrame()
    local t = now()
    IO.DeltaTime = clamp(t - g.Last2, 0.0005, 0.1)
    g.Last2 = t
    g.Time = t
    IO.Framerate = 1 / IO.DeltaTime
    if t - (g.vpAt or 0) > 0.5 then
        g.vpAt = t
        pcall(function()
            local vs = workspace.CurrentCamera.ViewportSize
            IO.DisplaySize = ImVec2(vs.X, vs.Y)
        end)
    end
    g.Active = isrbxactive() == true
    if not mouseObj then
        local lp = Players.LocalPlayer
        mouseObj = lp and lp:GetMouse()
    end
    if mouseObj then
        IO.MousePos = ImVec2(mouseObj.X or 0, mouseObj.Y or 0)
    end
    local d1 = g.Active and ismouse1pressed() == true
    local d2 = g.Active and ismouse2pressed() == true
    IO.MouseClicked[1] = d1 and not IO.MouseDown[1]
    IO.MouseReleased[1] = (not d1) and IO.MouseDown[1]
    IO.MouseDown[1] = d1
    IO.MouseClicked[2] = d2 and not IO.MouseDown[2]
    IO.MouseReleased[2] = (not d2) and IO.MouseDown[2]
    IO.MouseDown[2] = d2
    if IO.MouseClicked[1] then g.MouseDownAt[1] = t end
    if IO.MouseClicked[2] then g.MouseDownAt[2] = t end
    IO.KeyShift = g.Active and iskeypressed(0x10) == true
    IO.KeyCtrl = g.Active and iskeypressed(0x11) == true

    local prev = g.Frame
    if g.ActiveId and g.ActiveId ~= "##moving" and g.ActiveIdAlive ~= prev then g.ActiveId = nil end
    if g.Moving then
        if d1 and g.Moving.Frame == prev then
            g.Moving.Pos = ImVec2(IO.MousePos.x - g.MoveOff.x, IO.MousePos.y - g.MoveOff.y)
        else
            g.Moving = nil
            g.ActiveId = nil
        end
    end
    g.HoveredRoot = nil
    for i = #g.Order, 1, -1 do
        local w = g.Order[i]
        if w.Frame == prev and band(w.Flags, WF.NoMouseInputs) == 0 then
            local mx, my = IO.MousePos.x, IO.MousePos.y
            if mx >= w.Pos.x and my >= w.Pos.y and mx < w.Pos.x + w.Size.x and my < w.Pos.y + w.Size.y then
                g.HoveredRoot = w
                break
            end
        end
    end
    g.HoveredId = nil
    g.Frame = prev + 1
    g.Stack = {}
    g.Current = nil
    g.FontStack = {}
    g.Font = g.DefaultFont
    g.Next = {}
    g.Last = {}
    while #g.ColorStack > 0 do ImGui.PopStyleColor() end
    while #g.VarStack > 0 do ImGui.PopStyleVar() end
    g.Fg.n, g.Bg.n = 0, 0
    g.Fg.clip, g.Fg.cs, g.Bg.clip, g.Bg.cs = nil, {}, nil, {}
    for _, w in pairs(g.Windows) do
        w.DrawList.clip = nil
        w.DrawList.cs = {}
    end
end

local function flushWindow(w)
    flush(w.DrawList)
    for i = 1, #w.kids do flushWindow(w.kids[i]) end
end

local function noMoveChildAt(w, mx, my)
    for i = 1, #w.kids do
        local k = w.kids[i]
        if mx >= k.Pos.x and my >= k.Pos.y and mx < k.Pos.x + k.Size.x and my < k.Pos.y + k.Size.y then
            if band(k.Flags, WF.NoMove) ~= 0 or noMoveChildAt(k, mx, my) then return true end
        end
    end
    return false
end

local function render()
    local root = g.HoveredRoot
    if IO.MouseClicked[1] and root and root.Frame == g.Frame and not g.Moving then
        if band(root.Flags, WF.NoBringToFrontOnFocus) == 0 then
            for i = 1, #g.Order do
                if g.Order[i] == root then
                    table.remove(g.Order, i)
                    g.Order[#g.Order + 1] = root
                    break
                end
            end
        end
        if not g.ActiveId and not g.HoveredId and band(root.Flags, WF.NoMove) == 0
            and not noMoveChildAt(root, IO.MousePos.x, IO.MousePos.y) then
            g.Moving = root
            g.MoveOff = ImVec2(IO.MousePos.x - root.Pos.x, IO.MousePos.y - root.Pos.y)
            g.ActiveId = "##moving"
        end
    end
    D.begin()
    flush(g.Bg)
    for i = 1, #g.Order do
        local w = g.Order[i]
        if w.Frame == g.Frame then flushWindow(w) end
    end
    flush(g.Fg)
    D.finish()
end

function ImGui.IsVisible() return g.Visible end
function ImGui.SetVisible(v) g.Visible = v and true or false end
function ImGui.IsRunning() return g.Running end

function ImGui.Shutdown()
    g.Running = false
    g.Gen = g.Gen + 1
    D.destroy()
end

function ImGui.Run(fn, opts)
    opts = opts or {}
    local name = tostring(opts.Name or "default")
    _G.ImGuiMatchaApps = _G.ImGuiMatchaApps or {}
    local prev = _G.ImGuiMatchaApps[name]
    if type(prev) == "table" and prev ~= ImGui and type(prev.Shutdown) == "function" then
        pcall(prev.Shutdown)
    end
    _G.ImGuiMatchaApps[name] = ImGui
    local toggle = opts.ToggleKey
    if type(toggle) == "string" then toggle = ImGui.Key[toggle] end
    if toggle == nil and opts.ToggleKey ~= false then toggle = ImGui.Key.Insert end
    if opts.Visible ~= nil then g.Visible = opts.Visible and true or false end
    g.Gen = g.Gen + 1
    local gen = g.Gen
    g.Running = true
    D.dead = false
    g.Last2 = now()
    D.begin()
    D.finish()
    local wasVisible = false
    task.spawn(function()
        while g.Running and g.Gen == gen do
            local ok, err = pcall(function()
                newFrame()
                if toggle and ImGui.IsKeyPressed(toggle) then g.Visible = not g.Visible end
                if g.Visible then
                    if fn() ~= false then render() end
                    wasVisible = true
                elseif wasVisible then
                    wasVisible = false
                    g.Moving, g.ActiveId = nil, nil
                    D.begin()
                    D.finish()
                end
            end)
            if not ok then
                report(err)
                g.Moving, g.ActiveId = nil, nil
                wasVisible = false
                pcall(function()
                    D.begin()
                    D.finish()
                end)
            end
            task.wait(opts.Interval or 0.007)
        end
        if not g.Running then D.destroy() end
    end)
    return ImGui
end

local Png = {}
do
    local bxor, rshift = bit32.bxor, bit32.rshift
    local crcT = {}
    for i = 0, 255 do
        local c = i
        for _ = 1, 8 do
            if band(c, 1) == 1 then c = bxor(0xEDB88320, rshift(c, 1)) else c = rshift(c, 1) end
        end
        crcT[i] = c
    end
    local function crc32(s)
        local c = 0xFFFFFFFF
        for i = 1, #s do
            c = bxor(crcT[band(bxor(c, string.byte(s, i)), 0xFF)], rshift(c, 8))
        end
        return bxor(c, 0xFFFFFFFF)
    end
    local function adler32(s)
        local a, b = 1, 0
        for i = 1, #s do
            a = (a + string.byte(s, i)) % 65521
            b = (b + a) % 65521
        end
        return b * 65536 + a
    end
    local function be32(n)
        return string.char(band(rshift(n, 24), 255), band(rshift(n, 16), 255), band(rshift(n, 8), 255), band(n, 255))
    end
    local function chunk(kind, data)
        return be32(#data) .. kind .. data .. be32(crc32(kind .. data))
    end
    function Png.encode(width, height, pixel)
        local rows = {}
        for y = 0, height - 1 do
            local row = { "\0" }
            for x = 0, width - 1 do
                local r, gg, b, a = pixel(x, y)
                row[x + 2] = string.char(floor(r), floor(gg), floor(b), floor(a))
            end
            rows[y + 1] = table.concat(row)
        end
        local raw = table.concat(rows)
        local out = { "\120\1" }
        local pos, total = 1, #raw
        while pos <= total do
            local len = min(65535, total - pos + 1)
            local final = (pos + len > total) and 1 or 0
            local nlen = 65535 - len
            out[#out + 1] = string.char(final, len % 256, floor(len / 256), nlen % 256, floor(nlen / 256))
            out[#out + 1] = sub(raw, pos, pos + len - 1)
            pos = pos + len
        end
        out[#out + 1] = be32(adler32(raw))
        return "\137PNG\r\n\26\n"
            .. chunk("IHDR", be32(width) .. be32(height) .. "\8\6\0\0\0")
            .. chunk("IDAT", table.concat(out))
            .. chunk("IEND", "")
    end
end
ImGui.EncodePng = Png.encode

local ramps, rampN = {}, 0

local function ramp(dir, rgb, n)
    local prefix = dir .. n .. "_"
    local key = prefix .. rgb
    local tex = ramps[key]
    if tex then return tex, false end
    local tint = false
    if rampN >= 40 then
        rgb = WHITE
        key = prefix .. rgb
        tex = ramps[key]
        tint = true
        if tex then return tex, true end
    end
    local r, gg, b = floor(rgb / 65536), floor(rgb / 256) % 256, rgb % 256
    local data
    if dir == "L" then
        data = Png.encode(n, 1, function(x) return r, gg, b, 255 * (1 - (x + 0.5) / n) end)
    elseif dir == "R" then
        data = Png.encode(n, 1, function(x) return r, gg, b, 255 * (x + 0.5) / n end)
    elseif dir == "U" then
        data = Png.encode(1, n, function(_, y) return r, gg, b, 255 * (1 - (y + 0.5) / n) end)
    else
        data = Png.encode(1, n, function(_, y) return r, gg, b, 255 * (y + 0.5) / n end)
    end
    tex = ImGui.CreateTexture(data)
    ramps[key] = tex
    rampN = rampN + 1
    return tex, tint
end

local function rampImage(dl, dir, rgb, al, a, b)
    if al <= 0 then return end
    local span = (dir == "L" or dir == "R") and (b.x - a.x) or (b.y - a.y)
    local tex, tint = ramp(dir, rgb, max(1, floor(span + 0.5)))
    push(dl, 7, tex, a.x, a.y, b.x - a.x, b.y - a.y, al, tint and rgb or WHITE)
end

function DL:AddRectFilledMultiColor(a, b, colUL, colUR, colBR, colBL)
    local ul, aul = U(colUL)
    local ur, aur = U(colUR)
    local br, abr = U(colBR)
    local bl, abl = U(colBL)
    if not inClip(self, a.x, a.y, b.x, b.y, 1) then return end
    local w, h = b.x - a.x, b.y - a.y
    if ul == ur and ur == br and br == bl and aul == aur and aur == abr and abr == abl then
        push(self, 1, a.x, a.y, w, h, ul, aul, 0)
        return
    end
    if ul == bl and ur == br and aul == abl and aur == abr then
        if aul >= 1 and aur >= 1 then
            push(self, 1, a.x, a.y, w, h, ur, 1, 0)
            rampImage(self, "L", ul, 1, a, b)
        else
            rampImage(self, "L", ul, aul, a, b)
            rampImage(self, "R", ur, aur, a, b)
        end
        return
    end
    if ul == ur and bl == br and aul == aur and abl == abr then
        if aul >= 1 and abl >= 1 then
            push(self, 1, a.x, a.y, w, h, bl, 1, 0)
            rampImage(self, "U", ul, 1, a, b)
        else
            rampImage(self, "U", ul, aul, a, b)
            rampImage(self, "D", bl, abl, a, b)
        end
        return
    end
    push(self, 1, a.x, a.y, w, h, ul, (aul + aur + abr + abl) / 4, 0)
end

function ImGui.ColorConvertHSVtoRGB(h, s, v)
    if s <= 0 then return v, v, v end
    h = (h % 1) * 6
    local i = floor(h)
    local f = h - i
    local p, q, t = v * (1 - s), v * (1 - s * f), v * (1 - s * (1 - f))
    if i == 0 then return v, t, p
    elseif i == 1 then return q, v, p
    elseif i == 2 then return p, v, t
    elseif i == 3 then return p, q, v
    elseif i == 4 then return t, p, v end
    return v, p, q
end

function ImGui.ColorConvertRGBtoHSV(r, gg, b)
    local mx, mn = max(r, gg, b), min(r, gg, b)
    local d = mx - mn
    local h = 0
    if d > 0 then
        if mx == r then h = ((gg - b) / d) % 6
        elseif mx == gg then h = (b - r) / d + 2
        else h = (r - gg) / d + 4 end
        h = h / 6
    end
    return h, (mx > 0) and (d / mx) or 0, mx
end

function ImGui.ColorConvertFloat4ToU32(v)
    return ImColor(v.x * 255 + 0.5, v.y * 255 + 0.5, v.z * 255 + 0.5, v.w * 255 + 0.5)
end

function ImGui.GetTextLineHeight() return g.Font.Size end
function ImGui.GetMousePos() return ImVec2(IO.MousePos.x, IO.MousePos.y) end
function ImGui.IsMouseDown(button) return IO.MouseDown[(button or 0) + 1] == true end
function ImGui.IsMouseReleased(button) return IO.MouseReleased[(button or 0) + 1] == true end

function ImGui.IsMouseClicked(button, rep)
    local i = (button or 0) + 1
    if IO.MouseClicked[i] then return true end
    if rep and IO.MouseDown[i] then
        local held = g.Time - (g.MouseDownAt[i] or g.Time)
        if held > 0.3 then
            local prevHeld = held - IO.DeltaTime
            return floor((held - 0.3) / 0.06) ~= floor((prevHeld - 0.3) / 0.06)
        end
    end
    return false
end

function ImGui.SetWindowPos(name, pos)
    local w = g.Windows[name]
    if w then w.Pos = ImVec2(pos.x, pos.y) end
end

function ImGui.SetWindowSize(name, size)
    local w = g.Windows[name]
    if w then w.Size = ImVec2(size.x, size.y) end
end

function ImGui.SetNextWindowSizeConstraints() end

do
    local K = ImGui.Key
    K.None = 0
    K.MouseLeft, K.MouseRight, K.MouseMiddle = 0x01, 0x02, 0x04
    K.Backspace, K.Enter, K.Space = 0x08, 0x0D, 0x20
    K.LeftArrow, K.UpArrow, K.RightArrow, K.DownArrow = 0x25, 0x26, 0x27, 0x28
    K.LeftShift, K.LeftCtrl, K.RightCtrl, K.CapsLock = 0xA0, 0xA2, 0xA3, 0x14
    K.F11, K.F12 = 0x7A, 0x7B
    local names = {
        [0x01] = "MouseLeft", [0x02] = "MouseRight", [0x04] = "MouseMiddle", [0x05] = "MouseX1", [0x06] = "MouseX2",
        [0x08] = "Backspace", [0x09] = "Tab", [0x0D] = "Enter", [0x14] = "CapsLock", [0x1B] = "Escape", [0x20] = "Space",
        [0x21] = "PageUp", [0x22] = "PageDown", [0x23] = "End", [0x24] = "Home", [0x25] = "LeftArrow", [0x26] = "UpArrow",
        [0x27] = "RightArrow", [0x28] = "DownArrow", [0x2D] = "Insert", [0x2E] = "Delete",
        [0xA0] = "LeftShift", [0xA1] = "RightShift", [0xA2] = "LeftCtrl", [0xA3] = "RightCtrl", [0xA4] = "LeftAlt", [0xA5] = "RightAlt",
        [0xBA] = "Semicolon", [0xBB] = "Equal", [0xBC] = "Comma", [0xBD] = "Minus", [0xBE] = "Period", [0xBF] = "Slash",
        [0xC0] = "GraveAccent", [0xDB] = "LeftBracket", [0xDC] = "Backslash", [0xDD] = "RightBracket", [0xDE] = "Apostrophe",
    }
    for i = 0, 25 do
        names[0x41 + i] = string.char(65 + i)
        K[string.char(65 + i)] = 0x41 + i
    end
    for i = 0, 9 do
        names[0x30 + i] = tostring(i)
        K["_" .. i] = 0x30 + i
    end
    for i = 1, 12 do names[0x6F + i] = "F" .. i end
    local list = {}
    for vk in pairs(names) do list[#list + 1] = vk end
    table.sort(list)
    ImGui.NamedKeys = list
    ImGui.KeyNames = names
    function ImGui.GetKeyName(vk) return names[vk] or "Unknown" end
end

do
    local rawPressed = ImGui.IsKeyPressed
    function ImGui.IsKeyPressed(vk, rep)
        if not vk or vk == 0 then return false end
        local pressed = rawPressed(vk)
        if pressed or not rep then return pressed end
        local k = g.Keys[vk]
        if not (k and k.down) then return false end
        if k.rf == g.Frame then return k.rv end
        k.rf = g.Frame
        k.rv = false
        if not k.since or k.sinceFrame ~= g.Frame - 1 then k.since = g.Time end
        k.sinceFrame = g.Frame
        local held = g.Time - k.since
        if held > 0.4 then
            local prevHeld = held - IO.DeltaTime
            k.rv = floor((held - 0.4) / 0.04) ~= floor((prevHeld - 0.4) / 0.04)
        end
        return k.rv
    end
end

do
    local chars = {}
    local list = {}
    local function defc(vk, lo, up)
        chars[vk] = { lo, up }
        list[#list + 1] = vk
    end
    for i = 0, 25 do defc(0x41 + i, string.char(97 + i), string.char(65 + i)) end
    local shifted = ")!@#$%^&*("
    for i = 0, 9 do
        defc(0x30 + i, tostring(i), sub(shifted, i + 1, i + 1))
        defc(0x60 + i, tostring(i), tostring(i))
    end
    defc(0x20, " ", " ") defc(0xBD, "-", "_") defc(0xBB, "=", "+") defc(0xDB, "[", "{") defc(0xDD, "]", "}")
    defc(0xDC, "\\", "|") defc(0xBA, ";", ":") defc(0xDE, "'", "\"") defc(0xBC, ",", "<") defc(0xBE, ".", ">")
    defc(0xBF, "/", "?") defc(0xC0, "`", "~") defc(0x6E, ".", ".") defc(0x6D, "-", "-")
    local queue, queueFrame, lastPoll = {}, -1, -10
    function ImGui.GetInputCharacters()
        if queueFrame == g.Frame then return queue end
        local fresh = lastPoll ~= g.Frame - 1
        lastPoll = g.Frame
        queueFrame = g.Frame
        queue = {}
        if IO.KeyCtrl then
            for i = 1, #list do ImGui.IsKeyPressed(list[i], true) end
            return queue
        end
        local caps = false
        for i = 1, #list do
            local vk = list[i]
            if ImGui.IsKeyPressed(vk, true) and not fresh then
                local c = chars[vk]
                local up = IO.KeyShift
                if vk >= 0x41 and vk <= 0x5A and caps then up = not up end
                queue[#queue + 1] = up and c[2] or c[1]
            end
        end
        return queue
    end
end

function ImGui.SetClipboardText(text)
    pcall(function() setclipboard(tostring(text)) end)
end

function ImGui.GetClipboardText()
    local ok, v = pcall(function() return getclipboard() end)
    if ok and type(v) == "string" then return v end
    return ""
end

ImGui.SystemFontMetrics = {
    MetricSize = 13,
    SpaceWidth = 1.85,
    DefaultWidth = 6.2,
    Widths = {
        ["!"] = 3.23, ["\""] = 4.4, ["#"] = 7.01, ["$"] = 7.08, ["%"] = 9.11, ["&"] = 7.16, ["'"] = 2.39,
        ["("] = 4.16, [")"] = 4.16, ["*"] = 5.74, ["+"] = 7.33, [","] = 3.16, ["-"] = 5.1, ["."] = 3.11,
        ["/"] = 4.04, ["0"] = 7.11, ["1"] = 5.2, ["2"] = 6.75, ["3"] = 7.09, ["4"] = 7.2, ["5"] = 6.82, ["6"] = 6.99,
        ["7"] = 6.37, ["8"] = 6.95, ["9"] = 6.99, [":"] = 3.11, [";"] = 3.16, ["<"] = 7.33, ["="] = 7.33,
        [">"] = 7.33, ["?"] = 5.78, ["@"] = 10.65, ["A"] = 7.7, ["B"] = 7.2, ["C"] = 8.09, ["D"] = 7.94,
        ["E"] = 6.63, ["F"] = 6.45, ["G"] = 8.24, ["H"] = 8.17, ["I"] = 2.97, ["J"] = 6.07, ["K"] = 7.31,
        ["L"] = 6.21, ["M"] = 9.88, ["N"] = 8.22, ["O"] = 8.45, ["P"] = 7.03, ["Q"] = 8.46, ["R"] = 7.1,
        ["S"] = 7.08, ["T"] = 7.16, ["U"] = 8.12, ["V"] = 7.7, ["W"] = 10.76, ["X"] = 7.33, ["Y"] = 7.53,
        ["Z"] = 7.03, ["["] = 4.16, ["\\"] = 4.04, ["]"] = 4.16, ["^"] = 5.23, ["_"] = 5.06, ["`"] = 5.47,
        ["a"] = 6.26, ["b"] = 6.88, ["c"] = 6.25, ["d"] = 6.88, ["e"] = 6.46, ["f"] = 4.06, ["g"] = 6.79,
        ["h"] = 6.62, ["i"] = 2.74, ["j"] = 2.74, ["k"] = 6.12, ["l"] = 2.74, ["m"] = 9.72, ["n"] = 6.57,
        ["o"] = 6.63, ["p"] = 6.79, ["q"] = 6.79, ["r"] = 4.23, ["s"] = 5.9, ["t"] = 4.09, ["u"] = 6.54,
        ["v"] = 6.23, ["w"] = 9.08, ["x"] = 6.06, ["y"] = 6.23, ["z"] = 6.07, ["{"] = 4.16, ["|"] = 3.77,
        ["}"] = 4.16, ["~"] = 7.33,
    },
}

ImGui.Internal = { g = g, D = D }

return ImGui
end)()

local ImVec2, ImRect, ImColor = ImGui.ImVec2, ImGui.ImRect, ImGui.ImColor
local WindowFlags = ImGui.WindowFlags
local io = ImGui.GetIO()
local G = ImGui.Internal.g
local floor, min, max = math.floor, math.min, math.max
local sub, fmt = string.sub, string.format

local function clamp(v, a, b)
    if v < a then return a elseif v > b then return b end
    return v
end

local Font = ImGui.AddFont({
    Font = Drawing.Fonts[FONT] or Drawing.Fonts.System,
    Size = TEXT_SIZE,
    WideSpaces = WIDE_SPACES,
    Advance = 0.48,
    Metrics = (FONT == "System") and ImGui.SystemFontMetrics or nil,
})

local M = {
    WindowW = 524, WindowH = 412, ContentBottom = 396, Top = 46, SectionStep = 8,
    ColX0 = { 14, 266 }, ColX1 = { 256, 508 },
    TitleX = 12, TitleBase = 18, TabRight = 512, TabGap = 8,
    ContentTop = 34, BottomPad = 10,
    CheckRow = 22, LabelRow = 18, ComboAdv = 18, SliderAdv = 12, ButtonAdv = 20, TextAdv = 24, ListGap = 8, ListRow = 16,
    PanelPad = 12, PanelW = 224, PanelGap = 4,
    PopupRows = 8, PickerW = 157, PickerH = 162, TipW = 202, TipH = 58,
}

local Col = {
    bg = ImColor(13, 13, 13), black = ImColor(0, 0, 0), white = ImColor(255, 255, 255),
    borderDark = ImColor(3, 2, 2), borderLight = ImColor(36, 34, 33), groupLight = ImColor(36, 36, 37),
    line = ImColor(180, 180, 185), text = ImColor(199, 199, 199), active = ImColor(255, 255, 255),
    title = ImColor(190, 190, 200), dim = ImColor(128, 128, 130), tab = ImColor(180, 180, 180),
    group = ImColor(186, 186, 198), selected = ImColor(10, 10, 20),
    popupBorder = ImColor(34, 35, 35), popupBg = ImColor(10, 11, 9), pickerBg = ImColor(14, 14, 12),
    tooltipBg = ImColor(13, 14, 12), fieldBg = ImColor(13, 15, 13), hover = ImColor(30, 32, 34),
    hoverEdge = ImColor(43, 44, 46), selEdge = ImColor(14, 14, 14), corner = ImColor(13, 13, 13, 128),
    thumb = ImColor(70, 70, 76), grey = ImColor(128, 128, 128),
}

local Shade = {
    frameTop = { 20, 20, 20 }, frameBottom = { 17, 17, 17 },
    offTop = { 18, 18, 18 }, offMid = { 20, 20, 20 }, offBot = { 17, 17, 17 },
    trackTop = { 24, 24, 24 }, trackBot = { 16, 16, 16 },
}

local DEFAULT_ACCENT = { 180, 180, 208 }
local ACCENT_BASE = {
    checkTop = { 179, 179, 208 }, checkBot = { 181, 181, 205 },
    sliderTop = { 170, 170, 190 }, sliderBot = { 115, 115, 130 },
    selTop = { 176, 176, 204 }, selMid = { 134, 134, 156 }, selBot = { 96, 96, 108 },
    listTop = { 176, 177, 202 }, listMid = { 133, 138, 162 }, listBot = { 108, 112, 121 },
}
local Theme = { Accent = { 180, 180, 208 } }
local ACCENT_TINT = { line = { 180, 180, 185 }, title = { 190, 190, 200 }, group = { 186, 186, 198 } }

local Library = {}
local Util = {}
local Draw = { Clip = nil, Stack = {} }
local Edit = {}
local Popup = { Kind = nil, Owner = nil, Scroll = 0, Hover = nil, Armed = nil, Drag = nil, Grab = 0 }
local Classes = {
    Window = {}, Tab = {}, Section = {}, Checkbox = {}, Label = {}, Dropdown = {}, Slider = {}, Button = {},
    ButtonRow = {}, List = {}, TextBox = {}, Keybind = {}, Gear = {}, ColorPicker = {},
}
for _, class in pairs(Classes) do class.__index = class end

do
    local KEY_ALIASES = {
        LeftControl = "LeftCtrl", RightControl = "RightCtrl", Return = "Enter", Up = "UpArrow", Down = "DownArrow", Left = "LeftArrow", Right = "RightArrow",
        Zero = "0", One = "1", Two = "2", Three = "3", Four = "4", Five = "5", Six = "6", Seven = "7", Eight = "8", Nine = "9",
        Backquote = "GraveAccent", Equals = "Equal", Quote = "Apostrophe", BackSlash = "Backslash",
        MouseButton3 = "MouseMiddle",
    }
    local MODES = { "Toggle", "Hold", "Always" }
    Util.Modes = MODES

    function Util.Options(options)
        if type(options) ~= "table" then return {} end
        return options
    end

    function Util.Text(value, default)
        if value == nil then return default end
        return tostring(value)
    end

    function Util.Fire(callback, ...)
        if type(callback) ~= "function" then return end
        local ok, err = pcall(callback, ...)
        if not ok then
            Library.LastError = tostring(err)
            pcall(warn, "insomnia_lib callback failed: " .. tostring(err))
        end
    end

    function Util.Key(key)
        if key == nil or key == false then return 0 end
        if type(key) == "number" then
            if key < 0 then return 0 end
            return floor(key)
        end
        local name = tostring(key)
        name = string.match(name, "([%w_]+)$") or name
        if name == "" or name == "None" or name == "Unknown" then return 0 end
        name = KEY_ALIASES[name] or name
        local vk = ImGui.Key[name]
        if type(vk) == "number" then return vk end
        local names = ImGui.KeyNames or {}
        for code, known in pairs(names) do
            if known == name then return code end
        end
        local lower = string.lower(name)
        for known, code in pairs(ImGui.Key) do
            if type(code) == "number" and string.lower(tostring(known)) == lower then return code end
        end
        for code, known in pairs(names) do
            if string.lower(known) == lower then return code end
        end
        return 0
    end

    function Util.KeyName(vk)
        if type(vk) ~= "number" or vk == 0 then return nil end
        local names = ImGui.KeyNames or {}
        return names[vk]
    end

    local SHORT_NAMES = { [1] = "m1", [2] = "m2", [4] = "m3", [5] = "x1", [6] = "x2" }

    function Util.KeyLabel(vk)
        return SHORT_NAMES[vk] or Util.KeyName(vk)
    end
    Library.KeyLabel = Util.KeyLabel

    function Util.Mode(mode)
        if type(mode) == "number" then return MODES[floor(mode)] or "Toggle" end
        local lower = string.lower(tostring(mode or ""))
        for i = 1, #MODES do
            if string.lower(MODES[i]) == lower then return MODES[i] end
        end
        return "Toggle"
    end

    function Util.Color(value)
        if value == nil then return nil end
        local r, g, b, a
        local ok = pcall(function()
            if type(value) == "table" then
                r = value[1] or value.r or value.R
                g = value[2] or value.g or value.G
                b = value[3] or value.b or value.B
                a = value[4] or value.a or value.A
            else
                r, g, b = value.R, value.G, value.B
            end
        end)
        if not ok then return nil end
        r, g, b, a = tonumber(r), tonumber(g), tonumber(b), tonumber(a)
        if not (r and g and b) then return nil end
        if r > 1 or g > 1 or b > 1 then
            r, g, b = r / 255, g / 255, b / 255
            if a and a > 1 then a = a / 255 end
        end
        if a then a = clamp(a, 0, 1) end
        return clamp(r, 0, 1), clamp(g, 0, 1), clamp(b, 0, 1), a
    end

    function Util.Flag(flag)
        if flag ~= nil and tostring(flag) ~= "" then return tostring(flag) end
        Library.FlagCounter = Library.FlagCounter + 1
        local name = "Flag" .. Library.FlagCounter
        while Library.Flags[name] do
            Library.FlagCounter = Library.FlagCounter + 1
            name = "Flag" .. Library.FlagCounter
        end
        return name
    end

    function Util.Register(control)
        control.Visible = true
        Library.Flags[control.Flag] = control
        Library.Controls[#Library.Controls + 1] = control
        return control
    end

    function Util.Add(section, control)
        control.Section = section
        section.Controls[#section.Controls + 1] = control
        return Util.Register(control)
    end

    function Util.Content(content)
        local list = {}
        if type(content) ~= "table" then return list end
        local seen = {}
        for _, entry in ipairs(content) do
            local name = tostring(entry)
            if not seen[name] then
                seen[name] = true
                list[#list + 1] = name
            end
        end
        return list
    end

    function Util.Index(list, name)
        for index, entry in ipairs(list) do
            if entry == name then return index end
        end
        return nil
    end

    function Util.Format(format, value)
        local ok, text = pcall(fmt, format, value)
        if ok then return text end
        return tostring(value)
    end

    function Util.Find(list, target)
        if type(target) == "table" then
            for index, entry in ipairs(list) do
                if entry == target then return index end
            end
            return nil
        end
        if type(target) == "string" then
            for index, entry in ipairs(list) do
                if entry.Name == target then return index end
            end
        end
        local index = tonumber(target)
        if index and list[floor(index)] then return floor(index) end
        return nil
    end

    function Util.ApplyAccent(r, g, b)
        Theme.Accent = { r, g, b }
        for name, base in pairs(ACCENT_BASE) do
            Theme[name] = {
                clamp(floor(base[1] * r / DEFAULT_ACCENT[1] + 0.5), 0, 255),
                clamp(floor(base[2] * g / DEFAULT_ACCENT[2] + 0.5), 0, 255),
                clamp(floor(base[3] * b / DEFAULT_ACCENT[3] + 0.5), 0, 255),
            }
        end
        local function tint(base)
            return ImColor(
                clamp(floor(base[1] * r / DEFAULT_ACCENT[1] + 0.5), 0, 255),
                clamp(floor(base[2] * g / DEFAULT_ACCENT[2] + 0.5), 0, 255),
                clamp(floor(base[3] * b / DEFAULT_ACCENT[3] + 0.5), 0, 255))
        end
        Col.line = tint(ACCENT_TINT.line)
        Col.title = tint(ACCENT_TINT.title)
        Col.group = tint(ACCENT_TINT.group)
    end
    Util.ApplyAccent(DEFAULT_ACCENT[1], DEFAULT_ACCENT[2], DEFAULT_ACCENT[3])

    function Util.Item(id, x0, y0, x1, y1)
        local c = Draw.Clip
        if c then
            if x0 < c[1] then x0 = c[1] end
            if y0 < c[2] then y0 = c[2] end
            if x1 > c[3] then x1 = c[3] end
            if y1 > c[4] then y1 = c[4] end
            if x1 <= x0 or y1 <= y0 then return false, false, false end
        end
        local iid = ImGui.GetID(id)
        local bb = ImRect(x0, y0, x1, y1)
        ImGui.ItemAdd(bb, iid)
        return ImGui.ButtonBehavior(bb, iid)
    end

    function Util.Thumb(id, x, y0, y1, view, total, scroll)
        local maxScroll = total - view
        if maxScroll <= 0 or y1 - y0 < 8 then return 0, nil end
        scroll = clamp(scroll or 0, 0, maxScroll)
        local trackH = y1 - y0
        local thumbH = max(10, floor(trackH * view / total + 0.5))
        if thumbH > trackH then thumbH = trackH end
        local range = trackH - thumbH
        local thumbY = y0 + floor(range * scroll / maxScroll + 0.5)
        local _, hovered, held = Util.Item(id, x - 2, y0, x + 5, y1)
        local grab = Library.Grab
        id = ImGui.GetID(id)
        if held then
            local my = io.MousePos.y
            if grab.Id ~= id then
                grab.Id = id
                if my >= thumbY and my < thumbY + thumbH then grab.Off = my - thumbY else grab.Off = thumbH * 0.5 end
            end
            if range > 0 then scroll = floor(clamp((my - grab.Off - y0) / range, 0, 1) * maxScroll + 0.5) end
            thumbY = y0 + floor(range * scroll / maxScroll + 0.5)
        elseif grab.Id == id then
            grab.Id = nil
        end
        return scroll, { x, thumbY, thumbY + thumbH, (hovered or held) and Col.line or Col.thumb }
    end

    function Util.Tip(text, hovered)
        if hovered and type(text) == "string" and text ~= "" then Library.TipText = text end
    end
end

do
    local VA, VB = ImVec2(0, 0), ImVec2(0, 0)
    local WINDOW_CORNER = "00000000000000000000000000000000030202140302025603020298030202DA00000000000000000000000003020273060404FF0E0D0CFF171514FF1F1D1CFF000000000000000003020273090808FF211F1EFF1C1B1AFF161615FF101010FF0000000003020273090808FF211F1EFF151514FF0D0D0DFF0D0D0DFF0D0D0DFF03020214060404FF211F1EFF151514FF0D0D0DFF0D0D0DFF0D0D0DFF0D0D0DFF030202560E0D0CFF1C1B1AFF0D0D0DFF0D0D0DFF0D0D0DFF0D0D0DFF0D0D0DFF03020298171514FF161615FF0D0D0DFF0D0D0DFF0D0D0DFF0D0D0DFF0D0D0DFF030202DA1F1D1CFF101010FF0D0D0DFF0D0D0DFF0D0D0DFF0D0D0DFF0D0D0DFF"
    local GROUP_CORNER = "0D0D0DFF0D0D0DFF0D0D0DFF090909FF050505FF020202FF0D0D0DFF0D0D0DFF050505FF0C0C0CFF151516FF1F1F20FF0D0D0DFF050505FF0E0E0EFF212122FF161617FF101011FF090909FF0C0C0CFF212122FF111111FF0D0D0DFF0D0D0DFF050505FF151516FF161617FF0D0D0DFF0D0D0DFF0D0D0DFF020202FF1F1F20FF101011FF0D0D0DFF0D0D0DFF0D0D0DFF"
    local GEAR = "000003001187F6F582060B060300010B05000F99F9FD990B030904070C737111A5FBFCF8FF9F21716E082DF5FFFAFFFDFBFAFCF7FCFDFD2B8FFDFEFFFFFFFDFDFFF9FCFFF5931EA9FFFFFF74231E75FFFEFFA225004BFDFFFA1E0D001FFCF6F748020242FEFFF81C020022FAF9FA470720A7FDFFFF77211E79FCFFF9A8218AFFFEFDFEFCF8FAFFFEFBFAF88F32F4FDFFF2FAFFFDFDFFFBFCFA30076C6D1D9CFFFFFFFC9C196F6B13000507070798FEFF9A0A00050603000207030982F3F88C0705040000"
    local ROUND = { [2] = { { 0.39, 0.77 } }, [3] = { { 0, 0.39, 0.77 }, { 0.39, 1, 1 }, { 0.77, 1, 1 } } }
    local HUES = {
        ImColor(255, 0, 0), ImColor(255, 255, 0), ImColor(0, 255, 0), ImColor(0, 255, 255),
        ImColor(0, 0, 255), ImColor(255, 0, 255), ImColor(255, 0, 0),
    }
    local CLEAR = ImColor(0, 0, 0, 0)

    function Draw.Fill(dl, x0, y0, x1, y1, col)
        VA.x, VA.y, VB.x, VB.y = x0, y0, x1, y1
        dl:AddRectFilled(VA, VB, col)
    end
    local Fill = Draw.Fill

    function Draw.PushClip(dl, x0, y0, x1, y1)
        local c = Draw.Clip
        if c then
            if x0 < c[1] then x0 = c[1] end
            if y0 < c[2] then y0 = c[2] end
            if x1 > c[3] then x1 = c[3] end
            if y1 > c[4] then y1 = c[4] end
        end
        Draw.Stack[#Draw.Stack + 1] = c or false
        Draw.Clip = { x0, y0, x1, y1 }
        VA.x, VA.y, VB.x, VB.y = x0, y0, x1, y1
        dl:PushClipRect(VA, VB, false)
    end

    function Draw.PopClip(dl)
        local n = #Draw.Stack
        if n == 0 then
            Draw.Clip = nil
        else
            Draw.Clip = Draw.Stack[n] or nil
            Draw.Stack[n] = nil
        end
        dl:PopClipRect()
    end

    function Draw.RawClip(dl, x0, y0, x1, y1)
        VA.x, VA.y, VB.x, VB.y = x0, y0, x1, y1
        dl:PushClipRect(VA, VB, true)
    end

    function Draw.Base(size)
        if size == nil or size == TEXT_SIZE then return TEXT_BASELINE end
        return floor(TEXT_BASELINE * size / TEXT_SIZE + 0.5)
    end

    function Draw.AccentLine(dl, x0, y0, x1, y1)
        Fill(dl, x0, y0, x1, y1, Col.line)
    end

    function Draw.Width(text, size)
        if text == "" then return 0 end
        return ImGui.CalcTextSize(text, Font, size or TEXT_SIZE).x
    end

    function Draw.Text(dl, x, baseline, col, text, size)
        size = size or TEXT_SIZE
        VA.x, VA.y = floor(x), baseline - Draw.Base(size)
        dl:AddText(Font, size, VA, col, text)
    end

    function Draw.TextCentered(dl, cx, baseline, col, text, size)
        Draw.Text(dl, cx - Draw.Width(text, size) * 0.5, baseline, col, text, size)
    end

    function Draw.TextOutlined(dl, x, baseline, col, text, size)
        x = floor(x)
        Draw.Text(dl, x - 1, baseline, Col.black, text, size)
        Draw.Text(dl, x + 1, baseline, Col.black, text, size)
        Draw.Text(dl, x, baseline - 1, Col.black, text, size)
        Draw.Text(dl, x, baseline + 1, Col.black, text, size)
        Draw.Text(dl, x, baseline, col, text, size)
    end

    function Draw.Grad(dl, x0, y0, x1, y1, top, bottom, span, off)
        local n = y1 - y0
        span = span or n
        off = off or 0
        local runY, runKey, runCol = y0, nil, nil
        for k = 0, n do
            local key, r, g, b
            if k < n then
                local t = clamp((k + 0.5 - off) / span, 0, 1)
                r = floor(top[1] + (bottom[1] - top[1]) * t + 0.5)
                g = floor(top[2] + (bottom[2] - top[2]) * t + 0.5)
                b = floor(top[3] + (bottom[3] - top[3]) * t + 0.5)
                key = (r * 256 + g) * 256 + b
            end
            if key ~= runKey then
                if runKey then Fill(dl, x0, runY, x1, y0 + k, runCol) end
                runY, runKey = y0 + k, key
                if key then runCol = ImColor(r, g, b) end
            end
        end
    end

    function Draw.Border(dl, x0, y0, x1, y1)
        Fill(dl, x0, y0, x1, y1, Col.black)
        Fill(dl, x0, y0, x0 + 1, y0 + 1, Col.corner)
        Fill(dl, x1 - 1, y0, x1, y0 + 1, Col.corner)
        Fill(dl, x0, y1 - 1, x0 + 1, y1, Col.corner)
        Fill(dl, x1 - 1, y1 - 1, x1, y1, Col.corner)
    end

    function Draw.Frame(dl, x0, y0, x1, y1, top, bottom)
        Draw.Border(dl, x0, y0, x1 + 1, y1 + 1)
        Draw.Grad(dl, x0 + 1, y0 + 1, x1, y1, top or Shade.frameTop, bottom or Shade.frameBottom)
    end

    local function decode(hex, n, channels)
        local rows = {}
        local pos = 1
        for y = 1, n do
            local row = {}
            for x = 1, n do
                local p = {}
                for c = 1, channels do
                    p[c] = tonumber(sub(hex, pos, pos + 1), 16) or 0
                    pos = pos + 2
                end
                row[x] = p
            end
            rows[y] = row
        end
        return rows
    end

    local function bitmap(rows, w, h)
        local ok, data = pcall(ImGui.EncodePng, w, h, function(x, y)
            local p = rows[y + 1][x + 1]
            return p[1], p[2], p[3], p[4]
        end)
        return { rows = rows, w = w, h = h, tex = ImGui.CreateTexture(ok and data or nil) }
    end

    local function corners(hex, n, open)
        local base = decode(hex, n, 4)
        if open then
            for y = 1, n do
                local row, x, last = base[y], 1, 14
                while x <= n and row[x][1] == 13 do
                    row[x] = { 0, 0, 0, 0 }
                    x = x + 1
                end
                while x <= n and row[x][1] < last do
                    last = row[x][1]
                    row[x] = { 2, 2, 2, min(255, floor((13 - last) * 255 / 11 + 0.5)) }
                    x = x + 1
                end
            end
        end
        local set = { n = n }
        for q = 1, 4 do
            local flipX, flipY = (q == 2 or q == 4), (q >= 3)
            local rows = {}
            for y = 1, n do
                local row = {}
                for x = 1, n do
                    row[x] = base[flipY and (n + 1 - y) or y][flipX and (n + 1 - x) or x]
                end
                rows[y] = row
            end
            set[q] = bitmap(rows, n, n)
        end
        return set
    end

    function Draw.Bitmap(dl, bmp, x, y)
        local c = Draw.Clip
        local w, h = bmp.w, bmp.h
        if c and (x >= c[3] or y >= c[4] or x + w <= c[1] or y + h <= c[2]) then return end
        if USE_IMAGES and bmp.tex.data and (not c or (x >= c[1] and y >= c[2] and x + w <= c[3] and y + h <= c[4])) then
            VA.x, VA.y, VB.x, VB.y = x, y, x + w, y + h
            dl:AddImage(bmp.tex, VA, VB)
            return
        end
        for row = 1, h do
            local line = bmp.rows[row]
            local runX, runKey, runP = 0, nil, nil
            for i = 1, w + 1 do
                local p = line[i]
                local key = p and (((p[1] * 256 + p[2]) * 256 + p[3]) * 256 + p[4]) or nil
                if key ~= runKey then
                    if runKey and runP[4] > 0 then
                        Fill(dl, x + runX, y + row - 1, x + i - 1, y + row, ImColor(runP[1], runP[2], runP[3], runP[4]))
                    end
                    runX, runKey, runP = i - 1, key, p
                end
            end
        end
    end

    Draw.WindowCorners = corners(WINDOW_CORNER, 8)
    Draw.GroupCorners = corners(GROUP_CORNER, 6)
    Draw.PanelCorners = corners(GROUP_CORNER, 6, true)
    do
        local alpha = decode(GEAR, 14, 1)
        local rows = {}
        for y = 1, 16 do
            local row = {}
            for x = 1, 16 do
                local a = 0
                if x > 1 and x < 16 and y > 1 and y < 16 then
                    a = alpha[y - 1][x - 1][1]
                    if a <= 2 then a = 0 end
                end
                row[x] = { 205, 205, 205, a }
            end
            rows[y] = row
        end
        Draw.GearBitmap = bitmap(rows, 16, 16)
    end

    function Draw.Ring(dl, set, x0, y0, x1, y1, dark, light, bg)
        local n = set.n
        Draw.Bitmap(dl, set[1], x0, y0)
        Draw.Bitmap(dl, set[2], x1 - n, y0)
        Draw.Bitmap(dl, set[3], x0, y1 - n)
        Draw.Bitmap(dl, set[4], x1 - n, y1 - n)
        Fill(dl, x0 + n, y0, x1 - n, y0 + 1, dark)
        Fill(dl, x0 + n, y0 + 1, x1 - n, y0 + 2, light)
        Fill(dl, x0, y0 + n, x0 + 1, y1 - n, dark)
        Fill(dl, x0 + 1, y0 + n, x0 + 2, y1 - n, light)
        Fill(dl, x1 - 2, y0 + n, x1 - 1, y1 - n, light)
        Fill(dl, x1 - 1, y0 + n, x1, y1 - n, dark)
        Fill(dl, x0 + n, y1 - 2, x1 - n, y1 - 1, light)
        Fill(dl, x0 + n, y1 - 1, x1 - n, y1, dark)
        if bg then
            Fill(dl, x0 + n, y0 + 2, x1 - n, y0 + n, bg)
            Fill(dl, x0 + 2, y0 + n, x1 - 2, y1 - n, bg)
            Fill(dl, x0 + n, y1 - n, x1 - n, y1 - 2, bg)
        end
    end

    function Draw.RoundCut(dl, x0, y0, x1, y1, radius, bg)
        local mask = ROUND[radius]
        if not mask then return end
        for row = 1, #mask do
            local line = mask[row]
            for i = 1, #line do
                local cover = line[i]
                if cover < 1 then
                    local col = ImColor(bg[1], bg[2], bg[3], floor((1 - cover) * 255 + 0.5))
                    local dx, dy = i - 1, row - 1
                    Fill(dl, x0 + dx, y0 + dy, x0 + dx + 1, y0 + dy + 1, col)
                    Fill(dl, x1 - dx - 1, y0 + dy, x1 - dx, y0 + dy + 1, col)
                    Fill(dl, x0 + dx, y1 - dy - 1, x0 + dx + 1, y1 - dy, col)
                    Fill(dl, x1 - dx - 1, y1 - dy - 1, x1 - dx, y1 - dy, col)
                end
            end
        end
    end

    function Draw.Checker(dl, x0, y0, x1, y1, r, g, b, a, grid)
        local light, dark = 204 / 255, 128 / 255
        local c1 = ImGui.ImColorF(light + (r - light) * a, light + (g - light) * a, light + (b - light) * a, 1)
        local c2 = ImGui.ImColorF(dark + (r - dark) * a, dark + (g - dark) * a, dark + (b - dark) * a, 1)
        Fill(dl, x0, y0, x1, y1, c1)
        local yi = 0
        while true do
            local ya = min(floor(y0 + yi * grid + 0.5), y1)
            local yb = min(floor(y0 + (yi + 1) * grid + 0.5), y1)
            if ya >= y1 then break end
            local xi = yi % 2
            while true do
                local xa = min(floor(x0 + xi * grid + 0.5), x1)
                local xb = min(floor(x0 + (xi + 1) * grid + 0.5), x1)
                if xa >= x1 then break end
                if xb > xa and yb > ya then Fill(dl, xa, ya, xb, yb, c2) end
                xi = xi + 2
            end
            yi = yi + 1
        end
    end

    function Draw.Swatch(dl, x0, y0, x1, y1, rgba)
        local r, g, b, a = rgba[1], rgba[2], rgba[3], rgba[4]
        if a < 1 then
            Draw.Checker(dl, x0, y0, x1, y1, r, g, b, a, (y1 - y0) * 0.5)
            Draw.RoundCut(dl, x0, y0, x1, y1, 2, { 13, 13, 13 })
            return
        end
        local cr, cg, cb = floor(r * 255 + 0.5), floor(g * 255 + 0.5), floor(b * 255 + 0.5)
        local er, eg, eb = floor(cr * 0.8 + 0.5), floor(cg * 0.8 + 0.5), floor(cb * 0.8 + 0.5)
        local edge = ImColor(er, eg, eb)
        local mask = ROUND[2][1]
        Fill(dl, x0 + 2, y0, x1 - 2, y0 + 1, edge)
        Fill(dl, x0 + 2, y1 - 1, x1 - 2, y1, edge)
        for i = 1, 2 do
            local col = ImColor(er, eg, eb, floor(mask[i] * 255 + 0.5))
            Fill(dl, x0 + i - 1, y0, x0 + i, y0 + 1, col)
            Fill(dl, x1 - i, y0, x1 - i + 1, y0 + 1, col)
            Fill(dl, x0 + i - 1, y1 - 1, x0 + i, y1, col)
            Fill(dl, x1 - i, y1 - 1, x1 - i + 1, y1, col)
        end
        Draw.Grad(dl, x0, y0 + 1, x1, y1 - 1, { cr, cg, cb },
            { floor(cr * 0.96 + 0.5), floor(cg * 0.96 + 0.5), floor(cb * 0.96 + 0.5) })
    end

    function Draw.Gear(dl, x, y)
        Draw.Bitmap(dl, Draw.GearBitmap, x, y)
    end

    function Draw.Arrows(dl, x, y, barW, y0, y1)
        y = clamp(y, y0 + 2, y1 - 3)
        for row = -3, 3 do
            local w = 4 - math.abs(row)
            local top = y + row
            Fill(dl, x, top, x + w, top + 1, Col.black)
            Fill(dl, x + barW - w, top, x + barW, top + 1, Col.black)
            if w > 1 then
                Fill(dl, x, top, x + w - 1, top + 1, Col.white)
                Fill(dl, x + barW - w + 1, top, x + barW, top + 1, Col.white)
            end
        end
    end

    function Draw.Picker(dl, ox, oy, owner)
        local rgba = owner.Value
        Fill(dl, ox, oy, ox + M.PickerW, oy + M.PickerH, Col.black)
        Fill(dl, ox + 1, oy + 1, ox + M.PickerW - 1, oy + M.PickerH - 1, Col.pickerBg)
        local h, s, v = owner:HSV()
        local hr, hg, hb = ImGui.ColorConvertHSVtoRGB(h, 1, 1)
        local hue = ImColor(floor(hr * 255 + 0.5), floor(hg * 255 + 0.5), floor(hb * 255 + 0.5))
        local sx, sy = ox + 10, oy + 10
        dl:AddRectFilledMultiColor(ImVec2(sx, sy), ImVec2(sx + 104, sy + 104), Col.white, hue, hue, Col.white)
        dl:AddRectFilledMultiColor(ImVec2(sx, sy), ImVec2(sx + 104, sy + 104), CLEAR, CLEAR, Col.black, Col.black)
        local cx = sx + clamp(floor(s * 104) + 0.5, 1.7, 102.3)
        local cy = sy + clamp(floor((1 - v) * 104) + 0.5, 2.5, 101.5)
        local solid = ImGui.ImColorF(rgba[1], rgba[2], rgba[3], 1)
        dl:AddCircleFilled(ImVec2(cx, cy), 3.6, solid, 12)
        dl:AddCircle(ImVec2(cx, cy), 4.6, Col.grey, 12)
        dl:AddCircle(ImVec2(cx, cy), 3.6, Col.white, 12)

        local bx, by = ox + 118, oy + 9
        Fill(dl, bx - 1, by - 1, bx + 12, by + 106, Col.black)
        for i = 0, 5 do
            local ya, yb = floor(by + i * 17.5 + 0.5), floor(by + (i + 1) * 17.5 + 0.5)
            dl:AddRectFilledMultiColor(ImVec2(bx, ya), ImVec2(bx + 11, yb), HUES[i + 1], HUES[i + 1], HUES[i + 2], HUES[i + 2])
        end
        Draw.Arrows(dl, bx, floor(by + h * 105), 11, by, by + 105)

        local ax = ox + 133
        Fill(dl, ax - 1, by - 1, ax + 11, by + 106, Col.black)
        Draw.Checker(dl, ax, by, ax + 10, by + 105, 0, 0, 0, 0, 5)
        local cr, cg, cb = floor(rgba[1] * 255 + 0.5), floor(rgba[2] * 255 + 0.5), floor(rgba[3] * 255 + 0.5)
        for step = 0, 34 do
            local alpha = floor((1 - (step + 0.5) / 35) * 255 + 0.5)
            Fill(dl, ax, by + step * 3, ax + 10, by + step * 3 + 3, ImColor(cr, cg, cb, alpha))
        end
        Draw.Arrows(dl, ax, floor(by + (1 - rgba[4]) * 105), 10, by, by + 105)

        local focus = Library.Focus
        if focus and focus.Owner ~= Popup then focus = nil end
        for i = 1, 5 do
            local fx0, fy0, fx1, fy1 = Popup.FieldRect(ox, oy, i)
            Fill(dl, fx0, fy0, fx1, fy1, Col.black)
            Fill(dl, fx0 + 1, fy0 + 1, fx1 - 1, fy1 - 1, Col.fieldBg)
            local active = focus and focus.Field == i
            local text = active and focus.Buf or owner:FieldText(i)
            local tx
            if i < 5 then
                tx = floor(fx0 + 15.5 - Draw.Width(text, SMALL_TEXT_SIZE) * 0.5)
            else
                tx = fx0 + 3
            end
            Draw.Text(dl, tx, fy0 + 10, Col.text, text, SMALL_TEXT_SIZE)
            if active and (focus.Blink % 1.2) <= 0.8 then
                local caretX = tx + Draw.Width(sub(text, 1, focus.Caret), SMALL_TEXT_SIZE)
                Fill(dl, caretX, fy0 + 3, caretX + 1, fy1 - 2, Col.text)
            end
        end
    end

    function Draw.ColorTip(dl, rgba)
        local ox, oy = floor(io.MousePos.x) + 24, floor(io.MousePos.y) + 7
        Fill(dl, ox, oy, ox + M.TipW, oy + M.TipH, Col.black)
        Fill(dl, ox + 1, oy + 1, ox + M.TipW - 1, oy + M.TipH - 1, Col.tooltipBg)
        local x0, y0, x1, y1 = ox + 11, oy + 10, ox + 49, oy + 47
        if rgba[4] < 1 then
            Draw.Checker(dl, x0, y0, x1, y1, rgba[1], rgba[2], rgba[3], rgba[4], 38 / 2.99)
        else
            Fill(dl, x0, y0, x1, y1, ImGui.ImColorF(rgba[1], rgba[2], rgba[3], 1))
        end
        Draw.RoundCut(dl, x0, y0, x1, y1, 3, { 13, 14, 12 })
        local c = {}
        for i = 1, 4 do c[i] = floor(rgba[i] * 255 + 0.5) end
        Draw.Text(dl, ox + 58, oy + 20, Col.text, fmt("#%02X%02X%02X%02X", c[1], c[2], c[3], c[4]), SMALL_TEXT_SIZE)
        Draw.Text(dl, ox + 58, oy + 32, Col.text, fmt("R:%d, G:%d, B:%d, A:%d", c[1], c[2], c[3], c[4]), SMALL_TEXT_SIZE)
        Draw.Text(dl, ox + 58, oy + 44, Col.text, fmt("(%.3f, %.3f, %.3f, %.3f)", rgba[1], rgba[2], rgba[3], rgba[4]), SMALL_TEXT_SIZE)
    end

    function Draw.TextTip(dl, text)
        local w = Draw.Width(text) + 16
        local ox, oy = floor(io.MousePos.x) + 24, floor(io.MousePos.y) + 7
        if ox + w > io.DisplaySize.x then ox = max(0, io.DisplaySize.x - w) end
        Fill(dl, ox, oy, ox + w, oy + 21, Col.black)
        Fill(dl, ox + 1, oy + 1, ox + w - 1, oy + 20, Col.tooltipBg)
        Draw.Text(dl, ox + 8, oy + 14, Col.text, text)
    end
end

do
    local KEY = { Back = 0x08, Delete = 0x2E, Left = 0x25, Right = 0x27, Home = 0x24, End = 0x23, Enter = 0x0D, Escape = 0x1B, V = 0x56 }
    local PRIME = { 0x08, 0x2E, 0x25, 0x27, 0x24, 0x23, 0x0D, 0x1B, 0x56 }

    local function plain(ch, buf, caret)
        if ch == "#" and (sub(buf, caret, caret) == "#" or sub(buf, caret + 1, caret + 1) == "#") then return nil end
        return ch
    end

    function Edit.Begin(owner, text, field)
        text = tostring(text or "")
        Library.Focus = { Owner = owner, Field = field, Buf = text, Caret = #text, First = 0, Blink = 0, Frame = ImGui.GetFrameCount() }
        Library.Capture = nil
        ImGui.GetInputCharacters()
        for i = 1, #PRIME do ImGui.IsKeyPressed(PRIME[i], true) end
        return Library.Focus
    end

    function Edit.End()
        Library.Focus = nil
    end

    function Edit.Insert(focus, text, maxLen, filter)
        local changed = false
        for i = 1, #text do
            local ch = sub(text, i, i)
            local code = string.byte(ch) or 0
            if code >= 32 and code < 127 then
                ch = (filter or plain)(ch, focus.Buf, focus.Caret)
                if ch and #focus.Buf < maxLen then
                    focus.Buf = sub(focus.Buf, 1, focus.Caret) .. ch .. sub(focus.Buf, focus.Caret + 1)
                    focus.Caret = focus.Caret + 1
                    changed = true
                end
            end
        end
        return changed
    end

    function Edit.Process(focus, maxLen, filter)
        local changed, done, moved = false, false, false
        focus.Frame = ImGui.GetFrameCount()
        local chars = ImGui.GetInputCharacters()
        for i = 1, #chars do
            if Edit.Insert(focus, sub(tostring(chars[i]), 1, 1), maxLen, filter) then changed = true end
        end
        local buf, caret = focus.Buf, focus.Caret
        if ImGui.IsKeyPressed(KEY.Back, true) then
            if caret > 0 then
                buf = sub(buf, 1, caret - 1) .. sub(buf, caret + 1)
                caret = caret - 1
                changed = true
            end
        elseif ImGui.IsKeyPressed(KEY.Delete, true) then
            if caret < #buf then
                buf = sub(buf, 1, caret) .. sub(buf, caret + 2)
                changed = true
            end
        elseif ImGui.IsKeyPressed(KEY.Left, true) then
            caret = max(0, caret - 1)
            moved = true
        elseif ImGui.IsKeyPressed(KEY.Right, true) then
            caret = min(#buf, caret + 1)
            moved = true
        elseif ImGui.IsKeyPressed(KEY.Home, false) then
            caret = 0
            moved = true
        elseif ImGui.IsKeyPressed(KEY.End, false) then
            caret = #buf
            moved = true
        elseif ImGui.IsKeyPressed(KEY.Enter, false) or ImGui.IsKeyPressed(KEY.Escape, false) then
            done = true
        end
        focus.Buf, focus.Caret = buf, caret
        if io.KeyCtrl and ImGui.IsKeyPressed(KEY.V, false) then
            local clip = ImGui.GetClipboardText()
            if type(clip) == "string" and clip ~= "" and Edit.Insert(focus, clip, maxLen, filter) then changed = true end
        end
        if changed or moved then focus.Blink = 0 end
        focus.Blink = focus.Blink + io.DeltaTime
        return changed, done
    end

    function Edit.CaretAt(text, first, x)
        local acc = 0
        for i = first + 1, #text do
            local w = Draw.Width(sub(text, first + 1, i))
            if x < acc + (w - acc) * 0.5 then return i - 1 end
            acc = w
        end
        return #text
    end

    function Edit.Draw(dl, focus, text, x, baseline, right, col)
        local first = 0
        local avail = right - x - 2
        if focus then
            first = min(focus.First, focus.Caret)
            while first < focus.Caret and Draw.Width(sub(text, first + 1, focus.Caret)) > avail do first = first + 1 end
            while first > 0 and Draw.Width(sub(text, first)) <= avail do first = first - 1 end
            focus.First = first
        end
        Draw.RawClip(dl, x - 1, baseline - TEXT_BASELINE - 1, right, baseline - TEXT_BASELINE + TEXT_SIZE + 2)
        if text ~= "" then Draw.Text(dl, x, baseline, col, sub(text, first + 1)) end
        if focus and (focus.Blink % 1.2) <= 0.8 then
            local cx = x + Draw.Width(sub(text, first + 1, focus.Caret))
            Draw.Fill(dl, cx, baseline - 9, cx + 1, baseline + 3, Col.text)
        end
        dl:PopClipRect()
    end
end

do
    local BLOCK = "##insomnia_popup"
    local Fill = Draw.Fill

    function Popup.Close()
        if Library.Focus and Library.Focus.Owner == Popup then Library.Focus = nil end
        Popup.Kind = nil
        Popup.Owner = nil
        Popup.Hover = nil
        Popup.Armed = nil
        Popup.Drag = nil
    end

    function Popup.InPanel(owner)
        local gear = Popup.Panel
        if not gear or not owner then return false end
        if owner.Section == gear then return true end
        local host = owner.Owner
        return host ~= nil and host.Section == gear
    end

    function Popup.ClosePanel()
        if not Popup.Panel then return end
        if Popup.InPanel(Popup.Owner) then Popup.Close() end
        if Popup.InPanel(Library.Capture) then Library.Capture = nil end
        Popup.Panel = nil
        Popup.PanelLive = false
    end

    function Popup.CloseAll()
        Popup.ClosePanel()
        Popup.Close()
    end

    function Popup.OpenPanel(gear)
        Popup.CloseAll()
        Library.Capture = nil
        Library.Focus = nil
        Popup.Panel = gear
        Popup.PanelLive = false
    end

    function Popup.PanelRect(gear)
        local anchor = gear.PanelAnchor
        local w, h = gear.PanelW, gear:PanelHeight()
        local sw, sh = floor(io.DisplaySize.x), floor(io.DisplaySize.y)
        local x, y = anchor.x, anchor.y
        if x + w > sw then x = anchor.left - w end
        if x < 0 then x = 0 end
        if y + h > sh then y = sh - h end
        if y < 0 then y = 0 end
        return x, y, w, h
    end

    function Popup.Open(kind, owner)
        Popup.Close()
        if Popup.Panel and not Popup.InPanel(owner) then Popup.ClosePanel() end
        Library.Capture = nil
        if Library.Focus then Library.Focus = nil end
        Popup.Kind = kind
        Popup.Owner = owner
        Popup.Scroll = 0
        if kind == "list" then
            local count = #owner:PopupItems()
            local current = owner:PopupIndex() or 1
            Popup.Scroll = clamp(current - M.PopupRows, 0, max(0, count - M.PopupRows))
        end
    end

    function Popup.IsOpen(owner)
        return Popup.Owner == owner
    end

    function Popup.ListRect(owner)
        local anchor = owner.Anchor
        local count = #owner:PopupItems()
        local rows = min(count, M.PopupRows)
        local h = 12 + rows * 20
        local x, y, w = anchor.x, anchor.y, anchor.w
        if y + h > io.DisplaySize.y and anchor.top - 3 - h >= 0 then y = anchor.top - 3 - h end
        return x, y, w, h, rows, count
    end

    function Popup.PickerRect(owner)
        local anchor = owner.Anchor
        local x, y = anchor.x, anchor.y
        if y + M.PickerH > io.DisplaySize.y and anchor.top - 3 - M.PickerH >= 0 then y = anchor.top - 3 - M.PickerH end
        if x + M.PickerW > io.DisplaySize.x then x = io.DisplaySize.x - M.PickerW end
        if x < 0 then x = 0 end
        return x, y, M.PickerW, M.PickerH
    end

    function Popup.FieldRect(ox, oy, index)
        if index < 5 then
            local fx = ox + 10 + (index - 1) * 34
            return fx, oy + 118, fx + 31, oy + 132
        end
        return ox + 10, oy + 138, ox + 143, oy + 152
    end

    function Popup.Track(x, y, w, h, rows, count)
        local trackY, trackH = y + 4, h - 8
        local thumbH = max(12, floor(trackH * rows / count + 0.5))
        local maxScroll = count - rows
        local thumbY = trackY + floor((trackH - thumbH) * Popup.Scroll / maxScroll + 0.5)
        return x + w - 6, trackY, trackH, thumbY, thumbH, maxScroll
    end

    local function hexFilter(ch, buf, caret)
        if ch == "#" then
            if caret == 0 and sub(buf, 1, 1) ~= "#" then return ch end
            return nil
        end
        if string.find(ch, "^%x$") then return string.upper(ch) end
        return nil
    end

    local function digitFilter(ch)
        if string.find(ch, "^%d$") then return ch end
        return nil
    end

    function Popup.UpdateList(owner, clicked)
        local x, y, w, h, rows, count = Popup.ListRect(owner)
        local mx, my = io.MousePos.x, io.MousePos.y
        local inside = mx >= x and mx < x + w and my >= y and my < y + h
        Popup.Scroll = clamp(Popup.Scroll, 0, max(0, count - rows))
        if clicked and not inside then
            Popup.Close()
            G.HoveredId = BLOCK
            return false
        end
        if inside or Popup.Drag then G.HoveredId = BLOCK end
        local right = x + w - 5
        if count > rows then
            local trackX, trackY, trackH, thumbY, thumbH, maxScroll = Popup.Track(x, y, w, h, rows, count)
            right = trackX - 3
            if clicked and inside and mx >= right then
                Popup.Drag = "thumb"
                if my >= thumbY and my < thumbY + thumbH then Popup.Grab = my - thumbY else Popup.Grab = thumbH * 0.5 end
            end
            if Popup.Drag == "thumb" then
                if io.MouseDown[1] then
                    local span = trackH - thumbH
                    local t = (span > 0) and clamp((my - Popup.Grab - trackY) / span, 0, 1) or 0
                    Popup.Scroll = floor(t * maxScroll + 0.5)
                else
                    Popup.Drag = nil
                end
            end
        end
        local hover = nil
        if inside and not Popup.Drag and mx >= x + 6 and mx < right then
            local rel = my - (y + 8)
            local row = floor(rel / 20)
            if rel >= 0 and row < rows and rel - row * 20 < 16 then hover = row + 1 + Popup.Scroll end
        end
        Popup.Hover = hover
        if clicked then Popup.Armed = hover end
        if io.MouseReleased[1] then
            local armed = Popup.Armed
            Popup.Armed = nil
            if armed and armed == hover then
                if not owner.Multi then Popup.Close() end
                owner:PopupPick(armed)
            end
        end
        return inside
    end

    function Popup.UpdatePicker(owner, clicked)
        local x, y, w, h = Popup.PickerRect(owner)
        local mx, my = io.MousePos.x, io.MousePos.y
        local inside = mx >= x and mx < x + w and my >= y and my < y + h
        if clicked and not inside then
            Popup.Close()
            G.HoveredId = BLOCK
            return false
        end
        if inside or Popup.Drag then G.HoveredId = BLOCK end
        if inside and io.MouseClicked[2] and not Popup.Drag then
            owner:OpenMenu({ x = floor(mx), y = floor(my) })
            return inside
        end
        local focus = Library.Focus
        if focus and focus.Owner ~= Popup then focus = nil end
        if clicked then
            local lx, ly = mx - x, my - y
            local field = nil
            for i = 1, 5 do
                local fx0, fy0, fx1, fy1 = Popup.FieldRect(0, 0, i)
                if lx >= fx0 and lx < fx1 and ly >= fy0 and ly < fy1 then field = i end
            end
            if field then
                if not (focus and focus.Field == field) then
                    focus = Edit.Begin(Popup, owner:FieldText(field), field)
                end
            else
                if focus then
                    Library.Focus = nil
                    focus = nil
                end
                if lx >= 10 and lx < 114 and ly >= 10 and ly < 114 then
                    Popup.Drag = "sv"
                elseif lx >= 117 and lx < 130 and ly >= 8 and ly < 115 then
                    Popup.Drag = "hue"
                elseif lx >= 132 and lx < 144 and ly >= 8 and ly < 115 then
                    Popup.Drag = "alpha"
                end
            end
        end
        if Popup.Drag then
            if io.MouseDown[1] then
                local hh, s, v = owner:HSV()
                local a = owner.Value[4]
                if Popup.Drag == "sv" then
                    s = clamp((mx - (x + 10)) / 103, 0, 1)
                    v = 1 - clamp((my - (y + 10)) / 103, 0, 1)
                elseif Popup.Drag == "hue" then
                    hh = clamp((my - (y + 9)) / 104, 0, 0.999)
                else
                    a = 1 - clamp((my - (y + 9)) / 104, 0, 1)
                end
                owner:ApplyHSV(hh, s, v, a)
            else
                Popup.Drag = nil
            end
        end
        if focus then
            local field = focus.Field
            local changed, done = Edit.Process(focus, (field == 5) and 9 or 3, (field == 5) and hexFilter or digitFilter)
            if changed then owner:ApplyField(field, focus.Buf) end
            if done then Library.Focus = nil end
        end
        return inside
    end

    function Popup.UpdateOwner(clicked)
        local owner = Popup.Owner
        if not owner then return false end
        if not Library.Open or owner.AnchorFrame ~= ImGui.GetFrameCount() - 1 then
            Popup.Close()
            return false
        end
        if Popup.Kind == "list" then
            if #owner:PopupItems() == 0 then
                Popup.Close()
                return false
            end
            return Popup.UpdateList(owner, clicked)
        end
        return Popup.UpdatePicker(owner, clicked)
    end

    function Popup.Update()
        local clicked = io.MouseClicked[1]
        local child = Popup.Owner ~= nil
        local inChild = Popup.UpdateOwner(clicked)
        local gear = Popup.Panel
        if not gear then return end
        Popup.PanelLive = false
        if not Library.Open or gear.PanelFrame ~= ImGui.GetFrameCount() - 1 then
            Popup.ClosePanel()
            return
        end
        local x, y, w, h = Popup.PanelRect(gear)
        local mx, my = io.MousePos.x, io.MousePos.y
        local inside = mx >= x and mx < x + w and my >= y and my < y + h
        if clicked and not inside and not inChild then
            Popup.ClosePanel()
            G.HoveredId = BLOCK
            return
        end
        if inside then
            G.HoveredId = BLOCK
            Popup.PanelLive = not child and Popup.Owner == nil
        end
    end

    function Popup.DrawPanel()
        local gear = Popup.Panel
        if not gear then return end
        if gear.PanelFrame ~= ImGui.GetFrameCount() then
            Popup.ClosePanel()
            return
        end
        local x, y, w, h = Popup.PanelRect(gear)
        local dl = ImGui.GetForegroundDrawList()
        local sec = gear.PanelSec
        sec.DrawList = dl
        sec.AX0, sec.AX1 = x + M.PanelPad - 8, x + w - M.PanelPad + 6
        sec.LX, sec.FX0, sec.FX1 = x + M.PanelPad, x + M.PanelPad, x + w - M.PanelPad - 1
        sec.AddonRight = x + w - M.PanelPad
        local live = Popup.PanelLive
        local root = G.HoveredRoot
        local window = G.Windows and G.Windows["##insomnia"]
        if live and window then
            G.HoveredRoot = window.Root or window
            G.HoveredId = nil
        else
            live = false
        end
        local clip, stack = Draw.Clip, Draw.Stack
        Draw.Clip, Draw.Stack = nil, {}
        Draw.Ring(dl, Draw.PanelCorners, x, y, x + w, y + h, Col.black, Col.groupLight, Col.bg)
        ImGui.PushID("gearpanel")
        ImGui.PushID(gear.Flag)
        local cy = y + M.PanelPad
        for _, control in ipairs(gear.Controls) do
            if control.Visible then
                ImGui.PushID(control.Flag)
                control:Draw(sec, cy)
                ImGui.PopID()
                cy = cy + (control.Adv or control:GetAdv())
            end
        end
        ImGui.PopID()
        ImGui.PopID()
        Draw.Clip, Draw.Stack = clip, stack
        if live then
            G.HoveredRoot = root
            if G.HoveredId == nil then G.HoveredId = BLOCK end
        end
    end

    function Popup.DrawList(dl, owner)
        local x, y, w, h, rows, count = Popup.ListRect(owner)
        local items = owner:PopupItems()
        local current = owner:PopupIndex()
        Fill(dl, x, y, x + w, y + h, Col.popupBorder)
        Fill(dl, x + 1, y + 1, x + w - 1, y + h - 1, Col.popupBg)
        local ix0, ix1 = x + 6, x + w - 5
        if count > rows then
            local trackX, _, _, thumbY, thumbH = Popup.Track(x, y, w, h, rows, count)
            ix1 = trackX - 3
            Fill(dl, trackX, thumbY, trackX + 3, thumbY + thumbH, (Popup.Drag == "thumb") and Col.line or Col.thumb)
        end
        for row = 1, rows do
            local index = row + Popup.Scroll
            local name = items[index]
            if name then
                local iy0 = y + 8 + (row - 1) * 20
                local iy1 = iy0 + 16
                local selected = index == current
                if owner.Multi then selected = owner.Picked[name] == true end
                if selected then
                    Fill(dl, ix0, iy0, ix1, iy0 + 1, Col.groupLight)
                    Draw.Grad(dl, ix0, iy0 + 1, ix1, iy0 + 8, Theme.selTop, Theme.selMid)
                    Draw.Grad(dl, ix0, iy0 + 8, ix1, iy1 - 1, Theme.selMid, Theme.selBot)
                    Fill(dl, ix0, iy1 - 1, ix1, iy1, Col.selEdge)
                elseif Popup.Hover == index then
                    Fill(dl, ix0, iy0, ix1, iy1, Col.hover)
                    Fill(dl, ix0, iy0, ix1, iy0 + 1, Col.hoverEdge)
                end
                Draw.RawClip(dl, ix0, iy0, ix1 - 1, iy1)
                local dim = owner.PopupDim and owner:PopupDim(index)
                Draw.Text(dl, ix0 + 3, iy0 + 11, dim and Col.dim or (selected and Col.selected or Col.text), name)
                dl:PopClipRect()
            end
        end
    end

    function Popup.Draw()
        local owner = Popup.Owner
        local dl = ImGui.GetForegroundDrawList()
        if owner then
            if owner.AnchorFrame ~= ImGui.GetFrameCount() then
                Popup.Close()
            elseif Popup.Kind == "list" then
                Popup.DrawList(dl, owner)
            else
                local x, y = Popup.PickerRect(owner)
                Draw.Picker(dl, x, y, owner)
            end
        end
        if Popup.Owner == nil and not io.MouseDown[1] then
            if Library.TipColor then
                Draw.ColorTip(dl, Library.TipColor)
            elseif Library.TipText then
                if Library.TipKey ~= Library.TipText then
                    Library.TipKey = Library.TipText
                    Library.TipSince = ImGui.GetTime()
                elseif ImGui.GetTime() - (Library.TipSince or 0) > 0.5 then
                    Draw.TextTip(dl, Library.TipText)
                end
            else
                Library.TipKey = nil
            end
        end
    end
end

do
    local Fill = Draw.Fill

    local function setVisible(self, visible)
        self.Visible = visible and true or false
    end

    local function addon(owner, control)
        owner.Addons = owner.Addons or {}
        owner.Addons[#owner.Addons + 1] = control
        control.Owner = owner
        return Util.Register(control)
    end

    local function drawAddons(owner, sec, y)
        local list = owner.Addons
        if not list then return end
        local right = nil
        for i = 1, #list do
            local a = list[i]
            if a.Visible then
                ImGui.PushID(a.Flag)
                right = a:Draw(sec, y, right and (right - 6) or nil, owner)
                ImGui.PopID()
            end
        end
    end

    local Keybind = Classes.Keybind
    Keybind.SetVisible = setVisible

    function Keybind:Get()
        return Util.KeyName(self.Key), self.Mode
    end

    function Keybind:ConfigValue()
        return { key = Util.KeyName(self.Key) or "None", mode = self.Mode }
    end

    function Keybind:GetState()
        return self.Active
    end

    function Keybind:Set(key, mode)
        if type(key) == "table" and (rawget(key, "key") ~= nil or rawget(key, "mode") ~= nil) then
            mode = rawget(key, "mode")
            key = rawget(key, "key")
        end
        if Library.Capture == self then Library.Capture = nil end
        self.Key = Util.Key(key)
        if mode ~= nil then self.Mode = Util.Mode(mode) end
    end

    function Keybind:SetActive(active)
        active = active and true or false
        local owner = self.Owner
        if owner and owner.Class == "Checkbox" then
            if owner.Value ~= active then
                owner.Value = active
                Util.Fire(owner.Callback, active)
            end
        end
        if self.Active ~= active then
            self.Active = active
            Util.Fire(self.Callback, active)
        end
    end

    function Keybind:Poll()
        local owner = self.Owner
        if owner and owner.Class == "Checkbox" and self.Mode ~= "Always" and self.Active ~= owner.Value then
            self.Active = owner.Value
            Util.Fire(self.Callback, self.Active)
        end
        if self.Wait then
            if self.Wait == self.Key and ImGui.IsKeyDown(self.Key) then return end
            self.Wait = nil
        end
        if self.Mode == "Always" then
            self:SetActive(true)
        elseif self.Key ~= 0 then
            if self.Mode == "Hold" then
                local down
                if self.Key == 1 then down = io.MouseDown[1] elseif self.Key == 2 then down = io.MouseDown[2] else down = ImGui.IsKeyDown(self.Key) end
                self:SetActive(down)
            elseif (self.Key <= 2 and io.MouseClicked[self.Key]) or (self.Key > 2 and ImGui.IsKeyPressed(self.Key, false)) then
                self:SetActive(not self.Active)
            end
        end
    end

    function Keybind:PopupItems()
        return Util.Modes
    end

    function Keybind:PopupIndex()
        return Util.Index(Util.Modes, self.Mode)
    end

    function Keybind:PopupPick(index)
        self.Mode = Util.Modes[index] or self.Mode
    end

    function Keybind:Draw(sec, y, right)
        local dl = sec.DrawList
        local capturing = Library.Capture == self
        local text = "None"
        if capturing then
            text = "..."
        elseif self.Mode == "Always" then
            text = "Always"
        elseif self.Key ~= 0 then
            text = Util.KeyLabel(self.Key) or ("Key" .. self.Key)
        end
        right = right or sec.AddonRight or (sec.AX1 - 7)
        local tw = Draw.Width(text)
        local x = floor(right - tw)
        local pressed, hovered = Util.Item("bind", x - 3, y, right + 3, y + 14)
        local frame = ImGui.GetFrameCount()
        self.DrawFrame = frame
        Util.Tip(self.Tooltip, hovered)
        if hovered and io.MouseClicked[2] and not capturing then
            self.Anchor = { x = right + 3 - 64, y = y + 17, w = 64, top = y }
            self.AnchorFrame = frame
            Popup.Open("list", self)
        end
        if Popup.IsOpen(self) then
            self.Anchor.x, self.Anchor.y, self.Anchor.top = right + 3 - 64, y + 17, y
            self.AnchorFrame = frame
        end
        if capturing then
            if frame == self.CaptureFrame then
                for _, vk in ipairs(ImGui.NamedKeys) do ImGui.IsKeyPressed(vk, false) end
            elseif io.MouseClicked[1] and not hovered then
                Library.Capture = nil
            elseif pressed then
                Library.Capture = nil
            else
                local toggle = Library.MainWindow and Library.MainWindow.ToggleKey or 0
                for _, vk in ipairs(ImGui.NamedKeys) do
                    if vk > 2 and vk ~= toggle and ImGui.IsKeyPressed(vk, false) then
                        Library.Capture = nil
                        self.Key = (vk == 0x1B) and 0 or vk
                        self.Wait = self.Key
                        break
                    end
                end
            end
        elseif pressed then
            Library.Capture = self
            Library.Focus = nil
            self.CaptureFrame = frame
            for _, vk in ipairs(ImGui.NamedKeys) do ImGui.IsKeyPressed(vk, false) end
        end
        Draw.Text(dl, x, y + 11, (Library.Capture == self) and Col.active or Col.text, text)
        return x
    end

    local Gear = Classes.Gear
    local PANEL_SLACK = { Checkbox = 8, Label = 6, Dropdown = 2, Slider = 4 }
    Gear.SetVisible = setVisible

    function Gear:Get()
        return nil
    end

    function Gear:Set()
    end

    function Gear:PanelHeight()
        local total, slack = 0, 0
        for _, control in ipairs(self.Controls) do
            if control.Visible then
                total = total + (control.Adv or control:GetAdv())
                slack = PANEL_SLACK[control.Class] or 0
            end
        end
        return 2 * M.PanelPad + total - slack
    end

    function Gear:IsOpen()
        return Popup.Panel == self
    end

    function Gear:Close()
        if Popup.Panel == self then Popup.ClosePanel() end
    end

    function Gear:Draw(sec, y, right)
        right = right or (sec.AddonRight and (sec.AddonRight + 1)) or (sec.AX1 - 7)
        local x = right - 16
        local pressed, hovered = Util.Item("gear", x, y - 1, x + 16, y + 15)
        Util.Tip(self.Tooltip, hovered)
        Draw.Gear(sec.DrawList, x, y - 1)
        if pressed then
            if not sec.Panel and #self.Controls > 0 then
                if Popup.Panel == self then
                    Popup.ClosePanel()
                else
                    self.PanelAnchor = { x = x + 15 + M.PanelGap, y = y, left = x + 1 - M.PanelGap }
                    Popup.OpenPanel(self)
                end
            end
            Util.Fire(self.Callback)
        end
        local c = Draw.Clip
        if Popup.Panel == self and not (c and (y - 3 >= c[4] or y + 13 <= c[2])) then
            local anchor = self.PanelAnchor
            anchor.x, anchor.y, anchor.left = x + 15 + M.PanelGap, y - 2, x + 1 - M.PanelGap
            self.PanelFrame = ImGui.GetFrameCount()
        end
        return x
    end

    local ColorPicker = Classes.ColorPicker
    ColorPicker.SetVisible = setVisible

    function ColorPicker:Get()
        local v = self.Value
        return Color3.new(v[1], v[2], v[3]), v[4]
    end

    function ColorPicker:ConfigValue()
        local v = self.Value
        return { v[1], v[2], v[3], v[4] }
    end

    function ColorPicker:Changed()
        local v = self.Value
        Util.Fire(self.Callback, Color3.new(v[1], v[2], v[3]), v[4])
    end

    function ColorPicker:Set(color, alpha)
        local r, g, b, a = Util.Color(color)
        if not r then return end
        a = tonumber(alpha) or a or self.Value[4]
        a = clamp(a, 0, 1)
        local v = self.Value
        if v[1] == r and v[2] == g and v[3] == b and v[4] == a then return end
        v[1], v[2], v[3], v[4] = r, g, b, a
        if Library.Initialized then self:Changed() end
    end

    function ColorPicker:HSV()
        local v = self.Value
        local state = self.State
        if state.r ~= v[1] or state.g ~= v[2] or state.b ~= v[3] then
            local h, s, val = ImGui.ColorConvertRGBtoHSV(v[1], v[2], v[3])
            if s <= 0 and state.h then h = state.h end
            if val <= 0 and state.s then s = state.s end
            state.h, state.s, state.v = h, s, val
            state.r, state.g, state.b = v[1], v[2], v[3]
        end
        return state.h, state.s, state.v
    end

    function ColorPicker:ApplyHSV(h, s, val, a)
        local v = self.Value
        local state = self.State
        local r, g, b = ImGui.ColorConvertHSVtoRGB(h, s, val)
        state.h, state.s, state.v = h, s, val
        state.r, state.g, state.b = r, g, b
        if v[1] == r and v[2] == g and v[3] == b and v[4] == a then return end
        v[1], v[2], v[3], v[4] = r, g, b, a
        self:Changed()
    end

    function ColorPicker:FieldText(index)
        local v = self.Value
        if index < 5 then return fmt("%d", floor(v[index] * 255 + 0.5)) end
        return fmt("#%02X%02X%02X%02X", floor(v[1] * 255 + 0.5), floor(v[2] * 255 + 0.5), floor(v[3] * 255 + 0.5), floor(v[4] * 255 + 0.5))
    end

    function ColorPicker:ApplyField(index, text)
        local v = self.Value
        local r, g, b, a = v[1], v[2], v[3], v[4]
        if index < 5 then
            local n = tonumber(text)
            if not n then return end
            n = clamp(floor(n), 0, 255) / 255
            if index == 1 then r = n elseif index == 2 then g = n elseif index == 3 then b = n else a = n end
        else
            local hex = string.gsub(text, "#", "")
            if #hex ~= 6 and #hex ~= 8 then return end
            r = tonumber(sub(hex, 1, 2), 16) / 255
            g = tonumber(sub(hex, 3, 4), 16) / 255
            b = tonumber(sub(hex, 5, 6), 16) / 255
            if #hex == 8 then a = tonumber(sub(hex, 7, 8), 16) / 255 end
        end
        if v[1] == r and v[2] == g and v[3] == b and v[4] == a then return end
        v[1], v[2], v[3], v[4] = r, g, b, a
        self:Changed()
    end

    local MENU = { "Copy", "Paste" }

    function ColorPicker:PopupItems()
        return MENU
    end

    function ColorPicker:PopupIndex()
        local hover = Popup.Hover
        if hover and not self:PopupDim(hover) then self.MenuRow = hover end
        return self.MenuRow or 1
    end

    function ColorPicker:PopupDim(index)
        return index == 2 and self:Clip() == nil
    end

    function ColorPicker:Clip()
        local text = ImGui.GetClipboardText()
        local hex = string.match(text, "^%s*#?(%x+)%s*$")
        if hex and (#hex == 6 or #hex == 8) then
            local out = { nil, nil, nil, self.Value[4] }
            for i = 1, #hex / 2 do out[i] = tonumber(sub(hex, i * 2 - 1, i * 2), 16) / 255 end
            return out
        end
        return Library.CopiedColor
    end

    function ColorPicker:Copy()
        local v = self.Value
        Library.CopiedColor = { v[1], v[2], v[3], v[4] }
        ImGui.SetClipboardText(self:FieldText(5))
    end

    function ColorPicker:Paste()
        local c = self:Clip()
        if c then self:Set({ c[1], c[2], c[3] }, c[4]) end
    end

    function ColorPicker:PopupPick(index)
        if index == 1 then self:Copy() else self:Paste() end
        if self.MenuAt then Popup.Open("picker", self) end
    end

    function ColorPicker:OpenMenu(at)
        self.MenuAt = at
        self.MenuRow = 1
        if not self.Anchor then self.Anchor = {} end
        self.AnchorFrame = ImGui.GetFrameCount()
        Popup.Open("list", self)
    end

    function ColorPicker:Draw(sec, y, right, owner)
        right = right or sec.AddonRight or (sec.AX1 - 7)
        local x0 = right - 19
        local y0 = y + 2
        local pressed, hovered = Util.Item("swatch", x0, y0, right, y0 + 10)
        Draw.Swatch(sec.DrawList, x0, y0, right, y0 + 10, self.Value)
        local frame = ImGui.GetFrameCount()
        if pressed and not Popup.IsOpen(self) then
            self.Anchor = { x = x0, y = y0 + 13, top = y0 }
            Popup.Open("picker", self)
        end
        if hovered and io.MouseClicked[2] then self:OpenMenu(nil) end
        if Popup.IsOpen(self) then
            local at = Popup.Kind == "list" and self.MenuAt
            local anchor = self.Anchor
            anchor.w = 64
            if at then
                anchor.x, anchor.y, anchor.top = at.x, at.y, at.y
            elseif Popup.Kind == "list" then
                anchor.x, anchor.y, anchor.top = right + 3 - 64, y + 17, y
            else
                anchor.x, anchor.y, anchor.top = x0, y0 + 13, y0
            end
            if Popup.Kind == "list" then anchor.x = clamp(anchor.x, 0, max(0, io.DisplaySize.x - anchor.w)) end
            self.AnchorFrame = frame
        elseif hovered and not io.MouseDown[1] then
            Library.TipColor = self.Value
        end
        return x0
    end

    local Checkbox = Classes.Checkbox
    Checkbox.SetVisible = setVisible
    Checkbox.Adv = M.CheckRow

    function Checkbox:Get()
        return self.Value
    end

    function Checkbox:Set(value)
        value = value and true or false
        if self.Value == value then return end
        self.Value = value
        if Library.Initialized then Util.Fire(self.Callback, value) end
    end

    function Checkbox:Draw(sec, y)
        local dl = sec.DrawList
        local bx = sec.AX0 + 8
        drawAddons(self, sec, y)
        local pressed, hovered = Util.Item("check", bx, y, bx + 22 + Draw.Width(self.Name), y + 14)
        if pressed then
            self.Value = not self.Value
            Util.Fire(self.Callback, self.Value)
        end
        Util.Tip(self.Tooltip, hovered)
        Draw.Border(dl, bx, y, bx + 14, y + 14)
        if self.Value then
            Draw.Grad(dl, bx + 1, y + 1, bx + 13, y + 13, Theme.checkTop, Theme.checkBot)
        else
            Draw.Grad(dl, bx + 1, y + 1, bx + 13, y + 7, Shade.offTop, Shade.offMid)
            Draw.Grad(dl, bx + 1, y + 7, bx + 13, y + 13, Shade.offMid, Shade.offBot)
        end
        Draw.Text(dl, bx + 22, y + 11, self.Value and Col.active or Col.text, self.Name)
    end

    function Checkbox:Keybind(options)
        options = Util.Options(options)
        local key = Util.Key(options.Default)
        local bind = addon(self, setmetatable({
            Class = "Keybind",
            Name = self.Name,
            Flag = Util.Flag(options.Flag),
            Callback = options.Callback,
            Tooltip = options.Tooltip,
            Key = key,
            Mode = Util.Mode(options.Mode),
            Active = (self.Class == "Checkbox") and self.Value or false,
            Mouse = options.Mouse == true,
            Config = options.Save ~= false,
            Silent = true,
            DrawFrame = -1,
            AnchorFrame = -1,
        }, Classes.Keybind))
        Library.Keybinds[#Library.Keybinds + 1] = bind
        return bind
    end

    function Checkbox:Gear(options)
        options = Util.Options(options)
        return addon(self, setmetatable({
            Class = "Gear",
            Name = self.Name,
            Flag = Util.Flag(options.Flag),
            Callback = options.Callback,
            Tooltip = options.Tooltip,
            Config = false,
            Controls = {},
            PanelW = clamp(floor(tonumber(options.Width) or M.PanelW), 80, 400),
            PanelSec = { Panel = true, Indented = true },
            PanelFrame = -1,
        }, Classes.Gear))
    end

    function Checkbox:ColorPicker(options)
        options = Util.Options(options)
        local r, g, b, a = Util.Color(options.Default)
        if not r then r, g, b = 1, 1, 1 end
        a = clamp(tonumber(options.Alpha) or a or 1, 0, 1)
        return addon(self, setmetatable({
            Class = "ColorPicker",
            Name = self.Name,
            Flag = Util.Flag(options.Flag),
            Callback = options.Callback,
            Tooltip = options.Tooltip,
            Value = { r, g, b, a },
            State = {},
            Config = options.Save ~= false,
            AnchorFrame = -1,
        }, Classes.ColorPicker))
    end

    local Label = Classes.Label
    Label.SetVisible = setVisible
    Label.Adv = M.LabelRow
    Label.Keybind = Checkbox.Keybind
    Label.Gear = Checkbox.Gear
    Label.ColorPicker = Checkbox.ColorPicker

    function Label:Get()
        return self.Message
    end

    function Label:Set(text)
        self.Message = Util.Text(text, "")
        self.Name = self.Message
    end

    function Label:Draw(sec, y)
        drawAddons(self, sec, y)
        Draw.Text(sec.DrawList, sec.LX, y + 11, Col.text, self.Message)
    end

    local Dropdown = Classes.Dropdown
    Dropdown.SetVisible = setVisible

    function Dropdown:GetAdv()
        return ((self.Name ~= "") and M.LabelRow or 0) + M.ComboAdv
    end

    function Dropdown:Get()
        if self.Multi then return self:List() end
        return self.Value
    end

    function Dropdown:List()
        local list = {}
        for _, name in ipairs(self.Content) do
            if self.Picked[name] then list[#list + 1] = name end
        end
        return list
    end

    function Dropdown:Pick(names)
        self.Picked = {}
        if type(names) ~= "table" then names = { names } end
        for _, name in ipairs(names) do
            name = tostring(name)
            if Util.Index(self.Content, name) then self.Picked[name] = true end
        end
        self.Value = table.concat(self:List(), ", ")
    end

    function Dropdown:Set(value)
        if self.Multi then
            local before = self.Value
            self:Pick(value)
            if self.Value ~= before and Library.Initialized then Util.Fire(self.Callback, self:List()) end
            return
        end
        if type(value) == "number" then value = self.Content[floor(value)] end
        if value == nil then return end
        value = tostring(value)
        if not Util.Index(self.Content, value) then return end
        if self.Value == value then return end
        self.Value = value
        if Library.Initialized then Util.Fire(self.Callback, value) end
    end

    function Dropdown:Refresh(content)
        self.Content = Util.Content(content)
        if Popup.IsOpen(self) then Popup.Close() end
        if self.Multi then
            self:Set(self:List())
            return
        end
        local value = self.Value
        if value ~= nil and Util.Index(self.Content, value) then return end
        value = self.Content[1]
        if self.Value == value then return end
        self.Value = value
        if Library.Initialized then Util.Fire(self.Callback, value) end
    end

    function Dropdown:PopupItems()
        return self.Content
    end

    function Dropdown:PopupIndex()
        if self.Multi then return nil end
        return Util.Index(self.Content, self.Value)
    end

    function Dropdown:PopupPick(index)
        local value = self.Content[index]
        if self.Multi then
            if value == nil then return end
            self.Picked[value] = not self.Picked[value] or nil
            self.Value = table.concat(self:List(), ", ")
            Util.Fire(self.Callback, self:List())
            return
        end
        if value == nil or self.Value == value then return end
        self.Value = value
        Util.Fire(self.Callback, value)
    end

    function Dropdown:Draw(sec, y)
        local dl = sec.DrawList
        if self.Name ~= "" then
            Draw.Text(dl, sec.LX, y + 11, Col.text, self.Name)
            y = y + M.LabelRow
        end
        local x0, x1 = sec.FX0, sec.AX1 - 8
        local pressed, hovered = Util.Item("combo", x0, y, x1 + 1, y + 16)
        Util.Tip(self.Tooltip, hovered)
        Draw.Frame(dl, x0, y, x1, y + 15)
        if self.Value ~= nil then
            Draw.RawClip(dl, x0 + 1, y, x1 - 3, y + 16)
            Draw.Text(dl, x0 + 7, y + 11, Col.text, (self.Multi and self.Value == "") and "none" or self.Value)
            dl:PopClipRect()
        end
        local frame = ImGui.GetFrameCount()
        if pressed and not Popup.IsOpen(self) and #self.Content > 0 then
            self.Anchor = { x = x0, y = y + 18, w = x1 - x0 + 1, top = y }
            Popup.Open("list", self)
        end
        if Popup.IsOpen(self) then
            local anchor = self.Anchor
            anchor.x, anchor.y, anchor.w, anchor.top = x0, y + 18, x1 - x0 + 1, y
            self.AnchorFrame = frame
        end
    end

    local Slider = Classes.Slider
    Slider.SetVisible = setVisible

    function Slider:GetAdv()
        return ((self.Name ~= "") and M.LabelRow or 0) + M.SliderAdv
    end

    function Slider:Get()
        return self.Value
    end

    function Slider:Round(value)
        value = clamp(value, self.Min, self.Max)
        local mul = 10 ^ self.Decimals
        return clamp(floor(value * mul + 0.5) / mul, self.Min, self.Max)
    end

    function Slider:Set(value)
        value = tonumber(value)
        if not value then return end
        value = self:Round(value)
        if self.Value == value then return end
        self.Value = value
        if Library.Initialized then Util.Fire(self.Callback, value) end
    end

    function Slider:Draw(sec, y)
        local dl = sec.DrawList
        if self.Name ~= "" then
            Draw.Text(dl, sec.LX, y + 11, Col.text, self.Name)
            y = y + M.LabelRow
        end
        local x0, x1 = sec.FX0, sec.AX1 - 8
        if not sec.Panel and not sec.Indented then
            x1 = sec.FX1
        end
        local trackX1 = x1
        local span = max(x1 - x0 - 1, 1)
        local y1 = y + 7
        local _, hovered, held = Util.Item("slider", x0, y, trackX1 + 1, y1 + 1)
        Util.Tip(self.Tooltip, hovered)
        if held then
            local t = clamp((io.MousePos.x - (x0 + 1)) / span, 0, 1)
            local value = self:Round(self.Min + (self.Max - self.Min) * t)
            if value ~= self.Value then
                self.Value = value
                Util.Fire(self.Callback, value)
            end
        end
        local range = self.Max - self.Min
        local t = (range ~= 0) and clamp((self.Value - self.Min) / range, 0, 1) or 0
        Draw.Border(dl, x0, y, trackX1 + 1, y1 + 1)
        Draw.Grad(dl, x0 + 1, y + 1, trackX1, y1, Shade.trackTop, Shade.trackBot)
        local fill = floor(span * t + 0.5)
        if fill > 0 then
            Draw.Grad(dl, x0 + 1, y + 1, x0 + 1 + fill, y1, Theme.sliderTop, Theme.sliderBot)
        end
        local text = Util.Format(self.Format, self.Value)
        Draw.TextOutlined(dl, max(x0 + 1, min(x0 + 1 + fill, trackX1 - 3 - Draw.Width(text))), y1 - 1, Col.text, text)
    end

    local function drawButton(dl, id, name, x0, y, x1, callback, tooltip)
        local pressed, hovered, held = Util.Item(id, x0, y, x1 + 1, y + 16)
        Util.Tip(tooltip, hovered)
        Draw.Frame(dl, x0, y, x1, y + 15)
        Draw.RawClip(dl, x0 + 1, y, x1, y + 16)
        Draw.TextCentered(dl, (x0 + x1 + 1) * 0.5 + 1, y + 11, (held and hovered) and Col.active or Col.text, name)
        dl:PopClipRect()
        if pressed then Util.Fire(callback) end
    end

    local Button = Classes.Button
    Button.SetVisible = setVisible
    Button.Adv = M.ButtonAdv

    function Button:Get()
        return nil
    end

    function Button:Set()
    end

    function Button:Draw(sec, y)
        drawButton(sec.DrawList, "button", self.Name, sec.FX0, y, sec.FX1, self.Callback, self.Tooltip)
    end

    local ButtonRow = Classes.ButtonRow
    ButtonRow.SetVisible = setVisible
    ButtonRow.Adv = M.ButtonAdv
    ButtonRow.Get = Button.Get
    ButtonRow.Set = Button.Set

    function ButtonRow:Draw(sec, y)
        local count = #self.Buttons
        if count == 0 then return end
        local total = sec.FX1 - sec.FX0 + 1
        local width = floor((total - 8 * (count - 1)) / count)
        for i = 1, count do
            local entry = self.Buttons[i]
            local x0 = sec.FX0 + (i - 1) * (width + 8)
            local x1 = (i == count) and sec.FX1 or (x0 + width - 1)
            drawButton(sec.DrawList, "button" .. i, entry.Name, x0, y, x1, entry.Callback, entry.Tooltip)
        end
    end

    local TextBox = Classes.TextBox
    TextBox.SetVisible = setVisible
    TextBox.Adv = M.TextAdv

    function TextBox:Get()
        return self.Value
    end

    function TextBox:Set(value)
        value = sub(tostring(value or ""), 1, self.Max)
        local focus = Library.Focus
        if focus and focus.Owner == self then
            focus.Buf = value
            focus.Caret = #value
        end
        if self.Value == value then return end
        self.Value = value
        if Library.Initialized then Util.Fire(self.Callback, value) end
    end

    function TextBox:Draw(sec, y)
        local dl = sec.DrawList
        local x0, x1 = sec.FX0, sec.FX1
        local _, hovered = Util.Item("text", x0, y, x1 + 1, y + 16)
        Util.Tip(self.Tooltip, hovered)
        local focus = Library.Focus
        if focus and focus.Owner ~= self then focus = nil end
        if io.MouseClicked[1] then
            if hovered then
                if not focus then focus = Edit.Begin(self, self.Value) end
                focus.Caret = Edit.CaretAt(focus.Buf, focus.First, io.MousePos.x - (x0 + 7))
                focus.Blink = 0
            elseif focus then
                Library.Focus = nil
                focus = nil
            end
        end
        if focus then
            local changed, done = Edit.Process(focus, self.Max)
            if changed then
                self.Value = focus.Buf
                Util.Fire(self.Callback, self.Value)
            end
            if done then
                Library.Focus = nil
                focus = nil
            end
        end
        Draw.Frame(dl, x0, y, x1, y + 15)
        if self.Value == "" and not focus and self.Hint then
            Edit.Draw(dl, nil, self.Hint, x0 + 7, y + 11, x1 - 2, Col.dim)
        else
            Edit.Draw(dl, focus, self.Value, x0 + 7, y + 11, x1 - 2, Col.text)
        end
    end

    local List = Classes.List
    List.SetVisible = setVisible

    function List:GetAdv()
        return self.Height + M.ListGap
    end

    function List:Get()
        return self.Value
    end

    function List:Set(value)
        if value ~= nil then
            value = tostring(value)
            if not Util.Index(self.Rows, value) then return end
        end
        if self.Value == value then return end
        self.Value = value
        if Library.Initialized then Util.Fire(self.Callback, value) end
    end

    function List:Refresh(rows)
        self.Rows = Util.Content(rows)
        if self.Value ~= nil and not Util.Index(self.Rows, self.Value) then
            self.Value = nil
            if Library.Initialized then Util.Fire(self.Callback, nil) end
        end
    end

    function List:Draw(sec, y)
        local dl = sec.DrawList
        local x0, x1 = sec.FX0, sec.FX1 - 1
        local count = #self.Rows
        local total = count * M.ListRow
        local view = self.Height
        local thumb = nil
        if total > view then
            self.Scroll, thumb = Util.Thumb("thumb", x1 - 1, y, y + view, view, total, self.Scroll)
            x1 = x1 - 8
        else
            self.Scroll = 0
        end
        Draw.PushClip(dl, x0, y, sec.FX1 + 2, y + view)
        local ry = y - self.Scroll
        for index = 1, count do
            if ry + M.ListRow > y and ry < y + view then
                local name = self.Rows[index]
                local selected = name == self.Value
                if Util.Item("row" .. index, x0, ry, x1 + 1, ry + 16) and not selected then
                    self.Value = name
                    selected = true
                    Util.Fire(self.Callback, name)
                end
                if selected then
                    Draw.Grad(dl, x0, ry, x1 + 1, ry + 15, Theme.listTop, Theme.listMid, 7.5, 0)
                    Draw.Grad(dl, x0, ry + 7, x1 + 1, ry + 15, Theme.listMid, Theme.listBot, 7.5, 0.5)
                    Fill(dl, x0, ry + 15, x1 + 2, ry + 16, Col.black)
                    Fill(dl, x1 + 1, ry, x1 + 2, ry + 16, Col.black)
                end
                Draw.RawClip(dl, x0, ry, x1, ry + 16)
                Draw.Text(dl, x0 + 1, ry + 12, selected and Col.selected or Col.text, name)
                dl:PopClipRect()
            end
            ry = ry + M.ListRow
        end
        Draw.PopClip(dl)
        if thumb then Fill(dl, thumb[1], thumb[2], thumb[1] + 3, thumb[3], thumb[4]) end
    end
end

do
    local Fill = Draw.Fill
    local Section = Classes.Section

    function Section:Checkbox(options)
        options = Util.Options(options)
        local default = options.Default and true or false
        return Util.Add(self, setmetatable({
            Class = "Checkbox",
            Name = Util.Text(options.Name, "Checkbox"),
            Flag = Util.Flag(options.Flag),
            Callback = options.Callback,
            Tooltip = options.Tooltip,
            Value = default,
            Config = options.Save ~= false,
        }, Classes.Checkbox))
    end

    function Section:Label(options)
        options = Util.Options(options)
        local message = Util.Text(options.Message, Util.Text(options.Name, ""))
        return Util.Add(self, setmetatable({
            Class = "Label",
            Name = message,
            Message = message,
            Flag = Util.Flag(options.Flag),
            Tooltip = options.Tooltip,
            Config = false,
        }, Classes.Label))
    end

    function Section:Dropdown(options)
        options = Util.Options(options)
        local content = Util.Content(options.Content)
        local default = options.Default
        if options.Multi == true then
            local control = setmetatable({
                Class = "Dropdown",
                Name = Util.Text(options.Name, ""),
                Flag = Util.Flag(options.Flag),
                Callback = options.Callback,
                Tooltip = options.Tooltip,
                Content = content,
                Multi = true,
                Config = options.Save ~= false,
                AnchorFrame = -1,
            }, Classes.Dropdown)
            control:Pick(default or {})
            return Util.Add(self, control)
        end
        if type(default) == "number" then default = content[floor(default)] end
        if default ~= nil then default = tostring(default) end
        if default == nil or not Util.Index(content, default) then default = content[1] end
        return Util.Add(self, setmetatable({
            Class = "Dropdown",
            Name = Util.Text(options.Name, ""),
            Flag = Util.Flag(options.Flag),
            Callback = options.Callback,
            Tooltip = options.Tooltip,
            Content = content,
            Value = default,
            Config = options.Save ~= false,
            AnchorFrame = -1,
        }, Classes.Dropdown))
    end

    function Section:Slider(options)
        options = Util.Options(options)
        local lo = tonumber(options.Min) or 0
        local hi = tonumber(options.Max) or 100
        if hi < lo then lo, hi = hi, lo end
        local isFloat = options.Float == true
        local format = options.Format
        if type(format) ~= "string" or format == "" then format = isFloat and "%.2f" or "%d" end
        local decimals = 0
        if isFloat then
            decimals = tonumber(string.match(format, "%%%.(%d+)f")) or (string.find(format, "%%d") and 0 or 2)
        else
            lo, hi = floor(lo + 0.5), floor(hi + 0.5)
        end
        local control = setmetatable({
            Class = "Slider",
            Name = Util.Text(options.Name, ""),
            Flag = Util.Flag(options.Flag),
            Callback = options.Callback,
            Tooltip = options.Tooltip,
            Min = lo,
            Max = hi,
            Float = isFloat,
            Format = format,
            Decimals = decimals,
            Config = options.Save ~= false,
        }, Classes.Slider)
        control.Value = control:Round(tonumber(options.Default) or lo)
        return Util.Add(self, control)
    end

    function Section:Button(options)
        options = Util.Options(options)
        return Util.Add(self, setmetatable({
            Class = "Button",
            Name = Util.Text(options.Name, "Button"),
            Flag = Util.Flag(options.Flag),
            Callback = options.Callback,
            Tooltip = options.Tooltip,
            Config = false,
        }, Classes.Button))
    end

    function Section:ButtonRow(options)
        options = Util.Options(options)
        local buttons = {}
        if type(options.Buttons) == "table" then
            for _, entry in ipairs(options.Buttons) do
                if type(entry) == "table" then
                    buttons[#buttons + 1] = {
                        Name = Util.Text(entry.Name or entry[1], "Button"),
                        Callback = entry.Callback or entry[2],
                        Tooltip = entry.Tooltip,
                    }
                end
            end
        end
        return Util.Add(self, setmetatable({
            Class = "ButtonRow",
            Name = Util.Text(options.Name, "ButtonRow"),
            Flag = Util.Flag(options.Flag),
            Buttons = buttons,
            Config = false,
        }, Classes.ButtonRow))
    end

    function Section:List(options)
        options = Util.Options(options)
        local rows = Util.Content(options.Rows or options.Content)
        local default = options.Default
        if default ~= nil then
            default = tostring(default)
            if not Util.Index(rows, default) then default = nil end
        end
        return Util.Add(self, setmetatable({
            Class = "List",
            Name = Util.Text(options.Name, "List"),
            Flag = Util.Flag(options.Flag),
            Callback = options.Callback,
            Tooltip = options.Tooltip,
            Rows = rows,
            Value = default,
            Height = max(M.ListRow, floor(tonumber(options.Height) or 70)),
            Scroll = 0,
            Config = options.Save == true,
            Optional = true,
        }, Classes.List))
    end

    function Section:TextBox(options)
        options = Util.Options(options)
        local limit = clamp(floor(tonumber(options.Max) or 32), 1, 256)
        return Util.Add(self, setmetatable({
            Class = "TextBox",
            Name = Util.Text(options.Name, "TextBox"),
            Flag = Util.Flag(options.Flag),
            Callback = options.Callback,
            Tooltip = options.Tooltip,
            Hint = (options.Hint ~= nil) and tostring(options.Hint) or nil,
            Max = limit,
            Value = sub(Util.Text(options.Default, ""), 1, limit),
            Config = options.Save ~= false,
        }, Classes.TextBox))
    end

    do
        local Gear = Classes.Gear
        Gear.Checkbox = Section.Checkbox
        Gear.Slider = Section.Slider
        Gear.Dropdown = Section.Dropdown
        Gear.Label = Section.Label
    end

    function Section:SetVisible(visible)
        self.Visible = visible and true or false
    end

    function Section:Natural()
        local total = M.ContentTop + M.BottomPad
        for _, control in ipairs(self.Controls) do
            if control.Visible then total = total + (control.Adv or control:GetAdv()) end
        end
        return total
    end

    function Section:Draw(dl, wx, wy, y0)
        local x0, x1 = wx + M.ColX0[self.Column], wx + M.ColX1[self.Column]
        local natural = self:Natural()
        local height = self.Height or natural
        local top = wy + y0
        local limit = wy + M.ContentBottom
        local cut = top + height > limit
        local indented = false
        for _, control in ipairs(self.Controls) do
            if control.Visible and control.Class == "Checkbox" then indented = true end
        end
        self.DrawList = dl
        self.AX0, self.AX1 = x0, x1
        self.Indented = indented
        self.LX = x0 + 8
        self.FX0 = x0 + 8
        self.FX1 = x1 - 8

        local view = cut and (limit - top) or height
        local viewBottom = cut and limit or (top + height - 2)
        local overflow = natural > view
        if cut then overflow = natural - M.BottomPad > view end
        local thumb = nil
        ImGui.PushID(self.Uid)
        if cut then Draw.PushClip(dl, x0 - 1, top - 1, x1 + 2, limit) end
        Draw.Ring(dl, Draw.GroupCorners, x0, top, x1 + 1, top + height, Col.black, Col.groupLight, nil)
        Draw.AccentLine(dl, x0 + 2, top + 24, x1 - 1, top + 25)
        Draw.RawClip(dl, x0 + 2, top, x1 - 1, top + 24)
        Draw.TextCentered(dl, (x0 + x1 + 1) * 0.5, top + 16, Col.group, self.Name)
        dl:PopClipRect()
        if overflow then
            self.Scroll, thumb = Util.Thumb("thumb", x1 - 5, top + 28, viewBottom - 3, view, natural, self.Scroll)
            Draw.PushClip(dl, x0 - 1, top + 25, x1 + 2, viewBottom)
        else
            self.Scroll = 0
        end
        local y = top + M.ContentTop - self.Scroll
        local clipTop = overflow and (top + 25) or (top - 1)
        for _, control in ipairs(self.Controls) do
            if control.Visible then
                local adv = control.Adv or control:GetAdv()
                if y + adv + 4 > clipTop and y - 4 < viewBottom + 4 then
                    ImGui.PushID(control.Flag)
                    control:Draw(self, y)
                    ImGui.PopID()
                end
                y = y + adv
            end
        end
        if overflow then Draw.PopClip(dl) end
        if thumb then Fill(dl, thumb[1], thumb[2], thumb[1] + 3, thumb[3], thumb[4]) end
        if cut then Draw.PopClip(dl) end
        ImGui.PopID()
        return y0 + height + M.SectionStep
    end

    local Tab = Classes.Tab

    function Tab:Section(options)
        options = Util.Options(options)
        local column = clamp(floor(tonumber(options.Column) or 1), 1, #M.ColX0)
        local height = tonumber(options.Height)
        if height then
            height = floor(height)
            if height < M.ContentTop + M.BottomPad then height = M.ContentTop + M.BottomPad end
        end
        Library.SectionCounter = Library.SectionCounter + 1
        local section = setmetatable({
            Class = "Section",
            Name = Util.Text(options.Name, "Section"),
            Column = column,
            Height = height,
            Visible = true,
            Tab = self,
            Uid = "section" .. Library.SectionCounter,
            Controls = {},
            Scroll = 0,
        }, Section)
        self.Sections[#self.Sections + 1] = section
        return section
    end

    function Tab:Select()
        self.Window:SetTab(self)
    end

    function Tab:Draw(dl, wx, wy)
        local cursor = {}
        for column = 1, #M.ColX0 do cursor[column] = M.Top end
        for _, section in ipairs(self.Sections) do
            if section.Visible and cursor[section.Column] < M.ContentBottom then
                cursor[section.Column] = section:Draw(dl, wx, wy, cursor[section.Column])
            end
        end
    end

    local Window = Classes.Window

    function Window:Tab(options)
        options = Util.Options(options)
        local index = #self.Tabs + 1
        local tab = setmetatable({
            Class = "Tab",
            Name = Util.Text(options.Name, "tab " .. index),
            Index = index,
            Window = self,
            Sections = {},
        }, Tab)
        self.Tabs[index] = tab
        return tab
    end

    function Window:SetTab(target)
        local index = Util.Find(self.Tabs, target)
        if index and index ~= self.ActiveTab then
            self.ActiveTab = index
            Popup.CloseAll()
            Library.Focus = nil
            Library.Capture = nil
        end
    end

    function Window:GetTab()
        return self.Tabs[self.ActiveTab]
    end

    function Window:SetTitle(title, subtitle)
        if title ~= nil then self.Title = tostring(title) end
        if subtitle ~= nil then self.Subtitle = tostring(subtitle) end
    end

    function Window:SetToggleKey(key)
        self.ToggleKey = Util.Key(key)
    end

    function Window:Frame()
        if not self.Placed then
            self.Placed = true
            ImGui.SetNextWindowPos(ImVec2(floor((io.DisplaySize.x - M.WindowW) / 2), floor((io.DisplaySize.y - M.WindowH) / 2)))
        end
        ImGui.SetNextWindowSize(ImVec2(M.WindowW, M.WindowH))
        if ImGui.Begin("##insomnia", nil, ImGui.Flags(WindowFlags.NoDecoration, WindowFlags.NoBackground)) then
            ImGui.PushFont(Font)
            local pos = ImGui.GetWindowPos()
            local wx, wy = floor(pos.x), floor(pos.y)
            local dl = ImGui.GetWindowDrawList()
            Draw.Clip = nil
            Draw.Stack = {}
            Draw.Ring(dl, Draw.WindowCorners, wx, wy, wx + M.WindowW, wy + M.WindowH, Col.borderDark, Col.borderLight, Col.bg)

            local tabX = {}
            local edge = wx + M.TabRight
            for index = #self.Tabs, 1, -1 do
                local tw = Draw.Width(self.Tabs[index].Name)
                tabX[index] = { edge - tw, tw }
                edge = edge - tw - M.TabGap
            end
            local titleRight = tabX[1] and (tabX[1][1] - 6) or (wx + M.WindowW - 12)
            Draw.RawClip(dl, wx + 2, wy + 2, titleRight, wy + 28)
            Draw.Text(dl, wx + M.TitleX, wy + M.TitleBase, Col.title, self.Title)
            if self.Subtitle ~= "" then
                Draw.Text(dl, wx + M.TitleX + Draw.Width(self.Title) + 5, wy + M.TitleBase, Col.dim, self.Subtitle)
            end
            dl:PopClipRect()
            Draw.AccentLine(dl, wx + 6, wy + 28, wx + 518, wy + 29)

            local active = self.Tabs[self.ActiveTab]
            if active then
                ImGui.PushID("tab" .. self.ActiveTab)
                active:Draw(dl, wx, wy)
                ImGui.PopID()
            end

            for index, tab in ipairs(self.Tabs) do
                local tx, tw = tabX[index][1], tabX[index][2]
                if Util.Item("tabstrip" .. index, tx - 3, wy + 6, tx + tw + 3, wy + 26) then
                    self:SetTab(index)
                end
                local on = self.ActiveTab == index
                Draw.Text(dl, tx, wy + 18, on and Col.title or Col.tab, tab.Name)
                if on then Draw.AccentLine(dl, tx - 1, wy + 23, tx + tw + 1, wy + 25) end
            end
            Popup.DrawPanel()
            ImGui.PopFont()
        end
        ImGui.End()
    end
end

do
    local memory = {}
    local escapes = { ['"'] = '\\"', ["\\"] = "\\\\", ["\n"] = "\\n", ["\r"] = "\\r", ["\t"] = "\\t" }
    local unescapes = { n = "\n", r = "\r", t = "\t", b = "\8", f = "\12" }

    local function escape(ch)
        return escapes[ch] or fmt("\\u%04x", string.byte(ch))
    end

    local function encode(v, depth)
        local t = type(v)
        if t == "boolean" then return v and "true" or "false" end
        if t == "number" then
            if v ~= v or v == math.huge or v == -math.huge then return "0" end
            if v == floor(v) and math.abs(v) < 1e15 then return fmt("%d", v) end
            local short = fmt("%.14g", v)
            if tonumber(short) == v then return short end
            return fmt("%.17g", v)
        end
        if t == "string" then
            return '"' .. string.gsub(v, '[%c"\\]', escape) .. '"'
        end
        if t ~= "table" or depth > 8 then return "null" end
        local parts = {}
        if #v > 0 then
            for i = 1, #v do parts[i] = encode(v[i], depth + 1) end
            return "[" .. table.concat(parts, ", ") .. "]"
        end
        local keys = {}
        for key in pairs(v) do keys[#keys + 1] = tostring(key) end
        table.sort(keys)
        for i = 1, #keys do
            parts[i] = encode(keys[i], depth + 1) .. ": " .. encode(v[keys[i]], depth + 1)
        end
        if depth == 0 then
            if #parts == 0 then return "{}" end
            return "{\n  " .. table.concat(parts, ",\n  ") .. "\n}"
        end
        return "{" .. table.concat(parts, ", ") .. "}"
    end

    local function decode(s)
        local pos = 1
        local bad = false
        local parse

        local function skip()
            pos = string.find(s, "[^ \t\r\n]", pos) or (#s + 1)
        end

        local function text()
            local out = {}
            pos = pos + 1
            while pos <= #s do
                local ch = sub(s, pos, pos)
                if ch == '"' then
                    pos = pos + 1
                    return table.concat(out)
                end
                if ch == "\\" then
                    local nxt = sub(s, pos + 1, pos + 1)
                    if nxt == "u" then
                        local code = tonumber(sub(s, pos + 2, pos + 5), 16) or 63
                        out[#out + 1] = (code < 256) and string.char(code) or "?"
                        pos = pos + 6
                    else
                        out[#out + 1] = unescapes[nxt] or nxt
                        pos = pos + 2
                    end
                else
                    out[#out + 1] = ch
                    pos = pos + 1
                end
            end
            bad = true
            return ""
        end

        parse = function(depth)
            skip()
            local ch = sub(s, pos, pos)
            if depth > 16 or ch == "" then
                bad = true
                return nil
            end
            if ch == '"' then return text() end
            if ch == "{" or ch == "[" then
                local closing = (ch == "{") and "}" or "]"
                local out = {}
                pos = pos + 1
                skip()
                if sub(s, pos, pos) == closing then
                    pos = pos + 1
                    return out
                end
                while not bad do
                    if ch == "{" then
                        skip()
                        if sub(s, pos, pos) ~= '"' then
                            bad = true
                            break
                        end
                        local key = text()
                        skip()
                        if sub(s, pos, pos) ~= ":" then
                            bad = true
                            break
                        end
                        pos = pos + 1
                        out[key] = parse(depth + 1)
                    else
                        out[#out + 1] = parse(depth + 1)
                    end
                    skip()
                    local sep = sub(s, pos, pos)
                    pos = pos + 1
                    if sep == closing then break end
                    if sep ~= "," then bad = true end
                end
                return out
            end
            if sub(s, pos, pos + 3) == "true" then
                pos = pos + 4
                return true
            end
            if sub(s, pos, pos + 4) == "false" then
                pos = pos + 5
                return false
            end
            if sub(s, pos, pos + 3) == "null" then
                pos = pos + 4
                return nil
            end
            local token = string.match(s, "^-?[%d%.eE%+%-]+", pos)
            local n = token and tonumber(token)
            if not n then
                bad = true
                return nil
            end
            pos = pos + #token
            return n
        end

        local result = parse(0)
        if bad or type(result) ~= "table" then return nil end
        return result
    end

    local function cleanName(name)
        name = tostring(name or "")
        name = string.gsub(name, '[%c/\\:%*%?"<>|]', "")
        name = string.gsub(name, "^[%s%.]+", "")
        name = string.gsub(name, "[%s%.]+$", "")
        return sub(name, 1, 63)
    end

    local function configPath(name)
        return CONFIG_DIR .. "/" .. name .. ".json"
    end

    local function hostFile(fn, a, b)
        if type(fn) ~= "function" then return false, nil end
        return pcall(fn, a, b)
    end

    local function makeConfigFolder()
        local path = ""
        for part in string.gmatch(CONFIG_DIR, "[^/]+") do
            path = path == "" and part or (path .. "/" .. part)
            hostFile(makefolder, path)
        end
    end

    function Library:SetConfigFolder(folder)
        local parts = {}
        for part in string.gmatch(tostring(folder or ""), "[^/\\]+") do
            part = cleanName(part)
            if part ~= "" then parts[#parts + 1] = part end
        end
        if #parts == 0 then return false end
        local path = table.concat(parts, "/")
        if path ~= CONFIG_DIR then
            CONFIG_DIR = path
            memory = {}
        end
        makeConfigFolder()
        return true
    end

    function Library:GetConfigFolder()
        return CONFIG_DIR
    end

    Library.Json = { Encode = function(v) return encode(v, 0) end, Decode = decode }
    Library.CleanName = cleanName

    function Library:GetConfig()
        local config = {}
        for flag, control in pairs(self.Flags) do
            if control.Config then
                local ok, value
                if control.ConfigValue then
                    ok, value = pcall(control.ConfigValue, control)
                else
                    ok, value = pcall(control.Get, control)
                end
                if ok and value ~= nil then config[flag] = value end
            end
        end
        return config
    end

    function Library:SaveConfig(name)
        name = cleanName(name)
        if name == "" then return false end
        local ok, json = pcall(encode, self:GetConfig(), 0)
        if not ok or type(json) ~= "string" then return false end
        makeConfigFolder()
        if hostFile(writefile, configPath(name), json) then
            memory[name] = nil
        else
            memory[name] = json
        end
        return true
    end

    local function readConfig(name)
        local path = configPath(name)
        local okFile, exists = hostFile(isfile, path)
        if okFile and exists then
            local ok, raw = hostFile(readfile, path)
            if ok and type(raw) == "string" then return raw end
        end
        return memory[name]
    end

    function Library:LoadConfig(source)
        local tbl = source
        if type(source) ~= "table" then
            local name = cleanName(source)
            if name == "" then return false end
            local raw = readConfig(name)
            if type(raw) ~= "string" then return false end
            local ok, parsed = pcall(decode, raw)
            if not ok or type(parsed) ~= "table" then return false end
            tbl = parsed
        end
        for _, control in ipairs(self.Controls) do
            local value = tbl[control.Flag]
            if value ~= nil and control.Config and self.Flags[control.Flag] == control then
                pcall(control.Set, control, value)
            end
        end
        return true
    end

    function Library:DeleteConfig(name)
        name = cleanName(name)
        if name == "" then return false end
        local removed = false
        if memory[name] ~= nil then
            memory[name] = nil
            removed = true
        end
        local path = configPath(name)
        local okFile, exists = hostFile(isfile, path)
        if okFile and exists then
            local ok, result = hostFile(delfile, path)
            if ok and result ~= false then removed = true end
        end
        return removed
    end

    function Library:ListConfigs()
        local seen, out = {}, {}
        local ok, files = hostFile(listfiles, CONFIG_DIR)
        if ok and type(files) == "table" then
            for i = 1, #files do
                local name = string.match(tostring(files[i]), "([^/\\]+)%.[jJ][sS][oO][nN]$")
                if name and not seen[name] then
                    seen[name] = true
                    out[#out + 1] = name
                end
            end
        end
        for name in pairs(memory) do
            if not seen[name] then
                seen[name] = true
                out[#out + 1] = name
            end
        end
        table.sort(out, function(a, b)
            return string.lower(a) < string.lower(b)
        end)
        return out
    end
end

do
    local function reset()
        Library.Flags = {}
        Library.Controls = {}
        Library.Keybinds = {}
        Library.FlagCounter = 0
        Library.SectionCounter = 0
        Library.Initialized = false
        Library.Unloaded = false
        Library.Open = true
        Library.Capture = nil
        Library.Focus = nil
        Library.MainWindow = nil
        Library.Grab = {}
        Library.TipColor = nil
        Library.TipText = nil
        Popup.CloseAll()
        Util.ApplyAccent(DEFAULT_ACCENT[1], DEFAULT_ACCENT[2], DEFAULT_ACCENT[3])
    end
    reset()
    Library.ImGui = ImGui
    Library.Metrics = M

    function Library:Window(options)
        options = Util.Options(options)
        if self.Initialized or self.Unloaded then
            pcall(ImGui.Shutdown)
            reset()
        end
        local toggle = options.ToggleKey
        if toggle == nil then toggle = DEFAULT_TOGGLE_KEY end
        local window = self.MainWindow
        if not window then
            window = setmetatable({ Class = "Window", Tabs = {}, ActiveTab = 1, Title = "", Subtitle = "" }, Classes.Window)
            self.MainWindow = window
        end
        _G.InsomniaLibrary = self
        window.ToggleKey = Util.Key(toggle)
        window:SetTitle(Util.Text(options.Title, "insomnia"), Util.Text(options.Subtitle, ""))
        return window
    end

    function Library:SetAccent(color)
        local r, g, b = Util.Color(color)
        if not r then
            Util.ApplyAccent(DEFAULT_ACCENT[1], DEFAULT_ACCENT[2], DEFAULT_ACCENT[3])
            return
        end
        Util.ApplyAccent(floor(r * 255 + 0.5), floor(g * 255 + 0.5), floor(b * 255 + 0.5))
    end

    function Library:GetAccent()
        return Color3.fromRGB(Theme.Accent[1], Theme.Accent[2], Theme.Accent[3])
    end

    function Library.Frame()
        local window = Library.MainWindow
        if not window or Library.Unloaded then return end
        local frame = ImGui.GetFrameCount()
        Library.TipColor = nil
        Library.TipText = nil
        local busy = Library.Capture ~= nil or Library.Focus ~= nil
        if window.ToggleKey ~= 0 and ImGui.IsKeyPressed(window.ToggleKey, false) and not busy then
            Library.Open = not Library.Open
        end
        if not busy then
            local binds = Library.Keybinds
            for i = 1, #binds do
                local bind = binds[i]
                bind:Poll()
                if Library.Unloaded then return end
            end
        end
        if not Library.Open then
            Popup.CloseAll()
            Library.Capture = nil
            Library.Focus = nil
            return
        end
        local waiting = Library.Capture
        if waiting and waiting.Mouse and frame ~= waiting.CaptureFrame then
            for button = 1, 2 do
                if io.MouseClicked[button] and Library.Capture then
                    Library.Capture = nil
                    waiting.Key, waiting.Wait = button, button
                end
            end
            if not Library.Capture then io.MouseClicked[1], io.MouseClicked[2] = false, false end
        end
        Popup.Update()
        if Library.Unloaded then return end
        window:Frame()
        if Library.Unloaded then return end
        local capture = Library.Capture
        if capture and capture.DrawFrame ~= frame then Library.Capture = nil end
        local focus = Library.Focus
        if focus and focus.Frame ~= frame then Library.Focus = nil end
        Popup.Draw()
    end

    function Library:Init()
        if self.Initialized or self.Unloaded then return self end
        self.Initialized = true
        for _, control in ipairs(self.Controls) do
            if control.Class == "ColorPicker" then
                control:Changed()
            elseif control.Callback and not control.Silent and control.Class ~= "Button" and control.Class ~= "Gear" then
                local value = control:Get()
                if value ~= nil or not control.Optional then Util.Fire(control.Callback, value) end
            end
        end
        ImGui.Run(Library.Frame, { Name = "insomnia", ToggleKey = false, Visible = true })
        return self
    end

    function Library:Toggle(state)
        if self.Unloaded then return false end
        if state == nil then state = not self.Open end
        self.Open = state and true or false
        return self.Open
    end

    function Library:GetToggleKey()
        local window = self.MainWindow
        return Util.KeyName(window and window.ToggleKey or Util.Key(DEFAULT_TOGGLE_KEY))
    end

    function Library:Unload()
        if self.Unloaded then return end
        self.Unloaded = true
        self.Initialized = false
        self.Open = false
        self.Capture = nil
        self.Focus = nil
        Popup.CloseAll()
        pcall(ImGui.Shutdown)
        self.MainWindow = nil
        self.Flags = {}
        self.Controls = {}
        self.Keybinds = {}
        if type(_G.ImGuiMatchaApps) == "table" and _G.ImGuiMatchaApps.insomnia == ImGui then
            _G.ImGuiMatchaApps.insomnia = nil
        end
        if _G.InsomniaLibrary == self then _G.InsomniaLibrary = nil end
    end
end

do
    local previous = _G.InsomniaLibrary
    if type(previous) == "table" and previous ~= Library and type(previous.Unload) == "function" then
        pcall(previous.Unload, previous)
    end
end

_G.InsomniaLibrary = Library

return Library
