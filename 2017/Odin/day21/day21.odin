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

main :: proc() {
    input, read_err := os.read_entire_file("test.txt", context.temp_allocator)
    if read_err != nil do return

    mat2_rules := make(map[mat2]mat3, context.temp_allocator)
    mat3_rules := make(map[mat3]mat4, context.temp_allocator)
    parse_rules(&mat2_rules, &mat3_rules, input)
    
    image := []u8 {
        0, 1, 0,
        0, 0, 1,
        1, 1, 1,
    }
    
    for i in 0..<5 {
        size := int(math.sqrt(f32(len(image))))

        if size % 2 == 0 {
            // 1. break into 2x2 squares (if necessary)
            // 2. go through each square and match it to a 2x2 --> 3x3 rule
            // 2a. don't forget to do rotations and flips
            // 3. stitch all together back as new image array
        } else if size % 3 == 0 {
            // 1. break into 3x3 squares (if necessary)
            // 2. go through each square and match it to a 3x3 --> 4x4 rule
            // 2a. don't forget to do rotations and flips
            // 3. stitch all together back as new image array
        } else {
            fmt.println("this should probably not be possible")
        }
    }

    fmt.println(slice.count(image, 1))
}