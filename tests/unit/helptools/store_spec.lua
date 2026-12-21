local t = require("test.testutil")

local new_store = require("pantry.helptools.core.store")

local memory = function()
  local saved
  return {
    read = function()
      return saved and vim.deepcopy(saved)
    end,
    write = function(state)
      saved = vim.deepcopy(state)
    end,
  }
end

t.describe("helptools store", function()
  t.it("lists pins in the order they were added", function()
    local store = new_store(memory())

    store.pin("oil.nvim-options")
    store.pin("gitsigns.nvim-settings")

    t.eq({ "oil.nvim-options", "gitsigns.nvim-settings" }, store.pins())
  end)

  t.it("keeps one pin when a topic is pinned twice", function()
    local store = new_store(memory())

    store.pin("oil.nvim-options")
    store.pin("oil.nvim-options")

    t.eq({ "oil.nvim-options" }, store.pins())
  end)

  t.it("removes an unpinned topic", function()
    local store = new_store(memory())
    store.pin("oil.nvim-options")
    store.pin("gitsigns.nvim-settings")

    store.unpin("oil.nvim-options")

    t.eq({ "gitsigns.nvim-settings" }, store.pins())
  end)

  t.it("lists the topics read, most recent first", function()
    local store = new_store(memory())

    store.visit("oil.nvim-options")
    store.visit("gitsigns.nvim-settings")

    t.eq({ "gitsigns.nvim-settings", "oil.nvim-options" }, store.history())
  end)

  t.it("moves a topic read again to the front without listing it twice", function()
    local store = new_store(memory())
    store.visit("oil.nvim-options")
    store.visit("gitsigns.nvim-settings")

    store.visit("oil.nvim-options")

    t.eq({ "oil.nvim-options", "gitsigns.nvim-settings" }, store.history())
  end)

  t.it("keeps the 100 topics read most recently", function()
    local store = new_store(memory())

    for number = 1, 101 do
      store.visit("topic-" .. number)
    end

    local history = store.history()
    t.eq({ 100, "topic-101", "topic-2" }, { #history, history[1], history[100] })
  end)
end)
