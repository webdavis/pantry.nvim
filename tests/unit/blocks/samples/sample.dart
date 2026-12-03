class Counter {
  int run(List<int> values) {
    for (final value in values) {
      while (values.isNotEmpty) {
        do {
          if (value > 0) {
            switch (value) {
              case 1:
                final bump = (int x) {
                  return x + 1;
                };
                return bump(value);
              default:
                return 0;
            }
          }
        } while (false);
      }
    }
    final seed = [
      1,
      2,
    ];
    final labels = {
      1: 'one',
      2: 'two',
    };
    try {
      return switch (seed.first) {
        1 => labels.length +
            seed.length,
        _ => 0,
      };
    } finally {
      seed.clear();
    }
  }
}

enum Mode {
  enabled,
  disabled,
}

mixin Reset {
  void reset() {
  }
}

extension Next on int {
  int next() {
    return this + 1;
  }
}

extension type Limit(int value) {
  bool get isZero => value == 0;
}

int choose(
  int value,
) {
  try {
    if (value > 0) {
      return value;
    }
    return 0;
  } on FormatException catch (error) {
    return 1;
  } on ArgumentError {
    return 2;
  } catch (error) {
    return 3;
  }
}
