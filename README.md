# SKILLS for WordPress and WooCommerce Blocks (Gutenberg)

A comprehensive Claude Code / Cowork **plugin** that bundles **18 specialized SKILLs** to help you build, extend, and ship Gutenberg blocks for **WordPress** and **WooCommerce** — from a brand-new block scaffold to advanced Cart/Checkout extensibility and Store API integrations.

Author: **Jose Conti** — [plugins.joseconti.com/en](https://plugins.joseconti.com/en) · [mcmwp.com](https://mcmwp.com/)
License: **GPL-2.0-or-later** (same as WordPress and WooCommerce).

---

## What is this?

This repository is a **Claude plugin** that turns Claude (in Claude Code, the Claude desktop app, or Cowork mode) into an expert pair-programmer for the Gutenberg block editor and the WooCommerce Cart/Checkout blocks.

Once installed, Claude automatically loads the right SKILL whenever your prompt matches a use case — for example, asking "create a Gutenberg block that shows X" loads the scaffolding skill, while "add a custom field to the checkout" loads the WooCommerce additional-fields skill.

The SKILLs are written against:

- **WordPress 6.7+**
- **WooCommerce 9.0+**
- **`apiVersion: 3`** for all new blocks
- **`@wordpress/scripts`** as the default build tool

---

## What's included

### Gutenberg (10 SKILLs)

| SKILL | When it activates |
|-------|-------------------|
| `gutenberg-blocks` | Orchestrator. Decides which sub-skill to load based on the request. |
| `gutenberg-block-scaffolding` | Create a brand-new block from scratch (includes a scaffolding script). |
| `gutenberg-block-api` | Exhaustive `block.json` reference (attributes, supports, selectors, blockHooks). |
| `gutenberg-dynamic-blocks` | Server-rendered blocks with `render.php`, `ServerSideRender`. |
| `gutenberg-interactivity-api` | Frontend interactivity using `data-wp-*` directives and stores. |
| `gutenberg-block-bindings` | Block Bindings API: bind attributes to post meta, taxonomies, or custom sources. |
| `gutenberg-patterns-variations` | Patterns, variations, transforms, deprecations, Block Hooks. |
| `gutenberg-theme-json` | `theme.json` v3, presets, global styles, fluid typography. |
| `gutenberg-editor-extensions` | SlotFills, custom controls, JS filters to extend the editor. |
| `gutenberg-build-tooling` | `@wordpress/scripts`, `@wordpress/create-block`, `*.asset.php`. |

### WooCommerce (8 SKILLs)

| SKILL | When it activates |
|-------|-------------------|
| `woocommerce-blocks` | WooCommerce orchestrator. Maps requests to sub-skills. |
| `woocommerce-checkout-extensibility` | `IntegrationInterface`, `registerCheckoutBlock`, Cart/Checkout inner blocks. |
| `woocommerce-payment-methods` | `registerPaymentMethod`, `registerExpressPaymentMethod`, `AbstractPaymentMethodType`. |
| `woocommerce-additional-fields` | `woocommerce_register_additional_checkout_field` (contact, address, order). |
| `woocommerce-shipping-methods` | Classic shipping methods integrated with the Cart/Checkout block + Local Pickup. |
| `woocommerce-checkout-filters` | `registerCheckoutFilters`, slot fills, event subscribers (`onPaymentSetup`, `onCheckoutValidation`). |
| `woocommerce-store-api` | `ExtendSchema::register_endpoint_data` and custom REST endpoints. |
| `woocommerce-product-collection` | Extend the Product Collection block with custom collections and filters. |

---

## Repository structure

```
SKILLS-WordPress-WooCommerce-Blocks/
├── .claude-plugin/
│   └── plugin.json                 # Plugin manifest
├── skills/
│   ├── gutenberg-blocks/           # Orchestrator (Gutenberg)
│   │   ├── SKILL.md
│   │   └── references/
│   ├── gutenberg-block-scaffolding/
│   │   ├── SKILL.md
│   │   └── scripts/scaffold-block.sh
│   ├── gutenberg-block-api/
│   ├── gutenberg-dynamic-blocks/
│   ├── gutenberg-interactivity-api/
│   ├── gutenberg-block-bindings/
│   ├── gutenberg-patterns-variations/
│   ├── gutenberg-theme-json/
│   ├── gutenberg-editor-extensions/
│   ├── gutenberg-build-tooling/
│   ├── woocommerce-blocks/         # Orchestrator (WooCommerce)
│   ├── woocommerce-checkout-extensibility/
│   ├── woocommerce-payment-methods/
│   ├── woocommerce-additional-fields/
│   ├── woocommerce-shipping-methods/
│   ├── woocommerce-checkout-filters/
│   ├── woocommerce-store-api/
│   └── woocommerce-product-collection/
└── README.md
```

---

## Installation

You can install this plugin in three ways depending on which Claude product you use.

### Option 1 — Cowork mode (drag & drop)

1. Download or clone this repository.
2. Zip the entire folder (or use the prebuilt `wp-woo-gutenberg-blocks.plugin` file if provided in a release) and rename it to `wp-woo-gutenberg-blocks.plugin`.
3. Drag the `.plugin` file into the Cowork sidebar, or open it from the chat.
4. Confirm installation when Claude asks.

### Option 2 — Claude Code (local plugin)

Clone the repo into your Claude plugins directory:

```bash
git clone https://github.com/joseconti/SKILLS-WordPress-WooCommerce-Blocks.git
```

Then point Claude Code to the local plugin folder via the `/plugin` command (or by editing your Claude Code settings to include this path as a plugin source).

### Option 3 — Manual SKILLs install

If you only want a single SKILL (for example, just `woocommerce-payment-methods`), copy that subfolder from `skills/` into your own Claude project's `skills/` directory. Each SKILL is self-contained.

---

## Usage

Once installed, just describe what you want to build. The SKILLs activate automatically based on your prompt. Examples:

**Gutenberg**

- "Create a Gutenberg block that shows the latest 5 posts of a category."
- "Convert this static block to a dynamic block with `render.php`."
- "Bind this block's heading attribute to a custom post meta field."
- "Auto-insert this block after the post title using Block Hooks."
- "Migrate this block from `apiVersion: 2` to `apiVersion: 3`."
- "Add a sidebar panel to the editor using SlotFills."
- "Set up `theme.json` v3 with fluid typography and custom presets."
- "Make this block interactive on the frontend using the Interactivity API."

**WooCommerce**

- "Add a custom field to the checkout under the shipping address."
- "Register a new payment method that integrates with the Cart/Checkout block."
- "Add a 'Gift wrap' option to the order at checkout."
- "Create a custom shipping method that shows up in the block-based Cart."
- "Extend the Store API to return loyalty points for the current customer."
- "Add a filter to hide a payment method when the cart total is below 10."
- "Create a custom collection for the Product Collection block."

The orchestrators (`gutenberg-blocks` and `woocommerce-blocks`) inspect the request and load the most appropriate sub-skill, so you usually don't need to name them explicitly.

---

## Conventions

- **Language**: technical content is in English (aligned with the official documentation), and SKILL descriptions are bilingual (EN/ES) so Spanish prompts also trigger the right skill.
- **Target APIs**: WordPress 6.7+, WooCommerce 9.0+, `apiVersion: 3`.
- **Build tool**: `@wordpress/scripts` by default; `@wordpress/create-block` for fast prototyping.

---

## Contributing

Issues and pull requests are welcome. If you spot something that's outdated against current Gutenberg or WooCommerce releases, please open an issue with a link to the official documentation page that contradicts the current SKILL.

---

## Author

Built and maintained by **Jose Conti** — WordPress and WooCommerce plugin developer.

- WordPress and WooCommerce plugins: **[plugins.joseconti.com/en](https://plugins.joseconti.com/en)**
- WooCommerce-focused services and managed hosting: **[mcmwp.com](https://mcmwp.com/)**

If these SKILLs save you time, please consider checking out the plugins on those sites — that's what funds the maintenance of this toolkit.

---

## License

Released under the **GPL-2.0-or-later** license, the same license used by WordPress and WooCommerce.
