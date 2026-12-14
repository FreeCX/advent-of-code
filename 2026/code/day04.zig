const std = @import("std");
const Io = std.Io;

const log = std.log.scoped(.app);

// limit file size to 1 MiB
const file_size_limit = 1024 * 1024;
// file with data
const filename = "../data/day04.txt";

const alphabet_size = "?roygbv".len;
const BarcodeList = std.ArrayList([]u8);
const String = std.ArrayList(u8);

const Data = struct {
    barcodes: BarcodeList,
    oneline: String,

    pub fn parse(gpa: std.mem.Allocator, data: []const u8, capacity: usize) !Data {
        var barcodes: BarcodeList = try .initCapacity(gpa, capacity);
        errdefer barcodes.deinit(gpa);

        var oneline: String = try .initCapacity(gpa, capacity);
        errdefer oneline.deinit(gpa);

        var iterator = std.mem.splitScalar(u8, data, '\n');
        while (iterator.next()) |barcode| {
            if (barcode.len == 0) continue;

            const duped = try gpa.dupe(u8, barcode);
            errdefer gpa.free(duped);

            try barcodes.append(gpa, duped);
            try oneline.appendSlice(gpa, duped);
        }

        return Data{ .barcodes = barcodes, .oneline = oneline };
    }

    fn remap(code: u8) u8 {
        return switch (code) {
            '?' => 0,
            'r' => 1,
            'o' => 2,
            'y' => 3,
            'g' => 4,
            'b' => 5,
            'v' => 6,
            else => unreachable,
        };
    }

    fn countUniqueWithStep(barcode: []u8, start: usize, step: usize) usize {
        var unique: [alphabet_size]bool = @splat(false);

        var index: usize = start;
        while (index < barcode.len) {
            unique[remap(barcode[index])] = true;
            index += step;
        }

        var result: usize = 0;
        for (1..unique.len) |pos| {
            if (unique[pos]) {
                result += 1;
            }
        }
        return result;
    }

    fn checkVariant(barcode: []u8, n: usize) bool {
        for (0..n) |i| {
            if (countUniqueWithStep(barcode, i, n) > 1) {
                return false;
            }
        }
        return true;
    }

    fn calculateOne(barcode: []u8) usize {
        var unique: [alphabet_size]bool = @splat(false);
        for (barcode) |item| {
            unique[remap(item)] = true;
        }

        var unique_count: usize = 0;
        for (1..unique.len) |index| {
            if (unique[index]) {
                unique_count += 1;
            }
        }
        if (unique_count <= 1) {
            return 1;
        }

        for (2..barcode.len) |i| {
            if (checkVariant(barcode, i)) {
                return i;
            }
        }

        return barcode.len;
    }

    pub fn partOne(self: Data) u64 {
        var result: u64 = 0;
        for (self.barcodes.items) |barcode| {
            result += calculateOne(barcode);
        }
        return result;
    }

    pub fn partTwo(self: Data) u64 {
        return calculateOne(self.oneline.items);
    }

    pub fn deinit(self: *Data, gpa: std.mem.Allocator) void {
        for (self.barcodes.items) |item| {
            gpa.free(item);
        }
        self.barcodes.deinit(gpa);
        self.oneline.deinit(gpa);
    }
};

test "part one test" {
    std.testing.log_level = .debug;
    const gpa = std.testing.allocator;

    const instructions = "rgbrgbrgbr\n?rv\no??v???y\n??bg?v??\n??b?????\n???\n";

    var data = try Data.parse(gpa, instructions, 10);
    defer data.deinit(gpa);

    try std.testing.expectEqual(16, data.partOne());
}

test "part two test" {
    const gpa = std.testing.allocator;

    const instructions = "rro??\n?g\n?g???\n??r?????\n??g?\n??\nyy?v?o\n???v\nb?g??\n?y??v?or\n????r?o\n??\n?????\n?r??v?r\n";

    var data = try Data.parse(gpa, instructions, 10);
    defer data.deinit(gpa);

    try std.testing.expectEqual(16, data.partTwo());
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

    var data = try Data.parse(gpa, raw, 10);
    defer data.deinit(gpa);

    try std.testing.expectEqual(7754, data.partOne());
    try std.testing.expectEqual(1526, data.partTwo());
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

    var data = try Data.parse(gpa, raw, 10);
    defer data.deinit(gpa);

    log.info("part one: {d}", .{data.partOne()});
    log.info("part two: {d}", .{data.partTwo()});
}
