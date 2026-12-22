local M = {}

M.OK = "PantryAnsibleOk"
M.CHANGED = "PantryAnsibleChanged"
M.FAILED = "PantryAnsibleFailed"
M.SKIPPED = "PantryAnsibleSkipped"
M.RUNNING = "PantryAnsibleRunning"
M.HEADING = "PantryAnsibleHeading"
M.KEY = "PantryAnsibleKey"
M.SELECTED = "PantryAnsibleSelected"
M.DIM = "PantryAnsibleDim"

M.marker = function(selected)
  return selected and { " › ", M.SELECTED } or { "   " }
end

local STATUS = {
  ok = M.OK,
  changed = M.CHANGED,
  failed = M.FAILED,
  unreachable = M.FAILED,
  skipped = M.SKIPPED,
  ignored = M.SKIPPED,
  running = M.RUNNING,
}

-- The group of a host's status, such as changed, or of how a run ended, such as stopped.
M.status = function(word)
  return STATUS[word]
end

local ENDED = { done = M.OK, failed = M.FAILED, stopped = M.CHANGED, lost = M.SKIPPED }

M.result = function(result)
  return ENDED[result]
end

-- Keys and their words, such as { "q", "hide" }, as chunks for a footer.
M.legend = function(items, text_group)
  text_group = text_group or M.DIM
  local chunks = { { " ", text_group } }
  for index, item in ipairs(items) do
    chunks[#chunks + 1] = { item[1], M.KEY }
    chunks[#chunks + 1] = { " " .. item[2] .. (index < #items and "   " or " "), text_group }
  end
  return chunks
end

return M
