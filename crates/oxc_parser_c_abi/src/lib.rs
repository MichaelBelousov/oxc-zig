// C ABI for oxc_parser to be called from Zig
// This will be implemented in a later step

use oxc_allocator::Allocator;
use oxc_ast::ast::Program;
use oxc_parser::Parser;
use oxc_span::SourceType;

#[repr(C)]
pub struct ParseResult {
    pub success: bool,
    pub error_message: *const u8,
    pub error_message_len: usize,
    pub program_ptr: *const Program<'static>,
}

/// Parse JavaScript/TypeScript source code
///
/// # Safety
///
/// The caller must ensure that:
/// - `source_ptr` points to valid UTF-8 data of length `source_len`
/// - The returned `ParseResult` is freed using `free_parse_result`
#[no_mangle]
pub unsafe extern "C" fn oxc_parse(
    source_ptr: *const u8,
    source_len: usize,
    is_typescript: bool,
    is_jsx: bool,
) -> *mut ParseResult {
    if source_ptr.is_null() {
        return std::ptr::null_mut();
    }

    let source = std::slice::from_raw_parts(source_ptr, source_len);
    let source_text = match std::str::from_utf8(source) {
        Ok(s) => s,
        Err(_) => return std::ptr::null_mut(),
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
            error_message: std::ptr::null(),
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
            program_ptr: std::ptr::null(),
        }
    };

    Box::into_raw(Box::new(result))
}

/// Free a ParseResult returned by oxc_parse
///
/// # Safety
///
/// The caller must ensure that `result_ptr` was returned by `oxc_parse`
/// and has not been freed before.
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
