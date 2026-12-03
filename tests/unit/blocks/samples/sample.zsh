function greet {
  for name in world moon; do
    for ((i = 0; i < 1; i++)); do
      until false; do
        if [[ -z $name ]]; then
          break
        elif [[ $i -eq 0 ]]; then
          case $name in
            world)
              (
                {
                  cat <<'GREETING'
hello world
GREETING
                }
              )
              ;;
          esac
        else
          print hello
        fi
        break
      done
    done
  done
}

names=(
  world
  moon
)
for name (world moon) {
  print "hello $name"
}
repeat 2; do
  print hello
done
select name in world moon; do
  print "hello $name"
  break
done
{
  greet
} always {
  print done
}
