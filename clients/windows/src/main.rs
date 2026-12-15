fn main() {
    let args: Vec<String> = std::env::args().skip(1).collect();
    // Local diagnostics: they print to this terminal only and send nothing.
    match args.first().map(String::as_str) {
        Some("windows") => std::process::exit(skydiver_windows::diag::windows()),
        Some("elements") => std::process::exit(skydiver_windows::diag::elements(&args[1..])),
        _ => {}
    }
    std::process::exit(skydiver_client_core::runner::main(
        skydiver_windows::CLIENT_NAME,
        skydiver_windows::real_backends,
    ));
}
