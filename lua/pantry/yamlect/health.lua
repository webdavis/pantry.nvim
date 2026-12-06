local M = {}

M.new = function(deps)
  local api, fn, health = deps.api, deps.fn, deps.health
  return function(applied, info)
    health.start("yamlect")
    if not applied then
      health.info("yamlect is off")
      return
    end
    health.ok("yamlect is on")
    for _, folder in ipairs(deps.missing_trusted_folders or {}) do
      health.warn("Trusted folder does not exist: " .. deps.display(folder))
    end

    local buf = api.nvim_get_current_buf()
    if api.nvim_buf_get_name(buf) == "health://" then
      buf = fn.bufnr("#")
    end
    local report = applied(buf) or info(buf)
    if report.project then
      local emit = report.project.state == "blocked" and health.warn or health.info
      emit(deps.project(report.project))
    end
    for _, problem in ipairs(report.problems) do
      if problem.index or problem.source == "project" then
        health.warn(deps.problem(problem))
      end
    end
  end
end

return M
