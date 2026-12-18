package main

import "core:os"
import "core:fmt"
import "core:strings"
import "core:math/bits"
import "core:slice"

Vec2 :: [2]int

Trace :: struct {
    sym: u8,
    bin: u8,
    time: int,
}

Circuit_State :: enum {
    Invalid,    // circuit breaks constraints; branch is dead
    Open,       // circuit is not closed; branch still valid
    Closed,     // circuit is closed, used step count for validity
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

up_vec :: Vec2 {  0, -1 }
dn_vec :: Vec2 {  0, +1 }
lt_vec :: Vec2 { -1,  0 }
rt_vec :: Vec2 { +1,  0 }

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

calculate_print_time :: proc(pcb: []Trace, width, height: int) -> int {
    sum := 0
    for y in 0..<height {
        for x in 0..<width {
            sum += pcb[y * width + x].time * (1 + y + (1000 * x))
        }
    }

    return sum
}

parse_input :: proc(pcb: ^[]Trace, mat: ^[]u8, lines: []string, width, height: int) -> (obs_count: int) {
    for line, y in lines {
        for t, x in line {
            i := y * width + x
            pcb[i] = sym_to_trace(u8(t))
            if pcb[i] == Obstruction do obs_count += 1
            mat[i] = pcb[i].bin
        }
    }

    return
}

possible_traces :: proc(pos: Vec2, mat: []u8, width: int) -> []Trace {
    traces := make([dynamic]Trace, context.temp_allocator)

    arr := [6]Trace {
        Btm_Right,
        Btm_Left,
        Top_Right,
        Top_Left,
        Horizontal,
        Vertical,
    }

    bin := mat[pos.y * width + pos.x]

    // 0b76543210
    // 0b.#|-F7LJ
    for i in 0..<u8(6) {
        if (bin & (1 << i)) != 0 {
            append(&traces, arr[i])
        }
    }

    return traces[:]
}

partial_fill_pcb :: proc(pcb: ^[]Trace, mat: ^[]u8, width, height: int) -> bool {
    changed := true
    for changed {
        changed = false
        for y in 0..<height {
            for x in 0..<width {
                i := y * width + x
                if pcb[i] != Damaged do continue
                if mat[i] == 0b00000000 do return false

                // check the upper connection
                adj := up_vec + {x, y}
                if adj.y < 0 || slice.contains(no_cx_up_to, pcb[adj.y * width + adj.x]) {
                    // there CANNOT be an upwards connection
                    mat[i] &= ~(vt_bin | bl_bin | br_bin)
                } else if slice.contains(must_cx_up_to, pcb[adj.y * width + adj.x]) {
                    // there MUST be an upwards connection
                    mat[i] &= ~(hz_bin | tl_bin | tr_bin )
                }
                
                // check the lower connection
                adj = dn_vec + {x, y}
                if adj.y >= height || slice.contains(no_cx_dn_to, pcb[adj.y * width + adj.x]) {
                    // there CANNOT be a downwards connection
                    mat[i] &= ~(vt_bin | tl_bin | tr_bin)
                } else if slice.contains(must_cx_dn_to, pcb[adj.y * width + adj.x]) {
                    // there MUST be a downwards connection
                    mat[i] &= ~(hz_bin | bl_bin | br_bin)
                }

                // check the left connection
                adj = lt_vec + {x, y}
                if adj.x < 0 || slice.contains(no_cx_lt_to, pcb[adj.y * width + adj.x]) {
                    // there CANNOT be a leftwards connection
                    mat[i] &= ~(hz_bin | tr_bin | br_bin)
                } else if slice.contains(must_cx_lt_to, pcb[adj.y * width + adj.x]) {
                    // there MUST be a leftwards connection
                    mat[i] &= ~(vt_bin | tl_bin | bl_bin)
                }

                // check the right connection
                adj = rt_vec + {x, y}
                if adj.x >= width || slice.contains(no_cx_rt_to, pcb[adj.y * width + adj.x]) {
                    mat[i] &= ~(hz_bin | tl_bin | bl_bin)
                } else if slice.contains(must_cx_rt_to, pcb[adj.y * width + adj.x]) {
                    // there MUST be a rightwards connection
                    mat[i] &= ~(vt_bin | tr_bin | br_bin)
                }

                if bits.count_ones(mat[i]) == 1 {
                    pcb[i] = bit_to_trace(mat[i])
                    changed = true
                }
            }
        }
    }

    return true
}

get_neighbors :: proc(pcb: []Trace, width, height: int, curr: Vec2) -> (a, b: Vec2, ok: bool) {
    up := curr + up_vec
    dn := curr + dn_vec
    lt := curr + lt_vec
    rt := curr + rt_vec

    switch pcb[curr.y * width + curr.x] {
        case Vertical: return up, dn, true
        case Horizontal: return rt, lt, true
        case Top_Left: return rt, dn, true
        case Top_Right: return dn, lt, true
        case Btm_Left: return up, rt, true
        case Btm_Right: return up, lt, true
        case: return {-1, -1}, {-1, -1}, false
    }
}

verify_pcb :: proc(pcb: []Trace, width, height: int, start: Vec2) -> (result: Circuit_State, steps: int) {

    // start at any valid trace. do this once outside verify_pcb eventually
    // start := Vec2 { -1, -1 }
    // for y in 0..<height {
    //     for x in 0..<width {
    //         if pcb[y * width + x] != Obstruction && pcb[y * width + x] != Damaged && start == { -1, -1 } {
    //             start = {x, y}
    //         }
    //     }
    // }

    // if start == {-1, -1} do return false
    if pcb[start.y * width + start.x] == Obstruction || pcb[start.y * width + start.x] == Damaged {
        return .Invalid, steps
    }

    curr := Vec2{-1, -1}
    next := start
    prev := Vec2{-1, -1}
    a, b: Vec2
    ok: bool
    for {
        prev = curr
        curr = next
        
        if curr.x < 0 || curr.x >= width || curr.y < 0 || curr.y >= height do return .Invalid, steps
        if pcb[curr.y * width + curr.x] == Obstruction do return .Invalid, steps
        if pcb[curr.y * width + curr.x] == Damaged do return .Open, steps
        a, b, ok = get_neighbors(pcb, width, height, curr)

        if steps > 0 {
            if a != prev && b != prev do return .Invalid, steps
            if curr == start do break
        }

        if !ok do return .Invalid, steps

        if steps == 0 {
            next = a
        } else {
            if prev == a {
                next = b
            } else if prev == b {
                next = a
            } else {
                return .Invalid, steps
            }
        }

        steps += 1
    }

    // return steps + obs == len(pcb)
    return .Closed, steps
}

print_pcb :: proc(pcb: []Trace, width, height: int) {
    fmt.println()
    for y in 0..<height {
        for x in 0..<width {
            fmt.printf("%c", pcb[y * width + x].sym)
        }
        fmt.println()
    }
    fmt.println()
}

print_mat :: proc(mat: []u8, width, height: int) {
    fmt.println()
    for y in 0..<height {
        for x in 0..<width {
            fmt.printf("%d", bits.count_ones(mat[y * width + x]))
        }
        fmt.println()
    }
    fmt.println()
}

complete_fill_pcb :: proc(pcb: ^[]Trace, mat: ^[]u8, width, height, obs: int) {

    // to be used as a stack with append / pop
    state := slice.clone_to_dynamic(mat[:], context.temp_allocator)

    valid_pcb := false
    for !valid_pcb {
        min_pos: Vec2
        min_ones := max(u8)
        for i in 0..<len(mat) {
            ones := bits.count_ones(mat[i])
            if ones < min_ones && ones > 1 {
                min_ones = ones
                min_pos = {i % width, i / width}
            }
        }

        options := possible_traces(min_pos, mat^, width)
    }
}

// the master plan:
// > update part 1 partial fill loop to report a bad deduction (e.g. 0b00000000)
//   in order to better prune dead-ends
// > update verify_pcb as i go to be more useful for quickly handling dead-ends:
//   it needs to differentiate between why it failed verification e.g. invalid
//   vs open circuit vs closed but incomplete circuit (wrong step count)
// > write proc to do some guesswork and essentially dfs the solution
// > loop until pcb passes verification
// > find the first tile with 2 possibilities left and start on that one
// > make copies of mat and modify selected tile accordingly in each copy
// > push them to stack
// > pop from the stack, run the part 1 solver on this guess
// > if the solver finds a dead-end abandon this guess
// > if it finishes without error run verify_pcb and act based on result:
//   if INVALID or CLOSED with incorrect step count treat as dead end and abandon
//   if CLOSED with correct step count we are done
//   if OPEN then we can continue on this branch as there is still hope.
// > if OPEN then go back and select the first tile with 2 possibliities and repeat all over
main :: proc() {
    input, read_err := os.read_entire_file("test.txt", context.temp_allocator)
    if read_err != nil do return

    lines := strings.split_lines(strings.trim_space(string(input)), context.temp_allocator)

    width := len(lines[0])
    height := len(lines)
    pcb := make([]Trace, width * height, context.temp_allocator)
    mat := make([]u8, width * height, context.temp_allocator)
    obs := parse_input(&pcb, &mat, lines, width, height)

    // PART 1
    partial_fill_pcb(&pcb, &mat, width, height)
    fmt.println(calculate_print_time(pcb, width, height))

    print_pcb(pcb, width, height)
    print_mat(mat, width, height)
}