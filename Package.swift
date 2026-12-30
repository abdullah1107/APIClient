// swift-tools-version: 6.4
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    
    name: "APIClient",

    platforms: [
        .iOS(.v16)
    ],
    products: [
        .library(
            name: "APIClient",
            targets: ["APIClient"]
        ),
    ],
    targets: [
        
        .target(
            name: "APIClient"
        ),

        .testTarget(
            name: "APISecurityTests",
            dependencies: [
                "APIClient"
            ]
        )
    ]
)
