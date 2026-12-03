function greet
    for name in world
        while true
            if test -z "$name"
                break
            else if test -n "$name"
                switch "$name"
                    case world
                        begin
                            set greeting (echo hello
                                echo "$name"
                            )
                            echo $greeting
                        end
                end
            else
                echo other
            end
        end
    end
end
