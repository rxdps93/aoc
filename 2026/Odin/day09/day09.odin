package main

import "core:os"
import "core:fmt"
import "core:strings"
import "core:math/bits"
import "core:slice"

Vec2 :: [2]int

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

// Obstruction :: Trace { sym = '#', bin = ob_bin, time = 0  }
// Damaged     :: Trace { sym = '.', bin = dm_bin, time = 0  }
// Vertical    :: Trace { sym = '|', bin = vt_bin, time = 2  }
// Horizontal  :: Trace { sym = '-', bin = hz_bin, time = 3  }
// Top_Left    :: Trace { sym = 'F', bin = tl_bin, time = 5  }
// Top_Right   :: Trace { sym = '7', bin = tr_bin, time = 7  }
// Btm_Left    :: Trace { sym = 'L', bin = bl_bin, time = 11 }
// Btm_Right   :: Trace { sym = 'J', bin = br_bin, time = 13 }

must_cx_up_to   :: []u8 { vt_bin,   tl_bin, tr_bin } // traces you MUST connect to from below
no_cx_up_to     :: []u8 { hz_bin,   bl_bin, br_bin, ob_bin } // traces you CANNOT connect to from below

must_cx_dn_to   :: []u8 { vt_bin,   bl_bin, br_bin } // traces you MUST connect to from above
no_cx_dn_to     :: []u8 { hz_bin,   tl_bin, tr_bin, ob_bin } // traces you CANNOT connect to from above

must_cx_lt_to   :: []u8 { hz_bin,   tl_bin, bl_bin } // traces you MUST connect to from the right
no_cx_lt_to     :: []u8 { vt_bin,   tr_bin, br_bin, ob_bin } // traces you CANNOT connect to from the right

must_cx_rt_to   :: []u8 { hz_bin,   tr_bin, br_bin } // traces you MUST connect to from the left
no_cx_rt_to     :: []u8 { vt_bin,   tl_bin, bl_bin, ob_bin  } // traces you CANNOT connect to from the left

up_vec :: Vec2 {  0, -1 }
dn_vec :: Vec2 {  0, +1 }
lt_vec :: Vec2 { -1,  0 }
rt_vec :: Vec2 { +1,  0 }

sym_to_trace :: proc(sym: u8) -> u8 {
    switch sym {
        case '#': return ob_bin
        case '|': return vt_bin
        case '-': return hz_bin
        case 'F': return tl_bin
        case '7': return tr_bin
        case 'L': return bl_bin
        case 'J': return br_bin
    }

    return dm_bin
}

trace_to_sym :: proc(trace: u8) -> u8 {
    switch trace {
        case ob_bin: return '#'
        case vt_bin: return '|'
        case hz_bin: return '-'
        case tl_bin: return 'F'
        case tr_bin: return '7'
        case bl_bin: return 'L'
        case br_bin: return 'J'
    }

    return '.'
}

// bit_to_trace :: proc(bit: u8) -> Trace {
//         switch bit {
//         case ob_bin: return Obstruction
//         case vt_bin: return Vertical
//         case hz_bin: return Horizontal
//         case tl_bin: return Top_Left
//         case tr_bin: return Top_Right
//         case bl_bin: return Btm_Left
//         case br_bin: return Btm_Right
//     }

//     return Damaged
// }

trace_print_time :: proc(trace: u8) -> int {
    switch trace {
        case vt_bin: return 2
        case hz_bin: return 3
        case tl_bin: return 5
        case tr_bin: return 7
        case bl_bin: return 11
        case br_bin: return 13
    }

    return 0
}

calculate_print_time :: proc(pcb: []u8, width, height: int) -> int {
    sum := 0
    for y in 0..<height {
        for x in 0..<width {
            sum += trace_print_time(pcb[y * width + x]) * (1 + y + (1000 * x))
        }
    }

    return sum
}

parse_input :: proc(pcb: ^[]u8, lines: []string, width, height: int) -> (obs_count: int) {
    for line, y in lines {
        for t, x in line {
            i := y * width + x
            pcb[i] = sym_to_trace(u8(t))
            if pcb[i] == ob_bin do obs_count += 1
        }
    }

    return
}

possible_traces :: proc(pos: Vec2, mat: []u8, width: int) -> (traces: [6]u8, count: int) {

    bin := mat[pos.y * width + pos.x]

    // 0b76543210
    // 0b.#|-F7LJ
    for i in 0..<u8(6) {
        bit := bin & (1 << i)
        if bit != 0 {
            traces[count] = bit
            count += 1
        }
    }

    return
}

partial_fill_pcb :: proc(pcb: ^[]u8, width, height: int) -> bool {
    changed := true
    for changed {
        changed = false
        for y in 0..<height {
            for x in 0..<width {
                i := y * width + x
                if !is_damaged(pcb[i]) do continue

                // check the upper connection
                adj := up_vec + {x, y}
                if adj.y < 0 || slice.contains(no_cx_up_to, pcb[adj.y * width + adj.x]) {
                    // there CANNOT be an upwards connection
                    pcb[i] &= ~(vt_bin | bl_bin | br_bin)
                } else if slice.contains(must_cx_up_to, pcb[adj.y * width + adj.x]) {
                    // there MUST be an upwards connection
                    pcb[i] &= ~(hz_bin | tl_bin | tr_bin )
                }
                
                // check the lower connection
                adj = dn_vec + {x, y}
                if adj.y >= height || slice.contains(no_cx_dn_to, pcb[adj.y * width + adj.x]) {
                    // there CANNOT be a downwards connection
                    pcb[i] &= ~(vt_bin | tl_bin | tr_bin)
                } else if slice.contains(must_cx_dn_to, pcb[adj.y * width + adj.x]) {
                    // there MUST be a downwards connection
                    pcb[i] &= ~(hz_bin | bl_bin | br_bin)
                }

                // check the left connection
                adj = lt_vec + {x, y}
                if adj.x < 0 || slice.contains(no_cx_lt_to, pcb[adj.y * width + adj.x]) {
                    // there CANNOT be a leftwards connection
                    pcb[i] &= ~(hz_bin | tr_bin | br_bin)
                } else if slice.contains(must_cx_lt_to, pcb[adj.y * width + adj.x]) {
                    // there MUST be a leftwards connection
                    pcb[i] &= ~(vt_bin | tl_bin | bl_bin)
                }

                // check the right connection
                adj = rt_vec + {x, y}
                if adj.x >= width || slice.contains(no_cx_rt_to, pcb[adj.y * width + adj.x]) {
                    pcb[i] &= ~(hz_bin | tl_bin | bl_bin)
                } else if slice.contains(must_cx_rt_to, pcb[adj.y * width + adj.x]) {
                    // there MUST be a rightwards connection
                    pcb[i] &= ~(vt_bin | tr_bin | br_bin)
                }

                if pcb[i] == 0b00000000 do return false

                if bits.count_ones(pcb[i]) == 1 {
                    changed = true
                }
            }
        }
    }

    return true
}

get_neighbors :: proc(pcb: []u8, width, height: int, curr: Vec2) -> (a, b: Vec2, ok: bool) {
    up := curr + up_vec
    dn := curr + dn_vec
    lt := curr + lt_vec
    rt := curr + rt_vec

    switch pcb[curr.y * width + curr.x] {
        case vt_bin: return up, dn, true
        case hz_bin: return rt, lt, true
        case tl_bin: return rt, dn, true
        case tr_bin: return dn, lt, true
        case bl_bin: return up, rt, true
        case br_bin: return up, lt, true
        case: return {-1, -1}, {-1, -1}, false
    }
}

is_damaged :: proc(trace: u8) -> bool {
    return trace != vt_bin && trace != hz_bin && trace != tl_bin &&
        trace != tr_bin && trace != bl_bin && trace != br_bin && trace != ob_bin
}

verify_pcb :: proc(pcb: []u8, width, height: int, start: Vec2) -> (result: Circuit_State, steps: int, pos: Vec2) {
    if pcb[start.y * width + start.x] == ob_bin || is_damaged(pcb[start.y * width + start.x]) {
        return .Invalid, steps, start
    }

    curr := Vec2{-1, -1}
    next := start
    prev := Vec2{-1, -1}
    a, b: Vec2
    ok: bool
    for {
        prev = curr
        curr = next
        
        if curr.x < 0 || curr.x >= width || curr.y < 0 || curr.y >= height do return .Invalid, steps, curr
        if pcb[curr.y * width + curr.x] == ob_bin do return .Invalid, steps, curr
        if is_damaged(pcb[curr.y * width + curr.x]) do return .Open, steps, curr
        a, b, ok = get_neighbors(pcb, width, height, curr)

        if steps > 0 {
            if a != prev && b != prev do return .Invalid, steps, curr
            if curr == start do break
        }

        if !ok do return .Invalid, steps, curr

        if steps == 0 {
            next = a
        } else {
            if prev == a {
                next = b
            } else if prev == b {
                next = a
            } else {
                return .Invalid, steps, curr
            }
        }

        steps += 1
    }

    // return steps + obs == len(pcb)
    return .Closed, steps, curr
}

print_pcb :: proc(pcb: []u8, width, height: int) {
    fmt.println()
    for y in 0..<height {
        for x in 0..<width {
            fmt.printf("%c", trace_to_sym(pcb[y * width + x]))
        }
        fmt.println()
    }
    fmt.println()
}

print_mat :: proc(pcb: []u8, width, height: int) {
    fmt.println()
    for y in 0..<height {
        for x in 0..<width {
            fmt.printf("%d", bits.count_ones(pcb[y * width + x]))
        }
        fmt.println()
    }
    fmt.println()
}

fill_count :: proc(pcb: []u8, width, height: int, start: Vec2) -> int {
    visited := make([]bool, len(pcb))
    stack := make([dynamic]Vec2)

    append(&stack, start)
    visited[start.y * width + start.x] = true
    count := 0

    dirs := []Vec2 {
        up_vec,
        dn_vec,
        lt_vec,
        rt_vec,
    }

    ends := []u8 {
        vt_bin | bl_bin | br_bin, // up
        vt_bin | tl_bin | tr_bin, // down
        hz_bin | tr_bin | br_bin, // left
        hz_bin | tl_bin | bl_bin, // right
    }

    for len(stack) > 0 {
        curr := pop(&stack)
        count += 1

        for dir, i in dirs {
            adj := dir + curr
            if adj.x < 0 || adj.y < 0 || adj.x >= width || adj.y >= height do continue
            if visited[adj.y * width + adj.x] do continue
            if !((pcb[curr.y * width + curr.x] & ends[i] != 0) && (pcb[adj.y * width + adj.x] & ends[i ~ 1]) != 0) do continue
            visited[adj.y * width + adj.x] = true
            append(&stack, adj)
        }
    }

    delete(visited)
    delete(stack)

    return count
}

complete_fill_pcb :: proc(pcb: ^[]u8, width, height, obs: int) -> bool {

    // get default start
    start := Vec2 { -1, -1 }
    for y in 0..<height {
        for x in 0..<width {
            if pcb[y * width + x] != ob_bin && !is_damaged(pcb[y * width + x]) && start == { -1, -1 } {
                start = {x, y}
            }
        }
    }

    // to be used as a stack with append / pop
    State :: struct {
        pcb_state: []u8,
        guess: Vec2
    }
    stack := make([dynamic]State, context.allocator)

    append(&stack, State{
        slice.clone(pcb[:], context.allocator),
        start
    })

    defer {
        for s in stack {
            delete(s.pcb_state)
        }
        delete(stack)
    }

    // measures
    popped := 0
    prune_prop := 0
    prune_verify_a_invalid := 0
    prune_verify_a_closed := 0
    prune_verify_b := 0
    prune_opts := 0
    appended := 0
    undecided := 0
    lowest_und := width * height
    step_depth := 0
    prune_fill := 0

    // valid_pcb := false
    loop: for len(stack) > 0 {

        state := pop(&stack)
        popped += 1

        if popped % 10_000 == 0 {
            undecided = 0
            for y in 0..<height {
                for x in 0..<width {
                    if bits.count_ones(state.pcb_state[y * width + x]) != 1 {
                        undecided += 1
                    }
                }
            }
            if undecided < lowest_und do lowest_und = undecided

            fmt.printf("\tStates popped:\t\t%d\n", popped)
            fmt.printf("\tPruned after prop:\t%d\n", prune_prop)
            fmt.printf("\tInvalid first prune:\t%d\n", prune_verify_a_invalid)
            fmt.printf("\tClosed first prune:\t%d\n", prune_verify_a_closed)
            fmt.printf("\tSecond verify prune:\t%d\n", prune_verify_b)
            fmt.printf("\tPruned from opt check:\t%d\n", prune_opts)
            fmt.printf("\tStates pushed:\t\t%d\n", appended)
            fmt.printf("\tMost steps seen:\t%d\n", step_depth)
            fmt.printf("\tFlood fill prune:\t%d\n", prune_fill)
            fmt.printf("\tUndecided tiles:\t%d (lowest: %d)\n\n", undecided, lowest_und)
        }

        res := partial_fill_pcb(&state.pcb_state, width, height)
        if !res {
            prune_prop += 1
            delete(state.pcb_state)
            continue
        } else {
            count := fill_count(state.pcb_state, width, height, state.guess)
            if count != len(pcb) - obs {
                prune_fill += 1
                delete(state.pcb_state)
                continue
            }

            valid, steps, pos := verify_pcb(state.pcb_state, width, height, state.guess)

            step_depth = max(step_depth, steps)

            if valid == .Invalid || valid == .Closed && steps + obs != len(pcb) {
                if valid == .Invalid do prune_verify_a_invalid += 1
                if valid == .Closed do prune_verify_a_closed += 1
                delete(state.pcb_state)
                continue
            } else if valid == .Open {
                opts, optc := possible_traces(pos, state.pcb_state, width)
                if optc < 2 {
                    prune_opts += 1
                    delete(state.pcb_state)
                    continue
                }

                for i in 0..<optc {
                    new_pcb := slice.clone(state.pcb_state, context.allocator)
                    new_pcb[pos.y * width + pos.x] = opts[i]
                    append(&stack, {
                        new_pcb,
                        pos,
                    })
                    appended += 1
                }

                delete(state.pcb_state)
                continue
            }
        }

        min_pos := Vec2{-1, -1}
        min_ones := max(u8)
        for i in 0..<len(state.pcb_state) {
            ones := bits.count_ones(state.pcb_state[i])
            if ones < min_ones && ones > 1 {
                min_ones = ones
                min_pos = {i % width, i / width}
                if ones == 2 do break
            }
        }

        if min_ones == max(u8) {
            valid, steps, _ := verify_pcb(state.pcb_state, width, height, start)

            step_depth = max(step_depth, steps)

            if valid == .Closed && steps + obs == len(pcb) {
                pcb^ = state.pcb_state
                fmt.printf("\tStates popped:\t\t%d\n", popped)
                fmt.printf("\tPruned after prop:\t%d\n", prune_prop)
                fmt.printf("\tInvalid first prune:\t%d\n", prune_verify_a_invalid)
                fmt.printf("\tClosed first prune:\t%d\n", prune_verify_a_closed)
                fmt.printf("\tSecond verify prune:\t%d\n", prune_verify_b)
                fmt.printf("\tPruned from opt check:\t%d\n", prune_opts)
                fmt.printf("\tFlood fill prune:\t%d\n", prune_fill)
                fmt.printf("\tStates pushed:\t\t%d\n", appended)
                return true
            } else {
                prune_verify_b += 1
                delete(state.pcb_state)
                continue
            }
        }

        // optc of 0 shouldn't happen
        // optc of 1 means it's decided
        // optc of 6 means damaged
        // branch on optc >= 2
        opts, optc := possible_traces(min_pos, state.pcb_state, width)
        if optc < 2 {
            prune_opts += 1
            delete(state.pcb_state)
            continue
        }

        for i in 0..<optc {
            new_pcb := slice.clone(state.pcb_state, context.allocator)
            new_pcb[min_pos.y * width + min_pos.x] = opts[i]
            append(&stack, {
                new_pcb,
                min_pos,
            })
            appended += 1
        }

        delete(state.pcb_state)
    }

    return false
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
    input, read_err := os.read_entire_file("input.txt", context.temp_allocator)
    if read_err != nil do return

    lines := strings.split_lines(strings.trim_space(string(input)), context.temp_allocator)

    width := len(lines[0])
    height := len(lines)
    pcb := make([]u8, width * height, context.temp_allocator)
    obs := parse_input(&pcb, lines, width, height)

    // PART 1
    partial_fill_pcb(&pcb, width, height)
    fmt.println(calculate_print_time(pcb, width, height))

    // print_pcb(pcb, width, height)
    // print_mat(mat, width, height)

    fmt.println(complete_fill_pcb(&pcb, width, height, obs))

    // print_pcb(pcb, width, height)
    // print_mat(mat, width, height)

    fmt.println(calculate_print_time(pcb, width, height))
}