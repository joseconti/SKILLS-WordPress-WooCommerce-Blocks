---
name: gutenberg-blocks
description: Master orchestrator for building Gutenberg blocks for WordPress. Use this skill whenever the user asks to create, register, edit, extend, debug, or refactor a block for the WordPress block editor — including phrases like "crear un bloque de Gutenberg", "registrar un bloque", "block.json", "bloque dinámico", "bloque estático", "InnerBlocks", "block variations", "block patterns", "Interactivity API", "Block Bindings", "theme.json", "ServerSideRender", "registerBlockType", "wp-scripts", "create-block", "edit.js", "save.js", "render.php", "InspectorControls", "useBlockProps", or any task involving the @wordpress/blocks, @wordpress/block-editor, @wordpress/components, @wordpress/scripts, or @wordpress/interactivity packages. Triggers in both English and Spanish.
version: 0.1.0
---

# Gutenberg Blocks — Master Orchestrator

This is the entry point for any task related to building blocks for the WordPress block editor. Read this file fully, then load the specialized sub-skill that matches the task.

## How to use this skill

The block editor is a large surface. Loading every reference upfront wastes context, so this skill works as a router: read the decision tree below, identify the sub-skill that fits, and load only that one. Several can be combined — for example, a dynamic block with a custom Interactivity store typically needs `gutenberg-block-scaffolding` plus `gutenberg-dynamic-blocks` plus `gutenberg-interactivity-api`.

## Decision tree

```
User wants to…
│
├─ Create a brand-new block from scratch
│   └─→ gutenberg-block-scaffolding (start here for ANY new-block request)
│
├─ Understand or look up a block.json field
│   └─→ gutenberg-block-api  (attributes, supports, selectors, providesContext, etc.)
│
├─ Render a block on the server (PHP)
│   └─→ gutenberg-dynamic-blocks  (render.php, render_callback, ServerSideRender)
│
├─ Add interactivity on the frontend (no React in browser)
│   └─→ gutenberg-interactivity-api  (data-wp-*, store(), wp_interactivity_state)
│
├─ Bind a block attribute to post meta / taxonomy / custom data
│   └─→ gutenberg-block-bindings  (register_block_bindings_source)
│
├─ Group blocks (patterns), variants (variations), conversions (transforms),
│  schema migrations (deprecations), or auto-inject (Block Hooks)
│   └─→ gutenberg-patterns-variations
│
├─ Theme tokens, presets, global styles, fluid typography
│   └─→ gutenberg-theme-json
│
├─ Add a sidebar, panel, custom control, or modify someone else's block
│   └─→ gutenberg-editor-extensions  (SlotFills, registerPlugin, JS filters)
│
├─ Build setup, asset.php, npm scripts, plugin-zip
│   └─→ gutenberg-build-tooling  (@wordpress/scripts, create-block)
│
└─ Anything inside Cart / Checkout / Mini Cart / product blocks
    └─→ Switch to woocommerce-blocks (separate orchestrator)
```

When unsure, default to loading `gutenberg-block-scaffolding` first; it sets up the project skeleton and points to whichever specialized skill is needed next.

## Mental model — what a block is

A WordPress block is a **typed, serializable unit of content** with three sides:

1. **Editor side (React)**: an `Edit` component renders inside the block editor and lets the user manipulate `attributes`. Lives in `edit.js`.
2. **Serialization side**: how the block is stored in `post_content`. Either:
   - **Static**: a `save` function returns the final HTML and the editor stores it as a comment-wrapped HTML block (`<!-- wp:my-plugin/foo {...} --> ... <!-- /wp:my-plugin/foo -->`).
   - **Dynamic**: `save` returns `null`/`InnerBlocks.Content` and the HTML is generated at render time by PHP (`render.php` or `render_callback`). Only the comment + attributes are stored.
3. **Frontend side**: the published page either gets the saved HTML (static blocks) or the PHP-generated HTML (dynamic). Optionally enhanced by `viewScript` or `viewScriptModule` for interactivity.

`block.json` is the single source of truth that ties the three sides together.

## Recommended defaults for any new block (2026)

Use these defaults unless the user says otherwise. They reflect the current best practice in WordPress 6.7+:

- `apiVersion: 3` — the iframe-based editor canvas, fully aligned with frontend rendering.
- Build tool: `@wordpress/scripts` ≥ 30.
- Static for purely-presentational blocks; dynamic (`render.php`) when the output depends on PHP-side data (queries, current user, options, transients).
- For interactivity in the browser: the **Interactivity API** with `viewScriptModule`, not jQuery, not a separate React app.
- For exposing post meta inside content: **Block Bindings**, not the legacy `attributes.*.source: meta`.
- For auto-inserting blocks into templates: **Block Hooks** (`blockHooks` field), not `pre_render_block` filters.

## Project layout (canonical)

A plugin that registers one block looks like this:

```
my-plugin/
├── my-plugin.php                    # Plugin bootstrap, calls register_block_type()
├── package.json
├── webpack.config.js                # optional, only if defaults aren't enough
├── src/
│   └── my-block/
│       ├── block.json               # ← the manifest
│       ├── index.js                 # editor entry
│       ├── edit.jsx
│       ├── save.jsx                 # static blocks only
│       ├── render.php               # dynamic blocks only
│       ├── view.js                  # frontend (legacy script)
│       ├── view.module.js           # frontend (Interactivity API)
│       ├── editor.scss
│       ├── style.scss
│       └── view.scss
└── build/                           # generated by wp-scripts; this is what register_block_type() points at
```

The script `scaffold-block.sh` (in `gutenberg-block-scaffolding/scripts/`) generates this layout fully wired.

## What "registering a block" really does

In PHP:

```php
add_action( 'init', function () {
    register_block_type( __DIR__ . '/build/my-block' );
} );
```

`register_block_type()` reads `block.json` and:

1. Registers the block server-side (so the parser knows about it).
2. Enqueues `editorScript`, `editorStyle`, `script`, `style`, `viewScript`, `viewScriptModule`, `viewStyle` at the right hooks.
3. Hooks `render` (or the `render_callback` argument) for dynamic rendering.
4. Wires `supports`, `attributes`, `providesContext`, `usesContext`.
5. Reads `*.asset.php` files generated by `wp-scripts` so dependencies and cache-busting versions are correct.

In JS, `index.js` calls `registerBlockType()` so the editor knows how to render the `Edit` component:

```js
import { registerBlockType } from '@wordpress/blocks';
import metadata from './block.json';
import Edit from './edit';
import save from './save';

registerBlockType( metadata.name, { edit: Edit, save } );
```

If you only register on the PHP side and not in JS, the block exists for the parser but won't appear in the inserter.

## Glossary (quick reference)

- **Attribute** — a piece of state for a block. Persisted in the comment delimiter or extracted from saved HTML via `source`.
- **Context** — values a parent block provides to descendants without prop-drilling. Declared with `providesContext` / `usesContext`.
- **Inner blocks** — child blocks inside a container. Used via `<InnerBlocks>` (editor) and `$content` (PHP).
- **Block supports** — opt-in features (color, typography, spacing, layout) that the editor renders for free and the frontend gets via `useBlockProps()` / `get_block_wrapper_attributes()`.
- **Block bindings** — connectors that let core blocks (paragraph, heading, image, button) read/write external sources (post meta, taxonomies, plugin data).
- **Block hooks** — declarative "auto-insert this block before/after another block" mechanism, controllable from the Site Editor.
- **Variations** — preset attribute combinations of an existing block, optionally with their own inserter entry.
- **Patterns** — reusable arrangements of multiple blocks, registered as a snippet of `post_content`.
- **Interactivity API** — declarative, store-based runtime for adding behavior to frontend HTML without shipping React.

## Reference files

- `references/decision-tree.md` — extended decision tree with realistic examples and the exact prompts each one matches.
- `references/glossary.md` — full glossary with cross-references.

## What NOT to do (common pitfalls)

- Do not mix `apiVersion 1` and `apiVersion 3` blocks in the same project — `useBlockProps()` won't work as expected on v1.
- Do not register the same block twice (once with `register_block_type()` and once manually in JS) — pass `metadata.name` from `block.json` to `registerBlockType()` so they match.
- Do not store user-editable rich text in plain string attributes; use `RichText` and the `html` attribute source — otherwise inline formatting is lost on save.
- Do not include build artifacts (`build/`) in version control; ship the source and ignore `build/`. Generate at install time or in CI.
- Do not call `wp_enqueue_script` directly for a block's assets — let `block.json` declare them so the editor and frontend handle them at the right hooks.
- Do not use `attribute.source: meta` for new blocks — it has been superseded by Block Bindings (`core/post-meta`).
- Do not block the editor with synchronous, expensive `<ServerSideRender>` calls; debounce attribute changes or use plain JS where possible.

When in doubt, load the relevant specialized sub-skill — they each contain the full reference, working examples, and the why behind every recommendation.
