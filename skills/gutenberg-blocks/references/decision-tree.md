# Decision Tree — Extended

Map a realistic user prompt to the sub-skill(s) you should load. The left column is the kind of phrase the user actually types; the right column is the skill (or skills) to load.

## Brand-new block

| User says | Load |
|-----------|------|
| "Crea un bloque para mostrar testimonios" | `gutenberg-block-scaffolding`, then optionally `gutenberg-dynamic-blocks` if data comes from PHP, or `gutenberg-interactivity-api` if it has frontend behavior |
| "Make a hero block with a CTA button" | `gutenberg-block-scaffolding`; if it uses inner blocks, also `gutenberg-block-api` for the `allowedBlocks`/`template` props |
| "Quiero un bloque con vídeo y texto al lado" | `gutenberg-block-scaffolding` |
| "I need a block that shows the latest 5 posts" | `gutenberg-block-scaffolding` + `gutenberg-dynamic-blocks` (the post query runs in PHP) |

## Editing an existing block

| User says | Load |
|-----------|------|
| "Add a new color option to my paragraph block" | `gutenberg-editor-extensions` (filter `blocks.registerBlockType` + `editor.BlockEdit`) |
| "Cambiar el estilo de los botones de Woo" | `gutenberg-theme-json` + `woocommerce-blocks` |
| "Lock this block so editors can't move it" | `gutenberg-block-api` (`supports.lock` + `templateLock`) |

## Server rendering

| User says | Load |
|-----------|------|
| "Render this block in PHP because it needs the current user" | `gutenberg-dynamic-blocks` |
| "How do I show a block preview in the editor that calls PHP?" | `gutenberg-dynamic-blocks` (`<ServerSideRender>`) |
| "Bloque con WP_Query" | `gutenberg-dynamic-blocks` |

## Frontend interactivity

| User says | Load |
|-----------|------|
| "Make this block toggle a panel on click" | `gutenberg-interactivity-api` |
| "Quiero que el bloque haga fetch a un endpoint REST al cargar" | `gutenberg-interactivity-api` (generator actions) |
| "Carrusel sin jQuery" | `gutenberg-interactivity-api` |
| "Need shared state between two blocks on the same page" | `gutenberg-interactivity-api` (cross-block stores) |

## Block Bindings

| User says | Load |
|-----------|------|
| "Show a custom field in a paragraph block" | `gutenberg-block-bindings` (use `core/post-meta` source) |
| "Pattern overrides" | `gutenberg-block-bindings` (`core/pattern-overrides`) |
| "I want my plugin's data shown inside an image's alt" | `gutenberg-block-bindings` (custom source) |

## Theme tokens / global styles

| User says | Load |
|-----------|------|
| "Add a fluid font size scale" | `gutenberg-theme-json` |
| "Define a custom palette" | `gutenberg-theme-json` |
| "Override H2 styles globally" | `gutenberg-theme-json` (`styles.elements.h2`) |
| "Restrict spacing to 8px increments" | `gutenberg-theme-json` (`settings.spacing.spacingScale`) |

## Patterns / variations / transforms / deprecations / hooks

| User says | Load |
|-----------|------|
| "I changed my block schema, old posts break" | `gutenberg-patterns-variations` (deprecations) |
| "Auto-add a Newsletter block before the footer" | `gutenberg-patterns-variations` (Block Hooks) |
| "Convert paragraph to alert box" | `gutenberg-patterns-variations` (transforms `from`) |
| "Multiple presets of the same block" | `gutenberg-patterns-variations` (variations) |
| "Hero pattern that users can drop in" | `gutenberg-patterns-variations` (`register_block_pattern`) |

## Editor UI extensions

| User says | Load |
|-----------|------|
| "Add a sidebar to the editor" | `gutenberg-editor-extensions` (`PluginSidebar`) |
| "Pre-publish checklist" | `gutenberg-editor-extensions` (`PluginPrePublishPanel`) |
| "Custom Inspector control on every paragraph" | `gutenberg-editor-extensions` (`addFilter('editor.BlockEdit')`) |
| "Custom RichText format like superscript" | `gutenberg-editor-extensions` (`registerFormatType`) |

## Build setup

| User says | Load |
|-----------|------|
| "wp-scripts not detecting my block" | `gutenberg-build-tooling` |
| "Add SCSS preprocessing" | `gutenberg-build-tooling` |
| "Custom webpack entry" | `gutenberg-build-tooling` |
| "Why is `*.asset.php` empty?" | `gutenberg-build-tooling` |

## When to switch to WooCommerce

If the prompt mentions *any* of these terms, the answer is in `woocommerce-blocks` and its sub-skills, not here:

- "checkout", "cart", "mini cart"
- "payment method", "Stripe", "PayPal", "express checkout", "Apple Pay"
- "shipping method", "local pickup", "shipping rate"
- "Store API", "REST cart", "/wc/store/v1/"
- "Product Collection", "Product block", "single product"
- "order summary", "place order button"
- any `woocommerce/*` block

Switch context to the `woocommerce-blocks` orchestrator and let it route from there.
