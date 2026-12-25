local ok, Library = pcall(function()
    loadstring(game:HttpGet("https://raw.githubusercontent.com/Interception-m/Matcha-UI-Shit/refs/heads/main/gamesense_lib.lua"))()
    return _G.Library
end)
if not ok or type(Library) ~= "table" then
    warn("gamesense_lib.lua failed to load: " .. tostring(Library))
    return
end
if type(Library) == "table" and type(Library.Windows) == "table" and #Library.Windows > 0 then
    pcall(function() Library:Unload() end)
    Library.Windows = {}
    Library.Keybinds = {}
    Library.Flags = {}
    local Stale = Library.Indicators
    if type(Stale) == "table" then
        for i = #Stale, 1, -1 do Stale[i] = nil end
    end
end

local ALWAYS = "Always on"
local DEGREE = "\194\176"

local function Unpack(Value)
    local R = Value % 256
    local G = math.floor(Value / 256) % 256
    local B = math.floor(Value / 65536) % 256
    local A = math.floor(Value / 16777216) % 256
    return Color3.fromRGB(R, G, B), 1 - A / 255
end

local function Pick(Owner, Flag, Value, Callback)
    local Color, Alpha = Unpack(Value)
    return Owner:ColorPicker({ Flag = Flag, Default = Color, Alpha = Alpha, ShowAlpha = true, Callback = Callback })
end

local function Key(Owner, Flag, Mode, Default)
    return Owner:Keybind({ Flag = Flag, Mode = Mode, Default = Default })
end

local function Has(List, Name)
    for _, Value in ipairs(List) do
        if Value == Name then return true end
    end
    return false
end

local function Box(Tab, Name, Column, ColumnSpan, Row, RowSpan, Fixed)
    return Tab:Section({
        Name = Name,
        Grid = { Column, ColumnSpan, Row, RowSpan },
        Movable = not Fixed,
        Resizable = not Fixed,
    })
end

Library.UI.Name = "gamesneeze"
Library.UI.NameSplit = 4
Library.UI.WatermarkClock = false
local Window = Library:Window({ CloseBind = Enum.KeyCode.Insert })
local Visuals = Window:CreateTab({ Icon = "visuals", Name = "VISUALS" })
local Nades = Window:CreateTab({ Icon = "grenade", Name = "NADES" })
local Misc = Window:CreateTab({ Icon = "misc", Name = "SETTINGS" })
local Skins = Window:CreateTab({ Icon = "skins", Name = "SKINS" })
local Shared = {}

Window:SetTab(1)

local Esp = { Cfg = {} }

do
    local Section = Box(Visuals, "Player ESP", 0, 12, 0, 24)
    local Other = Box(Visuals, "Other ESP", 12, 12, 0, 24)

    local Cfg = Esp.Cfg
    local Target = Section
    local function Check(Name, Flag, Field, ColorFlag, Value)
        Cfg[Field] = false
        local Toggle = Target:Toggle({ Name = Name, Flag = Flag, Callback = function(State)
            Cfg[Field] = State == true
            Cfg.dirty = true
        end })
        if ColorFlag then
            local Color, Alpha = Unpack(Value)
            Cfg[Field .. "_color"] = Color
            Cfg[Field .. "_alpha"] = 1 - Alpha
            Pick(Toggle, ColorFlag, Value, function(Picked, Transparency)
                if Picked then Cfg[Field .. "_color"] = Picked end
                Cfg[Field .. "_alpha"] = 1 - (tonumber(Transparency) or 0)
                Cfg.dirty = true
            end)
        end
        return Toggle
    end

    Esp.Key = Key(Section:Label({ Message = "Activation type" }), "esp_activation", ALWAYS, "LeftShift")
    Check("Teammates", "esp_teammates", "team")
    Check("Dormant", "esp_dormant", "dormant")
    Cfg.box_corners = false
    Check("Bounding box", "esp_bounding_box", "box", "esp_box_color", 0x82FFFFFF):Tie(
        Section:Dropdown({
            Name = "", Flag = "esp_box_style", Content = { "Full", "Corners" }, Default = "Full",
            Callback = function(Value)
                Cfg.box_corners = Value == "Corners"
                Cfg.dirty = true
            end,
        })
    )
    Check("Health bar", "esp_health_bar", "health", "esp_health_color", 0xFF50E178)
    Check("Name", "esp_name", "name", "esp_name_color", 0xC8FFFFFF)
    Check("Flags", "esp_flags", "flags")
    Check("Weapon text", "esp_weapon_text", "weapon")
    Cfg.get_icons = false
    Esp.WeaponIcon = Check("Weapon icon", "esp_weapon_icon", "wicon", "esp_weapon_icon_color", 0xC8FFFFFF)
    Check("Ammo text", "esp_ammo", "ammo", "esp_ammo_color", 0xE6C88C50)
    Check("Ammo bar", "esp_ammo_bar", "ammobar", "esp_ammo_bar_color", 0xE6C88C50)
    Check("Distance", "esp_distance", "distance")
    Check("Money", "esp_money", "money")
    Check("Skeleton", "esp_skeleton", "skeleton", "esp_skeleton_color", 0xFFAAFFFF)

    Target = Other
    do
        local Color, Alpha = Unpack(0xC8FFFFFF)
        Cfg.drop_color, Cfg.drop_alpha = Color, 1 - Alpha
        Cfg.drop_icon, Cfg.drop_text, Cfg.drop_ammo, Cfg.drop_distance, Cfg.drop = false, false, false, false, false
        Esp.DropBox = Other:MultiBox({
            Name = "Dropped weapons", Flag = "esp_dropped_weapons", Content = { "Icon", "Text", "Ammo", "Distance" },
            Callback = function(List)
                if type(List) ~= "table" then List = {} end
                Cfg.drop_icon, Cfg.drop_text = Has(List, "Icon"), Has(List, "Text")
                Cfg.drop_ammo, Cfg.drop_distance = Has(List, "Ammo"), Has(List, "Distance")
                Cfg.drop = #List > 0
                Cfg.dirty = true
            end,
        })
        Pick(Esp.DropBox, "esp_dropped_weapon_color", 0xC8FFFFFF, function(Picked, Transparency)
            if Picked then Cfg.drop_color = Picked end
            Cfg.drop_alpha = 1 - (tonumber(Transparency) or 0)
        end)
        Cfg.warn_icon, Cfg.warn_text, Cfg.warn_distance, Cfg.warn = false, false, false, false
        Esp.WarnBox = Other:MultiBox({
            Name = "Grenade warnings", Flag = "esp_grenade_warnings", Content = { "Icon", "Text", "Distance" },
            Callback = function(List)
                if type(List) ~= "table" then List = {} end
                Cfg.warn_icon, Cfg.warn_text, Cfg.warn_distance = Has(List, "Icon"), Has(List, "Text"), Has(List, "Distance")
                Cfg.warn = #List > 0
                Cfg.dirty = true
            end,
        })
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
    Settings:Toggle({ Name = "Get icons", Flag = "settings_get_icons", Risky = true, Callback = function(State)
        local On = State == true
        Esp.Cfg.get_icons = On
        Esp.Cfg.dirty = true
        if Esp.WeaponIcon then Esp.WeaponIcon:SetEnabled(On) end
        if Esp.DropBox then Esp.DropBox:SetOptionEnabled("Icon", On) end
        if Esp.WarnBox then Esp.WarnBox:SetOptionEnabled("Icon", On) end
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
    local Nade = {}
    Shared.Nade = Nade
    local function Call(Name)
        return function(A, B)
            local Handler = Nade[Name]
            if Handler then return Handler(A, B) end
        end
    end

    local Create = Box(Nades, "Create Lineup", 0, 12, 0, 13)
    Create:Label({ Message = "To" })
    Nade.To = Create:TextBox({ Flag = "nade_to", Max = 16 })
    Nade.To.NoConfig = true
    Nade.Throw = Create:Dropdown({
        Name = "Throw type", Flag = "nade_throw_type",
        Content = { "Throw", "Jump throw" }, Default = "Throw",
    })
    Nade.CreateLabel = Create:Label({ Message = "Create lineup", Callback = Call("OnCreate") })
    Nade.CreateLabel:Keybind({ Flag = "nade_create_key", UseMode = false })
    Create:Button({ Name = "Save lineup", Callback = Call("OnSave") })
    Nade.Status = Create:Label({ Message = "" })

    local Helper = Box(Nades, "Helper", 0, 12, 13, 11)
    Nade.Helper = Helper:Toggle({ Name = "Grenade helper", Flag = "nade_helper" })
    Nade.HelperKey = Nade.Helper:Keybind({ Flag = "nade_helper_key", Mode = "Toggle" })
    Nade.Distance = Helper:Slider({ Name = "Distance", Flag = "nade_helper_distance", Min = 1, Max = 100, Default = 30, Ending = "m" })
    Nade.FilterKey = Helper:Label({ Message = "Override filter" }):Keybind({ Flag = "nade_helper_filter_key", Mode = "On hotkey" })

    local Lineups = Box(Nades, "Lineups", 12, 12, 0, 24)
    local List = Lineups:List({ Flag = "nade_lineup", Size = 325, Search = false, Bound = true, Callback = Call("OnSelect") })
    List.NoConfig = true
    Nade.List = List
    Lineups:Button({ Name = "Delete", Confirmation = true, Callback = Call("OnDelete") })
    Lineups:Button({ Name = "Load defaults", Callback = Call("OnDefaults") })
    Nade.ListStatus = Lineups:Label({ Message = "" })
end

do
    local Data = { Guns = {}, Knives = {}, Gloves = {}, Skins = {}, Patterns = {}, Blades = {}, SeedTop = 11 }
    local SKIP = {
        ["C4"] = true, ["Flashbang"] = true, ["Molotov"] = true,
        ["T Knife"] = true, ["CT Knife"] = true, ["T Glove"] = true, ["CT Glove"] = true,
    }
    local BLADES = { ["Karambit"] = true, ["M9 Bayonet"] = true, ["LightSaber"] = true }
    pcall(function()
        local Root = game:GetService("ReplicatedStorage"):FindFirstChild("Assets")
        Root = Root and Root:FindFirstChild("Skins")
        if not Root then return end
        for _, Folder in ipairs(Root:GetChildren()) do
            local Item = Folder.Name
            if not SKIP[Item] and not string.find(Item, "Grenade", 1, true) then
                local Names, Seen, Patterns = {}, {}, {}
                for _, Skin in ipairs(Folder:GetChildren()) do
                    local Base, Index = string.match(Skin.Name, "^(.-)_PATTERN_(%d+)$")
                    local Name = Base or Skin.Name
                    if Base then Patterns[Base] = math.max(Patterns[Base] or 0, tonumber(Index) or 0) end
                    if not Seen[Name] then
                        Seen[Name] = true
                        Names[#Names + 1] = Name
                    end
                end
                table.sort(Names, function(A, B)
                    if (A == "Stock") ~= (B == "Stock") then return A == "Stock" end
                    return A < B
                end)
                if #Names > 0 then
                    Data.Skins[Item] = Names
                    Data.Patterns[Item] = Patterns
                    local Group = Data.Guns
                    if string.find(Item, "Glove", 1, true) or string.find(Item, "Wraps", 1, true) then
                        Group = Data.Gloves
                    elseif BLADES[Item] or string.find(Item, "Knife", 1, true) then
                        Group = Data.Knives
                    end
                    Group[#Group + 1] = Item
                end
            end
        end
        table.sort(Data.Guns)
        table.sort(Data.Knives)
        table.sort(Data.Gloves)
        local Good = {}
        for _, Item in ipairs(Data.Knives) do
            Data.Blades[#Data.Blades + 1] = Item
            local Folder = Root:FindFirstChild(Item)
            local Usable = false
            if Folder then
                for _, Skin in ipairs(Folder:GetChildren()) do
                    local Camera = Skin:FindFirstChild("Camera")
                    if Camera then
                        for _, Wear in ipairs(Camera:GetChildren()) do
                            if #Wear:GetChildren() > 0 then
                                Usable = true
                                break
                            end
                        end
                    end
                    if Usable then break end
                end
            end
            if Usable then Good[#Good + 1] = Item end
        end
        if #Good > 0 then Data.Knives = Good end
        local Worn = {}
        for _, Item in ipairs(Data.Gloves) do
            local Folder = Root:FindFirstChild(Item)
            local Names = {}
            for _, Name in ipairs(Data.Skins[Item]) do
                local Skin = Name ~= "Stock" and Folder and Folder:FindFirstChild(Name) or nil
                local Camera = Skin and Skin:FindFirstChild("Camera")
                if Camera then
                    for _, Wear in ipairs(Camera:GetChildren()) do
                        if #Wear:GetChildren() > 0 then
                            Names[#Names + 1] = Name
                            break
                        end
                    end
                end
            end
            if #Names > 0 then
                Data.Skins[Item] = Names
                Worn[#Worn + 1] = Item
            else
                Data.Skins[Item] = nil
            end
        end
        Data.Gloves = Worn
        for _, Tops in pairs(Data.Patterns) do
            for _, Top in pairs(Tops) do
                if Top > Data.SeedTop then Data.SeedTop = Top end
            end
        end
    end)

    local Groups = { "Knife" }
    if #Data.Gloves > 0 then Groups[#Groups + 1] = "Gloves" end
    for _, Item in ipairs(Data.Guns) do Groups[#Groups + 1] = Item end

    local State = { Item = nil, Busy = false, Loading = false }
    local Selector, Knife, Glove, List, Stored, Seed, Picker, Preview
    local Icons = {}
    for Key, Id in string.gmatch("AK-47|Akiro=88527587232832;AK-47|Aniki=83000635050744;AK-47|Laurel=90749386486632;AK-47|Lore=116567933874827;AK-47|Luminex=91575659979849;AK-47|Midas=126943923949394;AK-47|PinPoint=78237429638206;AK-47|Rebellion=121791965444830;AK-47|Red Baron=101540917675426;AK-47|Sakura=118393450198241;AK-47|Sovapid=107189618281343;AK-47|Stock=122613466279170;AK-47|Thanatos=74565514033395;AUG|Anodized Red=84350880711844;AUG|Blossom=92333055743648;AUG|Hero of Hell=130928024717602;AUG|Hot Rod=111356995885809;AUG|Overgrowth=140091348241279;AUG|Predator=137513500264636;AUG|Stock=90575765410470;AUG|Tension=115462193206399;AWP|Beta=124416502090313;AWP|Bird Hunt=91355488643704;AWP|Freedom=117608843718961;AWP|HexPop=72597284694810;AWP|High Octane=136112070369501;AWP|Icarus=91338204643159;AWP|Koi Pond=99333717477572;AWP|Lore=73833696361404;AWP|Metamorphosis=117963786318378;AWP|Monarca Valiente=110651457486177;AWP|Overdrive=103061547931238;AWP|Railgun=124999883032205;AWP|Signature=128053964493587;AWP|Stock=106381346822905;AWP|Tekko=122798764244612;AWP|Typhon=136191452368563;AWP|Vampire=87922752480721;Butterfly Knife|Blackwidow=109975631075651;Butterfly Knife|Damascus=109109777074306;Butterfly Knife|Doodle=102865152153231;Butterfly Knife|Fade=106697835426931;Butterfly Knife|Lebron James=104452150002711;Butterfly Knife|Midnight=82497240178553;Butterfly Knife|Naval=111900993940951;Butterfly Knife|Nebula_PATTERN_10=98118442417243;Butterfly Knife|Nebula_PATTERN_11=140719190235202;Butterfly Knife|Nebula_PATTERN_1=129916920602762;Butterfly Knife|Nebula_PATTERN_2=131523329502512;Butterfly Knife|Nebula_PATTERN_3=131473599834707;Butterfly Knife|Nebula_PATTERN_4=105118167424117;Butterfly Knife|Nebula_PATTERN_5=85585728374106;Butterfly Knife|Nebula_PATTERN_6=81099521980392;Butterfly Knife|Nebula_PATTERN_7=129605814597939;Butterfly Knife|Nebula_PATTERN_8=103095483479531;Butterfly Knife|Nebula_PATTERN_9=116261339703847;Butterfly Knife|Rusted=130942303823779;Butterfly Knife|Safari=135033903539257;Butterfly Knife|Scarlet=125882948964404;Butterfly Knife|Tiger Stripes=82145293216243;Butterfly Knife|Vanilla=78588429271427;Butterfly Knife|Violet=114857309297352;Butterfly Knife|Viridian_PATTERN_1=97584437205890;Butterfly Knife|Viridian_PATTERN_2=140518721533440;Butterfly Knife|Viridian_PATTERN_3=103243681751231;Butterfly Knife|Viridian_PATTERN_4=109727174209790;Butterfly Knife|Viridian_PATTERN_5=85216638417033;Butterfly Knife|Viridian_PATTERN_6=111976292499743;Butterfly Knife|Viridian_PATTERN_7=87142040154021;Butterfly Knife|Viridian_PATTERN_8=105585570004706;Butterfly Knife|Viridian_PATTERN_9=82282777319170;Butterfly Knife|Whiteout=139796292927038;Butterfly Knife|Widowmaker=70568770250792;Butterfly Knife|Woodland=78162582750708;C4|Stock=80153066166501;CT Glove|Stock=115310643323427;CT Knife|Lebron James=136143653775256;CT Knife|Stock=96868141739315;Decoy Grenade|Stock=89639544697853;Desert Eagle|Ancient Pottery=127234523429294;Desert Eagle|Bronze Elite=122140938661322;Desert Eagle|Circuit=96711237869835;Desert Eagle|Freedom=139648329385254;Desert Eagle|Hero of Hell=100704217101258;Desert Eagle|High Octane=94846790071504;Desert Eagle|Lore=135229744730475;Desert Eagle|Mercy=88607588222034;Desert Eagle|Paranoia=80741450678165;Desert Eagle|Permafrost=119477576365240;Desert Eagle|Punk=98374593739664;Desert Eagle|Racer8=116218659152633;Desert Eagle|Routine=86283085341488;Desert Eagle|Spectrum=115909642433750;Desert Eagle|Stock=139948369384565;Desert Eagle|Turbo=138525436277720;Desert Eagle|Velocity=99871777586907;Driver Gloves|Apex=76054036649766;Driver Gloves|Argyle=86410719587302;Driver Gloves|Bumblebee=97796326788136;Driver Gloves|Cardinal Weave=101623638654811;Driver Gloves|Cardinal=90697963761030;Driver Gloves|Cobra=98732847945986;Driver Gloves|Dynasty=93592449248610;Driver Gloves|Gator=100906379437261;Driver Gloves|Gridline=82028363899877;Driver Gloves|Leopard=133362686135410;Driver Gloves|Midnight Weave=79682883857169;Driver Gloves|Nomad=74064691716201;Driver Gloves|Snow Leopard=133957542310311;Driver Gloves|Tartan=87090405850366;Driver Gloves|Tuxedo=131023745601676;Dual Berettas|Choking Hazard=107389695920030;Dual Berettas|Gilded=128596252710922;Dual Berettas|Inked=100406553018004;Dual Berettas|Overclock=122112952414992;Dual Berettas|Stock=103853751877652;Dual Berettas|Tension=114332654530188;Dual Berettas|Vernal=74510397280714;FAMAS|Arctic Camo=90069607553613;FAMAS|Heirloom=81459830277649;FAMAS|Medic=93020935624507;FAMAS|Mind=73737345526334;FAMAS|Red Runner=98961779321881;FAMAS|Royalty=119184116512241;FAMAS|Stock=102210032007604;FAMAS|Visions=91419725440808;FAMAS|Wallpaper=120439847405332;Five-SeveN|Control=134074624196032;Five-SeveN|Entombed=131184171397533;Five-SeveN|Icecap=136238530759469;Five-SeveN|Mk II=93484299380499;Five-SeveN|NoMercy=111368902054761;Five-SeveN|Stock=81698670085410;Five-SeveN|X-Ray=117920971198120;Flashbang|Stock=112990089305981;Flip Knife|Aurora=128576804864738;Flip Knife|Blackwidow=111788837058048;Flip Knife|Damascus=75547079494434;Flip Knife|Doodle=86327515769889;Flip Knife|Fade=122890588562444;Flip Knife|Frostbite=138793965073702;Flip Knife|Midnight=96364895911319;Flip Knife|Naval=107121758345982;Flip Knife|Noir=84089827338039;Flip Knife|Rusted=127398374106324;Flip Knife|Safari=97682388773446;Flip Knife|Scarlet=135381813993407;Flip Knife|Tiger Stripes=122568248922963;Flip Knife|Vanilla=115788195540060;Flip Knife|Violet=110253575097439;Flip Knife|Whiteout=125533978118469;Flip Knife|Woodland=79355399305691;Galil AR|Aegean=84647450882118;Galil AR|Feral=100237896129409;Galil AR|Flesh=136641957444022;Galil AR|Irid=131127067601241;Galil AR|Irradiated=106417126259183;Galil AR|Limewire=77282765150348;Galil AR|Monochrome=130738743524733;Galil AR|Stock=131473149747361;Galil AR|Timeless=109816283246556;Glock-18|Aniki=138430338994332;Glock-18|Aurora=119347012284483;Glock-18|Broken Tv=139806341142620;Glock-18|Canvas=136323838956144;Glock-18|Experimental=118719549506203;Glock-18|Fade=102311740531470;Glock-18|Fuji=129437922121163;Glock-18|Hero of Hell=109533565885007;Glock-18|Meander=105148594693157;Glock-18|Midas=75696586761696;Glock-18|Night=116803315495358;Glock-18|PinPoint=120890001687679;Glock-18|Racer8=79371265506478;Glock-18|Revenant=120311691702295;Glock-18|Stock=103206109634679;Glock-18|Yurei=138428555108024;Gut Knife|Aurora=121640032706759;Gut Knife|Blackwidow=136907689255627;Gut Knife|Damascus=101745563237771;Gut Knife|Doodle=122235395836024;Gut Knife|Fade=95275570528896;Gut Knife|Frostbite=104711840445578;Gut Knife|Midnight=131381753965014;Gut Knife|Naval=140460587804154;Gut Knife|Nebula_PATTERN_10=80426228752253;Gut Knife|Nebula_PATTERN_11=80823055057009;Gut Knife|Nebula_PATTERN_1=117577160933778;Gut Knife|Nebula_PATTERN_2=135259810470359;Gut Knife|Nebula_PATTERN_3=73286997483792;Gut Knife|Nebula_PATTERN_4=136317618114314;Gut Knife|Nebula_PATTERN_5=122581154556280;Gut Knife|Nebula_PATTERN_6=126756541020217;Gut Knife|Nebula_PATTERN_7=126085819529356;Gut Knife|Nebula_PATTERN_8=82387568881878;Gut Knife|Nebula_PATTERN_9=102840987018751;Gut Knife|Noir=98358735156670;Gut Knife|Rusted=85270959203020;Gut Knife|Safari=122026707214371;Gut Knife|Scarlet=106791821145854;Gut Knife|Tiger Stripes=84654052342165;Gut Knife|Vanilla=74506801768392;Gut Knife|Violet=127558628138118;Gut Knife|Viridian_PATTERN_1=126569187410720;Gut Knife|Viridian_PATTERN_2=90036904717953;Gut Knife|Viridian_PATTERN_3=134735314171627;Gut Knife|Viridian_PATTERN_4=72005524088506;Gut Knife|Viridian_PATTERN_5=112329090826683;Gut Knife|Viridian_PATTERN_6=85916629910684;Gut Knife|Viridian_PATTERN_8=107373035307383;Gut Knife|Viridian_PATTERN_9=120737161631317;Gut Knife|Viridian_Pattern_7=104066066349117;Gut Knife|Whiteout=72559787453342;Gut Knife|Woodland=79124912599935;HE Grenade|Stock=119165023007845;Hand Wraps|Aztec=90350865435356;Hand Wraps|Bandage=102250051983579;Hand Wraps|Camouflage=80289047803085;Hand Wraps|Carpet=116465088725763;Hand Wraps|Checkers=70918561887392;Hand Wraps|ChocolateChip=139492928715176;Hand Wraps|Cobra=79626453635327;Hand Wraps|Comic=114529314250663;Hand Wraps|Crime Scene=103301070341086;Hand Wraps|Hunter=121877212650460;Hand Wraps|Jawbreaker=110553186099590;Hand Wraps|Meadow=100875207546226;Hand Wraps|Meander=78613308215975;Hand Wraps|Snakeskin=110189976157643;Hand Wraps|Taped=128091165481921;Incendiary Grenade|Stock=116598079811332;Karambit|Aurora=138413413100500;Karambit|Blackwidow=136778199973384;Karambit|Damascus=91543369886040;Karambit|Doodle=120730938583742;Karambit|Fade=74368007102644;Karambit|Frostbite=79761341183165;Karambit|Midnight=84343241127839;Karambit|Naval=76387784625729;Karambit|Nebula_PATTERN_10=87948135729329;Karambit|Nebula_PATTERN_11=113777321139849;Karambit|Nebula_PATTERN_1=124379415982220;Karambit|Nebula_PATTERN_2=120880608401735;Karambit|Nebula_PATTERN_3=71041546108325;Karambit|Nebula_PATTERN_4=91949309565346;Karambit|Nebula_PATTERN_5=123448364938448;Karambit|Nebula_PATTERN_6=115009585437927;Karambit|Nebula_PATTERN_7=88388537658352;Karambit|Nebula_PATTERN_8=74771996117666;Karambit|Nebula_PATTERN_9=79195431619542;Karambit|Noir=131209897519753;Karambit|Rusted=82199230769656;Karambit|Safari=93690634411905;Karambit|Scarlet=93160113970136;Karambit|Tiger Stripes=95211024718206;Karambit|Vanilla=102495712966985;Karambit|Violet=139129013572542;Karambit|Viridian_PATTERN_1=88007232057261;Karambit|Viridian_PATTERN_2=72234361805242;Karambit|Viridian_PATTERN_3=94298433013213;Karambit|Viridian_PATTERN_4=125941720106855;Karambit|Viridian_PATTERN_5=120363172950715;Karambit|Viridian_PATTERN_6=112124120297549;Karambit|Viridian_PATTERN_7=105333090576876;Karambit|Viridian_PATTERN_8=101295058317067;Karambit|Viridian_PATTERN_9=129230199527268;Karambit|Wemby=128370719098918;Karambit|Whiteout=114301226895128;Karambit|Woodland=110826146970814;LightSaber|Ren=126330826978789;M4A1-S|Anodized Red=87908365282079;M4A1-S|BlackOps=95735308676498;M4A1-S|Bloggd=80427478827893;M4A1-S|Castroil=106466951136790;M4A1-S|Chariot=82561874302660;M4A1-S|Idol=113829822498943;M4A1-S|Orchids=118636080343193;M4A1-S|Phaseprint=76878278285757;M4A1-S|Retro=127638017774749;M4A1-S|Stock=93244383815522;M4A1-S|SuperSoaked=108863433712503;M4A4|B-Hop=112285612049344;M4A4|BubblePop=132505793750527;M4A4|Freedom=88254422876591;M4A4|Hero of Hell=108649622305030;M4A4|Ignition=72363970187101;M4A4|Pegasus=84758107972799;M4A4|Psychosis=79419442624873;M4A4|Screen Glued=88151133362294;M4A4|Stock=88699722017830;M4A4|Tekko=135220557479517;M4A4|The Ambassador=136463923704671;M4A4|Wrapped=125643348750553;M9 Bayonet|Blackwidow=90806456943659;M9 Bayonet|Damascus=115080076019472;M9 Bayonet|Doodle=125715390726858;M9 Bayonet|Fade=80595388025959;M9 Bayonet|Midnight=134444035831656;M9 Bayonet|Naval=95969897826010;M9 Bayonet|Nebula_PATTERN_10=84190445714753;M9 Bayonet|Nebula_PATTERN_11=99140140642239;M9 Bayonet|Nebula_PATTERN_1=85574359172175;M9 Bayonet|Nebula_PATTERN_2=73597845491792;M9 Bayonet|Nebula_PATTERN_3=119934508751304;M9 Bayonet|Nebula_PATTERN_4=72166875595611;M9 Bayonet|Nebula_PATTERN_5=126241087525595;M9 Bayonet|Nebula_PATTERN_6=99280286016311;M9 Bayonet|Nebula_PATTERN_7=91523915439261;M9 Bayonet|Nebula_PATTERN_8=115901421915556;M9 Bayonet|Nebula_PATTERN_9=119638363554450;M9 Bayonet|Rusted=139932715629570;M9 Bayonet|Safari=85604205934442;M9 Bayonet|Scarlet=73019270186108;M9 Bayonet|Tiger Stripes=70463036776846;M9 Bayonet|Vanilla=124824778019343;M9 Bayonet|Violet=129718786201649;M9 Bayonet|Viridian_PATTERN_1=90358191002191;M9 Bayonet|Viridian_PATTERN_2=73404174683566;M9 Bayonet|Viridian_PATTERN_3=87075337041834;M9 Bayonet|Viridian_PATTERN_4=79811462332184;M9 Bayonet|Viridian_PATTERN_5=79996906923352;M9 Bayonet|Viridian_PATTERN_6=101158417829425;M9 Bayonet|Viridian_PATTERN_7=108210478591096;M9 Bayonet|Viridian_PATTERN_8=116558104992423;M9 Bayonet|Viridian_PATTERN_9=134111925228743;M9 Bayonet|Whiteout=107157746622142;M9 Bayonet|Woodland=112899170359698;M9 Bayonet|Year One=138148079245365;MAC-10|Air Mail=107845484577298;MAC-10|BAC10=83414434117261;MAC-10|Daisies=96061304037175;MAC-10|Fuji=85121846295005;MAC-10|Ivory=72375282773597;MAC-10|Midas=100609608112786;MAC-10|NGRAM=125861412921368;MAC-10|Nailgun=98375349370592;MAC-10|Parcel=126699127502520;MAC-10|Stock=78958784545063;MAG-7|Ambulance=98251352738838;MAG-7|Divine Wings=102385013404288;MAG-7|Stock=100038814759724;MAG-7|Vision7=84172197270302;MP9|Anodized Red=100809950300989;MP9|Canyon=99598867872286;MP9|Choke Oil=112442261177271;MP9|Classified=75959435584717;MP9|Frankies=118528075566828;MP9|Graffiti=115242436485830;MP9|Hermes=108738269963812;MP9|Hibiki=88274865357247;MP9|High Octane=99133552349769;MP9|Paranoia=97054421713962;MP9|Patina=123681460113782;MP9|Stock=80128845111227;MP9|X-Ray=128454411389675;Molotov|Stock=99085073899108;Negev|Cyberia.exe=94625074389902;Negev|Ectoplasm=124480242745135;Negev|Frostbloom=109875321300306;Negev|Noctiflora=83754236144122;Negev|Rotary Power=127898945501092;Negev|Stock=90582975712230;Negev|The Jungle=111796127103879;Nova|Arctic Stripe=102178151292739;Nova|Flutter=126400338463515;Nova|Half+One=70430062045206;Nova|Heat=113698208856050;Nova|Huntsman=90684733872026;Nova|Mecha=100785277457236;Nova|Slime=132890619125059;Nova|Spartan=81135378055582;Nova|Stock=139999346390524;Operator Gloves|Agent=72181517504912;Operator Gloves|Amber Fade=91028038958284;Operator Gloves|Apex=71706076846651;Operator Gloves|Black Widow=84048948308515;Operator Gloves|Bumblebee=82742140649629;Operator Gloves|Doodle=104753424317286;Operator Gloves|Emerald Widow=93323651655129;Operator Gloves|Fade=110019397326515;Operator Gloves|Gridline=135649481542719;Operator Gloves|Hellwire=79263996275288;Operator Gloves|Hotline=131837919167094;Operator Gloves|Hunter=81779093546713;Operator Gloves|Reinforced=123073579676420;Operator Gloves|Smoke=108536789406170;Operator Gloves|Whiteout=127240091373427;P250|Aimless=97461282284518;P250|B-250=85086661556319;P250|Frutiger Aero=77073254515432;P250|Glacial=116484949047326;P250|Marble=97952630492770;P250|Mindspill=120468688778662;P250|Pulse=108106875379899;P250|Stock=119752198454013;P250|Zen=126784518790646;P90|Big Cat=91697533492652;P90|Carved=131265230139678;P90|Chromatic=97233491835732;P90|DRFT=129912585396630;P90|Database=119190324464014;P90|Elemental=83818969743341;P90|Gandere=136956780137513;P90|Hot Rod=139259975087502;P90|PinPoint=105293566332593;P90|Stock=137591842393094;P90|Synthwave=137570525227698;P90|Vaporwave=116974545433703;P90|Visions=86651670301138;R8 Revolver|Bloody8=107191191045067;R8 Revolver|Celestial Spin=82719869332858;R8 Revolver|Guardian=100351538460892;R8 Revolver|Heatseeka=116192117255627;R8 Revolver|Regalia=100075723069709;R8 Revolver|Stock=101594475858456;R8 Revolver|Warui=86336064116706;SG 553|Argonaut=93983289241661;SG 553|Cryo=90539545081878;SG 553|Dynasty=104894297920788;SG 553|Frostline=107041781535861;SG 553|Stock=121020346295718;SG 553|Year One=106258946485635;SSG 08|Desert Strike=74118799794382;SSG 08|Funeral Pyre=80512227458617;SSG 08|GutterFreak=114881337046934;SSG 08|Labyrinth=103089015904236;SSG 08|Mindspill=76518146707378;SSG 08|Onyx=81009006872507;SSG 08|Prototype=72746454181757;SSG 08|Racer8=72651128554373;SSG 08|Stock=138912757184897;SSG 08|Warlord=82717868226794;Sawed-Off|Coffin=109503427239906;Sawed-Off|Improvised=119038154277165;Sawed-Off|Memento=113529328122522;Sawed-Off|Orbit=84785295584801;Sawed-Off|Owari=91051017466374;Sawed-Off|Panthera=118932565285228;Sawed-Off|Shielded=74927477974203;Sawed-Off|Stock=131128504842218;Sawed-Off|SuperSoaked=92355344149162;Skeleton Knife|Blackwidow=122466107044644;Skeleton Knife|Fade=116910956316790;Skeleton Knife|Midnight=122095354596020;Skeleton Knife|Naval=117336493532955;Skeleton Knife|Nekomata=121411827169525;Skeleton Knife|Safari=88859869862052;Skeleton Knife|Scarlet=82177594283467;Skeleton Knife|Vanilla=87507678545290;Skeleton Knife|Violet=122826325708875;Skeleton Knife|Whiteout=73687896541270;Skeleton Knife|Woodland=74055280257361;Smoke Grenade|Stock=120553709154808;Sports Gloves|Blackout=131525089627267;Sports Gloves|Bumblebee=116732891350636;Sports Gloves|Dune=99569571925114;Sports Gloves|Freshmint=127608450845755;Sports Gloves|Hunter=125152079647129;Sports Gloves|Imperial=75665163318076;Sports Gloves|Labyrinth=109212398466944;Sports Gloves|Malibu=101305569158677;Sports Gloves|Racer=114643071471160;Sports Gloves|Sakura=97605078093624;Sports Gloves|The Ambassador=131021130145969;Sports Gloves|Tidal=79809682082551;Stiletto Knife|Blackwidow=129449718166052;Stiletto Knife|Damascus=127468787069985;Stiletto Knife|Doodle=80165507327550;Stiletto Knife|Fade=98305035734329;Stiletto Knife|Midnight=70369357875598;Stiletto Knife|Naval=111075581917461;Stiletto Knife|Rusted=122991082916872;Stiletto Knife|Safari=128389123015241;Stiletto Knife|Scarlet=110954143502335;Stiletto Knife|Tiger Stripes=73060066712564;Stiletto Knife|Vanilla=99687107676025;Stiletto Knife|Violet=87519753219275;Stiletto Knife|Whiteout=100757791260777;Stiletto Knife|Woodland=128823555948958;T Glove|Stock=77444492724710;T Knife|Stock=108032424427684;Tec-9|Cyber Punk=97927101199545;Tec-9|Doodle=119179875218420;Tec-9|Medal.tv=129652986787950;Tec-9|Monarch=138177756309876;Tec-9|Olive Grove=108365449874623;Tec-9|Stock=103535879159128;Tec-9|Striker=136793807710225;Tec-9|Timeless=84194710883435;Tec-9|Trajectory=139338962898457;Tec-9|Vice=93271507640385;USP-S|Ajax=128789343995926;USP-S|Beyond=71432614350001;USP-S|Heated=109389222580238;USP-S|Luminex=111684888041983;USP-S|One Last Wish=93008205514117;USP-S|Racer8=109793246070540;USP-S|Sakura=130251811854841;USP-S|SpecOps=118258124480427;USP-S|Stock=108831167850928;USP-S|SuperSoaked=111928584115671;USP-S|Tekko=136544769697340;USP-S|Tora=99558048450030;USP-S|Wintergreen=71945038229944;XM1014|Abstract=97869926504409;XM1014|BloxoBlasto=105065493393333;XM1014|Earthshaker=124316020642632;XM1014|Koi=131064385117152;XM1014|Lilies=81875167939536;XM1014|Office=137653438110642;XM1014|Splatter=136361774676153;XM1014|Stock=80234588113521;Zeus x27|Astraea=108884069451564;Zeus x27|BitFyre=99110361398481;Zeus x27|Charged=113651392163996;Zeus x27|Idol=114977438354711;Zeus x27|MedScan=111727646284933;Zeus x27|Overcharge=74777043312975;Zeus x27|Stock=132815946459334;Zeus x27|Viperized=132926276874840", "([^;=]+)=(%d+)") do Icons[Key] = Id end
    local function Picture()
        if not (Preview and Selector and Stored) then return end
        local Group = Selector:GetGroup()
        local Item = Group
        if Group == "Knife" and Knife then Item = Knife:Get() end
        if Group == "Gloves" and Glove then Item = Glove:Get() end
        local Want = Stored:Get()
        local Id = nil
        if type(Item) == "string" and type(Want) == "string" and Want ~= "" then
            local Tops = Data.Patterns[Item]
            if Tops and Tops[Want] and Seed then
                local N = math.floor(tonumber(Seed:Get()) or 1)
                if N < 1 then N = 1 end
                if N > Tops[Want] then N = Tops[Want] end
                Id = Icons[Item .. "|" .. Want .. "_PATTERN_" .. N]
            end
            Id = Id or Icons[Item .. "|" .. Want]
        end
        Preview.Source = Id and ("rbxassetid://" .. Id) or nil
    end
    local function Sync(Reset)
        if State.Busy or not (Selector and Knife and List and Stored and Seed and Picker) then return end
        State.Busy = true
        local Group = Selector:GetGroup()
        if Group then Picker:Select(Group) end
        local Item = Group
        if Group == "Knife" then Item = Knife:Get() end
        if Group == "Gloves" and Glove then Item = Glove:Get() end
        Knife:SetVisible(Group == "Knife")
        if Glove then Glove:SetVisible(Group == "Gloves") end
        local Names = Data.Skins[Item] or {}
        if State.Item ~= Item then
            State.Item = Item
            List:Clear()
            for _, Name in ipairs(Names) do List:AddValue(Name) end
        end
        local Want = Stored:Get()
        if not Has(Names, Want) then
            Want = nil
            if Reset == true and not State.Loading then
                Want = Names[1]
                if Group == "Knife" and Has(Names, "Vanilla") then Want = "Vanilla" end
            end
        end
        if Want then
            List:Select(Want)
            if Stored:Get() ~= Want then Stored:Set(Want) end
        else
            List:Select(nil)
        end
        local Patterns = Data.Patterns[Item]
        local Top = Want ~= nil and Patterns ~= nil and tonumber(Patterns[Want]) or nil
        if Top then
            if Top < 1 then Top = 1 end
            Seed.MaxV = Top
            if (tonumber(Seed:Get()) or 1) > Top then Seed:Set(Top) end
        else
            Seed.MaxV = Data.SeedTop
        end
        Seed:SetVisible(Top ~= nil)
        State.Busy = false
        Picture()
    end

    Selector = Skins:ImageDropdown({
        Name = "Weapon", Flag = "skins_weapon", Default = "Knife", LockFirst = false,
        Options = Groups, Callback = Sync,
    })
    Skins.ImageDD = nil
    Skins.DropdownSectionEnabled = false
    if Skins.page then
        Skins.page.pre = {}
        Skins.page.dirty = true
    end
    local Weapons = Box(Skins, "Weapon", 0, 12, 0, 24, true)
    local Weapon = Box(Skins, "Weapon skin", 12, 12, 0, 24, true)
    Weapon:BindGroups(Selector)
    Picker = Weapons:List({
        Flag = "skins_weapon_list", Size = 400, Search = true, Bound = true,
        Callback = function(Name)
            if State.Busy or type(Name) ~= "string" then return end
            Selector:Set(Name)
        end,
    })
    Picker.NoConfig = true
    for _, Name in ipairs(Groups) do Picker:AddValue(Name) end

    local Knives = Data.Knives
    if #Knives == 0 then Knives = { "None" } end

    local Enabled = Weapon:Toggle({ Name = "Enabled", Flag = "skins_enabled" })
    Knife = Weapon:Dropdown({ Name = "Model", Flag = "skins_knife_model", Content = Knives, Default = Knives[1], Callback = function() Sync(true) end })
    Knife.NoGroup = true
    if #Data.Gloves > 0 then
        Glove = Weapon:Dropdown({ Name = "Model", Flag = "skins_glove_model", Content = Data.Gloves, Default = Data.Gloves[1], Callback = function() Sync(true) end })
        Glove.NoGroup = true
    end
    Seed = Weapon:Slider({ Name = "Seed", Flag = "skins_seed", Min = 1, Max = Data.SeedTop, Default = 1, Hidden = true, Callback = function() Picture() end })
    do
        local Narrow = Seed.Set
        Seed.Set = function(Self, Value)
            if not State.Busy then Self.MaxV = Data.SeedTop end
            return Narrow(Self, Value)
        end
    end
    Stored = Weapon:TextBox({ Flag = "skins_skin", Max = 48, Hidden = true, Callback = Sync })
    List = Weapon:List({
        Flag = "skins_paintkit", Size = 170, Search = true, Bound = true,
        Callback = function(Name)
            if State.Busy or type(Name) ~= "string" then return end
            Stored:Set(Name)
        end,
    })
    local Status = Weapon:Label({ Message = "" })
    Preview = Weapon:Label({ Message = "" })
    Preview.h = 150
    Preview.draw = function(Self, X, Y, Wd)
        local In = Library.Internal
        local D, Z, LW = In and In.D, In and In.Scale, In and In.W
        if not (D and Z) then return end
        local Size = (LW and LW.cw) and LW.cw(Wd) or Z(150)
        Self.h = math.floor(Size * 1000 / Z(1000) + 0.5)
        local Px = X + Z(20)
        local Src = Self.Source
        D.rect(Px, Y, Size, Size, 0x0C0C0C)
        D.rect(Px + 1, Y + 1, Size - 2, Size - 2, 0x191919)
        if Src and D.image("bsskin_preview", Src, Px + 1, Y + 1, Size - 2, Size - 2) then return end
        if Src then D.text(Px + 8, Y + 8, "loading image..", 0x969696) end
    end
    Sync()

    Shared.Skins = {
        Data = Data, Selector = Selector, Picker = Picker, Sync = Sync, Knife = Knife, Glove = Glove,
        Enabled = Enabled, Seed = Seed, Skin = Stored, List = List,
        Status = Status,
        Hold = function(On) State.Loading = On == true end,
        Reload = function()
            local Group = Selector:GetGroup()
            if not Group then return end
            Selector.lastGroup = nil
            Selector:Select(Group)
            Sync()
        end,
    }
end

do
    local Presets = Box(Misc, "Presets", 0, 12, 0, 24)
    local function Apply(Config)
        local Skin = Shared.Skins
        if Skin then Skin.Hold(true) end
        local Ran, Done = pcall(Library.LoadConfig, Library, Config)
        if Skin then
            Skin.Hold(false)
            pcall(Skin.Reload)
        end
        return Ran and Done
    end
    if Presets.ConfigPanel then
        Presets:ConfigPanel({ Flag = "config", Apply = Apply })
    else
        Presets:Label({ Message = "Update gamesense_lib for presets" })
    end
end

Library:Init()

local function EspCore(E)
    local mr, up, sub, match, abs = memory_read, string.unpack, string.sub, string.match, math.abs
    local LO, HI, TWO32 = 0x10000, 0x7FFFFFFFFFFF, 4294967296
    local T = {}
    local Off = { ready = false }
    E.Off = Off

    local function ptr(a)
        local p = mr("uintptr", a)
        if p and p > LO and p < HI then return p end
        return nil
    end

    local function str(a)
        local b = mr("buffer", a, 32)
        if type(b) ~= "string" or #b < 32 then return nil end
        local size, sh, cap, ch = up("<I4I4I4I4", b, 17)
        if sh ~= 0 or ch ~= 0 or size > 4096 or cap < size then return nil end
        if size == 0 then return "" end
        if cap < 16 then return sub(b, 1, size) end
        local lo, hi = up("<I4I4", b, 1)
        local p = lo + hi * TWO32
        if p <= LO or p >= HI then return nil end
        local d = mr("buffer", p, size)
        if type(d) ~= "string" or #d < size then return nil end
        return d
    end

    local function vec(a)
        local b = mr("buffer", a, 12)
        if type(b) ~= "string" or #b < 12 then return nil end
        local x, y, z = up("<fff", b)
        if x ~= x or y ~= y or z ~= z then return nil end
        if x > 1e5 or x < -1e5 or y > 1e5 or y < -1e5 or z > 1e5 or z < -1e5 then return nil end
        return x, y, z
    end

    local function walk(addr)
        local h = { map = {}, stale = false, at = os.clock(), ok = false }
        local cm = addr and ptr(addr + (Off.fattr or 0x38))
        if not cm then return h end
        local first, last = ptr(cm), ptr(cm + 8)
        if not first or not last or last <= first then return h end
        local count = math.floor((last - first) / 16)
        if count > 16 then count = 16 end
        for i = 0, count - 1 do
            local payload = ptr(first + i * 16)
            local hb = payload and mr("buffer", payload, 48)
            local tries = {}
            if type(hb) == "string" and #hb >= 48 then
                local w0 = up("<I4", hb, 1)
                if w0 == 0 then
                    local lo, hi = up("<I4I4", hb, 9)
                    tries[1] = { up("<I4", hb, 17), lo + hi * TWO32, 8 }
                else
                    local n = up("<I4", hb, 9)
                    for _, at in ipairs({ 41 }) do
                        local lo, hi = up("<I4I4", hb, at)
                        tries[#tries + 1] = { n, lo + hi * TWO32, at - 1 }
                    end
                end
            end
            for _, tr in ipairs(tries) do
                local n, recs = tr[1], tr[2]
                if n >= 1 and n < 1024 and recs > LO and recs < HI then
                    local key = ptr(recs)
                    local name = key and str(key)
                    if name and match(name, "^[%a_][%w_]*$") then
                        local rb = mr("buffer", recs, n * 0x58)
                        if type(rb) == "string" and #rb >= n * 0x58 then
                            local map = h.map
                            for k = 0, n - 1 do
                                local o = k * 0x58
                                local klo, khi, tlo, thi = up("<I4I4I4I4", rb, o + 1)
                                local kp = klo + khi * TWO32
                                if kp > LO and kp < HI then
                                    local nm = str(kp)
                                    if nm then map[nm] = { rec = recs + o, key = kp, ty = tlo + thi * TWO32 } end
                                end
                            end
                            h.cm, h.first, h.cell, h.payload, h.recs, h.recsAt = cm, first, first + i * 16, payload, recs, tr[3]
                            h.ok = true
                            return h
                        end
                    end
                end
            end
        end
        return h
    end

    local function get(h, name)
        if not h then return nil end
        local en = h.map[name]
        if not en then return nil end
        local rec = en.rec
        if mr("uintptr", rec) ~= en.key then
            h.stale = true
            return nil
        end
        local ty = en.ty
        if ty == T.num then return mr("double", rec + 0x18) end
        if ty == T.str then return str(rec + 0x18) end
        if ty == T.bool then return mr("byte", rec + 0x18) ~= 0 end
        return nil
    end

    local function moved(h)
        if not h or not h.ok or not h.cm then return false end
        if mr("uintptr", h.cm) ~= h.first then return true end
        if mr("uintptr", h.cell) ~= h.payload then return true end
        return mr("uintptr", h.payload + (h.recsAt or 40)) ~= h.recs
    end

    local function attr(inst, name)
        local ok, value = pcall(function() return inst:GetAttribute(name) end)
        if ok then return value end
        return nil
    end

    local function learn(inst)
        local h = walk(inst.Address)
        if not h.ok then return false, "no attribute records" end
        local function pick(names)
            for _, n in ipairs(names) do
                local en = h.map[n]
                if en then return en.ty, n end
            end
            return nil
        end
        local tn, nn = pick({ "Health", "Money", "Kills", "Ping" })
        local ts, sn = pick({ "Team", "Armor", "CurrentEquipped" })
        local tb, bn = pick({ "Dead", "IsSpectating", "HasDefuseKit" })
        if not tn or not ts or not tb or tn == ts or tn == tb or ts == tb then return false, "types not found" end
        T.num, T.str, T.bool = tn, ts, tb
        local checked = 0
        for _, n in ipairs({ nn, sn, bn, "Money", "Health", "Team", "Dead" }) do
            local want = attr(inst, n)
            if want ~= nil then
                local got = get(h, n)
                local same = want == got
                if type(want) == "number" and type(got) == "number" then same = abs(want - got) < 1e-6 end
                if not same then
                    T.num, T.str, T.bool = nil, nil, nil
                    return false, "mismatch on " .. n
                end
                checked = checked + 1
            end
        end
        if checked < 3 then
            T.num, T.str, T.bool = nil, nil, nil
            return false, "too few values"
        end
        return true
    end

    local Feed = { done = false, busy = false }
    local function feed()
        while Feed.busy do task.wait(0.05) end
        if Feed.done then return Feed.ok, Feed.why end
        Feed.busy = true
        local ok, text = pcall(function() return httpget("https://akumaoffsets.pages.dev/latest/Offsets.hpp") end)
        Feed.busy = false
        if not ok or type(text) ~= "string" or #text < 1000 then return false, "the offset feed could not be fetched" end
        local missing
        local function grab(ns, field)
            local block = match(text, "namespace " .. ns .. "%s*{(.-)}")
            local hex = block and match(block, "[^%w_]" .. field .. "%s*=%s*0x(%x+)")
            local value = hex and tonumber(hex, 16)
            if not value and not missing then missing = ns .. "::" .. field end
            return value
        end
        Off.fprim = grab("BasePart", "Primitive")
        Off.fpos = grab("Primitive", "Position")
        Off.fparent = grab("Instance", "Parent")
        Off.fatt = grab("Attachment", "Position")
        Off.fsound = grab("Sound", "SoundId")
        Off.fsize = grab("Primitive", "Size")
        Off.fkids = grab("Instance", "ChildrenStart")
        Off.ftrans = grab("BasePart", "Transparency")
        local keep = missing
        Off.fname = grab("Instance", "NameContainer")
        Off.fattr = grab("Instance", "AttributeContainer")
        Off.fcolormap = grab("SurfaceAppearance", "ColorMap")
        Off.fcolor = grab("BasePart", "Color3")
        Off.fchar = grab("Player", "ModelInstance")
        missing = keep
        Off.fetched = true
        Feed.done = true
        if missing then
            Feed.ok, Feed.why = false, "the offset feed has no " .. missing
            return Feed.ok, Feed.why
        end
        local okv, ver = pcall(getrbxversion)
        Off.version = okv and type(ver) == "string" and #ver > 4 and string.find(text, ver, 1, true) ~= nil
        Feed.ok = true
        return true
    end

    local function validate(root, modelAddr)
        local okp, pos = pcall(function() return root.Position end)
        local oka, ra = pcall(function() return root.Address end)
        if not okp or not oka or not pos or not ra then return false end
        local p = ptr(ra + Off.fprim)
        local x, y, z
        if p then x, y, z = vec(p + Off.fpos) end
        local parent = mr("uintptr", modelAddr + Off.fparent)
        local wrong
        if not x or abs(x - pos.X) >= 0.05 or abs(y - pos.Y) >= 0.05 or abs(z - pos.Z) >= 0.05 then
            wrong = "position"
        elseif not parent or (parent ~= E.charsAddr and parent ~= E.culledAddr) then
            wrong = "parent"
        end
        if wrong then
            Off.bad = (Off.bad or 0) + 1
            if Off.bad >= 20 then E.fail("the " .. wrong .. " offset does not match this Roblox version") end
            return false
        end
        Off.prim, Off.pos, Off.parent, Off.ready = Off.fprim, Off.fpos, Off.fparent, true
        return true
    end

    local Seen = {}
    function E.report(err)
        local text = tostring(err)
        local now = os.clock()
        if now - (Seen[text] or -10) < 10 then return end
        Seen[text] = now
        warn("Blox Strike ESP: " .. text)
    end

    E.ptr, E.str, E.vec, E.walk, E.get, E.attr, E.moved = ptr, str, vec, walk, get, attr, moved
    E.learn, E.feed, E.validate = learn, feed, validate
end

local function EspWorld(E)
    local mr, clock, floor, match, find = memory_read, os.clock, math.floor, string.match, string.find
    local ptr, vec, walk, get, Off = E.ptr, E.vec, E.walk, E.get, E.Off
    local Service = { Players = game:GetService("Players"), Storage = game:GetService("ReplicatedStorage") }
    local LP = Service.Players.LocalPlayer
    local W = { stateAt = 0 }
    local ents, skip, list, pending = {}, {}, {}, {}
    local State = { tick = 0, cursor = 0 }
    E.W, E.list, E.pending, E.LP = W, list, pending, LP
    local moved = E.moved
    local Death = { zones = {} }
    E.Death = Death
    local bind
    local TNAME, CTNAME = "Terrorists", "Counter-Terrorists"
    local PARTS = {
        "HumanoidRootPart", "Head", "UpperTorso", "LowerTorso", "LeftUpperArm", "LeftLowerArm", "LeftHand",
        "RightUpperArm", "RightLowerArm", "RightHand", "LeftUpperLeg", "LeftLowerLeg", "LeftFoot",
        "RightUpperLeg", "RightLowerLeg", "RightFoot",
    }
    local PIDX = {}
    for Index, Name in ipairs(PARTS) do PIDX[Name] = Index end
    local COLOR = {
        white = Color3.fromRGB(255, 255, 255), bot = Color3.fromRGB(190, 190, 190), kit = Color3.fromRGB(120, 190, 255),
        bomb = Color3.fromRGB(255, 70, 70), zoom = Color3.fromRGB(110, 200, 255), blind = Color3.fromRGB(255, 220, 90),
        act = Color3.fromRGB(255, 120, 60),
    }
    local maxRounds = {}

    local function kidsOf(inst) return inst:GetChildren() end
    local function childOf(inst, name) return inst:FindFirstChild(name) end
    local function find1(inst, name)
        if not inst then return nil end
        local ok, child = pcall(childOf, inst, name)
        if ok then return child end
        return nil
    end

    local function rootPos(ent)
        local p = ent.prim[1]
        if not p then return nil end
        return vec(p + Off.pos)
    end

    local function sample(ent, now, src)
        local x, y, z = rootPos(ent)
        if x and y > -500 then
            ent.lx, ent.ly, ent.lz = x, y, z
            ent.fx, ent.fy, ent.fz = x, y, z
            ent.seenAt, ent.from, ent.hasPos = now, src, true
        else
            ent.hasPos = false
            ent.from = "spawn"
        end
    end

    local function reset(ent, now)
        ent.everLive = false
        ent.resetAt = now
        if ent.hidden then sample(ent, now, "spawn") end
    end

    local function track(ent, now)
        local hidden
        local p = mr("uintptr", ent.addr + Off.parent)
        if p == E.culledAddr then
            hidden = true
        elseif p == E.charsAddr then
            hidden = false
        else
            ent.gone = true
            return
        end
        if hidden then
            if ent.hidden ~= true then
                ent.hidden = true
                sample(ent, now, ent.everLive and not ent.dead and "seen" or "spawn")
            end
        else
            ent.hidden = false
            ent.everLive = true
        end
    end

    local function handleVal(ent, key, addr, name)
        local h = ent[key]
        if not h then return nil end
        local x = get(h, name)
        if x == nil and h.stale and addr and clock() - h.at > 0.2 then
            h = walk(addr)
            ent[key] = h
            x = get(h, name)
        end
        return x
    end
    local function val(ent, name)
        local x
        if ent.isBot then
            x = handleVal(ent, "ma", ent.addr, name)
            if x == nil then x = handleVal(ent, "sa", ent.srcAddr, name) end
        else
            x = handleVal(ent, "sa", ent.srcAddr, name)
            if x == nil then x = handleVal(ent, "ma", ent.addr, name) end
        end
        return x
    end
    local function shaky(ent)
        local a, b = ent.sa, ent.ma
        if a == nil or b == nil then return true end
        return a.stale or b.stale or not a.ok or not b.ok
    end

    local function deathZone(x, y, z, now, name, seenAt)
        if not x then return end
        local zones = Death.zones
        if #zones >= 12 then table.remove(zones, 1) end
        local zone = { at = now, x = x, y = y, z = z, name = name, seenAt = seenAt }
        zones[#zones + 1] = zone
        if E.undoSound then E.undoSound(zone, now) end
    end

    local function died(ent, now)
        if ent.hidden then
            if ent.hasPos then
                deathZone(ent.lx, ent.ly, ent.lz, now, ent.name, ent.seenAt)
            else
                deathZone(ent.fx, ent.fy, ent.fz, now, ent.name, nil)
            end
        else
            deathZone(ent.vx, ent.vy, ent.vz, now, ent.name, nil)
        end
    end

    local function life(ent, now)
        local sh, sd = handleVal(ent, "sa", ent.srcAddr, "Health"), handleVal(ent, "sa", ent.srcAddr, "Dead")
        local mh, md = handleVal(ent, "ma", ent.addr, "Health"), handleVal(ent, "ma", ent.addr, "Dead")
        if type(sh) ~= "number" then sh = nil end
        if type(mh) ~= "number" then mh = nil end
        local hp
        if ent.isBot then hp = mh or sh else hp = sh or mh end
        if sh == nil and sd == nil and mh == nil and md == nil then return hp, ent.dead end
        local srcDead = sd == true or (sh ~= nil and sh <= 0)
        local modelDead = md == true or (mh ~= nil and mh <= 0)
        if srcDead == modelDead then return hp, srcDead end
        if modelDead then
            if sh == nil and sd == nil then return hp, true end
            if ent.hidden then
                local sg, mg = get(ent.sa, "CharacterGeneration"), get(ent.ma, "CharacterGeneration")
                if type(sg) == "number" and type(mg) == "number" and sg ~= mg then return sh or hp, false end
            end
            return hp, true
        end
        if mh == nil and md == nil then return hp, true end
        if ent.isBot then
            local cid = get(ent.ma, "CombatantId")
            if cid == nil then cid = get(ent.ma, "ActorId") end
            if type(cid) == "number" and ent.cid ~= nil and cid ~= ent.cid then
                if now - ent.bindAt > 0.3 then bind(ent, now) end
                return hp, false
            end
        end
        return sh or hp, true
    end

    local function fast(ent, now)
        if ent.hidden and not ent.dead and not ent.gone then
            local sa, ma = ent.sa, ent.ma
            if sa and now - sa.at > 0.2 and moved(sa) then ent.sa = walk(ent.srcAddr) end
            if ma and now - ma.at > 0.2 and moved(ma) then ent.ma = walk(ent.addr) end
        end
        local hp, isDead = life(ent, now)
        local mx = val(ent, "MaxHealth")
        local gen = val(ent, "CharacterGeneration")
        ent.hp = hp
        ent.maxhp = (type(mx) == "number" and mx > 0) and mx or 100
        if isDead ~= ent.dead then
            if isDead and ent.ready then died(ent, now) end
            ent.dead = isDead
            reset(ent, now)
        end
        if not isDead and not ent.hidden and not ent.gone then
            local x, y, z = rootPos(ent)
            if x then ent.vx, ent.vy, ent.vz = x, y, z end
        end
        if gen ~= nil and gen ~= ent.gen then
            if ent.gen ~= nil then
                reset(ent, now)
                if ent.ready and not ent.queued then
                    ent.stage = 0
                    ent.queued = true
                    pending[#pending + 1] = ent
                end
            end
            ent.gen = gen
        end
        if ent.hidden and not ent.dead then
            local x, y, z = rootPos(ent)
            if x then
                local moved = not ent.hasPos
                if not moved and ent.fx then
                    local dx, dy, dz = x - ent.fx, y - ent.fy, z - ent.fz
                    moved = dx * dx + dy * dy + dz * dz > 0.25
                end
                if moved and (ent.fx == nil or x ~= ent.fx or y ~= ent.fy or z ~= ent.fz) then
                    if y > -500 then
                        local fresh = ent.everLive and now - (ent.resetAt or 0) > 3 and now - W.stateAt > 3
                        ent.fx, ent.fy, ent.fz = x, y, z
                        ent.lx, ent.ly, ent.lz = x, y, z
                        ent.seenAt, ent.hasPos = now, true
                        ent.from = fresh and "seen" or "spawn"
                    else
                        ent.fx, ent.fy, ent.fz = x, y, z
                        ent.hasPos = false
                        ent.from = "spawn"
                    end
                end
            end
        end
    end

    local function slow(ent, now)
        local team = val(ent, "Team")
        if team == nil then team = val(ent, "team") end
        if team == nil then
            local cn = val(ent, "CharacterName")
            if cn ~= nil and cn == W.tchar then team = TNAME elseif cn ~= nil and cn == W.ctchar then team = CTNAME end
        end
        if team == nil and ent.team ~= nil and shaky(ent) then team = ent.team end
        ent.team = team
        local known = team == TNAME or team == CTNAME
        local my = W.myTeam
        if ent.isSelf then
            ent.enemy = false
        elseif W.mode == "Deathmatch" then
            ent.enemy = true
        elseif not known then
            ent.enemy = false
        elseif my == TNAME or my == CTNAME then
            ent.enemy = team ~= my
        else
            ent.enemy = true
        end

        local ft, fc, n = ent.ft, ent.fc, 0
        local armor = val(ent, "Armor")
        if type(armor) == "string" and armor ~= "" then
            local ah = tonumber(match(armor, "\"Health\":(%d+)")) or 0
            local kind = match(armor, "\"Type\":\"([^\"]*)\"") or ""
            if ah > 0 then
                n = n + 1
                ft[n], fc[n] = find(kind, "Helmet", 1, true) and "HK" or "K", COLOR.white
            end
        end
        if ent.isBot then
            n = n + 1
            ft[n], fc[n] = "BOT", COLOR.bot
        end
        local equipped = val(ent, "CurrentEquipped")
        local weapon, rounds, capacity
        if type(equipped) == "string" and equipped ~= "" then
            weapon = match(equipped, "\"Name\":\"([^\"]*)\"")
            rounds = tonumber(match(equipped, "\"Rounds\":(%d+)"))
            capacity = tonumber(match(equipped, "\"Capacity\":(%d+)"))
        end
        if ent.isBot and not ent.dead then
            local wn = val(ent, "WeaponName")
            if type(wn) == "string" and wn ~= "" and weapon == nil then weapon = wn end
        end
        if weapon == "" or ent.dead then weapon = nil end
        ent.weapon = weapon
        if weapon and rounds then
            local top = maxRounds[weapon]
            if not top or rounds > top then
                top = rounds
                maxRounds[weapon] = top
            end
            ent.ammoFrac = top > 0 and rounds / top or 0
            if rounds ~= ent.rounds or capacity ~= ent.capacity then
                ent.ammoText = capacity and (rounds .. "/" .. capacity) or tostring(rounds)
            end
        else
            ent.ammoFrac, ent.ammoText = nil, nil
        end
        ent.rounds, ent.capacity = rounds, capacity
        if weapon and rounds then
            if ent.heldW ~= weapon then
                ent.prevW, ent.prevR, ent.prevC, ent.prevAt = ent.heldW, ent.heldR, ent.heldC, now
            end
            ent.heldW, ent.heldR, ent.heldC, ent.heldAt = weapon, rounds, capacity, now
        end
        local money = val(ent, "Money")
        if type(money) == "number" then
            if money ~= ent.money then ent.moneyText = "$" .. floor(money + 0.5) end
        else
            ent.moneyText = nil
        end
        ent.money = money
        if val(ent, "HasDefuseKit") == true then
            n = n + 1
            ft[n], fc[n] = "KIT", COLOR.kit
        end
        local slot5 = val(ent, "Slot5")
        if weapon == "C4" or (type(slot5) == "string" and find(slot5, "\"Weapon\":\"C4\"", 1, true)) then
            n = n + 1
            ft[n], fc[n] = "C4", COLOR.bomb
        end
        local scope = val(ent, "ScopeIncrement")
        if type(scope) == "number" and scope > 0 then
            n = n + 1
            ft[n], fc[n] = "ZOOM", COLOR.zoom
        end
        local flashed = val(ent, "FlashedUntil")
        if type(flashed) == "number" and flashed > os.time() then
            n = n + 1
            ft[n], fc[n] = "BLIND", COLOR.blind
        end
        local action = val(ent, "ObjectiveAction")
        if type(action) ~= "string" then action = "" end
        if val(ent, "IsDefusingBomb") == true or find(action, "Defus", 1, true) then
            n = n + 1
            ft[n], fc[n] = "DEFUSE", COLOR.act
        elseif val(ent, "IsPlantingBomb") == true or find(action, "Plant", 1, true) then
            n = n + 1
            ft[n], fc[n] = "PLANT", COLOR.act
        end
        if n > 6 then n = 6 end
        ent.fn = n
    end

    function bind(ent, now)
        ent.bindAt = now
        local src
        if ent.isSelf then
            src = LP
        elseif not ent.isBot then
            src = find1(Service.Players, ent.name)
            if not src and get(ent.ma, "Bot") == true then ent.isBot = true end
        end
        if ent.isBot then
            local cid = get(ent.ma, "CombatantId")
            if cid == nil then cid = get(ent.ma, "ActorId") end
            if type(cid) == "number" then ent.cid = cid end
            if ent.cid then src = find1(E.combatants, string.format("%d", ent.cid)) end
        end
        if not src then
            ent.srcAddr, ent.sa = nil, nil
            if not ent.isBot or E.combatants then
                ent.lostN = (ent.lostN or 0) + 1
                if ent.lostN == 2 then ent.lost = true end
            end
            return
        end
        ent.lostN, ent.lost = 0, false
        local ok, a = pcall(function() return src.Address end)
        if not ok or not a then return end
        if a ~= ent.srcAddr then
            ent.srcAddr = a
            ent.sa = walk(a)
        end
    end

    local function drop(a, ent)
        ents[a] = nil
        if ent.ready and not ent.dead then died(ent, clock()) end
        ent.dropped = true
        ent.ready = false
        if ent.slot then
            E.freeSlot(ent.slot)
            ent.slot = nil
        end
        for i = #list, 1, -1 do
            if list[i] == ent then table.remove(list, i) end
        end
    end

    local function folders()
        local chars = find1(workspace, "Characters")
        local culled = find1(Service.Storage, "_PVS_CulledCharacters")
        E.chars, E.culled = chars, culled
        E.charsAddr = chars and chars.Address or nil
        E.culledAddr = culled and culled.Address or nil
        E.combatants = find1(Service.Storage, "Combatants")
        local cam = workspace.CurrentCamera
        E.cam = cam
        if cam then
            local size = cam.ViewportSize
            if size and size.X > 100 then E.vw, E.vh = size.X, size.Y end
        end
    end

    local function roster(now)
        State.tick = State.tick + 1
        local tick = State.tick
        for index = 1, 2 do
            local folder = index == 1 and E.chars or E.culled
            local ok, kids = false, nil
            if folder then ok, kids = pcall(kidsOf, folder) end
            if ok and type(kids) == "table" then
                for i = 1, #kids do
                    local child = kids[i]
                    local a = child.Address
                    if a then
                        local ent = ents[a]
                        if ent then
                            ent.tick = tick
                            ent.gone = false
                        elseif skip[a] then
                            skip[a] = tick
                        elseif child.ClassName == "Model" then
                            ent = {
                                model = child, addr = a, stage = 0, prim = {}, ft = {}, fc = {}, fn = 0,
                                tick = tick, resetAt = now, tries = 0, bindAt = 0, queued = true,
                                dead = false, maxhp = 100,
                            }
                            ents[a] = ent
                            pending[#pending + 1] = ent
                        else
                            skip[a] = tick
                        end
                    end
                end
            end
        end
        for a, ent in pairs(ents) do
            if ent.tick ~= tick then drop(a, ent) end
        end
        for a, seen in pairs(skip) do
            if seen ~= tick then skip[a] = nil end
        end
    end

    local function resolve(now)
        local ent = pending[1]
        if ent.dropped then
            table.remove(pending, 1)
            return false
        end
        if ent.retryAt and now < ent.retryAt then
            table.remove(pending, 1)
            pending[#pending + 1] = ent
            return false
        end
        local stage = ent.stage
        if stage == 0 then
            local model = ent.model
            if not ent.name then
                ent.name = model.Name
                ent.isSelf = ent.name == LP.Name
            end
            ent.kids, ent.ki, ent.parts, ent.found, ent.newRoot = kidsOf(model), 1, {}, 0, nil
            ent.stage = 1
        elseif stage == 1 then
            local kids, parts = ent.kids, ent.parts
            local i, count = ent.ki, #kids
            local limit = clock() + 0.0006
            while i <= count and ent.found < 16 do
                local child = kids[i]
                local index = PIDX[child.Name]
                if index and not parts[index] then
                    parts[index] = child.Address
                    ent.found = ent.found + 1
                    if index == 1 then ent.newRoot = child end
                end
                i = i + 1
                if clock() > limit then break end
            end
            ent.ki = i
            if i > count or ent.found >= 16 then
                local root = ent.newRoot
                ent.kids, ent.newRoot = nil, nil
                if not root then
                    ent.tries = ent.tries + 1
                    ent.retryAt = now + (ent.tries > 20 and 5 or 0.3)
                    ent.stage = 0
                    return true
                end
                if not Off.ready and not E.validate(root, ent.addr) then
                    ent.retryAt = now + 0.3
                    ent.stage = 0
                    return true
                end
                local prim = {}
                for k = 1, 16 do
                    local pa = parts[k]
                    prim[k] = pa and ptr(pa + Off.prim) or nil
                end
                ent.prim = prim
                ent.parts = nil
                ent.bad = 0
                ent.stage = ent.ready and 6 or 2
            end
        elseif stage == 2 then
            ent.ma = walk(ent.addr)
            ent.isBot = get(ent.ma, "Bot") == true
            ent.cid = ent.isBot and get(ent.ma, "CombatantId") or nil
            if ent.isBot and ent.cid == nil then ent.cid = get(ent.ma, "ActorId") end
            ent.stage = 3
        elseif stage == 3 then
            bind(ent, now)
            ent.stage = 4
        elseif stage == 4 then
            if not ent.slot then ent.slot = E.takeSlot() end
            if E.buildSlot(ent.slot) then ent.stage = 5 end
        elseif stage == 5 then
            fast(ent, now)
            slow(ent, now)
            track(ent, now)
            ent.ready = true
            list[#list + 1] = ent
            ent.stage = 6
        end
        if ent.stage == 6 then
            ent.queued = false
            table.remove(pending, 1)
        end
        return true
    end

    local function world(now)
        local h = W.lp
        if not h or h.stale or now - h.at > 5 then
            W.lp = walk(LP.Address)
        elseif not W.ws or W.ws.stale or now - W.ws.at > 10 then
            W.ws = walk(workspace.Address)
        end
        local team = get(W.lp, "Team")
        if team == nil then team = get(W.lp, "team") end
        if team ~= nil or (W.lp.ok and not W.lp.stale) then W.myTeam = team end
        local gs, mode = get(W.ws, "GameState"), get(W.ws, "Gamemode")
        W.tchar, W.ctchar = get(W.ws, "TCharacter"), get(W.ws, "CTCharacter")
        if gs == nil then gs = W.state end
        if mode == nil then mode = W.mode end
        W.mode = mode
        if gs ~= W.state then
            W.state = gs
            W.stateAt = now
            for i = 1, #list do reset(list[i], now) end
        end
    end

    local function slot(now)
        State.cursor = State.cursor + 1
        if State.cursor > #list then State.cursor = 0 end
        if State.cursor == 0 then
            world(now)
            return
        end
        local ent = list[State.cursor]
        if not ent or not ent.ready then return end
        if now - ent.bindAt > 2 then
            bind(ent, now)
        else
            local key, h, addr = "ma", ent.ma, ent.addr
            local sa = ent.sa
            if sa and (sa.stale or not h or (not h.stale and sa.at < h.at)) then key, h, addr = "sa", sa, ent.srcAddr end
            if ent.srcAddr and not sa then
                ent.sa = walk(ent.srcAddr)
            elseif not h or h.stale or not h.ok or now - h.at > 1.5 then
                ent[key] = walk(addr)
            end
        end
        slow(ent, now)
    end

    local function quick(now)
        for i = 1, #list do
            local ent = list[i]
            if ent.ready then
                track(ent, now)
                fast(ent, now)
                if not ent.hidden and not ent.gone and (ent.bad or 0) > 30 and not ent.queued then
                    ent.stage = 0
                    ent.queued = true
                    pending[#pending + 1] = ent
                end
            end
        end
    end

    E.rootPos, E.track, E.roster, E.resolve, E.slot, E.quick, E.find1 = rootPos, track, roster, resolve, slot, quick, find1
    E.world, E.folders, E.deathZone = world, folders, deathZone
end

local function EspSound(E)
    local sqrt, log, min, sub = math.sqrt, math.log, math.min, string.sub
    local vec, str, Off, rootPos, list = E.vec, E.str, E.Off, E.rootPos, E.list
    local S = { on = false, voices = {}, byAddr = {}, kind = {}, known = 0, good = 0, scanAt = -10, pass = 0, i = 1 }
    local NOT_PLAYER = {
        Interface = true, Store = true, Miscellaneous = true, Terrorists = true, ["Counter-Terrorists"] = true,
        ["Main Menu"] = true, Deathmatch = true, Cutout = true, Finishers = true, Tutorial = true, Grenade = true,
        BreakableDoor = true, Bullet = true, Round = true, ArmsDealer = true, Hostage = true, Survival = true,
        ZombieSurvival = true, C4 = true, Flashbang = true, Molotov = true, Incendiary = true,
    }
    local roots = { n = 0 }

    local function soundKind(top, second)
        if top == "FloorSounds" then return "step" end
        if top == "Character" then
            if second == "Fall Damage" then return "step" end
            if second == "Character Death Grunt" then return "death" end
            return nil
        end
        if not top or NOT_PLAYER[top] or string.find(top, "Grenade", 1, true) then return nil end
        if second == "Shoot" then return "shot" end
        return "gear"
    end

    local function catalogue()
        if not Off.version then return end
        local root = E.find1(game:GetService("ReplicatedStorage"), "Sounds")
        if not root then return end
        local stack = { { root, nil, nil, 0 } }
        local budget = 0
        while #stack > 0 and E.alive do
            local node = table.remove(stack)
            local kids = node[1]:GetChildren()
            local depth = node[4]
            for i = 1, #kids do
                local child = kids[i]
                local name, class = child.Name, child.ClassName
                local top, second = node[2], node[3]
                if depth == 0 then top = name elseif depth == 1 then second = name end
                if class == "Sound" then
                    local id = str(child.Address + Off.fsound)
                    if id and id ~= "" then
                        if S.kind[id] ~= "death" then S.kind[id] = soundKind(top, second) or false end
                        S.known = S.known + 1
                        if sub(id, 1, 13) == "rbxassetid://" then S.good = S.good + 1 end
                    end
                elseif depth < 6 then
                    stack[#stack + 1] = { child, top, second, depth + 1 }
                end
                budget = budget + 1
                if budget >= 8 then
                    budget = 0
                    task.wait(0.03)
                    if not E.alive then return end
                end
            end
        end
        S.on = S.good > 0 and S.good >= S.known * 0.9
    end

    local DEATH_R2, DEATH_T, UNDO_T = 25, 2.5, 1.2

    function E.undoSound(zone, now)
        for i = 1, #list do
            local ent = list[i]
            local at = ent.sAt
            if at and now - at < UNDO_T and ent.seenAt == at and ent.hidden and ent.uAt and ent.name ~= zone.name then
                local dx, dy, dz = ent.lx - zone.x, ent.ly - zone.y, ent.lz - zone.z
                if dx * dx + dy * dy + dz * dz < DEATH_R2 then
                    ent.lx, ent.ly, ent.lz = ent.ux, ent.uy, ent.uz
                    ent.seenAt, ent.from = ent.uSeen, ent.uFrom
                    ent.sAt = nil
                end
            end
        end
    end

    local function onSound(px, py, pz, kind, now)
        if kind == "death" then
            E.deathZone(px, py, pz, now, nil, nil)
            return
        end
        if roots.at ~= now then
            roots.at = now
            local n = 0
            local low = 1e9
            for i = 1, #list do
                local ent = list[i]
                if ent.ready and not ent.hidden and not ent.gone and not ent.dead then
                    local x, y, z = rootPos(ent)
                    if x then
                        roots[n + 1], roots[n + 2], roots[n + 3] = x, y, z
                        n = n + 3
                        if y < low then low = y end
                    end
                elseif ent.ready and ent.hidden and ent.hasPos and ent.fy and ent.fy < low then
                    low = ent.fy
                end
            end
            roots.n = n
            roots.low = low
        end
        if py < roots.low - 25 then return end
        for i = 1, roots.n, 3 do
            local dx, dz = px - roots[i], pz - roots[i + 2]
            local dy = py - roots[i + 1]
            if dx * dx + dz * dz < 16 and dy < 7 and dy > -7 then return end
        end
        local zones = E.Death.zones
        local ghost, ghostScore
        for i = #zones, 1, -1 do
            local zone = zones[i]
            if now - zone.at > DEATH_T then
                table.remove(zones, i)
            else
                local dx, dy, dz = px - zone.x, py - zone.y, pz - zone.z
                local d2 = dx * dx + dy * dy + dz * dz
                if d2 < DEATH_R2 then return end
                if zone.seenAt then
                    local age = now - zone.seenAt
                    local d = sqrt(d2)
                    if d <= min(6 + 24 * age, 150) then
                        local spread = 4 + 10 * age
                        local score = 2 * log(spread) + d2 / (2 * spread * spread)
                        if not ghost or score < ghostScore then ghost, ghostScore = zone, score end
                    end
                end
            end
        end
        local best, bestScore
        for i = 1, #list do
            local ent = list[i]
            if ent.ready and ent.hidden and ent.hasPos and not ent.dead and not ent.isSelf and not ent.lost then
                local age = now - ent.seenAt
                local dx, dy, dz = px - ent.lx, py - ent.ly, pz - ent.lz
                local d = sqrt(dx * dx + dy * dy + dz * dz)
                if d <= min(6 + 24 * age, 150) then
                    local spread = 4 + 10 * age
                    local score = 2 * log(spread) + d * d / (2 * spread * spread)
                    if not best or score < bestScore then best, bestScore = ent, score end
                end
            end
        end
        if ghost and (not best or ghostScore < bestScore) then return end
        if best then
            if now - (best.uAt or -10) > UNDO_T then
                best.ux, best.uy, best.uz = best.lx, best.ly, best.lz
                best.uSeen, best.uFrom, best.uAt = best.seenAt, best.from, now
            end
            best.sAt = now
            best.lx, best.ly, best.lz = px, py, pz
            best.seenAt, best.from = now, kind
        end
    end

    local function poll(now)
        if not S.on then return end
        local voices = S.voices
        local ao = Off.fatt
        for i = 1, #voices do
            local v = voices[i]
            local x, y, z = vec(v.att + ao)
            if x then
                local lx = v.x
                if lx then
                    local dx, dy, dz = x - lx, y - v.y, z - v.z
                    if dx * dx + dy * dy + dz * dz > 0.0025 then
                        local id = v.snd and str(v.snd + Off.fsound)
                        local kind = id and S.kind[id]
                        if kind then onSound(x, y, z, kind, now) end
                    end
                end
                v.x, v.y, v.z = x, y, z
            end
        end
    end

    local function voiceStep(now)
        if not S.on then return end
        if not S.scan then
            if now - S.scanAt < 5 then return end
            S.scanAt = now
            local terrain = E.find1(workspace, "Terrain")
            if not terrain then return end
            S.scan = terrain:GetChildren()
            S.i = 1
            S.pass = S.pass + 1
            return
        end
        local kids, n = S.scan, 0
        while S.i <= #kids and n < 6 do
            local child = kids[S.i]
            S.i = S.i + 1
            local a = child.Address
            if a then
                local v = S.byAddr[a]
                if v == nil then
                    n = n + 3
                    if child.Name == "SoundVoice" then
                        local snd = child:FindFirstChild("Sound")
                        v = { att = a, snd = snd and snd.Address or nil }
                    else
                        v = { skip = true }
                    end
                    S.byAddr[a] = v
                else
                    n = n + 1
                end
                v.pass = S.pass
            end
        end
        if S.i > #kids then
            S.scan = nil
            local voices = {}
            for a, v in pairs(S.byAddr) do
                if v.pass ~= S.pass then
                    S.byAddr[a] = nil
                elseif not v.skip then
                    voices[#voices + 1] = v
                end
            end
            S.voices = voices
        end
    end

    E.catalogue, E.poll, E.voiceStep = catalogue, poll, voiceStep
end

local function EspDraw(E)
    local Cfg, Off, list = E.Cfg, E.Off, E.list
    local W2S, V3 = WorldToScreen, Vector3.new
    local floor, sqrt, clock = math.floor, math.sqrt, os.clock
    local vec, track, rootPos = E.vec, E.track, E.rootPos
    local WHITE, BLACK, GREY = Color3.fromRGB(255, 255, 255), Color3.fromRGB(0, 0, 0), Color3.fromRGB(150, 150, 150)
    local MONEY = Color3.fromRGB(150, 200, 60)
    local FONT = (Drawing.Fonts and Drawing.Fonts.UI) or 0
    local DORMANT_TIME = 20
    local BA = { 2, 3, 3, 5, 6, 3, 8, 9, 4, 11, 12, 4, 14, 15 }
    local BB = { 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16 }
    local R = {
        last = 0, frame = 0, basisFrame = -1, camAt = 0, cx = 0, cy = 0, cz = 0, fitAt = 0, fitX = {}, fitY = {},
        shown = false,
    }
    E.R = R
    local slots, free = {}, {}
    local box = { 0, 0, 0, 0 }
    local DIST, hpCache = {}, { color = nil }
    local P = { x = 0, y = 0 }
    local Draw = {}
    E.D = Draw

    local Shadows = {}
    local Z = { fix = nil, n = 200 }
    local function nextZ()
        if Z.fix then return Z.fix end
        if Z.n < 996 then Z.n = Z.n + 2 end
        return Z.n
    end
    local SHX = { -1, 1, 0, 0 }
    local SHY = { 0, 0, -1, 1 }
    local function shadowSync(d)
        local sh = d.sh
        if not sh then return end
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
    local function shadowMake(size, center, z)
        local sh = {}
        for i = 1, 4 do
            local o = Drawing.new("Text")
            o.Visible = false
            o.ZIndex = z - 1
            o.Size = size
            o.Center = center
            o.Outline = false
            o.Font = FONT
            o.Color = BLACK
            sh[i] = o
            Shadows[#Shadows + 1] = o
        end
        sh.vis = false
        return sh
    end

    local function vis(d, v)
        if d.vis ~= v then
            d.vis = v
            d.o.Visible = v
            if d.sh then shadowSync(d) end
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
    local function pos(d, x, y)
        if d.x ~= x or d.y ~= y then
            d.x, d.y = x, y
            P.x, P.y = x, y
            d.o.Position = P
            if d.shOn then shadowSync(d) end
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
            if d.text then
                local outline = a >= 0.995
                if d.ol ~= outline then
                    d.ol = outline
                    d.o.Outline = outline
                    d.shOn = not outline
                end
                if d.sh then shadowSync(d) end
            end
        end
    end
    local function txt(d, s)
        if d.s ~= s then
            d.s = s
            d.o.Text = s
            if d.shOn then shadowSync(d) end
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

    local function square(filled, color)
        local o = Drawing.new("Square")
        o.Visible = false
        o.ZIndex = nextZ()
        o.Filled = filled
        o.Thickness = 1
        o.Color = color
        return { o = o, vis = false, c = color }
    end
    local function text(size, center)
        local z = nextZ()
        local sh = shadowMake(size, center, z)
        local o = Drawing.new("Text")
        o.Visible = false
        o.ZIndex = z
        o.Size = size
        o.Center = center
        o.Outline = true
        o.Font = FONT
        o.Color = WHITE
        return { o = o, vis = false, c = WHITE, text = true, ol = true, sh = sh }
    end
    local function line()
        local o = Drawing.new("Line")
        o.Visible = false
        o.ZIndex = nextZ()
        o.Thickness = 1
        o.Color = WHITE
        return { o = o, vis = false, c = WHITE }
    end

    local SPEC = {}
    do
        local function add(field, kind, a, b, index)
            SPEC[#SPEC + 1] = { field, kind, a, b, index }
        end
        add("boxO", "square", false, BLACK)
        add("boxI", "square", false, BLACK)
        add("box", "square", false, WHITE)
        for i = 1, 8 do add("cb", "square", true, BLACK, i) end
        for i = 1, 8 do add("cf", "square", true, WHITE, i) end
        add("hpB", "square", true, BLACK)
        add("hpF", "square", true, WHITE)
        add("amB", "square", true, BLACK)
        add("amF", "square", true, WHITE)
        add("name", "text", 13, true)
        add("dist", "text", 13, true)
        add("weap", "text", 13, true)
        add("ammo", "text", 13, true)
        for i = 1, 7 do add("fl", "text", 12, false, i) end
        for i = 1, 14 do add("bone", "line", nil, nil, i) end
    end

    local function newSlot()
        local s = { on = false, all = {}, px = {}, py = {}, pok = {}, fl = {}, bone = {}, cb = {}, cf = {}, step = 1 }
        slots[#slots + 1] = s
        s.par = #slots % 2
        return s
    end

    function E.buildSlot(s)
        local limit = clock() + 0.0006
        local all = s.all
        while s.step <= #SPEC do
            local spec = SPEC[s.step]
            local d
            Z.fix = s.step * 2
            if spec[2] == "square" then
                d = square(spec[3], spec[4])
            elseif spec[2] == "text" then
                d = text(spec[3], spec[4])
            else
                d = line()
            end
            Z.fix = nil
            all[#all + 1] = d
            if spec[5] then s[spec[1]][spec[5]] = d else s[spec[1]] = d end
            s.step = s.step + 1
            if clock() > limit then break end
        end
        return s.step > #SPEC
    end

    local function hide(s)
        s.rel = false
        if not s.on then return end
        s.on = false
        local all = s.all
        for i = 1, #all do
            local d = all[i]
            if d.vis then vis(d, false) end
        end
    end

    function E.takeSlot()
        return table.remove(free) or newSlot()
    end
    function E.freeSlot(s)
        hide(s)
        free[#free + 1] = s
    end
    function E.hideAll()
        for i = 1, #slots do hide(slots[i]) end
    end
    function E.removeAll()
        for i = 1, #slots do
            local all = slots[i].all
            for k = 1, #all do
                local o = all[k].o
                pcall(function() o.Visible = false end)
                pcall(function() o:Remove() end)
            end
            slots[i].all = {}
        end
        slots, free = {}, {}
        for i = 1, #Shadows do
            local o = Shadows[i]
            pcall(function() o.Visible = false end)
            pcall(function() o:Remove() end)
        end
        Shadows = {}
    end

    E.cornerQ = {}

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

    local function basis()
        if R.basisFrame == R.frame then return R.basisOk end
        R.basisFrame = R.frame
        R.basisOk = false
        local cam = E.cam
        if not cam then return false end
        local cf = cam.CFrame
        if not cf then return false end
        local p, r, u, l = cf.Position, cf.RightVector, cf.UpVector, cf.LookVector
        local ux, uy, uz = u.X, u.Y, u.Z
        local ul = sqrt(ux * ux + uy * uy + uz * uz)
        if ul < 0.01 then return false end
        R.bx, R.by, R.bz = p.X, p.Y, p.Z
        R.rx, R.ry, R.rz = r.X, r.Y, r.Z
        R.ux, R.uy, R.uz = ux / ul, uy / ul, uz / ul
        R.lx, R.ly, R.lz = l.X, l.Y, l.Z
        R.basisOk = true
        return true
    end

    local function median(ring)
        local copy = {}
        for i = 1, #ring do copy[i] = ring[i] end
        table.sort(copy)
        return copy[floor((#copy + 1) / 2)]
    end

    local function fit(x, y, z, sx, sy, now)
        R.fitAt = now
        if not basis() then return end
        local hw, hh = (E.vw or 1920) / 2, (E.vh or 1080) / 2
        local dx, dy, dz = x - R.bx, y - R.by, z - R.bz
        local zz = dx * R.lx + dy * R.ly + dz * R.lz
        if zz < 1 then return end
        local xx = dx * R.rx + dy * R.ry + dz * R.rz
        local yy = dx * R.ux + dy * R.uy + dz * R.uz
        local ax, ay = xx / zz, yy / zz
        if ax > 0.05 or ax < -0.05 then
            local f = (sx - hw) / ax
            if f > 200 and f < 6000 then
                local ring = R.fitX
                ring[#ring + 1] = f
                if #ring > 9 then table.remove(ring, 1) end
                if #ring >= 3 then R.fx = median(ring) end
            end
        end
        if ay > 0.05 or ay < -0.05 then
            local f = (hh - sy) / ay
            if f > 200 and f < 6000 then
                local ring = R.fitY
                ring[#ring + 1] = f
                if #ring > 9 then table.remove(ring, 1) end
                if #ring >= 3 then R.fy = median(ring) end
            end
        end
    end

    local function project(x, y, z)
        local s, on = W2S(V3(x, y, z))
        if on then return s.X, s.Y, true end
        if R.fx and R.fy and basis() then
            local dx, dy, dz = x - R.bx, y - R.by, z - R.bz
            local zz = dx * R.lx + dy * R.ly + dz * R.lz
            if zz > 0.3 then
                local xx = dx * R.rx + dy * R.ry + dz * R.rz
                local yy = dx * R.ux + dy * R.uy + dz * R.uz
                return (E.vw or 1920) / 2 + xx / zz * R.fx, (E.vh or 1080) / 2 - yy / zz * R.fy, true
            end
        end
        return 0, 0, false
    end

    Draw.vis, Draw.rect, Draw.pos, Draw.col, Draw.alp, Draw.txt, Draw.seg = vis, rect, pos, col, alp, txt, seg
    Draw.square, Draw.text, Draw.line, Draw.basis, Draw.fit, Draw.DIST = square, text, line, basis, fit, DIST

    local function grow(sx, sy)
        if sx < box[1] then box[1] = sx end
        if sx > box[2] then box[2] = sx end
        if sy < box[3] then box[3] = sy end
        if sy > box[4] then box[4] = sy end
    end

    local function drawEnt(ent, now)
        local s = ent.slot
        if not s then return end
        if not ent.ready or ent.dead or ent.isSelf or (not ent.enemy and not Cfg.team) then
            hide(s)
            return
        end
        track(ent, now)
        if ent.gone then
            hide(s)
            return
        end
        local dormant = ent.hidden == true
        local x, y, z
        local fade = 1
        if dormant then
            if not Cfg.dormant or not ent.hasPos or ent.from == "spawn" or ent.lost then
                hide(s)
                return
            end
            local age = now - ent.seenAt
            if age > DORMANT_TIME then
                hide(s)
                return
            end
            fade = floor((0.85 - 0.7 * age / DORMANT_TIME) * 20 + 0.5) / 20
            x, y, z = ent.lx, ent.ly, ent.lz
        else
            x, y, z = rootPos(ent)
            if not x then
                ent.bad = (ent.bad or 0) + 1
                hide(s)
                return
            end
        end
        local dx, dy, dz = x - R.cx, y - R.cy, z - R.cz
        local range = sqrt(dx * dx + dy * dy + dz * dz)
        if range < 2.5 then
            hide(s)
            return
        end
        local rs, ron = W2S(V3(x, y, z))
        if not ron then
            hide(s)
            return
        end
        local rsx, rsy = rs.X, rs.Y
        if now - R.fitAt > 0.1 then fit(x, y, z, rsx, rsy, now) end

        local px, py, pok = s.px, s.py, s.pok
        local have = false
        local light = false
        local x0, y0, x1, y1
        if not dormant and s.rel and s.relFrame == R.frame - 1 and (R.frame + s.par) % 2 == 1 then
            x0, x1, y0, y1 = rsx + s.rx0, rsx + s.rx1, rsy + s.ry0, rsy + s.ry1
            have, light = true, true
        elseif not dormant then
            local prim, po = ent.prim, Off.pos
            local n = 0
            box[1], box[2], box[3], box[4] = 1e9, -1e9, 1e9, -1e9
            for i = 2, 16 do
                local p = prim[i]
                local ok = false
                if p then
                    local ax, ay, az = vec(p + po)
                    if ax then
                        local sx, sy, on = project(ax, ay, az)
                        if on then
                            ok = true
                            px[i], py[i] = sx, sy
                            n = n + 1
                            grow(sx, sy)
                            if i == 2 then
                                local tx, ty, ton = project(ax, ay + 0.75, az)
                                if ton then grow(tx, ty) end
                            elseif i == 13 or i == 16 then
                                local tx, ty, ton = project(ax, ay - 0.3, az)
                                if ton then grow(tx, ty) end
                            end
                        end
                    else
                        ent.bad = (ent.bad or 0) + 1
                    end
                end
                pok[i] = ok
            end
            if n >= 3 then
                local w, h = box[2] - box[1], box[4] - box[3]
                local pad = w * 0.08 + h * 0.03
                x0, x1, y0, y1 = box[1] - pad, box[2] + pad, box[3], box[4]
                local least = h * 0.3
                if x1 - x0 < least then
                    local mid = (x0 + x1) / 2
                    x0, x1 = mid - least / 2, mid + least / 2
                end
                have = true
                s.rel, s.relFrame = true, R.frame
                s.rx0, s.rx1, s.ry0, s.ry1 = x0 - rsx, x1 - rsx, y0 - rsy, y1 - rsy
                if n >= 12 then ent.bad = 0 end
            else
                s.rel = false
            end
        else
            s.rel = false
            for i = 2, 16 do pok[i] = false end
        end
        if not have then
            local tx, ty, ton = project(x, y + 2.15, z)
            local bx2, by2, bon = project(x, y - 3.05, z)
            if not ton or not bon then
                hide(s)
                return
            end
            local h = by2 - ty
            local w = h * 0.5
            local mid = (tx + bx2) / 2
            x0, x1, y0, y1 = mid - w / 2, mid + w / 2, ty, by2
        end
        local bx, by = floor(x0 + 0.5), floor(y0 + 0.5)
        local bw, bh = floor(x1 - x0 + 0.5), floor(y1 - y0 + 0.5)
        if bw < 2 then bw = 2 end
        if bh < 3 then
            hide(s)
            return
        end
        s.on = true
        local mid = bx + floor(bw / 2)

        if Cfg.box and Cfg.box_corners then
            local a = dormant and fade or Cfg.box_alpha
            local c = dormant and GREY or Cfg.box_color
            local lw, lh = floor(bw / 4), floor(bh / 4)
            if lw < 3 then lw = 3 end
            if lh < 3 then lh = 3 end
            local rx, ry = bx + bw - 1, by + bh - 1
            local cb, cf = s.cb, s.cf
            local q = E.cornerQ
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
                local d = cb[i]
                rect(d, q[k + 1] - 1, q[k + 2] - 1, q[k + 3] + 2, q[k + 4] + 2)
                alp(d, a)
                vis(d, true)
                d = cf[i]
                rect(d, q[k + 1], q[k + 2], q[k + 3], q[k + 4])
                col(d, c)
                alp(d, a)
                vis(d, true)
            end
            vis(s.box, false)
            vis(s.boxO, false)
            vis(s.boxI, false)
        elseif Cfg.box then
            local cb, cf = s.cb, s.cf
            for i = 1, 8 do
                vis(cb[i], false)
                vis(cf[i], false)
            end
            local a = dormant and fade or Cfg.box_alpha
            local d = s.box
            rect(d, bx, by, bw, bh)
            col(d, dormant and GREY or Cfg.box_color)
            alp(d, a)
            vis(d, true)
            d = s.boxO
            rect(d, bx - 1, by - 1, bw + 2, bh + 2)
            alp(d, a)
            vis(d, true)
            d = s.boxI
            rect(d, bx + 1, by + 1, bw - 2, bh - 2)
            alp(d, a)
            vis(d, true)
        else
            vis(s.box, false)
            vis(s.boxO, false)
            vis(s.boxI, false)
            local cb, cf = s.cb, s.cf
            for i = 1, 8 do
                vis(cb[i], false)
                vis(cf[i], false)
            end
        end

        local hp = ent.hp
        if Cfg.health and hp then
            local frac = hp / ent.maxhp
            if frac > 1 then frac = 1 elseif frac < 0 then frac = 0 end
            local fh = floor(bh * frac + 0.5)
            local a = dormant and fade or Cfg.health_alpha
            local d = s.hpB
            rect(d, bx - 6, by - 1, 4, bh + 2)
            alp(d, a)
            vis(d, true)
            d = s.hpF
            rect(d, bx - 5, by + bh - fh, 2, fh)
            col(d, dormant and GREY or hpColor(frac))
            alp(d, a)
            vis(d, true)
        else
            vis(s.hpB, false)
            vis(s.hpF, false)
        end

        if Cfg.name then
            local d = s.name
            txt(d, ent.name)
            pos(d, mid, by - 12)
            col(d, dormant and GREY or Cfg.name_color)
            alp(d, dormant and fade or Cfg.name_alpha)
            vis(d, true)
        else
            vis(s.name, false)
        end

        local yb = by + bh + 2
        if Cfg.ammobar and ent.ammoFrac then
            local a = dormant and fade or Cfg.ammobar_alpha
            local fw = floor(bw * ent.ammoFrac + 0.5)
            local d = s.amB
            rect(d, bx - 1, yb, bw + 2, 4)
            alp(d, a)
            vis(d, true)
            d = s.amF
            rect(d, bx, yb + 1, fw, 2)
            col(d, dormant and GREY or Cfg.ammobar_color)
            alp(d, a)
            vis(d, fw > 0)
            yb = yb + 11
        else
            vis(s.amB, false)
            vis(s.amF, false)
            yb = by + bh + 8
        end
        if Cfg.distance then
            local feet = floor(range * 0.28 + 0.5)
            local label = DIST[feet]
            if not label then
                label = feet .. "m"
                DIST[feet] = label
            end
            local d = s.dist
            txt(d, label)
            pos(d, mid, yb)
            col(d, dormant and GREY or WHITE)
            alp(d, fade)
            vis(d, true)
            yb = yb + 12
        else
            vis(s.dist, false)
        end
        local wd = s.wicon
        local wic = nil
        if Cfg.wicon and Cfg.get_icons and ent.weapon and E.iconOf then wic = E.iconOf(ent.weapon) end
        if wic then
            if not wd then
                local o = Drawing.new("Image")
                o.Visible = false
                o.ZIndex = 190
                wd = { o = o, vis = false }
                s.wicon = wd
                s.all[#s.all + 1] = wd
            end
            if s.wiconOf ~= wic then
                s.wiconOf = wic
                wd.o.Data = wic.data
            end
            rect(wd, mid - floor(wic.w / 2), yb - 3, wic.w, wic.h)
            col(wd, dormant and GREY or Cfg.wicon_color)
            alp(wd, dormant and fade or Cfg.wicon_alpha)
            vis(wd, true)
            yb = yb + wic.h + 4
        elseif wd then
            vis(wd, false)
        end
        if Cfg.weapon and ent.weapon then
            local d = s.weap
            txt(d, ent.weapon)
            pos(d, mid, yb)
            col(d, dormant and GREY or WHITE)
            alp(d, fade)
            vis(d, true)
            yb = yb + 12
        else
            vis(s.weap, false)
        end
        if Cfg.ammo and ent.ammoText then
            local d = s.ammo
            txt(d, ent.ammoText)
            pos(d, mid, yb)
            col(d, dormant and GREY or Cfg.ammo_color)
            alp(d, dormant and fade or Cfg.ammo_alpha)
            vis(d, true)
        else
            vis(s.ammo, false)
        end

        local k = 0
        local fl = s.fl
        local fx, fy = bx + bw + 5, by - 2
        if Cfg.money and ent.moneyText then
            k = k + 1
            local d = fl[k]
            txt(d, ent.moneyText)
            pos(d, fx, fy)
            col(d, dormant and GREY or MONEY)
            alp(d, fade)
            vis(d, true)
        end
        if Cfg.flags then
            local ft, fc = ent.ft, ent.fc
            for i = 1, ent.fn do
                k = k + 1
                local d = fl[k]
                txt(d, ft[i])
                pos(d, fx, fy + (k - 1) * 11)
                col(d, dormant and GREY or fc[i])
                alp(d, fade)
                vis(d, true)
            end
        end
        for i = k + 1, 7 do vis(fl[i], false) end

        local bone = s.bone
        if light and Cfg.skeleton then
            light = true
        elseif Cfg.skeleton and not dormant and have then
            local c, a = Cfg.skeleton_color, Cfg.skeleton_alpha
            px[1], py[1], pok[1] = rsx, rsy, true
            for i = 1, 14 do
                local d = bone[i]
                local a1, b1 = BA[i], BB[i]
                if pok[a1] and pok[b1] then
                    seg(d, floor(px[a1] + 0.5), floor(py[a1] + 0.5), floor(px[b1] + 0.5), floor(py[b1] + 0.5))
                    col(d, c)
                    alp(d, a)
                    vis(d, true)
                else
                    vis(d, false)
                end
            end
        else
            for i = 1, 14 do vis(bone[i], false) end
        end

    end

    local function active()
        if not E.any then return false end
        local key = E.Key
        if not key then return true end
        if key.Mode == "Always on" or not key.Key then return true end
        return key.State == true
    end

    local function players(now)
        for i = 1, #list do
            local ent = list[i]
            if ent then drawEnt(ent, now) end
        end
        R.shown = true
    end

    local function frame(now)
        local show = active()
        local other = E.other
        local nade = E.nade
        if not show then
            if R.shown then
                R.shown = false
                E.hideAll()
            end
            if not other and not nade then
                if E.O.shown then E.otherHide() end
                if E.N.shown then E.nadeHide() end
                return
            end
        end
        R.frame = R.frame + 1
        if now - R.camAt > 0.03 then
            R.camAt = now
            local cam = E.cam
            if cam then
                local p = cam.Position
                if p then R.cx, R.cy, R.cz = p.X, p.Y, p.Z end
            end
        end
        if show then players(now) end
        if other then
            E.otherFrame(now)
        elseif E.O.shown then
            E.otherHide()
        end
        if nade then
            E.nadeFrame(now)
        elseif E.N.shown then
            E.nadeHide()
        end
    end

    function E.render()
        local now = clock()
        if now - R.last < E.GATE then return end
        R.last = now
        if not E.alive then return end
        local ok, err = pcall(frame, now)
        if not ok then
            E.report(err)
            pcall(E.hideAll)
            pcall(E.otherHide)
            pcall(E.nadeHide)
        end
    end
end

local function EspRun(E)
    local clock = os.clock
    local Cfg, Off = E.Cfg, E.Off
    local Timer = { quick = 0, roster = -1, slot = 0, init = 0, learn = -10, tries = 0, folders = 0 }
    local API = {}
    E.GATE = 1 / 120
    E.alive = true

    local function features()
        Cfg.dirty = false
        local on = not E.failed
        E.any = on and (Cfg.box or Cfg.health or Cfg.name or Cfg.flags or Cfg.weapon or Cfg.wicon or Cfg.ammo or Cfg.ammobar or Cfg.distance or Cfg.money or Cfg.skeleton) or false
        E.other = on and (Cfg.drop or Cfg.warn) or false
    end

    local function tell(text)
        warn("Blox Strike: " .. text)
        pcall(function() Library:Notify({ Message = text, Delay = 8 }) end)
    end

    E.tell = tell

    function E.fail(reason)
        if E.failed then return end
        E.failed = true
        Cfg.dirty = true
        tell("ESP is off: " .. tostring(reason) .. ". Reload the script to try again.")
    end

    function API.stop()
        if not E.alive then return end
        E.alive = false
        if E.skinStop then pcall(E.skinStop) end
        if E.conn then
            pcall(function() E.conn:Disconnect() end)
            E.conn = nil
        end
        pcall(E.removeAll)
        pcall(E.otherRemove)
        pcall(E.nadeRemove)
        if _G.BloxStrikeESP == API then _G.BloxStrikeESP = nil end
    end

    local function tick(now)
        if Cfg.dirty or E.any == nil then features() end
        E.nadeTick(now)
        if E.failed or (not E.any and not E.other and not E.nade) then return end
        if Timer.init == 0 then
            if now - Timer.learn < 3 then return end
            Timer.learn = now
            local ok, why = E.learn(E.LP)
            if ok then
                Timer.init = 1
            else
                Timer.tries = Timer.tries + 1
                if Timer.tries == 3 then tell("ESP is waiting for your player data (" .. tostring(why) .. "). It starts by itself once you are in the match.") end
            end
            return
        end
        if Timer.init == 2 or Timer.init == 3 then
            Timer.init = Timer.init + 1
            E.world(now)
            return
        end
        if Timer.init == 1 then
            local ok, why = E.feed()
            if not ok then
                E.fail(why)
                return
            end
            Timer.init = 2
            task.spawn(function()
                local ok, err = pcall(E.catalogue)
                if not ok then E.report("sounds: " .. tostring(err)) end
            end)
            return
        end
        if Cfg.dormant then E.poll(now) end
        if now - Timer.quick >= 0.1 then
            Timer.quick = now
            E.quick(now)
        end
        if E.other and Off.ready then
            local start = clock()
            if E.otherTick(now) and clock() - start > 0.0003 then return end
        end
        local busy = false
        if not E.chars then
            Timer.folders = now
            E.folders()
            busy = true
        elseif now - Timer.roster >= 0.25 then
            Timer.roster = now
            E.roster(now)
            busy = true
        elseif #E.pending > 0 then
            busy = E.resolve(now)
        end
        if busy then return end
        if now - Timer.folders >= 2 then
            Timer.folders = now
            E.folders()
        elseif now - Timer.slot >= 0.05 then
            Timer.slot = now
            E.slot(now)
        elseif Cfg.dormant then
            E.voiceStep(now)
        end
    end

    local Old = _G.BloxStrikeESP
    if type(Old) == "table" and type(Old.stop) == "function" then pcall(Old.stop) end
    _G.BloxStrikeESP = API
    if E.skinStart then pcall(E.skinStart) end

    local okc, conn = pcall(function()
        return game:GetService("RunService").RenderStepped:Connect(E.render)
    end)
    if okc then E.conn = conn end

    task.spawn(function()
        while E.alive do
            if Library.Unloaded or not Library.Running then
                API.stop()
                break
            end
            local now = clock()
            local ok, err = pcall(tick, now)
            if not ok then E.report(err) end
            task.wait((E.any or E.other or E.nade) and 0.03 or 0.25)
        end
    end)
end

local function EspOther(E)
    local mr, up, clock, floor, sqrt, sub, abs = memory_read, string.unpack, os.clock, math.floor, math.sqrt, string.sub, math.abs
    local Cfg, Off, D, R, list = E.Cfg, E.Off, E.D, E.R, E.list
    local ptr, vec, find1, attr, rootPos = E.ptr, E.vec, E.find1, E.attr, E.rootPos
    local vis, rect, pos, col, alp, txt = D.vis, D.rect, D.pos, D.col, D.alp, D.txt
    local W2S, V3 = WorldToScreen, Vector3.new
    local TWO32 = 4294967296
    local WHITE, BLACK = Color3.fromRGB(255, 255, 255), Color3.fromRGB(0, 0, 0)
    local BOMB = Color3.fromRGB(255, 70, 70)
    local UNIT = 0.28 / 0.0254
    local SHOW, BURN = 400 / UNIT, 150 / UNIT
    local O = {
        known = {}, queue = {}, drops = {}, nades = {}, areas = {}, stamp = 0, pollAt = 0, classAt = 0, nadeAt = 0, areaAt = 0,
        slots = {}, free = {}, wslots = {}, wfree = {}, all = {}, icons = {}, want = {}, fuse = {}, life = {}, shown = false,
        warnShown = 0, ni = 0, netAt = -10, urlsAt = -100, meAt = -10, iconGen = 0, aimAt = -10, aimOk = false,
    }
    E.O = O
    local WEAPON = {
        ["AK-47"] = { "83097083839889", 30 }, ["AUG"] = { "119885531832389", 30 }, ["AWP"] = { "79794264811775", 5 },
        ["C4"] = { "109858795365969" }, ["Decoy Grenade"] = { "81385239843859" }, ["Desert Eagle"] = { "122477921917392", 7 },
        ["Dual Berettas"] = { "111854065134079", 30 }, ["FAMAS"] = { "125469152582044", 25 }, ["Five-SeveN"] = { "90570942481875", 20 },
        ["Flashbang"] = { "132038996524430" }, ["Galil AR"] = { "75166557697975", 35 }, ["Glock-18"] = { "101406018897044", 20 },
        ["HE Grenade"] = { "111110976385167" }, ["Incendiary Grenade"] = { "81255981095065" }, ["M4A1-S"] = { "113144230602399", 20 },
        ["M4A4"] = { "93053662997899", 30 }, ["MAC-10"] = { "83671879972945", 30 }, ["MP9"] = { "135384625641866", 30 },
        ["Molotov"] = { "95390644612614" }, ["Negev"] = { "134163874921903", 150 }, ["Nova"] = { "127273982496076", 8 },
        ["P250"] = { "73666032770570", 13 }, ["P90"] = { "82724138944322", 50 }, ["Tec-9"] = { "119232881698906", 18 },
        ["SG 553"] = { "133547075528778", 30 }, ["SSG 08"] = { "112132914334737", 10 }, ["XM1014"] = { "115344320193773", 7 },
        ["Smoke Grenade"] = { "137305344844339" }, ["USP-S"] = { "131658947857971", 12 }, ["MAG-7"] = { "86291171438206", 5 },
        ["Zeus x27"] = { "71464446190434", 1 }, ["Sawed-Off"] = { "117478678996500", 7 }, ["R8 Revolver"] = { "112745953600473", 8 },
    }
    local NADE = {
        ["HE Grenade"] = { tag = "FRAG", fuse = 1.5, show = SHOW, sigma = 6 },
        ["Flashbang"] = { tag = "FLASH", fuse = 1.5, show = 120 },
        ["Molotov"] = { tag = "MOLLY", show = SHOW, burn = true },
        ["Incendiary Grenade"] = { tag = "MOLLY", show = SHOW, burn = true },
        ["Smoke Grenade"] = { tag = "SMOKE", show = SHOW, neutral = true },
        ["Decoy Grenade"] = { tag = "DECOY", show = SHOW, neutral = true },
    }
    for name, spec in pairs(NADE) do spec.icon = WEAPON[name][1] end
    local AREA = {
        fire = { tag = "MOLLY", show = SHOW, burn = true, life = 7, fixed = true, icon = WEAPON["Molotov"][1] },
        smoke = { tag = "SMOKE", show = SHOW, neutral = true, life = 18, fixed = true, icon = WEAPON["Smoke Grenade"][1] },
    }
    local HOT = Color3.fromRGB(255, 70, 70)

    local function kidsOf(inst) return inst:GetChildren() end

    local function keep(d)
        O.all[#O.all + 1] = d
        return d
    end
    local function image()
        local o = Drawing.new("Image")
        o.Visible = false
        o.ZIndex = 998
        return keep({ o = o, vis = false })
    end
    local function dropSlot()
        local s = table.remove(O.free)
        if s then return s end
        if #O.slots >= 24 then return nil end
        s = { on = false }
        s.name = keep(D.text(13, true))
        s.dist = keep(D.text(13, true))
        s.ammo = keep(D.text(13, true))
        s.amB = keep(D.square(true, BLACK))
        s.amF = keep(D.square(true, WHITE))
        O.slots[#O.slots + 1] = s
        return s
    end
    local function hideDrop(s)
        if not s.on then return end
        s.on = false
        vis(s.name, false)
        vis(s.dist, false)
        vis(s.ammo, false)
        vis(s.amB, false)
        vis(s.amF, false)
        if s.img then vis(s.img, false) end
    end
    local function warnSlot()
        local s = table.remove(O.wfree)
        if s then return s end
        if #O.wslots >= 12 then return nil end
        s = { on = false, imgs = {} }
        s.barB = keep(D.square(true, BLACK))
        s.barF = keep(D.square(true, WHITE))
        s.dist = keep(D.text(13, true))
        s.label = keep(D.text(13, true))
        O.wslots[#O.wslots + 1] = s
        return s
    end
    local function hideWarn(s)
        if not s.on then return end
        s.on = false
        vis(s.barB, false)
        vis(s.barF, false)
        vis(s.dist, false)
        vis(s.label, false)
        if s.img then vis(s.img, false) end
    end

    local function ipos(it)
        local p = it.prim
        if not p and it.partAddr then
            p = ptr(it.partAddr + Off.prim)
            it.prim = p
        end
        if p then return vec(p + Off.pos) end
        return nil
    end

    local function median(ring)
        local copy = {}
        for i = 1, #ring do copy[i] = ring[i] end
        table.sort(copy)
        return copy[floor((#copy + 1) / 2)]
    end
    local function push(store, key, value)
        local ring = store[key]
        if not ring then
            ring = {}
            store[key] = ring
        end
        ring[#ring + 1] = value
        if #ring > 5 then table.remove(ring, 1) end
    end
    local function removeFrom(arr, it)
        for i = #arr, 1, -1 do
            if arr[i] == it then table.remove(arr, i) end
        end
    end

    local function fuseOf(name)
        local spec = NADE[name]
        if not spec or not spec.fuse then return nil end
        local ring = O.fuse[name]
        if ring and #ring >= 2 then
            local m = median(ring)
            if m > 0.4 and m < 6 and abs(m - 0.05 - spec.fuse) > 0.25 then return m - 0.05 end
        end
        return spec.fuse
    end

    local function finish(it, now, seen)
        if it.done then return end
        it.done = true
        if it.wslot then
            hideWarn(it.wslot)
            O.wfree[#O.wfree + 1] = it.wslot
            it.wslot = nil
        end
        if seen and it.spec.fuse then push(O.fuse, it.name, now - it.born) end
    end

    local function release(it, now)
        it.gone = true
        local kind = it.kind
        if kind == "maybe" or ((kind == "drop" or kind == "nade") and it.stage ~= 3) then return end
        if kind == "drop" then
            removeFrom(O.drops, it)
            if it.slot then
                hideDrop(it.slot)
                O.free[#O.free + 1] = it.slot
                it.slot = nil
            end
            return
        end
        if kind == "nade" then
            removeFrom(O.nades, it)
            finish(it, now, false)
        elseif kind then
            removeFrom(O.areas, it)
            push(O.life, kind, now - it.born)
        end
        if it.wslot then
            hideWarn(it.wslot)
            O.wfree[#O.wfree + 1] = it.wslot
            it.wslot = nil
        end
    end

    local function enqueue(child, a, now)
        local e = { inst = child, addr = a, stamp = O.stamp, born = now, tries = 0, miss = 0 }
        O.known[a] = e
        O.queue[#O.queue + 1] = e
    end

    local function poll(now)
        local debris = O.debris
        if not debris or now - (O.debrisAt or -10) > 5 then
            debris = find1(workspace, "Debris")
            O.debrisAt = now
            local a = debris and debris.Address or nil
            if a ~= O.debrisAddr then
                for addr, e in pairs(O.known) do
                    O.known[addr] = nil
                    if e.kind then release(e, now) end
                end
                O.queue = {}
                O.childOff = nil
            end
            O.debris, O.debrisAddr = debris, a
        end
        if not debris then return end
        O.stamp = O.stamp + 1
        local stamp, known, base = O.stamp, O.known, O.debrisAddr
        local kids
        local co = O.childOff
        if co == nil then
            local ok, got = pcall(kidsOf, debris)
            if not ok or type(got) ~= "table" then return end
            kids = got
            if #kids > 0 then
                co = false
                local fk = Off.fkids
                local p = ptr(base + fk)
                local b, e = p and ptr(p), p and ptr(p + 8)
                if b and e and e - b == #kids * 16 and mr("uintptr", b) == kids[1].Address and mr("uintptr", e - 16) == kids[#kids].Address then
                    co = fk
                end
                O.childOff = co
            end
        end
        local done = false
        if co then
            local p = ptr(base + co)
            local b, e = p and mr("uintptr", p), p and mr("uintptr", p + 8)
            if b and e and e >= b and e - b <= 32000 then
                local n = floor((e - b) / 16)
                done = true
                if n >= 1 then
                    local buf = mr("buffer", b, n * 16)
                    if type(buf) == "string" and #buf >= n * 16 then
                        for i = 1, n do
                            local lo, hi = up("<I4I4", buf, (i - 1) * 16 + 1)
                            local a = lo + hi * TWO32
                            local e2 = known[a]
                            if e2 then
                                e2.stamp = stamp
                                e2.miss = 0
                            else
                                if not kids then
                                    local ok, got = pcall(kidsOf, debris)
                                    kids = ok and type(got) == "table" and got or {}
                                end
                                local child = kids[i]
                                if child and #kids == n and child.Address == a then enqueue(child, a, now) end
                            end
                        end
                    else
                        done = false
                    end
                end
            end
        end
        if not done then
            if not kids then
                local ok, got = pcall(kidsOf, debris)
                if not ok or type(got) ~= "table" then return end
                kids = got
            end
            for i = 1, #kids do
                local child = kids[i]
                local a = child.Address
                if a then
                    local e2 = known[a]
                    if e2 then
                        e2.stamp = stamp
                        e2.miss = 0
                    else
                        enqueue(child, a, now)
                    end
                end
            end
        end
        for a, e in pairs(known) do
            if e.stamp ~= stamp then
                e.miss = e.miss + 1
                if e.miss >= 2 then
                    known[a] = nil
                    e.gone = true
                    if e.kind then release(e, now) end
                end
            end
        end
    end

    local function partOf(model)
        local w = find1(model, "Weapon")
        if not w then return nil end
        local part = find1(w, "Handle") or find1(w, "Body") or find1(w, "Hitbox")
        if part then return part end
        local kids = kidsOf(w)
        local inner
        for i = 1, #kids do
            local cn = kids[i].ClassName
            if cn == "Part" or cn == "MeshPart" then return kids[i] end
            if cn == "Model" and not inner then inner = kids[i] end
        end
        if inner then
            kids = kidsOf(inner)
            for i = 1, #kids do
                local cn = kids[i].ClassName
                if cn == "Part" or cn == "MeshPart" then return kids[i] end
            end
        end
        return nil
    end

    local function again(e, now, limit)
        e.tries = e.tries + 1
        if e.tries < limit then
            e.retryAt = now + (e.tries == 1 and 0.03 or 0.2)
            O.queue[#O.queue + 1] = e
        else
            e.kind = nil
        end
    end

    local TPL = { names = { "HE Grenade", "Flashbang", "Molotov", "Incendiary Grenade", "Smoke Grenade", "Decoy Grenade" }, i = 1, data = {}, done = false, at = 0, phase = 0 }

    local function sizeOf(part)
        local p = ptr(part.Address + Off.prim)
        if p then return vec(p + Off.fsize) end
        return nil
    end

    local function surface(handle)
        local kids = kidsOf(handle)
        for i = 1, #kids do
            if kids[i].ClassName == "SurfaceAppearance" then return kids[i].Address end
        end
        return nil
    end

    local function alike(a, b)
        return abs(a[1] - b[1]) < 0.01 and abs(a[2] - b[2]) < 0.01 and abs(a[3] - b[3]) < 0.01
    end

    local function template(name)
        local phase = TPL.phase
        if phase == 0 then
            if not TPL.assets then
                TPL.assets = find1(game:GetService("ReplicatedStorage"), "Assets")
                return TPL.assets == nil
            end
            if not TPL.root then
                TPL.root = find1(TPL.assets, "Weapons")
                return TPL.root == nil
            end
            if not TPL.entry then
                TPL.entry = find1(TPL.root, name)
                return TPL.entry == nil
            end
            TPL.model = find1(TPL.entry, "Character")
            TPL.entry = nil
            TPL.phase = 1
            return false
        end
        if phase == 1 then
            TPL.handle = find1(find1(TPL.model, "Weapon"), "Handle")
            TPL.phase = TPL.handle and 2 or 9
            return TPL.handle == nil
        end
        if phase == 2 then
            local x, y, z = sizeOf(TPL.handle)
            if not x then return true end
            TPL.data[name] = { x, y, z, {} }
            TPL.sa = surface(TPL.handle)
            TPL.phase = TPL.sa and 3 or 9
            TPL.scan = 0x100
            return TPL.sa == nil
        end
        local marks = TPL.data[name][4]
        local last = TPL.scan + 0x38
        for off = TPL.scan, last, 8 do
            local text = E.str(TPL.sa + off)
            if text and #text > 12 and string.find(text, "rbxasset", 1, true) then marks[off] = text end
        end
        TPL.scan = last + 8
        return TPL.scan > 0x200
    end

    local function tplStep(now)
        TPL.at = now
        local names, data = TPL.names, TPL.data
        local name = names[TPL.i]
        local ok, finished = pcall(template, name)
        if ok and not finished then return end
        TPL.i = TPL.i + 1
        TPL.phase = 0
        if TPL.i <= #names then return end
        TPL.done = true
        TPL.model, TPL.handle, TPL.sa = nil, nil, nil
        for off = 0x100, 0x200, 8 do
            local good, pairs_ = true, 0
            for a = 1, #names do
                for b = a + 1, #names do
                    local A, B = data[names[a]], data[names[b]]
                    if A and B and alike(A, B) then
                        pairs_ = pairs_ + 1
                        if not A[4][off] or not B[4][off] or A[4][off] == B[4][off] then good = false end
                    end
                end
            end
            if good and pairs_ > 0 then
                TPL.off = off
                break
            end
        end
    end

    local function identify(handle)
        local x, y, z = sizeOf(handle)
        if not x then return nil end
        local probe = { x, y, z }
        local names, data = TPL.names, TPL.data
        local found, count = nil, 0
        for i = 1, #names do
            local t = data[names[i]]
            if t and alike(t, probe) then
                count = count + 1
                if not found then found = names[i] end
            end
        end
        if count > 1 and TPL.off then
            local sa = surface(handle)
            local text = sa and E.str(sa + TPL.off)
            if text then
                for i = 1, #names do
                    local t = data[names[i]]
                    if t and alike(t, probe) and t[4][TPL.off] == text then return names[i] end
                end
            end
        end
        return found
    end

    local function classify(e, now)
        local child = e.inst
        if e.stage == 2 then
            if e.kind == "drop" then
                e.slot = dropSlot()
                O.drops[#O.drops + 1] = e
            else
                e.wslot = warnSlot()
                O.nades[#O.nades + 1] = e
            end
            e.stage = 3
            return
        end
        if e.stage == 1 then
            local part = partOf(child)
            if not part then
                again(e, now, 5)
                return
            end
            if e.kind == "maybe" then
                if not TPL.done then
                    e.retryAt = now + 0.1
                    O.queue[#O.queue + 1] = e
                    return
                end
                if type(attr(child, "Weapon")) == "string" then
                    e.kind, e.stage = nil, nil
                    table.insert(O.queue, 1, e)
                    return
                end
                local name = nil
                if part.Name == "Handle" then name = identify(part) end
                if not name then
                    again(e, now, 3)
                    return
                end
                e.kind, e.name, e.spec = "nade", name, NADE[name]
            end
            e.partAddr = part.Address
            e.stage = 2
            table.insert(O.queue, 1, e)
            return
        end
        local cn = child.ClassName
        if cn == "Folder" then
            local name = child.Name
            local kind = (sub(name, 1, 10) == "VoxelFire_" and "fire") or (sub(name, 1, 11) == "VoxelSmoke_" and "smoke") or nil
            if not kind then return end
            e.kind, e.spec, e.name, e.scanAt = kind, AREA[kind], name, 0
            e.wslot = warnSlot()
            O.areas[#O.areas + 1] = e
            return
        end
        if cn ~= "Model" then return end
        local weapon = attr(child, "Weapon")
        local grenade = nil
        if type(weapon) ~= "string" then
            weapon = nil
            grenade = attr(child, "GrenadeName")
            if type(grenade) ~= "string" then grenade = nil end
        end
        if not weapon and not grenade then
            e.kind = "maybe"
        elseif weapon then
            local w = WEAPON[weapon]
            e.kind, e.name, e.isC4 = "drop", weapon, weapon == "C4"
            e.icon, e.mag = w and w[1] or nil, w and w[2] or nil
            e.ammoDue = e.mag and now + 1 or nil
        else
            e.kind, e.name = "nade", grenade
            e.spec = NADE[grenade] or { tag = "NADE", show = SHOW }
        end
        e.stage = 1
        table.insert(O.queue, 1, e)
    end

    local function ammoFor(it, now)
        local x, y, z = ipos(it)
        if not x then return end
        local best, bestD
        for i = 1, #list do
            local ent = list[i]
            local r, c
            if ent.heldW == it.name and (ent.dead or ent.weapon ~= it.name) and now - (ent.heldAt or -10) < 6 then
                r, c = ent.heldR, ent.heldC
            elseif ent.prevW == it.name and now - (ent.prevAt or -10) < 6 then
                r, c = ent.prevR, ent.prevC
            end
            if r then
                local px, py, pz = rootPos(ent)
                if not px or py < -500 then px, py, pz = ent.lx, ent.ly, ent.lz end
                if px then
                    local dx, dy, dz = px - x, py - y, pz - z
                    local d = dx * dx + dy * dy + dz * dz
                    if d < 144 and (not bestD or d < bestD) then
                        best, bestD = ent, d
                        it.rounds, it.capacity = r, c
                    end
                end
            end
        end
        if best then
            local top = it.mag
            if it.rounds > top then top = it.rounds end
            it.ammoFrac = top > 0 and it.rounds / top or 0
            it.ammoText = it.capacity and (it.rounds .. "/" .. it.capacity) or tostring(it.rounds)
        end
    end

    local function areaStep(it, now)
        local sc = it.scan
        if not sc then
            sc = { kids = kidsOf(it.inst), i = 1, n = 0, sx = 0, sy = 0, sz = 0, x0 = 1e9, x1 = -1e9, z0 = 1e9, z1 = -1e9 }
            it.scan = sc
            return
        end
        local kids = sc.kids
        local last = sc.i + 9
        if last > #kids then last = #kids end
        for i = sc.i, last do
            local a = kids[i].Address
            local p = a and ptr(a + Off.prim)
            local x, y, z
            if p then x, y, z = vec(p + Off.pos) end
            if x and y > -5000 then
                sc.n = sc.n + 1
                sc.sx, sc.sy, sc.sz = sc.sx + x, sc.sy + y, sc.sz + z
                if x < sc.x0 then sc.x0 = x end
                if x > sc.x1 then sc.x1 = x end
                if z < sc.z0 then sc.z0 = z end
                if z > sc.z1 then sc.z1 = z end
            end
        end
        sc.i = last + 1
        if sc.i > #kids then
            if sc.n > 0 then
                it.x, it.y, it.z = sc.sx / sc.n, sc.sy / sc.n, sc.sz / sc.n
                local ex, ez = (sc.x1 - sc.x0) / 2, (sc.z1 - sc.z0) / 2
                it.ext = (ex > ez and ex or ez) + 2
            end
            it.scan = nil
            it.scanAt = now + 0.5
        end
    end

    function E.otherTick(now)
        local live = Cfg.warn
        local rate = live and (O.childOff and 0.05 or 0.1) or 0.25
        if now - O.pollAt >= rate then
            O.pollAt = now
            local ok, err = pcall(poll, now)
            if not ok then E.report(err) end
            if #O.queue == 0 or clock() - now > 0.0004 then return true end
        end
        local drops = O.drops
        for i = 1, #drops do
            local it = drops[i]
            if it.ammoDue and now >= it.ammoDue then
                it.ammoDue = nil
                pcall(ammoFor, it, now)
            end
        end
        if #O.queue > 0 and now - O.classAt >= 0.03 then
            O.classAt = now
            local e = table.remove(O.queue, 1)
            if e.gone then return true end
            if e.retryAt and now < e.retryAt then
                O.queue[#O.queue + 1] = e
            else
                local ok, err = pcall(classify, e, now)
                if not ok then E.report(err) end
                return true
            end
        end
        local nades = O.nades
        local ft = Off.ftrans
        if not TPL.done and now - TPL.at >= 0.04 then
            tplStep(now)
            return true
        end
        for i = 1, #nades do
            local it = nades[i]
            if not it.done then
                if it.partAddr then
                    local t = mr("float", it.partAddr + ft)
                    if t and t >= 0.99 and t <= 1.001 then finish(it, now, true) end
                end
                if now - it.born > 12 then finish(it, now, false) end
            end
        end
        if live and #nades > 0 and now - O.nadeAt >= 0.25 then
            for k = 1, #nades do
                O.ni = O.ni % #nades + 1
                local it = nades[O.ni]
                if not it.done then
                    O.nadeAt = now
                    if attr(it.inst, "SimulationFinished") == true then finish(it, now, true) end
                    return true
                end
            end
        end
        local areas = O.areas
        if live and #areas > 0 and now - O.areaAt >= 0.06 then
            for i = 1, #areas do
                local it = areas[i]
                if it.scan or now >= it.scanAt then
                    O.areaAt = now
                    local ok = pcall(areaStep, it, now)
                    if not ok then
                        it.scan = nil
                        it.scanAt = now + 1
                    end
                    return true
                end
            end
        end
        return false
    end

    local function drawDrops()
        local drops = O.drops
        local wi, wt, wa, wd = Cfg.drop_icon and Cfg.get_icons, Cfg.drop_text, Cfg.drop_ammo, Cfg.drop_distance
        local po, da = Off.parent, O.debrisAddr
        local base = Cfg.drop_alpha
        local DIST = D.DIST
        for i = 1, #drops do
            local it = drops[i]
            local s = it.slot
            if not s then
                s = dropSlot()
                it.slot = s
            end
            if s then
                local x, y, z, sx, sy, range
                if mr("uintptr", it.addr + po) == da then x, y, z = ipos(it) end
                if x then
                    local dx, dy, dz = x - R.cx, y - R.cy, z - R.cz
                    range = sqrt(dx * dx + dy * dy + dz * dz)
                    if range < 250 then
                        local sv, on = W2S(V3(x, y, z))
                        if on then sx, sy = floor(sv.X + 0.5), floor(sv.Y + 0.5) end
                    end
                end
                if not sx then
                    hideDrop(s)
                else
                    s.on = true
                    local a = base
                    if range > 120 then a = base * (1 - 0.6 * (range - 120) / 130) end
                    a = floor(a * 20 + 0.5) / 20
                    local c = it.isC4 and BOMB or Cfg.drop_color
                    local yy = sy - 8
                    local named = wt
                    local ic = wi and it.icon and O.icons[it.icon] or nil
                    if ic and ic.data then
                        local d = s.img
                        if not d then
                            d = image()
                            s.img = d
                        end
                        if s.imgOf ~= ic then
                            s.imgOf = ic
                            d.o.Data = ic.data
                        end
                        rect(d, sx - floor(ic.w / 2), yy, ic.w, ic.h)
                        col(d, c)
                        alp(d, a)
                        vis(d, true)
                        yy = yy + ic.h + 2
                    else
                        if wi then
                            named = true
                            if it.icon and not ic then O.want[it.icon] = true end
                        end
                        if s.img then vis(s.img, false) end
                    end
                    if named then
                        local d = s.name
                        txt(d, it.name)
                        pos(d, sx, yy + 6)
                        col(d, c)
                        alp(d, a)
                        vis(d, true)
                        yy = yy + 14
                    else
                        vis(s.name, false)
                    end
                    if wd then
                        local metres = floor(range * 0.28 + 0.5)
                        local label = DIST[metres]
                        if not label then
                            label = metres .. "m"
                            DIST[metres] = label
                        end
                        local d = s.dist
                        txt(d, label)
                        pos(d, sx, yy + 6)
                        col(d, c)
                        alp(d, a)
                        vis(d, true)
                        yy = yy + 14
                    else
                        vis(s.dist, false)
                    end
                    if wa and it.ammoFrac then
                        local fw = floor(30 * it.ammoFrac + 0.5)
                        local d = s.amB
                        rect(d, sx - 16, yy + 1, 32, 4)
                        alp(d, a)
                        vis(d, true)
                        d = s.amF
                        rect(d, sx - 15, yy + 2, fw, 2)
                        col(d, Cfg.ammo_color or WHITE)
                        alp(d, a)
                        vis(d, fw > 0)
                        d = s.ammo
                        txt(d, it.ammoText)
                        pos(d, sx, yy + 13)
                        col(d, Cfg.ammo_color or WHITE)
                        alp(d, a)
                        vis(d, true)
                    else
                        vis(s.amB, false)
                        vis(s.amF, false)
                        vis(s.ammo, false)
                    end
                end
            end
        end
    end

    local function warnOne(it, x, y, z, frac)
        local s = it.wslot
        if not s then return 0 end
        local spec = it.spec
        local dx, dy, dz = x - R.cx, y - R.cy, z - R.cz
        local range = sqrt(dx * dx + dy * dy + dz * dz)
        if it.ext then
            range = range - it.ext + 2
            if range < 0 then range = 0 end
        end
        if range > spec.show then
            hideWarn(s)
            return 0
        end
        local vw, vh = E.vw or 1920, E.vh or 1080
        local mx, my
        local sv, on = W2S(V3(x, y, z))
        if on then
            mx, my = floor(sv.X + 0.5), floor(sv.Y + 0.5)
        else
            if spec.neutral then
                hideWarn(s)
                return 0
            end
            local now = R.last
            if now - O.aimAt > 0.03 then
                O.aimAt = now
                O.aimOk = D.basis()
            end
            if not O.aimOk then
                hideWarn(s)
                return 0
            end
            local ex, ey, ez = x - R.bx, y - R.by, z - R.bz
            local zz = ex * R.lx + ey * R.ly + ez * R.lz
            local az = zz < 0 and -zz or zz
            if az < 0.001 then az = 0.001 end
            mx = floor(vw / 2 + (ex * R.rx + ey * R.ry + ez * R.rz) / az * (R.fx or 900) + 0.5)
            my = vh
            if zz > 0 then my = floor(vh / 2 - (ex * R.ux + ey * R.uy + ez * R.uz) / az * (R.fy or 900) + 0.5) end
        end
        if mx > vw - 50 then mx = vw - 50 end
        if mx < 50 then mx = 50 end
        if my > vh - 50 then my = vh - 50 end
        if my < 50 then my = 50 end
        local metres = floor(range * 0.28 + 0.5)
        local fade = 1
        if it.ext and frac then
            local left = frac < 0.1 and 0.1 or (frac > 1 and 1 or frac)
            fade = floor(sqrt(left) * 20 + 0.5) / 20
        end
        local hot = false
        if spec.sigma then
            hot = range < spec.sigma * 2
        elseif spec.burn then
            hot = range < BURN
        end
        local fill = -1
        if frac and frac > 0 then
            if frac > 1 then frac = 1 end
            fill = floor(24 * frac + 0.5)
        end
        local mode = O.mode
        if s.on and s.kx == mx and s.ky == my and s.kl == hot and s.kd == metres and s.ka == fade and s.km == mode and s.kf == fill then return 1 end
        s.on = true
        s.kx, s.ky, s.kl, s.kd, s.ka, s.km, s.kf = mx, my, hot, metres, fade, mode, fill
        local c = hot and HOT or WHITE
        local y = my - 14
        local shown = nil
        local named = Cfg.warn_text
        if Cfg.warn_icon and Cfg.get_icons then
            local id = spec.icon
            local ic = id and O.icons[id] or nil
            if ic and ic.data then
                shown = s.imgs[id]
                if not shown then
                    shown = image()
                    shown.o.Data = ic.data
                    s.imgs[id] = shown
                end
                local iw = floor(ic.ww * 20 / 32 + 0.5)
                rect(shown, mx - floor(iw / 2), y, iw, 20)
                col(shown, c)
                alp(shown, fade)
                vis(shown, true)
                y = y + 22
            else
                if id and not ic then O.want[id] = true end
                named = true
            end
        end
        if s.img and s.img ~= shown then vis(s.img, false) end
        s.img = shown
        local d = s.label
        if named then
            txt(d, spec.tag)
            pos(d, mx, y + 6)
            col(d, c)
            alp(d, fade)
            vis(d, true)
            y = y + 15
        else
            vis(d, false)
        end
        if fill >= 0 then
            d = s.barB
            rect(d, mx - 13, y, 26, 4)
            alp(d, fade)
            vis(d, true)
            d = s.barF
            rect(d, mx - 12, y + 1, fill, 2)
            col(d, c)
            alp(d, fade)
            vis(d, fill > 0)
            y = y + 6
        else
            vis(s.barB, false)
            vis(s.barF, false)
        end
        d = s.dist
        if Cfg.warn_distance then
            local label = D.DIST[metres]
            if not label then
                label = metres .. "m"
                D.DIST[metres] = label
            end
            txt(d, label)
            pos(d, mx, y + 6)
            col(d, c)
            alp(d, fade)
            vis(d, true)
        else
            vis(d, false)
        end
        return 1
    end

    local function hideWarns()
        for i = 1, #O.wslots do hideWarn(O.wslots[i]) end
        O.warnShown = 0
        O.warnOn = false
    end

    local function drawWarn(now)
        if now - O.meAt > 0.25 then
            O.meAt = now
            local me = O.me
            if not me or me.dropped then
                me = nil
                for i = 1, #list do
                    if list[i].isSelf then me = list[i] end
                end
                O.me = me
            end
            O.dead = me ~= nil and me.dead == true
        end
        if O.dead then
            if O.warnOn then hideWarns() end
            return
        end
        O.mode = (Cfg.warn_icon and 1 or 0) + (Cfg.warn_text and 2 or 0) + (Cfg.warn_distance and 4 or 0) + 8 * O.iconGen
        local shown = 0
        local nades, areas = O.nades, O.areas
        local po, da = Off.parent, O.debrisAddr
        local hold = O.warnShown >= 3 and R.frame % 2 or -1
        for i = 1, #nades do
            local it = nades[i]
            local s = it.wslot
            if not s and not it.done then
                s = warnSlot()
                it.wslot = s
            end
            if s then
                local x, y, z
                if not it.done and mr("uintptr", it.addr + po) == da then x, y, z = ipos(it) end
                if x and s.on and hold == i % 2 then
                    shown = shown + 1
                elseif x then
                    if it.fuse == nil then it.fuse = fuseOf(it.name) or false end
                    shown = shown + warnOne(it, x, y, z, it.fuse and (1 - (now - it.born) / it.fuse) or nil)
                else
                    hideWarn(s)
                end
            end
        end
        for i = 1, #areas do
            local it = areas[i]
            local s = it.wslot
            if not s then
                s = warnSlot()
                it.wslot = s
            end
            if s then
                if it.x and s.on and hold == (i + #nades) % 2 and (not it.life or now - it.born < it.life) then
                    shown = shown + 1
                elseif it.x then
                    if not it.life then
                        local ring = O.life[it.kind]
                        it.life = (not it.spec.fixed and ring and median(ring)) or it.spec.life
                    end
                    local left = 1 - (now - it.born) / it.life
                    if left > 0 then
                        shown = shown + warnOne(it, it.x, it.y, it.z, left)
                    else
                        hideWarn(s)
                    end
                else
                    hideWarn(s)
                end
            end
        end
        O.warnShown = shown
        O.warnOn = true
    end

    local function hideDrops()
        for i = 1, #O.slots do hideDrop(O.slots[i]) end
        O.dropOn = false
    end
    function E.otherFrame(now)
        O.shown = true
        if Cfg.warn and now - R.fitAt > 0.1 then
            R.fitAt = now
            if D.basis() then
                local x = R.bx + R.lx * 10 + R.rx * 3 + R.ux * 2
                local y = R.by + R.ly * 10 + R.ry * 3 + R.uy * 2
                local z = R.bz + R.lz * 10 + R.rz * 3 + R.uz * 2
                local sv, on = W2S(V3(x, y, z))
                if on then D.fit(x, y, z, sv.X, sv.Y, now) end
            end
        end
        if Cfg.drop then
            O.dropOn = true
            drawDrops()
        elseif O.dropOn then
            hideDrops()
        end
        if Cfg.warn then
            drawWarn(now)
        elseif O.warnOn then
            hideWarns()
        end
    end

    function E.otherHide()
        O.shown = false
        hideDrops()
        hideWarns()
    end

    function E.otherRemove()
        local all = O.all
        for i = 1, #all do
            local o = all[i].o
            pcall(function() o.Visible = false end)
            pcall(function() o:Remove() end)
        end
        O.all, O.slots, O.free, O.wslots, O.wfree = {}, {}, {}, {}, {}
    end

    local function accept(ic, data)
        if type(data) ~= "string" or #data < 32 or sub(data, 1, 4) ~= "\137PNG" then return false end
        local w, h = up(">I4I4", data, 17)
        if w < 1 or h < 1 or w > 4096 or h > 4096 then return false end
        local width = floor(14 * w / h + 0.5)
        if width < 6 then width = 6 elseif width > 64 then width = 64 end
        ic.data, ic.w, ic.h, ic.state = data, width, 14, "ok"
        width = floor(32 * w / h + 0.5)
        ic.ww = width < 8 and 8 or (width > 56 and 56 or width)
        O.iconGen = O.iconGen + 1
        return true
    end

    function E.iconOf(name)
        local w = WEAPON[name]
        local id = w and w[1]
        if not id then return nil end
        local ic = O.icons[id]
        if not ic then
            O.want[id] = true
            return nil
        end
        if ic.data then return ic end
        return nil
    end

    function O.iconStep(now)
        if not Cfg.get_icons then return false end
        if O.preload and next(O.want) == nil then O.preload = false end
        if not (Cfg.drop_icon or Cfg.warn_icon or Cfg.wicon or O.preload) then return false end
        for id in pairs(O.want) do
            local ic = O.icons[id]
            if not ic then
                ic = { state = "net", tries = 0, retryAt = 0 }
                O.icons[id] = ic
                local ok, data = pcall(function()
                    local path = Library.Folder .. "/Icons/" .. id .. ".txt"
                    if not isfile(path) then return nil end
                    local hex = readfile(path)
                    if type(hex) ~= "string" or #hex < 16 then return nil end
                    return (string.gsub(hex, "%x%x", function(h) return string.char(tonumber(h, 16)) end))
                end)
                if ok and accept(ic, data) then O.want[id] = nil end
                return true
            end
            if ic.state ~= "net" then
                O.want[id] = nil
                return false
            end
            if now - O.netAt >= (O.preload and 0 or 2) and now >= ic.retryAt then
                if not O.urls or (not O.urls[id] and now - O.urlsAt > 30) then
                    local ids = {}
                    for _, w in pairs(WEAPON) do ids[#ids + 1] = w[1] end
                    local ok, body = pcall(httpget, "https://thumbnails.roblox.com/v1/assets?assetIds=" .. table.concat(ids, ",") .. "&size=150x150&format=Png")
                    O.urls = O.urls or {}
                    if ok and type(body) == "string" then
                        for obj in string.gmatch(body, "{[^{}]*}") do
                            local target = string.match(obj, "\"targetId\"%s*:%s*(%d+)")
                            local url = string.match(obj, "\"imageUrl\"%s*:%s*\"([^\"]+)\"")
                            if target and url then O.urls[target] = url end
                        end
                    end
                    O.urlsAt = clock()
                    O.netAt = clock()
                    return true
                end
                local url = O.urls[id]
                local good = false
                if url then
                    local ok, data = pcall(httpget, url)
                    if ok and accept(ic, data) then
                        good = true
                        O.want[id] = nil
                        pcall(function()
                            local hex = string.gsub(data, ".", function(ch) return string.format("%02x", string.byte(ch)) end)
                            writefile(Library.Folder .. "/Icons/" .. id .. ".txt", hex)
                        end)
                    end
                end
                if not good then
                    ic.tries = ic.tries + 1
                    ic.retryAt = clock() + 5 * ic.tries
                    if ic.tries >= 4 then
                        ic.state = "failed"
                        O.want[id] = nil
                    end
                end
                O.netAt = clock()
                return true
            end
        end
        return false
    end

    for _, w in pairs(WEAPON) do
        if w[1] then O.want[tostring(w[1])] = true end
    end
    O.preload = true

    task.spawn(function()
        task.wait(0.2)
        while E.alive do
            local ok, busy = pcall(O.iconStep, clock())
            if not ok then E.report("icons: " .. tostring(busy)) end
            task.wait((O.preload and ok and busy) and 0 or (ok and busy and 0.05 or 0.25))
        end
    end)
end

local function NadeLogic()
    local sqrt, abs, floor, match, gsub, lower, find = math.sqrt, math.abs, math.floor, string.match, string.gsub, string.lower, string.find
    local L = { VERSION = 1, backed = {}, DEFAULTS = {} }
    L.SPOT_R, L.SPOT_KEEP, L.SPOT_Y = 0.5, 0.65, 1.0
    L.GROUP_R, L.GROUP_Y = 0.75, 1.5
    L.AIM_DEG, L.FEET = 0.25, 3
    L.MAX_SPOTS, L.MAX_AIMS = 8, 4
    L.GRENADES = {
        ["HE Grenade"] = { group = "he", tag = "HE" },
        ["Flashbang"] = { group = "flash", tag = "Flash" },
        ["Smoke Grenade"] = { group = "smoke", tag = "Smoke" },
        ["Molotov"] = { group = "fire", tag = "Molly" },
        ["Incendiary Grenade"] = { group = "fire", tag = "Molly" },
        ["Decoy Grenade"] = { group = "decoy", tag = "Decoy" },
    }

    local function num(v)
        return type(v) == "number" and v == v and v < 1e6 and v > -1e6
    end
    local function vec3(t)
        if type(t) ~= "table" then return nil end
        local x, y, z = t[1], t[2], t[3]
        if num(x) and num(y) and num(z) then return x, y, z end
        return nil
    end
    local function trim(s)
        if type(s) ~= "string" then return "" end
        return match(s, "^%s*(.-)%s*$") or ""
    end
    L.trim = trim

    function L.round(v, places)
        local m = 10 ^ places
        return floor(v * m + 0.5) / m
    end

    function L.heldName(equipped)
        if type(equipped) ~= "string" or equipped == "" then return nil end
        return match(equipped, "\"Name\":\"([^\"]*)\"")
    end

    function L.groupOf(name)
        local g = name and L.GRENADES[name]
        return g and g.group or nil
    end

    function L.fileName(map)
        if type(map) ~= "string" then return nil end
        local s = trim((gsub(map, "[^%w %-_]", "")))
        if s == "" then return nil end
        return s
    end

    function L.instruction(throw, crouch)
        local s = "THROW"
        if type(throw) == "string" and find(lower(throw), "jump", 1, true) then s = "JUMP THROW" end
        if crouch then s = "CROUCH + " .. s end
        return s
    end

    function L.inspect(entry, shift)
        if type(entry) ~= "table" then return nil end
        local x, y, z = vec3(entry.pos)
        local lx, ly, lz = vec3(entry.look)
        if not x or not lx then return nil end
        local len = sqrt(lx * lx + ly * ly + lz * lz)
        if len < 0.99 or len > 1.01 then return nil end
        local g = type(entry.grenade) == "string" and L.GRENADES[entry.grenade] or nil
        if not g or type(entry.throw) ~= "string" then return nil end
        local low = lower(entry.throw)
        local crouch = entry.crouch == true or find(low, "crouch", 1, true) ~= nil
        local to = trim(entry.to)
        if to == "" then to = trim(entry.from) end
        if to == "" then to = "?" end
        if shift then x, y, z = x + shift[1], y + shift[2], z + shift[3] end
        return {
            entry = entry, x = x, y = y, z = z, lx = lx / len, ly = ly / len, lz = lz / len,
            grenade = entry.grenade, group = g.group, tag = g.tag, crouch = crouch,
            jump = find(low, "jump", 1, true) ~= nil, throw = entry.throw,
            text = L.instruction(entry.throw, crouch), to = to, on = false,
        }
    end

    function L.rows(items, shift)
        local order = {}
        for i = 1, #items do
            local e = items[i]
            local created = type(e) == "table" and type(e.created) == "number" and e.created or 0
            order[i] = { entry = e, index = i, created = created }
        end
        table.sort(order, function(a, b)
            if a.created ~= b.created then return a.created < b.created end
            return a.index < b.index
        end)
        local seen, used, rows = {}, {}, {}
        for i = 1, #order do
            local o = order[i]
            local meta = L.inspect(o.entry, shift)
            local base
            if meta then
                base = meta.tag .. (meta.jump and " jump: " or ": ") .. meta.to
            else
                base = "(invalid)"
                if type(o.entry) == "table" then
                    local to = trim(o.entry.to)
                    if to == "" then to = trim(o.entry.from) end
                    if to ~= "" then base = "(invalid) " .. to end
                end
            end
            local n = (seen[base] or 0) + 1
            local row = n > 1 and (base .. " #" .. n) or base
            while used[row] do
                n = n + 1
                row = base .. " #" .. n
            end
            seen[base] = n
            used[row] = true
            rows[i] = { entry = o.entry, meta = meta, row = row, index = o.index }
        end
        return rows
    end

    function L.onSpot(m, x, y, z)
        local dx, dz, dy = x - m.x, z - m.z, y - m.y
        local lim = m.on and L.SPOT_KEEP or L.SPOT_R
        local on = dx * dx + dz * dz <= lim * lim and dy <= L.SPOT_Y and dy >= -L.SPOT_Y
        m.on = on
        return on
    end

    function L.aimDeg(dx, dy, fx, fy)
        local ax, ay = dx / fx, dy / fy
        return math.deg(math.atan(sqrt(ax * ax + ay * ay)))
    end

    function L.filter(rows, o)
        local range2 = o.range * o.range
        local gr2 = L.GROUP_R * L.GROUP_R
        local spots = {}
        for i = 1, #rows do
            local m = rows[i].meta
            if m then
                local pick = o.selected ~= nil and rows[i].entry == o.selected
                local dx, dy, dz = m.x - o.x, m.y - o.y, m.z - o.z
                local d2 = dx * dx + dy * dy + dz * dz
                local pass = (o.all or (o.group ~= nil and m.group == o.group)) and d2 <= range2
                if pass or pick then
                    local spot
                    for k = 1, #spots do
                        local s = spots[k]
                        local ax, az, ay = m.x - s.x, m.z - s.z, m.y - s.y
                        if ax * ax + az * az <= gr2 and abs(ay) <= L.GROUP_Y then
                            spot = s
                            break
                        end
                    end
                    if not spot then
                        spot = { x = m.x, y = m.y, z = m.z, fy = m.y - L.FEET, list = {}, d2 = d2, order = i, count = 0, groups = {}, tags = {} }
                        spots[#spots + 1] = spot
                    end
                    spot.count = spot.count + 1
                    if #spot.list < L.MAX_AIMS then
                        spot.list[#spot.list + 1] = m
                    elseif pick then
                        spot.list[L.MAX_AIMS] = m
                    end
                    if pick then spot.selected = true end
                    if not spot.groups[m.group] then
                        spot.groups[m.group] = true
                        spot.tags[#spot.tags + 1] = m.tag
                    end
                end
            end
        end
        if #spots > L.MAX_SPOTS then
            table.sort(spots, function(a, b)
                if (a.selected == true) ~= (b.selected == true) then return a.selected == true end
                if a.d2 ~= b.d2 then return a.d2 < b.d2 end
                return a.order < b.order
            end)
            for i = #spots, L.MAX_SPOTS + 1, -1 do spots[i] = nil end
            table.sort(spots, function(a, b) return a.order < b.order end)
        end
        for i = 1, #spots do
            local s = spots[i]
            local first = s.list[1]
            s.grenade = first.grenade
            if s.count > 1 then
                s.name = first.to .. " +" .. (s.count - 1)
            else
                s.name = first.to
            end
            local foreign = o.all or #s.tags > 1 or first.group ~= o.group
            s.prefix = foreign and (table.concat(s.tags, "/") .. " ") or ""
        end
        return spots
    end

    local function rotation(geometry)
        if type(geometry) ~= "string" then return nil end
        local parts = {}
        for field in string.gmatch(geometry, "[^|]+") do parts[#parts + 1] = field end
        if #parts < 13 then return nil end
        return table.concat(parts, "|", 5, 13)
    end

    function L.compareCheck(stored, cur)
        if type(stored) ~= "table" then return "ok", 0, 0, 0, nil end
        local sx, sy, sz = vec3(stored.ref)
        if not sx then return "ok", 0, 0, 0, nil end
        if type(cur) ~= "table" then cur = {} end
        local cx, cy, cz = vec3(cur.ref)
        if not cx then
            if type(stored.geometry) == "string" and stored.geometry == cur.geometry then return "ok", 0, 0, 0, nil end
            return "blocked", 0, 0, 0, "No map reference: lineups hidden"
        end
        local dx, dy, dz = cx - sx, cy - sy, cz - sz
        if abs(dx) <= 0.05 and abs(dy) <= 0.05 and abs(dz) <= 0.05 then
            local a, b = stored.fingerprint, cur.fingerprint
            if type(a) == "number" and type(b) == "number" and a ~= b then
                return "ok", 0, 0, 0, "Map has changed since saving"
            end
            return "ok", 0, 0, 0, nil
        end
        local ra, rb = rotation(stored.geometry), rotation(cur.geometry)
        if ra and rb and ra == rb then return "shift", dx, dy, dz, "Map moved: lineups shifted" end
        return "blocked", 0, 0, 0, "Map differs: lineups hidden"
    end

    function L.newEntry(c, to, throw, shift, seq, stamp, salt)
        local x, y, z = c.x, c.y, c.z
        if shift then x, y, z = x - shift[1], y - shift[2], z - shift[3] end
        local atan2 = math.atan2 or math.atan
        return {
            id = stamp .. "-" .. seq .. "-" .. salt,
            grenade = c.grenade, to = to, throw = throw,
            pos = { L.round(x, 3), L.round(y, 3), L.round(z, 3) },
            look = { L.round(c.lx, 6), L.round(c.ly, 6), L.round(c.lz, 6) },
            yaw = L.round(math.deg(atan2(-c.lx, -c.lz)), 3),
            pitch = L.round(math.deg(math.asin(c.ly > 1 and 1 or (c.ly < -1 and -1 or c.ly))), 3),
            crouch = c.crouch == true, created = stamp, builtin = false,
        }
    end

    function L.same(items, d)
        local x, y, z = vec3(d.pos)
        local lx, ly, lz = vec3(d.look)
        if not x or not lx then return false end
        for i = 1, #items do
            local e = items[i]
            if type(e) == "table" and e.grenade == d.grenade and e.throw == d.throw then
                local ex, ey, ez = vec3(e.pos)
                local ax, ay, az = vec3(e.look)
                if ex and ax and abs(ex - x) <= 0.05 and abs(ey - y) <= 0.05 and abs(ez - z) <= 0.05
                    and abs(ax - lx) <= 0.001 and abs(ay - ly) <= 0.001 and abs(az - lz) <= 0.001 then
                    return true
                end
            end
        end
        return false
    end

    function L.merge(items, defaults, map)
        local ids = {}
        for i = 1, #items do
            local e = items[i]
            if type(e) == "table" and e.id ~= nil then ids[tostring(e.id)] = true end
        end
        local added = 0
        for n = 1, #defaults do
            local d = defaults[n]
            local id = "d-" .. map .. "-" .. n
            if type(d) == "table" and not ids[id] and not L.same(items, d) then
                local e = {}
                for k, v in pairs(d) do e[k] = v end
                e.id, e.builtin = id, true
                if type(e.created) ~= "number" then e.created = n end
                items[#items + 1] = e
                ids[id] = true
                added = added + 1
            end
        end
        return added
    end

    function L.remove(items, entry)
        for i = #items, 1, -1 do
            if items[i] == entry then
                table.remove(items, i)
                return true
            end
        end
        return false
    end

    function L.load(io, map)
        local name = L.fileName(map)
        if not name then return nil end
        local store = {
            map = map, path = io.folder .. "/" .. name .. ".json", bak = io.folder .. "/" .. name .. ".bak.json",
            state = "new", readonly = false,
        }
        local ok, exists, text = pcall(function()
            if io.isfile(store.path) then return true, io.readfile(store.path) end
            return false, nil
        end)
        if not ok or (exists and type(text) ~= "string") then
            store.state = "bad"
            store.note = "Lineup file unreadable"
        elseif exists and trim(text) ~= "" then
            local okd, data = pcall(io.decode, text)
            if okd and type(data) == "table" and (data.lineups == nil or type(data.lineups) == "table") then
                store.state = "clean"
                store.text = text
                if type(data.version) ~= "number" then data.version = L.VERSION end
                if data.version > L.VERSION then
                    store.readonly = true
                    store.note = "Newer lineup file: read-only"
                end
                if type(data.lineups) ~= "table" then data.lineups = {} end
                if type(data.check) ~= "table" then data.check = nil end
                store.data = data
            else
                store.state = "bad"
                store.note = "Lineup file damaged: not touched"
            end
        end
        if not store.data then store.data = { version = L.VERSION, map = map, lineups = {} } end
        store.items = store.data.lineups
        return store
    end

    function L.save(io, store)
        if not store then return false, "no map" end
        if store.state == "bad" then return false, store.note or "lineup file is damaged" end
        if store.readonly then return false, "file is read-only (newer version)" end
        local oke, text = pcall(io.encode, store.data)
        if not oke or type(text) ~= "string" or text == "" then return false, "could not encode" end
        local okd, back = pcall(io.decode, text)
        local count = -1
        if okd and type(back) == "table" then
            count = type(back.lineups) == "table" and #back.lineups or 0
        end
        if count ~= #store.items then return false, "verify failed" end
        pcall(function()
            if not io.isfolder(io.folder) then io.makefolder(io.folder) end
        end)
        if store.state == "clean" and type(store.text) == "string" and L.backed[store.path] ~= store.text then
            pcall(io.writefile, store.bak, store.text)
        end
        local okw, err = pcall(io.writefile, store.path, text)
        if not okw then return false, "write failed: " .. tostring(err) end
        L.backed[store.path] = text
        store.text = text
        store.state = "clean"
        return true, nil
    end

    return L
end

local function EspNade(E)
    local mr, clock, floor, sqrt = memory_read, os.clock, math.floor, math.sqrt
    local Cfg, Off, D, R, W, LP = E.Cfg, E.Off, E.D, E.R, E.W, E.LP
    local ptr, vec, get, walk, attr, find1 = E.ptr, E.vec, E.get, E.walk, E.attr, E.find1
    local vis, rect, pos, col, txt, seg = D.vis, D.rect, D.pos, D.col, D.txt, D.seg
    local W2S, V3 = WorldToScreen, Vector3.new
    local UI = Shared.Nade
    local L = NadeLogic()
    local WHITE, BLACK, GOOD = Color3.fromRGB(255, 255, 255), Color3.fromRGB(0, 0, 0), Color3.fromRGB(110, 235, 110)
    local RING, RADIUS, STUD = 24, 0.9, 0.28
    local COS, SIN = {}, {}
    for i = 1, RING do
        local a = (i - 1) / RING * math.pi * 2
        COS[i], SIN[i] = math.cos(a) * RADIUS, math.sin(a) * RADIUS
    end
    local PX, PY, POK = {}, {}, {}
    local AIM = { m = {}, x = {}, y = {}, on = {}, ang = {}, ux = {}, uy = {} }
    local N = {
        shown = false, on = false, rows = {}, byRow = {}, near = {}, count = 0, drawable = 0,
        slots = {}, aims = {}, all = {}, checkState = "wait", checkAt = 0, checkTries = 0,
        mapAt = -10, instAt = -10, rootAt = -10, heldAt = 0, filterAt = 0, capAt = -10, seq = 0,
        basisAt = -10, dead = false, blocked = false,
    }
    E.N = N
    E.nade = false
    local Http = game:GetService("HttpService")
    local io = {
        folder = Library.Folder .. "/Lineups",
        isfile = isfile, readfile = readfile, writefile = writefile, isfolder = isfolder, makefolder = makefolder,
        encode = function(value) return Http:JSONEncode(value) end,
        decode = function(text) return Http:JSONDecode(text) end,
    }
    local function readPos(part) return part.Position end
    local function addrOf(inst) return inst.Address end

    local function say(where, text, toast)
        text = tostring(text)
        local label = where == "list" and UI.ListStatus or UI.Status
        if label then label:SetText(text) end
        if toast then
            pcall(function() Library:Notify({ Message = text, Delay = 3 }) end)
        end
    end

    local function createText()
        local p = N.pending
        if not p then return "Create lineup" end
        return p.meta.tag .. " captured" .. (p.crouch and " (crouch)" or "")
    end
    local function createShow(text, hold)
        N.createUntil = hold and (clock() + 3) or nil
        UI.CreateLabel:SetText(text or createText())
    end

    local function listStatus()
        if not N.map then
            say("list", "No map")
            return
        end
        local text = N.map .. ": " .. N.count .. (N.count == 1 and " lineup" or " lineups")
        if N.count > N.drawable then text = text .. ", " .. (N.count - N.drawable) .. " invalid" end
        if N.checkState == "blocked" then text = N.map .. ": hidden (map differs)" end
        local store = N.store
        if store and store.state == "bad" then text = N.map .. ": file damaged" end
        if store and store.readonly then text = text .. " (read-only)" end
        say("list", text)
    end

    local function rebuild(keep)
        local store = N.store
        local items = store and store.items or {}
        local rows = L.rows(items, N.shift)
        local byRow, drawable = {}, 0
        local list = UI.List
        list:Clear()
        for i = 1, #rows do
            local r = rows[i]
            byRow[r.row] = r
            list:AddValue(r.row)
            if r.meta then drawable = drawable + 1 end
        end
        N.rows, N.byRow, N.count, N.drawable = rows, byRow, #rows, drawable
        listStatus()
        keep = keep or N.selected
        N.selected = nil
        if keep ~= nil then
            for i = 1, #rows do
                if rows[i].entry == keep then
                    N.selected = keep
                    list:Select(rows[i].row)
                    break
                end
            end
        end
    end

    local function ownRoot()
        local p = N.prim
        if p then
            local x, y, z = vec(p + Off.pos)
            if x then return x, y, z end
        end
        N.rootBad = true
        return nil
    end

    local function rootFind()
        local chars = find1(workspace, "Characters")
        local model = chars and find1(chars, LP.Name)
        return model and find1(model, "HumanoidRootPart") or nil
    end

    local function rootResolve()
        N.rootBad = false
        N.rootAddr, N.prim = nil, nil
        if not Off.ready then return end
        local root = rootFind()
        if not root then return end
        local ok, a = pcall(addrOf, root)
        if ok and a then N.rootAddr, N.prim = a, ptr(a + Off.prim) end
    end

    local function helperOn()
        local toggle, key = UI.Helper, UI.HelperKey
        if not toggle or toggle:Get() ~= true then return false end
        if not key or not key.Key or key.Mode == "Always on" then return true end
        return key.State == true
    end
    local function overrideOn()
        local key = UI.FilterKey
        if not key then return false end
        return key.Mode == "Always on" or (key.Key ~= nil and key.State == true)
    end

    local function refilter()
        local x, y, z = ownRoot()
        local ready = N.on and N.map and x and (N.checkState == "ok" or N.checkState == "shift")
        if not ready then
            if #N.near > 0 then N.near = {} end
            return
        end
        local range = (tonumber(UI.Distance:Get()) or 30) / STUD
        N.near = L.filter(N.rows, {
            x = x, y = y, z = z, range = range, group = N.group, all = overrideOn(),
            selected = Window.Visible and N.selected or nil,
        })
    end

    local function readCheck()
        local inst = find1(workspace, "Map")
        if not inst then return nil end
        local geo = attr(inst, "MovementV2CanonicalGeometry")
        if geo == nil then geo = attr(workspace, "MovementV2CanonicalGeometry") end
        local fp = attr(inst, "MovementV2CollisionFingerprint")
        if fp == nil then fp = attr(workspace, "MovementV2CollisionFingerprint") end
        local cur = {}
        if type(geo) == "string" then cur.geometry = geo end
        if type(fp) == "number" then cur.fingerprint = fp end
        local ref = find1(find1(inst, "Reference"), "Reference")
        if ref then
            local ok, v = pcall(readPos, ref)
            if ok and v and v.X == v.X then cur.ref = { L.round(v.X, 4), L.round(v.Y, 4), L.round(v.Z, 4) } end
        end
        return cur
    end

    local function checkStep()
        local store = N.store
        if not store then return end
        local ok, cur = pcall(readCheck)
        if not ok then cur = nil end
        N.checkTries = N.checkTries + 1
        if (not cur or (not cur.ref and not cur.geometry)) and N.checkTries < 5 then return end
        N.cur = cur
        local state, dx, dy, dz, note = L.compareCheck(store.data.check, cur)
        N.checkState = state
        N.shift = state == "shift" and { dx, dy, dz } or nil
        rebuild()
        if note then say("list", note, true) end
    end

    local function loadMap(map)
        N.map = map
        N.store, N.shift, N.cur = nil, nil, nil
        N.checkState, N.checkAt, N.checkTries = "wait", 0, 0
        N.selected = nil
        N.near = {}
        if map then
            N.store = L.load(io, map)
            if not N.store then N.map = nil end
            local p = N.pending
            if p and p.map ~= map then
                N.pending, N.pendSpot = nil, nil
                createShow(nil, false)
                say("create", "Capture dropped: map changed", true)
            end
        end
        rebuild()
        local store = N.store
        if store and store.note then say("list", store.note, true) end
    end

    local function mapPoll(now, force)
        local name
        local h = W.ws
        if h and h.ok and not h.stale and not force and N.map then name = get(h, "Map") end
        if name == nil or name ~= N.map then name = attr(workspace, "Map") end
        if type(name) ~= "string" or name == "" then name = nil end
        if force or now - N.instAt >= 2 then
            N.instAt = now
            local inst = find1(workspace, "Map")
            local addr = nil
            if inst then
                local ok, a = pcall(addrOf, inst)
                if ok then addr = a end
            end
            if addr ~= N.mapAddr or (inst and N.mapName ~= name) then
                N.mapAddr = addr
                local mn = inst and attr(inst, "MapName") or nil
                N.mapName = (type(mn) == "string" and mn ~= "") and mn or nil
            end
        end
        local agreed = (name ~= nil and name == N.mapName) and name or nil
        if agreed ~= N.map then loadMap(agreed) end
    end

    local function heldPoll(now)
        local h = W.lp
        local eq, dead, spec
        if h and not h.ok and now - h.at > 0.2 then
            h = walk(LP.Address)
            W.lp = h
        end
        if h and h.ok then
            eq = get(h, "CurrentEquipped")
            if eq == nil and h.stale and now - h.at > 0.2 then
                h = walk(LP.Address)
                W.lp = h
                eq = get(h, "CurrentEquipped")
            end
            dead, spec = get(h, "Dead"), get(h, "IsSpectating")
        end
        local name = L.heldName(eq)
        local group = L.groupOf(name)
        if group then
            N.group, N.groupAt = group, now
        elseif N.group and now - (N.groupAt or 0) > 0.5 then
            N.group = nil
        end
        N.dead = dead == true or spec == true
        local gs = W.state
        N.blocked = gs == "Map Voting" or gs == "Game Ending"
    end

    local function sample()
        local root = rootFind()
        local cam = workspace.CurrentCamera
        if not root or not cam then return nil end
        local p = root.Position
        local cf = cam.CFrame
        if not p or not cf then return nil end
        local l, c = cf.LookVector, cf.Position
        return { x = p.X, y = p.Y, z = p.Z, lx = l.X, ly = l.Y, lz = l.Z, cy = c.Y }
    end

    local function refuse(why)
        createShow(why, true)
        say("create", why, true)
        return false, why
    end

    local function captureBegin(now)
        mapPoll(now, true)
        local gs = W.state
        if not N.map or gs == "Map Voting" or gs == "Game Ending" then return refuse("No map right now") end
        if attr(LP, "Dead") == true then return refuse("You are dead") end
        if attr(LP, "IsSpectating") == true then return refuse("You are spectating") end
        local held = L.heldName(attr(LP, "CurrentEquipped"))
        local spec = held and L.GRENADES[held]
        if not spec then return refuse("Not holding a grenade") end
        local oka, a = pcall(sample)
        if not oka or not a then return refuse("No character") end
        N.cap = { a = a, at = now, map = N.map, held = held, spec = spec }
        E.nade = true
        createShow("Hold still...", true)
        return true, "sampling"
    end

    local function captureEnd(c)
        if c.map ~= N.map then return refuse("No map right now") end
        local a = c.a
        local okb, b = pcall(sample)
        if not okb or not b then return refuse("No character") end
        if attr(LP, "Dead") == true then return refuse("You are dead") end
        local cur = L.heldName(attr(LP, "CurrentEquipped"))
        if cur ~= c.held then return refuse("Not holding a grenade") end
        local dx, dy, dz = b.x - a.x, b.y - a.y, b.z - a.z
        if dx * dx + dz * dz >= 0.0004 then return refuse("Moving: stand still") end
        if dy >= 0.02 or dy <= -0.02 or attr(LP, "IsJumping") == true then return refuse("In the air: stand still") end
        local ex, ey, ez = b.lx - a.lx, b.ly - a.ly, b.lz - a.lz
        if ex * ex + ey * ey + ez * ez > 2e-7 then return refuse("View moving: hold the aim") end
        local len = sqrt(b.lx * b.lx + b.ly * b.ly + b.lz * b.lz)
        if len < 0.99 or len > 1.01 then return refuse("No camera") end
        local held, spec = c.held, c.spec
        local crouch = (a.cy - a.y < 1.15 and b.cy - b.y < 1.15) or attr(LP, "IsCrouching") == true
        local p = {
            map = c.map, grenade = held, x = b.x, y = b.y, z = b.z, lx = b.lx / len, ly = b.ly / len, lz = b.lz / len,
            crouch = crouch, at = clock(),
        }
        p.meta = {
            x = p.x, y = p.y, z = p.z, lx = p.lx, ly = p.ly, lz = p.lz, grenade = held, group = spec.group, tag = spec.tag,
            crouch = crouch, text = L.instruction(UI.Throw:Get(), crouch), to = "NEW", on = false,
        }
        N.pending = p
        N.pendSpot = {
            x = p.x, y = p.y, z = p.z, fy = p.y - L.FEET, list = { p.meta }, count = 1, grenade = held,
            name = "NEW " .. spec.tag, prefix = "", preview = true,
        }
        createShow(nil, false)
        say("create", "Captured: name it, then save", true)
        return true, nil
    end

    local function guarded(fn, arg)
        local ok, good, why = pcall(fn, arg)
        if not ok then
            E.report(good)
            refuse("Capture failed")
            return false, tostring(good)
        end
        return good, why
    end

    function UI.OnCreate()
        local now = clock()
        if now - N.capAt < 0.3 or (N.cap and now - N.capAt < 2) then return end
        N.capAt = now
        N.cap = nil
        guarded(captureBegin, now)
    end

    local function captureStep(now)
        local c = N.cap
        if not c or now - c.at < 0.15 then return end
        N.cap = nil
        guarded(captureEnd, c)
    end

    function UI.OnSave()
        local p = N.pending
        if not p then
            say("create", "Nothing captured: press the key", true)
            return false
        end
        local store = N.store
        if not N.map or not store or p.map ~= N.map then
            say("create", "No map right now", true)
            return false
        end
        local to = L.trim(UI.To:Get())
        if to == "" then
            say("create", "Type To first", true)
            return false
        end
        if store.state == "bad" or store.readonly then
            say("create", store.note or "Lineup file is read-only", true)
            return false
        end
        if N.checkState == "blocked" or N.checkState == "wait" then
            say("create", N.checkState == "wait" and "Map check running: try again" or "Map differs: cannot save here", true)
            return false
        end
        N.seq = N.seq + 1
        local entry = L.newEntry(p, to, tostring(UI.Throw:Get()), N.shift, N.seq, os.time(), math.random(1000, 9999))
        store.items[#store.items + 1] = entry
        if store.data.check == nil and N.cur and (N.cur.ref or N.cur.geometry) then store.data.check = N.cur end
        local ok, why = L.save(io, store)
        if not ok then
            L.remove(store.items, entry)
            say("create", "Not saved: " .. tostring(why), true)
            return false
        end
        N.pending, N.pendSpot = nil, nil
        createShow(nil, false)
        rebuild(entry)
        refilter()
        say("create", "Saved: " .. to)
        return true
    end

    function UI.OnSelect(row)
        local r = row and N.byRow[row] or nil
        N.selected = r and r.entry or nil
        if not r then return end
        local m = r.meta
        if m then
            say("list", m.tag .. ", " .. m.throw .. (m.crouch and ", crouch" or ""))
        else
            say("list", "Invalid entry: delete only")
        end
    end

    function UI.OnDelete()
        local row = UI.List:Get()
        local r = row and N.byRow[row] or nil
        local store = N.store
        if not r or not store then
            say("list", "Select a lineup first", true)
            return false
        end
        if store.state == "bad" or store.readonly then
            say("list", store.note or "Lineup file is read-only", true)
            return false
        end
        local items, at = store.items, nil
        for i = 1, #items do
            if items[i] == r.entry then
                at = i
                break
            end
        end
        if at then
            table.remove(items, at)
            local ok, why = L.save(io, store)
            if not ok then
                table.insert(items, at, r.entry)
                say("list", "Not deleted: " .. tostring(why), true)
                return false
            end
        end
        N.selected = nil
        rebuild()
        refilter()
        say("list", "Deleted. " .. tostring(N.map) .. ": " .. N.count .. (N.count == 1 and " lineup" or " lineups"))
        return true
    end

    function UI.OnDefaults()
        local store = N.store
        if not N.map or not store then
            say("list", "No map", true)
            return false
        end
        local defaults = L.DEFAULTS[N.map]
        if type(defaults) ~= "table" or #defaults == 0 then
            say("list", N.map .. ": no built-in lineups yet", true)
            return false
        end
        if store.state == "bad" or store.readonly then
            say("list", store.note or "Lineup file is read-only", true)
            return false
        end
        local added = L.merge(store.items, defaults, N.map)
        if added == 0 then
            say("list", "Defaults already loaded", true)
            return true
        end
        local ok, why = L.save(io, store)
        rebuild()
        refilter()
        say("list", ok and ("Added " .. added .. " built-in lineups") or ("Added, not written: " .. tostring(why)), true)
        return ok
    end

    local function tickBody(now)
        if N.createUntil and now > N.createUntil then createShow(nil, false) end
        if N.cap then captureStep(now) end
        local p = N.pending
        if p then
            if now - p.at > 300 then
                N.pending, N.pendSpot = nil, nil
                createShow(nil, false)
                say("create", "Capture expired")
            else
                p.meta.text = L.instruction(UI.Throw:Get(), p.crouch)
            end
        end
        N.on = helperOn()
        if not N.on and #N.near > 0 then N.near = {} end
        local want = N.on or N.pending ~= nil or N.cap ~= nil
        E.nade = want
        if now - N.mapAt >= ((want or Window.Visible) and 1 or 3) then
            N.mapAt = now
            mapPoll(now, false)
            return
        end
        if N.map and N.checkState == "wait" and now - N.checkAt >= 1 then
            N.checkAt = now
            checkStep()
            return
        end
        if not want then return end
        if now - N.rootAt >= 1 or (N.rootBad and now - N.rootAt >= 0.2) then
            N.rootAt = now
            rootResolve()
            return
        end
        local ra = N.rootAddr
        if ra and N.prim and mr("uintptr", ra + Off.prim) ~= N.prim then N.rootBad = true end
        if now - N.heldAt >= 0.045 then
            N.heldAt = now
            heldPoll(now)
        end
        if now - N.filterAt >= 0.1 then
            N.filterAt = now
            refilter()
        end
    end

    function E.nadeTick(now)
        local ok, err = pcall(tickBody, now)
        if not ok then E.report(err) end
    end

    local function keep(d)
        N.all[#N.all + 1] = d
        return d
    end
    local function newSlot()
        local s = { on = false, ring = {} }
        for i = 1, RING do
            local d = keep(D.line())
            d.o.Thickness = 2
            s.ring[i] = d
        end
        s.dot = keep(D.square(true, WHITE))
        s.name = keep(D.text(13, true))
        s.info = keep(D.text(13, true))
        N.slots[#N.slots + 1] = s
        return s
    end
    local function newAim()
        local a = { on = false, arrow = {} }
        a.o = keep(D.square(false, BLACK))
        a.m = keep(D.square(false, WHITE))
        a.i = keep(D.square(false, BLACK))
        a.c = keep(D.square(true, WHITE))
        a.to = keep(D.text(13, true))
        a.ins = keep(D.text(13, true))
        for i = 1, 3 do
            local d = keep(D.line())
            d.o.Thickness = 2
            a.arrow[i] = d
        end
        N.aims[#N.aims + 1] = a
        return a
    end

    local function hideLabel(s)
        vis(s.name, false)
        vis(s.info, false)
        if s.img then vis(s.img, false) end
    end
    local function hideSpot(s)
        s.sp = nil
        if not s.on then return end
        s.on = false
        local ring = s.ring
        for i = 1, RING do vis(ring[i], false) end
        vis(s.dot, false)
        hideLabel(s)
    end
    local function hideAim(a)
        if not a.on then return end
        a.on = false
        vis(a.o, false)
        vis(a.m, false)
        vis(a.i, false)
        vis(a.c, false)
        vis(a.to, false)
        vis(a.ins, false)
        for i = 1, 3 do vis(a.arrow[i], false) end
    end

    local function drawSpot(s, sp, x, y, z, any, accent)
        s.sp, s.any = sp, any
        local cx, cy, cz = sp.x, sp.fy, sp.z
        local dx, dy, dz = cx - R.cx, cy - R.cy, cz - R.cz
        local camd = sqrt(dx * dx + dy * dy + dz * dz)
        local sv, on = W2S(V3(cx, cy, cz))
        if not on and camd > 10 then
            hideSpot(s)
            s.sp = sp
            return
        end
        s.on = true
        local color = any and GOOD or ((sp.selected or sp.preview) and WHITE or accent)
        local step = camd > 50 and 2 or 1
        local count = RING / step
        for k = 1, count do
            local i = (k - 1) * step + 1
            local pv, pon = W2S(V3(cx + COS[i], cy, cz + SIN[i]))
            POK[k] = pon
            if pon then PX[k], PY[k] = floor(pv.X + 0.5), floor(pv.Y + 0.5) end
        end
        local ring = s.ring
        for k = 1, count do
            local b = k % count + 1
            local d = ring[k]
            if POK[k] and POK[b] then
                seg(d, PX[k], PY[k], PX[b], PY[b])
                col(d, color)
                vis(d, true)
            else
                vis(d, false)
            end
        end
        for k = count + 1, RING do vis(ring[k], false) end
        if not on then
            vis(s.dot, false)
            hideLabel(s)
            return
        end
        local sx, sy = floor(sv.X + 0.5), floor(sv.Y + 0.5)
        local d = s.dot
        rect(d, sx - 1, sy - 1, 3, 3)
        col(d, color)
        vis(d, true)
        if any then
            hideLabel(s)
            return
        end
        local ex, ey, ez = sp.x - x, sp.y - y, sp.z - z
        local metres = floor(sqrt(ex * ex + ey * ey + ez * ez) * STUD + 0.5)
        local yy = sy - 34
        local ic = Cfg.get_icons and E.iconOf and E.iconOf(sp.grenade) or nil
        local prefix = ic and "" or sp.prefix
        if s.im ~= metres or s.ip ~= prefix then
            s.im, s.ip = metres, prefix
            s.it = prefix .. metres .. "m"
        end
        if ic then
            local di = s.img
            if not di then
                local o = Drawing.new("Image")
                o.Visible = false
                o.ZIndex = 998
                di = keep({ o = o, vis = false })
                s.img = di
            end
            if s.imgOf ~= ic then
                s.imgOf = ic
                di.o.Data = ic.data
            end
            yy = sy - 50
            rect(di, sx - floor(ic.w / 2), yy, ic.w, ic.h)
            col(di, color)
            vis(di, true)
            yy = yy + 16
        elseif s.img then
            vis(s.img, false)
        end
        d = s.name
        txt(d, sp.name)
        pos(d, sx, yy + 6)
        col(d, sp.selected and accent or WHITE)
        vis(d, true)
        d = s.info
        txt(d, s.it)
        pos(d, sx, yy + 20)
        vis(d, true)
    end

    local function drawAims(count, accent, now)
        local aims = N.aims
        if count == 0 then
            for i = 1, #aims do hideAim(aims[i]) end
            N.aimed = false
            return
        end
        local vw, vh = E.vw or 1920, E.vh or 1080
        local hx, hy = vw / 2, vh / 2
        if now - R.fitAt > 0.25 then
            R.fitAt = now
            if D.basis() then
                local fx3 = R.bx + R.lx * 10 + R.rx * 3 + R.ux * 2
                local fy3 = R.by + R.ly * 10 + R.ry * 3 + R.uy * 2
                local fz3 = R.bz + R.lz * 10 + R.rz * 3 + R.uz * 2
                local fv, fon = W2S(V3(fx3, fy3, fz3))
                if fon then D.fit(fx3, fy3, fz3, fv.X, fv.Y, now) end
            end
        end
        local fy = R.fy or hy / 0.7002075
        local fx = R.fx or fy * 1.256
        local best, bestAng = 0, 1e9
        for i = 1, count do
            local m = AIM.m[i]
            local sv, on = W2S(V3(R.cx + m.lx * 1000, R.cy + m.ly * 1000, R.cz + m.lz * 1000))
            local ang
            if on then
                AIM.x[i], AIM.y[i] = floor(sv.X + 0.5), floor(sv.Y + 0.5)
                ang = L.aimDeg(sv.X - hx, sv.Y - hy, fx, fy)
            else
                if now - N.basisAt > 0.03 then
                    N.basisAt = now
                    N.basisOk = D.basis()
                end
                ang = 180
                AIM.ux[i], AIM.uy[i] = 0, 1
                if N.basisOk then
                    local rx = m.lx * R.rx + m.ly * R.ry + m.lz * R.rz
                    local uy = m.lx * R.ux + m.ly * R.uy + m.lz * R.uz
                    local zz = m.lx * R.lx + m.ly * R.ly + m.lz * R.lz
                    local len = sqrt(rx * rx + uy * uy)
                    if len > 1e-4 then AIM.ux[i], AIM.uy[i] = rx / len, -uy / len end
                    if zz > 1 then zz = 1 elseif zz < -1 then zz = -1 end
                    ang = math.deg(math.acos(zz))
                    if ang < 2 then ang = 2 end
                end
            end
            AIM.on[i], AIM.ang[i] = on, ang
            if ang < bestAng then best, bestAng = i, ang end
        end
        N.aimed = bestAng <= L.AIM_DEG
        for i = 1, count do
            local m = AIM.m[i]
            local a = aims[i] or newAim()
            a.on = true
            local near = i == best
            if AIM.on[i] then
                local mx, my = AIM.x[i], AIM.y[i]
                local aimed = near and N.aimed
                local c = aimed and GOOD or accent
                local d = a.o
                rect(d, mx - 5, my - 5, 11, 11)
                vis(d, true)
                d = a.m
                rect(d, mx - 4, my - 4, 9, 9)
                col(d, c)
                vis(d, true)
                d = a.i
                rect(d, mx - 3, my - 3, 7, 7)
                vis(d, true)
                d = a.c
                if aimed then
                    rect(d, mx - 1, my - 1, 3, 3)
                    col(d, c)
                    vis(d, true)
                else
                    vis(d, false)
                end
                d = a.to
                txt(d, m.to)
                pos(d, mx, my + 16)
                col(d, aimed and GOOD or WHITE)
                vis(d, true)
                d = a.ins
                if near then
                    txt(d, m.text)
                    pos(d, mx, my + 30)
                    col(d, aimed and GOOD or WHITE)
                    vis(d, true)
                else
                    vis(d, false)
                end
                for k = 1, 3 do vis(a.arrow[k], false) end
            else
                vis(a.o, false)
                vis(a.m, false)
                vis(a.i, false)
                vis(a.c, false)
                vis(a.ins, false)
                local ux, uy = AIM.ux[i], AIM.uy[i]
                local tx, ty = floor(hx + ux * 115 + 0.5), floor(hy + uy * 115 + 0.5)
                local bx, by = hx + ux * 105, hy + uy * 105
                local d = a.arrow[1]
                seg(d, floor(hx + ux * 90 + 0.5), floor(hy + uy * 90 + 0.5), tx, ty)
                col(d, accent)
                vis(d, true)
                d = a.arrow[2]
                seg(d, floor(bx - uy * 6 + 0.5), floor(by + ux * 6 + 0.5), tx, ty)
                col(d, accent)
                vis(d, true)
                d = a.arrow[3]
                seg(d, floor(bx + uy * 6 + 0.5), floor(by - ux * 6 + 0.5), tx, ty)
                col(d, accent)
                vis(d, true)
                local whole = floor(AIM.ang[i] + 0.5)
                if a.om ~= m or a.oa ~= whole then
                    a.om, a.oa = m, whole
                    a.ot = m.to .. " " .. whole .. DEGREE
                end
                d = a.to
                txt(d, a.ot)
                pos(d, floor(hx + ux * 135 + 0.5), floor(hy + uy * 135 + 0.5) + 6)
                col(d, WHITE)
                vis(d, true)
            end
        end
        for i = count + 1, #aims do hideAim(aims[i]) end
    end

    local function hideAll()
        local slots, aims = N.slots, N.aims
        for i = 1, #slots do hideSpot(slots[i]) end
        for i = 1, #aims do hideAim(aims[i]) end
        N.aimed = false
    end

    local function frameBody(now)
        local x, y, z
        if N.map and not N.dead and not N.blocked then x, y, z = ownRoot() end
        if not x then
            hideAll()
            return
        end
        local spots, pend = N.near, N.pendSpot
        local n = #spots
        local total = n + (pend and 1 or 0)
        local hold = total >= 3 and R.frame % 2 or -1
        local accent = Library.Theme.Default.Accent or WHITE
        local slots = N.slots
        local count, built = 0, false
        for i = 1, total do
            local sp = i <= n and spots[i] or pend
            local list = sp.list
            local any = false
            for k = 1, #list do
                local m = list[k]
                if L.onSpot(m, x, y, z) then
                    any = true
                    if count < L.MAX_AIMS then
                        count = count + 1
                        AIM.m[count] = m
                    end
                end
            end
            local s = slots[i]
            if not s and not built and #slots == i - 1 then
                s = newSlot()
                built = true
            end
            if s and not (s.sp == sp and s.any == any and hold == i % 2) then
                drawSpot(s, sp, x, y, z, any, accent)
            end
        end
        for i = total + 1, #slots do hideSpot(slots[i]) end
        drawAims(count, accent, now)
    end

    function E.nadeFrame(now)
        N.shown = true
        local ok, err = pcall(frameBody, now)
        if not ok then
            E.report(err)
            pcall(hideAll)
        end
    end

    function E.nadeHide()
        N.shown = false
        hideAll()
    end

    function E.nadeRemove()
        local all = N.all
        for i = 1, #all do
            local o = all[i].o
            pcall(function() o.Visible = false end)
            pcall(function() o:Remove() end)
        end
        N.all, N.slots, N.aims = {}, {}, {}
        for _, name in ipairs({ "OnCreate", "OnSave", "OnSelect", "OnDelete", "OnDefaults" }) do UI[name] = nil end
    end

end

local function EspSkins(E)
    local mr, mw, up, clock, floor = memory_read, memory_write, string.unpack, os.clock, math.floor
    local find, match, sub, fmt = string.find, string.match, string.sub, string.format
    local Off, attr = E.Off, E.attr
    local UI = Shared.Skins
    if type(UI) ~= "table" or not UI.Selector or not UI.Status then return end
    local Data = UI.Data
    local LO, HI, TWO32 = 0x10000, 0x7FFFFFFFFFFF, 4294967296
    local O = {}
    local WEARS = { "Factory New", "Minimal Wear", "Field-Tested", "Well-Worn", "Battle-Scarred" }
    local RANK = {}
    local function wearKey(name)
        return string.lower((string.gsub(tostring(name), "[^%a]", "")))
    end
    for i = 1, #WEARS do RANK[wearKey(WEARS[i])] = i end
    local DEFAULT = { ["T Knife"] = true, ["CT Knife"] = true }
    local TEAMKNIFE = { ["Terrorists"] = "T Knife", ["Counter-Terrorists"] = "CT Knife" }
    local GATED = { draw = true, side = true, spawn = true }
    local KNIFE = {}
    for _, name in ipairs(Data.Knives) do KNIFE[name] = true end
    for _, name in ipairs(Data.Blades or {}) do KNIFE[name] = true end
    local K = {}
    local G = {}
    local DIR = Library.Folder .. "/Skins"
    local PATH = DIR .. "/journal.txt"
    local KICK = DIR .. "/kick.txt"
    local STOP = {}
    local WHY = {
        own = "Only your own knife type works",
        used = "Knife model is already in use",
        load = "Skin not loaded yet - retrying",
        hold = "Hold this weapon once first",
        folder = "Skin folder missing - retrying",
        refused = "Swap refused - retrying",
        knifeload = "Knife model not loaded yet",
        kniferefused = "Knife swap refused - retrying",
        draw = "Waiting - take the knife out once",
        side = "Waiting - sides just switched",
        spawn = "Waiting for your next spawn",
    }
    local S = {
        started = false, dead = false, stopReq = false, inTick = false, failed = false,
        desired = {}, applied = {}, equipped = {}, hint = {}, sure = {}, shown = {}, stale = {}, same = {},
        retry = {}, why = {}, map = {}, knives = {}, catalog = {},
        root = nil, feedOk = false, feedAt = -10, feedTries = 0, offsetsOk = false, offsetFails = 0, world = 0,
        journalChecked = false, empty = #Data.Guns == 0 and #Data.Knives == 0, heldAddr = 0, changed = false, text = nil,
        checkAt = -10, recAt = -10, validAt = -10, noteUntil = -10,
        still = {}, hold = {}, drawn = {}, purged = {}, offAt = {}, camIgnore = {}, camModels = {},
        camAddr = 0, stashAddr = 0, ownView = false, gen = 0, knifeWait = false, wake = false, inQuick = false,
        kick = { off = false, done = 0, idx = 0, opp = false, char = 0, chars = {}, fails = 0, failAt = -10, loaded = false },
    }
    E.skin = S

    local function tell(text)
        if E.tell then
            E.tell(text)
        else
            warn("Blox Strike: " .. text)
        end
    end

    local function note(text, hold)
        S.note = text
        S.noteUntil = clock() + (hold or 6)
    end

    local function rp(a)
        return mr("uintptr", a) or 0
    end

    local function wp(a, v)
        mw("uintptr", a, v)
    end

    local function rb(a)
        return mr("byte", a) or 0
    end

    local function okp(p)
        return p ~= nil and p > LO and p < HI
    end

    local function ptrOrZero(p)
        return p == 0 or okp(p)
    end

    local function bytes(a, n)
        local b = mr("buffer", a, n)
        if type(b) == "string" and #b >= n then return sub(b, 1, n) end
        local t = {}
        for i = 0, n - 1 do
            t[i + 1] = string.char(rb(a + i))
        end
        return table.concat(t)
    end

    local sliceAt = clock()
    local function rest()
        if S.inTick and clock() - sliceAt > 0.0015 then
            task.wait()
            sliceAt = clock()
            if S.stopReq or not E.alive then error(STOP, 0) end
        end
    end
    local function breathe()
        if S.inTick and clock() - sliceAt > 0.004 then
            task.wait()
            sliceAt = clock()
            if S.stopReq or not E.alive then error(STOP, 0) end
        end
    end

    local nameCache = {}
    local nameCacheAt = clock()

    local function stdstr(p)
        local s = E.str(p)
        if not s or s == "" or #s > 128 then return nil end
        return s
    end

    local function nameFresh(inst)
        if not okp(inst) then return "" end
        local np = rp(inst + O.name)
        if not okp(np) then return "" end
        return stdstr(np) or ""
    end

    local function nameOf(inst)
        if not okp(inst) then return "" end
        local np = rp(inst + O.name)
        if not okp(np) then return "" end
        local c = nameCache[np]
        if c then return c end
        local s = stdstr(np) or ""
        if s ~= "" then nameCache[np] = s end
        return s
    end

    local function readVec(parent)
        if not okp(parent) then return nil end
        local start = rp(parent + O.kids)
        if not okp(start) then return nil end
        local b, e, c = rp(start), rp(start + 8), rp(start + 16)
        if not okp(b) or e < b or c < e or (e - b) % 16 ~= 0 then return nil end
        local n = (e - b) / 16
        if n > 4096 then return nil end
        return { start = start, b = b, e = e, n = n }
    end

    local function kids(parent)
        local h = readVec(parent)
        if not h then return nil end
        local t = {}
        if h.n == 0 then return t, h end
        local raw = mr("buffer", h.b, h.n * 16)
        if type(raw) == "string" and #raw >= h.n * 16 then
            for i = 0, h.n - 1 do
                local lo, hi = up("<I4I4", raw, i * 16 + 1)
                local p = lo + hi * TWO32
                if okp(p) then t[#t + 1] = p end
            end
        else
            for i = 0, h.n - 1 do
                local p = rp(h.b + i * 16)
                if okp(p) then t[#t + 1] = p end
            end
        end
        return t, h
    end

    local function children(parent)
        local out = {}
        local list = kids(parent)
        if not list then return out end
        for i = 1, #list do
            local n = nameOf(list[i])
            if n ~= "" then out[#out + 1] = { addr = list[i], name = n } end
        end
        return out
    end

    local function findChild(parent, name)
        local list = kids(parent)
        if not list then return 0 end
        for i = 1, #list do
            if nameOf(list[i]) == name then return list[i] end
        end
        return 0
    end

    local function parentOf(inst)
        if not okp(inst) then return 0 end
        return rp(inst + O.parent)
    end

    local function swapKids(a, b)
        if not okp(a) or not okp(b) or a == b then return nil end
        local cs = O.kids
        local a0, a1 = rp(a + cs), rp(a + cs + 8)
        local b0, b1 = rp(b + cs), rp(b + cs + 8)
        if not okp(a0) or not okp(b0) or a0 == b0 or not ptrOrZero(a1) or not ptrOrZero(b1) then return nil end
        local ka, kb = kids(a), kids(b)
        if not ka or not kb or #ka == 0 or #kb == 0 then return nil end
        wp(a + cs, b0)
        wp(a + cs + 8, b1)
        wp(b + cs, a0)
        wp(b + cs + 8, a1)
        for i = 1, #kb do wp(kb[i] + O.parent, a) end
        for i = 1, #ka do wp(ka[i] + O.parent, b) end
        return { a = a, b = b, ka = a0, kb = b0, ea = a1, eb = b1 }
    end

    local function undoKids(a, b, ka, kb, ea, eb)
        if not okp(a) or not okp(b) or not okp(ka) or not okp(kb) or not ptrOrZero(ea) or not ptrOrZero(eb) then return false end
        local cs = O.kids
        if rp(a + cs) ~= kb or rp(b + cs) ~= ka then return false end
        local la, lb = kids(a) or {}, kids(b) or {}
        wp(a + cs, ka)
        wp(a + cs + 8, ea)
        wp(b + cs, kb)
        wp(b + cs + 8, eb)
        for i = 1, #la do wp(la[i] + O.parent, b) end
        for i = 1, #lb do wp(lb[i] + O.parent, a) end
        return true
    end

    local function slotOf(parent, child)
        local h = readVec(parent)
        if not h then return nil end
        for i = 0, h.n - 1 do
            if rp(h.b + i * 16) == child then return h.b + i * 16 end
        end
        return nil
    end

    local function swapSlots(x, y)
        if not okp(x) or not okp(y) or x == y then return nil end
        local px, py = parentOf(x), parentOf(y)
        if not okp(px) or not okp(py) or px == py then return nil end
        local sx, sy = slotOf(px, x), slotOf(py, y)
        if not sx or not sy then return nil end
        local cx, cy = rp(sx + 8), rp(sy + 8)
        if not okp(cx) or not okp(cy) then return nil end
        wp(sx, y)
        wp(sx + 8, cy)
        wp(sy, x)
        wp(sy + 8, cx)
        wp(x + O.parent, py)
        wp(y + O.parent, px)
        return { x = x, y = y, px = px, py = py }
    end

    local function undoSlots(x, y, px, py)
        if not okp(x) or not okp(y) then return false end
        if parentOf(x) ~= py or parentOf(y) ~= px then return false end
        return swapSlots(x, y) ~= nil
    end

    local function textureAt(inst, off)
        local p = rp(inst + off)
        if not okp(p) then return nil end
        local raw = mr("buffer", p, 64)
        if type(raw) == "string" and #raw >= 3 then
            if sub(raw, 1, 3) ~= "rbx" then return nil end
            return match(raw, "^[ -~]+")
        end
        if rb(p) ~= 114 or rb(p + 1) ~= 98 or rb(p + 2) ~= 120 then return nil end
        local t = {}
        for i = 0, 63 do
            local c = rb(p + i)
            if c < 32 or c > 126 then break end
            t[#t + 1] = string.char(c)
        end
        return table.concat(t)
    end

    local function textureOf(inst)
        return textureAt(inst, O.tex)
    end

    local function writeJournal()
        local lines = {}
        for _, rec in pairs(S.applied) do
            lines[#lines + 1] = fmt("K %x %x %x %x %x %x", rec.a, rec.b, rec.ka, rec.kb, rec.ea, rec.eb)
            if rec.model then
                lines[#lines + 1] = fmt("S %x %x %x %x", rec.model.x, rec.model.y, rec.model.px, rec.model.py)
            end
            if rec.anim then
                local n = rec.anim
                lines[#lines + 1] = fmt("K %x %x %x %x %x %x", n.a, n.b, n.ka, n.kb, n.ea, n.eb)
            end
        end
        if #lines == 0 then
            local ok, there = pcall(isfile, PATH)
            if ok and there then pcall(delfile, PATH) end
            return
        end
        pcall(function()
            if not isfolder(Library.Folder) then makefolder(Library.Folder) end
            if not isfolder(DIR) then makefolder(DIR) end
        end)
        local head = fmt("%s\nO %x %x\n", tostring(game.JobId), O.kids, O.parent)
        pcall(writefile, PATH, head .. table.concat(lines, "\n") .. "\n")
    end

    local function undoJournal(path)
        local okf, there = pcall(isfile, path)
        if not okf or not there then return 0 end
        local ok, text = pcall(readfile, path)
        pcall(delfile, path)
        if not ok or type(text) ~= "string" then return 0 end
        local lines = {}
        for line in string.gmatch(text, "[^\r\n]+") do lines[#lines + 1] = line end
        if #lines < 3 or lines[1] ~= tostring(game.JobId) then return 0 end
        local o = {}
        for v in string.gmatch(sub(lines[2], 3), "%x+") do o[#o + 1] = tonumber(v, 16) end
        if sub(lines[2], 1, 2) ~= "O " or #o ~= 2 then return 0 end
        if o[1] <= 0 or o[1] >= 0x1000 or o[2] <= 0 or o[2] >= 0x1000 or o[1] % 8 ~= 0 or o[2] % 8 ~= 0 then return 0 end
        local keepC, keepP = O.kids, O.parent
        O.kids, O.parent = o[1], o[2]
        local undone = 0
        for i = #lines, 3, -1 do
            local p = {}
            for v in string.gmatch(sub(lines[i], 3), "%x+") do p[#p + 1] = tonumber(v, 16) end
            local kind = sub(lines[i], 1, 1)
            local good, done = false, false
            if kind == "K" and #p == 6 then
                good, done = pcall(undoKids, p[1], p[2], p[3], p[4], p[5], p[6])
            elseif kind == "S" and #p == 4 then
                good, done = pcall(undoSlots, p[1], p[2], p[3], p[4])
            end
            if good and done then undone = undone + 1 end
        end
        O.kids, O.parent = keepC, keepP
        return undone
    end

    local function resolve()
        local r = { datamodel = game.Address or 0, storage = 0, assets = 0, skins = 0 }
        local rs = game:GetService("ReplicatedStorage")
        local assets = rs and rs:FindFirstChild("Assets")
        local skins = assets and assets:FindFirstChild("Skins")
        if not skins then return r end
        r.storage, r.assets, r.skins = rs.Address or 0, assets.Address or 0, skins.Address or 0
        if not okp(r.storage) or not okp(r.assets) or not okp(r.skins) then r.skins = 0 end
        return r
    end

    local function rootValid(r)
        return r ~= nil and r.skins ~= 0
    end

    local function stillValid(r)
        if not rootValid(r) then return false end
        if r.datamodel ~= (game.Address or 0) then return false end
        if parentOf(r.skins) ~= r.assets or parentOf(r.assets) ~= r.storage then return false end
        if O.name then return nameFresh(r.skins) == "Skins" end
        return true
    end

    local function hasAddr(list, addr)
        if not list then return false end
        for i = 1, #list do
            if list[i] == addr then return true end
        end
        return false
    end

    local function validateOffsets(r)
        if parentOf(r.skins) ~= r.assets or parentOf(r.assets) ~= r.storage then return false, "parent" end
        local rs = game:GetService("ReplicatedStorage")
        local assets = rs and rs:FindFirstChild("Assets")
        local skins = assets and assets:FindFirstChild("Skins")
        if not skins or assets.Address ~= r.assets or skins.Address ~= r.skins then return false, "moved" end
        if not hasAddr(kids(r.assets), r.skins) then return false, "children" end
        local weapons = kids(r.skins)
        local api = skins:GetChildren()
        if not weapons or #weapons == 0 or #api == 0 then return false, "wait" end
        if #weapons ~= #api then return false, "children" end
        local nameOff = Off.fname or 0x68
        O.name = nameOff
        if nameFresh(r.skins) ~= "Skins" or nameFresh(api[1].Address) ~= api[1].Name then
            O.name = nil
            return false, "name"
        end
        for i = 1, #weapons do
            local skinFolders = kids(weapons[i])
            if skinFolders then
                for k = 1, #skinFolders do
                    local wears = kids(findChild(skinFolders[k], "Camera"))
                    if wears then
                        for w = 1, #wears do
                            local parts = kids(wears[w])
                            if parts and #parts > 0 then
                                if Off.fcolormap then
                                    if textureAt(parts[1], Off.fcolormap) then
                                        O.tex = Off.fcolormap
                                        return true
                                    end
                                    return false, "texture"
                                end
                                for off = 0x80, 0x200, 8 do
                                    if textureAt(parts[1], off) then
                                        O.tex = off
                                        return true
                                    end
                                end
                                return false, "texture"
                            end
                        end
                    end
                end
            end
        end
        return false, "wait"
    end

    local function wearRank(name)
        return RANK[wearKey(name)] or 99
    end

    local function wearOrder(x, y)
        local rx, ry = wearRank(x), wearRank(y)
        if rx ~= ry then return rx < ry end
        local ex, ey = WEARS[rx] == x, WEARS[ry] == y
        if ex ~= ey then return ex end
        return x < y
    end

    local function catalogOf(weapon)
        local folder = findChild(S.root.skins, weapon)
        local h = readVec(folder)
        if not h then return nil end
        local c = S.catalog[weapon]
        if c and c.b == h.b and c.e == h.e and clock() - c.at < 60 then return c end
        c = { b = h.b, e = h.e, at = clock(), skins = {}, names = {} }
        local list = children(folder)
        for i = 1, #list do
            local cam = findChild(list[i].addr, "Camera")
            local wears = {}
            local wl = children(cam)
            for k = 1, #wl do
                local wh = readVec(wl[k].addr)
                if wh and wh.n > 0 then wears[#wears + 1] = wl[k].name end
            end
            table.sort(wears, wearOrder)
            if #wears > 0 then
                c.skins[list[i].name] = { addr = list[i].addr, camera = cam, wears = wears }
                c.names[#c.names + 1] = list[i].name
            end
            breathe()
        end
        table.sort(c.names, function(x, y)
            if (x == "Stock") ~= (y == "Stock") then return x == "Stock" end
            return x < y
        end)
        S.catalog[weapon] = c
        return c
    end

    local function wearFolder(weapon, skin, wear)
        return findChild(findChild(findChild(findChild(S.root.skins, weapon), skin), "Camera"), wear)
    end

    local function rankOfFloat(f)
        if f < 0.07 then return 1 end
        if f < 0.15 then return 2 end
        if f < 0.38 then return 3 end
        if f < 0.45 then return 4 end
        return 5
    end

    local function wantRank(quality)
        return rankOfFloat(1 - (tonumber(quality) or 100) / 100)
    end

    local function nearestWear(info, rank)
        local best, gap
        for i = 1, #info.wears do
            local d = math.abs(wearRank(info.wears[i]) - rank)
            if not gap or d < gap then best, gap = info.wears[i], d end
        end
        return best
    end

    local function gameWear(info, rank)
        local name = WEARS[rank]
        for i = 1, #info.wears do
            if info.wears[i] == name then return name end
        end
        for r = 1, #WEARS do
            for i = 1, #info.wears do
                if info.wears[i] == WEARS[r] then return WEARS[r] end
            end
        end
        return info.wears[1]
    end

    local function pickFolder(c, d)
        if not d.seed then
            if c.skins[d.base] then return d.base end
            return nil
        end
        for step = 0, d.top do
            local lo, hi = d.seed - step, d.seed + step
            if lo >= 1 and c.skins[d.base .. "_PATTERN_" .. lo] then return d.base .. "_PATTERN_" .. lo end
            if step > 0 and hi <= d.top and c.skins[d.base .. "_PATTERN_" .. hi] then return d.base .. "_PATTERN_" .. hi end
        end
        return nil
    end

    local function liveTextures(model)
        local out = {}
        local n = 0
        for _, holder in ipairs({ "Weapon", "WeaponL", "WeaponR" }) do
            local parts = kids(findChild(model, holder))
            if parts then
                for i = 1, #parts do
                    local list = kids(parts[i])
                    if list then
                        for k = 1, #list do
                            local tex = textureOf(list[k])
                            if tex then
                                out[nameOf(parts[i])] = tex
                                n = n + 1
                                break
                            end
                        end
                    end
                end
            end
        end
        if n == 0 then return nil end
        return out
    end

    local function folderMatches(folder, live)
        local parts = children(folder)
        if #parts == 0 then return false end
        for p = 1, #parts do
            local tex = textureOf(parts[p].addr)
            if tex == nil or live[parts[p].name] ~= tex then return false end
        end
        return true
    end

    local function matchSkin(info, live)
        local wl = children(info.camera)
        for k = 1, #wl do
            if folderMatches(wl[k].addr, live) then return wl[k].name end
        end
        return nil
    end

    local function matchFolder(weapon, live)
        local c = catalogOf(weapon)
        if not c then return nil end
        for i = 1, #c.names do
            local wear = matchSkin(c.skins[c.names[i]], live)
            if wear then return c.names[i], wear end
            breathe()
        end
        return nil
    end

    local function isKnife(name)
        return DEFAULT[name] or KNIFE[name] or find(name, "Knife", 1, true) ~= nil
    end

    local function setEquipped(weapon, skin, wear)
        local eq = S.equipped[weapon]
        if eq and eq.skin == skin and eq.wear == wear then return end
        S.equipped[weapon] = { skin = skin, wear = wear }
        S.retry[weapon] = nil
        S.changed = true
    end

    local function parseEquipped(text)
        if type(text) ~= "string" or #text < 10 or #text > 4096 then return nil end
        local body = match(text, "^%s*{(.*)}%s*$")
        if not body then return nil end
        body = string.gsub(body, "%b[]", "0")
        body = string.gsub(body, "%b{}", "0")
        local name = match(body, '"Name"%s*:%s*"(.-)"')
        local skin = match(body, '"Skin"%s*:%s*"(.-)"')
        local float = tonumber(match(body, '"Float"%s*:%s*([%-%d%.eE]+)') or "")
        if not name or not skin or name == "" or skin == "" then return nil end
        return name, skin, float
    end

    local function observeEquipped()
        local text = attr(E.LP, "CurrentEquipped")
        if text == S.ceText then return end
        if attr(E.LP, "Dead") == true then return end
        S.ceText = text
        S.ceName = nil
        local name, skin, float = parseEquipped(text)
        if not name then return end
        local c = catalogOf(name)
        local info = c and c.skins[skin]
        if not info then return end
        S.ceName = name
        if isKnife(name) then
            local team = attr(E.LP, "Team")
            local own = TEAMKNIFE[team]
            if own and not DEFAULT[name] then
                S.knives[team] = name
                S.ownKnife = name
            elseif own and name == own then
                if S.ownKnife and S.knives[team] == S.ownKnife then S.ownKnife = nil end
                S.knives[team] = name
            end
        end
        if #info.wears == 1 then
            S.sure[name] = true
            S.hint[name] = nil
            S.stale[name] = nil
            setEquipped(name, skin, info.wears[1])
            return
        end
        S.sure[name] = nil
        local old = S.hint[name]
        local wear = gameWear(info, rankOfFloat(float or 0))
        if not old or old.skin ~= skin or (old.wear ~= wear and not old.bad) then
            S.hint[name] = { skin = skin, wear = wear }
            local eq = S.equipped[name]
            if eq and eq.skin ~= skin then
                S.equipped[name] = nil
                S.changed = true
            end
            S.heldAddr = 0
            S.triedAddr = nil
        end
    end

    local function observeHeld()
        if attr(E.LP, "Dead") == true or attr(E.LP, "IsSpectating") == true then return end
        local cam = workspace.CurrentCamera
        local camAddr = cam and cam.Address or 0
        local list = kids(camAddr)
        if not list then return end
        local model = 0
        for i = 1, #list do
            if findChild(list[i], "Weapon") ~= 0 or findChild(list[i], "WeaponL") ~= 0 then
                model = list[i]
                break
            end
        end
        if model == 0 or model == S.heldAddr then return end
        if model == S.triedAddr and clock() - (S.triedAt or 0) < 2 then return end
        local weapon = nameOf(model)
        local held = S.ceName
        local rec = S.applied[weapon]
        local lag = false
        if held and weapon ~= "" and held ~= weapon and not (isKnife(held) and isKnife(weapon)) then
            if S.waitAddr ~= model then
                S.waitAddr = model
                S.waitAt = clock()
            end
            lag = clock() - S.waitAt < 3
        end
        if lag and not S.still[weapon] and not (rec and rec.cross) then return end
        S.triedAddr = model
        S.triedAt = clock()
        if weapon == "" then return end
        local live = liveTextures(model)
        if not live then return end
        local still = S.still[weapon]
        if still and (rec or not folderMatches(still.folder, live)) then
            S.still[weapon] = nil
            S.text = nil
        end
        if rec and folderMatches(rec.a, live) then
            S.heldAddr = model
            rec.guess = false
            rec.early = nil
            rec.plain = nil
            rec.seen = nil
            if not S.equipped[weapon] then S.equipped[weapon] = { skin = rec.fromSkin, wear = rec.fromWear } end
            S.shown[weapon] = true
            return
        end
        if S.still[weapon] then
            S.heldAddr = model
            return
        end
        if rec and folderMatches(rec.b, live) then
            S.heldAddr = model
            S.shown[weapon] = false
            rec.early = nil
            rec.plain = model
            rec.seen = nil
            if lag then
                rec.oldModel = rec.oldModel or model
                return
            end
            if rec.oldModel == nil then
                rec.oldModel = model
            elseif rec.oldModel ~= model and not rec.cross and not S.sure[weapon] then
                local hint = S.hint[weapon]
                if not hint then
                    S.equipped[weapon] = { skin = rec.skin, wear = rec.wear }
                    S.changed = true
                elseif not S.equipped[weapon] and rec.fromSkin == hint.skin and rec.fromWear == hint.wear then
                    local c = catalogOf(weapon)
                    local info = c and c.skins[hint.skin]
                    local wears = info and info.wears or {}
                    local nextWear = nil
                    hint.bad = hint.bad or {}
                    hint.bad[hint.wear] = true
                    for i = 1, #wears do
                        if not hint.bad[wears[i]] then
                            nextWear = wears[i]
                            break
                        end
                    end
                    if nextWear then
                        hint.wear = nextWear
                        S.changed = true
                    end
                end
            end
            return
        end
        if lag then return end
        if S.sure[weapon] then
            S.heldAddr = model
            return
        end
        local skin, wear
        local hint = S.hint[weapon]
        if hint then
            local c = catalogOf(weapon)
            local info = c and c.skins[hint.skin]
            wear = info and matchSkin(info, live)
            skin = wear and hint.skin
        else
            skin, wear = matchFolder(weapon, live)
        end
        if not skin then return end
        S.heldAddr = model
        local stale = S.stale[weapon]
        if stale then
            if stale.skin == skin and stale.wear == wear then return end
            S.stale[weapon] = nil
        end
        setEquipped(weapon, skin, wear)
    end

    local function restore(weapon)
        local rec = S.applied[weapon]
        if not rec then return true end
        if rec.anim then
            local n = rec.anim
            if undoKids(n.a, n.b, n.ka, n.kb, n.ea, n.eb) then
                rec.anim = nil
            else
                local na, nb = rp(n.a + O.kids), rp(n.b + O.kids)
                if na ~= 0 and nb ~= 0 then rec.anim = nil end
            end
        end
        if rec.model then
            local m = rec.model
            if undoSlots(m.x, m.y, m.px, m.py) then
                rec.model = nil
            else
                local px, py = parentOf(m.x), parentOf(m.y)
                if px ~= 0 and py ~= 0 and (px ~= m.py or py ~= m.px) then rec.model = nil end
            end
        end
        if rec.anim or rec.model then
            rec.undoFails = (rec.undoFails or 0) + 1
            if rec.undoFails < 20 then return false end
            E.report("skins: the knife model swap for " .. weapon .. " could not be undone")
            rec.anim = nil
            rec.model = nil
        end
        if not undoKids(rec.a, rec.b, rec.ka, rec.kb, rec.ea, rec.eb) then
            local ca, cb = rp(rec.a + O.kids), rp(rec.b + O.kids)
            if ca == 0 or cb == 0 then
                rec.undoFails = (rec.undoFails or 0) + 1
                if rec.undoFails < 20 then return false end
            end
            E.report("skins: the swap for " .. weapon .. " was no longer in place, nothing undone")
        end
        local seen = S.shown[weapon] and rec.b or rec.seen
        local pp = rec.plain and parentOf(rec.plain) or 0
        local plain = pp ~= 0 and S.camAddr ~= 0 and (pp == S.camAddr or pp == S.stashAddr)
        if rec.cross and (seen or not plain) then
            S.still[weapon] = { folder = seen or rec.b, at = clock() }
        elseif S.shown[weapon] then
            S.stale[weapon] = { skin = rec.skin, wear = rec.wear }
        end
        S.gen = S.gen + 1
        S.applied[weapon] = nil
        S.shown[weapon] = nil
        S.heldAddr = 0
        S.triedAddr = nil
        return true
    end

    local function restoreAll()
        local names = {}
        for w in pairs(S.applied) do names[#names + 1] = w end
        for i = 1, #names do restore(names[i]) end
    end

    local function equippedOf(weapon)
        local eq = S.equipped[weapon]
        if eq then return eq.skin, eq.wear, true end
        local hint = S.hint[weapon]
        if hint then return hint.skin, hint.wear, false end
        local c = catalogOf(weapon)
        local stock = c and c.skins["Stock"]
        if stock then return "Stock", stock.wears[1], false end
        return nil
    end

    function K.own()
        return attr(E.LP, "Dead") ~= true and attr(E.LP, "IsSpectating") ~= true
    end

    function K.calm()
        return clock() - math.max(S.flipAt or -10, S.ownAt or -10) >= 0.1
    end

    function K.scan()
        local cam = workspace.CurrentCamera
        local camAddr = cam and cam.Address or 0
        if not okp(camAddr) then camAddr = 0 end
        local stash = 0
        local ignore, models = {}, {}
        local list = camAddr ~= 0 and kids(camAddr) or nil
        if list then
            for i = 1, #list do
                local a = list[i]
                if nameOf(a) == "ViewmodelStash" then
                    stash = a
                elseif findChild(a, "AnimationController") ~= 0 then
                    models[#models + 1] = a
                else
                    ignore[a] = true
                end
            end
        end
        local own = list ~= nil and K.own()
        if own and not S.ownPrev then S.ownAt = clock() end
        S.ownPrev = own
        S.camAddr, S.stashAddr, S.camIgnore, S.camModels, S.ownView = camAddr, stash, ignore, models, own
        if own and K.calm() then
            for i = 1, #models do
                local n = nameOf(models[i])
                if n ~= "" then S.drawn[models[i]] = n end
            end
        end
        for a, n in pairs(S.drawn) do
            local p = parentOf(a)
            if camAddr == 0 or (p ~= camAddr and (stash == 0 or p ~= stash)) or nameOf(a) ~= n then S.drawn[a] = nil end
        end
        local first = models[1] or 0
        if first ~= S.camFirst then
            S.camFirst = first
            S.kick.opp = true
        end
    end

    function K.state(weapon)
        local seen, raw = false, false
        local count = 0
        S.drawnOne = nil
        for a, n in pairs(S.drawn) do
            if n == weapon then
                seen = true
                count = count + 1
                S.drawnOne = a
            end
        end
        if count ~= 1 then S.drawnOne = nil end
        for pass = 1, 2 do
            local parent = pass == 1 and S.camAddr or S.stashAddr
            local list = parent ~= 0 and kids(parent) or nil
            if list then
                for i = 1, #list do
                    local a = list[i]
                    if not S.drawn[a] and nameOf(a) == weapon and findChild(a, "AnimationController") ~= 0 then raw = true end
                end
            end
        end
        if raw then return "raw" end
        if seen then return "loaded" end
        return "absent"
    end

    function K.gate(weapon)
        K.scan()
        if S.camAddr == 0 then return false, "spawn" end
        if not K.calm() then
            if (S.ownAt or -10) > (S.flipAt or -10) then return false, "spawn" end
            return false, "side"
        end
        local state = K.state(weapon)
        if state == "loaded" then return true end
        local wait = S.ownView and "draw" or "spawn"
        if state == "raw" then return false, wait end
        local own = TEAMKNIFE[attr(E.LP, "Team")]
        if own ~= weapon then
            if S.purged[weapon] then return true end
            return false, "side"
        end
        if S.virgin == weapon and S.ownView and #S.camModels == 0 and S.emptyAt and clock() - S.emptyAt >= 0.1 and not K.busy() then
            return true, nil, true
        end
        return false, wait
    end

    function K.busy()
        local cam = S.camAddr
        if cam == 0 then return true end
        local h = readVec(cam)
        if not h then return true end
        if h.n == 0 then return false end
        local raw = mr("buffer", h.b, h.n * 16)
        if type(raw) ~= "string" or #raw < h.n * 16 then return true end
        for i = 0, h.n - 1 do
            local lo, hi = up("<I4I4", raw, i * 16 + 1)
            local p = lo + hi * TWO32
            if p ~= S.stashAddr and not S.camIgnore[p] then return true end
        end
        return false
    end

    function K.sides(now, fromFrame, team)
        local own = TEAMKNIFE[team]
        local flipped = false
        if team ~= S.teamSeen then
            flipped = S.teamKnown == true
            S.teamSeen = team
            S.teamKnown = true
            S.virgin = nil
            S.presentAt = nil
            S.emptyAt = nil
            if flipped then S.flipAt = clock() end
            if own then
                local fresh = fromFrame or (S.watch ~= nil and now - (S.frameAt or -10) < 0.06)
                if flipped and fresh and S.purged[own] then S.virgin = own end
                S.purged[own] = false
                S.offAt[own] = nil
            end
        end
        if fromFrame then return flipped end
        local alive = attr(E.LP, "Dead") ~= true
        for name in pairs(DEFAULT) do
            if name == own then
                S.purged[name] = false
                S.offAt[name] = nil
            elseif not alive then
                S.offAt[name] = nil
            else
                S.offAt[name] = S.offAt[name] or now
                if now - S.offAt[name] >= 8 then
                    S.purged[name] = true
                    if S.still[name] then S.still[name] = nil end
                end
            end
        end
        return flipped
    end

    function K.reskin(weapon, d)
        local rec = S.applied[weapon]
        local c = catalogOf(d.item)
        local folder = c and pickFolder(c, d)
        local info = folder and c.skins[folder]
        if not info then return false, "load" end
        local wear = nearestWear(info, d.rank)
        local b = wearFolder(d.item, folder, wear)
        if b == 0 then return false, "folder" end
        if b ~= rec.b then
            if not undoKids(rec.a, rec.b, rec.ka, rec.kb, rec.ea, rec.eb) then
                rec.lost = true
                return false, "refused"
            end
            local k = swapKids(rec.a, b)
            if not k then
                local back = swapKids(rec.a, rec.b)
                if back then
                    rec.ka, rec.kb, rec.ea, rec.eb = back.ka, back.kb, back.ea, back.eb
                else
                    rec.lost = true
                end
                return false, "refused"
            end
            if S.shown[weapon] then rec.seen = rec.b end
            rec.b, rec.ka, rec.kb, rec.ea, rec.eb = k.b, k.ka, k.kb, k.ea, k.eb
            rec.early = nil
            S.shown[weapon] = false
            S.gen = S.gen + 1
            S.heldAddr = 0
            S.triedAddr = nil
        end
        rec.base, rec.rank, rec.seed = d.base, d.rank, d.seed
        rec.skin, rec.wear, rec.at = folder, wear, clock()
        return true
    end

    local function apply(weapon, d)
        local item = d.item
        local cross = item ~= weapon
        if cross then
            if not DEFAULT[weapon] then return false, "own" end
            for w, rec in pairs(S.applied) do
                if w ~= weapon and rec.item == item then return false, S.hold[w] or "used" end
            end
        end
        local c = catalogOf(item)
        local folder = c and pickFolder(c, d)
        local info = folder and c.skins[folder]
        if not info then return false, "load" end
        local wear = nearestWear(info, d.rank)
        local fromSkin, fromWear, seen = equippedOf(weapon)
        if not fromSkin then return false, "hold" end
        if not cross and fromSkin == folder and fromWear == wear then return true, "already" end
        local a = wearFolder(weapon, fromSkin, fromWear)
        local b = wearFolder(item, folder, wear)
        if a == 0 or b == 0 then return false, "folder" end
        local mx, my, ax, ay = 0, 0, 0, 0
        local early, plain = false, nil
        if cross then
            local models = findChild(S.root.assets, "Weapons")
            local anims = findChild(S.root.assets, "WeaponAnimations")
            mx = findChild(findChild(models, weapon), "Camera")
            my = findChild(findChild(models, item), "Camera")
            ax = findChild(findChild(anims, weapon), "CameraAnimations")
            ay = findChild(findChild(anims, item), "CameraAnimations")
            if mx == 0 or my == 0 or ax == 0 or ay == 0 then return false, "knifeload" end
            local open, wait, virgin = K.gate(weapon)
            if not open then return false, wait end
            early = virgin == true
            plain = S.drawnOne
        end
        local k = swapKids(a, b)
        if not k then return false, "refused" end
        if cross then
            k.item = item
            k.cross = true
            k.model = swapSlots(mx, my)
            if k.model then k.anim = swapKids(ax, ay) end
            if not k.model or not k.anim then
                if k.model then undoSlots(k.model.x, k.model.y, k.model.px, k.model.py) end
                undoKids(k.a, k.b, k.ka, k.kb, k.ea, k.eb)
                return false, "kniferefused"
            end
            local st = S.still[weapon]
            if st then
                k.seen = st.folder
            elseif early then
                k.early = true
            else
                k.plain = plain
            end
        end
        k.pick, k.base, k.rank, k.seed = item, d.base, d.rank, d.seed
        k.skin = folder
        k.wear = wear
        k.fromSkin = fromSkin
        k.fromWear = fromWear
        k.guess = not seen
        k.at = clock()
        S.applied[weapon] = k
        S.shown[weapon] = false
        S.still[weapon] = nil
        S.gen = S.gen + 1
        S.heldAddr = 0
        S.triedAddr = nil
        return true, seen and "seen" or "guess"
    end

    local function inPlace(rec)
        local ca, cb = rp(rec.a + O.kids), rp(rec.b + O.kids)
        if ca == 0 or cb == 0 then return true end
        if ca ~= rec.kb or cb ~= rec.ka then return false end
        if rec.model then
            local px, py = parentOf(rec.model.x), parentOf(rec.model.y)
            if px ~= 0 and py ~= 0 and (px ~= rec.model.py or py ~= rec.model.px) then return false end
        end
        if rec.anim then
            local na, nb = rp(rec.anim.a + O.kids), rp(rec.anim.b + O.kids)
            if na ~= 0 and nb ~= 0 and (na ~= rec.anim.kb or nb ~= rec.anim.ka) then return false end
        end
        return true
    end

    local function sameWish(d, rec)
        return d.item == rec.pick and d.base == rec.base and d.rank == rec.rank and d.seed == rec.seed
    end

    local function reconcile(force, knifeOnly)
        local changed = false
        local now = clock()
        local drop, skin, gated = {}, {}, {}
        S.hold = {}
        for w, rec in pairs(S.applied) do
            if not knifeOnly or rec.cross then
                local d = S.desired[w]
                local eq = S.equipped[w]
                local from = eq or S.hint[w]
                local moved = from ~= nil and (rec.fromSkin ~= from.skin or rec.fromWear ~= from.wear)
                if rec.lost or not inPlace(rec) then
                    drop[#drop + 1] = w
                elseif not d or moved or not sameWish(d, rec) then
                    if not rec.cross then
                        drop[#drop + 1] = w
                    elseif d and not moved and d.item == rec.pick then
                        skin[#skin + 1] = w
                    else
                        gated[w] = true
                        drop[#drop + 1] = w
                    end
                else
                    rec.undoFails = nil
                end
            end
        end
        for i = 1, #drop do
            local w = drop[i]
            local open, wait = true, nil
            if gated[w] then open, wait = K.gate(w) end
            if not open then
                S.hold[w] = wait
            elseif restore(w) then
                changed = true
                writeJournal()
            end
        end
        for i = 1, #skin do
            local w = skin[i]
            local ok, why = K.reskin(w, S.desired[w])
            if ok then
                S.why[w] = nil
                changed = true
            else
                S.why[w] = why
            end
        end
        local wanted = {}
        for w in pairs(S.desired) do
            if not knifeOnly or DEFAULT[w] then wanted[#wanted + 1] = w end
        end
        table.sort(wanted)
        for i = 1, #wanted do
            local w = wanted[i]
            local d = S.desired[w]
            if d and not S.applied[w] and (force or now >= (S.retry[w] or 0)) then
                local ok, why = apply(w, d)
                if ok and why == "already" then
                    S.retry[w] = now + 2
                    S.same[w] = true
                    S.why[w] = nil
                elseif ok then
                    writeJournal()
                    S.same[w] = nil
                    S.why[w] = nil
                    S.retry[w] = nil
                    changed = true
                else
                    S.same[w] = nil
                    S.why[w] = why
                    S.retry[w] = now + (GATED[why] and 0.2 or 2)
                end
            end
        end
        for w in pairs(S.same) do
            if not S.desired[w] then S.same[w] = nil end
        end
        for w in pairs(S.why) do
            if not S.desired[w] then S.why[w] = nil end
        end
        local wait = next(S.hold) ~= nil
        for _, why in pairs(S.why) do
            if GATED[why] then wait = true end
        end
        S.knifeWait = wait
        if changed then writeJournal() end
    end

    local function reset()
        local r = S.root
        local dm = game.Address or 0
        local same = r ~= nil and r.datamodel ~= 0 and r.datamodel == dm
        if same then
            local names, kept = {}, {}
            for w, rec in pairs(S.applied) do
                if rec.cross and not rec.lost and not K.gate(w) then
                    kept[w] = true
                else
                    names[#names + 1] = w
                end
            end
            for i = 1, #names do restore(names[i]) end
            for w, rec in pairs(S.applied) do
                if not kept[w] then rec.lost = true end
            end
        elseif okp(dm) then
            S.applied = {}
            S.shown = {}
        end
        S.same = {}
        S.retry = {}
        S.why = {}
        S.catalog = {}
        if not same then
            S.stale = {}
            S.equipped = {}
            S.hint = {}
            S.sure = {}
            S.knives = {}
            S.ceText = nil
            S.ceName = nil
        end
        S.hold = {}
        if not same then
            S.still = {}
            S.drawn = {}
        end
        S.virgin = nil
        S.knifeWait = false
        S.heldAddr = 0
        S.root = nil
        S.offsetsOk = false
        nameCache = {}
        writeJournal()
    end

    local function knifeWeapon()
        local team = attr(E.LP, "Team")
        local own = TEAMKNIFE[team]
        if own then S.knifeNow = S.knives[team] or S.ownKnife or own end
        return S.knifeNow
    end

    local function wanted()
        local out, map = {}, {}
        local sel = UI.Selector
        local cur = sel:GetGroup()
        local sets = sel.sets
        local function add(entry, weapon, item)
            local on, quality, seed, skin = false, nil, nil, nil
            if entry == cur then
                on, quality, seed, skin = UI.Enabled:Get() == true, 100, UI.Seed:Get(), UI.Skin:Get()
            else
                local set = type(sets) == "table" and sets[entry] or nil
                if type(set) == "table" then
                    on, quality, seed, skin = set.skins_enabled == true, 100, set.skins_seed, set.skins_skin
                end
            end
            local info = { weapon = weapon, on = on }
            map[entry] = info
            if not on then return end
            if not weapon then
                info.why = "Waiting for your team"
                return
            end
            local names = item and Data.Skins[item]
            if not names then
                info.why = "No model to use"
                return
            end
            if type(skin) ~= "string" or skin == "" or not Has(names, skin) then
                info.why = "Pick a skin from the list"
                return
            end
            local d = { entry = entry, item = item, base = skin, rank = wantRank(quality) }
            local top = Data.Patterns[item] and Data.Patterns[item][skin]
            if top then
                local n = floor(tonumber(seed) or 1)
                if n < 1 then n = 1 end
                if n > top then n = top end
                d.seed, d.top = n, top
            end
            out[weapon] = d
        end
        add("Knife", knifeWeapon(), UI.Knife:Get())
        for _, gun in ipairs(Data.Guns) do add(gun, gun, gun) end
        if UI.Glove then
            local on, quality, skin = false, nil, nil
            if cur == "Gloves" then
                on, quality, skin = UI.Enabled:Get() == true, 100, UI.Skin:Get()
            else
                local set = type(sets) == "table" and sets["Gloves"] or nil
                if type(set) == "table" then
                    on, quality, skin = set.skins_enabled == true, 100, set.skins_skin
                end
            end
            local info = { on = on }
            map["Gloves"] = info
            if on then
                local item = UI.Glove:Get()
                local names = type(item) == "string" and Data.Skins[item] or nil
                if not names then
                    info.why = "No model to use"
                elseif type(skin) ~= "string" or skin == "" or not Has(names, skin) then
                    info.why = "Pick a skin from the list"
                elseif find(item .. skin, "[^ -~]") or find(item .. skin, '["\\]') then
                    info.why = "Gloves: name not supported"
                else
                    local f = 1 - (tonumber(quality) or 100) / 100
                    if f < 0 then f = 0 end
                    if f > 0.99 then f = 0.99 end
                    info.want = { model = item, skin = skin, float = fmt("%.2f", f) }
                end
            end
        end
        return out, map
    end

    local function pollMenu()
        local out, map = wanted()
        local old = S.desired
        local changed = false
        for w, d in pairs(out) do
            local o = old[w]
            if not o or o.item ~= d.item or o.base ~= d.base or o.rank ~= d.rank or o.seed ~= d.seed then
                changed = true
                S.retry[w] = nil
                S.why[w] = nil
                S.same[w] = nil
            end
        end
        for w in pairs(old) do
            if not out[w] then changed = true end
        end
        S.desired, S.map = out, map
        return changed
    end

    K.poll = pollMenu
    K.reconcile = reconcile

    function K.pending()
        local names = nil
        for w, rec in pairs(S.applied) do
            if not S.shown[w] then
                if rec.cross then return true end
                if not names then
                    names = {}
                    for pass = 1, 2 do
                        local parent = pass == 1 and S.camAddr or S.stashAddr
                        local list = parent ~= 0 and kids(parent) or nil
                        if list then
                            for i = 1, #list do names[nameOf(list[i])] = true end
                        end
                    end
                end
                if names[w] then return true end
            end
        end
        return next(S.stale) ~= nil or next(S.still) ~= nil
    end

    function K.kickOk()
        return not S.kick.off and type(Off.fcolor) == "number"
    end

    function K.candidates(orig)
        local t = {}
        for d = 1, 3 do
            if orig + d <= 255 then t[#t + 1] = orig + d end
        end
        for d = 1, 3 do
            if orig - d >= 0 then t[#t + 1] = orig - d end
        end
        for d = 4, 6 do
            if #t < 6 and orig + d <= 255 then t[#t + 1] = orig + d end
            if #t < 6 and orig - d >= 0 then t[#t + 1] = orig - d end
        end
        return t
    end

    function K.spawned(now)
        if now - (S.spawnAt or -10) < 1 then return end
        local kk = S.kick
        S.spawnAt = now
        S.spawnN = (S.spawnN or 0) + 1
        S.spawnKick = kk.at
        S.recheckAt = now + 0.6
        S.heldAddr = 0
        S.triedAddr = nil
        if kk.at and K.kickOk() then
            for w, rec in pairs(S.applied) do
                if rec.at <= kk.at and not S.shown[w] and isKnife(w) then rec.early = true end
            end
        end
    end

    function K.kickLoad()
        local kk = S.kick
        if kk.loaded then return end
        kk.loaded = true
        pcall(function()
            if not isfile(KICK) then return end
            local job, idx = match(readfile(KICK), "^(%S+) (%d+)")
            if job == tostring(game.JobId) then kk.idx = tonumber(idx) or 0 end
        end)
    end

    function K.kickSave()
        pcall(function()
            if not isfolder(Library.Folder) then makefolder(Library.Folder) end
            if not isfolder(DIR) then makefolder(DIR) end
            writefile(KICK, tostring(game.JobId) .. " " .. tostring(S.kick.idx) .. "\n")
        end)
    end

    function K.torso()
        local kk = S.kick
        local ch = E.LP.Character
        local ca = ch and ch.Address or 0
        if not okp(ca) then return nil, "wait" end
        if ch:FindFirstChild("Body Colors") or ch:FindFirstChild("Torso") then return nil, "hard" end
        local ut = ch:FindFirstChild("UpperTorso")
        local ta = ut and ut.Address or 0
        if not okp(ta) then return nil, "wait" end
        local class = ut.ClassName
        if class ~= "MeshPart" and class ~= "Part" then return nil, "hard" end
        if parentOf(ta) ~= ca then return nil, "soft" end
        local col = ut.Color
        local r, g, b = col and col.R, col and col.G, col and col.B
        if type(r) ~= "number" or type(g) ~= "number" or type(b) ~= "number" then return nil, "soft" end
        local off = Off.fcolor
        local b0, b1, b2 = rb(ta + off), rb(ta + off + 1), rb(ta + off + 2)
        if b0 + b1 + b2 == 0 then return nil, "soft" end
        local same = false
        for _, scale in ipairs({ 1, 255 }) do
            if math.abs(r * scale - b0) < 0.51 and math.abs(g * scale - b1) < 0.51 and math.abs(b * scale - b2) < 0.51 then same = true end
        end
        if not same then return nil, "soft" end
        local e = kk.chars[ca]
        if not e or e.torso ~= ta then
            local count = 0
            for _ in pairs(kk.chars) do count = count + 1 end
            if count > 16 then kk.chars = {} end
            e = { torso = ta, orig = b0 }
            if ca == kk.char and kk.value == b0 and kk.orig then e.orig = kk.orig end
            kk.chars[ca] = e
        end
        return e, ca, b0
    end

    function K.kickStep(now)
        local kk = S.kick
        local off = Off.fcolor
        if kk.off or type(off) ~= "number" or off < 0x40 or off > 0x1000 or not S.offsetsOk then return "off" end
        local need = kk.done ~= S.gen
        if not need then
            if not K.pending() then return "idle" end
            local ca = S.charSeen
            if not S.watch then
                local ch = E.LP.Character
                ca = ch and ch.Address or 0
            end
            local known = ca == kk.char and kk.chars[ca] or nil
            if known and rb(known.torso + off) == kk.value then return "idle" end
        end
        K.kickLoad()
        local ok, e, ca, cur = pcall(K.torso)
        if not ok then e, ca = nil, "soft" end
        if not e then
            if ca == "hard" then
                kk.off = true
                S.text = nil
                E.report("skins: this character does not take its colour from UpperTorso, the rebuild trigger is off")
                return "off"
            end
            if ca == "soft" and now - kk.failAt > 0.25 then
                kk.failAt = now
                kk.fails = kk.fails + 1
                if kk.fails >= 5 then
                    kk.off = true
                    S.text = nil
                    E.report("skins: the part colour offset does not match, the rebuild trigger is off")
                    return "off"
                end
            end
            return "wait"
        end
        kk.fails = 0
        if math.abs(cur - e.orig) > 6 then e.orig = cur end
        if ca ~= kk.char then kk.opp = true end
        local first = kk.epoch ~= (S.spawnN or 0)
        if first then
            kk.epoch = S.spawnN or 0
            kk.base = cur
            kk.base2 = nil
        end
        local turned = false
        if need and (not kk.wrote or kk.opp) then
            kk.idx = kk.idx + 1
            turned = true
        end
        if kk.idx < 1 then kk.idx = 1 end
        local list = K.candidates(e.orig)
        local value = list[(kk.idx - 1) % #list + 1]
        if turned and not first then
            for _ = 1, 2 do
                if value == kk.base or value == kk.base2 then
                    kk.idx = kk.idx + 1
                    value = list[(kk.idx - 1) % #list + 1]
                end
            end
        end
        if cur ~= value then
            mw("byte", e.torso + off, value)
            if rb(e.torso + off) ~= value then
                kk.failAt = now
                kk.fails = kk.fails + 1
                return "wait"
            end
        end
        kk.char, kk.coff, kk.value, kk.orig, kk.wrote = ca, off, value, e.orig, true
        kk.at = now
        if kk.base2 == nil then kk.base2 = value end
        if need then kk.done = S.gen end
        if turned then
            kk.opp = false
            K.kickSave()
        end
        return "done"
    end

    function K.kickUndo()
        local kk = S.kick
        if kk.char == 0 or not kk.value or not kk.coff then return end
        local ch = E.LP.Character
        local e = kk.chars[kk.char]
        if not ch or ch.Address ~= kk.char or not e or parentOf(e.torso) ~= kk.char then return end
        local a = e.torso + kk.coff
        if rb(a) == kk.value and e.orig ~= kk.value then mw("byte", a, e.orig) end
        kk.char = 0
    end

    function K.flag(en)
        if en and mr("uintptr", en.rec) == en.key then return rb(en.rec + 0x18) ~= 0 end
        return nil
    end

    function K.teamFast()
        local h = S.lpAttr
        if h then
            local en = h.team
            if mr("uintptr", en.rec) == en.key then
                local raw = mr("buffer", en.rec + 0x18, 32)
                if type(raw) == "string" then
                    if raw ~= h.teamRaw then
                        h.teamRaw = raw
                        h.teamVal = attr(E.LP, "Team")
                    end
                    return h.teamVal
                end
            end
            S.lpAttr = nil
        end
        if S.teamSlowSet then return S.teamSlow end
        if S.watch and S.teamKnown then return S.teamSeen end
        return attr(E.LP, "Team")
    end

    function K.ownFast()
        local h = S.lpAttr
        local dead = h and K.flag(h.dead)
        if dead == nil then dead = S.deadSlow end
        if dead == nil then
                dead = attr(E.LP, "Dead") == true
        end
        local spec = h and K.flag(h.spec)
        if spec == nil then spec = S.specSlow end
        if spec == nil then
                spec = attr(E.LP, "IsSpectating") == true
        end
        return not dead and not spec
    end

    function K.charFast()
        if S.charOk then return rp(S.lpAddr + Off.fchar) end
        if S.charSlow ~= nil then return S.charSlow end
        local ch = E.LP.Character
        return ch and ch.Address or 0
    end

    function K.lpSync(now)
        local lp = E.LP
        local la = lp and lp.Address or 0
        if not okp(la) then la = 0 end
        S.lpAddr = la
        local fc = Off.fchar
        local slow = now - (S.lpSlowAt or -10) >= 1 or la ~= S.lpSlowFor
        if slow then
            S.lpSlowAt = now
            S.lpSlowFor = la
            local ch = lp and lp.Character
            local ca = ch and ch.Address or 0
            S.charOk = la ~= 0 and type(fc) == "number" and fc > 0 and fc < 0x2000 and fc % 8 == 0 and rp(la + fc) == ca
        end
        local h = S.lpAttr
        if h and (h.addr ~= la or E.moved(h.h) or (slow and h.teamVal ~= attr(lp, "Team"))) then h = nil end
        if not h and la ~= 0 and now - (S.lpAt or -10) > 2 then
            S.lpAt = now
            local w = E.walk(la)
            local en = w.ok and w.map.Team or nil
            local val = attr(lp, "Team")
            if en and type(val) == "string" and E.str(en.rec + 0x18) == val then
                local raw = mr("buffer", en.rec + 0x18, 32)
                if type(raw) == "string" then
                    h = { h = w, addr = la, team = en, teamVal = val, teamRaw = raw, dead = w.map.Dead, spec = w.map.IsSpectating }
                end
            end
        end
        if h and slow then
            if h.dead and K.flag(h.dead) ~= (attr(lp, "Dead") == true) then h.dead = nil end
            if h.spec and K.flag(h.spec) ~= (attr(lp, "IsSpectating") == true) then h.spec = nil end
        end
        S.lpAttr = h
        if h and h.dead and K.flag(h.dead) ~= nil then S.deadSlow = nil else S.deadSlow = attr(lp, "Dead") == true end
        if h and h.spec and K.flag(h.spec) ~= nil then S.specSlow = nil else S.specSlow = attr(lp, "IsSpectating") == true end
        if h then
            S.teamSlowSet = false
            S.teamSlow = nil
        else
            S.teamSlowSet = true
            S.teamSlow = attr(lp, "Team")
        end
        if S.charOk then
            S.charSlow = nil
        else
            local ch = lp and lp.Character
            S.charSlow = ch and ch.Address or 0
        end
    end

    function K.quick()
        if S.inTick or S.inQuick or S.dead or S.failed or S.empty or not S.offsetsOk or not rootValid(S.root) then
            S.wake = true
            return
        end
        S.inQuick = true
        S.quickAt = clock()
        local gen = S.gen
        local ok, err = pcall(function()
            if not stillValid(S.root) then return end
            K.poll()
            K.reconcile(true, true)
            K.kickStep(clock())
        end)
        S.inQuick = false
        if S.gen ~= gen or not ok then S.wake = true end
        if not ok then E.report("skins: " .. tostring(err)) end
    end

    function K.frameBody()
        local now = clock()
        S.frameAt = now
        if K.sides(now, true, K.teamFast()) then
            S.changed = true
            S.wake = true
        end
        local own = K.ownFast()
        if own and S.ownF == false then
            S.ownAt = now
            S.wake = true
        end
        S.ownF = own
        local ca = K.charFast()
        if ca ~= S.charSeen then
            if S.charSeen ~= nil and okp(ca) then K.spawned(now) end
            S.charSeen = ca
            S.kick.opp = true
            S.kickTry = now + 3
            S.wake = true
        end
        if S.kickTry then
            local r = "wait"
            if okp(ca) then
                local fine, result = pcall(K.kickStep, now)
                r = fine and result or "off"
            end
            if r ~= "wait" or now > S.kickTry then S.kickTry = nil end
        end
        local v = S.virgin
        if v then
            if K.busy() then
                S.emptyAt = nil
                if own then
                    S.presentAt = S.presentAt or now
                    if now - S.presentAt > 0.15 then S.virgin = nil end
                else
                    S.presentAt = nil
                end
            else
                S.presentAt = nil
                S.emptyAt = S.emptyAt or now
                local why = S.why[v]
                local retry = why == "draw" or why == "spawn" or (why == "side" and now - (S.flipAt or -10) < 1)
                if retry and own and K.calm() and now - S.emptyAt >= 0.1 and now - (S.quickAt or -10) > 0.03 then K.quick() end
            end
        end
    end

    function K.frame()
        if S.dead or S.stopReq or not E.alive or not S.watch then return end
        if clock() - (S.frameAt or 0) < 0.004 then return end
        local ok, err = pcall(K.frameBody)
        if not ok then
            S.frameErr = (S.frameErr or 0) + 1
            E.report("skins: " .. tostring(err))
        end
    end

    function K.unwatch()
        local conn = S.watch
        S.watch = nil
        S.virgin = nil
        S.emptyAt = nil
        S.ownF = nil
        S.kickTry = nil
        S.lpAttr = nil
        S.deadSlow = nil
        S.specSlow = nil
        S.teamSlow = nil
        S.teamSlowSet = false
        S.charSlow = nil
        if conn then pcall(function() conn:Disconnect() end) end
    end

    function K.needWatch()
        if S.dead or S.stopReq or S.failed or S.watchOff or not S.offsetsOk or not rootValid(S.root) then return false end
        if S.knifeWait then return true end
        for _, rec in pairs(S.applied) do
            if rec.cross then return true end
        end
        for w, d in pairs(S.desired) do
            if DEFAULT[w] and d.item ~= w then return true end
        end
        return K.kickOk() and K.pending()
    end

    function K.watchSync()
        if (S.frameErr or 0) >= 5 then S.watchOff = true end
        local need = K.needWatch()
        if need and not S.watch then
            S.virgin = nil
            S.presentAt = nil
            S.kickTry = nil
            S.frameErr = 0
            local ok, conn = pcall(function()
                return game:GetService("RunService").RenderStepped:Connect(K.frame)
            end)
            if ok and conn then
                S.watch = conn
            else
                S.watchOff = true
            end
        elseif not need and S.watch then
            K.unwatch()
        end
    end

    G.t = {
        { name = "PresentationEquippedGloves", tag = "A" },
        { name = "EquippedGloves", tag = "B", char = true },
    }
    G.fails = 0
    G.path = DIR .. "/gloves.txt"

    function G.build(want, size)
        local head = '{"Name":"' .. want.model .. '","Skin":"' .. want.skin .. '","Float":' .. want.float .. ',"_":"'
        local gap = size - #head - 2
        if gap < 0 then return nil end
        return head .. string.rep("-", gap) .. '"}'
    end

    function G.parse(text)
        return match(text, '^{"Name":"([^"\\]+)","Skin":"([^"\\]+)","Float":(%d%.%d%d),"_":"%-*"}$')
    end

    function G.strTy()
        local lp = E.LP
        local la = lp and lp.Address or 0
        local c = G.ty
        if c and c.addr == la and mr("uintptr", c.rec) == c.key then return c.ty end
        G.ty = nil
        if not okp(la) then return nil end
        local h = E.walk(la)
        local en = h.ok and h.map.Team or nil
        local val = attr(lp, "Team")
        if not en or type(val) ~= "string" or val == "" or E.str(en.rec + 0x18) ~= val then return nil end
        if not okp(en.ty) then return nil end
        G.ty = { addr = la, rec = en.rec, key = en.key, ty = en.ty }
        return en.ty
    end

    function G.read(tg)
        local inst = E.LP
        if tg.char then inst = inst and inst.Character end
        local addr = inst and inst.Address or 0
        if not okp(addr) then return nil, "wait" end
        local ty = G.strTy()
        if not ty then return nil, "wait" end
        local en = tg.en
        if not en or tg.addr ~= addr or mr("uintptr", en.rec) ~= en.key then
            tg.en, tg.addr = nil, addr
            local h = E.walk(addr)
            en = h.ok and h.map[tg.name] or nil
            if not en then
                if attr(inst, tg.name) == nil then return nil, "none" end
                return nil, "bad"
            end
            tg.en = en
        end
        if E.str(en.key) ~= tg.name then
            tg.en = nil
            return nil, "bad"
        end
        if mr("uintptr", en.rec + 8) ~= ty then return nil, "bad" end
        local hb = mr("buffer", en.rec + 0x18, 32)
        if type(hb) ~= "string" or #hb < 32 then return nil, "bad" end
        hb = sub(hb, 1, 32)
        local plo, phi = up("<I4I4", hb, 1)
        local size, sh, cap, ch = up("<I4I4I4I4", hb, 17)
        if sh ~= 0 or ch ~= 0 or cap < size then return nil, "bad" end
        if cap < 16 or size < 16 then return nil, "short" end
        if size > 512 or cap > 4096 then return nil, "bad" end
        local p = plo + phi * TWO32
        if not okp(p) then return nil, "bad" end
        local d = bytes(p, size + 1)
        if #d ~= size + 1 or string.byte(d, size + 1) ~= 0 then return nil, "bad" end
        local text = sub(d, 1, size)
        if find(text, "[^ -~]") then return nil, "bad" end
        return { inst = inst, addr = addr, rec = en.rec, key = en.key, hdr = hb, ptr = p, size = size, cap = cap, text = text }
    end

    function G.same(st)
        if mr("uintptr", st.rec) ~= st.key then return false end
        local hb = mr("buffer", st.rec + 0x18, 32)
        return type(hb) == "string" and sub(hb, 1, 32) == st.hdr
    end

    function G.put(st, text)
        if type(text) ~= "string" or #text ~= st.size or #text > st.cap or find(text, "[^ -~]") then return false end
        if not G.same(st) or bytes(st.ptr, st.size + 1) ~= st.text .. "\0" then return false end
        local byte = string.byte
        local ok, res = pcall(function()
            for i = 1, st.size do
                local b = byte(text, i)
                if b ~= byte(st.text, i) then mw("byte", st.ptr + i - 1, b) end
            end
            return bytes(st.ptr, st.size + 1) == text .. "\0"
        end)
        return ok and res == true
    end

    function G.mixed(cur, orig, ...)
        if type(orig) ~= "string" or #orig ~= #cur or orig == cur or G.parse(orig) then return nil end
        local byte = string.byte
        for n = 1, select("#", ...) do
            local c = select(n, ...)
            if type(c) == "string" and #c == #cur then
                local hit = true
                for i = 1, #cur do
                    local b = byte(cur, i)
                    if b ~= byte(orig, i) and b ~= byte(c, i) then
                        hit = false
                        break
                    end
                end
                if hit then return orig end
            end
        end
        return nil
    end

    function G.revert(st)
        if not G.same(st) then return end
        local byte = string.byte
        local now = bytes(st.ptr, st.size)
        for i = 1, st.size do
            local b = byte(st.text, i)
            if byte(now, i) ~= b then mw("byte", st.ptr + i - 1, b) end
        end
    end

    function G.load()
        if G.file then return G.file end
        local out = {}
        G.file = out
        pcall(function()
            if not isfile(G.path) then return end
            local text = readfile(G.path)
            G.saved = text
            local lines = {}
            for line in string.gmatch(text, "[^\r\n]+") do lines[#lines + 1] = line end
            if lines[1] ~= tostring(game.JobId) then return end
            for i = 2, #lines do
                local tag, orig = match(lines[i], "^(%u) ([ -~]+)$")
                if tag and not G.parse(orig) then out[tag] = orig end
            end
        end)
        return out
    end

    function G.save()
        local lines = {}
        for i = 1, #G.t do
            local j = G.t[i].j
            if j and (j.ours or j.pend) and j.orig then lines[#lines + 1] = G.t[i].tag .. " " .. j.orig end
        end
        local text = ""
        if #lines > 0 then text = tostring(game.JobId) .. "\n" .. table.concat(lines, "\n") .. "\n" end
        if text == (G.saved or "") then return end
        G.saved = text
        G.file = nil
        pcall(function()
            if text == "" then
                if isfile(G.path) then delfile(G.path) end
                return
            end
            if not isfolder(Library.Folder) then makefolder(Library.Folder) end
            if not isfolder(DIR) then makefolder(DIR) end
            writefile(G.path, text)
        end)
    end

    function G.origFor(tg, j, size)
        local file = G.load()
        local first = G.t[1].j
        local list = { j and j.orig or false, file[tg.tag] or false, first and first.orig or false, file.A or false }
        for i = 1, #list do
            local orig = list[i]
            if orig and #orig == size and not G.parse(orig) then return orig end
        end
        return nil
    end

    function G.sync(tg, want, now)
        local st, why = G.read(tg)
        if not st then
            tg.raw = nil
            tg.why = why
            if why == "none" or why == "short" then tg.j = nil end
            return why
        end
        local raw = st.hdr .. st.text
        if tg.raw ~= raw then tg.since = now end
        local stable = now - (tg.since or now) >= 0.2 and now - (tg.rawAt or -10) < 1.5
        tg.raw, tg.rawAt = raw, now
        local cur = st.text
        local j = tg.j
        if j and j.addr ~= st.addr then j = nil end
        if not j or (cur ~= j.ours and not (cur == j.orig and not j.ours)) then
            tg.j = nil
            tg.why = "wait"
            if attr(st.inst, tg.name) ~= cur then return "bad" end
            local keep = nil
            if not G.parse(cur) then
                keep = G.mixed(cur, j and j.orig or G.load()[tg.tag], j and (j.pend or j.ours) or nil, want and G.build(want, st.size) or nil)
            end
            if G.parse(cur) then
                j = { addr = st.addr, orig = G.origFor(tg, j, st.size), ours = cur }
            elseif keep then
                j = { addr = st.addr, orig = keep, ours = cur }
            elseif sub(cur, 1, 1) == "{" and sub(cur, -1) == "}" and find(cur, '"Name":"', 1, true) then
                j = { addr = st.addr, orig = cur }
            else
                return "bad"
            end
        end
        tg.j = j
        if cur == j.orig then j.pend = nil end
        local target = want and G.build(want, st.size) or nil
        local why = "set"
        if not target then
            target = j.orig
            why = want and "room" or "idle"
            if not target then
                tg.why = want and "room" or "lost"
                return tg.why
            end
        end
        if #target ~= st.size then
            j.orig = nil
            tg.why = "lost"
            return "lost"
        end
        if target ~= cur then
            if not stable then
                tg.why = "wait"
                return "wait"
            end
            if j.orig and target ~= j.orig then
                j.pend = target
                G.save()
            end
            if not G.put(st, target) then
                pcall(G.revert, st)
                tg.why = "wait"
                return "bad"
            end
            tg.raw = st.hdr .. target
            j.pend = nil
            if target == j.orig then
                j.ours = nil
            else
                j.ours = target
                G.last = want
            end
        end
        tg.why = why
        G.save()
        return why
    end

    function G.restore()
        for i = 1, #G.t do
            local tg = G.t[i]
            pcall(function()
                local j = tg.j
                if not j or not j.ours or not j.orig then return end
                local st = G.read(tg)
                if not st or st.addr ~= j.addr or st.text ~= j.ours or #j.orig ~= st.size then return end
                if G.put(st, j.orig) then
                    j.ours = nil
                else
                    G.revert(st)
                end
            end)
        end
        G.save()
    end

    function G.reset()
        for i = 1, #G.t do
            local tg = G.t[i]
            tg.j, tg.en, tg.raw, tg.why = nil, nil, nil, nil
        end
        G.off, G.fails, G.ty, G.last, G.seen, G.tex = nil, 0, nil, nil, nil, nil
        G.clean, G.failAt, G.file = nil, nil, nil
        G.save()
    end

    function G.texOf(ref)
        local key = ref.model .. "|" .. ref.skin
        local c = G.tex
        if c and c.key == key and clock() - c.at < 30 then return c.set end
        local set = {}
        local wears = kids(findChild(findChild(findChild(S.root.skins, ref.model), ref.skin), "Camera"))
        if wears then
            for i = 1, #wears do
                local parts = kids(wears[i])
                if parts then
                    for k = 1, #parts do
                        local tex = textureOf(parts[k])
                        if tex then set[tex] = true end
                    end
                end
            end
        end
        G.tex = { key = key, at = clock(), set = set }
        return set
    end

    function G.heldTex()
        local cam = workspace.CurrentCamera
        local list = kids(cam and cam.Address or 0)
        if not list then return nil end
        for i = 1, #list do
            if findChild(list[i], "Weapon") ~= 0 or findChild(list[i], "WeaponL") ~= 0 then
                for _, arm in ipairs({ "Left Arm", "Right Arm" }) do
                    local parts = kids(findChild(findChild(list[i], arm), "Glove"))
                    if parts then
                        for k = 1, #parts do
                            local tex = textureOf(parts[k])
                            if tex then return tex end
                        end
                    end
                end
                return ""
            end
        end
        return nil
    end

    function G.look(now, want)
        if now - (G.lookAt or -10) < 0.5 then return end
        G.lookAt = now
        G.seen = nil
        local ref = want or G.last
        if not ref or not rootValid(S.root) or not O.tex or UI.Selector:GetGroup() ~= "Gloves" then return end
        if attr(E.LP, "Dead") == true or attr(E.LP, "IsSpectating") == true then return end
        local tex = G.heldTex()
        if not tex then return end
        G.seen = tex ~= "" and G.texOf(ref)[tex] == true
    end

    function G.step(now)
        local info = S.map.Gloves
        if not info or G.off then return end
        local want = info.want
        local live = want ~= nil
        for i = 1, #G.t do
            local j = G.t[i].j
            if j and (j.ours or j.pend) then live = true end
        end
        if live then
            G.clean = nil
        elseif G.clean then
            pcall(G.look, now, want)
            return
        end
        local bad = false
        local done = true
        for i = 1, #G.t do
            local ok, res = pcall(G.sync, G.t[i], want, now)
            if not ok then
                if live then E.report("gloves: " .. tostring(res)) end
                res = "bad"
            end
            if res ~= "idle" and res ~= "none" and res ~= "short" then done = false end
            if res == "bad" then
                bad = true
                break
            end
        end
        if not live then
            for i = 1, #G.t do
                local j = G.t[i].j
                if j and (j.ours or j.pend) then live = true end
            end
            if not live then
                G.clean = done or nil
                G.fails = 0
                pcall(G.look, now, want)
                return
            end
        end
        if not bad then
            G.fails = 0
        elseif now - (G.failAt or -10) >= 0.2 then
            G.fails = G.fails + 1
            G.failAt = now
        end
        if G.fails >= 3 then
            G.off = true
            S.text = nil
            G.restore()
            E.report("gloves: the attribute data did not match three times, the glove changer is off")
            return
        end
        pcall(G.look, now, want)
    end

    function G.status(info)
        local a, b = G.t[1], G.t[2]
        if G.off then return "Gloves off - game data did not match" end
        if not info.on then
            if a.why == "lost" or b.why == "lost" then return "Off - own gloves back after rejoin" end
            if (a.j and a.j.ours) or (b.j and b.j.ours) then return "Turning off" .. "..." end
            if G.seen then return "Off - next round" end
            return "Off"
        end
        if info.why then return info.why end
        if a.why == "none" or a.why == "short" then return "No gloves equipped to replace" end
        if a.why == "room" then return "Gloves: the text does not fit" end
        if a.why == "set" then
            if G.seen then return "Showing: " .. info.want.skin end
            return "Set - next round"
        end
        return "Checking the game" .. "..."
    end

    function K.label(d, rec)
        local text = d.base
        local n = match(rec.skin, "_PATTERN_(%d+)$")
        if n then text = text .. " #" .. n end
        return text
    end

    local function statusText()
        if S.dead then return "" end
        if S.note and clock() < S.noteUntil then return S.note end
        if S.failed then return "Skin changer is off" end
        if S.empty then return "No skins found - reload in a match" end
        if not S.feedOk then return "Waiting for the offsets" end
        if not rootValid(S.root) then return "Waiting for the game to load" end
        if not S.offsetsOk then
            if S.offsetFails >= 2 then return "Offsets do not match - off" end
            return "Checking the game" .. "..."
        end
        local cur = UI.Selector:GetGroup()
        local info = cur and S.map[cur]
        if not info then return "" end
        if cur == "Gloves" then return G.status(info) end
        local w = info.weapon
        local knife = cur == "Knife"
        if knife then
            for _, why in pairs(S.hold) do
                return WHY[why] or "Waiting"
            end
        end
        if not info.on then
            if w and S.applied[w] then return "Turning off" .. "..." end
            if w and S.still[w] then return "Off - next round" end
            if w and S.stale[w] then
                if knife then return "Off - next round" end
                return "Off - rebuy or drop and pickup"
            end
            return "Off"
        end
        if info.why then return info.why end
        local d = S.desired[w]
        if not d then return "" end
        local rec = S.applied[w]
        if rec then
            local label = K.label(d, rec)
            if S.shown[w] then return "Showing: " .. label end
            if S.why[w] then return WHY[S.why[w]] or "Could not apply - retrying" end
            if rec.early and (knife or isKnife(w)) then return "Set - take the knife out" end
            if knife or isKnife(w) then return "Set - next round" end
            return "Set - rebuy or drop and pickup"
        end
        if S.same[w] then return "Already your equipped skin" end
        if S.why[w] then return WHY[S.why[w]] or "Could not apply - retrying" end
        return "Applying" .. "..."
    end

    local function showStatus()
        local text = statusText()
        if text ~= S.text then
            S.text = text
            UI.Status:SetText(text)
        end
    end

    local function finalize()
        if S.dead then return end
        S.dead = true
        pcall(K.unwatch)
        if O.kids and O.parent then
            pcall(restoreAll)
            pcall(writeJournal)
        end
        pcall(K.kickUndo)
        pcall(G.restore)
        pcall(showStatus)
    end

    local function haltCheck()
        if S.stopReq or not E.alive then error(STOP, 0) end
    end

    local function fetchOffsets(now)
        if now < S.feedAt then return false end
        S.feedAt = now + 5
        E.feed()
        haltCheck()
        local k, p = Off.fkids, Off.fparent
        local good = type(k) == "number" and type(p) == "number" and k > 0 and p > 0 and k < 0x1000 and p < 0x1000
            and k % 8 == 0 and p % 8 == 0 and k ~= p
        if good then
            O.kids, O.parent = k, p
            S.feedOk = true
            return true
        end
        if Off.fetched then
            S.failed = true
            tell("Skin changer is off: the offset feed has no usable children or parent offset. Nothing was changed.")
            return false
        end
        S.feedTries = S.feedTries + 1
        if S.feedTries == 3 then tell("Skin changer is waiting: the offset feed could not be fetched. It keeps trying.") end
        if S.feedTries >= 3 then S.feedAt = clock() + 15 end
        return false
    end

    local function tick()
        local changed = S.changed
        S.changed = false
        local dm = game.Address or 0
        if not okp(dm) then
            return
        end
        if not S.journalChecked then
            S.journalChecked = true
            undoJournal(PATH)
        end
        if S.failed or S.empty then
            return
        end
        local now = clock()
        if not S.feedOk then
            if not fetchOffsets(now) then
                return
            end
            now = clock()
        end
        if dm ~= S.world then
            if S.world ~= 0 then
                S.applied = {}
                S.shown = {}
                S.stale = {}
                S.equipped = {}
                S.hint = {}
                S.sure = {}
                S.knives = {}
                S.ownKnife = nil
                S.still = {}
                S.hold = {}
                S.drawn = {}
                S.purged = {}
                S.offAt = {}
                S.virgin = nil
                S.knifeWait = false
                S.lpAttr = nil
                S.kick.chars = {}
                S.kick.char = 0
                S.kick.at = nil
                S.spawnKick = nil
                S.catalog = {}
                S.ceText = nil
                S.ceName = nil
                S.heldAddr = 0
                S.root = nil
                writeJournal()
                G.reset()
                changed = true
            end
            S.world = dm
        end
        if now - nameCacheAt > 3 then
            nameCache = {}
            nameCacheAt = now
        end

        if changed or now - S.checkAt >= 0.5 then
            S.checkAt = now
            if stillValid(S.root) then
                S.badRoot = 0
            elseif rootValid(S.root) and S.root.datamodel == dm and (S.badRoot or 0) < 1 then
                S.badRoot = 1
                S.checkAt = -10
                S.changed = S.changed or changed
                return
            else
                S.badRoot = 0
                if rootValid(S.root) then reset() end
                S.root = resolve()
                if rootValid(S.root) then
                    S.offsetsOk = false
                    S.validAt = -10
                else
                    S.root = nil
                end
            end
        end
        if not rootValid(S.root) then
            S.changed = S.changed or changed
            return
        end

        if not S.offsetsOk and now - S.validAt >= 3 then
            S.validAt = now
            local ok, what = validateOffsets(S.root)
            S.offsetsOk = ok
            if ok then
                S.offsetFails = 0
            elseif what ~= "wait" and what ~= "moved" then
                S.offsetFails = S.offsetFails + 1
                if S.offsetFails <= 2 then E.report("skins: offset check failed (" .. tostring(what) .. ")") end
                if S.offsetFails == 2 and not S.told then
                    S.told = true
                    tell("Skin changer is off: the " .. tostring(what) .. " offset does not match this Roblox version. Nothing was changed.")
                end
            end
        end
        if not S.offsetsOk then
            S.changed = S.changed or changed
            return
        end

        rest()
        observeEquipped()
        rest()
        K.scan()
        rest()
        local fast = S.watch and S.lpAttr or nil
        local dead = fast and K.flag(fast.dead)
        if dead == nil then dead = attr(E.LP, "Dead") == true end
        local alive = not dead
        if alive ~= S.aliveSeen then
            if alive and S.aliveSeen == false then K.spawned(now) end
            S.aliveSeen = alive
            S.kick.opp = true
        end
        if S.recheckAt and now >= S.recheckAt then
            S.recheckAt = nil
            S.heldAddr = 0
            S.triedAddr = nil
        end
        if K.sides(now, false, fast and K.teamFast() or attr(E.LP, "Team")) then changed = true end
        rest()
        if S.watch then K.lpSync(now) end
        rest()
        local ch = not S.watch and E.LP.Character or nil
        local ca = S.watch and K.charFast() or (ch and ch.Address or 0)
        if ca ~= S.charSeen then
            if S.charSeen ~= nil and okp(ca) then K.spawned(now) end
            S.charSeen = ca
            S.kick.opp = true
        end
        observeHeld()
        rest()
        if pollMenu() then changed = true end
        rest()
        if S.changed then
            changed = true
            S.changed = false
        end

        if changed or S.knifeWait or now - S.recAt >= 0.5 then
            S.recAt = now
            reconcile(changed)
        end
        rest()
        pcall(K.kickStep, clock())
        rest()
        G.step(clock())
    end

    function E.skinStart()
        if S.started then return end
        S.started = true
        task.spawn(function()
            task.wait(0.3)
            while E.alive and not S.stopReq do
                S.inTick = true
                sliceAt = clock()
                local ok, err = pcall(tick)
                S.inTick = false
                if not ok and err ~= STOP then
                    E.report("skins: " .. tostring(err))
                    S.root = nil
                    S.offsetsOk = false
                end
                if S.stopReq or not E.alive then break end
                pcall(K.watchSync)
                pcall(showStatus)
                if S.watch then
                    local untilAt = clock() + 0.25
                    repeat task.wait(0.02) until S.wake or S.stopReq or not E.alive or clock() >= untilAt
                else
                    task.wait(0.25)
                end
                S.wake = false
            end
            finalize()
        end)
    end

    function E.skinStop()
        S.stopReq = true
        if not S.inTick then finalize() end
    end
end

do
    local E = { Cfg = Esp.Cfg, Key = Esp.Key }
    local ok, err = pcall(function()
        EspCore(E)
        EspWorld(E)
        EspSound(E)
        EspDraw(E)
        EspOther(E)
        EspNade(E)
        EspSkins(E)
        EspRun(E)
    end)
    if not ok then warn("Blox Strike ESP failed to start: " .. tostring(err)) end
end
