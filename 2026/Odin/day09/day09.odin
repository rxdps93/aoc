package main

import "core:os"
import "core:fmt"
import "core:strings"
import "core:math/bits"
import "core:slice"

Trace :: struct {
    sym: u8,
    bin: u8,
    time: int,
}

//           0b.#|-F7LJ
ob_bin :: u8(0b01000000)
dm_bin :: u8(0b00111111)
vt_bin :: u8(0b00100000)
hz_bin :: u8(0b00010000)
tl_bin :: u8(0b00001000)
tr_bin :: u8(0b00000100)
bl_bin :: u8(0b00000010)
br_bin :: u8(0b00000001)

Obstruction :: Trace { sym = '#', bin = ob_bin, time = 0  }
Damaged     :: Trace { sym = '.', bin = dm_bin, time = 0  }
Vertical    :: Trace { sym = '|', bin = vt_bin, time = 2  }
Horizontal  :: Trace { sym = '-', bin = hz_bin, time = 3  }
Top_Left    :: Trace { sym = 'F', bin = tl_bin, time = 5  }
Top_Right   :: Trace { sym = '7', bin = tr_bin, time = 7  }
Btm_Left    :: Trace { sym = 'L', bin = bl_bin, time = 11 }
Btm_Right   :: Trace { sym = 'J', bin = br_bin, time = 13 }

must_cx_up_to   :: []Trace { Vertical,   Top_Left,  Top_Right } // traces you MUST connect to from below
no_cx_up_to     :: []Trace { Horizontal, Btm_Left,  Btm_Right, Obstruction } // traces you CANNOT connect to from below

must_cx_dn_to   :: []Trace { Vertical,   Btm_Left,  Btm_Right } // traces you MUST connect to from above
no_cx_dn_to     :: []Trace { Horizontal, Top_Left,  Top_Right, Obstruction } // traces you CANNOT connect to from above

must_cx_lt_to   :: []Trace { Horizontal, Top_Left,  Btm_Left  } // traces you MUST connect to from the right
no_cx_lt_to     :: []Trace { Vertical,   Top_Right, Btm_Right, Obstruction } // traces you CANNOT connect to from the right

must_cx_rt_to   :: []Trace { Horizontal, Top_Right, Btm_Right } // traces you MUST connect to from the left
no_cx_rt_to     :: []Trace { Vertical,   Top_Left,  Btm_Left, Obstruction  } // traces you CANNOT connect to from the left

sym_to_trace :: proc(sym: u8) -> Trace {
    switch sym {
        case '#': return Obstruction
        case '|': return Vertical
        case '-': return Horizontal
        case 'F': return Top_Left
        case '7': return Top_Right
        case 'L': return Btm_Left
        case 'J': return Btm_Right
    }

    return Damaged
}

bit_to_trace :: proc(bit: u8) -> Trace {
        switch bit {
        case ob_bin: return Obstruction
        case vt_bin: return Vertical
        case hz_bin: return Horizontal
        case tl_bin: return Top_Left
        case tr_bin: return Top_Right
        case bl_bin: return Btm_Left
        case br_bin: return Btm_Right
    }

    return Damaged
}

check_edge_cx :: proc(up, dn, lt, rt: bool) -> Trace {
    chk := 0
    if up do chk += 1
    if dn do chk += 1
    if lt do chk += 1
    if rt do chk += 1
    if chk != 2 do return Damaged

    if up && dn do return Vertical      // |
    if up && rt do return Btm_Left      // L
    if up && lt do return Btm_Right     // J
    if dn && rt do return Top_Left      // F
    if dn && lt do return Top_Right     // 7
    if lt && rt do return Horizontal    // -

    return Damaged
}

calculate_print_time :: proc(pcb: []Trace, width, height: int) -> int {
    sum := 0
    for y in 0..<height {
        for x in 0..<width {
            sum += pcb[y * width + x].time * (1 + y + (1000 * x))
        }
    }

    return sum
}

parse_input :: proc(pcb: ^[]Trace, mat: ^[]u8, lines: []string, width, height: int) {
    for line, y in lines {
        for t, x in line {
            i := y * width + x
            pcb[i] = sym_to_trace(u8(t))
            mat[i] = pcb[i].bin
        }
    }
}

partial_fill_pcb :: proc(pcb: ^[]Trace, mat: ^[]u8, width, height: int) {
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
                if pcb[i] != Damaged do continue

                cx_up, cx_dn, cx_lt, cx_rt: bool

                // check the upper connection
                adj := up + {x, y}
                if adj.y < 0 || slice.contains(no_cx_up_to, pcb[adj.y * width + adj.x]) {
                    // there CANNOT be an upwards connection
                    mat[i] &= ~(must_cx_dn_to[0].bin | must_cx_dn_to[1].bin | must_cx_dn_to[2].bin)
                } else {
                    // there MUST be an upwards connection
                    cx_up = slice.contains(must_cx_up_to, pcb[adj.y * width + adj.x])
                }
                
                // check the lower connection
                adj = dn + {x, y}
                if adj.y >= height || slice.contains(no_cx_dn_to, pcb[adj.y * width + adj.x]) {
                    // there CANNOT be a downwards connection
                    mat[i] &= ~(must_cx_up_to[0].bin | must_cx_up_to[1].bin | must_cx_up_to[2].bin)
                } else {
                    // there MUST be a downwards connection
                    cx_dn = slice.contains(must_cx_dn_to, pcb[adj.y * width + adj.x])
                }

                // check the left connection
                adj = lt + {x, y}
                if adj.x < 0 || slice.contains(no_cx_lt_to, pcb[adj.y * width + adj.x]) {
                    // there CANNOT be a leftwards connection
                    mat[i] &= ~(must_cx_rt_to[0].bin | must_cx_rt_to[1].bin | must_cx_rt_to[2].bin)
                } else {
                    // there MUST be a leftwards connection
                    cx_lt = slice.contains(must_cx_lt_to, pcb[adj.y * width + adj.x])
                }

                // check the right connection
                adj = rt + {x, y}
                if adj.x >= width || slice.contains(no_cx_rt_to, pcb[adj.y * width + adj.x]) {
                    mat[i] &= ~(must_cx_lt_to[0].bin | must_cx_lt_to[1].bin | must_cx_lt_to[2].bin)
                } else {
                    cx_rt = slice.contains(must_cx_rt_to, pcb[adj.y * width + adj.x])
                }

                if bits.count_ones(mat[i]) == 1 {
                    pcb[i] = bit_to_trace(mat[i])
                    changed = true
                } else {
                    pcb[i] = check_edge_cx(cx_up, cx_dn, cx_lt, cx_rt)
                    if pcb[i] != Damaged do changed = true
                }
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
    input, read_err := os.read_entire_file("input.txt", context.temp_allocator)
    if read_err != nil do return

    lines := strings.split_lines(strings.trim_space(string(input)), context.temp_allocator)

    width := len(lines[0])
    height := len(lines)
    pcb := make([]Trace, width * height, context.temp_allocator)
    mat := make([]u8, width * height, context.temp_allocator)
    parse_input(&pcb, &mat, lines, width, height)
    partial_fill_pcb(&pcb, &mat, width, height)

    // for y in 0..<height {
    //     for x in 0..<width {
    //         fmt.printf("%c", pcb[y * width + x].sym)
    //     }
    //     fmt.println()
    // }

    fmt.println(calculate_print_time(pcb, width, height))
}