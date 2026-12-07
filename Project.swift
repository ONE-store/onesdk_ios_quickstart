import ProjectDescription

// ONEsdk Quickstart for iOS. The app takes ONEsdk as a Swift package and builds from this folder alone.
//
//   Generate:   tuist generate      (in this folder; then open OneSDKQuickstart.xcworkspace)
//   Simulator:  scheme OneSDKQuickstart-StoreKitConfig. Nothing to set up: the products come from Products.storekit.
//   Device:     scheme OneSDKQuickstart, with your team ID and bundle ID (below).

let appName = "OneSDKQuickstart"

// ONEsdk, pinned to one version. Keep the rule Exact: all ONEsdk products are released together under the same version.
let oneSdkPackage = Package.remote(
    url: "https://github.com/ONE-store/onesdk_ios.git",
    requirement: .exact("1.0.1")
)

// OneSDK is the entry point and is required. OneSDKPurchase adds App Store purchases (StoreKit 2), which the app calls through OneSdk.purchase.
let oneSdkProducts = ["OneSDK", "OneSDKPurchase"]

// To run on a device, set your Apple Developer team ID and a bundle ID of your own. In App Store Connect, register an app
// with that bundle ID and the products in Products.swift. Edit the defaults here, or pass the values when you generate:
//   TUIST_DEVELOPMENT_TEAM=ABCDE12345 TUIST_BUNDLE_ID=com.yourcompany.onesdk.quickstart tuist generate
// The simulator needs neither.
let developmentTeam = Environment.developmentTeam.getString(default: "")
let bundleId = Environment.bundleId.getString(default: "com.example.onesdk.quickstart")

let project = Project(
    name: appName,
    packages: [oneSdkPackage],
    targets: [
        .target(
            name: appName,
            destinations: .iOS,
            product: .app,
            bundleId: bundleId,
            deploymentTargets: .iOS("15.0"),
            // CFBundleLocalizations: the languages the app supports (en, ko).
            // ITSAppUsesNonExemptEncryption: the app uses only standard encryption (HTTPS), so App Store Connect
            // does not ask the export compliance question at each upload.
            infoPlist: .extendingDefault(with: [
                "UILaunchScreen": [:],
                "CFBundleLocalizations": ["en", "ko"],
                "CFBundleDisplayName": "ONEsdk",
                "ITSAppUsesNonExemptEncryption": false,
                "CFBundleShortVersionString": "0.1.0",
                "CFBundleVersion": "1",
            ]),
            // Feature files (the SDK calls) are in OneSDKQuickstart/, the screens (no SDK calls) in OneSDKQuickstart/UI/.
            sources: ["\(appName)/**/*.swift"],
            resources: ["\(appName)/Resources/**"],
            dependencies: oneSdkProducts.map { .package(product: $0) },
            settings: .settings(base: [
                "CODE_SIGN_STYLE": "Automatic",
                "DEVELOPMENT_TEAM": .string(developmentTeam),
                "SWIFT_VERSION": "6.0",
            ])
        ),
    ],
    schemes: [
        // A device with a sandbox Apple Account (App Store Connect), and the simulator (Products.storekit).
        .scheme(name: appName,
                buildAction: .buildAction(targets: [.target(appName)]),
                runAction: .runAction(configuration: "Debug", executable: .target(appName))),
        .scheme(name: "\(appName)-StoreKitConfig",
                buildAction: .buildAction(targets: [.target(appName)]),
                runAction: .runAction(configuration: "Debug", executable: .target(appName),
                                      options: .options(storeKitConfigurationPath: "\(appName)/Products.storekit"))),
    ]
)
