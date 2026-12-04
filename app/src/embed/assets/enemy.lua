local SHOW_HITBOX = false 
local Sfx = require("sfx")

local Enemy = {
    list = {}, bullets = {}, pickups = {}, particles = {}, rings = {},
    boss = nil, nextBossScore = 10000, bossCount = 0,
    warningTimer = 0,
    spawnTimer = 0, powerupTimer = 0, healTimer = 0,
    imgs = {}
}

local function loadImg(path)
    if love.filesystem.getInfo(path) then
        return love.graphics.newImage(path)
    end
    return nil
end

function Enemy.loadAssets()
    local fallback = loadImg("assets/enemy.png")
    Enemy.imgs.small  = loadImg("assets/enemy_small.png") or fallback
    Enemy.imgs.medium = loadImg("assets/enemy_medium.png") or fallback
    Enemy.imgs.large  = loadImg("assets/enemy_large.png") or fallback
    Enemy.imgs.boss   = loadImg("assets/boss.png")
end

function Enemy.reset()
    Sfx.stop("warning")
    Enemy.list, Enemy.bullets, Enemy.pickups = {}, {}, {}
    Enemy.particles, Enemy.rings = {}, {}
    Enemy.boss = nil
    Enemy.nextBossScore = 10000
    Enemy.bossCount = 0
    Enemy.warningTimer = 0
    Enemy.spawnTimer, Enemy.powerupTimer, Enemy.healTimer = 0, 0, 0
end

local function spawnExplosion(x, y, color, count, ringSize)
    table.insert(Enemy.rings, {
        x = x, y = y, r = 8, maxR = ringSize or 42,
        life = 0.35, maxLife = 0.35, color = color or {1, 0.7, 0.2}
    })
    for i = 1, (count or 14) do
        local ang = math.random() * math.pi * 2
        local spd = math.random(70, 280)
        local life = math.random(25, 55) / 100
        table.insert(Enemy.particles, {
            x = x, y = y,
            vx = math.cos(ang) * spd, vy = math.sin(ang) * spd,
            size = math.random(4, 9),
            life = life, maxLife = life,
            color = color or {1, 0.7, 0.2}
        })
    end
end

local function pointToSegmentDist(px, py, x1, y1, x2, y2)
    local dx, dy = x2 - x1, y2 - y1
    local len2 = dx * dx + dy * dy
    if len2 == 0 then return math.sqrt((px - x1)^2 + (py - y1)^2) end
    local t = math.max(0, math.min(1, ((px - x1) * dx + (py - y1) * dy) / len2))
    local projX, projY = x1 + t * dx, y1 + t * dy
    return math.sqrt((px - projX)^2 + (py - projY)^2)
end

local function spawnPickup(x, y, kind)
    table.insert(Enemy.pickups, { x = x, y = y, w = 28, h = 28, vx = -135, kind = kind })
end

local function spawnEnemyByScore(w, h, score)
    local roll = math.random()
    local mediumChance = math.min(0.40, 0.20 + score / 40000)
    local largeChance  = math.min(0.30, 0.12 + score / 50000)

    if roll < largeChance then
        table.insert(Enemy.list, {
            kind = "large", x = w + 80, y = math.random(65, h - 65),
            w = 108, h = 48, dw = 145,
            hp = 4, maxHp = 4, points = 400, damage = 2,
            speed = 145, fireRate = 1.8, bulletSpeed = -400,
            shootTimer = math.random() * 1.2, flashTimer = 0, color = {0.75, 0.15, 0.3}
        })
    elseif roll < largeChance + mediumChance then
        table.insert(Enemy.list, {
            kind = "medium", x = w + 65, y = math.random(60, h - 60),
            w = 66, h = 64, dw = 92,
            hp = 2, maxHp = 2, points = 250, damage = 1,
            speed = 195, fireRate = 1.0, bulletSpeed = -500,
            shootTimer = math.random() * 0.8, flashTimer = 0, color = {1, 0.55, 0.1}
        })
    else
        table.insert(Enemy.list, {
            kind = "small", x = w + 55, y = math.random(50, h - 50),
            w = 62, h = 28, dw = 88,
            hp = 1, maxHp = 1, points = 100, damage = 1,
            speed = 230, fireRate = 1.8, bulletSpeed = -400,
            shootTimer = math.random() * 1.2, flashTimer = 0, color = {1, 0.25, 0.3}
        })
    end
end

local function spawnBoss(w, h, score)
    Enemy.bossCount = Enemy.bossCount + 1
    local scale = math.floor(score / 10000)
    local ultInterval = math.max(5.5, 10.0 - (scale - 1) * 2.5)
    local maxHp = 45 + (scale - 1) * 30

    Enemy.boss = {
        x = w + 120, targetX = w - 170, y = h / 2,
        w = 145, h = 95, dw = 190,
        hp = maxHp, maxHp = maxHp,
        vy = 145 + (scale - 1) * 20,
        shootTimer = 0, flashTimer = 0,
        ultInterval = ultInterval,
        ultTimer = ultInterval,
        ultState = "idle",
        ultPhaseTimer = 0
    }
end

local function getBossLasers(boss, h)
    local sx, sy = boss.x - 65, boss.y
    return {
        { sx, sy, 0, h / 2 },
        { sx, sy, 0, 45 },
        { sx, sy, 0, h - 45 }
    }
end

function Enemy.update(dt, w, h, player, score, checkHit)
    local gained, shake = 0, 0

    for i = #Enemy.rings, 1, -1 do
        local rg = Enemy.rings[i]
        rg.life = rg.life - dt
        if rg.life <= 0 then table.remove(Enemy.rings, i) end
    end

    for i = #Enemy.particles, 1, -1 do
        local pt = Enemy.particles[i]
        pt.x, pt.y = pt.x + pt.vx * dt, pt.y + pt.vy * dt
        pt.life = pt.life - dt
        if pt.life <= 0 then table.remove(Enemy.particles, i) end
    end

    Enemy.powerupTimer = Enemy.powerupTimer + dt
    if Enemy.powerupTimer >= 8.5 then
        Enemy.powerupTimer = 0
        spawnPickup(w + 30, math.random(60, h - 60), "energy")
    end

    Enemy.healTimer = Enemy.healTimer + dt
    if Enemy.healTimer >= 15.0 then
        Enemy.healTimer = 0
        spawnPickup(w + 30, math.random(60, h - 60), "heal")
    end

    if Enemy.boss == nil and Enemy.warningTimer > 0 then
        Enemy.warningTimer = Enemy.warningTimer - dt
        if Enemy.warningTimer <= 0 then
            Enemy.warningTimer = 0
            Sfx.stop("warning")
            spawnBoss(w, h, score)
        end
    elseif Enemy.boss == nil and score >= Enemy.nextBossScore then
        Enemy.warningTimer = 2.5
        Sfx.play("warning")
    elseif Enemy.boss == nil then
        local spawnDelay = math.max(0.65, 1.15 - (score / 25000))
        Enemy.spawnTimer = Enemy.spawnTimer + dt
        if Enemy.spawnTimer >= spawnDelay then
            Enemy.spawnTimer = 0
            spawnEnemyByScore(w, h, score)
        end
    end

    local boss = Enemy.boss
    if boss ~= nil then
        if boss.flashTimer > 0 then boss.flashTimer = math.max(0, boss.flashTimer - dt) end
        if boss.x > boss.targetX then
            boss.x = boss.x - 160 * dt
        else
            if boss.ultState == "idle" then
                boss.y = boss.y + boss.vy * dt
                if boss.y < 95 then boss.y, boss.vy = 95, math.abs(boss.vy) end
                if boss.y > h - 95 then boss.y, boss.vy = h - 95, -math.abs(boss.vy) end

                boss.shootTimer = boss.shootTimer + dt
                if boss.shootTimer >= 1.3 then
                    boss.shootTimer = 0
                    for spread = -2, 2 do
                        table.insert(Enemy.bullets, {
                            x = boss.x - 65, y = boss.y,
                            w = 16, h = 16, vx = -390, vy = spread * 105, damage = 1
                        })
                    end
                end

                boss.ultTimer = boss.ultTimer - dt
                if boss.ultTimer <= 0 then boss.ultState = "moving_center" end

            elseif boss.ultState == "moving_center" then
                local cy = h / 2
                local diff = cy - boss.y
                if math.abs(diff) <= 6 then
                    boss.y = cy
                    boss.ultState = "warning"
                    boss.ultPhaseTimer = 1.5
                else
                    boss.y = boss.y + (diff > 0 and 1 or -1) * 260 * dt
                end

            elseif boss.ultState == "warning" then
                boss.ultPhaseTimer = boss.ultPhaseTimer - dt
                if boss.ultPhaseTimer <= 0 then
                    boss.ultState = "firing"
                    boss.ultPhaseTimer = 1.2
                    shake = math.max(shake, 6)
                end

            elseif boss.ultState == "firing" then
                boss.ultPhaseTimer = boss.ultPhaseTimer - dt
                for _, l in ipairs(getBossLasers(boss, h)) do
                    if pointToSegmentDist(player.x, player.y, l[1], l[2], l[3], l[4]) < (16 + player.h / 2) then
                        if player.takeDamage(2) then shake = math.max(shake, 8) end
                    end
                end
                if boss.ultPhaseTimer <= 0 then
                    boss.ultState = "idle"
                    boss.ultTimer = boss.ultInterval
                end
            end
        end

        for i = #player.bullets, 1, -1 do
            if Enemy.boss ~= nil and checkHit(player.bullets[i], Enemy.boss) then
                table.remove(player.bullets, i)
                Enemy.boss.hp = Enemy.boss.hp - 1
                Enemy.boss.flashTimer = 0.05
                if Enemy.boss.hp <= 0 then
                    spawnExplosion(Enemy.boss.x, Enemy.boss.y, {1, 0.35, 0.55}, 48, 120)
                    Sfx.play("explosion")
                    shake = 12
                    gained = gained + 1000
                    Enemy.nextBossScore = score + gained + 10000
                    player.heal(1)
                    spawnPickup(Enemy.boss.x, Enemy.boss.y, "energy")
                    Enemy.boss = nil
                    break
                end
            end
        end
    end

    for i = #Enemy.pickups, 1, -1 do
        local p = Enemy.pickups[i]
        p.x = p.x + p.vx * dt
        if checkHit(p, player) then
            Sfx.play("pickup")
            if p.kind == "energy" then player.addEnergy(25)
            else player.heal(1) end
            table.remove(Enemy.pickups, i)
        elseif p.x < -30 then
            table.remove(Enemy.pickups, i)
        end
    end

    for i = #Enemy.bullets, 1, -1 do
        local eb = Enemy.bullets[i]
        eb.x, eb.y = eb.x + eb.vx * dt, eb.y + (eb.vy or 0) * dt
        if checkHit(eb, player) then
            table.remove(Enemy.bullets, i)
            if player.takeDamage(eb.damage or 1) then shake = math.max(shake, 7) end
        elseif eb.x < -30 or eb.y < -30 or eb.y > h + 30 then
            table.remove(Enemy.bullets, i)
        end
    end

    for i = #Enemy.list, 1, -1 do
        local e = Enemy.list[i]
        if e.flashTimer > 0 then e.flashTimer = math.max(0, e.flashTimer - dt) end
        e.x = e.x - e.speed * dt
        e.shootTimer = e.shootTimer + dt
        if e.shootTimer >= e.fireRate then
            e.shootTimer = 0
            local bSize = (e.kind == "large") and 20 or 14
            table.insert(Enemy.bullets, {
                x = e.x - e.w / 2, y = e.y,
                w = bSize, h = bSize, vx = e.bulletSpeed, vy = 0, damage = e.damage
            })
        end

        local destroyed = false
        for j = #player.bullets, 1, -1 do
            if checkHit(e, player.bullets[j]) then
                table.remove(player.bullets, j)
                e.hp = e.hp - 1
                e.flashTimer = 0.06
                if e.hp <= 0 then
                    spawnExplosion(e.x, e.y, e.color, 16, e.kind == "large" and 65 or 40)
                    Sfx.play("explosion")
                    local dropRoll = math.random()
                    if dropRoll < 0.16 then spawnPickup(e.x, e.y, "energy")
                    elseif dropRoll < 0.24 then spawnPickup(e.x, e.y, "heal") end
                    gained = gained + e.points
                    table.remove(Enemy.list, i)
                    destroyed = true
                    break
                end
            end
        end

        if not destroyed then
            if checkHit(e, player) then
                spawnExplosion(e.x, e.y, e.color, 12, 42)
                Sfx.play("explosion")
                table.remove(Enemy.list, i)
                if player.takeDamage(e.damage) then shake = math.max(shake, 7) end
            elseif e.x < -90 then
                table.remove(Enemy.list, i)
            end
        end
    end

    return gained, (player.hp <= 0), shake
end

local function drawEnemyShip(e)
    local x, y = e.x, e.y
    local img = Enemy.imgs[e.kind]
    if img ~= nil then
        local iw, ih = img:getDimensions()
        local scale = (e.dw or e.w) / math.max(iw, ih)
        love.graphics.setColor((e.flashTimer > 0) and {1, 0.4, 0.4} or {1, 1, 1})
        love.graphics.draw(img, x, y, 0, scale, scale, iw / 2, ih / 2)
    else
        love.graphics.setColor((e.flashTimer > 0) and {1, 1, 1} or e.color)
        if e.kind == "small" then
            love.graphics.polygon("fill", x - 24, y, x + 20, y - 16, x + 12, y, x + 20, y + 16)
        elseif e.kind == "medium" then
            love.graphics.polygon("fill", x - 30, y, x - 6, y - 14, x + 24, y - 22, x + 16, y, x + 24, y + 22, x - 6, y + 14)
        else
            love.graphics.polygon("fill", x - 38, y - 12, x - 38, y + 12, x - 12, y + 30, x + 36, y + 24, x + 36, y - 24, x - 12, y - 30)
        end
    end

    if SHOW_HITBOX then
        love.graphics.setLineWidth(3)
        love.graphics.setColor(1, 0.2, 0.2, 1)
        love.graphics.rectangle("line", x - e.w / 2, y - e.h / 2, e.w, e.h)
        love.graphics.setLineWidth(1)
    end

    if e.kind == "large" then
        love.graphics.setColor(0.1, 0.1, 0.1, 0.8)
        love.graphics.rectangle("fill", x - 24, y - 42, 48, 6)
        love.graphics.setColor(1, 0.3, 0.4)
        love.graphics.rectangle("fill", x - 24, y - 42, 48 * (e.hp / e.maxHp), 6)
    end
end

function Enemy.draw(w, h)
    for _, rg in ipairs(Enemy.rings) do
        local p = 1 - (rg.life / rg.maxLife)
        love.graphics.setColor(rg.color[1], rg.color[2], rg.color[3], 1 - p)
        love.graphics.setLineWidth(3 * (1 - p) + 1)
        love.graphics.circle("line", rg.x, rg.y, rg.r + (rg.maxR - rg.r) * p)
    end
    love.graphics.setLineWidth(1)

    for _, pt in ipairs(Enemy.particles) do
        local a = pt.life / pt.maxLife
        love.graphics.setColor(pt.color[1], pt.color[2], pt.color[3], a)
        love.graphics.circle("fill", pt.x, pt.y, pt.size * a)
    end

    for _, p in ipairs(Enemy.pickups) do
        if p.kind == "energy" then
            love.graphics.setColor(0.2, 1, 0.5, 0.35)
            love.graphics.circle("fill", p.x, p.y, p.w * 0.7)
            love.graphics.setColor(0.2, 1, 0.5)
            love.graphics.circle("fill", p.x, p.y, p.w / 2)
            love.graphics.setColor(1, 1, 1)
            love.graphics.printf("E", p.x - 10, p.y - 7, 20, "center")
        else
            love.graphics.setColor(1, 0.25, 0.45, 0.35)
            love.graphics.circle("fill", p.x, p.y, p.w * 0.7)
            love.graphics.setColor(1, 0.25, 0.45)
            love.graphics.rectangle("fill", p.x - p.w / 2, p.y - p.h / 2, p.w, p.h, 6, 6)
            love.graphics.setColor(1, 1, 1)
            love.graphics.printf("+", p.x - 10, p.y - 7, 20, "center")
        end
    end

    for _, eb in ipairs(Enemy.bullets) do
        local c = (eb.damage or 1) > 1 and {1, 0.2, 0.7} or {1, 0.5, 0.1}
        love.graphics.setColor(c[1], c[2], c[3], 0.45)
        love.graphics.circle("fill", eb.x, eb.y, eb.w * 0.75)
        love.graphics.setColor(1, 0.95, 0.85)
        love.graphics.circle("fill", eb.x, eb.y, eb.w * 0.38)
    end

    for _, e in ipairs(Enemy.list) do
        drawEnemyShip(e)
    end

    if Enemy.warningTimer > 0 then
        local blink = (math.floor(Enemy.warningTimer * 6) % 2 == 0)
        love.graphics.setColor(0.85, 0.08, 0.15, blink and 0.75 or 0.35)
        love.graphics.rectangle("fill", 0, h / 2 - 42, w, 84)
        love.graphics.setColor(1, 1, 1)
        love.graphics.printf("WARNING! BOSS MENDEKAT!", 0, h / 2 - 10, w, "center")
    end

    local boss = Enemy.boss
    if boss ~= nil then
        if boss.ultState == "warning" then
            love.graphics.setColor(1, 0.1, 0.1, 0.75)
            love.graphics.setLineWidth(4)
            for _, l in ipairs(getBossLasers(boss, h)) do
                love.graphics.line(l[1], l[2], l[3], l[4])
            end
            love.graphics.setLineWidth(1)
        elseif boss.ultState == "firing" then
            love.graphics.setColor(1, 0.25, 0.25, 0.9)
            love.graphics.setLineWidth(26)
            for _, l in ipairs(getBossLasers(boss, h)) do
                love.graphics.line(l[1], l[2], l[3], l[4])
            end
            love.graphics.setColor(1, 0.9, 0.9)
            love.graphics.setLineWidth(10)
            for _, l in ipairs(getBossLasers(boss, h)) do
                love.graphics.line(l[1], l[2], l[3], l[4])
            end
            love.graphics.setLineWidth(1)
        end

        if Enemy.imgs.boss ~= nil then
            local iw, ih = Enemy.imgs.boss:getDimensions()
            local scale = (boss.dw or boss.w) / math.max(iw, ih)
            love.graphics.setColor((boss.flashTimer > 0) and {1, 0.4, 0.4} or {1, 1, 1})
            love.graphics.draw(Enemy.imgs.boss, boss.x, boss.y, 0, scale, scale, iw / 2, ih / 2)
        else
            love.graphics.setColor((boss.flashTimer > 0) and {1, 1, 1} or {0.85, 0.15, 0.45})
            love.graphics.polygon("fill",
                boss.x - 52, boss.y, boss.x - 20, boss.y - 48,
                boss.x + 48, boss.y - 36, boss.x + 36, boss.y,
                boss.x + 48, boss.y + 36, boss.x - 20, boss.y + 48
            )
        end

        if SHOW_HITBOX then
            love.graphics.setLineWidth(3)
            love.graphics.setColor(1, 1, 0, 1)
            love.graphics.rectangle("line", boss.x - boss.w / 2, boss.y - boss.h / 2, boss.w, boss.h)
            love.graphics.setLineWidth(1)
        end

        local barW = w * 0.45
        local barX = (w - barW) / 2
        love.graphics.setColor(0.15, 0.15, 0.15, 0.85)
        love.graphics.rectangle("fill", barX, 20, barW, 22, 6, 6)
        love.graphics.setColor(0.95, 0.2, 0.35)
        love.graphics.rectangle("fill", barX, 20, barW * (boss.hp / boss.maxHp), 22, 6, 6)
        love.graphics.setColor(1, 1, 1)
        love.graphics.printf("BOSS LV." .. Enemy.bossCount, barX, 23, barW, "center")
    end
end

return Enemy
