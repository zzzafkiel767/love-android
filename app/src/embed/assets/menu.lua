local Menu = { selectedChar = 1 }

local chars = {
    { id = 1, name = "1. Sepawat 1", desc = "Skill: Shotgun",     color = {0, 0.9, 1} },
    { id = 2, name = "2. Sepawat 2",    desc = "Skill: Shield",  color = {0.2, 0.9, 0.45} },
    { id = 3, name = "3. Sepawat 3",     desc = "Skill: Atk Spd", color = {0.8, 0.35, 1} }
}

local function isInside(px, py, rx, ry, rw, rh)
    return px >= rx and px <= rx + rw and py >= ry and py <= ry + rh
end

local function getMainButtons(w, h)
    local bw, bh = 260, 44
    local bx = (w - bw) / 2
    return {
        play = { x = bx, y = h / 2 - 75, w = bw, h = bh },
        char = { x = bx, y = h / 2 - 21, w = bw, h = bh },
        sett = { x = bx, y = h / 2 + 33, w = bw, h = bh },
        exit = { x = bx, y = h / 2 + 87, w = bw, h = bh }
    }
end

local function getTwoButtons(w, h)
    local bw, bh = 280, 52
    local bx = (w - bw) / 2
    return {
        top = { x = bx, y = h / 2 + 10, w = bw, h = bh },
        bot = { x = bx, y = h / 2 + 78, w = bw, h = bh }
    }
end

local function getCharCards(w, h)
    local cw, ch, gap = 210, 100, 18
    local startX = (w - (cw * 3 + gap * 2)) / 2
    local cy = h / 2 - 70
    local list = {}
    for i = 1, 3 do
        list[i] = { x = startX + (i - 1) * (cw + gap), y = cy, w = cw, h = ch }
    end
    return list
end

local function getBackBtn(w, h)
    local bw, bh = 220, 48
    return { x = (w - bw) / 2, y = h / 2 + 95, w = bw, h = bh }
end

local function getSettingControls(w, h)
    local cx = w / 2 + 30
    local bgmW, bgmGap = 100, 14
    local bgmStartX = (w - (bgmW * 3 + bgmGap * 2)) / 2
    return {
        sfxMinus = { x = cx - 120, y = h / 2 - 95, w = 48, h = 42 },
        sfxPlus  = { x = cx + 72,  y = h / 2 - 95, w = 48, h = 42 },
        bgmMinus = { x = cx - 120, y = h / 2 - 35, w = 48, h = 42 },
        bgmPlus  = { x = cx + 72,  y = h / 2 - 35, w = 48, h = 42 },
        bgmBtns  = {
            { x = bgmStartX,                      y = h / 2 + 28, w = bgmW, h = 44 },
            { x = bgmStartX + (bgmW + bgmGap),    y = h / 2 + 28, w = bgmW, h = 44 },
            { x = bgmStartX + (bgmW + bgmGap)*2,  y = h / 2 + 28, w = bgmW, h = 44 }
        },
        back = getBackBtn(w, h)
    }
end

local function drawBtn(btn, label, r, g, b)
    love.graphics.setColor(r, g, b)
    love.graphics.rectangle("fill", btn.x, btn.y, btn.w, btn.h, 10, 10)
    love.graphics.setColor(1, 1, 1)
    love.graphics.printf(label, btn.x, btn.y + (btn.h / 2) - 8, btn.w, "center")
end

function Menu.touchMain(x, y)
    local w, h = love.graphics.getDimensions()
    local b = getMainButtons(w, h)
    if isInside(x, y, b.play.x, b.play.y, b.play.w, b.play.h) then return "play" end
    if isInside(x, y, b.char.x, b.char.y, b.char.w, b.char.h) then return "charselect" end
    if isInside(x, y, b.sett.x, b.sett.y, b.sett.w, b.sett.h) then return "settings" end
    if isInside(x, y, b.exit.x, b.exit.y, b.exit.w, b.exit.h) then return "exit" end
    return nil
end

function Menu.touchCharSelect(x, y)
    local w, h = love.graphics.getDimensions()
    for i, c in ipairs(getCharCards(w, h)) do
        if isInside(x, y, c.x, c.y, c.w, c.h) then
            Menu.selectedChar = i
            return "selected"
        end
    end
    local back = getBackBtn(w, h)
    if isInside(x, y, back.x, back.y, back.w, back.h) then return "back" end
    return nil
end

function Menu.touchSettings(x, y, Sfx)
    local w, h = love.graphics.getDimensions()
    local c = getSettingControls(w, h)
    if isInside(x, y, c.sfxMinus.x, c.sfxMinus.y, c.sfxMinus.w, c.sfxMinus.h) then
        Sfx.setSfxVolume(Sfx.sfxVol - 0.1)
        Sfx.play("pickup")
    elseif isInside(x, y, c.sfxPlus.x, c.sfxPlus.y, c.sfxPlus.w, c.sfxPlus.h) then
        Sfx.setSfxVolume(Sfx.sfxVol + 0.1)
        Sfx.play("pickup")
    elseif isInside(x, y, c.bgmMinus.x, c.bgmMinus.y, c.bgmMinus.w, c.bgmMinus.h) then
        Sfx.setBgmVolume(Sfx.bgmVol - 0.1)
    elseif isInside(x, y, c.bgmPlus.x, c.bgmPlus.y, c.bgmPlus.w, c.bgmPlus.h) then
        Sfx.setBgmVolume(Sfx.bgmVol + 0.1)
    elseif isInside(x, y, c.back.x, c.back.y, c.back.w, c.back.h) then
        return "back"
    else
        for i, btn in ipairs(c.bgmBtns) do
            if isInside(x, y, btn.x, btn.y, btn.w, btn.h) then
                Sfx.setBgm(i)
                break
            end
        end
    end
    return nil
end

function Menu.touchPause(x, y)
    local w, h = love.graphics.getDimensions()
    local b = getTwoButtons(w, h)
    if isInside(x, y, b.top.x, b.top.y, b.top.w, b.top.h) then return "resume" end
    if isInside(x, y, b.bot.x, b.bot.y, b.bot.w, b.bot.h) then return "menu" end
    return nil
end

function Menu.touchGameOver(x, y)
    local w, h = love.graphics.getDimensions()
    local b = getTwoButtons(w, h)
    if isInside(x, y, b.top.x, b.top.y, b.top.w, b.top.h) then return "retry" end
    if isInside(x, y, b.bot.x, b.bot.y, b.bot.w, b.bot.h) then return "menu" end
    return nil
end

function Menu.drawMain(w, h, highScore)
    love.graphics.setColor(1, 1, 1)
    love.graphics.printf("Anjir Lane", 0, h / 2 - 168, w, "center")
    love.graphics.setColor(1, 0.9, 0.3)
    love.graphics.printf("High Score: " .. (highScore or 0), 0, h / 2 - 138, w, "center")
    love.graphics.setColor(0.75, 0.9, 1)
    love.graphics.printf("Karakter: " .. chars[Menu.selectedChar].name, 0, h / 2 - 110, w, "center")

    local b = getMainButtons(w, h)
    drawBtn(b.play, "MAIN", 0.1, 0.65, 0.9)
    drawBtn(b.char, "PILIH KARAKTER", 0.25, 0.45, 0.85)
    drawBtn(b.sett, "SETTING", 0.35, 0.35, 0.55)
    drawBtn(b.exit, "EXIT", 0.8, 0.25, 0.3)
end

function Menu.drawCharSelect(w, h)
    love.graphics.setColor(1, 1, 1)
    love.graphics.printf("PILIH KARAKTER", 0, h / 2 - 135, w, "center")

    for i, c in ipairs(getCharCards(w, h)) do
        local info = chars[i]
        if Menu.selectedChar == i then
            love.graphics.setColor(info.color[1], info.color[2], info.color[3], 0.35)
            love.graphics.rectangle("fill", c.x, c.y, c.w, c.h, 10, 10)
            love.graphics.setColor(1, 1, 1)
            love.graphics.setLineWidth(3)
            love.graphics.rectangle("line", c.x, c.y, c.w, c.h, 10, 10)
            love.graphics.setLineWidth(1)
        else
            love.graphics.setColor(0.12, 0.2, 0.35, 0.85)
            love.graphics.rectangle("fill", c.x, c.y, c.w, c.h, 10, 10)
        end
        love.graphics.setColor(info.color)
        love.graphics.printf(info.name, c.x, c.y + 24, c.w, "center")
        love.graphics.setColor(0.9, 0.9, 0.9)
        love.graphics.printf(info.desc, c.x, c.y + 56, c.w, "center")
    end

    drawBtn(getBackBtn(w, h), "KEMBALI", 0.2, 0.7, 0.45)
end

function Menu.drawSettings(w, h, Sfx)
    love.graphics.setColor(1, 1, 1)
    love.graphics.printf("PENGATURAN AUDIO", 0, h / 2 - 155, w, "center")

    local c = getSettingControls(w, h)
    local cx = w / 2 + 30

    -- Baris SFX
    love.graphics.setColor(1, 1, 1)
    love.graphics.print("Volume SFX", cx - 235, h / 2 - 82)
    drawBtn(c.sfxMinus, "-", 0.3, 0.4, 0.6)
    love.graphics.printf(math.floor(Sfx.sfxVol * 100 + 0.5) .. "%", cx - 60, h / 2 - 82, 120, "center")
    drawBtn(c.sfxPlus, "+", 0.3, 0.4, 0.6)

    -- Baris BGM
    love.graphics.setColor(1, 1, 1)
    love.graphics.print("Volume BGM", cx - 235, h / 2 - 22)
    drawBtn(c.bgmMinus, "-", 0.3, 0.4, 0.6)
    love.graphics.printf(math.floor(Sfx.bgmVol * 100 + 0.5) .. "%", cx - 60, h / 2 - 22, 120, "center")
    drawBtn(c.bgmPlus, "+", 0.3, 0.4, 0.6)

    -- Baris Pilih 3 BGM
    for i, btn in ipairs(c.bgmBtns) do
        if Sfx.bgmIndex == i then
            drawBtn(btn, "BGM " .. i, 0.1, 0.7, 0.9)
            love.graphics.setColor(1, 1, 1)
            love.graphics.setLineWidth(2.5)
            love.graphics.rectangle("line", btn.x, btn.y, btn.w, btn.h, 10, 10)
            love.graphics.setLineWidth(1)
        else
            drawBtn(btn, "BGM " .. i, 0.18, 0.25, 0.4)
        end
    end

    drawBtn(c.back, "KEMBALI", 0.2, 0.7, 0.45)
end

function Menu.drawPause(w, h)
    love.graphics.setColor(0, 0, 0, 0.65)
    love.graphics.rectangle("fill", 0, 0, w, h)
    local b = getTwoButtons(w, h)
    love.graphics.setColor(1, 1, 1)
    love.graphics.printf("GAME DIJEDA", 0, h / 2 - 60, w, "center")
    drawBtn(b.top, "LANJUT", 0.1, 0.65, 0.9)
    drawBtn(b.bot, "KELUAR KE MENU", 0.8, 0.25, 0.3)
end

function Menu.drawGameOver(w, h, score, highScore)
    love.graphics.setColor(0, 0, 0, 0.65)
    love.graphics.rectangle("fill", 0, 0, w, h)
    local b = getTwoButtons(w, h)
    love.graphics.setColor(1, 1, 1)
    love.graphics.printf("GAME OVER\nSkor: " .. score .. "  |  Terbaik: " .. (highScore or 0), 0, h / 2 - 80, w, "center")
    drawBtn(b.top, "MAIN LAGI", 0.2, 0.75, 0.45)
    drawBtn(b.bot, "EXIT KE MENU", 0.8, 0.25, 0.3)
end

return Menu