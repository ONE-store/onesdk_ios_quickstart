import ProjectDescription

// ONEsdk Quickstart for iOS. ONEsdk is built with Xcode 27, so the project needs Xcode 27 as well.
let tuist = Tuist(
    project: .tuist(
        compatibleXcodeVersions: .upToNextMajor("27.0")
    )
)
