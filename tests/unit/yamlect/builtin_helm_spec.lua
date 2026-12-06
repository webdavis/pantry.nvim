local t = require("test.testutil")
local detect = require("pantry.yamlect.builtin").detect

local cases = {
  { "names the chart marker", "charts/web/Chart.yaml", "charts/web", "helm.chart" },
  { "does not name a different chart filename", "charts/web/Chart.yml", "charts/web" },
  { "names values at the project root chart", "values.yaml", ".", "helm.values" },
  { "names environment values in a chart", "charts/web/values-prod.yml", "charts/web", "helm.values" },
  { "does not name values outside a chart", "values.yaml" },
  { "does not name values in a chart subdirectory", "charts/web/examples/values.yaml", "charts/web" },
  { "names a nested chart template", "charts/web/templates/sub/deploy.yaml", "charts/web", "helm.template" },
  { "does not name templates outside a chart", "templates/sub/deploy.yaml" },
  { "does not use the parent chart's templates directory", "templates/child/deploy.yml", "templates/child" },
  { "does not name non-YAML files in templates", "templates/NOTES.txt", "." },
  { "leaves other GitHub files plain even inside a chart", ".github/chart/Chart.yaml", ".github/chart", "yaml" },
}

t.describe("yamlect built-in Helm rules", function()
  for _, case in ipairs(cases) do
    local name, path, chart_root, expected = unpack(case, 1, 4)
    t.it(name, function()
      local file = { path = path, lines = {}, chart_root = chart_root, ansible_project = false }

      local detected = detect(file)

      t.eq(expected, detected)
    end)
  end
end)
