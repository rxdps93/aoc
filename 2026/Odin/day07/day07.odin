package main

import "core:os"
import "core:fmt"
import "core:strings"
import "core:strconv"

Vec2 :: [2]int
Operand :: union { Vec2, string }

Direction :: enum {
    direct,
    offset,
    bisect,
}

Instruction :: struct {
    type: Direction,
    a, b: Operand,
}

parse_operand :: proc(tok: string) -> Operand {
    if strings.contains(tok, ",") {
        coords, _ := strings.split(tok, ",", context.temp_allocator)
        x, _ := strconv.parse_int(coords[0])
        y, _ := strconv.parse_int(coords[1])
        return {x, y}
    } else {
        return tok
    }
}

parse_instruction :: proc(locs: ^map[string]Instruction, line: string) {
    toks, _ := strings.fields(line, context.temp_allocator)

    name := toks[0]

    switch len(toks) {
        case 4: // direct
            locs[name] = { .direct, parse_operand(toks[3]), nil}
        case 5: // offset
            locs[name] = { .offset, parse_operand(toks[2]), parse_operand(toks[4])}
        case 6: // bisect
            locs[name] = { .bisect, parse_operand(toks[3]), parse_operand(toks[5])}
    }
}

solve :: proc(locs: map[string]Instruction, loc: string) -> Vec2 {
    if locs[loc].type == .direct {
        return locs[loc].a.(Vec2)
    } if locs[loc].type == .offset {
        return solve(locs, locs[loc].b.(string)) + locs[loc].a.(Vec2)
    } else {
        a := solve(locs, locs[loc].a.(string))
        b := solve(locs, locs[loc].b.(string))
        return {(a.x + b.x) / 2, (a.y + b.y) / 2}
    }
}

main :: proc() {
    input, read_err := os.read_entire_file("input.txt", context.temp_allocator)
    if read_err != nil do return

    lines := strings.split_lines(strings.trim_space(string(input)), context.temp_allocator)

    locations := make(map[string]Instruction, context.temp_allocator)
    for line in lines do parse_instruction(&locations, line)

    shovel := solve(locations, "SHOVEL")
    fmt.printf("%d,%d\n", shovel.x, shovel.y)
}