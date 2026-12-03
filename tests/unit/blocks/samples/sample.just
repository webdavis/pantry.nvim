mode := "short"

greeting := if mode == "short" {
    "hello"
} else if mode == "long" {
    "hello world"
} else {
    '''
    welcome
    '''
}

greet:
    echo {{if mode == "short" { greeting } else { "bye" } }}
    echo done

fallback := `printf '%s' \
    hello`
