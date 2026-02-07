// Zig bindings for oxc_parser
// High-level API wrapping the C ABI

const std = @import("std");
const oxc_ast = @import("oxc_ast");

/// Parse result from the Rust oxc_parser
const ParseResult = extern struct {
    success: bool,
    error_message: [*c]const u8,
    error_message_len: usize,
    program_ptr: ?*const oxc_ast.Program,
};

/// Parse JavaScript/TypeScript source code
extern "c" fn oxc_parse(
    source_ptr: [*c]const u8,
    source_len: usize,
    is_typescript: bool,
    is_jsx: bool,
) ?*ParseResult;

/// Free a ParseResult
extern "c" fn free_parse_result(result_ptr: ?*ParseResult) void;

/// Error that can occur during parsing
pub const ParseError = error{
    ParseFailed,
    OutOfMemory,
};

/// Result of parsing source code
pub const Parser = struct {
    result_ptr: *ParseResult,

    /// Parse source code and return a Parser instance
    pub fn parse(source: []const u8, options: ParseOptions) ParseError!Parser {
        const result_ptr = oxc_parse(
            source.ptr,
            source.len,
            options.is_typescript,
            options.is_jsx,
        ) orelse return error.OutOfMemory;

        if (!result_ptr.success) {
            return error.ParseFailed;
        }

        return Parser{ .result_ptr = result_ptr };
    }

    /// Get the parsed program
    pub fn program(self: Parser) *const oxc_ast.Program {
        return self.result_ptr.program_ptr orelse unreachable;
    }

    /// Get the parsed program as a wrapper with helper methods
    pub fn programWrapper(self: Parser) oxc_ast.ProgramWrapper {
        return oxc_ast.ProgramWrapper{ .ptr = self.program() };
    }

    /// Get error message if parsing failed
    pub fn errorMessage(self: Parser, allocator: std.mem.Allocator) ![]const u8 {
        if (self.result_ptr.success) {
            return "";
        }
        const msg = self.result_ptr.error_message[0..self.result_ptr.error_message_len];
        return try allocator.dupe(u8, msg);
    }

    /// Free the parser and its resources
    pub fn deinit(self: Parser) void {
        free_parse_result(self.result_ptr);
    }
};

/// Options for parsing
pub const ParseOptions = struct {
    is_typescript: bool = false,
    is_jsx: bool = false,
};

/// Parse JavaScript source code
pub fn parseJavaScript(source: []const u8) ParseError!Parser {
    return Parser.parse(source, .{
        .is_typescript = false,
        .is_jsx = false,
    });
}

/// Parse TypeScript source code
pub fn parseTypeScript(source: []const u8) ParseError!Parser {
    return Parser.parse(source, .{
        .is_typescript = true,
        .is_jsx = false,
    });
}

/// Parse JSX source code
pub fn parseJSX(source: []const u8) ParseError!Parser {
    return Parser.parse(source, .{
        .is_typescript = false,
        .is_jsx = true,
    });
}

/// Parse TSX source code
pub fn parseTSX(source: []const u8) ParseError!Parser {
    return Parser.parse(source, .{
        .is_typescript = true,
        .is_jsx = true,
    });
}
