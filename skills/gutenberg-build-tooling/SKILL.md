---
name: gutenberg-build-tooling
description: Build, lint, and package Gutenberg block plugins with @wordpress/scripts and @wordpress/create-block. Covers webpack defaults, asset.php files, ES modules / viewScriptModule, plugin-zip, wp-env, custom webpack overrides, externals for @wordpress/* packages, and SCSS/Tailwind integration. Use this skill whenever the user asks about "wp-scripts", "@wordpress/scripts", "@wordpress/create-block", "asset.php", "build directory", "plugin-zip", "wp-env", "block.json not found", "webpack config for blocks", "Tailwind in Gutenberg", "external for wp-blocks", or anything to do with the build pipeline. Triggers in English and Spanish.
version: 0.1.0
---

# Build Tooling

`@wordpress/scripts` ("wp-scripts") is the official build/lint/package toolkit. Most plugins should use it as-is; occasional projects need a small webpack override.

## Quick start with create-block

```bash
# Static block (default)
npx @wordpress/create-block@latest my-block

# Dynamic block (server-rendered)
npx @wordpress/create-block@latest --variant dynamic my-block

# Inside an existing plugin (no plugin scaffolding, just a block)
npx @wordpress/create-block@latest --no-plugin my-inner-block
```

This creates a working plugin and runs `npm install`. Then:

```bash
cd my-block
npm start    # dev mode with file watcher and sourcemaps
npm run build
```

Templates available: `standard` (static), `dynamic`. Custom templates exist in npm (`@wordpress/create-block-tutorial-template`, plus community ones).

## Project shape after build

```
my-plugin/
├── my-plugin.php
├── package.json
├── src/my-block/
│   ├── block.json
│   ├── index.js
│   ├── edit.jsx
│   ├── save.jsx
│   ├── editor.scss
│   ├── style.scss
│   └── view.js
└── build/my-block/
    ├── block.json            ← copied from src/, with version stamps
    ├── index.js              ← compiled
    ├── index.asset.php       ← dependencies + version hash
    ├── index.css             ← from editor.scss
    ├── style-index.css       ← from style.scss
    ├── view.js               ← compiled
    └── view.asset.php
```

**Always** point `register_block_type()` at the build directory, not src/.

## What `*.asset.php` does

For each compiled JS file, wp-scripts emits `*.asset.php`:

```php
<?php return array(
    'dependencies' => array( 'react', 'wp-block-editor', 'wp-blocks', 'wp-components', 'wp-i18n' ),
    'version'      => '1a2b3c4d5e6f7g8h9i0j',
);
```

`register_block_type()` reads it to:

- Enqueue WP packages as dependencies (so `wp.blocks`, `wp.components`, etc. are available).
- Cache-bust with the content hash.

If you enqueue scripts manually, mirror this:

```php
$asset = require __DIR__ . '/build/my-block/index.asset.php';
wp_register_script( 'my-handle', plugins_url( 'build/my-block/index.js', __FILE__ ),
    $asset['dependencies'], $asset['version'], true );
```

## How wp-scripts detects entries

By default, wp-scripts builds:

- `src/index.{js,ts,tsx}` → `build/index.js`
- `src/<block>/index.{js,ts,tsx}` (where `block.json` is present) → `build/<block>/index.js`
- `src/<block>/view.{js,ts}` → `build/<block>/view.js` (separate bundle)
- Anything imported from those entries

If your block lives at `src/my-block/index.js`, you don't need a webpack config.

## Externals (the magic)

Every import of `@wordpress/<pkg>` is rewritten to `wp.<pkg>` at build time. So:

```js
import { Button } from '@wordpress/components';
```

becomes (effectively):

```js
const { Button } = wp.components;
```

…and `wp-components` is added to `*.asset.php`. WordPress already enqueues `wp-components` for the editor, so the import is free.

Same for `@wordpress/element` → `wp.element`, `@wordpress/i18n` → `wp.i18n`, and so on.

## ES modules and `viewScriptModule`

`viewScriptModule` (vs `viewScript`) tells WP to enqueue your frontend script with `<script type="module">`. wp-scripts compiles it as a module.

In code, this lets you `import { store } from '@wordpress/interactivity'` without bundling Preact — WordPress provides an import map that resolves the bare specifier to the runtime.

```json
{
  "viewScriptModule": "file:./view.js"
}
```

If your `view.js` is *not* using the Interactivity API, you can use either `viewScript` (classic) or `viewScriptModule` (module). For interactivity, modules are mandatory.

## SCSS

wp-scripts compiles `.scss` automatically. The convention:

- `editor.scss` (or any file imported only from `index.js`) → `build/index.css`. Loaded only in editor (`editorStyle` in `block.json`).
- `style.scss` → `build/style-index.css`. Loaded in editor + frontend (`style` in `block.json`).
- `view.scss` (imported from `view.js`) → bundled separately.

Don't import the same SCSS file from multiple entries unless you want duplicate CSS.

## Linting and formatting

Built-in:

```bash
npm run lint:js     # eslint preset for WP
npm run lint:css    # stylelint preset
npm run format      # prettier preset
npm run lint:pkg-json
```

Override the eslint config by creating `.eslintrc.js` extending `'plugin:@wordpress/eslint-plugin/recommended'`.

## Packaging

```bash
npm run plugin-zip
```

This reads `package.json#files` and zips a distributable. Make sure `build/` and `*.php` are included; `node_modules`, `src/` and `package.json` aren't.

## wp-env (local Docker WP)

```json
// .wp-env.json
{
  "core":    "WordPress/WordPress",
  "phpVersion": "8.2",
  "plugins": [ "." ],
  "themes":  [ "https://downloads.wordpress.org/theme/twentytwentyfive.zip" ]
}
```

```bash
npm run env start
npm run env stop
```

## Custom webpack — when you need it

A common reason: extra entry, alias, or worker.

```js
// webpack.config.js
const defaultConfig = require( '@wordpress/scripts/config/webpack.config' );
const path = require( 'path' );

module.exports = {
    ...defaultConfig,
    entry: {
        ...defaultConfig.entry(),
        admin: path.resolve( process.cwd(), 'src/admin/index.js' ),
    },
    resolve: {
        ...defaultConfig.resolve,
        alias: {
            ...( defaultConfig.resolve?.alias || {} ),
            '@components': path.resolve( __dirname, 'src/components' ),
        },
    },
};
```

Don't replace `defaultConfig.module.rules` unless you have a specific reason — the default loaders (Babel for JS/TS, sass-loader, postcss for CSS modules and Tailwind) cover most cases.

## Adding Tailwind

```bash
npm i -D tailwindcss postcss autoprefixer
npx tailwindcss init
```

`postcss.config.js`:

```js
module.exports = {
    plugins: {
        tailwindcss: {},
        autoprefixer: {},
    },
};
```

`tailwind.config.js`:

```js
module.exports = {
    content: [ './src/**/*.{js,jsx,ts,tsx,php}' ],
    theme: { extend: {} },
    plugins: [],
};
```

In `style.scss` (or a `.css` file imported from `index.js`):

```css
@tailwind base;
@tailwind components;
@tailwind utilities;
```

Use sparingly — Tailwind classes in saved HTML mean changing the theme requires running the build again. For most blocks, theme.json + supports + a thin SCSS layer is simpler.

## TypeScript

wp-scripts supports `.ts`/`.tsx` out of the box. Add a `tsconfig.json`:

```json
{
    "compilerOptions": {
        "target": "ES2020",
        "module": "ESNext",
        "moduleResolution": "node",
        "jsx": "preserve",
        "strict": true,
        "esModuleInterop": true,
        "allowSyntheticDefaultImports": true,
        "skipLibCheck": true,
        "lib": [ "ES2020", "DOM" ]
    },
    "include": [ "src" ]
}
```

Install types:

```bash
npm i -D @types/wordpress__blocks @types/wordpress__block-editor @types/wordpress__components
```

## Common errors

- **"register_block_type called too early"** — wrap the call in `add_action( 'init', ... )`.
- **`*.asset.php` missing** — you registered the block before running `npm run build`. Check `register_block_type` points at `build/<slug>` and the directory exists.
- **"Block class names not unique"** — `name` in `block.json` must be unique site-wide. Don't reuse `core/*` namespaces.
- **`Block validation failed`** in console after editing static block — `save()` output diverges from saved HTML; add a deprecation entry.
- **`viewScriptModule` not loading as a module** — confirm `apiVersion: 3` in `block.json` and that the script is actually compiled as a module (build output should have ES exports).
- **Scripts loaded twice on the frontend** — block declared `script` *and* `viewScript`. Use `viewScript`/`viewScriptModule` for frontend-only.
- **Editor styles missing in iframe (apiVersion 3)** — declare them in `block.json` (`editorStyle`), don't enqueue manually with `wp_enqueue_style`. The editor handles iframe injection automatically when assets are declared in metadata.
