-- main.lua
love.graphics.setDefaultFilter("nearest", "nearest")

local screenWidth, screenHeight = 1100, 600
local gameState = "menu"
local titleImage
local backgroundImage
local ballImage
local menuPressTime = 0
local menuPressDuration = 0.16
local menuPressMode = 1
local currentMode = 1

local bar = {
    x = 150,
    y = 50,
    w = 500,
    h = 26
}

local maxHoldTime = 1.0
local rightBarStart = 0.58
local rightBarEnd = 1.0
local windowWidthRatio = 0.12
local untilMissStartWindowRatio = 0.90
local untilMissShrinkPerShot = 0.10
local untilMissMinimumWindowRatio = 0.15

local targetMin = 1.2
local targetMax = 1.5

local holdActive = false
local holdTime = 0
local lastHoldTime = 0
local score = 0
local shotsTaken = 0
local shotsMade = 0
local untilMissHighScore = 0
local practiceSessionShotsTaken = 0
local practiceSessionShotsMade = 0
local shotAnimation
local shotCooldown = 0
local shotCooldownDuration = 0.3
local message = "Hold Spacebar and release in the green zone"

local function clamp(value, minValue, maxValue)
    return math.max(minValue, math.min(maxValue, value))
end

local function setRandomTargetWindow()
    local minTime = maxHoldTime * rightBarStart
    local maxTime = maxHoldTime * rightBarEnd
    local windowRatio = windowWidthRatio
    if currentMode == 2 then
        windowRatio = math.max(untilMissMinimumWindowRatio,
            untilMissStartWindowRatio - score * untilMissShrinkPerShot)
    end
    local windowSeconds = (maxTime - minTime) * windowRatio
    local startTime = math.random() * (maxTime - minTime - windowSeconds) + minTime
    targetMin = startTime
    targetMax = startTime + windowSeconds
end

local function startShotAnimation(made)
    shotAnimation = {
        elapsed = 0,
        duration = 0.85,
        made = made,
        endsMode = currentMode == 2 and not made
    }
end

function love.load()
    love.window.setTitle("Shot Timer")
    love.window.setMode(screenWidth, screenHeight)
    titleImage = love.graphics.newImage("title screen.jpg")
    titleImage:setFilter("linear", "linear")
    backgroundImage = love.graphics.newImage("bg.jpg")
    backgroundImage:setFilter("linear", "linear")
    ballImage = love.graphics.newImage("ball.png")
    ballImage:setFilter("linear", "linear")
    local savedHighScore = love.filesystem.read("until_i_miss_high_score.txt")
    untilMissHighScore = tonumber(savedHighScore) or 0
    math.randomseed(os.time())
    setRandomTargetWindow()
end

local function updateUntilMissHighScore()
    if score > untilMissHighScore then
        untilMissHighScore = score
        love.filesystem.write("until_i_miss_high_score.txt", tostring(untilMissHighScore))
    end
end

local function getActiveButtonBounds()
    local scale = screenHeight / titleImage:getHeight()
    return {
        x = 465 * scale,
        y = 304 * scale,
        w = 474 * scale,
        h = 170 * scale
    }
end

local function getUntilIMissButtonBounds()
    local bounds = getActiveButtonBounds()
    bounds.y = 488 * screenHeight / titleImage:getHeight()
    return bounds
end

local function getMenuButtonAt(x, y)
    local buttons = {
        { bounds = getActiveButtonBounds(), mode = 1 },
        { bounds = getUntilIMissButtonBounds(), mode = 2 }
    }
    for _, menuButton in ipairs(buttons) do
        local bounds = menuButton.bounds
        if x >= bounds.x and x <= bounds.x + bounds.w
            and y >= bounds.y and y <= bounds.y + bounds.h then
            return menuButton.mode
        end
    end
end

local function pressModeButton(modeIndex)
    if gameState == "menu" and menuPressTime <= 0 then
        menuPressTime = menuPressDuration
        menuPressMode = modeIndex
    end
end

local function startMode(modeIndex)
    currentMode = modeIndex
    gameState = "game"
    score = 0
    shotsTaken = 0
    shotsMade = 0
    lastHoldTime = 0
    holdActive = false
    holdTime = 0
    shotAnimation = nil
    shotCooldown = 0
    if currentMode == 2 then
        message = "Until I Miss: make as many shots as you can"
    else
        message = "Hold Spacebar and release in the green zone"
    end
    setRandomTargetWindow()
end

local function registerMiss()
    shotsTaken = shotsTaken + 1
    startShotAnimation(false)
    holdActive = false
    holdTime = 0
    if currentMode == 2 then
        message = "Until I Miss: game over"
    else
        practiceSessionShotsTaken = practiceSessionShotsTaken + 1
        message = "Missed the timing window"
    end
end

function love.update(dt)
    if gameState == "menu" and menuPressTime > 0 then
        menuPressTime = math.max(0, menuPressTime - dt)
        if menuPressTime == 0 then
            startMode(menuPressMode)
        end
    end

    if gameState == "game" then
        if shotAnimation then
            shotAnimation.elapsed = shotAnimation.elapsed + dt
            if shotAnimation.elapsed >= shotAnimation.duration then
                local endsMode = shotAnimation.endsMode
                shotAnimation = nil
                shotCooldown = shotCooldownDuration
                if endsMode then
                    gameState = "gameover"
                    message = "Until I Miss: game over"
                end
            end
        elseif shotCooldown > 0 then
            shotCooldown = math.max(0, shotCooldown - dt)
        end

        if holdActive then
            holdTime = holdTime + dt
            if holdTime >= maxHoldTime then
                lastHoldTime = holdTime
                registerMiss()
            end
        end
    end
end

local function isHoldKey(key)
    return key == "space" or key == "w" or key == "up"
end

function love.keypressed(key)
    if gameState == "menu" then
        if key == "return" or key == "enter" or key == "space" then
            pressModeButton(1)
        end
        return
    end

    if gameState == "gameover" then
        if key == "escape" then
            gameState = "menu"
        elseif key == "return" or key == "enter" or key == "space" then
            startMode(currentMode)
        end
        return
    end

    if gameState == "game" and key == "escape" then
        gameState = "menu"
        holdActive = false
        holdTime = 0
        shotAnimation = nil
        shotCooldown = 0
        return
    end

    if isHoldKey(key) and not holdActive and not shotAnimation and shotCooldown <= 0 then
        holdActive = true
        holdTime = 0
        message = "Hold..."
        setRandomTargetWindow()
    end
end

function love.keyreleased(key)
    if gameState ~= "game" then
        return
    end

    if isHoldKey(key) and holdActive then
        lastHoldTime = holdTime
        holdActive = false
        holdTime = 0

        if lastHoldTime >= targetMin and lastHoldTime <= targetMax then
            shotsTaken = shotsTaken + 1
            shotsMade = shotsMade + 1
            score = score + 1
            if currentMode == 2 then
                updateUntilMissHighScore()
                setRandomTargetWindow()
            else
                practiceSessionShotsTaken = practiceSessionShotsTaken + 1
                practiceSessionShotsMade = practiceSessionShotsMade + 1
            end
            message = "you made the shot"
            startShotAnimation(true)
        else
            registerMiss()
        end
    end
end

function love.mousepressed(x, y, button)
    if gameState == "menu" and button == 1 then
        local modeIndex = getMenuButtonAt(x, y)
        if modeIndex then
            pressModeButton(modeIndex)
        end
    end
end

local function drawHudBubble(x, y, width, height)
    love.graphics.setColor(0.03, 0.04, 0.06, 0.52)
    love.graphics.rectangle("fill", x, y, width, height, 8, 8)
    love.graphics.setColor(1, 1, 1, 1)
end

local function drawCenteredHudText(text, y)
    local font = love.graphics.getFont()
    local bubbleWidth = font:getWidth(text) + 16
    local bubbleHeight = font:getHeight() + 8
    drawHudBubble((screenWidth - bubbleWidth) / 2, y - 4, bubbleWidth, bubbleHeight)
    love.graphics.printf(text, 0, y, screenWidth, "center")
end

local function drawShotBall()
    if not shotAnimation and gameState ~= "game" then
        return
    end

    local startX = screenWidth * 0.72
    local startY = screenHeight * 0.84
    local hoopX = screenWidth * 0.185
    local hoopY = screenHeight * 0.355
    local ballX = startX
    local ballY = startY
    local rotation = 0
    local ballSize = 72

    if shotAnimation then
        local progress = clamp(shotAnimation.elapsed / shotAnimation.duration, 0, 1)
        rotation = progress * math.pi * 4

        if shotAnimation.made then
            ballSize = 72 - 8 * progress
            local rimApproachEnd = 0.72
            if progress < rimApproachEnd then
                local approachProgress = progress / rimApproachEnd
                local easedProgress = approachProgress * approachProgress * (3 - 2 * approachProgress)
                ballX = startX + (hoopX - startX) * easedProgress
                ballY = startY + (hoopY - startY) * easedProgress
                    - math.sin(approachProgress * math.pi) * 105
            else
                local dropProgress = (progress - rimApproachEnd) / (1 - rimApproachEnd)
                ballX = hoopX
                ballY = hoopY + dropProgress * 95
            end
        else
            local easedProgress = progress * progress * (3 - 2 * progress)
            local missEndX = hoopX + 150
            local missEndY = hoopY - 50
            ballX = startX + (missEndX - startX) * easedProgress
            ballY = startY + (missEndY - startY) * easedProgress
                - math.sin(progress * math.pi) * 65
            ballSize = 72 - 18 * easedProgress
        end
    end

    local ballScale = ballSize / ballImage:getWidth()

    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(ballImage, ballX, ballY, rotation,
        ballScale, ballScale, ballImage:getWidth() / 2, ballImage:getHeight() / 2)
end

local function drawForegroundHoop()
    if not shotAnimation or not shotAnimation.made
        or shotAnimation.elapsed / shotAnimation.duration < 0.68 then
        return
    end

    local hoopX = screenWidth * 0.185
    local hoopY = screenHeight * 0.355

    love.graphics.setLineWidth(4)
    love.graphics.setColor(0.24, 0.07, 0.02, 1)
    love.graphics.ellipse("line", hoopX, hoopY, 27, 7)
    love.graphics.setLineWidth(2)
    love.graphics.setColor(1, 0.34, 0.08, 1)
    love.graphics.ellipse("line", hoopX, hoopY, 27, 7)

    love.graphics.setLineWidth(1)
    love.graphics.setColor(1, 1, 1, 0.9)
    love.graphics.line(hoopX - 20, hoopY + 3, hoopX - 13, hoopY + 31)
    love.graphics.line(hoopX - 10, hoopY + 6, hoopX - 7, hoopY + 33)
    love.graphics.line(hoopX, hoopY + 7, hoopX, hoopY + 34)
    love.graphics.line(hoopX + 10, hoopY + 6, hoopX + 7, hoopY + 33)
    love.graphics.line(hoopX + 20, hoopY + 3, hoopX + 13, hoopY + 31)
    love.graphics.line(hoopX - 16, hoopY + 16, hoopX + 16, hoopY + 16)
    love.graphics.line(hoopX - 10, hoopY + 25, hoopX + 10, hoopY + 25)
    love.graphics.setColor(1, 1, 1, 1)
end

function love.draw()
    love.graphics.clear(0.08, 0.08, 0.14, 1)

    if gameState == "menu" then
        love.graphics.setColor(1, 1, 1)
        love.graphics.draw(titleImage, 0, 0, 0,
            screenWidth / titleImage:getWidth(), screenHeight / titleImage:getHeight())
        local indicatorMode = menuPressTime > 0 and menuPressMode
            or getMenuButtonAt(love.mouse.getPosition())
        if indicatorMode then
            local buttonBounds = indicatorMode == 1 and getActiveButtonBounds()
                or getUntilIMissButtonBounds()
            local opacity = menuPressTime > 0 and 0.38 or 0.24
            love.graphics.setColor(0.35, 0.35, 0.35, opacity)
            love.graphics.rectangle("fill", buttonBounds.x, buttonBounds.y,
                buttonBounds.w, buttonBounds.h, 18, 18)
            love.graphics.setColor(1, 1, 1, 1)
        end
        return
    end

    love.graphics.setColor(1, 1, 1, 1)
    local backgroundScale = math.max(
        screenWidth / backgroundImage:getWidth(),
        screenHeight / backgroundImage:getHeight())
    local backgroundWidth = backgroundImage:getWidth() * backgroundScale
    local backgroundHeight = backgroundImage:getHeight() * backgroundScale
    love.graphics.draw(backgroundImage,
        (screenWidth - backgroundWidth) / 2,
        (screenHeight - backgroundHeight) / 2,
        0, backgroundScale, backgroundScale)
    drawShotBall()
    drawForegroundHoop()

    if gameState == "gameover" then
        local accuracy = shotsTaken > 0 and (shotsMade / shotsTaken) * 100 or 0
        drawCenteredHudText("Until I Miss", 150)
        drawCenteredHudText("Final score: " .. score, 205)
        drawCenteredHudText("High score: " .. untilMissHighScore, 245)
        drawCenteredHudText("Shots made: " .. shotsMade .. " / " .. shotsTaken, 285)
        drawCenteredHudText("Accuracy: " .. string.format("%.0f%%", accuracy), 325)
        drawCenteredHudText("Press Enter to play again or Esc for menu", 380)
        return
    end

    -- Score and accuracy HUD
    local firstHudLine
    local secondHudLine
    if currentMode == 1 then
        local sessionAccuracy = practiceSessionShotsTaken > 0
            and (practiceSessionShotsMade / practiceSessionShotsTaken) * 100 or 0
        firstHudLine = "Total score: " .. practiceSessionShotsMade
        secondHudLine = "Session accuracy: " .. string.format("%.0f%%", sessionAccuracy)
            .. " (" .. practiceSessionShotsMade .. "/" .. practiceSessionShotsTaken .. ")"
    else
        firstHudLine = "Score: " .. score .. " (" .. shotsMade .. "/" .. shotsTaken .. ")"
        secondHudLine = "High score: " .. untilMissHighScore
    end
    local font = love.graphics.getFont()
    local statsBubbleWidth = math.max(font:getWidth(firstHudLine), font:getWidth(secondHudLine)) + 16
    drawHudBubble(12, 12, statsBubbleWidth, font:getHeight() + 36)
    love.graphics.print(firstHudLine, 20, 20)
    love.graphics.print(secondHudLine, 20, 40)

    -- Timing bar background
    love.graphics.setColor(0.25, 0.25, 0.30)
    love.graphics.rectangle("fill", bar.x, bar.y, bar.w, bar.h, 8, 8)

    -- Green target window restricted to the right side of the bar
    bar.x = (screenWidth - bar.w) / 2
    local rightSectionStart = bar.x + bar.w * rightBarStart
    local rightSectionEnd = bar.x + bar.w * rightBarEnd
    local greenStartX = bar.x + (targetMin / maxHoldTime) * bar.w
    local greenEndX = bar.x + (targetMax / maxHoldTime) * bar.w
    local greenWidth = greenEndX - greenStartX

    love.graphics.setColor(0.15, 0.15, 0.17)
    love.graphics.rectangle("fill", rightSectionStart, bar.y, rightSectionEnd - rightSectionStart, bar.h)

    love.graphics.setColor(0.22, 0.82, 0.35)
    love.graphics.rectangle("fill", greenStartX, bar.y, greenWidth, bar.h, 8, 8)

    -- Current hold marker
    love.graphics.setColor(1, 1, 1)
    local markerProgress = holdActive and clamp(holdTime / maxHoldTime, 0, 1) or clamp(lastHoldTime / maxHoldTime, 0, 1)
    local markerX = bar.x + markerProgress * bar.w
    love.graphics.rectangle("fill", markerX - 4, bar.y - 6, 8, bar.h + 12)

    -- Bar label
    drawCenteredHudText("Release in the green zone", 15)

    -- Main prompt
    drawCenteredHudText(message, 120)

    -- Show exact timing while holding
    if holdActive then
        drawCenteredHudText(string.format("Hold time: %.2f s", holdTime), 160)
    else
        drawCenteredHudText(string.format("Last shot: %.2f s", lastHoldTime), 160)
    end

    drawCenteredHudText("Press Esc to return to menu", screenHeight - 32)
end
