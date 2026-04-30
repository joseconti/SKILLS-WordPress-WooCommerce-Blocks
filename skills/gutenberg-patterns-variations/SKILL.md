---
name: gutenberg-patterns-variations
description: Block patterns, block variations, transforms, deprecations, and Block Hooks for WordPress. Use this skill when the user asks to "register a pattern", "register a variation", "transform a block", "convert paragraph to X", "auto-insert a block", "block hooks", "blockHooks", "deprecate a block", "migrate old blocks", "block schema migration", "isEligible", "deprecated array", "preset attributes for an existing block", "Synced Patterns", or otherwise needs to control how blocks compose, vary, convert, evolve, or self-insert. Triggers in English and Spanish.
version: 0.1.0
---

# Patterns, Variations, Transforms, Deprecations, and Block Hooks

Five related mechanisms for composition and evolution of blocks. Pick by intent:

| Goal | Use |
|------|-----|
| Reusable arrangement of multiple blocks | Block Pattern |
| Preset attributes for one existing block | Variation |
| Convert one block to another | Transform |
| Schema migration without breaking old posts | Deprecation |
| Auto-insert a block before/after another | Block Hooks |

## Block Patterns

A pattern is a snippet of `post_content` users can insert. Patterns are not blocks themselves; they expand into the underlying blocks.

### Programmatic registration (PHP)

```php
add_action( 'init', function () {
    register_block_pattern( 'my-plugin/hero-cta', array(
        'title'         => __( 'Hero with CTA', 'my-plugin' ),
        'description'   => __( 'Full-width hero with title, copy, and a primary button.', 'my-plugin' ),
        'categories'    => array( 'featured', 'hero' ),
        'keywords'      => array( 'hero', 'banner', 'cta' ),
        'viewportWidth' => 1200,
        'blockTypes'    => array( 'core/post-content' ),
        'postTypes'     => array( 'page', 'landing' ),
        'templateTypes' => array( 'page', 'single' ),
        'inserter'      => true,
        'source'        => 'plugin',
        'content'       => '<!-- wp:cover {"dimRatio":40} -->...<!-- /wp:cover -->',
    ) );
} );
```

### File-based patterns (preferred for themes/plugins)

WordPress auto-discovers patterns in a `patterns/` folder via PHP file headers. Each file becomes one pattern.

```php
<?php
/**
 * Title: Hero
 * Slug: my-plugin/hero
 * Categories: featured, hero
 * Keywords: hero, banner, cta
 * Viewport Width: 1400
 * Block Types: core/post-content
 * Post Types: page
 * Template Types: page, single
 * Inserter: yes
 * Description: Full-width hero with CTA.
 */
?>
<!-- wp:cover {"dimRatio":40} -->
<div class="wp-block-cover">
    <!-- wp:heading {"level":1} --><h1><?php esc_html_e( 'Welcome', 'my-plugin' ); ?></h1><!-- /wp:heading -->
    <!-- wp:buttons -->
    <div class="wp-block-buttons">
        <!-- wp:button --><div class="wp-block-button"><a class="wp-block-button__link"><?php esc_html_e( 'Buy now', 'my-plugin' ); ?></a></div><!-- /wp:button -->
    </div>
    <!-- /wp:buttons -->
</div>
<!-- /wp:cover -->
```

Plugins discover patterns automatically when the `patterns/` folder lives next to the main plugin file.

## Block Variations

Presets of an existing block. Same `name`, different default attributes/inner blocks/icon. Useful for offering "Newsletter card" and "Pricing card" without registering two blocks.

### Inline in `block.json`

```json
{
  "variations": [
    {
      "name": "newsletter",
      "title": "Newsletter card",
      "description": "Card with email capture.",
      "icon": "email",
      "isDefault": false,
      "scope": [ "inserter", "transform" ],
      "attributes": { "variant": "newsletter", "buttonText": "Subscribe" },
      "innerBlocks": [
        [ "core/heading", { "level": 3, "content": "Stay in the loop" } ],
        [ "core/paragraph", { "content": "We'll send the best of our content monthly." } ]
      ],
      "isActive": [ "variant" ],
      "example": { "attributes": { "variant": "newsletter" } }
    }
  ]
}
```

### Programmatic (`registerBlockVariation`)

```js
import { registerBlockVariation } from '@wordpress/blocks';

registerBlockVariation( 'core/embed', {
    name: 'vimeo-pro',
    title: 'Vimeo Pro',
    icon: 'video-alt3',
    keywords: [ 'vimeo' ],
    attributes: { providerNameSlug: 'vimeo-pro', responsive: true },
    isActive: [ 'providerNameSlug' ],
    scope: [ 'inserter', 'block', 'transform' ],
} );
```

### `scope` semantics

- `inserter` — appears as its own entry in the inserter.
- `block` — appears in the block's "Variations" picker (e.g. when picking columns layouts).
- `transform` — appears in the toolbar's "Transform to" menu.

`isActive` tells the editor which attributes determine that the variation is currently selected. Without `isActive`, the variation never displays as "active" once a block is edited.

## Transforms

Transforms convert content between block types or other input forms.

```js
import { createBlock } from '@wordpress/blocks';

export const transforms = {
    from: [
        // Block-to-block conversion (Transform To menu)
        {
            type: 'block',
            blocks: [ 'core/paragraph' ],
            transform: ( { content } ) => createBlock( 'my-plugin/callout', { text: content } ),
        },

        // Markdown-style prefix at start of a paragraph
        {
            type: 'prefix',
            prefix: '!!',
            transform: ( content ) => createBlock( 'my-plugin/alert', { text: content } ),
        },

        // Pasted HTML
        {
            type: 'raw',
            isMatch: ( node ) => node.nodeName === 'BLOCKQUOTE' && node.classList.contains( 'callout' ),
            schema: { figure: { children: { blockquote: {} } } },
            transform: ( node ) => createBlock( 'my-plugin/callout', { text: node.innerText } ),
        },

        // Shortcode upgrade path
        {
            type: 'shortcode',
            tag: 'callout',
            attributes: {
                text: { type: 'string', shortcode: ( { named: { text = '' } } ) => text },
            },
        },

        // Files dropped onto the editor
        {
            type: 'files',
            isMatch: ( files ) => files.length === 1 && files[ 0 ].type.startsWith( 'image/' ),
            transform: ( files ) => createBlock( 'core/image', { url: URL.createObjectURL( files[ 0 ] ) } ),
        },

        // Pattern in pasted content
        {
            type: 'contentPattern',
            regExp: /^@(\w+)/,
            transform: ( content, match ) => createBlock( 'my-plugin/mention', { user: match[ 1 ] } ),
        },
    ],
    to: [
        {
            type: 'block',
            blocks: [ 'core/paragraph' ],
            transform: ( { text } ) => createBlock( 'core/paragraph', { content: text } ),
        },
    ],
};
```

Pass `transforms` to `registerBlockType( name, { transforms, ... } )`.

## Deprecations

When you change `save()`'s output or rename/reshape attributes, old saved blocks break ("This block contains unexpected or invalid content"). A `deprecated` array tells the editor how to migrate.

```js
import { useBlockProps } from '@wordpress/block-editor';

const v1 = {
    attributes: {
        title:   { type: 'string', source: 'html', selector: 'h2' },
        bgColor: { type: 'string' }, // old name
    },
    supports: { align: true },
    isEligible: ( attributes ) => attributes.bgColor !== undefined,
    migrate: ( oldAttributes, innerBlocks ) => {
        const { bgColor, ...rest } = oldAttributes;
        return [ { ...rest, backgroundColor: bgColor }, innerBlocks ];
    },
    save: ( { attributes } ) => (
        <div style={ { backgroundColor: attributes.bgColor } } { ...useBlockProps.save() }>
            <h2>{ attributes.title }</h2>
        </div>
    ),
};

registerBlockType( 'my-plugin/card', {
    // current attributes/save
    deprecated: [ v1 ],
} );
```

Rules:

- Each entry's `attributes` and `save` must match the OLD shape.
- `isEligible` is optional but useful for disambiguating versions (e.g. presence of an old attribute).
- `migrate` returns `[ newAttributes, newInnerBlocks ]`.
- The editor tries each deprecation in order until one matches.

Best practice: never delete deprecation entries. Append new ones each time the schema changes.

## Block Hooks (auto-insert)

Declarative auto-insertion. Place a block before/after/inside another, with the user retaining final control from the Site Editor.

```json
{
  "blockHooks": {
    "core/post-content": "after",
    "core/footer":       "firstChild",
    "core/post-title":   "before",
    "core/group":        "lastChild"
  }
}
```

Positions: `before`, `after`, `firstChild`, `lastChild`.

### Filter the insertion at runtime

```php
add_filter( 'hooked_block_types', function ( $hooked_block_types, $relative_position, $anchor_block_type, $context ) {
    // Don't auto-insert a block on the homepage template.
    if ( 'home' === $context->slug ?? '' ) {
        return array_diff( $hooked_block_types, array( 'my-plugin/floating-cta' ) );
    }
    return $hooked_block_types;
}, 10, 4 );
```

Modify the inserted block's attributes:

```php
add_filter( 'hooked_block_my-plugin/floating-cta', function ( $parsed_hooked_block, $hooked_block_type, $relative_position, $parsed_anchor_block, $context ) {
    $parsed_hooked_block['attrs']['variant'] = 'compact';
    return $parsed_hooked_block;
}, 10, 5 );
```

The user can disable an auto-inserted block from the Site Editor. They can also customize it; their changes persist.

## When to use what

- "I want users to drop in a hero arrangement" → Pattern.
- "I want users to pick between three preset versions of my card block" → Variation.
- "I want my custom block to appear when a user pastes a Vimeo embed" → Transform (`from` raw/url).
- "I changed `bgColor` to `backgroundColor` in my block" → Deprecation.
- "I want a Newsletter block to appear after every post" → Block Hook.

## Common mistakes

- Adding new variations without `isActive` → the editor never shows "this variation is currently selected".
- Pattern with `blockTypes: [ 'core/post-content' ]` not appearing → the pattern only shows up *inside* the Post Content block; check `templateTypes`/`postTypes` if it should be in the inserter at large.
- Deprecation `save` doesn't match old output exactly → the migration never fires. Use `wp:cli` or `do_blocks()` to test.
- Block Hooks insertion with `parent: ['core/group']` declared on the block → the hook can't insert it elsewhere; remove `parent` if you also use `blockHooks`.
- Transforming pasted HTML without a `schema` → unwanted nested blocks. The schema acts as a whitelist of allowed children.
