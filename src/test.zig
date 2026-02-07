const std = @import("std");
const oxc_parser = @import("oxc_parser");
const oxc_ast = @import("oxc_ast");

pub fn main() !void {
    var gpa = std.heap.GeneralPurposeAllocator(.{}){};
    defer _ = gpa.deinit();
    const allocator = gpa.allocator();

    std.debug.print("Running oxc-zig AST verification tests...\n\n", .{});

    try testSimpleJavaScript(allocator);
    try testVariableDeclaration(allocator);
    try testFunctionDeclaration(allocator);
    try testTypeScriptInterface(allocator);
    try testTypeScriptEnum(allocator);
    try testComplexTypeScript(allocator);
    try testExpressionTypes(allocator);
    try testAsyncFunction(allocator);
    try testJSXElements(allocator);
    try testMultipleDeclarations(allocator);

    std.debug.print("\nAll AST verification tests passed! ✓\n", .{});
}

fn testSimpleJavaScript(allocator: std.mem.Allocator) !void {
    std.debug.print("Test: parse and verify simple JavaScript AST... ", .{});
    const source = "const x = 42;";
    const parser = try oxc_parser.parseJavaScript(source);
    defer parser.deinit();

    const program = parser.programWrapper();

    // Verify program has 1 statement
    try std.testing.expectEqual(@as(usize, 1), program.bodyLen());

    // Verify it's a variable declaration
    const stmt = program.bodyAt(0).?;
    try std.testing.expectEqual(oxc_ast.StatementType.VariableDeclaration, stmt.getType());

    // Verify the variable declaration details
    const var_decl = stmt.asVariableDeclaration().?;
    try std.testing.expectEqual(oxc_ast.VariableDeclarationKind.Const, var_decl.kind());
    try std.testing.expectEqual(@as(usize, 1), var_decl.declaratorsLen());

    // Verify the declarator
    const declarator = var_decl.declaratorAt(0).?;
    const name_view = declarator.name();
    const name_slice = name_view.toSlice().?;
    try std.testing.expectEqualStrings("x", name_slice);

    // Verify initializer
    try std.testing.expect(declarator.hasInit());
    const init_expr = declarator.init().?;
    try std.testing.expectEqual(oxc_ast.ExpressionType.NumericLiteral, init_expr.getType());
    try std.testing.expectEqual(@as(f64, 42.0), init_expr.asNumericLiteral());

    _ = allocator;
    std.debug.print("PASS\n", .{});
}

fn testVariableDeclaration(allocator: std.mem.Allocator) !void {
    std.debug.print("Test: parse and verify variable declaration with string... ", .{});
    const source = "let message = 'Hello, World!';";
    const parser = try oxc_parser.parseJavaScript(source);
    defer parser.deinit();

    const program = parser.programWrapper();
    const stmt = program.bodyAt(0).?;
    const var_decl = stmt.asVariableDeclaration().?;

    try std.testing.expectEqual(oxc_ast.VariableDeclarationKind.Let, var_decl.kind());

    const declarator = var_decl.declaratorAt(0).?;
    const name_slice = declarator.name().toSlice().?;
    try std.testing.expectEqualStrings("message", name_slice);

    const init_expr = declarator.init().?;
    try std.testing.expectEqual(oxc_ast.ExpressionType.StringLiteral, init_expr.getType());

    const string_value = init_expr.asStringLiteral().toSlice().?;
    try std.testing.expectEqualStrings("Hello, World!", string_value);

    _ = allocator;
    std.debug.print("PASS\n", .{});
}

fn testFunctionDeclaration(allocator: std.mem.Allocator) !void {
    std.debug.print("Test: parse and verify function declaration... ", .{});
    const source =
        \\function add(a, b) {
        \\  return a + b;
        \\}
    ;
    const parser = try oxc_parser.parseJavaScript(source);
    defer parser.deinit();

    const program = parser.programWrapper();
    const stmt = program.bodyAt(0).?;

    try std.testing.expectEqual(oxc_ast.StatementType.FunctionDeclaration, stmt.getType());

    const func = stmt.asFunctionDeclaration().?;
    const func_name = func.name().toSlice().?;
    try std.testing.expectEqualStrings("add", func_name);

    try std.testing.expectEqual(@as(usize, 2), func.paramsLen());
    try std.testing.expect(!func.isAsync());
    try std.testing.expect(!func.isGenerator());

    // Function should have 1 statement in body (return statement)
    try std.testing.expectEqual(@as(usize, 1), func.bodyLen());

    _ = allocator;
    std.debug.print("PASS\n", .{});
}

fn testTypeScriptInterface(allocator: std.mem.Allocator) !void {
    std.debug.print("Test: parse and verify TypeScript interface... ", .{});
    const source =
        \\interface User {
        \\  name: string;
        \\  age: number;
        \\  email?: string;
        \\}
    ;
    const parser = try oxc_parser.parseTypeScript(source);
    defer parser.deinit();

    const program = parser.programWrapper();
    const stmt = program.bodyAt(0).?;

    try std.testing.expectEqual(oxc_ast.StatementType.TSInterfaceDeclaration, stmt.getType());

    const interface = stmt.asInterfaceDeclaration().?;
    const interface_name = interface.name().toSlice().?;
    try std.testing.expectEqualStrings("User", interface_name);

    // Interface should have 3 properties
    try std.testing.expectEqual(@as(usize, 3), interface.bodyLen());

    _ = allocator;
    std.debug.print("PASS\n", .{});
}

fn testTypeScriptEnum(allocator: std.mem.Allocator) !void {
    std.debug.print("Test: parse and verify TypeScript enum... ", .{});
    const source =
        \\enum Direction {
        \\  Up = 1,
        \\  Down,
        \\  Left,
        \\  Right
        \\}
    ;
    const parser = try oxc_parser.parseTypeScript(source);
    defer parser.deinit();

    const program = parser.programWrapper();
    const stmt = program.bodyAt(0).?;

    try std.testing.expectEqual(oxc_ast.StatementType.TSEnumDeclaration, stmt.getType());

    const enum_decl = stmt.asEnumDeclaration().?;
    const enum_name = enum_decl.name().toSlice().?;
    try std.testing.expectEqualStrings("Direction", enum_name);

    // Enum should have 4 members
    try std.testing.expectEqual(@as(usize, 4), enum_decl.membersLen());

    _ = allocator;
    std.debug.print("PASS\n", .{});
}

fn testComplexTypeScript(allocator: std.mem.Allocator) !void {
    std.debug.print("Test: parse complex TypeScript with multiple declarations... ", .{});
    const source =
        \\interface Config {
        \\  timeout: number;
        \\}
        \\
        \\const config: Config = { timeout: 5000 };
        \\
        \\function process(cfg: Config): void {
        \\  console.log(cfg.timeout);
        \\}
    ;
    const parser = try oxc_parser.parseTypeScript(source);
    defer parser.deinit();

    const program = parser.programWrapper();

    // Should have 3 top-level statements
    try std.testing.expectEqual(@as(usize, 3), program.bodyLen());

    // First should be interface
    const stmt1 = program.bodyAt(0).?;
    try std.testing.expectEqual(oxc_ast.StatementType.TSInterfaceDeclaration, stmt1.getType());

    // Second should be variable declaration
    const stmt2 = program.bodyAt(1).?;
    try std.testing.expectEqual(oxc_ast.StatementType.VariableDeclaration, stmt2.getType());

    // Third should be function
    const stmt3 = program.bodyAt(2).?;
    try std.testing.expectEqual(oxc_ast.StatementType.FunctionDeclaration, stmt3.getType());

    _ = allocator;
    std.debug.print("PASS\n", .{});
}

fn testExpressionTypes(allocator: std.mem.Allocator) !void {
    std.debug.print("Test: parse and verify expression types... ", .{});
    const source =
        \\const a = true;
        \\const b = null;
        \\const c = "test";
        \\const d = 3.14;
    ;
    const parser = try oxc_parser.parseJavaScript(source);
    defer parser.deinit();

    const program = parser.programWrapper();
    try std.testing.expectEqual(@as(usize, 4), program.bodyLen());

    // Test boolean literal
    const stmt_a = program.bodyAt(0).?.asVariableDeclaration().?;
    const expr_a = stmt_a.declaratorAt(0).?.init().?;
    try std.testing.expectEqual(oxc_ast.ExpressionType.BooleanLiteral, expr_a.getType());
    try std.testing.expect(expr_a.asBooleanLiteral());

    // Test null literal
    const stmt_b = program.bodyAt(1).?.asVariableDeclaration().?;
    const expr_b = stmt_b.declaratorAt(0).?.init().?;
    try std.testing.expectEqual(oxc_ast.ExpressionType.NullLiteral, expr_b.getType());

    // Test string literal
    const stmt_c = program.bodyAt(2).?.asVariableDeclaration().?;
    const expr_c = stmt_c.declaratorAt(0).?.init().?;
    try std.testing.expectEqual(oxc_ast.ExpressionType.StringLiteral, expr_c.getType());

    // Test numeric literal
    const stmt_d = program.bodyAt(3).?.asVariableDeclaration().?;
    const expr_d = stmt_d.declaratorAt(0).?.init().?;
    try std.testing.expectEqual(oxc_ast.ExpressionType.NumericLiteral, expr_d.getType());
    try std.testing.expectEqual(@as(f64, 3.14), expr_d.asNumericLiteral());

    _ = allocator;
    std.debug.print("PASS\n", .{});
}

fn testAsyncFunction(allocator: std.mem.Allocator) !void {
    std.debug.print("Test: parse and verify async function... ", .{});
    const source =
        \\async function fetchData() {
        \\  return await fetch('/api/data');
        \\}
    ;
    const parser = try oxc_parser.parseJavaScript(source);
    defer parser.deinit();

    const program = parser.programWrapper();
    const stmt = program.bodyAt(0).?;
    const func = stmt.asFunctionDeclaration().?;

    try std.testing.expect(func.isAsync());
    try std.testing.expect(!func.isGenerator());

    _ = allocator;
    std.debug.print("PASS\n", .{});
}

fn testJSXElements(allocator: std.mem.Allocator) !void {
    std.debug.print("Test: parse and verify JSX element... ", .{});
    const source =
        \\const App = () => {
        \\  return <div>Hello</div>;
        \\};
    ;
    const parser = try oxc_parser.parseJSX(source);
    defer parser.deinit();

    const program = parser.programWrapper();
    const stmt = program.bodyAt(0).?;

    try std.testing.expectEqual(oxc_ast.StatementType.VariableDeclaration, stmt.getType());

    _ = allocator;
    std.debug.print("PASS\n", .{});
}

fn testMultipleDeclarations(allocator: std.mem.Allocator) !void {
    std.debug.print("Test: parse multiple variable declarators... ", .{});
    const source = "let x = 1, y = 2, z = 3;";
    const parser = try oxc_parser.parseJavaScript(source);
    defer parser.deinit();

    const program = parser.programWrapper();
    const stmt = program.bodyAt(0).?;
    const var_decl = stmt.asVariableDeclaration().?;

    // Should have 3 declarators
    try std.testing.expectEqual(@as(usize, 3), var_decl.declaratorsLen());

    // Verify each declarator
    const decl_x = var_decl.declaratorAt(0).?;
    try std.testing.expectEqualStrings("x", decl_x.name().toSlice().?);
    try std.testing.expectEqual(@as(f64, 1.0), decl_x.init().?.asNumericLiteral());

    const decl_y = var_decl.declaratorAt(1).?;
    try std.testing.expectEqualStrings("y", decl_y.name().toSlice().?);
    try std.testing.expectEqual(@as(f64, 2.0), decl_y.init().?.asNumericLiteral());

    const decl_z = var_decl.declaratorAt(2).?;
    try std.testing.expectEqualStrings("z", decl_z.name().toSlice().?);
    try std.testing.expectEqual(@as(f64, 3.0), decl_z.init().?.asNumericLiteral());

    _ = allocator;
    std.debug.print("PASS\n", .{});
}
