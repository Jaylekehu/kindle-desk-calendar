local Device = require("device")
local Font = require("ui/font")
local Geom = require("ui/geometry")
local GestureRange = require("ui/gesturerange")
local InputContainer = require("ui/widget/container/inputcontainer")
local TextWidget = require("ui/widget/textwidget")
local UIManager = require("ui/uimanager")
local BB = require("ffi/blitbuffer")
local Screensaver = require("ui/screensaver")
local Screen = Device.screen
local path = assert(debug.getinfo(1, "S").source:match("^@(.*/)"))
local quotes = dofile(path .. "quotes.lua")
-- Optional UTF-8 author, source and text columns, kept on the USB partition.
local custom = io.open("/mnt/us/calendar-quotes.tsv", "r")
if custom then
    for line in custom:lines() do
        local author, source, body = line:match("^([^\t]+)\t([^\t]+)\t([^\t\r]+)\r?$")
        if author and select(2, body:gsub("[^\128-\191]", "")) <= 40 then
            quotes[#quotes+1] = {author, source, body}
        end
    end
    custom:close()
end
local months = {"一","二","三","四","五","六","七","八","九","十","十一","十二"}
local weekdays = {"日","一","二","三","四","五","六"}
local ink, muted, rest, sub, paper = BB.Color8(30), BB.Color8(75), BB.Color8(176), BB.Color8(146), BB.Color8(255)
local function round(n) return math.floor(n + 0.5) end
local function clamp(n, lo, hi) return math.max(lo, math.min(hi, n)) end
-- First day of each published, continuous holiday break (Beijing civil day).
local holiday_starts = {
    {13514, "元旦"},
    {13562, "春节"},
    {13634, "劳动节"},
    {13787, "国庆节"},
    {13877, "元旦"},
    {13915, "春节"},
    {13973, "清明节"},
    {14000, "劳动节"},
    {14037, "端午节"},
    {14135, "中秋节"},
    {14151, "国庆节"},
    {14245, "元旦"},
    {14269, "春节"},
    {14338, "清明节"},
    {14365, "劳动节"},
    {14392, "端午节"},
    {14518, "国庆节、中秋节、国庆节、中秋节、国庆节、中秋节、国庆节、中秋节、国庆节、中秋节、国庆节、中秋节、国庆节、中秋节、国庆节、中秋节"},
    {14610, "元旦"},
    {14653, "春节"},
    {14702, "清明节"},
    {14730, "劳动节"},
    {14774, "端午节"},
    {14874, "中秋节"},
    {14883, "国庆节"},
    {14975, "元旦"},
    {15007, "春节"},
    {15067, "清明节"},
    {15094, "劳动节"},
    {15129, "端午节"},
    {15227, "中秋节"},
    {15248, "国庆节"},
    {15340, "元旦"},
    {15361, "春节"},
    {15432, "清明节"},
    {15459, "劳动节"},
    {15513, "端午节"},
    {15613, "中秋节、国庆节、中秋节、国庆节、中秋节、国庆节、中秋节、国庆节、中秋节、国庆节、中秋节、国庆节、中秋节、国庆节、中秋节、国庆节"},
    {15706, "元旦"},
    {15745, "春节"},
    {15799, "清明节"},
    {15824, "劳动节"},
    {15866, "端午节"},
    {15967, "中秋节"},
    {15979, "国庆节"},
    {16071, "元旦"},
    {16101, "春节"},
    {16165, "清明节"},
    {16167, "清明节"},
    {16191, "劳动节"},
    {16223, "端午节"},
    {16321, "中秋节"},
    {16344, "国庆节"},
    {16436, "元旦"},
    {16484, "春节"},
    {16530, "清明节"},
    {16556, "劳动节"},
    {16606, "端午节"},
    {16608, "端午节"},
    {16681, "抗战胜利纪念日"},
    {16705, "中秋节"},
    {16709, "国庆节"},
    {16801, "元旦"},
    {16838, "春节"},
    {16895, "清明节"},
    {16922, "劳动节"},
    {16961, "端午节"},
    {17059, "中秋节"},
    {17075, "国庆节"},
    {17167, "元旦"},
    {17193, "春节"},
    {17258, "清明节"},
    {17287, "劳动节"},
    {17314, "端午节"},
    {17440, "中秋节、国庆节、中秋节、国庆节、中秋节、国庆节、中秋节、国庆节、中秋节、国庆节、中秋节、国庆节、中秋节、国庆节、中秋节、国庆节"},
    {17532, "元旦"},
    {17577, "春节"},
    {17626, "清明节"},
    {17650, "劳动节"},
    {17700, "端午节"},
    {17798, "中秋节"},
    {17805, "国庆节"},
    {17895, "元旦"},
    {17931, "春节"},
    {17991, "清明节"},
    {18017, "劳动节"},
    {18054, "端午节"},
    {18152, "中秋节"},
    {18170, "国庆节"},
    {18262, "元旦"},
    {18285, "春节"},
    {18356, "清明节"},
    {18383, "劳动节"},
    {18438, "端午节"},
    {18536, "国庆节、中秋节、国庆节、中秋节、国庆节、中秋节、国庆节、中秋节、国庆节、中秋节、国庆节、中秋节、国庆节、中秋节、国庆节、中秋节"},
    {18628, "元旦"},
    {18669, "春节"},
    {18720, "清明节"},
    {18748, "劳动节"},
    {18790, "端午节"},
    {18889, "中秋节"},
    {18901, "国庆节"},
    {18993, "元旦"},
    {19023, "春节"},
    {19085, "清明节"},
    {19112, "劳动节"},
    {19146, "端午节"},
    {19245, "中秋节"},
    {19266, "国庆节"},
    {19357, "元旦"},
    {19378, "春节"},
    {19452, "清明节"},
    {19476, "劳动节"},
    {19530, "端午节"},
    {19629, "中秋节、国庆节、中秋节、国庆节、中秋节、国庆节、中秋节、国庆节、中秋节、国庆节、中秋节、国庆节、中秋节、国庆节、中秋节、国庆节"},
    {19723, "元旦"},
    {19763, "春节"},
    {19817, "清明节"},
    {19844, "劳动节"},
    {19884, "端午节"},
    {19981, "中秋节"},
    {19997, "国庆节"},
    {20089, "元旦"},
    {20116, "春节"},
    {20182, "清明节"},
    {20209, "劳动节"},
    {20239, "端午节"},
    {20362, "国庆节、中秋节、国庆节、中秋节、国庆节、中秋节、国庆节、中秋节、国庆节、中秋节、国庆节、中秋节、国庆节、中秋节、国庆节、中秋节"},
    {20454, "元旦"},
    {20499, "春节"},
    {20547, "清明节"},
    {20574, "劳动节"},
    {20623, "端午节"},
    {20721, "中秋节"},
    {20727, "国庆节"},
    {20819, "元旦"},
    {20854, "春节"},
    {20911, "清明节"},
    {20939, "劳动节"},
    {20978, "端午节"},
    {21076, "中秋节"},
    {21092, "国庆节"},
}
local function holidayCountdown(day)
    if day >= holiday_starts[1][1] then
        for _, holiday in ipairs(holiday_starts) do
            local remaining = holiday[1] - day
            if remaining == 0 then return holiday[2] .. "假期今天开始" end
            if remaining > 0 then return "距离" .. holiday[2] .. "假期还有 " .. remaining .. " 天" end
        end
    end
    return "下次假期安排未收录"
end
local Page = InputContainer:extend{ covers_fullscreen = true, modal = true, stop_events_propagation = true }

function Page:init()
    self.dimen = Geom:new{x=0, y=0, w=Screen:getWidth(), h=Screen:getHeight()}
    self.ges_events = {
        Tap = {GestureRange:new{ges="tap",range=self.dimen}},
        Swipe = {GestureRange:new{ges="swipe",range=self.dimen}},
    }
    self.status_region = Geom:new{x=math.floor(self.dimen.w*.128), y=math.floor(self.dimen.h*.926),
        w=math.ceil(self.dimen.w*.282), h=math.ceil(self.dimen.h*.055)}
    -- Override only the prepared sleep frame while this page is open.
    -- KOReader still owns the power transition, gesture lock, and wake path.
    local setup = Screensaver.setup
    self.original_sleep_setup = setup
    self.calendar_sleep_setup = function(saver, event, ...)
        setup(saver, event, ...)
        if self.calendar_sleep_setup and not event then
            saver.screensaver_type = "disable"
            saver.show_message = false
            saver.overlay_message = nil
            if not self.sleep_locked then
                self.sleep_locked = true
                UIManager:setDirty(self, "ui", self.status_region)
                UIManager:forceRePaint()
                UIManager:waitForVSync()
            end
        end
    end
    Screensaver.setup = self.calendar_sleep_setup
    self.rollover = function() self:syncClock() end
    self:syncClock()
end

-- Keep stable indices by appending new material to the catalogue.
function Page:selectQuote(force)
    local saved = G_reader_settings:readSetting("desk_calendar_public_quote") or {}
    local seen, used = {}, {}
    for _, id in ipairs(type(saved.seen) == "table" and saved.seen or {}) do
        if quotes[id] and not used[id] then
            seen[#seen+1], used[id] = id, true
        end
    end
    local previous = seen[#seen]
    if previous and saved.day == self.day and not force then
        self.quote_id = previous
        return
    end
    if #seen == #quotes then seen, used = {}, {} end
    local pool = {}
    for id=1,#quotes do
        if not used[id] and id ~= previous then pool[#pool+1] = id end
    end
    local id = pool[math.random(#pool)]
    seen[#seen+1] = id
    self.quote_id = id
    G_reader_settings:saveSetting("desk_calendar_public_quote", {day=self.day, seen=seen})
    G_reader_settings:flush()
end

function Page:syncClock()
    local shifted = os.time() + 8*3600
    local day = math.floor(shifted / 86400)
    local changed_day = self.day ~= day
    local power = Device:getPowerDevice()
    local battery = power and power:getCapacity()
    local level = type(battery) == "number" and battery >= 0 and battery <= 100
        and (round(battery) .. "%") or "—"
    local status = os.date("!%H:%M", shifted) .. "  电量 " .. level
    local changed_status = self.status ~= status
    self.status = status
    if changed_day then
        local t = os.date("!*t", shifted)
        self.day, self.date = day, t.day
        self.countdown = holidayCountdown(day)
        self.current = t.year * 12 + t.month - 1
        self.month = clamp(self.current, 1901*12, 2100*12+11)
        self:selectQuote(false)
        UIManager:setDirty(self, "full")
    elseif changed_status then
        UIManager:setDirty(self, "ui", self.status_region)
    end
    UIManager:unschedule(self.rollover)
    UIManager:scheduleIn(900 - shifted%900, self.rollover)
end
function Page:onSuspend() UIManager:unschedule(self.rollover) end
function Page:onResume()
    if self.sleep_locked then
        self.sleep_locked = false
        UIManager:setDirty(self, "ui", self.status_region)
    end
    self:syncClock()
end
function Page:onCloseWidget()
    UIManager:unschedule(self.rollover)
    if Screensaver.setup == self.calendar_sleep_setup then
        Screensaver.setup = self.original_sleep_setup
    end
    self.calendar_sleep_setup = nil
end

function Page:turn(delta)
    local month = clamp(self.month + delta, 1901*12, 2100*12+11)
    if month ~= self.month then
        self.month = month
        UIManager:setDirty(self, "full")
    end
    return true
end
function Page:onSwipe(_, g)
    if g.direction == "west" then return self:turn(1) end
    if g.direction == "east" then return self:turn(-1) end
    return true
end
function Page:onTap(_, g)
    local x, y = g.pos.x/self.dimen.w, g.pos.y/self.dimen.h
    if y < 0.15 then
        if x >= 0.85 then return self:turn(1) end
        if x >= 0.56 and x < 0.71 then return self:turn(-1) end
        return self:turn(self.current - self.month)
    elseif y > 0.91 and x >= 0.832 then
        self:selectQuote(true)
    elseif y > 0.91 and x <= 0.125 then
        UIManager:close(self)
        return true
    else
        return true
    end
    UIManager:setDirty(self, "ui")
    return true
end
function Page:onBack() UIManager:close(self); return true end

function Page:paintTo(bb, x, y)
    local w,h=self.dimen.w,self.dimen.h
    local scale=Screen:scaleBySize(100)/100
    local function rect(px,py,pw,ph,color)
        bb:paintRect(x+round(px*w), y+round(py*h), math.max(1,round(pw*w)),math.max(1,round(ph*h)),color)
    end
    local function text(value, cx, cy, size, width, color, align, bold)
        local widget=TextWidget:new{text=tostring(value),face=Font:getFace("cfont",math.max(8,round(size*w/scale))),
            padding=0, max_width=round(width*w), fgcolor=color or ink, bold=bold or false}
        local s=widget:getSize()
        local dx=align=="left" and 0 or (align=="right" and -s.w or -s.w/2)
        local tx, ty = x+round(cx*w+dx), y+round(cy*h-s.h/2)
        widget:paintTo(bb,tx,ty)
        widget:free()
        return s.w
    end
    rect(0,0,1,1,paper)
    local year,month=math.floor(self.month/12),self.month%12+1
    if self.loaded_year~=year then
        self.data=dofile(path.."years/"..year..".lua")
        self.loaded_year=year
    end
    text(year.." 年",.045,.075,.043,.22,ink,"left")
    text(months[month].."月",.255,.073,.062,.24,ink,"left",true)
    local nav_y = .075
    local center_y = y + round(nav_y*h)
    local stroke = math.max(1, round(w*.003))
    local radius = math.max(3, round(w*.012))
    local function chevron(cx, direction)
        local center_x = x + round(cx*w)
        for dy = -radius, radius do
            local dx = direction*(math.floor(radius/2)-math.abs(dy))
            bb:paintRect(center_x+dx, center_y+dy, stroke, 1, muted)
        end
    end
    chevron(.635,-1)
    chevron(.925,1)
    local half = round(.026*w)
    local frame_x = x + round(.780*w)-half
    local frame_y = center_y-half
    local side = 2*half+1
    bb:paintRect(frame_x, frame_y, side, side, muted)
    bb:paintRect(frame_x+1, frame_y+1, side-2, side-2, paper)
    text("今",.780,nav_y,.032,.09,muted)
    rect(.045,.133,.91,.002,ink)
    for i,v in ipairs(weekdays) do text(v,.11+(i-1)*.13,.167,.032,.10) end
    rect(.045,.196,.91,.0009,muted)
    local grid=self.data[month]
    for index=2,#grid do
        local day=index-1
        local slot=grid[1]+day-1
        local cx=.11+(slot%7)*.13
        local cy=.235+math.floor(slot/7)*.09
        local label,badge,isrest=unpack(grid[index])
        local today=self.month==self.current and day==self.date
        if today then rect(cx-.035,cy-.022,.070,.044,isrest==1 and BB.Color8(235) or ink) end
        local color=isrest==1 and rest or ink
        if today then color=isrest==1 and muted or paper end
        text(day,cx,cy,.047,.078,color)
        text(label,cx,cy+.035,.027,.126,isrest==1 and sub or muted)
        if badge~="" then text(badge,cx+.047,cy-.022,.024,.040,isrest==1 and sub or ink) end
    end
    if year<2007 or year>2027 then text(year.." 年休班安排未收录",.045,.750,.025,.82,muted,"left") end
    rect(.045,.808,.91,.0015,sub)
    text(self.countdown,.045,.787,.026,.91,muted,"left")
    local q=quotes[self.quote_id]
    local lines, line, count={}, "", 0
    for ch in q[3]:gmatch("[%z\1-\127\194-\244][\128-\191]*") do
        if count==20 then lines[#lines+1]=line; line=""; count=0 end
        line=line..ch; count=count+1
    end
    lines[#lines+1]=line
    for i,v in ipairs(lines) do text(v,.045,.849+(i-1)*.040,.039,.91,ink,"left") end
    text("退出",.045,.953,.028,.10,muted,"left")
    local status_width = text(self.status,.136,.953,.025,.243,BB.Color8(112),"left")
    if self.sleep_locked then
        -- Draw the padlock directly so it works without an emoji font.
        local unit = math.max(1, round(w/300))
        local left = x + round(.136*w) + status_width + 2*unit
        local top = y + round(.953*h) - 4*unit
        bb:paintRect(left+2*unit, top, 3*unit, unit, muted)
        bb:paintRect(left+unit, top+unit, unit, 3*unit, muted)
        bb:paintRect(left+5*unit, top+unit, unit, 3*unit, muted)
        bb:paintRect(left, top+4*unit, 7*unit, 4*unit, muted)
        bb:paintRect(left+3*unit, top+5*unit, unit, 2*unit, paper)
    end
    text(q[1].." · "..q[2],.416,.953,.025,.403,muted,"left")
    text("换一句",.948,.953,.033,.18,ink,"right")
end

local Plugin = InputContainer:extend{name="kt3calendar", is_doc_only=false}
local opened_from_launcher = false
function Plugin:init()
    self.ui.menu:registerToMainMenu(self)
    if os.getenv("KT3_CALENDAR_OPEN") == "1" and not opened_from_launcher then
        opened_from_launcher = true
        UIManager:nextTick(function() UIManager:show(Page:new{}) end)
    end
end
function Plugin:addToMainMenu(items)
    items.kt3calendar={text="桌面台历",callback=function() UIManager:show(Page:new{}) end}
end
return Plugin
