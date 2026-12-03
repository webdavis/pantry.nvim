package demo {
  object Counter {
    def run(values: List[Int]): Int = {
      for (value <- values) {
        while (value > 0) {
          if (value < 3) {
            value match {
              case 1 =>
                return value + 1
              case _ =>
                return value
            }
          }
        }
      }
      val next = (value: Int) => {
        value + 1
      }
      var count = 0
      do {
        count += 1
      } while (count < 2)
      try {
        next(count)
      } catch {
        case _: IllegalArgumentException => 0
      } finally {
        count = 0
      }
    }
  }

  class Limit {
    val max = 3
  }

  trait Reset {
    def reset(
      value: Int
    ): Unit
  }

  enum Mode {
    case Enabled, Disabled
  }

  extension (value: Int) {
    def next: Int = value + 1
  }

  package object defaults {
    val count = 0
  }

  given ordering: Ordering[Int] with {
    def compare(left: Int, right: Int): Int = {
      val difference = {
        left - right
      }
      difference
    }
  }
}
