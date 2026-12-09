package main

import "core:os"
import "core:fmt"
import "core:strings"
import "core:strconv"
import "core:slice"

Vec2 :: [2]int

generate_bridges :: proc(components: []Vec2, bridge: ^[dynamic]int, open_port: int, bridges: ^[dynamic][]int, allocator := context.allocator) {
    extended := false
    for comp, i in components {
        if !slice.contains(bridge[:], i) {
            if comp[0] == open_port {
                extended = true
                append(bridge, i)
                generate_bridges(components, bridge, comp[1], bridges, allocator)
                pop(bridge)
            } else if comp[1] == open_port {
                extended = true
                append(bridge, i)
                generate_bridges(components, bridge, comp[0], bridges, allocator)
                pop(bridge)
            }
        }
    }

    if !extended {
        append(bridges, slice.clone(bridge[:], allocator))
    }
}

calculate_strength :: proc(components: []Vec2, bridge: []int) -> (strength: int) {
    for comp in bridge {
        strength += components[comp][0] + components[comp][1]
    }

    return
}

main :: proc() {
    input, read_err := os.read_entire_file("input.txt", context.temp_allocator)
    if read_err != nil do return

    lines := strings.split_lines(strings.trim_space(string(input)), context.temp_allocator)
    comps := make([]Vec2, len(lines), context.temp_allocator)

    for line, i in lines {
        ports := strings.split(line, "/", context.temp_allocator)
        comps[i][0], _ = strconv.parse_int(ports[0])
        comps[i][1], _ = strconv.parse_int(ports[1])
    }

    bridges := make([dynamic][]int, context.temp_allocator)
    bridge := make([dynamic]int, context.temp_allocator)
    generate_bridges(comps, &bridge, 0, &bridges, context.temp_allocator)

    max_str := min(int)
    for bridge in bridges {
        str := calculate_strength(comps, bridge)
        max_str = max(max_str, str)
    }

    fmt.println(max_str)

    slice.sort_by_with_data(bridges[:], proc(a, b: []int, data: rawptr) -> bool {
        comps := (^[]Vec2)(data)
        if len(a) == len(b) {
            sa := calculate_strength(comps^, a)
            sb := calculate_strength(comps^, b)
            return sa > sb
        }

        return len(a) > len(b)
    }, &comps)

    fmt.println(calculate_strength(comps, bridges[0]))
}