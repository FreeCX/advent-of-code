const std = @import("std");
const Io = std.Io;

const log = std.log.scoped(.app);

// limit file size to 1 MiB
const file_size_limit = 1024 * 1024;
// file with data
const filename = "../data/day03.txt";

const Field = enum { tree, ground };

const Data = struct {
    width: u8,
    height: u8,
    map: []Field,

    pub fn parse(gpa: std.mem.Allocator, data: []const u8) !Data {
        const height = std.mem.countScalar(u8, data, '\n');
        const width = std.mem.findScalar(u8, data, '\n').?;

        const map = try gpa.alloc(Field, width * height);

        var index: usize = 0;
        for (data) |item| {
            switch (item) {
                '.' => map[index] = .ground,
                '#' => map[index] = .tree,
                else => continue,
            }
            index += 1;
        }

        return Data{
            .width = @intCast(width),
            .height = @intCast(height),
            .map = map,
        };
    }

    fn getLineSlice(self: Data, y: usize) []Field {
        const a = y * self.width;
        std.debug.assert(a < self.map.len);
        const b = (y + 1) * self.width;
        std.debug.assert(b < self.map.len);
        return self.map[a..b];
    }

    fn isTree(self: Data, x: usize, y: usize) bool {
        const index = y * self.width + x;
        if (index >= self.map.len) return false;
        return self.map[index] == .tree;
    }

    pub fn partOne(self: Data) u64 {
        var result: u64 = 0;

        for (0..self.height - 1) |y| {
            for (0..self.width - 1) |x| {
                // первая точка
                if (self.isTree(x, y)) {
                    const slice = self.getLineSlice(y)[x + 1 ..];
                    for (slice, 1..) |sub, size| {
                        // вторая точка
                        if (sub == .tree) {
                            // третья и четвёртая
                            const third = self.isTree(x, y + size);
                            const fourth = self.isTree(x + size, y + size);
                            if (third and fourth) {
                                result += 1;
                            }
                        }
                    }
                }
            }
        }

        return result;
    }

    pub fn partTwo(self: Data) u64 {
        var result: u64 = 0;

        for (0..self.height - 1) |fy| {
            for (0..self.width - 1) |fx| {
                // первая точка
                if (self.isTree(fx, fy)) {
                    for (fy + 1..self.height) |sy| {
                        for (fx + 1..self.width) |sx| {
                            // вторая точка
                            if (self.isTree(sx, sy)) {
                                const x_size = @max(sx, fx) - @min(sx, fx);
                                const y_size = @max(sy, fy) - @min(sy, fy);

                                if (sx < y_size or fx < y_size) continue;

                                const tx = sx - y_size;
                                const ty = sy + x_size;
                                const lx = fx - y_size;
                                const ly = fy + x_size;

                                // третья и четвёртая
                                if (self.isTree(tx, ty) and self.isTree(lx, ly)) {
                                    result += 1;
                                }
                            }
                        }
                    }
                }
            }
        }

        return self.partOne() + result;
    }

    pub fn deinit(self: *Data, gpa: std.mem.Allocator) void {
        gpa.free(self.map);
    }
};

test "part one test" {
    const gpa = std.testing.allocator;

    const examples: [10]struct { raw: []const u8, count: u8, trees: u8 } = .{
        .{ .raw = "#...#\n.....\n.....\n.....\n#...#\n", .count = 1, .trees = 4 },
        .{ .raw = ".#..#\n.....\n.....\n.#..#\n.....\n", .count = 1, .trees = 4 },
        .{ .raw = ".....\n.....\n.##..\n.##..\n.....\n", .count = 1, .trees = 4 },
        .{ .raw = "#.###\n.##.#\n##.##\n.#.#.\n.##.#\n", .count = 1, .trees = 16 },
        .{ .raw = "#..#\n.##.\n.##.\n#..#\n", .count = 2, .trees = 8 },
        .{ .raw = "#...#\n.....\n..#.#\n.....\n#.#.#\n", .count = 2, .trees = 7 },
        .{
            .raw = "#...#..\n.......\n..#...#\n.......\n#...#..\n.......\n..#...#\n",
            .count = 2,
            .trees = 8,
        },
        .{ .raw = ".##..\n.##.#\n.....\n#.##.\n..##.\n", .count = 2, .trees = 10 },
        .{ .raw = "#.#.#\n.....\n#.#.#\n.....\n#.#.#\n", .count = 5, .trees = 9 },
        .{ .raw = "#####\n#####\n#####\n#####\n#####\n", .count = 30, .trees = 25 },
    };

    for (examples) |example| {
        var parsed = try Data.parse(gpa, example.raw);
        defer parsed.deinit(gpa);

        var trees: usize = 0;
        for (parsed.map) |item| {
            if (item == .tree) trees += 1;
        }

        try std.testing.expectEqual(example.trees, trees);
        try std.testing.expectEqual(example.count, parsed.partOne());
    }
}

test "part two test" {
    const gpa = std.testing.allocator;

    const examples: [8]struct { raw: []const u8, count: u8 } = .{
        .{ .raw = "#...#\n.....\n.....\n.....\n#...#\n", .count = 1 },
        .{ .raw = ".#...\n....#\n.....\n#....\n...#.\n", .count = 1 },
        .{ .raw = "..#..\n.....\n#...#\n.....\n..#..\n", .count = 1 },
        .{ .raw = "....#..\n.......\n#......\n.......\n......#\n.......\n..#....\n", .count = 1 },
        .{ .raw = "#..#..#\n.......\n.......\n#..#..#\n.......\n.......\n#..#..#\n", .count = 6 },
        .{ .raw = "..#....\n....#..\n.#....#\n...#...\n#....#.\n..#....\n....#..\n", .count = 6 },
        .{ .raw = "#.###\n.##.#\n##.##\n.#.#.\n.##.#\n", .count = 5 },
        .{ .raw = "#######\n#######\n#######\n#######\n#######\n#######\n#######\n", .count = 196 },
    };

    for (examples) |example| {
        var parsed = try Data.parse(gpa, example.raw);
        defer parsed.deinit(gpa);

        try std.testing.expectEqual(example.count, parsed.partTwo());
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

    var data = try Data.parse(gpa, raw);
    defer data.deinit(gpa);

    try std.testing.expectEqual(398, data.partOne());
    try std.testing.expectEqual(2076, data.partTwo());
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

    var data = try Data.parse(gpa, raw);
    defer data.deinit(gpa);

    log.info("part one: {d}", .{data.partOne()});
    log.info("part two: {d}", .{data.partTwo()});
}
