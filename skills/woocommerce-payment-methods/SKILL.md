---
name: woocommerce-payment-methods
description: Register payment methods (registerPaymentMethod) and express payment methods (registerExpressPaymentMethod) for the WooCommerce Checkout block, plus the matching server-side AbstractPaymentMethodType integration. Cover canMakePayment, savedTokenComponent, payment method data flow (onPaymentSetup, emitResponse, paymentMethodData), and the Payment Gateway API bridge (process_payment). Use this skill whenever the user asks to "add a payment method to checkout", "registrar metodo de pago", "registerPaymentMethod", "registerExpressPaymentMethod", "Stripe checkout block integration", "Apple Pay", "Google Pay", "metodo de pago propio", "AbstractPaymentMethodType", "PaymentMethodRegistry", "savedTokenComponent", "express checkout button", or anything about exposing a gateway in the block-based Checkout. Triggers in English and Spanish.
version: 0.1.0
---

# Payment Methods for the Checkout Block

WooCommerce payment integration has **two halves**:

1. **The classic gateway** (`WC_Payment_Gateway` subclass). Implements `process_payment( $order_id )` and standard fields. This still runs the actual payment.
2. **The block-side payment method** — `AbstractPaymentMethodType` (PHP) + `registerPaymentMethod` (JS). Tells the Checkout block how to render the payment option, which assets to load, how to validate, and how to package data to send to the gateway.

You need both. The block-side stuff is what this skill covers.

## Step 1 — The classic gateway (one-time setup)

If the user already has a working `WC_Payment_Gateway`, skip this. Otherwise:

```php
add_filter( 'woocommerce_payment_gateways', function ( $gateways ) {
    $gateways[] = 'My_Plugin_Gateway';
    return $gateways;
} );

add_action( 'plugins_loaded', function () {
    class My_Plugin_Gateway extends WC_Payment_Gateway {
        public function __construct() {
            $this->id                 = 'my_plugin_gateway';
            $this->method_title       = __( 'My Gateway', 'my-plugin' );
            $this->method_description = __( 'Handle payments via My Gateway.', 'my-plugin' );
            $this->has_fields         = true;
            $this->supports           = array( 'products' );

            $this->init_form_fields();
            $this->init_settings();

            $this->title       = $this->get_option( 'title' );
            $this->description = $this->get_option( 'description' );
            $this->enabled     = $this->get_option( 'enabled' );

            add_action( 'woocommerce_update_options_payment_gateways_' . $this->id,
                array( $this, 'process_admin_options' ) );
        }

        public function init_form_fields() {
            $this->form_fields = array(
                'enabled' => array(
                    'title'   => __( 'Enable/Disable', 'my-plugin' ),
                    'type'    => 'checkbox',
                    'label'   => __( 'Enable My Gateway', 'my-plugin' ),
                    'default' => 'no',
                ),
                'title' => array(
                    'title'   => __( 'Title', 'my-plugin' ),
                    'type'    => 'text',
                    'default' => __( 'My Gateway', 'my-plugin' ),
                ),
                'description' => array(
                    'title'   => __( 'Description', 'my-plugin' ),
                    'type'    => 'textarea',
                    'default' => '',
                ),
            );
        }

        public function process_payment( $order_id ) {
            $order = wc_get_order( $order_id );
            // Extract block-sent data.
            $payment_data = array();
            if ( isset( $_POST['my_plugin_token'] ) ) {
                $payment_data['token'] = sanitize_text_field( wp_unslash( $_POST['my_plugin_token'] ) );
            }

            // Talk to your processor here…
            $success = true;

            if ( $success ) {
                $order->payment_complete();
                WC()->cart->empty_cart();
                return array(
                    'result'   => 'success',
                    'redirect' => $this->get_return_url( $order ),
                );
            }

            wc_add_notice( __( 'Payment failed.', 'my-plugin' ), 'error' );
            return array( 'result' => 'failure' );
        }
    }
} );
```

The Checkout block converts the JS-side `paymentMethodData` to `$_POST` keys before calling `process_payment`, so reading them with `sanitize_text_field( wp_unslash( $_POST['key'] ) )` is the right pattern.

## Step 2 — Server-side `AbstractPaymentMethodType`

```php
namespace MyPlugin;

use Automattic\WooCommerce\Blocks\Payments\Integrations\AbstractPaymentMethodType;

class My_Plugin_Payment_Method extends AbstractPaymentMethodType {

    protected $name = 'my_plugin_gateway'; // must match the gateway's $this->id.

    public function initialize() {
        $this->settings = get_option( 'woocommerce_my_plugin_gateway_settings', array() );
    }

    public function is_active() {
        return ! empty( $this->settings['enabled'] ) && 'yes' === $this->settings['enabled'];
    }

    public function get_payment_method_script_handles() {
        $asset = require __DIR__ . '/build/payment/index.asset.php';

        wp_register_script(
            'my-plugin-payment-blocks',
            plugins_url( 'build/payment/index.js', __FILE__ ),
            $asset['dependencies'],
            $asset['version'],
            true
        );

        wp_set_script_translations( 'my-plugin-payment-blocks', 'my-plugin' );

        return array( 'my-plugin-payment-blocks' );
    }

    public function get_payment_method_data() {
        return array(
            'title'        => $this->settings['title']       ?? __( 'My Gateway', 'my-plugin' ),
            'description'  => $this->settings['description'] ?? '',
            'supports'     => $this->get_supported_features(),
            'publicKey'    => $this->settings['public_key']  ?? '',
            'icons'        => array(
                array(
                    'id'  => 'mygateway',
                    'src' => plugins_url( 'assets/icon.svg', __FILE__ ),
                    'alt' => __( 'My Gateway', 'my-plugin' ),
                ),
            ),
        );
    }

    public function get_supported_features() {
        $gateway = $this->get_gateway();
        return $gateway ? $gateway->supports : array();
    }

    private function get_gateway() {
        $gateways = WC()->payment_gateways()->payment_gateways();
        return $gateways[ $this->name ] ?? null;
    }
}
```

Register it:

```php
use Automattic\WooCommerce\Blocks\Payments\PaymentMethodRegistry;
use MyPlugin\My_Plugin_Payment_Method;

add_action( 'woocommerce_blocks_loaded', function () {
    add_action( 'woocommerce_blocks_payment_method_type_registration', function ( PaymentMethodRegistry $registry ) {
        $registry->register( new My_Plugin_Payment_Method() );
    } );
} );
```

## Step 3 — JS-side `registerPaymentMethod`

```jsx
import { registerPaymentMethod } from '@woocommerce/blocks-registry';
import { getSetting } from '@woocommerce/settings';
import { decodeEntities } from '@wordpress/html-entities';
import { __ } from '@wordpress/i18n';
import { useEffect } from '@wordpress/element';

const settings = getSetting( 'my_plugin_gateway_data', {} );

const Label = ( props ) => {
    const { PaymentMethodLabel } = props.components;
    return <PaymentMethodLabel text={ decodeEntities( settings.title ) } icon={ settings.icons?.[0] } />;
};

const Content = ( props ) => {
    const { eventRegistration, emitResponse } = props;
    const { onPaymentSetup } = eventRegistration;

    useEffect( () => {
        const unsubscribe = onPaymentSetup( async () => {
            // Collect data — credit-card iframe, token, etc.
            const token = await collectToken();

            if ( ! token ) {
                return {
                    type:          emitResponse.responseTypes.ERROR,
                    message:       __( 'Could not retrieve token.', 'my-plugin' ),
                };
            }

            return {
                type: emitResponse.responseTypes.SUCCESS,
                meta: {
                    paymentMethodData: {
                        my_plugin_token: token,
                    },
                },
            };
        } );

        return () => unsubscribe();
    }, [ onPaymentSetup, emitResponse ] );

    return (
        <div>
            <p>{ decodeEntities( settings.description ) }</p>
            <div id="my-plugin-card-element" />
        </div>
    );
};

registerPaymentMethod( {
    name:         'my_plugin_gateway',
    label:        <Label />,
    content:      <Content />,
    edit:         <Content />,         // editor preview
    canMakePayment: () => true,        // can be a function returning Promise<boolean>
    ariaLabel:    decodeEntities( settings.title ),
    paymentMethodId: 'my_plugin_gateway',
    supports: {
        features:        settings.supports || [],
        showSavedCards:  true,
        showSaveOption:  true,
    },
    savedTokenComponent: <SavedToken />,
    placeOrderButtonLabel: __( 'Pay now', 'my-plugin' ),
} );
```

Field reference:

| Field | Required | What it does |
|-------|----------|--------------|
| `name` | yes | Unique slug; matches the PHP gateway id and `AbstractPaymentMethodType::$name`. |
| `label` | yes | React node shown in the option list. Usually use `props.components.PaymentMethodLabel`. |
| `content` | yes | React node shown when this option is selected on the frontend. |
| `edit` | yes | React node shown in the editor preview (often the same component). |
| `canMakePayment` | yes | Sync or async function. Receives `{ cart, cartTotals, customerData }`. Return `true`/`false`. Allows hiding methods based on cart contents, country, etc. |
| `ariaLabel` | yes | Accessible name for the radio. |
| `paymentMethodId` | no | Defaults to `name`. |
| `supports.features` | yes | Array from `WC_Payment_Gateway::$supports`. Drives subscription/refund features. |
| `supports.showSavedCards` | no | Show saved cards selector. |
| `supports.showSaveOption` | no | Show "save card" checkbox. |
| `savedTokenComponent` | no | React node rendered for each saved token (when `showSavedCards: true`). |
| `placeOrderButtonLabel` | no | Override the global "Place order" label when this method is active. |

### `canMakePayment` examples

```js
canMakePayment: ( { cartTotals, billingAddress } ) => {
    if ( cartTotals.currency_code !== 'USD' ) return false;
    if ( ! [ 'US', 'CA' ].includes( billingAddress.country ) ) return false;
    return parseInt( cartTotals.total_price, 10 ) > 0;
},
```

### `eventRegistration` and `emitResponse`

The Content component receives these props:

- `eventRegistration` — `{ onPaymentSetup, onCheckoutValidation, onCheckoutSuccess, onCheckoutFail, onShippingRateSuccess, onShippingRateFail, onCheckoutAfterProcessingWithSuccess, onCheckoutAfterProcessingWithError }`.
- `emitResponse.responseTypes` — `{ SUCCESS, FAIL, ERROR }`.
- `emitResponse.noticeContexts` — `{ PAYMENTS, EXPRESS_PAYMENTS, ... }` for placing notices in the right region.

Subscribe in `useEffect`, return the unsubscribe function. Each subscriber returns an object:

- `{ type: SUCCESS, meta: { paymentMethodData: {...} } }` — passes data to `process_payment`.
- `{ type: SUCCESS, meta: { billingAddress, shippingAddress } }` — modifies addresses (express checkouts).
- `{ type: FAIL, message: 'Reason' }` — abort, show notice.
- `{ type: ERROR, validationErrors: { fieldId: 'message' } }` — set inline validation errors.

## Step 4 — Express payment methods

Express methods (Apple Pay, Google Pay, PayPal Express, Amazon Pay) live in a dedicated row above the standard methods. Use `registerExpressPaymentMethod`.

```jsx
import { registerExpressPaymentMethod } from '@woocommerce/blocks-registry';
import { useEffect } from '@wordpress/element';

const ExpressContent = ( props ) => {
    const { onClick, onClose, onShippingRateSuccess, onShippingRateFail } = props;
    const { eventRegistration, emitResponse } = props;

    return (
        <button
            className="my-express-button"
            onClick={ async () => {
                onClick(); // tells the checkout that an express flow started
                try {
                    const result = await openExpressUI();
                    if ( result.cancelled ) {
                        onClose();
                        return;
                    }
                    // emit setup will fire — see registerExpressPaymentMethod's onPaymentSetup
                } catch ( e ) {
                    onClose();
                }
            } }
        >
            Buy with My Express
        </button>
    );
};

registerExpressPaymentMethod( {
    name:        'my_express',
    title:       'My Express',
    description: 'One-click checkout via My Express.',
    gatewayId:   'my_plugin_gateway',
    content:     <ExpressContent />,
    edit:        <ExpressContent />,
    canMakePayment: () => true,
    paymentMethodId: 'my_express',
    supports: {
        features:        [ 'products' ],
        style:           [ 'height', 'borderRadius' ],
    },
} );
```

The `gatewayId` must match an existing classic gateway because the actual payment still runs through `process_payment`.

## Filtering payment methods

To hide a method when a condition is met (without touching the method's own `canMakePayment`):

```js
import { registerPaymentMethodExtensionCallbacks } from '@woocommerce/blocks-registry';

registerPaymentMethodExtensionCallbacks( 'my-plugin', {
    cod: ( { cartTotals } ) => parseInt( cartTotals.total_price, 10 ) < 50000,
    bacs: () => false,
} );
```

## Testing the integration

- Activate the plugin, ensure the gateway is enabled in WooCommerce → Settings → Payments.
- Open a Checkout block page; the option should appear under "Payment options".
- Watch the Network tab while clicking "Place order" — the request to `/wc/store/v1/checkout` must include `payment_method` and `payment_data` keys.
- Server-side, `process_payment` gets the data via `$_POST` (already mapped from `paymentMethodData`).

## Common mistakes

- `name` mismatch between the JS `registerPaymentMethod`, PHP `AbstractPaymentMethodType::$name`, and the gateway's `$this->id` → method silently disappears.
- Forgetting `wp_set_script_translations` → method label shows untranslated when the site uses i18n.
- Returning `meta.paymentMethodData` keys that don't survive PHP super-globals (`@`, complex objects) → only scalar values reach `$_POST`. Stringify or send as nested arrays of strings.
- Calling `extensionCartUpdate` from a payment method content component → it's not the right tool here; you want `eventRegistration` instead.
- `supports.features` empty → subscriptions and refunds don't recognize the gateway. Mirror `WC_Payment_Gateway::$supports`.
- Registering on `init` instead of `woocommerce_blocks_loaded` → `PaymentMethodRegistry` isn't ready.
- `canMakePayment` returning a Promise that rejects → Checkout treats it as `false` and hides the method silently. Wrap risky calls in try/catch.
