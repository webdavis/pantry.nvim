local M = {}

-- What a save of a decrypted vault does: "skip" when the file it was read from already holds this text,
-- "changed" when that file changed on disk since it was read and the save has no bang, else "seal".
M.decide = function(save)
  if save.own_file and save.same_text and save.same_stamp then
    return "skip"
  end
  if save.own_file and save.read_file and not save.same_stamp and not save.bang then
    return "changed"
  end
  return "seal"
end

return M
