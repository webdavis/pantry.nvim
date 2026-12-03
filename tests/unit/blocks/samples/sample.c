#if defined(ENABLED)
int run(int n) {
  for (int i = 0; i < n; i++) {
    while (n > 0) {
      do {
        if (i == 0) {
          n--;
        } else {
          switch (n) {
          case 1:
            return n;
          default:
            break;
          }
        }
      } while (n > 0);
    }
  }
  return n;
}
#elif defined(FALLBACK)
struct Point {
  int x;
  int y;
};
#else
union Value {
  int whole;
  float fraction;
};
#endif

#ifdef COLORS
enum Color {
  RED,
  BLUE,
};
int palette[] = {
  RED,
  BLUE,
};
#endif

#ifdef FAST
#define STEP(value) \
  ((value) + 1)
#elifdef SLOW
int step(int value) {
  return value + 2;
}
#endif
