package main

import "core:os"
import "core:fmt"
import "core:strings"

vec_to_idx :: proc(vec: [2]int, size: int) -> int {
    return vec.y * size + vec.x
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

    squares := 0
    nw, ne, sw, se: [2]int
    for size in 1..<cols {
        // base nw aligned corner coords
        nw = {0, 0}
        ne = nw + {size, 0}
        sw = nw + {0, size}
        se = ne + {0, size}

        for y in 0..<rows-size {
            for x in 0..<cols-size {
                // indices
                nwi := vec_to_idx(nw + {x, y}, cols)
                nei := vec_to_idx(ne + {x, y}, cols)
                swi := vec_to_idx(sw + {x, y}, cols)
                sei := vec_to_idx(se + {x, y}, cols)

                if land[nwi] == land[nei] && land[swi] == land[sei] &&
                    land[nwi] == land[swi] && land[nwi] == '#' {
                    squares += 1
                }
            }
        }
    }

    fmt.println(squares)

    // todo later: for rotations for pt 2 use manhattan dist between corners rather than static offset
}