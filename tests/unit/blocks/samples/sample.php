<?php
namespace Demo {
    class Counter {
        public function run(array $values): int {
            for ($i = 0; $i < count($values); $i++) {
                foreach ($values as $value) {
                    while ($value > 0) {
                        do {
                            if ($value > 1) {
                                return $value;
                            } elseif ($value === 1) {
                                switch ($value) {
                                    case 1:
                                        return $i;
                                    default:
                                        return 0;
                                }
                            } else {
                                return 0;
                            }
                        } while (--$value > 0);
                    }
                }
            }
            $values = [
                1,
                2,
            ];
            $next = function (int $value): int {
                return $value + 1;
            };
            $fallback = fn () =>
                $next(0);
            $counter = new class {
                public int $value = 0;
            };
            try {
                return match ($counter->value) {
                    1 => $next(
                        $values[0]),
                    default =>
                        $fallback(),
                };
            } catch (\RuntimeException $error) {
                return 0;
            } finally {
                $counter->value = 0;
            }
        }

        public int $current {
            get {
                return 0;
            }
        }
    }

    interface Reset {
        public function reset(): void;
    }

    trait DefaultValue {
        public int $value = 0;
    }

    enum Mode {
        case Enabled;
        case Disabled;
    }

    function run(): int {
        static $calls = 0,
            $failures = 0;
        ++$calls;
        return (new Counter())->run([]);
    }
}
