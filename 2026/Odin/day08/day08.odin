package main

import "core:os"
import "core:fmt"
import "core:strings"
import "core:strconv"
import "core:math"

expand_password :: proc(seed: string, start, len: int) -> string {
    buf := strings.builder_make(context.temp_allocator)
    strings.write_string(&buf, seed)

    iter := 1
    for strings.builder_len(buf) < start + len {
        str := strings.to_string(buf)
        strings.write_string(&buf, strings.reverse(str[iter - 1: (iter - 1) + iter], context.temp_allocator))
        iter += 1
    }

    return strings.to_string(buf)
}

total_length_in_iteration :: proc(i: int, seed: string) -> int {
    return len(seed) + ((i*(i+1))/2)
}

calculate_iteration :: proc(length: int, seed: string) -> int {
    return int(math.ceil((-1 + math.ceil(math.sqrt(1 + (8*f64(length - len(seed)))))) / 2))
}

main :: proc() {
    input, read_err := os.read_entire_file("input.txt", context.temp_allocator)
    if read_err != nil do return

    lines := strings.split_lines(strings.trim_space(string(input)), context.temp_allocator)
    seed := lines[0][6:]
    start, _ := strconv.parse_int(lines[1][16:])
    length, _ := strconv.parse_int(lines[2][17:])

    fmt.println(expand_password(seed, start, length)[(start - 1):(start + length - 1)])

    offset := 100_000_000_000_000
    pass := make([]u8, length, context.temp_allocator)
    i := 0
    for pass_pos in (start+offset)..<(start+offset+length) {
        // figure out the iteration pass_pos is in
        // this also represents the number of characters added
        // and it also represents which index the generation started from
        // figure out how far from total length pass_pos is. that tells me
        // how far from the immediate source position we are.
        // this + iter is the position our password must come from
        // repeat until back in seed
        pos := pass_pos
        for pos > len(seed) {
            iter := calculate_iteration(pos, seed)
            total := total_length_in_iteration(iter, seed)
            diff := total - pos
            pos = diff + iter
        }
        pass[i] = seed[pos - 1]
        i += 1
    }

    fmt.println(string(pass))
}