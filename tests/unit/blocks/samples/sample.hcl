job "example" {
  config {
    settings = {
      ports = [
        80,
        443,
      ]
    }
    message = <<EOF
hello
world
EOF
    rendered = {
      for service, ports in { http = [80, 443] } :
      service => [
        for port in ports : (
          "port: ${format(
            "%d",
            port
          )}"
        )
      ]
    }
  }
}
