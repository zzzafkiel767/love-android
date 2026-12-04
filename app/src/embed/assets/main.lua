local Menu = require("menu")
local Player = require("player")
local Enemy = require("enemy")
local Sfx = require("sfx")

local state = "menu" -- "menu", "charselect", "settings", "playing", "paused", "gameover"
local score = 0
local highScore = 0
local waves = {}
local shakeTime, shakeMag = 0, 0
local bgImg, bgX = nil, 0

local function checkHit(a, b)
    return math.abs(a.x - b.x) < (a.w + b.w) / 2
       and math.abs(a.y - b.y) < (a.h + b.h) / 2
end

local function updateHighScore()
    if score > highScore then
        highScore = score
        love.filesystem.write("highscore.txt", tostring(highScore))
    end
end

local function startGame()
    local _, h = love.graphics.getDimensions()
    Player.reset(h, Menu.selectedChar)
    Enemy.reset()
    score = 0
    shakeTime, shakeMag = 0, 0
    state = "playing"
end

function love.load()
    math.randomseed(os.time())
    Sfx.load()
    Player.loadAssets()
    Enemy.loadAssets()

    if love.filesystem.getInfo("assets/bg.png") then
        bgImg = love.graphics.newImage("assets/bg.png")
    elseif love.filesystem.getInfo("assets/background.png") then
        bgImg = love.graphics.newImage("assets/background.png")
    end

    if love.filesystem.getInfo("highscore.txt") then
        local data = love.filesystem.read("highscore.txt")
        highScore = tonumber(data) or 0
    end

    local w, h = love.graphics.getDimensions()
    for i = 1, 28 do
        table.insert(waves, {
            x = math.random(0, w), y = math.random(0, h),
            len = math.random(30, 90), speed = math.random(70, 180)
        })
    end
end

function love.touchpressed(id, x, y)
    if state == "menu" then
        local act = Menu.touchMain(x, y)
        if act == "play" then startGame()
        elseif act == "charselect" then state = "charselect"
        elseif act == "settings" then state = "settings"
        elseif act == "exit" then love.event.quit() end
    elseif state == "charselect" then
        local act = Menu.touchCharSelect(x, y)
        if act == "back" then state = "menu" end
    elseif state == "settings" then
        local act = Menu.touchSettings(x, y, Sfx)
        if act == "back" then state = "menu" end
    elseif state == "paused" then
        local act = Menu.touchPause(x, y)
        if act == "resume" then state = "playing"
        elseif act == "menu" then state = "menu" end
    elseif state == "gameover" then
        local act = Menu.touchGameOver(x, y)
        if act == "retry" then startGame()
        elseif act == "menu" then state = "menu" end
    elseif state == "playing" then
        local w = love.graphics.getWidth()
        if x >= w - 68 and x <= w - 16 and y >= 16 and y <= 64 then
            state = "paused"
            return
        end
        Player.touchpressed(x, y, Enemy.bullets)
    end
end

function love.touchmoved(id, x, y, dx, dy)
    if state ~= "playing" then return end
    local w, h = love.graphics.getDimensions()
    Player.touchmoved(dx, dy, w, h)
end

function love.update(dt)
    local w, h = love.graphics.getDimensions()

    if state ~= "paused" then
        if bgImg ~= nil then
            bgX = bgX - 90 * dt
            if bgX <= -w then bgX = 0 end
        else
            for _, wv in ipairs(waves) do
                wv.x = wv.x - wv.speed * dt
                if wv.x < -wv.len then
                    wv.x = w + 20
                    wv.y = math.random(0, h)
                end
            end
        end
    end

    if state ~= "playing" then return end

    if shakeTime > 0 then shakeTime = math.max(0, shakeTime - dt) end

    Player.update(dt, w, h)
    local gained, dead, shake = Enemy.update(dt, w, h, Player, score, checkHit)
    if shake > 0 then
        shakeTime = 0.2
        shakeMag = shake
    end
    score = score + gained
    updateHighScore()
    if dead then state = "gameover" end
end

function love.draw()
    local w, h = love.graphics.getDimensions()
    love.graphics.clear(0.04, 0.14, 0.28)

    love.graphics.push()
    if state == "playing" and shakeTime > 0 then
        love.graphics.translate(math.random(-shakeMag, shakeMag), math.random(-shakeMag, shakeMag))
    end

    if bgImg ~= nil then
        local iw, ih = bgImg:getDimensions()
        love.graphics.setColor(1, 1, 1)
        love.graphics.draw(bgImg, bgX, 0, 0, w / iw, h / ih)
        love.graphics.draw(bgImg, bgX + w, 0, 0, w / iw, h / ih)
    else
        love.graphics.setColor(0.25, 0.55, 0.85, 0.25)
        love.graphics.setLineWidth(2)
        for _, wv in ipairs(waves) do
            love.graphics.line(wv.x, wv.y, wv.x + wv.len, wv.y)
        end
        love.graphics.setLineWidth(1)
    end

    if state == "menu" then
        love.graphics.pop()
        Menu.drawMain(w, h, highScore)
        return
    elseif state == "charselect" then
        love.graphics.pop()
        Menu.drawCharSelect(w, h)
        return
    elseif state == "settings" then
        love.graphics.pop()
        Menu.drawSettings(w, h, Sfx)
        return
    end

    Enemy.draw(w, h)
    Player.draw(score)
    love.graphics.pop()

    if state == "playing" then
        love.graphics.setColor(0.15, 0.15, 0.15, 0.8)
        love.graphics.rectangle("fill", w - 64, 16, 48, 48, 8, 8)
        love.graphics.setColor(1, 1, 1)
        love.graphics.printf("||", w - 64, 31, 48, "center")
    elseif state == "paused" then
        Menu.drawPause(w, h)
    elseif state == "gameover" then
        Menu.drawGameOver(w, h, score, highScore)
    end
end

