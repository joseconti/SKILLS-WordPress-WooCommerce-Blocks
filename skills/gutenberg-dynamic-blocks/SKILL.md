---
name: gutenberg-dynamic-blocks
description: Build server-rendered (dynamic) Gutenberg blocks — render.php, render_callback, ServerSideRender, get_block_wrapper_attributes, $block context, escaping. Use this skill whenever the user asks for "dynamic block", "bloque dinámico", "render in PHP", "bloque con WP_Query", "ServerSideRender", "block-renderer endpoint", "render_callback", "render.php", "preview a PHP block in the editor", or any block whose output depends on PHP-side data (current user, queries, options, transients, third-party APIs). Triggers in English and Spanish.
version: 0.1.0
---

# Dynamic Blocks (Server-Side Rendering)

A dynamic block stores only the comment delimiter and attributes in `post_content`; PHP renders the HTML at request time. Use it whenever the output depends on data that exists only on the server: queries, options, current user, transients, third-party calls.

## When dynamic, when static

- **Query the database** → dynamic.
- **Use `wp_get_current_user()`, `is_user_logged_in()`** → dynamic.
- **Read `get_option()` or transients** → dynamic.
- **Call an external API** → dynamic (with caching).
- **Output is a pure function of `attributes` + inner blocks** → static is simpler.

For a hybrid case (dynamic *and* interactive), make it dynamic with `render.php`, then add `viewScriptModule` for the Interactivity API. See `gutenberg-interactivity-api`.

## Wiring it up

In `block.json`:

```json
{
  "apiVersion": 3,
  "name": "my-plugin/recent-posts",
  "title": "Recent posts",
  "category": "widgets",
  "attributes": {
    "postType": { "type": "string", "default": "post" },
    "limit":    { "type": "number", "default": 5 }
  },
  "supports": { "html": false, "align": ["wide", "full"] },
  "render":   "file:./render.php",
  "editorScript": "file:./index.js"
}
```

In `index.js`:

```js
import { registerBlockType } from '@wordpress/blocks';
import metadata from './block.json';
import Edit from './edit';

registerBlockType( metadata.name, { edit: Edit, save: () => null } );
```

`save: () => null` is the canonical signal "this block is dynamic". If the dynamic block has inner blocks the user can edit, return `<InnerBlocks.Content />` from `save` so the inner content is serialized and reaches PHP via `$content`.

## `render.php` contract

WordPress includes the file with three variables in scope:

| Variable | Type | What it is |
|----------|------|------------|
| `$attributes` | `array` | Resolved attributes (defaults applied). |
| `$content` | `string` | Pre-rendered inner blocks HTML. Empty if no inner blocks. |
| `$block` | `WP_Block` | Instance with `$block->context`, `$block->parsed_block`, etc. |

```php
<?php
/**
 * Render template for my-plugin/recent-posts.
 *
 * @var array    $attributes
 * @var string   $content
 * @var WP_Block $block
 */

$post_type = isset( $attributes['postType'] ) ? sanitize_key( $attributes['postType'] ) : 'post';
$limit     = isset( $attributes['limit'] ) ? max( 1, (int) $attributes['limit'] ) : 5;

$query = new WP_Query( array(
    'post_type'      => $post_type,
    'posts_per_page' => $limit,
    'no_found_rows'  => true,
) );

if ( ! $query->have_posts() ) {
    return ''; // Returning empty/null hides the block.
}

$wrapper = get_block_wrapper_attributes( array( 'class' => 'recent-posts' ) );
ob_start();
?>
<ul <?php echo $wrapper; ?>>
    <?php while ( $query->have_posts() ) : $query->the_post(); ?>
        <li>
            <a href="<?php echo esc_url( get_permalink() ); ?>">
                <?php echo esc_html( get_the_title() ); ?>
            </a>
        </li>
    <?php endwhile; wp_reset_postdata(); ?>
</ul>
<?php
return ob_get_clean();
```

Important rules:

- The function/template should **return** the HTML. Echoing also works, but returning is safer (lets the editor's `<ServerSideRender>` capture it).
- Always `wp_reset_postdata()` after a `WP_Query` loop.
- Always escape: `esc_html`, `esc_attr`, `esc_url`, `wp_kses_post`.
- Only call `get_block_wrapper_attributes()` once, on the outermost wrapper.
- For `WP_Query`, add `no_found_rows: true` when pagination isn't needed — it's faster.

## `render_callback` (alternative to `render.php`)

If you prefer to register the callback in PHP instead of in `block.json`:

```php
register_block_type( __DIR__ . '/build/recent-posts', array(
    'render_callback' => 'my_plugin_render_recent_posts',
) );

function my_plugin_render_recent_posts( $attributes, $content, $block ) {
    // same logic, must return string
}
```

Both are equivalent. `render` in `block.json` is preferred because the metadata stays in one place and `wp-scripts` can copy it to `build/`.

## `<ServerSideRender>` in the editor

The editor doesn't run PHP. To preview the dynamic output, use `<ServerSideRender>`. It calls `/wp/v2/block-renderer/<name>` and renders the HTML.

```jsx
import { useBlockProps, InspectorControls } from '@wordpress/block-editor';
import { PanelBody, NumberControl, Spinner, Placeholder, Notice } from '@wordpress/components';
import ServerSideRender from '@wordpress/server-side-render';
import { __ } from '@wordpress/i18n';

export default function Edit( { attributes, setAttributes } ) {
    return (
        <div { ...useBlockProps() }>
            <InspectorControls>
                <PanelBody title={ __( 'Settings', 'my-plugin' ) }>
                    <NumberControl
                        label={ __( 'Items', 'my-plugin' ) }
                        value={ attributes.limit }
                        min={ 1 }
                        max={ 50 }
                        onChange={ ( value ) => setAttributes( { limit: parseInt( value, 10 ) || 1 } ) }
                    />
                </PanelBody>
            </InspectorControls>

            <ServerSideRender
                block="my-plugin/recent-posts"
                attributes={ attributes }
                LoadingResponsePlaceholder={ () => (
                    <Placeholder><Spinner /></Placeholder>
                ) }
                EmptyResponsePlaceholder={ () => (
                    <Placeholder>{ __( 'No posts found.', 'my-plugin' ) }</Placeholder>
                ) }
                ErrorResponsePlaceholder={ ( { response } ) => (
                    <Notice status="error" isDismissible={ false }>
                        { response.errorMsg || __( 'Could not render preview.', 'my-plugin' ) }
                    </Notice>
                ) }
            />
        </div>
    );
}
```

Performance tips:

- Every attribute change triggers a REST roundtrip. Use `useDebouncedAttributes` (or hand-rolled `useDebounce`) for sliders/text fields.
- Replace `<ServerSideRender>` with a JS preview when the block's editor representation can be approximated client-side. Save the heavy SSR for blocks where the gap matters.
- Cache expensive `WP_Query`/API calls inside `render.php` with transients keyed by `$attributes`.

## Inner blocks in dynamic blocks

If you want users to edit inner content visually:

```jsx
// edit.jsx
import { InnerBlocks, useBlockProps, useInnerBlocksProps } from '@wordpress/block-editor';

export default function Edit() {
    const blockProps = useBlockProps();
    const innerBlocksProps = useInnerBlocksProps( blockProps, {
        template: [ [ 'core/paragraph', { placeholder: 'Write something' } ] ],
    } );
    return <div { ...innerBlocksProps } />;
}
```

```jsx
// save.jsx — even though render.php drives the frontend, the editor needs save() to serialize inner content
import { InnerBlocks, useBlockProps } from '@wordpress/block-editor';

export default function save() {
    return <div { ...useBlockProps.save() }><InnerBlocks.Content /></div>;
}
```

In `render.php`, `$content` already contains the rendered inner-blocks HTML — just echo it (no escaping; it's already trusted).

```php
<div <?php echo get_block_wrapper_attributes(); ?>>
    <?php echo $content; ?>
</div>
```

If you want the dynamic block to *replace* the inner content, ignore `$content` and render your own.

## Caching strategies

For expensive renders:

```php
$cache_key = 'my_plugin_render_' . md5( wp_json_encode( $attributes ) );
$cached    = get_transient( $cache_key );
if ( false !== $cached ) {
    return $cached;
}

$html = build_html( $attributes );
set_transient( $cache_key, $html, MINUTE_IN_SECONDS * 5 );
return $html;
```

Invalidate transients when content updates (`save_post`, `transition_post_status`, etc.).

## Block context in render.php

Read parent-provided context with `$block->context`:

```php
$post_id   = $block->context['postId']   ?? get_the_ID();
$post_type = $block->context['postType'] ?? 'post';
$query_id  = $block->context['queryId']  ?? null;

if ( $query_id !== null ) {
    // we're inside a Query Loop block
}
```

Built-in contexts: `postId`, `postType`, `queryId`. Custom blocks can provide their own with `providesContext` in `block.json`.

## Returning early without "broken block" markup

To suppress output entirely when the block has nothing to render, return an empty string. WordPress will not insert the block delimiter into the rendered page, but the block remains in the saved post (so the editor can still show it).

```php
if ( empty( $items ) ) {
    return '';
}
```

If the block should be visible only in the editor (admin preview / test mode):

```php
if ( ! is_admin() && ! current_user_can( 'edit_posts' ) ) {
    return '';
}
```

## Testing dynamic output without the editor

The render endpoint is `GET /wp/v2/block-renderer/<namespace>/<slug>?context=edit&attributes[...]=...`. With `wp-cli`:

```bash
wp eval 'echo do_blocks( "<!-- wp:my-plugin/recent-posts {\"limit\":3} /-->" );'
```

`do_blocks` is the canonical entry point that runs `the_content` filter logic.

## Common mistakes

- Echoing instead of returning, then trying to use `<ServerSideRender>` — the response body is empty.
- Forgetting `wp_reset_postdata()` after `WP_Query`.
- Using `$attributes['x']` without isset/default checks → notices when defaults aren't merged.
- Manually adding the wrapper class instead of `get_block_wrapper_attributes()` → supports (color, spacing) silently disappear on the frontend.
- Calling `register_block_type()` outside `init` (e.g. on `plugins_loaded`) → block types are reset before the editor sees them.
- Ignoring `$content` for blocks with inner blocks → user-edited inner content disappears.
- Writing the same render logic in JS for the editor and PHP for the frontend → divergence over time. Use `<ServerSideRender>` to share one source of truth.
