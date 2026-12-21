return function(keytools, name)
  return vim.tbl_filter(function(mapping)
    return mapping.owner == name
  end, keytools.keys())
end
