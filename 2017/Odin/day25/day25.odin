package main

import "core:os"
import "core:fmt"
import "core:strings"
import "core:strconv"

State :: struct {
    id: u8,
    write: [2]u8,
    move: [2]int,
    next: [2]u8,
}

parse_states :: proc(lines: []string, states: ^[]State) {
    for l := 3; l < len(lines); l += 10 {
        instr := lines[l:l+9]

        // Identifier:  [0]
        id: u8 = instr[0][len(instr[0]) - 2]

        state: State

        state.id = id

        // When 0       [1] *skip*
        // write:       [2]
        state.write[0] = instr[2][len(instr[2]) - 2] - '0'
        // move:        [3]
        state.move[0] = strings.contains(instr[3], "left") ? -1 : 1
        // next state:  [4]
        state.next[0] = instr[4][len(instr[4]) - 2]

        // When 1:      [5] *skip*
        // write:       [6]
        state.write[1] = instr[6][len(instr[6]) - 2] - '0'
        // move:        [7]
        state.move[1] = strings.contains(instr[7], "left") ? -1 : 1
        // next state:  [8]
        state.next[1] = instr[8][len(instr[8]) - 2]

        states[id - 'A'] = state
    }
}

execute_state :: proc(state: State, tape: ^map[int]struct{}, cursor: ^int) -> (next: u8) {
    value := !(cursor^ in tape) ? 0 : 1
    // write
    if state.write[value] == 1 {
        tape[cursor^] = {}
    } else {
        delete_key(tape, cursor^)
    }
    // move
    cursor^ += state.move[value]
    // next
    return state.next[value]
}

main :: proc() {
    input, read_err := os.read_entire_file("input.txt", context.temp_allocator)
    if read_err != nil do return

    lines := strings.split_lines(strings.trim_space(string(input)), context.temp_allocator)
    states := make([]State, (len(lines) - 2) / 10, context.temp_allocator)
    tape := make(map[int]struct{}, context.temp_allocator)

    curr_state: u8 = lines[0][len(lines[0]) - 2]
    num_steps, _ := strconv.parse_int(strings.fields(lines[1], context.temp_allocator)[5])
    parse_states(lines, &states)

    cursor := 0
    for steps in 0..<num_steps {
        curr_state = execute_state(states[curr_state - 'A'], &tape, &cursor)
    }

    fmt.println(len(tape))
}