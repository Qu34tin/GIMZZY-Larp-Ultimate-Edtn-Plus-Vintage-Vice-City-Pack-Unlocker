#![cfg_attr(not(debug_assertions), windows_subsystem = "windows")]

mod app;
mod core;
mod diagnostic;

fn main() {
    let args: Vec<String> = std::env::args().collect();
    if args.iter().any(|a| a == "--check-controller") {
        std::process::exit(diagnostic::run(&args));
    }
    app::run();
}
