package main

import "core:os"
import "core:fmt"
import "core:strings"
import "core:reflect"
import "core:strconv"

Register :: distinct u8
Operand :: union { int, Register }

Opcode :: enum {
    set,
    sub,
    mul,
    jnz,
}

Instruction :: struct {
    name: Opcode,
    a, b: Operand,
}

State :: struct {
    regs: [8]int,
    pc: int, 
}

get_value :: proc(state: ^State, op: Operand) -> int {
    switch v in op {
        case int: return v
        case Register: return state.regs[v - 'a']
    }
    return 0
}

// set X Y where X is a reg and Y is a reg or val
set :: proc(state: ^State, dest: Register, op: Operand) {
    state.regs[dest - 'a'] = get_value(state, op)
}

// sub X Y where X is a reg and Y is a reg or val
sub :: proc(state: ^State, dest: Register, op: Operand) {
    state.regs[dest - 'a'] -= get_value(state, op)
}

// mul X Y where X is a reg and Y is a reg or val
mul :: proc(state: ^State, dest: Register, op: Operand) {
    state.regs[dest - 'a'] *= get_value(state, op)
}

// jnz X Y where X and Y are either regs or vals
jnz :: proc(state: ^State, a, b: Operand) -> (jumped: bool) {
    if get_value(state, a) != 0 {
        state.pc += get_value(state, b)
        return true
    }

    return false
}

parse_operand :: proc(tok: string) -> Operand {
    op, is_int := strconv.parse_int(tok)
    if is_int {
        return op
    } else {
        return Register(tok[0])
    }
}

parse_instruction :: proc(line: string) -> Instruction {
    toks, _ := strings.fields(line, context.temp_allocator)
    name, _ := reflect.enum_from_name(Opcode, toks[0])

    arg1 := parse_operand(toks[1])

    if len(toks) == 2 {
        return { name, arg1, nil }
    } else {
        arg2 := parse_operand(toks[2])
        return { name, arg1, arg2 }
    }
}

exec_instruction :: proc(state: ^State, instr: Instruction) {
    jumped := false
    switch instr.name {
        case .set: set(state, instr.a.(Register), instr.b)
        case .sub: sub(state, instr.a.(Register), instr.b)
        case .mul: mul(state, instr.a.(Register), instr.b)
        case .jnz: jumped = jnz(state, instr.a, instr.b)
    }

    if !jumped do state.pc += 1
}

// see notes.md
count_non_primes :: proc() -> int {
    h := 0
    for b := 109300; b <= 126300; b += 17 {
        // don't bother testing evens
        if b % 2 == 0 {
            h += 1
            continue
        }

        // test all odds
        for i := 2; i * i <= b; i += 1 {
            if b % i == 0 {
                h += 1
                break
            }
        }
    }
    return h
}

main :: proc() {
    input, read_err := os.read_entire_file("input.txt", context.temp_allocator)
    if read_err != nil do return

    lines := strings.split_lines(strings.trim_space(string(input)), context.temp_allocator)
    instructions := make([]Instruction, len(lines), context.temp_allocator)
    for line, i in lines do instructions[i] = parse_instruction(line)

    state: State
    mul_count := 0
    for state.pc >= 0 && state.pc < len(instructions) {
        if instructions[state.pc].name == .mul do mul_count += 1
        exec_instruction(&state, instructions[state.pc])
    }

    fmt.println(mul_count)

    fmt.println(count_non_primes())
}