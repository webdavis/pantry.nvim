package sample

func (worker Worker) Run() {
  if ready {
    paint()
  }
}

type Worker struct {
  Color string
}

type Painter interface {
  Paint(
    color string,
  )
}

func render(value any, colors <-chan string) {
  paint := func(color string) Worker {
    return Worker{
      Color: color,
    }
  }
  for color := range colors {
    switch color {
    case "":
      continue
    }
    switch item := value.(type) {
    case Painter:
      item.Paint(color)
    }
    select {
    case next := <-colors:
      paint(next)
    default:
      paint(color)
    }
  }
}

func palette(ready bool) [][]int {
  if ready {
    return nil
  } else {
    return [][]int{
      {
        1,
      },
    }
  }
}
