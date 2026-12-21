return function(remote)
  local path = remote:match("^https://github%.com/([^/]+/[^/]+)$")
    or remote:match("^git@github%.com:([^/]+/[^/]+)$")
    or remote:match("^ssh://git@github%.com/([^/]+/[^/]+)$")
  local repo = "https://github.com/" .. path:gsub("%.git$", "")
  return { repo = repo, issues = repo .. "/issues", pulls = repo .. "/pulls" }
end
