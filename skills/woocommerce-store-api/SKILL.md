---
name: woocommerce-store-api
description: Extend the WooCommerce Store API (/wc/store/v1/*) — add custom data to /cart, /cart/items, /checkout, /products via ExtendSchema::register_endpoint_data, register update callbacks for /cart/extensions, build custom REST endpoints under wc/store/v1, handle Cart-Token authentication, and consume the data in the React Cart/Checkout. Use this skill whenever the user asks to "extend the store API", "add data to /cart", "send data with the cart", "extensionCartUpdate", "register_endpoint_data", "ExtendSchema", "register_update_callback", "Store API", "/wc/store/v1/cart", "Cart-Token", "custom REST endpoint for cart", "expose plugin data to the storefront". Triggers in English and Spanish.
version: 0.1.0
---

# Store API Extensions

The Store API (`/wc/store/v1/*`) is the public REST surface used by the block-based Cart and Checkout. It's a different beast from the admin REST API (`/wc/v3/*`):

- **Cart-Token authentication** — guests can interact with the cart safely; the token is rotated per session.
- **Schemas are extensible** — plugins can attach data to standard responses without writing new endpoints.
- **Update callbacks** — `POST /cart/extensions` lets the React UI mutate plugin-side state.

## Endpoints you can extend

The schemas accepting `register_endpoint_data` are:

- `cart` — `GET /wc/store/v1/cart`
- `cart-items` — `GET /wc/store/v1/cart/items` (per item)
- `checkout` — `GET/POST /wc/store/v1/checkout`
- `product` — `GET /wc/store/v1/products` (per product)

## Adding data to a response

```php
namespace MyPlugin;

use Automattic\WooCommerce\StoreApi\Schemas\ExtendSchema;
use Automattic\WooCommerce\StoreApi\Schemas\V1\CartSchema;
use Automattic\WooCommerce\StoreApi\Schemas\V1\CartItemSchema;
use Automattic\WooCommerce\StoreApi\Schemas\V1\CheckoutSchema;
use Automattic\WooCommerce\StoreApi\StoreApi;

add_action( 'woocommerce_blocks_loaded', function () {

    /** @var ExtendSchema $extend */
    $extend = StoreApi::container()->get( ExtendSchema::class );

    // Add data to the cart endpoint.
    $extend->register_endpoint_data( array(
        'endpoint'        => CartSchema::IDENTIFIER,
        'namespace'       => 'my-plugin',
        'schema_callback' => static function () {
            return array(
                'subscribed' => array(
                    'description' => 'Whether shopper opted into the newsletter.',
                    'type'        => 'boolean',
                    'context'     => array( 'view', 'edit' ),
                    'readonly'    => true,
                ),
                'gift_message' => array(
                    'description' => 'Optional gift message.',
                    'type'        => array( 'string', 'null' ),
                    'context'     => array( 'view', 'edit' ),
                    'readonly'    => true,
                ),
            );
        },
        'data_callback'   => static function () {
            $session = WC()->session->get( 'my-plugin' ) ?: array();
            return array(
                'subscribed'   => (bool) ( $session['subscribed'] ?? false ),
                'gift_message' => $session['gift_message'] ?? null,
            );
        },
    ) );

    // Add per-item data.
    $extend->register_endpoint_data( array(
        'endpoint'        => CartItemSchema::IDENTIFIER,
        'namespace'       => 'my-plugin',
        'schema_callback' => static function () {
            return array(
                'is_free_gift' => array(
                    'description' => 'Whether this item was added as a free gift.',
                    'type'        => 'boolean',
                    'context'     => array( 'view', 'edit' ),
                    'readonly'    => true,
                ),
            );
        },
        'data_callback'   => static function ( $cart_item ) {
            return array(
                'is_free_gift' => ! empty( $cart_item['extensions']['my-plugin']['is_free_gift'] ),
            );
        },
    ) );

    // Update callback for /cart/extensions
    $extend->register_update_callback( array(
        'namespace' => 'my-plugin',
        'callback'  => static function ( $data ) {
            $session              = WC()->session->get( 'my-plugin' ) ?: array();
            $session['subscribed']   = ! empty( $data['subscribed'] );
            $session['gift_message'] = isset( $data['gift_message'] )
                ? sanitize_text_field( $data['gift_message'] )
                : ( $session['gift_message'] ?? null );
            WC()->session->set( 'my-plugin', $session );
        },
    ) );
} );
```

The data ends up in responses as:

```json
{
  "items": [...],
  "totals": {...},
  "extensions": {
    "my-plugin": {
      "subscribed": true,
      "gift_message": "Happy birthday"
    }
  }
}
```

## Reading the data in the React side

```jsx
import { useStoreCart } from '@woocommerce/blocks-checkout';

const Block = () => {
    const { extensions } = useStoreCart();
    const myPluginData   = extensions?.[ 'my-plugin' ] ?? {};
    return (
        <p>{ myPluginData.subscribed ? 'Subscribed' : 'Not subscribed' }</p>
    );
};
```

For per-item data:

```jsx
import { useStoreCart } from '@woocommerce/blocks-checkout';

const ItemBadge = ( { cartItem } ) => {
    const isGift = cartItem.extensions?.[ 'my-plugin' ]?.is_free_gift;
    return isGift ? <span>Free gift</span> : null;
};
```

## Sending data — `extensionCartUpdate`

```js
import { extensionCartUpdate } from '@woocommerce/blocks-checkout';

extensionCartUpdate( {
    namespace: 'my-plugin',
    data:      { subscribed: true, gift_message: 'Happy birthday' },
} );
```

This calls `POST /wc/store/v1/cart/extensions` with `{ namespace, data }`. The Store API routes the call to the matching `register_update_callback`, runs it server-side, then re-fetches the cart and updates the React state.

## Committing data to the order

Sessions don't survive checkout. To persist data on the order, hook into the order creation:

```php
add_action( 'woocommerce_store_api_checkout_update_order_from_request', function ( $order, $request ) {
    $session = WC()->session->get( 'my-plugin' ) ?: array();
    if ( ! empty( $session['gift_message'] ) ) {
        $order->update_meta_data( '_my_plugin_gift_message', $session['gift_message'] );
    }
    if ( ! empty( $session['subscribed'] ) ) {
        $order->update_meta_data( '_my_plugin_subscribed', 'yes' );
    }
}, 10, 2 );
```

`woocommerce_store_api_checkout_update_order_from_request` fires when the order is being created from the Checkout block. `$request` is the `WP_REST_Request`, with `extensions` available at `$request->get_param( 'extensions' )`.

## Authentication and Cart-Token

Guests can call the Store API thanks to **Cart-Token**, a JWT-style token sent in the `Cart-Token` header. The block UI handles it automatically. For your own JS calls:

```js
import apiFetch from '@wordpress/api-fetch';
import { CART_STORE_KEY } from '@woocommerce/block-data';
import { dispatch } from '@wordpress/data';

await apiFetch( {
    path:    '/wc/store/v1/cart/extensions',
    method:  'POST',
    headers: { 'Cart-Token': window.wcStoreApiNonce ?? '' }, // usually injected by Woo automatically
    data:    { namespace: 'my-plugin', data: { subscribed: true } },
} );
```

When using the official `@woocommerce/block-data` store actions, the headers are managed for you — prefer them.

For authenticated REST clients (server-to-server, mobile apps), use `Authorization: Bearer <jwt>` or the WordPress Application Passwords / Basic Auth plugin chain. Guest token is for browser-side only.

## Custom endpoints under `/wc/store/v1`

For data that doesn't fit the existing schemas, register a fully custom endpoint:

```php
use Automattic\WooCommerce\StoreApi\StoreApi;

add_action( 'woocommerce_blocks_loaded', function () {
    $controller = new MyPlugin\Routes\GiftWrap_Route();
    $controller->register_routes();
} );

namespace MyPlugin\Routes;

use WP_REST_Request;
use WP_REST_Response;

class GiftWrap_Route {
    public function register_routes() {
        register_rest_route( 'wc/store/v1', '/my-plugin/gift-wrap-options', array(
            array(
                'methods'             => 'GET',
                'callback'            => array( $this, 'get_options' ),
                'permission_callback' => '__return_true',
            ),
        ) );
    }

    public function get_options( WP_REST_Request $request ): WP_REST_Response {
        return rest_ensure_response( array(
            array( 'id' => 'standard', 'price' => 3.00, 'label' => __( 'Standard', 'my-plugin' ) ),
            array( 'id' => 'premium',  'price' => 7.00, 'label' => __( 'Premium', 'my-plugin' ) ),
        ) );
    }
}
```

For rate-limiting / Cart-Token-aware permissions, extend `Automattic\WooCommerce\StoreApi\Routes\V1\AbstractRoute` instead of `register_rest_route` directly.

## Caching

The Store API responses are not cached by default; `WC()->cart` runs every request. If your `data_callback` is expensive, cache its output keyed by cart hash:

```php
'data_callback' => static function () {
    $cart_hash = WC()->cart->get_cart_hash();
    $cache_key = 'my_plugin_extensions_' . $cart_hash;
    $cached    = wp_cache_get( $cache_key, 'my-plugin' );
    if ( false !== $cached ) return $cached;

    $data = expensive_compute();
    wp_cache_set( $cache_key, $data, 'my-plugin', 60 );
    return $data;
},
```

## Common mistakes

- Calling `register_endpoint_data` on `init` instead of `woocommerce_blocks_loaded` → `ExtendSchema` isn't bound yet.
- Using `WC()->cart` inside `schema_callback` (which is called once at boot) — keep schema callbacks free of session/cart access; do the work in `data_callback`.
- Using a `namespace` in `extensionCartUpdate` that doesn't match the `register_update_callback` namespace → server returns 200 but the callback never runs.
- Returning `null` from `data_callback` when you mean "absent" → the API fails to encode; return `array()` or omit the entry from `schema_callback`.
- Storing strings without sanitization in the update callback → eventually shows up in the customer's account or order; sanitize on every write.
- Forgetting to commit data to the order in `woocommerce_store_api_checkout_update_order_from_request` → values are session-only and disappear after checkout.
- Building a custom endpoint under `wc/v3` and trying to call it from the Cart/Checkout block → CORS/cookies behave differently. Stay under `wc/store/v1` for storefront-side things.
