---
name: gutenberg-block-bindings
description: Bind native block attributes (paragraph content, heading content, image url/alt/title, button text/url) to external data sources using the WordPress Block Bindings API. Use this skill whenever the user asks to "show a custom field inside a block", "bind a paragraph to post meta", "register_block_bindings_source", "registerBlockBindingsSource", "core/post-meta", "core/pattern-overrides", "pattern overrides", "synced patterns with editable parts", or wants to expose plugin data inside core blocks without writing a custom block. Triggers in English and Spanish.
version: 0.1.0
---

# Block Bindings API

A standardized way to read (and optionally write) the value of a block attribute from an external source — post meta, taxonomies, options, plugin data, computed values. Supersedes the legacy `attribute.source: meta`.

## What it solves

You want a paragraph block whose content always shows the value of a custom field. Without bindings you'd have to:

- Build a whole custom block, OR
- Use `attribute.source: meta` (deprecated, awkward to maintain).

With bindings, you author a normal paragraph and tell it: "for the `content` attribute, read from `core/post-meta` with key `_subtitle`." The editor and the frontend both honor the binding.

## Built-in sources

| Source | What it reads/writes |
|--------|----------------------|
| `core/post-meta` | A registered post meta key for the current post. |
| `core/post-data` | Post fields (title, excerpt, date). |
| `core/site-data` | Site-level options (title, description, URL). |
| `core/pattern-overrides` | Marks an attribute as overridable inside a Synced Pattern. |

## Bindable attributes (core blocks)

| Block | Bindable attributes |
|-------|---------------------|
| `core/paragraph` | `content` |
| `core/heading` | `content` |
| `core/image` | `id`, `url`, `title`, `alt` |
| `core/button` | `text`, `url`, `linkTarget`, `rel` |

Custom blocks can opt in to bindings by adding the `bindings` property to `block.json` under each attribute (`__experimental` flag may apply on some versions).

## Using a built-in source

In serialized markup (anywhere a block lives — post content, pattern, template):

```html
<!-- wp:paragraph {
    "metadata": {
        "bindings": {
            "content": {
                "source": "core/post-meta",
                "args":   { "key": "_subtitle" }
            }
        }
    }
} -->
<p>fallback when meta is empty</p>
<!-- /wp:paragraph -->
```

For the binding to find the meta:

```php
add_action( 'init', function () {
    register_post_meta( 'post', '_subtitle', array(
        'show_in_rest'      => true,
        'single'            => true,
        'type'              => 'string',
        'sanitize_callback' => 'sanitize_text_field',
        'auth_callback'     => function () { return current_user_can( 'edit_posts' ); },
    ) );
} );
```

Without `show_in_rest: true` and a proper `auth_callback`, the editor's binding panel can't read or write the value.

## Registering a custom source (PHP)

```php
add_action( 'init', function () {
    register_block_bindings_source( 'my-plugin/stock-quote', array(
        'label'              => __( 'Stock quote', 'my-plugin' ),
        'get_value_callback' => 'my_plugin_get_quote',
        'set_value_callback' => 'my_plugin_set_quote', // optional
        'uses_context'       => array( 'postId', 'postType' ),
    ) );
} );

function my_plugin_get_quote( $args, $block, $attribute_name ) {
    $ticker = sanitize_key( $args['ticker'] ?? 'AAPL' );
    $cached = get_transient( 'quote_' . $ticker );
    return false !== $cached ? $cached : '—';
}

function my_plugin_set_quote( $value, $args, $block, $attribute_name ) {
    $ticker = sanitize_key( $args['ticker'] ?? 'AAPL' );
    set_transient( 'quote_' . $ticker, $value, HOUR_IN_SECONDS );
}
```

Arguments:

- `label` — shown in the editor's binding picker.
- `get_value_callback( $args, $block, $attribute_name )` — returns the current value to inject. `$args` are the per-binding arguments from the markup; `$block` is the `WP_Block` instance; `$attribute_name` is which attribute is being read.
- `set_value_callback` — opcional, lets the editor write back.
- `uses_context` — context keys this source needs (forwards them via `$block->context`).

## Registering the same source on the JS side

So the editor surfaces it in the binding picker:

```js
import { registerBlockBindingsSource } from '@wordpress/blocks';

registerBlockBindingsSource( {
    name:        'my-plugin/stock-quote',
    label:       'Stock quote',
    usesContext: [ 'postId', 'postType' ],
    getValues( { bindings, context } ) {
        return Object.fromEntries(
            Object.entries( bindings ).map( ( [ attr, binding ] ) => [
                attr,
                window.myPluginQuotes?.[ binding.args.ticker ] ?? '—',
            ] )
        );
    },
    canUserEditValue( { context, bindings } ) {
        return false; // read-only in the editor
    },
} );
```

If you don't register the JS side, the binding still works on the frontend (PHP runs `get_value_callback`), but the editor will show only the fallback. Register both sides for parity.

## Using a custom source

```html
<!-- wp:paragraph {
    "metadata": {
        "bindings": {
            "content": {
                "source": "my-plugin/stock-quote",
                "args":   { "ticker": "AAPL" }
            }
        }
    }
} -->
<p>—</p>
<!-- /wp:paragraph -->
```

## Pattern overrides — synced patterns with editable parts

A synced pattern is duplicated everywhere it's used. With overrides, certain attributes can be edited per instance while the rest stays synced.

In the pattern's source:

```html
<!-- wp:heading {
    "metadata": {
        "name":     "CTA headline",
        "bindings": {
            "content": { "source": "core/pattern-overrides" }
        }
    }
} -->
<h2>Default headline</h2>
<!-- /wp:heading -->
```

When a user inserts the pattern, the heading's `content` becomes per-instance editable; everything else stays synced. The overrides are stored in the inserting block's `metadata.bindings`/`metadata.overrides`.

## Choosing args structure

Args are arbitrary JSON that the source's callback decides how to interpret. Some patterns:

- Simple key: `{ "key": "_subtitle" }` (post meta).
- Compound identifier: `{ "table": "products", "field": "price", "id": 42 }`.
- Arguments for a computed value: `{ "format": "currency", "currency": "EUR" }`.

Validate aggressively in `get_value_callback` — these come from the post content and should be treated as untrusted.

## Writing back from the editor

`set_value_callback` enables editing. The editor sends a write request when the user changes the bound attribute. Implement permission checks:

```php
function my_plugin_set_value( $value, $args, $block, $attribute_name ) {
    $post_id = $block->context['postId'] ?? 0;
    if ( ! current_user_can( 'edit_post', $post_id ) ) {
        return;
    }
    update_post_meta( $post_id, sanitize_key( $args['key'] ?? '' ), wp_kses_post( $value ) );
}
```

If `set_value_callback` is omitted, the binding is read-only and the editor disables editing for that attribute.

## When NOT to use bindings

- The data needs to drive *layout*, not just an attribute value (e.g. number of items, conditional sections). Build a custom block with `render.php`.
- The attribute isn't bindable on the target block. Add it as a custom attribute on a custom block instead, or use a SlotFill/filter.
- You need different markup per data state. Use a dynamic block.

## Common mistakes

- Forgetting `show_in_rest: true` on `register_post_meta` → editor can't read the meta value, only the fallback shows.
- Returning `false` or `null` from `get_value_callback` when you want an empty string → some bindings fall back to the original attribute, others to nothing.
- Forgetting to register the JS side → editor binding picker is empty, even though frontend works.
- Storing HTML in a meta with `sanitize_text_field` → HTML gets stripped. Use `wp_kses_post` for rich text.
- Using `core/post-meta` for cross-post data → it always reads the *current* post.
