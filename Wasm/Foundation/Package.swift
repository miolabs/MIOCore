// swift-tools-version:6.1
//
// A module with nothing but MIOCoreWasmFoundation, used by test.mjs to check Swift Foundation
// from JavaScript (what the formatters give in WebAssembly, with its ICU).
//   swiftly run swift build --swift-sdk swift-6.3.3-RELEASE_wasm -c release +6.3.3
//   node test.mjs .build/release/FoundationModule.wasm
// The @Export macro runs on the host; with a toolchain older than Xcode's SDK add
//   SDKROOT=/Library/Developer/CommandLineTools/SDKs/MacOSX15.2.sdk

import PackageDescription

let package = Package(
    name: "FoundationModule",
    dependencies: [ .package( path: "../.." ) ],
    targets: [
        .executableTarget(
            name: "FoundationModule",
            dependencies: [
                .product( name: "MIOCoreWasmFoundation", package: "MIOCore" ),
                .product( name: "MIOCoreWasm", package: "MIOCore" ),
            ],
            linkerSettings: [ .unsafeFlags( [ "-Xclang-linker", "-mexec-model=reactor", "-Xlinker", "--strip-debug" ], .when( platforms: [.wasi] ) ) ]
        ),
    ]
)
