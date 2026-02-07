// C ABI for oxc_parser to be called from Zig
// Comprehensive AST access layer

use oxc_allocator::Allocator;
use oxc_ast::ast::*;
use oxc_parser::Parser;
use oxc_span::{GetSpan, Span as OxcSpan, SourceType};
use std::ptr;

// ============================================================================
// Core Types
// ============================================================================

#[repr(C)]
pub struct Span {
    pub start: u32,
    pub end: u32,
}

impl From<OxcSpan> for Span {
    fn from(span: OxcSpan) -> Self {
        Span {
            start: span.start,
            end: span.end,
        }
    }
}

#[repr(C)]
pub struct ParseResult {
    pub success: bool,
    pub error_message: *const u8,
    pub error_message_len: usize,
    pub program_ptr: *const Program<'static>,
}

// ============================================================================
// AST Node Type Enums
// ============================================================================

#[repr(C)]
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum StatementType {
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
}

#[repr(C)]
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum ExpressionType {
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
}

#[repr(C)]
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum VariableDeclarationKind {
    Var,
    Const,
    Let,
    Using,
    AwaitUsing,
}

#[repr(C)]
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum BindingPatternKind {
    BindingIdentifier,
    ObjectPattern,
    ArrayPattern,
    AssignmentPattern,
}

// ============================================================================
// String/Text Access
// ============================================================================

#[repr(C)]
pub struct StringView {
    pub ptr: *const u8,
    pub len: usize,
}

impl StringView {
    fn from_str(s: &str) -> Self {
        StringView {
            ptr: s.as_ptr(),
            len: s.len(),
        }
    }

    fn null() -> Self {
        StringView {
            ptr: ptr::null(),
            len: 0,
        }
    }
}

// ============================================================================
// Parsing Functions
// ============================================================================

/// Parse JavaScript/TypeScript source code
#[no_mangle]
pub unsafe extern "C" fn oxc_parse(
    source_ptr: *const u8,
    source_len: usize,
    is_typescript: bool,
    is_jsx: bool,
) -> *mut ParseResult {
    if source_ptr.is_null() {
        return ptr::null_mut();
    }

    let source = std::slice::from_raw_parts(source_ptr, source_len);
    let source_text = match std::str::from_utf8(source) {
        Ok(s) => s,
        Err(_) => return ptr::null_mut(),
    };

    let allocator = Box::new(Allocator::default());
    let allocator_ref: &'static Allocator = Box::leak(allocator);

    let mut source_type = SourceType::default();
    if is_typescript {
        source_type = source_type.with_typescript(true);
    }
    if is_jsx {
        source_type = source_type.with_jsx(true);
    }

    let parser_return = Parser::new(allocator_ref, source_text, source_type).parse();

    let result = if parser_return.errors.is_empty() {
        let program = Box::new(parser_return.program);
        let program_ptr = Box::into_raw(program);
        ParseResult {
            success: true,
            error_message: ptr::null(),
            error_message_len: 0,
            program_ptr: program_ptr as *const _,
        }
    } else {
        let error_msg = format!("{:?}", parser_return.errors);
        let error_bytes = error_msg.into_bytes().into_boxed_slice();
        let error_len = error_bytes.len();
        let error_ptr = Box::into_raw(error_bytes) as *const u8;

        ParseResult {
            success: false,
            error_message: error_ptr,
            error_message_len: error_len,
            program_ptr: ptr::null(),
        }
    };

    Box::into_raw(Box::new(result))
}

/// Free a ParseResult
#[no_mangle]
pub unsafe extern "C" fn free_parse_result(result_ptr: *mut ParseResult) {
    if result_ptr.is_null() {
        return;
    }

    let result = Box::from_raw(result_ptr);

    if !result.error_message.is_null() {
        let _ = Vec::from_raw_parts(
            result.error_message as *mut u8,
            result.error_message_len,
            result.error_message_len,
        );
    }

    if !result.program_ptr.is_null() {
        let _ = Box::from_raw(result.program_ptr as *mut Program);
    }
}

// ============================================================================
// Program Functions
// ============================================================================

/// Get the number of statements in the program body
#[no_mangle]
pub unsafe extern "C" fn oxc_program_body_len(program: *const Program) -> usize {
    if program.is_null() {
        return 0;
    }
    (*program).body.len()
}

/// Get a statement from the program body by index
#[no_mangle]
pub unsafe extern "C" fn oxc_program_body_at(
    program: *const Program,
    index: usize,
) -> *const Statement {
    if program.is_null() {
        return ptr::null();
    }
    (*program).body.get(index).map(|s| s as *const _).unwrap_or(ptr::null())
}

/// Get the span of the program
#[no_mangle]
pub unsafe extern "C" fn oxc_program_span(program: *const Program) -> Span {
    if program.is_null() {
        return Span { start: 0, end: 0 };
    }
    (*program).span.into()
}

// ============================================================================
// Statement Functions
// ============================================================================

/// Get the type of a statement
#[no_mangle]
pub unsafe extern "C" fn oxc_statement_type(stmt: *const Statement) -> StatementType {
    if stmt.is_null() {
        return StatementType::EmptyStatement;
    }

    match &*stmt {
        Statement::BlockStatement(_) => StatementType::BlockStatement,
        Statement::BreakStatement(_) => StatementType::BreakStatement,
        Statement::ContinueStatement(_) => StatementType::ContinueStatement,
        Statement::DebuggerStatement(_) => StatementType::DebuggerStatement,
        Statement::DoWhileStatement(_) => StatementType::DoWhileStatement,
        Statement::EmptyStatement(_) => StatementType::EmptyStatement,
        Statement::ExpressionStatement(_) => StatementType::ExpressionStatement,
        Statement::ForInStatement(_) => StatementType::ForInStatement,
        Statement::ForOfStatement(_) => StatementType::ForOfStatement,
        Statement::ForStatement(_) => StatementType::ForStatement,
        Statement::IfStatement(_) => StatementType::IfStatement,
        Statement::LabeledStatement(_) => StatementType::LabeledStatement,
        Statement::ReturnStatement(_) => StatementType::ReturnStatement,
        Statement::SwitchStatement(_) => StatementType::SwitchStatement,
        Statement::ThrowStatement(_) => StatementType::ThrowStatement,
        Statement::TryStatement(_) => StatementType::TryStatement,
        Statement::WhileStatement(_) => StatementType::WhileStatement,
        Statement::WithStatement(_) => StatementType::WithStatement,

        Statement::VariableDeclaration(_) => StatementType::VariableDeclaration,
        Statement::FunctionDeclaration(_) => StatementType::FunctionDeclaration,
        Statement::ClassDeclaration(_) => StatementType::ClassDeclaration,

        Statement::ImportDeclaration(_) => StatementType::ImportDeclaration,
        Statement::ExportAllDeclaration(_) => StatementType::ExportAllDeclaration,
        Statement::ExportDefaultDeclaration(_) => StatementType::ExportDefaultDeclaration,
        Statement::ExportNamedDeclaration(_) => StatementType::ExportNamedDeclaration,

        Statement::TSTypeAliasDeclaration(_) => StatementType::TSTypeAliasDeclaration,
        Statement::TSInterfaceDeclaration(_) => StatementType::TSInterfaceDeclaration,
        Statement::TSEnumDeclaration(_) => StatementType::TSEnumDeclaration,
        Statement::TSModuleDeclaration(_) => StatementType::TSModuleDeclaration,
        Statement::TSImportEqualsDeclaration(_) => StatementType::TSImportEqualsDeclaration,

        _ => StatementType::EmptyStatement,
    }
}

/// Get the span of a statement
#[no_mangle]
pub unsafe extern "C" fn oxc_statement_span(stmt: *const Statement) -> Span {
    if stmt.is_null() {
        return Span { start: 0, end: 0 };
    }
    GetSpan::span(&*stmt).into()
}

// ============================================================================
// Variable Declaration Functions
// ============================================================================

/// Cast statement to variable declaration (returns null if not a variable declaration)
#[no_mangle]
pub unsafe extern "C" fn oxc_statement_as_variable_declaration(
    stmt: *const Statement,
) -> *const VariableDeclaration {
    if stmt.is_null() {
        return ptr::null();
    }

    match &*stmt {
        Statement::VariableDeclaration(decl) => decl.as_ref() as *const _,
        _ => ptr::null(),
    }
}

/// Get the kind of variable declaration (var, let, const, etc.)
#[no_mangle]
pub unsafe extern "C" fn oxc_variable_declaration_kind(
    decl: *const VariableDeclaration,
) -> VariableDeclarationKind {
    if decl.is_null() {
        return VariableDeclarationKind::Var;
    }

    match (*decl).kind {
        oxc_ast::ast::VariableDeclarationKind::Var => VariableDeclarationKind::Var,
        oxc_ast::ast::VariableDeclarationKind::Const => VariableDeclarationKind::Const,
        oxc_ast::ast::VariableDeclarationKind::Let => VariableDeclarationKind::Let,
        oxc_ast::ast::VariableDeclarationKind::Using => VariableDeclarationKind::Using,
        oxc_ast::ast::VariableDeclarationKind::AwaitUsing => VariableDeclarationKind::AwaitUsing,
    }
}

/// Get the number of declarators in a variable declaration
#[no_mangle]
pub unsafe extern "C" fn oxc_variable_declaration_declarators_len(
    decl: *const VariableDeclaration,
) -> usize {
    if decl.is_null() {
        return 0;
    }
    (*decl).declarations.len()
}

/// Get a declarator by index
#[no_mangle]
pub unsafe extern "C" fn oxc_variable_declaration_declarator_at(
    decl: *const VariableDeclaration,
    index: usize,
) -> *const VariableDeclarator {
    if decl.is_null() {
        return ptr::null();
    }
    (*decl).declarations.get(index).map(|d| d as *const _).unwrap_or(ptr::null())
}

// ============================================================================
// Variable Declarator Functions
// ============================================================================

/// Get the binding pattern kind of a declarator
#[no_mangle]
pub unsafe extern "C" fn oxc_variable_declarator_id_kind(
    declarator: *const VariableDeclarator,
) -> BindingPatternKind {
    if declarator.is_null() {
        return BindingPatternKind::BindingIdentifier;
    }

    match &(*declarator).id.kind {
        oxc_ast::ast::BindingPatternKind::BindingIdentifier(_) => BindingPatternKind::BindingIdentifier,
        oxc_ast::ast::BindingPatternKind::ObjectPattern(_) => BindingPatternKind::ObjectPattern,
        oxc_ast::ast::BindingPatternKind::ArrayPattern(_) => BindingPatternKind::ArrayPattern,
        oxc_ast::ast::BindingPatternKind::AssignmentPattern(_) => BindingPatternKind::AssignmentPattern,
    }
}

/// Get the identifier name from a binding identifier
#[no_mangle]
pub unsafe extern "C" fn oxc_variable_declarator_name(
    declarator: *const VariableDeclarator,
) -> StringView {
    if declarator.is_null() {
        return StringView::null();
    }

    match &(*declarator).id.kind {
        oxc_ast::ast::BindingPatternKind::BindingIdentifier(id) => StringView::from_str(&id.name),
        _ => StringView::null(),
    }
}

/// Check if declarator has an initializer
#[no_mangle]
pub unsafe extern "C" fn oxc_variable_declarator_has_init(
    declarator: *const VariableDeclarator,
) -> bool {
    if declarator.is_null() {
        return false;
    }
    (*declarator).init.is_some()
}

/// Get the initializer expression
#[no_mangle]
pub unsafe extern "C" fn oxc_variable_declarator_init(
    declarator: *const VariableDeclarator,
) -> *const Expression {
    if declarator.is_null() {
        return ptr::null();
    }
    (*declarator).init.as_ref().map(|e| e as *const _).unwrap_or(ptr::null())
}

// ============================================================================
// Function Declaration Functions
// ============================================================================

/// Cast statement to function declaration
#[no_mangle]
pub unsafe extern "C" fn oxc_statement_as_function_declaration(
    stmt: *const Statement,
) -> *const Function {
    if stmt.is_null() {
        return ptr::null();
    }

    match &*stmt {
        Statement::FunctionDeclaration(func) => func.as_ref() as *const _,
        _ => ptr::null(),
    }
}

/// Get function name
#[no_mangle]
pub unsafe extern "C" fn oxc_function_name(func: *const Function) -> StringView {
    if func.is_null() {
        return StringView::null();
    }

    (*func).id.as_ref().map(|id| StringView::from_str(&id.name)).unwrap_or_else(StringView::null)
}

/// Get the number of function parameters
#[no_mangle]
pub unsafe extern "C" fn oxc_function_params_len(func: *const Function) -> usize {
    if func.is_null() {
        return 0;
    }
    (*func).params.items.len()
}

/// Check if function is async
#[no_mangle]
pub unsafe extern "C" fn oxc_function_is_async(func: *const Function) -> bool {
    if func.is_null() {
        return false;
    }
    (*func).r#async
}

/// Check if function is a generator
#[no_mangle]
pub unsafe extern "C" fn oxc_function_is_generator(func: *const Function) -> bool {
    if func.is_null() {
        return false;
    }
    (*func).generator
}

/// Get function body statement count
#[no_mangle]
pub unsafe extern "C" fn oxc_function_body_len(func: *const Function) -> usize {
    if func.is_null() {
        return 0;
    }
    (*func).body.as_ref().map(|b| b.statements.len()).unwrap_or(0)
}

// ============================================================================
// TypeScript Interface Declaration Functions
// ============================================================================

/// Cast statement to interface declaration
#[no_mangle]
pub unsafe extern "C" fn oxc_statement_as_interface_declaration(
    stmt: *const Statement,
) -> *const TSInterfaceDeclaration {
    if stmt.is_null() {
        return ptr::null();
    }

    match &*stmt {
        Statement::TSInterfaceDeclaration(decl) => decl.as_ref() as *const _,
        _ => ptr::null(),
    }
}

/// Get interface name
#[no_mangle]
pub unsafe extern "C" fn oxc_interface_declaration_name(
    decl: *const TSInterfaceDeclaration,
) -> StringView {
    if decl.is_null() {
        return StringView::null();
    }
    StringView::from_str(&(*decl).id.name)
}

/// Get the number of interface body properties
#[no_mangle]
pub unsafe extern "C" fn oxc_interface_declaration_body_len(
    decl: *const TSInterfaceDeclaration,
) -> usize {
    if decl.is_null() {
        return 0;
    }
    (*decl).body.body.len()
}

// ============================================================================
// TypeScript Enum Declaration Functions
// ============================================================================

/// Cast statement to enum declaration
#[no_mangle]
pub unsafe extern "C" fn oxc_statement_as_enum_declaration(
    stmt: *const Statement,
) -> *const TSEnumDeclaration {
    if stmt.is_null() {
        return ptr::null();
    }

    match &*stmt {
        Statement::TSEnumDeclaration(decl) => decl.as_ref() as *const _,
        _ => ptr::null(),
    }
}

/// Get enum name
#[no_mangle]
pub unsafe extern "C" fn oxc_enum_declaration_name(
    decl: *const TSEnumDeclaration,
) -> StringView {
    if decl.is_null() {
        return StringView::null();
    }
    StringView::from_str(&(*decl).id.name)
}

/// Get the number of enum members
#[no_mangle]
pub unsafe extern "C" fn oxc_enum_declaration_members_len(
    decl: *const TSEnumDeclaration,
) -> usize {
    if decl.is_null() {
        return 0;
    }
    (*decl).members.len()
}

// ============================================================================
// Expression Functions
// ============================================================================

/// Get the type of an expression
#[no_mangle]
pub unsafe extern "C" fn oxc_expression_type(expr: *const Expression) -> ExpressionType {
    if expr.is_null() {
        return ExpressionType::NullLiteral;
    }

    match &*expr {
        Expression::BooleanLiteral(_) => ExpressionType::BooleanLiteral,
        Expression::NullLiteral(_) => ExpressionType::NullLiteral,
        Expression::NumericLiteral(_) => ExpressionType::NumericLiteral,
        Expression::BigIntLiteral(_) => ExpressionType::BigIntLiteral,
        Expression::RegExpLiteral(_) => ExpressionType::RegExpLiteral,
        Expression::StringLiteral(_) => ExpressionType::StringLiteral,
        Expression::TemplateLiteral(_) => ExpressionType::TemplateLiteral,

        Expression::Identifier(_) => ExpressionType::Identifier,
        Expression::MetaProperty(_) => ExpressionType::MetaProperty,
        Expression::Super(_) => ExpressionType::Super,

        Expression::ArrayExpression(_) => ExpressionType::ArrayExpression,
        Expression::ArrowFunctionExpression(_) => ExpressionType::ArrowFunctionExpression,
        Expression::AssignmentExpression(_) => ExpressionType::AssignmentExpression,
        Expression::AwaitExpression(_) => ExpressionType::AwaitExpression,
        Expression::BinaryExpression(_) => ExpressionType::BinaryExpression,
        Expression::CallExpression(_) => ExpressionType::CallExpression,
        Expression::ChainExpression(_) => ExpressionType::ChainExpression,
        Expression::ClassExpression(_) => ExpressionType::ClassExpression,
        Expression::ConditionalExpression(_) => ExpressionType::ConditionalExpression,
        Expression::FunctionExpression(_) => ExpressionType::FunctionExpression,
        Expression::ImportExpression(_) => ExpressionType::ImportExpression,
        Expression::LogicalExpression(_) => ExpressionType::LogicalExpression,
        Expression::NewExpression(_) => ExpressionType::NewExpression,
        Expression::ObjectExpression(_) => ExpressionType::ObjectExpression,
        Expression::ParenthesizedExpression(_) => ExpressionType::ParenthesizedExpression,
        Expression::SequenceExpression(_) => ExpressionType::SequenceExpression,
        Expression::TaggedTemplateExpression(_) => ExpressionType::TaggedTemplateExpression,
        Expression::ThisExpression(_) => ExpressionType::ThisExpression,
        Expression::UnaryExpression(_) => ExpressionType::UnaryExpression,
        Expression::UpdateExpression(_) => ExpressionType::UpdateExpression,
        Expression::YieldExpression(_) => ExpressionType::YieldExpression,
        Expression::PrivateInExpression(_) => ExpressionType::PrivateInExpression,

        Expression::JSXElement(_) => ExpressionType::JSXElement,
        Expression::JSXFragment(_) => ExpressionType::JSXFragment,

        Expression::TSAsExpression(_) => ExpressionType::TSAsExpression,
        Expression::TSSatisfiesExpression(_) => ExpressionType::TSSatisfiesExpression,
        Expression::TSTypeAssertion(_) => ExpressionType::TSTypeAssertion,
        Expression::TSNonNullExpression(_) => ExpressionType::TSNonNullExpression,
        Expression::TSInstantiationExpression(_) => ExpressionType::TSInstantiationExpression,

        _ => ExpressionType::NullLiteral,
    }
}

/// Cast expression to numeric literal and get its value
#[no_mangle]
pub unsafe extern "C" fn oxc_expression_as_numeric_literal(
    expr: *const Expression,
) -> f64 {
    if expr.is_null() {
        return 0.0;
    }

    match &*expr {
        Expression::NumericLiteral(lit) => lit.value,
        _ => 0.0,
    }
}

/// Cast expression to string literal and get its value
#[no_mangle]
pub unsafe extern "C" fn oxc_expression_as_string_literal(
    expr: *const Expression,
) -> StringView {
    if expr.is_null() {
        return StringView::null();
    }

    match &*expr {
        Expression::StringLiteral(lit) => StringView::from_str(&lit.value),
        _ => StringView::null(),
    }
}

/// Cast expression to boolean literal and get its value
#[no_mangle]
pub unsafe extern "C" fn oxc_expression_as_boolean_literal(
    expr: *const Expression,
) -> bool {
    if expr.is_null() {
        return false;
    }

    match &*expr {
        Expression::BooleanLiteral(lit) => lit.value,
        _ => false,
    }
}

/// Cast expression to identifier and get its name
#[no_mangle]
pub unsafe extern "C" fn oxc_expression_as_identifier(
    expr: *const Expression,
) -> StringView {
    if expr.is_null() {
        return StringView::null();
    }

    match &*expr {
        Expression::Identifier(id) => StringView::from_str(&id.name),
        _ => StringView::null(),
    }
}

// ============================================================================
// Expression Statement Functions
// ============================================================================

/// Cast statement to expression statement
#[no_mangle]
pub unsafe extern "C" fn oxc_statement_as_expression_statement(
    stmt: *const Statement,
) -> *const ExpressionStatement {
    if stmt.is_null() {
        return ptr::null();
    }

    match &*stmt {
        Statement::ExpressionStatement(expr_stmt) => expr_stmt.as_ref() as *const _,
        _ => ptr::null(),
    }
}

/// Get the expression from an expression statement
#[no_mangle]
pub unsafe extern "C" fn oxc_expression_statement_expression(
    expr_stmt: *const ExpressionStatement,
) -> *const Expression {
    if expr_stmt.is_null() {
        return ptr::null();
    }
    &(*expr_stmt).expression as *const _
}
