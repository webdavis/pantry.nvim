local or_miss = require("pantry.clipboard.or_miss")

return {
  command = {
    desc = "Copy the last command",
    text = function(ctx)
      return or_miss(ctx.state.command(), "no command yet")
    end,
  },
  search = {
    desc = "Copy the last search pattern",
    text = function(ctx)
      return or_miss(ctx.state.search(), "no search yet")
    end,
  },
  message = {
    desc = "Copy the last message",
    text = function(ctx)
      local messages = vim.split(ctx.state.messages(), "\n", { trimempty = true })
      return or_miss(messages[#messages], "no message yet")
    end,
  },
  cwd = {
    desc = "Copy the working directory",
    text = function(ctx)
      return ctx.state.cwd()
    end,
  },
}
