package main

import "core:os"
import "core:fmt"
import "core:strings"
import "core:strconv"

Vec2 :: [2]int
Operand :: union { Vec2, string }
Instruction :: union { Vec2, [dynamic]Operation }

Operation :: struct {
    type: Operation_Type,
    a, b: Operand,
}

Operation_Type :: enum {
    offset, // a is x,y from b
    bisect, // a is between b and c (a = (b + c) / 2)
    revbis, // reverse of bisect: (b = 2a - c and c = 2a - b)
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

// this is so messy i hate it
parse_instruction :: proc(locs: ^map[string]Instruction, line: string) {
    toks, _ := strings.fields(line, context.temp_allocator)

    name := toks[0]

    switch len(toks) {
        case 4: // direct
            if v, ok := locs[name].([dynamic]Operation); ok {
                delete(v)
            }
            locs[name] = parse_operand(toks[3]).(Vec2)
        case 5: // offset
            offset := parse_operand(toks[2]).(Vec2)
            loc := parse_operand(toks[4]).(string)

            // offset
            if _, ok := locs[name].(Vec2); !ok {
                if !(name in locs) do locs[name] = make([dynamic]Operation)
                append(&(&locs[name]).([dynamic]Operation), { .offset, offset, loc })
            }

            // reverse offset
            if _, ok := locs[loc].(Vec2); !ok {
                if !(loc in locs) do locs[loc] = make([dynamic]Operation)
                append(&(&locs[loc]).([dynamic]Operation), { .offset, -offset, name })
            }

        case 6: // bisect
            b := parse_operand(toks[3]).(string)
            c := parse_operand(toks[5]).(string)
            
            // add bisect, name between b and c
            if _, ok := locs[name].(Vec2); !ok {
                if !(name in locs) do locs[name] = make([dynamic]Operation)
                append(&(&locs[name]).([dynamic]Operation), { .bisect, b, c })
            }

            // add revbis, b = 2a-c and c = 2a-b
            if _, ok := locs[b].(Vec2); !ok {
                if !(b in locs) do locs[b] = make([dynamic]Operation)
                append(&(&locs[b]).([dynamic]Operation), { .revbis, name, c })
            }

            if _, ok := locs[c].(Vec2); !ok {
                if !(c in locs) do locs[c] = make([dynamic]Operation)
                append(&(&locs[c]).([dynamic]Operation), { .revbis, name, b })
            }
    }
}

// infinitely cycling
// will try supplementing stack with another map
// stack is meant to track the active recursive stack/path
// maybe i need one that tracks deadends across paths?
try_resolve :: proc(locs: map[string]Instruction, loc: string, stack: ^map[string]struct{}) -> Maybe(Vec2) {
    if !(loc in locs) do return nil

    stack[loc] = {}

    if v, ok := locs[loc].(Vec2); ok {
        delete_key(stack, loc)
        return v
    } else {
        res: Maybe(Vec2)
        outer: for op in locs[loc].([dynamic]Operation) {
            switch op.type {
                case .offset:
                    if op.b.(string) in stack {
                        continue outer
                    }
                    res = try_resolve(locs, op.b.(string), stack)
                    if res != nil {
                        res = res.(Vec2) + op.a.(Vec2)
                        break outer
                    }
                case .bisect:
                    if op.a.(string) in stack || op.b.(string) in stack {
                        continue outer
                    }
                    a := try_resolve(locs, op.a.(string), stack)
                    b := try_resolve(locs, op.b.(string), stack)
                    if a != nil && b != nil {
                        res = {(a.(Vec2).x + b.(Vec2).x) / 2, (a.(Vec2).y + b.(Vec2).y) / 2}
                        break outer
                    }
                case .revbis:
                    if op.a.(string) in stack || op.b.(string) in stack {
                        continue outer
                    }
                    a := try_resolve(locs, op.a.(string), stack)
                    b := try_resolve(locs, op.b.(string), stack)
                    if a != nil && b != nil {
                        res = (2 * a.(Vec2)) - b.(Vec2)
                        break outer
                    }
            }
        }

        delete_key(stack, loc)
        return res
    }
}

main :: proc() {
    input, read_err := os.read_entire_file("input.txt", context.temp_allocator)
    if read_err != nil do return

    lines := strings.split_lines(strings.trim_space(string(input)), context.temp_allocator)

    locs := make(map[string]Instruction, context.allocator)

    defer {
        for _, v in locs {
            if _, ok := v.([dynamic]Operation); ok {
                delete(v.([dynamic]Operation))
            }
        }
        delete(locs)
    }

    for line in lines do parse_instruction(&locs, line)

    // fmt.println("BEFORE RESOLUTIONS:\n")
    // for k, v in locs {
    //     switch t in v {
    //         case Vec2:
    //             fmt.printf("%s is at %d,%d\n", k, v.(Vec2).x, v.(Vec2).y)
    //         case [dynamic]Operation:
    //             fmt.printf("%s has the following operations:\n", k)
    //             for op in v.([dynamic]Operation) {
    //                 fmt.println("\t", op)
    //             }
    //     }

    //     fmt.println()
    // }

    changed := true
    stack := make(map[string]struct{}, context.temp_allocator)
    for changed {
        changed = false
        for loc, instr in locs {
            clear_map(&stack)
            if v, ok := instr.([dynamic]Operation); ok {
                res := try_resolve(locs, loc, &stack)

                if res != nil {
                    delete(locs[loc].([dynamic]Operation))
                    locs[loc] = res.(Vec2)
                    changed = true
                }
            }
        }
    }

    fmt.println(locs["SHOVEL"])

    // fmt.println("AFTER RESOLUTIONS:\n")
    // for k, v in locs {
    //     switch t in v {
    //         case Vec2:
    //             fmt.printf("%s is at %d,%d\n", k, v.(Vec2).x, v.(Vec2).y)
    //         case [dynamic]Operation:
    //             fmt.printf("%s has the following operations:\n", k)
    //             for op in v.([dynamic]Operation) {
    //                 fmt.println("\t", op)
    //             }
    //     }

    //     fmt.println()
    // }
}