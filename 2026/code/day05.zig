const std = @import("std");
const Io = std.Io;

const log = std.log.scoped(.app);

// limit file size to 1 MiB
const file_size_limit = 1024 * 1024;
// file with data
const filename = "../data/day05.txt";

const Command = enum { append, multiply, divide, replace, octal, backspace };
const Button = struct { cmd: Command, arg1: ?u4 = null, arg2: ?u4 = null };

const Data = struct {
    buttons: []Button,

    fn detect(slice: []const u8) !Button {
        return switch (slice[0]) {
            '*', '/' => Button{
                .cmd = if (slice[0] == '*') .multiply else .divide,
                .arg1 = try std.fmt.parseInt(u4, slice[1..], 10),
            },
            'o' => Button{ .cmd = .octal },
            'b' => Button{ .cmd = .backspace },
            else => {
                const sep = std.mem.findScalar(u8, slice, '-');
                if (sep == null) {
                    return Button{
                        .cmd = .append,
                        .arg1 = try std.fmt.parseInt(u4, slice, 10),
                    };
                }
                return Button{
                    .cmd = .replace,
                    .arg1 = try std.fmt.parseInt(u4, slice[0..sep.?], 10),
                    .arg2 = try std.fmt.parseInt(u4, slice[sep.? + 2 ..], 10),
                };
            },
        };
    }

    pub fn parse(gpa: std.mem.Allocator, data: []const u8) !Data {
        const count = std.mem.countScalar(u8, data, ' ') + 1;

        var buttons = try gpa.alloc(Button, count);
        errdefer gpa.free(buttons);

        var last: usize = 0;
        for (0..count) |index| {
            const begin = std.mem.findScalarPos(u8, data, last, '[');
            if (begin == null) break;
            const end = std.mem.findScalarPos(u8, data, begin.?, ']');
            if (end == null) break;

            buttons[index] = try detect(data[begin.? + 1 .. end.?]);

            last = begin.? + 1;
        }

        return Data{ .buttons = buttons };
    }

    fn decimalToOctal(value: u64) u64 {
        if (value == 0) return 0;

        var intermediate: u64 = 0;
        var current = value;
        while (current > 0) {
            intermediate = intermediate * 10 + (current % 8);
            current /= 8;
        }

        var result: u64 = 0;
        const steps = std.math.log(u64, 8, value) + 1;
        for (0..steps) |_| {
            result = result * 10 + (intermediate % 10);
            intermediate /= 10;
        }
        return result;
    }

    fn replace(value: u64, from: u4, to: u4) u64 {
        if (value == 0) {
            if (from == 0) return to;
            return value;
        }

        const steps = std.math.log(u64, 10, value) + 1;

        var intermediate: u64 = 0;
        var current = value;
        for (0..steps) |_| {
            var digit: u4 = @intCast(current % 10);
            if (digit == from) {
                digit = to;
            }
            intermediate = intermediate * 10 + digit;
            current /= 10;
        }

        var result: u64 = 0;
        for (0..steps) |_| {
            result = result * 10 + (intermediate % 10);
            intermediate /= 10;
        }

        return result;
    }

    fn apply(button: Button, state: u64, max_state: u64) u64 {
        const new_state: u64 = switch (button.cmd) {
            .append => state * 10 + button.arg1.?,
            .multiply => state * button.arg1.?,
            .divide => @divTrunc(state, button.arg1.?),
            .replace => replace(state, button.arg1.?, button.arg2.?),
            .octal => decimalToOctal(state),
            .backspace => @divTrunc(state, 10),
        };
        if (new_state < max_state) {
            return new_state;
        }
        return state;
    }

    fn traverse(self: Data, gpa: std.mem.Allocator, max_depth: usize, max_state: u64) !u64 {
        const Value = u64;
        const Depth = u8;

        var visited = std.AutoHashMap(Value, Depth).init(gpa);
        defer visited.deinit();

        var queue = try std.Deque(Value).initCapacity(gpa, 10);
        defer queue.deinit(gpa);

        try visited.put(0, 0);
        try queue.pushBack(gpa, 0);

        while (queue.len > 0) {
            const candidate = queue.popFront().?;
            const depth = visited.get(candidate).?;
            if (max_depth > 0 and depth == max_depth) {
                break;
            }

            for (self.buttons) |button| {
                const new_value = apply(button, candidate, max_state);
                if (!visited.contains(new_value)) {
                    try queue.pushBack(gpa, new_value);
                    try visited.put(new_value, depth + 1);
                }
            }
        }

        var result: u64 = 0;
        var iterator = visited.keyIterator();
        while (iterator.next()) |value| {
            result += value.*;
        }
        return result;
    }

    pub fn partOne(self: Data, gpa: std.mem.Allocator) !u64 {
        return try self.traverse(gpa, 3, std.math.maxInt(u64));
    }

    pub fn partTwo(self: Data, gpa: std.mem.Allocator) !u64 {
        return try self.traverse(gpa, 0, 10_000);
    }

    pub fn deinit(self: *Data, gpa: std.mem.Allocator) void {
        gpa.free(self.buttons);
    }
};

test "part one and two test" {
    std.testing.log_level = .debug;
    const gpa = std.testing.allocator;

    const buttons = "[9] [*9] [/2] [1->9] [oct] [bksp]";
    var data = try Data.parse(gpa, buttons);
    defer data.deinit(gpa);

    try std.testing.expectEqualSlices(Button, &[_]Button{
        Button{ .cmd = .append, .arg1 = 9 },
        Button{ .cmd = .multiply, .arg1 = 9 },
        Button{ .cmd = .divide, .arg1 = 2 },
        Button{ .cmd = .replace, .arg1 = 1, .arg2 = 9 },
        Button{ .cmd = .octal },
        Button{ .cmd = .backspace },
    }, data.buttons);
    try std.testing.expectEqual(4268, try data.partOne(gpa));
    try std.testing.expectEqual(35332647, try data.partTwo(gpa));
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

    try std.testing.expectEqualSlices(Button, &[_]Button{
        Button{ .cmd = .divide, .arg1 = 3 },
        Button{ .cmd = .multiply, .arg1 = 5 },
        Button{ .cmd = .multiply, .arg1 = 8 },
        Button{ .cmd = .backspace },
        Button{ .cmd = .append, .arg1 = 9 },
        Button{ .cmd = .replace, .arg1 = 1, .arg2 = 9 },
        Button{ .cmd = .append, .arg1 = 2 },
        Button{ .cmd = .octal },
        Button{ .cmd = .replace, .arg1 = 0, .arg2 = 3 },
    }, data.buttons);
    try std.testing.expectEqual(17676, try data.partOne(gpa));
    try std.testing.expectEqual(40180768, try data.partTwo(gpa));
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

    log.info("part one: {d}", .{try data.partOne(gpa)});
    log.info("part two: {d}", .{try data.partTwo(gpa)});
}
