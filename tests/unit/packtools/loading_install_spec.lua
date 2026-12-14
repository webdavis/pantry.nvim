local t = require("test.testutil")

local make_sut = require("tests.helpers.packtools_loading")

local shown = function(seen)
  return vim
    .iter(seen.steps)
    :filter(function(step)
      return step[1] == "problems"
    end)
    :last()[2]
end

t.describe("packtools loading a plugin vim.pack could not install", function()
  t.it("keeps the install failure among the list's problems and shows it with them", function()
    local loading, seen = make_sut()
    local failure = { plugin = "nope", field = "install", message = "repository does not exist" }
    seen.install_failures = { failure }

    loading.start({ { src = "me/nope", when = "used" } })

    t.eq({ { failure }, { failure } }, { loading.problems(), shown(seen) })
  end)
end)
