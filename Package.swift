// swift-tools-version:6.1
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription
//import CompilerPluginSupport

let package = Package(
    name: "MIOCore",
    platforms: [.iOS(.v15), .macOS(.v12)],
    products: [
        // Products define the executables and libraries produced by a package, and make them visible to other packages.
        .library( name: "MIOCoreLogger", targets: [ "MIOCoreLogger" ] ),
        .library( name: "MIOCore", targets: [ "MIOCore" ] ),
        // Web (WebAssembly) modules only: memory / string helpers and the standard
        // mio_alloc / mio_free exports. Its Swift code compiles only for WASI; the JavaScript
        // half (Sources/MIOCoreWasm/js) is shipped as files, not built.
        .library( name: "MIOCoreWasm", targets: [ "MIOCoreWasm" ] ),
        // Web (WebAssembly) modules only: Swift Foundation for JavaScript (NumberFormatter,
        // DateFormatter, ISO8601DateFormatter, Locale), exported with @Export. A web app links
        // it into its one wasm module; the generated JavaScript class is in its js folder.
        .library( name: "MIOCoreWasmFoundation", targets: [ "MIOCoreWasmFoundation" ] ),
    ],
    dependencies: [
        // Dependencies declare other packages that this package depends on.
        // .package(url: /* package url */, from: "1.0.0"),
        //.package(url: "https://github.com/apple/swift-syntax.git", from: "509.0.0"),
        .package(url: "https://github.com/apple/swift-log.git", from: "1.10.1"),
        // @Export, for MIOCoreWasmFoundation only: MIOCore itself doesn't use macros.
        .package(url: "https://github.com/miolabs/MIOCoreMacros.git", from: "0.1.0"),
    ],
    targets: [
        // Targets are the basic building blocks of a package. A target can define a module or a test suite.
        // Targets can depend on other targets in this package, and on products in packages which this package depends on.
        //.systemLibrary(name: "TimeLib", pkgConfig: "TimeLib"),
        .target( name: "MIOCore", dependencies: [] ),
        .target( name: "MIOCoreLogger", dependencies: [ "MIOCore", .product(name: "Logging", package: "swift-log"), ] ),
        .target( name: "MIOCoreWasm", dependencies: [], exclude: [ "js", "README.md" ] ),
        .target(
            name: "MIOCoreWasmFoundation",
            dependencies: [
                .product( name: "MIOCoreMacros", package: "MIOCoreMacros" ),
                .target( name: "MIOCoreWasm", condition: .when( platforms: [.wasi] ) ),
            ],
            exclude: [ "js", "ts", "README.md" ]
        ),
        .testTarget( name: "MIOCoreWasmFoundationTests", dependencies: [ "MIOCoreWasmFoundation" ] ),
        .testTarget(
            name: "MIOCoreTests",
            dependencies: ["MIOCore"]
        ),

    ]
)
