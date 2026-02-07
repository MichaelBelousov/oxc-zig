const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    // Build Rust libraries using cargo
    buildRustLibraries(b) catch |err| {
        std.debug.print("Failed to build Rust libraries: {}\n", .{err});
        std.process.exit(1);
    };

    // Create oxc_ast module
    const oxc_ast_module = b.addModule("oxc_ast", .{
        .root_source_file = b.path("src/oxc_ast.zig"),
        .target = target,
        .optimize = optimize,
    });

    // Create oxc_parser module
    const oxc_parser_module = b.addModule("oxc_parser", .{
        .root_source_file = b.path("src/oxc_parser.zig"),
        .target = target,
        .optimize = optimize,
    });
    oxc_parser_module.addImport("oxc_ast", oxc_ast_module);

    // Set up tests
    const test_root_module = b.createModule(.{
        .root_source_file = b.path("src/test.zig"),
        .target = target,
        .optimize = optimize,
    });
    test_root_module.addImport("oxc_parser", oxc_parser_module);
    test_root_module.addImport("oxc_ast", oxc_ast_module);

    const unit_tests = b.addExecutable(.{
        .name = "test",
        .root_module = test_root_module,
    });

    // Link the Rust library and system dependencies
    linkOxcLibrary(unit_tests, target);

    const run_unit_tests = b.addRunArtifact(unit_tests);
    const test_step = b.step("test", "Run unit tests");
    test_step.dependOn(&run_unit_tests.step);

    // Add WebAssembly build
    const wasm_target = b.resolveTargetQuery(.{
        .cpu_arch = .wasm32,
        .os_tag = .wasi,
    });

    const wasm_tests = buildWasmTests(b, wasm_target, optimize, oxc_parser_module, oxc_ast_module);
    const wasm_test_step = b.step("test-wasm", "Run tests compiled for WebAssembly");
    wasm_test_step.dependOn(&wasm_tests.step);
}

fn buildWasmTests(
    b: *std.Build,
    target: std.Build.ResolvedTarget,
    optimize: std.builtin.OptimizeMode,
    oxc_parser_module: *std.Build.Module,
    oxc_ast_module: *std.Build.Module,
) *std.Build.Step.Run {
    // Build Rust library for WASM
    buildRustLibrariesForWasm(b) catch |err| {
        std.debug.print("Failed to build Rust libraries for WASM: {}\n", .{err});
        std.process.exit(1);
    };

    const wasm_test_root_module = b.createModule(.{
        .root_source_file = b.path("src/test.zig"),
        .target = target,
        .optimize = optimize,
    });
    wasm_test_root_module.addImport("oxc_parser", oxc_parser_module);
    wasm_test_root_module.addImport("oxc_ast", oxc_ast_module);

    const wasm_test_exe = b.addExecutable(.{
        .name = "test-wasm",
        .root_module = wasm_test_root_module,
    });

    // Link WASM Rust library
    linkWasmOxcLibrary(wasm_test_exe, target);

    const wasm_install = b.addInstallArtifact(wasm_test_exe, .{});

    const run_wasm = b.addSystemCommand(&[_][]const u8{ "wasmtime", "zig-out/bin/test-wasm.wasm" });
    run_wasm.step.dependOn(&wasm_install.step);

    return run_wasm;
}

fn buildRustLibraries(b: *std.Build) !void {
    // Check if cargo exists
    const result = std.process.Child.run(.{
        .allocator = b.allocator,
        .argv = &[_][]const u8{ "cargo", "--version" },
    }) catch {
        std.debug.print("Error: cargo is not installed or not in PATH\n", .{});
        std.debug.print("Please install Rust and cargo from https://rustup.rs/\n", .{});
        return error.CargoNotFound;
    };
    b.allocator.free(result.stdout);
    b.allocator.free(result.stderr);

    if (result.term.Exited != 0) {
        std.debug.print("Error: cargo command failed\n", .{});
        return error.CargoFailed;
    }

    // Build the Rust static libraries
    std.debug.print("Building Rust libraries with cargo...\n", .{});
    const cargo_result = std.process.Child.run(.{
        .allocator = b.allocator,
        .argv = &[_][]const u8{ "cargo", "build", "--release" },
    }) catch {
        std.debug.print("Error: Failed to run cargo build\n", .{});
        return error.CargoBuildFailed;
    };
    defer b.allocator.free(cargo_result.stdout);
    defer b.allocator.free(cargo_result.stderr);

    if (cargo_result.stderr.len > 0) {
        std.debug.print("{s}\n", .{cargo_result.stderr});
    }

    if (cargo_result.term.Exited != 0) {
        std.debug.print("Error: cargo build failed with exit code {}\n", .{cargo_result.term.Exited});
        return error.CargoBuildFailed;
    }

    std.debug.print("Rust libraries built successfully\n", .{});
}

fn buildRustLibrariesForWasm(b: *std.Build) !void {
    // Check if rustup has wasm32-wasi target installed
    std.debug.print("Building Rust libraries for wasm32-wasi...\n", .{});

    // Add wasm32-wasi target if needed
    _ = std.process.Child.run(.{
        .allocator = b.allocator,
        .argv = &[_][]const u8{ "rustup", "target", "add", "wasm32-wasi" },
    }) catch {
        std.debug.print("Warning: Could not add wasm32-wasi target. Assuming it's already installed.\n", .{});
    };

    // Build for wasm32-wasi
    const cargo_result = std.process.Child.run(.{
        .allocator = b.allocator,
        .argv = &[_][]const u8{ "cargo", "build", "--release", "--target", "wasm32-wasi" },
    }) catch {
        std.debug.print("Error: Failed to run cargo build for wasm32-wasi\n", .{});
        return error.CargoBuildFailed;
    };
    defer b.allocator.free(cargo_result.stdout);
    defer b.allocator.free(cargo_result.stderr);

    if (cargo_result.stderr.len > 0) {
        std.debug.print("{s}\n", .{cargo_result.stderr});
    }

    if (cargo_result.term.Exited != 0) {
        std.debug.print("Error: cargo build for wasm32-wasi failed with exit code {}\n", .{cargo_result.term.Exited});
        return error.CargoBuildFailed;
    }

    std.debug.print("Rust libraries built successfully for wasm32-wasi\n", .{});
}

fn linkWasmOxcLibrary(compile: *std.Build.Step.Compile, target: std.Build.ResolvedTarget) void {
    _ = target;
    // Add the Rust static library for WASM
    compile.addObjectFile(.{ .cwd_relative = "target/wasm32-wasi/release/liboxc_parser_c_abi.a" });
    compile.linkLibC();
}

fn linkOxcLibrary(compile: *std.Build.Step.Compile, target: std.Build.ResolvedTarget) void {
    // Add the Rust static library
    compile.addObjectFile(.{ .cwd_relative = "target/release/liboxc_parser_c_abi.a" });

    // Link system libraries that Rust depends on
    compile.linkLibC();
    compile.linkLibCpp(); // For unwinding support
    if (target.result.os.tag == .linux) {
        compile.linkSystemLibrary("pthread");
        compile.linkSystemLibrary("dl");
        compile.linkSystemLibrary("m");
        compile.linkSystemLibrary("gcc_s"); // For unwinding support on Linux
    } else if (target.result.os.tag == .macos) {
        compile.linkFramework("Security");
        compile.linkFramework("CoreFoundation");
    } else if (target.result.os.tag == .windows) {
        compile.linkSystemLibrary("ws2_32");
        compile.linkSystemLibrary("bcrypt");
        compile.linkSystemLibrary("userenv");
        compile.linkSystemLibrary("ntdll");
    }
}
