local t = require("test.testutil")
local make_sut = require("tests.helpers.packtools_actions").make_sut

local updated = function(extra)
  return vim.tbl_extend("force", {
    installed = { flash = { rev = "b2" }, mini = { rev = "c2" }, oil = { rev = "a2" } },
    updates = {
      flash = { from = "b1", to = "b2" },
      mini = { from = "c1", to = "c2" },
      oil = { from = "a1", to = "a2" },
    },
    last_update = { "flash", "mini", "oil" },
  }, extra or {})
end

t.describe("packtools bisect actions", function()
  t.it("remembers which plugins the last update moved together", function()
    local actions, pack, state =
      make_sut({ installed = { oil = { rev = "a1" }, flash = { rev = "b1" }, mini = { rev = "c1" } } })
    pack.after = { oil = "a2", mini = "c2" }

    actions.update()

    t.eq({ "mini", "oil" }, state.last_update)
  end)

  t.it("starts by holding back the first half of the last update until a restart", function()
    local actions, pack, state = make_sut(updated())

    local rows = actions.bisect_start()

    t.eq({
      {
        { plugin = "flash", from = "b2", to = "b1", restart = true },
        { plugin = "mini", from = "c2", to = "c1", restart = true },
      },
      { { "flash", "b1" }, { "mini", "c1" } },
      { moved = { "flash", "mini", "oil" }, suspects = { "flash", "mini", "oil" } },
      { "restart Neovim to finish bisecting mini" },
    }, {
      rows,
      pack.reverts,
      state.bisect,
      vim.tbl_map(function(row)
        return row.message
      end, actions.bisect_reset()),
    })
  end)

  t.it("narrows to the held-back half when the problem went away and holds back half of that", function()
    local actions, _, state = make_sut(updated({
      installed = { flash = { rev = "b1" }, mini = { rev = "c1" }, oil = { rev = "a2" } },
      bisect = { moved = { "flash", "mini", "oil" }, suspects = { "flash", "mini", "oil" } },
    }))

    t.eq({
      { { plugin = "mini", from = "c1", to = "c2", restart = true } },
      { "flash", "mini" },
    }, { actions.bisect_good(), state.bisect.suspects })
  end)

  t.it("narrows to the updated half when the problem stayed and holds back half of that", function()
    local actions, _, state = make_sut(updated({
      installed = { flash = { rev = "b1" }, mini = { rev = "c1" }, oil = { rev = "a2" }, zen = { rev = "d2" } },
      updates = {
        flash = { from = "b1", to = "b2" },
        mini = { from = "c1", to = "c2" },
        oil = { from = "a1", to = "a2" },
        zen = { from = "d1", to = "d2" },
      },
      bisect = { moved = { "flash", "mini", "oil", "zen" }, suspects = { "flash", "mini", "oil", "zen" } },
    }))

    t.eq({
      {
        { plugin = "flash", from = "b1", to = "b2", restart = true },
        { plugin = "mini", from = "c1", to = "c2", restart = true },
        { plugin = "oil", from = "a2", to = "a1", restart = true },
      },
      { "oil", "zen" },
    }, { actions.bisect_bad(), state.bisect.suspects })
  end)

  t.it("names the one plugin left, keeps only it at its old revision and ends the bisect", function()
    local actions, _, state = make_sut(updated({
      installed = { flash = { rev = "b1" }, mini = { rev = "c1" }, oil = { rev = "a2" } },
      bisect = { moved = { "flash", "mini", "oil" }, suspects = { "flash", "mini", "oil" } },
    }))

    t.eq({
      {
        {
          plugin = "oil",
          from = "a1",
          to = "a2",
          message = "this update brought the problem; kept at its old revision",
        },
        { plugin = "flash", from = "b1", to = "b2", restart = true },
        { plugin = "mini", from = "c1", to = "c2", restart = true },
        { plugin = "oil", from = "a2", to = "a1", restart = true },
      },
      {},
    }, { actions.bisect_bad(), state.bisect })
  end)

  t.it("says no plugin of the last update brought the problem when none is left, and ends the bisect", function()
    local actions, _, state = make_sut(updated({
      installed = { flash = { rev = "b2" }, mini = { rev = "c2" }, oil = { rev = "a1" } },
      bisect = { moved = { "flash", "mini", "oil" }, suspects = { "oil" } },
    }))

    t.eq({
      {
        { plugin = "all plugins", message = "none of the last update's plugins brought the problem" },
        { plugin = "oil", from = "a1", to = "a2", restart = true },
      },
      {},
    }, { actions.bisect_bad(), state.bisect })
  end)

  t.it("returns every held-back plugin to its updated revision and ends the bisect on reset", function()
    local actions, _, state = make_sut(updated({
      installed = { flash = { rev = "b1" }, mini = { rev = "c1" }, oil = { rev = "a2" } },
      bisect = { moved = { "flash", "mini", "oil" }, suspects = { "flash", "mini", "oil" } },
    }))

    t.eq({
      {
        { plugin = "flash", from = "b1", to = "b2", restart = true },
        { plugin = "mini", from = "c1", to = "c2", restart = true },
      },
      {},
    }, { actions.bisect_reset(), state.bisect })
  end)
end)
