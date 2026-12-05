local dev_log = {}

---@param message string
function dev_log.write(message)
  print("[BetterEffectIconsDevTools] " .. message .. "\n")
end

return dev_log
