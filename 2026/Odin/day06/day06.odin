package main

import "core:fmt"
import "core:os"
import "core:strings"
import "core:strconv"
import "core:slice"
import "core:math"

Vec2 :: [2]int

anchors :: [3]Vec2{{47, 30}, {29, 59}, {56, 35}}

is_corner :: proc(pos: Vec2, n: int) -> bool {
    return pos == {0,0} || pos == {0, n - 1} || pos == {n - 1, 0} || pos == {n - 1, n - 1}
}

is_edge :: proc(pos: Vec2, n: int) -> bool {
    return !is_corner(pos, n) && (
        pos.x == 0 ||
        pos.x == n - 1 ||
        pos.y == 0 || 
        pos.y == n - 1
    )
}

pos_to_idx :: proc(pos: Vec2, n: int) -> int {
    return pos.y * n + pos.x
}

map_connections :: proc(connections: ^map[int][dynamic]int, lines: []string, allocator := context.allocator) {
    for line in lines {
        parts, _ := strings.split(line, "-", context.temp_allocator)
        adjacent, _ := strings.split(parts[1], ",", context.temp_allocator)

        id, _ := strconv.parse_int(parts[0])
        if !(id in connections) {
            connections[id] = make([dynamic]int, allocator)
        }

        for adj in adjacent {
            adj_id, _ := strconv.parse_int(adj)
            append(&connections[id], adj_id)

            if !(adj_id in connections) {
                connections[adj_id] = make([dynamic]int, allocator)
            }

            if !slice.contains(connections[adj_id][:], id) {
                append(&connections[adj_id], id)
            }
        }
    }
}

populate_corner :: proc(adjacent: []int, grid: ^[]int, n: int, pos: Vec2) {
    adj_x, adj_y: Vec2
    switch pos {
        case {0, 0}: // top left
            adj_x = {1, 0}
            adj_y = {0, 1}
        case {0, n - 1}: // bottom left
            adj_x = {1, n - 1}
            adj_y = {0, n - 2}
        case {n - 1, 0}: // top right
            adj_x = {n - 2, 0}
            adj_y = {n - 1, 1}
        case {n - 1, n - 1}: // bottom right
            adj_x = {n - 2, n - 1}
            adj_y = {n - 1, n - 2}
    }

    xi := pos_to_idx(adj_x, n)
    yi := pos_to_idx(adj_y, n)

    x_open := grid[xi] == -1
    y_open := grid[yi] == -1
    if !x_open && !y_open do return

    for adj in adjacent {
        if adj != grid[xi] && adj != grid[yi] {
            if x_open {
                // add it at adj_x
                grid[xi] = adj
                x_open = false
            } else {
                // add it to adj_y
                grid[yi] = adj
                y_open = false
            }
        }
    }
}

populate_edge :: proc(adjacent: map[int][]int, grid: ^[]int, id, n: int, pos: Vec2) {
    outer: [2]Vec2 // 0 = left or top, 1 = right or btm
    inner: Vec2

    above := Vec2{  0, -1 }
    below := Vec2{  0,  1 }
    right := Vec2{  1,  0 }
    left  := Vec2{ -1,  0 }
    if pos.y == 0 {
        // top edge
        outer[0] = pos + left   // left of current
        outer[1] = pos + right  // right of current
        inner = pos + below     // below current
    } else if pos.y == n - 1 {
        // btm edge
        outer[0] = pos + left   // left of current
        outer[1] = pos + right  // right of current
        inner = pos + above     // below current
    } else if pos.x == 0 {
        // left edge
        outer[0] = pos + above  // above current
        outer[1] = pos + below  // below current
        inner = pos + right     // right of current
    } else if pos.x == n - 1 {
        // right edge
        outer[0] = pos + above  // above current
        outer[1] = pos + below  // below current
        inner = pos + left     // left of current
    }

    oai := pos_to_idx(outer[0], n)
    obi := pos_to_idx(outer[1], n)
    ini := pos_to_idx(inner, n)

    out_a_open := grid[oai] == -1
    out_b_open := grid[obi] == -1
    inner_open := grid[ini] == -1 // may not be needed
    if !out_a_open && !out_b_open && !inner_open do return

    for adj in adjacent[id] {
        if adj == grid[oai] || adj == grid[obi] || adj == grid[ini] do continue
        if len(adjacent[adj]) == 4 {
            grid[ini] = adj
            inner_open = false
        } else if len(adjacent[adj]) == 2 {
            // if adj is a corner then find an outer that is an open corner
            if is_corner(outer[0], n) && out_a_open {
                grid[oai] = adj
                out_a_open = false
            } else {
                grid[obi] = adj
                out_b_open = false
            }
        } else {
            // if adj is an edge then find an outer that is an open edge
            if !is_corner(outer[0], n) && out_a_open {
                grid[oai] = adj
                out_a_open = false
            } else {
                grid[obi] = adj
                out_b_open = false
            }
        }
    }
}

populate_inner :: proc(adjacent: map[int][]int, grid: ^[]int, id, n: int, pos: Vec2) {
    above   := pos + { 0, -1 }
    below   := pos + { 0,  1 }
    left    := pos + {-1,  0 }
    right   := pos + { 1,  0 }

    ai := pos_to_idx(above, n)
    bi := pos_to_idx(below, n)
    li := pos_to_idx(left, n)
    ri := pos_to_idx(right, n)

    a_open := grid[ai] == -1
    b_open := grid[bi] == -1
    l_open := grid[li] == -1
    r_open := grid[ri] == -1

    if !a_open && !b_open && !l_open && !r_open do return

    for adj in adjacent[id] {
        if adj == grid[ai] || adj == grid[bi] || adj == grid[li] || adj == grid[ri] {
            continue
        }

        if len(adjacent[adj]) == 3 {
            // connected to edge
            if is_edge(above, n) && a_open {
                grid[ai] = adj
                a_open = false
            } else if is_edge(below, n) && b_open {
                grid[bi] = adj
                b_open = false
            } else if is_edge(left, n) && l_open {
                grid[li] = adj
                l_open = false
            } else if is_edge(right, n) && r_open {
                grid[ri] = adj
                r_open = false
            }
        } else {
            // connected to inner
            if !is_edge(above, n) && a_open {
                grid[ai] = adj
                a_open = false
            } else if !is_edge(below, n) && b_open {
                grid[bi] = adj
                b_open = false
            } else if !is_edge(left, n) && l_open {
                grid[li] = adj
                l_open = false
            } else if !is_edge(right, n) && r_open {
                grid[ri] = adj
                r_open = false
            }
        }
    }
}

create_grid :: proc(connections: map[int][dynamic]int, grid: ^[]int, n: int) {
    adjacent := make(map[int][]int, context.temp_allocator)
    for k, v in connections do adjacent[k] = slice.clone(v[:], context.temp_allocator)

    current: int
    for k, v in adjacent {
        if len(v) == 2 {
            current = k
            break
        }
    }

    for y in 0..<n {
        for x in 0..<n {
            if grid[y * n + x] == -1 {
                grid[y * n + x] = current
            } else {
                current = grid[y * n + x]
            }

            switch len(adjacent[current]) {
                case 2: populate_corner(adjacent[current], grid, n, {x, y})
                case 3: populate_edge(adjacent, grid, current, n, {x, y})
                case 4: populate_inner(adjacent, grid, current, n, {x, y})
            }
        }
    }
}

rotate :: proc(grid: ^[]int, n: int) {
    for y in 0..<(n / 2) {
        for x in y..<(n - 1 - y) {
            tmp := grid[pos_to_idx({y, x}, n)]
            grid[pos_to_idx({y, x}, n)] = grid[pos_to_idx({n - 1 - x, y}, n)]
            grid[pos_to_idx({n - 1 - x, y}, n)] = grid[pos_to_idx({n - 1 - y, n - 1 - x}, n)]
            grid[pos_to_idx({n - 1 - y, n - 1 - x}, n)] = grid[pos_to_idx({x, n - 1 - y}, n)]
            grid[pos_to_idx({x, n - 1 - y}, n)] = tmp
        }
    }
}

flip :: proc(grid: ^[]int, n: int) {
    for y in 0..<n {
        for x in 0..<(n / 2) {
            grid[pos_to_idx({y, x}, n)], grid[pos_to_idx({y, n - 1 - x}, n)] =
                grid[pos_to_idx({y, n - 1 - x}, n)], grid[pos_to_idx({y, x}, n)]
        }
    }
}

is_proper_orientation :: proc(grid: []int, n: int) -> bool {
    anchor_offsets := [2]Vec2{anchors[1] - anchors[0], anchors[2] - anchors[0]}

    real_pos: [3]Vec2
    real_offsets: [2]Vec2
    for y in 0..<n {
        for x in 0..<n {
            switch grid[pos_to_idx({x, y}, n)] {
                case 1: real_pos[0] = {x, y}
                case 2: real_pos[1] = {x, y}
                case 3: real_pos[2] = {x, y}
            }
        }
    }

    real_offsets = {real_pos[1] - real_pos[0], real_pos[2] - real_pos[0]}

    return real_offsets == anchor_offsets
}

transform_grid :: proc(grid: ^[]int, n: int) -> bool {
    if is_proper_orientation(grid^, n) do return true

    for _ in 0..<3 {
        rotate(grid, n)
        if is_proper_orientation(grid^, n) do return true
    }

    flip(grid, n)
    if is_proper_orientation(grid^, n) do return true

    for _ in 0..<3 {
        rotate(grid, n)
        if is_proper_orientation(grid^, n) do return true
    }

    return false
}

main :: proc() {
    input, read_err := os.read_entire_file("input.txt", context.temp_allocator)
    if read_err != nil do return

    lines := strings.split_lines(strings.trim_space(string(input)), context.temp_allocator)
    connections := make(map[int][dynamic]int, context.allocator)

    defer {
        for _, v in connections do delete(v)
        delete(connections)
    }

    map_connections(&connections, lines, context.allocator)

    grid_len := int(math.sqrt(f64(len(connections))))
    ctr_pt := grid_len / 2
    grid := make([]int, len(connections), context.temp_allocator)
    slice.fill(grid, -1)

    create_grid(connections, &grid, grid_len)

    fmt.println(grid[ctr_pt * grid_len + ctr_pt])

    found := transform_grid(&grid, grid_len)
    assert(found)

    ans_pos, one_pos: Vec2
    for y in 0..<grid_len {
        for x in 0..<grid_len {
            if grid[pos_to_idx({x, y}, grid_len)] == 2026 {
                ans_pos = {x, y}
            }

            if grid[pos_to_idx({x, y}, grid_len)] == 1 {
                one_pos = {x, y}
            }
        }
    }

    offset := anchors[0] - one_pos
    ans_pos += offset
    fmt.printf("%d,%d\n", ans_pos.x, ans_pos.y)
}