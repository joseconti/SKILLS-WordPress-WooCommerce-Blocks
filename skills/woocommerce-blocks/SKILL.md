---
name: woocommerce-blocks
description: Master orchestrator for the WooCommerce block ecosystem — block-based Cart, Checkout, Mini Cart, Product Collection, Single Product blocks, and every extensibility surface (payment methods, shipping, additional fields, Store API, slot fills, filters, IntegrationInterface). Use this skill whenever the user mentions WooCommerce blocks, Cart block, Checkout block, Mini Cart, "metodos de pago", "metodos de envio", "campos extra del checkout", "Store API", "registerPaymentMethod", "registerExpressPaymentMethod", "registerCheckoutFilters", "ExtendSchema", "Product Collection", "IntegrationInterface", "registerCheckoutBlock", "woocommerce/checkout-*", or any task that involves customizing what WooCommerce shows or does in the block editor or storefront. Triggers in English and Spanish.
version: 0.1.0
---

# WooCommerce Blocks — Master Orchestrator

This is the entry point for any task touching WooCommerce's block-based features. WooCommerce ships its own blocks (Cart, Checkout, Mini Cart, Product Collection, Single Product, etc.), and they have a *separate* extensibility model from generic Gutenberg blocks. Read this file first, then load the specialized sub-skill that fits.

## Where WooCommerce blocks live

In modern stores (WooCommerce 8+), the storefront pages are built with blocks:

- **Cart page** uses the `woocommerce/cart` block.
- **Checkout page** uses the `woocommerce/checkout` block.
- **Mini Cart** is a block usable in headers/sidebars.
- **Shop pages** use `woocommerce/product-collection` (the modern replacement of "Products" block).
- **Single product pages** use a template made of single-product blocks (`woocommerce/product-title`, `woocommerce/product-price`, `woocommerce/product-image-gallery`, `woocommerce/product-summary`, `woocommerce/add-to-cart-form`, `woocommerce/product-meta`, `woocommerce/product-reviews`, etc.).
- **Order summary, totals, taxes, fees, coupons, shipping** all live as inner blocks of Cart/Checkout.

The Cart and Checkout blocks have a *fixed inner-block tree* (see below) and the blocks of that tree are the canonical extension points.

## Decision tree

```
User wants to…
│
├─ Add or customize a payment method
│   └─→ woocommerce-payment-methods
│       (registerPaymentMethod, registerExpressPaymentMethod, AbstractPaymentMethodType)
│
├─ Add or customize a shipping method / Local Pickup
│   └─→ woocommerce-shipping-methods
│
├─ Add an extra field to the checkout form (contact, address, or order info)
│   └─→ woocommerce-additional-fields
│       (woocommerce_register_additional_checkout_field)
│
├─ Add a custom inner block to the Cart/Checkout (e.g. newsletter signup, gift message)
│   └─→ woocommerce-checkout-extensibility
│       (IntegrationInterface, registerCheckoutBlock)
│
├─ Modify a label, button text, or computed value displayed in Cart/Checkout
│   └─→ woocommerce-checkout-filters
│       (registerCheckoutFilters, slot fills, event subscribers)
│
├─ Send extra data through the Cart/Checkout REST API or add a custom endpoint
│   └─→ woocommerce-store-api
│       (ExtendSchema::register_endpoint_data, Cart-Token, /wc/store/v1/*)
│
├─ Modify product listings (Shop, archive pages, "Featured products" lists)
│   └─→ woocommerce-product-collection
│       (registerProductCollection, registerCollectionFilters)
│
└─ Just use Gutenberg APIs (any block.json, render.php, Interactivity API, theme.json
   stuff that isn't WooCommerce-specific)
    └─→ Switch back to gutenberg-blocks
```

## The mental model

WooCommerce extensibility has three layers, and most plugin work touches all three:

1. **PHP server** — `IntegrationInterface` registers scripts/styles/data, `AbstractPaymentMethodType` registers payment methods, `ExtendSchema` adds fields to Store API responses, and PHP filters (`woocommerce_blocks_*`) hook into block registration.

2. **JS client** — `@woocommerce/blocks-registry` provides `registerPaymentMethod`, `registerExpressPaymentMethod`, `registerCheckoutBlock`. `@woocommerce/blocks-checkout` provides `registerCheckoutFilters`, `extensionCartUpdate`, slot fill components (`ExperimentalOrderMeta`, `ExperimentalOrderShippingPackages`, …), and `useCheckoutEventsContext` for event subscribers.

3. **Inner block tree** — extension blocks have a `parent` set to one of the WooCommerce inner blocks (see "Inner block reference" below). That places them where the user expects.

## Inner block reference (Cart/Checkout)

The Checkout block contains a deterministic tree:

```
woocommerce/checkout
├── woocommerce/checkout-fields-block          ← the form column
│   ├── woocommerce/checkout-express-payment-block
│   ├── woocommerce/checkout-contact-information-block
│   ├── woocommerce/checkout-shipping-method-block
│   ├── woocommerce/checkout-pickup-options-block
│   ├── woocommerce/checkout-shipping-address-block
│   ├── woocommerce/checkout-billing-address-block
│   ├── woocommerce/checkout-shipping-methods-block
│   ├── woocommerce/checkout-payment-block
│   ├── woocommerce/checkout-additional-information-block
│   ├── woocommerce/checkout-order-note-block
│   ├── woocommerce/checkout-terms-block
│   └── woocommerce/checkout-actions-block
└── woocommerce/checkout-totals-block          ← the summary column
    └── woocommerce/checkout-order-summary-block
        ├── woocommerce/checkout-order-summary-cart-items
        ├── woocommerce/checkout-order-summary-coupon-form
        ├── woocommerce/checkout-order-summary-subtotal
        ├── woocommerce/checkout-order-summary-fee
        ├── woocommerce/checkout-order-summary-discount
        ├── woocommerce/checkout-order-summary-shipping
        ├── woocommerce/checkout-order-summary-taxes
        └── woocommerce/checkout-order-summary-totals
```

Cart has a parallel structure (`woocommerce/cart`, `woocommerce/cart-items-block`, `woocommerce/cart-totals-block`, etc.). The Mini Cart's inner blocks include `woocommerce/mini-cart-items-block`, `woocommerce/mini-cart-products-table-block`, `woocommerce/mini-cart-footer-block`, `woocommerce/mini-cart-cart-button-block`, `woocommerce/mini-cart-checkout-button-block`, `woocommerce/empty-mini-cart-contents-block`.

To insert a custom block "after the email field in the Contact Information block", set `parent: ["woocommerce/checkout-contact-information-block"]` in your `block.json`.

## Field locations (Additional Checkout Fields API)

```
contact   → block: woocommerce/checkout-contact-information-block
            stored on: customer (user account)

address   → block: woocommerce/checkout-shipping-address-block + checkout-billing-address-block
            stored on: order + customer
            renders inside both shipping and billing forms

order     → block: woocommerce/checkout-additional-information-block
            stored on: order only
```

## Defaults to assume (2026)

- **WooCommerce ≥ 9.0**, WordPress ≥ 6.7. The Additional Fields API is stable since 8.9.
- The block-based Cart/Checkout is canonical; the shortcode flow is legacy.
- Payment integration: classic `WC_Payment_Gateway` for the gateway logic (`process_payment`), plus the new `AbstractPaymentMethodType` + `registerPaymentMethod` pair to expose it to the Checkout block. You need both.
- Shipping: classic `WC_Shipping_Method` (calculation), plus optional integration data for the Cart/Checkout blocks via Store API extension or hooks like `woocommerce_store_api_cart_calculate_shipping`.
- Custom inner blocks: register the block normally with `register_block_type` and `parent: [...]`; add a JS-side `registerCheckoutBlock` so the block actually mounts in the Checkout's React tree.
- Always use a unique **namespace** for your filters and Store API extensions so multiple plugins don't collide.

## Common operating mistake

Mixing the old (shortcode) Checkout customization paths (`woocommerce_checkout_fields` filter, `woocommerce_form_field`) with the new block-based API. They live in parallel realities. For block-based Cart/Checkout, ignore the old filter (it has zero effect) and use:

- `woocommerce_register_additional_checkout_field()` for fields.
- `registerCheckoutFilters()` for labels/strings.
- `IntegrationInterface` + `registerCheckoutBlock` for inner blocks.
- `ExtendSchema::register_endpoint_data()` for data carried by the API.

If a code snippet you find online uses `woocommerce_checkout_fields` and the user is on the block-based Checkout, that snippet doesn't apply.

## Required reading before extending

When the user wants to extend Cart/Checkout in any way, the canonical loading order is:

1. This skill (you're here).
2. The specialized sub-skill (e.g. `woocommerce-payment-methods`).
3. Optionally `woocommerce-checkout-extensibility` for the IntegrationInterface boilerplate (every plugin that registers JS for Cart/Checkout needs it).

When the user wants to send extra data with the order or read it back, also load `woocommerce-store-api`.

## Sources

- WooCommerce developer docs: <https://developer.woocommerce.com/docs/block-development/>
- Cart and Checkout extensibility overview: <https://developer.woocommerce.com/docs/block-development/extensible-blocks/cart-and-checkout-blocks/>
- Store API: <https://developer.woocommerce.com/docs/apis/store-api/>
- Repository: <https://github.com/woocommerce/woocommerce> (modules in `plugins/woocommerce/client/blocks/`)
