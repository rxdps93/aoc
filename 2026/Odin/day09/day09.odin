package main

import "core:os"
import "core:fmt"
import "core:strings"
import "core:math/bits"
import "core:slice"

up_cx :: []u8 { '|', 'F', '7', '.' } // traces you could connect up to from below
dn_cx :: []u8 { '|', 'L', 'J', '.' } // traces you could connect down to from above
lt_cx :: []u8 { '-', 'F', 'L', '.' } // traces you could connect to from the right
rt_cx :: []u8 { '-', '7', 'J', '.' } // traces you could connect to from the left

//           0b.#|-F7LJ
ob_bin :: u8(0b01000000) // #
dm_bin :: u8(0b00111111) // .
vt_bin :: u8(0b00100000) // |
hz_bin :: u8(0b00010000) // -
tl_bin :: u8(0b00001000) // F
tr_bin :: u8(0b00000100) // 7
bl_bin :: u8(0b00000010) // L
br_bin :: u8(0b00000001) // J

// Obstruction  #   0ms
// Damaged      .   0ms
// Vertical     |   2ms
// Horizontal   -   3ms
// Top Left     F   5ms
// Top Right    7   7ms
// Bottom Left  L  11ms
// Bottom Right J  13ms
sym_to_print_time :: proc(symbol: u8) -> int {
    switch symbol {
        case '|': return 2
        case '-': return 3
        case 'F': return 5
        case '7': return 7
        case 'L': return 11
        case 'J': return 13
    }

    return 0
}

bit_to_symbol :: proc(bits: u8) -> u8 {
    switch bits {
        case ob_bin: return '#'
        case vt_bin: return '|'
        case hz_bin: return '-'
        case tl_bin: return 'F'
        case tr_bin: return '7'
        case bl_bin: return 'L'
        case br_bin: return 'J'
        case: return '.'
    }
}

calculate_print_time :: proc(pcb: []u8, width, height: int) -> int {
    sum := 0
    for y in 0..<height {
        for x in 0..<width {
            sum += sym_to_print_time(pcb[y * width + x]) * (1 + y + (1000 * x))
        }
    }

    return sum
}

parse_input :: proc(pcb: ^[]u8, mat: ^[]u8, lines: []string, width, height: int) {
    for line, y in lines {
        for t, x in line {
            i := y * width + x
            pcb[i] = u8(t)

            switch t {
                case '#': mat[i] = ob_bin
                case '.': mat[i] = dm_bin
                case '|': mat[i] = vt_bin
                case '-': mat[i] = hz_bin
                case 'F': mat[i] = tl_bin
                case '7': mat[i] = tr_bin
                case 'L': mat[i] = bl_bin
                case 'J': mat[i] = br_bin
            }
        }
    }
}

// create possiblity matrix for each trace
// each . can be any type of trace to start
// this will get narrowed down as time goes on
// when 1 possibliity remains it is set in the pcb
// possibility will be a u8 with each bit being a
// 0    0   0   0   0   0   0   0
// n/a  ob  vt  hz  tl  tr  bl  br
// 2 bits are not needed but 1 will represent obstruction
// since it can appear on the pcb. >1 1 means damaged
// so a trace starts as 00111111 unless already set in pcb
// then it would only have a single 1   
main :: proc() {
    input, read_err := os.read_entire_file("test.txt", context.temp_allocator)
    if read_err != nil do return

    lines := strings.split_lines(strings.trim_space(string(input)), context.temp_allocator)

    width := len(lines[0])
    height := len(lines)
    pcb := make([]u8, width * height, context.temp_allocator)
    mat := make([]u8, width * height, context.temp_allocator)
    parse_input(&pcb, &mat, lines, width, height)

    up := [2]int {  0, -1 }
    dn := [2]int {  0, +1 }
    lt := [2]int { -1,  0 }
    rt := [2]int { +1,  0 }
    changed := true
    for changed {
        changed = false
        for y in 0..<height {
            for x in 0..<width {
                i := y * width + x
                if pcb[i] != '.' do continue

                // todo: account for forced connections. currently only handling impossible ones.

                // check the upper connection
                adj := up + {x, y}
                tmp: u8
                if adj.y < 0 || !slice.contains(up_cx, pcb[adj.y * width + adj.x]) {
                    // rule out outgoing upwards connection
                    tmp = mat[i]
                    mat[i] &= ~(vt_bin | bl_bin | br_bin)
                    changed = mat[i] != tmp
                }

                // check the lower connection
                adj = dn + {x, y}
                if adj.y >= height || !slice.contains(dn_cx, pcb[adj.y * width + adj.x]) {
                    // rule out outgoing downwards connection
                    tmp = mat[i]
                    mat[i] &= ~(vt_bin | tl_bin | tr_bin)
                    changed = mat[i] != tmp
                }

                // check the left connection
                adj = lt + {x, y}
                if adj.x < 0 || !slice.contains(lt_cx, pcb[adj.y * width + adj.x]) {
                    // rule out outgoing leftwards connection
                    tmp = mat[i]
                    mat[i] &= ~(hz_bin | tr_bin | br_bin )
                    changed = mat[i] != tmp
                }

                // check the right connection
                adj = rt + {x, y}
                if adj.x >= width || !slice.contains(rt_cx, pcb[adj.y * width + adj.x]) {
                    // rule out outgoing rightwards connection
                    tmp = mat[i]
                    mat[i] &= ~(hz_bin | tl_bin | bl_bin )
                    changed = mat[i] != tmp
                }

                if bits.count_ones(mat[i]) == 1 {
                    pcb[i] = bit_to_symbol(mat[i])
                    changed = true
                }
            }
        }
    }

    for y in 0..<height {
        for x in 0..<width {
            fmt.printf("%c", pcb[y * width + x])
        }
        fmt.println()
    }
}