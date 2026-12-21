return function(name)
  local path = function()
    return vim.fs.joinpath(vim.fn.stdpath("state"), "helptools", name)
  end
  return {
    read = function()
      local file = io.open(path(), "r")
      if not file then
        return nil
      end
      local text = file:read("*a")
      file:close()
      local ok, state = pcall(vim.json.decode, text)
      return ok and type(state) == "table" and state or nil
    end,
    write = function(state)
      local target = path()
      vim.fn.mkdir(vim.fs.dirname(target), "p")
      local temporary = target .. ".tmp"
      vim.fn.writefile({ vim.json.encode(state) }, temporary)
      assert(vim.uv.fs_rename(temporary, target))
    end,
  }
end
