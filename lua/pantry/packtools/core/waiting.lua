return function(session)
  local unfinished = session.unfinished
  return unfinished
    and {
      {
        plugin = unfinished.plugin,
        message = ("restart Neovim to finish %s %s"):format(unfinished.doing, unfinished.plugin),
      },
    }
end
