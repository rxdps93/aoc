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

Direction :: enum {
    Up,
    Down,
    Left,
    Right,
}

opposite := [Direction]Direction {
    .Up     = .Down,
    .Down   = .Up,
    .Left   = .Right,
    .Right  = .Left
}

dirs := [Direction]Vec2 {
    .Up     = {  0, -1 },
    .Down   = {  0, +1 },
    .Left   = { -1,  0 },
    .Right  = { +1,  0 },
}

ends := [Direction]u8 {
    .Up     = vt_bin | bl_bin | br_bin,
    .Down   = vt_bin | tl_bin | tr_bin,
    .Left   = hz_bin | tr_bin | br_bin,
    .Right  = hz_bin | tl_bin | bl_bin,
}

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

                before := pcb[i]

                for dir, d in dirs {
                    adj := dir + {x, y}
                    neighbor: u8
                    if adj.x >= 0 && adj.x < width && adj.y >= 0 && adj.y < height {
                        neighbor = pcb[adj.y * width + adj.x]
                    }

                    facing := ends[opposite[d]]

                    if (neighbor & facing) == 0 {
                        pcb[i] &= ~ends[d]  // no connection
                    } else if (neighbor & ~facing) == 0 {
                        pcb[i] &= ends[d]   // connection
                    }
                }

                if pcb[i] == 0 do return false
                if pcb[i] != before do changed = true
            }
        }
    }

    return true
}

get_neighbors :: proc(pcb: []u8, width, height: int, curr: Vec2) -> (a, b: Vec2, ok: bool) {
    up := curr + dirs[.Up]
    dn := curr + dirs[.Down]
    lt := curr + dirs[.Left]
    rt := curr + dirs[.Right]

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

    return .Closed, steps, curr
}

fill_count :: proc(pcb: []u8, width, height: int, start: Vec2) -> int {
    visited := make([]bool, len(pcb))
    stack := make([dynamic]Vec2)

    append(&stack, start)
    visited[start.y * width + start.x] = true
    count := 0

    for len(stack) > 0 {
        curr := pop(&stack)
        count += 1

        for dir, d in dirs {
            adj := dir + curr
            if adj.x < 0 || adj.y < 0 || adj.x >= width || adj.y >= height do continue
            if visited[adj.y * width + adj.x] do continue
            if !((pcb[curr.y * width + curr.x] & ends[d] != 0) && (pcb[adj.y * width + adj.x] & ends[opposite[d]]) != 0) do continue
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

    for len(stack) > 0 {
        state := pop(&stack)
        defer delete(state.pcb_state)

        res := partial_fill_pcb(&state.pcb_state, width, height)
        if !res do continue

        count := fill_count(state.pcb_state, width, height, state.guess)
        if count != len(pcb) - obs do continue

        valid, steps, pos := verify_pcb(state.pcb_state, width, height, state.guess)

        if valid == .Closed && steps + obs == len(pcb) {
            pcb^ = state.pcb_state
            return true
        } else if valid == .Invalid || valid == .Closed && steps + obs != len(pcb) {
            continue
        } else if valid == .Open {
            opts, optc := possible_traces(pos, state.pcb_state, width)
            if optc < 2 do continue

            for i in 0..<optc {
                new_pcb := slice.clone(state.pcb_state, context.allocator)
                new_pcb[pos.y * width + pos.x] = opts[i]
                append(&stack, {
                    new_pcb,
                    pos,
                })
            }
        }
    }

    return false
}

main :: proc() {
    input, read_err := os.read_entire_file("input.txt", context.temp_allocator)
    if read_err != nil do return

    lines := strings.split_lines(strings.trim_space(string(input)), context.temp_allocator)

    width := len(lines[0])
    height := len(lines)
    pcb := make([]u8, width * height, context.temp_allocator)
    obs := parse_input(&pcb, lines, width, height)

    // PART 1
    _ = partial_fill_pcb(&pcb, width, height)
    fmt.println(calculate_print_time(pcb, width, height))

    // PART 2
    _ = complete_fill_pcb(&pcb, width, height, obs)
    fmt.println(calculate_print_time(pcb, width, height))
}