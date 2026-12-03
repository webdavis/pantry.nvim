run() {
  for x in y; do
    while true; do
      if x; then
        go
      elif y; then
        case $x in
          a)
            go
            ;;
        esac
      else
        no
      fi
    done
  done
  for ((i = 0; i < 3; i++)); do
    go
  done
}
