// Zig bindings for oxc_ast
// These extern structs match the repr(C) structs from oxc_ast

const std = @import("std");

/// Opaque pointer to an oxc Program
/// The actual structure is managed by the Rust side
pub const Program = opaque {};

/// Represents a source span in the parsed code
pub const Span = extern struct {
    start: u32,
    end: u32,
};

/// Source type information
pub const SourceType = extern struct {
    language: Language,
    module_kind: ModuleKind,
    variant: LanguageVariant,
};

pub const Language = enum(u8) {
    javascript = 0,
    typescript = 1,
    typescript_definition = 2,
};

pub const ModuleKind = enum(u8) {
    script = 0,
    module = 1,
    unambiguous = 2,
};

pub const LanguageVariant = enum(u8) {
    standard = 0,
    jsx = 1,
};
