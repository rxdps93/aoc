package main

import "core:os"
import "core:fmt"
import "core:strings"
import "core:math"

split_barcode :: proc(bc: string, group_size: int, allocator := context.allocator) -> [dynamic]string {
    group_count := int(math.ceil(f32(len(bc)) / f32(group_size)))
    groups := make([dynamic]string, allocator)

    for i := 0; i < len(bc); i += group_size {
        end := min(i + group_size, len(bc))
        append(&groups, strings.left_justify(bc[i:end], group_size, "?", allocator))
    }

    return groups
}

compare_groups :: proc(groups: [dynamic]string) -> bool {
    size := len(groups[0])
    for i in 0..<size {
        for a := 0; a < len(groups) - 1; a += 1 {
            for b := a + 1; b < len(groups); b += 1 {
                if groups[a][i] == '?' || groups[b][i] == '?' do continue
                if groups[a][i] != groups[b][i] do return false
            }
        }
    }

    return true
}

main :: proc() {
    input, read_err := os.read_entire_file("input.txt", context.temp_allocator)
    if read_err != nil do return

    barcodes := strings.split_lines(strings.trim_space(string(input)), context.temp_allocator)

    sum := 0
    for bc in barcodes {
        for i in 1..=len(bc) {
            // split bc into groups of size i
            groups := split_barcode(bc, i, context.temp_allocator)
            // each group should be compared index-to-index
            // if all match then i is added to sum and we move on
            if compare_groups(groups) {
                sum += i
                break
            }
        }
    }

    fmt.println(sum)

    code, _ := strings.concatenate(barcodes, context.temp_allocator)
    size := 1
    for size = 1; size <= len(code); size += 1 {
        groups := split_barcode(code, size, context.temp_allocator)
        if compare_groups(groups) {
            break
        }
    }
    fmt.println(size)
}