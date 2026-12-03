class Worker
  def run
    if ready
      paint
    end
  end
end

module Painter
  def self.render(colors)
    options = {
      fallback: "blue"
    }
    palette = [
      options[:fallback]
    ]
    for color in colors
      unless color.empty?
        palette << color
      end
    end
    palette.each do |color|
      case color
      when "blue"
        paint(color)
      end
    end
    while ready?
      paint(palette.shift)
    end
    until palette.empty?
      paint(palette.shift)
    end
  end
end
