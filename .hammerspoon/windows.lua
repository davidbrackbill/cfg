-- ~/.hammerspoon/windows.lua
-- Window cycling (Cmd+Caps Lock / Cmd+F18) and display-aware layout.

local M = {}

-- ── config ────────────────────────────────────────────────────────────────────

-- Cycle order: these apps come first (by priority), then remaining windows by MRU.
local PRIORITY_BUNDLES = {
  'com.mitchellh.ghostty',
  'com.vivaldi.Vivaldi',
  'md.obsidian',
  'com.tinyspeck.slackmacgap',
}

-- ── helpers ───────────────────────────────────────────────────────────────────

local function setFrame(win, screen, x, y, w, h)
  local s = screen:frame()
  win:setFrame({ x = s.x + s.w * x, y = s.y + s.h * y, w = s.w * w, h = s.h * h })
end

local function mainWin(bundleId)
  local app = hs.application.find(bundleId)
  return app and app:mainWindow()
end

-- ── previous-window tracking ──────────────────────────────────────────────────

local prevWindow = nil
local currentWindow = nil

hs.window.filter.new():subscribe(hs.window.filter.windowFocused, function(win)
  if currentWindow and currentWindow ~= win then
    prevWindow = currentWindow
  end
  currentWindow = win
end)

function M.focusPrev()
  if prevWindow then prevWindow:focus() end
end

-- ── toggle between last two windows on current screen ──────────────────────────

local cycleWindowsDir  -- forward declaration; defined below

function M.toggleLastWindow()
  local focused = hs.window.focusedWindow()
  if not focused then return end

  local currentScreen = focused:screen()
  local focusedId = focused:id()

  -- If prevWindow is on the same screen, toggle to it
  if prevWindow and prevWindow:screen() == currentScreen and prevWindow:id() ~= focusedId then
    prevWindow:focus()
    return
  end

  -- Otherwise cycle to the next window on the same screen (fallback)
  cycleWindowsDir(1)
end

-- ── window cycling ────────────────────────────────────────────────────────────

local wf = hs.window.filter.new():setDefaultFilter({ visible = true, currentSpace = true })

-- ── window cycling on current screen ─────────────────────────────────────────

function cycleWindowsDir(direction)
  local focused = hs.window.focusedWindow()
  if not focused then return end

  local allWins = {}
  for _, win in ipairs(hs.window.visibleWindows()) do
    if win:isStandard() and win:screen() == focused:screen() then
      table.insert(allWins, win)
    end
  end
  table.sort(allWins, function(a, b) return a:id() < b:id() end)

  if #allWins < 2 then return end

  local focusedId = focused:id()
  local currentIdx = 0
  for i, win in ipairs(allWins) do
    if win:id() == focusedId then currentIdx = i; break end
  end

  local nextIdx = currentIdx + direction
  if nextIdx > #allWins then nextIdx = 1 end
  if nextIdx < 1 then nextIdx = #allWins end
  allWins[nextIdx]:focus()
end

function M.cycleWindows()
  cycleWindowsDir(1)
end

function M.cycleWindowsReverse()
  cycleWindowsDir(-1)
end

function M.switchScreen()
  local focused = hs.window.focusedWindow()
  if not focused then return end

  local currentScreen = focused:screen()
  local allScreens = hs.screen.allScreens()

  if #allScreens < 2 then return end

  local currentIdx = 0
  for i, screen in ipairs(allScreens) do
    if screen == currentScreen then currentIdx = i; break end
  end

  local nextScreen = allScreens[(currentIdx % #allScreens) + 1]
  local allWins = wf:getWindows(hs.window.filter.sortByFocusedLast)

  for _, win in ipairs(allWins) do
    if win:screen() == nextScreen then
      win:application():activate()
      return
    end
  end
end

local function buildCycleList()
  local allWins   = wf:getWindows(hs.window.filter.sortByFocusedLast)
  local priorityWins, priorityIds = {}, {}

  for _, bundleId in ipairs(PRIORITY_BUNDLES) do
    local win = mainWin(bundleId)
    if win then
      table.insert(priorityWins, win)
      priorityIds[win:id()] = true
    end
  end

  local result = priorityWins
  for _, win in ipairs(allWins) do
    if not priorityIds[win:id()] then
      table.insert(result, win)
    end
  end
  return result
end

local HOT_CYCLE = {
  'com.mitchellh.ghostty',
  'com.vivaldi.Vivaldi',
  'md.obsidian',
}

function M.cycleHot(direction)
  local focusedBundle = (hs.window.focusedWindow() and
                         hs.window.focusedWindow():application():bundleID()) or ''
  local currentIdx = 0
  for i, id in ipairs(HOT_CYCLE) do
    if id == focusedBundle then currentIdx = i; break end
  end
  for offset = 1, #HOT_CYCLE do
    local nextIdx = (currentIdx - 1 + direction * offset) % #HOT_CYCLE + 1
    local win = mainWin(HOT_CYCLE[nextIdx])
    if win then win:focus(); return end
  end
end

function M.toggleHot()
  local hot = {
    { id = 'com.mitchellh.ghostty',   win = mainWin('com.mitchellh.ghostty') },
    { id = 'com.vivaldi.Vivaldi',     win = mainWin('com.vivaldi.Vivaldi') },
    { id = 'md.obsidian',             win = mainWin('md.obsidian') },
  }
  local focusedId = (hs.window.focusedWindow() and
                     hs.window.focusedWindow():application():bundleID()) or ''
  local currentIdx = 0
  for i, entry in ipairs(hot) do
    if entry.id == focusedId then currentIdx = i; break end
  end
  for offset = 1, #hot do
    local next = hot[(currentIdx + offset - 1) % #hot + 1]
    if next.win then next.win:focus(); return end
  end
end

function M.cycle()
  local focused   = hs.window.focusedWindow()
  local focusedId = focused and focused:id()
  local list      = buildCycleList()
  if #list < 2 then return end

  local currentIdx = 0
  for i, win in ipairs(list) do
    if win:id() == focusedId then currentIdx = i; break end
  end

  list[(currentIdx % #list) + 1]:focus()
end


-- ── display-aware layout ──────────────────────────────────────────────────────

function M.applyLayout()
  local screen  = hs.screen.mainScreen()
  local f       = screen:frame()
  local ratio   = f.w / f.h

  local ghostty  = mainWin('com.mitchellh.ghostty')
  local vivaldi  = mainWin('com.vivaldi.Vivaldi')
  local obsidian = mainWin('md.obsidian')
  local slack    = mainWin('com.tinyspeck.slackmacgap')

  if f.w == 1352 then
    -- Built-in Retina (1352×878): maximize all
    for _, win in ipairs({ ghostty, vivaldi, obsidian, slack }) do
      if win then win:maximize() end
    end

  elseif ratio > 2.0 then
    -- Ultrawide: ghostty middle 1/3 full height,
    --            vivaldi right 1/3 top 2/3, obsidian right 1/3 bottom 1/3,
    --            slack maximized
    if ghostty  then setFrame(ghostty,  screen, 1/3, 0,   1/3, 1  ) end
    if vivaldi  then setFrame(vivaldi,  screen, 2/3, 0,   1/3, 2/3) end
    if obsidian then setFrame(obsidian, screen, 2/3, 2/3, 1/3, 1/3) end
    if slack    then slack:maximize() end

  else
    -- Dell 4K: ghostty left 3/8, vivaldi middle 3/8, obsidian right 1/4,
    --          slack maximized
    if ghostty  then setFrame(ghostty,  screen, 0,   0, 3/8, 1) end
    if vivaldi  then setFrame(vivaldi,  screen, 3/8, 0, 3/8, 1) end
    if obsidian then setFrame(obsidian, screen, 6/8, 0, 2/8, 1) end
    if slack    then slack:maximize() end
  end
end

-- ── CLI helpers (hs -c "windowXxx()") ────────────────────────────────────────
-- Operate on focused window's own screen. Layout: left=3/8, middle=3/8, right=1/4

local function setFrameFocused(x, y, w, h)
  local win = hs.window.focusedWindow()
  if win then setFrame(win, win:screen(), x, y, w, h) end
end

function windowLeft()      setFrameFocused(0,   0, 3/8, 1) end
function windowMiddle()    setFrameFocused(3/8, 0, 3/8, 1) end
function windowRight()     setFrameFocused(6/8, 0, 2/8, 1) end
function windowRightWide() setFrameFocused(3/8, 0, 5/8, 1) end

function windowLeftTop()      setFrameFocused(0,   0,   3/8, 1/2) end
function windowLeftBottom()   setFrameFocused(0,   1/2, 3/8, 1/2) end
function windowMiddleTop()    setFrameFocused(3/8, 0,   3/8, 1/2) end
function windowMiddleBottom() setFrameFocused(3/8, 1/2, 3/8, 1/2) end
function windowRightTop()     setFrameFocused(6/8, 0,   2/8, 1/2) end
function windowRightBottom()  setFrameFocused(6/8, 1/2, 2/8, 1/2) end

-- ── screen watcher ───────────────────────────────────────────────────────────
-- Re-applies layout automatically when displays are connected/disconnected.

function M.startWatcher()
  local sw = hs.screen.watcher.new(function()
    hs.timer.doAfter(1.5, M.applyLayout)  -- delay for screens to settle
  end)
  sw:start()
  return sw
end

return M
