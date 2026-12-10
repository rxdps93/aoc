package main

import "core:os"
import "core:fmt"
import "core:strings"
import "core:strconv"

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

main :: proc() {
    input, read_err := os.read_entire_file("input.txt", context.temp_allocator)
    if read_err != nil do return

    lines := strings.split_lines(strings.trim_space(string(input)), context.temp_allocator)
    seed := lines[0][6:]
    start, _ := strconv.parse_int(lines[1][16:])
    length, _ := strconv.parse_int(lines[2][17:])

    fmt.println(expand_password(seed, start, length)[(start - 1):(start + length - 1)])
}