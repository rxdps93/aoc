package main

import "core:os"
import "core:fmt"
import "core:strings"
import "core:strconv"
import "core:slice"

main :: proc() {
    input, read_err := os.read_entire_file("input.txt", context.temp_allocator)
    if read_err != nil do return

    lines := strings.split_lines(strings.trim_space(string(input)), context.temp_allocator)
    frequencies := make(map[int]int, context.temp_allocator)

    for line in lines {
        val, _ := strconv.parse_int(line)
        frequencies[val] += 1
    }

    entries, _ := slice.map_entries(frequencies, context.temp_allocator)
    slice.sort_by(entries, proc(a, b: slice.Map_Entry(int, int)) -> bool {
        return a.value > b.value
    })

    result := 1
    for i in 0..<3 do result *= entries[i].key

    fmt.println(result)

    result = 1
    for i := len(entries) - 1; i >= len(entries) - 3; i -= 1 do result *= entries[i].key

    fmt.println(result)
}