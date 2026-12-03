class Worker {
  run() {
    if (ready) {
      paint();
    }
  }
}

const Painter = class {
  constructor() {
    this.colors = [
      "blue",
    ];
  }
};

function render(colors) {
  const options = {
    color: "blue",
  };
  const paint = function (color) {
    return { ...options, color };
  };
  return colors.map((color) => {
    return paint(color);
  });
}

function* frames(colors) {
  const next = function* (color) {
    yield color;
  };
  for (const color of colors) {
    try {
      switch (color) {
        case "blue":
          yield* next(color);
        default:
          if (color) {
            yield color;
          } else {
            continue;
          }
      }
    } catch (error) {
      yield error;
    } finally {
      close();
    }
  }
}

for (let i = 0; i < 3; i++) {
  while (ready()) {
    do {
      paint(i);
    } while (busy());
  }
}

class Preview {
  static {
    publish(
      <section>
        <Swatch
          color="blue"
        />
      </section>
    );
  }
}
