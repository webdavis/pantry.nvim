abstract class Worker {
  run(): void {
    if (ready) {
      paint();
    }
  }
}
