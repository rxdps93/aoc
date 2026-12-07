package main

import "core:os"
import "core:fmt"
import "core:strings"
import "core:strconv"

Button_Type :: enum {
    Append,
    Multiply,
    Divide,
    Replace,
    Octal,
    Backspace,
}

Button :: struct {
    type: Button_Type,
    arg0: Maybe(int),
    arg1: Maybe(int),
}

btn_append :: proc(disp, btn: int) -> int {
    return (disp * 10) + btn
}

btn_mul :: proc(disp, btn: int) -> int {
    return disp * btn
}

btn_div :: proc(disp, btn: int) -> int {
    return disp / btn
}

btn_replace :: proc(disp, from, to: int) -> int {
    new_num, _ := strings.replace_all(
        fmt.tprintf("%d", disp),
        fmt.tprintf("%d", from),
        fmt.tprintf("%d", to),
        context.temp_allocator
    )
    as_int, _ := strconv.parse_int(new_num)
    return as_int
}

btn_oct :: proc(disp: int) -> int {
    oct_str := fmt.tprintf("%o", disp)
    as_int, _ := strconv.parse_int(oct_str)
    return as_int
}

btn_bksp :: proc(disp: int) -> int {
    return disp / 10
}

parse_button :: proc(btn_str: string) -> (btn: Button) {
    if btn_str[1] == '*' {
        btn.type = .Multiply
        btn.arg0, _ = strconv.parse_int(btn_str[2:3])
    } else if btn_str[1] == '/' {
        btn.type = .Divide
        btn.arg0, _ = strconv.parse_int(btn_str[2:3])
    } else if btn_str[1] == 'o' {
        btn.type = .Octal
    } else if btn_str[1] == 'b' {
        btn.type = .Backspace
    } else if btn_str[2] == '-' {
        btn.type = .Replace
        btn.arg0, _ = strconv.parse_int(btn_str[1:2])
        btn.arg1, _ = strconv.parse_int(btn_str[4:5])
    } else {
        btn.type = .Append
        btn.arg0, _ = strconv.parse_int(btn_str[1:len(btn_str) - 1])
    }

    return
}

button_combos :: proc(btns: []Button, max_btns := max(int), max_val := max(int), allocator := context.allocator) -> int {
    seen := make(map[int]struct{}, allocator)
    curr := make([dynamic]int, allocator)
    next := make([dynamic]int, allocator)

    seen[0] = {}
    append(&curr, 0)

    for i := 0; i < max_btns && len(curr) > 0; i += 1 {
        clear(&next)

        for disp in curr {
            for btn in btns {
                result := push_button(disp, btn)
                if result > max_val do continue
                if result in seen do continue

                seen[result] = {}
                append(&next, result)
            }
        }

        curr, next = next, curr
    }

    sum := 0
    for k, _ in seen do sum += k
    return sum
}

push_button :: proc(disp: int, btn: Button) -> (out: int) {
    switch btn.type {
        case .Append:
            out = btn_append(disp, btn.arg0.(int))
        case .Multiply:
            out = btn_mul(disp, btn.arg0.(int))
        case .Divide:
            out = btn_div(disp, btn.arg0.(int))
        case .Replace:
            out = btn_replace(disp, btn.arg0.(int), btn.arg1.(int))
        case .Octal:
            out = btn_oct(disp)
        case .Backspace:
            out = btn_bksp(disp)
    }

    return
}

main :: proc() {
    input, read_err := os.read_entire_file("input.txt", context.temp_allocator)
    if read_err != nil do return

    data, _ := strings.fields(strings.trim_space(string(input)), context.temp_allocator)
    btns := make([]Button, len(data), context.temp_allocator)
    for btn, i in data {
        btns[i] = parse_button(btn)
    }

    fmt.println(button_combos(btns, max_btns = 3, allocator = context.temp_allocator))
    fmt.println(button_combos(btns, max_val = 9999, allocator = context.temp_allocator))
}