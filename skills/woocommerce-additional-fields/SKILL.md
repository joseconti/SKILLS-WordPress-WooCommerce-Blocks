---
name: woocommerce-additional-fields
description: Add extra fields to the WooCommerce Checkout block (and shopper account) using the Additional Checkout Fields API — woocommerce_register_additional_checkout_field. Covers field locations (contact, address, order), field types (text, select, checkbox), validation/sanitization callbacks, conditional display, where the values are saved (customer vs order), and how they appear in admin/emails/account. Use this skill whenever the user asks to "add a field to the checkout", "campo extra checkout", "VAT field", "delivery date", "gift message", "customer note", "tax ID at checkout", "DNI checkout", "woocommerce_register_additional_checkout_field", "Additional Checkout Fields API", "checkout block custom field". Triggers in English and Spanish.
version: 0.1.0
---

# Additional Checkout Fields API

The official, stable way (since WooCommerce 8.9) to add fields to the block-based Checkout. Replaces the legacy `woocommerce_checkout_fields` filter, which has **no effect** on the block-based Checkout.

## The three locations

A field belongs to exactly one of three locations:

| Location | Where it renders | Saved on | Edit in account? |
|----------|------------------|----------|------------------|
| `contact` | Contact Information block (above email, currently) | Customer (user account if logged in; cookie if guest) | Yes |
| `address` | Both Shipping and Billing address forms | Customer + order | Yes |
| `order` | "Additional information" inner block (between addresses and place-order) | Order only | No |

Use `contact` for shopper-wide identifying data (newsletter optin, preferred contact channel). Use `address` for per-address things (tax ID, suite/floor, intercom code). Use `order` for per-order things (gift message, delivery instructions).

## Registration

```php
add_action( 'woocommerce_init', function () {
    woocommerce_register_additional_checkout_field( array(
        'id'                          => 'my-plugin/vat-id',
        'label'                       => __( 'VAT ID', 'my-plugin' ),
        'optionalLabel'               => __( 'VAT ID (optional)', 'my-plugin' ),
        'location'                    => 'address',         // contact | address | order
        'type'                        => 'text',            // text | select | checkbox
        'required'                    => false,
        'attributes'                  => array(
            'autocomplete' => 'on',
            'maxLength'    => 32,
            'pattern'      => '[A-Z0-9]+',
        ),
        'sanitize_callback' => function ( $value, $field ) {
            return strtoupper( preg_replace( '/[^A-Z0-9]/i', '', (string) $value ) );
        },
        'validate_callback' => function ( $value, $field ) {
            if ( '' === $value ) return true;
            if ( ! preg_match( '/^[A-Z]{2}[A-Z0-9]+$/', $value ) ) {
                return new WP_Error( 'invalid_vat', __( 'VAT must start with a country code.', 'my-plugin' ) );
            }
            return true;
        },
    ) );
} );
```

`id` MUST be namespaced (`namespace/slug`). WooCommerce uses the namespace to isolate fields.

### `select` field

```php
woocommerce_register_additional_checkout_field( array(
    'id'       => 'my-plugin/delivery-instructions',
    'label'    => __( 'Delivery instructions', 'my-plugin' ),
    'location' => 'order',
    'type'     => 'select',
    'options'  => array(
        array( 'value' => 'doorstep', 'label' => __( 'Leave at the door', 'my-plugin' ) ),
        array( 'value' => 'reception', 'label' => __( 'Reception desk', 'my-plugin' ) ),
        array( 'value' => 'neighbour', 'label' => __( 'Neighbour', 'my-plugin' ) ),
    ),
    'required' => false,
) );
```

### `checkbox` field

```php
woocommerce_register_additional_checkout_field( array(
    'id'       => 'my-plugin/marketing-consent',
    'label'    => __( 'Email me about future offers', 'my-plugin' ),
    'location' => 'contact',
    'type'     => 'checkbox',
    'required' => false,
) );
```

## Validation

### Per-field

`validate_callback` is called with `($value, $field_definition)` and must return `true` or a `WP_Error`. It runs after `sanitize_callback`.

### Cross-field per location

Use these hooks to validate combinations:

```php
// Validate against the rest of the address fields.
add_action(
    'woocommerce_blocks_validate_location_address_fields',
    function ( WP_Error $errors, $fields, $group ) {
        if ( 'shipping' !== $group ) return; // can be 'shipping' or 'billing'
        if ( 'ES' === $fields['country'] && empty( $fields['my-plugin/vat-id'] ) ) {
            $errors->add( 'vat_required_es', __( 'VAT is required for Spain.', 'my-plugin' ) );
        }
    },
    10, 3
);

// Contact location — validate against contact + address values.
add_action(
    'woocommerce_blocks_validate_location_contact_fields',
    function ( WP_Error $errors, $fields ) { /* … */ },
    10, 2
);

// Order location.
add_action(
    'woocommerce_blocks_validate_location_order_fields',
    function ( WP_Error $errors, $fields ) { /* … */ },
    10, 2
);
```

`$errors->add( 'code', 'message' )` displays a notice on the Checkout. Validation fires on submit and during async validation events.

## Conditional display

Hide a field based on cart contents, country, etc., by registering it with `'hidden_callback'` (introduced after the initial release):

```php
woocommerce_register_additional_checkout_field( array(
    'id'              => 'my-plugin/business-name',
    'label'           => __( 'Business name', 'my-plugin' ),
    'location'        => 'address',
    'type'            => 'text',
    'hidden_callback' => function ( $context ) {
        // $context contains current location group ('shipping'/'billing'), the address values, etc.
        return empty( $context['address']['my-plugin/vat-id'] );
    },
) );
```

If `hidden_callback` isn't available in your WooCommerce version, fall back to JS-side filters in the Checkout (see `woocommerce-checkout-filters`) or use a custom inner block via `woocommerce-checkout-extensibility`.

## Reading the saved values

### From the order

```php
$value = $order->get_meta( '_wc_other/my-plugin/vat-id', true );
```

Conventions for the underlying meta keys:

- Order fields (`location: 'order'`): `_wc_other/<id>`.
- Address-bound on the order: `_wc_billing/<id>` and `_wc_shipping/<id>`.
- Contact-bound on the order: `_wc_other/<id>` (mirrored from customer).

### From the customer

```php
$customer = new WC_Customer( $user_id );
$value    = $customer->get_meta( '_wc_other/my-plugin/marketing-consent', true );
```

There's also a helper `woocommerce_get_customer_additional_field_value( $customer, $id )` (and its order counterpart) that hide the meta-key plumbing — prefer them when available.

### Hooking into the save

To do something when a value is set:

```php
add_action(
    'woocommerce_set_additional_field_value',
    function ( $key, $value, $group, $wc_object ) {
        if ( 'my-plugin/marketing-consent' !== $key ) return;
        // $wc_object is WC_Order or WC_Customer.
        // Sync to your CRM, etc.
    },
    10, 4
);
```

## Where the field shows up automatically

- **Storefront**: the Checkout block, in the relevant inner block.
- **Admin order screen**: under "Additional fields" in the order data panel.
- **Customer account → Account details**: contact fields and address fields registered there.
- **Order confirmation + admin emails**: included automatically.
- **REST**: included on the order/customer responses (Store API and `wc/v3`).

## Field types — current status

The stable API supports `text`, `select`, `checkbox`. `radio` and `date` are on the roadmap; for these, register the field as `text` and provide a custom inner block via `woocommerce-checkout-extensibility` to give the user the right control.

## Localization

Pass the right strings; WooCommerce will output them with the same translation flow as the rest of the Checkout. To translate field options at runtime, register the field on `woocommerce_init` or later (after textdomains have loaded).

## Removing a field

```php
woocommerce_deregister_additional_checkout_field( 'my-plugin/vat-id' );
```

(Useful in tests; rarely in production unless feature-flagged.)

## Common mistakes

- Registering on `init` instead of `woocommerce_init` → the helper isn't loaded yet.
- Using a non-namespaced `id` (`vat-id` instead of `my-plugin/vat-id`) → conflict-prone, will throw.
- Picking `location: 'order'` for a value the customer should be able to edit later → use `contact` or `address` so it lives on the customer account.
- Returning `false` from `validate_callback` → silent failure. Return `WP_Error` with code + message.
- Reading the value from `$order->get_meta( 'my-plugin/vat-id' )` (no underscore prefix) → wrong key. Use `_wc_other/my-plugin/vat-id` or the helper.
- Mixing the legacy `woocommerce_checkout_fields` filter with this API → the legacy one only affects the shortcode Checkout, which the user has already replaced.
