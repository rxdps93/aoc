set b 93        pc=0->1;    a=1; b=93
set c b         pc=1->2;    a=1; b=93; c=93
jnz a 2         pc=2->4;    a=1; b=93; c=93
mul b 100       pc=4->5;    a=1; b=9300; c=93
sub b -100000   pc=5->6;    a=1; b=109300; c=93
set c b         pc=6->7;    a=1; b=109300; c=109300
sub c -17000    pc=7->8;    a=1; b=109300; c=126300
set f 1         pc=8->9;    a=1; b=109300; c=126300; f=1
set d 2         pc=9->10;   a=1; b=109300; c=126300; d=2; f=1
set e 2         pc=10->11;  a=1; b=109300; c=126300; d=2; e=2; f=1
set g d         pc=11->12;  a=1; b=109300; c=126300; d=2; e=2; f=1; g=2
mul g e         pc=12->13;  a=1; b=109300; c=126300; d=2; e=2; f=1; g=4
sub g b         pc=13->14;  a=1; b=109300; c=126300; d=2; e=2; f=1; g=-109296
jnz g 2         pc=14->16;
sub e -1        pc=16->17;  a=1; b=109300; c=126300; d=2; e=3; f=1; g=-109296
set g e         pc=17->18;  a=1; b=109300; c=126300; d=2; e=3; f=1; g=3
sub g b         pc=18->19;  a=1; b=109300; c=126300; d=2; e=3; f=1; g=-109297
jnz g -8        pc=19->11;
set g d         pc=11->12;  a=1; b=109300; c=126300; d=2; e=3; f=1; g=2
mul g e         pc=12->13;  a=1; b=109300; c=126300; d=2; e=3; f=1; g=6
sub g b         pc=13->14;  a=1; b=109300; c=126300; d=2; e=3; f=1; g=-109294
jnz g 2         pc=14->16;
sub e -1        pc=16->17;  a=1; b=109300; c=126300; d=2; e=4; f=1; g=-109294
set g e         pc=17->18;  a=1; b=109300; c=126300; d=2; e=4; f=1; g=4
sub g b         pc=18->19;  a=1; b=109300; c=126300; d=2; e=4; f=1; g=-109296
jnz g -8        pc=19->11;
set g d         pc=11->12;  a=1; b=109300; c=126300; d=2; e=4; f=1; g=2
mul g e         pc=12->13;  a=1; b=109300; c=126300; d=2; e=4; f=1; g=8
sub g b         pc=13->14;  a=1; b=109300; c=126300; d=2; e=4; f=1; g=-109292
jnz g 2         pc=14->16;
sub e -1        pc=16->17;  a=1; b=109300; c=126300; d=2; e=5; f=1; g=-109292
set g e         pc=17->18;  a=1; b=109300; c=126300; d=2; e=5; f=1; g=5
sub g b         pc=18->19;  a=1; b=109300; c=126300; d=2; e=5; f=1; g=-109295
jnz g -8        pc=19->11;
set g d         pc=11->12;  a=1; b=109300; c=126300; d=2; e=5; f=1; g=2
mul g e         pc=12->13;  a=1; b=109300; c=126300; d=2; e=5; f=1; g=10
sub g b         pc=13->14;  a=1; b=109300; c=126300; d=2; e=5; f=1; g=-109290
jnz g 2         pc=14->16;
sub e -1        pc=16->17;  a=1; b=109300; c=126300; d=2; e=6; f=1; g=-109290
set g e         pc=17->18;  a=1; b=109300; c=126300; d=2; e=6; f=1; g=6
sub g b         pc=18->19;  a=1; b=109300; c=126300; d=2; e=6; f=1; g=-109294
jnz g -8        pc=19->11;
set g d         pc=11->12;  a=1; b=109300; c=126300; d=2; e=6; f=1; g=2
mul g e         pc=12->13;  a=1; b=109300; c=126300; d=2; e=6; f=1; g=12
sub g b         pc=13->14;  a=1; b=109300; c=126300; d=2; e=6; f=1; g=-109288
...


prgm {
    a := 1
    h := 0
    b := 93
    c := b
    b = 100(b + 1000)
    c = b + 17000

    loop1 {
        f := 1
        d := 2

        loop2 {
            e := 2

            loop3 {
                g = (d * e) - b // d and e are never 1, meaning this is NEVER satisfied if b is prime
                if g == 0 {
                    f = 0
                }
                e += 1
                g = e - b
                if g == 0 {
                    break
                }
            }

            d += 1
            g = d - b

            if g == 0 {
                break
            }
        }

        // this can only happen if f is set to 0 in loop 3
        // meaning if b is prime h isn't incremented
        // thus h is counting how many times b is not a prime number
        // so i can calculate this by brute forcing up to sqrt(b) in code
        if f == 0 {
            h += 1
        }

        g = b - c
        if g == 0 {
            break
        }

        b += 17
    }
}