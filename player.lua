local player = {}
player.__index = player

function player:new()
    setmetatable(self, player)
    self.mana = self.mana or 0
    self.manaMax = self.manaMax or 0
    if self.opponent then
        self.hand = self.hand or {{type='king', x=love.graphics.getWidth()/2-65, y=-140}}
    else
        self.hand = self.hand or {{type='king', x=love.graphics.getWidth()/2-65, y=love.graphics.getHeight()}}
    end
    self.summons = self.summons or {}
    self.deck = require'pieces'.sanitiseDecklist(self.deck or {
        'zombie',
        'creeper',
        'pig',
        'rabbit',
        'pufferfish',

        'golem',
        'frog',
        'skeleton',
        'blaze',
        'phantom',

        'farlander',
        'box',
        'cat',
        'sniffer',
        'wither',
    })
    return self
end

function player:defeat(instigator)
    for i=1, #self.hand do
        self:discardRandom()
    end
    self.mana = 0
    for i=#self.summons, 1, -1 do
        local summon = self.summons[i]
        summon:kill()
    end
    self.dead = true
    if instigator.player~=self.board.otherplayer then
        self.board:endTurn(self)
    end
    if self.onDefeat then
        self:onDefeat(instigator)
    end
end

function player:setBoard(board)
    if not board then return end
    self.board = board
end

function player:shuffle()
    if not self.deck then return end
    table.randomSort(self.rng, self.deck)
    return true
end

function player:drawCard(card)
    if self.dead then return end
    if not self.hand or not self.deck or not (card or self.deck[1]) then return end
    local x = love.graphics.getWidth()-140
    local y = love.graphics.getHeight()-#self.deck*10-80

    if self.opponent then
        table.insert(self.hand, 1, card or {type=table.remove(self.deck), x=0, y=-70})
    else
        table.insert(self.hand, card or {type=table.remove(self.deck), x=x, y=y})
    end
    sounds.play('paper_grab', 1, 0.95+0.1*love.math.random())
    return true
end

function player:getDeckSize()
    if not self.deck then return 0 end
    return #self.deck
end

function player:discardRandom()
    if self.dead then return end
    if not self.hand or not self.hand[1] then return end
    local i = self.rng:random(1, #self.hand)
    if self==self.board.otherplayer then
        table.remove(self.hand, #self.hand+1-i)
    else
        table.remove(self.hand, i)
    end
end

function player:mill()
    if self.dead then return end
    if not self.deck[1] then return end
    return table.remove(self.deck)
end

function player:stealCardFromDeckOf(other)
    if self.dead or other.dead then return end
    if not (self.deck and other.deck[1]) then return end
    self:drawCard({type=table.remove(other.deck), x=0, y=0})
end

function player:canEndTurn()
    return self.summons and self.summons[1] or self.dead
end

function player:insertSummon(summon)
    table.insert(self.summons, summon)
end

function player:removeSummon(summon)
    return table.removeByValue(self.summons, summon)
end

function player:startTurn()
    if self.dead then return true end
    local turnNo = self.board.turn
    if turnNo<=0 then return true end
    if turnNo~=1 then
        self:drawCard()
    end
    self.manaMax = math.min(6, self.manaMax+1)
    self.mana = self.manaMax
    for i, summon in ipairs(self.summons) do
        if summon.onStartTurn then
            summon:onStartTurn()
        end
    end
    return true
end

function player:endTurn()
    for i, summon in ipairs(self.summons) do
        if summon.onEndTurn then
            summon:onEndTurn()
        end
    end
    self.mana = 0
    return true
end

function player:takeMana(count)
    if self.dead then return end
    if count>self.mana then return end
    self.mana = self.mana-count
    return true
end

function player:getMana()
    return self.mana, self.manaMax
end

function player:getHand()
    return self.hand
end

return player
