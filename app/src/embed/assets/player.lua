local SHOW_HITBOX = false
local Sfx = require("sfx")

local Player = {
    x = 160, y = 360, w = 76, h = 34,
    hp = 7, maxHp = 7,
    charType = 1,
    bullets = {},
    shootTimer = 0, muzzleTimer = 0,
    energy = 0, maxEnergy = 100,
    shieldTimer = 0, buffTimer = 0, invulnTimer = 0,
    imgs = {}
}

local charColors = {
    {0, 0.9, 1},
    {0.2, 0.9, 0.45},
    {0.8, 0.35, 1}
}

local drawSizes = { 130, 130, 120 }

-- Ukuran hitbox
local hitboxSizes = {
    {76, 84}, -- char1
    {76, 34}, -- char2
    {68, 44}  -- char3
}

local function loadImg(path)
    if love.filesystem.getInfo(path) then
        return love.graphics.newImage(path)
    end
    return nil
end

function Player.loadAssets()
    local fallback = loadImg("assets/player.png")
    Player.imgs[1] = loadImg("assets/player1.png") or fallback
    Player.imgs[2] = loadImg("assets/player2.png") or fallback
    Player.imgs[3] = loadImg("assets/player3.png") or fallback
end

local function getSkillBtn()
    local w, h = love.graphics.getDimensions()
    return w - 90, h - 80, 46
end

function Player.reset(h, charType)
    Player.charType = charType or 1
    local hb = hitboxSizes[Player.charType] or {76, 34}
    Player.w = hb[1]
    Player.h = hb[2]
    Player.x, Player.y, Player.hp = 160, h / 2, Player.maxHp
    Player.bullets = {}
    Player.shootTimer, Player.muzzleTimer, Player.energy = 0, 0, 0
    Player.shieldTimer, Player.buffTimer, Player.invulnTimer = 0, 0, 0
end

function Player.addEnergy(amount)
    Player.energy = math.min(Player.maxEnergy, Player.energy + amount)
end

function Player.heal(amount)
    Player.hp = math.min(Player.maxHp, Player.hp + (amount or 1))
end

function Player.takeDamage(amount)
    if Player.shieldTimer > 0 or Player.invulnTimer > 0 then return false end
    Player.hp = math.max(0, Player.hp - (amount or 1))
    Player.invulnTimer = 0.5
    Sfx.play("hurt")
    return true
end

function Player.touchpressed(x, y, enemyBullets)
    local bx, by, br = getSkillBtn()
    if ((x - bx)^2 + (y - by)^2) <= br^2 and Player.energy >= Player.maxEnergy then
        Player.energy = 0
        Sfx.play("skill")
        if Player.charType == 1 then
            for i = #enemyBullets, 1, -1 do table.remove(enemyBullets, i) end
            for angle = -3, 3 do
                table.insert(Player.bullets, {
                    x = Player.x + 48, y = Player.y,
                    w = 24, h = 10, vx = 900, vy = angle * 75
                })
            end
            Player.muzzleTimer = 0.12
        elseif Player.charType == 2 then
            Player.shieldTimer = 4.0
        elseif Player.charType == 3 then
            Player.buffTimer = 5.0
        end
    end
end

function Player.touchmoved(dx, dy, w, h)
    Player.x = math.max(50, math.min(Player.x + dx, w - 50))
    Player.y = math.max(35, math.min(Player.y + dy, h - 35))
end

function Player.update(dt, w, h)
    if Player.shieldTimer > 0 then Player.shieldTimer = math.max(0, Player.shieldTimer - dt) end
    if Player.buffTimer > 0 then Player.buffTimer = math.max(0, Player.buffTimer - dt) end
    if Player.invulnTimer > 0 then Player.invulnTimer = math.max(0, Player.invulnTimer - dt) end
    if Player.muzzleTimer > 0 then Player.muzzleTimer = math.max(0, Player.muzzleTimer - dt) end

    local interval = (Player.buffTimer > 0) and 0.06 or 0.2
    Player.shootTimer = Player.shootTimer + dt
    if Player.shootTimer >= interval then
        Player.shootTimer = 0
        Player.muzzleTimer = 0.05
        Sfx.play("shoot")
        table.insert(Player.bullets, {
            x = Player.x + 48, y = Player.y,
            w = 22, h = 8, vx = 850, vy = 0
        })
    end

    for i = #Player.bullets, 1, -1 do
        local b = Player.bullets[i]
        b.x, b.y = b.x + b.vx * dt, b.y + b.vy * dt
        if b.x > w + 40 or b.y < -40 or b.y > h + 40 then
            table.remove(Player.bullets, i)
        end
    end
end

function Player.draw(score)
    local c = charColors[Player.charType] or charColors[1]
    local alpha = (Player.invulnTimer > 0) and 0.45 or 1.0
    local x, y = Player.x, Player.y

    local img = Player.imgs[Player.charType]
    if img ~= nil then
        local iw, ih = img:getDimensions()
        local target = drawSizes[Player.charType] or 130
        local scale = target / math.max(iw, ih)
        love.graphics.setColor(1, 1, 1, alpha)
        love.graphics.draw(img, x, y, 0, scale, scale, iw / 2, ih / 2)
    else
        local flameLen = math.random(14, 24)
        love.graphics.setColor(1, 0.55, 0.1, 0.85 * alpha)
        love.graphics.polygon("fill", x - 26, y - 7, x - 26 - flameLen, y, x - 26, y + 7)
        love.graphics.setColor(c[1], c[2], c[3], alpha)
        love.graphics.polygon("fill",
            x + 34, y, x + 4, y - 12, x - 16, y - 22, x - 28, y - 10,
            x - 24, y, x - 28, y + 10, x - 16, y + 22, x + 4, y + 12
        )
    end

    if SHOW_HITBOX then
        love.graphics.setLineWidth(3)
        love.graphics.setColor(0, 1, 0, 1)
        love.graphics.rectangle("line", x - Player.w / 2, y - Player.h / 2, Player.w, Player.h)
        love.graphics.setLineWidth(1)
    end

    if Player.muzzleTimer > 0 then
        love.graphics.setColor(1, 0.95, 0.5, 0.9)
        love.graphics.circle("fill", x + 52, y, 10)
    end

    if Player.shieldTimer > 0 then
        love.graphics.setColor(0.2, 1, 0.6, 0.28)
        love.graphics.circle("fill", x, y, 62)
        love.graphics.setColor(0.4, 1, 0.7, 0.9)
        love.graphics.setLineWidth(2.5)
        love.graphics.circle("line", x, y, 62)
        love.graphics.setLineWidth(1)
    end

    local bc = (Player.buffTimer > 0) and {1, 0.35, 0.95} or {1, 0.85, 0.15}
    for _, b in ipairs(Player.bullets) do
        love.graphics.setColor(bc[1], bc[2], bc[3], 0.5)
        love.graphics.rectangle("fill", b.x - b.w / 2 - 2, b.y - b.h / 2 - 2, b.w + 4, b.h + 4, 4, 4)
        love.graphics.setColor(1, 1, 0.95)
        love.graphics.rectangle("fill", b.x - b.w / 2, b.y - b.h / 2 + 1, b.w, b.h - 2, 3, 3)
    end

    love.graphics.setColor(0.1, 0.12, 0.18, 0.85)
    love.graphics.rectangle("fill", 20, 20, 204, 22, 6, 6)
    love.graphics.setColor(0.2, 0.9, 0.4)
    love.graphics.rectangle("fill", 22, 22, 200 * (Player.hp / Player.maxHp), 18, 4, 4)
    love.graphics.setColor(1, 1, 1)
    love.graphics.print("HP: " .. Player.hp .. "/" .. Player.maxHp .. " | Skor: " .. score, 20, 48)

    if Player.shieldTimer > 0 then
        love.graphics.setColor(0.4, 1, 0.7)
        love.graphics.print(string.format("SHIELD: %.1fs", Player.shieldTimer), 20, 72)
    elseif Player.buffTimer > 0 then
        love.graphics.setColor(0.95, 0.5, 1)
        love.graphics.print(string.format("ATK SPD UP: %.1fs", Player.buffTimer), 20, 72)
    end

    local bx, by, br = getSkillBtn()
    if Player.energy >= Player.maxEnergy then
        love.graphics.setColor(c[1], c[2], c[3], 0.95)
        love.graphics.circle("fill", bx, by, br)
        love.graphics.setColor(1, 1, 1)
        love.graphics.setLineWidth(2)
        love.graphics.circle("line", bx, by, br + 3)
        love.graphics.setLineWidth(1)
        love.graphics.printf("SKILL", bx - br, by - 8, br * 2, "center")
    else
        love.graphics.setColor(0.2, 0.25, 0.35, 0.8)
        love.graphics.circle("fill", bx, by, br)
        love.graphics.setColor(0.85, 0.85, 0.85)
        love.graphics.printf(math.floor(Player.energy) .. "%", bx - br, by - 8, br * 2, "center")
    end
end

return Player
