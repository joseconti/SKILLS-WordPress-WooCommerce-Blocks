---
name: woocommerce-checkout-filters
description: Modify Cart/Checkout strings, labels, button text, and computed values with registerCheckoutFilters; mount UI in slot fills (ExperimentalOrderMeta, ExperimentalOrderShippingPackages, ExperimentalDiscountsMeta, ExperimentalOrderLocalPickupPackages); subscribe to checkout events (onPaymentSetup, onCheckoutValidation, onCheckoutSuccess, onCheckoutFail) and abort/validate the order. Use this skill whenever the user asks to "change the place order button text", "translate cart labels", "modify checkout strings", "add a banner inside checkout summary", "block the order if X", "validate checkout", "registerCheckoutFilters", "ExperimentalOrderMeta", "slot fill checkout", "checkout event subscriber", "onPaymentSetup", "onCheckoutValidation". Triggers in English and Spanish.
version: 0.1.0
---

# Checkout Filters, Slot Fills, and Event Subscribers

Three closely-related JS extensibility surfaces inside the block Cart/Checkout:

1. **Checkout filters** — change strings, labels, computed values.
2. **Slot fills** — mount React components in predefined spots.
3. **Event subscribers** — react to checkout lifecycle events (validate, place order, success, fail).

All three are JS-only. They run in the React tree of the block-based Cart/Checkout and have no equivalent in the legacy shortcode flow.

## Filter registry

```js
import { registerCheckoutFilters } from '@woocommerce/blocks-checkout';
// or, without bundling: const { registerCheckoutFilters } = window.wc.blocksCheckout;

registerCheckoutFilters( 'my-plugin', {
    placeOrderButtonLabel: ( defaultValue, extensions, args ) => {
        const total = args?.cart?.cartTotals?.total_price;
        if ( parseInt( total, 10 ) === 0 ) return 'Get for free';
        return defaultValue;
    },
    proceedToCheckoutButtonLabel: ( label ) => 'Continue to checkout →',
    couponName: ( defaultValue, extensions, args ) => `🏷 ${ defaultValue }`,
} );
```

Signature: `registerCheckoutFilters( namespace, filtersObject )`. Filters within a namespace are isolated — your filter only fires when the cart matches your conditions and never collides with another plugin.

### Available filters

The full list (subject to additions; check `woocommerce-blocks/packages/checkout/filter-registry/`):

| Filter | What it changes |
|--------|-----------------|
| `cartItemClass` | CSS class on each cart line item. |
| `cartItemPrice` | Formatted price string per line item. |
| `cartItemImage` | Image element (or URL) per line item. |
| `itemName` | Product name as shown in cart/checkout. |
| `saleBadgePriceFormat` | Format of the "was X" price on sale badges. |
| `showApplyCouponNotice` | Boolean — whether to show "Coupon applied" success notice. |
| `showRemoveItemLink` | Boolean — show the "Remove" link in cart line items. |
| `subtotalPriceFormat` | Format string for the subtotal column. |
| `totalLabel` | Label for the totals row. |
| `totalValue` | Final value displayed for the totals row. |
| `placeOrderButtonLabel` | "Place order" button text. |
| `contactInformation` | Object describing the contact info section heading/subheading. |
| `additionalCartCheckoutInnerBlockTypes` | Allowed inner blocks of cart/checkout (used to whitelist your block). |
| `couponName` | Display name shown in the coupon list. |
| `proceedToCheckoutButtonLabel` | Cart's "Proceed to checkout" button text. |
| `proceedToCheckoutButtonLink` | URL the button points at. |
| `snackbarNotices` | Whether a category of notices appears in the snackbar. |
| `noticeBlockTypes` | Block types that can render notices. |

The filter callback signature is `( defaultValue, extensions, args ) => newValue`. `args` typically contains `cart` (with `cartItems`, `cartTotals`, `cartCoupons`, etc.) so you can branch on cart state. `extensions` is the bag of data plugins have added via Store API extensions — useful for cross-plugin coordination.

### Conditional values via `args`

```js
registerCheckoutFilters( 'my-plugin', {
    cartItemPrice: ( defaultValue, extensions, args ) => {
        if ( args?.cartItem?.extensions?.[ 'my-plugin' ]?.is_free_gift ) {
            return '<del>' + defaultValue + '</del> FREE';
        }
        return defaultValue;
    },
} );
```

## Slot fills

Slot fills work like Gutenberg's, but for the storefront Cart/Checkout. They expose React components you can `Fill` from your plugin.

```jsx
import { registerPlugin } from '@wordpress/plugins';
import {
    ExperimentalOrderMeta,
    ExperimentalOrderShippingPackages,
    ExperimentalDiscountsMeta,
    ExperimentalOrderLocalPickupPackages,
} from '@woocommerce/blocks-checkout';

const TrustBadges = ( { cart, extensions } ) => (
    <div className="my-plugin-trust-badges">
        <img src="/badge-1.svg" alt="Secure" />
        <img src="/badge-2.svg" alt="Money-back" />
    </div>
);

const Render = () => (
    <>
        <ExperimentalOrderMeta>
            <TrustBadges />
        </ExperimentalOrderMeta>

        <ExperimentalOrderShippingPackages>
            { ( { extensions, shippingRates } ) => (
                <p>Estimated delivery: 2–3 business days.</p>
            ) }
        </ExperimentalOrderShippingPackages>

        <ExperimentalDiscountsMeta>
            <p>Use code <code>WELCOME10</code> for 10% off.</p>
        </ExperimentalDiscountsMeta>

        <ExperimentalOrderLocalPickupPackages>
            { ( { localPickupPackages } ) => /* … */ }
        </ExperimentalOrderLocalPickupPackages>
    </>
);

registerPlugin( 'my-plugin-checkout-slots', { render: Render, scope: 'woocommerce-checkout' } );
```

Important: `scope` MUST be `'woocommerce-checkout'`. Anything else and your fills won't render.

The `Experimental` prefix means the slot is still subject to changes; once stable it'll lose the prefix. Treat the API surface as semi-stable — pin a WooCommerce version range and re-test on upgrades.

### What each slot is for

- `ExperimentalOrderMeta` — appears below the order summary in Cart and Checkout. Use for trust badges, gift options, post-cart upsells.
- `ExperimentalOrderShippingPackages` — appears inside each shipping package row. Use for delivery estimates, carrier info.
- `ExperimentalDiscountsMeta` — appears in the discounts area. Use for available coupons, promo banners.
- `ExperimentalOrderLocalPickupPackages` — appears inside Local Pickup options. Use for opening hours, store maps.

## Event subscribers (the React-side validation)

Inside any custom block (`woocommerce-checkout-extensibility`), you receive event registration hooks. Use them to:

- Validate before the order is processed (`onCheckoutValidation`).
- Hook into payment processing (`onPaymentSetup`) — relevant for payment methods.
- React after success (`onCheckoutSuccess`) — track an order.
- React after failure (`onCheckoutFail`) — log, retry suggestion.

```jsx
import { useEffect } from '@wordpress/element';
import { useDispatch } from '@wordpress/data';

const Block = ( { eventRegistration, emitResponse } ) => {
    const { onCheckoutValidation, onCheckoutSuccess, onCheckoutFail } = eventRegistration;

    useEffect( () => {
        const unsubValidate = onCheckoutValidation( async () => {
            // Example: ensure terms are accepted.
            const accepted = document.getElementById( 'my-terms' )?.checked;
            if ( ! accepted ) {
                return {
                    type:             emitResponse.responseTypes.ERROR,
                    errorMessage:     'You must accept the terms.',
                    validationErrors: { 'my-plugin/terms': 'Please accept the terms.' },
                };
            }
            return true;
        } );

        const unsubSuccess = onCheckoutSuccess( ( { orderId } ) => {
            window.dataLayer?.push( { event: 'purchase', orderId } );
            return true;
        } );

        const unsubFail = onCheckoutFail( ( { processingResponse } ) => {
            console.warn( 'Checkout failed:', processingResponse );
            return true;
        } );

        return () => {
            unsubValidate();
            unsubSuccess();
            unsubFail();
        };
    }, [ onCheckoutValidation, onCheckoutSuccess, onCheckoutFail, emitResponse ] );

    return /* … */;
};
```

### Subscriber return shapes

Each subscriber must return synchronously or via Promise. Recognized shapes:

```js
true                                                          // pass, no message
false                                                         // soft-abort (rare)
{ type: SUCCESS }
{ type: SUCCESS, meta: { paymentMethodData: {...} } }         // payment methods
{ type: FAIL, message: 'Reason' }
{ type: ERROR, errorMessage: 'Reason' }
{ type: ERROR, validationErrors: { 'my-plugin/field': 'Msg' } }  // inline errors
```

`emitResponse.responseTypes` is `{ SUCCESS, FAIL, ERROR }`.

### Available events

- `onCheckoutValidation` — fires after the user clicks "Place order", before the API call. Use this for client-side checks. (Renamed from `onCheckoutValidationBeforeProcessing`.)
- `onPaymentSetup` — for payment methods, build the data payload that goes to `process_payment`. Replaces the older `onPaymentProcessing`.
- `onCheckoutSuccess` — after the order is created.
- `onCheckoutFail` — after the order fails.
- `onCheckoutAfterProcessingWithSuccess` — after `process_payment` succeeded server-side.
- `onCheckoutAfterProcessingWithError` — after server returned an error.
- `onShippingRateSuccess` / `onShippingRateFail` — when the shipping rate changes.

`useCheckoutEventsContext()` is also available if you're outside a block that receives `eventRegistration` as a prop.

## Filter ordering and conflicts

Multiple plugins may register the same filter. WooCommerce composes them in registration order: each plugin's callback runs against the previous result. Stay idempotent.

If your filter must always run last, register on a later hook (e.g. `wp_loaded`); the order of `registerCheckoutFilters` calls in time determines the order in the chain.

## Common mistakes

- Slot fill imports from `@wordpress/edit-post` (Editor SlotFills) instead of `@woocommerce/blocks-checkout` (Cart/Checkout SlotFills) → wrong slots, never render.
- Forgetting `scope: 'woocommerce-checkout'` on `registerPlugin` → fills exist but don't mount.
- Returning a non-truthy value from an event subscriber → checkout treats it as failure.
- Using `Promise.reject` inside a subscriber → unhandled rejection. Resolve with `{ type: ERROR, errorMessage }`.
- Calling `eventRegistration.onCheckoutValidation` outside `useEffect` → runs on every render; the unsubscribe never fires.
- Forgetting `wp_set_script_translations` → string filters return untranslated.
- Reading `args.cart` synchronously in the *first* render → cart can be empty until the API resolves; check for the data and bail until ready.
