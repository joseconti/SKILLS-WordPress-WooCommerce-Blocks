---
name: woocommerce-shipping-methods
description: Build custom WooCommerce shipping methods (WC_Shipping_Method) and integrate them with the block-based Cart/Checkout — calculate_shipping, init_form_fields, instance settings, shipping zones, surfacing rates via Store API, Local Pickup block, choosing/displaying shipping in the React-based Checkout. Use this skill whenever the user asks to "add a shipping method", "create a shipping option", "metodo de envio personalizado", "WC_Shipping_Method", "calculate_shipping", "shipping zones", "Local Pickup", "free shipping over X", "shipping by weight/postcode/country", "metas de envio en la Store API", "extension_data shipping rate". Triggers in English and Spanish.
version: 0.1.0
---

# Custom Shipping Methods (with Block Cart/Checkout)

WooCommerce's shipping system is the same regardless of whether the storefront uses shortcodes or blocks. The block-based Cart and Checkout simply *consume* whatever rates the shipping system produces. The integration points are:

1. **Shipping method class** — `WC_Shipping_Method` subclass, registered with `woocommerce_shipping_methods` filter.
2. **Per-zone configuration** — instance settings (the form shown when admins add the method to a zone).
3. **Rate surfacing** — `calculate_shipping( $package )` adds rates with `add_rate()`.
4. **Rendering in the block Checkout** — automatic; rates with `label`, `cost`, `id` show up in `woocommerce/checkout-shipping-methods-block`.
5. **Extra metadata for the React UI** — via `meta_data` on the rate, or via Store API extension data (see `woocommerce-store-api`).

## Minimal custom shipping method

```php
add_action( 'woocommerce_shipping_init', function () {

    if ( class_exists( 'My_Plugin_Shipping_Method' ) ) {
        return;
    }

    class My_Plugin_Shipping_Method extends WC_Shipping_Method {

        public function __construct( $instance_id = 0 ) {
            $this->id                 = 'my_plugin_shipping';
            $this->instance_id        = absint( $instance_id );
            $this->method_title       = __( 'My Shipping', 'my-plugin' );
            $this->method_description = __( 'Calculate rates against our internal API.', 'my-plugin' );
            $this->supports           = array(
                'shipping-zones',
                'instance-settings',
                'instance-settings-modal',
            );

            $this->init();
        }

        public function init() {
            $this->init_form_fields();
            $this->init_settings();

            $this->title   = $this->get_option( 'title' );
            $this->enabled = $this->get_option( 'enabled' );

            add_action( 'woocommerce_update_options_shipping_' . $this->id,
                array( $this, 'process_admin_options' ) );
        }

        public function init_form_fields() {
            $this->instance_form_fields = array(
                'title' => array(
                    'title'       => __( 'Method title', 'my-plugin' ),
                    'type'        => 'text',
                    'description' => __( 'Shown to the shopper.', 'my-plugin' ),
                    'default'     => __( 'My Shipping', 'my-plugin' ),
                    'desc_tip'    => true,
                ),
                'free_threshold' => array(
                    'title'       => __( 'Free shipping threshold', 'my-plugin' ),
                    'type'        => 'price',
                    'description' => __( 'Order subtotal above which shipping is free. 0 = never free.', 'my-plugin' ),
                    'default'     => '0',
                ),
                'flat_cost' => array(
                    'title'   => __( 'Flat cost', 'my-plugin' ),
                    'type'    => 'price',
                    'default' => '5.00',
                ),
            );
        }

        public function calculate_shipping( $package = array() ) {
            $threshold = (float) $this->get_instance_option( 'free_threshold', 0 );
            $cost      = (float) $this->get_instance_option( 'flat_cost', 0 );

            $cart_subtotal = 0;
            foreach ( $package['contents'] as $item ) {
                $cart_subtotal += (float) $item['line_total'];
            }

            if ( $threshold > 0 && $cart_subtotal >= $threshold ) {
                $cost = 0;
            }

            $this->add_rate( array(
                'id'        => $this->get_rate_id(),
                'label'     => $this->title,
                'cost'      => $cost,
                'package'   => $package,
                'meta_data' => array(
                    'estimated_days' => '2-3',
                ),
            ) );
        }
    }
} );

add_filter( 'woocommerce_shipping_methods', function ( $methods ) {
    $methods['my_plugin_shipping'] = 'My_Plugin_Shipping_Method';
    return $methods;
} );
```

Once registered, admins can add this method to any shipping zone in WooCommerce → Settings → Shipping. The block Checkout automatically lists it in the shipping options.

## Anatomy of a rate

`add_rate()` accepts:

```php
$this->add_rate( array(
    'id'        => 'my_plugin_shipping:1',  // unique per package
    'label'     => 'Express',
    'cost'      => 12.50,                    // pre-tax total or per-item array
    'taxes'     => array(),                  // override calculated taxes
    'calc_tax'  => 'per_item',               // 'per_item' | 'per_order'
    'meta_data' => array(                    // exposed on the order
        'estimated_days' => '2-3',
        'carrier'        => 'My Carrier',
    ),
    'package'   => $package,                 // pass through the package
) );
```

`meta_data` shows up in admin order screens and in `WC_Order_Item_Shipping::get_meta()`. To send arbitrary structured data to the Cart/Checkout block UI, use Store API extensions (see `woocommerce-store-api`).

## Local Pickup

WooCommerce ships a built-in Local Pickup integration with the block Checkout. To define pickup locations programmatically:

```php
add_action( 'admin_init', function () {
    $existing = get_option( 'pickup_location_pickup_locations', array() );
    if ( empty( $existing ) ) {
        update_option( 'pickup_location_pickup_locations', array(
            array(
                'name'    => __( 'Main store', 'my-plugin' ),
                'address' => array(
                    'address_1' => '123 Main St',
                    'city'      => 'Madrid',
                    'state'     => '',
                    'postcode'  => '28001',
                    'country'   => 'ES',
                ),
                'details' => __( 'Open 9:00–20:00, Mon–Sat.', 'my-plugin' ),
                'enabled' => true,
            ),
        ) );
    }
} );
```

The Local Pickup block (`woocommerce/checkout-pickup-options-block`) renders these automatically when "Local pickup" is enabled. To customize the rendering, you can register a custom block as a child of the pickup options block (see `woocommerce-checkout-extensibility`).

## Surfacing extra info to the React UI

Two paths:

### 1) Add structured data via Store API extension

Best when the data is per-cart, not per-rate. See `woocommerce-store-api`.

### 2) Add `meta_data` to the rate, then read it in JS

Each rate's `meta_data` is exposed on `cart.shipping_rates[*].meta_data`:

```js
import { useShippingData } from '@woocommerce/blocks-checkout';

const ShippingDelay = () => {
    const { shippingRates } = useShippingData();
    const selected = shippingRates[ 0 ]?.shipping_rates?.find( r => r.selected );
    const days     = selected?.meta_data?.find( m => m.key === 'estimated_days' )?.value;
    return days ? <p>Estimated delivery: { days } days.</p> : null;
};
```

You can place this React component as a custom inner block under `woocommerce/checkout-shipping-methods-block`.

## Filtering shipping during cart/checkout calculation

To recalculate or restrict shipping based on cart state:

```php
add_filter( 'woocommerce_package_rates', function ( $rates, $package ) {
    // Hide expensive rates for small orders.
    foreach ( $rates as $key => $rate ) {
        if ( $rate->cost > 50 && $package['contents_cost'] < 30 ) {
            unset( $rates[ $key ] );
        }
    }
    return $rates;
}, 10, 2 );
```

The block Checkout re-runs shipping calculation when address/cart change; this filter re-applies each time.

## Updating shipping from the React side

When the shopper picks a rate, the Checkout calls `POST /wc/store/v1/cart/select-shipping-rate`. You don't typically need to do anything on the JS side — the hook fires automatically. To trigger a re-calculation programmatically:

```js
import { dispatch } from '@wordpress/data';
import { CART_STORE_KEY } from '@woocommerce/block-data';

await dispatch( CART_STORE_KEY ).selectShippingRate( 'my_plugin_shipping:1' );
```

## When to choose your own method vs. configuring core

- A flat-rate method with a small twist? Use core's "Flat rate" with the included shortcodes (`[fee]`, `[qty]`).
- A method that depends on real-time data (carrier API, distance, weight tiers)? Build your own.
- A method that's free above a threshold for some cart contents but not others? Probably your own.
- Just need to filter what's shown? `woocommerce_package_rates`, no new method needed.

## Common mistakes

- Registering the class on `plugins_loaded` instead of `woocommerce_shipping_init` → WooCommerce hasn't loaded `WC_Shipping_Method` yet.
- Forgetting `'shipping-zones'` and `'instance-settings'` in `$this->supports` → admin can't add the method to a zone.
- Reusing the same rate `id` across packages → only one survives.
- Storing structured data in `meta_data` and trying to render it server-side via `wc_get_order_item_meta()` for an array → `meta_data` arrays are JSON-encoded; use `WC_Order_Item_Shipping::get_meta('key')` instead.
- Calling `WC()->cart->calculate_shipping()` from your method → infinite loop. The cart already calls you.
- Returning empty rates because `$package['destination']['country']` is empty → first calculation often happens with no address; that's expected. Don't error; just return no rates.
