// Zig bindings for oxc_ast
// Comprehensive AST type definitions matching the Rust C ABI

const std = @import("std");

// ============================================================================
// Core Types
// ============================================================================

/// Opaque pointer to an oxc Program
pub const Program = opaque {};

/// Opaque pointer to a Statement
pub const Statement = opaque {};

/// Opaque pointer to an Expression
pub const Expression = opaque {};

/// Opaque pointer to a VariableDeclaration
pub const VariableDeclaration = opaque {};

/// Opaque pointer to a VariableDeclarator
pub const VariableDeclarator = opaque {};

/// Opaque pointer to a Function
pub const Function = opaque {};

/// Opaque pointer to a TSInterfaceDeclaration
pub const TSInterfaceDeclaration = opaque {};

/// Opaque pointer to a TSEnumDeclaration
pub const TSEnumDeclaration = opaque {};

/// Opaque pointer to an ExpressionStatement
pub const ExpressionStatement = opaque {};

// ============================================================================
// Value Types
// ============================================================================

/// Represents a source span in the parsed code
pub const Span = extern struct {
    start: u32,
    end: u32,
};

/// String view for accessing text from the Rust side
pub const StringView = extern struct {
    ptr: [*c]const u8,
    len: usize,

    pub fn toSlice(self: StringView) ?[]const u8 {
        if (self.ptr == null) {
            return null;
        }
        return self.ptr[0..self.len];
    }

    pub fn toString(self: StringView, allocator: std.mem.Allocator) !?[]const u8 {
        const slice = self.toSlice() orelse return null;
        return try allocator.dupe(u8, slice);
    }
};

// ============================================================================
// Enums
// ============================================================================

pub const StatementType = enum(c_int) {
    BlockStatement,
    BreakStatement,
    ContinueStatement,
    DebuggerStatement,
    DoWhileStatement,
    EmptyStatement,
    ExpressionStatement,
    ForInStatement,
    ForOfStatement,
    ForStatement,
    IfStatement,
    LabeledStatement,
    ReturnStatement,
    SwitchStatement,
    ThrowStatement,
    TryStatement,
    WhileStatement,
    WithStatement,

    // Declarations
    VariableDeclaration,
    FunctionDeclaration,
    ClassDeclaration,

    // Module
    ImportDeclaration,
    ExportAllDeclaration,
    ExportDefaultDeclaration,
    ExportNamedDeclaration,

    // TypeScript
    TSTypeAliasDeclaration,
    TSInterfaceDeclaration,
    TSEnumDeclaration,
    TSModuleDeclaration,
    TSImportEqualsDeclaration,
};

pub const ExpressionType = enum(c_int) {
    BooleanLiteral,
    NullLiteral,
    NumericLiteral,
    BigIntLiteral,
    RegExpLiteral,
    StringLiteral,
    TemplateLiteral,

    Identifier,
    MetaProperty,
    Super,

    ArrayExpression,
    ArrowFunctionExpression,
    AssignmentExpression,
    AwaitExpression,
    BinaryExpression,
    CallExpression,
    ChainExpression,
    ClassExpression,
    ConditionalExpression,
    FunctionExpression,
    ImportExpression,
    LogicalExpression,
    NewExpression,
    ObjectExpression,
    ParenthesizedExpression,
    SequenceExpression,
    TaggedTemplateExpression,
    ThisExpression,
    UnaryExpression,
    UpdateExpression,
    YieldExpression,
    PrivateInExpression,

    JSXElement,
    JSXFragment,

    TSAsExpression,
    TSSatisfiesExpression,
    TSTypeAssertion,
    TSNonNullExpression,
    TSInstantiationExpression,
};

pub const VariableDeclarationKind = enum(c_int) {
    Var,
    Const,
    Let,
    Using,
    AwaitUsing,
};

pub const BindingPatternKind = enum(c_int) {
    BindingIdentifier,
    ObjectPattern,
    ArrayPattern,
    AssignmentPattern,
};

// ============================================================================
// Extern Function Declarations
// ============================================================================

// Program functions
extern "c" fn oxc_program_body_len(program: *const Program) usize;
extern "c" fn oxc_program_body_at(program: *const Program, index: usize) ?*const Statement;
extern "c" fn oxc_program_span(program: *const Program) Span;

// Statement functions
extern "c" fn oxc_statement_type(stmt: *const Statement) StatementType;
extern "c" fn oxc_statement_span(stmt: *const Statement) Span;
extern "c" fn oxc_statement_as_variable_declaration(stmt: *const Statement) ?*const VariableDeclaration;
extern "c" fn oxc_statement_as_function_declaration(stmt: *const Statement) ?*const Function;
extern "c" fn oxc_statement_as_interface_declaration(stmt: *const Statement) ?*const TSInterfaceDeclaration;
extern "c" fn oxc_statement_as_enum_declaration(stmt: *const Statement) ?*const TSEnumDeclaration;
extern "c" fn oxc_statement_as_expression_statement(stmt: *const Statement) ?*const ExpressionStatement;

// VariableDeclaration functions
extern "c" fn oxc_variable_declaration_kind(decl: *const VariableDeclaration) VariableDeclarationKind;
extern "c" fn oxc_variable_declaration_declarators_len(decl: *const VariableDeclaration) usize;
extern "c" fn oxc_variable_declaration_declarator_at(decl: *const VariableDeclaration, index: usize) ?*const VariableDeclarator;

// VariableDeclarator functions
extern "c" fn oxc_variable_declarator_id_kind(declarator: *const VariableDeclarator) BindingPatternKind;
extern "c" fn oxc_variable_declarator_name(declarator: *const VariableDeclarator) StringView;
extern "c" fn oxc_variable_declarator_has_init(declarator: *const VariableDeclarator) bool;
extern "c" fn oxc_variable_declarator_init(declarator: *const VariableDeclarator) ?*const Expression;

// Function functions
extern "c" fn oxc_function_name(func: *const Function) StringView;
extern "c" fn oxc_function_params_len(func: *const Function) usize;
extern "c" fn oxc_function_is_async(func: *const Function) bool;
extern "c" fn oxc_function_is_generator(func: *const Function) bool;
extern "c" fn oxc_function_body_len(func: *const Function) usize;

// TypeScript interface functions
extern "c" fn oxc_interface_declaration_name(decl: *const TSInterfaceDeclaration) StringView;
extern "c" fn oxc_interface_declaration_body_len(decl: *const TSInterfaceDeclaration) usize;

// TypeScript enum functions
extern "c" fn oxc_enum_declaration_name(decl: *const TSEnumDeclaration) StringView;
extern "c" fn oxc_enum_declaration_members_len(decl: *const TSEnumDeclaration) usize;

// Expression functions
extern "c" fn oxc_expression_type(expr: *const Expression) ExpressionType;
extern "c" fn oxc_expression_as_numeric_literal(expr: *const Expression) f64;
extern "c" fn oxc_expression_as_string_literal(expr: *const Expression) StringView;
extern "c" fn oxc_expression_as_boolean_literal(expr: *const Expression) bool;
extern "c" fn oxc_expression_as_identifier(expr: *const Expression) StringView;

// ExpressionStatement functions
extern "c" fn oxc_expression_statement_expression(expr_stmt: *const ExpressionStatement) ?*const Expression;

// ============================================================================
// Zig Wrapper API
// ============================================================================

/// Program wrapper with helpful methods
pub const ProgramWrapper = struct {
    ptr: *const Program,

    pub fn bodyLen(self: ProgramWrapper) usize {
        return oxc_program_body_len(self.ptr);
    }

    pub fn bodyAt(self: ProgramWrapper, index: usize) ?StatementWrapper {
        const stmt = oxc_program_body_at(self.ptr, index) orelse return null;
        return StatementWrapper{ .ptr = stmt };
    }

    pub fn span(self: ProgramWrapper) Span {
        return oxc_program_span(self.ptr);
    }

    pub fn iterateStatements(self: ProgramWrapper) StatementIterator {
        return StatementIterator{
            .program = self,
            .index = 0,
            .len = self.bodyLen(),
        };
    }
};

pub const StatementIterator = struct {
    program: ProgramWrapper,
    index: usize,
    len: usize,

    pub fn next(self: *StatementIterator) ?StatementWrapper {
        if (self.index >= self.len) return null;
        const stmt = self.program.bodyAt(self.index);
        self.index += 1;
        return stmt;
    }
};

/// Statement wrapper with helpful methods
pub const StatementWrapper = struct {
    ptr: *const Statement,

    pub fn getType(self: StatementWrapper) StatementType {
        return oxc_statement_type(self.ptr);
    }

    pub fn span(self: StatementWrapper) Span {
        return oxc_statement_span(self.ptr);
    }

    pub fn asVariableDeclaration(self: StatementWrapper) ?VariableDeclarationWrapper {
        const decl = oxc_statement_as_variable_declaration(self.ptr) orelse return null;
        return VariableDeclarationWrapper{ .ptr = decl };
    }

    pub fn asFunctionDeclaration(self: StatementWrapper) ?FunctionWrapper {
        const func = oxc_statement_as_function_declaration(self.ptr) orelse return null;
        return FunctionWrapper{ .ptr = func };
    }

    pub fn asInterfaceDeclaration(self: StatementWrapper) ?InterfaceDeclarationWrapper {
        const decl = oxc_statement_as_interface_declaration(self.ptr) orelse return null;
        return InterfaceDeclarationWrapper{ .ptr = decl };
    }

    pub fn asEnumDeclaration(self: StatementWrapper) ?EnumDeclarationWrapper {
        const decl = oxc_statement_as_enum_declaration(self.ptr) orelse return null;
        return EnumDeclarationWrapper{ .ptr = decl };
    }

    pub fn asExpressionStatement(self: StatementWrapper) ?ExpressionStatementWrapper {
        const expr_stmt = oxc_statement_as_expression_statement(self.ptr) orelse return null;
        return ExpressionStatementWrapper{ .ptr = expr_stmt };
    }
};

/// VariableDeclaration wrapper
pub const VariableDeclarationWrapper = struct {
    ptr: *const VariableDeclaration,

    pub fn kind(self: VariableDeclarationWrapper) VariableDeclarationKind {
        return oxc_variable_declaration_kind(self.ptr);
    }

    pub fn declaratorsLen(self: VariableDeclarationWrapper) usize {
        return oxc_variable_declaration_declarators_len(self.ptr);
    }

    pub fn declaratorAt(self: VariableDeclarationWrapper, index: usize) ?VariableDeclaratorWrapper {
        const declarator = oxc_variable_declaration_declarator_at(self.ptr, index) orelse return null;
        return VariableDeclaratorWrapper{ .ptr = declarator };
    }
};

/// VariableDeclarator wrapper
pub const VariableDeclaratorWrapper = struct {
    ptr: *const VariableDeclarator,

    pub fn idKind(self: VariableDeclaratorWrapper) BindingPatternKind {
        return oxc_variable_declarator_id_kind(self.ptr);
    }

    pub fn name(self: VariableDeclaratorWrapper) StringView {
        return oxc_variable_declarator_name(self.ptr);
    }

    pub fn hasInit(self: VariableDeclaratorWrapper) bool {
        return oxc_variable_declarator_has_init(self.ptr);
    }

    pub fn init(self: VariableDeclaratorWrapper) ?ExpressionWrapper {
        const expr = oxc_variable_declarator_init(self.ptr) orelse return null;
        return ExpressionWrapper{ .ptr = expr };
    }
};

/// Function wrapper
pub const FunctionWrapper = struct {
    ptr: *const Function,

    pub fn name(self: FunctionWrapper) StringView {
        return oxc_function_name(self.ptr);
    }

    pub fn paramsLen(self: FunctionWrapper) usize {
        return oxc_function_params_len(self.ptr);
    }

    pub fn isAsync(self: FunctionWrapper) bool {
        return oxc_function_is_async(self.ptr);
    }

    pub fn isGenerator(self: FunctionWrapper) bool {
        return oxc_function_is_generator(self.ptr);
    }

    pub fn bodyLen(self: FunctionWrapper) usize {
        return oxc_function_body_len(self.ptr);
    }
};

/// TypeScript interface declaration wrapper
pub const InterfaceDeclarationWrapper = struct {
    ptr: *const TSInterfaceDeclaration,

    pub fn name(self: InterfaceDeclarationWrapper) StringView {
        return oxc_interface_declaration_name(self.ptr);
    }

    pub fn bodyLen(self: InterfaceDeclarationWrapper) usize {
        return oxc_interface_declaration_body_len(self.ptr);
    }
};

/// TypeScript enum declaration wrapper
pub const EnumDeclarationWrapper = struct {
    ptr: *const TSEnumDeclaration,

    pub fn name(self: EnumDeclarationWrapper) StringView {
        return oxc_enum_declaration_name(self.ptr);
    }

    pub fn membersLen(self: EnumDeclarationWrapper) usize {
        return oxc_enum_declaration_members_len(self.ptr);
    }
};

/// Expression wrapper
pub const ExpressionWrapper = struct {
    ptr: *const Expression,

    pub fn getType(self: ExpressionWrapper) ExpressionType {
        return oxc_expression_type(self.ptr);
    }

    pub fn asNumericLiteral(self: ExpressionWrapper) f64 {
        return oxc_expression_as_numeric_literal(self.ptr);
    }

    pub fn asStringLiteral(self: ExpressionWrapper) StringView {
        return oxc_expression_as_string_literal(self.ptr);
    }

    pub fn asBooleanLiteral(self: ExpressionWrapper) bool {
        return oxc_expression_as_boolean_literal(self.ptr);
    }

    pub fn asIdentifier(self: ExpressionWrapper) StringView {
        return oxc_expression_as_identifier(self.ptr);
    }
};

/// ExpressionStatement wrapper
pub const ExpressionStatementWrapper = struct {
    ptr: *const ExpressionStatement,

    pub fn expression(self: ExpressionStatementWrapper) ?ExpressionWrapper {
        const expr = oxc_expression_statement_expression(self.ptr) orelse return null;
        return ExpressionWrapper{ .ptr = expr };
    }
};
