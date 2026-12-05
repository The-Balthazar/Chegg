local preview = {}
preview.__index = preview

function preview.new(data)
    local new = setmetatable(data, preview)

    return new
end

local text = love.graphics.newImageFont('text.png', ' abcdefghijklmnopqrstuvwxyz1234567890+-/().,:;|')
text:setFilter('nearest', 'nearest')

local gemz = {
    blue  = genQuad(4, 7),
    blueH = genQuad(5, 7),
    grey  = genQuad(6, 7),
    greyH = genQuad(7, 7),
    nul   = genQuad(8, 7),
    nulH  = genQuad(10, 9),
    teeny = genQuad(10, 7),
    teenG = genQuad(1, 10),
}
local maor = love.graphics.newImage'or.png'
maor:setFilter('nearest', 'nearest')

local handCardPreview, handHoverIndex, handPressIndex

local function gemCost(x,y,c)
    love.graphics.setColor(1,1,1)
    love.graphics.draw(spriteAtlas, gemz.teeny, x, y+10, 0, 2, 2, 25, 25)
    for x=x-20, x-16 do
        for y=y-2, y+2 do
            love.graphics.printf(c, text, x, y, 20, 'center', 0, 2, 2)
        end
    end
    love.graphics.setColor(0,0,0)
    love.graphics.printf(c, text, x-18, y+0, 20, 'center', 0, 2, 2)
end

local hcardwidth, hcardheight = 140, 140
local marginX = 5

function preview:update(delta)
    if self.getHand then
        local hand = self.getHand()
        local squeeze

        if hand[1] then
            local handwidth = #hand*hcardwidth
            if handwidth>love.graphics.getWidth()-700 then
                handwidth = love.graphics.getWidth()-700
                squeeze = handwidth/#hand
            end

            local x, y = love.graphics.getWidth()/2-handwidth/2, love.graphics.getHeight()-hcardheight

            for i, v in ipairs(hand) do
                local y = (handHoverIndex==i or handPressIndex==i) and y-(squeeze and 40 or 20) or y

                if not squeeze then
                    x = x+marginX
                end
                local width = hcardwidth-marginX-marginX

                v.x = math.easeDecay(v.x or x, x, 20, delta)
                v.y = math.easeDecay(v.y or y, y, 20, delta)

                if not squeeze then
                    x = x+width+marginX
                else
                    x = x+squeeze
                end
            end
        end
    end
end

function preview:draw()
    if handCardPreview or self.getPreviewItem then
        local item = handCardPreview or self.getPreviewItem()
        local attack = handCardPreview or self.getPreviewItemAttack()
        local width, height = 340, 520
        local x, y = love.graphics.getWidth()-width, love.graphics.getHeight()/2-height/2
        if item then
            love.graphics.setColor(1,1,1)
            love.graphics.rectangle("fill", x, y, width, height)
            love.graphics.setColor(0,0,0)
            love.graphics.printf(item.name:lower(), text, x+10, y+10, width/2-10, 'center', 0, 2, 2)
            love.graphics.setLineWidth(2)
            love.graphics.rectangle("line", x, y, width, height)
            love.graphics.rectangle("line", x+5, y+5, width-10, height-10)
            love.graphics.setColor(1,1,1)
            love.graphics.draw(item.image, item.quad, x+10, y+30, 0, 2, 2)
            if item.quadM then
                love.graphics.draw(item.image, item.quadM, x+10+110, y+30, 0, 2, 2)
            end
            if attack.quadA then
                love.graphics.draw(attack.image, attack.quadA, x+10+220, y+30, 0, 2, 2)
            end
            if item.desc then

                gemCost(x,y,item.cost)
                if item.dashCost and attack.attackCost then
                    love.graphics.draw(maor, x+width/2+43, y+133, 0, 2, 2)
                end
                if item.moveCost and not item.attackMoveOnly then
                    gemCost(x+width/2-25, y+135, item.moveCost)
                end
                if item.dashCost then
                    gemCost(x+width/2+25, y+135, item.dashCost)
                end
                if attack.attackMove then
                    gemCost(x+width/2+110, y+135, attack.attackCost)
                elseif attack.attackCost then
                    gemCost(x+width/2+110, y+135, attack.attackCost)
                end

                local limit = ''
                if item.dashCost and attack.attackCost then
                    love.graphics.draw(maor, x+width/2+42, y+133, 0, 2, 2)
                end
                if item.moveCost or item.dashCost or attack.attackMove or attack.attackCost then
                    limit = ('  Costs:\n'):lower()
                end

                local extraText = limit=='' and '' or '\n'
                if type(item.deck)=='number' and not self.player then
                    extraText = extraText..('Limit: %d\n'):lower():format(attack.deck)
                elseif item.deck and not self.player then
                    extraText = extraText..('No limit\n'):lower()
                end
                if item.health then
                    extraText = extraText..('Health: %d\n'):lower():format(item.health)
                end
                if attack.attackDamage==0 then
                    extraText = extraText..('Damage: %d\n'):lower():format(attack.attackDamage)
                end

                if extraText=='\n' then extraText = '' end
                if extraText=='' and limit=='' then
                    love.graphics.printf(item.desc:lower(), text, x+10, y+135, width/2-10, 'left', 0, 2, 2)
                else
                    love.graphics.printf(('%s%s\n%s'):lower():format(limit, extraText, item.desc:lower()), text, x+10, y+135, width/2-10, 'left', 0, 2, 2)
                end
            end
        end
    end
    local mana, manamax
    if self.getManaCount then
        mana, manamax = self.getManaCount()
        local y = love.graphics.getHeight()

        local estimatedCost = 0

        if handCardPreview then
            estimatedCost = handCardPreview.cost
        elseif self.board then
            estimatedCost = self.board:getActionManaCostEstimate()
            if not estimatedCost then
                local piece = self.getHand()[handPressIndex]
                if piece and piece.type then
                    estimatedCost = require'pieces'.getTypeData(piece.type).cost or 0
                else
                    estimatedCost = 0
                end
            end
        end

        local estimateBreak
        if estimatedCost~=0 then
            estimateBreak = mana-estimatedCost
            if estimateBreak<0 then
                estimateBreak = mana-estimateBreak
            end
        end

        love.graphics.setColor(1,1,1)
        for i=1, math.max(mana, manamax, 6) do
            local gem = i<=mana and gemz.blue or i<=manamax and gemz.grey or gemz.nul

            if estimateBreak and gem==gemz.blue and (i>estimateBreak or estimateBreak>=mana) then
                gem = gemz.blueH
            elseif estimateBreak and gem==gemz.grey and i<=estimateBreak then
                gem = gemz.greyH
            elseif estimateBreak and gem==gemz.nul and i<=estimateBreak then
                gem = gemz.nulH
            end

            love.graphics.draw(
                spriteAtlas,
                gem,
                i%2~=0 and spriteSize or 0,
                y-(i*spriteSize*1.5)-spriteSize*0.5,
                0, 2, 2
            )
        end
    end
    for i, v in ipairs(self.buttons) do
        local x, y = v.xy()
        local active = not v.activeIf or v.activeIf()
        local lum = active and 0 or 0.75
        local width, height = v.widthheight()
        love.graphics.setLineWidth(2)
        love.graphics.setColor(1,1,1)
        love.graphics.rectangle("fill", x, y, width, height)
        love.graphics.setColor(lum,lum,lum)
        love.graphics.rectangle("line", x, y, width, height)
        if not v.hover or not active then
            love.graphics.rectangle("line", x+5, y+5, width-10, height-10)
        end
        love.graphics.setColor(lum,lum,lum,v.pressed and active and 0.5 or 1)
        if v.text or v.getText then
            love.graphics.printf(v.getText and v.getText() or v.text, text, x+10, y+height/2-11, width/2-10, 'center', 0, 2, 2)
        end
    end
    if self.getTurnNumber then
        local count = tonumber(self.getTurnNumber())
        if count then
            local x, y = spriteSize*3, love.graphics.getHeight()-(spriteSize*2)
            love.graphics.setColor(0,0,0)

            local orderTurn = self.board:isActivePlayer(self.player) and 'Your turn' or 'Opponents turn'
            love.graphics.printf(('Turn: %d - %s'):lower():format(math.max(0,math.ceil(count/2)), orderTurn:lower()), text, x-5, y-5, 200, 'left', 0, 2, 2)
        end
    end
    if self.getDeckSize then
        local deck = self.getDeckSize()
        local width, height = 140, 80
        local x, y = love.graphics.getWidth()-width, love.graphics.getHeight()-height
        local king = require'pieces'.getTypeData'king'

        for i=1, deck do
            love.graphics.setColor(1,1,1)
            love.graphics.rectangle("fill", x, y, width, height)
            love.graphics.setColor(0.5,0,0.5)
            love.graphics.rectangle("fill", x+5, y+5, width-10, height-10)
            love.graphics.setColor(0,0,0)
            love.graphics.setLineWidth(2)
            love.graphics.rectangle("line", x, y, width, height)
            love.graphics.rectangle("line", x+5, y+5, width-10, height-10)
            love.graphics.setColor(1,1,1)
            y=y-10
        end
        if deck~=0 then
            love.graphics.draw(king.image, king.quad, x+15, y+80, -math.pi/2, 1.25, 2)
        end
    end
    if self.getHand then
        local hand = self.getHand()

        if hand[1] then
            if handPressIndex and not handHoverIndex and self.board then
                local mx, my = love.mouse.getPosition()
                local hoverBoard = self.board:screenPosIsOverBoard(mx, my)
                love.graphics.setLineWidth(self.board.scale*2.5)
                local tx, ty = self.board:getGridCoordAtPos(mx, my)
                local x = hand[handPressIndex].x+(hcardwidth-marginX-marginX)/2
                local y = hand[handPressIndex].y
                if hoverBoard and self.board:canSummonAt(self.player, hand[handPressIndex].type, tx, ty) then
                    love.graphics.setColor(0, 0, 1, 1)
                    love.graphics.line(x, y, self.board:getTileAbsPos(tx, ty))
                else
                    love.graphics.setColor(1, 1, 1, 1)
                    love.graphics.line(x, y, mx, my)
                end
            end

            for i, v in ipairs(hand) do
                local item = require'pieces'.getTypeData(v.type)
                local width = hcardwidth-marginX-marginX

                love.graphics.setColor(1,1,1)
                love.graphics.rectangle("fill", v.x, v.y, width, hcardheight)
                love.graphics.setColor(0,0,0)
                love.graphics.printf((item.name_short or item.name):lower(), text, v.x+10, v.y+10, width/2-10, 'center', 0, 2, 2)
                love.graphics.setLineWidth(handPressIndex==i and 4 or 2)
                love.graphics.rectangle("line", v.x, v.y, width, hcardheight)
                if handHoverIndex~=i then
                    love.graphics.setLineWidth(2)
                    love.graphics.rectangle("line", v.x+5, v.y+5, width-10, hcardheight-10)
                end
                love.graphics.setColor(1,1,1)
                love.graphics.draw(item.image, item.quad, v.x+10, v.y+30, 0, 2, 2)
                love.graphics.draw(item.image, item.cost>mana and gemz.teenG or gemz.teeny, v.x+width, v.y+10, 0, 2, 2, 25, 25)
                for x=v.x+width-22, v.x+width-18 do
                    for y=v.y-2, v.y+2 do
                        love.graphics.printf(item.cost, text, x, y, 20, 'center', 0, 2, 2)
                    end
                end
                love.graphics.setColor(0,0,0)
                love.graphics.printf(item.cost, text, v.x+width-20, v.y+0, 20, 'center', 0, 2, 2)
            end
        end
    end
end

local function mouseOverButton(v, x, y)
    local bx, by = v.xy()
    local width, height = v.widthheight()
    return bx<x and by<y and x<bx+width and y<by+height
end

local function mouseOverCard(self, x, y)
    if self.getHand then
        local hand = self.getHand()
        if not (hand and hand[1]) then return end
        local width, height = 140, 140
        local handwidth = #hand*width
        local rightExtra = 0
        if handwidth>love.graphics.getWidth()-700 then
            handwidth = love.graphics.getWidth()-700
            local newwidth = handwidth/#hand
            rightExtra = width-newwidth
            width = newwidth
        end
        local hx, hy = love.graphics.getWidth()/2-handwidth/2, love.graphics.getHeight()-height
        if hx<x and hy<y and x<hx+handwidth+rightExtra and y<hy+height then
            return math.min(#hand, math.ceil((x-hx)/width))
        end
    end
end

function preview:sendData(data)
    if self.board.othertype~='remote' then return end
    love.thread.getChannel'comOut':push(data)
end

function preview:mousemoved(x, y, xDelta, yDelta, istouch, intercepted)
    for i, v in ipairs(self.buttons) do v.hover = nil end
    local oldHandHoverIndex = handHoverIndex
    handHoverIndex = mouseOverCard(self, x, y)
    if oldHandHoverIndex ~= handHoverIndex then
        self:sendData(('PREVIEW HOVER: %s'):format(tostring(handHoverIndex)))
    end
    if handHoverIndex then
        handCardPreview = require'pieces'.getTypeData(self.getHand()[handHoverIndex].type)
        return true
    else
        handCardPreview = nil
        if handPressIndex and self.board:screenPosIsOverBoard(x,y) then
            self.board:setHighlightDamageSpawnFor(self.getHand()[handPressIndex].type, self.board:getGridCoordAtPos(x,y))
            return true
        end
    end
    for i, v in ipairs(self.buttons) do
        v.hover = mouseOverButton(v, x, y)
        if v.hover then
            if v.onHover then v.onHover() end
            return true
        end
    end
end

function preview:mousepressed(x, y, button, istouch, presses, intercepted)
    for i, v in ipairs(self.buttons) do v.hover = nil end
    local oldHandPressIndex = handPressIndex
    handPressIndex = mouseOverCard(self, x, y)
    if handHoverIndex and not self.board:canSummon(self.player, self.getHand()[handHoverIndex].type) then
        handPressIndex = nil
        self:sendData('PREVIEW PRESS: nil')
        return true
    end
    if oldHandPressIndex ~= handPressIndex then
        self:sendData(('PREVIEW PRESS: %s'):format(tostring(handPressIndex)))
    end
    if handPressIndex then
        self.board:setHighlightSpawnFor(self.player)
        return true
    end
    for i, v in ipairs(self.buttons) do
        v.hover = mouseOverButton(v, x, y)
        if v.hover and v.press then
            v:press()
            v.pressed = true
            return true
        end
    end
end

function preview:mousereleased(x, y, button, istouch, presses, intercepted)
    if self.board then
        self.board:setHighlightSpawnFor(nil)
    end
    for i, v in ipairs(self.buttons) do v.pressed = nil end
    if handPressIndex and not handHoverIndex then
        local hand = self.getHand()
        if self.board:canSummon(self.player, hand[handPressIndex].type) then
            local hoverBoard = self.board:screenPosIsOverBoard(x, y)
            local tx, ty = self.board:getGridCoordAtPos(x, y)
            if hoverBoard
            and self.board:canSummonAt(self.player, hand[handPressIndex].type, tx, ty) then
                local card = table.remove(hand, handPressIndex)
                if card then
                    self.board:summonAt(self.player, card.type, tx, ty)
                end
            end
        end
        handPressIndex = nil
        self:sendData('PREVIEW PRESS: nil')
        return true
    end
    if handPressIndex then
        self:sendData('PREVIEW PRESS: nil')
    end
    handPressIndex = nil
end

return preview
