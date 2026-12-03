class Counter(private var count: Int) {
    fun run(values: List<Int>): Int {
        for (value in values) {
            while (count < value) {
                do {
                    if (value > 0) {
                        when (count) {
                            0 -> {
                                count += value
                            }
                            else -> break
                        }
                    }
                } while (count < value)
            }
        }
        val next = { value: Int ->
            value + 1
        }
        val previous = fun(value: Int): Int {
            return value - 1
        }
        val reset = object {
            fun restore() {
                count = 0
            }
        }
        try {
            return next(previous(count))
        } catch (error: IllegalStateException) {
            return 0
        } finally {
            reset.restore()
        }
    }

    init {
        require(count >= 0)
    }

    constructor() : this(0) {
        count = 1
    }

    var total: Int
        get() {
            if (count < 0) {
                return 0
            } else {
                return count
            }
        }
        set(value) {
            count = value
        }

    companion object {
        val default = 0
    }
}

object Defaults {
    val count = 0
}
