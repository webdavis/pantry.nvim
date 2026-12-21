return function(state, key)
  return {
    read = function()
      return vim.deepcopy(state[key])
    end,
    write = function(value)
      state[key] = value
    end,
  }
end
