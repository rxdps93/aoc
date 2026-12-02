package main

import "core:fmt"
import "core:os"
import "core:strings"
import "core:slice"

get_dist :: proc(mapping: map[u8]int, from, to: u8) -> (dist: int) {
    dist = mapping[to] - mapping[from]
    if dist <= 0 do dist += 6
    return
}

get_path_dist :: proc(mapping: map[u8]int, path: []u8) -> (dist: int) {
    on: u8 = 'r'
    for step in path {
        dist += get_dist(mapping, on, step)
        on = step
    }

    return
}

main :: proc() {
    input, read_err := os.read_entire_file("input.txt", context.temp_allocator)
    if read_err != nil do return
    path := transmute([]u8)strings.trim_space(string(input))

    mapping := make(map[u8]int, context.temp_allocator)
    mapping['r'] = 0
    mapping['o'] = 1
    mapping['y'] = 2
    mapping['g'] = 3
    mapping['b'] = 4
    mapping['v'] = 5

    fmt.println(get_path_dist(mapping, path))

    slice.sort_by_with_data(path, proc(a, b: u8, user_data: rawptr) -> bool {
        mapping := (^map[u8]int)(user_data)^
        return abs(mapping[a] - 6) % 6 < abs(mapping[b] - 6) % 6
    }, &mapping)

    fmt.println(get_path_dist(mapping, path))
}