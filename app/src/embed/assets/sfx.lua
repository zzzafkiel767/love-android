local Sfx = {
    sounds = {},
    baseVol = {},
    bgms = {},
    sfxVol = 1.0,
    bgmVol = 0.5,
    bgmIndex = 1
}

local function loadAudio(basePath, mode)
    for _, ext in ipairs({".wav", ".ogg", ".mp3", ".flac"}) do
        local path = basePath .. ext
        if love.filesystem.getInfo(path) then
            return love.audio.newSource(path, mode)
        end
    end
    return nil
end

local function saveSettings()
    local data = string.format("%.2f,%.2f,%d", Sfx.sfxVol, Sfx.bgmVol, Sfx.bgmIndex)
    love.filesystem.write("settings.txt", data)
end

local function loadSettings()
    if love.filesystem.getInfo("settings.txt") then
        local data = love.filesystem.read("settings.txt")
        local sv, bv, bi = string.match(data or "", "([^,]+),([^,]+),([^,]+)")
        Sfx.sfxVol   = math.max(0, math.min(1, tonumber(sv) or 1.0))
        Sfx.bgmVol   = math.max(0, math.min(1, tonumber(bv) or 0.5))
        Sfx.bgmIndex = math.max(1, math.min(3, math.floor(tonumber(bi) or 1)))
    end
end

function Sfx.load()
    loadSettings()

    Sfx.sounds.shoot     = loadAudio("assets/sfx/shoot", "static")
    Sfx.sounds.explosion = loadAudio("assets/sfx/explosion", "static")
    Sfx.sounds.pickup    = loadAudio("assets/sfx/pickup", "static")
    Sfx.sounds.skill     = loadAudio("assets/sfx/skill", "static")
    Sfx.sounds.warning   = loadAudio("assets/sfx/warning", "static")
    Sfx.sounds.hurt      = loadAudio("assets/sfx/hurt", "static")

    if Sfx.sounds.warning then
        Sfx.sounds.warning:setLooping(true)
    end

    Sfx.baseVol = {
        shoot = 0.35, explosion = 1.0, pickup = 1.0,
        skill = 1.0,  warning = 1.0,   hurt = 1.0
    }

    local fallbackBgm = loadAudio("assets/sfx/bgm", "stream")
    Sfx.bgms[1] = loadAudio("assets/sfx/bgm1", "stream") or fallbackBgm
    Sfx.bgms[2] = loadAudio("assets/sfx/bgm2", "stream")
    Sfx.bgms[3] = loadAudio("assets/sfx/bgm3", "stream")

    for i = 1, 3 do
        if Sfx.bgms[i] then
            Sfx.bgms[i]:setLooping(true)
        end
    end

    Sfx.setBgm(Sfx.bgmIndex)
end

function Sfx.setSfxVolume(v)
    Sfx.sfxVol = math.max(0, math.min(1, math.floor(v * 10 + 0.5) / 10))
    saveSettings()
end

function Sfx.setBgmVolume(v)
    Sfx.bgmVol = math.max(0, math.min(1, math.floor(v * 10 + 0.5) / 10))
    local cur = Sfx.bgms[Sfx.bgmIndex]
    if cur then cur:setVolume(Sfx.bgmVol) end
    saveSettings()
end

function Sfx.setBgm(idx)
    for i = 1, 3 do
        if Sfx.bgms[i] then Sfx.bgms[i]:stop() end
    end
    Sfx.bgmIndex = idx
    local cur = Sfx.bgms[idx]
    if cur then
        cur:setVolume(Sfx.bgmVol)
        cur:play()
    end
    saveSettings()
end

function Sfx.play(name)
    if Sfx.sfxVol <= 0 then return end
    local s = Sfx.sounds[name]
    if s then
        local base = Sfx.baseVol[name] or 1.0
        s:setVolume(base * Sfx.sfxVol)
        s:stop()
        s:play()
    end
end

function Sfx.stop(name)
    local s = Sfx.sounds[name]
    if s then
        s:stop()
    end
end

return Sfx
