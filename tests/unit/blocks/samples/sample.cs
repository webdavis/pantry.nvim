namespace Demo {
    class Counter {
        int Run(int[] values) {
            for (int i = 0; i < values.Length; i++) {
                foreach (int value in values) {
                    while (i < value) {
                        do {
                            if (value > 0) {
                                switch (i) {
                                    case 0:
                                        break;
                                }
                            }
                        } while (++i < value);
                    }
                }
            }
            int Offset(int x) {
                return x + 1;
            }
            System.Func<int, int> next = x => {
                return Offset(x);
            };
            System.Action clear = delegate {
                Count = 0;
            };
            int[] seed = new int[] {
                1, 2,
            };
            int[] fallback = [
                0, 1,
            ];
            try {
                return Count switch {
                    0 => next(
                        fallback[0]),
                    _ => seed[0],
                };
            } catch (System.Exception) {
                return 0;
            } finally {
                clear();
            }
        }
        int Count;
        Counter(int count) {
            Count = count;
        }
        ~Counter() {
            Count = 0;
        }
        int Current {
            get {
                return Count;
            }
        }

        int this[int index] {
            get {
                if (index == 0) {
                    return Count;
                } else {
                    return index;
                }
            }
        }
    }
    struct Point {
        int X;
    }
    interface ICounter {
        int Current { get; }
    }
    enum Mode {
        On,
        Off,
    }
    record Limit(int Max) {
        public bool IsZero => Max == 0;
    }
}

#if PREVIEW
class Preview {
    int Count;
}
#elif LEGACY
class Legacy {
    int Count;
}
#else
class Stable {
    int Count;
}
#endif
