package main

import "base:runtime"
import "core:fmt"
import "core:os"
import "core:strings"

UP      :: [2]int{  0, -1 }
DOWN    :: [2]int{  0,  1 }
LEFT    :: [2]int{ -1,  0 }
RIGHT   :: [2]int{  1,  0 }

Track_Type :: enum {
    None,
    Straight,
    Corner,
}

Track :: struct {
    type: Track_Type,
    landmark: Maybe(u8),
}

Diagram :: struct {
    route: []Track,
    rows: int,
    cols: int,
    start_at: [2]int,
}

symbol_to_track :: proc(symbol: u8) -> Track {
    switch symbol {
        case 'A'..='Z': return { .Straight, symbol }
        case '|', '-': return { .Straight, nil }
        case '+': return { .Corner, nil }
        case: return { .None, nil }
    }
}

parse_input :: proc(input: []byte, allocator: runtime.Allocator) -> Diagram {
    diagram: Diagram
    lines := strings.split_lines(string(input), context.temp_allocator)
    cols := min(int)
    rows := 1
    for &line in lines {
        if len(lines) == 0 || strings.trim_space(line) == "" do continue
        rows += 1
        cols = max(cols, len(line))
    }

    diagram.route = make([]Track, rows * cols, allocator)

    for line, y in lines {
        if len(lines) == 0 || strings.trim_space(line) == "" do continue
        for c, x in line {
            track := symbol_to_track(u8(c))
            diagram.route[y * cols + x] = track

            if y == 0 && track.type != .None {
                diagram.start_at = {x, y}
            }
        }
    }

    diagram.rows = rows
    diagram.cols = cols

    return diagram
}

get_idx :: proc(coords: [2]int, diagram: Diagram) -> int {
    return coords.y * diagram.cols + coords.x
}

follow_route :: proc(dia: Diagram) -> (landmarks: string, steps: int) {
    pos := dia.start_at
    dir := DOWN
    letters := make([dynamic]u8, context.temp_allocator)
    curr := dia.route[get_idx(pos, dia)]
    steps = 0
    for curr.type != .None {
        if curr.landmark != nil do append(&letters, curr.landmark.(u8))

        if curr.type == .Corner {
            if dir != UP && dir != DOWN && dia.route[get_idx(pos + UP, dia)].type != .None {
                dir = UP
            } else if dir != DOWN && dir != UP && dia.route[get_idx(pos + DOWN, dia)].type != .None {
                dir = DOWN
            } else if dir != LEFT && dir != RIGHT && dia.route[get_idx(pos + LEFT, dia)].type != .None {
                dir = LEFT
            } else if dir != RIGHT && dir != LEFT && dia.route[get_idx(pos + RIGHT, dia)].type != .None {
                dir = RIGHT
            }
        }

        pos += dir
        curr = dia.route[get_idx(pos, dia)]
        steps += 1
    }

    return string(letters[:]), steps
}

main :: proc() {
    input, read_err := os.read_entire_file("input.txt", context.temp_allocator)
    if read_err != nil do return

    // remember: access with y * cols + x
    diagram := parse_input(input, context.temp_allocator)

    landmarks, steps := follow_route(diagram)

    fmt.printf("%s\n%d\n", landmarks, steps)
}