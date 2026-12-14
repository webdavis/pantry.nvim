local M = {}

local problem_of = function(result)
  local lines = vim.split(vim.trim(result.stderr or ""), "\n")
  return lines[#lines] ~= "" and lines[#lines] or ("exit %d"):format(result.code)
end

local read = function(reads, argv, root, done)
  local process
  local started, problem = pcall(function()
    process = vim.system(
      vim.list_extend(vim.deepcopy(argv), { "--graph" }),
      { cwd = root, text = true },
      function(result)
        vim.schedule(function()
          reads[process] = nil
          if result.code == 0 then
            done(vim.split(result.stdout, "\n", { trimempty = true }))
          else
            done(nil, problem_of(result))
          end
        end)
      end
    )
  end)
  if not started then
    done(nil, problem)
    return
  end
  reads[process] = true
end

M.new = function()
  local reads = {}
  return {
    read = function(argv, root, done)
      read(reads, argv, root, done)
    end,
    stop = function()
      for process in pairs(reads) do
        process:kill("sigterm")
        reads[process] = nil
      end
    end,
  }
end

return M
