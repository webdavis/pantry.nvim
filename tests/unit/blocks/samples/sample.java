class Counter {
    int run(int[] values) {
        for (int i = 0; i < values.length; i++) {
            for (int value : values) {
                while (i < value) {
                    do {
                        if (value > 0) {
                            return switch (value) {
                                case 1 -> {
                                    yield i + 1;
                                }
                                default -> 0;
                            };
                        }
                    } while (++i < value);
                }
            }
        }
        switch (values.length) {
            case 0:
                return 0;
        }
        int[] seed = {
            1,
            2,
        };
        java.util.function.IntUnaryOperator next = x -> {
            return x + 1;
        };
        try (var reader = new java.io.StringReader("1")) {
            try {
                return next.applyAsInt(reader.read());
            } catch (java.io.IOException error) {
                return seed[0];
            } finally {
                seed[0] = 0;
            }
        }
    }

    Counter() {
        this(0);
    }

    Counter(int value) {
        synchronized (this) {
            count = value;
        }
    }

    static int count;
    static {
        count = 1;
    }
}

interface Reset {
    void reset();
}

enum Mode {
    ENABLED,
    DISABLED,
}

record Limit(int max) {
    Limit {
        if (max < 0) throw new IllegalArgumentException();
    }
}

@interface Label {
    String value();
}

class Tasks {
    Runnable task = new Runnable() {
        public void run() {
            if (Counter.count > 0) {
                Counter.count--;
            } else {
                Counter.count++;
            }
        }
    };
    Counter counter = new Counter(
        1
    );
}

module demo {
    requires java.base;
}
