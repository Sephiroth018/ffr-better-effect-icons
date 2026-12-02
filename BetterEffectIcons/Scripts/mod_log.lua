local mod_log = {}

---@param message string
function mod_log.write(message)
  print("[BetterEffectIcons] " .. message .. "\n")
end

return mod_log
