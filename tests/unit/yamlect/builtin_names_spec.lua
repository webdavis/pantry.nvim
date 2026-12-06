local t = require("test.testutil")
local detect = require("pantry.yamlect.builtin").detect

local cases = {
  { "names a GitLab CI configuration", ".gitlab-ci.yml", "gitlab" },
  { "names a nested GitLab CI configuration", "ops/.gitlab-ci.yaml", "gitlab" },
  { "names a prefixed GitLab CI configuration", "ops/build.gitlab-ci.yaml", "gitlab" },
  { "names a file directly in .gitlab/ci", ".gitlab/ci/build.yml", "gitlab" },
  { "does not name a nested file under .gitlab/ci", ".gitlab/ci/sub/build.yml" },
  { "names a Compose file", "infra/compose.yml", "docker-compose" },
  { "names a Compose override", "compose.prod.yaml", "docker-compose" },
  { "names a Docker Compose file", "docker-compose.yaml", "docker-compose" },
  { "names a Docker Compose override", "ops/docker-compose.override.yml", "docker-compose" },
  { "does not name a file with a similar prefix", "compose-other.yml" },
  { "does not name a file only because it has services", "services.yaml", nil, { "services:" } },
  {
    "keeps a Kubernetes-shaped kustomization file plain",
    "overlays/dev/kustomization.yaml",
    "yaml",
    { "apiVersion: apps/v1", "kind: Kustomization", "metadata: {}" },
  },
  { "names an OpenAPI file", "docs/openapi.yml", "openapi" },
  { "names a prefixed OpenAPI file", "docs/public.openapi.yaml", "openapi" },
  { "names a CloudFormation file", "infra/cloudformation.yaml", "cloudformation" },
  { "names a file with a cf suffix", "infra/network.cf.yml", "cloudformation" },
  { "names a file with a sam suffix", "lambda/app.sam.yaml", "cloudformation" },
  { "does not use a generic template filename", "template.yaml" },
}

t.describe("yamlect built-in file names", function()
  for _, case in ipairs(cases) do
    local name, path, expected, lines = unpack(case, 1, 4)
    t.it(name, function()
      local file = { path = path, lines = lines or {}, ansible_project = false }

      local detected = detect(file)

      t.eq(expected, detected)
    end)
  end
end)
