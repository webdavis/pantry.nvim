use v5.40;
use feature 'class', 'defer';
no warnings 'experimental::class', 'experimental::defer';

class Greeter {
    method greet {
        for my $name ('world') {
            for (my $i = 0; $i < 1; $i++) {
                while (1) {
                    if ($name eq '') {
                        last;
                    } elsif ($i == 0) {
                        say "hello $name";
                    } else {
                        say 'hello';
                    }
                    last;
                }
            }
        }
    }
    ADJUST {
        say 'ready';
    }
}

package Helpers {
    sub make_greeter {
        return sub {
            try {
                return {
                    names => [
                        'world',
                        'moon',
                    ],
                };
            } catch ($failure) {
                die $failure;
            }
        };
    }
}

{
    my $greet = Helpers::make_greeter();
    say $greet->()->{names}[0];
}

BEGIN {
    eval {
        do {
            defer {
                eval '
                    say "done";
                ';
            }
        } until 1;
    };
}
