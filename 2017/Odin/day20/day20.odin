package main

import "core:os"
import "core:fmt"
import "core:strings"
import "core:strconv"
import "core:slice"

Particle :: struct {
    id: int,
    pos: [3]int,
    vel: [3]int,
    acc: [3]int,
}

parse_vector :: proc(str: []string) -> (vec: [3]int) {
    if len(str) != 3 do return {}

    vec.x, _ = strconv.parse_int(str[0])
    vec.y, _ = strconv.parse_int(str[1])
    vec.z, _ = strconv.parse_int(str[2])

    return
}

parse_line :: proc(line: string, idx: int) -> Particle {
    pva, _ := strings.split(line, ", ", context.temp_allocator)
    ps := strings.split(pva[0][3:len(pva[0]) - 1], ",", context.temp_allocator)
    vs := strings.split(pva[1][3:len(pva[1]) - 1], ",", context.temp_allocator)
    as := strings.split(pva[2][3:len(pva[2]) - 1], ",", context.temp_allocator)

    return {
        idx,
        parse_vector(ps),
        parse_vector(vs),
        parse_vector(as),
    }
}

dist :: proc(a: [3]int, b := [3]int{0, 0, 0}) -> int {
    return abs(a.x - b.x) + abs(a.y - b.y) + abs(a.z - b.z)
}

vec_len :: proc(vec: [3]int) -> int {
    return abs(vec.x) + abs(vec.y) + abs(vec.z)
}

update_particles :: proc(particles: ^[]Particle) {
    for &p in particles {
        p.vel += p.acc
        p.pos += p.vel
    }
}

check_vectors :: proc(p: Particle) -> (success: bool) {

    success = true
    for i in 0..<3 {
        success &&= (p.pos[i] * p.vel[i] >= 0) && (p.pos[i] * p.acc[i] >= 0) && (p.vel[i] * p.acc[i] >= 0)
    }

    return
}

find_closest_particle :: proc(list: []Particle) -> (id: int) {
    particles := slice.clone(list, context.temp_allocator)
    checks := false
    for !checks {
        update_particles(&particles)

        for p in particles {
            checks = check_vectors(p)
            if !checks do break
        }
    }

    slice.sort_by(particles[:], proc(a, b: Particle) -> bool {
        if vec_len(a.acc) == vec_len(b.acc) {
            if vec_len(a.vel) == vec_len(b.vel) {
                return vec_len(a.pos) < vec_len(b.pos)
            }

            return vec_len(a.vel) < vec_len(b.vel)
        }

        return vec_len(a.acc) < vec_len(b.acc)
    })

    return particles[0].id
}

simulate_collisions :: proc(list: []Particle) -> (remaining: int) {
    particles := slice.clone_to_dynamic(list, context.temp_allocator)
    collisions := true
    for collisions {
        temp := particles[:]
        update_particles(&temp)

        // TODO: remove collisions here, reporting number removed
        // TODO: if none removed set collisions to false
    }

    return len(particles)
}

main :: proc() {
    input, read_err := os.read_entire_file("input.txt", context.temp_allocator)
    if read_err != nil do return

    lines := strings.split_lines(strings.trim_space(string(input)), context.temp_allocator)
    particles := make([]Particle, len(lines), context.temp_allocator)
    for line, i in lines do particles[i] = parse_line(line, i)

    fmt.println(find_closest_particle(particles))
    fmt.println(simulate_collisions(particles))
}