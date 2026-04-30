---
name: gutenberg-interactivity-api
description: Add frontend interactivity to Gutenberg blocks with the WordPress Interactivity API — directives (data-wp-*), stores, generator actions, server-seeded state, client-side navigation. Use this skill whenever the user asks to make a block "interactive on the frontend", "click events", "toggle without React", "carrusel sin jQuery", "frontend state", "data-wp-on", "data-wp-bind", "data-wp-context", "store()", "wp_interactivity_state", "viewScriptModule", "Interactivity API", "carousel/slider/accordion/tabs". Triggers in English and Spanish.
version: 0.1.0
---

# Interactivity API

A declarative, store-based runtime for adding behavior to server-rendered HTML *without* shipping a separate React app. Built on Preact + Signals, opt-in per block via `block.json`.

## When to use it

- Buttons that toggle visibility (accordions, modals, tabs).
- Carousels, sliders, lightboxes.
- Forms with optimistic UI / async submission.
- Any cross-block coordination on the rendered page (e.g. an "add to cart" button updating a counter elsewhere).
- Client-side navigation between pages while keeping certain regions intact.

When NOT to use it:

- Static content with no behavior — don't load a runtime.
- Editor-side interactivity — the editor uses React directly; this API is for the rendered page.

## Wire-up

`block.json` must declare:

```json
{
  "apiVersion": 3,
  "supports": { "interactivity": true },
  "render": "file:./render.php",
  "viewScriptModule": "file:./view.js"
}
```

`viewScriptModule` (not `viewScript`) is mandatory — the API uses native ES modules with an import map injected by WordPress.

## A complete example: an accordion

`render.php`:

```php
<?php
$wrapper = get_block_wrapper_attributes( array(
    'data-wp-interactive' => 'my-plugin/accordion',
) );
$ctx = wp_interactivity_data_wp_context( array( 'open' => false ) );
?>
<div <?php echo $wrapper; ?> <?php echo $ctx; ?>>
    <button
        type="button"
        data-wp-on--click="actions.toggle"
        data-wp-bind--aria-expanded="context.open"
    >
        <?php echo esc_html( $attributes['label'] ?? __( 'Toggle', 'my-plugin' ) ); ?>
    </button>
    <div data-wp-bind--hidden="!context.open">
        <?php echo $content; ?>
    </div>
</div>
```

`view.js`:

```js
import { store, getContext } from '@wordpress/interactivity';

store( 'my-plugin/accordion', {
    actions: {
        toggle() {
            const ctx = getContext();
            ctx.open = ! ctx.open;
        },
    },
} );
```

That's it. No React on the frontend, no jQuery, no manual event listeners.

## Directives reference

All directives live in HTML attributes. WordPress walks the DOM and binds them to the store at runtime.

| Directive | Purpose |
|-----------|---------|
| `data-wp-interactive="namespace"` | Declare which store this subtree belongs to. |
| `data-wp-context='{ "key": value }'` | Initialize a per-element reactive object. |
| `data-wp-bind--<attr>="path"` | Bind an attribute to a store/context expression. Setting it to falsy removes the attribute. |
| `data-wp-class--<class>="path"` | Add/remove a class based on a boolean expression. |
| `data-wp-style--<prop>="path"` | Set/unset a CSS property. |
| `data-wp-text="path"` | Set the textContent of the element. |
| `data-wp-on--<event>="actions.x"` | Listen to a DOM event on this element. |
| `data-wp-on-window--<event>="actions.x"` | Listen on `window`. |
| `data-wp-on-document--<event>="actions.x"` | Listen on `document`. |
| `data-wp-init="callbacks.x"` | Run once when the element is hydrated. |
| `data-wp-watch="callbacks.x"` | Re-run whenever its reactive dependencies change. |
| `data-wp-run="callbacks.x"` | Run during hydration with access to `getElement()`. |
| `data-wp-each="state.list"` | Repeat the `<template>` child per item. |
| `data-wp-each-child` | Marks the SSR-rendered child to be reconciled with `data-wp-each`. |
| `data-wp-each-key="key"` | Stable identity for list reconciliation. |
| `data-wp-router-region="name"` | Mark a region for client-side navigation. |
| `data-wp-show--<attr>="path"` | Show/hide based on a truthy expression. |

Inside expressions, you can reference:

- `state.foo` — the store's reactive state.
- `actions.foo` — the store's actions.
- `callbacks.foo` — the store's callbacks.
- `context.foo` — the nearest `data-wp-context`.
- `selectors.foo` — derived (computed) values, if you defined them.
- Negation with `!`, ternary `? :`, etc.

## The `store()` API

```js
import {
    store,
    getContext,
    getElement,
    withScope,
    getServerState,
    getServerContext,
} from '@wordpress/interactivity';

const { state, actions, callbacks, derived } = store( 'my-plugin/cart', {
    state: {
        count: 0,
        get isEmpty() {
            return this.count === 0;
        },
    },
    actions: {
        add() {
            state.count += 1;
        },
        async remove() {
            await someAsyncCall();
            state.count = Math.max( 0, state.count - 1 );
        },
        // Generator action — preferred for async work because it preserves scope.
        *fetchTotal() {
            const ctx = getContext();
            ctx.loading = true;
            try {
                const res  = yield fetch( '/wp-json/wc/store/v1/cart' );
                const data = yield res.json();
                state.count = data.items_count;
            } finally {
                ctx.loading = false;
            }
        },
    },
    callbacks: {
        logCount() {
            console.log( 'Count is', state.count );
        },
    },
} );
```

Why generator actions? Each `yield` lets the runtime restore the reactive scope after the awaited promise resolves. Plain `async` functions lose scope on `await`, so accessing `getContext()` after an `await` requires `withScope`:

```js
actions: {
    save: withScope( async () => {
        const ctx = getContext();
        ctx.saving = true;
        await fetch( '...' );
        ctx.saving = false; // works because withScope kept the scope
    } ),
}
```

## Helper functions inside actions/callbacks

- `getContext( namespace? )` — the nearest reactive context object, mutable.
- `getElement()` — `{ ref, attributes }` for the current node (only meaningful inside `data-wp-run` callbacks).
- `withScope( fn )` — wrap an async function so it keeps the reactive scope after `await`.
- `getServerState( namespace )` / `getServerContext( namespace )` — read what PHP serialized.

## Seeding state from PHP

Use `wp_interactivity_state()` and `wp_interactivity_config()` in PHP:

```php
wp_interactivity_state( 'my-plugin/cart', array(
    'count' => WC()->cart->get_cart_contents_count(),
) );

wp_interactivity_config( 'my-plugin/cart', array(
    'apiBase' => esc_url_raw( rest_url( 'wc/store/v1' ) ),
    'nonce'   => wp_create_nonce( 'wp_rest' ),
) );
```

In JS:

```js
import { store, getConfig } from '@wordpress/interactivity';

const cfg = getConfig( 'my-plugin/cart' );

store( 'my-plugin/cart', {
    actions: {
        *refresh() {
            const res = yield fetch( cfg.apiBase + '/cart', {
                headers: { 'X-WP-Nonce': cfg.nonce },
            } );
            const data = yield res.json();
            state.count = data.items_count;
        },
    },
} );
```

## Lists with `data-wp-each`

```html
<ul data-wp-interactive="my-plugin/list">
    <template data-wp-each="state.items" data-wp-each-key="context.item.id">
        <li data-wp-text="context.item.name"></li>
    </template>
</ul>
```

In SSR, each rendered `<li>` should also carry `data-wp-each-child` so the runtime can reconcile.

## Client-side navigation

Wrap a region in `data-wp-router-region`:

```html
<main data-wp-interactive="my-plugin/router" data-wp-router-region="main">
    <!-- only this region updates on internal navigation -->
</main>
```

Trigger navigation from an action:

```js
import { store, getContext } from '@wordpress/interactivity';
import { actions as routerActions } from '@wordpress/interactivity-router';

store( 'my-plugin/router', {
    actions: {
        *go( e ) {
            e.preventDefault();
            yield routerActions.navigate( e.target.href );
        },
    },
} );
```

The `@wordpress/interactivity-router` package is loaded automatically when a router region exists.

## Multi-block stores

Two blocks on the same page can share a store by using the same namespace. The "Add to cart" block writes; a "Cart count" block reads:

```js
// add-to-cart/view.js
import { store } from '@wordpress/interactivity';

const { state } = store( 'my-plugin/cart', {
    state: { count: 0 },
    actions: { add() { state.count += 1; } },
} );
```

```js
// cart-count/view.js
// no need to redeclare actions; just bind to state
import { store } from '@wordpress/interactivity';
store( 'my-plugin/cart' );
```

```html
<!-- cart-count/render.php -->
<span data-wp-interactive="my-plugin/cart" data-wp-text="state.count"></span>
```

## Avoiding flash of unstyled / unhydrated content

- SSR the markup with the same shape the client will produce — `data-wp-bind`, `data-wp-class`, `data-wp-style` are honored only during hydration; the SSR HTML is what the user sees first.
- Use `data-wp-init` for one-shot setup, not for rendering critical content.
- For show/hide, prefer `data-wp-bind--hidden` (uses the HTML `hidden` attribute, which has a CSS rule by default) over `data-wp-class--hidden` with custom CSS.

## Processing arbitrary HTML through the directive engine

If you generate HTML in PHP that contains directives but isn't part of a block render, run it through `wp_interactivity_process_directives()`:

```php
$html = '<div data-wp-interactive="my-plugin/foo" data-wp-text="state.x"></div>';
echo wp_interactivity_process_directives( $html );
```

## Common mistakes

- Using `viewScript` (classic) instead of `viewScriptModule` — imports of `@wordpress/interactivity` won't resolve.
- Missing `data-wp-interactive` — directives without a namespace silently no-op.
- Mutating store state from inside a callback after an `await` without `withScope` — the mutation works but is no longer reactive (no re-render).
- Forgetting `data-wp-each-child` on SSR-rendered list items — duplicate items appear after hydration.
- Using `data-wp-on--click` on the same element that a `<a href>` is on without `e.preventDefault()` in the action — the browser navigates before your code finishes.
- Defining the same store namespace twice with different state shape — last writer wins, mysterious bugs.
