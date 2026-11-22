-- ~/.hammerspoon/keys.lua
-- Key remaps (Karabiner sends F18/F19 for modified keys)

local M = {}
function M.bind()
  -- Shift+Caps Lock (via Karabiner → F20) — cycle windows backward
  hs.hotkey.bind({}, 'f20', require('windows').cycleWindowsReverse)

  -- Alt+Caps Lock (via Karabiner → F16) — switch screen
  hs.hotkey.bind({}, 'f16', require('windows').switchScreen)

  local function frontIs(bundleID)
    local app = hs.application.frontmostApplication()
    return app ~= nil and app:bundleID() == bundleID
  end

  -- Caps Lock (F18) — toggle between the previous window and the current one
  hs.hotkey.bind({}, 'f18', require('windows').toggleLastWindow)

  -- Cmd+Caps Lock (Cmd+F18) — jump to the Shadow tab in Vivaldi; press again to return
  -- to the Vivaldi tab you came from (tabs are not windows, so we record window id + tab index)
  local shadow = io.open(os.getenv('HOME') .. '/.raycast/scripts/shadow.applescript'):read('a')
  local onShadow = 'tell application "Vivaldi" to return URL of active tab of front window starts with "http://127.0.0.1:7474"'
  local vivaldiTab = 'tell application "Vivaldi" to return {id of front window, active tab index of front window}'

  local function restoreVivaldiTab(state)
    hs.osascript.applescript(string.format([[
tell application "Vivaldi"
  repeat with w in windows
    if (id of w as text) is "%s" then
      set active tab index of w to %d
      set index of w to 1
      activate
      return
    end if
  end repeat
end tell]], tostring(state[1]), state[2]))
  end

  local returnTo = nil  -- { tab = {windowId, tabIndex}, win = hs.window } captured before jumping to Shadow

  hs.hotkey.bind({'cmd'}, 'f18', function()
    local onShadowNow = false
    if frontIs('com.vivaldi.Vivaldi') then
      local ok, at = hs.osascript.applescript(onShadow)
      onShadowNow = ok and at
    end

    if onShadowNow then
      local prev = returnTo
      returnTo = nil
      if prev and prev.tab then
        restoreVivaldiTab(prev.tab)
      elseif prev and prev.win and prev.win:application() then
        prev.win:focus()
      end
      return
    end

    returnTo = {
      win = hs.window.focusedWindow(),
      tab = frontIs('com.vivaldi.Vivaldi') and select(2, hs.osascript.applescript(vivaldiTab)) or nil,
    }
    hs.osascript.applescript(shadow)
  end)

  -- Cmd+Shift+F18 — cycle Ghostty → Vivaldi → Obsidian backward
  hs.hotkey.bind({'cmd','shift'}, 'f18', function() require('windows').cycleHot(-1) end)
end

return M
