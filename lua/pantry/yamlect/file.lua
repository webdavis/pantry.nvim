local M = {}

local content_limit, header_limit, header_batch = 200, 10000, 64

local function relative(root, path)
  if path == root then
    return "."
  end
  return path:sub(#root + (root:sub(-1) == "/" and 1 or 2))
end

local ansible_markers = { "ansible.cfg", ".ansible-lint" }
local ansible_root_entries = {
  { ".config/ansible-lint.yml", "file" },
  { "galaxy.yml", "file" },
  { "roles", "directory" },
  { "meta/main.yml", "file" },
}

M.new = function(deps)
  local fs, stat, read_lines = deps.fs, deps.stat, deps.read_lines
  local function extend_header(buf, lines)
    if #lines < content_limit then
      return
    end
    for _, line in ipairs(lines) do
      if not deps.header_line(line) then
        return
      end
    end

    local header
    for first = content_limit, header_limit - 1, header_batch do
      local last = math.min(first + header_batch, header_limit)
      local batch = read_lines(buf, first, last, false)
      for _, line in ipairs(batch) do
        if not deps.header_line(line) then
          return header
        end
        header = header or vim.list_slice(lines)
        header[#header + 1] = line
      end
      if #batch < last - first then
        break
      end
    end
    return header
  end

  local function has_entry(dir, name, kind)
    local entry = stat(fs.joinpath(dir, name))
    return entry ~= nil and (kind == nil or entry.type == kind)
  end

  local function root_facts(path)
    local chart
    for dir in fs.parents(path) do
      if not chart and has_entry(dir, "Chart.yaml", "file") then
        chart = dir
      end
      for _, marker in ipairs(ansible_markers) do
        if has_entry(dir, marker, "file") then
          return dir, chart, true
        end
      end
      if has_entry(dir, ".git") then
        for _, entry in ipairs(ansible_root_entries) do
          if has_entry(dir, entry[1], entry[2]) then
            return dir, chart, true
          end
        end
        return dir, chart, false
      end
    end
    return nil, nil, false
  end

  return function(filename, buf)
    local path = fs.normalize(filename, { expand_env = false })
    local root, chart, ansible = root_facts(path)
    local lines = buf and buf > 0 and read_lines(buf, 0, content_limit, false) or nil
    return {
      path = root and relative(root, path) or fs.basename(path),
      root = root,
      chart_root = chart and relative(root, chart),
      ansible_project = ansible,
      lines = lines,
      header = lines and extend_header(buf, lines),
    }
  end
end

return M
