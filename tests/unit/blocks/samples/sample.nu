module greetings {
  export def greet [] {
    for name in [world] {
      while true {
        loop {
          if ($name | is-not-empty) {
            match $name {
              world => {
                try {
                  print 'hello world'
                } catch {|err|
                  if ($err.msg | is-empty) {
                    print 'unknown error'
                  } else {
                    [world] | each {|word|
                      print $word
                    }
                  }
                }
              }
              _ => {
                print 'hello'
              }
            }
          }
          break
        }
        break
      }
    }
  }

  export-env {
    $env.GREETINGS = {
      names: [
        'world'
        'moon'
      ]
      table: [[name];
        ['world']
        ['moon']
      ]
    }
  }
}
