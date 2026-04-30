---
name: woocommerce-product-collection
description: Extend the WooCommerce Product Collection block — register custom collections (registerProductCollection / __experimentalRegisterProductCollection), add custom filters (Active Filters, Filter by Price, Stock, Attribute, Rating), customize product cards within the collection, and feed it custom queries. Use this skill whenever the user asks to "create a custom product collection", "registerProductCollection", "Product Collection block", "filter products by X", "registerCollectionFilters", "shop block", "Productos relacionados", "best sellers block", "products on sale block", "custom collection of products". Triggers in English and Spanish.
version: 0.1.0
---

# Product Collection Block

`woocommerce/product-collection` is the modern, query-driven block for displaying product lists. It replaces the older "Products" block (which is now in maintenance mode). Built on top of `core/query`, it understands WooCommerce-specific filters (price, stock, attribute, rating) and exposes JS APIs for plugins to register their own collections and filters.

## When to use it

- You want a curated list of products on a page (related, on sale, by category, by tag).
- You need a "Featured products" section in a hero.
- You want to ship a collection that other site owners can drop in (e.g. "Books your customers also bought").
- You want a custom filter UI for an attribute that the built-in filters don't cover.

For single-product layouts (PDP), use the Single Product blocks (`woocommerce/product-title`, etc.), not this.

## Anatomy of a collection

A "collection" is a preset configuration of `woocommerce/product-collection`:

- A `name` slug (e.g. `my-plugin/staff-picks`).
- A `label`, `description`, `icon`.
- A `query` object — `perPage`, `order`, `orderBy`, `taxQuery`, `search`, `offset`, plus WooCommerce additions (`woocommerceOnSale`, `woocommerceStockStatus`, `woocommerceAttributes`, `woocommerceHandPickedProducts`, `priceRange`).
- An `innerBlocks` template (the default product card layout).
- An optional `attributes` object to override defaults like `displayLayout`, `inherit`, `hideControls`.

## Registering a collection

```js
import { __experimentalRegisterProductCollection as registerProductCollection } from '@woocommerce/blocks-registry';
import { __ } from '@wordpress/i18n';

registerProductCollection( {
    name:        'my-plugin/staff-picks',
    title:       __( 'Staff picks', 'my-plugin' ),
    description: __( 'A hand-curated list of our team’s favorites.', 'my-plugin' ),
    icon:        'star-filled',
    keywords:    [ 'staff', 'picks', 'curated' ],
    category:    'woocommerce',
    attributes: {
        displayLayout: { type: 'flex', columns: 4, shrinkColumns: true },
        query: {
            perPage:                  8,
            pages:                    1,
            offset:                   0,
            postType:                 'product',
            order:                    'desc',
            orderBy:                  'date',
            search:                   '',
            exclude:                  [],
            sticky:                   '',
            inherit:                  false,
            taxQuery:                 {},
            isProductCollectionBlock: true,
            woocommerceOnSale:        false,
            woocommerceStockStatus:   [ 'instock' ],
            woocommerceAttributes:    [],
            woocommerceHandPickedProducts: [], // populate at usage time, or via hooks below
        },
        hideControls: [ 'inherit', 'order', 'order-by' ],
        queryContextIncludes: [ 'collection' ],
    },
    innerBlocks: [
        [
            'core/columns',
            { className: 'staff-picks-columns' },
            [
                [ 'woocommerce/product-image', { aspectRatio: '1', isDescendentOfQueryLoop: true } ],
                [ 'core/post-title', { textAlign: 'center', level: 3 } ],
                [ 'woocommerce/product-price', { textAlign: 'center' } ],
                [ 'woocommerce/product-button', { textAlign: 'center' } ],
            ],
        ],
    ],
    preview: {
        // Optional preview shown in the inserter
        attributes: {
            query: { perPage: 4 },
        },
    },
    isActive: ( attributes ) => attributes?.collection === 'my-plugin/staff-picks',
} );
```

`name` is the function-spelled `__experimentalRegisterProductCollection` because the API is technically still experimental (subject to small evolutions). The non-experimental alias may exist in your version — try `registerProductCollection` first.

`hideControls` removes UI from the inspector. Useful for opinionated collections that shouldn't be edited.

`queryContextIncludes: [ 'collection' ]` makes inner blocks aware of which collection they're rendering (for advanced overrides).

## Server-side query control

The collection's query runs through the standard WooCommerce REST endpoint (`wc/store/v1/products`). To inject server-side conditions:

```php
add_filter(
    'woocommerce_blocks_product_collection_query',
    function ( array $query_args, $request ) {
        $collection = $request->get_param( 'productCollectionLocation' )['collection'] ?? '';

        if ( 'my-plugin/staff-picks' === $collection ) {
            $query_args['meta_query'][] = array(
                'key'   => '_staff_pick',
                'value' => 'yes',
            );
        }

        return $query_args;
    },
    10, 2
);
```

`woocommerce_blocks_product_collection_query` is the canonical filter for adjusting `WP_Query` args before the products are fetched. Use it for any non-trivial server-side logic.

## Custom filters in the collection inspector

You can add inspector controls to the collection block by hooking into the editor:

```jsx
import { addFilter } from '@wordpress/hooks';
import { ToggleControl } from '@wordpress/components';
import { __ } from '@wordpress/i18n';

const ID = 'woocommerce/product-collection';

const InspectorAddon = ( { attributes, setAttributes } ) => (
    <ToggleControl
        label={ __( 'Only digital products', 'my-plugin' ) }
        checked={ !! attributes.query?.myPluginDigitalOnly }
        onChange={ ( v ) =>
            setAttributes( {
                query: { ...attributes.query, myPluginDigitalOnly: v },
            } )
        }
    />
);

addFilter(
    'editor.BlockEdit',
    'my-plugin/product-collection-extras',
    ( BlockEdit ) => ( props ) => {
        if ( props.name !== ID ) return <BlockEdit { ...props } />;
        return (
            <>
                <BlockEdit { ...props } />
                <InspectorAddon { ...props } />
            </>
        );
    }
);
```

Then teach the server side to honor it:

```php
add_filter(
    'woocommerce_blocks_product_collection_query',
    function ( array $args, $request ) {
        $query = $request->get_param( 'queryContext' )[ 'query' ] ?? array();
        if ( ! empty( $query['myPluginDigitalOnly'] ) ) {
            $args['meta_query'][] = array(
                'key'   => '_downloadable',
                'value' => 'yes',
            );
        }
        return $args;
    },
    10, 2
);
```

## The Filters family of blocks

Separately from collections, WooCommerce ships filter blocks designed to filter any Product Collection in the page:

- `woocommerce/product-filter-active-filters`
- `woocommerce/product-filter-price`
- `woocommerce/product-filter-stock`
- `woocommerce/product-filter-attribute`
- `woocommerce/product-filter-rating`

These use the URL/state to filter the collections nearby. To add a custom filter, register it as a child block and have it dispatch through the same store. The pattern:

1. Register your block under `parent: [ 'woocommerce/product-filter' ]` (or the Filters wrapper your version uses).
2. On change, update the URL or the collection's `queryContext` via `dispatch( 'core/router' )` or `wp.data` action.
3. Add a server-side `woocommerce_blocks_product_collection_query` handler that reads the parameter.

The exact registry function (`registerCollectionFilter` / `registerCollectionsFilter`) is still moving — check the version of `@woocommerce/blocks-registry` in your store.

## Inner block customization

Inside any Product Collection, you can drop additional blocks:

- `woocommerce/product-image`
- `woocommerce/product-price`
- `woocommerce/product-button` (Add to cart)
- `woocommerce/product-rating`
- `woocommerce/product-sale-badge`
- `woocommerce/product-sku`
- `woocommerce/product-stock-indicator`
- `woocommerce/product-summary`
- `core/post-title` (with `isLink: true`)
- `core/post-excerpt`

Custom inner blocks should declare `usesContext: [ 'postId', 'postType', 'queryId' ]` so they know which product they're rendering.

## Usage in a template

```html
<!-- wp:woocommerce/product-collection {
    "queryId":42,
    "query":{
        "perPage":8,"orderBy":"date","order":"desc",
        "woocommerceOnSale":true,"inherit":false
    },
    "displayLayout":{"type":"flex","columns":4},
    "collection":"my-plugin/staff-picks"
} -->
    <!-- wp:woocommerce/product-template -->
        <!-- wp:woocommerce/product-image /-->
        <!-- wp:core/post-title {"level":3,"isLink":true} /-->
        <!-- wp:woocommerce/product-price /-->
        <!-- wp:woocommerce/product-button /-->
    <!-- /wp:woocommerce/product-template -->
<!-- /wp:woocommerce/product-collection -->
```

## Performance

- The Product Collection block runs a `WP_Query` per render. Cache when feasible (object cache on shared meta queries).
- Avoid heavy `meta_query` clauses across many products. Prefer taxonomy queries or a denormalized field (`tax_query` is faster than `meta_query`).
- For very large catalogs, paginate aggressively (`perPage: 12`) and rely on the block's "Load more" pattern instead of fetching everything.

## Common mistakes

- Confusing `woocommerce/products` (legacy) with `woocommerce/product-collection` (modern). New code targets the latter.
- Forgetting `queryContextIncludes: [ 'collection' ]` and then trying to read `attributes.collection` server-side from `queryContext` → it won't be there.
- Naming a custom collection without a namespace prefix (`staff-picks` instead of `my-plugin/staff-picks`) → conflicts with other plugins.
- Adding a custom inspector control without persisting its value into `attributes.query` → reload loses the value.
- Filtering `woocommerce_blocks_product_collection_query` based on `is_admin()` → the editor preview also calls the API and you'll see different results in Edit vs. Preview vs. Front.
- Returning a brand-new array from the query filter (replacing all args) instead of editing the passed array → kills core's defaults (status, post_type, etc.).
