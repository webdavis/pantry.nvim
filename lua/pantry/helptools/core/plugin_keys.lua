return function(keytools, name)
  if not (keytools and keytools.is_enabled()) then
    return nil
  end
  return vim.tbl_filter(function(mapping)
    return mapping.owner == name
  end, keytools.keys())
end
