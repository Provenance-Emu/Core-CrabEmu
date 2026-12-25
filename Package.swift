// swift-tools-version:6.0
// The swift-tools-version declares the minimum version of Swift required to build this package.

import Foundation
import PackageDescription

// MARK: - Engine

// The CrabEmu engine (plain C, no Provenance modules) ships as a static
// XCFramework on this repository's GitHub releases, so app builds link it
// instead of compiling it. Release archives are built from the libcrabemu target:
//   PV_CRABEMU_BUILD_ENGINE=1  manifest exposes only the engine (Scripts/build_engine.sh)
//   PV_CRABEMU_USE_BINARY=release (default once a release is pinned) | 1 (local
//   build/engine archive) | 0 (compile the engine from source)
// In binary mode libcrabemu keeps its headers and Clang module but compiles only
// a stub; its object code comes from CrabEmuEngine.
let environment = ProcessInfo.processInfo.environment
let engineOnly = environment["PV_CRABEMU_BUILD_ENGINE"] == "1"
let engineRelease: (tag: String, checksum: String)? = ("engine-1.0.1", "2e99d71575c8ab90a542882e66302a6315893f56207ade72b07a8c5827ef0688")
let engineMode = environment["PV_CRABEMU_USE_BINARY"] ?? (engineRelease == nil ? "0" : "release")

let binaryEngine: Target?
switch (engineOnly ? "0" : engineMode, engineRelease) {
case ("release", let release?):
    binaryEngine = .binaryTarget(
        name: "CrabEmuEngine",
        url: "https://github.com/Provenance-Emu/CrabEmu-Core/releases/download/\(release.tag)/CrabEmuEngine.xcframework.zip",
        checksum: release.checksum)
case ("1", _):
    binaryEngine = .binaryTarget(name: "CrabEmuEngine", path: "build/engine/CrabEmuEngine.xcframework")
default:
    binaryEngine = nil
}
let engineBinaryDependency: [Target.Dependency] = binaryEngine.map { [.target(name: $0.name)] } ?? []

@MainActor func engineSources(_ sources: [String], stub: String) -> [String] {
    binaryEngine == nil ? sources : [stub]
}

let engineTarget = Target.target(
    name: "libcrabemu",
    // minizip (unz*) comes from ZipArchive at the final link, so the
    // standalone engine archive leaves those symbols undefined.
    dependencies: (engineOnly ? [] : ["ZipArchive"]) + engineBinaryDependency,
    exclude: [
    ],
    sources: engineSources([
        "crabemu/consoles/colecovision/colecomem.c",
        "crabemu/consoles/colecovision/colecovision.c",
        "crabemu/consoles/nes/mappers/nesmapper0.c",
        "crabemu/consoles/nes/mappers/nesmapper1.c",
        "crabemu/consoles/nes/mappers/nesmapper2.c",
        "crabemu/consoles/nes/mappers/nesmapper3.c",
        "crabemu/consoles/nes/mappers/nesmapper66.c",
        "crabemu/consoles/nes/mappers/nesmapper7.c",
        "crabemu/consoles/nes/mappers/nesmapper9.c",
        "crabemu/consoles/nes/nes.c",
        "crabemu/consoles/nes/nesmem.c",
        "crabemu/consoles/nes/nesppu.c",
        "crabemu/consoles/sms/93c46.c",
        "crabemu/consoles/sms/cheats.c",
        "crabemu/consoles/sms/mapper-4PAA.c",
        "crabemu/consoles/sms/mapper-93c46.c",
        "crabemu/consoles/sms/mapper-codemasters.c",
        "crabemu/consoles/sms/mapper-janggun.c",
        "crabemu/consoles/sms/mapper-korean.c",
        "crabemu/consoles/sms/mapper-koreanmsx.c",
        "crabemu/consoles/sms/mapper-none.c",
        "crabemu/consoles/sms/mapper-sega.c",
        "crabemu/consoles/sms/mapper-sg1000.c",
        "crabemu/consoles/sms/mappers.c",
        "crabemu/consoles/sms/sdscterminal.c",
        "crabemu/consoles/sms/sms.c",
        "crabemu/consoles/sms/smsmem-gg.c",
        "crabemu/consoles/sms/smsmem.c",
        "crabemu/consoles/sms/smsvdp.c",
        "crabemu/consoles/sms/smsz80.c",
        "crabemu/consoles/sms/terebi.c",
        "crabemu/consoles/sms/tms9918a.c",
        "crabemu/cpu/Crab6502/Crab6502.c",
        "crabemu/cpu/Crab6502/Crab6502d.c",
        "crabemu/cpu/CrabZ80/CrabZ80.c",
        "crabemu/cpu/CrabZ80/CrabZ80d.c",
        "crabemu/fmemopen/fmemopen.c",
        "crabemu/fmemopen/open_memstream.c",
        "crabemu/rom.c",
        "crabemu/sound/nes_apu/fds_snd.c",
        "crabemu/sound/nes_apu/mmc5_snd.c",
        "crabemu/sound/nes_apu/nes_apu.c",
        "crabemu/sound/nes_apu/vrcvisnd.c",
        "crabemu/sound/nesapu-nosefart.c",
        "crabemu/sound/sn76489.c",
        "crabemu/sound/ym2413.c",
        //                "crabemu/utils/minizip/ioapi.c",
        //                "crabemu/utils/minizip/unzip.c",
    ], stub: "engine_link.c"),
    packageAccess: true,
    cSettings: [
        .define("CRABZ80_NO_READMAP_FALLBACK"),
        .define("IN_CRABEMU"),
        
        .define("USE_STRUCTS", to: "1"),
        .define("__LIBRETRO__", to: "1"),
        .define("HAVE_COCOATOUUCH", to: "1"),
        .define("__GCCUNIX__", to: "1"),
        .headerSearchPath("./"),
        .headerSearchPath("crabemu/sound/"),
        .headerSearchPath("crabemu/consoles/"),
        .headerSearchPath("crabemu/consoles/chip8/"),
        .headerSearchPath("crabemu/consoles/colecovision/"),
        .headerSearchPath("crabemu/consoles/nes/"),
        .headerSearchPath("crabemu/consoles/sms/"),
        .headerSearchPath("crabemu/cpu/Crab6502/"),
        .headerSearchPath("crabemu/cpu/CrabZ80/"),
        .headerSearchPath("crabemu/cpu/cz80/"),
        .headerSearchPath("crabemu/fmemopen/"),
        .headerSearchPath("crabemu/sound/"),
        .headerSearchPath("crabemu/sound/nes_apu"),
        .headerSearchPath("crabemu/utils/"),
        .headerSearchPath("crabemu/utils/minizip"),
        .headerSearchPath("crabemu/utils/scale2x"),
    ],
    linkerSettings: [
        .linkedLibrary("z"),
        .linkedLibrary("bz2")
    ]
)


// Only one Package may be created: SwiftPM serializes the instance it sees.
@MainActor func appPackage() -> Package { Package(
    name: "PVCoreCrabEmu",
    platforms: [
        .iOS(.v17),
        .tvOS(.v17),
        .watchOS(.v9),
        .macOS(.v11),
        .macCatalyst(.v17),
        .visionOS(.v1)
    ],
    products: [
        // Products define the executables and libraries produced by a package, and make them visible to other packages.
        .library(
            name: "PVCrabEmu",
            targets: ["PVCrabEmu"]),
        .library(
            name: "PVCrabEmu-Dynamic",
            type: .dynamic,
            targets: ["PVCrabEmu"]),
        .library(
            name: "PVCrabEmu-Static",
            type: .static,
            targets: ["PVCrabEmu"]),
    ],
    dependencies: [
        .package(url: "https://github.com/Provenance-Emu/PVCoreSDK.git", revision: "7eca88cccf338d531293e2c6fa8662e9ac95f3c0"),
        .package(url: "https://github.com/Provenance-Emu/PVLogging.git", .upToNextMinor(from: "1.0.1")),
        .package(url: "https://github.com/Provenance-Emu/PVPlists.git", exact: "1.0.0"),
        .package(url: "https://github.com/Provenance-Emu/SwiftGenPlugin.git", from: "1.1.3"),
        
        //        .package(path: "../../External/minizip")
        .package(url: "https://github.com/ZipArchive/ZipArchive.git", branch: "master"),
    ],
    targets: (binaryEngine.map { [$0] } ?? []) + [
        // MARK: ---- Core ----

        .target(
            name: "PVCrabEmu",
            dependencies: [
                .product(name: "PVEmulatorCore", package: "PVCoreSDK"),
                .product(name: "PVCoreBridge", package: "PVCoreSDK"),
                "PVLogging",
                .product(name: "PVAudio", package: "PVCoreSDK"),
                .product(name: "PVSupport", package: "PVCoreSDK"),
                .product(name: "PVPrimitives", package: "PVCoreSDK"),
                "libcrabemu",
                "PVPlists",
                .product(name: "PVSettings", package: "PVCoreSDK"),
                "PVCrabEmuBridge"
            ],
            resources: [
                .process("Resources/Core.plist")
            ],
            cSettings: [
                .define("USE_STRUCTS", to: "1"),
                .define("__LIBRETRO__", to: "1"),
                .define("HAVE_COCOATOJUCH", to: "1"),
                .define("__GCCUNIX__", to: "1"),
                .headerSearchPath("../libcrabemu/include"),
                .headerSearchPath("../libcrabemu/crabemu")
            ],
            plugins: [
                .plugin(name: "SwiftGenPlugin", package: "SwiftGenPlugin")
            ]
        ),
        // MARK: ---- Bridge ----
        .target(
            name: "PVCrabEmuBridge",
            dependencies: [
                .product(name: "PVEmulatorCore", package: "PVCoreSDK"),
                .product(name: "PVCoreBridge", package: "PVCoreSDK"),
                .product(name: "PVSupport", package: "PVCoreSDK"),
                "PVPlists",
                .product(name: "PVCoreObjCBridge", package: "PVCoreSDK"),
                .product(name: "PVObjCUtils", package: "PVCoreSDK"),
                .product(name: "PVSettings", package: "PVCoreSDK"),
                "libcrabemu",
            ],
            cSettings: [
                .define("USE_STRUCTS", to: "1"),
                .define("__LIBRETRO__", to: "1"),
                .define("HAVE_COCOATOJUCH", to: "1"),
                .define("__GCCUNIX__", to: "1"),
                .headerSearchPath("../libcrabemu/include"),
                .headerSearchPath("../libcrabemu/crabemu"),
                .headerSearchPath("../libcrabemu/crabemu/sound/"),
                .headerSearchPath("../libcrabemu/crabemu/consoles/"),
                .headerSearchPath("../libcrabemu/crabemu/consoles/chip8/"),
                .headerSearchPath("../libcrabemu/crabemu/consoles/colecovision/"),
                .headerSearchPath("../libcrabemu/crabemu/consoles/nes/"),
                .headerSearchPath("../libcrabemu/crabemu/consoles/sms/"),
                .headerSearchPath("../libcrabemu/crabemu/cpu/Crab6502/"),
                .headerSearchPath("../libcrabemu/crabemu/cpu/CrabZ80/"),
                .headerSearchPath("../libcrabemu/crabemu/cpu/cz80/"),
                .headerSearchPath("../libcrabemu/crabemu/fmemopen/"),
                .headerSearchPath("../libcrabemu/crabemu/sound/"),
                .headerSearchPath("../libcrabemu/crabemu/sound/nes_apu"),
                .headerSearchPath("../libcrabemu/crabemu/utils/"),
                .headerSearchPath("../libcrabemu/crabemu/utils/minizip"),
                .headerSearchPath("../libcrabemu/crabemu/utils/scale2x"),
            ]
        ),
        engineTarget,
        // MARK: --- Tests
        .testTarget(
            name: "PVCrabEmuTests",
            dependencies: ["PVCrabEmu"]),
    ],
    swiftLanguageModes: [.v5, .v6],
    cLanguageStandard: .gnu11,
    cxxLanguageStandard: .gnucxx17
) }

@MainActor func enginePackage() -> Package { Package(
    name: "CrabEmuEngine",
    platforms: [.iOS(.v17), .tvOS(.v17), .macCatalyst(.v17), .macOS(.v11), .visionOS(.v1)],
    products: [.library(name: "CrabEmuEngine", type: .static, targets: [engineTarget.name])],
    targets: [engineTarget],
    cLanguageStandard: .gnu11
) }

let package = engineOnly ? enginePackage() : appPackage()
