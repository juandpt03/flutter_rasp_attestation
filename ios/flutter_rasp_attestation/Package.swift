// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "flutter_rasp_attestation",
    platforms: [
        .iOS("15.0")
    ],
    products: [
        .library(name: "flutter-rasp-attestation", targets: ["flutter_rasp_attestation"])
    ],
    dependencies: [
        .package(name: "FlutterFramework", path: "../FlutterFramework")
    ],
    targets: [
        .target(
            name: "flutter_rasp_attestation",
            dependencies: [
                .product(name: "FlutterFramework", package: "FlutterFramework")
            ],
            resources: [
                .process("PrivacyInfo.xcprivacy"),
            ],
            linkerSettings: [
                .linkedFramework("DeviceCheck"),
            ]
        )
    ]
)
