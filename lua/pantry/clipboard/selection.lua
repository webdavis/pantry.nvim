local or_miss = require("pantry.clipboard.or_miss")

return function(ctx, transform)
  local text = ctx.selection
  if text and transform then
    text = transform(text)
  end
  return or_miss(text, "no text is selected", ctx.regtype, ctx.range)
end
