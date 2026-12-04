package main

import "core:os"
import "core:fmt"
import "core:strings"

vec_to_idx :: proc(vec: [2]int, size: int) -> int {
    return vec.y * size + vec.x
}

find_grid_aligned_squares :: proc(land: []u8, grid_size: int) -> (squares: int) {
    nw, ne, sw, se: [2]int
    for size in 1..<grid_size {
        // base nw aligned corner coords
        nw = {0, 0}
        ne = nw + {size, 0}
        sw = nw + {0, size}
        se = ne + {0, size}

        for y in 0..<grid_size-size {
            for x in 0..<grid_size-size {
                // indices
                nwi := vec_to_idx(nw + {x, y}, grid_size)
                nei := vec_to_idx(ne + {x, y}, grid_size)
                swi := vec_to_idx(sw + {x, y}, grid_size)
                sei := vec_to_idx(se + {x, y}, grid_size)

                if land[nwi] == land[nei] && land[swi] == land[sei] &&
                    land[nwi] == land[swi] && land[nwi] == '#' {
                    squares += 1
                }
            }
        }
    }

    return
}

generate_square_orientations :: proc(grid_size, square_size: int, allocator := context.allocator) -> [dynamic][4][2]int {
    dist := square_size - 1

    start_dx := 1
    end_dx := dist

    corners := make([dynamic][4][2]int, allocator)

    for dx := end_dx; dx >= start_dx; dx -= 1 {
        dy := dist - dx

        for y0 in 0..<grid_size - dist {
            for x0 in dy..<grid_size - dx {
                append(&corners, {
                    {x0, y0},
                    {x0 + dx, y0 + dy},
                    {x0 + dx - dy, y0 + dy + dx},
                    {x0 - dy, y0 + dx},
                })
            }
        }
    }

    return corners
}

find_all_squares :: proc(land: []u8, grid_size: int) -> (squares: int) {
    for size in 2..=grid_size {
        corner_sets := generate_square_orientations(grid_size, size, context.temp_allocator)
        for set in corner_sets {
            nwi := vec_to_idx(set[0], grid_size)
            nei := vec_to_idx(set[1], grid_size)
            swi := vec_to_idx(set[2], grid_size)
            sei := vec_to_idx(set[3], grid_size)

            if land[nwi] == land[nei] && land[swi] == land[sei] &&
                land[nwi] == land[swi] && land[nwi] == '#' {
                squares += 1
            } 
        }
    }

    return
}

main :: proc() {
    input, read_err := os.read_entire_file("input.txt", context.temp_allocator)
    if read_err != nil do return

    lines := strings.split_lines(strings.trim_space(string(input)), context.temp_allocator)
    rows := len(lines)
    cols := len(lines[0])
    assert(rows == cols)
    land := make([]u8, rows * cols, context.temp_allocator)
    for line, i in lines do copy(land[i * cols:], line)

    fmt.println(find_grid_aligned_squares(land, rows))
    fmt.println(find_all_squares(land, rows))
}