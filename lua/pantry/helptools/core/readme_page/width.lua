return {
  columns = 78,
  of = function(text)
    return select(2, text:gsub("[^\128-\191]", ""))
  end,
}
