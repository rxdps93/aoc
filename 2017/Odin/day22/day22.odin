package main

import "core:fmt"
import "core:os"
import "core:strings"

Vec2 :: [2]int

// clean will just be not in map
State :: enum {
    Weakened,
    Infected,
    Flagged
}

Direction :: enum {
    Up,
    Right,
    Down,
    Left,
}

move_vec := [Direction]Vec2 {
    .Up     = { +0, -1 },
    .Right  = { +1, +0 }, 
    .Down   = { +0, +1 },
    .Left   = { -1, +0 },
}

turn :: proc(facing, turning: Direction) -> Direction {
    return Direction((int(facing) + int(turning)) % 4)
}

d22p1 :: proc(init_state: map[Vec2]State, start: Vec2) -> int {

    infected_nodes := make(map[Vec2]State, context.temp_allocator)
    for k, v in init_state do infected_nodes[k] = v

    position := start
    direction := Direction.Up

    times_infected := 0
    for _ in 0..<10_000 {
        // check current node
        if position in infected_nodes {
            // rotate right
            direction = turn(direction, .Right)
            // clean
            delete_key(&infected_nodes, position)
        } else {
            // rotate left
            direction = turn(direction, .Left)
            // infect
            infected_nodes[position] = {}
            // count
            times_infected += 1
        }

        // move forward 1 node
        position += move_vec[direction]
    }

    return times_infected
}

d22p2 :: proc(init_state: map[Vec2]State, start: Vec2) -> int {
    node_state := make(map[Vec2]State, context.temp_allocator)
    for k, v in init_state do node_state[k] = v

    position := start
    direction := Direction.Up

    times_infected := 0
    for _ in 0..<10_000_000 {
        val, ok := node_state[position]

        if !ok {
            // node is clean, turn left and weaken
            direction = turn(direction, .Left)
            node_state[position] = .Weakened
        } else if val == .Weakened {
            // node is weakened, do not turn and infect [count++]
            node_state[position] = .Infected
            times_infected += 1
        } else if val == .Infected {
            // node is infected, turn right and flag
            direction = turn(direction, .Right)
            node_state[position] = .Flagged
        } else if val == .Flagged {
            // node is flagged, clean [delete] and turn around
            direction = turn(direction, .Down)
            delete_key(&node_state, position)
        }

        // move forward 1 node
        position += move_vec[direction]
    }

    return times_infected
}

main :: proc() {
    input, read_err := os.read_entire_file("input.txt", context.temp_allocator)
    if read_err != nil do return

    lines := strings.split_lines(strings.trim_space(string(input)), context.temp_allocator)
    rows := len(lines)
    cols := len(lines[0])
    assert(rows == cols)
    ctr := rows / 2

    init_state := make(map[Vec2]State, context.temp_allocator)
    for line, y in lines {
        for c, x in line {
            if c == '#' {
                init_state[{x, y}] = .Infected
            }
        }
    }

    fmt.println(d22p1(init_state, {ctr, ctr}))
    fmt.println(d22p2(init_state, {ctr, ctr}))
}