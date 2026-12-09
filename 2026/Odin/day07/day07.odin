package main

import "core:os"
import "core:fmt"
import "core:strings"
import "core:strconv"
import "core:slice"

Vec2 :: [2]int
Operand :: union { Vec2, string }

Direction :: enum {
    direct, // a is at x,y
    offset, // a is x,y from b
    bisect, // a is between b and c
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

derive_instructions :: proc(locs: ^map[string]Instruction) {
    // the goal is to go through all operands and find locations not in the map keys
    // and derive the instruction from the context
    clone := make(map[string]Instruction, context.temp_allocator)
    for k,v in locs do clone[k] = v
    one_known := 0
    none_known := 0

    for loc, instr in clone {
        if instr.type == .direct do continue

        if instr.type == .offset {
            if !(instr.b.(string) in clone) {
                // reverse sign and add as offset instruction
                locs[instr.b.(string)] = { .offset, -instr.a.(Vec2), loc}
            }
        } else if instr.type == .bisect {
            // A is between B and C
            // A is considered resolvable
            // B and/or C is not yet resolvable
            // if B or C is resolvable we can add an instruction
            // if neither B nor C is resolvable we need to look to existing instructions
            a, b, c: Vec2
            ok: bool
            tkc := 2

            a, ok = solve(clone, loc).?
            if ok do continue
            fmt.println(loc, instr)
            fmt.printf("\t%s is %s and %s\n", loc, ok ? "resolvable" : "unresolvable", "known")

            b, ok = solve(clone, instr.a.(string)).?
            k := instr.a.(string) in clone
            if !ok do tkc -= 1
            fmt.printf("\t%s is %s and %s\n", instr.a.(string), ok ? "resolvable" : "unresolvable", k ? "known" : "unknown")

            c, ok = solve(clone, instr.b.(string)).?
            k = instr.b.(string) in clone
            if !ok do tkc -= 1
            fmt.printf("\t%s is %s and %s\n", instr.b.(string), ok ? "resolvable" : "unresolvable", k ? "known" : "unknown")

            if tkc == 1 {
                one_known += 1
            } else if tkc == 0 {
                none_known += 1
            }
        }
    }

    fmt.printf("Bisect counts:\n\tOne unknown: %d\n\tBoth unknown: %d\n", one_known, none_known)
}

solve :: proc(locs: map[string]Instruction, loc: string) -> Maybe(Vec2) {
    if !(loc in locs) do return nil

    if locs[loc].type == .direct {
        return locs[loc].a.(Vec2)
    } if locs[loc].type == .offset {
        res := solve(locs, locs[loc].b.(string))
        return res == nil ? res : res.(Vec2) + locs[loc].a.(Vec2)
    } else {
        a := solve(locs, locs[loc].a.(string))
        b := solve(locs, locs[loc].b.(string))
        if a == nil || b == nil do return nil
        return {(a.(Vec2).x + b.(Vec2).x) / 2, (a.(Vec2).y + b.(Vec2).y) / 2}
    }
}

main :: proc() {
    input, read_err := os.read_entire_file("input.txt", context.temp_allocator)
    if read_err != nil do return

    lines := strings.split_lines(strings.trim_space(string(input)), context.temp_allocator)

    locations := make(map[string]Instruction, context.temp_allocator)
    for line in lines do parse_instruction(&locations, line)

    shovel := solve(locations, "SHOVEL").? or_else {-1, -1}
    fmt.printf("%d,%d\n", shovel.x, shovel.y)

    fmt.println(len(locations))
    derive_instructions(&locations)
    fmt.println(len(locations))

    // ndv is between bd and hmmh
    fmt.println(locations["NDV"])
    fmt.println(locations["BD"])
    fmt.println(locations["HMMH"])

    // barrel := solve(locations, "X")
}