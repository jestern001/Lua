-- Ball object
local startX = 620
local startY = 200
local startX = 400
local startY = 550

local ball = {
    x = startX,
    y = startY,
    vx = 0,
    vy = 0,
    radius = 8,
    friction = 0.99,
}
local balls = {
    { x = startX, y = startY, vx = 0, vy = 0, radius = 8, friction = 0.99 },
    { x = startX, y = startY, vx = 0, vy = 0, radius = 8, friction = 0.99 }
}
local ball = balls[1]

local hole = {
    x = 640,
    y = 180,
    radius = 12
}

local aimAngle = -math.pi / 2
local aimLength = 50

-- Hole sinking animation
local sinking = false
local sinkTime = 0
local sinkDuration = 2.5  -- seconds to sink

-- Multiplayer state
local currentPlayer = 1
local strokes = {0, 0}
local waitingForStop = false

-- Course walls as line segments
local walls = {
    {300, 580, 500, 580},
    {500, 580, 500, 520},
    {500, 520, 440, 520},
    {440, 520, 440, 280},
    {440, 280, 680, 280},
    {680, 280, 680, 120},
    {680, 120, 360, 120},
    {360, 120, 360, 280},
    {360, 280, 360, 520},
    {360, 520, 300, 520},
    {300, 520, 300, 580}
}

function bounceOffWall(x1, y1, x2, y2)
    local dx = x2 - x1
    local dy = y2 - y1
    local len = math.sqrt(dx * dx + dy * dy)
    if len == 0 then return end
    
    dx = dx / len
    dy = dy / len
    
    local px = ball.x - x1
    local py = ball.y - y1
    local proj = px * dx + py * dy
    proj = math.max(0, math.min(len, proj))
    
    local closestX = x1 + dx * proj
    local closestY = y1 + dy * proj
    
    local distX = ball.x - closestX
    local distY = ball.y - closestY
    local dist = math.sqrt(distX * distX + distY * distY)
    
    if dist < ball.radius and dist > 0 then
        local nx = distX / dist
        local ny = distY / dist
        
        ball.x = closestX + nx * ball.radius
        ball.y = closestY + ny * ball.radius
        
        local dotProd = ball.vx * nx + ball.vy * ny
        ball.vx = (ball.vx - 2 * dotProd * nx) * 0.8
        ball.vy = (ball.vy - 2 * dotProd * ny) * 0.8
    end
end

function love.update(dt)
    -- Apply friction
    ball.vx = ball.vx * ball.friction
    ball.vy = ball.vy * ball.friction
    
    -- Stop ball if velocity is very small
    if math.abs(ball.vx) < 0.1 then ball.vx = 0 end
    if math.abs(ball.vy) < 0.1 then ball.vy = 0 end
    
    -- Update position
    ball.x = ball.x + ball.vx
    ball.y = ball.y + ball.vy
    
    -- Bounce off course walls
    for _, wall in ipairs(walls) do
        bounceOffWall(wall[1], wall[2], wall[3], wall[4])
    end

    -- Bounce off screen edges
    if ball.x - ball.radius < 0 then
        ball.x = ball.radius
        ball.vx = -ball.vx * 0.8
    elseif ball.x + ball.radius > 800 then
        ball.x = 800 - ball.radius
        ball.vx = -ball.vx * 0.8
    end
    
    if ball.y - ball.radius < 0 then
        ball.y = ball.radius
        ball.vy = -ball.vy * 0.8
    elseif ball.y + ball.radius > 600 then
        ball.y = 600 - ball.radius
        ball.vy = -ball.vy * 0.8
    end

    -- Check for hole collision
    local dx = ball.x - hole.x
    local dy = ball.y - hole.y
    local dist = math.sqrt(dx * dx + dy * dy)
    
    -- If ball passes through near the hole center
    if dist < hole.radius and not sinking then
        local speed = math.sqrt(ball.vx * ball.vx + ball.vy * ball.vy)
        
        -- Apply a "gravity" pull towards the center of the hole
        -- This helps "suck" the ball in and makes it feel more natural
        local pullStrength = 0.2
        ball.vx = ball.vx + (hole.x - ball.x) * pullStrength
        ball.vy = ball.vy + (hole.y - ball.y) * pullStrength

        -- If the ball is moving slow enough or hits near the center, it sinks.
        -- Increased threshold from 2.5 to 5.0 for a more forgiving feel.
        if speed < 5.0 or dist < hole.radius * 0.5 then
            ball.x = hole.x
            ball.y = hole.y
            ball.vx = 0
            ball.vy = 0
            sinking = true
        else
            -- If it rolls over at high speed, it slows down slightly (energy loss)
            ball.vx = ball.vx * 0.95
            ball.vy = ball.vy * 0.95
        end
    end

    -- Switch turns when ball stops moving
    if waitingForStop and ball.vx == 0 and ball.vy == 0 and not sinking then
        currentPlayer = (currentPlayer == 1) and 2 or 1
        ball = balls[currentPlayer]
        waitingForStop = false
        
        -- Add to start only if it's the player's first turn (0 strokes recorded)
        if strokes[currentPlayer] == 0 then
            ball.x = startX
            ball.y = startY
        end
        aimAngle = -math.pi / 2
        aimLength = 50
    end

    -- Aim controls while the ball is stopped
    if ball.vx == 0 and ball.vy == 0 and not sinking then
        if love.keyboard.isDown("left") then
            aimAngle = aimAngle - math.rad(180) * dt
        elseif love.keyboard.isDown("right") then
            aimAngle = aimAngle + math.rad(180) * dt
        end

        if love.keyboard.isDown("up") then
            aimLength = math.min(90, aimLength + 80 * dt)
        elseif love.keyboard.isDown("down") then
            aimLength = math.max(20, aimLength - 80 * dt)
        end
    end

    -- Reset with R key
    if love.keyboard.isDown("r") then
        ball.x = startX
        ball.y = startY
        ball.vx = 0
        ball.vy = 0
        for i = 1, 2 do
            balls[i].x = startX
            balls[i].y = startY
            balls[i].vx = 0
            balls[i].vy = 0
        end
        ball = balls[1]
        aimAngle = -math.pi / 2
        aimLength = 50
        sinking = false
        currentPlayer = 1
        strokes = {0, 0}
        waitingForStop = false
    end
end

function love.keypressed(key)
    -- Hit ball or reset with spacebar
    if key == "space" then
        if sinking then
            ball.x = startX
            ball.y = startY
            ball.vx = 0
            ball.vy = 0
            for i = 1, 2 do
                balls[i].x = startX
                balls[i].y = startY
                balls[i].vx = 0
                balls[i].vy = 0
            end
            ball = balls[1]
            aimAngle = -math.pi / 2
            aimLength = 50
            sinking = false
            currentPlayer = 1
            strokes = {0, 0}
            waitingForStop = false
        elseif ball.vx == 0 and ball.vy == 0 then
            local minPower = 0.48
            local maxPower = 8
            local normalized = (aimLength - 20) / (90 - 20)
            local power = minPower + normalized * (maxPower - minPower)
            ball.vx = math.cos(aimAngle) * power
            ball.vy = math.sin(aimAngle) * power
            strokes[currentPlayer] = strokes[currentPlayer] + 1
            waitingForStop = true
        end
    end
end

function love.draw()
    -- Draw background
    love.graphics.clear(0.1, 0.35, 0.1)

    -- Draw simple course layout
    love.graphics.setColor(0.2, 0.65, 0.2)
    love.graphics.rectangle("fill", 300, 520, 200, 60)
    love.graphics.rectangle("fill", 360, 280, 80, 240)
    love.graphics.rectangle("fill", 360, 120, 320, 160)

    love.graphics.setColor(0.4, 0.4, 0.4)
    love.graphics.setLineWidth(6)
    love.graphics.polygon("line",
        300, 580,
        500, 580,
        500, 520,
        440, 520,
        440, 280,
        680, 280,
        680, 120,
        360, 120,
        360, 280,
        360, 520,
        300, 520)
    love.graphics.setLineWidth(1)

    -- Draw hole
    love.graphics.setColor(0, 0, 0)
    love.graphics.circle("fill", hole.x, hole.y, hole.radius)

    -- Draw both balls
    for i = 1, 2 do
        local visible = true
        -- Hide Player 2 until Player 1's first turn is complete
        if i == 2 and currentPlayer == 1 and strokes[2] == 0 then
            visible = false
        end

        if visible then
            if i == 1 then
                love.graphics.setColor(1, 1, 1) -- Player 1 is White
            else
                love.graphics.setColor(1, 1, 0) -- Player 2 is Yellow
            end
            love.graphics.circle("fill", balls[i].x, balls[i].y, balls[i].radius)
        end
    end
    
    -- Draw arrow (aim direction)
    if ball.vx == 0 and ball.vy == 0 and not sinking then
        local arrowLength = aimLength
        local headSize = 10
        local offset = ball.radius + 4
        local dx = math.cos(aimAngle)
        local dy = math.sin(aimAngle)
        local startX = ball.x + dx * offset
        local startY = ball.y + dy * offset
        local tipX = ball.x + dx * arrowLength
        local tipY = ball.y + dy * arrowLength
        local baseX = ball.x + dx * (arrowLength - headSize)
        local baseY = ball.y + dy * (arrowLength - headSize)
        local perpX = -dy
        local perpY = dx

        local t = (aimLength - 20) / (90 - 20)
        local arrowR = 1
        local arrowG = 1 - t
        love.graphics.setColor(arrowR, arrowG, 0)
        love.graphics.setLineWidth(4)
        love.graphics.line(startX, startY, baseX, baseY)
        love.graphics.setLineWidth(1)
        love.graphics.polygon("fill",
            tipX, tipY,
            baseX + perpX * 6, baseY + perpY * 6,
            baseX - perpX * 6, baseY - perpY * 6)
    end
    
    -- Draw instructions
    love.graphics.setColor(1, 1, 1)
    love.graphics.print("LEFT/RIGHT to aim, UP/DOWN to change length, SPACE to hit", 10, 10)
    love.graphics.print("Press R to reset", 10, 30)
    love.graphics.print(string.format("Length: %.0f", aimLength), 10, 50)
    love.graphics.print(string.format("Player %d's Turn | Length: %.0f", currentPlayer, aimLength), 10, 50)
    love.graphics.print(string.format("Strokes - P1: %d  P2: %d", strokes[1], strokes[2]), 10, 70)

    -- Draw goal message
    if sinking then
        love.graphics.setColor(0, 0, 0, 0.5)
        love.graphics.rectangle("fill", 0, 260, 800, 80)
        love.graphics.setColor(1, 1, 1)
        love.graphics.printf("GOAL!", 0, 280, 800, "center")
        love.graphics.printf("PLAYER " .. currentPlayer .. " SINKS IT!", 0, 280, 800, "center")
        love.graphics.printf("Press SPACE to play again", 0, 310, 800, "center")
    end
end