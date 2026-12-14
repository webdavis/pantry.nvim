return require("pantry.foyer.jar").new(
  require("pantry.foyer.screen"),
  require("pantry.foyer.tools"),
  require("pantry.foyer.highlights").new(),
  require("pantry.git_health").new({ health = vim.health, executable = vim.fn.executable })
)
