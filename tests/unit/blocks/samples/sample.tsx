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
        default:
          if (color) {
            yield <Swatch color={color} />;
          } else {
            continue;
          }
      }
    } catch (error) {
      yield <Banner />;
    } finally {
      close();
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

namespace Paint {
  export enum Color {
    Blue,
    Red,
  }

  export type Palette = {
    fallback: Color;
  };
}

const Preview = () => (
  <section>
    <Swatch
      color="blue"
    />
  </section>
);

module Paint {
  export const color = "blue";
}

class Screen {
  static {
    prepare();
  }
}
