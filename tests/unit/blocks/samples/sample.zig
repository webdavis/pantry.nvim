pub fn run() void {
    if (ready) {
        paint();
    }
}

const Color = enum {
    blue,
    red,
};

const Swatch = struct {
    color: Color,
};

fn render(colors: []const Color) Color {
    for (colors) |color| {
        paint(color);
    }
    var i: usize = 0;
    while (i < colors.len) : (i += 1) {
        paint(colors[i]);
    }
    const first = if (colors.len > 0)
        colors[0]
    else
        .blue;
    const last = for (colors) |color| {
        if (color != first) break color;
    } else first;
    return while (i > 0) : (i -= 1) {
        if (colors[i - 1] == last) break last;
    } else switch (first) {
        .blue => .red,
        .red => .blue,
    };
}
