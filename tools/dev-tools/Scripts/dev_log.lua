local dev_log = {}

---@param message string
function dev_log.write(message)
  print("[BetterEffectIconsDevTools] " .. message .. "\n")
end

---@param text string
---@return string # The text on one log line.
function dev_log.flatten(text)
  return (text:gsub("\r?\n", " / "))
end

return dev_log
