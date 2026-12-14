greet <- function(names) {
  (\(name) {
    for (word in names) {
      while (nzchar(word)) {
        repeat {
          if (word == name) {
            message <-
              paste('hello', word)
            print(message)
          } else {
            print('hello')
          }
          break
        }
        break
      }
    }
  }) -> greet_name
  greet_name('world')
  lapply(names, function(name) {
    print(name)
  })
}
shout<-function(word) {
  toupper(word)
}
whisper = function(word) {
  tolower(word)
}
(function(word) {
  word
}) -> echo
