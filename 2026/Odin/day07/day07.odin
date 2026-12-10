package main

import "core:os"
import "core:fmt"
import "core:strings"
import "core:strconv"

Vec2 :: [2]f64

Mat_Args :: struct {
    name: string,
    val: f64,
}

Mat_Row :: struct {
    vars: [dynamic]f64,
    val: Vec2,
}

Matrix :: distinct [dynamic]Mat_Row

add_row :: proc(mat: ^Matrix, cols: ^map[string]int, new_val: Vec2, args: ..Mat_Args) {
    new_row := Mat_Row {
        vars = make([dynamic]f64, len(cols), context.allocator),
        val = new_val,
    }

    append(mat, new_row)

    for arg in args {
        if !(arg.name in cols) {
            cols[arg.name] = len(cols)

            for &row in mat do append(&row.vars, 0)
        }

        mat[len(mat) - 1].vars[cols[arg.name]] = arg.val
    }
}

parse_vec :: proc(tok: string) -> Vec2 {
    coords, _ := strings.split(tok, ",", context.temp_allocator)
    x, _ := strconv.parse_f64(coords[0])
    y, _ := strconv.parse_f64(coords[1])
    return {x, y}
}

parse_instructions :: proc(line: string, cols: ^map[string]int, mat: ^Matrix) {
    toks, _ := strings.fields(line, context.temp_allocator)

    switch len(toks) {
        case 4: // direct
            // A is at Vec2
            // A = Vec2
            col := toks[0]
            vec := parse_vec(toks[3])
            add_row(mat, cols, vec, {col, 1})
        case 5: // offset
            // A is Vec2 from B
            // A - B = Vec2
            a := toks[0]
            b := toks[4]
            vec := parse_vec(toks[2])
            add_row(mat, cols, vec, {a, 1}, {b, -1})
        case 6: // bisect
            // A is between B and C
            // A = (B + C) / 2
            // 2A - B - C = 0
            a := toks[0]
            b := toks[3]
            c := toks[5]
            add_row(mat, cols, {}, {a, 2}, {b, -1}, {c, -1})
    }
}

// adapted from the wikipedia pseudocode
reduce_mat :: proc(mat: ^Matrix, cols: ^map[string]int) {
    pivot_row, pivot_col := 0, 0
    almost_zero := f64(1e-9)

    for pivot_row < len(mat) && pivot_col < len(cols) {
        // find max value in column
        max_row := pivot_row
        max_val := abs(mat[pivot_row].vars[pivot_col])
        for r in (pivot_row + 1)..<len(mat) {
            val := abs(mat[r].vars[pivot_col])
            if val > max_val {
                max_val = val
                max_row = r
            }
        }

        // all zeros try next column
        if abs(max_val) < almost_zero {
            pivot_col += 1
            continue
        }

        // swap two rows
        if max_row != pivot_row {
            tmp := mat[pivot_row]
            mat[pivot_row] = mat[max_row]
            mat[max_row] = tmp
        }

        // normalization
        pivot_val := mat[pivot_row].vars[pivot_col]
        for c in pivot_col..<len(cols) {
            mat[pivot_row].vars[c] /= pivot_val
        }
        mat[pivot_row].val /= pivot_val

        // handle pivot_col in all other rows
        for r in 0..<len(mat) {
            if r == pivot_row do continue

            fac := mat[r].vars[pivot_col]

            if abs(fac) < almost_zero do continue

            mat[r].vars[pivot_col] = 0
            for c in (pivot_col + 1)..<len(cols) {
                mat[r].vars[c] -= fac * mat[pivot_row].vars[c]
            }

            mat[r].val -= fac * mat[pivot_row].val
        }

        pivot_row += 1
        pivot_col += 1
    }
}

print_matrix :: proc(mat: Matrix) {
    for row in mat {
        for col in row.vars {
            fmt.printf("% 2d ", int(col))
        }

        fmt.printf("| [%d,%d]\n", int(row.val.x), int(row.val.y))
    }
    fmt.println()
}

lookup_location :: proc(location: string, mat: Matrix, cols: map[string]int) -> (vec: [2]int, ok: bool) {
    c := cols[location]
    for r in mat {
        if r.vars[c] == 1 do return {int(r.val.x), int(r.val.y)}, true
    }

    return {}, false
}

main :: proc() {
    input, read_err := os.read_entire_file("input.txt", context.temp_allocator)
    if read_err != nil do return
    lines := strings.split_lines(strings.trim_space(string(input)), context.temp_allocator)

    cols := make(map[string]int, context.temp_allocator)
    mat := make(Matrix, context.allocator)
    
    defer {
        for row in mat do delete(row.vars)
        delete(mat)
    }

    for line in lines do parse_instructions(line, &cols, &mat)

    reduce_mat(&mat, &cols)

    shovel, x: [2]int
    ok: bool
    shovel, ok = lookup_location("SHOVEL", mat, cols)
    if ok {
        fmt.println(shovel)
    } else {
        fmt.println("Shovel not found")
    }

    x, ok = lookup_location("X", mat, cols)
    if ok {
        fmt.println(x)
    } else {
        fmt.println("X not found")
    }
}