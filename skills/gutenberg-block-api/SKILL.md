---
name: gutenberg-block-api
description: Exhaustive reference for the block.json manifest — attributes, supports, selectors, providesContext/usesContext, blockHooks, render, view scripts, styles, variations field. Use this skill whenever the user asks about a specific field of block.json, "what does supports.X do", "how do I declare attributes", "how does providesContext work", "what's the iframe API", "apiVersion 3", "block.json schema", "useBlockProps", "get_block_wrapper_attributes", or needs to look up the canonical shape of any block manifest field. Triggers in English and Spanish.
version: 0.1.0
---

# block.json — Full Reference

This is the field-by-field reference for `block.json`. Use it to look up specific fields and their effects. For scaffolding a new block, start with `gutenberg-block-scaffolding` and come here for details.

## File header

```json
{
  "$schema": "https://schemas.wp.org/trunk/block.json"
}
```

The `$schema` enables IDE autocompletion. Always include it.

## Top-level fields

### `apiVersion` (integer)

- `1` — legacy. Editor wraps the block automatically; no `useBlockProps()`.
- `2` — manual wrapper via `useBlockProps()` / `get_block_wrapper_attributes()`.
- `3` — recommended. Editor renders inside an `<iframe>`. Required for `viewScriptModule` and the Interactivity API to work without polyfills.

Always pick `3` for new blocks.

### `name` (string, required)

`namespace/slug`. Both halves lowercase, alphanumeric, hyphens. Must be unique on the site. The serialized comment uses this name.

### `title` (string, required, i18n)

Shown in the inserter, breadcrumbs, list view.

### `category` (string)

`text`, `media`, `design`, `widgets`, `theme`, `embed`, or a custom category registered with `block_categories_all` filter. Default `widgets`.

### `parent` (string[])

Restrict the block to be a **direct child** of one of the listed blocks. Used by inner blocks of the Cart/Checkout, columns, etc.

### `ancestor` (string[])

Like `parent` but allows the block to live anywhere inside any of the listed blocks (not just as a direct child).

### `allowedBlocks` (string[])

Whitelist of block names that can be inserted *inside* this block (when it has inner blocks). Better declared in `useInnerBlocksProps` so it's dynamic, but the `block.json` field works as a static default.

### `icon` (string | object)

A Dashicon slug, an SVG element, or `{ src, foreground, background }` for color customization.

### `description` (string, i18n)

One-line description shown in the inspector and inserter preview.

### `keywords` (string[], i18n)

Search terms for the inserter.

### `version` (string)

Used to invalidate cached assets. Bump on every release.

### `textdomain` (string)

Translation domain. Should match the plugin slug.

### `attributes` (object)

See "Attributes" section below.

### `providesContext` (object)

Map of `context-key → attribute-name`. Children declaring `usesContext: ["context-key"]` will receive the value via the `context` prop in `Edit` and via `$block->context['context-key']` in PHP.

```json
{ "providesContext": { "my-plugin/postId": "postId" } }
```

### `usesContext` (string[])

Lists of context keys this block reads. The values come from the nearest ancestor that provides them.

### `selectors` (object, WordPress 6.6+)

Map subelement selectors so the editor's global styles apply correctly. Without this, only the wrapper gets color/typography styles.

```json
{
  "selectors": {
    "root": ".wp-block-my-plugin-card",
    "color": {
      "background": ".wp-block-my-plugin-card .card-bg",
      "text": ".wp-block-my-plugin-card .card-title",
      "link": ".wp-block-my-plugin-card a"
    },
    "typography": ".wp-block-my-plugin-card .card-body",
    "border": ".wp-block-my-plugin-card .card-border"
  }
}
```

### `supports` (object)

See "Supports" section below.

### `styles` (array)

Style variants that show up in the block toolbar.

```json
{
  "styles": [
    { "name": "default", "label": "Default", "isDefault": true },
    { "name": "outline", "label": "Outline" }
  ]
}
```

CSS targets `.is-style-<name>` on the block wrapper.

### `example` (object | null)

Preview shown in inserter / "Explore" panel. Set to `null` to disable.

```json
{
  "example": {
    "attributes": { "title": "Hello", "level": 2 },
    "innerBlocks": [
      { "name": "core/paragraph", "attributes": { "content": "Lorem ipsum…" } }
    ],
    "viewportWidth": 800
  }
}
```

### `variations` (array)

Inline `registerBlockVariation`. See `gutenberg-patterns-variations`.

### Asset fields

All asset fields accept either a single `file:./path` string, an array of strings, or a registered handle name.

| Field | When loaded |
|-------|-------------|
| `editorScript` | Editor only |
| `editorStyle` | Editor only |
| `script` | Editor + frontend |
| `style` | Editor + frontend |
| `viewScript` | Frontend only (classic script) |
| `viewScriptModule` | Frontend only (ES module) |
| `viewStyle` | Frontend only |

Use `viewScriptModule` instead of `viewScript` for any new frontend logic — it's required for the Interactivity API and supports native imports.

### `render` (string)

Path to a PHP render template, e.g. `"file:./render.php"`. The file receives `$attributes`, `$content`, `$block`. See `gutenberg-dynamic-blocks`.

### `blockHooks` (object)

Auto-insert this block relative to another:

```json
{
  "blockHooks": {
    "core/post-content": "after",
    "core/footer": "firstChild"
  }
}
```

Positions: `before`, `after`, `firstChild`, `lastChild`. The user can override insertions from the Site Editor. See `gutenberg-patterns-variations`.

## Attributes

```json
{
  "attributes": {
    "label":   { "type": "string", "default": "" },
    "active":  { "type": "boolean", "default": false },
    "items":   { "type": "array", "default": [] },
    "config":  { "type": "object", "default": {} },
    "level":   { "type": "number", "default": 2 },
    "anyVal":  { "type": ["string", "null"] }
  }
}
```

### Sources

Without `source`, the value is JSON-encoded into the block delimiter. With `source`, it's extracted from the saved HTML at parse time:

| Source | What it does |
|--------|--------------|
| `attribute` | Reads `attribute` from the `selector`. Use for `href`, `src`, etc. |
| `html` | Reads `innerHTML` of the `selector`. Use with `RichText`. |
| `text` | Reads `textContent` of the `selector` (no markup). |
| `query` | Iterates over a selector and applies a sub-schema. Returns an array. |
| `raw` | Reads outerHTML of the selector. Rare. |
| `meta` | DEPRECATED. Use Block Bindings (`core/post-meta`) instead. |

```json
{
  "attributes": {
    "url":   { "type": "string", "source": "attribute", "selector": "a", "attribute": "href" },
    "body":  { "type": "string", "source": "html", "selector": "p.body" },
    "items": {
      "type": "array",
      "source": "query",
      "selector": "li",
      "query": {
        "text": { "type": "string", "source": "text" },
        "url":  { "type": "string", "source": "attribute", "attribute": "href", "selector": "a" }
      }
    }
  }
}
```

### Default tips

- Always provide a `default` to avoid `undefined` checks.
- Don't store derived values; compute them in `Edit` / `render.php`.
- Don't store huge blobs (full HTML pages, base64). Reference an entity instead.

## Supports — exhaustive

```json
{
  "supports": {
    "align": ["left", "center", "right", "wide", "full"],
    "alignWide": true,
    "anchor": true,
    "ariaLabel": true,
    "className": true,
    "customClassName": true,
    "html": false,
    "inserter": true,
    "multiple": true,
    "reusable": true,
    "lock": true,
    "renaming": true,
    "splitting": false,

    "interactivity": { "interactive": true, "clientNavigation": true },

    "color": {
      "background": true,
      "text": true,
      "link": true,
      "gradients": true,
      "button": true,
      "heading": true,
      "enableContrastChecker": true
    },

    "spacing": {
      "margin": true,
      "padding": true,
      "blockGap": true
    },

    "typography": {
      "fontSize": true,
      "lineHeight": true,
      "textAlign": true,
      "fontFamily": true,
      "fontStyle": true,
      "fontWeight": true,
      "letterSpacing": true,
      "textDecoration": true,
      "textTransform": true,
      "writingMode": true
    },

    "dimensions": {
      "minHeight": true,
      "aspectRatio": true
    },

    "shadow": true,
    "filter": { "duotone": true },
    "background": { "backgroundImage": true, "backgroundSize": true },
    "position": { "sticky": true },

    "layout": {
      "default": { "type": "constrained" },
      "allowSwitching": false,
      "allowEditing": true
    }
  }
}
```

### Effect of each support

- `align` — alignment toolbar; pass an array of allowed values, or `true` to allow all.
- `alignWide` — enables `wide`/`full` (theme must declare `useRootPaddingAwareAlignments`).
- `anchor` — sidebar control to set the wrapper `id`.
- `ariaLabel` — control to set `aria-label`.
- `className` — auto-class `wp-block-<namespace>-<slug>`. Default true.
- `customClassName` — sidebar input for arbitrary `className`.
- `html: false` — disables the per-block "Edit as HTML" mode (recommended for dynamic blocks).
- `inserter: false` — hide from the inserter (use for inner-only blocks).
- `multiple: false` — the block can only appear once per post.
- `reusable: false` — disables "Create reusable block".
- `lock` — respects the `lock` attribute set by parent templates.
- `renaming` — allow user-set names in the list view.
- `splitting` — pressing Enter splits the block (paragraph-style).
- `interactivity.interactive` — block participates in Interactivity API.
- `interactivity.clientNavigation` — block is compatible with client-side navigation regions.
- `color.*` — color controls (text, background, link, button, heading variants).
- `spacing.*` — margin/padding/blockGap.
- `typography.*` — font size, weight, line-height, alignment, etc.
- `dimensions.*` — min-height, aspect-ratio.
- `shadow` — preset+custom shadow.
- `filter.duotone` — duotone filter (requires color settings on the theme).
- `background.*` — background image controls.
- `position.sticky` — sticky positioning.
- `layout.default` — `flow`, `constrained`, `flex`, `grid`. Use `flex` for buttons/horizontal lists.

## Wrapper attributes (the contract between editor and frontend)

Every supports-derived class/style must end up on the SAME wrapper in editor and frontend. This is what `useBlockProps()` (editor) and `get_block_wrapper_attributes()` (PHP) guarantee.

Editor:

```jsx
const blockProps = useBlockProps( { className: 'extra-class', 'data-foo': 'bar' } );
return <div { ...blockProps }>…</div>;
```

Frontend (static save):

```jsx
return <div { ...useBlockProps.save( { className: 'extra-class' } ) }>…</div>;
```

PHP (dynamic):

```php
$attrs = get_block_wrapper_attributes( array(
    'class'    => 'extra-class',
    'data-foo' => 'bar',
) );
echo "<div $attrs>…</div>";
```

The `class` and `data-*` you pass merge with whatever supports added.

## Inner blocks

Editor:

```jsx
const innerBlocksProps = useInnerBlocksProps( blockProps, {
    allowedBlocks: [ 'core/paragraph', 'core/heading' ],
    template: [ [ 'core/heading', { placeholder: 'Title' } ] ],
    templateLock: false,        // 'all' | 'insert' | 'contentOnly' | false
    orientation: 'vertical',    // affects the inserter button placement
    renderAppender: false,
    prioritizedInserterBlocks: [ 'core/paragraph' ],
} );

return <div { ...innerBlocksProps } />;
```

Static save:

```jsx
return <div { ...useBlockProps.save() }><InnerBlocks.Content /></div>;
```

Dynamic render: just echo `$content` — it's already-rendered inner blocks HTML.

## Context (cross-block data)

Provider:

```json
{ "providesContext": { "my-plugin/postId": "postId" } }
```

Consumer:

```json
{ "usesContext": [ "my-plugin/postId" ] }
```

In `Edit`:

```jsx
export default function Edit( { context } ) {
    const id = context[ 'my-plugin/postId' ];
}
```

In PHP:

```php
$id = $block->context['my-plugin/postId'] ?? null;
```

Core also provides built-in contexts: `postId`, `postType`, `queryId`. Use them by listing them in `usesContext`.

## When to use which mechanism

- Need state local to one block? → an attribute.
- Need parent → child data flow? → context.
- Need to read post meta? → Block Bindings (don't use `attribute.source: meta`).
- Need to render based on PHP data? → dynamic block (`render.php`).
- Need to mutate state on the rendered page? → Interactivity API (`viewScriptModule`).
- Need to enqueue an asset depending on whether the block is on the page? → `block.json` will only enqueue when an instance is present, so just declare the assets there.

## Common mistakes

- Forgetting `useBlockProps()` on apiVersion 2/3 → editor rendering desyncs from frontend.
- Adding inline styles in `save()` that conflict with supports-derived styles → user-set color disappears.
- Using `attribute.source: meta` instead of Block Bindings → the value isn't reactive in the editor and breaks with revisions.
- Declaring `parent` for blocks that can also stand alone → they disappear from the inserter at the top level.
- Setting `interactivity: true` but using `viewScript` instead of `viewScriptModule` → the import map isn't injected and `import { store } from '@wordpress/interactivity'` fails.
