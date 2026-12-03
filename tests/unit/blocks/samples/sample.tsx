const Banner = () => {
  if (ready) {
    return <div>Ready</div>;
  }
};

interface Painter {
  paint(
    color: string,
  ): void;
}

abstract class Renderer {
  abstract paint(
    color: string,
  ): void;
}

const Painter = class {
  colors = [
    "blue",
  ];
};

class Swatch {
  render(color: string) {
    return <span>{color}</span>;
  }
}

function render(
  colors: string[],
): JSX.Element[];
function render(colors: string[]) {
  const options = {
    fallback: "blue",
  };
  const paint = function (color: string) {
    return <Swatch color={color || options.fallback} />;
  };
  return colors.map(paint);
}

function* frames(colors: string[]) {
  const next = function* (color: string) {
    yield <Swatch color={color} />;
  };
  for (const color of colors) {
    try {
      switch (color) {
        case "blue":
          yield* next(color);
      }
    } catch (error) {
      yield <Banner />;
    }
  }
}

for (let i = 0; i < 3; i++) {
  while (ready()) {
    do {
      render([String(i)]);
    } while (busy());
  }
}
