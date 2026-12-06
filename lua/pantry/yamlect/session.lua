local M = {}

M.new = function(deps)
  local api, b, decide = deps.api, deps.b, deps.decide
  local applied = {}
  local live = true

  local function publish(buf, decision)
    b[buf].yamlect_type = decision.type
    applied[buf] = decision
  end

  return {
    detect = function(path, buf)
      local ok, decision = pcall(decide, path, buf)
      if not ok then
        decision = {
          type = "yaml",
          filetype = "yaml",
          source = "fallback",
          problems = { { source = "detection", message = tostring(decision) } },
        }
      end
      if not buf or buf <= 0 then
        return decision.filetype
      end
      return decision.filetype,
        function(target)
          if live and api.nvim_buf_is_valid(target) then
            pcall(publish, target, decision)
          end
        end
    end,
    disable = function()
      live = false
      for buf in pairs(applied) do
        if api.nvim_buf_is_valid(buf) then
          b[buf].yamlect_type = nil
        end
      end
    end,
  }
end

return M
