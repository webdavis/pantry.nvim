namespace demo {
template <typename T>
class Counter {
  T run(T (&items)[2]) {
    for (auto &value : items) {
      while (value < 3) {
        if (value < 0) {
          break;
        } else {
          try {
            auto bump = [&value] {
              return ++value;
            };
            bump();
          } catch (...) {
            return value;
          }
        }
      }
    }
    for (int i = 0; i < 2; ++i) {
      do {
        switch (items[i]) {
        case 0:
          return items[i];
        default:
          break;
        }
      } while (false);
    }
    return items[0];
  }
};
}

#if defined(ENABLED)
struct Point {
  int x;
};
#elif defined(FALLBACK)
union Value {
  int whole;
  float fraction;
};
#else
enum class State {
  ready,
  waiting,
};
#endif

#ifdef LABELS
int labels[] = {
  1,
  2,
};
#endif

#ifdef FAST
#define STEP(value) \
  ((value) + 1)
#elifndef SLOW
int step(int value) {
  return value + 2;
}
#endif

template <typename T> T pick(T value) {
  if (value > 0) {
    return value;
  }
  return -value;
}
