package main

import "base:intrinsics"
import "core:os"
import "core:fmt"
import "core:strings"
import "core:math"
import "core:slice"

mat2 :: distinct matrix[2, 2]u8
mat3 :: distinct matrix[3, 3]u8
mat4 :: distinct matrix[4, 4]u8

string_to_mat :: proc(str: string, $M: typeid) -> (mat: M) where intrinsics.type_is_matrix(M) {
    split, _ := strings.split(str, "/", context.temp_allocator)

    for row, i in split {
        for c, j in row {
            mat[i, j] = (c == '#' ? 1 : 0)
        }
    }

    return
}

parse_rules :: proc(mat2_rules: ^map[mat2]mat3, mat3_rules: ^map[mat3]mat4, input: []byte) {
    lines := strings.split_lines(strings.trim_space(string(input)), context.temp_allocator)
    for line in lines {
        rule_str, _ := strings.split(line, " => ", context.temp_allocator)

        if strings.count(rule_str[0], "/") == 1 {
            // 2x2 -> 3x3 rule
            mat2_rules[string_to_mat(rule_str[0], mat2)] = string_to_mat(rule_str[1], mat3)
        } else {
            // 3x3 -> 4x4 rule
            mat3_rules[string_to_mat(rule_str[0], mat3)] = string_to_mat(rule_str[1], mat4)
        }
    }
}

split_image :: proc(
    master: []u8, master_size: int,
    $M: typeid/matrix[$N, N]u8, allocator := context.allocator
) -> []M {
    blocks := master_size / N
    squares := make([]M, blocks * blocks, allocator)

    for by in 0..<blocks {
        for bx in 0..<blocks {
            mat: M
            for y in 0..<N {
                for x in 0..<N {
                    mat[y, x] = master[(by * N + y) * master_size + (bx * N + x)]
                }
            }
            squares[by * blocks + bx] = mat
        }
    }
    return squares
}

stitch_image :: proc(squares: []$M/matrix[$N, N]u8, allocator := context.allocator) -> []u8 {
    blocks := int(math.sqrt(f64(len(squares)))) // avoid doing this
    master_size := blocks * N
    master := make([]u8, master_size * master_size, allocator)

    for by in 0..<blocks {
        for bx in 0..<blocks {
            mat := squares[by * blocks + bx]
            for y in 0..<N {
                for x in 0..<N {
                    master[(by * N + y) * master_size + (bx * N + x)] = mat[y, x]
                }
            }
        }
    }

    return master
}

enhance_square :: proc(
    input: []$IM/matrix[$N, N]u8,
    $OM: typeid/matrix[$ON, ON]u8,
    rules: map[IM]OM,
    allocator := context.allocator) -> (out: []OM) where (ON == N + 1)
{
    out = make([]OM, len(input), allocator)
    for i in 0..<len(input) {
        val, ok := rules[input[i]]
        assert(ok)
        out[i] = val
    }

    return
}

flip_horizontal :: proc(mat: ^$M/matrix[$N, N]u8) {
    for r in 0..<N {
        for c in 0..<(N / 2) {
            mat[r, c], mat[r, N - 1 - c] = mat[r, N - 1 - c], mat[r, c]
        }
    }
}

rotate_right :: proc(mat: ^$M/matrix[$N, N]u8) {
    for r in 0..<(N / 2) {
        for c in r..<(N - 1 -r) {
            tmp := mat[r, c]
            mat[r, c] = mat[N - 1 - c, r]
            mat[N - 1 - c, r] = mat[N - 1 - r, N - 1 - c]
            mat[N - 1 - r, N - 1 - c] = mat[c, N - 1 -r]
            mat[c, N - 1 - r] = tmp
        }
    }
}

generate_rule_variants :: proc(rules: ^map[$K/matrix[$KN, KN]u8]$V/matrix[$VN, VN]u8) 
    where VN == KN + 1 {
    // for each rule, generate its different orientations and assign the original outcome
    entries, _ := slice.map_entries(rules^, context.temp_allocator)
    for entry in entries {
        // rotated 90, 180, 270 degrees
        variant := entry.key
        for _ in 0..<3 {
            rotate_right(&variant)
            rules[variant] = entry.value
        }

        // do it again but flipped horizontally
        variant = entry.key
        flip_horizontal(&variant)
        rules[variant] = entry.value
        for _ in 0..<3 {
            rotate_right(&variant)
            rules[variant] = entry.value
        }
    }
}

generate_art :: proc(
    mat2_rules: map[mat2]mat3,
    mat3_rules: map[mat3]mat4,
    iterations: int
) -> int {

    image := []u8 {
        0, 1, 0,
        0, 0, 1,
        1, 1, 1,
    }

    defer delete(image)
    
    for _ in 0..<iterations {
        size := int(math.sqrt(f64(len(image))))

        if size % 2 == 0 {
            split := split_image(image, size, mat2, context.temp_allocator)
            enhanced := enhance_square(split, mat3, mat2_rules)
            image = stitch_image(enhanced)
        } else if size % 3 == 0 {
            split := split_image(image, size, mat3, context.temp_allocator)
            enhanced := enhance_square(split, mat4, mat3_rules)
            image = stitch_image(enhanced)
        }
    }

    return slice.count(image, 1)
}

main :: proc() {
    input, read_err := os.read_entire_file("input.txt", context.temp_allocator)
    if read_err != nil do return

    mat2_rules := make(map[mat2]mat3, context.temp_allocator)
    mat3_rules := make(map[mat3]mat4, context.temp_allocator)
    parse_rules(&mat2_rules, &mat3_rules, input)
    generate_rule_variants(&mat2_rules)
    generate_rule_variants(&mat3_rules)
    
    fmt.println(generate_art(mat2_rules, mat3_rules, 5))
    fmt.println(generate_art(mat2_rules, mat3_rules, 18))
}