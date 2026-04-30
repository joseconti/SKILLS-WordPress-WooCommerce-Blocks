---
name: woocommerce-checkout-extensibility
description: Add custom inner blocks to the WooCommerce Cart, Checkout, and Mini Cart blocks. Wire up the PHP-side IntegrationInterface (woocommerce_blocks_checkout_block_registration / woocommerce_blocks_cart_block_registration / woocommerce_blocks_mini-cart_block_registration), register blocks with the right parent, and mount React components with registerCheckoutBlock so they actually appear in the rendered Checkout. Use this skill whenever the user wants to "add a block to the checkout", "newsletter checkbox at checkout", "gift message field at checkout", "custom block inside the cart", "registerCheckoutBlock", "IntegrationInterface", "IntegrationRegistry", "woocommerce_blocks_checkout_block_registration", "extension cart update", "extensionCartUpdate". Triggers in English and Spanish.
version: 0.1.0
---

# Cart/Checkout/Mini Cart Extensibility

Three pieces fit together:

1. **A regular Gutenberg block** with `parent` set to one of WooCommerce's inner-block slugs.
2. **A PHP `IntegrationInterface`** that enqueues your JS at the right hook.
3. **A JS-side `registerCheckoutBlock`** call that maps the block name to the React component the Checkout tree should render.

This is the bedrock pattern for *every* custom inner block — whether it's a newsletter checkbox, a gift wrap option, a delivery time picker, etc.

## End-to-end recipe

The example below adds a "Newsletter signup" checkbox inside the Contact Information block of the Checkout.

### 1) `block.json`

```json
{
  "$schema": "https://schemas.wp.org/trunk/block.json",
  "apiVersion": 3,
  "name": "my-plugin/newsletter-signup",
  "title": "Newsletter signup",
  "category": "woocommerce",
  "description": "Lets the customer opt-in to the newsletter at checkout.",
  "parent": [ "woocommerce/checkout-contact-information-block" ],
  "supports": {
    "html": false,
    "multiple": false
  },
  "attributes": {
    "label":   { "type": "string", "default": "Subscribe to our newsletter" },
    "default": { "type": "boolean", "default": false }
  },
  "editorScript": "file:./index.js"
}
```

`parent` is the *only* place the inner-block targeting is declared. `multiple: false` prevents duplicates.

### 2) Editor entry (`index.js`)

```jsx
import { registerBlockType } from '@wordpress/blocks';
import { useBlockProps } from '@wordpress/block-editor';
import { CheckboxControl } from '@wordpress/components';
import metadata from './block.json';

const Edit = ( { attributes, setAttributes } ) => {
    const blockProps = useBlockProps();
    return (
        <div { ...blockProps }>
            <CheckboxControl
                label={ attributes.label }
                checked={ attributes.default }
                onChange={ ( value ) => setAttributes( { default: value } ) }
            />
        </div>
    );
};

registerBlockType( metadata.name, { edit: Edit, save: () => null } );
```

### 3) Frontend React component (`frontend.js`)

```jsx
import { registerCheckoutBlock } from '@woocommerce/blocks-checkout';
import { useState, useEffect } from '@wordpress/element';
import { CheckboxControl } from '@wordpress/components';
import { extensionCartUpdate } from '@woocommerce/blocks-checkout';
import metadata from './block.json';

const Block = ( { attributes } ) => {
    const [ subscribed, setSubscribed ] = useState( attributes.default ?? false );

    useEffect( () => {
        extensionCartUpdate( {
            namespace: 'my-plugin-newsletter',
            data:      { subscribed },
        } );
    }, [ subscribed ] );

    return (
        <CheckboxControl
            label={ attributes.label }
            checked={ subscribed }
            onChange={ setSubscribed }
        />
    );
};

registerCheckoutBlock( {
    metadata,
    component: Block,
} );
```

Notes:

- `registerCheckoutBlock` lives in `@woocommerce/blocks-checkout` (or `window.wc.blocksCheckout` if you don't bundle).
- `extensionCartUpdate` posts to `/wc/store/v1/cart/extensions` so the Store API holds your data on the server. See `woocommerce-store-api`.

### 4) PHP `IntegrationInterface`

```php
namespace MyPlugin;

use Automattic\WooCommerce\Blocks\Integrations\IntegrationInterface;

class Newsletter_Integration implements IntegrationInterface {

    public function get_name() {
        return 'my-plugin-newsletter';
    }

    public function initialize() {
        $asset = require __DIR__ . '/build/newsletter/frontend.asset.php';

        wp_register_script(
            'my-plugin-newsletter-frontend',
            plugins_url( 'build/newsletter/frontend.js', __FILE__ ),
            $asset['dependencies'],
            $asset['version'],
            true
        );

        wp_set_script_translations(
            'my-plugin-newsletter-frontend',
            'my-plugin'
        );

        // Register the block on the PHP side too.
        register_block_type( __DIR__ . '/build/newsletter' );
    }

    public function get_script_handles() {
        return array( 'my-plugin-newsletter-frontend' );
    }

    public function get_editor_script_handles() {
        return array(); // Editor script is registered via block.json.
    }

    public function get_script_data() {
        return array(
            'defaultLabel' => __( 'Subscribe to our newsletter', 'my-plugin' ),
        );
    }
}
```

### 5) Register the integration

```php
use Automattic\WooCommerce\Blocks\Integrations\IntegrationRegistry;
use MyPlugin\Newsletter_Integration;

add_action( 'woocommerce_blocks_loaded', function () {
    add_action( 'woocommerce_blocks_checkout_block_registration', function ( IntegrationRegistry $registry ) {
        $registry->register( new Newsletter_Integration() );
    } );

    // If the same block also makes sense in the Cart:
    add_action( 'woocommerce_blocks_cart_block_registration', function ( IntegrationRegistry $registry ) {
        $registry->register( new Newsletter_Integration() );
    } );

    // For the Mini Cart, use the (oddly-named) hook:
    // add_action( 'woocommerce_blocks_mini-cart_block_registration', ... );
} );
```

After `npm run build`, activate the plugin. The block appears as a customizable inner block of Contact Information; when present, the React component renders for shoppers and the Store API receives the data.

## When to add the block to which place

| Place | Hook | Parent slug |
|-------|------|-------------|
| Checkout | `woocommerce_blocks_checkout_block_registration` | one of the inner-block slugs (see `woocommerce-blocks` orchestrator) |
| Cart | `woocommerce_blocks_cart_block_registration` | `woocommerce/cart-items-block`, `woocommerce/cart-totals-block`, etc. |
| Mini Cart | `woocommerce_blocks_mini-cart_block_registration` (note the dash) | `woocommerce/mini-cart-footer-block`, etc. |

Pick the right `parent` based on where it makes UX sense. A newsletter signup belongs in Contact Information; a gift message belongs in Order Information; a "trust badges" block belongs near the actions.

## Available `parent` slugs (Checkout)

- `woocommerce/checkout-contact-information-block`
- `woocommerce/checkout-shipping-method-block`
- `woocommerce/checkout-pickup-options-block`
- `woocommerce/checkout-shipping-address-block`
- `woocommerce/checkout-billing-address-block`
- `woocommerce/checkout-shipping-methods-block`
- `woocommerce/checkout-payment-block`
- `woocommerce/checkout-additional-information-block`
- `woocommerce/checkout-order-note-block`
- `woocommerce/checkout-terms-block`
- `woocommerce/checkout-actions-block`
- (Cart and Mini Cart have parallel slug families; see `woocommerce-blocks`.)

## Reading shopper data inside the React component

For data already in the cart or order:

```jsx
import {
    useShippingData,
    useStoreCart,
    usePaymentMethodData,
    useEditorContext,
} from '@woocommerce/blocks-checkout';

const Block = () => {
    const { shippingRates, selectShippingRate } = useShippingData();
    const { cartItems, cartTotals, cartCoupons } = useStoreCart();
    const editor = useEditorContext(); // { isEditor: true } in admin
    return /* … */;
};
```

These hooks are stable. Don't reach into Redux directly — the public API is the hooks.

## Sending data back: `extensionCartUpdate`

```js
import { extensionCartUpdate } from '@woocommerce/blocks-checkout';

extensionCartUpdate( {
    namespace: 'my-plugin-newsletter',
    data:      { subscribed: true },
} );
```

This calls `POST /wc/store/v1/cart/extensions` and triggers any registered update callbacks on your namespace (PHP side: `ExtendSchema::register_update_callback`). See `woocommerce-store-api`.

## Available namespaces and conflicts

Every plugin should pick a unique namespace string and stick to it across `IntegrationInterface::get_name()`, `extensionCartUpdate.namespace`, `registerCheckoutFilters` first argument, and `ExtendSchema::register_endpoint_data` `namespace`. WooCommerce keeps these data buckets isolated, so two plugins won't trip over each other unless they pick the same name.

## Validation: blocking the order from the React side

You can register a checkout *event subscriber* that fires when the user clicks "Place order". See `woocommerce-checkout-filters` (event subscribers section) — they live in that adjacent skill because they're closely tied to filters.

## Common mistakes

- Setting `parent` correctly but forgetting `registerCheckoutBlock` → the block appears in the editor but disappears on the frontend (because the React tree doesn't know what component to mount).
- Using `init` instead of `woocommerce_blocks_loaded` to register the integration → the IntegrationRegistry isn't ready yet.
- Using `woocommerce_blocks_mini_cart_block_registration` (underscore) instead of `woocommerce_blocks_mini-cart_block_registration` (dash) → silent no-op.
- Hardcoding script URLs instead of reading `*.asset.php` → cache-busting and dependency declaration both break.
- Loading two namespaces (`my-plugin-newsletter` for `extensionCartUpdate` and `my-plugin/newsletter` for `ExtendSchema`) → data appears in different buckets; settle on one.
- Forgetting `wp_set_script_translations` → translations don't load on the frontend script.
