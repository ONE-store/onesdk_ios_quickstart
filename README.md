# ONEsdk Quickstart sample (iOS)

A small app that shows how to use ONEsdk on iOS from start to finish: configure and connect, look up products, buy them with or without options, consume or acknowledge purchases, restore purchases, receive purchases the user starts on the app's App Store page, and use App Store's own features.

## Before you copy this code

- **Verify on your server before granting the item.** Before granting the item for a purchase, send its `signature` (a JWS signed by Apple) or its `orderId` (the transaction ID) to your server and check it with the App Store Server API. This sample has no server, so it skips this step; the place is marked in `PurchaseFlow.handle`.
- **Grant the item, then consume or acknowledge, right after a purchase.** To show each call on its own, this sample only buys on the Purchase screen ("Purchase complete"), and calls `consume` or `acknowledge` from the Purchases screen. It grants no items. Your app grants the item and calls `PurchaseFlow.handle` as soon as a purchase succeeds, and for purchases from the purchases updated listener. Grant the item once per `orderId`, by the quantity on the purchase (`PurchaseData.quantity`); the same purchase can arrive more than once.
- **Finish unfinished purchases at start.** App Store does not refund an unfinished purchase, but it hands it to the app again at every launch until it is consumed or acknowledged. This sample lists them each time the Purchases screen opens and when you pull its list down. Your app runs the same query when it starts, so purchases interrupted by a closed app are finished without the user asking.
- **Configure once, at app start.** `OneSdk.purchase.configure` is required: purchase calls made before it fail with `developerError`. Call it once, before any purchase call, with the purchases updated listener, which is required (`QuickstartApp`). Renewals, approved Ask to Buy purchases and refunds arrive right after launch. A second call is ignored.

## Screens and files

A tab bar moves between Home, three feature screens and the Log (Purchase and Purchases work once connected). The code is in `OneSDKQuickstart/`. Each screen's SDK calls live in one feature file, so you can read a feature from start to finish in that file. The screens (`UI/`) make no SDK call themselves.

| Screen | Feature file | SDK calls |
|---|---|---|
| (app start) | `QuickstartApp.swift` | `setDebugLog` · `configure` · `purchase.configure` · the promoted purchase listener |
| Home: connection card | `Connection.swift` | `connect` |
| Purchase | `ProductQuery.swift` | `queryProductDetails`: the store's name, description and price of each product |
| Purchase | `PurchaseFlow.swift` | `purchase`, `launchManageSubscription`; `handle`: server verification and item hooks → `consume` / `acknowledge` |
| Purchase: "Started on App Store" | `PromotedPurchases.swift` | `setPromotedPurchaseListener`: products the user asked for on the app's App Store page, bought with the usual `purchase` |
| Purchase options sheet | `PurchaseOptions.swift` | `PurchaseParams.quantity`, `AppStorePurchaseOptions` (`appAccountToken`, Ask to Buy in the sandbox) |
| Purchases | `PurchaseRestore.swift` | `queryPurchases`, the purchases updated listener, `restorePurchases`; the consume and acknowledge buttons call `PurchaseFlow.handle` |
| Store extensions | `AppStoreFeatures.swift` | `storeExtensions(AppStoreExtensions.self)`: refund request, `appAccountToken(of:)`, `expirationDate(of:)`, `canMakePayments`, `storefront()`, the offer code sheet, `isFamilyShareable(_:)` |

Three more files are not SDK code:

- `Products.swift` — the product IDs, and whether each is consumed (coin packs) or acknowledged (subscriptions).
- `Inventory.swift` — the subscriptions the user has, as `queryPurchases` last returned them.
- `CallLog.swift` — the record of the SDK calls the app made, drawn by the Log tab.

The Log tab lists each SDK call the app made and each purchase update it received, to the millisecond: a `CALL` line when a call starts, and an `OK`, `FAIL`, `PENDING` or `CANCELED` line with the result and the time it took. Chips filter the lines, and the header shares them (the system share sheet) or clears them. To write these lines, the feature files wrap each SDK call in `CallLog.shared.record("name") { … }`, which returns the SDK's result unchanged. Your app does not need the wrapper: call the SDK directly.

Things to notice:

- Names, descriptions and prices come from the store (`ProductDetails.title`, `productDescription` and `formattedPrice`), in the store's currency. The app makes none of its own.
- The character subscriptions are each in their own subscription group, so they are independent. App Store decides upgrades and downgrades by the levels inside one group; `PurchaseParams.subscriptionUpdate` is ignored on iOS.
- `storeExtensions(…)` returns `nil` in another store's build. On Android, the same call with `OneStoreExtensions` gives ONE store's features.
- Restoring purchases is App Store's own step (`restorePurchases`, then `queryPurchases`). On Android, `queryPurchases` alone restores, because the stores keep purchases on their servers.
- `canMakePayments` is `false` when Screen Time or device management turns purchases off. The Purchase screen then shows a notice and its products cannot be tapped. Owned purchases can still be listed and restored; a purchase tried on such a device fails with `.purchaseNotAllowed`.
- A purchase the user starts on the app's App Store page (a promoted in-app purchase) opens the app and hands over only the product. The promoted purchase listener receives it (iOS 16.4 and later) and the app buys it with the usual `purchase` call, at once or later; if the app does not, nothing is bought. A product that arrives before the listener is set is kept by the SDK. To test on a device with a sandbox Apple Account, open `itms-services://?action=purchaseIntent&bundleId=<bundle ID>&productIdentifier=<product ID>` in Safari.
- The offer code sheet (`presentOfferCodeRedeemSheet(in:)`) needs iOS 16; on iOS 15 the result is `.featureNotSupported`. A purchase made with a code arrives through the purchases updated listener.
- `storefront()` gives the country of the user's App Store account as a three-letter code (`KOR`, not `KR`).

## Running this sample

You need Xcode 27 and [Tuist](https://tuist.dev) 4 (`mise.toml` names the version this sample is generated with). The app runs on iOS 15 and later.

The sample takes ONEsdk as a Swift package, pinned in `Project.swift`. Generate the project in this folder, then open `OneSDKQuickstart.xcworkspace`:

```bash
tuist generate
```

Two schemes:

- `OneSDKQuickstart-StoreKitConfig` — the simulator, with the products in `OneSDKQuickstart/Products.storekit`. No signing or App Store Connect setup is needed. Run it from Xcode: the StoreKit configuration is attached only when Xcode launches the app.
- `OneSDKQuickstart` — a device with a sandbox Apple Account (Settings › App Store › Sandbox Account). The app must be signed by your team, with a bundle ID of your own. Register an app with that bundle ID in App Store Connect, with the products in `Products.swift`. Then set the two values at the top of `Project.swift`, or pass them when you generate:

  ```bash
  TUIST_DEVELOPMENT_TEAM=ABCDE12345 TUIST_BUNDLE_ID=com.yourcompany.onesdk.quickstart tuist generate
  ```

The Log tab shows the calls the app made. To see what the SDK does inside, read its log in the Console app or with `log stream --predicate 'subsystem == "com.onestorecorp.sdk"'`. The sample turns the debug log on in Debug builds.

## License

The sample code in this repository is licensed under MIT-0 (see `LICENSE.txt`). You may copy, modify, and use it in your apps without attribution.

ONEsdk, which this sample downloads with Swift Package Manager from [ONE-store/onesdk_ios](https://github.com/ONE-store/onesdk_ios), is not part of this license. ONEsdk is subject to the [One store SDK Service Terms of Use](https://m.onestore.co.kr/common/license/ONESTORE_SDK_TERMS.html), which, among other things, prohibit reverse engineering, decompiling, or modifying the SDK. The ONEstore name, logo, and icons are trademarks of One store Co., Ltd. and are not licensed under MIT-0.
