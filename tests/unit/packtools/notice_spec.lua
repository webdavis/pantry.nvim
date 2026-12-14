local t = require("test.testutil")

local make_sut = function()
  return require("pantry.packtools.adapters.notice").new()
end

local shown = function(run)
  local real = vim.notify
  local seen = {}
  vim.notify = function(message, level)
    seen[#seen + 1] = { message, level }
  end
  local ok, wrong = pcall(run)
  vim.notify = real
  assert(ok, wrong)
  return seen
end

t.describe("packtools notice", function()
  t.it("shows a problem as an error that names packtools and the plugin", function()
    local notice = make_sut()
    local seen = shown(function()
      notice.problem({ plugin = "oil", field = "version", message = "must be text" })
    end)

    t.eq({ { "packtools: oil: version must be text", vim.log.levels.ERROR } }, seen)
  end)

  t.it("shows several problems of one check as one line that names where they are", function()
    local notice = make_sut()
    local seen = shown(function()
      notice.problems({
        { plugin = "flash", field = "src", message = "is missing, and so is dir" },
        { plugin = 3, message = "must be owner/repo, an address or a table" },
        { message = "the plugin list must be a table" },
      })
    end)

    t.eq({ { "packtools: 3 problems (flash, 3, list); see actions().health()", vim.log.levels.ERROR } }, seen)
  end)

  t.it("keeps a long problem whole without a screen, where no Press ENTER prompt can stop Neovim", function()
    local notice = make_sut()
    local seen = shown(function()
      notice.problem({ plugin = "nope", field = "install", message = ("x"):rep(300) })
    end)

    t.eq("packtools: nope: install " .. ("x"):rep(300), seen[1][1])
  end)

  t.it("cuts a long problem to the room of one line on a screen, where a longer one would stop Neovim", function()
    local notice = make_sut()
    local uis = vim.api.nvim_list_uis
    vim.api.nvim_list_uis = function()
      return { {} }
    end
    t.finally(function()
      vim.api.nvim_list_uis = uis
    end)

    local seen = shown(function()
      notice.problem({ plugin = "nope", field = "install", message = ("x"):rep(300) })
      vim.api.nvim_exec_autocmds("VimEnter", {})
      vim.wait(50)
    end)

    local line = seen[1][1]
    t.eq({ vim.v.echospace, "…" }, { vim.fn.strdisplaywidth(line), vim.fn.strcharpart(line, vim.v.echospace - 1) })
  end)

  t.it("shows nothing on a screen while Neovim starts, so no Press ENTER prompt stops the start", function()
    local notice = require("pantry.packtools.adapters.notice").new({
      started = function()
        return false
      end,
      screen = function()
        return true
      end,
    })
    t.finally(function()
      vim.api.nvim_clear_autocmds({ event = "VimEnter" })
    end)

    local seen = shown(function()
      notice.problem({ plugin = "oil", field = "version", message = "must be text" })
    end)

    t.eq({}, seen)
  end)

  t.it("shows a problem it has already shown no more", function()
    local notice = make_sut()
    local problem = { plugin = "neogit", field = "when", message = "must be startup or late" }

    local seen = shown(function()
      notice.problem(problem)
      notice.problems({ problem, { plugin = "neogit", field = "wake", message = "must be true or false" } })
    end)

    t.eq({
      "packtools: neogit: when must be startup or late",
      "packtools: neogit: wake must be true or false",
    }, { seen[1][1], seen[2][1] })
  end)

  t.it("shows a build's progress as information on a screen", function()
    local notice = make_sut()
    local uis = vim.api.nvim_list_uis
    vim.api.nvim_list_uis = function()
      return { {} }
    end
    t.finally(function()
      vim.api.nvim_list_uis = uis
    end)

    local seen = shown(function()
      notice.progress({ plugin = "blink.cmp", field = "build", message = "started" })
    end)

    t.eq({ { "packtools: blink.cmp: build started", vim.log.levels.INFO } }, seen)
  end)

  t.it("keeps a build's progress out of the output without a screen", function()
    local notice = make_sut()

    local seen = shown(function()
      notice.progress({ plugin = "blink.cmp", field = "build", message = "started" })
    end)

    t.eq({}, seen)
  end)
end)
