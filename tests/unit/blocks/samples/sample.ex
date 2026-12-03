defmodule Worker do
  def run(value) do
    paint(value)
  end
end

defmodule Painter do
  @callback paint(
              color :: String.t()
            ) :: :ok

  def render(colors) do
    for color <- colors do
      case color do
        "" -> :skip
        name -> paint(name)
      end
    end
  end

  def finish(colors) do
    try do
      Enum.map(colors, fn color ->
        {:ok,
         %{
           colors: [
             color
           ]
         }}
      end)
    rescue
      error -> {:error, error}
    catch
      value -> {:exit, value}
    else
      result -> result
    after
      close()
    end
  end
end

receive do
  {:paint, color} ->
    paint(<<
      color,
      0
    >>)
end
