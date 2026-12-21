return {
  ["oil.nvim"] = { way = "fresh", main = "oil", module = "oil.config" },
  ["overseer.nvim"] = { way = "fresh", main = "overseer", module = "overseer.config" },
  ["conform.nvim"] = { way = "fresh", main = "conform", module = "conform" },
  ["gitsigns.nvim"] = { way = "schema", module = "gitsigns.config", field = "schema" },
  ["blink.cmp"] = {
    way = "sections",
    module = "blink.cmp.config",
    field = "default",
    sections = { "keymap", "completion", "fuzzy", "sources", "signature", "snippets", "appearance" },
  },
}
