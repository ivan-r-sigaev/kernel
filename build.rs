//! This script links the kernel against the entry point and the Multiboot2 header.

use std::env;
use std::path::{PathBuf};

fn main() {
    let manifest_dir = PathBuf::from(env::var("CARGO_MANIFEST_DIR").unwrap());

    let start_asm = manifest_dir.join("boot/start.asm");
    let multiboot_asm = manifest_dir.join("boot/multiboot2.asm");
    let linker_ld = manifest_dir.join("boot/linker.ld");

    let objs = nasm_rs::Build::new()
        .files([&start_asm, &multiboot_asm])
        .flag("-f elf64")
        .compile_objects()
        .unwrap();

    for obj in objs {
        println!("cargo:rustc-link-arg={}", obj.display());
    }

    println!("cargo:rustc-link-arg=-T{}", linker_ld.display());

    println!("cargo:rerun-if-changed={}", start_asm.display());
    println!("cargo:rerun-if-changed={}", multiboot_asm.display());
    println!("cargo:rerun-if-changed={}", linker_ld.display());
}

    