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
end
