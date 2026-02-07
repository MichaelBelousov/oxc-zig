# oxc Zig bindings

> [!WARNING]
> AI generated and not prepared for any real usage.
> for my case probably will just write something larger in rust
> that consumes oxc

zig 0.15.2 bindings for parts of oxc,
the JavaScript oxidation compiler project.

## supported oxc crates

- [oxc_parser](https://docs.rs/oxc_parser/latest/oxc_parser/)
- [oxc_ast](https://docs.rs/oxc_ast/latest/oxc_ast/)

## TODO

1. fill the .gitignore with rust ignores
2. create a rust dependency structure to cargo install
   wrapped crates
3. create a build.zig script that invokes the cargo system
   command (erroring nicely if it doesn't exist) to build
   static oxc libraries
4. create a zig module in the build.zig that links the oxc_ast
   library and exposes several `extern` structs for zig that match
   the corresponding `repr(C)` structs in oxc_ast.
5. create a small rust crate `oxc_parser_c_abi` with a C ABI for
   calling the oxc_parser API and receiving a result that can be
   read through the C ABI.
6. create another zig module that links the new `oxc_parser_c_abi`
   and allows calling it from zig to receive the parsed AST
7. Add tests showing a couple of cases of parsing complex
   TypeScript code from zig using the new libraries.
8. Compile for WebAssembly (wasm32) and make sure the same tests pass
   when running them, compiled for wasm32, through a local wasm
   runtime like v8 in locally installed node.js or wasmtime

