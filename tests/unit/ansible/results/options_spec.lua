local t = require("test.testutil")
local options = require("pantry.ansible.results.core.options")
local eq = t.eq

local chosen = function(fields)
  return vim.tbl_extend("force", options.new(), fields)
end

t.describe("ansible run options", function()
  t.it("the choices become ansible-playbook arguments in a fixed order", function()
    local args = options.args(
      chosen({
        limit = { "bob", "mouse" },
        tags = { "web" },
        vars = { { file = "vars/lab.yml" }, { key = "env", value = "lab" } },
        verbosity = 2,
      }),
      "playbook"
    )

    eq({ "--limit", "bob,mouse", "--tags", "web", "-e", "@vars/lab.yml", "-e", "env=lab", "-vv" }, args)
  end)

  t.it("a role takes its hosts in its play, not as a limit", function()
    eq({}, options.args(chosen({ limit = { "bob" } }), "role"))
  end)

  t.it("dry run on turns a run into a dry run, and a narrowed run is marked as such", function()
    local spec = options.apply({ kind = "playbook", mode = "run" }, chosen({ check = true, tags = { "web" } }))

    eq({ "check", true }, { spec.mode, spec.narrowed })
  end)

  t.it("what is saved keeps that a value was needed, never the value", function()
    local saved = options.saved(chosen({ vars = { { file = "lab.yml" }, { key = "token", value = "s3cret" } } }))

    eq({ { file = "lab.yml" }, { key = "token" } }, saved.vars)
    eq(nil, vim.inspect(saved):find("s3cret"))
  end)

  t.it("restored choices miss the values, so the run asks for them", function()
    local restored = options.restore(options.saved(chosen({ vars = { { key = "token", value = "s3cret" } } })))

    eq("token", options.missing(restored))
  end)

  t.it("a damaged record restores as the defaults field by field", function()
    local restored = options.restore({ limit = "bob", tags = { "web" }, verbosity = 9, vars = { { nope = 1 } } })

    eq(chosen({ tags = { "web" } }), restored)
  end)

  t.it("extra vars text reads files and values, and names the word it cannot read", function()
    eq({ { file = "lab.yml" }, { key = "env", value = "a=b" } }, options.parse_vars("@lab.yml env=a=b"))
    eq({ nil, "oops" }, { options.parse_vars("@lab.yml oops") })
  end)

  t.it("extra vars text never shows a typed value, and an empty value is asked for again", function()
    eq("@lab.yml db_password=", options.vars_text({ { file = "lab.yml" }, { key = "db_password", value = "hunter2" } }))
    eq({ { key = "db_password" } }, options.parse_vars("db_password="))
  end)
end)
