local M = {}

local is_address = function(written)
  return written:match("^%a[%w+.-]*://[^/]+/.")
    or written:match("^[^/:]+@[^:]+:.")
    or written:match("^file:///.")
    or written:match("^/.")
end

local address_of = function(written)
  if is_address(written) then
    return written
  end
  if written:match("^[%w._-]+/[%w._-]+$") then
    return "https://github.com/" .. written
  end
end

M.read = function(written)
  local src = address_of(written)
  if not src then
    return nil, "is neither owner/repo nor an address"
  end
  return { src = src, name = written:match("([^/:]+)/*$"):gsub("%.git$", "") }
end

return M
