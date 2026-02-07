const std = @import("std");
const oxc_parser = @import("oxc_parser");
const oxc_ast = @import("oxc_ast");

pub fn main() !void {
    var gpa = std.heap.GeneralPurposeAllocator(.{}){};
    defer _ = gpa.deinit();
    const allocator = gpa.allocator();

    std.debug.print("Running oxc-zig tests...\n\n", .{});

    try testSimpleJavaScript();
    try testTypeScriptWithTypeAnnotations();
    try testTypeScriptInterface();
    try testTypeScriptGenerics();
    try testTypeScriptEnum();
    try testComplexTypeScript();
    try testJSX();
    try testTSX();
    try testUnionAndIntersectionTypes();
    try testCustomOptions();

    _ = allocator;
    std.debug.print("\nAll tests passed! ✓\n", .{});
}

fn testSimpleJavaScript() !void {
    std.debug.print("Test: parse simple JavaScript... ", .{});
    const source = "const x = 42;";
    const parser = try oxc_parser.parseJavaScript(source);
    defer parser.deinit();

    const program = parser.program();
    _ = program;
    std.debug.print("PASS\n", .{});
}

fn testTypeScriptWithTypeAnnotations() !void {
    std.debug.print("Test: parse TypeScript with type annotations... ", .{});
    const source =
        \\function add(a: number, b: number): number {
        \\  return a + b;
        \\}
    ;
    const parser = try oxc_parser.parseTypeScript(source);
    defer parser.deinit();

    const program = parser.program();
    _ = program;
    std.debug.print("PASS\n", .{});
}

fn testTypeScriptInterface() !void {
    std.debug.print("Test: parse TypeScript interface... ", .{});
    const source =
        \\interface User {
        \\  name: string;
        \\  age: number;
        \\  email?: string;
        \\}
    ;
    const parser = try oxc_parser.parseTypeScript(source);
    defer parser.deinit();

    const program = parser.program();
    _ = program;
    std.debug.print("PASS\n", .{});
}

fn testTypeScriptGenerics() !void {
    std.debug.print("Test: parse TypeScript generics... ", .{});
    const source =
        \\function identity<T>(arg: T): T {
        \\  return arg;
        \\}
        \\
        \\class Box<T> {
        \\  private value: T;
        \\
        \\  constructor(value: T) {
        \\    this.value = value;
        \\  }
        \\
        \\  getValue(): T {
        \\    return this.value;
        \\  }
        \\}
    ;
    const parser = try oxc_parser.parseTypeScript(source);
    defer parser.deinit();

    const program = parser.program();
    _ = program;
    std.debug.print("PASS\n", .{});
}

fn testTypeScriptEnum() !void {
    std.debug.print("Test: parse TypeScript enum... ", .{});
    const source =
        \\enum Direction {
        \\  Up = 1,
        \\  Down,
        \\  Left,
        \\  Right
        \\}
        \\
        \\const move: Direction = Direction.Up;
    ;
    const parser = try oxc_parser.parseTypeScript(source);
    defer parser.deinit();

    const program = parser.program();
    _ = program;
    std.debug.print("PASS\n", .{});
}

fn testComplexTypeScript() !void {
    std.debug.print("Test: parse complex TypeScript with decorators and async/await... ", .{});
    const source =
        \\@sealed
        \\class BugReport {
        \\  type = "report";
        \\  title: string;
        \\
        \\  constructor(t: string) {
        \\    this.title = t;
        \\  }
        \\
        \\  async submit(): Promise<void> {
        \\    const response = await fetch('/api/bugs', {
        \\      method: 'POST',
        \\      body: JSON.stringify(this)
        \\    });
        \\    return response.json();
        \\  }
        \\}
        \\
        \\function sealed(constructor: Function) {
        \\  Object.seal(constructor);
        \\  Object.seal(constructor.prototype);
        \\}
    ;
    const parser = try oxc_parser.parseTypeScript(source);
    defer parser.deinit();

    const program = parser.program();
    _ = program;
    std.debug.print("PASS\n", .{});
}

fn testJSX() !void {
    std.debug.print("Test: parse JSX... ", .{});
    const source =
        \\const App = () => {
        \\  return (
        \\    <div className="container">
        \\      <h1>Hello, World!</h1>
        \\      <p>This is a JSX component</p>
        \\    </div>
        \\  );
        \\};
    ;
    const parser = try oxc_parser.parseJSX(source);
    defer parser.deinit();

    const program = parser.program();
    _ = program;
    std.debug.print("PASS\n", .{});
}

fn testTSX() !void {
    std.debug.print("Test: parse TSX with generics... ", .{});
    const source =
        \\interface Props {
        \\  items: string[];
        \\  onSelect: (item: string) => void;
        \\}
        \\
        \\function List<T extends { id: number }>(props: Props): JSX.Element {
        \\  return (
        \\    <ul>
        \\      {props.items.map(item => (
        \\        <li key={item} onClick={() => props.onSelect(item)}>
        \\          {item}
        \\        </li>
        \\      ))}
        \\    </ul>
        \\  );
        \\}
    ;
    const parser = try oxc_parser.parseTSX(source);
    defer parser.deinit();

    const program = parser.program();
    _ = program;
    std.debug.print("PASS\n", .{});
}

fn testUnionAndIntersectionTypes() !void {
    std.debug.print("Test: parse TypeScript with union and intersection types... ", .{});
    const source =
        \\type StringOrNumber = string | number;
        \\type Named = { name: string };
        \\type Aged = { age: number };
        \\type Person = Named & Aged;
        \\
        \\function format(value: StringOrNumber): string {
        \\  if (typeof value === 'string') {
        \\    return value;
        \\  }
        \\  return value.toString();
        \\}
    ;
    const parser = try oxc_parser.parseTypeScript(source);
    defer parser.deinit();

    const program = parser.program();
    _ = program;
    std.debug.print("PASS\n", .{});
}

fn testCustomOptions() !void {
    std.debug.print("Test: parse with custom options... ", .{});
    const source =
        \\const Component: React.FC = () => {
        \\  const [count, setCount] = useState<number>(0);
        \\  return <button onClick={() => setCount(count + 1)}>{count}</button>;
        \\};
    ;
    const parser = try oxc_parser.Parser.parse(source, .{
        .is_typescript = true,
        .is_jsx = true,
    });
    defer parser.deinit();

    const program = parser.program();
    _ = program;
    std.debug.print("PASS\n", .{});
}
