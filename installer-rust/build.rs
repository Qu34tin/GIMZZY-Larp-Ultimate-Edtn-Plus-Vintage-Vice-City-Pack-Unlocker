//! Compile `assets/app.ico` into a Windows resource and link it into the
//! installer binary. Skips (with a warning) when `rc.exe` or the icon is
//! unavailable, so builds stay working on machines without the Windows SDK.

use std::path::PathBuf;
use std::process::Command;

fn find_rc() -> Option<PathBuf> {
    if let Ok(rc) = std::env::var("RC") {
        let path = PathBuf::from(rc);
        if path.is_file() {
            return Some(path);
        }
    }
    let mut roots = Vec::new();
    if let Ok(pf86) = std::env::var("ProgramFiles(x86)") {
        roots.push(PathBuf::from(pf86).join("Windows Kits").join("10").join("bin"));
    }
    if let Ok(pf) = std::env::var("ProgramFiles") {
        roots.push(PathBuf::from(pf).join("Windows Kits").join("10").join("bin"));
    }
    for root in roots {
        let Ok(entries) = std::fs::read_dir(&root) else {
            continue;
        };
        let mut versions: Vec<PathBuf> = entries
            .flatten()
            .map(|e| e.path())
            .filter(|p| p.is_dir())
            .collect();
        versions.sort_by(|a, b| b.cmp(a));
        for version in versions {
            for candidate in [
                version.join("x64").join("rc.exe"),
                version.join("rc.exe"),
            ] {
                if candidate.is_file() {
                    return Some(candidate);
                }
            }
        }
    }
    None
}

fn main() {
    println!("cargo:rerun-if-changed=assets/app.ico");
    println!("cargo:rerun-if-changed=build.rs");
    if !cfg!(windows) {
        return;
    }

    let manifest = PathBuf::from(std::env::var("CARGO_MANIFEST_DIR").unwrap_or_default());
    let ico = manifest.join("assets").join("app.ico");
    if !ico.is_file() {
        println!("cargo:warning=app icon not found at {}; building without it", ico.display());
        return;
    }
    let Some(rc) = find_rc() else {
        println!("cargo:warning=rc.exe not found (Windows SDK); building without app icon");
        return;
    };

    let out_dir = PathBuf::from(std::env::var("OUT_DIR").unwrap_or_default());
    let rc_file = out_dir.join("app.rc");
    let res_file = out_dir.join("app.res");
    // Forward slashes: rc.exe treats backslashes in quoted strings as escapes.
    let ico_rc = ico.display().to_string().replace('\\', "/");
    let rc_text = format!("1 ICON \"{ico_rc}\"\n");
    if let Err(e) = std::fs::write(&rc_file, rc_text) {
        println!("cargo:warning=cannot write {}: {e}; building without app icon", rc_file.display());
        return;
    }

    match Command::new(&rc)
        .arg("/fo")
        .arg(&res_file)
        .arg(&rc_file)
        .output()
    {
        Ok(output) if output.status.success() => {
            println!("cargo:rustc-link-arg={}", res_file.display());
        }
        Ok(output) => {
            println!(
                "cargo:warning=rc.exe failed ({}): {}{}; building without app icon",
                output.status,
                String::from_utf8_lossy(&output.stdout),
                String::from_utf8_lossy(&output.stderr)
            );
        }
        Err(e) => {
            println!("cargo:warning=cannot run {}: {e}; building without app icon", rc.display());
        }
    }
}
