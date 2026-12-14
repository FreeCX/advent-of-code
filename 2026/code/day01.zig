const std = @import("std");
const Io = std.Io;

const log = std.log.scoped(.app);

// limit file size to 1 MiB
const file_size_limit = 1024 * 1024;
// file with data
const filename = "../data/day01.txt";

const Pair = struct { index: usize, count: u8 };

pub fn CondN(T: type, n: usize, condition: (fn (curr: T, new: T) bool)) type {
    return struct {
        const Self = @This();
        items: [n]T,

        pub fn init(prefil: T) Self {
            return Self{ .items = @splat(prefil) };
        }

        fn addWithSkip(self: *Self, value: T, skip: usize) void {
            if (skip > n) return;

            for (skip..n) |index| {
                const curr = self.items[index];
                if (condition(curr, value)) {
                    self.items[index] = value;
                    // move curr to new place
                    self.addWithSkip(curr, index + 1);
                    break;
                }
            }
        }

        pub fn add(self: *Self, value: T) void {
            self.addWithSkip(value, 0);
        }
    };
}

fn top(curr: Pair, value: Pair) bool {
    return value.count > curr.count;
}

fn least(curr: Pair, value: Pair) bool {
    return value.count < curr.count;
}

const Data = struct {
    map: [1000]u8 = @splat(0),

    pub fn parse(gpa: std.mem.Allocator, data: []const u8, capacity: usize) !Data {
        var numbers = try std.ArrayList(u10).initCapacity(gpa, capacity);
        defer numbers.deinit(gpa);

        var iter = std.mem.splitSequence(u8, data, "\n");
        while (iter.next()) |item| {
            if (item.len == 0) continue;

            const number = try std.fmt.parseInt(u10, item, 10);
            try numbers.append(gpa, number);
        }

        var map: [1000]u8 = @splat(0);
        for (numbers.items) |item| {
            map[@intCast(item)] += 1;
        }

        return Data{ .map = map };
    }

    pub fn partOne(self: Data) u64 {
        var stat: CondN(Pair, 3, top) = .init(Pair{ .index = 0, .count = std.math.minInt(u8) });
        for (self.map, 0..) |count, index| {
            if (count > 0) {
                stat.add(Pair{ .index = @intCast(index), .count = count });
            }
        }
        return @intCast(stat.items[0].index * stat.items[1].index * stat.items[2].index);
    }

    pub fn partTwo(self: Data) u64 {
        var stat: CondN(Pair, 3, least) = .init(Pair{ .index = 0, .count = std.math.maxInt(u8) });
        for (self.map, 0..) |count, index| {
            if (count > 0) {
                stat.add(Pair{ .index = @intCast(index), .count = count });
            }
        }
        return @intCast(stat.items[0].index * stat.items[1].index * stat.items[2].index);
    }
};

test "test part one and two" {
    const gpa = std.testing.allocator;

    const raw = "57\n57\n55\n57\n76\n78\n57\n45\n43\n78\n43\n76\n43\n78\n57\n45\n57\n76\n43\n43\n76";
    const data = try Data.parse(gpa, raw, 10);

    try std.testing.expectEqual(186276, data.partOne());
    try std.testing.expectEqual(193050, data.partTwo());
}

test "real part one and two" {
    const io = std.testing.io;
    const gpa = std.testing.allocator;

    const raw = try Io.Dir.cwd().readFileAlloc(io, filename, gpa, .limited(file_size_limit));
    defer gpa.free(raw);

    const data = try Data.parse(gpa, raw, 10);

    try std.testing.expectEqual(183804900, data.partOne());
    try std.testing.expectEqual(205555632, data.partTwo());
}

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const gpa = init.gpa;

    const raw = try Io.Dir.cwd().readFileAlloc(io, filename, gpa, .limited(file_size_limit));
    defer gpa.free(raw);

    const data = try Data.parse(gpa, raw, 10);

    const one = data.partOne();
    const two = data.partTwo();
    log.info("part one: {d}", .{one});
    log.info("part two: {d}", .{two});
}
