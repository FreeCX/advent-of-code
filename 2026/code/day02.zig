const std = @import("std");
const Io = std.Io;

const log = std.log.scoped(.app);

// limit file size to 1 MiB
const file_size_limit = 1024 * 1024;
// file with data
const filename = "../data/day02.txt";

const waypoints_order = "roygbv";

fn calcDistance(curr: usize, new: usize) usize {
    return if (new > curr) new - curr else new + waypoints_order.len - curr;
}

pub fn partOne(program: []const u8) u64 {
    var distance: u64 = 0;
    var position: usize = 0;
    for (program) |waypoint| {
        const new = std.mem.findScalar(u8, waypoints_order, waypoint).?;
        distance += calcDistance(position, new);
        position = new;
    }
    return distance;
}

pub fn partTwo(program: []const u8) u64 {
    // частоты каждого waypoint
    var map: [6]u9 = @splat(0);
    for (program) |waypoint| {
        const index = std.mem.findScalar(u8, waypoints_order, waypoint).?;
        map[index] += 1;
    }

    // сколько символов будет в order
    var order_len: usize = 0;
    for (map) |item| {
        if (item > 0) {
            order_len += 1;
        }
    }

    // порядок обхода waypoint для максимизации
    var order: [6]u8 = undefined;
    var last: usize = 0;
    for (0..order_len) |index| {
        var last_max: usize = 0;
        var last_dist: usize = 0;
        for (waypoints_order) |waypoint| {
            const curr = std.mem.findScalar(u8, waypoints_order, waypoint).?;
            const dist = calcDistance(last, curr);
            const not_have = std.mem.findScalar(u8, order[0..index], waypoint) == null;
            const in_map = map[curr] > 0;
            if (last_dist < dist and in_map and not_have) {
                last_max = curr;
                last_dist = dist;
            }
        }
        last = last_max;
        order[index] = waypoints_order[last];
    }

    // так как мы начинаем с r
    map[0] += 1;

    var distance: u64 = 0;
    // расчёт самодубликаций
    for (order[0..order_len]) |waypoint| {
        const self = std.mem.findScalar(u8, waypoints_order, waypoint).?;
        const self_distance = calcDistance(self, self);
        distance += self_distance * (map[self] - 1);
    }

    // переход от одного waypoint к другому
    for (0..order_len - 1) |index| {
        const a = std.mem.findScalar(u8, waypoints_order, order[index]).?;
        const b = std.mem.findScalar(u8, waypoints_order, order[index + 1]).?;
        distance += calcDistance(a, b);
    }

    return distance;
}

test "part one examples" {
    const examples: [6]struct { program: []const u8, distance: u8 } = .{
        .{ .program = "obbvb", .distance = 16 },
        .{ .program = "roygbv", .distance = 11 },
        .{ .program = "vbgyor", .distance = 30 },
        .{ .program = "vvvvvv", .distance = 35 },
        .{ .program = "rrbbyy", .distance = 32 },
        .{ .program = "rvvvbg", .distance = 33 },
    };
    for (examples) |example| {
        try std.testing.expectEqual(example.distance, partOne(example.program));
    }
}

test "part two examples" {
    const examples: [4]struct { program: []const u8, distance: u8 } = .{
        .{ .program = "rybryb", .distance = 32 },
        .{ .program = "vrvbvg", .distance = 33 },
        .{ .program = "groovyyoyo", .distance = 55 },
        .{ .program = "roygbvroygbvroygbv", .distance = 103 },
    };
    for (examples) |example| {
        try std.testing.expectEqual(example.distance, partTwo(example.program));
    }
}

test "real part one and two" {
    const io = std.testing.io;
    const gpa = std.testing.allocator;

    const raw = try Io.Dir.cwd().readFileAlloc(
        io,
        filename,
        gpa,
        .limited(file_size_limit),
    );
    defer gpa.free(raw);
    const program = raw[0 .. raw.len - 1];

    try std.testing.expectEqual(3228, partOne(program));
    try std.testing.expectEqual(5443, partTwo(program));
}

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const gpa = init.gpa;

    const raw = try Io.Dir.cwd().readFileAlloc(
        io,
        filename,
        gpa,
        .limited(file_size_limit),
    );
    defer gpa.free(raw);
    const program = raw[0 .. raw.len - 1];

    log.info("part one: {d}", .{partOne(program)});
    log.info("part two: {d}", .{partTwo(program)});
}
