class Greeter {
    [void] Greet() {
        foreach ($name in 'world', 'moon') {
            for ($i = 0; $i -lt 1; $i++) {
                while ($true) {
                    if ($name -eq '') {
                        break
                    } elseif ($i -eq 0) {
                        switch ($name) {
                            'world' {
                                Write-Host "hello $name"
                            }
                        }
                    } else {
                        Write-Host 'hello'
                    }
                    break
                }
            }
        }
    }
}

enum Greeting {
    Hello
    Goodbye
}

function Get-Greetings {
    param(
        [string] $Name = @'
world
'@
    )
    begin {
        $names = @(
            'world'
            'moon'
        )
    }
    process {
        trap {
            Write-Warning @"
Unable to greet $Name
"@
            continue
        }
        $greet = {
            param($name)
            "hello $name"
        }
        do {
            try {
                & $greet $names[0]
            } catch {
                Write-Warning $_
            } finally {
                $done = $true
            }
        } until ($done)
    }
}

data Messages {
    @{
        Hello = 'hello'
        Goodbye = 'goodbye'
    }
}
