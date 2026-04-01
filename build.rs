//! This script links the kernel against the entry point and the Multiboot2 header.

use std::env;
use std::path::{PathBuf};

fn main() {
    let manifest_dir = PathBuf::from(env::var("CARGO_MANIFEST_DIR").unwrap());

    let asms = [
        manifest_dir.join("boot/start.asm"),
        manifest_dir.join("boot/start64.asm"),
        manifest_dir.join("boot/multiboot2.asm"),
    ];
    let linker = manifest_dir.join("boot/linker.ld");

    let objs = nasm_rs::Build::new()
        .files(&asms)
        .flag("-f elf64")
        .compile_objects()
        .unwrap();

    for obj in objs {
        println!("cargo:rustc-link-arg={}", obj.display());
    }
    println!("cargo:rustc-link-arg=-T{}", linker.display());

    for asm in asms {
        println!("cargo:rerun-if-changed={}", asm.display());
    }
    println!("cargo:rerun-if-changed={}", linker.display());
}

    