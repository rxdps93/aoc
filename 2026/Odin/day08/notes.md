# Day 8 Notes
No way to simulate 100,000,000,000,000+ iterations thus the password must will fall into one of two AOC tropes: password goes in a cycle or it can be calculated.

Did not find a cycle after printing out a few hundred iterations so it must be mathematical.

To write a function that can calculate the generated substring at a given index `i` it is necessary to identify all the inputs we could have to that function:
1. The seed (I'll use `abcde` here)
2. The iteration number, `i`, which begins at **1**
3. The length of the seed, in this case `5`
4. The letters themselves, which represents the only possible letters
5. The indices of each letter in the seed

It seems likely to me that the goal is to identify a way to connect an index back to an index in the seed. Meaning either substring index (e.g. `cb` in iteration 2 has `c` in index 0 which maps to index 2 in the seed) OR absolute index (e.g. `cb` from iteration 2 has it's `c` at absolute index 6 whch maps to index 2 in the seed).

I'm leaning towards seed index <--> absolute index because those are unique/deterministic values and because the substring isn't generated *just* from the seed, the starting index for generation will obviously be outside the seed when `i` goes beyond the length of the seed.

In order to do this, I want to look at the things that are unique to each iteration:
1. The iteration number, which also determines where generation starts and how long the generated substring is.
2. The final length of the total string, which is determined by the seed, the current iteration, and all the iterations before it. Likely can omit seed as that's constant across all iterations (though that's TBD) so length would be something like $\sum_{i=1}^{n} i$

Not sure if the reversal actually matters so I'll keep it in the back of my mind but set it aside for now. String length seems *very* important as it is directly tied to what I'm trying to work with here, which is absolute index in the string (either with or without seed, we'll see).

I will refer to the function I'm working out as `F(i, n)` where `i` is the iteration number and `n` is the absolute index I'm trying to map back to the seed. Thus `F(i, n) = m` where `m` is the index in the seed we need (as that gives us the letter present at n).

### Investigating String Length

Seed:   `abcde`

i=1:    `a`
len:    1/1

i=2:    `cb`
len:    2/3

i=3:    `edc`
len:    3/6

i=4:    `caed`
len:    4/10

i=5:    `ebcae`
len:    5/15

i=6:    `cdebca`
len:    6/21

i=7:    `accdebc`
len:    7/28

i=8:    `deaccdeb`
len:    8/36

i=9:    `bedeaccde`
len:    9/45

i=10:   `acbedeaccd`
len:    10/55

i=11:   `ceacbedeacc`
len:    11/66

Not necessarily related but something I notice as I type this out is it forms a triangle and the last letter of each substring forms the entire string as a whole: `abcdeacbedc` so on and so forth, which might be a product of the reversal. Don't know about the relevance but it's cool.

For length for the example given, $\sum_{i=1}^{11} i$ holds up. I'll need an actual formula:

Using iteration 10, there's a total string length (not counting seed) of 55. I need to turn 55 into 10 in a way that also turns, say 6 into 21.' Squaring it doesn't make sense, as 55<sup>2</sup> is just too large (3025). Multiplying the two together also doesn't seem feasible as 550 is quite large as well. Doubling 55 is better, 110, and that works nicely with 10, as 110/10 is 11, which is 10+1 (or i+1). Reversing this is (10(10+1))/2 or (i(i+1))/2. This also checks out for 6 as 21 * 2 is 42 which becomes 7, which is 6+1 so (6(6+1)/2) works out.

Googling the formula tells me this is a formula for "triangular numbers" which "calculates the sum of all positive integers from 1 up to i" and that checks out. Does this help? Well If I know I need a final length of 100000000000068 then I guess I can use this to figure out which iteration I'd hit that in:

100000000000068=(i(i+1))/2

200000000000136=i(i+1)

200000000000136=i<sup>2</sup>+i

oh boy is this going to be the quadratic formula?

0=i<sup>2</sup>+i-200000000000136

I am not doing the quadratic formula with 200 trillion let's go back to the 10/55 example.

55=(i(i+1))/2

110=i(i+1)

110=i<sup>2</sup>+i

0=i<sup>2</sup>+i-110

$$i = \frac{-b \pm \sqrt{b^2 - 4ac}}{2a}$$

a=1, b=1 c=-110

-b=-1

b<sup>2</sup>=1

4ac=4(-110)=-440

2a=2

thus

$$i = \frac{-1 \pm \sqrt{1 + 440}}{2}$$

$$i = \frac{-1 \pm \sqrt{441}}{2}$$

$$i = \frac{-1 \pm 21}{2}$$

i = 20 / 2 = 10 (correct)

i = -22 / 2 = -11 (invalid)

that proves it out guess i'll try it with the 100 trillion number:

a=1, b=1, c=-

-b=-1

b<sup>2</sup>=1

4ac=-800000000000544

2a=2

thus

$$i = \frac{-1 \pm \sqrt{1 + 800000000000544}}{2}$$

$$i = \frac{-1 \pm \sqrt{800000000000545}}{2}$$

that number is not a square number so I'll take the ceiling of the result to ensure the iteration I find can support the length I need: The square root was 28284271.2475 So I'll call it 28284272.

$$i = \frac{-1 \pm 28284272}{2}$$

i=28284271/2=14142135.5

i=this is a negative so ignore it

Again not a whole number so either the ceil or floor will be the answer, so I'll use both to see what I get in the triangle number formula i(i+1)/2

Doing it for 14142135 and 14142136.

14142135(14142136)/2=99,999,998,250,180

14142136(14142137)/2=100,000,012,392,316

This proves it, at iteration 14,142,136 the string becomes long enough to provide the password.

I don't know if I've become any closer though, as I now need to know what the letter at index 100,000,000,000,060 (for example) will be, which means I need to go from that to an index in the seed (0 through 4). Given the length of the seeds is different between the example and my puzzle input it's very likely the seed length is relevant (even if just for a modulo).

The password we need to get is `edebcaac` so I'll look at the mapping here

`abcde`

`01234`

| substring letter | password index  | absolute index     | seed index | index in substring |
| :--------------: | :-------------: | :------------:     | :--------: | :----------------: |
| e                | 0               | 100,000,000,000,059| 4          | 1,749,880          |
| d                | 1               | 100,000,000,000,060| 3          | 1,749,881          |
| e                | 2               | 100,000,000,000,061| 4          | 1,749,882          |
| b                | 3               | 100,000,000,000,062| 1          | 1,749,883          |
| c                | 4               | 100,000,000,000,063| 2          | 1,749,884          |
| a                | 5               | 100,000,000,000,064| 0          | 1,749,885          |
| a                | 6               | 100,000,000,000,065| 0          | 1,749,886          |
| c                | 7               | 100,000,000,000,066| 2          | 1,749,887          |

Perhaps, given I know the index and I know the iteration then I can work it out? The quadratic formula gives me the iteration that the total string becomes long enough to encompass the whole password.

Do I need to also look at where in the generated substring for index `i` the needed index is? Meaning for the substring generated in iteration 14,142,136, which substring index is absolute position 100,000,000,000,060? Maybe that is the key to working back to seed index.

The string generated by the previous iteration `14142135` is 99,999,998,250,180. The string the password is found in on iteration `14142136` is `100,000,012,392,316`. Our password starts on index `100,000,000,000,060` which is `12,392,256` back from the beginning. The generated substring length is `14,142,136` so the password starts on substring index `1,749,880`. I still don't know how to go from substring indices or absolute indices to the seed index. What particularly stumps me is the two `a`s in a row. Two different indices that are *right next to each other* somehow map back to the exact same seed index of `0` despite having the same inputs (other than their own respective indices, of course).

Maybe the goal needs to shift from mapping back to the seed index directly to just some previous/smaller index? If that were possible we could jump through the 14 million iterations quicker without generating the whole string. Something like "character at index a on iteration i jumps to index b on iteration i+1 and the nindex c on i+2". Or rather going backwards might be better "character at index 100000000000060 on iteration 14142136 was from index xyz on iteration 14142135". By taking the substring, un-reversing it, and "overlaying" it on the previous whole string perhaps that gets us the index? Recurse through that overlay process until we're back at the beginning?

Let's try it with Step 10 from the part 1 example.

The total string becomes abcdeacbedccaedebcaecdebcaaccdebcdeaccdebbedeaccdeacbedeaccd with that final character being the first character of the password. The string generated, of length 10, is `acbedeaccd` which comes from index 9 in the total string, though it's reversed, we know that the final character (the first of the password) is actually the first taken (index 9). The seed is of length 5 and we have 55 generated characters for a total length of 60. The final character (#60, index 59) came from index 9 in the original string. Since index 9 is larger than the seed length there must be another overlay - so when was index 9 added to the string? For that I just find out when at least 4 characters were added, which is step 3 (triangle number 6). On step 3 the string goes from 7 -> 11 characters. Index 9 is smack dab in the middle of the added strings. We know we took from index 2, and our character in question won't change in a reversal, so that means it came from index 4, which is in the seed and is correct.

This is it!

The solution must look like this at a high level.
1. Figure out the iteration each character of the password first appears in.
2. Figure out which index in the previous iteration that character came from.
3. Repeat until back in the seed.

For step 1 I know what the first index is (password start - 1) and the length so I know the indices I need. Use the quadratic equation to get iteration # for the index in question. Last index of the generated substring came from index `i` and we can find other password strings just with an offset. If that smaller index is not within the seed just repeat.

**Solved it!**