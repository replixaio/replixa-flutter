// swift-tools-version: 5.9
import PackageDescription

let package = Package(
  name: "replixa_flutter",
  platforms: [.iOS("16.0")],
  products: [
    .library(name: "replixa-flutter", targets: ["replixa_flutter"])
  ],
  dependencies: [
    .package(name: "FlutterFramework", path: "../FlutterFramework"),
    .package(url: "https://github.com/replixaio/replixa-ios-sdk", from: "1.0.1"),
  ],
  targets: [
    .target(
      name: "replixa_flutter",
      dependencies: [
        .product(name: "FlutterFramework", package: "FlutterFramework"),
        .product(name: "Replixa", package: "replixa-ios-sdk"),
      ]
    )
  ]
)
