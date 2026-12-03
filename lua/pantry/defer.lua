return function(defer_fn)
  return function(work, delay)
    local timer = defer_fn(work, delay)
    return function()
      if not timer:is_closing() then
        timer:close()
      end
    end
  end
end
