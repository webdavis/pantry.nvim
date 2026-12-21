return function(remote)
  local path = remote
    and (
      remote:match("^https://github%.com/([^/]+/[^/]+)$")
      or remote:match("^git@github%.com:([^/]+/[^/]+)$")
      or remote:match("^ssh://git@github%.com/([^/]+/[^/]+)$")
    )
  if not path then
    return nil
  end
  local repo = "https://github.com/" .. path:gsub("%.git$", "")
  return { repo = repo, issues = repo .. "/issues", pulls = repo .. "/pulls" }
end
