# Glossary

A focused glossary of the terms that show up across all sub-skills. Keep this file open whenever the user uses jargon you're not sure they're using consistently.

## Block model

- **Block type**: the registered template. Identified by `namespace/slug`, e.g. `core/paragraph`, `my-plugin/hero`.
- **Block instance**: an actual occurrence in `post_content` with concrete attribute values.
- **Block delimiter**: the HTML comment `<!-- wp:my-plugin/hero {"title":"Hi"} --> ... <!-- /wp:my-plugin/hero -->` that wraps a block in storage.
- **Static block**: serialized HTML lives between the delimiters; `save()` produces the HTML.
- **Dynamic block**: only the delimiters and attributes are stored; HTML is rendered at render time by PHP.
- **Inner blocks**: child blocks of a container, edited with `<InnerBlocks>` and read in PHP from `$content`.

## block.json fields you'll bump into often

- `apiVersion`: 1 (legacy), 2 (manual wrapper), 3 (iframe; recommended).
- `name`: must be unique, format `namespace/slug`.
- `attributes`: typed state of the block, possibly with a `source` to extract from saved HTML.
- `supports`: opt-in editor features (color, spacing, etc.).
- `usesContext` / `providesContext`: cross-block data passing.
- `selectors`: CSS selectors used by the editor to apply global styles to specific subelements.
- `blockHooks`: auto-insert this block relative to another (`before`, `after`, `firstChild`, `lastChild`).
- `viewScript`: classic frontend script.
- `viewScriptModule`: ES module loaded as `<script type="module">` (required for Interactivity API).
- `render`: path to `render.php` for dynamic blocks.

## Editor packages

- `@wordpress/blocks` — `registerBlockType`, `registerBlockVariation`, `createBlock`.
- `@wordpress/block-editor` — `useBlockProps`, `useInnerBlocksProps`, `InspectorControls`, `BlockControls`, `RichText`, `MediaUpload`, color palettes, etc. (everything for the editor canvas).
- `@wordpress/components` — `PanelBody`, `ToggleControl`, `RangeControl`, `Modal`, `ToolsPanel`, etc. (UI primitives).
- `@wordpress/data` — `useSelect`, `useDispatch` (for the editor's Redux-like store).
- `@wordpress/core-data` — `useEntityProp`, `useEntityRecord`, `useEntityRecords` (REST-backed entities like posts/users/taxonomies).
- `@wordpress/element` — wraps React (`createElement`, `Fragment`, hooks).
- `@wordpress/i18n` — `__()`, `_x()`, `sprintf`.
- `@wordpress/hooks` — `addFilter`, `addAction` (JS hook system mirroring PHP's).
- `@wordpress/plugins` — `registerPlugin` for SlotFills.
- `@wordpress/server-side-render` — the `<ServerSideRender>` component.
- `@wordpress/interactivity` — `store`, `getContext`, `getElement`, `withScope`.

## Frontend / interactivity

- **Directive**: a `data-wp-*` attribute on a DOM element that ties it to the Interactivity store.
- **Store**: `store('namespace', { state, actions, callbacks })` — registers reactive state and behavior.
- **Context**: per-element reactive object initialized with `data-wp-context` and read with `getContext()`.
- **`wp_interactivity_state()`**: PHP function to seed initial state from server.
- **`wp_interactivity_process_directives()`**: PHP function to process directives in HTML before output.

## Block Bindings

- **Source**: a connector that maps an attribute path (e.g. `core/paragraph.content`) to a value provider.
- **Built-in sources**: `core/post-meta`, `core/post-data`, `core/site-data`, `core/pattern-overrides`.
- **Bound attribute**: an attribute whose value is read (and optionally written) through a source instead of the inline JSON value.

## theme.json

- **Setting**: opt-in for editor features (e.g. `settings.color.background = true`).
- **Style**: a value that lands in CSS, possibly with element/block scope.
- **Preset**: a named token (color, font size, spacing) generated from settings.
- **CSS variable**: every preset becomes a `--wp--preset--<category>--<slug>` custom property.

## WooCommerce-specific

- **Store API**: `/wp-json/wc/store/v1/*` — the public REST surface used by the Cart/Checkout blocks. Distinct from the older `/wc/v3/*` admin REST API.
- **Cart token**: cookie-derived nonce that lets unauthenticated visitors interact with the cart safely.
- **Integration**: a server-side class implementing `IntegrationInterface` that registers scripts/styles/data for a block.
- **Inner block placement**: each inner block of the Checkout has a unique slug (e.g. `woocommerce/checkout-contact-information-block`); custom blocks declare their `parent` to land inside one.
- **Filter registry**: `registerCheckoutFilters('namespace', { ... })` is the JS-side mechanism for changing strings, buttons, labels, and computed values inside Cart/Checkout.

When you encounter a term not listed here, the sub-skill that owns the topic has a more detailed reference.
